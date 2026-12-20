#include "LiveAudio.h"
// RG52 Mini only. No PCM capture, DSP buffer, exclusive input or OS service.
#include "soundgate.h"
#include <atomic>
#include <chrono>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <fstream>
#include <string>
#include <thread>
#include <fcntl.h>
#include <linux/input.h>
#include <sound/asound.h>
#include <sys/ioctl.h>
#include <sys/shm.h>
#include <sys/stat.h>
#include <unistd.h>

namespace MetalAudio {
static std::atomic<bool> volumeInput(false);
bool takeVolumeActivity(){return volumeInput.exchange(false);}
namespace {
using std::string;
std::atomic<bool> enabled(false),quit(false),cue(false),ampOff(false),wakeKeys(true),quarterVolume(false);
std::atomic<int> db(-72),gateMode(0);
std::thread worker;

string readText(const string& path){
 std::ifstream f(path);
 return string(std::istreambuf_iterator<char>(f),{});
}
bool local(){
 string cfg=readText("/home/ark/.asoundrc");
 return cfg.find("softvol")!=string::npos && cfg.find("ddmix")!=string::npos &&
        cfg.find("hw:0,0")!=string::npos &&
        readText("/sys/class/drm/card0-HDMI-A-1/status")=="disconnected\n";
}
string jackFile(){
 for(int i=0;i<16;++i){
  string base="/sys/class/extcon/extcon"+std::to_string(i);
  if(readText(base+"/name")=="rk817-sound\n")return base+"/state";
 }
 return "";
}
int plugged(const string& file){
 string v=readText(file);
 if(v.find("HEADPHONE=1")!=string::npos)return 1;
 return v.find("HEADPHONE=0")!=string::npos?0:-1;
}
bool audioOwner(bool game){
 const string base="/proc/asound/card0/pcm0p/sub0/";
 string hw=readText(base+"hw_params"),s=readText(base+"status");
 for(auto token:{"access: MMAP_INTERLEAVED\n","format: S16_LE\n","channels: 2\n",
                 "rate: 44100 ","period_size: 1024\n","buffer_size: 4096\n"})
  if(hw.find(token)==string::npos)return false;
 auto owner=s.find("owner_pid");
 int pid=0;
 if(s.find("state: RUNNING")==string::npos||owner==string::npos||
    sscanf(s.c_str()+owner,"owner_pid : %d",&pid)!=1)return false;
 if(!game)return pid==getpid();
 // Accept the PCM owner only if this launcher started it. Other apps,
 // including the stock shell, must never be gated by a running title.
 for(int depth=0;depth<16&&pid>1;++depth){
  if(pid==getpid())return true;
  string status=readText("/proc/"+std::to_string(pid)+"/status");
  auto parent=status.find("\nPPid:");
  if(parent==string::npos||sscanf(status.c_str()+parent," PPid: %d",&pid)!=1)return false;
 }
 return false;
}
// dArkOS ddmix key 1024 + 1. S16 stereo, 4096 frames, signed 32-bit accumulator.
// Release immediately to avoid keeping the mixer alive across a game change.
bool measure(Energy& signal,bool adaptive){
 constexpr int samples=4096*2,bytes=samples*sizeof(int32_t);
 int id=shmget(1025,bytes,0400);
 shmid_ds st{};
 if(id<0||shmctl(id,IPC_STAT,&st)||st.shm_segsz!=bytes||!st.shm_nattch||
    st.shm_perm.uid!=getuid())return false;
 void* m=shmat(id,nullptr,SHM_RDONLY);
 if(m==(void*)-1)return false;
 auto p=static_cast<volatile const int32_t*>(m);
 signal.read(p,adaptive);
 shmdt(m);
 return true;
}
int input(const char* device){
 for(int i=0;i<16;++i){
  int fd=open(("/dev/input/event"+std::to_string(i)).c_str(),O_RDONLY|O_NONBLOCK|O_CLOEXEC);
  if(fd<0)continue;
  char name[96]={};
  if(ioctl(fd,EVIOCGNAME(sizeof name-1),name)>0&&!strcmp(name,device))return fd;
  close(fd);
 }
 return -1;
}
bool activity(int fd,bool& repeat){
 input_event ev[32];
 bool press=false;
 for(int n=0;n<8;++n){
  ssize_t len=read(fd,ev,sizeof ev);
  if(len<=0)break;
  for(int j=0;j<len/int(sizeof(input_event));++j)if(ev[j].type==EV_KEY){
   if(ev[j].value==2)repeat=true;
   if(ev[j].value==1)press=true;
  }
 }
 return press;
}
bool keys(int fd,bool& up,bool& down){
 unsigned char bits[KEY_MAX/8+1]={};
 if(ioctl(fd,EVIOCGKEY(sizeof bits),bits)<0)return false;
 up=bits[KEY_VOLUMEUP/8]&(1<<(KEY_VOLUMEUP%8));
 down=bits[KEY_VOLUMEDOWN/8]&(1<<(KEY_VOLUMEDOWN%8));
 return true;
}
struct Mixer {
 int fd=open("/dev/snd/controlC0",O_RDWR|O_CLOEXEC);
 ~Mixer(){if(fd>=0)close(fd);}
 bool ctl(const char* name,snd_ctl_elem_value& v,bool write=false){
  v.id.iface=SNDRV_CTL_ELEM_IFACE_MIXER;
  strcpy(reinterpret_cast<char*>(v.id.name),name);
  return ioctl(fd,write?SNDRV_CTL_IOCTL_ELEM_WRITE:SNDRV_CTL_IOCTL_ELEM_READ,&v)>=0;
 }
 int path(){
  snd_ctl_elem_value v{};
  return ctl("Playback Path",v)?int(v.value.enumerated.item[0]):-1;
 }
 bool route(unsigned value){
  snd_ctl_elem_value v{};v.value.enumerated.item[0]=value;
  return ctl("Playback Path",v,true)&&path()==int(value);
 }
 bool audible(){
  snd_ctl_elem_value v{};
  return !ctl("Master",v)||v.value.integer.value[0]||v.value.integer.value[1];
 }
 int gain(){
  snd_ctl_elem_value v{};
  if(!ctl("DAC Playback Volume",v))return -1;
  auto l=v.value.integer.value[0];
  return l==v.value.integer.value[1]&&(l==203||l==252)?int(l):-1;
 }
 bool nativeGain(){return gain()>0;}
 bool stereo(const char* name,long l,long r){
  snd_ctl_elem_value v{},check{};
  v.value.integer.value[0]=l;v.value.integer.value[1]=r;
  return ctl(name,v,true)&&ctl(name,check)&&check.value.integer.value[0]==l&&check.value.integer.value[1]==r;
 }
 void step(int amount,int fdKeys,bool up,bool down){
  // RG52 Mini exposes two ALSA controls for one simple mixer element.
  // ogage and amixer read the percentage first, dmix reads the raw level.
  snd_ctl_elem_value percent{},raw{};
  if(!local()||!ctl("Master Playback Volume",percent)||!ctl("Master",raw))return;
  for(int i=0;i<2;++i){
   if(!Hold::pair(percent.value.integer.value[i],raw.value.integer.value[i],amount))return;
  }
  bool u,d;
  if(keys(fdKeys,u,d)&&u==up&&d==down&&ctl("Master Playback Volume",percent,true))
    ctl("Master",raw,true);
 }
};
constexpr int SPK=2,HP=3;
struct Gate {
 Mixer& m;
 string jack=jackFile();
 int marker=-1,original=-1;
 long left=-1,right=-1;
 bool owned=false;
 explicit Gate(Mixer& mixer):m(mixer){
  const char* path=getenv("METAL_AUDIO_MARKER");
  if(path&&strncmp(path,"/tmp/rg52-metal-audio.",22)==0){
   marker=open(path,O_RDWR|O_NOFOLLOW|O_CLOEXEC);
   struct stat st{};
   if(marker>=0&&(fstat(marker,&st)||!S_ISREG(st.st_mode)||st.st_uid!=getuid()||st.st_nlink!=1)){
    close(marker);marker=-1;
   }
  }
 }
 void clear(){
  owned=false;
  if(ftruncate(marker,0)!=0)fprintf(stderr,"Metal audio marker cleanup failed\n");
 }
 // RK817 reprograms both DAC channels on every route change. On a
 // fresh 1.13 boot SPK starts at 203, but leaving HP selects 252.
 // Keep software volume down until the previous gain is verified.
 bool guard(){
  if(left>=0)return true;
  snd_ctl_elem_value v{};
  if(!m.ctl("Master",v))return false;
  const long l=v.value.integer.value[0],r=v.value.integer.value[1];
  if(l<0||r<0||l>255||r>255)return false;
  char buf[64];int n=snprintf(buf,sizeof(buf),"%d %ld %ld\n",original,l,r);
  if(pwrite(marker,buf,n,0)!=n)return false;
  left=l;right=r;
  return m.stereo("Master",0,0);
 }
 bool unguard(){
  if(left<0)return true;
  snd_ctl_elem_value v{};
  if(!m.ctl("Master",v))return false;
  if(!v.value.integer.value[0]&&!v.value.integer.value[1]&&!m.stereo("Master",left,right))return false;
  left=right=-1;return true;
 }
 void restore(){
  if(!owned)return;
  int p=m.path(),hp=plugged(jack);
  if(p<0||hp<0)return;
  if(p==HP&&!hp){
   if(original==203&&!guard()){unguard();return;}
   if(plugged(jack)==0&&!m.route(SPK))return;
   if(plugged(jack)==1)m.route(HP);
  }
  if(original==203&&m.path()==SPK&&plugged(jack)==0&&m.gain()!=203){
   if(!m.stereo("DAC Playback Volume",203,203))return;
  }
  if(unguard())clear();
 }
 bool eligible(){
  if(marker<0||plugged(jack)!=0||!local())return false;
  return owned?m.path()==HP:(m.path()==SPK&&m.nativeGain());
 }
 bool silence(){
  if(owned)return true;
  if(!eligible()||(original=m.gain())<0)return false;
  const char* profile=original==203?"203\n":"252\n";
  if(pwrite(marker,profile,4,0)!=4)return false;
  owned=true;
  if(m.route(HP)&&plugged(jack)==0)return true;
  restore();return false;
 }
 ~Gate(){for(int n=0;owned&&n<3;n++)restore();if(marker>=0)close(marker);}
};
struct LightChord {
 LightHold repeat;
 const char* file="/sys/class/backlight/backlight/brightness";
 int maximum=-1;
 int direction(int fd,bool& digital){
  unsigned char bits[KEY_MAX/8+1]={};
  if(fd<0||ioctl(fd,EVIOCGKEY(sizeof bits),bits)<0)return 0;
  auto down=[&](unsigned code){return (bits[code/8]&(1<<(code%8)))!=0;};
  if(!down(BTN_THUMBR)||down(BTN_THUMBL))return 0;
  if(down(BTN_DPAD_UP)||down(BTN_DPAD_DOWN)){
   digital=true;return int(down(BTN_DPAD_UP))-int(down(BTN_DPAD_DOWN));
  }
  input_absinfo a{};
  if(ioctl(fd,EVIOCGABS(ABS_Y),&a)<0||a.maximum<=a.minimum)return 0;
  int offset=2*a.value-a.minimum-a.maximum;
  return abs(offset)>(a.maximum-a.minimum)*55/100?(offset<0?1:-1):0;
 }
 void tick(int fd,Tick now){
  bool digital=false;int d=direction(fd,digital);
  if(!d){repeat.dir=0;return;}
  if(maximum<1)maximum=atoi(readText("/sys/class/backlight/backlight/max_brightness").c_str());
  int value=atoi(readText(file).c_str());
  int next=repeat.poll(now,d,digital,value,maximum);
  if(next>0&&direction(fd,digital)==d)std::ofstream(file)<<next<<'\n';
 }
};
void loop(bool game){
 Mixer m;
 if(m.fd<0)return;
 Gate gate(m);
 int vol=input("adc-keys"),pad=input("rk3562-joystick");
 LightChord brightness;
 LiveAudio::Receiver mailbox(game);
 Hold hold;
 Quiet quiet;
 Tick refresh=0,checkPath=0,hpSince=0;
 bool valid=false,swapped=false,checked=false,firstMute=true;
 int lastDb=0;
 double threshold=0;
 while(!quit){
  using namespace std::chrono;
  Tick now=duration_cast<milliseconds>(steady_clock::now().time_since_epoch()).count();
  LiveAudio::Values changes;
  if(game&&mailbox.poll(now,changes)){
   configure(changes.strength>0,changes.db,changes.wake,quietOutput(),changes.mode);
  }
  bool nativeRepeat=false,otherRepeat=false,up=false,down=false;
  const bool padPressed=pad>=0&&activity(pad,otherRepeat);
  brightness.tick(pad,now);
  const bool effect=cue.exchange(false);
  const bool expected=predictSound(game,wakeKeys,padPressed,effect)&&m.audible();
  if(vol>=0){
   if(activity(vol,nativeRepeat)){if(!game)volumeInput=true;hold=Hold{};hold.armed=true;}
   if(keys(vol,up,down)){
    if(!game&&(up||down))volumeInput=true;
    if(!hold.direction&&(up||down))swapped=access("/home/ark/.config/.SWAPVOLUMEBUTTONS",F_OK)==0;
    int amount=hold.poll(now,up,down,swapped,nativeRepeat);
    if(amount)m.step(amount,vol,up,down);
   }else hold=Hold{};
  }
  // A stale HP route can survive a killed utility or a Bluetooth exit.
  // Require two stable jack samples, leave actual headphones and HDMI alone.
  if(now>=checkPath){
   checkPath=now+350;
   if(gate.owned||plugged(gate.jack)!=0||m.path()!=HP||!local())hpSince=0;
   else if(!hpSince)hpSince=now;
   else if(now-hpSince>=300&&plugged(gate.jack)==0){
    if(m.route(SPK)&&plugged(gate.jack)==1)m.route(HP);
    hpSince=0;refresh=0;checkPath=now+2000;
   }
  }
  int level=db.load();
  if(lastDb!=level){lastDb=level;threshold=limit(level);}
  if(!enabled){valid=false;refresh=0;}
  else if(now>=refresh){
   valid=gate.eligible()&&audioOwner(game);
   if(!checked&&valid){
    fprintf(stderr,"Metal audio: %s source ready\n",game?"game":"menu");
    checked=true;
   }
   refresh=now+(valid?160:450);
  }
  Energy signal;
  const int mode=gateMode.load();
  bool ok=valid&&measure(signal,mode!=0);
  if(quiet.decide(now,ok,signal,threshold,expected,mode)&&gate.left<0){
   // Publish a pending close before the final cue check. Never play into a
   // switch in flight. A late cue is serviced on the next mixer poll.
   ampOff=true;
   if(!gate.owned&&!cue.load()&&(!audioOwner(game)||!gate.silence())){valid=false;refresh=now+1000;}
   if(firstMute&&gate.owned){fprintf(stderr,"Metal audio: amplifier idle\n");firstMute=false;}
  }else if(gate.owned)gate.restore();
  ampOff=gate.owned;
  std::this_thread::sleep_for(milliseconds(enabled||up||down||brightness.repeat.dir?20:35));
 }
 if(vol>=0)close(vol);
 if(pad>=0)close(pad);
}
}
void requestEffect(){if(enabled)cue=true;}
bool waitingForAmp(){return ampOff.load();}
bool quietOutput(){return quarterVolume.load();}
bool quietGame(){
 return quietOutput()&&!getenv("ALSA_CONFIG_PATH")&&local()&&
  access("/usr/lib/rg52-metal/quiet75.conf",R_OK)==0&&
  access("/usr/lib/rg52-metal/quarter.conf",R_OK)==0;
}
void configure(bool on,int value,bool keysEnabled,bool quarter,int mode){
 quarterVolume=quarter;
 gateMode=mode==1||mode==2?mode:0;
 wakeKeys=keysEnabled; db=std::max(-105,std::min(-30,value)); enabled=on;
}
void stop(){
 quit=true;
 if(worker.joinable())worker.join();
 cue=false; ampOff=false;
}
void start(bool game){
 string machine=readText("/home/ark/.config/.DEVICE");
 if(worker.joinable()||(machine!="RG52MINI"&&machine!="RG52MINI\n"))return;
 static const int cleanup=std::atexit(stop);
 (void)cleanup;
 quit=false;
 try{worker=std::thread(loop,game);}catch(...){fprintf(stderr,"Metal audio unavailable\n");}
}
}
#ifdef AUDIO_PROBE
int main(){
 using namespace MetalAudio;
 Mixer m;
 bool u=false,d=false;
 int vol=input("adc-keys"),pad=input("rk3562-joystick");
 Energy signal;
 snd_ctl_elem_value v{};
 bool master=m.ctl("Master",v);
 printf("jack=%d local=%d path=%d native=%d volumeKeys=%d pad=%d master=%ld dmix=%d ",
  plugged(jackFile()),local(),m.path(),m.nativeGain(),keys(vol,u,d),pad>=0,
  master?v.value.integer.value[0]:-1,measure(signal,true));
 printf("peak=%u owner=%d\n",signal.peak,audioOwner(true));
}
#endif
