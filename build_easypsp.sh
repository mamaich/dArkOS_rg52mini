#!/bin/bash
# EasyPSP's GPL archive has the PPSSPP source, submodules and SDL3_ttf.
# Use dArkOS's SDL3, Vulkan loader and Mali driver. No BananaOS runtime.
(
    set -eo pipefail
    EASYPSP_TAG="v0.0.5"
    sha=765326a78fd4632bb141cd008f06c0f8ec9336eea7c9198d1ecaa953ccd4ca06
    cache="Arkbuild_package_cache/$CHIPSET"
    archive="easypsp-${EASYPSP_TAG#v}-gpl-sources.tar.gz"
    pkg="$cache/easypsp.tar.gz"
    work=/home/ark/easypsp-build
    src="Arkbuild$work"
    key=$(cat build_easypsp.sh easypsp/{build.sh,rg52.patch,controls.ini,ppsspp.ini} \
        ppsspp/gamecontrollerdb.txt.rg52mini \
        "$cache/sdl3.commit" | sha256sum | cut -d' ' -f1)
    if [ -f "$pkg" ] && [ "$(cat "$cache/easypsp.commit" 2>/dev/null)" = "$key" ]; then
        sudo tar -xzpf "$pkg" -C Arkbuild
        exit 0
    fi

    if [ ! -f "$cache/$archive" ]; then
        sudo wget -O "$cache/$archive.part" \
            "https://github.com/artmanul7/easypsp/releases/download/$EASYPSP_TAG/$archive"
        echo "$sha  $cache/$archive.part" | sha256sum -c -
        sudo mv "$cache/$archive.part" "$cache/$archive"
    fi
    echo "$sha  $cache/$archive" | sha256sum -c -
    sudo rm -rf "$src"
    sudo mkdir -p "$src"
    sudo tar -xzf "$cache/$archive" -C "$src" source SDL3_ttf
    sudo patch -d "$src/source" -p1 --fuzz=0 < easypsp/rg52.patch
    sudo cp easypsp/{build.sh,controls.ini,ppsspp.ini} "$src/"
    sudo cp ppsspp/gamecontrollerdb.txt.rg52mini "$src/gamecontrollerdb.txt"
    call_chroot "bash $work/build.sh"
    sudo tar -czpf "$pkg.new" -C "$src/stage" opt/easypsp
    sudo mv "$pkg.new" "$pkg"
    echo "$key" | sudo tee "$cache/easypsp.commit" >/dev/null
    sudo tar -xzpf "$pkg" -C Arkbuild
    sudo rm -rf "$src"
)
verify_action
