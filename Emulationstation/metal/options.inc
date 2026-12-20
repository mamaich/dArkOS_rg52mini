// One child per request. No terminal, shell command, or credentials in argv.
struct MetalOptions {
 int fd=-1;
 pid_t pid=-1;
 string buffer;
 bool sendLine(string data){
  data+='\n';
  return fd>=0&&data.size()<=4096&&send(fd,data.data(),data.size(),MSG_NOSIGNAL|MSG_DONTWAIT)==ssize_t(data.size());
 }
 void finish(){
  if(fd>=0)close(fd);
  fd=-1;buffer.clear();
  if(pid>0){int rc;while(waitpid(pid,&rc,0)<0&&errno==EINTR){}}
  pid=-1;
 }
 bool start(const string& req){
  if(fd>=0)return false;
  int p[2];
  if(socketpair(AF_UNIX,SOCK_STREAM|SOCK_CLOEXEC,0,p))return false;
  string script="/usr/lib/rg52-metal/options.py";
  char exe[]="/usr/bin/python3",opt[]="-I";
  char* args[]={exe,opt,const_cast<char*>(script.c_str()),nullptr};
  posix_spawn_file_actions_t io;
  if(posix_spawn_file_actions_init(&io)){close(p[0]);close(p[1]);return false;}
  int rc=posix_spawn_file_actions_adddup2(&io,p[1],0)||
         posix_spawn_file_actions_adddup2(&io,p[1],1)||
         posix_spawn_file_actions_addopen(&io,2,"/dev/null",O_WRONLY,0)||
         posix_spawn(&pid,exe,&io,nullptr,args,environ);
  posix_spawn_file_actions_destroy(&io);
  close(p[1]);fd=p[0];
  if(rc||!sendLine(req)){finish();return false;}
  return true;
 }
 JSValue poll(JSContext* c){
  if(fd<0)return JS_UNDEFINED;
  char data[8192];
  for(int i=0;i<32;++i){
   auto end=buffer.find('\n');
   if(end!=string::npos){
    auto r=JS_NewStringLen(c,buffer.data(),end);
    buffer.erase(0,end+1);return r;
   }
   ssize_t got=recv(fd,data,sizeof(data),MSG_DONTWAIT);
   if(got<0&&(errno==EAGAIN||errno==EINTR))return JS_UNDEFINED;
   if(got<=0||buffer.size()>262144){finish();return JS_NewString(c,"{}");}
   buffer.append(data,got);
  }
  return JS_UNDEFINED;
 }
 ~MetalOptions(){if(fd>=0)close(fd);}
};
static MetalOptions metalOptions;
static JSValue emulatorSettings(JSContext* c){
 auto prefs=JS_NewObject(c);
 for(auto s:SystemData::sSystemVector){
  if(!s->isGameSystem()||s->isCollection())continue;
  const auto id=s->getName();
  auto a=JS_NewArray(c);
  JS_SetPropertyUint32(c,a,0,JS_NewString(c,Settings::getInstance()->getString(id+".emulator").c_str()));
  JS_SetPropertyUint32(c,a,1,JS_NewString(c,Settings::getInstance()->getString(id+".core").c_str()));
  JS_SetPropertyStr(c,prefs,id.c_str(),a);
 }
 return prefs;
}
static JSValue emulatorChoices(JSContext* c,const string& sys,const string& emu,const string& core){
 auto result=JS_NewArray(c);
 unsigned n=0;
 for(auto s:SystemData::sSystemVector){
  if(!s->isGameSystem()||s->isCollection())continue;
  auto env=s->getSystemEnvData();
  const string id=s->getName();
  if(!env||env->mEmulators.empty()||(!sys.empty()&&sys!=id))continue;
  auto settings=Settings::getInstance();

  auto entry=[&](const string& e,const string& k){
   if(!sys.empty()){
    if(e!=emu||k!=core)return;
    settings->setString(id+".emulator",e);
    settings->setString(id+".core",k);
    settings->saveFile();
   }
   auto a=JS_NewArray(c);
   JS_SetPropertyUint32(c,a,0,JS_NewString(c,id.c_str()));
   JS_SetPropertyUint32(c,a,1,JS_NewString(c,e.c_str()));
   JS_SetPropertyUint32(c,a,2,JS_NewString(c,k.c_str()));
   JS_SetPropertyUint32(c,result,n++,a);
  };
  entry("","");
  for(auto& e:env->mEmulators){
   if(e.mCores.empty())entry(e.mName,"");
   for(auto& k:e.mCores)entry(e.mName,k);
  }
 }
 return result;
}
