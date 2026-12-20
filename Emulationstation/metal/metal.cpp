#include "MetalBridge.h"
#include "ThemeData.h"
#include "Gamelist.h"
#include "CollectionSystemManager.h"
#include "LiveAudio.h"
#include "MetalStatus.h"
#include "MetalPower.h"
#include "MetalIdle.h"
#include "MetalLoad.h"
#include "soundgate.h"
#include <dirent.h>
#include <limits.h>
#include <spawn.h>
#include <sys/socket.h>
#include <fcntl.h>
#include <sys/wait.h>
#include <cerrno>
#include "MetalTrace.h"
// Loaded on demand by the RG52 build of EmulationStation.
#include "GuiComponent.h"
#include "Window.h"
#include "InputConfig.h"
#include "FileData.h"
#include "SystemData.h"
#include "views/ViewController.h"
#include <pugixml/src/pugixml.hpp>
#include "Settings.h"
#include "Log.h"
#include "platform.h"
#include "utils/FileSystemUtil.h"
#include "renderers/Renderer.h"
#include "components/VideoVlcComponent.h"
#include "AudioManager.h"
#include "VolumeControl.h"
#include "PowerSaver.h"
#include "math/Transform4x4f.h"
#include <SDL.h>
#include <SDL_mixer.h>
#include <set>
#include <map>
#include <unistd.h>
#define METAL_GLES 1
#include "canvas.inc"

static long long metalPlayedMS;
GuiComponent* metalScreen=nullptr;
bool metalStockMenu=false;
static int motion=0;
static bool waiting=false;
bool metalMoving(){return motion!=0||overlayMotion;}
bool metalIdle(){return metalScreen&&waiting&&!metalMoving();}
void metalAfterSwap(){
 MetalTrace::presented();
 // Log actual presentation intervals, including driver waits. No input or game names.
 static unsigned first=0,last=0,frames=0,longest=0,logged=0;
 static int kind=0;
 if(logged>=60||(!kind&&!motion))return;
 unsigned now=SDL_GetTicks();
 if(kind){
  longest=std::max(longest,now-last);++frames;
  if(kind!=motion||now-first>=2000){
   fprintf(stderr,"Metal %s: %u intervals in %u ms, longest %u ms\n",kind==1?"carousel":"shutters",frames,now-first,longest);
   ++logged;kind=0;
  }
 }
 if(!kind&&motion){kind=motion;frames=longest=0;first=now;}
 last=now;
}
#include "levels.inc"
#include "display.inc"
#include "lighting.inc"
namespace {
std::vector<FileData*> titles;
std::map<string,string> utilities;
string prefsPath, held, pending, chosenVideo;
bool videoChange=false,receivedHudAudio=false;
int pendingGame=-1;
Window* activeWindow=nullptr;
bool rescanRequested=false;
// AudioManager opens SDL_mixer as signed native-endian S16 stereo.
static void SDLCALL quarterMix(void*,Uint8* stream,int len){
 MetalAudio::reduceSamples(reinterpret_cast<int16_t*>(stream),len/2);
}
static void syncMix(){
 Mix_SetPostMix(MetalAudio::quietOutput()?quarterMix:nullptr,nullptr);
}
Mix_Chunk* sounds[2]={};
// Keep rendering while the RK817 switches paths. If a new phase has
// already started it supersedes the older cue, never replay stale sounds.
int pendingEffect=-1;
Uint32 effectAt=0;
void pumpEffect(){
 if(pendingEffect<0)return;
 if(SDL_GetTicks()-effectAt<300){
  if(MetalAudio::waitingForAmp())return;
  Mix_PlayChannel(-1,sounds[pendingEffect],0);
 }
 pendingEffect=-1;
}
void freeSounds(){
 pendingEffect=-1;
 for(auto& s:sounds)if(s){Mix_HaltChannel(-1);Mix_FreeChunk(s);s=nullptr;}
}
void queueExit(){MetalHost::select(false);}
static bool reloadTools();
#include "options.inc"
MetalIdle::Policy idlePolicy;
static JSValue host(JSContext* c,JSValueConst,int argc,JSValueConst* a){
 const string action=asString(c,a[0]);
 if(action=="smartCPU"&&argc==2){
  const bool on=JS_ToBool(c,a[1])==1;
  bool ok=MetalLoad::cpu().apply(on);
  fprintf(stderr,"Metal CPU: %s %s\n",on?"smart":"stock",ok?"ok":"failed");
  return JS_NewBool(c,ok);
 }
 if(action=="idleConfig"&&argc==3){
  int32_t dim=5,sleep=10;
  if(!JS_ToInt32(c,&dim,a[1])&&!JS_ToInt32(c,&sleep,a[2]))idlePolicy.set(dim,sleep);
  return JS_UNDEFINED;
 }
 if(action=="optionStart"&&argc==2)return JS_NewBool(c,metalOptions.start(asString(c,a[1])));
 if(action=="optionReply"&&argc==2)return JS_NewBool(c,metalOptions.sendLine(asString(c,a[1])));
 if(action=="optionRead")return metalOptions.poll(c);
 if(action=="optionRefresh")return JS_NewBool(c,reloadTools());
 if(action=="emuCurrent")return emulatorSettings(c);
 if(action=="emuList")return emulatorChoices(c,"","","");
 if(action=="emuApply"&&argc==4)return emulatorChoices(c,asString(c,a[1]),asString(c,a[2]),asString(c,a[3]));
 if(action=="gate"&&argc>=3){
  int32_t db=-72,mode=0;
  if(argc>=6&&JS_ToInt32(c,&mode,a[5]))return JS_EXCEPTION;
  if(JS_ToInt32(c,&db,a[2])==0)MetalAudio::configure(JS_ToBool(c,a[1]),db,argc<4||JS_ToBool(c,a[3]),argc>=5&&JS_ToBool(c,a[4]),mode);
  syncMix();
  return JS_UNDEFINED;
 }
 if(action=="lightsRead"){
  leds.read();auto a=JS_NewArray(c);
  JS_SetPropertyUint32(c,a,0,JS_NewInt32(c,leds.level));JS_SetPropertyUint32(c,a,1,JS_NewInt32(c,leds.mode));return a;
 }
 if(action=="lights"){leds.plan(c,argc,a);return JS_UNDEFINED;}
 if(action=="panel")return Panel::handle(c,argc,a);
 if(action=="readHudAudio"){
  auto s=LiveAudio::load();receivedHudAudio=!s.empty();
  return JS_NewStringLen(c,s.data(),s.size());
 }
 if(action=="read"){
  string s=readFile(prefsPath);
  return JS_NewStringLen(c,s.data(),s.size());
 }
 if(action=="rescan"){rescanRequested=true;return JS_UNDEFINED;}
 if(action=="stock"){metalStockMenu=true;return JS_UNDEFINED;}
 if(action=="themes"){
  auto list=JS_NewArray(c);
  const auto current=Settings::getInstance()->getString("ThemeSet");
  const auto themes=ThemeData::getThemeSets();
  uint32_t i=0;
  if(themes.count(current))JS_SetPropertyUint32(c,list,i++,JS_NewString(c,current.c_str()));
  for(auto& theme:themes)if(theme.first!=current)
   JS_SetPropertyUint32(c,list,i++,JS_NewString(c,theme.first.c_str()));
  return list;
 }
 if(action=="theme" && argc==2)return JS_NewBool(c,MetalHost::chooseTheme(asString(c,a[1])));
 if(action=="favorite" && argc==3){
  uint32_t i;
  if(JS_ToUint32(c,&i,a[1]) || i>=titles.size())return JS_FALSE;
  auto f=titles[i];
  const bool value=JS_ToBool(c,a[2]);
  if(f->getFavorite()!=value){
   auto system=f->getSystem();
   system->removeFromIndex(f);
   f->setMetadata("favorite",value?"true":"false");
   system->addToIndex(f);
   saveToGamelistRecovery(f);
   CollectionSystemManager::get()->refreshCollectionSystems(f);
  }
  return JS_TRUE;
 }

 if(argc<2)return JS_UNDEFINED;
 if(action=="motion"){int32_t mode=0;JS_ToInt32(c,&mode,a[1]);motion=mode;return JS_UNDEFINED;}
 if(action=="launch"){
  int32_t i=-1;
  if(JS_ToInt32(c,&i,a[1])==0&&i>=0&&size_t(i)<titles.size())pendingGame=i;
 }else if(action=="system")pending=asString(c,a[1]);
 else if(action=="video"){
  chosenVideo=asString(c,a[1]);videoChange=true;
 }else if(action=="sound"){
  int id=JS_ToBool(c,a[1])?1:0;
  if(!sounds[id])sounds[id]=Mix_LoadWAV((root+(id?"/lock.wav":"/slide.wav")).c_str());
  if(sounds[id]){
   MetalAudio::requestEffect();
   pendingEffect=id;effectAt=SDL_GetTicks();
   pumpEffect();
  }
 }else if(action=="save"){
  auto tmp=prefsPath+".new";std::ofstream f(tmp);f<<asString(c,a[1]);f.close();
  if(!f||rename(tmp.c_str(),prefsPath.c_str())!=0)fprintf(stderr,"Cannot save RG52 preferences\n");
  else if(receivedHudAudio){unlink(LiveAudio::path().c_str());receivedHudAudio=false;}
 }
 return JS_UNDEFINED;
}
void textField(JSValue obj,const char* key,const string& s){
 JS_SetPropertyStr(ctx,obj,key,JS_NewStringLen(ctx,s.data(),s.size()));
}
#include "system.inc"
#include "media.inc"
bool buildCatalog(){
 if(!reloadTools())return false;
 MediaIndex media;unsigned covers=0,clips=0;
 std::set<string> seen;
 auto global=JS_GetGlobalObject(ctx);
 JSValue list=JS_NewArray(ctx),apps=JS_NewArray(ctx),names=JS_NewObject(ctx);
 unsigned i=0,j=0;
 for(auto sys:SystemData::sSystemVector){
  if(!sys||sys->isCollection())continue;
  for(auto entry:sys->getRootFolder()->getFilesRecursive(GAME,true)){
   FileData* f=entry->getSourceFileData();if(!f)continue;
   string path=f->getPath(),file=f->getFileName();
   if(file=="RG52 Metal.sh"||path.empty()||!seen.insert(path).second)continue;
   auto real=f->getSystem();
   string id=real->getThemeFolder();
   if(id.empty())id=real->getName();
   // Match system-owned utilities by path, never by a scraped game title.
   const auto system=real->getName();
   const bool tool=(system=="scummvm"||system=="alg"||system=="wolf") &&
       f->getParent()==real->getRootFolder() &&
       (file=="Scan_for_new_games."+system||(system=="scummvm"&&file=="menu.scummvm"));
   bool app=tool||id=="retroarch"||id=="kodi"||file=="PortMaster.sh"||file=="ThemeMaster.sh"||file=="351Files.sh";
   if(!app&&(!real->isGameSystem()||id=="options"||id=="retropie"||path.find("/opt/system/")==0))continue;
   auto obj=JS_NewObject(ctx);
   JS_SetPropertyStr(ctx,obj,"ref",JS_NewUint32(ctx,titles.size()));titles.push_back(f);
   textField(obj,"title",f->getName());textField(obj,"sys",id);
   if(app){
    if(tool)textField(obj,"utility",file=="menu.scummvm"?"scummMenu":"scanTool");
    JS_SetPropertyUint32(ctx,apps,j++,obj);continue;
   }
   textField(names,id.c_str(),real->getFullName());
   textField(obj,"id","g"+std::to_string(std::hash<string>()(path)));
   auto d=f->getParent();string dir;
   while(d&&d!=real->getRootFolder()&&d->getParent()){dir=d->getName()+(dir.empty()?"":"/"+dir);d=d->getParent();}
   if(!dir.empty())textField(obj,"directory",dir);
   auto genre=f->getMetadata("genre"),date=f->getMetadata("releasedate");
   textField(obj,"genre",genre.empty()?"—":genre);
   textField(obj,"year",date.size()>=4&&date.substr(0,4)!="0000"?date.substr(0,4):"—");
   string players=f->getMetadata("players");int n=atoi(players.substr(players.find_last_of('-')+1).c_str());
   if(n>0)JS_SetPropertyStr(ctx,obj,"players",JS_NewInt32(ctx,n));else textField(obj,"players","—");
   auto base=real->getRootFolder()->getPath();
   auto art=f->getMetadata("image");
   if(!media.valid(art))art=media.find(path,base);
   if(art.empty())art=f->getMetadata("thumbnail");
   if(media.valid(art)){textField(obj,"art",art);++covers;}
   auto clip=f->getMetadata("video");if(!media.valid(clip))clip=media.find(path,base,true);
   if(!clip.empty()){textField(obj,"video",clip);++clips;}
   JS_SetPropertyStr(ctx,obj,"favorite",JS_NewBool(ctx,f->getFavorite()));
   JS_SetPropertyStr(ctx,obj,"count",JS_NewInt32(ctx,std::max(0,atoi(f->getMetadata("playcount").c_str()))));
   string last=f->getMetadata("lastplayed");struct tm ts={};
   if(last.size()>=15&&strptime(last.c_str(),"%Y%m%dT%H%M%S",&ts)){
    ts.tm_isdst=-1;JS_SetPropertyStr(ctx,obj,"last",JS_NewFloat64(ctx,1000.0*mktime(&ts)));
   }
   JS_SetPropertyUint32(ctx,list,i++,obj);
  }
 }
 JS_SetPropertyStr(ctx,global,"nativeLibrary",list);
 JS_SetPropertyStr(ctx,global,"nativeTools",apps);
 JS_SetPropertyStr(ctx,global,"nativeNames",names);
 JS_FreeValue(ctx,global);
 fprintf(stderr,"Metal media: %u images, %u videos\n",covers,clips);
 fprintf(stderr,"RG52: %u games, %u tools\n",i,j);
 return evalJS("Object.assign(platforms,nativeNames);for(const x of nativeLibrary)catalog.push(x);for(const x of nativeTools)appGames.push(x);nativeLibrary=nativeTools=nativeNames=undefined;boot()");
}
class Metal : public GuiComponent {
 MetalPower::Button button;
 BrightnessKeys keys;
 Levels levels;
 MetalIdle::Timer idle;
 bool recoverLight=false;
 void activity(unsigned now){
  idle.activity(now,levels);
  recoverLight=idle.dimmed();
 }
 void checkIdle(unsigned now){
  const bool volume=MetalAudio::takeVolumeActivity();
  if(button.resumed||volume||!held.empty()||keys.active()||metalOptions.fd>=0||
     pendingGame>=0||!pending.empty()||recoverLight){
   activity(now);return;
  }
  if(button.held()){idle.start(now);return;}
  if(idle.sleepDue(now,idlePolicy)){
   // Leave the screen dim while the dArkOS sleep hook blanks it.
   // Restore its exact previous raw level on resume.
   idle.start(now);
   fprintf(stderr,"Metal idle: sleep after %u min\n",idlePolicy.sleep/60000);
   button.sleep();
  }else if(idle.dimDue(now,idlePolicy)){
   idle.dim(levels);
   if(idle.dimmed())fprintf(stderr,"Metal idle: dim %d -> %d\n",idle.original,idle.temporary);
  }
 }
 bool ogage=getenv("METAL_NO_OGAGE")==nullptr;
 void showMeter(const Transform4x4f& m){
  if(overlay.empty())return;
  Renderer::setMatrix(m);
  if(!compose(Renderer::getScreenWidth(),Renderer::getScreenHeight(),true))clearOverlay(ctx);
 }
 unsigned int tex=0;
 bool ready=false,upload=true,videoShowing=false;
 unsigned int nextPoll=0,nextRepeat=0;
 int heldId=-1;
 std::unique_ptr<VideoVlcComponent> movie;
 string lastStatus;
 JSValue fn=JS_UNDEFINED;
 void invalidate(){
  MetalAudio::stop();
  Mix_SetPostMix(nullptr,nullptr);
  leds.flush();keys.clear();releaseSprites(ctx);motion=0;waiting=false;
  if(tex){Renderer::destroyTexture(tex);tex=0;}
  movie.reset();videoShowing=false;freeSounds();held.clear();
 }
 void stop(){
  ready=false;queueExit();
 }
 void frame(const string& key=""){
  if(!ready)return;
  unsigned now=SDL_GetTicks();
  levels.sample(now,idle);
  JSValue a[]={JS_NewUint32(ctx,now),JS_NewString(ctx,key.c_str()),JS_UNDEFINED,
    JS_NewInt32(ctx,levels.sound),JS_NewInt32(ctx,levels.light),JS_NewInt32(ctx,levels.pulse)};
  levels.pulse=false;
  if(now>=nextPoll){
   nextPoll=now+1500;
   auto bat=queryBatteryInformation(true);
   int level=bat.hasBattery?bat.level:-1;
   std::ifstream meter("/tmp/battery.percent");int raw;
   if(meter>>raw&&raw>=0&&raw<=100)level=raw;
   bool net=readFile("/sys/class/net/wlan0/operstate").find("up")==0;
   bool powered=MetalStatus::externalPower(),bt=MetalStatus::bluetooth();
   string status=std::to_string(level)+(net?"Y":"N")+(powered?"P":"-")+(bt?"B":"-")+std::to_string(time(nullptr)/60);
   if(status!=lastStatus){
    lastStatus=status;a[2]=JS_NewObject(ctx);
    JS_SetPropertyStr(ctx,a[2],"battery",JS_NewInt32(ctx,level));
    JS_SetPropertyStr(ctx,a[2],"powered",JS_NewBool(ctx,powered));
    JS_SetPropertyStr(ctx,a[2],"bt",JS_NewBool(ctx,bt));
    JS_SetPropertyStr(ctx,a[2],"net",JS_NewBool(ctx,net));
   }
  }
  JSValue r=JS_Call(ctx,fn,JS_UNDEFINED,6,a);
  for(auto v:a)JS_FreeValue(ctx,v);
  if(JS_IsException(r)){
   auto e=JS_GetException(ctx),s=JS_GetPropertyStr(ctx,e,"stack");
   fprintf(stderr,"Frame: %s %s\n",asString(ctx,e).c_str(),asString(ctx,s).c_str());
   JS_FreeValue(ctx,s);JS_FreeValue(ctx,e);stop();
  } else if(JS_ToBool(ctx,r))upload=true;
  JS_FreeValue(ctx,r);
 }
 void command(){
  if(pendingGame<0&&pending.empty())return;
  auto action=pending;pending.clear();
  int game=pendingGame;pendingGame=-1;
  activity(SDL_GetTicks());
  if(action=="sleep"){button.sleep();return;}
  if(game<0){
   const char* cmd=action=="restart"?"sudo -n /usr/bin/systemctl reboot":
     action=="shutdown"?"sudo -n /usr/bin/systemctl poweroff":nullptr;
   if(!cmd||std::system(cmd)!=0)evalJS("modal=null;info('dArkOS','START → Quit')");
   return;
  }
  button.release();
  if(game>=0)MetalTrace::begin();
  invalidate();
  if(game>=0){
   MetalTrace::mark("UI resources released");
   auto file=titles.at(game);
   auto home=std::string("/home/ark/.config/rg52-metal")+"/return-home";
   unlink(home.c_str());
   metalPlayedMS=0;
   file->launchGame(mWindow);
   evalJS("timedFinish("+std::to_string(metalPlayedMS)+")");
   if(unlink(home.c_str())==0)evalJS("page='home';modal=null;door=null;animation=null;tab=0;inMenu=false;pos=target=mod(target,systems.length);update()");
   MetalTrace::mark("game state restored");MetalTrace::state().returned=true;
  }
  button.attach();idle.start(SDL_GetTicks());
  lastStatus.clear();nextPoll=0;upload=true;levels.next=0;levels.pulse=false;
  chosenVideo.clear();videoChange=false;
  Panel::restore(std::string("/home/ark/.config/rg52-metal"));
  if(!MetalHost::active())return;
  if(!evalJS("resumeNative()"))stop();else {syncMix();MetalAudio::start(false);}
 }
public:
 bool valid()const{return ready;}
 explicit Metal(Window* w):GuiComponent(w){
  waiting=receivedHudAudio=videoChange=metalStockMenu=false;
  motion=0;pendingGame=-1;pending.clear();chosenVideo.clear();
  auto base=std::string("/home/ark/.config/rg52-metal");prefsPath=base+"/profile.json";
  acceleration=true;
  Panel::restore(base);
  ready=initJS("/usr/share/rg52-metal/ui",host)&&buildCatalog();
  if(!ready)return;
  auto glob=JS_GetGlobalObject(ctx);fn=JS_GetPropertyStr(ctx,glob,"frameAt");JS_FreeValue(ctx,glob);
  button.attach();MetalAudio::start(false);idle.start(SDL_GetTicks());
  frame();
 }
 void onScreenSaverActivate() override{button.release();}
 void onScreenSaverDeactivate() override{if(ready)button.attach();}
 ~Metal(){
  activity(SDL_GetTicks());button.release();
  MetalLoad::cpu().apply(false);
  metalScreen=nullptr;activeWindow=nullptr;rescanRequested=false;
  if(ready)evalJS("if(page==='led'){ledDemo=false;applyLights()}save()");
  leds.flush();
  if(ctx)invalidate();if(ctx)JS_FreeValue(ctx,fn);shutdownJS();titles.clear();
 }
 bool input(InputConfig* cfg,Input in) override{
  // Dimming is visual only. Restore brightness and dispatch the same press.
  if(in.value)activity(SDL_GetTicks());
  int step=0;
  if(keys.input(cfg,in,SDL_GetTicks(),ogage,step,levels.pulse)){
   held.clear();
   // The evdev reader owns brightness for both games and the launcher.
   keys.repeat=0;
   return true;
  }
  if(!in.value){if(heldId==in.id)held.clear();return true;}
  const char* names[]={"left","right","up","down",BUTTON_OK,BUTTON_BACK,"x","y","start","select","pageup","pagedown"};
  const char* js[]={"LEFT","RIGHT","UP","DOWN","A","B","X","Y","START","SELECT","L1","R1"};
  for(int i=0;i<12;i++)if(cfg->isMappedLike(names[i],in)){
   held=i<4?js[i]:"";heldId=in.id;nextRepeat=SDL_GetTicks()+350;
   frame(js[i]);break;
  }
  return true;
 }
 void update(int dt) override{
  if(!ready)return;
  command();leds.tick();pumpEffect();
  auto action=button.pollKey();
  unsigned now=SDL_GetTicks();
  if(action==MetalPower::Tap){idle.start(now);button.sleep();}
  if(action==MetalPower::Hold){activity(now);held.clear();frame("POWER");}
  checkIdle(now);
  if(int step=keys.tick(now))levels.adjust(step);
  if(!held.empty()&&now>=nextRepeat){nextRepeat=now+115;frame(held);}
  else frame();
  if(videoChange){
   movie.reset();videoChange=false;videoShowing=false;
   if(!chosenVideo.empty()&&chosenVideo.front()=='/'&&access(chosenVideo.c_str(),R_OK)==0){
    movie.reset(new VideoVlcComponent(mWindow));
    movie->setStartDelay(0);
    movie->setOrigin(0.5f,0.5f);movie->setPosition(412.5f*1280/528,150.f*720/297);
    movie->setMaxSize(200.f*1280/528,148.f*720/297);
    movie->setVideo(chosenVideo);movie->onShow();
   }
  }
  if(movie){
   movie->update(dt);
   if(movie->isPlaying()!=videoShowing){videoShowing=movie->isPlaying();evalJS(videoShowing?"videoReady(true)":"videoReady(false)");frame();}
  }
 }
 void render(const Transform4x4f& m) override{
  if(!ready)return;
  if(MetalTrace::state().returned)MetalTrace::mark("UI frame prepared");
  waiting=pendingEffect<0&&held.empty()&&!keys.active()&&!movie&&pending.empty()&&pendingGame<0;
  if(compositing){
   Renderer::setMatrix(m);
   if(compose(float(Renderer::getScreenWidth()),float(Renderer::getScreenHeight()))){upload=false;showMeter(m);return;}
   fprintf(stderr,"Metal: GLES upload failed, using software rendering\n");
   acceleration=false;releaseSprites(ctx);evalJS("render()");upload=true;
  }
  if(!tex)tex=Renderer::createTexture(Renderer::Texture::RGBA,true,false,1280,720,screenPixels.data());
  else if(upload)Renderer::updateTexture(tex,Renderer::Texture::RGBA,0,0,1280,720,screenPixels.data());
  upload=false;Renderer::setMatrix(m);Renderer::bindTexture(tex);
  float w=Renderer::getScreenWidth(),h=Renderer::getScreenHeight();
  Renderer::Vertex v[]={{{0,0},{0,0},0xffffffff},{{0,h},{0,1},0xffffffff},{{w,0},{1,0},0xffffffff},{{w,h},{1,1},0xffffffff}};
  Renderer::drawTriangleStrips(v,4);Renderer::bindTexture(0);
  if(movie)movie->render(m);
  showMeter(m);
 }
};
}
static GuiComponent* openMetal(Window* w){
 auto screen=new Metal(w);
 if(!screen->valid()){delete screen;return nullptr;}
 metalScreen=screen;activeWindow=w;
 return screen;
}
// MetalHost polls between frames, outside the JS input and drawing callbacks.
// Rebuild the same ES objects as GuiMenu::reloadAllGames. Keep the system's
// filters and extension settings, and drop every old FileData* before loading.
static bool menuRequest(){
 if(!rescanRequested){
  const bool request=metalStockMenu;metalStockMenu=false;return request;
 }
 rescanRequested=false;
 Window* w=activeWindow;
 if(!w||!MetalHost::visible(w))return false;
 pugi::xml_document doc;
 if(!doc.load_file(SystemData::getConfigPath(false).c_str())||
    !doc.child("systemList").child("system")){
  evalJS("info(T('refreshGames'),T('scanFailed'))");return false;
 }
 w->renderLoadingScreen("dArkOS");
 delete metalScreen;
 auto view=ViewController::get();
 if(w->peekGui()!=view){MetalHost::select(false);return false;}
 delete view;
 ViewController::init(w);
 CollectionSystemManager::deinit();
 CollectionSystemManager::init(w);
 auto settings=Settings::getInstance();
 const bool lists=settings->getBool("ParseGamelistOnly");
 if(lists)settings->setBool("ParseGamelistOnly",false);
 const bool ok=SystemData::loadConfig(w);
 if(lists)settings->setBool("ParseGamelistOnly",true);
 w->pushGui(ViewController::get());
 if(!ok||SystemData::sSystemVector.empty()){
  fprintf(stderr,"Metal: no systems after scan, skipping view selection\n");
  if(auto screen=openMetal(w)){
   w->pushGui(screen);evalJS("info(T('refreshGames'),T('scanFailed'))");
  }else MetalHost::select(false);
  return false;
 }
 MetalHost::start(w);
 if(MetalHost::visible(w))evalJS("info(T('refreshGames'),T('library')+' · '+catalog.length)");
 return false;
}
int checkMetal(const char* directory){
 // No SDL, no external scripts and no game launches during offline smoke tests.
 auto safe=[](JSContext*,JSValueConst,int,JSValueConst*)->JSValue{return JS_UNDEFINED;};
 bool ok=checkKeys()&&initJS(directory,safe)&&buildCatalog();
 if(ok)ok=evalJS(R"CHECK(
  frameAt(0,'',null,30,81);if(meter)throw Error('meter startup');
  frameAt(1,'RIGHT');frameAt(53);
  frameAt(54,'',null,35,81);if(!meter||meter.kind!==0||meter.value!==35)throw Error("sound HUD");
  frameAt(55,'',null,35,79);if(!meter||meter.kind!==1||meter.value!==79)throw Error("brightness HUD");
  if(!animation||pos===target)throw Error('carousel motion');
  frameAt(310);frameAt(320,'START');
  if(page!=='settings'||menusByPage.settings.length!==8||menuKey()!=='audioMenu')throw Error('settings order');
  for(let n=1;n<=5;n++)frameAt(320+n*3,'DOWN');
  frameAt(340,'A');
  if(page!=='design')throw Error('settings');
  frameAt(350,'DOWN');frameAt(360,'A');frameAt(370,'DOWN');
  if(!palette||palette.pick<0)throw Error('palette');
  frameAt(380,'B');frameAt(390,'B');frameAt(400,'B');frameAt(410,'UP');
  frameAt(420,'A');frameAt(630);
  if(!door||door.t<.95)throw Error('shutters');
  frameAt(920);if(page!=='games'||door)throw Error('list');
  frameAt(1600);if(meter)throw Error('HUD timeout');
  let launches=0;const nativeCall=launchNative;launchNative=x=>{launches++;nativeCall(x)};
  prefs.intros=true;
  const sample={id:'fixture',sys:ids[0],title:'Smoke',ref:0};
  recordLaunch(sample);frameAt(1601);frameAt(3350);
  if(!modal?.queued||launches!==1)throw Error('launch panel');
  frameAt(3400,'B',{battery:99});if(!modal?.queued||launches!==1)throw Error('launch hold');
  resumeNative();frameAt(10);if(modal||page!=='games')throw Error('resume');
 )CHECK");
 shutdownJS();fprintf(stderr,"ARM64 RG52 Metal self-test %s\n",ok?"PASS":"FAIL");return ok?0:1;
}

static std::chrono::steady_clock::time_point gameStarted;
static void prepareGame(std::string& command,const std::string& governor) {
 // Only change the emulator segment, never sudo, the system scripts or ES.
 const std::string dir="/usr/lib/rg52-metal";
 const bool hud=access((dir+"/hud").c_str(),X_OK)==0 &&
     access((dir+"/lib/aarch64-linux-gnu/libmetalgame.so").c_str(),R_OK)==0 &&
     access("/home/ark/.config/rg52-metal/no-hud",F_OK)!=0 && !getenv("LD_PRELOAD");
 std::string env;
 if(MetalAudio::quietGame()&&!getenv("ALSA_CONFIG_PATH"))env+="ALSA_CONFIG_PATH="+dir+"/quiet75.conf ";
 if(hud)env+="LD_PRELOAD='"+dir+"/$LIB/libmetalgame.so' ";
 if(!env.empty())for(size_t start=0;start<command.size();){
  const auto end=command.find(';',start);
  auto part=command.substr(start,end-start);
  auto first=part.find_first_not_of(" \t");
  if(first!=std::string::npos && part.find("%ROM")!=std::string::npos &&
     part.compare(first,5,"sudo ")!=0){
   const std::string nice="nice -n -19 ";
   if(part.compare(first,nice.size(),nice)==0)first+=nice.size();
   if(hud){
    // Only the dArkOS wrappers which overwrite the game environment.
    for(const char* target:{"/usr/local/bin/nds.sh ","/usr/local/bin/drastic.sh ","/usr/local/bin/bigpemu.sh "}){
     if(part.compare(first,strlen(target),target)==0){
      env+="/usr/bin/python3 -I "+dir+"/game-launch.py ";break;
     }
    }
   }
   command.insert(start+first,"env "+env);
   break;
  }
  if(end==std::string::npos)break;
  start=end+1;
 }
 MetalLoad::prepare(command,MetalLoad::cpu().enabled && governor!="overclock");
}
extern "C" const MetalAPI* rg52_metal_v1() {
 static const MetalAPI table={
  openMetal, [](){return metalScreen;},metalMoving,metalIdle,
  menuRequest,
  metalAfterSwap,prepareGame,
  [](){MetalAudio::start(true);gameStarted=std::chrono::steady_clock::now();},
  [](){metalPlayedMS=std::chrono::duration_cast<std::chrono::milliseconds>(
       std::chrono::steady_clock::now()-gameStarted).count();MetalAudio::stop();},
  checkMetal
 };
 return &table;
}
