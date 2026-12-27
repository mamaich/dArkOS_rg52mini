#!/bin/bash

# Build and install applewin standalone emulator (sa2, SDL3)
# AppleWin is pinned in the recipe (rk3562_core_builds/scripts/applewinsa.sh, commit=, since 2026-12-27), and
# sa2 is SDL3-only since then: built against the image's SDL3, so build_rg52mini.sh sources this after
# build_sdl3.sh; its SDL3_image is private to it, in /opt/applewin/lib (sa2's RUNPATH). The cache key is the
# commit, the recipe with its patches and SDL3's key. Without SDL3 (build_sdl3.sh warns and goes on when it
# does not build) there is no AppleWin; Apple II games still have linapple.
if [ "$CHIPSET" = "rk3562" ] && [ ! -f Arkbuild/usr/lib/aarch64-linux-gnu/cmake/SDL3/SDL3Config.cmake ]; then
  echo "WARNING: no SDL3 in the image; AppleWin (sa2) is not built."
  return 0
fi
APPLEWIN_COMMIT=$(grep -oP '(?<=^commit=")[0-9a-f]+' ${CHIPSET}_core_builds/scripts/applewinsa.sh 2>/dev/null)
APPLEWIN_KEY="${APPLEWIN_COMMIT}-$(cat ${CHIPSET}_core_builds/scripts/applewinsa.sh ${CHIPSET}_core_builds/patches/AppleWinsa-patch* \
  "Arkbuild_package_cache/${CHIPSET}/sdl3.commit" 2>/dev/null | sha1sum | cut -c1-12)"
if [ -f "Arkbuild_package_cache/${CHIPSET}/applewinsa.tar.gz" ] && [ -n "${APPLEWIN_COMMIT}" ] && [ "$(cat Arkbuild_package_cache/${CHIPSET}/applewinsa.commit)" == "${APPLEWIN_KEY}" ]; then
    sudo tar -xvzpf Arkbuild_package_cache/${CHIPSET}/applewinsa.tar.gz
else
	call_chroot "cd /home/ark &&
	  cd ${CHIPSET}_core_builds &&
	  chmod 777 builds-alt.sh &&
	  eatmydata ./builds-alt.sh applewinsa
	  "
	verify_action
	sudo mkdir -p Arkbuild/opt/applewin
	sudo cp -R Arkbuild/home/ark/${CHIPSET}_core_builds/applewinsa-64/applewin Arkbuild/opt/applewin/
	sudo cp -R Arkbuild/home/ark/${CHIPSET}_core_builds/applewinsa-64/bin/ Arkbuild/opt/applewin/
	sudo cp -R Arkbuild/home/ark/${CHIPSET}_core_builds/applewinsa-64/resource/ Arkbuild/opt/applewin/
	sudo cp -R Arkbuild/home/ark/${CHIPSET}_core_builds/applewinsa-64/lib/ Arkbuild/opt/applewin/
	sudo cp Arkbuild/home/ark/${CHIPSET}_core_builds/applewinsa-64/SDL3_image-LICENSE.txt Arkbuild/opt/applewin/
	if [ -f "Arkbuild_package_cache/${CHIPSET}/applewinsa.tar.gz" ]; then
	  sudo rm -f Arkbuild_package_cache/${CHIPSET}/applewinsa.tar.gz
	fi
	if [ -f "Arkbuild_package_cache/${CHIPSET}/applewinsa.commit" ]; then
	  sudo rm -f Arkbuild_package_cache/${CHIPSET}/applewinsa.commit
	fi
	echo "${APPLEWIN_KEY}" | sudo tee Arkbuild_package_cache/${CHIPSET}/applewinsa.commit > /dev/null
	sudo tar -czpf Arkbuild_package_cache/${CHIPSET}/applewinsa.tar.gz Arkbuild/opt/applewin/
fi

call_chroot "chown -R ark:ark /opt/"
sudo chmod 777 Arkbuild/opt/applewin/applewin
