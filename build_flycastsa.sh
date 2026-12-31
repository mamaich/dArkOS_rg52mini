#!/bin/bash

# Build and install flycast standalone emulator
# Cache key: hash of the flycastsa recipe AND its patches (which the recipe copies
# from the working tree). Keying on the recipe alone would miss patch-only changes
# (e.g. the rg52mini 270-degree rotation patch) and silently reuse a stale build.
# The profile for clang's profile-guided optimisation (pgo/flycast-*) counts too.
FLYCASTSA_RECIPE_SHA=$(cat rk3562_core_builds/scripts/flycastsa.sh rk3562_core_builds/patches/flycastsa-patch* rk3562_core_builds/pgo/flycast-*.profdata.xz 2>/dev/null | sha1sum | awk '{print $1}')
if [ -f "Arkbuild_package_cache/${CHIPSET}/flycastsa.tar.gz" ] && \
   [ "$(cat Arkbuild_package_cache/${CHIPSET}/flycastsa.commit 2>/dev/null)" == "${FLYCASTSA_RECIPE_SHA}" ]; then
    sudo tar -xvzpf Arkbuild_package_cache/${CHIPSET}/flycastsa.tar.gz
else
	# The libretro flycast core (scripts/flycast.sh, built earlier with RetroArch)
	# and the standalone (scripts/flycastsa.sh) both use the directory name
	# flycast/ under core_builds. On a build with cold caches the libretro clone
	# is still there, the standalone recipe skips its own clone and fails with
	# "pathspec 'v2.6' did not match" / no CMakeLists.txt. Start from clean dirs.
	sudo rm -rf Arkbuild/home/ark/${CHIPSET}_core_builds/flycast \
	            Arkbuild/home/ark/${CHIPSET}_core_builds/flycast-build
	# Flycast builds with clang (1.17: ThinLTO and a profile): with its amd64 build when it can
	# (xtool.sh), which runs natively; the recipe falls back to the chroot's clang under qemu.
	xenv=""
	call_chroot "dpkg -s clang lld llvm >/dev/null 2>&1 || (apt-get -y update && eatmydata apt-get -y install clang lld llvm)"
	if setup_xtool; then
	  mount_xtool
	  xenv="CLANG_CC=${XTOOL_LLVM}/bin/aarch64-linux-gnu-clang CLANG_CXX=${XTOOL_LLVM}/bin/aarch64-linux-gnu-clang++"
	fi
	call_chroot "cd /home/ark &&
	  cd ${CHIPSET}_core_builds &&
	  chmod 777 builds-alt.sh &&
	  ${xenv} eatmydata ./builds-alt.sh flycastsa
	  "
	verify_action
	umount_xtool
	sudo mkdir -p Arkbuild/opt/flycastsa
	if [[ "$CHIPSET" = "rk3326" ]]; then
	  ext="-rk3326"
	else
	  ext=""
	fi
	sudo cp -R Arkbuild/home/ark/${CHIPSET}_core_builds/flycastsa-64/flycast${ext} Arkbuild/opt/flycastsa/flycast
	sudo rm -f Arkbuild_package_cache/${CHIPSET}/flycastsa.tar.gz Arkbuild_package_cache/${CHIPSET}/flycastsa.commit
	# Cache only a real result: a failed build used to leave an empty directory
	# here that was cached and restored as if it were flycast.
	if [ -s Arkbuild/opt/flycastsa/flycast ]; then
	  sudo tar -czpf Arkbuild_package_cache/${CHIPSET}/flycastsa.tar.gz Arkbuild/opt/flycastsa/
	  echo "${FLYCASTSA_RECIPE_SHA}" | sudo tee Arkbuild_package_cache/${CHIPSET}/flycastsa.commit > /dev/null
	else
	  echo "WARNING: flycast standalone was not built; not caching it"
	fi
fi

sudo mkdir -p Arkbuild/home/ark/.config/flycast
sudo cp flycast/config/emu.cfg Arkbuild/home/ark/.config/flycast/

# RG52 Mini portrait panel: run flycast in Vulkan, which VK_LAYER_DARKOS_rotate
# turns onto the panel (build_vkrotate.sh). flycast links the system SDL2
# (USE_HOST_SDL in the recipe; on Linux it would build its own static copy).
# Our SDL shows it a landscape 1280x720 display, which matches the mode the
# layer reports, and turns its GL fallback with the RGA. The window is
# 1280x720 as well, so that flycast presents at the panel's own size. With the
# shipped 640x480 SDL looks for a Vulkan display mode of that size: the driver
# cannot make one, and before the layer's scaled modes flycast fell back to GL
# (upright, but not Vulkan); now it would get a 640x480 picture scaled up to
# 960x720. With its own SDL it saw the panel's
# 720x1280, found no such Vulkan display mode, fell back to GL, and drew
# sideways or, with Rotate90, upside down. Before the layer,
# Rotate90=yes with flycastsa-patch-004 rotated Vulkan; with the layer that
# would rotate twice, so Rotate90 stays off.
# Landscape devices (rg43h) and other chipsets keep the GL default (pvr.rend=0,
# Rotate90=no) where SDL2 handles rotation.
if [ "$UNIT" == "rg52mini" ]; then
  sudo sed -i 's/^pvr.rend = .*/pvr.rend = 4/'           Arkbuild/home/ark/.config/flycast/emu.cfg
  sudo sed -i 's/^rend.Rotate90 = .*/rend.Rotate90 = no/' Arkbuild/home/ark/.config/flycast/emu.cfg
  sudo sed -i '/^\[window\]/,/^\[/{s/^width = .*/width = 1280/;s/^height = .*/height = 720/}' Arkbuild/home/ark/.config/flycast/emu.cfg
fi

call_chroot "chown -R ark:ark /opt/"
call_chroot "chown -R ark:ark /home/ark/.config/flycast/"
sudo chmod 777 Arkbuild/opt/flycastsa/flycast
