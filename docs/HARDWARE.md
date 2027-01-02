# Hardware fixes

Patches carried in [mamaich/kernel_rk3562](https://github.com/mamaich/kernel_rk3562),
on top of bmdhacks' `557e5c28a`. The first four were written and tested against
the Android port of this device and replayed onto this tree; the trees share no
history, so they were applied as patches rather than merged.

    ad4b47f2e  Type-C role switching, speaker click fix, Bluetooth over SDIO
    b5c61cb7d  usb: dwc3: backport the LOA babble filter quirk
    9e1972482  arm64: dts: rg52mini: add the high temperature voltage limit
    db0453bd6  ASoC: rk817: program the ADC sample rate register

The rest came later; this page, KNOWN-ISSUES and PERFORMANCE say what each
one fixed. As of release 1.3 (pinned at `8311d0e31`, unchanged since 1.2):

    626c2a040  zram: build in writeback support
    7af0e0275  Draw a boot logo from the kernel, because U-Boot cannot
    7f2c05f1a  zram: build in lz4 as well
    a9450795f  drm/rockchip: stop a silent RGB bridge from taking the display with it
    cf236becd  Turn on the hang detectors, turn off credential debugging
    89e35dba7  pstore: collect the bootloader log too
    a46a6e56a  arm64: dts: rk3562: describe OP-TEE so the driver can bind
    baefd4778  Stop paying for debugging this device never reads
    63501ef80  Do not build the OP-TEE driver
    e4cc90135  Turn off debugging in the GPU driver that actually binds
    7dbf78f7b  Drop the two Mali drivers this device never binds
    ce7970d9f  aic8800: stop freeing an skb that hci_recv_frame() already freed
    7483a4f83  drm/bridge: dw-mipi-dsi: keep the link off long enough before re-enabling
    23506d78f  arm64: dts: rg52mini: wait after display-off and sleep-in, as stock does
    fa0452d3b  mali: park the GPU at 300 MHz before power-off, not 200
    cc3acb8c3  arm64: dts: rockchip: rk3562-rg52mini: optional overclock OPPs
    76814b747  arm64: dts: rockchip: rk3562-rg52mini: drop the 2112 MHz overclock OPP
    8311d0e31  arm64: dts: rockchip: rk3562-rg52mini: 1.125 V for 2016 MHz on bin L3

## USB host — needs the Type-C controller described

The connector has no ID pin. Role is decided over the CC lines by an HUSB311,
and if the device tree does not describe it, dwc3 stays a peripheral forever:
`/sys/bus/usb/devices/` is empty, without even a root hub.

What has to be there:

* `i2c@ffa10000` enabled, with `husb311@4e`, `compatible = "hynetek,husb311"`,
  interrupt on GPIO0 pin 15, `vbus-supply` pointing at the RK817 `OTG_SWITCH`
  regulator, and a `connector` subnode of type `usb-c-connector` with
  `data-role`/`power-role` dual;
* `usb-role-switch` on `usb@fe500000`. Not extcon — the extcon path from
  usb2-phy waits for an ID pin that does not exist.

Kernel side needs `TYPEC`, `TYPEC_TCPM`, `TYPEC_TCPCI`, `TYPEC_HUSB311` and
`USB_ROLE_SWITCH`; `rg52mini_defconfig` already had all of them, so only the
device tree was missing.

Verified on hardware: plugging in a mouse brings up xHCI and enumerates it.

    xhci-hcd xhci-hcd.1.auto: xHCI Host Controller
    usb 1-1: Product: USB Optical Mouse, Manufacturer: PixArt
    hid-generic 0003:093A:2510.0001: USB HID v1.11 Mouse

`/sys/class/typec/port0/data_role` shows `host [device]` while the port is
connected to a PC and flips when a device is attached — the brackets mark the
current role, so an empty `/sys/bus/usb/devices/` is expected in device mode
and is not a fault.

There is one open loose end: the kernel logs

    OF: graph: no port node found in /i2c@ffa10000/husb311@4e/connector

so the port/endpoint graph between connector and controller is not fully
described, even though role switching works anyway. `live.dtb` (dumped from
the vendor's EmuELEC; not in this repository, but in the owner's backup of the
device, `backup/dtb/live.dtb`) has the complete binding and is the reference
if this ever needs tightening.

## Bluetooth — the driver branch nobody compiled

The AIC8800 driver ships with Bluetooth over SDIO disabled, and the branch
does not build when it is turned on: `CONFIG_SDIO_BT=y` is needed in both
Makefiles, `CONFIG_BLUEDROID` has to be 0 to get the BlueZ path rather than
the Android one, and `hci_dev_get` collides with the kernel's own symbol and
needs renaming. The Android branch (`/dev/aicbt_dev`) is written for kernels
with `CONFIG_BT` off and will not compile here at all.

Verified on hardware:

    hci0: Type: Primary  Bus: SDIO
          BD Address: 0B:3B:22:AC:88:20
          UP RUNNING
    aic8800_fdrv  536576  0
    aic8800_bsp    98304  1 aic8800_fdrv

Module order matters: `aic8800_bsp` first, then `aic8800_fdrv`. The driver
powers the chip itself when it loads, so until the module is up the SDIO bus
looks empty — "SDIO is broken" almost always means "the module did not load".
Bluetooth needs the combo firmware `fmacfwbt_8800d80_h_u02.bin`; the driver
picks it on its own. All 15 D80 blobs ship in `BSP/firmware/aic8800/` and land
at `/lib/firmware/aic8800`, which is what `CONFIG_AIC_FW_PATH` points at.

## Bluetooth gamepads need the HID gate opened

A pad can pair, report `Connected: yes`, and still produce no input device at
all. Nothing in the UI says why; the only trace is one line from the daemon:

    profiles/input/device.c:hidp_add_connection()
    Rejected connection from !bonded device /org/bluez/hci0/dev_XX_XX_XX_XX_XX_XX

BlueZ refuses HID from a device it does not consider bonded, and has done by
default since 5.6x — `ClassicBondedOnly`, true unless told otherwise. Plenty of
gamepads pair the old way and never bond: `bluetoothctl info` shows
`Paired: yes`, `LegacyPairing: yes`, `Bonded: no`, and that is enough to be
turned away.

`cleanup_filesystem.sh` writes `ClassicBondedOnly=false` into
`/etc/bluetooth/input.conf`, after the bluetooth packages are installed (from
2026-09-19 `finishing_touches-rk3562.sh` did, and silently did nothing once
bluez came later: KNOWN-ISSUES.md, "Bluetooth gamepads: paired, connected, no
input"). With it, the same pad brings up two nodes — the
joystick and a consumer-control keyboard — and EmulationStation picks them up
without being restarted:

    N: Name="GamepadPlus"                  H: Handlers=js1 event7
    N: Name="GamepadPlus Consumer Control" H: Handlers=kbd event6

The trade is real and was made deliberately: an unbonded HID link can be
spoofed, and a spoofed HID link is keystrokes. On a handheld that stores no
credentials, against an alternative of "Bluetooth gamepads do not work", it is
the right way round.

The kernel side needs nothing: `BT_HIDP`, `UHID`, `HIDRAW`, `HID_GENERIC`,
`INPUT_JOYDEV` and `INPUT_EVDEV` are all built in, and `hidp` registers at boot
(`Bluetooth: HIDP (Human Interface Emulation) ver 1.2`). If a pad is missing,
read the daemon log before touching the kernel.

There is no equivalent of Android's vendor Bluetooth HAL here, and none is
needed: BlueZ brings up the HID channel, the kernel turns it into
`/dev/input/event*`, SDL2 hands it to EmulationStation.

## Speaker click

The external amplifier is switched by `gpio-115` (`spk-ctl`). The RK817 codec
driver raises it on DAC unmute and drops it on mute, with the delays given by
`spk-mute-delay-ms` and `hp-mute-delay-ms`. Only the headphone delay was in
the tree, so the amplifier switched right on the DAC transition and it was
audible. `spk-mute-delay-ms = <100>` was added.

Check with `cat /sys/kernel/debug/gpio | grep spk`: in silence it should read
`out lo`. It does. Whether the click is actually gone has not been confirmed
by ear.

Since 1.5 (d188e7c) the codec also keeps whether the DAC is playing, and a
playback path switched during playback (headphones plugged in or out in a
game) sets the amplifier for the new path at once; before, it was set only at
the next unmute, so the speaker kept playing beside the headphones.
KNOWN-ISSUES, "Headphones: the speaker played too".

## Kernel changes since 1.4

| Kernel | Release | What |
|---|---|---|
| eba0d6e | 1.4 | `sai1` (the RK628's HDMI sound) moved to the `i2s1m1` pins: the sound card had no pins, so HDMI was silent (KNOWN-ISSUES, "HDMI output did nothing") |
| d188e7c | 1.5 | the RK817 codec's amplifier follows a playback path switched during playback (above) |
| 1c9d338 | 1.5 | xpad built in, with LEDs and force feedback, and the init read some Xbox 360 clones wait for before they report (KNOWN-ISSUES, "USB pads in Xbox 360 mode did nothing") |
| 5a6d2f3 | 1.5 | `rk3562-joystick`: Select's release counts only after 100 ms without an edge, the other keys keep 5 ms (KNOWN-ISSUES, "Select on ES's screen") |
| 4e1991c | 1.6 | `rk3562-joystick`: the triggers' dead zone at rest 1600 of 32767, was 800 (KNOWN-ISSUES, "L2 pressed by itself") |
| 84be124 | 1.8 | VOP2 on the RK3562 shows RGB888 with red and blue the right way round (KNOWN-ISSUES, "retrorun: red and blue swapped") |
| 4fe802d | 1.12 | the fbdev buffer 1920x1280 (`CONFIG_DRM_FBDEV_MIN_WIDTH`/`_HEIGHT`, new), the console takes the size of the output in use at each hotplug; the virtual size and `fb0/modes` as before (KNOWN-ISSUES, "The Options tools on a TV") |
| 70524fc | 1.12 | `rk817_charger`: a charger stays charging through the Type-C side's PD tries, a charger with no BC type charges at 1.5 A, no boost into a powered hub's VBUS (KNOWN-ISSUES, "Some chargers stopped charging") |
| 7001704 | 1.13 | the NPU: `vdd_npu` (a PWM DC-DC on `pwm6`, GPIO0_C1, not always-on), `rknpu` and its IOMMU on; `CONFIG_ROCKCHIP_RKNPU=m` (was built in, with no node to bind), `iommu_setup_dma_ops` exported for it; the image blacklists the module and NPU UPSCALE loads it (KNOWN-ISSUES, "NPU UPSCALE") |
| c0c1473 | 1.13 | `rknpu`: a job that times out after an interrupt with an unexpected status no longer leaves the core pointing at it, or itself on the queue, once freed - the next submit crashed the kernel (use-after-free, soft lockups until a power cycle; KNOWN-ISSUES, "NPU UPSCALE") |
| 3845295 | 1.14 | `rknpu`: a submit's task object has to be one of the caller's GEM objects, looked up and referenced under the handle table's lock (a freed or foreign one: -EINVAL, where the raw address crashed the kernel); `rknpu_job_abort` waits for the interrupt handler (`synchronize_irq`) and takes the core off the job before freeing it (KNOWN-ISSUES, "NPU UPSCALE: what the review of 1.13 found in its native code") |
| 71bd6f1, d2c382c | 1.14 | NCE for the 3DS: `prctl(PR_RG52_NCE)` runs a 32-bit guest's code in AArch32 user mode in a 64-bit thread; the counter fd is looked up again when it names another file (KNOWN-ISSUES, "3DS: the game's code on the CPU itself (NCE)") |
| dcec254 | 1.14 | `tools/testing/rg52_nce/PORTING.md`: how to carry NCE to another kernel |
| 74b7627 | 1.14 | NCE: the guest's state is the thread's own, and goes at fork and exec (the review of 2026-12-20) |
| b9c6040, 92e749d | 1.14 | `rk817`: revision B's factory battery and charger values, taken when U-Boot found the HUSB311 (below, "The battery's values by board revision"); the OCV calibration compares milli-percent with milli-percent |
| b3fdc2d | 1.14 | `rknpu`: an abort keeps the core's interrupt off while it takes the core off the job; a FENCE_IN error frees the job (the review of 2026-12-20) |
| 3a96932 | 1.17 | the RK628 HDMI bridge: a register read that fails is tried again and never used or written back (it muted the hot-plug interrupt), the cable's state takes a value only when two reads agree, the connector is polled every 10 s; the chip is put down and brought up with the system's sleep, on a workqueue when no cable is known (KNOWN-ISSUES, "HDMI: a pulled cable left the panel dark, and no TV after a sleep") |

The submodule was pinned at 84be12412 from 1.8 to 1.11; 70524fc9e is in
1.12, c0c147352 in 1.13, 74b76272a in 1.14, 1.15 and 1.16.

## Babble filter

A bad cable or static can fake a "babble" condition in the idle window between
EOF2 and the next SOF; xHCI treats it as an error and disables the whole root
port — `usb usb1-port1: disabled by hub (EMI?)`. `GUCTL1.LOA_FILTER_EN` makes
the controller require three consecutive confirmations. This is a backport of
William Wu's commit from `rockchip-linux/kernel`, which landed after this tree
was branched, and it needs both halves: the driver change and
`snps,loa-filter-en-quirk` in the device tree.

Active on the device: `dwc3 fe500000.usb: enable loa filter for port babble`.

## Thermal ceiling

Without `rockchip,high-temp` the system monitor leaves its threshold at
`INT_MAX` and never acts. `rockchip,high-temp = <95000>` and
`rockchip,high-temp-max-volt = <1100000>` are device-tree only; the 5.10
`rockchip_system_monitor` driver already parses both.

This is not the same thing as the GPU throttling described in
[PERFORMANCE.md](PERFORMANCE.md), which is a separate governor and a separate
problem.

## ADC sample rate

`hw_params()` programmed only the DAC rate register, leaving the ADC one set
for 48 kHz. Recording at 16 kHz therefore ran with a misconfigured converter.
Confirmed by reading the register on a live device. It does not affect the
built-in microphone, which is dead in hardware (this reproduces under EmuELEC
with the vendor's own device tree, so it is not a firmware problem), but it
does affect a headset.

## The graphics stack

Read off the blobs and the config rather than from documentation, 2026-09-16.

| | |
|---|---|
| OpenGL ES | 3.2, plus legacy ES-CM 1.1 |
| EGL | 1.5, with the Mali AFBC/AFRC framebuffer-compression extensions |
| Vulkan | 1.3, through the same blob |
| OpenCL | 3.0, in the 64-bit g29p1 and the 32-bit g13p0; through ocl-icd's loader by /etc/OpenCL/vendors/mali.icd (1.9) |
| Desktop OpenGL | none on ARM's driver; 3.1 on the GPU in the panfrost mode — see below |

The hardware path is ARM's `libmali-bifrost-g52-g29p1.so`, 57 MB, installed as
`libMali.so` with `libEGL`, `libGLESv2`, `libgbm` and friends symlinked onto it
by `build_deps.sh`. It is release g29p1-5 (`rk_so_ver: 5`), from Rockchip's
libmali mirror (JeffyCN/mirrors, branch `libmali-next`, commit 3e59dab3b6),
pinned there by commit and sha256; `BSP/mali.tar.gz` holds the g29p1-4 the
image had before. On its first start with -5, Azahar compiled Super Mario 3D
Land's Vulkan pipelines again instead of taking them from its cache. Vulkan
comes from the same file: it exports
`vk_icdGetInstanceProcAddr`, and `finishing_touches` installs
`BSP/vulkan/rk_vk.json` (`api_version 1.3.276`), a vendor
`libvulkan.so.1.3.274` loader and `vulkaninfo`. The manifest in `BSP/` names
`libmali.so`; `finishing_touches` rewrites it to name `libvulkan_darkos.so`
when that was built (else it stays on libmali), and that library hands each
process libmali or malisx2 (KNOWN-ISSUES, "Vulkan: Arm's driver or
malisx2"). `cleanup_filesystem.sh`
deletes the Mesa ICDs so only the Mali one is left.

**ARM's driver has no desktop OpenGL.** The blob does not implement it — no
`glBegin`, no GLX. Mesa is installed as a dependency of other packages and
provides `libGLX_mesa` and a `dri` directory that includes
`panfrost_dri.so`, but panfrost cannot attach while the GPU is driven by
ARM's own kbase — `CONFIG_MALI_BIFROST`, from `drivers/gpu/arm/bifrost`,
because the GPU node in `rk3562.dtsi` says
`compatible = "arm,mali-bifrost"` — and `CONFIG_DRM_PANFROST` is not set. So
anything that asks for desktop GL there gets llvmpipe, which will report a
respectable OpenGL 4.5 and rasterise it on four Cortex-A53 cores, or nothing
at all: `cleanup_filesystem.sh` takes `libGL.so.1` out of the library path.

From 1.16 it can be had by a reboot: "The panfrost mode" below.

The practical rule: an emulator that speaks GLES or Vulkan runs on the GPU, and
one that needs desktop GL will start and be unplayable. That is why the recipes
here pass `USE_EGL=ON` and `USING_FBDEV=ON`.

**Two other Mali drivers used to be compiled and could never bind.** This
kernel carries three trees under `drivers/gpu/arm`: `bifrost`, `midgard` and
`mali400` (Utgard, for Mali-400/450). Only bifrost can probe here, yet
`CONFIG_MALI_MIDGARD` and `CONFIG_MALI400` were both `y` — 438 and 113 symbols
of dead driver in `System.map`. Both are off as of v09292026.

`MALI_DT`, `MALI_DEVFREQ` and `MALI_SHARED_INTERRUPTS` sit beside them in the
defconfig and read as if they were shared, but they are declared in
`drivers/gpu/arm/mali400/mali/Kconfig` and belong to Utgard alone. Bifrost has
its own `MALI_BIFROST_DEVFREQ`, which stays on. Checked before switching
anything off: nothing outside `drivers/gpu/arm` depends on either driver.

The 32-bit armhf side is GLES 3.2 as well, but from the older `g13p0` blob
(`arm_release_ver: g13p0-01eac0, rk_so_ver: 11`), which has no Vulkan.
`build_deps.sh` picks it deliberately. The 32-bit build of g29p1 crashed in its
GLSL ES compiler at the first shader:
- **The cause** is a bug of its own. It reads its RW segment's data 64 KiB below
  where it lies, in the hole the loader leaves between its segments.
- **With that hole mapped** (six bytes of its program header, KNOWN-ISSUES
  "Vulkan for 32-bit programs") it runs, Vulkan included.
- **GLES on it is slower than g13p0's** (2026-11-09):
  - Zelda OoT's intro in parallel_n64: 55.7 fps against 59.9;
  - Crazy Taxi in flycast32: 43.1 against 46.7.

### The panfrost mode: desktop OpenGL by a reboot

From 1.16 the image has a second GPU driver stack: the open kernel driver
panfrost with Mesa, in place of kbase and ARM's blob. It is there for what
wants real desktop OpenGL — ports, mostly (the owner's idea, 2026-12-29).
The two stacks cannot be loaded side by side, and kbase cannot be unloaded
and bound again (a second probe makes `mali1`, and nothing works after it),
so the mode is chosen by a reboot and holds until it is switched back. The
Mali mode is the image's default, and the faster one for everything that
draws with Vulkan.

**The switch** is in Options > Advanced: "Switch to Panfrost GPU Driver" in
the Mali mode, "Switch to Mali GPU Driver" in the other — one entry, the one
that leaves the current mode. It asks, sets the mode of the next boots and
restarts. Under it is `darkos-gpu-mode status | set mali|panfrost`, which
adds or takes away one kernel argument,
`initcall_blacklist=kbase_driver_init`, on the APPEND line of
`/boot/extlinux/extlinux.conf`. With it kbase's init is skipped, the GPU has
no driver when user space starts, and `/dev/mali0` does not exist. That
missing node is how everything else tells the mode: ES, the Vulkan
selector, PortMaster's GL file.

**A boot in the mode.** `darkos-gpu-mode.service` runs `darkos-gpu-mode
boot` before EmulationStation:

- It loads panfrost and waits for its render node.
  `/etc/modprobe.d/darkos-panfrost.conf` blacklists the module, so that
  nothing but this loads it.
- It bind-mounts a stand-in, `/usr/lib/<triplet>/panfrost/libMali.so`, over
  the blob of each architecture. Every EGL, GLES and gbm name in the image
  is a link to the blob's file, and SDL opens that file by its own name, so
  one mount turns them all to Mesa. The stand-in is an empty library
  (`panfrost/standin.c`) that needs Mesa's EGL, GLES and gbm by their full
  paths.
- It links desktop GL's names (`libGL.so.1`, `libGLX.so.0`, `libOpenGL.so`,
  `libGLdispatch.so.0`) into the library directories. In the Mali mode it
  removes those links: `cleanup_filesystem.sh` keeps them out of the image,
  so that nothing finds a libGL it cannot use.
- It brings the emulators' driver-bound settings to the mode
  (`darkos-gpu-settings`, below) and keeps the one fitting entry in
  Options > Advanced.

If panfrost does not come up, it undoes the mounts, sets the next boot back
to Mali and reboots: a console with no GPU driver shows nothing.

**The kernel side** is built outside the tree (`build_panfrost.sh`; the
owner's call of 2026-12-30): the kernel is one for both modes, and its
config has no `CONFIG_DRM_PANFROST`. `panfrost/prep.py` copies 5.10's
`drivers/gpu/drm/panfrost`, the DRM scheduler and the shmem GEM helper out
of the kernel tree and edits them for the RK3562 BSP:

- the interrupt names in upper case (`GPU`, `MMU`, `JOB`), as the BSP's
  device tree has them for kbase;
- devfreq through the BSP's `rockchip_init_opp_table`
  (`panfrost/panfrost_devfreq.c`), and the SCMI clock parked while the
  power domain is off;
- all four clocks of the GPU node enabled at probe. With only the first one
  on, loading the module hung the console for good;
- the IDVS group size for the G52, and job counters for each slot.

They are `gpu-sched.ko` and `panfrost.ko` in `/lib/modules/<release>/extra`,
built with the kernel's own toolchain against the tree the image's kernel
was built in; the stage checks every symbol they need against the kernel's
`Module.symvers`.

**Mesa** is 26.3.3, built for both architectures by
`build_panfrost-mesa.sh` into `/usr/lib/<triplet>/panfrost`: panfrost's
gallium driver (GLES 1, 2 and 3.1, desktop GL), PanVK for arm64 only, and
glvnd's entry libraries from Debian's packages, all with that directory as
their RPATH, so that they find each other and nothing else finds them. No
LLVM is needed at run time. Debian's own Mesa 25.0.7, which the image has
as a dependency, is no use here: it has no GLES 1, so ES aborts, and it
picks tiler bins that make a draw of 131072 triangles time out. Eleven
patches of ours (`panfrost/mesa-patches`), three of them in 1.16. `0001`:
PanVK found no display, because the GPU's DRM node has no connectors on this
board, and is given the display controller's. `0002` is "PanVK's job
submission" below, `0003` "panfrost's BO cache"; `0004`-`0011` came in 1.17:
"PanVK's draws", "Rasterization-order attachment access" and "The OpenGL
driver's small changes" below. Mesa's own
shader cache (`~/.cache/mesa_shader_cache*`) is limited to 256 MB at build
time (512 MB in 1.16; the owner's call of 2026-12-31, when two days of
tests of every emulator had filled 55 MB). A cache above the limit is
thinned out by Mesa itself, oldest entries first. `finishing_touches` stops the build if a library of the
mode needs something the image lacks.

**Vulkan in the mode** is PanVK 1.3, which Mesa itself calls experimental
on this GPU (it wants `PAN_I_WANT_A_BROKEN_VULKAN_DRIVER=1`). The selector
`libvulkan_darkos.so` loads it, with that variable set, whenever the choice
is ARM's driver or malisx2 and there is no `/dev/mali0`: malisx2 is written
over kbase and cannot run here. ES hides VULKAN DRIVER in EMULATOR SETTINGS
in the mode (`es-0012`), since there is one driver; the choice saved for
each system is kept for the Mali mode. There is no Vulkan for 32-bit
programs in the mode, and no OpenCL: the blob's file is under the stand-in.

**What it gives**, measured on the owner's console over 1.15 on
2026-12-29/30 (ARM's driver / the panfrost mode):

- Desktop OpenGL 3.1 on the GPU, compatibility and core profile, through
  SDL at the panel's 60 frames a second, for a program that asks SDL for
  it; a 3.3 core context only with `MESA_GL_VERSION_OVERRIDE=3.3`. Nanosaur
  from PortMaster, which links `libGLX` and `libOpenGL` and has no gl4es,
  runs at 60.
- ES, RetroArch and the standalone emulators start with no change to them.
  Sleep and wake work (from 1.16's release build the module waits for the
  GPU's last job before it suspends: the trial's module gave the sleep up
  one time in two from ES's menu, KNOWN-ISSUES.md, "The panfrost mode: the
  console did not go to sleep").
- GLES is as fast or a little faster. With the frame limit off, frames of
  the core a second: GBA 466 / 468, SNES 320 / 323, Mega Drive 258 / 259,
  PS1 (pcsx_rearmed, 32-bit) 1224 / 1208, PS1 (the DuckStation core) 339 /
  338, N64 parallel_n64 137 / 144, armN64 65 / 82, mupen64plus_next 81 /
  83.
- Vulkan is far slower. At the frame limit: flycast 57.7 / 25, Dolphin 47.2
  / 16.4, ARMSX2 in Jak 13.3 / 8.7 (2.5 before our patch of PanVK, below),
  Azahar with NPU UPSCALE 56.2 / 34-37; PPSSPP 2 with the limit off 350 % /
  153 % of full speed.
- So an emulator that has an OpenGL backend is better off on it in the
  mode: flycast 40 frames a second, PPSSPP 2 with the limit off 200 %, which
  is the screen's 60 flips, Dolphin 25.5 in the ND Demo ("Dolphin on
  OpenGL" below). Those three are switched over by the image ("The
  emulators' settings" below). Two stay on PanVK: ARMSX2 (its SDL frontend
  is Vulkan's alone) and Azahar (its OpenGL wants GLES 3.2 or GL 4.3; Mesa
  has 3.1 on this GPU).
- NPU UPSCALE works in the mode, both ways: the GLES library preloaded into
  RetroArch (Mega Drive, PS1) and the Vulkan layer over PanVK (PSP, 3DS).
  The NPU has a driver of its own, and both ways hand it the frame through
  dma-bufs, which Mesa has (`EGL_EXT_image_dma_buf_import`,
  `VK_EXT_external_memory_dma_buf`).
- The compiler work done for malisx2 gave nothing here. Mesa's Bifrost
  compiler with malisx2's changes ported to 26.3.3, and a whole Mesa built
  from malisx2's tree, ran every test above at the baseline's numbers
  (the owner's question of 2026-12-30): what holds PanVK back on this GPU
  is not the shaders.

**In 1.17** the Vulkan numbers above no longer hold, and the OpenGL line
needs a word. Measured on the owner's console on 2027-01-01 with 1.17's
kernel (its RGA waits for the GPU: "A frame's way to the screen" below),
frames a second over 15 s at the frame limit, one run each where one number
stands:

| | ARM's driver | the mode, 1.16's Mesa | the mode, 1.17's Mesa |
|---|---|---|---|
| flycast, Crazy Taxi, Vulkan | 57.7 (2026-12-30) | 26.7 | 52.8 |
| flycast, Crazy Taxi, OpenGL | 39.6 | 37.4 | 38.8 |
| Dolphin, ND Demo, Vulkan | 47.2 (2026-12-30) | 16.4 | 39.8 and 31.6 |
| Dolphin, ND Demo, OpenGL | 26.4 (2026-12-30) | 25.6 | 25.7 |
| Azahar, Super Mario 3D Land | 60.0 | 45.4 | 60.0 |
| ARMSX2, Jak and Daxter's title screen | 17.5 and 12.3 (malisx2) | 7.7 | 13.3 |
| PPSSPP 2, Vulkan, the limit off | 350 % (2026-12-30) | 152 % | 354 % |
| PPSSPP 2, OpenGL, the limit off | | 198 % | 198 % |
| mupen64plus_next, Zelda: Ocarina of Time | 59.7 | 45.9 | 45.9 |
| the NFS Underground port, in a race | 30.0, the GPU 46 % busy | 30.0, 66 % | 30.0, 65 % |

The panfrost session's runs of 2026-12-30 to 2027-01-01 that recorded the
governor had ondemand, which the console was set to; a game starts with
performance by default. Zelda was repeated with performance (48.0), the other
rows were not.

Vulkan in the mode went from under half of ARM's driver's speed to most of
it ("PanVK's draws" and "Rasterization-order attachment access" below).
Standalone flycast is set to Vulkan in the mode again. Dolphin is too, from
1.17 on (the table below). PPSSPP stays on OpenGL, which holds full speed
with a third of the GPU. Dolphin's and ARMSX2's tests are bound by the
emulator's own threads and move from run to run, as the pairs show; take
them as a range.

Dolphin, the two backends at the same frame numbers (2027-01-01, the test
build 1.17-20270101082521, kernel #96; OpenGL with the image's Mesa, Vulkan
with `0012` added; frames a second between two flips counted from the start,
the first 90 or so being the picture shown while a game starts, so that a
slower run is not measured in another scene; every run's number, no kernel
line in any):

| | frames | OpenGL | Vulkan |
|---|---|---|---|
| Soulcalibur II's demo, the attract fight | 1450-1900 | 29.6, 29.6 | 32.8, 32.5, 32.7 |
| the same | 1900-2350 | 30.4, 30.2 | 33.3, 32.8, 32.9 |
| Metroid Prime, the title (a film) | 1450-2350 | 34.3 | 34.5 |
| Metroid Prime, the opening drawn by the game | 3000-3500 | 32.2, 32.5 | 33.9, 34.2 |
| the same | 3500-4000 | 31.8, 32.1 | 33.0, 34.3 |
| ND Demo, the hall | 800-1300 | 26.3 | 32.4, 34.4 |
| the same | 1450-1900 | 26.3 | 28.6, 34.6 |

The first start with an empty shader cache stops as long on either: 2.8 s in
all in Soulcalibur II after it has loaded, and in the ND Demo one stop of
1.8 s on OpenGL and 1.5 s on Vulkan (0.5 s at the second start on Vulkan).
In Soulcalibur II a frame number is not quite the same picture on both (the
game drops frames); in the other two the grabs match. The GPU is not the
limit in Soulcalibur II or Metroid Prime: its fragment slot was busy 27 to
40 % of a run on either backend. Not run: Dolphin on Vulkan over HDMI in the
mode, and a Wii game.

The OpenGL rows are with 1.16's SDL2. With 1.17's ("A frame's way to the
screen" below; measured on 1.16's Mesa) flycast on OpenGL gives 42.1 and
Dolphin 29.6.

"GLES is as fast or a little faster" was measured with the frame limit off
in light scenes. At the limit a heavy scene is slower in the mode: Zelda's
field holds 55 to 60 on ARM's driver and 46 to 48 here, with 1.16's Mesa and
with 1.17's, so the game runs at three quarters of its speed. One frame in three
is a new picture there (40 of 120 in the copy check), and 45 is three frames
in four refreshes: the frame with the new picture takes two refreshes. The
GPU's fragment slot is busy 62 % of the time with 170 jobs a second. The CPU
is not the limit (RetroArch's two busiest threads at 34 % and 18 % of a
core). The new picture is one job of 42.5 ms, and the time is in GLideN64's
shader; with that shader rewritten, Mesa's uniform branches kept and
RetroArch's copy thread the field runs at 58 (KNOWN-ISSUES.md, "The panfrost
mode: Zelda in mupen64plus_next"; all three are taken for 1.17's fourth build). The
NFS Underground port (about 450 draws a frame) holds its cap of 30 in both modes
with the same 6.5-6.8 ms of CPU a frame inside the GL driver; the mode keeps
the GPU busier.

**PanVK's job submission** (`panfrost/mesa-patches/0002`). A profile of
ARMSX2 in the mode had its render thread at 100 % of a core, two thirds of
it in the kernel's submit ioctl and a fifth in a loop of PanVK's that
removes duplicates: PanVK named every buffer of a command buffer's
descriptor, varying and TLS pools to the kernel for each batch (each render
pass) and each of its two jobs, and the kernel looked up, referenced and
locked every one. With hundreds of render passes in a command buffer, which
is how a PS2 frame comes out, that was most of the frame. A job does not
need its buffers named to reach them or to run in order; the naming only
makes the kernel keep them while jobs are queued. So the patch has the last
batch of a command buffer name the pools, once, and the others name what is
theirs (the framebuffer, a blit's ends, the tiler heap). Jak and Daxter in
ARMSX2 went from 2.5 to 8.7 frames a second, the render thread from 100 %
to 21 %; Dolphin, flycast, PPSSPP and Azahar are unchanged, and so is the
kernel log. (Naming the pools nowhere was tried first: the same speed, but
Dolphin, stopped with frames still queued, left jobs whose descriptors were
gone - a GPU page fault and a job timeout for each.) Dolphin's own limit on
PanVK is the GPU: its thread waits on the vertex and tiler slot, which
is 65 % busy, and no change of this kind helps it. What "unchanged" means
for Dolphin's kernel log: the ND Demo on PanVK leaves some six GPU page
faults, all at VA 0x1141FFFF0, and a job timeout in every run, with the
patch and without (ten runs of ten on 2026-12-30, six with it and four
without; timed once, they came 24 seconds after the start, with the demo
running, not at the stop; in some runs a hundred and more faults at other
addresses follow). Not looked into; the demo goes on at its frame rate.
Its OpenGL backend leaves none.

**Dolphin on OpenGL** (`dolphinsa-patch-015` and `-016` in
rk3562_core_builds; the owner's word of 2026-12-30; the mode's preset in
1.16, Vulkan from 1.17 on). Dolphin's DRM platform (`dolphinsa-patch-006`)
made a Vulkan surface and nothing else, so its OpenGL backend could not
start on the screen. Patch 015 gives that backend a context there, from
SDL2: SDL has the KMS code, the RGA rotation for the panel and the HDMI
modes already. The contexts of the shader compiler threads stay plain EGL
ones, made beside SDL's. On Mesa the backend gets a desktop 3.1
compatibility context, on ARM's driver a GLES one.

The first run on the screen gave 18.3 frames a second in the ND Demo
against PanVK's 16.4. A profile had 41 % of the video thread in Mesa's
`u_vbuf_get_minmax_index_mapped`. A Mali of this generation shades the
vertices of a draw before it sorts the triangles into tiles, so the driver
needs the lowest and the highest index of every indexed draw;
`glDrawElements` does not say, and panfrost reads the indices back to find
out - from the persistently mapped buffer Dolphin streams them into, which
is write-combined memory and slow to read. Its cache of ranges never hits a
stream. Patch 016 passes the range, which Dolphin knows, with
`glDrawRangeElementsBaseVertex`: 25.5 frames a second, the video thread
from 73 % to 50 % of a core.

In the mode (2026-12-30): the ND Demo 25.5 on OpenGL against 16.4 on PanVK;
the Soulcalibur II demo 25.7 against 24.9; the GPU 45-57 % busy on OpenGL
where PanVK keeps it at 98 %. ARM's driver in the Mali mode, the same
binary: 47.4 on Vulkan in the ND Demo, which is what the image's binary
gives, and 26.4 on its GLES (25.2 before patch 016), so Vulkan stays the
setting there.

Why it stops at 25. A GameCube game waits for the frame it sent to be drawn
(its "draw done" comes back from the video thread), so the time the video
thread needs for a frame decides how many of the console's fields a frame
takes, and the frame rate moves in steps: in the ND Demo 51, which is the
emulation's own speed there, then 25.6, then 17. One step up needs the video
thread's time for a frame - 20 ms of CPU and 3.4 ms of waiting for the RGA
rotation in SDL's swap - down by a quarter, and that time is spread:
Dolphin's vertex loader 30 %, Mesa 27 % with no function above 1 %, the
rest of Dolphin 24 %, the kernel 9 %. Tried and dropped: the vertices
written to ordinary memory and copied into the mapping in one piece
(slower; the loader's writes are not what costs). Not done: the profile the
recipe builds Dolphin with has no OpenGL run, so the backend's own code is
laid out as cold.

**panfrost's BO cache** (`panfrost/mesa-patches/0003`). The same profile
had 14 % of the video thread in the kernel, most of it `mmap`, `munmap` and
page faults: panfrost unmapped a buffer before it put it into its cache and
mapped it again when it came out, and a program that streams its vertices
takes the same buffers out again within the frame. With the patch a cached
buffer keeps its mapping in a 64-bit program (a 32-bit one is short of
address space, and nothing changes for it): 9 % in the kernel. The frame
rate is the same within what can be measured. The short set of games ran
on the patched library with the frame rates of before and a clean kernel
log.

**PanVK's draws** (`panfrost/mesa-patches/0004`, `0008`, `0010`; 1.17). The
module's counters for the GPU's two job slots
(`/sys/module/panfrost/parameters/js_ns` and `js_jobs`) showed where PanVK's
time went: in flycast and Dolphin the vertex and tiler slot was busy 70 % and
84 % of the time and the fragment slot 22 % and 15 %, the two taking turns.
Three things, each with a switch (a drirc option; the same name in the
environment works):

- For an indexed draw this hardware wants the lowest and the highest index
  before the vertices are shaded, and PanVK ran a compute job for each such
  draw to find them, on the slot the vertex and tiler jobs need. `0004`
  (`pan_cpu_index_bounds`) finds them on the CPU while the draw is
  recorded, with a NEON scan, when the index buffer is mapped, the GPU
  cannot write it and the command buffer is submitted once; other draws go
  the old way. Most of the gain is here: with this one off, flycast is back
  at 25.7 and Dolphin at 16.5, the vertex and tiler slot 73 % and 84 % busy
  against 12 % and 23 % with everything on.
- A draw's descriptors were copied into its tables by one more compute job
  for each draw that changed them. `0008` (`pan_cpu_desc_copy`) copies them
  on the CPU while the command buffer is recorded.
- The kernel starts a job when the jobs before it that named any of its
  buffers are done, and a batch's vertex and tiler chain named what its
  fragment job names, so the GPU's two slots took turns. `0010`
  (`pan_jm_overlap`): a second tiler heap, taken in turn with the first, and
  a chain that reads nothing a fragment job writes names its heap alone, so
  it runs beside the fragment job of the batch before. A chain that comes
  after a fragment shader that wrote memory waits as it did.

The frame rates are under "In 1.17" above. Dolphin with `0008` or `0010`
switched off alone gave 34.6 and 29.1, inside the spread of its two runs with
everything on (39.8 and 31.6), so its frame rate does not show those two on
their own; the counters show `0008` (the vertex and tiler slot busy 6.6 ms a
frame without it, 5.7-5.8 with). flycast shows neither (53.3, 53.1, 52.8).
They are in because the series was measured as a whole: the right picture in
five emulators (flycast, Dolphin, Azahar, ARMSX2, PPSSPP 2) and no new line
in the kernel log.

Dolphin's GPU faults on PanVK ("PanVK's job submission" above; `0012`,
1.17): with patches up to `0011` the hundred and more faults at other
addresses are gone (187 lines in a run of 1.16's library, 4 to 7 in the runs
of the patched one). What stayed was one burst in every run, some 35 seconds
after the start: three to six page faults at one address and, half a second
later, the timeout of a job on the vertex and tiler slot. The address is
0x1141FFFF0 with one tiler heap and 0x11C1FFFF0 with two: 4 GiB less 16
bytes above a buffer that starts on a 2 MiB boundary. It is Dolphin's vertex
shader for lines reading one vertex before the start of its vertex stream
buffer, for a vertex number that no index names and a Mali shades all the
same (KNOWN-ISSUES.md, "The panfrost mode: Dolphin on Vulkan leaves GPU page
faults", has the whole of it). `0012` (`pan_jm_vs_checked_ssbo`): on this
kind of GPU PanVK compiles a vertex shader with its storage buffer accesses
checked against the buffer's bounds, as it does when robust buffer access is
asked for, and that read gives zero. On the test build of 1.17 (2027-01-01)
the demo left no line in the kernel log in two runs with the check (35.4 and
36.7 frames a second) and the burst in each of two runs of the same library
with the check switched off (41.7 and 28.7); the picture is the same.
ARMSX2's line expansion reads the vertex before in the same way, and Jak's
title screen does not show the check: 13.1 and 14.0 with it, 13.1 and 12.5
without.

**Rasterization-order attachment access** (`0011`; 1.17). ARMSX2 blends in
its shaders, so a draw reads what the pass has drawn so far. With
`VK_EXT_rasterization_order_attachment_access` it reads the tile buffer.
Without, it samples its render target as a texture and puts a barrier before
each such draw, and a barrier inside a pass ends PanVK's batch: one more
fragment job each time, with the tiles stored and loaded again. Mesa
advertised the extension for its newer architectures only. On the G52 the
order is the hardware's own (a read of the tile waits until the fragment is
the oldest of its pixel, and Mesa's compiler already asks for that wait);
the patch does with the pipeline's flags what the newer path does, and
advertises the extension (`pan_jm_roaa=false` takes it away). Jak and
Daxter's title screen: 9.1 frames a second without it and 13.3 with, the
same library and the same picture; ARMSX2's log says `ROAA=yes
fbfetch=yes(in-tile)`. The malisx2 session pointed at the missing extension.
ARMSX2's render thread is still the busiest one in that scene, 63 % of its
time in ARMSX2's own code and 21 % in PanVK, with about a hundred batches a
frame (2632 jobs a second); what is left of the distance to malisx2 is
there. No other PS2 game was tried with the extension on.

**The OpenGL driver's small changes** (`0005`-`0007`, `0009`; 1.17). `0005`:
panfrost's own search for a draw's index range uses the NEON scan of `0004`.
`0007`: the varying linkage panfrost keeps for a vertex shader was used with
whatever fragment shader came next; with other inputs the draw got another
shader's varying descriptors. The inputs' layout is kept with the linkage and
compared (the Zenith project describes the fault for the RK3326; no wrong
picture was seen here). `0006` and `0009` let Mesa's glthread work on
panfrost and carry the index range of `glDrawRangeElements` through it;
glthread stays off unless `mesa_glthread=true` is set, and nothing in the
image sets it. Measured, 1.16's Mesa against 1.17's: flycast on OpenGL 37.4
and 38.8, Dolphin 25.6 and 25.7, Zelda 45.9 and 45.9; with glthread on 39.6,
26.5 and 45.9. Tried and left out: the two-slots change of `0010` for the
OpenGL driver, ours and the one the Peel-3DS project carries (flycast 38.8
with ours, 38.0 with theirs, 38.8 with neither; Dolphin 25.7, 25.9, 25.7).
In the OpenGL programs tried the vertex and tiler slot is busy 2-15 % of the
time, so there is little to put beside the fragment jobs.

**AFBC, the GPU's own framebuffer compression** (the owner's question of
2027-01-02). Mesa turns it on by itself, image by image; nothing in the image
sets it. In panfrost (OpenGL) a texture or a target larger than 16x16 in the
usual 8-bit, 565, 5551, 4444 and 10-10-10-2 formats and 16 and 24-bit depth
are compressed; multisampled images, 32-bit float depth and images a shader
writes are not, and a 2D texture the program has overwritten whole eight
times goes linear, which is what a core that draws its frames on the CPU
does. PanVK compresses by the same formats, except images made with storage
usage or MUTABLE_FORMAT (Azahar's targets: `azahar-patch-029`) and 32-bit
depth with a stencil plane, which this GPU cannot: on v7 the compressed depth
target's body pointer is the stencil target's base. The frame for the screen
is always linear: no window of the RK3562's display controller reads AFBC.

With it against without (`PAN_MESA_DEBUG=noafbc`, `PANVK_DEBUG=noafbc`), the
build 1.17-20270102150510, governor performance, 15 s at the frame limit, two
runs each, the order turned for the second pair (PPSSPP one); the memory bus
is the dmc devfreq's `load` at 928 MHz:

| | frames a second | fragment work, ms a frame | memory bus, % busy |
|---|---|---|---|
| mupen64plus_next, Zelda (OpenGL) | 58.8 / 57.3 | 10.9 / 11.5 | 41 / 46 |
| PPSSPP 2, Ape Escape Racing (OpenGL) | 30.0 / 30.0 | 2.4 / 2.7 | 19 / 23 |
| flycast, Crazy Taxi (Vulkan) | 53.2 / 52.7 | 4.4 / 5.4 | 35 / 46 |
| Dolphin, ND Demo (Vulkan) | 33.3 / 32.7 | 9.5 / 12.3 | 52 / 73 |
| Azahar, Castlevania's title (Vulkan) | 60.0 / 60.0 | 7.5 / 9.2 | 43 / 74 |
| ARMSX2, Jak and Daxter's title (Vulkan) | 9.4 / 9.4 | 21.2 / 24.4 | 51 / 56 |

It helps in all six and costs nothing in any: 5-23 % less fragment work and
8-42 % less traffic. The frame rates hardly move, because these scenes wait
for the emulator's own threads or the frame limit; Zelda is the one that
waits for the GPU. The pictures are the same. Nothing to switch per emulator.

**A frame's way to the screen** (1.17). The panel is portrait, so every
frame is turned by the RGA from the buffer the GPU draws into to the one the
display shows, and the copy is made right after `eglSwapBuffers`. ARM's
driver has drawn the frame by then. Mesa has only queued it, and in 1.16 the
copy caught the GPU in the middle: a picture in tiles, some new, some old,
some black (KNOWN-ISSUES.md, "The panfrost mode: the picture came in
tiles"). Two things keep it whole in 1.17.

- The kernel (kernel_rk3562 d139b7cfd). panfrost leaves the job's fence in
  the reservation object of every buffer the job writes; the RGA driver
  waits for it before it reads a dma-buf, and the display driver before it
  shows a framebuffer. It is there for every program that copies a frame
  right after the swap: RetroArch, PPSSPP 2 on SDL3 (those two were
  checked), retrorun, Kodi, a program with an SDL2 of its own. With ARM's
  driver there is no such fence and nothing waits.
- SDL2 (`sdl2-patch-0009`). The kernel's wait holds the program inside the
  copy while the GPU draws. With Mesa, SDL's KMSDRM driver hands the frame
  to a thread that waits for the GPU (the buffer's dma-buf polls readable
  when the job is done), copies and flips; the swap returns once the frame
  before is on the screen. `SDL_KMSDRM_PRESENT_THREAD=0` is the old path,
  `SDL_KMSDRM_PRESENT_STATS=1` prints the waits. On 1.17's kernel, the
  image's SDL2 against this one: flycast on OpenGL 37.4 and 42.1, Dolphin
  on OpenGL 25.6 and 29.6. ES on it went through a deep sleep and went on.
  The same library in the Mali mode, where the thread is not used: DraStic
  60, Mina the Hollower 59.9, Crazy Taxi 56.9.

The check was a preloaded library that makes each copy twice, as asked and
again after the GPU is done, and compares the two. 1.16's kernel and SDL2: a
torn copy for nearly every moving frame of ES's carousel and for 116-120 of
120 in Crazy Taxi. With SDL2's thread: none of about 700. On 1.17's kernel
without the thread, RetroArch asked for 40 copies of 120 while the GPU still
drew and PPSSPP 2 for 120 of 120, and none came out torn.

Tried and not in the image, because with the kernel's wait they gave nothing
that could be measured: the same thread for SDL3 (PPSSPP 2 at its 30 frames
either way) and for RetroArch's libgo2 (Zelda 45.9 without it, 45.1 and 45.7
with it two frames and one frame ahead). Once GLideN64's shader is cheaper the
latter does help, 53.4 to 57.6, and is a patch of the recipe again
(KNOWN-ISSUES.md, "The panfrost mode: Zelda in
mupen64plus_next"). One more thing was seen there:
libgo2 fills the whole scanout buffer with the background colour before
every copy, a second pass of the RGA over the screen for each frame. Filling
only when the frame goes somewhere else than the last one in that buffer
took the RGA's time for a frame from 5.2 to 3.5 ms and Zelda from 45.0 to
46.5. In the Mali mode it changes neither the speed nor the picture. SDL3's
patch is kept where its recipe does not take it, `sdl3/not-applied/`.

**The emulators' settings** (`darkos-gpu-settings`, the owner's idea of
2026-12-30). A few settings belong to a driver stack: the backend an
emulator draws with, first of all. `darkos-gpu-mode boot` runs
`darkos-gpu-settings apply <mode>`, which keeps the keys its table names,
and nothing else in a file, in two sets: on entering a mode a file's values
of those keys are saved as the other mode's, and this mode's are written -
the ones saved when the mode was last left, or the image's preset for a key
never saved. So each mode starts with the settings chosen for it, what the
user changes in a mode is there again after a switch away and back, and
the rest of every file (controls, resolution, language) is one for both.
The table: PPSSPP's `GraphicsBackend` (both builds' inis, on every card),
standalone flycast's `pvr.rend` and Dolphin's `GFXBackend`. The presets for
the panfrost mode were OpenGL for all three in 1.16; from 1.17 flycast's and
Dolphin's are Vulkan ("In 1.17" above). 1.16's preset is saved as the mode's
own value on a card that has been in the mode, so the update to 1.17 drops
it there (`ota/hooks/1.17-flycast-panfrost-vulkan.sh`,
`1.17-dolphin-panfrost-vulkan.sh`). A file the tool sees for the first time
is taken as holding the Mali mode's values; one made as a copy of a file it
knows is told to it, `darkos-gpu-settings copied <from> <to>` (1.17:
PPSSPP's launcher, which makes `ppsspp.ini.sdl2` from `ppsspp.ini.sdl` at
the first start of 2.0.2), and takes what is held for the other. The state
is `/var/lib/darkos/gpu-settings/state.json`; `darkos-gpu-settings status`
shows it. A file is written in place of the old one with its owner, mode and
ACL kept (a dual-boot card's `/roms` gives a new file an inherited ACL
otherwise).

**PortMaster.** A port that asks SDL for a desktop OpenGL context gets
Mesa's in the mode, and nothing has to be set for it. A gl4es port stays on
gl4es, over Mesa's GLES: SDL here is built for GLES and gives a GLES
context to a program that asks for nothing else, so such a port handed
Mesa's `libGL.so.1` in place of gl4es draws nothing (Chromium BSU: an empty
screen; ROCKNIX, which does hand it over, has an SDL with desktop OpenGL as
its default). One thing is set for gl4es in the mode. Its test of the
driver wants a pbuffer config, Mesa's GBM display has none, and gl4es then
says "default to none" and draws nothing as well; `libgl_dArkOS.txt`
(`portmaster-e2big.sh` keeps that file) exports `LIBGL_NOTEST=1` when there
is no `/dev/mali0`, and gl4es works with its ES2 defaults. Chromium BSU
draws its menu so. The defaults are fewer than what the test finds on
ARM's driver (no depth textures, no BGRA, no high precision in fragment
shaders), so a port may look plainer in the mode than out of it; a test
that works on Mesa would be a change of gl4es itself, and most ports bring
their own.

**Updates** are done in the Mali mode only: OTA.md, "The panfrost mode".

**What the mode does not have**: malisx2 and the VULKAN DRIVER choice;
Vulkan for 32-bit programs; OpenCL; ARM's driver's speed in anything that
draws with Vulkan.

**HDMI in the mode** (2026-12-30, the owner's cable into a capture card,
1920x1080 at 60 Hz; the owner asked for the check). The console boots in
the mode with the cable in and ES comes up on the TV as it does with ARM's
driver. Twelve games gave the right picture there: RetroArch's gl driver
(GBA; N64 with mupen64plus_next; N64 in the 32-bit RetroArch, which is the
32-bit Mesa), Yaba Sanshiro, flycast, PPSSPP 2 and Dolphin on OpenGL,
Azahar and ARMSX2 on PanVK, a port (Mina the Hollower), and NPU UPSCALE
both ways (the GLES path with a Mega Drive game, the Vulkan layer with a
PSP one, 1440x816 inside the 1080p swapchain). The kernel log stayed clean.
Frames a second:

| | the mode, TV | the mode, panel | ARM's driver, TV |
|---|---|---|---|
| mupen64plus_next, AeroGauge | 57.5 | 60 | 52.5 |
| flycast, Crazy Taxi | 46.5 (OpenGL) | 40.6 (OpenGL) | 56.7 (Vulkan) |
| Dolphin, ND Demo | 30.4 (OpenGL) | 25.5 (OpenGL) | 45.8 (Vulkan) |

The other nine ran at their full 60 or 30. flycast and Dolphin gain on the
TV because nothing is turned there: SDL's swap has no RGA pass to wait for.

The cable pulled and put back with ES in front, in the mode: `hdmi-hotplug.sh`
restarted ES both times, on the panel at 720x1280 five seconds after the
pull (by the display controller's state; nobody photographed the panel in
the nine seconds it was on) and on the TV at 1080p two seconds after the
cable went back (the capture card's frame). No GPU line in the kernel log.

For whoever tests in the mode: a screen grab by ffmpeg's kmsgrab can show a
black wedge across a RetroArch picture, in about one grab of three. It is
the grab reading a buffer that is being drawn again; the panel does not
show it (six camera frames of six were whole, 2026-12-30).

## A silent RGB bridge used to black the screen

`rockchip_rgb` looks for the RK628 bridge and returned `-EPROBE_DEFER` for
ever when it did not answer on i2c. DRM binds whole or not at all, so an RGB
output nobody needs took the working DSI panel with it: black from the moment
the kernel started, on hardware where the panel is fine.

It now waits while initcalls are still running, as before, and binds without
the RGB output once the kernel has given up. Only HDMI through that bridge is
lost. `a9450795f`, ported from `mamaich/kernel_rk3562_rg52mini` `f90073f66`.

This matters on boards where the bridge is damaged, unpopulated or absent —
it is not specific to one revision.

## Two Wi-Fi chips on one power rail

Two RG52 Mini revisions put different chips on the same `wireless-wlan` node
and the same rail: RK915 (SDIO vendor `0x0296`) and AIC8800 (`0xc8a1`). Both
drivers pulse `rockchip_wifi_power()` at module init, so loading both in
sequence leaves the second one having cut power under the first.

Handled, and worth not re-deriving:

* `wifi-driver-load.service` runs `wifi-driver-load.sh`, which tries `rk915`
  first and falls back to `aic8800_bsp` + `aic8800_fdrv` only if that fails;
* `modprobe.d/dArkOS-wifi.conf` blacklists both aic8800 modules, because udev
  would otherwise autoload them off the SDIO vendor id while rk915's probe is
  still cycling the rail, and the firmware download dies mid-flight.

The fallback keys on `modprobe` failing rather than on the interface
appearing. That is weaker in principle — a module can load and bind nothing —
but it is what works on both revisions in practice: `rk915` fails to
initialise where its chip is absent.

## Diagnostics

`DETECT_HUNG_TASK`, `SOFTLOCKUP_DETECTOR`, `WQ_WATCHDOG` and `PSTORE_PMSG` are
on, none of them set to panic. `PSTORE_RAM` was already on, so whatever the
last hang logged survives into the next boot — look in `/sys/fs/pstore`.

`DEBUG_CREDENTIALS` is off: it validates cred structures on every access, and
this device runs only what its own image contains. `HARDENED_USERCOPY` and
`ARM64_SW_TTBR0_PAN` are off for the same reason. `cf236becd`.

## The bootloader

The image ships `mamaich/u-boot-rk3562-rg52mini`, branch `next-dev`, written
to the `uboot` partition at sector 16384 by `build_kernel-rk3562.sh` from
`BSP/uboot-rg52mini.img`. The vendor's own U-Boot is kept beside it as
`.vendor`.

From 1.8 the image ships the fork's release `rg52mini-1.6` (2026-11-08; tag on
092ec0c465, code 75043a5f44), its `uboot.img` with the overclocking tables like
1.5: md5 `cb302b1ced6787d9bec431616fbe6456` (master had next-dev dcf8e77b68,
md5 `fcfa4aca...`, from 2026-11-07 on the owner's word, the same probe without
the two additions below). Against
`rg52mini-1.5` it asks the Type-C chip (HUSB311 at 0x4e) in `rk_board_init()`,
while the early tree is intact, and the kernel tree's fixup uses that answer.
Before, the probe ran from `rk_board_fdt_fixup()`, after distro boot had
loaded the kernel's dtb over the blob the live tree points into. On a card
with dArkOS alone the two files are the same and nothing changes; on a
dual-boot card booting GammaOS the probe always failed, `husb311@4e` stayed
enabled, a revision A board was not recognised and its panel kick never
happened (black screen). 1.6 also tries the probe up to three times and
leaves its result in the kernel's tree: `od -A n -t x1
/proc/device-tree/chosen/rg52,typec-probe` gives `00 00 00 01 00 00 00 00`
(found, raw code 0); the status of `husb311@4e` in dArkOS says nothing, it is
`okay` with any loader. The u-boot session wrote 1.6 to the owner's dual-boot
card (revision B) on 2026-11-08: that answer in both dArkOS and GammaOS, boot
time 15.6 s against 15.5. Revision A was confirmed by a check outside the same
day, on the build of dcf8e77b68 (no flag in `/chosen` yet): `husb311@4e` goes
`disabled` there, so the probe reached the bus and the fixup applied, and the
device starts by itself, the screen on without a press of the power button,
which 1.5 did not do on such a board. Its raw code (NAK or timeout) is not
known and not needed: any bus error counts as no chip, never narrowed to a NAK
(i2c2's pull-up is external, both pins `bias-disable`). That holds while
U-Boot builds no HUSB311 driver: `dm_i2c_probe()` touches 0x4e once, so only
the bus can fail. With `CONFIG_DM_POWER_DELIVERY` the node becomes a device on
the bus, `i2c_get_chip()` probes it, and a driver that fails would read as no
chip on revision B too, Type-C off where it is there. The release itself was also
checked on another revision B board: `fwver uboot-75043a5f44-11/08/2026`, the
flag `00 00 00 01 00 00 00 00`, `husb311@4e` okay (the u-boot session; its
docs at e3e20679a6). On a dual-boot card
the loader reads p3's `rk3562-rg52mini.dtb` for either system (p3 is the only
bootable partition) and dArkOS' update writes that file, so a change to
`i2c@ffa10000` or `husb311@4e` in our tree changes GammaOS' Type-C probe too.
make-ota compares p1 of the two images, so the
packages to 1.8 carry it: from 1.7 gated on 1.5's sha256 (ea7794f7...), from
1.6 and older on the loader below (83422846...). A dual-boot card is still
left alone by darkos-ota: 1.7 -> 1.8 on the owner's dual-boot card
(2026-11-08) left p1, p2 and p5 as they were. 1.9 has the same p1 as 1.8
(sha256 d5014cf6...): its package from 1.8 carries no loader, the one from
1.7 carries it, gated on 1.5's sha256. 1.10 has the same p1 again: neither
of its packages (from 1.9 and from 1.8) carries a loader. Nor do 1.11's (from
1.10 and from 1.9): the same p1 once more. Nor do 1.12's (from 1.11 and 1.10)
or 1.13's (from 1.12 and 1.11): p1 still the same (md5 cb302b1c...).

In 1.7 the image shipped the fork's release `rg52mini-1.5` (tag on
6e4c1d91cb, `next-dev-g6e4c1d91cb`), its `uboot.img`: md5
`9409d6dec3be9efc6ca097f258833b28`, the overclocking tables as below, which
this kernel is fit for (its GPU parks at 300 MHz, KNOWN-ISSUES.md, "v10052026:
the power button rebooted revision A boards"). Against the build below it
adds the menu that picks a system on a card with two of them (a card with
dArkOS alone shows none and boots as before), reads its files from the first
partition marked bootable, and no longer loses a long press that leaves the
charge screen when its 15 s blanking falls due at that moment. Its logo and
charge frames are the ones in `BSP/`, byte for byte. Every OTA package to 1.7
(from 1.1 up to 1.6) carries it and writes it to a card with dArkOS alone whose
`uboot` partition still holds the loader below, which all of them shipped; a
dual-boot card keeps its own, which GammaOS's updates write (OTA.md). Checked
before 1.7 by the GammaOS session on a card of its own (2026-11-05), and with
1.5 -> 1.7 on the owner's dual-boot card (2026-11-06: left alone).

From v10052026 up to 1.6 it was `uboot-oc-stocktee-shmkept.img`
(`next-dev-g6eeb07c058-dirty`, md5 `0e743c774c9892195715251dd2262ade`): the
stock BL32 v1.07 (`3.13.0-891-g9f2aca7d1`, 473472 bytes in the FIT) and a BL31
whose frequency tables carry the overclocking entries from `05-разгон.md` in
the U-Boot fork. Those entries only matter if the kernel asks for those rates.
Since `cc3acb8c3` it can: the CPU table has a 2208 MHz step marked
`turbo-mode`, used only with cpufreq boost on, and the GPU table a 1000 MHz
one, capped at 900 MHz outside the overclock governor (KNOWN-ISSUES.md, the
"overclock" governor). Without boost the CPU table ends at 2016 MHz. The name
says the SHM patch below is kept.

v09292026 shipped the build made from `uboot-bl32-v102.img`
(`next-dev-g66a8e67e16`): BL32 v1.02 in the FIT instead of v1.03, and the SHM
patch described below.

It replaces a stock `U-Boot 2017.09` that ran with `rk3562-evb`, the Rockchip
evaluation-board device tree: twelve kilobytes with no dsi, panel, vop or
route nodes, which is why nothing the earlier notes here tried ever put a
picture on the screen. This one brings power-off, exit from charge mode,
the splash, the charge animation, the LED at power-on and a working console.

What it wants from this side, all on the boot partition (partition 3, the FAT
one, which carries the GPT legacy-bootable attribute — that is how U-Boot
finds it):

| | |
|---|---|
| `rk3562-rg52mini.dtb` | **required**, exactly that name. U-Boot runs on it, and without it the screen stays black although the device boots |
| `logo.bmp` | the splash, 720x1280 |
| `battery_0..5.bmp`, `battery_fail.bmp` | charge animation, 220x110, drawn centred |
| `extlinux/extlinux.conf` | how it finds the kernel, last of four boot methods it tries |

The charge frames in `BSP/` are **24-bit and uncompressed**, taken from the
release. The vendor's own are 8-bit RLE, and this U-Boot did not draw them when
they were tried, a silent failure. The format as such is not the reason: the
decoder (`drivers/video/drm/libnsbmp.c`) has RLE8, and the dual-boot menu and,
since 1.17, `logo.bmp` are 720x1280 8-bit RLE and are drawn (the console,
2027-01-02). Why the vendor's frames were not is not known.

`logo.bmp` is the vendor's mark in gold on black since 1.17. Before, it was
orange on white, too bright at night.

**Never ship `logo_kernel.bmp`.** U-Boot hands that file to the kernel so the
picture survives the handover, and on this device the handover blanks the
panel: boot proceeds normally and the screen goes black the moment the system
reaches the display. `build_kernel-rk3562.sh` deletes it defensively.

The resource partition is empty on this device, so everything the vendor would
normally keep there is read off the boot partition as ordinary files.

### OP-TEE is not used, and its memory is given back

Nothing in this image talks to the secure world. No `/dev/tee*` consumer
ships, `tee-supplicant` is not installed, and vendor storage goes through
`CONFIG_ROCKCHIP_VENDOR_STORAGE` rather than OP-TEE, so the MAC address and
serial number do not depend on it.

Two halves, and they have to match:

* Up to v09292026 the bootloader carried **BL32 v1.02**, which declares an
  8 MiB OP-TEE region where later blobs declare 10 MiB; v10052026 is back on
  the stock v1.07 and gives those 2 MiB up again. `param_parse_optee_mem()` in
  `arch/arm/mach-rockchip/param.c` hands the 2 MiB SHM window at the tail of
  that region back to Linux.
* The kernel is built with **`CONFIG_TEE` and `CONFIG_OPTEE` off**. Had the
  driver come up it would have negotiated that same window as shared memory
  and both sides would be writing the same pages.

The `firmware/optee` node in `rk3562-linux.dtsi` stays. Without the driver it
does nothing, and that file is shared with the Android work on this board,
where the node is what stops a vendor self-check from rebooting in a loop.

None of this touches the vendor firmware, which boots from eMMC through a
different chain of bootloaders.

### The console

The TX/RX/GND pads are `uart0m0` (GPIO0_D0/D1), 1500000 8N1, 3.3 V; do not
feed power from the adapter, and note that not every USB bridge will do that
rate. The kernel's own console rate is separate — `rockchip,baudrate` in the
`fiq-debugger` node — and is already `1500000` here, which is what keeps the
port readable across the handover.

Do not move the port to `uart0m1` (GPIO1_B3/B4): those pins are the SD card's
data bus and the device stops booting. The same goes for `uart5m0` and
`uart7m1`.

**U-Boot rewrites the command line's first `console=` rather than appending
its own.** Here both sides name the same thing, so nothing moves — but it
means a `console=` added for debugging will be the one that disappears, and
that a second console has to go after the first to survive. It is also the
reason dropping `console=tty1` for the boot logo is safe: what U-Boot
substitutes is its serial console, never a vt.

### Charging

With a cable attached the device enters charge mode and does not boot. Hold
power for about three seconds to leave it; a short press does nothing. On the
serial port this shows as `Exit charge animation...`. After leaving charge
mode the splash is drawn, so the last battery frame does not stay on screen.

### The battery's values by board revision

The factory firmware carries a device tree for each board revision, v10 for
revision A and v14 for revision B (the board with the HUSB311 Type-C chip),
and the two differ in four values of the battery and the charger only:

| | revision A (v10) | revision B (v14) |
|---|---|---|
| `bat_res`, mΩ | 80 | 69 |
| `power_off_thresd`, mV | 2800 | 3400 |
| `max_chrg_voltage`, mV | 4300 | 4280 |
| `chrg_finish_cur`, mA | 300 | 150 |

Both have `design_capacity` 4642, `design_qmax` 5106 and the same OCV table.
Ours came with the port from the RG56 Pro: 4654 and 5119, `bat_res` 78, 2800,
4300/300, and an OCV table a few mV lower. In the four values that is
revision A's, near enough, and those stay for revision A.

From 1.14 (kernel_rk3562 b9c60403d) revision B takes v14's four values. Our
U-Boot probes the HUSB311 and leaves its answer in `/chosen/rg52,typec-probe`
(the first word 1: the chip answered). `rk817_battery.c` and
`rk817_charger.c` then put each `rg52,revb-<name>` of their node in the place
of `<name>`. Revision A, and any other boot loader, keep the node's own
values. dmesg has a line `board revision B: <name> <old> -> <new>` for each.
The charger sets its voltage in 50 mV steps, so 4280 gives 4.25 V, as on the
factory firmware. Checked on the owner's revision B console (2026-12-16): the
four lines, CHRG_VOL_SEL in the PMIC's register 0xE4 0xc2 -> 0xb2, the end of
charge in 0xE6 0x42 -> 0x40. U-Boot's charge mode keeps its own device tree's
values.

`power_off_thresd` powers nothing off: below it, less 70 mV, the battery
driver only reads 0%. What powers the console off is the next section.

### Low battery

Up to 1.13 nothing acted on a low battery. The battery read 0%, and the
console ran on until the PMIC cut the power, in the middle of a game: what
was not saved was lost, and the card could be in the middle of a write.

From 1.14 `darkos-lowbat` (`scripts/rk3562/darkos-lowbat`, a service of its
own, `/usr/local/sbin`) reads the battery every minute, every 20 s from 10%
and every 5 s from 3%. When it reads 1% or less while discharging, twice 5 s
apart:

1. The game ES started gets one SIGTERM, what its own exit does: RetroArch
   writes the game's save memory, and the state too when Auto Save State is
   on. Only one: up to 1.15 a second SIGTERM made RetroArch `exit(1)` at
   once, without saving (from 1.16 a repeat within 8 s is the same request,
   `retroarch-patch-0028`), so the shells, `sudo` and the like that would
   pass the signal on get none.
2. Up to 15 s for the game to end, and 5 more for the scripts that started it.
3. `sync`, then `systemctl poweroff --check-inhibitors=yes`. A shutdown lock
   (the DDR tool while it writes the eMMC) holds it back, and nothing is
   closed until the lock goes.

With a charger in (the battery's status `Charging` or `Full`) it does
nothing. Each step goes to the journal (`darkos-lowbat`) and to
`/var/log/darkos-lowbat.log`. Asleep, the sleep hook's power-off after two
hours on battery is what there is.

Options → Advanced → **Disable Low Battery Shutdown** turns it off (the flag
`/home/ark/.config/.NOLOWBATSHUTDOWN`, read at every reading, so no restart).
The entry then becomes **Enable Low Battery Shutdown**, like Disable BIOS
Check. Its message is in Russian when ES's language is `ru`, in the Uni2
Terminus font, which has Cyrillic.

For tests, from the environment only: `LOWBAT_CAPACITY=<file>` and
`LOWBAT_STATUS=<file>` are read in place of the battery's, and
`LOWBAT_NOPOWEROFF=1` closes the game and stops short of the power-off. Tried
in WSL on a made-up process tree (2026-12-16): one SIGTERM to the "emulator",
none to a process named `sudo`, the wrapper's lines after the game run, and
nothing done while charging.

## The memory clock: 928 MHz from the eMMC loader

The memory (LPDDR3) runs at 798 MHz with the stock loader, and at 928 MHz it
is stable on several RG52 Minis of both revisions, A and B (the owner). The
research and the patch are the GammaOS fork's:
[doc/rg52mini/04-частота-памяти.md](https://github.com/mamaich/GammaOSNext-RG52mini/blob/develop/doc/rg52mini/04-%D1%87%D0%B0%D1%81%D1%82%D0%BE%D1%82%D0%B0-%D0%BF%D0%B0%D0%BC%D1%8F%D1%82%D0%B8.md).
The clock is set by the memory loader (DDR init and SPL) in the idblock of the
internal eMMC, sectors 64-2111, which the boot ROM runs first whatever card is
in: one install serves dArkOS and GammaOS alike, and an update of either never
touches it (OTA.md). With it `/sys/class/devfreq/dmc/available_frequencies`
ends at 928000000 instead of 798000000; perfmax holds the top step in games.

`scripts/rk3562/ddr928/install-ddr928.sh` is that fork's installer byte for
byte (sha256 840844ab..., made by `device/rg52mini/tools/mk-ddr928-installer.sh`
there), in the image at `/usr/local/share/ddr928/`. It carries both idblocks,
the 928 MHz one and the stock one it was made from; it writes the 928 MHz one
only over that stock one (sha256 of the loader's data), puts the stock one
back, and reads every write back. `--check` only reads.

**Options -> Tools -> DDR Overclock** (from 1.8, RG52 Mini only;
`/usr/local/bin/ddr928-tool.sh`, a dialog program like Wifi and Bluetooth):

* installed: says so and offers to remove it or to exit. Removing writes back
  the loader area the tool saved before installing, while its sha256 matches
  the one noted then (`/roms/backup/ddr928/pre-install-backup.sha256`), and
  otherwise the stock loader the installer carries; then it offers a restart;
* not installed, the stock loader in place: offers to install, behind a
  warning that has to be accepted (the device may not turn on again, and
  bringing it back means opening it for MaskROM mode); then a restart;
* any other loader, or no eMMC: says why, and only exit;
* a write that fails is followed by an offer to write the stock loader at
  once (`--restore` of the image the installer carries, whatever the eMMC
  holds by then).

Before a write it wants 30% of battery or the charger, and while writing it
holds off the power key, sleep and shutdown (systemd-inhibit). Each write
leaves the installer's backup of the whole area before the first partition
(8 MB, vendor storage included) in `/roms/backup/ddr928/`. It speaks Russian
when ES's language is `ru` (console font Uni2-Terminus, which has Cyrillic),
English otherwise. The entry in Tools, `/roms/tools/DDR Overclock.sh`, only
starts the tool: a new image has it, the update to 1.8 adds it
(`ota/hooks/1.8-ddr-overclock.sh`).

Checked on the owner's RG52 Mini (revision B, 2026-11-08), started from ES as a
user would, every write followed by a restart: removed with the stock loader
the installer carries (no backup of the tool's yet), 798 MHz; installed, 928;
removed from the tool's backup, its checksum verified, 798; installed, 928.
The screens in both languages, a damaged backup and a failed write in the
tool's dry run (`DDR928_FAKE`, `DDR928_DRYRUN`, see the script). Select+Start
leaves it as it leaves the other tools, nothing of it left running.

## Boot logo, kernel side

The kernel draws its own logo after U-Boot's — `CONFIG_LOGO` plus
`BSP/logo_linux_clut224.ppm.gz`, which `build_kernel-rk3562.sh` unpacks into
`drivers/video/logo/` before building. Since 1.17 the artwork is a dark
metallic "RG52 MINI"; before, it was the vendor's, lifted from the EmuELEC boot
partition. It is 1280x720 landscape, which `fbcon=rotate:1` turns
for the panel, with at most 224 colours. GammaOS Next's kernel has the same file.
The kernel repository holds it too (cd8952965), for a kernel built on its own;
a new picture goes into both places.

Two things outside the kernel are required, both in the command line built by
`finishing_touches-rk3562.sh`:

* `loglevel` above 4, because fbcon skips the logo when
  `console_loglevel <= CONSOLE_LOGLEVEL_QUIET`;
* no `console=tty1`, or the boot log is printed over it.

Both halves — bootloader and kernel — first ship in the 2026-09-16 image.
Watch out for the trap that kept the kernel half out of it on the first
attempt: see the `.config` note in BUILDING.md.
