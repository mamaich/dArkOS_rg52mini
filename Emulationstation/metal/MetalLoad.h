#pragma once
#include <fstream>
#include <string>
#include <cstdio>

namespace MetalLoad {
// policy0 is shared by all four cores on the RG52 Mini. Leave the kernel's
// OPP table, thermal limits, GPU and DDR policies alone.
constexpr const char* path="/sys/devices/system/cpu/cpufreq/policy0/scaling_governor";
struct Policy {
 const char* node;
 std::string previous;
 bool enabled=false;
 explicit Policy(const char* file=path):node(file){}
 std::string read() const{
  std::string name;
  std::ifstream(node)>>name;
  return name;
 }
 bool write(const std::string& name){
  std::ofstream out(node);
  out<<name<<'\n';
  out.close();
  return out.good()&&read()==name;
 }
 bool apply(bool on){
  if(!on&&!enabled)return true;
  const auto current=read();
  if(current.empty())return false;
  if(on){
   if(current!="schedutil"){
    if(!write("schedutil"))return false;
    previous=current;
   }
  }else{
   // An external change takes precedence over our saved value.
   if(current=="schedutil"&&!previous.empty()&&!write(previous))return false;
   previous.clear();
  }
  enabled=on;
  return true;
 }
};
inline Policy& cpu(){static Policy control;return control;}

// dArkOS perfmax only accepts its own preset names. Apply just the CPU
// governor after it, before the emulator. No ROM/name substitutions here.
inline void prepare(std::string& command,bool enabled){
 if(!enabled)return;
 const std::string prefix="sudo perfmax %GOVERNOR% %ROM%;";
 if(command.compare(0,prefix.size(),prefix))return;
 command.insert(prefix.size(),std::string(" echo schedutil > ")+path+
  " || echo 'Metal: CPU governor unchanged' >&2;");
}
}
