#pragma once
#include <algorithm>
#include <cstdint>
#include <fstream>

// Only the launcher owns these timers. No change to es_settings.cfg or logind.
namespace MetalIdle {
using Time=uint32_t;
struct Policy {
 Time dim=300000, sleep=600000;
 static Time delay(int minutes,int fallback){
  switch(minutes){case 0:case 1:case 5:case 10:case 20:case 30:return minutes*60000u;}
  return fallback*60000u;
 }
 void set(int low,int suspend){dim=delay(low,5);sleep=delay(suspend,10);}
};
struct Timer {
 Time last=0;
 int original=-1,temporary=-1;
 bool attempted=false;
 bool dimmed()const{return original>0;}
 void start(Time now){last=now;attempted=false;}
 bool sleepDue(Time now,const Policy& p)const{return p.sleep&&now-last>=p.sleep;}
 bool dimDue(Time now,const Policy& p)const{return !attempted&&!dimmed()&&p.dim&&now-last>=p.dim;}
 int logical(int actual)const{return dimmed()&&actual==temporary?original:actual;}
 template<class Light> void dim(Light& light){
  attempted=true;
  const int from=light.get(),max=light.maximum;
  const int low=std::max(1,(max+5)/10);
  if(max<=0||from<=low||from>max)return;
  if(light.set(low)){original=from;temporary=low;}
 }
 template<class Light> bool activity(Time now,Light& light){
  start(now);
  if(!dimmed())return false;
  // A manual adjustment or a screen blanked by the system takes priority.
  const int current=light.get();
  if(current==temporary)light.set(original);
  if(current<=0)return false;
  original=temporary=-1;
  return true;
 }
};
}
