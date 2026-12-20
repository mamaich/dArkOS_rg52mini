#pragma once
#include <cstdio>
#include <cstring>
#include <string>
#include <unistd.h>
#include <fcntl.h>
#include <sys/inotify.h>

// Small, atomic mailbox. Only the HUD writes it. The launcher folds it
// into the current profile on return (or after a shutdown) before clearing.
namespace LiveAudio {
constexpr const char* dir="/home/ark/.config/rg52-metal";
inline std::string path(){return std::string(dir)+"/hud-audio.json";}
struct Values{
 int strength=0,mode=0,wake=0,sound=0,db=-90,lights=0;
 bool parse(const std::string& raw){
  int used=0;
  return raw.size()<=64&&std::sscanf(raw.c_str(),"[%3d,%2d,%2d,%2d,%4d,%2d]%n",
   &strength,&mode,&wake,&sound,&db,&lights,&used)==6&&size_t(used)==raw.size()&&
   strength>=0&&strength<=10&&mode>=0&&mode<=2&&(wake==0||wake==1)&&
   (sound==0||sound==1)&&db>=-105&&db<=-30&&(lights==0||lights==1);
 }
};
inline std::string load(){
 char data[65];
 int fd=open(path().c_str(),O_RDONLY|O_CLOEXEC|O_NOFOLLOW|O_NONBLOCK);
 if(fd<0)return {};
 auto n=read(fd,data,sizeof data);close(fd);
 if(n<1||n>64)return {};
 std::string raw(data,n);
 Values v;return v.parse(raw)?raw:std::string();
}
inline bool publish(const std::string& raw){
 Values v;
 if(!v.parse(raw))return false;
 auto tmp=path()+".new";
 int fd=open(tmp.c_str(),O_WRONLY|O_CREAT|O_TRUNC|O_CLOEXEC|O_NOFOLLOW,0600);
 if(fd<0)return false;
 bool ok=write(fd,raw.data(),raw.size())==ssize_t(raw.size());
 return close(fd)==0&&ok&&rename(tmp.c_str(),path().c_str())==0;
}
struct Receiver{
 int fd=-1;
 long long next=0;
 explicit Receiver(bool game){
  if(!game)return;
  fd=inotify_init1(IN_NONBLOCK|IN_CLOEXEC);
  if(fd>=0&&inotify_add_watch(fd,dir,IN_MOVED_TO)<0){close(fd);fd=-1;}
 }
 ~Receiver(){if(fd>=0)close(fd);}
 bool poll(long long now,Values& v){
  alignas(inotify_event) char events[2048];
  bool dirty=false;
  if(fd>=0){
   auto len=read(fd,events,sizeof events);
   for(int i=0;i<len;){
    auto* e=reinterpret_cast<inotify_event*>(events+i);
    if((e->mask&IN_Q_OVERFLOW)||(e->len&&!std::strcmp(e->name,"hud-audio.json")))dirty=true;
    i+=sizeof(*e)+e->len;
   }
  }
  if(!dirty&&now<next)return false;
  next=now+(fd<0?100:3000);
  return v.parse(load());
 }
};
}
