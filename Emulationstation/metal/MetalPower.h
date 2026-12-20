#pragma once
#include <linux/input.h>
#include <sys/ioctl.h>
#include <sys/wait.h>
#include <unistd.h>
#include <fcntl.h>
#include <spawn.h>
#include <time.h>
#include <cerrno>
#include <cstdio>
#include <cstring>
extern char **environ;

namespace MetalPower {
enum Action { None, Tap, Hold };
struct Gesture {
 long long start=-1,ignoreUntil=0;
 void wake(long long now){start=-1;ignoreUntil=now+1000;}
 Action event(int value,long long stamp){
  if(value==1&&start<0&&stamp>=ignoreUntil)start=stamp;
  if(value||start<0)return None;
  long long age=stamp-start; start=-1;
  return age>=2000?Hold:Tap;
 }
 Action tick(long long now){
  if(start<0||now-start<2000)return None;
  start=-1;return Hold;
 }
};
inline long long ms(clockid_t clock){
 timespec t{};clock_gettime(clock,&t);return t.tv_sec*1000LL+t.tv_nsec/1000000;
}
// dArkOS writes wall time in ms. Only a fresh pre-suspend phase is
// eligible for a second power press. pause.sh checks the phase again.
inline bool wakeWindow(const char *phase,long long since,long long now){
 return !strcmp(phase,"pre")&&since>0&&since<=now&&now-since>=1000&&now-since<30000;
}
// Take only the dedicated PMIC key, never the keypad or a gamepad.
// During a handoff without a working HUD leave dArkOS in charge.
class Button {
 int key=-1;
 Gesture press;
 long long gap=0;
 pid_t request=-1,wakeRequest=-1;
 static void reap(pid_t& child){
  if(child<=0)return;
  auto pid=waitpid(child,nullptr,WNOHANG);
  if(pid>0||(pid<0&&errno==ECHILD))child=-1;
 }
 bool wakeDuringSuspend(){
  FILE *f=fopen("/run/darkos-sleep.phase","r");
  if(!f)return false;
  char phase[12]={};long long since=0;
  bool valid=fscanf(f,"%11s %lld",phase,&since)==2;
  fclose(f);
  if(!valid||!wakeWindow(phase,since,ms(CLOCK_REALTIME)))return false;
  // Never run the normal power script with the swapped key mapping.
  if(access("/home/ark/.config/.SWAPPOWERANDSUSPEND",F_OK)==0)return false;
  if(wakeRequest>0)return true;
  char script[]="/usr/local/bin/pause.sh";
  char *args[]={script,nullptr};
  if(posix_spawn(&wakeRequest,script,nullptr,nullptr,args,environ)){
   wakeRequest=-1;return false;
  }
  fprintf(stderr,"Metal POWER: forwarded pre-suspend key to dArkOS\n");
  return true;
 }
 bool down(){
  unsigned char bits[(KEY_MAX+8)/8]={};
  return ioctl(key,EVIOCGKEY(sizeof(bits)),bits)>=0&&(bits[KEY_POWER/8]&(1<<(KEY_POWER%8)));
 }
public:
 ~Button(){release();}
 void release(){
  if(key>=0){ioctl(key,EVIOCGRAB,0);close(key);key=-1;}
  press=Gesture{};
 }
 void attach(){
  if(key>=0)return;
  key=open("/dev/input/event0",O_RDONLY|O_NONBLOCK|O_CLOEXEC);
  if(key<0)return;
  char name[80]={};
  int clock=CLOCK_MONOTONIC;
  if(ioctl(key,EVIOCGNAME(sizeof(name)-1),name)<0||strcmp(name,"rk805 pwrkey")||
     ioctl(key,EVIOCSCLOCKID,&clock)<0||down()||ioctl(key,EVIOCGRAB,1)<0){
   fprintf(stderr,"Metal POWER: using dArkOS\n");release();return;
  }
  gap=ms(CLOCK_BOOTTIME)-ms(CLOCK_MONOTONIC);
  fprintf(stderr,"Metal POWER: ready\n");
 }
 void sleep(){
  if(request>0)return;
  // dArkOS handles black-screen wakeup, RTC and requests during suspend.
  char script[]="/usr/local/bin/pause.sh";
  char sudo[]="/usr/bin/sudo",no[]="-n",ctl[]="/usr/bin/systemctl",suspend[]="suspend";
  char *normal[]={script,nullptr},*swapped[]={sudo,no,ctl,suspend,nullptr};
  auto args=access("/home/ark/.config/.SWAPPOWERANDSUSPEND",F_OK)==0?swapped:normal;
  if(posix_spawn(&request,args[0],nullptr,nullptr,args,environ))request=-1;
  press.start=-1;
 }
 bool resumed=false;
 bool held()const{return press.start>=0;}
 Action pollKey(){
  resumed=false;
  reap(request);reap(wakeRequest);
  if(key<0)return None;
  auto now=ms(CLOCK_MONOTONIC),diff=ms(CLOCK_BOOTTIME)-now;
  if(diff>gap+80){resumed=true;press.wake(now);fprintf(stderr,"Metal POWER: resumed\n");}
  gap=diff;
  input_event ev;Action result=None;
  for(;;){
   auto n=read(key,&ev,sizeof(ev));
   if(n<0&&errno==EINTR)continue;
   if(n<0&&errno==EAGAIN)break;
   if(n!=sizeof(ev)){release();return None;}
   if(ev.type==EV_SYN&&ev.code==SYN_DROPPED){press.start=-1;continue;}
   if(ev.type!=EV_KEY||ev.code!=KEY_POWER)continue;
   const auto stamp=ev.time.tv_sec*1000LL+ev.time.tv_usec/1000;
   // Forward immediately, even while the first suspend helper is running.
   // Consuming the down event also suppresses a hold or tap on release.
   if(ev.value==1&&press.start<0&&stamp>=press.ignoreUntil&&wakeDuringSuspend())continue;
   auto r=press.event(ev.value,stamp);
   if(r!=None)result=r;
  }
  if(press.start>=0&&now>=press.start+2000){
   if(!down()){press.start=-1;return None;}
   result=press.tick(now);
  }
  if(result==Hold)fprintf(stderr,"Metal POWER: held 2s\n");
  return result;
 }
};
}
