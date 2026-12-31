#!/bin/bash
#
# Mesa for the panfrost GPU mode (RG52 Mini), in a directory of its own for each architecture:
#
#   /usr/lib/aarch64-linux-gnu/panfrost      GL, GLES, EGL, gbm and Vulkan (PanVK)
#   /usr/lib/arm-linux-gnueabihf/panfrost    GL, GLES, EGL and gbm
#
# The mode is the image's second GPU driver stack, chosen by a reboot: the open kernel driver
# (build_panfrost.sh) with Mesa, in place of Arm's kbase with libmali. It is there for desktop
# OpenGL, which libmali does not have. scripts/rk3562/darkos-gpu-mode puts these directories in
# libmali's place for a boot in that mode; in the mali mode nothing looks into them, and no name
# in the library path leads here (docs/HARDWARE.md).
#
# What a directory holds:
#   libgallium-<version>.so   Mesa's drivers in one library (panfrost, and kmsro for the display,
#                             which is rockchip-drm's and not the GPU's)
#   libEGL_mesa.so.0, libgbm.so.1, gbm/dri_gbm.so
#   libvulkan_panfrost.so     PanVK (64-bit only: the image's Vulkan driver, libvulkan_darkos.so
#                             of vk-driver-select/, is 64-bit and loads it when kbase is absent)
#   libEGL.so.1, libGLESv2.so.2, libGLESv1_CM.so.1, libGL.so.1, libGLX.so.0, libOpenGL.so.0,
#   libGLdispatch.so.0        glvnd's entry libraries, Debian's, out of their packages: the
#                             image's own copies of these names are links to libmali
#   libMali.so                the stand-in darkos-gpu-mode mounts over the blob: no code, it
#                             needs the entry libraries by their paths
# Every library here has this directory as its RPATH, so it finds its neighbours before anything
# LD_LIBRARY_PATH names (a port's own libraries).
#
# Mesa is upstream's release named below with panfrost/mesa-patches/*.patch, built by the
# chroot's own gcc under qemu (about 50 minutes an architecture), so the result is kept in
# Arkbuild_package_cache under a key of the version and this recipe. The 32-bit build is done in
# Arkbuild32, which is not in the image. The 64-bit one is done in Arkbuild, and the packages it
# needed and the chroot did not have are purged again right after it: the image gets the
# libraries and nothing else.
#
# The on-disk shader cache of Mesa (~/.cache/mesa_shader_cache*) is limited to 256 MB:
# upstream's default is 1 GB, on the root filesystem here (the owner: 512 MB on 2026-12-30 for a
# start, in 1.16; 256 MB on 2026-12-31, when two days of tests of every emulator had filled
# 55 MB). MESA_SHADER_CACHE_MAX_SIZE in a program's environment still overrides it.

if [ "$CHIPSET" != "rk3562" ]; then
    return 0
fi

PF_MESA_VERSION="26.3.3"
PF_MESA_TXZ="mesa-${PF_MESA_VERSION}.tar.xz"
PF_MESA_URL="https://archive.mesa3d.org/${PF_MESA_TXZ}"
PF_MESA_SHA256="36d5dd6f96244ceb3ab27e93cd20da63c8c57800151d032955d4d7adc81df025"
PF_SHADER_CACHE="256M"
# meson and ninja, Mesa's generators (mako, yaml, packaging, bison, flex), glslang for PanVK's
# shaders, the libraries it links, glvnd's driver interface (the core package: headers and the
# .pc file, no libraries), and LLVM with clang, libclc and the SPIR-V translator for mesa_clc,
# which compiles panfrost's OpenCL C kernels at build time (nothing of LLVM is linked into the
# drivers)
PF_MESA_DEPS="meson ninja-build pkgconf bison flex python3-mako python3-yaml python3-packaging glslang-tools \
libdrm-dev libexpat1-dev libudev-dev libzstd-dev zlib1g-dev libelf-dev libglvnd-core-dev \
llvm-19-dev libclang-19-dev libclang-cpp19-dev libclc-19-dev libllvmspirvlib-19-dev spirv-tools"
PF_GLVND_DEBS="libglvnd0 libegl1 libgles2 libgles1 libgl1 libglx0 libopengl0"
PF_GLVND_LIBS="libGLdispatch.so.0 libEGL.so.1 libGLESv2.so.2 libGLESv1_CM.so.1 libGL.so.1 libGLX.so.0 libOpenGL.so.0"
PF_B=/home/ark/pf-mesa

# Build Mesa in a chroot and put the mode's directory for that architecture into the image.
function pf_mesa_one() {  # the chroot's directory, the triplet, the Vulkan drivers ("" for none)
  local dir=$1 T=$2 vk=$3
  local P=/usr/lib/$2/panfrost
  local out=Arkbuild${P} O=${dir}${PF_B}/out${P}
  local rp="-Wl,--disable-new-dtags,-rpath,${P}"
  local f n new

  echo "Mesa ${PF_MESA_VERSION} for the panfrost mode: ${T} in ${dir}"
  sudo rm -rf "${dir}${PF_B}"
  sudo mkdir -p "${dir}${PF_B}/src"
  sudo tar -xJf "Arkbuild_package_cache/${PF_MESA_TXZ}" -C "${dir}${PF_B}/src" --strip-components=1
  verify_action
  for f in panfrost/mesa-patches/*.patch; do
    sudo patch -d "${dir}${PF_B}/src" -Np1 < "$f"
    verify_action
  done
  sudo install -m 644 panfrost/standin.c "${dir}${PF_B}/standin.c"

  # Only the packages the chroot lacks are asked for, so those it has keep their marks; the list
  # of what was installed before and after says what this build brought in.
  chroot_run "$dir" "cd ${PF_B} && dpkg-query -W -f='\${binary:Package}\n' | sort > before &&
      for p in ${PF_MESA_DEPS}; do
        [ \"\$(dpkg-query -W -f='\${db:Status-Status}' \$p 2> /dev/null)\" = installed ] || echo \$p
      done | tr '\n' ' ' > new &&
      apt-get -y update &&
      if [ -s new ]; then DEBIAN_FRONTEND=noninteractive eatmydata apt-get -y install --no-install-recommends \$(cat new); fi"
  verify_action

  chroot_run "$dir" "set -e &&
      cd ${PF_B}/src &&
      /usr/bin/meson setup ../build --prefix=/usr --libdir=lib/${T}/panfrost --buildtype=release \
          -Db_ndebug=true -Dstrip=true \
          -Dc_link_args=\"['${rp}']\" -Dcpp_link_args=\"['${rp}']\" \
          -Dgallium-drivers=panfrost -Dvulkan-drivers=${vk} -Dplatforms= \
          -Dglx=disabled -Degl=enabled -Dgbm=enabled -Dgles1=enabled -Dgles2=enabled -Dopengl=true \
          -Dglvnd=enabled -Dllvm=enabled -Dshared-llvm=enabled -Ddraw-use-llvm=false \
          -Dgallium-va=disabled -Dgallium-rusticl=false -Dvulkan-layers= -Dvideo-codecs= -Dtools= \
          -Dvalgrind=disabled -Dlibunwind=disabled -Dlmsensors=disabled -Dbuild-tests=false \
          -Dzstd=enabled -Dteflon=false -Dshader-cache-max-size=${PF_SHADER_CACHE} &&
      ninja -C ../build -j\$(nproc) &&
      DESTDIR=${PF_B}/out ninja -C ../build install > /dev/null &&
      cd ${PF_B} &&
      gcc -shared -nostdlib -Wl,-soname,libmali.so.1 -o standin.so standin.c &&
      mkdir glvnd && cd glvnd &&
      apt-get -q download ${PF_GLVND_DEBS} &&
      for d in *.deb; do dpkg-deb -x \$d x; done"
  verify_action

  sudo rm -rf "${out}"
  sudo mkdir -p "${out}/gbm"
  sudo cp "${O}"/libgallium-*.so "${out}/" &&
    sudo cp "${O}/libEGL_mesa.so.0.0.0" "${out}/libEGL_mesa.so.0" &&
    sudo cp "${O}/libgbm.so.1.0.0" "${out}/libgbm.so.1" &&
    sudo cp "${O}/gbm/dri_gbm.so" "${out}/gbm/"
  verify_action
  if [ -n "${vk}" ]; then
    sudo cp "${O}/libvulkan_panfrost.so" "${out}/"
    verify_action
  fi
  for n in ${PF_GLVND_LIBS}; do
    sudo cp -L "${dir}${PF_B}/glvnd/x/usr/lib/${T}/${n}" "${out}/${n}"
    verify_action
  done
  sudo ln -s libGL.so.1 "${out}/libGL.so"
  sudo ln -s libOpenGL.so.0 "${out}/libOpenGL.so"
  # Mesa's libraries got the RPATH from the linker; glvnd's get it here
  for f in $(find "${out}" -type f -name '*.so*'); do
    if ! readelf -d "$f" | grep -q 'RPATH'; then
      sudo patchelf --force-rpath --set-rpath "${P}" "$f"
      verify_action
    fi
  done
  # The stand-in needs the entry libraries by path: a bare name would be satisfied by the
  # stand-in itself, which is loaded under those very names.
  sudo cp "${dir}${PF_B}/standin.so" "${out}/libMali.so"
  for n in libgbm.so.1 libGLESv1_CM.so.1 libGLESv2.so.2 libEGL.so.1; do
    sudo patchelf --add-needed "${P}/${n}" "${out}/libMali.so"
    verify_action
  done
  sudo chown -R root:root "${out}"
  sudo find "${out}" -type d -exec chmod 755 {} +
  sudo find "${out}" -type f -exec chmod 644 {} +

  # The chroot that becomes the image is left with the packages it had.
  if [ "${dir}" == "Arkbuild" ]; then
    chroot_run "$dir" "cd ${PF_B} && dpkg-query -W -f='\${binary:Package}\n' | sort > after &&
        comm -13 before after | tr '\n' ' ' > added &&
        if [ -s added ]; then DEBIAN_FRONTEND=noninteractive apt-get -y purge \$(cat added); fi &&
        dpkg-query -W -f='\${binary:Package}\n' | sort > left && cmp before left"
    verify_action
  fi
  sudo rm -rf "${dir}${PF_B}"
}

if [ ! -d "Arkbuild_package_cache/${CHIPSET}" ]; then
  mkdir -p "Arkbuild_package_cache/${CHIPSET}"
fi

PF_RECIPE_SHA=$(cat build_panfrost-mesa.sh panfrost/standin.c panfrost/mesa-patches/*.patch | sha1sum | cut -c1-12)
PF_CACHE_KEY="${PF_MESA_VERSION}_${PF_RECIPE_SHA}"
PF_DIRS="Arkbuild/usr/lib/aarch64-linux-gnu/panfrost/"
if [[ "${BUILD_ARMHF}" == "y" ]]; then
  PF_CACHE_KEY="${PF_CACHE_KEY}_armhf"
  PF_DIRS="${PF_DIRS} Arkbuild/usr/lib/arm-linux-gnueabihf/panfrost/"
fi

sudo rm -rf Arkbuild/usr/lib/aarch64-linux-gnu/panfrost Arkbuild/usr/lib/arm-linux-gnueabihf/panfrost
if [ -f "Arkbuild_package_cache/${CHIPSET}/panfrost-mesa.tar.gz" ] && \
   [ "$(cat Arkbuild_package_cache/${CHIPSET}/panfrost-mesa.commit 2>/dev/null)" == "${PF_CACHE_KEY}" ]; then
    sudo tar -xvzpf "Arkbuild_package_cache/${CHIPSET}/panfrost-mesa.tar.gz"
fi

if [ ! -f "Arkbuild/usr/lib/aarch64-linux-gnu/panfrost/libMali.so" ]; then
    if [ "$(sha256sum Arkbuild_package_cache/${PF_MESA_TXZ} 2>/dev/null | cut -c1-64)" != "${PF_MESA_SHA256}" ]; then
        wget -t 3 -T 60 -O "Arkbuild_package_cache/${PF_MESA_TXZ}" "${PF_MESA_URL}"
    fi
    if [ "$(sha256sum Arkbuild_package_cache/${PF_MESA_TXZ} | cut -c1-64)" != "${PF_MESA_SHA256}" ]; then
        echo "${PF_MESA_TXZ} did not download or has another checksum.  Stopping here."
        exit 1
    fi

    pf_mesa_one Arkbuild aarch64-linux-gnu panfrost
    if [[ "${BUILD_ARMHF}" == "y" ]]; then
      if [ ! -d Arkbuild32 ]; then
        setup_arkbuild32
      fi
      pf_mesa_one Arkbuild32 arm-linux-gnueabihf ""
    fi

    sudo rm -f "Arkbuild_package_cache/${CHIPSET}/panfrost-mesa.tar.gz" "Arkbuild_package_cache/${CHIPSET}/panfrost-mesa.commit"
    sudo tar -czpf "Arkbuild_package_cache/${CHIPSET}/panfrost-mesa.tar.gz" ${PF_DIRS}
    echo "${PF_CACHE_KEY}" > "Arkbuild_package_cache/${CHIPSET}/panfrost-mesa.commit"
fi

# glvnd's libEGL finds Mesa through this file. Debian's libegl-mesa0 brings the same one; this
# is for an image without that package.
if [ ! -e Arkbuild/usr/share/glvnd/egl_vendor.d/50_mesa.json ]; then
  sudo mkdir -p Arkbuild/usr/share/glvnd/egl_vendor.d
  cat <<'EOF' | sudo tee Arkbuild/usr/share/glvnd/egl_vendor.d/50_mesa.json > /dev/null
{
    "file_format_version" : "1.0.0",
    "ICD" : {
        "library_path" : "libEGL_mesa.so.0"
    }
}
EOF
fi
