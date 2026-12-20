// Use only SDL's existing DRM fd, and only the active internal DSI connector.
// Never acquire DRM master, change modes or touch HDMI.
#include <sys/ioctl.h>
#include <drm/drm.h>
#include <fcntl.h>
namespace Panel {
static const char* const names[]={"brightness","contrast","saturation","hue"};
struct State {
 int fd=-1;
 uint32_t connector=0,ids[4]={};
 int values[4]={-1,-1,-1,-1};
};
static State readPanel(){
 State result;
 DIR* files=opendir("/proc/self/fd");
 if(!files)return result;
 while(auto e=readdir(files)){
  char *end=nullptr;
  int fd=int(strtol(e->d_name,&end,10));
  if(!end||*end||fd<0)continue;
  char path[80]={};
  if(readlinkat(dirfd(files),e->d_name,path,sizeof(path)-1)<=0||strcmp(path,"/dev/dri/card0"))continue;
  drm_mode_card_res res={};
  uint32_t connectors[16]={};
  res.count_connectors=16;res.connector_id_ptr=uintptr_t(connectors);
  if(ioctl(fd,DRM_IOCTL_MODE_GETRESOURCES,&res)<0||res.count_connectors>16)continue;
  for(unsigned i=0;i<res.count_connectors;i++){
   drm_mode_get_connector con={};
   con.connector_id=connectors[i];
   drm_mode_modeinfo mode={};
   con.count_modes=1;con.modes_ptr=uintptr_t(&mode);
   uint32_t props[128]={};uint64_t vals[128]={};
   con.count_props=128;con.props_ptr=uintptr_t(props);con.prop_values_ptr=uintptr_t(vals);
   if(ioctl(fd,DRM_IOCTL_MODE_GETCONNECTOR,&con)<0||con.count_props>128||
      con.connector_type!=DRM_MODE_CONNECTOR_DSI||con.connection!=1||!con.encoder_id)continue;
   result.fd=fd;result.connector=con.connector_id;
   for(unsigned p=0;p<con.count_props;p++){
    drm_mode_get_property prop={};uint64_t range[2]={};
    prop.prop_id=props[p];prop.count_values=2;prop.values_ptr=uintptr_t(range);
    if(ioctl(fd,DRM_IOCTL_MODE_GETPROPERTY,&prop)<0||!(prop.flags&DRM_MODE_PROP_RANGE)||
       prop.flags&DRM_MODE_PROP_IMMUTABLE||prop.count_values!=2||range[0]!=0||range[1]!=100||vals[p]>100)continue;
    for(int k=0;k<4;k++)if(!strcmp(prop.name,names[k])){
     result.ids[k]=props[p];result.values[k]=int(vals[p]);
    }
   }
   closedir(files);return result;
  }
 }
 closedir(files);return result;
}
static int backlight(bool write,int value){
 const char* base="/sys/class/backlight/backlight/brightness";
 int max=readNumber("/sys/class/backlight/backlight/max_brightness");
 int v=readNumber(base);
 if(max<2||v<0||v>max)return -1;
 if(write){
  int target=std::max(2,(max*std::max(1,std::min(100,value))+50)/100);
  std::ofstream out(base);out<<target<<'\n';out.close();
  if(!out)return -1;
  v=readNumber(base);if(v<0)return -1;
 }
 return (v*100+max/2)/max;
}
static string config;
static void persist(const State& s){
 if(config.empty())return;
 for(auto v:s.values)if(v<0||v>100)return;
 auto tmp=config+".new";
 std::ofstream out(tmp);
 for(auto v:s.values)out<<v<<' ';
 out<<'\n';out.flush();out.close();
 if(!out||rename(tmp.c_str(),config.c_str())!=0)fprintf(stderr,"Metal panel: save failed\n");
}
static bool set(const State& s,int k,int value){
 if(k<0||k>=4||s.fd<0||!s.ids[k]||value<0||value>100)return false;
 drm_mode_connector_set_property prop={};
 prop.connector_id=s.connector;prop.prop_id=s.ids[k];prop.value=value;
 return ioctl(s.fd,DRM_IOCTL_MODE_SETPROPERTY,&prop)==0;
}
static void restore(const string& base){
 config=base+"/panel.cfg";
 auto s=readPanel();
 if(s.fd<0)return;
 int target[4];std::ifstream in(config);
 if(!in){persist(s);return;}
 for(int& v:target)if(!(in>>v)||v<0||v>100)return;
 for(int k=0;k<4;k++)if(target[k]!=s.values[k]&&!set(s,k,target[k]))
  fprintf(stderr,"Metal panel: restore %s failed\n",names[k]);
 s=readPanel();
 fprintf(stderr,"Metal panel: DSI %u, %d %d %d %d\n",s.connector,s.values[0],s.values[1],s.values[2],s.values[3]);
}
static JSValue handle(JSContext* c,int argc,JSValueConst* a){
 int index=-1,value=-1;bool ok=true;
 if(argc==3){
  if(JS_ToInt32(c,&index,a[1])||JS_ToInt32(c,&value,a[2])||index<0||index>4||value<0||value>100)
   return JS_UNDEFINED;
 }
 auto state=readPanel();
 if(index>0){
  int k=index-1;
  ok=set(state,k,value);
  if(ok){state=readPanel();ok=state.values[k]==value;}
  if(ok)persist(state);
  if(!ok)fprintf(stderr,"Metal panel: %s update unavailable\n",names[k]);
 }
 int light=backlight(index==0,value);
 auto reply=JS_NewArray(c);
 JS_SetPropertyUint32(c,reply,0,JS_NewInt32(c,light));
 for(int k=0;k<4;k++)JS_SetPropertyUint32(c,reply,k+1,JS_NewInt32(c,state.values[k]));
 JS_SetPropertyUint32(c,reply,5,JS_NewBool(c,ok&&(index!=0||light>=0)));
 return reply;
}
}
