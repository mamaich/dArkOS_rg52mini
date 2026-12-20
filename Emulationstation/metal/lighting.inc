#include <sys/mman.h>
#include <drm/drm_fourcc.h>
#include <chrono>
#ifdef METAL_HUD
static bool activeLCD(int fd,drm_mode_crtc& crtc,int& idx){
 auto panel=Panel::readPanel();
 if(panel.fd!=fd||!panel.connector)return false;
 drm_mode_get_connector con={};drm_mode_modeinfo mode={};
 con.connector_id=panel.connector;con.count_modes=1;con.modes_ptr=uintptr_t(&mode);
 if(ioctl(fd,DRM_IOCTL_MODE_GETCONNECTOR,&con)<0||!con.encoder_id)return false;
 drm_mode_get_encoder enc={};enc.encoder_id=con.encoder_id;
 if(ioctl(fd,DRM_IOCTL_MODE_GETENCODER,&enc)<0||!enc.crtc_id)return false;
 crtc.crtc_id=enc.crtc_id;
 if(ioctl(fd,DRM_IOCTL_MODE_GETCRTC,&crtc)<0||!crtc.mode_valid||crtc.mode.hdisplay!=720||crtc.mode.vdisplay!=1280)return false;
 drm_mode_card_res res={};uint32_t ids[16];res.crtc_id_ptr=uintptr_t(ids);res.count_crtcs=16;
 if(ioctl(fd,DRM_IOCTL_MODE_GETRESOURCES,&res)<0||res.count_crtcs>16)return false;
 for(unsigned i=0;i<res.count_crtcs;i++)if(ids[i]==crtc.crtc_id){idx=i;return true;}
 return false;
}
#endif
static long long monoMS(){
 return std::chrono::duration_cast<std::chrono::milliseconds>(std::chrono::steady_clock::now().time_since_epoch()).count();
}
struct Lighting {
 int level=0,mode=3,live=0;
 bool preview=false,pending=false,initialized=false,rawActive=false;
 long long next=0;
 std::vector<std::pair<int,int>> steps;
 size_t phase=0;
 pid_t worker=0;
 void read(){
  std::ifstream in("/home/ark/.config/led.cfg");string line;
  int enabled=0;
  while(std::getline(in,line)){
   if(line.find("MODE=")==0)mode=atoi(line.c_str()+5);
   if(line.find("ENABLED=")==0)enabled=atoi(line.c_str()+8);
  }
  if(!initialized){
   initialized=true;live=enabled?mode:0;
  }
  level=enabled?1:0;
 }
 void plan(JSContext* c,int argc,JSValueConst* a){
  if(argc<4||argc>16||argc%2)return;
  int l=0,m=0;JS_ToInt32(c,&l,a[1]);JS_ToInt32(c,&m,a[2]);
  if(l<0||l>5||!((m>=1&&m<=8)||(m>=17&&m<=24)))return;
  steps.clear();
  for(int i=4;i<argc;i+=2){
   int ms=0,v=0;JS_ToInt32(c,&ms,a[i]);JS_ToInt32(c,&v,a[i+1]);
   if(ms<200||ms>6000||!((v>=1&&v<=9)||(v>=17&&v<=24))){steps.clear();break;}
   steps.emplace_back(ms,v);
  }
  level=l?1:0;mode=m;preview=JS_ToBool(c,a[3]);pending=true;phase=0;next=0;
 }
 void spawn(std::vector<string> args){
  std::vector<char*> argv;
  for(auto& s:args)argv.push_back(const_cast<char*>(s.c_str()));
  argv.push_back(nullptr);
  if(posix_spawn(&worker,argv[0],nullptr,nullptr,argv.data(),environ)!=0){
   worker=0;fprintf(stderr,"Metal LED: worker unavailable\n");
  }
 }
 bool busy(bool wait=false){
  if(!worker)return false;
  int status=0,r;
  do{r=waitpid(worker,&status,wait?0:WNOHANG);}while(r<0&&errno==EINTR);
  if(!r)return true;
  if(status){fprintf(stderr,"Metal LED: command failed %d\n",status);live=0;}
  worker=0;return false;
 }
 // Only send changed bytes. The controller keeps its current mode until
 // the next command. No repeated init, configuration writes or Python here.
 void raw(int m){
  if(m==live)return;
  std::vector<string> cmd={"/usr/bin/sudo","-n","/usr/local/bin/ledctl"};
  if(!m){cmd.push_back("suspend");}
  else{
   cmd.push_back("raw");
   if(!live)cmd.push_back("34"); // RG52 Mini, 12 LEDs
   cmd.push_back(std::to_string(m));
  }
  spawn(cmd);live=m;rawActive=true;
 }
 void persist(){
  string helper="/usr/lib/rg52-metal/lights.py";
  spawn({"/usr/bin/python3","-I",helper,"set",std::to_string(level),std::to_string(mode),rawActive?"restore":"normal"});
  live=level?mode:0;rawActive=false;pending=false;
 }
 void tick(){
  if(busy())return;
  auto t=monoMS();
  if(pending){
   pending=false;phase=0;next=t;
   if(!preview){persist();return;}
   raw(level?mode:0);
   if(worker){if(!steps.empty()){next=t+steps[0].first;phase=1%steps.size();}return;}
  }
  if(!level||steps.empty()||t<next)return;
  // This MCU changes brightness too little for timed dimming. Use its
  // native colour / breathing commands and reserve byte 9 for dark beats.
  raw(steps[phase].second);
  next=t+steps[phase].first;phase=(phase+1)%steps.size();
 }
 void flush(){
  busy(true);
  if(!preview&&(pending||rawActive)){
   if(pending)persist();
   else raw(level?mode:0);
   busy(true);rawActive=false;
  }
  next=0;phase=0;
 }
};
static Lighting leds;
