#include <iostream>
#include "canvas.inc"
static JSValue host(JSContext* c,JSValueConst,int argc,JSValueConst* a){
 std::string action=asString(c,a[0]);
 if(action=="print"||action=="launch")fprintf(stderr,"%s: %s\n",action.c_str(),asString(c,a[1]).c_str());
 return JS_UNDEFINED;
}
int main(int argc,char** argv){
 bool ok=initJS("ui",host);
 std::string s;while(ok&&std::getline(std::cin,s)){
  if(s[0]=='@'){std::ofstream f("checks/"+s.substr(1)+".rgba",std::ios::binary);f.write((char*)screenPixels.data(),screenPixels.size());}
  else ok=evalJS(s);
 }
 shutdownJS();return ok?0:1;
}
