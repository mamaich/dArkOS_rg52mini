#pragma once
#include <fstream>
#include <string>
namespace MetalMemory {
// Used physical memory in KiB. MemAvailable includes reclaimable caches.
inline int used(std::istream& in){
 long long total=-1,available=-1;
 std::string name,unit;
 while(in>>name){
  if(name=="MemTotal:"||name=="MemAvailable:"){
   long long value;
   if(!(in>>value>>unit)||unit!="kB"||value<0)return -1;
   (name=="MemTotal:"?total:available)=value;
   if(total>=0&&available>=0)break;
  }
  std::getline(in,unit);
 }
 return total>0&&total<=2147483647&&available>=0&&available<=total?int(total-available):-1;
}
inline int used(){std::ifstream input("/proc/meminfo");return used(input);}
}
