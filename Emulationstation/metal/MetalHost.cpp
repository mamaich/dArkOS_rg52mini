#include "MetalBridge.h"
#include "Window.h"
#include "ThemeData.h"
#include "Settings.h"
#include "SystemData.h"
#include "Scripting.h"
#include "platform.h"
#include "guis/GuiMenu.h"
#include "views/ViewController.h"
#include "views/UIModeController.h"
#include <cstdio>
#include <cerrno>
#include <dlfcn.h>
#include <unistd.h>
#include <sys/stat.h>
#include <fcntl.h>

namespace MetalHost {
const MetalAPI* api = nullptr;
static bool inMenu = false, restarting = false, firstFrame = false;
static const char* const dir = "/home/ark/.config/rg52-metal";
static const std::string enabled = std::string(dir) + "/enabled";
static const std::string starting = std::string(dir) + "/starting";
static const std::string running = std::string(dir) + "/running";
static const char* const library = "/usr/lib/rg52-metal/metal.so";
static bool exists(const std::string& path) { return access(path.c_str(), F_OK) == 0; }
static bool mark(const std::string& path) {
    if (mkdir(dir,0700) && errno != EEXIST) return false;
    int fd = open(path.c_str(), O_WRONLY|O_CREAT|O_CLOEXEC|O_NOFOLLOW,0600);
    if (fd < 0) return false;
    close(fd);
    return true;
}

bool available() {
    return !exists("/roms/disable-metal") && exists(library) &&
           exists("/usr/share/rg52-metal/ui/interface.js") &&
           !Settings::getInstance()->getBool("ForceKid") &&
           UIModeController::getInstance()->isUIModeFull();
}
bool active() { return api && !restarting; }
bool visible(Window* w) { return api && api->screen() && api->screen() == w->peekGui(); }

bool select(bool metal) {
    if (restarting) return false;
    if (metal) {
        if (!available() || !mark(enabled)) return false;
    } else if (unlink(enabled.c_str()) && errno != ENOENT) return false;
    restarting = true;
    quitES(QuitMode::RESTART);
    return true;
}

// Only a different XML theme should reset the theme-specific settings.
bool chooseTheme(const std::string& theme) {
    if (!active()) return false;
    auto themes = ThemeData::getThemeSets();
    if (!themes.count(theme)) return false;
    auto settings = Settings::getInstance();
    const auto previous = settings->getString("ThemeSet");
    if (!select(false)) return false;
    if (previous != theme) {
        settings->setString("ThemeSet", theme);
        for (auto key : {"ThemeRegionName","ThemeColorSet","ThemeIconSet","ThemeMenu",
                         "ThemeSystemView","ThemeGamelistView","GamelistViewStyle","DefaultGridSize"})
            settings->setString(key, "");
        for (const auto& entry : settings->getStringMap())
            if (entry.first.compare(0,7,"subset.") == 0) settings->setString(entry.first,"");
        for (auto sys : SystemData::sSystemVector) sys->setSystemViewMode("automatic", Vector2f(0,0));
        settings->saveFile();
        Scripting::fireEvent("theme-changed",theme,previous);
    }
    return true;
}

static const MetalAPI* load(const char* file) {
    // Keep the handle for the lifetime of ES. Switching modes restarts ES.
    // A mismatched library can start a worker in its constructor before
    // dlsym rejects the ABI. Close the handle but keep its code mapped
    // until process exit so a late worker cannot run in unmapped memory.
    void* lib = dlopen(file, RTLD_NOW | RTLD_LOCAL | RTLD_NODELETE);
    if (!lib) { fprintf(stderr,"Metal unavailable: %s\n",dlerror()); return nullptr; }
    auto entry = reinterpret_cast<const MetalAPI*(*)()>(dlsym(lib,"rg52_metal_v1"));
    if (!entry) { fprintf(stderr,"Metal: incompatible module\n"); dlclose(lib); return nullptr; }
    const auto module = entry();
    if (!module || !module->create || !module->screen || !module->check ||
        !module->moving || !module->idle || !module->presented ||
        !module->takeMenuRequest || !module->prepare || !module->gameStart || !module->gameEnd) {
        dlclose(lib);
        return nullptr;
    }
    return module;
}
int check(const char* resources) {
    auto probe = load(library);
    return probe ? probe->check(resources) : 1;
}
static void fallback() {
    unlink(enabled.c_str());
    unlink(starting.c_str());
    unlink(running.c_str());
    api = nullptr;
    firstFrame = inMenu = false;
    fprintf(stderr,"Metal disabled, using the previous XML theme\n");
}
static void open(Window* w) {
    if (!mark(starting)) { fallback(); return; }
    if (!api) api = load(library);
    if (!api) { fallback(); return; }
    auto screen = api->create(w);
    if (!screen) { fallback(); return; }
    w->pushGui(screen);
    firstFrame = true;
}
void start(Window* w) {
    ViewController::get()->goToStart(true);
    if (!exists(enabled)) return;
    if (!available() || exists(starting)) { fallback(); return; }
    open(w);
}

void update(Window* w) {
    if (!active()) return;
    if (visible(w) && api->takeMenuRequest()) {
        // GuiMenu can rebuild the entire library. Drop all old FileData pointers.
        inMenu = true;
        delete w->peekGui();
        w->pushGui(new GuiMenu(w));
    } else if (inMenu && w->peekGui() == ViewController::get()) {
        inMenu = false;
        if (available()) open(w); else fallback();
    }
}

void presented(Window* w) {
    if (!visible(w)) return;
    api->presented();
    if (firstFrame) {
        firstFrame = false;
        if (rename(starting.c_str(), running.c_str()) != 0) select(false);
    }
}
}
