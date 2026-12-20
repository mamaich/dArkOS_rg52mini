"""Run the actual selection and rollback code in a private filesystem with ES UI doubles."""
from pathlib import Path
import tempfile
import subprocess
import shutil
src = Path(__file__).resolve().parents[1]
with tempfile.TemporaryDirectory(dir='.') as tmp:
    root = Path(tmp).resolve()
    shutil.copyfile(src/'MetalBridge.h', root/'MetalBridge.h')
    code=(src/'MetalHost.cpp').read_text()
    code='\n'.join(line for line in code.splitlines() if not line.startswith('#include "'))
    for absolute, relative in [('/home/ark/.config/rg52-metal','state'),('/roms/disable-metal','disable'),
        ('/usr/lib/rg52-metal/metal.so','plugin'),('/usr/share/rg52-metal/ui/interface.js','ui')]:
        code=code.replace(absolute,relative)
    prelude=r'''
#include "MetalBridge.h"
#include <cassert>
#include <vector>
#include <map>
#include <fstream>
struct Window;
struct GuiComponent { virtual ~GuiComponent(){} };
struct ViewController:GuiComponent {
 static ViewController* get(){static ViewController v;return &v;}
 void goToStart(bool){}
};
struct Window{
 GuiComponent* top=ViewController::get();
 GuiComponent* peekGui(){return top;}
 void pushGui(GuiComponent* g){top=g;}
};
struct GuiMenu:GuiComponent {explicit GuiMenu(Window*){}};
struct Vector2f {Vector2f(int,int){}};
struct SystemData{
 static std::vector<SystemData*> sSystemVector;
 void setSystemViewMode(std::string,Vector2f){}
};
std::vector<SystemData*> SystemData::sSystemVector;
struct ThemeData {static std::map<std::string,int> getThemeSets(){return {{"A",1},{"B",2}};}};
struct Settings{
 static Settings* getInstance(){static Settings s;return &s;}
 bool kid=false;
 bool getBool(std::string){return kid;}
 std::map<std::string,std::string> strings;
 auto& getStringMap(){return strings;}
 std::string getString(std::string name){return strings[name];}
 void setString(std::string k,std::string v){strings[k]=v;}
 void saveFile(){}
};
struct UIModeController{
 static UIModeController* getInstance(){static UIModeController ui;return &ui;}
 bool full=true;
 bool isUIModeFull(){return full;}
};
struct Scripting{static void fireEvent(std::string,std::string,std::string){}};
enum class QuitMode{RESTART};
int restarts=0;
void quitES(QuitMode){++restarts;}
'''
    suite=r'''
static GuiComponent* current=nullptr;
static bool menu=false;
struct Fake:GuiComponent {~Fake(){current=nullptr;}};
const MetalAPI ui={
 [](Window*){current=new Fake;return current;},
 [](){return current;}, nullptr,nullptr,
 [](){bool r=menu;menu=false;return r;}, [](){},nullptr,nullptr,nullptr,nullptr
};
int main(){
 using namespace MetalHost;
 Window w;
 auto p=Settings::getInstance();
 p->strings={{"ThemeSet","A"},{"subset.palette","saved"},{"ThemeRegionName","eu"}};
 const auto before=p->strings;
 std::ofstream("ui")<<"js";std::ofstream("plugin")<<"test";
 p->kid=true;assert(!MetalHost::select(true));p->kid=false;
 UIModeController::getInstance()->full=false;assert(!available());
 UIModeController::getInstance()->full=true;
 for(int i=0;i<20;i++){
  assert(MetalHost::select(true));assert(exists(enabled));
  restarting=false;api=&ui;
  start(&w);assert(visible(&w)&&exists(starting));
  presented(&w);assert(exists(running)&&!exists(starting));
  menu=true;update(&w);assert(!visible(&w)&&inMenu);
  delete w.top;w.top=ViewController::get();update(&w);assert(visible(&w));presented(&w);
  assert(!chooseTheme("deleted"));
  assert(chooseTheme("A")&&!exists(enabled)&&p->strings==before);
  delete w.top;w.top=ViewController::get();api=nullptr;restarting=false;
 }
 assert(restarts==40);
 api=&ui;assert(chooseTheme("B"));assert(p->strings["ThemeSet"]=="B"&&p->strings["subset.palette"].empty());
 restarting=false;api=nullptr;
 mark(enabled);mark(starting);start(&w);assert(!exists(enabled)&&!exists(starting));
 mark(enabled);mark("disable");start(&w);assert(!exists(enabled)&&!available());unlink("disable");
 mark(enabled);unlink("plugin");start(&w);assert(!exists(enabled)&&!available());
 puts("PASS 20 modeled round trips, standard menu, unchanged subsets, unavailable theme, restrictions, disable flag, failed start");
}
'''
    (root/'host.cpp').write_text(prelude+code+suite)
    subprocess.run(['g++','-std=c++14','host.cpp','-ldl','-o','test'],cwd=root,check=True)
    subprocess.run(['./test'],cwd=root,check=True)
