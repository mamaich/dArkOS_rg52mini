#pragma once
#include <string>
class Window;
class GuiComponent;

// Built from the very same ES source and toolchain. Never load a theme path.
// Bump the entry point when this table or the ES ABI changes.
struct MetalAPI {
    GuiComponent* (*create)(Window*);
    GuiComponent* (*screen)();
    bool (*moving)();
    bool (*idle)();
    bool (*takeMenuRequest)();
    void (*presented)();
    void (*prepare)(std::string&, const std::string&);
    void (*gameStart)();
    void (*gameEnd)();
    int (*check)(const char*);
};
namespace MetalHost {
    extern const MetalAPI* api;
    bool available();
    bool active();
    bool visible(Window* window);
    bool select(bool metal);
    bool chooseTheme(const std::string& theme);
    void start(Window* window);
    void update(Window* window);
    void presented(Window* window);
    int check(const char* directory);
    const char* const id = "/builtin/rg52-metal";
}
