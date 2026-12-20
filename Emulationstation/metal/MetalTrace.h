#pragma once
#include <chrono>
#include <cstdio>
// Steady clock survives SDL_Quit. Game paths and command lines are not logged.
namespace MetalTrace {
 using Clock=std::chrono::steady_clock;
 struct Trace { bool active=false,returned=false; Clock::time_point last; };
 inline Trace& state(){static Trace value;return value;}
 inline void mark(const char* label){
  auto& v=state();if(!v.active)return;
  auto t=Clock::now();
  fprintf(stderr,"Metal handoff +%lld ms %s\n",(long long)std::chrono::duration_cast<std::chrono::milliseconds>(t-v.last).count(),label);
  fflush(stderr);v.last=t;
 }
 inline void begin(){
  auto& v=state();v.active=true;v.returned=false;v.last=Clock::now();mark("launch requested");
 }
 inline void presented(){
  auto& v=state();if(!v.returned)return;
  mark("first swap complete");v.returned=v.active=false;
 }
}
