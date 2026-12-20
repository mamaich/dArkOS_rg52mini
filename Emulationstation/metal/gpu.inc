// GLES 1.1 cache of the immutable image layers produced by the prototype.
#include <GLES/gl.h>
#include <unordered_map>
#include <cstdint>
static bool acceleration=false;
static bool compositing=false;
struct SpriteDraw {
 JSValue owner;
 Layer* layer;
 float x,y,w,h,top,bottom,alpha,right;
};
struct CachedTexture { GLuint id; unsigned frame; size_t bytes; };
static std::vector<SpriteDraw> batch,overlay;
static bool overlayMotion=false;
static void clearOverlay(JSContext* c){
 for(auto& d:overlay)JS_FreeValue(c,d.owner);
 overlay.clear();overlayMotion=false;
}
static std::unordered_map<uint64_t,CachedTexture> resident;
static unsigned serial=0;
static size_t textureBytes=0;
static void clearBatch(JSContext* c){
 for(auto& d:batch)JS_FreeValue(c,d.owner);
 batch.clear();compositing=false;
}
static void releaseSprites(JSContext* c){
 if(c){clearBatch(c);clearOverlay(c);}
 for(auto t:resident)glDeleteTextures(1,&t.second.id);
 resident.clear();textureBytes=0;
}
static GLuint fetchTexture(Layer* p){
 auto it=resident.find(p->key);
 if(it!=resident.end()){it->second.frame=serial;return it->second.id;}
 if(!p->im&&p->surface)p->im=sk_surface_new_image_snapshot(p->surface);
 if(!p->im)return 0;
 int w=sk_image_get_width(p->im),h=sk_image_get_height(p->im);
 if(w<=0||h<=0||w>4096||h>4096)return 0;
 sk_imageinfo_t inf={nullptr,w,h,RGBA_8888_SK_COLORTYPE,PREMUL_SK_ALPHATYPE};
 std::vector<unsigned char> data(size_t(w)*h*4);
 if(!sk_image_read_pixels(p->im,&inf,data.data(),w*4,0,0,DISALLOW_SK_IMAGE_CACHING_HINT))return 0;
 GLuint id=0;glGenTextures(1,&id);glBindTexture(GL_TEXTURE_2D,id);
 glTexParameteri(GL_TEXTURE_2D,GL_TEXTURE_MIN_FILTER,GL_LINEAR);
 glTexParameteri(GL_TEXTURE_2D,GL_TEXTURE_MAG_FILTER,GL_LINEAR);
 glTexParameteri(GL_TEXTURE_2D,GL_TEXTURE_WRAP_S,GL_CLAMP_TO_EDGE);
 glTexParameteri(GL_TEXTURE_2D,GL_TEXTURE_WRAP_T,GL_CLAMP_TO_EDGE);
 glPixelStorei(GL_UNPACK_ALIGNMENT,1);
 glTexImage2D(GL_TEXTURE_2D,0,GL_RGBA,w,h,0,GL_RGBA,GL_UNSIGNED_BYTE,data.data());
 if(glGetError()!=GL_NO_ERROR){glDeleteTextures(1,&id);return 0;}
 resident[p->key]={id,serial,data.size()};textureBytes+=data.size();
 return id;
}
static bool compose(float width,float height,bool hud=false){
 if(!hud||!compositing)++serial;
 float sx=width/528.f,sy=height/297.f;
 glEnable(GL_TEXTURE_2D);glEnable(GL_BLEND);
 glTexEnvf(GL_TEXTURE_ENV,GL_TEXTURE_ENV_MODE,GL_MODULATE);
 glBlendFunc(GL_ONE,GL_ONE_MINUS_SRC_ALPHA);
 glEnableClientState(GL_VERTEX_ARRAY);glEnableClientState(GL_TEXTURE_COORD_ARRAY);
 glDisableClientState(GL_COLOR_ARRAY);
 bool ok=true;
 for(auto& d:(hud?overlay:batch)){
  GLuint id=fetchTexture(d.layer);
  if(!id){ok=false;break;}
  float x=d.x*sx,y=d.y*sy,r=(d.x+d.w)*sx,b=(d.y+d.h)*sy;
  GLfloat vertices[]={x,y,x,b,r,y,r,b},uv[]={0,d.top,0,d.bottom,d.right,d.top,d.right,d.bottom};
  glBindTexture(GL_TEXTURE_2D,id);
  glColor4f(d.alpha,d.alpha,d.alpha,d.alpha);
  glVertexPointer(2,GL_FLOAT,0,vertices);glTexCoordPointer(2,GL_FLOAT,0,uv);
  glDrawArrays(GL_TRIANGLE_STRIP,0,4);
 }
 glColor4f(1,1,1,1);glBindTexture(GL_TEXTURE_2D,0);
 glDisableClientState(GL_TEXTURE_COORD_ARRAY);glDisableClientState(GL_VERTEX_ARRAY);
 glDisable(GL_BLEND);glDisable(GL_TEXTURE_2D);
 for(auto it=resident.begin();it!=resident.end();){
  auto& v=it->second;
  if(v.frame!=serial&&(serial-v.frame>180||textureBytes>32u*1024*1024)){
   glDeleteTextures(1,&v.id);textureBytes-=v.bytes;it=resident.erase(it);
  }else ++it;
 }
 return ok;
}
