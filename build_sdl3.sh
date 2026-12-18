#!/bin/bash
#
# Build SDL3 itself (libsdl-org/SDL at a release tag) with our patches in sdl3/
# and install it into /usr: libSDL3.so.0 in /usr/lib/aarch64-linux-gnu, the
# headers in /usr/include/SDL3, the cmake and pkg-config files. Programs that
# want SDL3 (PortMaster ports, PPSSPP 2.0, Hypseus 3) find it there.
#
# The SDL3-on-SDL2 shim (build_sdl3shim.sh, /opt/sdl3-shim) stays as it is:
# ARMSX2 is built against it and finds it first through its RPATH. Moving
# ARMSX2 to the real SDL3 is a change of its own, to be measured.
#
# Our patches carry what our SDL2 has (sdl2.sh's 0001-0007 and build_sdl2.sh's
# rotation and scaled modes), ported to SDL3's code:
#   0001 KMSDRM atomic commits off unless SDL_KMSDRM_ATOMIC=1 (SDL3 3.4 has them
#        on by default; the RGA turn is in the legacy page-flip path, as in SDL2)
#   0002 vsync always on, a GLES2 context by default (sdl2 0001-egl)
#   0003 the mouse cursor hidden until the program shows it (sdl2 0002)
#   0004 the connector and its mode from /var/run/drmConn and /var/run/drmMode
#        (sdl2 0003 and 0005: HDMI, finishing_touches-rk3562.sh)
#   0005 the evdev keyboard's fatal-signal handler chains the program's own
#        handler (sdl2 0007)
#   0006 touch as an ordinary mouse (sdl2 0004; the RG52 Mini has no touch
#        panel, a USB one would use it)
#   0007 the portrait DSI panel shown as a landscape display, each frame turned
#        onto it by the RGA (sdl2-patch-0004-odroidgoa-kmsdrm in our root)
#   0008 scaled fullscreen modes 960x540 ... 640x360 on that panel, 4:3 ones
#        with bars (sdl2-patch-0008); SDL_KMSDRM_SCALED_MODES=0 turns them off
# Not carried: the cursor rotation (sdl2-patch-0005-odroidgoa-rotate-cursor).
# The RK3562's VOP2 gives the panel's video port no cursor plane, so
# drmModeSetCursor fails with ENXIO and there is no hardware cursor to turn,
# with SDL2 as well. Nor sdl2.sh's older SDL_gamecontroller.c (mappings with
# a crc: matched to pads with another CRC): SDL3 maps the built-in pad by itself
# exactly as our SDL2 does.
# Vulkan programs are turned by VK_LAYER_DARKOS_rotate (build_vkrotate.sh), not
# by SDL.
#
# It runs late in the build, after the emulators, so that no recipe before it
# finds an SDL3 in /usr that it was not built against until now.
#
# RK3562-only, 64-bit only.

if [ "$CHIPSET" != "rk3562" ]; then
    return 0
fi

SDL3_TAG="release-3.4.22"
SDL3_REMOTE="https://github.com/libsdl-org/SDL.git"
SDL3_SRC="Arkbuild/home/ark/sdl3-real"
SDL3_DIR="/home/ark/sdl3-real"

if [ ! -d "Arkbuild_package_cache/${CHIPSET}" ]; then
  mkdir -p "Arkbuild_package_cache/${CHIPSET}"
fi

# The cache key: this recipe (it holds the tag) and our patches.
SDL3_RECIPE_SHA=$(cat build_sdl3.sh sdl3/sdl3-patch-*.patch 2>/dev/null | sha1sum | awk '{print $1}')
if [ -f "Arkbuild_package_cache/${CHIPSET}/sdl3.tar.gz" ] && \
   [ "$(cat Arkbuild_package_cache/${CHIPSET}/sdl3.commit 2>/dev/null)" == "${SDL3_RECIPE_SHA}" ]; then
    # The tarball holds the installed files only, relative to the root.
    sudo tar -xvzpf "Arkbuild_package_cache/${CHIPSET}/sdl3.tar.gz" -C Arkbuild/
fi

if [ ! -f "Arkbuild/usr/lib/aarch64-linux-gnu/libSDL3.so.0" ]; then
    sudo rm -rf "${SDL3_SRC}"
    sudo mkdir -p "$(dirname "${SDL3_SRC}")"
    sudo git clone --depth 1 -b "${SDL3_TAG}" "${SDL3_REMOTE}" "${SDL3_SRC}"
    verify_action
    for p in sdl3/sdl3-patch-*.patch; do
        echo "Applying ${p}..."
        sudo patch -d "${SDL3_SRC}" -Np1 --no-backup-if-mismatch < "${p}"
        verify_action
    done
    # SDL takes its revision string from git, which would not see the patches.
    SDL3_REV="SDL-${SDL3_TAG}-darkos-${SDL3_RECIPE_SHA:0:8}"
    call_chroot "set -e &&
        cd ${SDL3_DIR} &&
        rm -rf build stage &&
        mkdir build &&
        cd build &&
        cmake .. \
            -DCMAKE_BUILD_TYPE=Release \
            -DSDL_REVISION=${SDL3_REV} \
            -DCMAKE_INSTALL_PREFIX=/usr \
            -DCMAKE_INSTALL_LIBDIR=lib/aarch64-linux-gnu \
            -DCMAKE_C_FLAGS='-mcpu=cortex-a53' \
            -DSDL_SHARED=ON -DSDL_STATIC=OFF -DSDL_TESTS=OFF -DSDL_TEST_LIBRARY=OFF \
            -DSDL_X11=OFF -DSDL_WAYLAND=OFF -DSDL_OPENGL=OFF -DSDL_OPENGLES=ON -DSDL_VULKAN=ON \
            -DSDL_KMSDRM=ON -DSDL_KMSDRM_SHARED=ON -DSDL_OFFSCREEN=ON -DSDL_DUMMYVIDEO=ON \
            -DSDL_ALSA=ON -DSDL_ALSA_SHARED=ON -DSDL_PULSEAUDIO=OFF -DSDL_PIPEWIRE=OFF \
            -DSDL_JACK=OFF -DSDL_SNDIO=OFF -DSDL_DISKAUDIO=OFF -DSDL_DUMMYAUDIO=ON \
            -DSDL_DBUS=OFF -DSDL_IBUS=OFF -DSDL_LIBURING=OFF \
            -DSDL_RPATH=OFF -DSDL_HIDAPI_LIBUSB=OFF -DSDL_UNIX_CONSOLE_BUILD=ON &&
        make -j\$(nproc) &&
        make install DESTDIR=${SDL3_DIR}/stage &&
        strip ${SDL3_DIR}/stage/usr/lib/aarch64-linux-gnu/libSDL3.so.0.*
    "
    verify_action
    if [ -f "${SDL3_SRC}/stage/usr/lib/aarch64-linux-gnu/libSDL3.so.0" ]; then
        sudo rm -f "Arkbuild_package_cache/${CHIPSET}/sdl3.tar.gz" "Arkbuild_package_cache/${CHIPSET}/sdl3.commit"
        sudo tar -czpf "Arkbuild_package_cache/${CHIPSET}/sdl3.tar.gz" -C "${SDL3_SRC}/stage" usr
        echo "${SDL3_RECIPE_SHA}" | sudo tee "Arkbuild_package_cache/${CHIPSET}/sdl3.commit" > /dev/null
        sudo tar -xzpf "Arkbuild_package_cache/${CHIPSET}/sdl3.tar.gz" -C Arkbuild/
    else
        echo "WARNING: SDL3 was not built; programs that need SDL3 will not start."
    fi
    sudo rm -rf "${SDL3_SRC}"
fi

call_chroot "chown -R root:root /usr/include/SDL3 /usr/lib/aarch64-linux-gnu/cmake/SDL3 2>/dev/null; ldconfig"
