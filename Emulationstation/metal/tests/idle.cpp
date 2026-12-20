#include "../MetalIdle.h"
#include <cassert>
#include <cstdio>
struct Light {
 int value=110,maximum=255,writes=0;
 int get()const{return value;}
 bool set(int n){writes++;value=n;return true;}
};
int main(){
 using namespace MetalIdle;
 Policy p;
 for(int d:{0,1,5,10,20,30})for(int s:{0,1,5,10,20,30}){
  p.set(d,s);Timer t;Light l;
  const Time initial=0xfffff000u;t.start(initial);
  for(unsigned ms:{0u,59999u,60000u,299999u,300000u,599999u,600000u,1199999u,1200000u,1799999u,1800000u}){
   auto now=initial+ms;
   assert(t.sleepDue(now,p)==(s&&ms>=s*60000u));
   if(t.sleepDue(now,p))break;
   if(t.dimDue(now,p))t.dim(l);
   assert(l.value==((d&&ms>=d*60000u)?26:110));
   assert(t.logical(l.value)==110);
  }
  t.activity(initial+1800001,l);
  assert(l.value==110&&!t.dimmed()&&!t.sleepDue(initial+1800001,p));
 }
 p.set(5,10);
 Timer t;Light l;
 for(int raw:{0,1,2,12,25,26,27,110,255}){
  l.value=raw;l.writes=0;t.dim(l);
  assert(l.value==std::min(raw,26));
  assert(t.activity(50,l)==(raw>26));assert(l.value==raw);
  assert(l.writes==(raw>26?2:0));
 }
 t.dim(l);l.value=56;t.activity(100,l);assert(l.value==56);
 t.dim(l);l.value=0;t.activity(200,l);assert(l.value==0);
 l.value=26;t.activity(201,l);assert(l.value==56);
 p.set(-1,999);assert(p.dim==300000&&p.sleep==600000);
 for(Time n=0;n<2000000;n+=500){t.start(n);assert(!t.sleepDue(n+500,p));}
 puts("PASS 36 idle timer pairs, clock wrap, activity, restore, low and manual brightness");
}
