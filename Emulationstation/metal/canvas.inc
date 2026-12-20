// Narrow Canvas2D adapter for RG52.html. All drawing remains offscreen until present.
#include <quickjs.h>
#include <sk_canvas.h>
#include <sk_font.h>
#include <sk_paint.h>
#include <sk_shader.h>
#include <sk_maskfilter.h>
#include <sk_surface.h>
#include <sk_image.h>
#include <sk_typeface.h>
#include <sk_path.h>
#include <sk_data.h>
#include <vector>
#include <algorithm>
#include <string>
#include <cstdlib>
#include <cstdio>
#include <fstream>
#include <sstream>
#include <cmath>
#include <memory>
#include <cstring>
#include <sys/stat.h>
using std::string;
static JSClassID targetID;
static std::vector<unsigned char> screenPixels(1280*720*4);
static sk_typeface_t* fonts[4]={};
static string root;
static unsigned long long nextLayer=0;
struct Layer {
 unsigned long long key=++nextLayer;
 sk_surface_t* surface=nullptr;
 sk_image_t* im=nullptr;
 sk_canvas_t* cv=nullptr;
 ~Layer(){if(im)sk_image_unref(im);if(surface)sk_surface_unref(surface);}
};
#ifdef METAL_GLES
#include "gpu.inc"
#endif
static void dispose(JSRuntime*,JSValue v){delete (Layer*)JS_GetOpaque(v,targetID);}
static string asString(JSContext* c,JSValue v){
 const char* s=JS_ToCString(c,v);if(!s)return {};
 string r(s);JS_FreeCString(c,s);return r;
}
static JSValue draw(JSContext* c,JSValueConst,int argc,JSValueConst* a){
 auto num=[&](int i)->float{double d=0;if(i<argc)JS_ToFloat64(c,&d,a[i]);return float(d);};
 auto uintAt=[&](int i){uint32_t u=0;if(i<argc)JS_ToUint32(c,&u,a[i]);return u;};
 auto layer=[&](int i){return i<argc?(Layer*)JS_GetOpaque(a[i],targetID):nullptr;};
 int op=num(0);
 if(op==19||op==20){
  // Snapshot the root raster only, never a texture or any game image.
  // Two slots total 7.04 MiB. A failed allocation only disables reuse.
  struct Snapshot {string key;std::unique_ptr<unsigned char[]> pixels;};
  static Snapshot slots[2];
  unsigned index=uintAt(1);
  if(index>=2||argc<3)return JS_FALSE;
  auto &slot=slots[index];auto key=asString(c,a[2]);
  if(op==19){
   if(!slot.pixels||slot.key!=key)return JS_FALSE;
   memcpy(screenPixels.data(),slot.pixels.get(),screenPixels.size());
  }else{
   if(!slot.pixels)slot.pixels.reset(new(std::nothrow) unsigned char[screenPixels.size()]);
   if(!slot.pixels)return JS_FALSE;
   memcpy(slot.pixels.get(),screenPixels.data(),screenPixels.size());slot.key=key;
  }
  return JS_TRUE;
 }
 if(op==21){
  for(int y=0;y<720;y++){
   auto row=screenPixels.data()+y*1280*4;
   // Replicate an interior 8-pixel span; avoid the anti-aliased edge.
   memcpy(row,row+32,32);
   for(int n=16;n<1280;n*=2)memcpy(row+n*4,row,std::min(n,1280-n)*4);
  }
  return JS_UNDEFINED;
 }
 if(op==15){
#ifdef METAL_GLES
  if(!batch.empty()||compositing)clearBatch(c);
  compositing=acceleration&&num(1)>0;
  return JS_NewBool(c,compositing);
#else
  return JS_FALSE;
#endif
 }
 if(op==17){
#ifdef METAL_GLES
  clearOverlay(c);overlayMotion=num(1)>0;return JS_TRUE;
#else
  return JS_FALSE;
#endif
 }
#ifdef METAL_GLES
 if(op==16||op==18){
  auto p=layer(1);if(p&&num(6)>0&&num(4)>0&&num(5)>0)
   (op==16?batch:overlay).push_back({JS_DupValue(c,a[1]),p,num(2),num(3),num(4),num(5),num(7),num(8),num(6),op==18?num(9):1.f});
  return JS_UNDEFINED;
 }
#endif
 if(op==0||op==1){
  std::unique_ptr<Layer> p(new Layer);
  int w=0,h=0;
  if(op==0){
   w=num(1);h=num(2);bool screen=num(3);
   if(w<1||h<1||w>2560||h>1440||(screen&&(w!=1280||h!=720)))return JS_ThrowRangeError(c,"bad surface");
   sk_imageinfo_t info={nullptr,w,h,RGBA_8888_SK_COLORTYPE,PREMUL_SK_ALPHATYPE};
   p->surface=screen?sk_surface_new_raster_direct(&info,screenPixels.data(),w*4,nullptr,nullptr,nullptr):sk_surface_new_raster(&info,0,nullptr);
   if(!p->surface)return JS_ThrowOutOfMemory(c);
   p->cv=sk_surface_get_canvas(p->surface);
  }else{
   auto path=asString(c,a[1]);struct stat st;
   if(path.find("media/")==0&&path.find("..")==string::npos)path=root+"/"+path;
   if(stat(path.c_str(),&st)==0&&S_ISREG(st.st_mode)&&st.st_size<16777216){
    auto d=sk_data_new_from_file(path.c_str());
    if(d){p->im=sk_image_new_from_encoded(d);sk_data_unref(d);}
    if(p->im){w=sk_image_get_width(p->im);h=sk_image_get_height(p->im);
     if(w>4096||h>4096){sk_image_unref(p->im);p->im=nullptr;w=h=0;}}
   }
  }
  JSValue o=JS_NewObjectClass(c,targetID);if(JS_IsException(o))return o;
  JS_SetOpaque(o,p.release());JS_SetPropertyStr(c,o,"w",JS_NewInt32(c,w));JS_SetPropertyStr(c,o,"h",JS_NewInt32(c,h));return o;
 }
 auto t=layer(1);if(!t||!t->cv)return JS_ThrowTypeError(c,"no canvas");
 auto cv=t->cv;
 auto rect=[&](int i){return sk_rect_t{num(i),num(i+1),num(i)+num(i+2),num(i+1)+num(i+3)};};
 if(op==2)sk_canvas_save(cv);
 else if(op==3)sk_canvas_restore(cv);
 else if(op==4)sk_canvas_translate(cv,num(2),num(3));
 else if(op==5)sk_canvas_scale(cv,num(2),num(3));
 else if(op==6)sk_canvas_rotate_radians(cv,num(2));
 else if(op==7||op==8){
  sk_matrix_t m={num(2),num(4),num(6),num(3),num(5),num(7),0,0,1};
  if(op==7)sk_canvas_set_matrix(cv,&m);else sk_canvas_concat(cv,&m);
 }else if(op==9){auto r=rect(2);sk_canvas_clip_rect_with_operation(cv,&r,INTERSECT_SK_CLIPOP,false);}
 else if(op==14){auto p=sk_path_new();if(sk_path_parse_svg_string(p,asString(c,a[2]).c_str()))sk_canvas_clip_path_with_operation(cv,p,INTERSECT_SK_CLIPOP,true);sk_path_delete(p);}
 else if(op==10){
  auto p=layer(2);if(!p)return JS_UNDEFINED;
  if(!p->im&&p->surface)p->im=sk_surface_new_image_snapshot(p->surface);
  if(p->im){
   auto r=rect(3);auto paint=sk_paint_new();sk_paint_set_filter_quality(paint,LOW_SK_FILTER_QUALITY);
   sk_paint_set_color(paint,(uint32_t(std::round(255*num(7)))<<24)|0xffffff);
   sk_canvas_draw_image_rect(cv,p->im,nullptr,&r,paint);sk_paint_delete(paint);
  }
 }else if(op==11||op==12){
  string str=asString(c,a[2]);float size=num(3);
  auto font=sk_font_new_with_values(fonts[std::min(uintAt(4),3u)],size,1,0);
  sk_font_set_linear_metrics(font,true);sk_font_set_subpixel(font,true);sk_font_set_hinting(font,NONE_SK_FONT_HINTING);
  float w=sk_font_measure_text(font,str.data(),str.size(),UTF8_SK_TEXT_ENCODING,nullptr,nullptr);
  if(op==12&&w>0){
   auto paint=sk_paint_new();sk_paint_set_color(paint,uintAt(5));sk_paint_set_antialias(paint,true);
   sk_canvas_save(cv);sk_canvas_translate(cv,num(6),num(7));sk_canvas_scale(cv,std::min(1.f,num(8)/w),1);
   sk_canvas_draw_simple_text(cv,str.data(),str.size(),UTF8_SK_TEXT_ENCODING,-w*num(9),size*.35f,font,paint);
   sk_canvas_restore(cv);sk_paint_delete(paint);
  }
  sk_font_delete(font);return JS_NewFloat64(c,w);
 }else if(op==13){
  // args: surface, path, stroke width, colour, blur, offset, round cap, gradient type and stops
  auto p=sk_path_new();auto s=asString(c,a[2]);
  if(!sk_path_parse_svg_string(p,s.c_str())){sk_path_delete(p);return JS_ThrowTypeError(c,"path %.80s",s.c_str());}
  auto paint=sk_paint_new();sk_paint_set_antialias(paint,true);sk_paint_set_color(paint,uintAt(4));
  if(num(3)>0){
   sk_paint_set_style(paint,STROKE_SK_PAINT_STYLE);sk_paint_set_stroke_width(paint,num(3));
   if(num(7)){sk_paint_set_stroke_cap(paint,ROUND_SK_STROKE_CAP);sk_paint_set_stroke_join(paint,ROUND_SK_STROKE_JOIN);}
  }
  if(num(5)>0){
   auto f=sk_maskfilter_new_blur_with_flags(NORMAL_SK_BLUR_STYLE,num(5)*.5f,false);
   sk_paint_set_maskfilter(paint,f);if(f)sk_maskfilter_unref(f);
  }
  if(argc>16&&num(8)){
   sk_point_t pts[2]={{num(9),num(10)},{num(11),num(12)}};
   std::vector<sk_color_t> colors;std::vector<float> pos;
   for(int i=13;i+1<argc;i+=2){pos.push_back(num(i));colors.push_back(uintAt(i+1));}
   auto shader=num(8)==1?sk_shader_new_linear_gradient(pts,colors.data(),pos.data(),colors.size(),CLAMP_SK_SHADER_TILEMODE,nullptr):
    sk_shader_new_radial_gradient(pts,num(11),colors.data(),pos.data(),colors.size(),CLAMP_SK_SHADER_TILEMODE,nullptr);
   sk_paint_set_shader(paint,shader);if(shader)sk_shader_unref(shader);
  }
  if(num(6)){sk_canvas_save(cv);sk_canvas_translate(cv,0,num(6));}
  sk_canvas_draw_path(cv,p,paint);
  if(num(6))sk_canvas_restore(cv);
  sk_path_delete(p);sk_paint_delete(paint);
 }
 return JS_UNDEFINED;
}
static JSRuntime* rt=nullptr;
static JSContext* ctx=nullptr;
static string readFile(string path){std::ifstream f(path);std::ostringstream s;s<<f.rdbuf();return s.str();}
static bool evalJS(const string& code){
 auto v=JS_Eval(ctx,code.c_str(),code.size(),"rg52.js",JS_EVAL_TYPE_GLOBAL);
 if(JS_IsException(v)){
  auto e=JS_GetException(ctx),s=JS_GetPropertyStr(ctx,e,"stack");
  fprintf(stderr,"RG52 %s\n%s\n",asString(ctx,e).c_str(),asString(ctx,s).c_str());
  JS_FreeValue(ctx,s);JS_FreeValue(ctx,e);return false;
 }
 JS_FreeValue(ctx,v);return true;
}
static void shutdownJS(){
 if(ctx){JS_FreeContext(ctx);JS_FreeRuntime(rt);ctx=nullptr;rt=nullptr;}
 for(auto& f:fonts){if(f)sk_typeface_unref(f);f=nullptr;}
}
static bool initJS(const string& dir,JSCFunction* callback){
 root=dir;
 for(int k=0;k<4;k++){
  fonts[k]=sk_typeface_create_from_file((dir+"/media/font"+std::to_string(k)+".ttf").c_str(),0);
  if(!fonts[k])return false;
 }
 rt=JS_NewRuntime();JS_SetMemoryLimit(rt,192*1024*1024);JS_SetMaxStackSize(rt,1024*1024);
 ctx=JS_NewContext(rt);JS_NewClassID(&targetID);JSClassDef cl={};cl.class_name="Surface";cl.finalizer=dispose;
 JS_NewClass(rt,targetID,&cl);
 auto global=JS_GetGlobalObject(ctx);
 JS_SetPropertyStr(ctx,global,"_draw",JS_NewCFunction(ctx,draw,"_draw",1));
 JS_SetPropertyStr(ctx,global,"_host",JS_NewCFunction(ctx,callback,"_host",1));
 JS_FreeValue(ctx,global);
 auto code=readFile(dir+"/interface.js");
 return !code.empty()&&evalJS(code);
}
