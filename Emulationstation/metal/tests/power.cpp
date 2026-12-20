#include "../MetalPower.h"
#include <cassert>
int main(){
 using namespace MetalPower;
 assert(!wakeWindow("pre",1000,1999)&&wakeWindow("pre",1000,2000));
 assert(!wakeWindow("asleep",1000,2000)&&!wakeWindow("post",1000,2000));
 assert(!wakeWindow("pre",1000,500)&&!wakeWindow("pre",1000,31000));
 Gesture p;
 assert(p.event(0,2000)==None); // release following a forwarded key-down
 assert(p.event(1,10)==None&&p.event(0,2009)==Tap);
 assert(p.event(1,2400)==None&&p.event(2,3000)==None);
 assert(p.tick(4399)==None&&p.tick(4400)==Hold&&p.tick(6000)==None&&p.event(0,6080)==None);
 p.event(1,7000);assert(p.event(0,9000)==Hold);
 p.wake(10000);assert(p.event(1,10020)==None&&p.event(0,11300)==None);
 p.event(1,12000);p.wake(12200);assert(p.tick(15000)==None&&p.event(0,15100)==None);
 puts("PASS POWER 1999/2000, repeat, release, wake suppression");
}
