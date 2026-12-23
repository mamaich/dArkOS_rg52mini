#!/bin/bash

# Set build date
BUILD_DATE=$(date "+%m%d%Y")

# Set http/https buffer to over 500MB to minimize on possible git clone infinite hangs
git config --global http.postBuffer 524288000

# Verify the correct toolchain is available.  Fall back to a local clone
# under ./prebuilts/ if /opt/toolchains exists but isn't writeable by the
# current user (common when an old root-owned attempt left it that way).
OPT_TOOLCHAIN_DIR="/opt/toolchains/gcc-linaro-6.3.1-2017.05-x86_64_aarch64-linux-gnu"
LOCAL_TOOLCHAIN_DIR="/home/mamaich/rg52/dArkOS_rg52mini/prebuilts/gcc/linux-x86/aarch64/gcc-linaro-6.3.1-2017.05-x86_64_aarch64-linux-gnu"

if [ -d "$OPT_TOOLCHAIN_DIR" ]; then
  : # already installed system-wide
elif [ ! -d "$LOCAL_TOOLCHAIN_DIR" ]; then
  echo "Toolchain not found.  Cloning Linaro toolchain to $LOCAL_TOOLCHAIN_DIR..."
  mkdir -p "$LOCAL_TOOLCHAIN_DIR"
  git clone --depth=1 https://github.com/christianhaitian/gcc-linaro-6.3.1-2017.05-x86_64_aarch64-linux-gnu.git "$LOCAL_TOOLCHAIN_DIR"
  verify_action
fi

# Verify package cache directory exists
if [ ! -d "Arkbuild_package_cache/${CHIPSET}" ]; then
  mkdir -p Arkbuild_package_cache/${CHIPSET}
fi

# A package's cache key that is empty or "null" (jq's answer to an error), or
# starts with one of them where a key joins a commit and a recipe hash, was
# written while the server that gives the key did not answer, and the next
# check that gets no answer finds it equal. On 2026-10-22 an empty key brought
# back the archive of a mupen64plus build whose clone had failed, and the image
# came out without it. Such an entry is dropped and its package built again;
# a failed build in the chroot stops the image build (verify_action in the
# recipes), so no archive of one is kept.
for key in Arkbuild_package_cache/${CHIPSET}/*.commit; do
  [ -f "$key" ] || continue
  case "$(tr -d '[:space:]' < "$key")" in
    ""|null|null[-_]*|[-_]*)
      echo "package cache: ${key##*/} holds no key; building that package again"
      sudo rm -f "$key" "${key%.commit}.tar.gz"
      ;;
  esac
done

# Setup the necessary exports
export ARCH=arm64
export CROSS_COMPILE=aarch64-linux-gnu-
if [ -d "$OPT_TOOLCHAIN_DIR" ]; then
  export PATH="$OPT_TOOLCHAIN_DIR"/bin/:$PATH
else
  export PATH="$LOCAL_TOOLCHAIN_DIR"/bin/:$PATH
fi
if [ "$CHIPSET" == "rk3326" ]; then
  export whichmali=libmali-bifrost-g31-rxp0-gbm.so
elif [ "$CHIPSET" == "rk3562" ]; then
  # RK3562 64-bit uses BSP libmali g29p1 (GLES 1.0/2/3 + EGL + gbm + OpenCL + Vulkan
  # ICD), system-wide including EmulationStation — g29p1 fixes the GLES 1.0 glDrawArrays
  # crash that previously forced the g24p0(system)+g13p0(ES) dual-blob split.
  # NOTE: this is the 64-bit blob; 32-bit armhf stays on g13p0 (the 32-bit g29p1
  # blob SIGSEGVs inside libmali during GL setup). See build_deps.sh / utils.sh32.
  export whichmali=libmali-bifrost-g52-g29p1.so
  export whichmali_bsp=true
else
  export whichmali=libmali-bifrost-g52-g13p0-gbm.so
fi

# RK3562 uses RK3566 core builds (no separate repo exists)
if [ "$CHIPSET" == "rk3562" ]; then
  export CORE_BUILDS_CHIPSET="rk3566"
else
  export CORE_BUILDS_CHIPSET="$CHIPSET"
fi

function verify_action() {
  code=$?
  if [ $code != 0 ]; then
    echo -e "Exiting build with return code ${code}"
    exit 1
  fi
}

function get_file() {
  wget -t 5 -T 30 --no-check-certificate "$@"
  if [ -f "wget-log" ]; then
    rm -f wget-log*
  fi
}

# git on the host, its network commands tried again after 15, 30 and 60 s. On
# 2026-10-22 github.com stopped resolving for a minute at a time: one build
# stopped at a clone, and an empty ls-remote would have made a cached core's
# key miss and the core rebuild under qemu. A clone that fails removes what
# it made, so the next try starts clean. The tries after the first go over
# HTTP/1.1: on 2026-11-26 GitHub's HTTP/2 broke big clones (ARMSX2, Azahar,
# Dolphin: "stream not closed cleanly") again and again; HTTP/1.1 got them.
function git() {
  local wait rc h1=""
  case "$1" in
    clone|fetch|pull|ls-remote) ;;
    -C) case "$3" in clone|fetch|pull|ls-remote) ;; *) command git "$@"; return ;; esac ;;
    *) command git "$@"; return ;;
  esac
  for wait in 0 15 30 60; do
    if [ $wait != 0 ]; then
      echo "git $*: failed, trying again in $wait s over HTTP/1.1" >&2
      sleep $wait
      h1=http.version=HTTP/1.1
    fi
    command git ${h1:+-c $h1} "$@" && return 0
    rc=$?
  done
  return $rc
}

# git in the chroots, the same: the core builds clone their sources there, and
# a clone that fails stops the image build (verify_action). A wrapper first in
# PATH, since an exported function does not get through eatmydata, a /bin/sh
# script. write_rootfs*.sh take it out of the image.
CHROOT_GIT_DIR=/root/.darkos-git
function install_chroot_git() {  # the chroot's directory
  sudo mkdir -p "$1${CHROOT_GIT_DIR}"
  sudo tee "$1${CHROOT_GIT_DIR}/git" >/dev/null <<'EOF'
#!/bin/bash
# The dArkOS build's git (utils.sh): network commands tried again after 15, 30
# and 60 s over HTTP/1.1, and what a failed clone left in this directory
# removed first.
case "$1" in
  clone|fetch|pull|ls-remote) ;;
  submodule) [ "$2" == update ] || exec /usr/bin/git "$@" ;;
  *) exec /usr/bin/git "$@" ;;
esac
before=$(ls -A)
h1=""
args=("$@")
for wait in 0 15 30 60; do
  if [ $wait != 0 ]; then
    echo "git $*: failed, trying again in $wait s over HTTP/1.1" >&2
    sleep $wait
    h1=http.version=HTTP/1.1
    # A submodule the failed try cloned but never checked out has its HEAD at
    # the recorded commit already, and git then leaves its tree empty (Dolphin's
    # cpp-optparse, 2026-12-23: "Cannot find source file"). --force checks every
    # one out.
    [ "$1" == submodule ] && args=(submodule update --force "${@:3}")
  fi
  /usr/bin/git ${h1:+-c $h1} "${args[@]}" && exit 0
  rc=$?
  if [ "$1" == clone ]; then
    comm -13 <(printf '%s\n' "$before") <(ls -A) | while read -r f; do rm -rf -- "$f"; done
  fi
done
exit $rc
EOF
  sudo chmod 755 "$1${CHROOT_GIT_DIR}/git"
}

function chroot_run() {  # the chroot's directory, the command
  local dir=$1
  shift
  if [[ "$CHROOT_GIT_IN" != *" $dir "* ]]; then
    install_chroot_git "$dir" && CHROOT_GIT_IN="$CHROOT_GIT_IN $dir "
  fi
  sudo chroot "$dir" bash -c "source /root/.bashrc && export PATH=${CHROOT_GIT_DIR}:\$PATH && $@"
}

function call_chroot() {
  chroot_run Arkbuild "$@"
}

function call_chroot32() {
  if [ ! -d Arkbuild32 ]; then
    setup_arkbuild32
  fi
  chroot_run Arkbuild32 "$@"
}

function setup_ark_user() {
  if [ "$1" == "32" ]; then
    CHROOT_DIR="Arkbuild32"
  else
    CHROOT_DIR="Arkbuild"
  fi
  sudo chroot ${CHROOT_DIR}/ useradd ark -k /etc/skel -d /home/ark -m -s /bin/bash
  sudo chroot ${CHROOT_DIR}/ bash -c "echo ark:ark | chpasswd"
  sudo chroot ${CHROOT_DIR}/ chage -I -1 -m 0 -M 99999 -E -1 ark
  sudo mkdir -p ${CHROOT_DIR}/etc/sudoers.d
  echo "ark     ALL= NOPASSWD: ALL" | sudo tee ${CHROOT_DIR}/etc/sudoers.d/ark-no-sudo-password
  echo "Defaults        !secure_path" | sudo tee ${CHROOT_DIR}/etc/sudoers.d/ark-no-secure-path
  sudo chmod 0440 ${CHROOT_DIR}/etc/sudoers.d/ark-no-sudo-password
  sudo chmod 0440 ${CHROOT_DIR}/etc/sudoers.d/ark-no-secure-path
  sudo chroot ${CHROOT_DIR}/ usermod -G video,sudo,render,netdev,input,audio,adm,ark ark
  directories=(".config" ".emulationstation")
  for dir in "${directories[@]}"; do
    sudo mkdir -p "${CHROOT_DIR}/home/ark/${dir}"
  done
  echo -e "export LC_All=en_US.UTF-8" | sudo tee -a ${CHROOT_DIR}/home/ark/.bashrc > /dev/null
  echo -e "export LC_CTYPE=en_US.UTF-8" | sudo tee -a ${CHROOT_DIR}/home/ark/.bashrc > /dev/null
  sudo chroot ${CHROOT_DIR}/ chown -R ark:ark /home/ark/
}

function setup_arkbuild32() {
  if [ ! -d Arkbuild32 ]; then
    # Bootstrap base system
    sudo debootstrap --no-check-gpg --include=eatmydata --resolve-deps --arch=armhf --foreign ${DEBIAN_CODE_NAME} Arkbuild32 http://deb.debian.org/debian/
    sudo cp /usr/bin/qemu-arm-static Arkbuild32/usr/bin/
    sudo chroot Arkbuild32/ /debootstrap/debootstrap --second-stage
    sudo chroot Arkbuild32/ bash -c "apt-get -y update && apt-get -y install eatmydata"
    if [[ "${ENABLE_CACHE}" == "y" ]]; then
      echo 'Acquire::http::proxy "http://127.0.0.1:3142";' | sudo tee Arkbuild32/etc/apt/apt.conf.d/99proxy
    fi

    # Bind essential host filesystems into chroot for networking
    sudo mount --bind /dev Arkbuild32/dev
    sudo mount -t devpts none Arkbuild32/dev/pts -o newinstance,ptmxmode=0666
    #sudo mount --bind /dev/pts Arkbuild32/dev/pts
    sudo mount --bind /proc Arkbuild32/proc
    sudo mount --bind /sys Arkbuild32/sys
    echo -e "nameserver 8.8.8.8\nnameserver 1.1.1.1" | sudo tee Arkbuild32/etc/resolv.conf > /dev/null
    # Install libmali, DRM, and GBM libraries for rk3326 or rk3566
    sudo chroot Arkbuild32/ apt install -y libdrm-dev libgbm1
    setup_ark_user 32
    sudo mkdir -p Arkbuild32/home/ark
    #sudo chroot Arkbuild32/ umount /proc
    # build_deps.sh clones with a plain chroot. It stays as it is, since it is part of
    # the key of the 64-bit deps cache. So the retrying git goes first in this chroot's
    # PATH, as /usr/local/bin/git; Arkbuild32 is not in the image. A DNS outage in the
    # 1.13 test build (2026-11-25) cost this chroot meson and libgo2, and the build went
    # on: no armhf libgo2.so in the image, nor in the retroarch32 cache that keeps it.
    install_chroot_git Arkbuild32
    sudo cp Arkbuild32${CHROOT_GIT_DIR}/git Arkbuild32/usr/local/bin/git
    source build_deps.sh 32
    ls Arkbuild32/usr/lib/arm-linux-gnueabihf/libgo2.so* > /dev/null && [ -e Arkbuild32/meson/meson.py ]
    verify_action
    source build_sdl2.sh 32
    sudo cp -a Arkbuild32/usr/lib/arm-linux-gnueabihf/libSDL2-2.0.so.0.${extension} Arkbuild/usr/lib/arm-linux-gnueabihf/libSDL2-2.0.so.0.${extension}
    sudo chroot Arkbuild/ bash -c "ln -sfv /usr/lib/arm-linux-gnueabihf/libSDL2.so /usr/lib/arm-linux-gnueabihf/libSDL2-2.0.so.0"
    sudo chroot Arkbuild/ bash -c "ln -sfv /usr/lib/arm-linux-gnueabihf/libSDL2-2.0.so.0.${extension} /usr/lib/arm-linux-gnueabihf/libSDL2.so"
    if [ "$CHIPSET" == "rk3562" ]; then
      # BSP librga was installed to Arkbuild32 by build_deps.sh (not built from source)
      sudo cp -a Arkbuild32/usr/lib/arm-linux-gnueabihf/librga.so* Arkbuild/usr/lib/arm-linux-gnueabihf/
    else
      sudo cp -a Arkbuild32/home/ark/linux-rga/build/librga.so* Arkbuild/usr/lib/arm-linux-gnueabihf/
    fi
    sudo cp -a Arkbuild32/home/ark/libgo2/libgo2.so* Arkbuild/usr/lib/arm-linux-gnueabihf/
    # Place libmali manually for 32-bit chroot
    # 32-bit stays on g13p0 from core_builds: the 32-bit g29p1 blob SIGSEGVs inside
    # libmali during GL/shader setup (SEGV_ACCERR), so only 64-bit moves to g29p1.
    sudo mkdir -p Arkbuild32/usr/lib/arm-linux-gnueabihf/
    if [ "${whichmali_bsp}" == "true" ]; then
      MALI32=libmali-bifrost-g52-g13p0-gbm.so
    else
      MALI32=${whichmali}
    fi

    # Check for Mali already installed (by build_deps.sh)
    if [ -f "Arkbuild/usr/lib/arm-linux-gnueabihf/${MALI32}" ]; then
      echo "Copying Mali to Arkbuild32..."
      sudo cp Arkbuild/usr/lib/arm-linux-gnueabihf/${MALI32} Arkbuild32/usr/lib/arm-linux-gnueabihf/
      (
        cd Arkbuild32/usr/lib/arm-linux-gnueabihf
        sudo ln -sf ${MALI32} libMali.so
      )
    else
      wget -t 3 -T 60 --no-check-certificate https://github.com/christianhaitian/${CORE_BUILDS_CHIPSET}_core_builds/raw/refs/heads/master/mali/armhf/${MALI32}
      sudo mv ${MALI32} Arkbuild32/usr/lib/arm-linux-gnueabihf/.
      (
        cd Arkbuild32/usr/lib/arm-linux-gnueabihf
        sudo ln -sf ${MALI32} libMali.so
      )
    fi

    # Create EGL/GLES/GBM symlinks - use subshell to preserve cwd
    (
      cd Arkbuild32/usr/lib/arm-linux-gnueabihf
      for LIB in libEGL.so libEGL.so.1 libEGL.so.1.1.0 libGLES_CM.so libGLES_CM.so.1 libGLESv1_CM.so libGLESv1_CM.so.1 libGLESv1_CM.so.1.1.0 libGLESv2.so libGLESv2.so.2 libGLESv2.so.2.0.0 libGLESv2.so.2.1.0 libGLESv3.so libGLESv3.so.3 libgbm.so libgbm.so.1 libgbm.so.1.0.0 libmali.so libmali.so.1 libMaliOpenCL.so libOpenCL.so libwayland-egl.so libwayland-egl.so.1 libwayland-egl.so.1.0.0
      do
        sudo rm -fv ${LIB}
        sudo ln -sfv libMali.so ${LIB}
      done
    )
	sudo chroot Arkbuild32/ ldconfig -X
  fi
}

function mount_arkbuild() {
  # Bind essential host filesystems into chroot for networking. Each one only
  # if missing: bootstrap_rootfs calls this right after debootstrap's second
  # stage as well.
  mountpoint -q Arkbuild/dev || sudo mount --bind /dev Arkbuild/dev
  mountpoint -q Arkbuild/dev/pts || sudo mount -t devpts none Arkbuild/dev/pts -o newinstance,ptmxmode=0666
  mountpoint -q Arkbuild/proc || sudo mount --bind /proc Arkbuild/proc
  mountpoint -q Arkbuild/sys || sudo mount --bind /sys Arkbuild/sys
  echo -e "nameserver 8.8.8.8\nnameserver 1.1.1.1" | sudo tee Arkbuild/etc/resolv.conf > /dev/null
}

function remove_arkbuild() {
  # before the rm -rf below can reach the amd64 compilers' tree
  umount_xtool
  for m in home/ark/Arkbuild_ccache proc dev/pts dev dev sys
  do
    if grep -qs "Arkbuild/${m} " /proc/mounts; then
      sudo umount -l Arkbuild/${m}
      verify_action
      sync
      sleep 1
    fi
  done
  sudo rm -rf Arkbuild/home/ark/Arkbuild_ccache
  (cat /proc/mounts | grep -qs "Arkbuild") && sudo umount -l Arkbuild
  (cat /proc/mounts | grep -qs "Arkbuild-final") && sudo umount -l Arkbuild-final
  return 0
}

function remove_arkbuild32() {
  for m in home/ark/Arkbuild_ccache proc dev/pts dev sys
  do
    if grep -qs "Arkbuild32/${m} " /proc/mounts; then
      sudo umount -l Arkbuild32/${m}
      verify_action
      sync
      sleep 1
    fi
  done
  (cat /proc/mounts | grep -qs "Arkbuild32") && sudo umount -l Arkbuild32
  [ -d "Arkbuild32" ] && sudo rm -rf Arkbuild32
  return 0
}

# One flag per chroot: a single global made the 32-bit chroot inherit the
# 64-bit one's "already updated" state, so it never got contrib/non-free
# and never ran apt update.
updateapt_Arkbuild="N"
updateapt_Arkbuild32="N"
function install_package() {
  if [ "$1" == "32" ]; then
    NEEDED_ARCH=""
    CHROOT_DIR="Arkbuild32"
  elif [ "$1" == "armhf" ]; then
    NEEDED_ARCH=":armhf"
    CHROOT_DIR="Arkbuild"
  else
    NEEDED_ARCH=":arm64"
    CHROOT_DIR="Arkbuild"
  fi
  neededlibs=( ${@:2} )
  for libs in "${neededlibs[@]}"
  do
     sudo chroot ${CHROOT_DIR}/ dpkg -s "${libs}${NEEDED_ARCH}" &>/dev/null
     if [[ $? != "0" ]]; then
       updateapt_var="updateapt_${CHROOT_DIR}"
       if [[ "${!updateapt_var}" == "N" ]]; then
         if test -z "$(cat ${CHROOT_DIR}/etc/apt/sources.list | grep contrib)"
         then
           sudo sed -i '/main/s//main contrib non-free non-free-firmware/' ${CHROOT_DIR}/etc/apt/sources.list
		 fi
         sudo chroot ${CHROOT_DIR}/ apt -y update
         printf -v "${updateapt_var}" "Y"
       fi
       sudo chroot ${CHROOT_DIR}/ bash -c "DEBIAN_FRONTEND=noninteractive eatmydata apt -y install ${libs}${NEEDED_ARCH}"
       if [[ $? != "0" ]]; then
         echo " "
         echo "Could not install needed library ${libs}${NEEDED_ARCH}."
         # rootfs_cache.sh keeps no stage this happened in
         ROOTFS_STAGE_FAILED=y
       else
	     echo "${libs}${NEEDED_ARCH} was successfully installed."
       fi
     fi
  done
}

function protect_package() {
  if [ "$1" == "32" ]; then
    CHROOT_DIR="Arkbuild32"
  else
    CHROOT_DIR="Arkbuild"
  fi
  protectlibs=( ${@:2} )
  for protectedlib in "${protectlibs[@]}"
  do
     sudo chroot ${CHROOT_DIR}/ apt-mark manual "${protectedlib}"
     if [[ $? != "0" ]]; then
       echo "${protectedlib} could not mark as manually installed."
     else
	   echo "$${protectedlib} has been marked as manually installed."
     fi
  done
}

# Compilers that run natively in the chroot
source ./xtool.sh
# The chroot after bootstrap and build_deps, from Arkbuild_package_cache
source ./rootfs_cache.sh
