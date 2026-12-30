#!/bin/bash
#
# The kernel side of the panfrost GPU mode (RG52 Mini): gpu-sched.ko and panfrost.ko, built out
# of the kernel tree and installed in /lib/modules/<release>/extra.
#
# The image's kernel has Arm's kbase built in and no panfrost; the mode is a second GPU driver
# stack chosen by a reboot (scripts/rk3562/darkos-gpu-mode, docs/HARDWARE.md). Out of tree, not
# CONFIG_DRM_PANFROST=m (the owner, 2026-12-30): the kernel image, its config and the kernel
# repository stay as they are in a build without the mode, and the driver's Rockchip edits live
# here, in panfrost/prep.py, which copies the sources from the kernel tree and edits them.
# Nothing is written into the kernel tree.
#
# After build_kernel-rk3562.sh: the tree is configured and built, and the toolchain is the one
# the kernel was built with (ARCH, CROSS_COMPILE and PATH from utils.sh). Not cached: a minute,
# and it has to match the kernel just built.
#
# Nothing loads the modules by itself: "blacklist panfrost" keeps udev from loading the driver
# for the GPU's device node in the mali mode (kbase has the device then; a second driver waiting
# for it serves nothing). darkos-gpu-mode.service loads it by name, which a blacklist allows.

if [ "$CHIPSET" != "rk3562" ]; then
    return 0
fi

PF_KSRC="${PWD}/kernel_rk3562"
PF_KVER=$(make -C "${PF_KSRC}" -s kernelrelease)
PF_MOD="${PWD}/Arkbuild_package_cache/${CHIPSET}/panfrost-module"

echo "Building the panfrost module for ${PF_KVER}..."
python3 panfrost/prep.py "${PF_KSRC}" "${PF_MOD}"
verify_action
make -C "${PF_KSRC}" M="${PF_MOD}" -j$(nproc) modules
verify_action

# Every symbol the two modules need is the kernel's, or gpu-sched's for panfrost: a module with
# one that is not would build and then fail to load on the console, where the mode's only answer
# is to go back to mali.
pf_missing=""
for pf_m in gpu-sched panfrost; do
  for pf_s in $(${CROSS_COMPILE}nm -u "${PF_MOD}/${pf_m}.ko" | awk '{print $2}'); do
    grep -q -P "\t${pf_s}\t" "${PF_KSRC}/Module.symvers" "${PF_MOD}/Module.symvers" || pf_missing="${pf_missing} ${pf_m}:${pf_s}"
  done
done
if [ -n "${pf_missing}" ]; then
  echo "panfrost: symbols neither the kernel nor gpu-sched exports:${pf_missing}.  Stopping here."
  exit 1
fi
if [ "$(modinfo -F vermagic "${PF_MOD}/panfrost.ko" | cut -d' ' -f1)" != "${PF_KVER}" ]; then
  echo "panfrost.ko is not built for ${PF_KVER}.  Stopping here."
  exit 1
fi

${CROSS_COMPILE}strip --strip-debug "${PF_MOD}/gpu-sched.ko" "${PF_MOD}/panfrost.ko"
sudo install -D -m 644 -t "Arkbuild/lib/modules/${PF_KVER}/extra" "${PF_MOD}/gpu-sched.ko" "${PF_MOD}/panfrost.ko"
verify_action
call_chroot "depmod ${PF_KVER}"
verify_action
grep -q '^extra/panfrost.ko: extra/gpu-sched.ko' "Arkbuild/lib/modules/${PF_KVER}/modules.dep"
verify_action

sudo mkdir -p Arkbuild/etc/modprobe.d
cat <<'EOF' | sudo tee Arkbuild/etc/modprobe.d/darkos-panfrost.conf > /dev/null
# dArkOS: panfrost is loaded by darkos-gpu-mode.service in the panfrost GPU mode, by name, and
# by nothing else: not by udev for the GPU's device node, which Arm's driver has in the mali mode.
blacklist panfrost
EOF
