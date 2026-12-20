#include "LiveAudio.h"
#include "MetalStatus.h"
#include "MetalPower.h"
#include "MetalMemory.h"
// The Metal port's in-game OSD. Only fd 3, inherited from an opted-in
// emulator, may be used for graphics. Never take over a CRTC or primary FB.
#include <dirent.h>
#include <unistd.h>
#include <sys/prctl.h>
#include <sys/wait.h>
#include <spawn.h>
#include <poll.h>
#include <linux/input.h>
#include <sound/asound.h>
#include <cerrno>
#include "canvas.inc"
static int readNumber(const char* name){int n;std::ifstream in(name);return in>>n?n:-1;}
#include "display.inc"
#define METAL_HUD
#include "lighting.inc"
static const char* base="/home/ark/.config/rg52-metal";
static const int fd=3;
struct FrameBuffer{
 uint32_t handle=0,fb=0,pitch=0;
 uint8_t* mem=nullptr;size_t bytes=0;
 bool init(){
  drm_mode_create_dumb buf={};buf.width=672;buf.height=1056;buf.bpp=32;
  if(ioctl(fd,DRM_IOCTL_MODE_CREATE_DUMB,&buf)<0)return false;
  handle=buf.handle;pitch=buf.pitch;bytes=buf.size;
  if(pitch<672*4||bytes<1056ull*pitch)return false;
  drm_mode_fb_cmd2 add={};add.width=672;add.height=1056;add.pixel_format=DRM_FORMAT_ARGB8888;
  add.handles[0]=handle;add.pitches[0]=pitch;
  if(ioctl(fd,DRM_IOCTL_MODE_ADDFB2,&add)<0)return false;
  fb=add.fb_id;drm_mode_map_dumb m={};m.handle=handle;
  if(ioctl(fd,DRM_IOCTL_MODE_MAP_DUMB,&m)<0)return false;
  void* mapped=mmap(nullptr,bytes,PROT_WRITE|PROT_READ,MAP_SHARED,fd,m.offset);
  if(mapped==MAP_FAILED)return false;
  mem=(uint8_t*)mapped;return true;
 }
 ~FrameBuffer(){
  if(mem)munmap(mem,bytes);
  if(fb)ioctl(fd,DRM_IOCTL_MODE_RMFB,&fb);
  if(handle){drm_mode_destroy_dumb d={};d.handle=handle;ioctl(fd,DRM_IOCTL_MODE_DESTROY_DUMB,&d);}
 }
};

static bool widePower=false;
struct Overlay{
 FrameBuffer buffers[2];
 uint32_t plane=0,crtc=0;
 int front=0;
 bool visible=false;
 bool available(){
  drm_mode_get_plane p={};p.plane_id=plane;
  return !ioctl(fd,DRM_IOCTL_MODE_GETPLANE,&p)&&(!p.fb_id||p.fb_id==buffers[front].fb);
 }
 bool init(){
  drm_mode_crtc c={};int idx=0;
  if(!activeLCD(fd,c,idx))return false;
  crtc=c.crtc_id;
  drm_mode_get_plane_res list={};uint32_t ids[32]={};list.count_planes=32;list.plane_id_ptr=uintptr_t(ids);
  if(ioctl(fd,DRM_IOCTL_MODE_GETPLANERESOURCES,&list)<0||list.count_planes>32)return false;
  for(unsigned i=0;i<list.count_planes;i++){
   drm_mode_get_plane p={};p.plane_id=ids[i];
   uint32_t formats[256]={};p.format_type_ptr=uintptr_t(formats);p.count_format_types=256;
   if(ioctl(fd,DRM_IOCTL_MODE_GETPLANE,&p)<0||p.fb_id||p.crtc_id||!(p.possible_crtcs&(1u<<idx))||p.count_format_types>256)continue;
   if(std::find(formats,formats+p.count_format_types,DRM_FORMAT_ARGB8888)!=formats+p.count_format_types)plane=p.plane_id;
  }
  if(!plane)return false;
  return buffers[0].init()&&buffers[1].init();
 }
 bool show(bool menu){
  if(!available())return false;
  // SETPLANE commits the completed back buffer at vblank.
  auto& back=buffers[1-front];
  int X=menu?0:352,Y=menu?48:16,w=menu?656:576,h=menu?624:128;
  if(menu&&widePower){X=112;Y=128;w=1056;h=464;}
  // Rotate only the requested rectangle, 90 degrees into the DSI layout.
  for(int x=0;x<w;x++){
   auto row=back.mem+back.pitch*x;
   for(int y=0;y<h;y++){
    auto p=&screenPixels[4*((Y+y)*1280+X+x)];auto q=row+4*(h-1-y);
    q[0]=p[2];q[1]=p[1];q[2]=p[0];q[3]=p[3];
   }
  }
  drm_mode_set_plane p={};p.plane_id=plane;p.crtc_id=crtc;p.fb_id=back.fb;
  p.crtc_x=720-Y-h;p.crtc_y=X;p.crtc_w=h;p.crtc_h=w;
  p.src_w=h<<16;p.src_h=w<<16;
  if(ioctl(fd,DRM_IOCTL_MODE_SETPLANE,&p)<0){perror("Metal HUD plane");return false;}
  front=1-front;visible=true;return true;
 }
 void hide(){
  if(visible&&available()){drm_mode_set_plane p={};p.plane_id=plane;p.crtc_id=crtc;ioctl(fd,DRM_IOCTL_MODE_SETPLANE,&p);}
  visible=false;
 }
 ~Overlay(){
  hide();
 }
};
static bool closing=false,power=false,toHome=false,rebooting=false,sleepNow=false;
static JSValue host(JSContext* c,JSValueConst,int argc,JSValueConst* a){
 const string action=asString(c,a[0]);
 if(action=="read"){auto s=readFile(string(base)+"/profile.json");return JS_NewStringLen(c,s.data(),s.size());}
 if(action=="powerLayer"){widePower=true;return JS_UNDEFINED;}
 if(action=="hudMemory")return JS_NewInt32(c,MetalMemory::used());
 if(action=="hudCPU"){
  // RG52 Mini: the SoC zone binds cdev1 to CPU cooling. cdev0 is GPU.
  // Never infer throttling from a DVFS frequency or a temperature alone.
  int m=readNumber("/sys/class/thermal/thermal_zone0/temp");
  int khz=readNumber("/sys/devices/system/cpu/cpufreq/policy0/scaling_cur_freq");
  string zone,type;
  std::ifstream("/sys/class/thermal/thermal_zone0/type")>>zone;
  std::ifstream("/sys/class/thermal/thermal_zone0/cdev1/type")>>type;
  bool limited=zone=="soc-thermal"&&type=="thermal-cpufreq-0"&&
      readNumber("/sys/class/thermal/thermal_zone0/cdev1/cur_state")>0;
  auto a=JS_NewArray(c);
  JS_SetPropertyUint32(c,a,0,JS_NewInt32(c,zone=="soc-thermal"&&m>=0&&m<150000?(m+500)/1000:-1));
  JS_SetPropertyUint32(c,a,1,JS_NewInt32(c,khz));
  JS_SetPropertyUint32(c,a,2,JS_NewBool(c,limited));
  return a;
 }
 if(action=="hudPowered")return JS_NewBool(c,MetalStatus::externalPower());
 if(action=="hudBattery"){
  int n=readNumber("/tmp/battery.percent");
  if(n<0||n>100)n=readNumber("/sys/class/power_supply/battery/capacity");
  return JS_NewInt32(c,n>=0&&n<=100?n:-1);
 }
 if(action=="readHudAudio"){
  auto s=LiveAudio::load();return JS_NewStringLen(c,s.data(),s.size());
 }
 if(action=="saveHudAudio"&&argc==2)return JS_NewBool(c,LiveAudio::publish(asString(c,a[1])));
 if(action=="panel")return Panel::handle(c,argc,a);
 if(action=="close")closing=true;
 if(action=="home")toHome=closing=true;
 if(action=="power")power=closing=true;
 if(action=="restart")rebooting=closing=true;
 if(action=="sleep")sleepNow=closing=true;
 if(action=="lightsRead")leds.read();
 if(action=="lights")leds.plan(c,argc,a);
 return JS_UNDEFINED;
}
static int gamepad(){
 for(int i=0;i<16;i++){
  int p=open(("/dev/input/event"+std::to_string(i)).c_str(),O_RDONLY|O_NONBLOCK|O_CLOEXEC);
  if(p<0)continue;
  char name[96]={};if(ioctl(p,EVIOCGNAME(sizeof(name)-1),name)>0&&!strcmp(name,"rk3562-joystick"))return p;
  close(p);
 }
 return -1;
}
static int readVolume(int ctl){
 snd_ctl_elem_value v={};v.id.iface=SNDRV_CTL_ELEM_IFACE_MIXER;
 strcpy((char*)v.id.name,"Master");
 if(ctl<0||ioctl(ctl,SNDRV_CTL_IOCTL_ELEM_READ,&v)<0)return -1;
 return std::max(0,std::min(100,int((v.value.integer.value[0]*100+127)/255)));
}
static int readLight(){return Panel::backlight(false,0);}
static bool paint(Overlay& layer,bool menu,int kind,int value){
 widePower=false;
 std::fill(screenPixels.begin(),screenPixels.end(),0);
 if(!evalJS(menu?"quickDraw()":"quickMeter("+std::to_string(kind)+","+std::to_string(value)+")"))return false;
 return layer.show(menu);
}
static const char* mapped(int code){
 switch(code){
 case BTN_DPAD_UP:return "UP";
 case BTN_DPAD_DOWN:return "DOWN";
 case BTN_DPAD_LEFT:return "LEFT";
 case BTN_DPAD_RIGHT:return "RIGHT";
 case BTN_EAST:return "A";
 case BTN_SOUTH:return "B";
 default:return nullptr;
 }
}
static int runHUD(Overlay& layer,int pad,int ctl){
 MetalPower::Button button;button.attach();
 bool menu=false,l=false,r=false,armed=false,repaint=false;
 long long held=0,expires=0,nextLevel=0,nextStatus=0,lastInput=0,repeatAt=0;
 int repeatCode=0,vol=readVolume(ctl),light=readLight();
 auto key=[&](const char* command){
  lastInput=monoMS();repaint=true;
  if(!evalJS("quickInput('"+string(command)+"')"))closing=true;
 };
 while(true){
  pollfd pf={pad,POLLIN,0};int n=poll(&pf,1,menu||held?24:65);
  if(n<0&&errno==EINTR)continue;
  if(n<0||(pf.revents&(POLLHUP|POLLERR|POLLNVAL)))break;
  long long t=monoMS();
  input_event ev;
  while(read(pad,&ev,sizeof(ev))==sizeof(ev)){
   if(ev.type!=EV_KEY||ev.value==2)continue;
   if(ev.code==BTN_THUMBL)l=ev.value;
   if(ev.code==BTN_THUMBR)r=ev.value;
   if(!menu){
    if(l&&r&&!held)held=t;
    if(!(l&&r))held=0;
    continue;
   }
   if(!ev.value){if(repeatCode==ev.code)repeatCode=0;continue;}
   if(closing)continue;
   if(auto command=mapped(ev.code)){
    key(command);
    repeatCode=ev.code>=BTN_DPAD_UP&&ev.code<=BTN_DPAD_RIGHT?ev.code:0;repeatAt=t+360;
   }
  }
  const auto pressed=button.pollKey();
  if(pressed==MetalPower::Tap){
   if(menu)closing=sleepNow=true;
   else {if(armed||expires)layer.hide();armed=false;expires=held=0;button.sleep();}
  }
  if(pressed==MetalPower::Hold&&!closing){
   if(!menu&&ioctl(pad,EVIOCGRAB,1)<0){fprintf(stderr,"Metal POWER: controller busy\n");continue;}
   menu=true;armed=l=r=false;repeatCode=0;expires=held=0;nextStatus=t+2000;
   key("POWER");
  }
  if(!menu&&!armed&&held&&t-held>=2000){
   // Show the menu while both sticks are down. Leave their release
   // events with the game before taking directional input.
   if(!evalJS("quickInput('open')")||!paint(layer,true,0,0))break;
   armed=true;expires=0;lastInput=t;fprintf(stderr,"Metal HUD: shown at %lld ms, sticks held\n",t-held);
  }
  if(armed&&t-lastInput>30000){armed=l=r=false;held=0;layer.hide();}
  if(!menu&&armed&&!l&&!r){
   armed=false;held=0;
   if(ioctl(pad,EVIOCGRAB,1)==0){
    menu=true;closing=false;repeatCode=0;lastInput=t;nextStatus=t+2000;
    fprintf(stderr,"Metal HUD: quick menu\n");
   }else {layer.hide();perror("Metal HUD controller");}
  }
  if(menu&&repeatCode&&t>=repeatAt&&!closing){key(mapped(repeatCode));repeatAt=t+114;}
  if(menu&&(closing||t-lastInput>30000)){
   if(power||rebooting){
    if(evalJS(rebooting?"quickGoodbye('restart')":"quickGoodbye('shutdown')"))
     if(paint(layer,true,0,0))usleep(950000);
   }
   layer.hide();menu=closing=repaint=l=r=armed=false;repeatCode=0;held=0;expires=0;
   ioctl(pad,EVIOCGRAB,0);
   if(toHome){
    std::ofstream out(string(base)+"/return-home");out<<1;out.close();
    fprintf(stderr,"Metal HUD: requested home\n");
    return 42;
   }
   if(sleepNow){sleepNow=false;button.sleep();}
   if(power||rebooting){
    const char* cmd=rebooting?"/usr/bin/sudo -n /usr/bin/systemctl reboot":"/usr/bin/sudo -n /usr/bin/systemctl poweroff";
    power=rebooting=false;
    if(system(cmd)!=0)fprintf(stderr,"Metal HUD: power action unavailable\n");
   }
  }
  if(menu&&t>=nextStatus){nextStatus=t+2000;repaint=true;}
  if(menu&&repaint){if(!paint(layer,true,0,0))break;repaint=false;}
  if(t>=nextLevel){
   nextLevel=t+60;
   int v=readVolume(ctl),b=readLight();
   int kind=(v>=0&&vol>=0&&v!=vol)?0:((b>=0&&light>=0&&b!=light)?1:-1);
   vol=v;light=b;
   if(kind>=0&&!menu&&!armed){
    if(!paint(layer,false,kind,kind?light:vol))break;
    if(!expires)fprintf(stderr,"Metal HUD: %s\n",kind?"brightness":"volume");
    expires=t+1400;
   }
  }
  if(!menu&&expires&&t>=expires){layer.hide();expires=0;}
  leds.tick();
 }
 if(menu)ioctl(pad,EVIOCGRAB,0);
 return 0;
}
int main(int argc,char** argv){
 if(argc!=2)return 1;
 if(!strcmp(argv[1],"--check")){
  int ctl=open("/dev/snd/controlC0",O_RDONLY|O_CLOEXEC);
  int pad=gamepad();
  printf("Metal status: external power %d, Bluetooth %d\n",MetalStatus::externalPower(),MetalStatus::bluetooth());
  printf("Metal RAM: %d KiB used\n",MetalMemory::used());
  printf("HUD self-test: volume %d, backlight %d, pad %s\n",readVolume(ctl),readLight(),pad>=0?"found":"unavailable");
  if(pad>=0)close(pad);
  if(ctl>=0)close(ctl);
  return 0;
 }
 if(geteuid()==0||prctl(PR_SET_PDEATHSIG,SIGTERM)||getppid()!=atoi(argv[1])||getppid()<2)return 1;
 // No descriptors inherited by LED tools or the shutdown command.
 fcntl(fd,F_SETFD,FD_CLOEXEC);
 string trace=string(base)+"/hud.log";
 if(!freopen(trace.c_str(),"a",stderr))return 1;
 setvbuf(stderr,nullptr,_IONBF,0);
 errno=0;if(nice(12)==-1&&errno)perror("Metal HUD priority");
 Overlay layer;
 if(!layer.init()){fprintf(stderr,"Metal HUD: no free overlay, errno %d\n",errno);return 1;}
 int pad=gamepad(),ctl=open("/dev/snd/controlC0",O_RDONLY|O_CLOEXEC);
 if(pad<0)return 1;
 Panel::restore(base);
 if(!initJS("/usr/share/rg52-metal/ui",host)||!evalJS("hudStart()"))return 1;
 fprintf(stderr,"Metal HUD: ready plane %u, master %d\n",layer.plane,readVolume(ctl));
 int code=runHUD(layer,pad,ctl);
 leds.flush();shutdownJS();close(pad);if(ctl>=0)close(ctl);
 return code;
}
