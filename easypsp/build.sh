#!/bin/bash
# Called in the arm64 chroot, after build_sdl3.sh has installed SDL3.
set -eu
cd "$(dirname "$0")"
stage="$PWD/stage/opt/easypsp"
mkdir -p "$stage/lib"
flags="-mcpu=cortex-a53 -I/usr/include/libdrm"
jobs=${EASYPSP_JOBS:-$(nproc)}

# The release tarball includes SDL3_ttf. Keep it private to the emulator.
cmake -S SDL3_ttf -B ttf -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_C_FLAGS="$flags" -DCMAKE_INSTALL_PREFIX="$PWD/deps" -DCMAKE_INSTALL_LIBDIR=lib \
    -DBUILD_SHARED_LIBS=ON -DSDLTTF_VENDORED=OFF -DSDLTTF_HARFBUZZ=OFF \
    -DSDLTTF_PLUTOSVG=OFF -DSDLTTF_SAMPLES=OFF
cmake --build ttf -j "$jobs"
cmake --install ttf
cp -L deps/lib/libSDL3_ttf.so.0 "$stage/lib/"

# Source archives have no .git directory from which to get the version.
mkdir -p build
cat > build/git-version.cpp <<'EOF'
const char *PPSSPP_GIT_VERSION = "v2.0-2-g52d7685-EasyPSP-0.0.5-RG52";
#define PPSSPP_GIT_VERSION_NO_UPDATE 1
EOF
cmake -S source -B build -DCMAKE_BUILD_TYPE=Release -DCMAKE_PREFIX_PATH="$PWD/deps" \
    -DCMAKE_C_FLAGS="$flags" -DCMAKE_CXX_FLAGS="$flags" -DCMAKE_SKIP_RPATH=ON \
    -DCMAKE_DISABLE_FIND_PACKAGE_Fontconfig=ON -DCMAKE_DISABLE_FIND_PACKAGE_ZLIB=ON \
    -DARM64=ON -DUSING_EGL=OFF -DUSING_GLES2=ON -DPPSSPP_NO_X11=ON \
    -DUSING_X11_VULKAN=OFF -DUSE_WAYLAND_WSI=OFF -DUSE_VULKAN_DISPLAY_KHR=ON \
    -DVULKAN=ON -DHEADLESS=OFF -DUNITTEST=OFF -DATLAS_TOOL=OFF \
    -DUSE_FFMPEG=ON -DUSE_SYSTEM_FFMPEG=OFF -DUSE_DISCORD=OFF -DUSE_MINIUPNPC=OFF \
    -DUSE_SYSTEM_LIBPNG=OFF -DUSE_SYSTEM_ZSTD=OFF -DUSE_SYSTEM_LIBZIP=OFF \
    -DUSE_SYSTEM_SNAPPY=OFF -DUSE_SYSTEM_FREETYPE=OFF -DUSE_SYSTEM_LIBCHDR=OFF
defs=build/CMakeFiles/PPSSPPSDL.dir/flags.make
grep -q VK_USE_PLATFORM_DISPLAY_KHR "$defs"
if grep -q HTTPS_NOT_AVAILABLE "$defs"; then
    echo "EasyPSP needs libcurl for aspect ratio patches" >&2
    exit 1
fi
cmake --build build --target PPSSPPSDL -j "$jobs"
install -m 755 build/PPSSPPSDL "$stage/"
strip "$stage/PPSSPPSDL" "$stage/lib/libSDL3_ttf.so.0"
cp -R build/assets "$stage/"
rm -rf "$stage/assets/Duo"
cp source/LICENSE.TXT "$stage/"
cp SDL3_ttf/LICENSE.txt "$stage/SDL3_ttf-LICENSE.txt"
cp controls.ini ppsspp.ini "$stage/"
cat gamecontrollerdb.txt >> "$stage/assets/gamecontrollerdb.txt"
LD_LIBRARY_PATH="$stage/lib" "$stage/PPSSPPSDL" --version
