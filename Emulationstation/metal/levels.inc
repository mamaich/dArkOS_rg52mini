// Brightness chord on the built-in controller. dArkOS ogage owns volume
// buttons and R3+D-pad, but not the left analog axis.
struct BrightnessKeys {
 int device=-1,repeat=0,source=-1;
 unsigned due=0;
 bool active()const{return device>=0;}
 void clear(){*this=BrightnessKeys();}
 int tick(unsigned time){
  if(!repeat||int(time-due)<0)return 0;
  due=time+105;return repeat;
 }
 bool input(InputConfig* cfg,Input in,unsigned time,bool ogage,int& step,bool& pulse){
  if(in.device<0)return false;
  if(cfg->isMappedTo("rightthumb",in)||cfg->isMappedTo("r3",in)){
   if(in.value){if(!active()){clear();device=in.device;}}
   else if(device==in.device)clear();
   return true;
  }
  if(in.device!=device)return false;
  bool stick=cfg->isMappedTo("leftanalogup",in)||cfg->isMappedTo("leftanalogdown",in);
  bool pad=cfg->isMappedTo("up",in)||cfg->isMappedTo("down",in);
  if(stick||pad){
   int id=int(in.type)*65536+in.id;
   if(!in.value){if(source==id){repeat=0;source=-1;}return true;}
   int dir=(cfg->isMappedTo("up",in)||cfg->isMappedTo("leftanalogup",in))?1:-1;
   source=id;repeat=0; pulse=true;
   if(stick||!ogage){step=dir;repeat=dir;due=time+335;}
   return true;
  }
  // Suppress diagonals and movement of the stick being pressed.
  return cfg->isMappedLike("up",in)||cfg->isMappedLike("down",in)||
         cfg->isMappedLike("left",in)||cfg->isMappedLike("right",in);
 }
};
static int readNumber(const char* file){
 int n=-1;std::ifstream s(file);return s>>n?n:-1;
}
static int lightTarget(int value,int limit,int step){
 return std::max(2,std::min(limit,value+step*std::max(1,(limit+25)/50)));
}
struct Levels {
 const char* file="/sys/class/backlight/backlight/brightness";
 int maximum=readNumber("/sys/class/backlight/backlight/max_brightness");
 int sound=-1,light=-1;
 bool pulse=false,reported=false;
 unsigned next=0;
 void adjust(int step){
  int value=readNumber(file);
  if(value<1||maximum<2||value>maximum)return;
  int target=lightTarget(value,maximum,step);
  if(target!=value){
   std::ofstream out(file);out<<target<<'\n';out.close();
   if(!out&&!reported){fprintf(stderr,"Metal: cannot set backlight\n");reported=true;}
  }
  pulse=true;
 }
 int get()const{return readNumber(file);}
 bool set(int value){
  if(value<1||value>maximum)return false;
  std::ofstream out(file);out<<value<<'\n';out.close();next=0;
  if(!out)fprintf(stderr,"Metal idle: backlight write failed\n");
  return bool(out);
 }
 void sample(unsigned time,const MetalIdle::Timer& timer){
  if(!pulse&&next&&int(time-next)<0)return;
  next=time+40;
  // Don't animate the volume/brightness meter for automatic dimming.
  int value=timer.logical(get());
  light=(maximum>0&&value>=0&&value<=maximum)?(value*100+maximum/2)/maximum:-1;
  sound=VolumeControl::getInstance()->getVolume();
 }
};
// Run with --metal-check. No hardware writes or simulated OS input.
static bool checkKeys(){
 BrightnessKeys keys;
 InputConfig pad(0,"rk3562-joystick","1900a4dd726b333536322d6a6f797300");
 auto event=[](int id,int v){return Input(0,id<2?TYPE_AXIS:TYPE_BUTTON,id,v,true);};
 pad.mapInput("rightthumb",event(12,1));pad.mapInput("up",event(13,1));pad.mapInput("down",event(14,1));
 pad.mapInput("leftanalogup",event(1,-1));pad.mapInput("leftanalogdown",event(1,1));
 pad.mapInput("leftanalogleft",event(0,-1));
 int step=0;bool pulse=false;
 auto press=[&](int id,int v,bool daemon=true){
  pulse=false;step=0;return keys.input(&pad,event(id,v),100,daemon,step,pulse);
 };
 if(press(13,1)||press(1,-1)||!press(12,1))return false;
 if(!press(13,1)||!pulse||step||keys.tick(500)||!press(13,0))return false;
 if(!press(14,1)||!pulse||step||!press(14,0))return false;
 if(!press(1,-1)||step!=1||!press(0,-1)||step||keys.tick(434)||keys.tick(435)!=1)return false;
 if(!press(1,0)||keys.tick(600)||!press(1,1)||step!=-1)return false;
 if(!press(12,0)||keys.tick(700)||press(1,0)||press(14,1))return false;
 if(!press(12,1)||!press(14,1,false)||step!=-1||!press(14,0)||keys.tick(900))return false;
 return lightTarget(2,255,-1)==2&&lightTarget(254,255,1)==255&&lightTarget(207,255,-1)==202;
}
