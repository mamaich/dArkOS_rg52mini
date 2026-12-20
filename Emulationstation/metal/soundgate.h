#pragma once
#include <algorithm>
#include <cmath>
#include <cstdint>

namespace MetalAudio {
void start(bool game);
void stop();
void configure(bool enabled,int db,bool wakeKeys,bool quarter,int mode);
bool quietOutput();
bool quietGame();
bool takeVolumeActivity();
inline void reduceSamples(int16_t* samples,int count){
 for(int i=0;i<count;++i)samples[i]/=4;
}
void requestEffect();
bool waitingForAmp();
inline bool predictSound(bool game,bool wakeKeys,bool padPressed,bool effect){
 return game?(wakeKeys&&padPressed):effect;
}

using Tick=int64_t;
// Button state is sampled independently of emulator event mappings. The
// native ogage action, when present, gets the first D-pad step.
struct LightHold {
 int dir=0,base=-1;
 Tick due=0;
 bool first=false;
 int poll(Tick now,int direction,bool digital,int value,int max){
  if(!direction||value<1||max<2){dir=0;return -1;}
  if(direction!=dir){
   dir=direction;base=value;first=digital;due=now+(digital?145:325);
   if(digital)return -1;
  }else if(now<due)return -1;
  else if(first){
   first=false;due=now+180;
   if(value!=base)return -1;
  }else due=now+90;
  int step=std::max(1,(max+25)/50);
  int target=std::max(2,std::min(max,value+dir*step));
  return value==target?-1:target;
 }
};
struct Hold {
 int direction=0;
 bool armed=false;
 Tick due=0;
 int poll(Tick now,bool up,bool down,bool swapped,bool nativeRepeat=false){
  if(!up&&!down){direction=0;armed=true;return 0;}
  int d=(up?1:-1)*(swapped?-1:1);
  if(up==down||nativeRepeat||(direction&&direction!=d))armed=false;
  if(!armed)return 0;
  if(!direction){direction=d;due=now+550;}
  if(now<due)return 0;
  due=now+85; // never catch up missed steps
  return direction*2;
 }
 static bool pair(long& percent,long& raw,int amount){
  if(percent<0||percent>100||raw<0||raw>255||!amount)return false;
  percent=std::max(0L,std::min(100L,percent+(amount>0?1:-1)));
  const long target=(percent*255+50)/100;
  // Bound upward changes after a previously desynchronised session.
  raw=amount>0?std::min(raw+3,std::max(raw,target)):std::min(adjust(raw,-2),target);
  return true;
 }
 static long adjust(long v,int step){return std::max(0L,std::min(255L,v+step));}
};
inline double limit(int db){
 return 32768.0*std::pow(10.,std::max(-105,std::min(-30,db))/20.);
}
// Measure one 4096-frame dmix window without copying any audio. Use the
// louder channel so a hard-panned sound counts as much as a centred one.
struct Energy {
 unsigned peak=0;
 double power=0;
 void read(const volatile int32_t* pcm,bool adaptive){
  uint64_t sums[2]={};
  peak=0;
  for(int i=0;i<8192;++i){
   const int32_t v=pcm[i];
   const unsigned magnitude=v<0?0u-unsigned(v):unsigned(v);
   peak=std::max(peak,magnitude);
   if(adaptive){
    const unsigned bounded=std::min(32768u,magnitude);
    sums[i&1]+=bounded*bounded;
   }
  }
  power=std::max(sums[0],sums[1])/4096.0;
 }
};
struct Quiet {
 Tick until=0,first=-1,last=-1;
 int current=-1;
 bool sustained=false;
 bool decide(Tick now,bool valid,const Energy& signal,double threshold,bool expected,int mode){
  if(current!=mode||!valid){
   // Switching modes in silence must not wake a closed amplifier.
   const bool asleep=until&&now>=until;
   current=mode;
   first=last=-1;sustained=false;
   until=valid&&asleep?now:0;
  }
  if(mode==0)return mute(now,valid,signal.peak,threshold,expected);
  const bool fast=mode==2;
  const Tick shortHold=fast?180:300,longHold=fast?500:1000;
  if(!valid){until=0;return false;}
  if(!until)until=now+shortHold;
  // Hysteresis only while tracking an audible passage. Compare squared
  // RMS values to avoid a square root on every poll.
  const double level=threshold*(fast?2.:1.)*((last>=0&&now-last<=100)?.8:1.);
  const bool audible=signal.peak>=level*2||signal.power>=level*level;
  if(audible){
   // Adjacent scans overlap by ~73 ms. Count elapsed time, not scans.
   if(last<0||now-last>100){
    first=now;
    sustained=last>=0&&now-last<=(fast?400:750);
   }
   if(now-first>=160)sustained=true;
   last=now;
   until=std::max(until,now+(sustained?longHold:shortHold));
  }
  // Button prediction and requested shutter cues never need a long tail.
  if(expected)until=std::max(until,now+shortHold);
  return now>=until;
 }
 bool mute(Tick now,bool valid,unsigned peak,double threshold,bool expected){
  if(!valid||expected||peak>=threshold||!until)until=now+2200;
  return now>=until;
 }
};
}
