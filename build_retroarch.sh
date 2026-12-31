#!/bin/bash

# Build and install Retroarch
# rg52mini: the prebuilt cores (christianhaitian/retroarch-cores, branch rg503) are taken at this
# commit of that branch, not at its head (2026-11-15). The head got a new aarch64 parallel_n64 on
# 2026-11-14 that draws no 3D on the RG52 Mini, and the 1.10 build of the next morning took it
# unasked (KNOWN-ISSUES.md, "A prebuilt core nobody asked for"). 996dfd5 (2026-10-31) is the head
# 1.6 to 1.12 were built from. Moving it: tools/upstream/check.py lists what the branch has since;
# try each changed core on the console first. e7d06c0 (2026-11-26, for 1.13): pcsx_rearmed and
# pcsx_rearmed_rumble 0f544ce, tried on the console. Two stay at 996dfd5's builds (OLD_CORES_REF
# below): parallel_n64, and yabasanshiro, whose build of 8a5b78e has ARMv8.1 atomics (LSE) that
# the RG52 Mini's Cortex-A53 lacks: "Illegal instruction" at once (rg503 is a Cortex-A55).
# 7f90a80 (2026-12-22, for 1.15): 32 of the aarch64 cores in retroarch_cores.txt rebuilt (bluemsx ...
# wasm4, swanstation 631f0fb) and the 32-bit pcsx_rearmed (c88070d); each scanned for ARMv8.1+
# instructions. The image ships 29 of the 32: swanstation and puzzlescript are replaced by the builds
# made here (build_a53_core below), mametiger is held. The twelve with a game on the test card tried on
# the console against e7d06c0's (2026-12-23: picodrive, quicknes, race, sameboy, tgbdual, the three
# snes9x, swanstation, pcsx_rearmed, vba_next, vbam): the same fps and picture (rg503's swanstation
# among them, though the image does not ship it). mametiger stays at e7d06c0's (MAMETIGER_REF below):
# its new build (christianhaitian's recipe of 2026-12-04) has 1 200 inline ARMv8.1 atomics, made for the
# Cortex-A55. The others have them only in libgcc's outline-atomics helpers, which test the CPU first.
RETROARCH_CORES_COMMIT=7f90a80acf188624d7806effdf85ae5f0100e684
MAMETIGER_REF=e7d06c0e8e745f2c38b9ae88ad01e4202a692632
OLD_CORES_REF=996dfd5681a49cf006a3619471c71b25c27ebb93
# For rk3562, use local submodule (bmdhacks fork with rotation patch)
if [ "$CHIPSET" == "rk3562" ]; then
  RETROARCH_TAG=$(grep -oP '(?<=tag=").*?(?=")' rk3562_core_builds/scripts/retroarch.sh)
else
  RETROARCH_TAG=$(curl -s https://raw.githubusercontent.com/christianhaitian/${CORE_BUILDS_CHIPSET}_core_builds/refs/heads/master/scripts/retroarch.sh | grep -oP '(?<=tag=").*?(?=")')
fi
# The cache key: the tag, and on rk3562 a hash of every RetroArch patch the
# build applies as well, so that a new or changed patch rebuilds RetroArch
# instead of restoring a binary built without it.
RETROARCH_KEY="${RETROARCH_TAG}"
if [ "$CHIPSET" == "rk3562" ]; then
  RETROARCH_KEY="${RETROARCH_TAG}_$(cat rk3562_core_builds/patches/retroarch-patch-* retroarch-patches/retroarch-patch-* 2>/dev/null | sha1sum | cut -c1-12)"
fi
# The 32-bit tarball also carries the armhf libSDL2, which only a rebuild of
# RetroArch32 builds again (setup_arkbuild32), so its key covers SDL2's recipe
# and patches too: a change there used to leave the old library in every image
# that restored RetroArch32 from the cache.
RETROARCH32_KEY="${RETROARCH_KEY}"
if [ "$CHIPSET" == "rk3562" ]; then
  RETROARCH32_KEY="${RETROARCH_KEY}_sdl2-$(cat build_sdl2.sh rk3562_core_builds/scripts/sdl2.sh rk3562_core_builds/patches/sdl2-patch-* sdl2-patch-* 2>/dev/null | sha1sum | cut -c1-12)"
fi
if [ -f "Arkbuild_package_cache/${CHIPSET}/retroarch_${UNIT}.tar.gz" ] && [ "$(cat Arkbuild_package_cache/${CHIPSET}/retroarch_${UNIT}.commit)" == "${RETROARCH_KEY}" ]; then
    sudo tar -xvzpf Arkbuild_package_cache/${CHIPSET}/retroarch_${UNIT}.tar.gz
else
	RA_TRIES=0
	while true
	do
	  # Restore core_builds patches to pristine state before device-specific modifications.
	  # Prevents cross-contamination when building multiple devices sequentially.
	  sudo git -C Arkbuild/home/ark/${CHIPSET}_core_builds checkout -- patches/ 2>/dev/null || true
	  # Copy dArkOS-specific RetroArch patches into core_builds patches dir
	  if ls retroarch-patches/retroarch-patch-* 1>/dev/null 2>&1; then
	    echo "Injecting dArkOS RetroArch patches..."
	    sudo cp retroarch-patches/retroarch-patch-* Arkbuild/home/ark/${CHIPSET}_core_builds/patches/
	  fi
	  # Remove rotation patches for landscape-native devices
	  if [ "$CHIPSET" == "rk3562" ] && [ "$UNIT" != "rg52mini" ]; then
	    sudo rm -f Arkbuild/home/ark/${CHIPSET}_core_builds/patches/retroarch-patch-0000-rk3562-rotation-90.patch
	    sudo rm -f Arkbuild/home/ark/${CHIPSET}_core_builds/patches/retroarch-patch-0008-norotation-rga.patch
	    sudo rm -f Arkbuild/home/ark/${CHIPSET}_core_builds/patches/retroarch-patch-0016-rk3562-oga-rotation-90.patch
	    sudo rm -f Arkbuild/home/ark/${CHIPSET}_core_builds/patches/retroarch-patch-0025-rk3562-landscape-output-no-rotation.patch
	  fi
	  call_chroot "cd /home/ark &&
		cd ${CHIPSET}_core_builds &&
		chmod 777 builds-alt.sh &&
		[ -d retroarch ] && rm -rf retroarch* || echo \"Cloning into retroarch\" &&
		eatmydata ./builds-alt.sh retroarch
		"
	  if [[ "$?" -ne "0" ]]; then
		RA_TRIES=$((RA_TRIES+1))
		if [ "$RA_TRIES" -ge 3 ]; then
			echo "ERROR: retroarch step failed $RA_TRIES times in a row; stopping the build"
			echo "       rather than going on without it. See the errors above."
			exit 1
		fi
		sleep 30
		continue
	  else
		break
	  fi
	done

	sudo mkdir -p Arkbuild/opt/retroarch/bin
	sudo mkdir -p Arkbuild/home/ark/.config/retroarch/filters/video
	sudo mkdir -p Arkbuild/home/ark/.config/retroarch/filters/audio
	sudo mkdir -p Arkbuild/home/ark/.config/retroarch/autoconfig/udev
	if [ "$UNIT" == "rgb10" ] || [ "$UNIT" == "rk2020" ]; then
	  sudo cp -a Arkbuild/home/ark/${CHIPSET}_core_builds/retroarch64/retroarch.${CHIPSET}.rot Arkbuild/opt/retroarch/bin/retroarch
	elif [ "$CHIPSET" == "rk3562" ]; then
	  # RK3562: always use retroarch-rgarotated (the first binary produced by builds-alt.sh).
	  # On rg52mini it has rotation patches applied; on landscape devices (rg43h) the rotation
	  # patches are removed so it's a normal unrotated build despite the misleading name.
	  sudo cp -a Arkbuild/home/ark/${CHIPSET}_core_builds/retroarch64/retroarch-rgarotated Arkbuild/opt/retroarch/bin/retroarch
	elif [ "$CHIPSET" == "rk3566" ]; then
	  sudo cp -a Arkbuild/home/ark/${CHIPSET}_core_builds/retroarch64/retroarch Arkbuild/opt/retroarch/bin/retroarch
	else
	  sudo cp -a Arkbuild/home/ark/${CHIPSET}_core_builds/retroarch64/retroarch.${CHIPSET}.unrot Arkbuild/opt/retroarch/bin/retroarch
	fi
	sudo cp -a Arkbuild/home/ark/${CHIPSET}_core_builds/retroarch/gfx/video_filters/*.so Arkbuild/home/ark/.config/retroarch/filters/video/
	sudo cp -a Arkbuild/home/ark/${CHIPSET}_core_builds/retroarch/gfx/video_filters/*.filt Arkbuild/home/ark/.config/retroarch/filters/video/
	sudo cp -a Arkbuild/home/ark/${CHIPSET}_core_builds/retroarch/libretro-common/audio/dsp_filters/*.so Arkbuild/home/ark/.config/retroarch/filters/audio/
	sudo cp -a Arkbuild/home/ark/${CHIPSET}_core_builds/retroarch/libretro-common/audio/dsp_filters/*.dsp Arkbuild/home/ark/.config/retroarch/filters/audio/
	if [ -f "Arkbuild_package_cache/${CHIPSET}/retroarch_${UNIT}.tar.gz" ]; then
	  sudo rm -f Arkbuild_package_cache/${CHIPSET}/retroarch_${UNIT}.tar.gz
	fi
	if [ -f "Arkbuild_package_cache/${CHIPSET}/retroarch_${UNIT}.commit" ]; then
	  sudo rm -f Arkbuild_package_cache/${CHIPSET}/retroarch_${UNIT}.commit
	fi
	sudo tar -czpf Arkbuild_package_cache/${CHIPSET}/retroarch_${UNIT}.tar.gz Arkbuild/opt/retroarch/bin/retroarch Arkbuild/home/ark/.config/retroarch/
	echo "${RETROARCH_KEY}" > Arkbuild_package_cache/${CHIPSET}/retroarch_${UNIT}.commit
fi
sudo rm -rf Arkbuild/home/ark/${CHIPSET}_core_builds/retroarch/
sudo cp retroarch/configs/retroarch.cfg.${UNIT} Arkbuild/home/ark/.config/retroarch/retroarch.cfg
sudo cp retroarch/configs/retroarch.cfg.spectate Arkbuild/home/ark/.config/retroarch/retroarch.cfg.spectate
sudo cp retroarch/configs/retroarch.cfg.vert Arkbuild/home/ark/.config/retroarch/retroarch.cfg.vert
sudo cp retroarch/configs/retroarch.cfg.bak.${UNIT} Arkbuild/home/ark/.config/retroarch/retroarch.cfg.bak
sudo cp retroarch/configs/retroarch-core-options.cfg.${UNIT} Arkbuild/home/ark/.config/retroarch/retroarch-core-options.cfg
sudo cp retroarch/configs/retroarch-core-options.cfg.bak.${UNIT} Arkbuild/home/ark/.config/retroarch/retroarch-core-options.cfg.bak
sudo cp retroarch/configs/controller/*.cfg Arkbuild/home/ark/.config/retroarch/autoconfig/udev/
# Per-core overrides. Azahar (3DS) on the gl driver gets GLES, where the Mali
# driver links each new shader on the emulation thread and the game stalls for
# seconds at a time; on vulkan its pipelines build on worker threads.
if [ "$CHIPSET" == "rk3562" ]; then
  sudo mkdir -p Arkbuild/home/ark/.config/retroarch/config
  sudo cp -r retroarch/configs/config/Azahar Arkbuild/home/ark/.config/retroarch/config/
fi
sudo cp retroarch/scripts/retroarch Arkbuild/usr/local/bin/
sudo mkdir -p Arkbuild/opt/cmds
sudo cp retroarch/scripts/retroarch.sh Arkbuild/opt/cmds
#sudo cp retroarch/scripts/retroarch32.sh Arkbuild/opt/cmds
call_chroot "chown -R ark:ark /opt/"
sudo chmod 777 Arkbuild/opt/cmds/*
sudo chmod 777 Arkbuild/usr/local/bin/retroarch
sudo chmod 777 Arkbuild/opt/retroarch/bin/*
# RG52 Mini: RetroArch from libretro's master as well, 64-bit only, a second choice in ES's
# EMULATOR SETTINGS ("retroarch-next"; the owner, 2026-10-31); the release stays the default.
# Its own recipe and patches (ported to master, rk3562_core_builds/patches/retroarch-next),
# cached by the commit and a hash of both. See docs/KNOWN-ISSUES.md, "RetroArch from master".
if [ "$CHIPSET" == "rk3562" ] && [ "$UNIT" == "rg52mini" ]; then
  RANEXT_KEY="$(grep -oP '(?<=^commit=")[0-9a-f]+' rk3562_core_builds/scripts/retroarch-next.sh)_$(cat rk3562_core_builds/scripts/retroarch-next.sh rk3562_core_builds/patches/retroarch-next/*.patch | sha1sum | cut -c1-12)"
  RANEXT_CACHE=Arkbuild_package_cache/${CHIPSET}/retroarch-next_${UNIT}
  if [ -f "${RANEXT_CACHE}.tar.gz" ] && [ "$(cat ${RANEXT_CACHE}.commit 2>/dev/null)" == "${RANEXT_KEY}" ]; then
    sudo tar -xvzpf ${RANEXT_CACHE}.tar.gz
  else
    call_chroot "cd /home/ark/${CHIPSET}_core_builds && eatmydata ./builds-alt.sh retroarch-next"
    verify_action
    sudo mkdir -p Arkbuild/opt/retroarch-next/bin
    sudo cp -a Arkbuild/home/ark/${CHIPSET}_core_builds/retroarch64/retroarch-next Arkbuild/opt/retroarch-next/bin/retroarch
    sudo rm -f ${RANEXT_CACHE}.tar.gz ${RANEXT_CACHE}.commit
    sudo tar -czpf ${RANEXT_CACHE}.tar.gz Arkbuild/opt/retroarch-next/bin/retroarch
    echo "${RANEXT_KEY}" | sudo tee ${RANEXT_CACHE}.commit > /dev/null
  fi
  sudo rm -rf Arkbuild/home/ark/${CHIPSET}_core_builds/retroarch-next
  # Its binary is named retroarch, so whatever looks for a running RetroArch finds it;
  # the launcher gives it a config of its own (~/.config/retroarch-next)
  sudo cp retroarch/scripts/retroarch-next Arkbuild/usr/local/bin/
  sudo chmod 777 Arkbuild/usr/local/bin/retroarch-next
  sudo chmod 777 Arkbuild/opt/retroarch-next/bin/retroarch
  call_chroot "chown -R ark:ark /opt/retroarch-next"
fi
# Fetches one prebuilt core's zip and unpacks it into a cores folder; a core that
# still does not come stops the build. wget gives up at once on some failures (a
# TLS handshake that breaks, a host that does not resolve) whatever -t says: on
# 2026-11-26 "Unable to establish SSL connection" lost mame2003_plus, and the
# 1.13 rebuild went on and made an image without it. Four tries a minute apart.
# get_core <url> <cores folder>
function get_core() {
  local zip=/dev/shm/$(basename "$1") try
  for try in 1 2 3 4; do
    wget --retry-connrefused --retry-on-http-error=429 --waitretry=20 -t 65 -T 30 --no-check-certificate "$1" -O "$zip" &&
      sudo unzip -o "$zip" -d "$2" && { rm -f "$zip"; return 0; }
    rm -f "$zip"
    [ $try -lt 4 ] && { echo "core download failed (try $try of 4), again in 60 s"; sleep 60; }
  done
  return 1
}
# Add cores requested from retroarch_cores
if [ "$CHIPSET" == "rk3326" ]; then
  CORE_REPO="master"
else
  CORE_REPO="${RETROARCH_CORES_COMMIT}"
fi
ARCH="aarch64"
sudo mkdir -p Arkbuild/home/ark/.config/retroarch/cores
while read RETROARCH_CORE; do
  if [[ ! "$RETROARCH_CORE" =~ ^# ]]; then
    echo -e "Adding ${RETROARCH_CORE} libretro core\n"
    CORE_REF="$CORE_REPO"
    # np2kai on rg503 since 2026-09-07 (NP2kai 5939e0c) leaves ymzadpcm_*
    # undefined and RetroArch cannot open it; take the build before that one.
    if [ "$CORE_REPO" != "master" ] && [ "$RETROARCH_CORE" == "np2kai" ]; then
      CORE_REF="e2a8f88be5"
    fi
    # freej2me-plus: rg503's build of 2026-11-17 (f4e04d7), made for the jar
    # build_retroarch.sh builds from the current release. The core at the pin
    # drew a white, torn picture; this one plays (2026-11-21, docs/KNOWN-ISSUES.md,
    # "J2ME"). Taken alone: the branch's head also has a parallel_n64 with no 3D.
    if [ "$CORE_REPO" != "master" ] && [ "$RETROARCH_CORE" == "freej2me-plus" ]; then
      CORE_REF="91b095ca6f60255b0d975f104378fea3e5bb7693"
    fi
    # parallel_n64: rg503's build of 2026-11-14 (f56f7a2) and later draw no 3D here; yabasanshiro's
    # of 2026-11-26 (8a5b78e) needs a Cortex-A55. The builds before.
    if [ "$CORE_REPO" != "master" ] && { [ "$RETROARCH_CORE" == "parallel_n64" ] || [ "$RETROARCH_CORE" == "yabasanshiro" ]; }; then
      CORE_REF="${OLD_CORES_REF}"
    fi
    if [ "$CORE_REPO" != "master" ] && [ "$RETROARCH_CORE" == "mametiger" ]; then
      CORE_REF="${MAMETIGER_REF}"
    fi
    get_core https://github.com/christianhaitian/retroarch-cores/raw/"$CORE_REF"/"$ARCH"/"$RETROARCH_CORE"_libretro.so.zip Arkbuild/home/ark/.config/retroarch/cores/
    if [ $? -eq 0 ]; then
      printf "\n  ${RETROARCH_CORE} libretro has now been added!\n"
    else
      printf "\n  ${RETROARCH_CORE} libretro was not added!\n"
      false; verify_action
    fi
    sudo wget --retry-connrefused --retry-on-http-error=429 --waitretry=20 -t 65 -T 30 --no-check-certificate https://github.com/libretro/libretro-core-info/raw/refs/heads/master/"$RETROARCH_CORE"_libretro.info -O Arkbuild/home/ark/.config/retroarch/cores/"$RETROARCH_CORE"_libretro.info
    if [ $? -ne 0 ]; then
      if [ -f "core_info_files/${RETROARCH_CORE}_libretro.info" ]; then
	    sudo cp core_info_files/"$RETROARCH_CORE"_libretro.info Arkbuild/home/ark/.config/retroarch/cores/"$RETROARCH_CORE"_libretro.info
      fi
    fi
  fi
done <retroarch_cores.txt

# Copy other core info files not available from libretro's repo
sudo cp core_info_files/* Arkbuild/home/ark/.config/retroarch/cores/
if [[ "${BUILD_ARMHF}" == "y" ]]; then
  sudo mkdir -p Arkbuild/home/ark/.config/retroarch32/cores
  sudo cp core_info_files/* Arkbuild/home/ark/.config/retroarch32/cores/
fi

# RetroArch's GLSL shaders (libretro/glsl-shaders), which its gl driver reads: the image's default
# driver. Pinned, where the slang ones follow upstream's head: the commit after this one (5d06afc of
# 2026-12-30, "Update Pixel Transparency to 3.1") asks for float framebuffers, which the gl driver
# does not have on this GPU, and handheld/pixel_transparency.glslp with others drew a blue haze in
# place of the game, one preset a black screen, though every preset loaded without an error (found
# before 1.16 went out: docs/KNOWN-ISSUES.md, "Pixel Transparency 3.1 on the gl driver"). Move the
# pin only with tools/slangcheck's screenshots of the presets the new commit changes (--driver gl
# --shots). Empty: upstream's head.
GLSL_COMMIT="4e970d4c16a9ea46ae3426d9c339a47326d85082"
fetch_glsl_shaders() {
  # $1: the folder (made already, empty)
  if [ -n "$GLSL_COMMIT" ]; then
    sudo git init -q "$1" &&
      sudo git -C "$1" fetch --depth=1 https://github.com/libretro/glsl-shaders.git "$GLSL_COMMIT" &&
      sudo git -C "$1" checkout -q --force FETCH_HEAD
  else
    sudo git clone --depth=1 https://github.com/libretro/glsl-shaders.git "$1/"
  fi
  if [ ! -f "$1/handheld/pixel_transparency.glslp" ]; then
    echo "ERROR: RetroArch's GLSL shaders were not fetched (https://github.com/libretro/glsl-shaders)"
    exit 1
  fi
  echo "RetroArch's GLSL shaders: libretro/glsl-shaders $(sudo git -C "$1" log -1 --format='%H %cs')"
}

# Download and add retroarch assets
sudo git clone --depth=1 https://github.com/libretro/retroarch-assets.git Arkbuild/home/ark/.config/retroarch/assets/
sudo find Arkbuild/home/ark/.config/retroarch/assets/ -maxdepth 1 ! -name assets \
                                                                  ! -name glui \
                                                                  ! -name nxrgui \
                                                                  ! -name ozone \
                                                                  ! -name pkg \
                                                                  ! -name rgui \
                                                                  ! -name sounds \
                                                                  ! -name switch \
                                                                  ! -name xmb \
                                                                  ! -name COPYING -type d,f -not -path '.' -exec rm -rf {} +
# Download and add retroarch shaders
sudo mkdir -p Arkbuild/home/ark/.config/retroarch/shaders/shaders_glsl
fetch_glsl_shaders Arkbuild/home/ark/.config/retroarch/shaders/shaders_glsl
sudo rm -f Arkbuild/home/ark/.config/retroarch/shaders/shaders_glsl/{configure,Makefile}
sudo mkdir -p Arkbuild/home/ark/.config/retroarch/shaders/shaders_glsl/Sharp-Shimmerless
sudo git clone --depth=1 https://github.com/Woohyun-Kang/Sharp-Shimmerless-Shader.git Arkbuild/home/ark/.config/retroarch/shaders/shaders_glsl/Sharp-Shimmerless/
sudo rm -rf Arkbuild/home/ark/.config/retroarch/shaders/shaders_glsl/Sharp-Shimmerless/shaders_slang/
sudo mv Arkbuild/home/ark/.config/retroarch/shaders/shaders_glsl/Sharp-Shimmerless/shaders_glsl/* Arkbuild/home/ark/.config/retroarch/shaders/shaders_glsl/Sharp-Shimmerless/
sudo rm -rf Arkbuild/home/ark/.config/retroarch/shaders/shaders_glsl/Sharp-Shimmerless/shaders_glsl/

# Build libretro easyrpg from scratch since there is usually a need for a matching liblcf file for a new build
# Cache key as in build_scummvmsa.sh: our recipe's pin and a hash of it and its patches.
if [ "$CHIPSET" == "rk3562" ]; then
  EASYRPG_KEY="$(grep -oP '(?<=tag=").*?(?=")' rk3562_core_builds/scripts/easyrpg.sh | head -1)-$(cat rk3562_core_builds/scripts/easyrpg.sh rk3562_core_builds/patches/easyrpg-patch* 2>/dev/null | sha1sum | cut -c1-12)"
else
  EASYRPG_KEY="$(curl -s https://raw.githubusercontent.com/christianhaitian/${CORE_BUILDS_CHIPSET}_core_builds/refs/heads/master/scripts/easyrpg.sh | grep -oP '(?<=tag=").*?(?=")')"
fi
if [ -f "Arkbuild_package_cache/${CHIPSET}/easyrpg.tar.gz" ] && [ "$(cat Arkbuild_package_cache/${CHIPSET}/easyrpg.commit)" = "${EASYRPG_KEY}" ]; then
    sudo tar -xvzpf Arkbuild_package_cache/${CHIPSET}/easyrpg.tar.gz
else
	RA_TRIES=0
	while true
	do
	  call_chroot "cd /home/ark &&
		cd ${CHIPSET}_core_builds &&
		[ -d Player ] && rm -rf Player || echo \"Cloning into Player\" &&
		eatmydata ./builds-alt.sh easyrpg
		"
	  if [[ "$?" -ne "0" ]]; then
		RA_TRIES=$((RA_TRIES+1))
		if [ "$RA_TRIES" -ge 3 ]; then
			echo "ERROR: retroarch step failed $RA_TRIES times in a row; stopping the build"
			echo "       rather than going on without it. See the errors above."
			exit 1
		fi
		sleep 30
		continue
	  else
		break
	  fi
	done
	sudo cp Arkbuild/home/ark/${CHIPSET}_core_builds/cores64/easyrpg_libretro.so Arkbuild/home/ark/.config/retroarch/cores/
	sudo cp Arkbuild/home/ark/${CHIPSET}_core_builds/cores64/liblcf.so.0 Arkbuild/usr/lib/aarch64-linux-gnu/
	if [ -f "Arkbuild_package_cache/${CHIPSET}/easyrpg.tar.gz" ]; then
	  sudo rm -f Arkbuild_package_cache/${CHIPSET}/easyrpg.tar.gz
	fi
	if [ -f "Arkbuild_package_cache/${CHIPSET}/easyrpg.commit" ]; then
	  sudo rm -f Arkbuild_package_cache/${CHIPSET}/easyrpg.commit
	fi
	sudo tar -czpf Arkbuild_package_cache/${CHIPSET}/easyrpg.tar.gz Arkbuild/home/ark/.config/retroarch/cores/easyrpg_libretro.so Arkbuild/usr/lib/aarch64-linux-gnu/liblcf.so.0
	echo "${EASYRPG_KEY}" > Arkbuild_package_cache/${CHIPSET}/easyrpg.commit
fi

# RK3562: build here the cores whose rg503 builds are for the RK3566's
# Cortex-A55 and die on this A53 (inline LSE atomics, see docs/KNOWN-ISSUES.md),
# or are built with no optimisation at all (onscripter), over the downloaded
# ones. Each is cached by its recipe and, unless the recipe pins a commit, the
# upstream head; a failed build keeps the downloaded core and caches nothing.
build_a53_core() {  # builds-alt target, upstream git URL or "pinned", cores it makes...
  local target=$1 url=$2; shift 2
  local recipe key cache files c
  recipe=$(cat ${CHIPSET}_core_builds/scripts/${target}.sh ${CHIPSET}_core_builds/patches/${target}-patch* 2>/dev/null | sha1sum | cut -c1-12)
  key=${recipe}
  [ "$url" != "pinned" ] && key="$(git ls-remote $url HEAD | cut -f1)-${recipe}"
  cache=Arkbuild_package_cache/${CHIPSET}/${target}-a53
  files=""
  for c in "$@"; do files="$files Arkbuild/home/ark/.config/retroarch/cores/${c}_libretro.so"; done
  if [ -f "$cache.tar.gz" ] && [ "$(cat $cache.commit 2>/dev/null)" == "$key" ]; then
    sudo tar -xvzpf $cache.tar.gz
    return
  fi
  # Azahar builds with clang: with its amd64 build when it can (xtool.sh),
  # which runs natively; under qemu the core takes nine and a half hours.
  local xenv=""
  if [ "$target" == "azahar" ]; then
    call_chroot "dpkg -s clang >/dev/null 2>&1 || (apt-get -y update && eatmydata apt-get -y install clang)"
    if setup_xtool; then
      mount_xtool
      xenv="CLANG_CC=${XTOOL_LLVM}/bin/aarch64-linux-gnu-clang CLANG_CXX=${XTOOL_LLVM}/bin/aarch64-linux-gnu-clang++"
    fi
  fi
  call_chroot "cd /home/ark/${CHIPSET}_core_builds && ${xenv} eatmydata ./builds-alt.sh ${target}"
  umount_xtool
  for c in "$@"; do
    if [ ! -f Arkbuild/home/ark/${CHIPSET}_core_builds/cores64/${c}_libretro.so ]; then
      echo "${c} did not build; the image keeps rg503's (see above for what is wrong with it)"
      return
    fi
  done
  for c in "$@"; do
    sudo cp Arkbuild/home/ark/${CHIPSET}_core_builds/cores64/${c}_libretro.so Arkbuild/home/ark/.config/retroarch/cores/
  done
  sudo rm -f $cache.tar.gz $cache.commit
  sudo tar -czpf $cache.tar.gz $files
  echo "$key" | sudo tee $cache.commit >/dev/null
}
if [ "$CHIPSET" == "rk3562" ]; then
  build_a53_core mupen64plus-nx https://github.com/libretro/mupen64plus-libretro-nx.git mupen64plus_next
  build_a53_core flycast pinned flycast flycast_rumble
  build_a53_core puzzlescript https://github.com/nwhitehead/pzretro.git puzzlescript
  build_a53_core samecdi https://github.com/libretro/same_cdi.git same_cdi
  # Opera (3DO) and SwanStation (PS1): rg503's builds are of 2024, from before the cores got a
  # built-in BIOS (Opera Boot 2026-10, OpenBIOS 2026-03). Without a BIOS file the one stayed on a
  # black screen and the other did not load the game; these start it. Pinned in their recipes.
  build_a53_core opera pinned opera
  build_a53_core swanstation pinned swanstation
  # rg503's is -O0 since upstream dropped its Makefile for a CMakeLists with no
  # build type; onscripter.sh now asks for Release
  build_a53_core onscripter https://github.com/iyzsong/onscripter-libretro.git onscripter
  # armGBA, a GBA core written for ARM (christianhaitian's recipe, pinned in ours): a choice
  # beside mGBA, which stays the default; 1-2 points of CPU less in our tries (docs/TODO.md)
  # arqGBA since 1.14 (the project renamed; the core arq_gba, ota/hooks/1.14-arq-cores.sh)
  build_a53_core arqgba pinned arq_gba
  # armN64, the same author's low-level N64 core (christianhaitian's recipe of 2026-11-11, pinned
  # in ours and built for the Cortex-A53): a choice in EMULATOR SETTINGS, last in the list;
  # parallel_n64 stays the default. As fast here as the cores the image has with our two
  # patches, which let its GL renderer draw in RetroArch's gl driver; unpatched it draws on the
  # CPU at two thirds of the speed (docs/TODO.md, "Upstream updates for 1.9")
  # armN64 2c1889c stays in 1.14: arqN64 1.8.1 (its renamed successor) was slower here
  build_a53_core armn64 pinned armn64
  # Nintendo 3DS: not in rg503's set at all, built here from a pinned release
  build_a53_core azahar pinned azahar
  # Zeebo: zeebx (ZeebxTeam/zeebx-emu), a Rust core, not in rg503's set; its recipe fetches a
  # pinned official Rust toolchain into the core builds directory (~50 min under qemu, cached)
  build_a53_core zeebx-lr pinned zeebx
  # Gamate (1.14): superwhizkid (ryanmsartor/superwhizkid), pinned in gamate.sh; it runs games on
  # its own clean-room BIOS, assembled with cc65 at build time: installed for the build when the
  # cache is stale, and purged after it
  gamate_key=$(cat ${CHIPSET}_core_builds/scripts/gamate.sh ${CHIPSET}_core_builds/patches/gamate-patch* 2>/dev/null | sha1sum | cut -c1-12)
  gamate_cc65=""
  if { [ ! -f Arkbuild_package_cache/${CHIPSET}/gamate-a53.tar.gz ] || \
       [ "$(cat Arkbuild_package_cache/${CHIPSET}/gamate-a53.commit 2>/dev/null)" != "$gamate_key" ]; } && \
     ! call_chroot "dpkg -s cc65 >/dev/null 2>&1"; then
    call_chroot "apt-get -y update && eatmydata apt-get -y install cc65" && gamate_cc65=1
  fi
  build_a53_core gamate pinned superwhizkid
  if [ -n "$gamate_cc65" ]; then
    call_chroot "apt-get -y purge cc65"
  fi
  # and its cheat database: GammaOS's cheats3ds.zip (CTRPF, 60FPS and Sharkive Action Replay
  # codes, one <title id>.txt per game, 752 games), which the core merges into the cheats folder
  # shared with GammaOS when a game starts (azahar-patch-017)
  AZ_CHEATS_URL="https://raw.githubusercontent.com/TheGammaSqueeze/GammaOSNextDistribution-14/dbb613ef825f6f069ce6335c987e2b072b9af926/frameworks/base/cmds/azahar-nano/assets/cheats3ds.zip"
  AZ_CHEATS_SHA256="62efa9af3858a2ebf6a01701846646701bf2f18b3b218408f0a64af9cc01cd38"
  AZ_CHEATS_ZIP=Arkbuild_package_cache/${CHIPSET}/cheats3ds.zip
  if [ "$(sha256sum ${AZ_CHEATS_ZIP} 2>/dev/null | cut -c1-64)" != "${AZ_CHEATS_SHA256}" ]; then
    sudo wget -t 3 -T 60 -O ${AZ_CHEATS_ZIP}.part "${AZ_CHEATS_URL}" && sudo mv ${AZ_CHEATS_ZIP}.part ${AZ_CHEATS_ZIP}
  fi
  if [ "$(sha256sum ${AZ_CHEATS_ZIP} 2>/dev/null | cut -c1-64)" == "${AZ_CHEATS_SHA256}" ]; then
    sudo rm -rf Arkbuild/usr/share/azahar/cheats3ds
    sudo mkdir -p Arkbuild/usr/share/azahar/cheats3ds
    sudo unzip -q -o ${AZ_CHEATS_ZIP} -d Arkbuild/usr/share/azahar/cheats3ds
  else
    echo "cheats3ds.zip did not download or has another checksum; the image ships no 3DS cheats"
  fi
fi

# Build freej2me-lr.jar and freej2me-plus-lr.jar
if [ -f "Arkbuild_package_cache/${CHIPSET}/freej2me-plus.tar.gz" ] && [ "$(cat Arkbuild_package_cache/${CHIPSET}/freej2me-plus.commit)" = "$(curl --silent https://api.github.com/repos/TASEmulators/freej2me-plus/releases | grep '"tag_name":' | head -n 1 | sed -E 's/.*"([^"]+)".*/\1/')" ]; then
    sudo tar -xvzpf Arkbuild_package_cache/${CHIPSET}/freej2me-plus.tar.gz
else
   call_chroot "cd /home/ark &&
		cd ${CHIPSET}_core_builds &&
		[ -d freej2me-plus ] && rm -rf freej2me-plus || echo \"Cloning into freej2me-plus\" &&
		git clone --recursive https://github.com/TASEmulators/freej2me-plus.git &&
		cd freej2me-plus &&
		sed -i '/source\.version\|target\.version/s/value=\"[^\"]*\"/value=\"1.8\"/' build.xml &&
		ant
		"
   sudo mkdir -p Arkbuild/usr/local/bin/freej2me_files/
   # ant builds freej2me_plus-lr.jar, with an underscore; everything downstream
   # wants freej2me-plus-lr.jar, with a hyphen. Rename on the way in rather than
   # patching build.xml, which is where the previous attempt at this went stale.
   sudo cp Arkbuild/home/ark/${CHIPSET}_core_builds/freej2me-plus/build/freej2me_plus-lr.jar \
           Arkbuild/usr/local/bin/freej2me_files/freej2me-plus-lr.jar
   if [ -f "Arkbuild_package_cache/${CHIPSET}/freej2me-plus.tar.gz" ]; then
	  sudo rm -f Arkbuild_package_cache/${CHIPSET}/freej2me-plus.tar.gz
   fi
   if [ -f "Arkbuild_package_cache/${CHIPSET}/freej2me-plus.commit" ]; then
	  sudo rm -f Arkbuild_package_cache/${CHIPSET}/freej2me-plus.commit
   fi
   if sudo test -s Arkbuild/usr/local/bin/freej2me_files/freej2me-plus-lr.jar; then
     sudo tar -czpf Arkbuild_package_cache/${CHIPSET}/freej2me-plus.tar.gz Arkbuild/usr/local/bin/freej2me_files/freej2me-plus-lr.jar
     sudo curl --silent https://api.github.com/repos/TASEmulators/freej2me-plus/releases | grep '"tag_name":' | head -n 1 | sed -E 's/.*"([^"]+)".*/\1/' > Arkbuild_package_cache/${CHIPSET}/freej2me-plus.commit
   else
     echo "freej2me-plus produced no jar - not caching, so the next build retries."
   fi
fi
# freej2me's frame limiter: patch-freej2me-fps.py makes "Game FPS Limit 60" (the
# default) give 60 fps, not 42 (docs/KNOWN-ISSUES.md, "J2ME: freej2me at 42 fps").
# The cache key carries the patch, so a cached jar from before it is rebuilt.
FJ_KEY="$(curl -s https://api.github.com/repos/hex007/freej2me/commits/master | jq -r '.sha')+fps-$(sha256sum scripts/rk3562/patch-freej2me-fps.py | cut -c1-12)"
if [ -f "Arkbuild_package_cache/${CHIPSET}/freej2me.tar.gz" ] && [ "$(cat Arkbuild_package_cache/${CHIPSET}/freej2me.commit)" == "${FJ_KEY}" ]; then
    sudo tar -xvzpf Arkbuild_package_cache/${CHIPSET}/freej2me.tar.gz
else
   sudo install -m 755 scripts/rk3562/patch-freej2me-fps.py Arkbuild/home/ark/patch-freej2me-fps.py
   call_chroot "cd /home/ark &&
		cd ${CHIPSET}_core_builds &&
		[ -d freej2me ] && rm -rf freej2me || echo \"Cloning into freej2me\" &&
		git clone --recursive https://github.com/hex007/freej2me.git &&
		cd freej2me &&
		python3 /home/ark/patch-freej2me-fps.py src/org/recompile/freej2me/Libretro.java &&
		ant
		"
   verify_action
   sudo rm -f Arkbuild/home/ark/patch-freej2me-fps.py
   sudo mkdir -p Arkbuild/usr/local/bin/freej2me_files/
   sudo cp Arkbuild/home/ark/${CHIPSET}_core_builds/freej2me/build/freej2me-lr.jar Arkbuild/usr/local/bin/freej2me_files/
   if [ -f "Arkbuild_package_cache/${CHIPSET}/freej2me.tar.gz" ]; then
	  sudo rm -f Arkbuild_package_cache/${CHIPSET}/freej2me.tar.gz
   fi
   if [ -f "Arkbuild_package_cache/${CHIPSET}/freej2me.commit" ]; then
	  sudo rm -f Arkbuild_package_cache/${CHIPSET}/freej2me.commit
   fi
   sudo tar -czpf Arkbuild_package_cache/${CHIPSET}/freej2me.tar.gz Arkbuild/usr/local/bin/freej2me_files/freej2me-lr.jar
   echo "${FJ_KEY}" | sudo tee Arkbuild_package_cache/${CHIPSET}/freej2me.commit > /dev/null
fi

if [[ "${BUILD_ARMHF}" == "y" ]]; then
	if [ -f "Arkbuild_package_cache/${CHIPSET}/retroarch32_${UNIT}.tar.gz" ] && [ "$(cat Arkbuild_package_cache/${CHIPSET}/retroarch32_${UNIT}.commit)" == "${RETROARCH32_KEY}" ]; then
      sudo tar -xvzpf Arkbuild_package_cache/${CHIPSET}/retroarch32_${UNIT}.tar.gz
	else
		setup_arkbuild32
		sudo chroot Arkbuild32/ mkdir -p /home/ark
		RA_TRIES=0
		while true
		do
		  # Restore core_builds patches to pristine state before device-specific modifications.
		  # Prevents cross-contamination when building multiple devices with shared Arkbuild32.
		  sudo git -C Arkbuild32/home/ark/${CHIPSET}_core_builds checkout -- patches/ 2>/dev/null || true
		  # For rk3562 the 32-bit chroot used to get core_builds from a plain
		  # "git clone christianhaitian/rk3566_core_builds" with the rk3562 patches
		  # copied on top.  That leaves the union of two patch sets: the miniloong
		  # patches from upstream touch the same lines of drm_go2_ctx.c as
		  # retroarch-patch-0000-rk3562-rotation-90, so patch reports
		  # "Reversed (or previously applied) patch detected", builds-alt.sh stops,
		  # and the retry loop above span forever.  Use the very same local fork the
		  # 64-bit build uses, so both chroots see one consistent patch set.
		  if [ "$CHIPSET" == "rk3562" ] && [ ! -f "Arkbuild32/home/ark/${CHIPSET}_core_builds/.darkos-local-fork" ]; then
		    echo "Replacing the 32-bit chroot's core_builds with the local rk3562 fork..."
		    sudo rm -rf Arkbuild32/home/ark/${CHIPSET}_core_builds
		    sudo mkdir -p Arkbuild32/home/ark
		    sudo cp -a rk3562_core_builds Arkbuild32/home/ark/${CHIPSET}_core_builds
		    sudo touch Arkbuild32/home/ark/${CHIPSET}_core_builds/.darkos-local-fork
		    sudo chown -R 1000:1000 Arkbuild32/home/ark/${CHIPSET}_core_builds
		  fi
		  # Copy dArkOS-specific RetroArch patches into core_builds patches dir (32-bit)
		  if ls retroarch-patches/retroarch-patch-* 1>/dev/null 2>&1; then
		    echo "Injecting dArkOS RetroArch patches (32-bit)..."
		    sudo cp retroarch-patches/retroarch-patch-* Arkbuild32/home/ark/${CHIPSET}_core_builds/patches/
		  fi
		  # Remove rotation patches for landscape-native devices (32-bit)
		  if [ "$CHIPSET" == "rk3562" ] && [ "$UNIT" != "rg52mini" ]; then
		    sudo rm -f Arkbuild32/home/ark/${CHIPSET}_core_builds/patches/retroarch-patch-0000-rk3562-rotation-90.patch
		    sudo rm -f Arkbuild32/home/ark/${CHIPSET}_core_builds/patches/retroarch-patch-0008-norotation-rga.patch
		    sudo rm -f Arkbuild32/home/ark/${CHIPSET}_core_builds/patches/retroarch-patch-0016-rk3562-oga-rotation-90.patch
		    sudo rm -f Arkbuild32/home/ark/${CHIPSET}_core_builds/patches/retroarch-patch-0025-rk3562-landscape-output-no-rotation.patch
		  fi
		  # 32-bit uses the same GO2_ROTATION_DEGREES_90 as 64-bit.
		  # (Previously reverted to 270 based on incorrect GBM buffer orientation theory.)
		  call_chroot32 "cd /home/ark &&
			if [ ! -d ${CHIPSET}_core_builds ]; then git clone https://github.com/christianhaitian/${CORE_BUILDS_CHIPSET}_core_builds.git ${CHIPSET}_core_builds; fi &&
			cd ${CHIPSET}_core_builds &&
			chmod 777 builds-alt.sh &&
			[ -d retroarch ] && rm -rf retroarch* || echo \"Cloning into retroarch\" &&
			./builds-alt.sh retroarch
			"
		  if [[ "$?" -ne "0" ]]; then
			RA_TRIES=$((RA_TRIES+1))
			if [ "$RA_TRIES" -ge 3 ]; then
				echo "ERROR: retroarch step failed $RA_TRIES times in a row; stopping the build"
				echo "       rather than going on without it. See the errors above."
				exit 1
			fi
			sleep 30
			continue
		  else
			break
		  fi
		done
		sudo mkdir -p Arkbuild/home/ark/.config/retroarch32/filters/video
		sudo mkdir -p Arkbuild/home/ark/.config/retroarch32/filters/audio
		sudo mkdir -p Arkbuild/home/ark/.config/retroarch32/autoconfig/udev
		if [ "$UNIT" == "rgb10" ] || [ "$UNIT" == "rk2020" ]; then
		  sudo cp Arkbuild32/home/ark/${CHIPSET}_core_builds/retroarch32/retroarch32.${CHIPSET}.rot Arkbuild/opt/retroarch/bin/retroarch32
		elif [ "$CHIPSET" == "rk3562" ]; then
		  # RK3562: always use retroarch32-rgarotated (the first binary produced by builds-alt.sh).
		  # On rg52mini it has rotation patches applied; on landscape devices (rg43h) the rotation
		  # patches are removed so it's a normal unrotated build despite the misleading name.
		  sudo cp Arkbuild32/home/ark/${CHIPSET}_core_builds/retroarch32/retroarch32-rgarotated Arkbuild/opt/retroarch/bin/retroarch32
		elif [ "$CHIPSET" == "rk3566" ]; then
		  sudo cp Arkbuild32/home/ark/${CHIPSET}_core_builds/retroarch32/retroarch32 Arkbuild/opt/retroarch/bin/retroarch32
		else
		  sudo cp Arkbuild32/home/ark/${CHIPSET}_core_builds/retroarch32/retroarch32.${CHIPSET}.unrot Arkbuild/opt/retroarch/bin/retroarch32
		fi
		sudo cp -a Arkbuild32/home/ark/${CHIPSET}_core_builds/retroarch/gfx/video_filters/*.so Arkbuild/home/ark/.config/retroarch32/filters/video/
		sudo cp -a Arkbuild32/home/ark/${CHIPSET}_core_builds/retroarch/gfx/video_filters/*.filt Arkbuild/home/ark/.config/retroarch32/filters/video/
		sudo cp -a Arkbuild32/home/ark/${CHIPSET}_core_builds/retroarch/libretro-common/audio/dsp_filters/*.so Arkbuild/home/ark/.config/retroarch32/filters/audio/
		sudo cp -a Arkbuild32/home/ark/${CHIPSET}_core_builds/retroarch/libretro-common/audio/dsp_filters/*.dsp Arkbuild/home/ark/.config/retroarch32/filters/audio/
		if [ -f "Arkbuild_package_cache/${CHIPSET}/retroarch32_${UNIT}.tar.gz" ]; then
	      sudo rm -f Arkbuild_package_cache/${CHIPSET}/retroarch32_${UNIT}.tar.gz
		fi
		if [ -f "Arkbuild_package_cache/${CHIPSET}/retroarch32_${UNIT}.commit" ]; then
	      sudo rm -f Arkbuild_package_cache/${CHIPSET}/retroarch32_${UNIT}.commit
		fi
		# 32-bit RetroArch bundles g13p0 on rk3562 (the 32-bit g29p1 blob crashes); 64-bit uses $whichmali
		if [ "${whichmali_bsp}" == "true" ]; then
		  MALI_LIB="libmali-bifrost-g52-g13p0-gbm.so"
		else
		  MALI_LIB="${whichmali}"
		fi
		sudo tar -czpf Arkbuild_package_cache/${CHIPSET}/retroarch32_${UNIT}.tar.gz Arkbuild/opt/retroarch/bin/retroarch32 Arkbuild/home/ark/.config/retroarch32/ Arkbuild/usr/lib/arm-linux-gnueabihf/libSDL2-2.0.so.0.${extension} Arkbuild/usr/lib/arm-linux-gnueabihf/librga.so* Arkbuild/usr/lib/arm-linux-gnueabihf/libgo2.so* Arkbuild/usr/lib/arm-linux-gnueabihf/${MALI_LIB} Arkbuild/usr/lib/arm-linux-gnueabihf/{libEGL.so,libEGL.so.1,libEGL.so.1.1.0,libGLES_CM.so,libGLES_CM.so.1,libGLESv1_CM.so,libGLESv1_CM.so.1,libGLESv1_CM.so.1.1.0,libGLESv2.so,libGLESv2.so.2,libGLESv2.so.2.0.0,libGLESv2.so.2.1.0,libGLESv3.so,libGLESv3.so.3,libgbm.so,libgbm.so.1,libgbm.so.1.0.0,libmali.so,libmali.so.1,libMaliOpenCL.so,libOpenCL.so,libwayland-egl.so,libwayland-egl.so.1,libwayland-egl.so.1.0.0,libMali.so}
		echo "${RETROARCH32_KEY}" > Arkbuild_package_cache/${CHIPSET}/retroarch32_${UNIT}.commit
	fi
	sudo cp retroarch32/configs/retroarch.cfg.${UNIT} Arkbuild/home/ark/.config/retroarch32/retroarch.cfg
	sudo cp retroarch32/configs/retroarch.cfg.spectate Arkbuild/home/ark/.config/retroarch32/retroarch.cfg.spectate
	sudo cp retroarch32/configs/retroarch.cfg.bak.${UNIT} Arkbuild/home/ark/.config/retroarch32/retroarch.cfg.bak
	sudo cp retroarch32/configs/retroarch-core-options.cfg.${UNIT} Arkbuild/home/ark/.config/retroarch32/retroarch-core-options.cfg
	sudo cp retroarch32/configs/retroarch-core-options.cfg.bak.${UNIT} Arkbuild/home/ark/.config/retroarch32/retroarch-core-options.cfg.bak
	sudo cp retroarch32/configs/controller/*.cfg Arkbuild/home/ark/.config/retroarch32/autoconfig/udev/
	sudo cp retroarch32/scripts/retroarch32 Arkbuild/usr/local/bin/
	sudo cp retroarch32/scripts/retroarch32.sh Arkbuild/opt/cmds
	call_chroot "chown -R ark:ark /opt/"
	sudo chmod 777 Arkbuild/opt/cmds/*
	sudo chmod 777 Arkbuild/usr/local/bin/retroarch32
	sudo chmod 777 Arkbuild/opt/retroarch/bin/*
	# Add cores requested from retroarch_cores32
	if [ "$CHIPSET" == "rk3326" ]; then
	  CORE_REPO="master"
	else
	  CORE_REPO="${RETROARCH_CORES_COMMIT}"
	fi
	ARCH="arm7hf"
	sudo mkdir -p Arkbuild/home/ark/.config/retroarch32/cores
	while read RETROARCH_CORE32; do
	  if [[ ! "$RETROARCH_CORE32" =~ ^# ]]; then
		echo -e "Adding ${RETROARCH_CORE32} libretro core\n"
		get_core https://github.com/christianhaitian/retroarch-cores/raw/"$CORE_REPO"/"$ARCH"/"$RETROARCH_CORE32"_libretro.so.zip Arkbuild/home/ark/.config/retroarch32/cores/
		if [ $? -eq 0 ]; then
		  printf "\n  ${RETROARCH_CORE32} libretro has now been added!\n"
		else
		  printf "\n  ${RETROARCH_CORE32} libretro was not added!\n"
		  false; verify_action
		fi
		sudo wget --retry-connrefused --retry-on-http-error=429 --waitretry=20 -t 65 -T 30 --no-check-certificate https://github.com/libretro/libretro-core-info/raw/refs/heads/master/"$RETROARCH_CORE32"_libretro.info -O Arkbuild/home/ark/.config/retroarch32/cores/"$RETROARCH_CORE32"_libretro.info
		if [ $? -ne 0 ]; then
		  if [ -f "core_info_files/${RETROARCH_CORE32}_libretro.info" ]; then
			sudo cp core_info_files/"$RETROARCH_CORE32"_libretro.info Arkbuild/home/ark/.config/retroarch32/cores/"$RETROARCH_CORE32"_libretro.info
		  fi
		fi
	  fi
	done <retroarch_cores32.txt

	# Download and add retroarch assets
	sudo git clone --depth=1 https://github.com/libretro/retroarch-assets.git Arkbuild/home/ark/.config/retroarch32/assets/
	sudo find Arkbuild/home/ark/.config/retroarch32/assets/ -maxdepth 1 ! -name assets \
																	  ! -name glui \
																	  ! -name nxrgui \
																	  ! -name ozone \
																	  ! -name pkg \
																	  ! -name rgui \
																	  ! -name sounds \
																	  ! -name switch \
																	  ! -name xmb \
																	  ! -name COPYING -type d,f -not -path '.' -exec rm -rf {} +

	# Download and add retroarch shaders
	sudo mkdir -p Arkbuild/home/ark/.config/retroarch32/shaders/shaders_glsl
	fetch_glsl_shaders Arkbuild/home/ark/.config/retroarch32/shaders/shaders_glsl
	sudo rm -f Arkbuild/home/ark/.config/retroarch32/shaders/shaders_glsl/{configure,Makefile}
	sudo mkdir -p Arkbuild/home/ark/.config/retroarch32/shaders/shaders_glsl/Sharp-Shimmerless
	sudo git clone --depth=1 https://github.com/Woohyun-Kang/Sharp-Shimmerless-Shader.git Arkbuild/home/ark/.config/retroarch32/shaders/shaders_glsl/Sharp-Shimmerless/
	sudo rm -rf Arkbuild/home/ark/.config/retroarch32/shaders/shaders_glsl/Sharp-Shimmerless/shaders_slang/
	sudo mv Arkbuild/home/ark/.config/retroarch32/shaders/shaders_glsl/Sharp-Shimmerless/shaders_glsl/* Arkbuild/home/ark/.config/retroarch32/shaders/shaders_glsl/Sharp-Shimmerless/
	sudo rm -rf Arkbuild/home/ark/.config/retroarch32/shaders/shaders_glsl/Sharp-Shimmerless/shaders_glsl/
fi
# dArkOS RG52 Mini: RetroArch's slang shaders as well (the owner, 2026-11-24: so that no one has to fetch
# them): its Vulkan driver reads only these (Azahar runs on Vulkan; gl reads the GLSL ones). One copy, in
# the 64-bit RetroArch's shader dir, which retroarch-next's cfg names too; retroarch32 has no Vulkan.
# About 84 MB; the GLSL clones' .git (24 MB each, and Sharp-Shimmerless' inside them; nothing reads
# them) goes, and ota/hooks/all-drop-shader-leftovers.sh removes them from updated cards.
# Cloned through utils.sh's git(), which tries again on a network failure (sudo git would not), and a
# missing copy stops the build: an image without them would also make the next update delete them from
# every console that has them.
# Upstream's newest at each build (the owner, 2026-11-28: the new ones, but checked: before a release the
# presets the new set changes are loaded on the console with the previous release's set and the new one,
# tools/slangcheck and docs/OTA.md, "Release procedure"). SLANG_COMMIT pins a commit instead, for a set
# that check finds broken until upstream mends it. 1.13 has 02bf134 (2026-11-20). The commit taken goes
# to the build's log and Arkbuild_package_cache/<chipset>/slang-shaders.commit.
SLANG_COMMIT=""
if [ "$CHIPSET" == "rk3562" ]; then
  sudo rm -rf Arkbuild/home/ark/.config/retroarch/shaders/shaders_slang
  slangtmp=$(mktemp -d)
  if [ -n "$SLANG_COMMIT" ]; then
    git init -q "$slangtmp/shaders_slang" &&
      git -C "$slangtmp/shaders_slang" fetch --depth=1 https://github.com/libretro/slang-shaders.git "$SLANG_COMMIT" &&
      git -C "$slangtmp/shaders_slang" checkout -q --force FETCH_HEAD
  else
    git clone --depth=1 https://github.com/libretro/slang-shaders.git "$slangtmp/shaders_slang"
  fi &&
    { echo "RetroArch's slang shaders: libretro/slang-shaders $(git -C "$slangtmp/shaders_slang" log -1 --format='%H %cs')" |
        tee "Arkbuild_package_cache/${CHIPSET}/slang-shaders.commit" || true; } &&
    rm -rf "$slangtmp"/shaders_slang/{.git,configure,Makefile} &&
    sudo mkdir -p Arkbuild/home/ark/.config/retroarch/shaders &&
    sudo mv "$slangtmp/shaders_slang" Arkbuild/home/ark/.config/retroarch/shaders/
  rm -rf "$slangtmp"
  if [ ! -f Arkbuild/home/ark/.config/retroarch/shaders/shaders_slang/crt/crt-geom.slangp ]; then
    echo "ERROR: RetroArch's slang shaders were not fetched (https://github.com/libretro/slang-shaders)"
    exit 1
  fi
  sudo rm -rf Arkbuild/home/ark/.config/retroarch/shaders/shaders_glsl/.git Arkbuild/home/ark/.config/retroarch32/shaders/shaders_glsl/.git \
    Arkbuild/home/ark/.config/retroarch/shaders/shaders_glsl/Sharp-Shimmerless/.git \
    Arkbuild/home/ark/.config/retroarch32/shaders/shaders_glsl/Sharp-Shimmerless/.git
fi
call_chroot "chown -R ark:ark /home/ark/.config/"
