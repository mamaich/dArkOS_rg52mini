// Opt-in adapter for the Metal port. No rendering hooks. Only supported
// emulator processes share their own display with the companion at startup.
#define _GNU_SOURCE
#include <dirent.h>
#include <errno.h>
#include <limits.h>
#include <signal.h>
#include <dlfcn.h>
#include <SDL_events.h>
#include <unistd.h>
#include <string.h>
static void return_home(void){
 // Ask the current game to exit via its normal event loop.
 char exe[PATH_MAX]={0};if(readlink("/proc/self/exe",exe,sizeof(exe)-1)<=0)return;
 if(strstr(exe,"/retroarch")||strstr(exe,"/retrorun")){
  struct sigaction action={};
  if(!sigaction(SIGINT,NULL,&action)&&action.sa_handler!=SIG_DFL&&action.sa_handler!=SIG_IGN){
   kill(getpid(),SIGINT);return;
  }
 }
 int (*push)(SDL_Event*)=(int(*)(SDL_Event*))dlsym(RTLD_DEFAULT,"SDL_PushEvent");
 // SDL3 ports (EasyPSP) copy 128 bytes. SDL2 uses the same quit type
 // at offset zero but a smaller union.
 if(push){
  union {SDL_Event event; unsigned char storage[128];} data;
  memset(&data,0,sizeof data);data.event.type=SDL_QUIT;push(&data.event);
 }
}
#include <unistd.h>
#include <stdlib.h>
#include <stdio.h>
#include <string.h>
#include <spawn.h>
#include <pthread.h>
#include <sys/wait.h>
#include <fcntl.h>
#include <limits.h>
static void trace(const char *msg,int n){
 int f=open("/home/ark/.config/rg52-metal/hud.log",O_WRONLY|O_APPEND|O_CLOEXEC|O_NOFOLLOW);
 if(f>=0){dprintf(f,"Metal game: %s %d\n",msg,n);close(f);}
}
static void* attach_display(void* ignored){
 (void)ignored;
 void* drm=dlopen("libdrm.so.2",RTLD_NOW|RTLD_LOCAL);
 int (*is_master)(int)=drm?(int(*)(int))dlsym(drm,"drmIsMaster"):0;
 if(!is_master){trace("no DRM API",0);return 0;}
 int seen=0;
 // Skip SDL device probing and transient DRM masters at startup.
 usleep(650000);
 for(int attempt=0;attempt<80;attempt++){
  usleep(200000);
  DIR *d=opendir("/proc/self/fd");if(!d)break;
  int fd=-1;
  struct dirent* e;
  while((e=readdir(d))){
   char name[64]={0};
   if(readlinkat(dirfd(d),e->d_name,name,sizeof(name)-1)<=0||strcmp(name,"/dev/dri/card0"))continue;
   int n=atoi(e->d_name);seen++;
   if(is_master(n)){fd=fcntl(n,F_DUPFD_CLOEXEC,10);break;}
  }
  closedir(d);
  if(fd<0)continue;
  trace("display ready",attempt);
  posix_spawn_file_actions_t io;
  if(posix_spawn_file_actions_init(&io)){close(fd);break;}
  int err=posix_spawn_file_actions_adddup2(&io,fd,3);
  if(!err)err=posix_spawn_file_actions_addclosefrom_np(&io,4);
  char owner[24];snprintf(owner,sizeof(owner),"%d",(int)getpid());
  char* args[]={"/usr/lib/rg52-metal/hud",owner,NULL};
  char* env[]={"PATH=/usr/bin:/bin","HOME=/home/ark","LANG=C.UTF-8",NULL};
  pid_t child=0;
  if(!err)err=posix_spawn(&child,args[0],&io,NULL,args,env);
  close(fd);posix_spawn_file_actions_destroy(&io);
  if(err)trace("helper spawn error",err);
  if(!err){
   int status=0;pid_t done;
   do{done=waitpid(child,&status,0);}while(done<0&&errno==EINTR);
   trace("helper status",done==child?status:-1);
   if(done==child&&WIFEXITED(status)&&WEXITSTATUS(status)==42)return_home();
   if(done==child&&WIFEXITED(status)&&WEXITSTATUS(status)==1&&attempt<6){usleep(350000);continue;}
  }
  dlclose(drm);return 0;
 }
 trace("timed out, DRM descriptors",seen);
 dlclose(drm);
 return 0;
}
__attribute__((constructor)) static void metal_game_start(void){
 if(geteuid()==0||geteuid()!=getuid())return;
 char exe[PATH_MAX]={0};if(readlink("/proc/self/exe",exe,sizeof(exe)-1)<=0)return;
 const char* known[]={"/opt/ppsspp/PPSSPPSDL","/opt/ppsspp-2021/PPSSPPSDL",
  "/opt/retroarch/bin/retroarch","/opt/retroarch-next/bin/retroarch","/opt/flycastsa/flycast",NULL};
 int index=9;
 for(int i=0;known[i];i++)if(!strcmp(known[i],exe))index=i;
 // Only Metal-launched titles, never shell wrappers or OS services.
 if(index!=9||!strncmp(exe,"/opt/",5)||!strncmp(exe,"/roms/",6)||
    !strncmp(exe,"/roms2/",7)||!strncmp(exe,"/usr/local/bin/retrorun",23)||
    dlsym(RTLD_DEFAULT,"SDL_PushEvent")||dlsym(RTLD_DEFAULT,"drmModeSetCrtc")){
  trace("emulator",index);
  pthread_t t;if(!pthread_create(&t,NULL,attach_display,NULL))pthread_detach(t);
  return;
 }
}
