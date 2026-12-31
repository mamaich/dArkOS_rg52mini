#!/bin/bash

# PPSSPP 2.x standalone (rk3562_core_builds/scripts/ppsspp2.sh) in /opt/ppsspp2, beside PPSSPP 1.20 in
# /opt/ppsspp: EMULATOR SETTINGS offers it as "standalone-2.0" (ppsspp.sh). It is built with SDL3, so this
# runs after build_sdl3.sh; its SDL3_ttf is private to it, in /opt/ppsspp2/lib (the binary's RPATH).
# The cache key is the tag, the recipe and its patches, as for PPSSPP 1.20 (build_ppssppsa.sh), and SDL3's.
# RK3562 only: the patches carry the RG52 Mini's panel rotation (010) and the rest of ours for 1.20.
if [ "$CHIPSET" != "rk3562" ]; then
  return 0
fi
# build_sdl3.sh warns and goes on when SDL3 does not build; the image goes on without PPSSPP 2 then
# (ppsspp.sh starts 1.20 for "standalone-2.0" when /opt/ppsspp2 is missing).
if [ ! -f Arkbuild/usr/lib/aarch64-linux-gnu/cmake/SDL3/SDL3Config.cmake ]; then
  echo "WARNING: no SDL3 in the image; PPSSPP 2 is not built."
  return 0
fi
PPSSPP2_TAG=$(grep -oP '(?<=^TAG=").*?(?=")' rk3562_core_builds/scripts/ppsspp2.sh)
PPSSPP2_RECIPE_SHA=$(cat rk3562_core_builds/scripts/ppsspp2.sh rk3562_core_builds/patches/ppsspp2-patch* \
  "Arkbuild_package_cache/${CHIPSET}/sdl3.commit" 2>/dev/null | sha1sum | cut -c1-12)
PPSSPP2_PKG="Arkbuild_package_cache/${CHIPSET}/ppsspp2_${UNIT}.tar.gz"
if [ -f "$PPSSPP2_PKG" ] && [ "$(cat Arkbuild_package_cache/${CHIPSET}/ppsspp2_${UNIT}.commit 2>/dev/null)" == "${PPSSPP2_TAG}-${PPSSPP2_RECIPE_SHA}" ]; then
    sudo tar -xvzpf "$PPSSPP2_PKG"
else
	if [ "$UNIT" != "rg52mini" ]; then
	  rm -f Arkbuild/home/ark/${CHIPSET}_core_builds/patches/ppsspp2-patch-010-rk3562-vulkan-rotation.patch
	fi
	call_chroot "cd /home/ark &&
	  cd ${CHIPSET}_core_builds &&
	  chmod 777 builds-alt.sh &&
	  eatmydata ./builds-alt.sh ppsspp2
	  "
	verify_action
	sudo rm -rf Arkbuild/opt/ppsspp2
	sudo mkdir -p Arkbuild/opt/ppsspp2/lib
	sudo cp -Ra Arkbuild/home/ark/${CHIPSET}_core_builds/ppsspp2/build/assets/ Arkbuild/opt/ppsspp2/
	sudo cp -a Arkbuild/home/ark/${CHIPSET}_core_builds/ppsspp2/LICENSE.TXT Arkbuild/opt/ppsspp2/
	sudo cp -a Arkbuild/home/ark/${CHIPSET}_core_builds/ppsspp2/build/PPSSPPSDL Arkbuild/opt/ppsspp2/
	sudo cp -L Arkbuild/home/ark/${CHIPSET}_core_builds/ppsspp2/sdl3ttf/lib/libSDL3_ttf.so.0 Arkbuild/opt/ppsspp2/lib/
	sudo cp -a Arkbuild/home/ark/${CHIPSET}_core_builds/ppsspp2/SDL_ttf/LICENSE.txt Arkbuild/opt/ppsspp2/SDL3_ttf-LICENSE.txt
	sudo rm -f "$PPSSPP2_PKG" Arkbuild_package_cache/${CHIPSET}/ppsspp2_${UNIT}.commit
	sudo tar -czpf "$PPSSPP2_PKG" Arkbuild/opt/ppsspp2/
	echo "${PPSSPP2_TAG}-${PPSSPP2_RECIPE_SHA}" | sudo tee Arkbuild_package_cache/${CHIPSET}/ppsspp2_${UNIT}.commit > /dev/null
	sudo rm -rf Arkbuild/home/ark/${CHIPSET}_core_builds/ppsspp2
fi
# The web debugger's assets are a git submodule: its .git came along with the copy (and is in a
# package cache made up to 1.16). Not needed on a card.
sudo rm -rf Arkbuild/opt/ppsspp2/assets/debugger/.git
sudo cp ppsspp/gamecontrollerdb.txt.${UNIT} Arkbuild/opt/ppsspp2/assets/gamecontrollerdb.txt
call_chroot "chown -R ark:ark /opt/ppsspp2"
sudo chmod 777 Arkbuild/opt/ppsspp2/PPSSPPSDL
