#!/bin/bash
# Called by build_emulationstation-rk3562.sh on a cache miss.
stage_metal() {
    local src=Emulationstation/metal cache="Arkbuild_package_cache/${CHIPSET}/metal"
    local dst=Arkbuild/home/ark/es-metal
    python3 "$src/prepare.py" "$cache" || return 1
    sudo mkdir -p "$dst" || return 1
    sudo cp -a "$src/." "$dst/" || return 1
    sudo cp -a "$cache/deps" "$dst/" || return 1
    sudo cp "$src/es-0012-metal.patch" Arkbuild/home/ark/es-patches/ || return 1
    sudo python3 "$dst/sounds.py" || return 1
}

install_metal() {
    local es=Arkbuild/home/ark/EmulationStation-fcamod
    local lib=Arkbuild/usr/lib/rg52-metal share=Arkbuild/usr/share/rg52-metal
    sudo mkdir -p "$lib/lib/aarch64-linux-gnu" "$share" || return 1
    sudo install -m 755 "$es/hud" "$lib/hud" || return 1
    sudo install -m 644 "$es/metal.so" "$es/metal/deps/libSkiaSharp.so.88.1.0" "$lib/" || return 1
    sudo install -m 644 "$es/metal/"{options.py,game-launch.py,lights.py,powerlight.py,session.sh,quarter.conf,quiet75.conf} "$lib/" || return 1
    sudo install -m 644 "$es/libmetalgame.so" "$lib/lib/aarch64-linux-gnu/" || return 1
    sudo cp -a "$es/metal/ui" "$es/metal/deps/licenses" "$share/" || return 1
    if [[ "$BUILD_ARMHF" == y ]]; then
        # The image's 32-bit chroot has a native ARM compiler. Only the small
        # adapter needs this ABI. Its SDL event goes to the running emulator.
        if [[ ! -d Arkbuild32 ]]; then setup_arkbuild32 || return 1; fi
        sudo mkdir -p Arkbuild32/home/ark/metal-armhf "$lib/lib/arm-linux-gnueabihf" || return 1
        sudo cp "$es/metal/metalgame.c" Arkbuild32/home/ark/metal-armhf/ || return 1
        call_chroot32 "cd /home/ark/metal-armhf &&
          if [ ! -f /usr/include/SDL2/SDL_events.h ]; then
            apt-get download libsdl2-dev &&
            dpkg -x libsdl2-dev_*.deb sys || exit 1
          fi &&
          gcc -I/usr/include/SDL2 -Isys/usr/include/SDL2 -Isys/usr/include/arm-linux-gnueabihf -O2 -shared -fPIC metalgame.c -ldl -pthread -o libmetalgame.so" || return 1
        sudo install -m 644 Arkbuild32/home/ark/metal-armhf/libmetalgame.so "$lib/lib/arm-linux-gnueabihf/" || return 1
    fi
    call_chroot "cd /usr/bin/emulationstation &&
       ./emulationstation --metal-check /usr/share/rg52-metal/ui" || return 1
    sudo rm -rf Arkbuild/home/ark/es-metal
}
