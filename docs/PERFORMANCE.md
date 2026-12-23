# Performance

Four Cortex-A53 at 2.0 GHz and 2 GB of RAM in a case with no heatsink. Two
things actually limit emulation here — the thermal budget and memory pressure —
and everything below is sorted by whether it was measured, shipped, or merely
sounds good.

## What the device does under load

Measured on the Android port of the same hardware, which shares the SoC, the
case and the power tree:

    GPU  at 6/6 (the lowest of six DVFS steps) within seconds of a 3D load
    CPU  throttled by the same thermal zone
    skin temperature climbs until the trip points act, then stays there

The important part is that the GPU sits at the *bottom* step, not somewhere in
the middle. That rules out a whole family of explanations.

### Power-budget weights do not help — tested

The `power_allocator` governor divides the sustainable power budget between
cooling devices according to `contribution` in the device tree, exposed as
`cdev0_weight`/`cdev1_weight`. The obvious idea is to give the GPU more of the
budget and the CPU less.

It was tested at 8:1 — GPU 2048 against CPU 256 — and changed nothing. The GPU
stayed at 6/6.

Why: the constraint is not how the budget is split, it is the ceiling itself.
When the zone is above its target, the allocator shrinks *every* device's
allocation; the weights only decide the proportions of something that is
already too small. A bigger slice of a budget that is one sixth of what the GPU
wants is still the bottom DVFS step.

Do not re-litigate this one. It is written up in the Android port's
`docs/09-hardware-notes.md` under "what did not help".

### `sustainable-power`

`sustainable-power` in the thermal zone tells the allocator how many milliwatts
the device can dissipate indefinitely. It is a *description* of the hardware,
not a limit — raising it does not make the device cooler, it makes the governor
believe there is more headroom than there is, so it throttles later and less.

If the number is genuinely too low the result is a device that runs cool and
slow for no reason, and raising it is free performance. If it is right,
raising it means the die runs hotter, the trip points act harder when they
finally do, and the outcome is oscillation instead of a steady state — plus
whatever a permanently hotter part does to its lifetime and to the case
temperature in someone's hands.

Not changed. Without a thermocouple on the case there is no way to tell which
of those two situations this is, and the failure mode of guessing wrong is a
device that gets hot in the hand.

Raising `trip-point-1` has the same shape and the same objection. A heatsink or
a thermal pad against the shield can is the honest fix, and it moves the real
constraint instead of the reported one.

## Shipped

### Two-tier swap

2 GB of RAM with no swap at all was the previous state. Now:

| tier | size | priority | where |
|---|---|---|---|
| zram | 1536 MB | 100 | RAM, compressed |
| eMMC | 256 MB | 10 | `swap` partition |

zram fills first because its priority is higher; the eMMC partition only takes
what zram rejects — pages that do not compress, and pages cold enough to have
been written back. On Android on this device zram was clearly worth having, and
that is what prompted it.

`lzo-rle` is the compressor (`ALGO_PREF="lzo-rle lz4 zstd lzo"`, walked against
what `comp_algorithm` actually offers). Speed is the scarce resource on four
A53s: zram only pays if compressing costs less than the fault it avoids.
lzo-rle has been the kernel's own default since 5.1 for that reason. `lz4` was
added to the kernel (`CONFIG_CRYPTO_LZ4=y`) so the list has somewhere to fall.
Put `zstd` first instead if RAM turns out tighter than CPU — it compresses
appreciably better and would keep the eMMC tier idle longer.

Writing a name the kernel does not have fails *silently* and leaves the default
in place, which is how the first build ended up on lzo-rle by accident rather
than by choice. The script now reports which one it got.

eMMC wear was the concern, and the tuning answers it:

* `vm.swappiness=100` — sounds aggressive, is the opposite. It biases reclaim
  towards anonymous pages (zram, cheap) instead of file pages (re-read from
  eMMC). Low swappiness on a zram system means *more* eMMC traffic, not less.
* `vm.page-cluster=0` — one page per fault instead of eight. Readahead is
  pointless against RAM.
* The eMMC tier is last-resort by construction: priority 10 against 100.

`/usr/local/sbin/emmc-swap` finds the partition by GPT label, never by a
device path, and leaves it alone if it is mounted or if `blkid` reports
anything but swap or nothing. A partition that already is swap is just
enabled. A raw one, as these consoles ship it, is formatted once with
`mkswap`, and only if its size is between 64 MB and 2 GB. It waits up to 30 s
for `/dev/disk/by-partlabel/swap` to appear, because udev and the service
race. It never runs `mkswap` over something `blkid` recognises — `mkswap` on
the wrong device is unrecoverable.

`CONFIG_ZRAM_WRITEBACK=y` is in the kernel but not wired up. It is the other
way to spend the eMMC partition: instead of a second swap device, zram evicts
its own idle or incompressible pages to a backing block device. Cleaner in
principle — one swap device, the kernel decides — but it needs a writeback
device configured and an idle-marking policy, and the priority approach already
works and is trivially observable in `/proc/swaps`.

### Kernel modules stripped

`--strip-debug` on every `.ko` in `finishing_touches`: 100 MB → 6.3 MB. Not a
speed change, but it is 94 MB of an SD card and of every image download.

Never plain `strip` on a module — it removes the symbols `MODVERSIONS` CRCs are
computed against and the module stops loading.

### The kernel itself, not just its modules

`Image` went from 39,164,416 bytes in v09162026 to 32,965,120 in v09292026,
6.0 MB smaller, in two steps and for two different reasons.

The first, about 4.9 MB, was debugging the device never reads. `FUNCTION_TRACER`
alone was 473,376 bytes of `__start_mcount_loc` — 59,172 trace points, each of
which costs a 24-byte `dyn_ftrace` record at boot, about 1.4 MB of RAM, plus
the `-pg` prologue padding left in `.text` for good. `DYNAMIC_DEBUG` was
356,384 bytes of descriptors. Also off: `SLUB_DEBUG`, `SCHED_DEBUG`,
`IKCONFIG`, and the debugging inside the drivers that do run — `ROCKCHIP_DEBUG`,
`ROCKCHIP_DRM_DEBUG`, `ROCKCHIP_RGA_DEBUGGER`, `RK_DMABUF_DEBUG`,
`SW_SYNC_DEBUG`, `BT_DEBUGFS`, `USB_GADGET_DEBUG_FILES`, `PM_DEBUG`,
`DEBUG_DEVRES`, `BLK_DEV_IO_TRACE`, `RCU_TRACE`.

The second, 1.1 MB, was the two GPU drivers that cannot bind on this hardware —
see HARDWARE.md.

Deliberately kept: `KALLSYMS`, because panic reports now go to pstore and are
worth reading by name (`KALLSYMS_ALL` was already off); the hang detectors; and
`DEBUG_FS`, which turned out to need asking for explicitly — `BLK_DEV_IO_TRACE`
was the only thing selecting it, and `scripts/rk3562/ledctl.sh` drives the power
LED through `/sys/kernel/debug/regulator/vcc-led/enable`. Switching off
blktrace would have taken the LED with it. See BUILDING.md for how to catch
that class of mistake before it reaches an image.

### Cortex-A53 build flags

See KNOWN-ISSUES: sixteen core-build scripts targeted Cortex-A55, and the Amiga
emulator was built for ARMv8.2-A on an ARMv8.0-A part. `-mtune` was only
costing scheduling; the `-mcpu` was potentially fatal.

### PPSSPP without hardening

`-fno-stack-protector -U_FORTIFY_SOURCE` for PPSSPPSDL only, on the two
`-DCMAKE_{C,CXX}_FLAGS` arguments in `rk3562_core_builds/scripts/ppsspp.sh`.

They started out exported as `CFLAGS`/`CXXFLAGS` from `build_ppssppsa.sh`,
which did nothing at all: cmake reads those environment variables only when
`CMAKE_C_FLAGS`/`CMAKE_CXX_FLAGS` are unset, and that script sets both
explicitly. Nothing failed, nothing was logged — the build just quietly kept
the hardening. It was caught by reading `flags.make` out of a running build,
which is the way to check this kind of change:

    build/CMakeFiles/PPSSPPSDL.dir/flags.make

The reasoning is narrow and does not generalise: this device runs only software
from this image and never downloads executables, and PPSSPP's inner loops are
the kind of small hot functions where a canary per call is measurable. It has
not been benchmarked. If someone does measure it and the difference is noise,
take it back out — the flags exist for a reason.

### PSP: PPSSPP 2.0.1 beside 1.20.4, and what EasyPSP brings (1.15)

PR #10 proposed EasyPSP 0.0.5 (artmanul7/easypsp: PPSSPP 2.0 and 138 changed
files, GPL-2.0-or-later) as the default PSP emulator. The owner's call
(2026-12-22): not EasyPSP itself, but PPSSPP 2.0.1 from upstream as a second
engine, its speed-ups taken where they work, and 2.0.1 the default only if it
is faster. What of EasyPSP is about speed on one screen: three defaults it
sets for DRM devices (anisotropy 2x, `InflightFrames` 3, `DepthRasterMode`
low quality), resolutions below 1x, and Smart Auto Frameskip. The rest is the
second screen, 1 GB of memory, the UI and BananaOS.

Measured with `sess19/pp201/bench/pspbench.sh` in the WSL home: the owner's
`ppsspp.ini.sdl` (2x render, Vulkan) in a profile of its own, a save state of
1.20.4 loaded with `--state`, from 58 C; 25 s after the start a 20 s window at
normal speed, then fast forward held (Tab on a virtual keyboard) for 1 800
emulated frames after 300. Speed is `hleEnterVblank` calls a second (a uprobe)
over 59.94; CPU is PPSSPP's utime+stime in % of one core; GPU is the Mali's
`utilisation`. 2.0.1 is our build with our patches ported (`ppsspp2-patch-*`),
the compiler and flags of the 1.20.4 recipe.

Fast forward, every run (balanced order, A B B A or wider):

| game, scene | 1.20.4 | 2.0.1 | 2.0.1, `InflightFrames` 3 | 2.0.1, depth raster low | 2.0.1, SAS thread on |
|---|---|---|---|---|---|
| Hot Shots Golf 2 demo, the first stroke | 355.6, 356.8, 355.9, 356.8 % | 338.1, 339.0, 331.6, 335.8 % | 333.8, 342.4 % | 333.3, 339.9 % | |
| Ape Escape Racing demo, a race | 293.8, 293.0, 294.6, 294.0, 292.8, 293.6 % | 270.6, 279.2, 281.0, 274.7, 277.9, 277.3 % | 274.4, 273.1 % | 274.5, 277.1 % | 277.5, 279.1 % |

At normal speed all of them hold 100 % and 60 fps, and the load is about the
same (Ape: CPU 51 % against 54 %, GPU 30-31 % against 28 %; Hot Shots Golf: 47
against 48 %, 33 against 29 %). So where the CPU limits 2.0.1 has 5-7 % less
headroom, and it is not the default (where the GPU limits it is the faster
one, below); EasyPSP's defaults change nothing here. (Daxter from a cutscene
gave 2 289-2 298 % against 1 847-1 883 %: the scene is no game play, only the
direction holds.)

Where 2.0.1 loses: perf over the fast forward of Ape shows the emulation
thread's own code (not the JIT) at 27.8 % of the samples against 18.9 %
plus 4.7 % of 1.20.4's SAS thread. Upstream moved the SAS mix onto the
emulation thread in 2.0 (00178b9, for phones that put the thread on a slow
core; the setting was renamed `SASMixingThread` so that old configs get the
new default), but `SASMixingThread=True` does not win it back (above). The
rest is new GPU work on the CPU: 2.0 clips and culls on the CPU for accuracy
(`TestBoundingBoxFast` 1.9 %, `ClipCullPrims`, near-plane clipping of flat
draws, 4e4b2b4), not to be switched off.

Smart Auto Frameskip (`ppsspp-patch-011` for 1.20.4 and `ppsspp2-patch-011`
for 2.0.1, from EasyPSP's `EasypspSmartFrameskip.h`) is an option, off as in
upstream: Graphics, "Smart Auto Frameskip" under Frame Skipping (ini
`SmartFrameSkip` in `[Graphics]`). It skips a frame only after two 250 ms
windows below 90 %, never two in a row, and while it is on "Render duplicate
frames" is off. EasyPSP's way out wants 98 % with at most one frame in ten
skipped, which a game keeping up only by skipping every other frame never
shows; ours leaves by a probe instead: while active it stops skipping for
0.5 s now and then and leaves if the game keeps 95 %; after a failed probe the
next comes twice as late (2 s, up to 16 s). Ape Escape Racing rendered at 8x
(GPU 97-98 % busy), the same 1 200 emulated frames from the state, 2.0.1:

| | speed | frames shown |
|---|---|---|
| 2.0.1, duplicate frames off | 82.7, 82.6 % | 25.0 fps |
| 2.0.1, Smart Auto Frameskip | 91.8, 91.5, 91.9 % | 26.5, 26.4, 26.4 fps |
| 1.20.4, duplicate frames off | 65.8, 65.1 % | 19.8, 19.6 fps |
| 1.20.4, Smart Auto Frameskip | 90.0, 89.3 % | 19.5, 19.7 fps |

A debugging build's log showed it come on in the heavy stretch and leave 2 s
after it (the third 2.0.1 run is the build without the log). At the owner's 2x every test game holds 100 % and it never comes
on. The rebuilt 1.20.4 with it, off, is as fast as the shipped one (Ape at 2x:
100 %, CPU 56 %, GPU 30 % both; fast forward 289.5 and 290.1 % against 291.4
and 291.2 %). Where the GPU is what limits, 2.0.1 is the faster one (82.7
against 65.8 % above; at 2x it used 3-4 points less GPU too): a game too heavy
for 1.20.4 is worth a try on "standalone-2.0".

**Duplicate frames.** Our `ppsspp.ini.sdl` (as upstream dArkOS's) has "Render
duplicate frames to 60hz" on: a game drawing 30 frames a second is presented
60 times. Ape Escape Racing is such a game. At 4x render that alone held it at
96.5 % (57.8 fps presented); with Smart on, which turns duplicates off, 100 %
and 29.3 fps, with no frame skipped (the debugging build's log). At first this
read as Smart halving the frame rate; it was the duplicates. Off at the
owner's 2x in 1.20.4, the same 1 200 frames of Ape: 100 % either way, CPU 56
-> 49 %, GPU 30 -> 23 %, 30 fps presented instead of 60. Off for the RG52
Mini from 1.15 (the owner, 2026-12-22, after playing Ape Escape Racing: no
judder, no artefacts). Of the test games Ape Escape Racing and Hot Shots Golf
2 draw 30 frames a second of their own, Daxter, Final Fantasy (menus) and
Street Fighter Alpha 3 (its first screen) 60, where the setting changes
nothing. `ppsspp.sh` switches an older card's `ppsspp.ini.sdl` once (flag
`PSP/SYSTEM/.duplicate-frames-off`), so a player can turn it on again.

**2.0.2.** Upstream released 2.0.2 on 2026-12-22 (203 commits of fixes after
2.0.1); 1.15 ships it as the second engine. Our builds with our patches
(`pp201/bench`, A B B A, 2026-12-23, duplicate frames off): at the owner's 2x
every game the same, 30 or 60 fps at 100 %. In fast forward Ape Escape Racing
289.0 % against 2.0.1's 287.7 and Hot Shots Golf 2 349.9 against 346.4. Ape
at 8x, GPU-bound: 53.6 % against 53.6 at normal speed; in fast forward 96.0
against 98.2, with the GPU held at 757-825 MHz by the heat. Daxter's opening
film in fast forward: 1910 % against 1984 (19 times its speed; at normal
speed 100 % and CPU 25 % with either).

### Dreamcast, Naomi and Atomiswave: the standalone flycast first

ES starts the first emulator of a system. Measured on 2026-10-17, build
20261016184025, overclock governor: each emulator's own FPS counter read from
four screen grabs 8 s apart, after 45 s.

| | Crazy Taxi (attract demo) | Knights of Valour - The Seven Spirits (Atomiswave) |
|---|---|---|
| standalone flycast | 59-60 | 59-60 |
| retroarch, flycast / flycast_rumble | 37-44 / 39-45 | 30-60 |
| retroarch32, flycast32_rumble | 38-45 | grey screen, 9.4 |
| retroarch32, flycast_xtreme | 42-48 | 30-60 |
| retroarch32, reicast_xtreme | 41-58 | 30-60 |
| retrorun, flycast | (VMU error page) 40-44 | 59-60 |
| retrorun32, the three 32-bit cores | (VMU error page) 36-46 | 55-60 |

The standalone is the only one at full speed in both, so it is first for all
three systems (Dreamcast changed in 98e7715; it used to start retroarch32
`flycast32_rumble`). A choice made in ES per system or per game still wins.
Saves do not carry over: the standalone keeps its own VMU and NVRAM files.

retrorun never got past Crazy Taxi's VMU error page because the test pressed
Start on a virtual pad (see KNOWN-ISSUES, retrorun), so its numbers there are
not comparable. Why `flycast32_rumble` (a May 2024 build from retroarch-cores)
shows a grey screen on this game was not looked into; it logs
"FlashRom: ReadAMDID1 unexpected write" where `flycast_xtreme` does not.

Why the RetroArch cores sit near 43 fps was found on 2026-11-09, and it is
not the GPU driver, though the same game ran at 59 on older libmali builds
(g24p0, g13p0, g2p0): the core's threaded renderer
(`reicast_threaded_rendering`) together with RetroArch's audio sync. The
emulation thread blocks on the full audio buffer once per audio period
(22.8 ms), and the core drops a frame that arrives before the last one was
taken, which leaves two stable speeds: one frame per audio period, about 43,
or 60. The driver's timing only decides which of the two a game falls into;
the GPU spends about 1.8 ms on a frame with every blob. With
`reicast_threaded_rendering = "disabled"` every blob gives 60.0 in both
arches. The default is not changed: without the thread emulation and
rendering share a core, and the heavy Dreamcast, NAOMI and Atomiswave games
were not measured that way. Before blaming a driver version for a difference
in speed, look for a timing mode like this one.

### A profile (PGO) for the heaviest emulators (1.3)

Compiler flags alone gained nothing on these emulators ("Not worth doing",
below); a profile did. Each is built with clang 19 and a profile trained on
this device, the compiler being xtool's amd64 clang in the chroot
(BUILDING.md):

| | build | measured | without | with |
|---|---|---|---|---|
| ARMSX2 (PS2) | profile, ThinLTO of the core | Jak and Daxter's PAL intro, frames 300-1850, fps | 31.4 | 34.1 (+8.6%) |
| Azahar (3DS) | our profile merged with GammaOS's | Super Mario 3D Land 1-1, CPU capped at 816 MHz, fps | 24.7 | 30, then the GPU's limit |
| malisx2 (Vulkan driver) | full LTO, profile | Castlevania's 368 pipelines compiled | 8.1 s | 7.4 s |

A profile names a file-local function by the path of its source, so it is
made from a tree at the chroot's path (`/home/ark/...`), or clang drops those
functions. GammaOS's profile alone did nothing for Azahar here (24.8 fps): it
comes from an Android build, and 44% of its counts are on functions whose code
differs in ours. TODO.md has the series.

### PS2 on malisx2 (1.4)

ARMSX2 runs on malisx2, the open Vulkan driver, by default: 10-12% faster
there than on Arm's driver. The other systems stay on Arm's and can be
switched per system in ES. TODO.md, "malisx2 measured against libmali" and
"malisx2 for 1.4", has the series; KNOWN-ISSUES.md, "Vulkan: Arm's driver or
malisx2", what each version of the driver changed.

### perfmax: performance unless told otherwise (1.3)

ES passes perfmax an empty governor unless one was picked for the system or
the game, and up to 1.2 games then ran on `ondemand`, `simple_ondemand` and
`dmc_ondemand`. perfmax now puts `performance` first. Super Mario 3D Land in
Azahar, one savestate, before `azahar-patch-006`: 24.0 fps before, 26.7 with
performance, 29.9 with overclock (KNOWN-ISSUES).

### gpu-cpucap: the CPU gives way when the GPU is held (1.3)

The CPU and the GPU share one thermal budget. Under the performance and
overclock governors perfmax starts `gpu-cpucap` and perfnorm stops it. Every
2 s the CPU's limit goes a step down while the GPU is 80% busy or more and the
thermal governor holds it, and a step up while the GPU is under 60% busy, while
the thermal governor does not hold it (since 1.15), or while the SoC is 5 C under
the first trip; 1200 MHz at the lowest. God of War's demo on a
hot device, on the charger, its first version (a 1608 MHz floor): 28.0 and
28.2 fps against 27.0 and 25.0 without. On a cool device it changes nothing
(TODO.md, "PS2: the GPU gets the heat").

Since 1.15 the cap also goes up while the GPU is not held. Before, a GPU 60-79%
busy and free kept the cap where a hot spell had left it: the malisx2 session saw
God of War at 1416 MHz for minutes with the GPU at 900 MHz, and in the Luigi's
Mansion remake in fast forward the old rule held the CPU at 1800-1870 MHz and
lost 3-4%. Checked against the old rule (the owner's condition: no noticeable
loss), the two alternated within each run; the means of the segments, old
rule against new:

- God of War's demo (ARMSX2, two 48-minute runs in the orders old new off
  and new old off, 82-85 °C): 27.77 against 27.78 vsync/s (50 is full
  speed; with no cap at all 27.31).
- The Luigi's Mansion remake in fast forward (Azahar): 78.7 against 81.4
  core frames/s; Super Mario 3D Land: 118.3 against 118.7.
- Luigi's Mansion 2's title in fast forward (Azahar; the GPU 94% busy but
  not held, 71 °C): 13.66 against 13.58.
- Jak and Daxter and Burnout 3's demo (ARMSX2): the cap never stepped.
- ND Demo (Dolphin, 83 °C): 39.37 against 39.18 fps.
- Dead or Alive 2's attract in fast forward (the flycast core): 45.56
  against 46.35.
- Ocarina of Time's attract in fast forward (mupen64plus-next): 87.39
  against 86.68.
- Daxter's title in fast forward (the PPSSPP core): 118.87 against 118.71.

The differences other than the remake's are within one segment's noise.
In none of them did the new rule step more than six times in a segment
(no see-saw of up and down), and the temperatures were the same. In most
games on the hot console the GPU is held but under 80% busy, so neither rule
steps and the thermal governor alone sets the CPU's clock.

### ARMSX2 reads its own target in the tile (1.3)

The PS2 template had `DisableFramebufferFetch = true` and
`OverrideTextureBarriers = 0`, set in June for the old PCSX2 fork. On ARMSX2
they force a copy of the target for every draw that reads it, which breaks the
render pass; at its defaults it reads the destination in the tile. God of War
from a savestate, the GPU held at 600 MHz and the CPU at 1608 MHz: 26.6 fps
against 25.2, with 15-27% less GPU work a frame. At the usual clocks on a hot
device the frame rate barely moves. The launcher puts an ini made from the old
template on the defaults once (TODO.md, 2026-10-23).

### N64 in RetroArch: the threaded renderer (1.3)

`mupen64plus_next` with `mupen64plus-ThreadedRenderer = "True"`: AeroGauge
(frames 600-1800) at 57 fps against 54 (KNOWN-ISSUES, smaller things).

### ES at rest: no brightnessctl twenty times a second (1.8)

ES's brightness popup asks for the level every 40 ms while ES is on screen,
and with brightnessctl installed every ask was a shell, brightnessctl and awk
through popen(). `es-0008` reads `/sys/class/backlight/backlight/` instead:
the code ES already had for a device without brightnessctl, which rounds the
percent as `brightnessctl -m` does. ES idle in the system list, ondemand,
30 s each, A B A B on 2026-11-08 (shares of one core):

| | ES | what ES started | whole system | CPU clock, mean |
|---|---|---|---|---|
| before | 22.5% | 19.8% | 56.5% | 774 MHz |
| es-0008 | 23.0% | 0.1% | 36.3% | 719 MHz |

Games are not affected, ES's loop stands still while one runs; the menu costs
a third less CPU. The whole system is `rq_cpu_time` of /proc/schedstat.
/proc/stat is no use here: it counts user and system time at the tick, which
misses most of a load that wakes 60 times a second for a few milliseconds,
and it put the whole system below ES alone. The black screensaver, which takes
the level before it darkens the screen and puts it back on waking, gives it
back as it was (128 of 255: 0, then 128; 2026-11-08).

## Two emulators were built with no optimisation at all

Worth more than everything else on this page put together, and it was found by
accident while wondering why one Dreamcast game was slow.

**flycast** asked cmake for `CMAKE_BUILD_TYPE=Release` and then set
`CMAKE_C_FLAGS_RELEASE` and `CMAKE_CXX_FLAGS_RELEASE` to `-DNDEBUG`. Those
variables *replace* what the build type carries rather than adding to it, and
cmake's Release is `-O3 -DNDEBUG` — so the `-O3` was thrown away and gcc fell
back to its default, `-O0`. The build log has `CMAKE_VERBOSE_MAKEFILE` on and
settles it: of 389 compile lines under `flycast-build`, exactly one carries an
optimisation flag. The SH4 memory handlers and the MMU translation, which are
the hot path for anything demanding, were all built unoptimised.

**fake-08** was the second one an audit of the same log found: 57 compiles, no
`-O` among them. That one is upstream's doing — the recipe builds the
`SDL2Desktop` target, whose makefile says `-g -Wall` and nothing more, because
it is the target meant for debugging on a PC. Every handheld target that
project ships — miyoomini, funkey-s, gcw0, bittboy — uses `-Ofast`.

Both fixed in `mamaich/rk3566_core_builds` (`ae544e5`, `6aaaa37`), which also
applies the `-march=armv8-a+crc -mtune=cortex-a53` correction from `7290d75`.

**Both are in v09292026**, and it was verified rather than assumed: with the
build running, `flags.make` under the PPSSPP build directory read

    -Ofast -fno-tree-slp-vectorize -D_NDEBUG -march=armv8-a+crc
    -mtune=cortex-a53 -ftree-vectorize -funsafe-math-optimizations
    -fno-stack-protector -U_FORTIFY_SOURCE -O3 -DNDEBUG

— the `-Ofast`, the correct `-mtune`, and the `-O3` that the build type carries
once nothing replaces it. The cache did not undo it either: with the key now
including the recipe hash, PPSSPP rebuilt from source instead of restoring the
artifact built under the old flags.

How to check this for any component, since nothing reports it:

    grep -c 'cc1plus\|cc1' build.log          # compile lines
    grep 'cc1plus\|cc1' build.log | grep -c '\-O[0-3sfast]'

A component whose second number is near zero is being built for debugging.

### Two more, found on 2026-10-27: libSDL2 and the ONScripter core

A static audit of the 1.3 image's machine code (the share of loads and stores
against the stack pointer, 4-13% in optimised code) found two more, which the
check above misses because their makefiles do not print compile lines:

* **libSDL2**, both the arm64 and the armhf copy.
  `rk3562_core_builds/scripts/sdl2.sh` gave cmake no build type, SDL's CMake
  picks none of its own, so there was no -O at all and SDL's debug asserts
  were in (`-- Install configuration: ""` in the build log; 35.8% stack
  operations against 10.9% in Debian's 2.32.4). Release since 1.3.1. It
  changes little: the emulators that run below full speed spend well under 1%
  of a core in SDL, which pumps events and swaps, and ES at rest took 14.9% of
  a core against 14.8% (2016 MHz fixed, two rounds each). The armhf copy rides
  in RetroArch32's cached tarball, whose key now hashes SDL2's recipe and
  patches as well.
* **The ONScripter core** (visual novels; rg503's download), -O0 since
  upstream replaced its Makefile with a CMakeLists that names no build type.
  `onscripter.sh` asks for Release and `build_retroarch.sh` builds it here
  since 1.3.1. On the device, a test script: 120 image changes (640x480 PNG
  and JPEG) in 2.6 s against 12.0, and 60 crossfades of 0.5 s in 32.4 s
  against 38.6 (30 s nominal: the -O0 core could not draw its fades in time).

## Not worth doing

* **LSE atomics** (`CONFIG_ARM64_LSE_ATOMICS`). ARMv8.1 feature, this is an
  ARMv8.0 part. The kernel compiles both paths and picks at run time via
  alternatives, so enabling it costs a few kilobytes and does nothing here.
* **Disabling `hardened_usercopy` and friends kernel-wide.** Plausible on
  paper, and the same "only runs its own software" argument applies, but these
  guards sit on syscall paths rather than in emulator inner loops, and nothing
  here has been measured. Do the measurement before the change.
* **Compiler flags alone.** clang instead of gcc, `-mcpu=cortex-a53`, LTO
  without a profile, `-mno-outline-atomics`, `-fomit-frame-pointer`: measured
  on the PS2 emulators and Dolphin (TODO.md, "Heavy emulators" and "PS2:
  ARMSX2 with a profile and ThinLTO"), none gained more than about 2%, where
  runs of one build spread by 1-2%. On the in-order A53 these emulators wait
  on memory and on JIT code, which the compiler does not reach. A profile is
  another matter and is shipped (above). Everything is still built with the
  Debian toolchain in the chroot; swapping the toolchain for the whole image
  on the assumption that newer is faster is not an experiment.
* **A kernel built with a newer compiler.** The kernel is built with Linaro
  GCC 6.3. Read from saved profiles on 2026-10-27, not measured on the
  console: a newer gcc or clang with LTO would make the kernel's lzo 3-22%
  faster on a model, but the kernel is 9-13% of a game's cycles and the
  threads that limit the speed spend 1.5-5% there, so the gain in frames is
  about nothing. Moving off Linaro also needs
  `KCFLAGS=-mfix-cortex-a53-835769` (the CPU is r0p4, and only Linaro adds
  that by default), and `gcc-wrapper.py` and `CONFIG_WERROR` stand in the way.
* **A newer kernel-side Mali driver.** Asked on 2026-11-08, when a Batocera
  image for the RK3562 seemed faster: its kernel is 6.1.118, but its kbase is
  the same g25p0 (UK 11.47) as ours and its libmali the same g29p1 release.
  Rockchip has g29p1's kbase only in develop-6.1 and develop-6.12, and for a
  job-manager GPU like the G52 its difference from g25p0 is context teardown
  and MMU fixes, CSF-only changes and devfreq for 6.1's OPP API: nothing that
  makes a frame faster. Not ported.
* **libmali's environment keys.** `MALI_SCHED_RT_THREAD_PRIORITY=95`, which
  that Batocera image sets, changed nothing (Super Mario 3D Land 59.7 against
  59.7; the driver applies it only when the application asks for a high
  queue priority, and RetroArch and ARMSX2 do not), and forcing its thread
  to real-time cost 1-5%. `MALI_PREGLES2018_EARLY_KILL_ENABLE=1` gave Saturn
  1% and drew part of the scene black. Neither is set.
* **Booting without the initrd.** Tried on 2026-10-08: with `initrd=` taken
  out of `extlinux.conf` the console stayed on U-Boot's logo. The initrd holds
  no modules the boot needs (btrfs and the MMC drivers are built in), so it
  could be made to work, for about 1.8 s of a boot; the owner: not worth it.
* **The START menu's shell commands.** ES's main menu runs 14 of them as it
  opens (`systemctl status bluetooth` alone 37 ms, `current_volume` 20 ms)
  and stands still for 167 ms, 10 frames, every time (2026-11-08). The
  owner: not noticeable, not worth a patch.

## If you want to measure

Start on the device, not in the build. The whole budget question is settled by
a few files:

    /sys/class/thermal/thermal_zone0/temp
    /sys/class/devfreq/ff320000.gpu/cur_freq
    /sys/devices/system/cpu/cpu0/cpufreq/scaling_cur_freq
    /proc/swaps
    /sys/block/zram0/mm_stat

A run that starts fast and settles slower is thermal. One that stutters with
`pswpin` climbing is memory. They want opposite fixes, and the sysfs files say
which one you have in about a minute.
