#!/bin/bash

# Cleanup to reduce image size and remove build remnants
echo -e "Cleaning up filesystem"
call_chroot "rm -rf /home/ark/EmulationStation-fcamod"
call_chroot "rm -rf /home/ark/libgo2"
call_chroot "rm -rf /home/ark/linux-rga"
call_chroot "rm -rf /home/ark/${CHIPSET}_core_builds"
# plutovg/plutosvg, built for ARMSX2 when it is not in the cache
call_chroot "rm -rf /home/ark/plutovg /home/ark/plutosvg"
# the crates cargo fetches for a build in the chroot: Dolphin's cubeb builds its
# Rust PulseAudio backend when cargo is there, and its registry (~10 MB) was
# left in /root/.cargo of 1.14 and of 1.15's second test build
call_chroot "rm -rf /root/.cargo"
# Remove SDL 1.2 headers installed to /usr/local by sdl12-compat (linapplesa build)
sudo rm -rf Arkbuild/usr/local/include/SDL/
# SDL3's headers, cmake and pkg-config files: build_sdl3.sh installs them for the builds after it
# (PPSSPP 2.0), no package owns them and nothing on the device compiles. The library stays.
sudo rm -rf Arkbuild/usr/include/SDL3 Arkbuild/usr/lib/aarch64-linux-gnu/cmake/SDL3 \
  Arkbuild/usr/lib/aarch64-linux-gnu/pkgconfig/sdl3.pc

# Pin our custom rkmpp/rkrga ffmpeg so apt upgrades don't replace it.
if [[ "$BUILD_RKMPP_FFMPEG" == "y" ]]; then
  call_chroot "apt-mark hold ffmpeg"
fi

# Debian's security updates. The packages come from trixie as of its last point
# release, and what came out since is in trixie-security and trixie-updates:
# without them the image lacked fixes to openssl, libpng and others, and apt on
# the device could not get them either. After the hold above, so our ffmpeg
# stays; the build's own configuration files are kept.
if ! grep -q " ${DEBIAN_CODE_NAME}-security " Arkbuild/etc/apt/sources.list; then
  echo "deb http://security.debian.org/debian-security ${DEBIAN_CODE_NAME}-security main contrib non-free non-free-firmware" | sudo tee -a Arkbuild/etc/apt/sources.list
fi
if ! grep -q " ${DEBIAN_CODE_NAME}-updates " Arkbuild/etc/apt/sources.list; then
  echo "deb http://deb.debian.org/debian ${DEBIAN_CODE_NAME}-updates main contrib non-free non-free-firmware" | sudo tee -a Arkbuild/etc/apt/sources.list
fi
if ! call_chroot "eatmydata apt-get -y update && DEBIAN_FRONTEND=noninteractive eatmydata apt-get -y \
    -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold upgrade"; then
  echo "WARNING: the Debian security updates were not installed; the image has the packages of the point release"
fi
call_chroot "apt remove -y autotools-dev \
  bindgen \
  build-essential \
  ccache \
  clang \
  cmake \
  g++ \
  liba52-0.7.4-dev \
  libasound2-dev \
  libboost-date-time-dev \
  libboost-dev \
  libboost-filesystem-dev \
  libboost-locale-dev \
  libboost-regex-dev \
  libboost-system-dev \
  libclang-dev \
  libcurl4-openssl-dev \
  libdrm-dev \
  libeigen3-dev \
  libevdev-dev \
  libxext-dev \
  libfaad-dev \
  libflac-dev \
  libfontconfig1-dev \
  libfreeimage-dev \
  libfreetype-dev \
  libfribidi-dev \
  libglew-dev \
  libjpeg62-turbo-dev \
  libluajit-5.1-dev \
  libmad0-dev \
  libmpeg2-4-dev \
  libncurses-dev \
  libnl-3-dev \
  libnl-genl-3-dev \
  libnl-route-3-dev \
  libogg-dev \
  libopenal-dev \
  libphysfs-dev \
  libpng-dev \
  libsdl2-dev \
  libsdl2-gfx-dev \
  libsdl2-image-dev \
  libsdl2-mixer-dev \
  libsdl2-ttf-dev \
  libslirp-dev \
  libsm-dev \
  libsoxr-dev \
  libspeechd-dev \
  libssl-dev \
  libssl-ocaml-dev \
  libstdc++-12-dev \
  libtheora-dev \
  libudev-dev \
  libvlc-dev \
  libvlccore-dev \
  libvorbis-dev \
  libvorbisidec-dev \
  libvpx-dev \
  libvulkan-dev \
  libx11-dev \
  libyaml-dev \
  libzip-dev \
  lld \
  llvm \
  ninja-build \
  pkg-config \
  premake4 \
  python3-mako \
  rapidjson-dev \
  zlib1g-dev"
# Fail the build if the dev-package removal failed (e.g. apt refused the whole
# transaction because a listed package is pinned by a held dep — the silent
# failure that once left ~670MB of dev packages in the image, see c9d776d).
verify_action

call_chroot "apt -y autoremove"
verify_action
call_chroot "apt -y clean"

if [[ "${BUILD_ARMHF}" == "y" ]]; then
  # Ensure additional needed packages are still in place
  while read NEEDED_PACKAGE; do
    if [[ ! "$NEEDED_PACKAGE" =~ ^# ]]; then
      install_package armhf ${NEEDED_PACKAGE}
    fi
  done <needed_packages32.txt
  sync Arkbuild
fi

# Ensure additional needed packages for Kodi are still in place if Kodi is built
if [[ "$CHIPSET" == *"3566"* ]] && [[ "$BUILD_KODI" == "y" ]]; then
  while read KODI_NEEDED_PACKAGE; do
    if [[ ! "$KODI_NEEDED_PACKAGE" =~ ^# ]] && [[ "$KODI_NEEDED_PACKAGE" != *"-dev"* ]]; then
      install_package 64 ${KODI_NEEDED_PACKAGE}
      protect_package 64 ${KODI_NEEDED_PACKAGE}
    fi
  done <kodi_needed_dev_packages.txt
fi

while read NEEDED_PACKAGE; do
  if [[ ! "$NEEDED_PACKAGE" =~ ^# ]]; then
    # Skip apt's ffmpeg when we built our own rkmpp ffmpeg, otherwise this
    # loop reinstalls it and overwrites our custom binaries/libraries.
    if [[ "$BUILD_RKMPP_FFMPEG" == "y" ]] && [[ "$NEEDED_PACKAGE" == "ffmpeg" ]]; then
      continue
    fi
    install_package 64 ${NEEDED_PACKAGE}
    protect_package 64 ${NEEDED_PACKAGE}
  fi
done <needed_packages.txt
sync

if [[ "$BUILD_BLUEALSA" == "y" ]]; then
  while read BLUETOOTH_NEEDED_PACKAGE; do
    if [[ ! "$BLUETOOTH_NEEDED_PACKAGE" =~ ^# ]]; then
      install_package 64 ${BLUETOOTH_NEEDED_PACKAGE}
      protect_package 64 ${BLUETOOTH_NEEDED_PACKAGE}
    fi
  done <bluetooth_needed_packages.txt
fi

# RG52 Mini: BlueZ refuses HID from a device it does not consider bonded, and has
# done by default since 5.6x (ClassicBondedOnly, true unless told otherwise).
# Plenty of Bluetooth gamepads pair the old way and never bond, so they pair
# happily, show up as Connected, and then produce no input device at all - the
# only sign is one line in the daemon log:
#
#   profiles/input/device.c:hidp_add_connection()
#   Rejected connection from !bonded device /org/bluez/hci0/dev_XX_XX_...
#
# The trade is real: an unbonded HID link can be spoofed, and a spoofed HID link
# is keystrokes. On a handheld that stores no credentials and whose alternative
# is "gamepads do not work", it is the right way round.
# Here, after the loop above installs bluez: finishing_touches did it from
# 2026-09-19 but skipped it silently once bluealsa came from the package cache
# (bluez not installed yet), so 1.8 to 1.10 at least shipped without it. A
# missing file now stops the build.
if [ "$CHIPSET" == "rk3562" ] && [[ "$BUILD_BLUEALSA" == "y" ]]; then
  if [ ! -f Arkbuild/etc/bluetooth/input.conf ]; then
    echo "Arkbuild/etc/bluetooth/input.conf is missing after the bluetooth packages: cannot set ClassicBondedOnly=false.  Stopping here."
    exit 1
  fi
  if ! grep -q '^ClassicBondedOnly' Arkbuild/etc/bluetooth/input.conf; then
    sudo sed -i 's/^\[General\]/[General]\nClassicBondedOnly=false/' \
      Arkbuild/etc/bluetooth/input.conf
  fi
  if ! grep -q '^ClassicBondedOnly=false' Arkbuild/etc/bluetooth/input.conf; then
    echo "ClassicBondedOnly=false did not get into Arkbuild/etc/bluetooth/input.conf.  Stopping here."
    exit 1
  fi
fi

# RG52 Mini: divert the Debian files the Mali links below replace, so that apt
# on the device neither puts Mesa back over them nor lets ldconfig point
# libvulkan.so.1 and libwayland-egl.so.1 at Debian's (see the script). After
# the last package install above, before the links are made.
if [ "$CHIPSET" == "rk3562" ]; then
  sudo install -m 755 scripts/rk3562/divert-mesa.sh Arkbuild/tmp/divert-mesa.sh
fi
divert_mesa() {
  if [ "$CHIPSET" == "rk3562" ]; then
    call_chroot "bash /tmp/divert-mesa.sh $1"
  fi
}

if [[ "${BUILD_ARMHF}" == "y" ]]; then
  divert_mesa arm-linux-gnueabihf
  cd Arkbuild/usr/lib/arm-linux-gnueabihf
  for LIB in libEGL.so libEGL.so.1 libGLES_CM.so libGLES_CM.so.1 libGLESv1_CM.so libGLESv1_CM.so.1 libGLESv1_CM.so.1.1.0 libGLESv2.so libGLESv2.so.2 libGLESv2.so.2.0.0 libGLESv2.so.2.1.0 libGLESv3.so libGLESv3.so.3 libgbm.so libgbm.so.1 libgbm.so.1.0.0 libmali.so libmali.so.1 libMaliOpenCL.so libOpenCL.so libwayland-egl.so libwayland-egl.so.1 libwayland-egl.so.1.0.0
  do
    sudo rm -fv ${LIB}
    sudo ln -sfv libMali.so ${LIB}
  done
  cd ../../../../

  # We need to replace the armhf version of libasound2t64 with the older libasound2 binary from Bookworm
  # because the current one supplied wtih Trixie has a ioctl error issue which leads to no audio for 32bit apps
  # This can be retrieved from snapshot.debian.org
  for (( ; ; ))
  do
    wget -t 3 -T 60 --no-check-certificate https://snapshot.debian.org/archive/debian/20230104T090216Z/pool/main/a/alsa-lib/libasound2_1.2.8-1%2Bb1_armhf.deb
    if [ $? == 0 ]; then
     break
    fi
	sleep 10
  done
  dpkg --fsys-tarfile libasound2_1.2.8-1+b1_armhf.deb | tar -xO ./usr/lib/arm-linux-gnueabihf/libasound.so.2.0.0 > libasound.so.2.0.0
  sudo mv -f libasound.so.2.0.0 Arkbuild/usr/lib/arm-linux-gnueabihf/
  call_chroot "chown root:root /usr/lib/arm-linux-gnueabihf/libasound.so.2.0.0"
  rm -f libasound2_1.2.8-1+b1_armhf.deb
fi

divert_mesa aarch64-linux-gnu
sudo rm -f Arkbuild/tmp/divert-mesa.sh
# ffmpeg: the image's libavdevice.so.61 is Debian's (the upgrade above puts Debian's libav* back over
# the rkmpp build's), and it links libGL.so.1 for its OpenGL output. The lines below take libGL.so.1,
# libGLX.so.0 and libGLdispatch.so.0 out of the library path (desktop GL is not for the rest: Mali's
# GLES, gl4es for the ports), so ffmpeg, ffprobe and ffplay did not start. They keep a copy of the three
# in ffmpeg-gl, found through their own RPATH (searched for the libraries' needs too); nothing else sees it.
FG=Arkbuild/usr/lib/aarch64-linux-gnu
if readelf -d $FG/libavdevice.so.61 2>/dev/null | grep -q '\[libGL\.so\.1\]' && [ -e $FG/libGL.so.1 ]; then
  sudo mkdir -p $FG/ffmpeg-gl
  for l in libGL.so.1 libGLX.so.0 libGLdispatch.so.0; do
    sudo cp -L $FG/$l $FG/ffmpeg-gl/$l
  done
  for b in ffmpeg ffprobe ffplay; do
    if [ -f Arkbuild/usr/bin/$b ]; then
      sudo patchelf --force-rpath --set-rpath /usr/lib/aarch64-linux-gnu/ffmpeg-gl Arkbuild/usr/bin/$b
    fi
  done
fi
cd Arkbuild/usr/lib/aarch64-linux-gnu
# Remove any Mesa EGL/GLES files that may have been pulled in by other -dev packages
sudo rm -f libEGL_mesa.so* libGLX_mesa.so* libGLESv1_CM.so.1.2.* libGLESv2.so.2.1.*
sudo rm -f libGL.so* libGLX.so* libGLdispatch.so* libGLX_indirect.so*
for LIB in libEGL.so libEGL.so.1 libEGL.so.1.1.0 libGLES_CM.so libGLES_CM.so.1 libGLESv1_CM.so libGLESv1_CM.so.1 libGLESv1_CM.so.1.1.0 libGLESv2.so libGLESv2.so.2 libGLESv2.so.2.0.0 libGLESv2.so.2.1.0 libGLESv3.so libGLESv3.so.3 libgbm.so libgbm.so.1 libgbm.so.1.0.0 libmali.so libmali.so.1 libMaliOpenCL.so libOpenCL.so libwayland-egl.so libwayland-egl.so.1 libwayland-egl.so.1.0.0
do
  sudo rm -fv ${LIB}
  sudo ln -sfv libMali.so ${LIB}
done
cd ../../../../

# build_ffmpeg.sh installs the rkrga librga to /usr/lib (meson default) but the
# dynamic linker only looks in the multiarch path. Mirror both copies.
if [[ "$BUILD_RKMPP_FFMPEG" == "y" ]] && ls Arkbuild/usr/lib/librga.so* >/dev/null 2>&1; then
  sudo cp -av Arkbuild/usr/lib/librga.so* Arkbuild/usr/lib/aarch64-linux-gnu/
fi

if [[ "${ENABLE_CACHE}" == "y" ]]; then
  sudo rm -f Arkbuild/etc/apt/apt.conf.d/99proxy
  sudo sed -i '/127.0.0.1:3142\//s///' Arkbuild/etc/apt/sources.list
fi

call_chroot "ln -sfv /usr/lib/aarch64-linux-gnu/libSDL2.so /usr/lib/aarch64-linux-gnu/libSDL2-2.0.so.0"
call_chroot "ln -sfv /usr/lib/aarch64-linux-gnu/libSDL2-2.0.so.0.${extension} /usr/lib/aarch64-linux-gnu/libSDL2.so"
if [[ "${BUILD_ARMHF}" == "y" ]]; then
  call_chroot "ln -sfv /usr/lib/arm-linux-gnueabihf/libSDL2.so /usr/lib/arm-linux-gnueabihf/libSDL2-2.0.so.0"
  call_chroot "ln -sfv /usr/lib/arm-linux-gnueabihf/libSDL2-2.0.so.0.${extension} /usr/lib/arm-linux-gnueabihf/libSDL2.so"
fi
# Ensure sdl2-config is linked to the proper version
call_chroot "ln -sfv /usr/lib/aarch64-linux-gnu/bin/sdl2-config /usr/bin/sdl2-config"
# Ensure sdl-image is symlinked properly. Single quotes, so that the lookup runs
# in the chroot: in double quotes it ran on the build host, found nothing, and
# left the link pointing at itself (linapple failed with ELOOP).
call_chroot 'cd /usr/lib && f=$(ls libSDL_image-1.2.so.0.* | head -n 1) && ln -sfn "$f" libSDL_image-1.2.so.0'
call_chroot "ldconfig -X"

# Re-create Mali symlinks for 32-bit armhf AFTER ldconfig, which regenerates versioned
# symlinks from any Mesa .so files that were pulled in as apt dependencies.
# Mirrors the aarch64 block above.
if [[ "${BUILD_ARMHF}" == "y" ]]; then
  cd Arkbuild/usr/lib/arm-linux-gnueabihf
  sudo rm -f libEGL_mesa.so* libGLX_mesa.so* libGLESv1_CM.so.1.2.* libGLESv2.so.2.1.*
  sudo rm -f libGL.so* libGLX.so* libGLdispatch.so* libGLX_indirect.so*
  for LIB in libEGL.so libEGL.so.1 libEGL.so.1.1.0 libGLES_CM.so libGLES_CM.so.1 libGLESv1_CM.so libGLESv1_CM.so.1 libGLESv1_CM.so.1.1.0 libGLESv2.so libGLESv2.so.2 libGLESv2.so.2.0.0 libGLESv2.so.2.1.0 libGLESv3.so libGLESv3.so.3 libgbm.so libgbm.so.1 libgbm.so.1.0.0 libmali.so libmali.so.1 libMaliOpenCL.so libOpenCL.so libwayland-egl.so libwayland-egl.so.1 libwayland-egl.so.1.0.0
  do
    sudo rm -fv ${LIB}
    sudo ln -sfv libMali.so ${LIB}
  done
  cd ../../../../
fi

# Re-install proprietary Rockchip Vulkan loader (ldconfig may have overwritten symlinks)
if [ "$CHIPSET" == "rk3562" ]; then
  sudo cp BSP/vulkan/libvulkan.so.1.3.274 Arkbuild/usr/lib/aarch64-linux-gnu/
  cd Arkbuild/usr/lib/aarch64-linux-gnu
  sudo ln -sf libvulkan.so.1.3.274 libvulkan.so.1
  sudo ln -sf libvulkan.so.1 libvulkan.so
  cd ../../../../
  # Remove Mesa ICD manifests so Mesa Vulkan driver isn't found by the loader
  # (only rk_vk.json should remain, pointing to Mali).
  # Mesa packages stay installed to satisfy ffmpeg dependency chain.
  sudo rm -f Arkbuild/usr/share/vulkan/icd.d/*_icd.json
fi

if grep -qs "Arkbuild/home/ark/Arkbuild_ccache" /proc/mounts; then
  sudo umount -l Arkbuild/home/ark/Arkbuild_ccache
fi
sudo rm -rf Arkbuild/home/ark/Arkbuild_ccache
# The SDL3-on-SDL2 shim's source tree (build_sdl3shim.sh clones and builds it there; what the image
# uses is /opt/sdl3-shim). Up to 1.16 it stayed on every card, with its .git folder.
sudo rm -rf Arkbuild/home/ark/sdl3
# The build's own copy of meson (build_deps.sh clones it to /meson and links /usr/bin/meson to it): 86 MB
# with its .git folder, in every image up to 1.16.
sudo rm -rf Arkbuild/meson
[ -L Arkbuild/usr/bin/meson ] && [ "$(readlink Arkbuild/usr/bin/meson)" = /meson/meson.py ] && sudo rm -f Arkbuild/usr/bin/meson
sudo rm -rf Arkbuild/var/log/journal
sudo rm Arkbuild/usr/sbin/policy-rc.d
sudo rm -f Arkbuild/etc/resolv.conf
sudo rm -f Arkbuild/etc/network/interfaces
sudo rm -rf Arkbuild/usr/share/man/*
#for i in {1..8}; do sudo mkdir -p Arkbuild/usr/share/man/man"$i"; done
sudo rm -rf Arkbuild/var/lib/apt/lists/*
sudo rm -f Arkbuild/var/log/*.log
sudo rm -f Arkbuild/var/log/apt/*.log
sudo rm -f Arkbuild/tmp/reboot-needed
# RG52 Mini: no SSH host keys in the image. Here, after the last apt run, since
# an openssh-server upgrade would make them again. darkos-hostkeys.service
# makes the card's own on its first boot; other units have nothing that would.
if [ "$CHIPSET" == "rk3562" ]; then
  sudo rm -f Arkbuild/etc/ssh/ssh_host_*_key Arkbuild/etc/ssh/ssh_host_*_key.pub
fi
