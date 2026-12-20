// Match dArkOS GuiTools: only regular .sh files inside /opt/system, no symlinks.
static void findTools(const string& prefix,unsigned depth){
 if(depth>8)return;
 const string root="/opt/system/";
 auto dir=opendir((root+prefix).c_str());if(!dir)return;
 while(auto e=readdir(dir)){
  string name=e->d_name;
  if(name.empty()||name[0]=='.')continue;
  const string key=prefix+name,path=root+key;
  struct stat st;
  if(lstat(path.c_str(),&st))continue;
  if(S_ISDIR(st.st_mode))findTools(key+"/",depth+1);
  if(S_ISREG(st.st_mode)&&name.size()>3&&name.substr(name.size()-3)==".sh"&&access(path.c_str(),R_OK)==0)
   utilities["script/"+key]=path;
 }
 closedir(dir);
}
static bool reloadTools(){
 utilities.clear();findTools("",0);
 auto global=JS_GetGlobalObject(ctx),paths=JS_NewArray(ctx),flags=JS_NewObject(ctx);
 unsigned i=0;
 for(const auto& item:utilities){
  auto name=item.first.substr(7);
  JS_SetPropertyUint32(ctx,paths,i++,JS_NewString(ctx,name.c_str()));
 }
 if(acceleration){
  auto settings=Settings::getInstance();
  const bool clock=settings->getBool("DrawClock");
  string battery=settings->getBool("ShowBatteryIndicator")?settings->getString("ShowBattery"):"";
  JS_SetPropertyStr(ctx,flags,"clock",JS_NewBool(ctx,clock));
  textField(flags,"battery",battery);
  auto hidden=JS_NewArray(ctx);
  std::istringstream input(settings->getString("HiddenSystems"));string id;unsigned n=0;
  while(std::getline(input,id,';'))if(!id.empty())JS_SetPropertyUint32(ctx,hidden,n++,JS_NewString(ctx,id.c_str()));
  JS_SetPropertyStr(ctx,flags,"hidden",hidden);
  fprintf(stderr,"Metal: options %u, clock %s, battery %s, hidden %u\n",i,clock?"on":"off",battery.empty()?"off":battery.c_str(),n);
 }
 JS_SetPropertyStr(ctx,global,"osFiles",paths);JS_SetPropertyStr(ctx,global,"osFlags",flags);JS_FreeValue(ctx,global);
 return evalJS("systemTools(osFiles,osFlags);osFiles=osFlags=undefined");
}
