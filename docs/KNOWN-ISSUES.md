# Known issues

All of these are visible in the build log. `make rg52mini` ends with an audit
that names them, so start there rather than reading 70 000 lines. Build
20261112155920 (release 1.9):

    ==================== COMPONENT AUDIT ====================
      ---
      with binaries: 37   empty: 0   no executable: 0

      Build steps that gave up (from build.log):
        none

      Packages that failed to install:
        none

      Cached failures (an empty tarball under a key that still matches,
      so every later build restores the failure instead of retrying):
        none
    ========================================================

Up to 1.8 the audit named `libfuse2` and `libpcap0.8` here: they do not exist
in trixie under those names, and apt now takes libfuse2t64 and libpcap0.8t64
for them. The audit runs before `cleanup_filesystem.sh`; after it the log has
"Could not install needed library" for liblc3-0 and libreadline7, which are
deliberate (Smaller things).

## Components that did not build

Three failed the same way: a patch in `rk3562_core_builds/patches/` no longer
applied to its upstream, `builds-alt.sh` stopped, and the copy that followed
found nothing. All three build now.

| | patch that stopped applying | fixed |
|---|---|---|
| Hypseus Singe | `hypseussinge-patch-0001-buildfix.patch` | upstream rewrote it (2026-07-10); here since the merge of 2026-10-05 |
| GameTank | `gametank-patch-001-disable-joystick.patch` | upstream rewrote it (2026-07-11); same merge |
| ECWolf | `ecwolf-patch-002-add-exit-menu.patch` | here, 2026-10-15 — below |

**ECWolf: upstream took the patch in.** ECWolf's own 1bff92d (2026-02-23, "add:
ESC key as button to return to main menu") adds the same one-line
`controlScheme[]` entry the patch added, so the patch could not apply a second
time. It is deleted. Two things follow from it:

- Upstream calls the button "Main Menu" where the patch said "Escape Game", and
  ECWolf names its config keys after the button (`Joystick_%s`, spaces to
  underscores, `c_cvars.cpp`). `ecwolf.cfg.rg52mini` now binds
  `Joystick_Main_Menu = 4`, which is Select. Under the old key name the button
  would be left unbound — read from the code, not tried.
- `scripts/ecwolfsa.sh` applies the patches only when `find *.patch` finds one,
  and `ecwolf-patch-001-add-video-patch` (window modes 480×320, 854×480,
  960×544) had been applied only because 002 matched. It is renamed
  `ecwolf-patch-001-add-video.patch`.

Two more things kept ECWolf missing once the patch broke, and are fixed in
`build_ecwolfsa.sh`. The cache key came from the bitbucket mirror, which stopped
at 51994be while the build clones GitHub, so the key never matched and every
build would have rebuilt. And a failed build still wrote an empty tarball. The
key is now `git ls-remote` of the GitHub repository; the cache is taken only
when it holds `opt/ecwolf/ecwolf` and written only after a build that made it.

Checked on 2026-10-15:

- `builds-alt.sh ecwolfsa` in a trixie arm64 chroot under qemu took 22 minutes.
  It used the system SDL2 and SDL2_mixer and linked in its vendored SDL2_net,
  since trixie's runtime package has no `.so` to link.
- `build_ecwolfsa.sh`, run with the chroot stubbed out, threw away the 127-byte
  cached failure, wrote no cache after a failed build, wrote one after a good
  build, and took it on the next run.
- On the device, started through `ecwolf.sh standalone` with the Wolf3D 1.4
  shareware data from maniacsvault.net:
  - SDL 2.32.10, the game controller `rk3562-joystick`, audio at 44100 Hz;
  - landscape and upright on the panel, checked with the camera;
  - Select in a game opens the main menu, and the config ECWolf writes back on
    exit keeps `Joystick_Main_Menu = 4`;
  - both Quit and Select+Start end the game.

Yabasanshiro was a fourth, for a different reason, and is fixed too — see
below.

**Yabasanshiro was different, and is now fixed.** `scripts/yabasanshirosa.sh`
cloned `https://github.com/devmiyax/yabause` at tag `pi4-1-9-0`, and that
repository no longer exists — git asks for a username and the build reports it
as a network problem. No surviving mirror carries the tag:

    devmiyax/yabause                            gone
    sydarn/yabasanshiro                         no tags at all
    Mechafatnick/YabaSanshiroPi                 no tags at all
    pirrypirrypirry/yabasanshiro-pirry-release  four tags, not this one
    gfhhhg/lr-yabasanshiro                      no such tag
    libretro/yabause                            a different project

It is now built from `Mechafatnick/YabaSanshiroPi`, pinned to commit
`91990f8` (2021-09-04, roughly the 1.9.0 era) rather than to master, so it stays
reproducible. Of the eleven patches it inherits five apply (03-06,
and 07 after the first build pass) and six are skipped for reasons rather
than convenience, listed in the recipe; 12 and 13 are ours. `YAB_WANT_VULKAN=OFF`,
because that fork has no `yabause/src/vulkan` at all — not because the device
lacks Vulkan, which it has. The `n2.cmake` toolchain file stays: it is the
aarch64 one, and `pi4.cmake` would build for armv7.

It compiles, first try, with no errors on the step: a 3.9 MB stripped aarch64
binary. It did not run, tried first on 2026-10-24 with Resident Evil: a
SIGSEGV about 10 s in, with and without the BIOS. The SH-2 dynarec's arm64
templates kept a register number in w4 across calls to the memory handlers,
which may change it, and GCC 12's handlers do (patch 13, the same as
devMiyax's 57af8f86 upstream, which this fork predates, plus three templates
upstream missed). The sound thread also polled a core flat out, its timed wait
given `ctime()`'s string as a deadline (patch 12). With both the game runs at
59.9 fps and the process takes 105% of a core instead of 190%.

The libretro core (RetroArch, `yabasanshiro`) is a different build and ran
the game without either: 57.8 fps, about 150% of a core.

Building it again needs the image build's GCC 12 (`build_deps.sh`): libchdr,
which CMake clones unpinned from devmiyax/libchdr (unchanged since 2020),
builds its FLAC with `-std=c99 -D_POSIX_C_SOURCE=199309L`, and GCC 14 makes
the implicit `strdup`/`fseeko` there errors.

## Kodi builds, and costs two days doing it

It did not build in the 2026-09-15 image:

    DRMAtomic.cpp  Hunk #1 FAILED
    There was an issue applying kodi-patch-001-rk3562-rga-rotation.patch
    tar: Arkbuild/opt/kodi: Cannot stat: No such file or directory

Kodi itself is pinned at 21.3-Omega, so that was never the problem.
`kodi-install` is cloned at master, and it had grown two patches landing on the
same files as ours: `0017-kodi-patch-mali-egl-display` is literally our own EGL
fix, which upstream adopted, and `0016-miniloong-internal-only-rotate270`
rotates another device the other way through the same DRM paths our 90-degree
RGA rotation uses.

`build_kodi.sh` removes both before staging ours, and with that every patch
applies without a conflict. **The 2026-09-16 image carries Kodi 21.3-Omega,
266 MB in `/opt/kodi`, with 67 addons, and it runs on the device.**

Be ready for what it costs: about 32 of that build's 43 hours. Very little of
that is compiling Kodi — most of it is one full cmake configure per addon,
seventy-one of them, single-threaded under qemu, at ten to twenty-five minutes
each. The result caches as `kodi_rg52mini.tar.gz`, 105 MB, so a later build
unpacks it in a minute. That makes the cache worth guarding, which is what the
guard described below is for.

Kodi has a second, worse habit. Its dependency resolution removed the SDL2
`-dev` packages and `libasound2-dev` along with them, which silently broke
bluez-alsa later in the same run:

    REMOVING:
      libasound2-dev  libsdl2-gfx-dev    libsdl2-mixer-dev
      libsdl2-dev     libsdl2-image-dev  libsdl2-ttf-dev

    configure: error: Package requirements (alsa >= 1.0.27) were not met

`build_bluealsa.sh` now names `libasound2-dev` itself instead of inheriting it,
and `finishing_touches-rk3562.sh` only enables `bluealsa.service` when the
binary exists — enabling a unit whose binary is missing is how a build-time
failure became "Failed to start bluealsa.service" on every boot with no clue
why.

## PortMaster compatibility libraries — fixed upstream

Seven of the twenty-one URLs in `fetch_compat_libs.sh` used to be dead, all of
them pinning a bullseye version on `security.debian.org`, which drops
superseded packages as a release ages: libavcodec58, libavformat58, libavutil56,
libswresample3, libswscale5, libvpx6, libaom0.

**This page used to state that those versions were gone from every archive and
that no URL existed to switch to. That was wrong.** They are on
`snapshot.debian.org` — the ffmpeg ones and libvpx6 and libaom0 under
`archive/debian-security/<timestamp>/`, libjpeg8 under
`archive/debian-ports/`. The mistake was looking in `archive.debian.org` and in
snapshots of the main archive, and concluding from their absence there that
they were unobtainable.

Found and fixed by christianhaitian upstream (`1dac9ef`, reported by
@Sundownersport), taken into this fork with one conflict — our copy still had
the old libvpx6 URL, since the intermediate upstream commit that moved it was
never pulled. All twenty-one now answer 200 and serve a real `.deb`; checked,
not assumed.

One was still missing on the 32-bit side: libjpeg8 for armhf. The script made
the armhf URL from the arm64 one, and the 2014 debian-ports pool has arm64
only, so every build logged "could not fetch libjpeg.so.8 (armhf)" and the
images up to 1.13 have no `/usr/lib/arm-linux-gnueabihf/libjpeg.so.8` (seen on
1.13). Since 2026-12-17 (for 1.14) `install_lib` takes the armhf URL as a
fourth argument, and libjpeg8's comes from the main archive's snapshot of the
same day (spruceUI/dArkMoss adbe6c8aaa); the URL serves libjpeg8 8d1-2 armhf
with `libjpeg.so.8` in it.

The build still treats a failed fetch as a warning rather than a fatal error,
which is our change and independent of this: a dead mirror should not take down
a run that is nine hours in. Upstream reached the same conclusion separately in
`ffcfced`.

One library still does not arrive: the 32-bit `libjpeg.so.8`. The script
makes each armhf URL from the arm64 one by replacing `_arm64` with `_armhf`,
and `debian-ports/.../pool-arm64/` holds arm64 packages only, so that URL
answers 404 (`[WARNING] could not fetch libjpeg.so.8 (armhf)` in the 1.3 build
and in every earlier full build log kept here). The image has the 64-bit one
only; a 32-bit port that needs `libjpeg.so.8` will not find it. No such port is
known so far.

Until 1.9 none of the armhf FFmpeg 4 libraries could load at all: what they
link was missing on the 32-bit side ("OpenCL, and FFmpeg 4 for 32-bit ports",
below).

## PortMaster ports failed with "Argument list too long" — fixed

Reported by users: every PortMaster port failed at launch with "Argument list
too long" (reported as "command line too long"). Reproduced on 2026-10-05,
first in WSL and then on the device, with PortMaster 2026.10.03 and a minimal
port built from PortMaster's standard header.

`get_controls()` in PortMaster's `control.txt` recognises a device by its
joystick node in `/dev/input/by-path/` (`odroidgo2-joypad`, `singleadc-joypad`
and a few others). Ours is `play_joystick`, which it does not know, so `DEVICE`
stays empty and the whole `gamecontrollerdb.txt` — 472 KB — ends up in
`sdl_controllerconfig`. Every port then does

    export SDL_GAMECONTROLLERCONFIG="$sdl_controllerconfig"

and a single environment string may not exceed `MAX_ARG_STRLEN`, 131072 bytes.
From that line on, every `execve()` in the port script fails with `E2BIG`. The
other dArkOS devices are not affected: their joypad drivers are on the list.

PortMaster already carries a guard for exactly this in `mod_EmuELEC.txt`: wrap
`get_controls` and drop `sdl_controllerconfig` when it is over 100000 bytes.
SDL still gets the mappings, including the entry `mapper.py` appends for our
joystick from `~/.config/emulationstation/es_input.cfg`, through
`SDL_GAMECONTROLLERCONFIG_FILE=/tmp/gamecontrollerdb.txt`.

**Fix:** `scripts/rk3562/portmaster-e2big.sh` appends the same guard to
`mod_dArkOS.txt`, which ports source after `control.txt`. PortMaster is
installed by the user and rewrites its own files on every update, so the guard
cannot simply be shipped: `portmaster-e2big.service` adds it at boot and
`portmaster-e2big.path` adds it again whenever `mod_dArkOS.txt` changes. Tested
on the device: the test port fails without the guard and runs with it; after
the file is overwritten, as a PortMaster update does, the path unit restores
the guard within a few seconds; after a reboot with the file restored, the
service adds it again (`/roms` is mounted by then).

PortMaster 2026.11 fills the variable from all of gamecontrollerdb.txt in
`get_controls` itself, and a port that does not source `mod_dArkOS.txt` (GTA
San Andreas) failed again; since 1.9 the guard is in `control.txt` too
("PortMaster: the latest version, and ports copied by hand", below).

The limit of the fix: SDL reads `SDL_GAMECONTROLLERCONFIG_FILE` from 2.0.22 on.
A port that bundles an older SDL gets no mapping for the built-in pad and sees
it as a plain joystick. The complete fix belongs in PortMaster: a
`get_controls()` branch for `platform-play_joystick-event-joystick` with
`DEVICE=1900a4dd726b333536322d6a6f797300` cuts the string to 356 bytes and works
with any SDL. On the device the node is indeed
`/dev/input/by-path/platform-play_joystick-event-joystick`.

A side effect seen during the test, not caused by the fix: on the first port
run `mod_dArkOS.txt` re-points `libEGL`, `libGLESv2`, `libgbm` and `libmali` at
`libMali.so`. They already point there in the image, so nothing changes.

## USB pads in Xbox 360 mode did nothing — fixed in 1.5

Reported by the owner, 2026-11-01: of two no-name USB pads, both "Xbox 360" on
a PC, one worked on the console and the other's buttons did nothing.

The silent one is a ShanWan pad. It comes up as a PS3 HID pad (2563:0973),
drops off within a second and comes back as 045e:028e "Controller(XBOX 360 For
Windows)", the mode it takes when the host does not answer it as a PS3 does.
In that mode its interface is the Xbox 360 vendor class (ff/5d/01), which only
`xpad` drives, and `rg52mini_defconfig` had no `xpad`: no driver bound, no
input device. A pad that stays a HID gamepad works through hid-generic, which
is why the other one did.

**Fix**, kernel 1c9d338: `JOYSTICK_XPAD` on, with force feedback and the LED
(the pad's player number), and from upstream xpad the vendor read (bRequest
0x01, wValue 0x100) that some third-party 360-style pads wait for before they
send input, as Windows' driver does it; a pad that does not answer gets a
warning only. Checked on the console: the pad is "Microsoft X-Box 360 pad",
and its d-pad, sticks, triggers and buttons come through as input events.

A pad plugged in at boot may enumerate before the built-in controls and take
`js0` (it did here: the built-in pad was `js1`); one plugged in later comes
after them.

## Select on ES's screen: the screen went out again, presses seemed lost — fixed in 1.5

Reported by the owner, 2026-11-01: on ES's system list Select puts the screen
out (LAUNCH SCREENSAVER, the black screensaver); pressed again, the screen was
lit only while Select was held; and now and then a press did nothing.

- **ES started the screensaver on Select's release, and any input ends it.** On
  a dark screen the press lit it and the release started the screensaver again.
  es-0007: the release of the press that woke the screen (or woke ES from sleep)
  goes nowhere else.
- **The black screensaver set the backlight in the background and read it back
  too late.** It turned it off with `brightnessctl s 0% &` and, when stopped,
  read the level back (0 by then) and put back an older one, if any; two
  `brightnessctl` in the background could also finish in either order, the
  "0%" last, and the screen stayed dark with the screensaver over. es-0007
  keeps the level found at the start and runs `brightnessctl -q` in the
  foreground, so the two are applied in order.
- **Select's contact opens in the middle of a press.** A key log of the
  owner's console showed 27 ms down, 57 ms up, 13 ms down for one press, and,
  with a 100 ms hold, a second contact 120-135 ms after a release now and then.
  Each was a second press: the screensaver started on one release and the next
  press ended it at once, too fast to see, so the press looked lost. Kernel
  (`rk3562-joystick.c`): Select's release counts once the line has had no edge
  for 100 ms, timed from the IRQ's last edge (the vendor's debounce-interval
  for these keys is 100 ms); its press comes at once, and the other buttons keep
  their 5 ms. Not on Start: a release held back would merge a quick second
  press, and RetroArch quits on Home with Start pressed twice.

Checked on the console by the owner: Select puts the screen out and lights it,
and stays as left, a few dozen presses in a row; other buttons not changed (the
owner did not see the need).

## USB pads: ES ignored them, RetroArch put them after the console — fixed in 1.5

Found with the owner's two ShanWan pads, 2026-11-01 (the kernel side, xpad, is
the section above).

**ES did not react to a pad it has a config for.** `es_input.cfg` holds 128
pads' configs, made with older SDL. SDL 2.26 and later put a CRC of the
device's name into bytes 2-3 of the GUID and give known pads names of their own:
SDL 2.32 calls the Xbox 360 pad "Xbox 360 Controller", GUID
`030081b85e0400008e02000010010000`, where the file has "Microsoft X-Box 360
pad", `030000005e0400008e02000010010000`. Neither matched, ES took the pad for
unconfigured and ignored it. es-0006 looks a config up by the GUID, then by the
GUID with the CRC zeroed (as SDL matches its own mappings), then by the name.

**RetroArch's player order followed the device numbers.** RetroArch numbers the
pads by their devnodes (`udev_joypad.c` sorts them with `strcmp`), and Linux
gives a new input device the lowest free number. A pad plugged in at boot could
come before the console's controls (`event4` and `event5`), one plugged in later
after them; RetroArch had profiles for neither of the owner's pads ("not
configured"), and it takes hotkeys from player 1's pad only, in the numbering
`retroarch.cfg` has for the console's controls (Home 10, Start 9): with a USB pad
as player 1, its "Home" was the right stick's click and the console's Home did
nothing.

**Fix**, as ArkOS does it on the RK3566 consoles (`retroarch.cfg.ext` makes an
external pad player 1, `controller_setup.sh` writes a RetroArch profile from
ES's mapping), but worked out at each start, since the order is not fixed here:
`ra-extpads.py`, run by the `retroarch`, `retroarch32` and `retroarch-next`
wrappers, prints a config for `--appendconfig` when a USB pad with an ES
mapping is in:
- `input_playerN_joypad_index`: the USB pads in RetroArch's order, then the
  console's controls, then any pad without a mapping;
- player 1's binds empty, so each pad plays by its profile;
- the hotkeys in player 1's pad's numbering: its guide button (BTN_MODE, its
  number worked out as `udev_add_pad()` does) as Home when it has one, else ES's
  hotkey button; Start exits, X opens the menu, R1 saves, L1 loads, B resets,
  R2 fast-forwards, up and down set the brightness, as on the console.
A pad without a profile gets one from ES's mapping (picked as ES picks it: the
GUID with the CRC computed, then without it, then the name), marked so that it
is rewritten when ES's mapping changes; a profile it did not write is left
alone. With no USB pad RetroArch starts as before. `config_save_on_exit` is off,
so none of it is written back to `retroarch.cfg`.

Checked on the console: with the Xbox 360 pad, the other ShanWan (0079:181c, a
HID pad) and the console's controls, RetroArch appended the config and found
both profiles; the owner played Zombies Ate My Neighbors (Mega Drive) with the
two USB pads as players 1 and 2.

**A pad with no config in es_input.cfg does nothing in ES** (2026-11-16, for
1.10). Reported by the owner: a ShanWan pad's buttons did nothing in ES's menu,
another USB pad worked. It comes up as "PS3/USB Corded Gamepad" (2563:0973),
drops off within 0.1 s and comes back as "ShanWan PS3/PC Wired GamePad"
(2563:0523), a HID joystick on hid-generic: four 8-bit axes, a hat and twelve
buttons in a 7-byte report. Its Home button switches its own modes (in one the
sticks act as the d-pad) and is not reported. Read from hidraw on the console
while its buttons were pressed: the sticks, the hat and every button change
their bits; SDL 2.32 opens it through evdev and has a mapping of its own for it
("ShanWan USB Gamepad"). Nothing in the kernel or in a table of names stood in
the way: es_input.cfg had no config for it, by GUID or by name, so ES left it
alone, and with no ES mapping `ra-extpads.py` writes no RetroArch profile for
it either. CONFIGURE INPUT in ES makes it work; the image has its config now
(SDL's mapping, ES's "a" on the east button as for the console's controls,
Select as the hotkey), and `ota/hooks/1.10-es-input-shanwan.sh` adds it to a
device's own es_input.cfg unless that has one for the pad already.

Checked on the console: the owner's own CONFIGURE INPUT of the pad gave the
same buttons and axes as the image's config, without a hotkey; `ra-extpads.py`
with the image's config makes the pad player 1, writes its profile (buttons,
the hat as the d-pad, both sticks) and the hotkeys in its numbering (Select,
Start to exit, X for the menu). Without a hotkey in the ES config RetroArch gets
no hotkey for the pad. The hook, on copies of the console's file: added once,
nothing on a second run, nothing where the owner's config of the pad is.

## ES: start on the system last played — since 1.5

Asked for by the owner, 2026-11-01: after a reboot ES should open on the system
of the game played last (Nintendo 3DS after Mario 3D Land). UI Settings > START
ON SYSTEM could only name one fixed system (or a collection, such as Last
Played). es-0005 adds the choice **LAST PLAYED SYSTEM**:

- when a game starts, ES writes the system whose list it was started from (a
  collection or a group, as browsed) and the game's path to `es_settings.cfg`
  (`LastSystem`, `LastGame`) at once, since the console is often switched off
  without quitting ES; only while this choice is set;
- at start ES goes to that system, with the cursor on that game in its list (a
  group's member stands for its group; the game is found by its path, which a
  collection's entry shares). With nothing saved yet, or the system gone or
  hidden, it starts as with NONE;
- it is the default (the owner, the same day): ES writes to `es_settings.cfg`
  only what differs from the default, so a user who had NONE, which was never
  written, gets it on a new image and after an update; a system chosen by
  name stays, and NONE chosen from now on is written as `""`.

Checked on the console: with Game Boy and Dangan saved, ES opened on Game Boy
with Dangan under the cursor; starting Hermano saved it at once; after ES
restarted, Game Boy with Hermano under the cursor. The default: with no
`StartupSystem` in `es_settings.cfg` (a user who had NONE) and Game Boy saved,
the new ES opened on Game Boy; the one before it, on the first system.

## L2 pressed by itself in ARMSX2 — fixed in 1.6

Reported by users through the owner, 2026-11-02: in Guitar Hero (PS2) L2
was now and then pressed by itself.

The triggers are analog (an ADC each). `rk3562-joystick` maps them to
ABS_Z/ABS_RZ, 0..32767, with a dead zone at rest: 800, against noise of
~536 on L2 and ~77 on R2 measured at rest. ARMSX2 binds L2 to the half axis
(`SDL-0/+LeftTrigger`) and takes any value above 0 as L2 pressed. Logged on the
console, triggers untouched: 30 s at rest, nothing; 3 min with Guitar Hero
starting, one L2 value of 878 for 21 ms (at 7 s, while the game loaded); R2
nothing. Kernel 4e1991c doubles the dead zone to 1600 (~5% of the travel). With
it: both triggers still reach 32767 and their digital keys (BTN_TL2/BTN_TR2,
at 64%, released at 43%) latch once a press; 119 s with Guitar Hero starting,
triggers untouched, no event at all. The sticks' dead zone is separate
(`STICK_DZ_MARGIN_UV`) and unchanged.

**The trigger's digital key in ARMSX2's binding dialog.** The driver reports
each trigger as an axis and, past 64%, a key as well (as hid-playstation does),
which ES and ports use for L2/R2. The SDL mapping ARMSX2's launcher sets binds
the axes as the triggers and leaves the keys (joystick buttons 6 and 7) to no
gamepad button, so ARMSX2 sees them as raw `JoyButton6`/`JoyButton7`, and a
binding made by pressing L2 in its dialog came out as `SDL-0/+LeftTrigger &
SDL-0/JoyButton6`: L2 then only past 64%. The image's `PCSX2.ini` binds
`SDL-0/+LeftTrigger` alone; the owner's was put back to that. Mapping the keys
to the triggers too (`lefttrigger:b6`) hides them from ARMSX2 (the SDL3 shim
reports the binding), but SDL2 then drops the trigger to 0 when the key
releases at 43% and the axis raises it again on its next event: a release and
a press in a few ms, worse for a rhythm game. Not done; a patch in ARMSX2 to
ignore those two buttons is the clean way (not now, the owner, 2026-11-02).

## Guitar Hero (PS2): its movie stopped, its speed swung — in 1.6

**Guitar Hero's intro movie stopped on a frame** (SLUS-21224, 2026-11-02):
with the image's `EECycleRate = -3`, `EECycleSkip = 1` it stops at once; with
PCSX2's defaults (0/0) it plays until ARMSX2's AutoTune turns the EE governor
on for the game (48 s in, saved in its game settings), then stops too; with
0/0 and `AutoTune = false` in the game's settings it plays through to the
title screen (the movie at ~48 fps, EE 99%). Per-game settings only on the
owner's card; nothing in the image (the owner, 2026-11-02). ARMSX2's
GameIndex.yaml could set `eeCycleRate` for the game, which AutoTune leaves
alone, if wanted.

**Guitar Hero's speed swung, and the song's tempo with it** (the same day).
Measured from the owner's savestate in a song, the emulated vsyncs a second
counted by a uprobe on the function ARMSX2 runs once a vsync (0x4cace0 in
1.5's stripped binary: the one that ends in the PerfLog code), 60 s per run,
two rounds each, the console at 61-70 C (no throttling; 2208 MHz, ES's
`overclock` for PS2). Full speed is 60:
- EE cycle rate/skip 0/0, -1/1, -2/1: ~36; -3/1 (the image's): 38-40;
  -4/3 (the owner's): 50-52; -5/3: 54; -6/3 (the menu's lowest): 57, with
  heavy parts at 49-51;
- the GS back thread +1; MTVU off -6 (the EE thread at 90%+); Arm's Vulkan
  driver -2; HWDownloadMode (readbacks) no change;
- in heavy parts no thread is saturated (EE ~70%, MTVU ~45%): the EE thread
  waits on a futex ~23% of the time, likely on VU1;
- NominalScalar 0.85 (51 fps): flat 51 every second but one (47); 0.80: flat
  48. TimeStretch keeps the pitch, the tempo no longer swings.
On the owner's card only: `gamesettings/SLUS-21224_B815F724.ini` with
AutoTune off, -6/3, the GS back thread, NominalScalar 0.85. The owner: steady,
the tempo a bit low; set aside for now. The owner's own load on the console
reached 85-86 C on the charger, where throttling adds to the swings.

**In 1.6: the EE down to 21%, and movies at its full rate** (2026-11-02,
the owner wanted the full tempo). A profile of the heavy part (perf, a
build with symbols) put the EE thread's time in the game's JIT code, in
`spu2Mix` (~18% of the thread: the SPU2's 48 voices every sample, each
voice's ADPCM block header read from the 2 MB sound RAM every sample, cache
misses), in libc's memcpy (~17%), in the event tests (~8%) and in VIF1
transfers (~9%). Two ARMSX2 patches, on top of pcsx2-0005:
- **pcsx2-0006**, the EE Cycle Rate down to -8 (24% and 21% Speed in the
  menu, the same charge formula). From the same savestate, two rounds:
  -6: 57 on average, the heavy part 48-51; -7: 57.3; -8: 58.9, the first
  40 s a flat 60, the heavy part 52-55. The owner played at -8: comfortable.
- **pcsx2-0007**, Full EE Speed in Movies (`FullEERateForMovies`, on by
  default, in Settings > Emulation and per game): at any rate below 0 the
  intro movie stopped on its first frame (-3/0, -3/1, -6/3, -8/0, -8/1, -8/3
  all tried from boot); it plays at 0. While Counters' FMV detection sees a
  movie (the IPU decoding video), the effective rate is 0, the set rate again
  a second after it ends, through EECycleRate::ApplyEffective (the governor's
  path; its own moves are refused meanwhile). Guitar Hero at -8: full rate at
  28 s, back to -8 at 64 s, the title screen; the owner: the intro plays.
Checked on a fresh card's settings (-3/1, AutoTune on), each game from boot
for 120 s on 1.5's ARMSX2 and on the one with both patches: God of War's
demo, Jak and Daxter and The Sopranos saw no movie and ran as before;
Burnout 3's demo has a video behind its title screen, so the EE ran at its
full rate there, 37-42 vps against 44-46 (by design; the switch turns it off
per game). Settings for Guitar Hero, per game: EE Cycle Rate 21%, EE Cycle
Skipping Maximum Underclock, MTVU on, Automatic Performance Tuning off, Full
EE Speed in Movies on, GS Multi-threading Enabled. `spu2Mix` was tried next
and not kept (TODO.md, "For 1.6").


**In 1.6: ARMSX2 master, and EE Cycle Skip 4** (2026-11-03). With master
f6df1e69 and its profile, from the owner's savestate on fresh-card settings
(-3/1), 55.3 vps against 51.9 for 1.5's ARMSX2 (docs/TODO.md). EE Cycle Skip 4
("Extreme Underclock", pcsx2-0008, set by hand per game) at the same rate:
60.8 vps, under 57 in 1 s of 60, the song at its tempo, but 41 frames shown a
second against 53 at Skip 1; Skip 3: 59.0. AutoTune is off by default in 1.6
(as in ARMSX2), so it no longer changes the game's settings.

## USB devices on the port in sleep: it woke again and again — advice in 1.5, not fixed

Reported by the owner, 2026-11-01, on revision B with 1.4: a USB headset
(Plantronics Blackwire 3220) in the USB-C port, the device put to sleep, then
the power key: a black screen, ES's menu sounds heard as the keys were pressed.

**What happens.** The console feeds the headset (it is the Type-C source, OTG
5 V). In deep sleep that 5 V goes away, the HUSB311 sees VBUS drop and wakes
the system a few seconds in ("Resume caused by IRQ 96, husb311"). The sleep
hook takes husb311 among the causes for the charger's cable (f5160ac; "Sleep
emptied the battery", below)
and puts the device back to sleep, and so on: 49 wakes on the serial console,
each with `xhci-hcd ... xHC error in resume`. A press of the power key lands in
one of the short awake windows and goes back to sleep with it; Wi-Fi is never
up long enough for ssh. Pulling the headset out ends it. Any device the console
powers from the port should do the same; only the headset was tried.

The headset itself works as a sound card: the upstream udev rule links the USB
card's control device to `controlC7`, `checknswitchforusbdac.sh` points
`~/.asoundrc` at it, and games play in it with the volume keys working. ES's
own sounds stay on the speaker until ES restarts (it opens the sound device
once).

**Tried and dropped**, all on the owner's console, which was then put back to
1.4's kernel (#35) and hook:

* The hook counting presses of the key (`rk805_pwrkey_fall` in
  `/proc/interrupts`), so that a press wakes the device whatever else woke it.
  The self-wakes went on, and a press between two of them was still lost.
* The port sink-only while asleep: `sink` into
  `/sys/class/typec/port0/port_type` in pre, `dual` after a wake that stays
  awake (none on revision A, which has no HUSB311 bound). The headset drops off
  at once, the device sleeps with one resume, by the key, and the headset is
  back about 4 s after `dual`. But then a charger or a PC plugged in while
  asleep did not charge:
  - after an alert husb311's resume soft-resets the chip and calls
    `tcpm_tcpc_reset()`; tcpm goes through PORT_RESET with Rd kept on CC, and
    a sink-only port does not toggle, so a source already on the port is never
    seen again: CC does not change, no alert comes;
  - the USB PHY's OTG state machine (`phy-rockchip-inno-usb2.c`) stays in
    A_HOST after the host role ends (role NONE leaves EXTCON_USB_HOST set) and
    runs only on a VBUS rise. VBUS from a charger rises before tcpm gives the
    device role, so the machine still sees the host and stops: no SDP or DCP,
    and the PMIC does not charge. Awake this is hidden by the PD hard resets a
    charger without PD gets, which drop and raise VBUS after the role is set.
  Kernel #43 fixed both (the state machine run when the role becomes device; a
  sink-only port in SNK_UNATTACHED attaching the source CC already shows),
  with the hook waiting up to 3 s for the charger's type before it goes back to
  sleep. Seen on the device with it: the headset swapped for a PC cable while
  asleep charged within a second of the plug; a PC cable in before sleep kept
  charging; out while asleep, then a charger in, charged; the screen dark all
  along. The owner chose not to go on with it, 2026-11-01. Not tried: a PD
  charger after a USB device with the device awake, where no hard reset comes.

**The 1.5 notes advise** unplugging USB devices before sleep, and plugging a
charger or a PC into a console that is awake.

## The screen at 5% brightness after a start — fixed in 1.10

A user's report of 2026-11-12: "after the console starts the screen is at 5%;
I have to raise it every time". Not a setting lost at random: systemd-backlight
saves the backlight level at shutdown and puts it back at boot, and what it
saves is the level the screen has at that moment. Two things here turn the
backlight off by writing 0 to `brightness`: the sleep hook
(`scripts/sleep.rk3562`) and ES's "black" screensaver. So a power-off from
either saves 0:

- the sleep hook's own power-off after two hours asleep on battery — the
  everyday case: the power key, the console left alone, and it is off by the
  next time;
- a power-off or a reboot while the black screensaver is on.

At the next boot systemd-backlight says "Saved brightness 0 is too low;
increasing to 12", and 12 of 255 is the 5%. A power-off from ES's menu with
the screen lit keeps the level. On the owner's console (1.9, 2026-11-12): a
reboot at 150 came back at 150; a reboot with 0 written over 150 came back at
12. Every release with the black screensaver or the sleep power-off has it,
1.9 included.

The fix: `darkos-backlight-keep.service` is ordered before
systemd-backlight's unit, so at shutdown it stops after that one has saved,
and its stop script (`/usr/local/sbin/darkos-backlight-keep`) replaces a saved
0 with the last level other than 0, which `99-darkos-brightness.rules` keeps
in `/run/darkos-brightness`. On the console with the unit installed by hand:
150, then 0, reboot: 150 again; 100 with the screen lit, reboot: 100.

Two things met on the way. An `ExecStop=/bin/sh -c '...'` line did nothing:
systemd expands `$name` in a unit's command lines itself, to nothing when the
variable is not in its environment, so the shell got a script with the
variables gone; hence a script file. And systemd-backlight writes the saved
value over the old file without cutting it: "0" over "150" leaves two lines,
"0" and "0", so the script reads the first line only.

On 1.9 and older: the level set in ES holds until the console next powers off
with the screen dark; powering it off from the menu instead of leaving it
asleep avoids the reset.

## Headphones: the speaker played too — fixed in 1.5

Reported by the owner, 2026-11-01: with headphones in, the sound came out of the
headphones and the speaker at once.

The RK817's speaker amplifier is fed from its headphone output, and the codec
turns the amplifier on (`spk-ctl-gpios`) only on the `SPK` playback path; `HP`
leaves it off. The vendor's device tree is the same. Android's audio HAL sets
the path on the jack's event. On dArkOS nothing did: at boot `spktoggle.sh` sets
`SPK` and restores the mixer state saved at shutdown, and the path stayed there,
headphones or not. The sound card's driver (`rockchip_multicodecs`) does see the
jack: it reports it on the extcon `rk817-sound` (`HEADPHONE=1`), which sends a
`change` uevent each time.

**Fix:** `headphone-path.sh` sets `HP` with headphones in and `SPK` without, on
card 0, and logs each switch (`journalctl -t headphone-path`).
`99-darkos-headphone.rules` runs it on every change of `rk817-sound`, with no
daemon. `spktoggle.sh` runs it at boot after the restore, since the saved state
holds whichever path was set at shutdown. Options > Advanced > Fix Audio runs it
as well. Only on the RG52 Mini: the RG56PRO and the RG43H run their speaker from
the `HP` path.

**The speaker kept playing, quieter, when the headphones went in during a
game.** The codec sets the amplifier's GPIO only when a stream starts
(`rk817_digital_mute_dac()`), so a path switched while a game held its stream
open changed the registers (the `HP` path's DAC volume, `hp-volume` 54, about
-20 dB) and left the amplifier on. Kernel d188e7c: the codec keeps whether the
DAC plays, and a path switched then sets the GPIOs for the new path at once.
The gating at stream start and stop, with `spk-mute-delay-ms` against the
click, is as it was. On 2026-09-13 (ad4b47f) the amplifier's GPIO moved from
the sound card's driver, where DAPM turned it off on the jack, to the codec, to
get rid of that click; the jack's part went with it.

**Headphones win over HDMI.** With HDMI in, `audio-switch.sh` pointed
`~/.asoundrc` at the HDMI card, headphones or not. It now keeps the sound on
card 0 while headphones are in, and `headphone-path.sh` runs it on each plug
while HDMI is in, so pulling them out moves the sound back to HDMI. Without
HDMI it is not run on a plug: `~/.asoundrc` may be a Bluetooth headset's. An
app that has the sound device open keeps it: a game picks the change up when
it starts, ES when it restarts. So with HDMI in, headphones pulled out during a
game send that game's sound to the console's speaker (card 0 back on `SPK`),
and the next game plays on HDMI; headphones plugged in during a game on HDMI
leave its sound on the TV. Moving a playing stream between cards needs a sound
server (PipeWire, or a router over snd-aloop); the owner chose to keep the
speaker for that moment, 2026-11-01.

Checked on the console by the owner: headphones in, the speaker is silent;
pulled out, the speaker plays; in and out four times, each switched by the
rule; with kernel d188e7c in and out during a Dreamcast game, the speaker
silent with the headphones in. HDMI with headphones, checked by the owner
the same day: the sound in the headphones while they are in, on HDMI without.

## ES: no clock, the battery's percent off the screen, a game's logo in the corner — fixed in 1.5

Reported by the owner, 2026-11-01, with es-theme-nes-box, the default theme, at
1280x720:

- **UI Settings > Show Clock showed no clock.** nes-box has no clock element,
  so ES puts the clock at the bottom right, in the theme's help font (30 px),
  in a box 5% of the screen wide (64 px) and 0 high. A box 0 high is
  multi-line, "00:00" is 66 px in that font, and `Font::wrapText` put the
  time on a second line, below the screen's bottom edge. Every upstream branch
  of EmulationStation-fcamod has the same box. es-0004 makes the box fit the
  longest time ("00:00 PM") on one line, its right edge where it was: the
  clock is in the help bar's right end, where ES meant it, and Show Clock
  turns it on and off. A theme with its own clock element (switch, freeplay,
  minimal-arkos, replica) still places it.
- **The battery's percent ran off the right edge.** "Show battery" as text is
  ES's default. The indicator was left-aligned in a box 0.033 of the screen
  wide at 0.955: the network icon, the battery icon and "100%" are about 95 px,
  the box 42. es-0004 aligns it right in a wider box, the items ending where
  the two icons did, so the icons stay put when the percent is off. A theme
  that places the indicator itself (replica puts it at the left edge) keeps
  upstream's left alignment, unless it names one.
- **A game's logo (its marquee) was three quarters off the screen.** nes-box's
  `main.xml` puts `md_marquee` with its centre on the bottom right corner
  (`pos 1 1`, `origin 0.5 0.5`). `ota/hooks/1.5-nesbox-marquee.sh` moves it
  into the help bar, left of the clock (`pos 0.895 0.965`, `origin 1 0.5`,
  `maxSize 0.12 0.06`: a 400x87 logo comes out 154x33). The build runs it on
  both copies of the theme it makes, the update on the installed copy in
  `/roms/themes` (and `/roms2`). A `main.xml` whose marquee is not upstream's
  is left alone.

Checked on the console: the clock at the bottom right in the system and game
list views, "100%" whole at the top right, Academy's logo whole in the bar,
left of the clock. On HDMI the owner checked the battery's percent and the
game's logo, 2026-11-01: both right.

## PortMaster's window had black bars on the sides — fixed in 1.5

Reported by the owner, 2026-11-01: Options > Tools > PortMaster drew a 4:3
picture in the middle of the 16:9 panel, black bars left and right.

PortMaster's GUI, `pugwash`, sizes its window from the device it detects, by
its table `HW_INFO` (`pylibs/harbourmaster/hardware.py`). It has no entry for
the RG52 Mini (its GUI shows "Device: unknown": pugwash runs as root, so
`~/.config/.DEVICE` is not read), so it gets the default's 640x480. pugwash
asks SDL for the screen's size (1280x720 here) but uses it only for a device
it calls "default", not for one its table lacks. SDL then shows the 640x480
window scaled to the panel's height, 4:3.

**Fix:** `portmaster-e2big.sh` (see the E2BIG section above) also patches
`pugwash`: a device that `HW_INFO` lacks gets the screen's size, as "default"
does. PortMaster then lays its themes out for 16:9 at 1280x720 (on HDMI at the
TV's mode, by the same code: the owner checked it on HDMI, 2026-11-01, and it
shows right) and reports "16:9" among the device's capabilities; everything else
it knows of the device (capabilities, CPU, RAM) stays as it was.
`pylibs/harbourmaster/hardware.py` is not the place for the fix: pugwash
re-extracts `pylibs` from `pylibs.zip` after every update, at its own start,
before anything could patch it. `pugwash` itself is a plain file an update
replaces, so `portmaster-e2big.path` now watches it too. If PortMaster changes
that code, the patch leaves the file alone and logs it.

Checked on the console (PortMaster 2026.06.23-0015): the main menu and All
Ports' list with its previews fill the screen. A fix sent to us for this
(PM.zip: the window hard-coded to 1280x720 in `pugwash`, `DISPLAY_WIDTH` and
`DISPLAY_HEIGHT` in `PortMaster.sh`) fills the screen too, but PortMaster
still lays out its 640x480 4:3 theme in it, so the small print comes out
smaller; it would also be lost on PortMaster's next update. The complete fix
belongs in PortMaster: an `HW_INFO` entry for the RG52 Mini, or the screen's
size for any device the table lacks.

**Gone since PortMaster 2026.11** (removed from `portmaster-e2big.sh` in 1.11):
`pugwash` is now a short launcher, its GUI code moved into `pylibs`, and
PortMaster finds the device and the screen's size itself (`device_info.txt`,
1280x720 on the panel), so the patch found nothing to patch ("code for the
screen size not found, left as it is" in the journal; already so with
2026.11.12-1059, the PortMaster of 1.9's and 1.10's image). What that probe
got wrong instead: the next section.

## Bluetooth gamepads: paired, connected, no input (2026-11-18) — fixed in 1.11

Found by the owner: a Bluetooth gamepad (GamepadPlus, the one 4757a2a was made
with in September) paired and connected, and ES's CONFIGURE INPUT did not see
it. No input device came up; bluetoothd logged `hidp_add_connection()
Rejected connection from !bonded device`, `bluetoothctl info` said `Bonded: no`
and the device's entry under `/var/lib/bluetooth` had no link key. The kernel
side was there (HIDP, `/dev/uhid`).

The image had Debian's `/etc/bluetooth/input.conf` (its md5 as dpkg lists it),
without the `ClassicBondedOnly=false` that HARDWARE.md describes. From
2026-09-19 `finishing_touches-rk3562.sh` wrote it, but only into a file that
was there: when bluealsa comes from the package cache, `build_bluealsa.sh`
installs nothing, and bluez arrives later, from `bluetooth_needed_packages.txt`
in `cleanup_filesystem.sh`. The build logs of 1.8, the 1.9 test builds and
1.10 have no edit of the file; the 1.10 image does not have the line. The logs
of 1.1 to 1.7 are gone; most likely they lacked it as well.

**Fix:** `cleanup_filesystem.sh` sets it after the bluetooth packages are in,
and stops the build if the file is missing or the line did not get in. The
update to 1.11 brings the image's file where the device's is Debian's, and
`ota/hooks/1.11-bt-classic-bonded.sh` adds the line to a file the user edited
unless it sets `ClassicBondedOnly` itself; bluetoothd reads it after the
update's reboot. On the owner's console it was set by hand on 2026-11-18
(the old file in `/home/ark/comptest/input.conf.orig-20261118`) and bluetoothd
restarted. A gamepad like this one connects from its side: `bluetoothctl
connect` from the console failed with "Function not implemented (38)" in
`control_connect_cb()`. Once it connected again it came up as HARDWARE.md
says (`GamepadPlus` js1 and `GamepadPlus Consumer Control`, still `Bonded:
no`); the owner configured it in CONFIGURE INPUT and played with it in
PortMaster.

## Ports: a USB pad plugged in after boot did nothing (2026-11-18) — fixed in 1.11

Reported by a user (an Ampown Y7 USB pad worked in PortMaster ports on an older image, not now;
ES and RetroArch used it) and reproduced by the owner in GTA 3 (re3): the console's controls
played, the USB pad did not. re3 opens SDL's game controllers in order and takes the first as
player 1 (`gamepad1`); the console's controls (`rk3562-joystick`, js0 from boot) are first, a
pad plugged in later is second. Most ports do the same; RetroArch has had its own order since
1.5 (`ra-extpads.py`), the ports had nothing. A pad plugged in before power-on can come first
(the xpad section above), which is most likely how it worked before. Each of the owner's pads
(two USB, GamepadPlus over Bluetooth and through its receiver, ShanWan 2563:0575) worked in
PortMaster's own menu.

SDL cannot reorder its devices, but `SDL_GAMECONTROLLER_IGNORE_DEVICES` leaves out the ones it
lists by USB vendor/product. The console's controls have no USB ID (SDL builds their GUID from
the name), so they are `0x0000/0x0000`; Bluetooth pads with PnP information have one
(GamepadPlus is 1949:0402). Tried by hand in GTA 3's script: the USB pad played, the console's
controls did not, and Select + Start still ended the port (gptokeyb runs through sudo, which
drops the variable).

**Fix:** EMULATOR SETTINGS of the Ports has HIDE BUILT-IN GAMEPAD (es-0010): AUTO (the default),
YES, NO, kept as `ports.hidepad`; a port gets `DARKOS_HIDE_PAD=yes|no`, unset for AUTO.
`portmaster-e2big.sh` patches PortMaster's `get_controls` (control.txt) to run
`darkos-portpads`, which prints the value to export: NO never; YES whenever the console's
controls are there, whatever else is 0000:0000; AUTO only when a pad other than the console's
is in that ES has a mapping for (as `ra-extpads.py` finds it) and no other pad is 0000:0000,
which would be hidden with them. PortMaster's own menu (pm_launch.txt also calls get_controls)
is left alone. A port that runs its game through `$ESUDO` does not get the variable (sudo's
list); left so, as gptokeyb is started with the same `$ESUDO`, and it has to keep seeing the
console's controls. Checked on the console by the owner: the setting is there with AUTO,
GTA 3 plays with the USB pad on AUTO and with the console's controls on NO, Select + Start
ends it, PortMaster's menu works with the console's buttons.

## CONFIGURE INPUT could be left only with ESC (2026-11-18) — fixed in 1.11

Found by the owner: ES's device picker ("HOLD A BUTTON ON YOUR DEVICE TO
CONFIGURE IT.", GuiDetectDevice) said "PRESS ESC TO CANCEL." and cancelled on a
keyboard's ESC only, which the console does not have. es-0009: Select and
Start of one configured device, held together, cancel it as ESC does, the way
the other tools are left; either alone, held for a second, still picks that
device. The line reads "PRESS SELECT + START OR ESC TO CANCEL." (the first
run's F4 line as before). Checked on the console by the owner: the line fits,
Select + Start closes the window, a held button starts the configuration.

## PortMaster kept the other screen's size (2026-11-17) — fixed in 1.11

Found while checking our PortMaster changes after the owner updated it to
2026.11.17-0700. PortMaster 2026.11 learns the device with `device_info.txt`:
the screen's size is the first mode of the first connected DRM connector. It
keeps what it found in `device_info_<cfw>_<device>.env` in its folder and
probes again only when that script's own version (`DEVICE_INFO_VERSION`)
changes, never when the screen does. The console switches between the panel
(720x1280, taken as 1280x720) and HDMI (the TV's mode; the panel reads
"disconnected" then), so a cache made on one output told PortMaster and the
ports the other's size. On the owner's console: the cache the GUI reads (it
runs as root, the device named from the device tree, "AISLPC RG52 Mini") was
made on 2026-11-16 with HDMI in, 1920x1080; on 2026-11-17 on the panel its
log said "Display size: 1280x720" and then the device at 1920x1080. The
window filled the screen (SDL scales it), the layout was the TV's. The ports
read their own cache (`DEVICE_NAME` RG52MINI), made on the panel; after a
first start on HDMI they would have kept that size on the TV too.

**Fix:** `portmaster-e2big.sh` drops every `device_info_*.env` at boot (the
service runs it with `--boot`) and `hdmi-hotplug.sh` at each switch
(`--drop-cache`), so the next start probes the output in use. Checked on the
console: both caches dropped, the probe again, as root and as ark, 1280x720.
The switch with a cable in was not tried; it is the same call.

## Fix Audio with HDMI in left the sound on the speaker (2026-11-19) — fixed in 1.12

Found by the owner: Options > Advanced > Fix Audio, run with a TV on HDMI,
moved the sound to the console's speaker. The script killed EmulationStation
first, as upstream's does. ES runs the Options tools as its children
(`GuiTools::launchTool`, with its own sound and screen closed while the tool
runs), so the script was inside `emulationstation.service`. ES killed, its
wrapper (`emulationstation.sh`) exited with 137, systemd counted a failure
(`Restart=on-failure`) and stopped the whole unit before starting it again,
the script with it. How far the script got was a race. From the ES menu on
2026-11-19 it died before its first step and nothing changed; in the owner's
run it had copied `.asoundrcbak` (the speaker's) over `~/.asoundrc` and never
reached `headphone-path.sh`, which hands the choice to `audio-switch.sh`
(HDMI while a cable is in and no headphones). Run from ssh inside the same
cgroup, the script won the race and the sound stayed on HDMI.

**Fix:** the script resets the sound first and restarts ES last, through the
wrapper's own mark (`/tmp/es-restart`, then the kill): the wrapper starts ES
again, the service stays up and nothing in it is stopped. Checked on the
console from the ES menu with HDMI in: every step ran (journal), the service
was not restarted, ES came back with `~/.asoundrc` the HDMI one and HDMI's
PCM playing. A tool must not kill ES any other way: the same would end it.

Fix Audio also sets the volume ("Master", both cards) to 100%, as it did
before: `/var/local/asound.state` exists only from a shutdown to the next
boot (`spktoggle.sh` restores it and removes it), so `alsactl restore` falls
back to `alsactl init`. That leaves the speaker's DAC at its -20 dB, which
is what matters (a loud speaker on a nearly empty battery resets the
console: "Smaller things").

## The Options tools on a TV: on their side, or no picture (2026-11-19) — fixed in 1.12

Found by the owner: the text tools under Options (Wifi, Bluetooth and the
rest: `dialog` on tty1) on a TV. The text console draws in a buffer the
kernel's fbdev emulation makes once, at boot, for the output it finds:
720x1280 for the panel, which `fbcon=rotate:1` (extlinux.conf) turns into
landscape, or the TV's 1920x1080 with HDMI in at boot. The rotation comes from
the kernel's command line, so it applied to the TV's buffer as well, and the
tools came up turned by 90 degrees (seen through the HDMI grabber).

The other screen, after a switch, showed no console at all. The buffer kept
its boot size: with a cable plugged in after a start on the panel, the
720x1280 buffer is taller than the TV's 1080 lines,
`drm_client_modeset_probe()` drops every mode larger than the buffer, and the
CRTC was left with no plane (every plane off in
`/sys/kernel/debug/dri/0/state`): the tools ran on a black TV. The other way
round the same, on the panel. ES, the games and the ports were not affected:
they set the mode themselves.

**Fix, the rotation** (c229fdc, then with the kernel's change): the console
is unrotated on the TV and rotated as the kernel's command line has it on the
panel. `hdmi-test.sh` sets `/sys/class/graphics/fbcon/rotate_all` to 0 at
boot with HDMI in, `hdmi-hotplug.sh` sets it at each switch, right after its
debounce: before it waits for a game or tool to end, since the kernel moves
the console at once when a tool holds the screen.

**Fix, the size** (kernel 4fe802d4a, `CONFIG_DRM_FBDEV_MIN_WIDTH=1920` and
`_HEIGHT=1280` in rg52mini_defconfig): the fbdev buffer is made 1920x1280,
big enough for both screens, and after each hotplug the console takes the
size of the output in use (`drm_fb_helper_follow_work()`, then
`fbcon_fb_resized()` for every console on it). What programs read of fbdev
stays as it was: the virtual size is the visible size, and
`/sys/class/graphics/fb0/modes` shows only the mode found at boot, one line:
`n64.sh`, `ppsspp.sh`, `pico8.sh`, `mvem.sh`, `mediaplayer.sh` and the daphne
scripts read that file as the screen's size, and a second line would break
them. Only the stride (7680 bytes, the buffer's width; a start on the panel
had 2880) and the buffer's size (9.8 MB; 3.7 on a start on the panel, 8.3 on
the TV) differ. PortMaster takes the size from DRM's connectors, not from
fbdev.

The first try kept the mode list closed instead. fbcon keeps each console's
mode as a pointer into that list (`var_to_display()`), found none for the
new size, and `fbcon_switch()` oopsed on the NULL at the first switch, with
the console lock held: everything that opened a tty hung after it, and the
console had to be rebooted through sysrq (the release kernel put back on p3
first, over ssh). The kernel adds the new size to the list now, and
`sysfs` shows only the oldest entry.

Checked on the console (the output switched through the HDMI connector's
`status`, off and detect, the cable staying in): started with HDMI in, the
console moves to the panel (720x1280, rotation 1) and back (1920x1080,
rotation 0), three times with ES holding the screen and both ways with the
Wifi tool open; the tool upright on each screen (the HDMI grabber, kmsgrab),
`modes` one line throughout, no oops or lockup, the same kernel errors as
the release kernel. A tool that was open during the switch keeps its old
layout on the new screen (`dialog` does not redraw on a resize); the next
one fills it. A start on the panel with no cable was not tried on this
kernel: it gives the state checked after a switch to the panel, but its boot
logo was not seen.

## Some chargers stopped charging a second after the plug (2026-11-21) — fixed in 1.12

Seen by the owner on revision B with 1.11 and a TV's charger: plugged in, the
console showed charging for a moment, then "Discharging" with the charger in
(`ac`/`usb` online 0, the input limit 450 mA), cable firmly in. lcdyk0517's
dArkOS4RK3562 carries a fallback for chargers the BC detection does not know
(3562.bsp.5.10 ebce8f4); it was not the cause here, but is taken too.

**What happens** (rk817 `dbg_level` 1): the PHY found the charger (DCP, "AC"),
then the HUSB311 side tried PD with it twice, a second apart. Each try toggled
`EXTCON_USB`, and `rk817_charge_discnt_evt_worker()` put the charger back to
none whenever `EXTCON_USB` was 0 - which for a dedicated charger, with no USB
data at all, it always is. A plain charger of the owner's got the same two
PD tries.

**Fix** (kernel 70524fc, `drivers/power/supply/rk817_charger.c`):
- the disconnect worker sets none only when the PMIC no longer sees VBUS;
  with VBUS in it looks at the type again 0.5 s later;
- VBUS in, not the console's own boost, and no BC type after four looks a
  second apart: charged as from a DC charger at 1.5 A (lcdyk0517's
  fallback; the BC detection took 0.1-2.3 s, so a fallback after one look
  left a PC's port at 1.5 A until its "USB" came); a type that comes later
  replaces it; no VBUS and no type: none;
- the port turned USB host with VBUS already in (a powered hub, the console
  its sink): the boost stays off. Before, the driver switched the console's
  5 V on into the hub's VBUS (register 0xB4: boost and OTG switch on), and
  charging could feed on its own battery;
- after the PMIC's plug-out interrupt the type is looked at again 1.5 s later,
  as a PD source's hard reset may drop VBUS with no plug-in interrupt after
  it.

`/sys/kernel/debug/regmap/0-0020/registers` shows the input limit (0xE5, bits
0-2: 450, 80, 850, 1500, 1750, 2000, 2500, 3000 mA) and the boost (0xB4, bit 1
the boost, bit 2 the OTG switch); `~/rg52/sess19/oe/chg-all.sh` reads them
with the roles, the USB devices and the driver's log.

**Checked on revision B** (the owner's console, 2026-11-21/22, test kernels
#2-#4: 70524fc but for the fallback after two looks, not four):
the TV's charger and a plain one: "AC", 3000 mA, through the PD tries; a PD
charger C to C: CDP, 1500 mA; a Quick Charge charger: "AC", also when the
console starts with it in; a PC's USB 2 and 3 ports: "USB", 450 mA, and the
PC sees the console; one charger the BC detection takes for a PC: "USB", 450
mA, as before (its data lines are not shorted; it charges a console that is
asleep or off, slowly); a PD hub with a flash drive and power: the flash
drive works, 1500 mA by the fallback, the boost off; a flash drive alone: the
console powers it as before. Every unplug went back to none.

**Revision A** has no HUSB311. Its charging goes through the same PHY, PMIC
and driver, and the Type-C pieces of the fix do not come into play there:
no PD tries toggle `EXTCON_USB`, and the port never turns host. With the
HUSB311 unbound on revision B (`echo 2-004e > .../drivers/husb311/unbind`,
a reboot binds it again), A to C cables: the PC "USB" 450 mA, the plain and
the Quick Charge chargers "AC" 3000 mA, the PC-like one "USB" 450 mA, every
unplug to none. (The PC then said "USB device not recognized": nothing gave
the controller its role; after the reboot the PC sees the console again.)

**Not fixed: a console started with a powered hub already in.** While the
HUSB311 attaches, the hub drops VBUS for a moment; the port turns host in
that moment, the driver switches the boost on, and it stays the source in
its own eyes: no charging until the hub is plugged in again (1.11 does the
same). The 1.12 notes say so, as they say to plug a charger into a console
that is awake.

## Dolphin: Soulcalibur II hung (2026-11-22) — fixed in 1.13

Seen by the owner on 1.12 with the Soulcalibur II demo (USA, DRSEAF), and
"hangs at different moments". The journal of the ES launch, 22 s in:

    GFX FIFO: Unknown Opcode (0xff @ 0x6b9556d001, preprocess=false).
    This error is usually caused by the emulated GPU desyncing with the emulated CPU.
    Turn off the "Dual Core" setting to avoid this.

then the CPU and video threads stood still (the main thread asleep, nothing
drawn). From boot with no input, the image's settings (dual core, SyncGPU
off): hung within 90 s in 3 of 3 runs (once with no FIFO line at all). With
`SyncGPU = True` ("Synchronize GPU thread"): 3 of 3 ran on into the attract
fight, 26-28 fps, no FIFO error. SyncGPU for every game would cost 11% in
Super Mario Galaxy 2 (24.5 -> 21.6 fps from the owner's savestate), so it is
set per game: `dolphin/configs/rk3562/GameSettings/GRS.ini` and `DRS.ini`
(every region of the game and of its demo; upstream has only GRSPAF.ini, with
cheats), copied by `build_dolphinsa.sh` into `/opt/dolphin/Sys/GameSettings`.
A user's own GameSettings still win. On the owner's console since
2026-11-22 as `~/.local/share/dolphin-emu/GameSettings/DRSEAF.ini`.

If another game hangs the same way (a FIFO line in the journal of its
launch), the same two lines for its id fix it.

## PortMaster: images 1.9 to 1.12 installed the beta channel (2026-11-26) — fixed in 1.13

Users noticed it, and the owner passed it on: the PortMaster that a card made
from 1.9 to 1.12 installs is a beta.

* **Why.** PortMaster has three release channels: stable, beta and alpha.
  Each of its releases carries `version.json`, which names each channel's
  version. On 2026-11-26 stable is 2026.06.23-0015, and beta and alpha are
  2026.11.17-0700.
  - The release GitHub calls "latest" is the newest beta: its notes say
    "(beta)", and its `PortMaster.zip` has `PORTMASTER_RELEASE_CHANNEL =
    'beta'` in `pugwash`.
  - Its `Install.PortMaster.sh` is the stable release's byte for byte and
    installs the stable version, on purpose.
  - In 1.9 (9a79ace) we took that installer for one nobody had rebuilt, and
    put the latest release's `PortMaster.zip` into it ("PortMaster: the latest
    version, and ports copied by hand").
  - A PortMaster installed that way stays on the beta channel. It writes
    `"release_channel": "beta"` into its `config/config.json` and offers each
    new beta, often several a week.
* **The reasons we had did not hold.** 2026.06.23 reads port.json version 4,
  as the beta does, and all 1518 ports in PortMaster's list (PortMaster-New's
  `ports.json`, 2026-11-26) are version 2 or 4. "Unknown runtime" came from
  PortMaster's empty cache, not from its version. NFSU's port.json version 8
  is unreadable to both.
* **Now.** The build reads `version.json` and downloads the stable release's
  `Install.PortMaster.sh`. It stops unless that installer installs the stable
  version: `scripts/rk3562/pm-installer-version.py` checks that the installer
  is whole and prints the version inside. The 1.13 image installs
  2026.06.23-0015, as images up to 1.8 did.
* **Its window.** 2026.06 has no entry for this device and drew a 640x480
  window with black bars on the 16:9 screen ("PortMaster's window had black
  bars on the sides"). 1.11 had dropped our `pugwash` patch for that, because
  the image's 2026.11 finds the size itself. `portmaster-e2big.sh` patches
  `pugwash` again and leaves a 2026.11 one, only a launcher, alone. Its
  path unit watches `pugwash` again. The built-in pad hiding in `get_controls`
  also leaves PortMaster's own menu alone when 2026.06's `PortMaster.sh`
  calls it.
* **Checked on the console** (2026-11-26). The owner's beta was set aside,
  and the card's own installer (the stable one, the same file the build now
  takes) put 2026.06.23-0015 in when the first port started, without the
  network, as `runport.sh` does it.
  - GTA III, Doom 3, Mina the Hollower and OpenEnroth started.
  - PortMaster started with the network. It kept to the stable channel, with
    no update offered, and wrote `"release_channel": "stable"`.
  - With the patch, the disclaimer, the main menu and Options filled
    1280x720, and Options showed "Release Channel: stable".
  - The owner's beta was then put back.
  - The way back below, tried the same night on a copy of the owner's beta
    (2026.11.17-0700, with the network; the original set aside and put back
    after): two questions, then "PortMaster installed successfully", and it
    started again as 2026.06.23-0015 with `"release_channel": "stable"`. The
    beta's theme is not in 2026.06, so PortMaster came back with its plain
    default look. On that test image (20261126070706, built before the patch
    came back) the window was 4:3; once the repository's
    `portmaster-e2big.sh` had run, it filled 1280x720.
* **A card that has the beta keeps it.** PortMaster lives on the ROMs
  partition, which an update does not touch. To go back to stable, with Wi-Fi
  on:
  1. Open PortMaster and go to Options. Near the end of the list, in the
     System group, pick "Release Channel: beta" (in Russian, Настройки →
     Система → «Канал выпуска: beta») and press A.
  2. Confirm twice: the change of channel, then the downgrade to the stable
     version. PortMaster downloads it, says it is installed, and restarts.

  The same item switches back to the beta.
* **And the installer it came from stays too** (the review of 1.13, 2026-11-28).
  An updated card from 1.9-1.12 still had their installer in `roms/tools`, so
  PortMaster installed there for the first time, or again, came as the beta.
  The owner: replace it. From 1.14 the update does
  (`ota/hooks/1.14-portmaster-stable-installer.sh`): the image keeps a copy of
  its installer on the root (`/usr/share/darkos/portmaster`; the ROMs
  partition's `roms.tar` is no part of a package), and the hook puts it over
  an installer that is one of those, known by what their repack left: the
  stable 2026.06 installer's header with `CRCsum="0000000000"` (1.12's, which
  installs 2026.11.17-0700, has it; of 1.9's to 1.11's no copy is at hand).
  Any other installer is left alone. A PortMaster installed already keeps its
  channel: the way back is above.

## RetroArch's XMB menu: question marks instead of Russian (2026-12-18) — fixed in 1.14

A user's report, via the owner: with RetroArch's language set to Russian, the
menu showed question marks for every letter. Checked on the console (1.13,
both `retroarch` and `retroarch32`, language 9):
- RGUI, the image's menu, is right. That covers the main menu, the Quick Menu
  over a game and the core options. It draws with its own bitmap fonts,
  `assets/rgui/font/bitmap10x10_rus.bin` for Russian.
- The messages over a game (RetroArch's widgets) are right.
- XMB showed `????`. `retroarch.cfg` (and its `.bak`, 64- and 32-bit) has
  `xmb_font = "~/Cabin-Bold.ttf"`, from ArkOS's config, and no image of ours
  has had that file. The font fails to load, and FreeType and stb fail on
  the missing path. RetroArch then draws with its built-in bitmap font,
  which has ASCII only, and puts `?` for every other character. In English
  the bitmap font is merely plain, so nobody noticed.

With `xmb_font = ""` XMB takes its theme's font, `assets/xmb/monochrome/font.ttf`
(M+ 1p, with Cyrillic), or the `pkg` fallback fonts for Chinese, Korean,
Arabic and Persian. Checked on the console: the main menu in Russian.
Ozone's Inter UI has Cyrillic too.

The fix:
- the image's four configs have `xmb_font = ""`;
- `ota/hooks/1.14-retroarch-xmb-font.sh` empties that line on an updated
  card, in `retroarch*/retroarch.cfg` and `.bak`. It does so only while
  `/home/ark/Cabin-Bold.ttf` is missing; a font the user chose stays.

## 3DS: a scene far under full speed: the automatic frame skip; a refresh that showed the picture before its own (2026-12-20) — in 1.14

**What was seen.** Where the host GPU is the limit, a 3DS game runs in slow
motion: Luigi's Mansion 2's title screen at 21 % of full speed, with Mali at
90 % and the emulation waiting 60 ms a refresh for the GPU's thread.
GammaOS's azahar-nano has an automatic frame skip for that, and the owner
asked for it in every game, as there (2026-12-20).

**What it does** (`azahar-patch-068-frame-skip.patch`: GammaOS azahar-nano
0eed216c's, ported to the libretro core; `-069` keeps the right eye skip's
frame windows right beside it). While a game runs far under full speed
because the host GPU is behind, the GPU work of every other frame is left
out: from one swap of the top screen to the next, no draw into a picture a
screen shows, no fill clearing one, no transfer onto a screen. Everything
else of the frame is done, so game time and sound go on, and the screen keeps
its last picture for that frame. Never two frames in a row.

| Luigi's Mansion 2's title screen | speed | pictures a second |
|---|---|---|
| Frame Skip Auto | 37 % (22.0 emulated refreshes a second) | 10.9 |
| Frame Skip Off | 21 % (12.5) | 12.5 |

**The rule.** The frame skip comes on when the game runs under 98 % with the
host over 16.7 ms behind, and goes off after a second with the host under
8 ms behind (GammaOS's `frameskip_rule=lag`; "behind" is the age of the
oldest Vulkan submission not finished, or twice the emulation thread's wait
for the GPU's threads, whichever is larger). While it is on, a frame is left
out when the host is 8 ms or more behind, the emulation is 8 ms or more
behind real time and under 90 % of full speed, and the frame before was
drawn. The last two conditions are dArkOS's, and so is the rest of this
list; each item is something the port did wrong on the console first:

- A frame left out is a present held. In a libretro core retro_run then went
  on to the next frame, so two emulated frames ran in one refresh of the
  display and a game at full speed with the frame skip on ran at 150 %
  (Luigi's Mansion 2's opening screens). The core now keeps the emulation's
  lead or lag against real time at each emulated refresh, and a held present
  ends retro_run with a duplicate frame unless the emulation is behind.
- The wait in the present is RetroArch's vertical sync as much as the GPU
  (11.5 ms a refresh in a game at full speed). It is not counted as the
  host being behind.
- Frames were left out whenever the GPU lagged, also at full speed:
  Castlevania: Mirror of Fate at 60 frames a second with Mali at 90 % lost
  four or five pictures a second for nothing. Hence "behind real time".
- Near full speed a left-out frame buys little here. RetroArch runs the core
  once a display refresh, and a left-out frame with the next one takes two
  refreshes unless both fit in one; at speed s a frame left out buys
  2 x (1/s - 1) refreshes: a whole one at 67 %, a fifth at 90 %, a twelfth
  at 96 %. With the limit at 96 % Castlevania lost 20-27 pictures in 20 s of
  play around two seconds at 92-95 %. Hence "under 90 %".
- GammaOS leaves a game under half speed alone (a load, a menu). Luigi's
  Mansion 2's title screen sits at a fifth of full speed with the GPU the
  limit, so that clause is gone; the host's lag as measured here is zero in
  a load.
- A safeguard: no new picture for five frames while frames are left out
  draws four frames in a row, and a second time within 3 s rests the frame
  skip for 10 s. A frame left out for 8 refreshes with no top screen swap to
  end it is ended.

**Where it does nothing.**

- A game at full speed or near it. Super Mario 3D Land and Sonic Generations
  never turn it on. Castlevania: Mirror of Fate in play, with the frame skip
  and without in turns: 59.5 and 58.8 retro_run calls a second against 59.7
  and 59.5; in the last 20 s of each run no frame is left out in one and 11
  in the other, in half a second under 90 %.
- A game that hands both eyes to the screen in one transfer: the Luigi's
  Mansion remake (512x400 onto 480x400) and Sonic Lost World (480x400 onto
  480x400). The decision is made at a frame's first transfer out of a buffer
  of the top screen's size (240x400), and that never comes. The same in
  GammaOS. Both games hold full speed here; taking a two-eye buffer for a
  screen's picture would run the leave-out rules on a path no picture test
  has seen, so it waits (TODO.md).
- RetroArch's fast forward, slow motion, frame stepping and rewind (asked of
  RetroArch every 16th retro_run), so measurements without the 60 fps limit
  stay comparable; the OpenGL renderer (only the Vulkan one holds a present).

**What it costs where it works.** Pictures: Luigi's Mansion 2's title screen
shows 10.9 a second instead of 12.5. Castlevania's eight heavy seconds after
a state load run at 68-83 % with 23-35 pictures a second, against 59-69 %
with 35-41: the CPU is the limit there as well, and a left-out frame buys
less than a refresh.

**The switch:** Quick Menu → Core Options → Graphics → Frame Skip, Auto
(default) or Off, read at each frame.

**A refresh that showed the picture before its own**
(`azahar-patch-071-swap-before-present.patch`; every 3DS game, with the
frame skip or without). With the GPU's thread (the asynchronous GPU of 049),
the game's buffer swap is applied at the vertical blank and was queued for
that thread, and the present of the same refresh followed on the emulation
thread at once, reading the framebuffer registers the other thread was about
to write. Which came first was a matter of a thread's wake-up, so a present
showed either the buffer swapped in at its refresh or the one before; each
change of that order is a picture shown for two refreshes and another not
shown at all. Luigi's Mansion 2, from the frame skip's trace: in the opening
screens at full speed 298 presents showed their own refresh's swap and 23
the one before, with a change of order every 0.4 s; on the title screen
1130 the one before and 214 their own, 408 changes in 28 s. Now the swap is
applied on the emulation thread when the GPU's thread has nothing queued or
running (the case at the vertical blank, where it is drained first), and the
thread is drained once more right before the present. After it all 1425
presents of a run of the title screen show their own swap. GammaOS's
synchronous present has the same order of events (told on 2026-12-20). The
frame skip's safeguard above tripped on this: a few presents in a row on the
wrong side showed no new picture for five frames.

**A log line was a printf format**
(`azahar-patch-070-log-line-not-a-format.patch`). The libretro log backend
handed each finished line to RetroArch's log callback as the format string,
so a "%" in a line was read as a conversion:
"speed 151 % active 1" came out as "speed 151  0x1.565707320293p+583ctive 1",
and a line with "%s" in it (a file name, a title) would have read whatever
was on the stack. The line now goes through "%s".

**Checked on the console** (2026-12-20; malisx2, NCE, 60 fps limit, the SoC
at 54-62 C before each run and the CPU at its full 2016 MHz; test builds
without the image's profile):

- The table above, and the five other games: the Luigi's Mansion remake 59.8,
  Super Mario 3D Land 60.0, Sonic Generations 59.9, Sonic Lost World 60.0 and
  Castlevania as above, in retro_run calls a second. The emulation thread's
  CPU time a frame in Castlevania is the same with the frame skip allowed and
  not (11.5-11.9 ms and 11.5-12.1 ms over four runs).
- Blue frames (the test of "3DS: a blue top screen after a state load":
  Super Mario 3D Land, the owner's state loaded 25 times, every frame of the
  7 s after each load captured): none in Auto, where nothing is left out in
  that game, and none with every other frame left out by force (1729 of
  6886 frames).
- With every other frame left out by force, screenshots at six moments of
  Castlevania, Super Mario 3D Land and Sonic Generations: the picture is
  whole, and Sonic Generations' own clock goes on at full speed.
- A save and a load in play in the Luigi's Mansion remake and in
  Castlevania: the game goes on.
- The switch: with Frame Skip Off in the core options, Luigi's Mansion 2's
  title screen runs at 21 % and the log says "not allowed at frame 13 (the
  core option is Off)".
- RetroArch's fast forward switched on in Castlevania: "not allowed at frame
  2712 (RetroArch fast forward, slow motion, frame stepping or rewind)".
- The five games, the forced runs, the blue frame test and the saves were run
  before the speed limit joined the rule; the code that leaves a frame out is
  the same. Not checked: HDMI.

**Reading the speed.** With presents held, retro_run calls a second are no
longer the game's speed: a retro_run may hold two emulated frames, or end
without a new picture. The core's log has the truth (`HW_GPU`, "frame skip:"):
on and off with the speed and the lags, and every 2 s while the frame skip is
allowed a line with the emulated refresh reached ("to frame N"), the frames
turned and left out and why. Speed is the refresh counter against the
clock.

**Test switches** (environment): `sys_gammaos_azahar_nano_frameskip=0` or
`1` (over the core option), `_frameskip_force=1` (every other frame from the
start, whatever the speed), `_frameskip_deep`, `_frameskip_sampled=0`,
`_frameskip_screen_only=0`, `_frameskip_keep_new=1`,
`_frameskip_draw_overrules=0` (the patch's header).

## 3DS: 40 fps for 13 seconds after a state load and again every 75 seconds: the dead work tracker's walk (2026-12-20) — in 1.14

**What was seen.** With the realtime audio's loop gone (the next section),
the Luigi's Mansion remake still ran at 39-40 fps for the first twelve
seconds after a state load, with the CPU and the GPU far from busy. A trace
of 170 s showed the same phase coming back in the middle of play:

| the remake, retro_run calls per second after LOAD_STATE | seconds 5-17 | 80-93 | 154-168 | between |
|---|---|---|---|---|
| before | 39-40 | 39-40 | 39-40 | 56-60 |
| with 067 | 53-60 | 56-60 | 56-60 | 56-60 |

**Why.** GammaOS's dead work tracker (`Pica::DeadWork`, in
`azahar-patch-000`) leaves out GPU work whose result is never displayed. It
learns a frame's sequence of operations first: for 300 frames after a start
or a state load, and, when it learned nothing, again for 300 after each rest
of 3600. It is told of every CPU access to memory the rasterizer has cached,
and for a read it asked whether one of the last two frames' operations wrote
there by walking all of them, each with its written ranges. A read of such
memory is itself added to the frame's operations, so the walk grows with the
reads. The remake reads cached memory all the time: perf on the emulation
thread, 6 s after a state load, had 35 % of the samples in
`DeadWork::OnCpuRead`, against 0.65 % once the tracker rests. GammaOS's
current tree has the same walk (told on 2026-12-20; they take the fix).

**The fix:** `azahar-patch-067-dead-work-written-set.patch`. What each of
the two frames' operations write is also kept as an interval set, changed
where the lists are, and the question is asked of the two sets. The answer
is the same.

**Checked on the console** (2026-12-20, 60 fps limit, the owner's states):
the table above; Castlevania 59.1, Super Mario 3D Land 60.0, Sonic
Generations 60.0, Sonic Lost World 60.1, Luigi's Mansion 2's title screen
18.0, as without the patch; three saves and loads in play in the remake and
in Castlevania. Castlevania's own seconds at 33-40 fps after a state load
are not this: its profile there is the same as later in play.

**How it was found:** `linux-perf` unpacked into `/home/ark/comptest/perf`
(from Debian's packages, with its libraries beside it), `perf record -F 1999
-t <RetroArch's main thread>` for 5 s, started 6 s after LOAD_STATE. The
off-CPU profile and the signal counts taken before it showed only that the
thread was busy, not where.

## 3DS: the Luigi's Mansion remake at 56 fps where the CPU and GPU had room: list interrupts late in emulated time (2026-12-20) — in 1.14

**What was seen.** From the owner's state the remake held 56.3-56.7 fps
over 15 s (with 060 and 066), in short dips to 46-53 fps around a stall of
120-170 ms, with RetroArch at 82 % of a core and the GPU at 50-65 %.

**Why.** Under the asynchronous GPU (mode 3) the game is told a command list
is done when it submits it, as often as a scan of the list finds interrupt
requests. The scan misses some (a compare value set by an earlier list, a
list that calls another). Such an interrupt reached the game only when the
worker got there, and meanwhile the idle game let the emulated clock skip
ahead: the interrupt came late in emulated time and the frame took a
refresh more.

**The fix** is GammaOS's (azahar-nano 1.0.9), ported:
`azahar-patch-062-learned-list-interrupts-owed-wait.patch` counts what a
list really raises and uses that the next time the same list is submitted,
and lets the idle game wait for a list that still owes it an interrupt
instead of skipping the clock. With it comes
`azahar-patch-061-idle-rewind-spin-turns.patch`, their run loop's idle
rewind and spin turns. Each has its switch in the environment
(`sys_gammaos_azahar_nano_learn_irq`, `_owed_wait`, `_idle_rewind`,
`_spin_turns`, `=0` turns one off).

**Checked on the console** (2026-12-20, the owner's states):

| the remake, 15 s from 25 s after the load | core frames/s |
|---|---|
| 060 + 066 | 56.3, 56.7, 56.5 |
| + 061 + 062 | 59.7, 59.7 |
| the same, 062's switches off | 55.7 |
| the same, 061's switches off | 59.8 |
| fast forward, 061 + 062 on / off | 82.5 / 78.5 |

Castlevania 59.4 (59.6 against 59.5 in fast forward: the GPU is its limit),
Super Mario 3D Land 60.0 (119.2 against 118.2), Sonic Generations 59.8,
Sonic Lost World 60.0: as before. Saves and loads in play pass. The gain is
062's; 061 alone showed none in this place.

**What it costs where the GPU is the limit.** Luigi's Mansion 2's title
screen (the GPU at 92-95 %) shows 12.4 emulated refreshes a second against
17.9 without 062, at the same 6.0-6.2 game frames a second: the game now
takes two refreshes a frame, as on the console, instead of three, and the
emulated time slows down instead. Either of 062's switches alone does it.
GammaOS has 24 % of full speed on that screen on this console and brings it
to 51-57 % with its frame skip.

## 3DS: 43 or 21 fps for seconds after a state load or a stall: realtime audio against RetroArch's audio wait (2026-12-20) — in 1.14

**What was seen.** The owner: "the fps always drops for the first few seconds
after a save state is loaded". Counted (retro_run calls second by second from
the load on, RG52 Mini, malisx2, NCE):

| Super Mario 3D Land, after LOAD_STATE | retro_run per second |
|---|---|
| before | 8 0 0 1 14 21 21 21 22 25 29 31 39 43 43 43 56 60 |
| Realtime Audio disabled | 8 0 0 1 22 51 60 59 60 60 |
| with 066 (Realtime Audio enabled) | 11 0 0 1 23 55 58 58 58 60 |

Twelve seconds at 21 and then 43 fps in a game that takes a fifth of the
CPU and half of the GPU. The same plateaus, 43 and 28-31, showed in the
Luigi's Mansion remake in the middle of play after a stall of 120-170 ms,
and made its speed look random (46.2 to 54.7 fps over the same 15 seconds).

**Why.** Realtime Audio (`azahar-patch-016`, on by default here) makes the
DSP's tick follow the frame time: a frame that took 1.4 times its length is
followed by 1.4 times the sound, so a slow game still gets a frame's worth
of sound per frame of real time. The frame time is the wall time between two
frames, and under RetroArch that includes the time its audio write waits:
with audio sync the sound goes into a buffer of fixed size, and the write
waits inside the frame while the buffer is full. That is a loop: the wait
makes the frame longer, the longer frame makes more sound, the sound waits
again. The buffer gets full after any stall longer than itself, because the
sound owed for the stall arrives afterwards at up to four times the rate.
The waiting writer is woken once an ALSA period, 1024 frames at 44.1 kHz =
23.2 ms, so the game stays at one period a frame (43 fps) or two (21.5), and
leaves only as RetroArch's rate control (0.5%) drains the buffer.

**The fix:** `azahar-patch-066-realtime-audio-frontend-wait.patch`. The core
measures the time RetroArch's audio callback takes; a call of more than
0.5 ms is a wait, and the realtime audio's frame time leaves it out, down to
the nominal frame and no further (with audio sync as the only limiter the
wait is the frame limiter). The wait is RetroArch saying it has sound
enough; it is not the game being slow. A full buffer now drains by itself
within a few frames. Realtime Audio stays on and does what it was taken
for (the sound of a game below full speed).
`sys_gammaos_azahar_nano_audio_wait_out=0` in the environment turns the fix
off for tests; the log says every 600 frames in how many the write waited.

**Checked on the console** (2026-12-20, test builds with the stats patch,
60 fps limit, from the owner's states):

| the Luigi's Mansion remake, 15 s, 25 s after the load | core frames/s, three runs |
|---|---|
| before (060 only) | 49.2, 46.2, 54.7 |
| Realtime Audio disabled | 56.4, 56.4, 56.9 |
| 066, its switch off | 53.4, 49.1, 50.6 |
| 066 | 56.3, 56.7, 56.5 |

Castlevania 59.6 with it and 59.4 without (it never waits there: 5 frames
in 600). Super Mario 3D Land 60.0 both ways once past the load.

**How to tell this kind of fault.** A RetroArch core that sits at exactly 43
or 21.5 fps with the CPU and the GPU far from busy is paced by the audio
write. Averages over a window hide it; counts per second show the plateau.

**Still open: the remake's first seconds after a state load.** For about 12
seconds after the load its long frames take the emulation thread 30-33 ms of
CPU instead of 15-17, and the game runs at 40 fps, with Realtime Audio off
too. It is not page faults or signals (1 SIGSEGV and 10 faults in 2 s; the
thread runs 76% of the time). A profiler on the console is the next step
(TODO.md).

## 3DS: Castlevania: Mirror of Fate at a quarter of its speed: two game frames in every refresh (2026-12-20) — in 1.14

**What was seen.** Castlevania: Lords of Shadow – Mirror of Fate ran at 15-20
core frames a second in play (the owner's save state, malisx2, the GPU at
98-99%), where GammaOS's azahar-nano on the same console ran the same place
at full speed; the difference showed already in the opening with the bats.

**Why.** The asynchronous GPU (mode 3) tells the game a display transfer is
done as soon as it is queued. A game that is not tied to the display then
copies a second image to the top screen before the display has shown the
first, and does all of a frame's work two or three times in one refresh.
Counted in that place ("gpu work per frame", a stats build): 11-17 render
passes, 16-25 command lists and two images for each screen in every refresh,
against 6 passes, 9 lists and one image of one game frame. The GPU made its
37-40 game frames a second, but they were 15-20 refreshes, and the game's
clock goes by refreshes.

**The fix:** `azahar-patch-060-image-pacing.patch`, GammaOS's image pacing
(azahar-nano, `video_core/gpu.cpp`; theirs since 1.0.9) ported to our tree. A
transfer or texture copy into a top screen buffer other than the one filled
since the last refresh is told done at the next refresh instead of at once;
the game waits for that, and draws one frame a refresh. A state load forgets
a held copy, and a state save raises its interrupt first (GammaOS's cases: a
game that drew two images a refresh for 300 refreshes after a load, and one
frozen after loading a state saved with a copy held). It is on for every
game; there is no option, as there is nothing to choose.
`sys_gammaos_azahar_nano_image_pace=0` in the environment turns it off for
tests.

| Castlevania, the owner's state, NCE, malisx2 28600a5 | core frames/s | GPU |
|---|---|---|
| without (the switch at 0) | 15.1 (25%) | 98-99% |
| with 060, 60 fps limit | 59.4-59.6 (99-100%) | 94-95% |
| with 060, RetroArch's fast-forward | 59.6 | 95-96% |

With it the game is at the GPU's limit: fast-forward gives no more than
100%.

**Checked on the console** (2026-12-19/20, a build as it would ship, then
stats builds):
- the six 3DS games on the test card, 60 fps limit: Castlevania 59.5, the
  Luigi's Mansion remake 44.4, Sonic Generations 59.9, Sonic Lost World 60.0,
  Super Mario 3D Land 60.0, Luigi's Mansion 2's start 18.0 (once its
  pipelines are compiled); no crash lines, the owner's states untouched.
  Super Mario 3D Land with fast-forward 117.9 (197%), as before;
- which games it acts in: the core logs the first image it holds and every
  3600th. Castlevania holds one in every refresh. Luigi's Mansion 2's start
  holds one now and then (a test build's counter: a second image in 1-3
  refreshes of 600). The Luigi's Mansion remake, Sonic Generations, Sonic
  Lost World and Super Mario 3D Land never do, so for them nothing changes;
- three states saved and loaded in play in Castlevania (slot 5, a stats
  build): the game goes on after each load (117 draws and 6 passes in every
  refresh, 62-63 refreshes a second), and the pacing with it;
- a variant that holds only while a game is steadily ahead (a second image in
  three refreshes in a row) measured the same everywhere (Castlevania
  59.5-59.6) and was not taken: GammaOS's rule as it is.

**The Luigi's Mansion remake was not at full speed, and that was not this.**
From the owner's state it ran at 42-55 core frames a second from run to run
(pacing on: 48.3, 48.9, 42.1, 52.4; off: 49.6, 42.6), with the GPU at 30-60%
and RetroArch's main thread at 47% of a core. It makes no second image. The
spread was the realtime audio's loop with RetroArch's audio wait ("3DS: 43
or 21 fps for seconds after a state load or a stall" above). What was first
suspected, a 30 fps game whose long refresh (15.6-21 ms of CPU, the next
2.6 ms) misses its vblank, is not it: the swapchain's queue of three images
takes that pattern, and that phase runs at 60.

**Tried with it, not taken: depth-only draws kept in the open pass**
(candidate 065). Luigi's Mansion 2 alternates draws that write no colour with
draws that do, on the same buffers, and each change ended the render pass:
28.7 passes a refresh. Keeping the colour attachment for those draws brings
it to 8.7 passes, and the speed stays at 18.0 fps with the GPU at 94%: the
start of that game is bound by its fragment shaders (malisx2's counters:
36 core cycles a quad over 2.0 M quads a frame), not by the passes.

## 3DS: a blue top screen after a state load; old states; cheat events (2026-12-19) — in 1.14

**A blue top screen for a few frames** after a state is loaded, found by the
owner in Super Mario 3D Land (world 3-4, whose clear colour is a flat blue),
seen before NCE and more often with it. Fixed by azahar-patch-055
(rk3562_core_builds 3fc0c7a). With "disable right eye render" on (the
libretro default), two mechanisms of azahar-nano leave the right eye out,
and both guess which passes are the right eye's before the transfer that
would show them: the command list disabler (after the top screen was drawn
and transferred, it cuts the next lists that draw only top-screen-sized
passes until the frame ends) and the rasterizer's skip (it learns the
pattern "left transfer, draws, transfer to the right framebuffer"). When the
guess fails, a left-eye pass is left out and its target, holding only the
clear colour, is shown. The disabler's rule ended at the buffer swap, which
applies at a vblank, so a game that submits the next frame's left eye before
that vblank had it cut, more often with NCE, which runs ahead; and neither
mechanism was reset at a state load. Now:
- a transfer of a target whose passes were left out goes only to a right-eye
  framebuffer; anywhere else it is dropped and the screen keeps its last
  image for a frame;
- the disabler cuts nothing between a right transfer and the next left one;
- while the rasterizer skips, another screen's pass in the eye target is
  drawn;
- both reset at a state load, and the rasterizer's skip waits for the
  left/right pair in 8 frames in a row (`sys_gammaos_azahar_nano_eye_confirm=N`).

Checked on the console: the owner's state, 25 loads each, the panel grabbed at
60 fps for 7 s after each load. Before: 112 blue frames in 18 of the 25 loads,
in runs of 2 to 11, 0.3 to 2 s after the game went on. After: none, the drops
about twice a load. The owner saw none on malisx2 or Arm's driver. Super
Mario 3D Land stays at 60 fps (the GPU at 45% against 40%); Castlevania
15.5 against 15.6 frames a second. GammaOS's azahar-nano showed the same
flash (from the rasterizer's skip, never reset at a load) and none with the
change. Not this bug: on GammaOS the first one or two frames after a load
have red and blue swapped on malisx2 (an RGB565 upload into an AFBC image;
the malisx2 session has a fix, not pinned yet).

**Old save states** (azahar-patch-056). Azahar adds members to saved
classes without versions, and 2127.0 added many; a state from 2126.2 (dArkOS
before 1.13) or older was read misaligned and RetroArch aborted a moment after
the load. Now such a state is refused at the load with an error in the log
("which saves other data than this core"), RetroArch says the load failed and
the game goes on. States of 2127.0.1 (1.13) and 2127.1.1 load. When Azahar
moves to a new release, compare the serialization code and keep the old
revisions in the list only if nothing saved changed.

**Cheat run events** (azahar-patch-057). Each state load added one more
"CheatCore::run_event" to the event queue, and a saved state carried them
all on (the owner's Super Mario 3D Land state held 27): with cheats on, each
code ran that many times as often. Now the cheat engine unschedules its event
before it schedules it; a state saved after four loads holds one. Upstream
Azahar (master 9103e90, 2026-12-11) still has it; GammaOS took the fix.

## 3DS: the game's code on the CPU itself (NCE); the Luigi's Mansion remake's black screen (2026-12-18) — in 1.14

**What it is.** Azahar translates a 3DS game's ARM11 code with its recompiler
(dynarmic). The RG52 Mini's Cortex-A53 runs 32-bit ARM code itself, and from
1.14 the kernel lets the emulator's thread do so: the prctl `PR_RG52_NCE`
(kernel_rk3562 71bd6f158 and d2c382c93; option `0x52474e00` returns the
interface, 2; how to carry it to another kernel:
`tools/testing/rg52_nce/PORTING.md` there, dcec254ea, gammaosnext's) switches the thread into AArch32 user mode on the guest's code,
whose memory is a view of the guest's RAM in the low 4 GiB of the process. A
system call, an undefined instruction, a fault, a signal or the instruction
budget brings the thread back to Azahar. It is gammaosnext's in-process mode
of GammaOS's azahar-nano, ported as recipe patches 049-052 and 054 (the
owner, 2026-12-18: NCE goes in):
- 049: the native execution; the game's reads of the system tick answered in
  the guest (a trampoline per call site and a routine at 0x10000) — without
  that Sonic Generations ran at 40 fps;
- 050: the kernel's config and shared pages in the guest's RAM;
- 051: system calls that change nothing (an ArbitrateAddress signal nobody
  waits for, a WaitSynchronization already met) answered without leaving the
  guest's run;
- 052: the core option (below);
- 054: gammaosnext's fix for the asynchronous GPU: what a queued transfer
  writes to the guest's RAM is held until the GPU's thread has run it
  (below). A first fix, 053 (the Luigi's Mansion remake without the
  asynchronous GPU), was dropped for it on 2026-12-19, as GammaOS dropped
  its own.

On a kernel without the prctl (1.13's) the recompiler runs as before.

**What it gives** (malisx2, in the game from a save state, measured from 25 s
after its load, cooled below 62 C):
- Super Mario 3D Land with the frame limit off (RetroArch's fast-forward):
  122-125 core frames a second against 116-118 on the recompiler; about five
  of them are 051's (124.7 against 118.1 with `_nce_answer=0`).
- At 60 fps every variant holds a flat 60; RetroArch at 70% of a core with NCE
  against 81% on the recompiler (95% on Arm's driver).
- For 11-14 s after a state is loaded every variant runs at 20-50 fps while
  the code is compiled or mapped again; that is not NCE's.

Checked on the console: Super Mario 3D Land, Sonic Generations, the Luigi's
Mansion remake, Castlevania.

**Castlevania: Lords of Shadow – Mirror of Fate was slower with NCE**
(2026-12-19, the owner's save state, 60 fps limit, malisx2): 15.4 core frames
a second against 20.4 on the recompiler, the GPU at 98-99% in both. The
cause was not NCE's: the game drew two or three of its frames in every
refresh, with either CPU, and 060 ends that (59.5 core frames a second;
"3DS: Castlevania: Mirror of Fate at a quarter of its speed" above). What
was measured before that fix, and read then as the cost of NCE's clock: one
cycle for each instruction it ran (`_nce_ticks_per_kiloinstr`, default
1000), where the recompiler's table charges this game two to three on
average, so the guest's CPU looks faster and the game does more work, the
GPU's too, in each emulated frame:
| run | core frames/s |
|---|---|
| recompiler | 20.4 |
| NCE (as shipped) | 15.4 |
| NCE, `_nce_ticks_per_kiloinstr=2000` | 18.5 |
| NCE, `_nce_ticks_per_kiloinstr=3000` | 19.7 |
| NCE, `_nce_count=0` (host time) | 22.7 |
The holds (054) and the clock reads in the guest change nothing here (15.8
and 15.5). Counting instructions was gammaosnext's choice for Donkey Kong
Country Returns 3D, whose threads wait on each other in loops. With 060
there is no reason left to turn NCE off for this game.

**The option.** Quick Menu → Core Options → CPU → Native CPU Execution (NCE):
Enabled (the default) or Disabled, from the game's next start. For tests the
environment comes first: `sys_gammaos_azahar_nano_nce=0` or `1`, and
`persist_gammaos_azahar_nano_nce=0` turns it off under Enabled (the Linux
build reads GammaOS's properties from the environment, dots as
underscores). The port's other switches, for tests only, are
`sys_gammaos_azahar_nano_nce_clock=0` (the tick through Azahar),
`_nce_answer=0` (051 off), `_nce_count=0`, `_nce_ticks_per_kiloinstr=N` and
`_jit_warm_nce=1`. NCE runs when the log has "native: in-process, the guest
runs on the emulation thread", and the process has maps of the guest's RAM
below 4 GiB and a perf_event file (the instruction counter).

**CP15 barriers.** 32-bit ARM code written for ARMv6/v7 (a game's, or any
armhf program's) uses `MCR p15, 0, Rt, c7, c10, 4/5` and `c7, c5, 4` as its
barriers. The kernel emulated them, and logged each one. The image's
`/etc/sysctl.d/99-cp15-barrier.conf` (from `finishing_touches-rk3562.sh`)
sets `abi.cp15_barrier = 2`, so the A53 runs them itself: gammaosnext
measured 6% with NCE.

**The Luigi's Mansion remake's black screen** (00040000001D1900, 1D1A00,
1D1800, 1D4F00), fixed by 054. Under NCE its screen stayed black, with RetroArch at 17% of a
core and unmapped reads at 0x4-0x48 from PC 0x002CE634 a second after the
start. It is not NCE's bug. gammaosnext traced it on 2026-12-18 to
azahar-nano's asynchronous GPU in mode 3, the default on Mali, where
interrupts are raised at submit:
- The game reads memory whose content depends on how far the GPU's worker
  thread has got in host time.
- When the guest runs ahead of the worker (under NCE, or with GammaOS's JIT
  warm-up), it takes another path and submits a null command list.
- Deterministic file system replies (`deterministic_async_operations`) made
  the good and bad traces identical up to call 39870, and the screen still
  went black.

On the console, 40 s a run:
| run | result |
|---|---|
| NCE, async GPU 3 | black |
| NCE, async GPU 0 | plays (RetroArch at 82-84% of a core) |
| recompiler, async GPU 3 or 0 | plays |

The first fix, 053, set the asynchronous GPU to 0 for these four titles.
054 is gammaosnext's general one (their azahar-gpu-hold.diff and its review
delta; four points of our review went into both trees):
- When a fill, a display transfer or a texture copy whose output is in the
  guest's RAM is queued, its output pages are held: the page table sends
  every access of the guest to them through the slow path, which waits for
  the GPU's thread first. A page is let go once the job that held it has run
  (the queue's jobs are numbered).
- While a page is held, the rasterizer's own changes to its page table entry
  are only recorded, and applied when it is let go.
- A transfer whose output format is above RGBA4 is not held: it runs on the
  emulation thread after a wait, as before.
- The held-page map starts empty with each game (a libretro core loads the
  next game in the same process).
- `sys_gammaos_azahar_nano_gpu_hold=0` turns it off, for tests. The log
  counts it: `gpu holds: N so far (...), P pages held now, W CPU accesses
  waited`.

On the console (nce8-nce10, NCE, malisx2):
| run | result |
|---|---|
| the remake, mode 3 with the holds | plays (RetroArch at 96% of a core; 1024 holds, 211 waits in 30 s) |
| the remake, mode 3, `_gpu_hold=0` | black, the same unmapped reads |
| Super Mario 3D Land, frame limit off, holds on / off | 122.6 / 121.1 core frames/s |
| Sonic Generations, frame limit off, holds on / off | 89.6 / 89.1 |
| nce10 (the series as committed): the remake / Super Mario 3D Land / Sonic Generations | plays (95%) / 119.6 / 89.2 |
GammaOS measured the same (Super Mario 3D Land 61.8 against 60.8, Luigi's
Mansion 2 32.8 against 29.9). Every game keeps mode 3;
`sys_gammaos_azahar_nano_async_gpu=N` still sets another for tests. Since 1.15
the core option Async GPU (`azahar-patch-077`, from ROCKNIX) sets it from the
menu at the next start of a game: Auto (mode 3 here), Enabled (3) or Disabled
(0); the variable, when set, still decides.

**A black remake is not always the GPU's thread: the system region.** With
the 3DS's region set to Japan the European remake (the owner's Russian ROM)
draws nothing after its start. GammaOS showed it black on 2026-12-20, three
runs of three and without a write to the null page, with region Japan left
in the owner's settings; with Auto it starts. The same in this core with
Quick Menu → Core Options → System → 3DS System Region at Japan
(`citra_region_value`): no draw in the 24 s before a state is loaded, where
with Auto the game draws from the fourth second; a state loaded then runs at
59.8, as it carries a started game. Auto is the default and the image does
not set the option, so look at it before the holds when a game stays black.

## Ports: a generic pad was no controller on cards written from 1.13 (2026-11-28) — fixed in 1.14

The stable PortMaster 2026.06.23, which images up to 1.8 and from 1.13 install,
starts SDL's mapping file for a port (`/tmp/gamecontrollerdb.txt`,
`SDL_GAMECONTROLLERCONFIG_FILE`) empty, and `mapper.py` then adds the pads of
`~/.config/emulationstation/es_input.cfg`, which has the console's controls
alone. So in a port SDL knows a pad only from its own built-in mappings, or
when the pad reports `BTN_GAMEPAD` and gets an automatic one. A generic USB pad
does neither (DragonRise's 0079:0006, cheap SNES-style pads, an 8BitDo in
D-input mode): it was no game controller, and with ES's HIDE BUILT-IN GAMEPAD
on AUTO (the default since 1.11), which hides the console's controls while a
pad ES knows is in, the port had no controller at all. The 2026.11 beta that
images 1.9 to 1.12 installed starts the file from PortMaster's whole
`gamecontrollerdb.txt` (about 1800 mappings), the only difference in
`get_controls` between the two. Found by the check of the 1.13 release
(the review's finders, then on the console).

On a card written from the 1.13 image, two virtual pads (uinput) and the
image's SDL asked what a port's `get_controls` leaves it (2026-11-28):

| `get_controls` | HIDE BUILT-IN GAMEPAD | Xbox 360 pad | DragonRise 0079:0006 | the console's controls |
|---|---|---|---|---|
| 2026.06 (cards from 1.13) | AUTO | controller (SDL's own mapping) | not a controller | hidden |
| 2026.06 | NO | controller | not a controller | controller |
| whole database (1.9 to 1.12, and the fix) | AUTO | controller | controller ("USB gamepad") | hidden |
| whole database | NO | controller | controller | controller |

The Xbox 360 pad's buttons are right in all four (A, B, the shoulders: SDL's
built-in mapping or PortMaster's, both label-true). So the pads SDL knows
(Xbox 360 and XInput ones, ShanWan, the PlayStation and Switch pads) were not
touched; the unknown generic ones were.

The fix: `portmaster-e2big.sh` patches 2026.06's `get_controls` to start the
file from the whole database, as 2026.11 does (`control_fulldb`, at boot and
whenever PortMaster rewrites `control.txt`). The E2BIG guards already cut the
exported variable down to `mapper.py`'s lines, as with 2026.11. A card with
the beta has the line already and is left as it is. Tried on copies of
`control.txt` (2026.06 as installed, 2026.06 patched by 1.12's script, the
beta): each gets every part once, a second run changes nothing.

The same commit brings up to date the pad-hiding block that 1.11 and 1.12 put
into a 2026.06 `control.txt`: it lacked `*/PortMaster.sh*` in its case, so on
a card first written from an image up to 1.8 and still on the stable channel,
PortMaster's own menu got the console's controls hidden while a pad was in.
1.13 had changed the block but wrote it only into a file without one.

## DSperate 4.0.2: the picture on its side (2026-11-26) — fixed in 1.13

The owner saw it on the second 1.13 test build: the two DS screens side by
side but turned on their side, in a strip in the middle of the panel.

* **The cause.** DSperate's KMS sink turns the picture itself where SDL
  reports the panel turned. 3.5.0 turned it by `DS_ROTATE` in place of SDL's
  turn, and `nds.sh` set `DS_ROTATE=90` (KNOWN-ISSUES of 1.12: 270 was upside
  down). 4.0 takes SDL's own turn and adds `DS_ROTATE` to it. Its log said
  "SDL reports the 720x1280 panel as 1280x720 (its turn 90); scanning out at
  the panel's size, picture turned 180 here".
* **The fix.** `nds.sh` no longer sets `DS_ROTATE`. The log then says
  "picture turned 90", and the screens fill the panel the right way up, as
  DraStic shows them (seen by the owner and on the webcam). On a TV nothing
  turns, as before.
* The A/B of 4.0.2 (2026-11-25) compared frame rates only. Its screen grab
  already showed the turned picture.

## DSperate: the 3D at 2x by default — in 1.13

DSperate 3.5.0 draws the 3D layer on the GPU at 1, 2 or 4 times the DS's
resolution (`video.gpu3d_scale`, "no finer than the view shows": on the
1280x720 panel 4 is 2); it was at 1 because no ini set it. The owner asked
for 2 by default (2026-11-23) after the measurements: `gpu3d_scale = 2` in
`DSperate/configs/dsperate.ini.rk3562`, and `nds.sh` adds that line to an ini
that has none (as it does `layout`), so a card set up earlier gets it too
and a value set by hand stays.

Measured on battery from the owner's DSperate savestates, 60 s each, the
screens side by side (the states keep their layout), 2D layers unchanged:

| | fps | power | GPU | CPU |
|---|---|---|---|---|
| Diddy Kong Racing DS, the hub, 1x | 59.9 / 59.9 | 2.37 / 2.46 W | 11% | 18-19% |
| the same, 2x | 59.8 / 59.9 | 2.50 / 2.51 W | 20-21% | 16-17% |
| Metroid Prime Hunters (First Hunt), a fight, 1x | 59.8 / 59.8 | 2.40 / 2.45 W | 12% | 18% |
| the same, 2x | 59.9 / 59.9 | 2.57 / 2.57 W | 22% | 19% |

The models come out visibly sharper at 2x (the cap's lettering, the
weapon, the enemies' edges); text and HUDs are 2D and stay as they were.
For the NDS this is the better road than NPU UPSCALE: a real 2x render
beats an upscale of the 1x frame (as for the PSP), and DSperate presents
through its own KMS output, past the Vulkan layer, so the layer could not
upscale it anyway.

## NPU UPSCALE: ragged letters in RetroArch's notifications (2026-12-20) — in 1.14

With NPU UPSCALE on, the letters of RetroArch's notifications ("State
loaded" and the like) and of its FPS counter came out ragged in a 3DS game
on the panel (the owner, 2026-12-19, Super Mario 3D Land), and a longer
notification turned the whole picture into the game's own, not enlarged, for
as long as it showed.

RetroArch draws its widgets at the window's resolution (1280x720) over the
game's picture. The layer gives the network the first pixel of every 3x3
block, so the network got a ninth of each letter and enlarged that; above 1%
of the blocks not one colour the layer showed the whole picture as drawn
instead. A model cannot mend it: retraining on such pairs was tried first, as
the owner asked (22.4 -> 25.1 dB on the letters, still ragged, the game
0.1-0.2 dB worse). The information is not in the frame the network gets.

Now (the AI-SR session's change to `vk-rotate-layer`, seven files; no model
or weights are involved): where the program drew at its own resolution over
the frame, those pixels are shown as the program drew them, and the
network's output everywhere else.
- In place (the 3DS on the panel, `x3:400x240`): a frame with blocks not one
  colour, under the limit, is drawn by a second pipeline (`sr_frame_osd.frag`)
  that takes the program's own pixel wherever the pixel's block or one beside
  it is not one colour. The block test has a third point from a step of 3 up;
  the limit above which the whole picture is shown as drawn is a twelfth of
  the blocks (8000 of 96000) instead of 1%: a line of RetroArch's letters is
  500-1800 blocks, four notifications at once about 7000, RetroArch's menu
  95456.
- Resampled (fit, fill, a TV; the PSP's `x3:480x272:a2:fit`): the decode pass
  marks such blocks in the decoded frame's alpha and `sr_rect_osd.frag` shows
  the program's picture there. The limit stays 1%.
- A frame with no such block goes through the pipelines it always did.
- `DARKOS_NPU_SR_OSD=0` turns it off. With `DARKOS_NPU_SR_STATS=1` one more
  line every 5 s: "presents with the program's own drawing shown: in places
  N, the whole picture M".
- While a notification slides in, its edge can be a frame or two late (the
  marks are the ones of the frame the network saw).

Measured on the console (Super Mario 3D Land, the panel, Mali at 900 MHz, 60
fps in every window, one run each):
| Mali load | before | now |
|---|---|---|
| the game alone | 41.8% | 43.2% (the spread of runs) |
| a notification every 2.5 s | 46.4% | 52.7% |
| RetroArch's FPS counter on | 47.2% | 51.1% |
The notification's box on the screen against what RetroArch drew: 1.4 levels
on average and 0.3-0.5% of the pixels over 8 levels, where it was 7.8 levels
and 10.3%. The owner watched the run: the emulator's text very good, the game
enlarged as before; the cost while a notification shows is accepted
(2026-12-20). Daxter in PPSSPP, started as from ES: 60 fps and Mali 32.3%
against 33.1%, the frames through the old pipelines (PPSSPP drew nothing of
its own over them in the run, its FPS counter did not show with either
layer).

Not checked: a TV (there a notification lies across the frame's edge), and
PPSSPP's own messages over the frame (TODO.md).

## NPU UPSCALE did nothing for the PSP in 1.13 (2026-11-28) — fixed in 1.14

In 1.13's image the PSP's launcher has no NPU part: with NPU UPSCALE ON for
PSP or PSP Minis the game starts as without it, PPSSPP's own picture, no
message. The other systems are not affected (their launchers are the three
RetroArch ones, which the image has as in the tree).

The build installs `ppsspp/ppsspp.sh.rg52mini` as `/usr/local/bin/ppsspp.sh`
when the unit has such a file (`build_ppssppsa.sh`), and the NPU part
(435872a, 88b4def, then 7cbb169) went into `ppsspp/ppsspp.sh`, the other
devices' launcher, which this image never gets. Found on 2026-11-28, after the
release, by looking for each runtime file changed since 1.12 in the 1.13
image: that one alone was not there. The image's `ppsspp.sh` is 1.12's byte
for byte, so the PSP itself runs as in 1.12.

Why every check passed: on the owner's console the launcher with the NPU part
was put in by hand on 2026-11-23, from `ppsspp/ppsspp.sh`, and no update took
it away again. A package carries only what differs between two images, and
`ppsspp.sh` does not differ between 1.12's and 1.13's; the script of the first
test update reasoned "it differs from 1.12, so the package replaces it", which
holds for a file the new image changes and for no other. So the PSP rows of
the NPU checks, on the panel and on a TV, and of every smoke run since then
ran that hand-put file (with `--fullscreen`, where the image's launcher has
`--xres 1280 --yres 720`), and the post-build check compared the RetroArch
launchers, `nds.sh` and `darkos-npusr` with the tree, not `ppsspp.sh`. The
"ld.so warning in every PSP run on a TV" that 7cbb169 answered was that file's
too: the image's launcher preloads nothing.

The fix: the same part in `ppsspp/ppsspp.sh.rg52mini`. A run with the upscale
starts PPSSPP with `--fullscreen`, the screen's own mode, which is what
`darkos-npusr` reckons the picture's size from, on a TV too, and how the part
was tried all along; a run without it starts as before. `ppsspp/ppsspp.sh` is
back to what 1.12 had.

Checked on 2026-11-28 on a card written from the 1.13 image (the owner's new
dual-boot card), each run as ES starts the game (Ape Escape Racing's demo),
the launcher bound over the image's for the run, on the panel:

| launcher | NPU UPSCALE | PPSSPP started with | `DARKOS_NPU_SR` | NPU interrupts in 5 s | fps |
|---|---|---|---|---|---|
| the image's (1.13) | ON | `--xres 1280 --yres 720` | none | 0 | 60.0 |
| fixed | OFF | `--xres 1280 --yres 720` | none | 0 | 59.9 |
| fixed | ON | `--fullscreen --appendconfig=/tmp/darkos-npusr-ppsspp.ini` | `x3:480x272:a2:fit` | 300 | 59.9 |

With PPSSPP alone ended by SIGTERM in the game, as `killer_daemon` ends it on
the hotkey, the launcher went on: `darkos-npusr`'s record gone,
`ppsspp.ini.sdl` with the owner's keys again (2x render, no integer scale;
only the run count and the recent list differ, as after any game), the game's
own `<ID>_ppsspp.ini` as it was. A record left by a run killed whole (the
test harness stops the launcher with the game) was cleared by
`darkos-npusr restore`, the ini files as saved before. On stubs the part
starts PPSSPP with the right arguments in each case (off, on, the helper
answering one line or refusing, no helper, a record left over). Not run: on a
TV (the part is the one tried there on 2026-11-25, from the other file), PSP
Minis.

What it leaves to do: a check after a test update that the console's system
files are the image's (TODO.md, "For 1.14"), so a file put in by hand cannot
stand in for one the image lacks.

## NPU UPSCALE: what the review of 1.13 found in its native code (2026-11-28) — fixed in 1.14

The review of 1.13 read `npusr-gles/npusr_gles.c`, the layer's NPU part and
the kernel's `rknpu` change whole. Nothing crashed or hung in normal play;
what it found shows on a TV, in screens of sizes the models do not know, and
when the NPU or the GPU fails. The owner: fix it for 1.14.

The GLES library (PS1 and the 16-bit consoles in RetroArch's `gl`):

- A viewport of the whole window is never taken for the frame. On a 1080p TV
  1920x1080 is 3 x 640x360, so RetroArch's menu or a notice drawn last made
  the frame "640x360": no upscale for that frame, and a size without a model
  kept one of the six places in the engine table for the session (now ten).
- A frame-sized viewport of a size the models do not know (PS1's 512 or 640
  wide, PAL's 256 lines, a hi-res SNES frame) is shown as the program drew it.
  The last 3x rectangle stood in for it however old, and a dark screen with a
  little text passed the 1% count of non-flat blocks, enlarged from the wrong
  rectangle.
- On a TV a 640x480 frame scaled x2 has the viewport of a 320x240 one scaled
  x4 (1280x960). The count read each block at its centre and one pixel to the
  right: in an x2 frame both pixels are one source pixel, so it never saw
  detail and the NPU enlarged every other pixel. A block of an even scale now
  takes its left neighbour, which an x2 frame's pixel boundary separates.
- The NPU's picture is shown only while it is at most five frames old: after a
  size change the other size's old picture does not come back, and an NPU that
  stops answering gives the program's own picture back instead of a frozen
  upscaled one.
- The symbols are looked up once, not on every swap until the geometry is
  found.

The Vulkan layer (3DS, PSP):

- The same age limit (five presents).
- A slot whose prep is not finished in a second stays busy until its fence
  signals: it was released, and the next present could reset a fence still in
  flight and overwrite the input under the GPU.
- After a failed `QueueSubmit` the fences reset for it are signalled by empty
  submissions: the next present of that image, and the swapchain's
  destruction, waited for them for ever.
- At `vkDestroyDevice` an NPU thread that does not stop within 2 s stays on
  the exit list (exit() still waits for it before librknnrt's destructors), and
  the layer is linked `-z nodelete`, so the thread never runs in unloaded code.
- `DARKOS_NPU_SR` has to name a frame size (`:<W>x<H>`) before the layer takes
  a TV's surface: the GLES library's `x3:auto` did, for a pass that upscaled
  nothing.

The kernel (`kernel_rk3562` 3845295e6): the task object of a submit has to be
one of the caller's own GEM objects, looked up and referenced under the handle
table's lock (a freed or foreign one: -EINVAL, "invalid task object"); and
`rknpu_job_abort` waits for the interrupt handler (`synchronize_irq`) and
then takes the core off the job before freeing it ("A timed-out NPU job hung
the console", in the next section).

Checked on 2026-11-28 on a card written from the 1.13 image, the fixed
libraries bound over the image's and the fixed module loaded first after a
boot: `npusr/tests/npu_stale_test.c` got both its submits refused (an address
that is no object of the caller, an object freed just before; the module as
shipped crashed on such a submit); 3DS, PSP, PS1 in `retroarch32`, Mega Drive
and SwanStation with NPU UPSCALE at 60 fps, the NPU at 600 MHz and as fast as
before (3DS 7.9 ms a job, PS1 6.5, PSP 10.7), "too old" 0, nothing in the
kernel log; Mega Drive and 3DS without it at 60 fps, the NPU idle. Not run: a
TV (the geometry changes are for it), an NPU job that times out, a failed
submit.

## NPU UPSCALE: the 3DS, the PSP, PS1 and the 16-bit consoles enlarged on the NPU — in 1.13

The RK3562 has a 1 TOPS NPU that nothing used: the vendor's firmware and
every image up to 1.12 kept it off. NPU UPSCALE lets it enlarge an
emulator's native frame with a small super-resolution network in place of
the nearest-neighbour enlargement: the 3DS's top screen x3 (400x240 to
1200x720), the PSP as big as PPSSPP's own settings make its picture (x3 to
1440x816, brought down to 1271x720: the screen's height, the PSP's shape;
x2 to 960x544 with integer scale), each with a network of dArkOS's own
trained to give what ESPCN gives, faster on the NPU. Worked out by a separate
session (AI-SR, 2026-11-22/23); the owner asked for it in 1.13 for both
systems, off by default, and on 2026-11-24 for PS1 as well, then for Mega
Drive and the other systems the same models fit (the owner wants to see the
result; in some games the cartoon look may even be a plus) (below).

**Where it is on** (master, 2026-11-24), each with the option ON for its
system, on the console's screen and, since 2026-11-25, on a TV over HDMI
("On a TV", below):

| System (ES) | Emulator | Core | What is enlarged |
|---|---|---|---|
| 3DS (3ds, n3ds) | `retroarch` (64-bit) | Azahar | the top screen 400x240 x3; the one-screen layout for the run |
| PSP (ppsspp, pspminis) | PPSSPP standalone (`ppsspp.sh`) | — | 480x272 x3, brought down to the screen's height (x2 with integer scale); PPSSPP's 2x render set to 1x for the run |
| PS1 (psx) | `retroarch32` | pcsx_rearmed, pcsx_rearmed_rumble | x3 for 256, 320 and 368 wide by 224 and 240; RetroArch's square pixel for the run (until 2026-11-24 its 4:3: only 320x240 got x3) |
| PS1 (psx) | `retroarch` and `retroarch-next` (64-bit) | DuckStation, SwanStation | the same; square pixels by the cores' `PAR 1:1` for the run |
| Mega Drive, Sega CD, 32X (megadrive, megadrivejp, genesis, segacd, megacd, megacdjp, sega32x, sega32xjp, sega32xna) | whichever RetroArch ES starts | Genesis Plus GX (and EX), PicoDrive | 320x224 and 256x224 (a mode change in the game followed) x3; RetroArch's square pixel for the run |
| SNES (snes, sfc, snesna, snes-hacks) | the same | Snes9x (2002, 2005, 2010, current), ChimeraSNES, Beetle Supafaust | 256x224 x3 (hi-res 512-wide frames as drawn); square pixel |
| NES (nes, famicom, famicom disk system) | the same | Nestopia, FCEUmm, QuickNES | 256x224 (the overscan cropped, Nestopia's default) or 256x240 x3; square pixel |
| PC Engine (pcengine, pcenginecd, turbografx16, tg16, turbografxcd, tg-cd, supergrafx) | the same | Beetle PCE Fast, Beetle SuperGrafx | 256x240 and 256x224 x3 (wider modes as drawn); square pixel |
| Neo Geo (neogeo, neogeocd, neogeocdjp) | the same | FinalBurn Neo, Geolith, NeoCD | 304x224 (the visible area FBNeo gives) x3, its own model; square pixel (Geolith and NeoCD not tried: Geolith takes `.neo` files, the card has MAME zips) |

Not there: PPSSPP as a RetroArch core (with RetroArch's `gl` its picture
goes past the Vulkan layer; the launcher asks only for Azahar) and the
standalone-2021 (probably on Vulkan already, but its branch of `ppsspp.sh`
has no NPU part, and it takes no `--appendconfig` and keeps its layout under
other keys than 1.20); 3DS in `retroarch-next` (ES does not offer it there); PS1's
hi-res modes (512 and 640 wide) and PAL's 256 and 288 lines (x3 does not fit
on 720 lines: shown at x1, as drawn); N64 and Saturn (N64 looks better
rendered at 960x720 by its core, Saturn loses frames: the owner's choice);
systems whose frame no model fits (Master System and SG-1000 256x192, Game
Boy, GBA, Game Gear, Lynx, CPS1-3 384x224 and most arcade boards: the
option is not offered for them). RetroArch's and PPSSPP's menus are shown as
drawn.

**How it is put together.**
- *ES*: EMULATOR SETTINGS has NPU UPSCALE (OFF, ON) for the systems
  `/etc/darkos/npusr.conf` names (3ds, n3ds, ppsspp, pspminis; psx and the
  16-bit consoles' systems, below), kept as
  `<system>.npusr`; a game is launched with `DARKOS_NPU_UPSCALE=on` when it
  is ON (es-0011).
- *The launchers*: `retroarch` (for the Azahar core) and `ppsspp.sh` (PPSSPP
  standalone; for PS1 and the 16-bit consoles `retroarch32`, `retroarch` and
  `retroarch-next` through `libnpusr_gles.so`, below) ask `darkos-npusr` (`npusr/`), which loads the NPU's driver,
  caps the NPU at 600 MHz (both models keep up there; at 1 GHz the console
  was 15 C warmer within 1.5 minutes) and gives the emulator what the upscale
  needs for this run: RetroArch gets an `--appendconfig` (Vulkan, integer
  scale, no smoothing, shader or overlay), Azahar its core options (the top
  screen alone at its native resolution, Vulkan), PPSSPP an `--appendconfig`
  (Vulkan, 1x, nearest, integer scale, centred: 960x544). Then the launcher
  sets `DARKOS_NPU_SR` for the layer: `x3:400x240` for the 3DS; for the PSP
  what `darkos-npusr` prints after the config, from PPSSPP's own layout in
  `ppsspp.ini` — `x3:480x272:a2:fit` (the x3 model over PPSSPP's 2x, into
  the largest rectangle of the PSP's shape), `:fill` with its Stretch on,
  `x2:480x272` (in place) with its Integer scale on. x3 brought down to the
  screen is sharper than x2 brought up (the AI-SR session, Super Mario 3D
  Land in the same geometry against an honest 3x render brought down by
  area: 32.9 dB against 32.5, bicubic 32.1; x2 also shows grain on white
  letters), at 11.0 ms on the NPU against 7.65.
- *What it changes it puts back*: Azahar's core options, and the keys of an
  override of the core that would undo it, are set in their files; PPSSPP
  writes what `--appendconfig` gives it into `ppsspp.ini` and into a game's
  own `<ID>_ppsspp.ini`. `darkos-npusr` keeps the earlier lines in
  `~/.config/darkos-npusr/restore.json` and puts them back after the
  emulator; a record left over from a power-off in a game is put back at the
  next launch of either launcher.
- *The layer*: VK_LAYER_DARKOS_rotate (`vk-rotate-layer/npusr.inc.c` and its
  `sr_*` shaders) does the work only when
  `DARKOS_NPU_SR` is set. At each present a compute pass takes every S-th
  pixel of the area from the program's frame and writes the NPU's input (the
  luma, in the NPU's own NC1HWC2 int8 layout) and the colour into one of
  three slots; a worker thread runs the NPU on it; the rotate pass builds the
  panel's pixels inside the area from the latest finished NPU output (luma)
  and the colour. Present never waits for the NPU, so the upscaled picture
  can be a frame behind. The NPU allocates the buffers and Vulkan imports
  them as dma-bufs (Mali's Vulkan cannot export its own). Without the
  variable the layer is as before and loads none of this.
- *Over the game*: what RetroArch or PPSSPP draws at the panel's resolution
  over the frame — a menu, PPSSPP's pause screen — would be sampled every
  S-th pixel and come out unreadable. The prep pass counts the S x S blocks
  that are not one colour (a nearest-enlarged frame never has one), and the
  layer picks the pass once a frame on the CPU from the count of the slot it
  shows: above 1% of the native pixels the picture as the program drew it —
  a full menu (PPSSPP's pause screen 7135 of 130560, RetroArch's quick menu
  70912 of 96000; a game 0) looks as without NPU UPSCALE, the game under it
  not upscaled, and a frame that is not the native one enlarged as expected
  (Azahar's large-and-small layout switched in the game) shows without the
  upscale instead of with the wrong one — else the upscale. A notification
  over the frame stays under 1% and is upscaled with it, a little smeared
  (the owner, 2026-11-23: it read badly either way); with the frame fit,
  anything not black in the bars it covers is shown as drawn (PPSSPP's
  notifications at the top). Until 2026-11-23 each pixel of the panel
  checked its block and read the count: the AI-SR session measured that at
  about 12 points of Mali on Super Mario 3D Land (82% with the upscale, 70%
  without the check, 50.5% without the upscale). Decided once a frame
  (91366fe), the same series, two rounds, slot 9 on battery: 50.4/50.5% and
  2.89/2.87 W without the upscale, 70.4/70.8% and 3.57/3.53 W with it (a
  build with no check at all 69.9/70.2%, 3.59/3.53 W): the check costs
  nothing now, the upscale 20 points of Mali instead of 32. The compose
  pass's model values as specialization constants (ae44ec2: the divisions
  by B become multiplies; colour in mediump): 66.9/67.0% against 50.3/50.8%
  without the upscale (on the charger, so no power figure), 16.5 points. The prep pass compares one
  pixel of each block with its first, (S-1, S-2) — odd, so RGUI's one-pixel
  dither shows (with a step of 2 the far corner too) — and adds the count
  up by subgroup, one atomic for 8 blocks (libmali's advice); all S x S of
  them had taken Mali from 70% to 85%.
- *Three kinds of model*, told apart by the model's input: ESPCN "row5" (5
  luma channels in the NPU's NC1HWC2 layout, one cell a native pixel),
  "space-to-depth" (4 channels, a 2x2 cell of native pixels, NHWC, its
  output (2S)^2 channels; the models in the image) and "cells" (KxK native
  pixels in NC1HWC2, K*K <= 16, for a scale that is not whole, as 8/3 from
  3x3 cells: for a PSP model from 480x270 straight to 1280x720 the AI-SR
  session is training), with a prep pass each (`sr_prep.comp`; `sr_nat.vert`
  and `sr_nat.frag` with `sr_nin_s2d.comp`, "Cheaper passes" under "On a TV";
  `sr_prep_cell.comp`). At 600 MHz
  (the AI-SR session's srbench) ESPCN x3 takes 13.1 ms on the NPU, ESPCN x2
  18.0; space-to-depth at 32 channels 6.3 ms for x3 with 5 blocks and 0.8 ms
  more a block (the 3DS's has 7: 8.3 ms in the game; the same on the PSP's
  480x272 10.6, 11.0 in the game), 7.4 for the PSP's x2 with 5. 40 or 48
  channels take 14.7 ms (the NPU works in groups of 16
  channels), so depth, not width, is where such a model grows.
- *Kernel* (kernel_rk3562 7001704): `vdd_npu` (a PWM DC-DC on `pwm6`),
  `rknpu` and its IOMMU on; rknpu a module. The image blacklists it
  (`/etc/modprobe.d/dArkOS-rknpu.conf`); `darkos-npusr` loads it with
  modprobe, so a console that never turns NPU UPSCALE on never powers the
  NPU.
- *A timed-out NPU job hung the console* (kernel_rk3562 c0c1473): the AI-SR
  session's GLES experiment (2026-11-24, a library that left its NPU
  thread in `rknn_run` while the program exited) got three "failed to wait
  job ... timeout" with soft resets, then "refcount_t: addition on 0;
  use-after-free" in `rknpu_submit_ioctl`, a NULL dereference in
  `rknpu_job_subcore_commit`, and soft lockups until a power cycle
  (ramoops kept it: systemd-pstore moves it to `/var/lib/systemd/pstore/`).
  rknpu 0.9.8 marks a job `irq_entry` on every interrupt and left it set on
  the "invalid irq status" path; a timeout's `rknpu_job_abort()` then freed
  the job while the core still pointed at it (or while it was still
  queued), and the next submit committed freed memory. Fixed in the driver;
  tested with a build that drops completion interrupts on request: three
  timeouts, a soft reset each, the upscale going on at 60 a second. The
  layer also stops its NPU thread at `exit()` before librknnrt's
  destructors (an `atexit()` registered after loading it), for a program
  that never calls `vkDestroyDevice`. A side finding: after `rmmod rknpu`
  and a reload its governor keeps the NPU at 300 MHz (the module stays
  loaded in normal use).
  **The review of 2026-11-28 doubts that c0c1473 closed the path of that
  crash** (read, not run). The trace fits a stale `task_obj_addr`: the
  driver takes the raw kernel pointer of the task buffer from the ioctl and
  takes a reference without checking that the object is alive
  (`rknpu_job_alloc`), so a submit after the program's buffers were freed
  gives "refcount_t: addition on 0" and then a NULL `kv_addr` in
  `rknpu_job_subcore_commit_pc`. Until 1.14 what kept that path shut was our
  libraries stopping their NPU thread before librknnrt frees anything
  (`npu_stop`, the layer's `atexit()`). And the `irq_entry` reset leaves a
  window: between the handler's two takes of `irq_lock` an abort still sees
  the job marked and frees it while the core keeps pointing at it. Both
  fixed in kernel_rk3562 3845295e6 for 1.14 ("NPU UPSCALE: what the review of
  1.13 found in its native code", above).
- *The runtime and the models*: Rockchip's `librknnrt.so` 2.5.0, fetched by
  `build_npusr.sh` from rknn-toolkit2's release and checked by sha256 (its
  license allows distribution with applications for Rockchip's chips and
  asks that its notices be kept: `/usr/share/doc/librknnrt/LICENSE`,
  `/usr/share/doc/darkos-npusr/NOTICE`); the models in
  `/usr/share/darkos/npusr/`, INT8, named `espcn_x<S>_<W>x<H>.rknn` for the
  layer and `x3_<W>x<H>.rknn` for libnpusr_gles.so: `espcn_x3_400x240.rknn`
  (the 3DS), `espcn_x3_480x272.rknn` (the PSP), `espcn_x2_480x272.rknn` (the
  PSP with integer scale) and seven `x3_<W>x<H>.rknn` (PS1 and the 16-bit
  consoles); `espcn_x4_400x240.rknn` (the 3DS on a 1080p TV) is in
  `npusr/models/` only ("The whole screen", below). Since 2026-11-25 (the
  owner's word) every x3 model and the x4 are networks the AI-SR session
  trained with no teacher on true high-resolution targets:
  the input a point sample of a larger picture (as a game draws it, no
  anti-aliasing), the target that picture averaged down; the pictures are
  drawn shapes and text, 224 screenshots of free games (each file's game,
  licence and source in `npusr/models/gt/freeshots-manifest.json`), frames of
  the owner's games and scikit-image's sample photographs. One x3 network for
  every size; the x4 has two blocks more. The PSP's x2 is of the same kind
  since 2026-12-19 (the owner's word), with a fixed bicubic branch added to
  its output (`s2d_gt.py --anchor`; 5 blocks) and true 2x targets; until then
  it was trained by `npusr/models/s2d_distill.py` with ESPCN (TF-ESPCN, Apache
  2.0) as the teacher (`s2d_x2_v7.pt`, kept, not installed). Against an honest
  2x render of Super Mario 3D Land (the scene never trained on, INT8): 32.51 dB
  against the old x2's 31.22 and bicubic's 30.83; the NPU takes 8.2 ms instead
  of 7.4 (480x272 at 600 MHz). Nothing installed descends from ESPCN any more.
  No network in the image started from another network's weights or
  saw an image dataset (a first try started from weights taken out of another
  device's firmware and saw BSDS300, which is for non-commercial research
  only; it was dropped). `s2d_rknn.py` makes each .rknn from the weights kept
  beside it (`x3_b7_gtr_last.pt`, `x4_b9_gtr_last.pt`, `x2_a5_q_last.pt`) byte for
  byte; the owner's game frames (training and calibration) are not in the
  sources, the calibration frames' sha256 are
  (`npusr/models/gt/calib-mix.SHA256SUMS`), and `npusr/models/gt/` has the
  scripts that fetch the screenshots, build the data and train (npusr/NOTICE).
  `make_espcn.py` still makes ESPCN itself for the NPU. Against an honest
  render of Super Mario 3D Land (toolkit simulator, INT8; x3: 3x of three
  scenes, one never trained on; x4: 4x grabbed on the TV, 8 frames):

  | | x3 | x4 |
  |---|---|---|
  | the models since 2026-11-25 | 31.56 dB | 30.97 dB |
  | the x3 before them (ESPCN-distilled; for x4 stretched bilinearly) | 31.16 dB | 30.71 dB |
  | bicubic | 30.57 dB | 30.08 dB |

  The x2 against an honest 2x: 30.60 dB (ESPCN 30.69, bicubic 30.38). By eye
  the new x3 keeps edges and text clearly sharper than the one before it. On
  the console's NPU every model gives what the float network does within
  43.6-46.0 dB (x3) and 42.8-44.6 dB (x4), as in the simulator.

**Where it does nothing** (the game runs as with NPU UPSCALE off):
PSP on the RetroArch core or on standalone-2021; no NPU, model or runtime
(until 2026-11-25 also with HDMI connected). A RetroArch
override that sets one of its keys is set to the upscale's value for the run
and put back; a game's own Azahar options file is handled the same way.

**Limits.** The 3DS is upscaled only in a layout that shows one screen: the
game starts with the top screen alone (a game that needs the touch screen
wants NPU UPSCALE off), and a layout of two screens switched to in the game
(large and small, side by side) shows without the upscale. The release notes
must say so (the owner, 2026-11-23). The upscaled picture can trail the game
by a frame. PPSSPP on the RG52 renders at 2x by default
(`ppsspp.ini.sdl.rg52mini`, 7b3ea5c), and NPU UPSCALE runs it at 1x for the
game: a real 2x render has more of the 3D picture's detail (Daxter's fur;
against an honest render, Super Mario 3D Land in the same geometry, the AI-SR
session: 2x brought up 36.6 dB, the upscale 32.9, bicubic 32.0), the upscale
cleaner edges and sharper 2D text. Nor does it save the battery: Daxter in a
level from the owner's savestate, 2 minutes each on battery, 2.62 W, GPU 28%,
60 C at 2x against 3.61 W, GPU 66%, 74 C with the upscale (its GPU passes
cost more than PPSSPP's 2x). For the PSP it is for games too heavy for 2x.

**Checked on the owner's console (revision B), 2026-11-23**, kernel 7001704,
the layer, `darkos-npusr` and the launchers as in master, ES with es-0011:
- Boot: rknpu not loaded (the blacklist), `vdd_npu` off; `modprobe` loads
  it, `card1`/`renderD129` appear after `card0`.
- Super Mario 3D Land, started as ES starts it: SR region 1200x720 at
  (40,0), 59.8-60 fps, the NPU on every frame (8.3 ms at 600 MHz with the
  space-to-depth model; ESPCN x3 before it 13.6 ms), CPU 21% of four
  cores; RetroArch's quick menu over it exactly as RetroArch draws it, the
  upscale back when it closes.
- Daxter (PSP), PPSSPP standalone through `ppsspp.sh`, the owner's PPSSPP
  layout (neither integer scale nor stretch): x3 fit, 1271x720 at (4,0) from
  the 960x544 at (160,88), 60 fps, the NPU on every frame (11.0 ms at 600
  MHz), CPU 14%, 74 C; PPSSPP's pause screen exactly as PPSSPP draws it,
  the game full-screen again after it. Before it, x2 in place: 59.95 fps,
  7.65 ms (ESPCN x2 before that 15.1 ms with the clock held at 800 MHz).
- Put back: Azahar's options set by hand to 2x and the default layout
  were 1x and single screen in the run, a record left when the run was killed
  with its launcher, and 2x and the default layout again at the next launch
  (with NPU UPSCALE off, which loaded none of the upscale). PPSSPP:
  `ppsspp.ini.sdl` after the run differs from before only in PPSSPP's own
  `RunCount`; the game's own ini and `controls.ini` unchanged.
- From ES: NPU UPSCALE in EMULATOR SETTINGS of "Nintendo 3DS (n3ds)", ON,
  kept as `n3ds.npusr`; the game then started with `DARKOS_NPU_UPSCALE=on`
  and the upscale. This ES keeps a change made in a settings menu only when
  the menu is left with B (BACK): START (CLOSE) closes every menu and drops
  it, for this option as for every other one (upstream's
  `GuiSettings::input`).
- Memory, 40 s into each game with the page cache dropped: NPU UPSCALE
  takes 11 MB of MemAvailable for Super Mario 3D Land (848 against 837 MB;
  RetroArch's PSS 14 MB more: the NPU's buffers mapped 7 MB, librknnrt
  4.6 MB, dma-bufs 21 MB against 10) and 10 MB for Daxter (1422 against
  1412; PPSSPP's PSS 16 MB more, partly made up by its 1x render in place
  of the owner's 2x).
- 80-81 C after a few minutes of either game on the charger with ESPCN for
  both (the PSP's at 800 MHz); Daxter with the space-to-depth model at 600
  MHz 66 C after 2 minutes.
- On battery (2026-11-23, 89-100%), 4 minutes of each game's title screen
  from 60 C or less, the battery's current times its voltage (the 3DS on
  ESPCN x3 then):

  | | power | temperature | fps |
  |---|---|---|---|
  | ES's menu | 1.98 W | | |
  | Super Mario 3D Land, the owner's settings (Azahar's override: Vulkan, no shader preset; 1x) | 2.52 W | 67-69 C | 59.9 |
  | the same, NPU UPSCALE | 3.46 W | 77-79 C | 60.0 |
  | Daxter, the owner's settings (PPSSPP 2x) | 2.61 W | 62-64 C | 60.0 |
  | the same, NPU UPSCALE | 3.06 W | 70-72 C | 59.9 |

  So about 1 W and 10 C more for the 3DS, 0.45 W and 8 C for the PSP. The
  3DS's is the upscale's own: RetroArch is on Vulkan either way (the
  owner's `retroarch.cfg` says gl, his Azahar override vulkan).
- Against a shader, by the AI-SR session the same day: Super Mario 3D Land
  in a level (savestate), 1200x720, on battery, two rounds the second in
  reverse order, 2 x 20 s after 40 s each:

  | | fps | Mali | power | temperature | RetroArch's thread |
  |---|---|---|---|---|---|
  | the owner's settings | 60 | 50% | 2.94 W | 67-70 C | 44-45% |
  | nearest x3 (RetroArch, Vulkan) | 60 | 50% | 2.95 W | 69 C | 44-45% |
  | bicubic, one pass (`bicubic.slangp`) | 47.8 | 91% | 3.38 W | 71-72 C | 37% |
  | bicubic, two passes (`bicubic-fast.slangp`) | 60 | 84% | 3.43 W | 69-74 C | 46-47% |
  | NPU UPSCALE (ESPCN x3, 14.0 ms) | 60 | 79% | 3.89 W | 76-79 C | 48-49% |
  | NPU UPSCALE (the space-to-depth x3 in the image, 8.3 ms) | 60 | 76% | 3.67 W | 75-77 C | 46% |

  NPU UPSCALE with ESPCN costs 0.95 W over the owner's settings, as on the
  title screen; about half of it is the NPU itself (the two-pass bicubic
  keeps Mali busier and draws 0.45 W less), and the layer's work on the CPU
  4 points of RetroArch's thread here (16 on the title screen above, where
  the game itself does little). The space-to-depth model takes 0.2 W and
  2 C off that (the same series, ESPCN 3.87 W in it).

**PS1 (the owner, 2026-11-24: of the GLES emulators, PS1 only; the same day
the 16-bit consoles too, "The 16-bit consoles" below).** The
32-bit RetroArch draws with GLES and goes out through libgo2 and RGA, past
the Vulkan layer (and so does the 64-bit one with `gl`, the image's
default), so the AI-SR session wrote the same upscale as a library
preloaded into it: `libnpusr_gles.so` (`npusr-gles/`, its README has how it
works). Compared on the console the same day: PS1 on pcsx_rearmed gains
(textures and dithering smoothed, 2D games most; pcsx_rearmed's own
enhanced resolution sharpens only the 3D geometry, costs its GPU thread
7 -> 25% of a core and does nothing for 2D); N64 looks better rendered at
960x720 by the core itself; Saturn (yabasanshiro) loses frames. So:
- `psx` is in `npusr.conf`. `retroarch32` for the cores `pcsx_rearmed` and
  `pcsx_rearmed_rumble`, and `retroarch` (64-bit) and `retroarch-next`
  (RetroArch from master, ES's third choice for PS1) for `duckstation` and
  `swanstation` (the owner asked for those too, 2026-11-24; the image runs
  both with their software renderer, so their frame goes out through
  RetroArch's gl like pcsx_rearmed's), ask `darkos-npusr ps1 <config dir>
  <core> <game>` (since the 16-bit consoles `gles`, `ps1` kept as its other
  name; the three launchers ask it for any core, and it answers status 1 at
  once for a core not in its `GLES_CORES`): the NPU up, the core's own higher resolution off for the
  run where it is set (pcsx_rearmed's enhanced resolution, DuckStation's and
  SwanStation's resolution scale; the upscale needs the native frame), for
  DuckStation and SwanStation their aspect `PAR 1:1` (below), all put back
  after; and an `--appendconfig` (gl, integer scale, no smoothing, shader or
  overlay). The launcher then preloads the library (armhf or aarch64, as
  that RetroArch is) with `DARKOS_NPU_SR=x3:auto` and the model path
  `/usr/share/darkos/npusr/x3_{W}x{H}.rknn`: the frame's size is taken from
  RetroArch's viewport (exactly 3W x 3H), one model a size — 256, 320 and
  368 wide by 240 and by 224 (512 and 640 wide, PAL's 256 and 288 lines do
  not fit x3 on 720 lines and are shown as without the upscale, at x1 by
  the integer scale).
- *Which frames get exactly x3.* RetroArch 1.22's integer scale sizes the
  picture from the core's aspect ratio: a 4:3 core's 224-line frame, 320 or
  256 wide, becomes 897x672 (seen on the console with DuckStation set to 4:3,
  2026-11-24), no multiple of 3, so no upscale. pcsx_rearmed reports 4:3
  whatever its width (`retro_get_system_av_info` in its `libretro.c`): of its
  frames only 320x240 is enlarged; 256x240 and 368x240 come out 960x720 too,
  where the library takes them for 320x240, finds the blocks not one colour
  and shows them as drawn (the NPU working on them in vain, as in the
  hi-res mode below; by that rule, not seen on the console), and 224-line
  ones 897x672 without it. DuckStation and SwanStation have `PAR 1:1`,
  which makes their aspect their frame's: every size above gets exactly x3,
  with square pixels — 320x240 is 4:3 as before, DuckStation's default
  overscan crop (320x224 for an NTSC game) 960x672, 7% wider than 4:3, 256
  wide narrower than 4:3 (768x672), 368 wider. pcsx_rearmed gets square
  pixels as well since 2026-11-24 (RetroArch's `aspect_ratio_index` 21 in its
  append; the owner, of the Mega Drive's: a little wider than 4:3 is fine),
  and so every size above, as the 16-bit consoles' cores do (below).
- The models are the 3DS's network made for each size (npusr/NOTICE); the
  32-bit librknnrt 2.5.0 comes from the same release as the 64-bit one,
  checked by sha256 in `build_npusr.sh`, which builds the library in the
  armhf chroot (its EGL and GLES headers unpacked, not installed, so that
  libglvnd stays off the chroot's libmali links) and in the aarch64 one (its
  headers installed with the deps).
- Measured by the AI-SR session (retroarch32 + pcsx_rearmed, NPU at 600
  MHz): Double Dragon 60 fps, Mali 3.8 -> 24%; Hover Racing (PAL, 320x240)
  50 fps, Mali 4.9 -> 24%; the NPU 6.0-6.5 ms a frame, the hook 1.5-1.8 ms
  of CPU a frame. As for the 3DS, a menu or text over the frame (more than
  1% of the 3x3 blocks not one colour) shows as drawn.
- A hi-res interlaced mode (640x480, 512x480) is shown at x1 without the
  upscale, but the NPU keeps working on the last x3 area (~5 points of
  Mali) while it lasts (`npusr-gles/README.md`). The owner, 2026-11-24: not
  to be fixed; for such a game NPU UPSCALE is turned off.
- Checked on the owner's console, 2026-11-24 (1.12 with the NPU UPSCALE
  files of master installed by hand; the library built as `build_npusr.sh`
  builds it, in a trixie armhf chroot with gcc 14 where the image's
  Arkbuild32 has gcc 12), each game started as ES starts it with
  `DARKOS_NPU_UPSCALE=on` (retroarch32, pcsx_rearmed_rumble, the owner's
  settings: no integer scale, a shader and an overlay on, which the append
  turns off for the run):
  - Double Dragon: 320x240 enlarged to 960x720 at (160,0), 60 fps, the NPU
    on every frame (6.4-6.5 ms at 600 MHz), the hook 1.4-1.5 ms of CPU a
    frame, GPU load 22% (3% without the upscale).
  - Hover Racing (PAL): 50 fps, the same 320x240, 6.6 ms.
  - Final Fantasy IX (a Russian translation of the NTSC disc): 320x240, 50
    fps with the upscale and without it (flips counted: 50.3 both) —
    pcsx_rearmed's region detection takes it for PAL; nothing to do with
    the upscale. CPU 11% of four cores with it, 6% without.
  - RetroArch's quick menu (Home+X): shown exactly as RetroArch draws it
    (183 of 300 frames counted as "menu" in the first 5 s, then all), the
    upscale back when it closes.
  - After each run: the record put back, the owner's `retroarch32` files
    (retroarch.cfg, the core options) unchanged by sha256, and the library's
    "exit: NPU work stopped".
  - A screen grab of the 32-bit RetroArch (kmsgrab of the plane RGA writes)
    often shows a black band or a slanted tear across the picture, with the
    upscale and without it alike; the camera shows the screen whole. The
    grab catches RGA's rotation half-way: not a fault of the picture.
- DuckStation and SwanStation, checked on the owner's console the same day
  (the aarch64 library built as `build_npusr.sh` builds it, in a copy of
  Arkbuild after the deps: gcc 12.4; `retroarch`, `retroarch32` and
  `darkos-npusr` as in master; each game started as ES starts it with
  `DARKOS_NPU_UPSCALE=on` and left with Home+Start, as a player leaves it):
  - Double Dragon on DuckStation: 320x224 enlarged to 960x672 at (160,24),
    60 fps, the NPU on every frame (4.8-5.8 ms at 600 MHz), the hook 1.0-1.3
    ms of CPU a frame, GPU load 21-24% (3% without the upscale), RetroArch
    52-57% of a core (43% without). The BIOS logo before it, 256x224, to
    768x672 with its own model; the game's 640x448 intro at x1 without the
    upscale (the hi-res mode above). RetroArch's quick menu shown as drawn
    (counted as "menu"); grabs of the 64-bit RetroArch show the same moving
    tear as above.
  - Hover Racing on DuckStation: the PAL BIOS logo at 50 fps (256x224), then
    the game in 320x224 at 60 fps — DuckStation follows the 60 Hz mode the
    game sets (pcsx_rearmed keeps the PAL disc at 50) — 5.1-5.9 ms.
  - Double Dragon on SwanStation: 320x240 (its default crop is the game's
    borders) to 960x720 at (160,0), 60 fps, 6.4-6.5 ms, GPU 21%.
  - Double Dragon on pcsx_rearmed again, with the launchers changed: as
    before (60 fps, 6.5 ms, 320x240).
  - After each run left with Home+Start: no record left, the core options
    as before the run (the added `PAR 1:1` gone), "eglTerminate: NPU work
    stopped". RetroArch writes every option of a core into
    `retroarch-core-options.cfg` the first time it runs that core (with
    their defaults; here the first DuckStation and SwanStation runs on that
    console): with or without the upscale, not its doing. A run killed with
    its launcher (`estest.sh stop`) left its record, put back by the next
    launch, as for the 3DS.
- `retroarch-next`, the same day (the owner played PS1 in it and asked for
  the upscale there too). Its `retroarch.cfg` is a copy of the release's, so
  its core options are its own (`~/.config/retroarch-next/`) but the cores'
  overrides and own options are the release's (`rgui_config_directory` =
  `~/.config/retroarch/config`): `darkos-npusr` takes that directory from
  the cfg rather than from the config dir. Its launcher puts a left record
  back before the first-start copy of the release's files. Checked as
  above: Double Dragon on DuckStation 320x224 to 960x672, 60 fps, 4.9-5.2
  ms, GPU 19%; on SwanStation 320x240 to 960x720, 60 fps, 6.5 ms; with NPU
  UPSCALE off nothing preloaded or changed (GPU 4%); after Home+Start no
  record, the owner's files of all three RetroArchs unchanged.
- Against RetroArch's own upscaling shaders (the owner asked, 2026-11-24):
  retroarch32 + pcsx_rearmed_rumble as ES starts it, gl, integer x3 to
  960x720, each run loading the same saved moment and paused for the grab
  (Double Dragon's character select: drawn portraits, pixel text; Hover
  Racing's attract race: textured 3D), 10 s measured before it:

  | | Double Dragon fps / Mali | Hover Racing (PAL) fps / Mali |
  |---|---|---|
  | nearest x3 | 60 / 4% | 50 / 5% |
  | NPU UPSCALE | 60 / 22% | 50 / 22% |
  | `xbr/xbr-lv3.glslp` | 25.6 / 80% | 21.6 / 68% |
  | `xbrz/xbrz-freescale.glslp` | 17.8 / 88% | 7.6 / 91% |
  | `scalefx/scalefx.glslp` | 9.6 / 91% | 9.1 / 83% |

  At 960x720 the Mali-G52 has no room for these edge shaders, even with
  the emulator itself taking 4-5% of it. Pictures: the xBR family keeps 2D art and text crisp with
  smooth diagonals; on 3D textures it turns noise into worm-like blobs
  (Hover Racing's road); ScaleFX changes only edges (rounder letters), and
  its passes asked RetroArch for float buffers it did not get ("Floating-point
  FBO was requested, but is not supported. Falling back to UNORM"). The
  upscale looks like a softer higher-resolution render: textures and
  dithering smoothed, text visibly softer than xBR's. "RetroArch's shaders
  on the Mali-G52" below for what does not work.
- **The 16-bit consoles** (the owner, 2026-11-24: Mega Drive and the like,
  wherever the models fit). Their cores in all three RetroArchs draw a
  native frame through gl, as PS1's do, so they are `GLES_CORES` of
  `darkos-npusr` too, each with RetroArch's square pixel for the run (these
  cores report 4:3 whatever the frame); their systems are in `npusr.conf`.
  Neo Geo's FBNeo frame is 304x224, the visible area, so
  `x3_304x224.rknn` was made like the others (`s2d_rknn.py`, the same
  weights and 3DS frames; rebuilding `x3_320x224.rknn` the same way gave
  the repository's file byte for byte). Checked on the owner's console as
  ES starts each, 10 s measured, NPU at 600 MHz (Mali with nearest x3 and
  square pixels: 2-4% for all):

  | System, game, core | frame | fps | NPU | Mali |
  |---|---|---|---|---|
  | Mega Drive, Zombies Ate My Neighbors, Genesis Plus GX | 256x224, then 320x224 | 60 | 5.0 ms | 17% |
  | 32X, Blackthorne, PicoDrive | 320x224 | 60 | 6.0 ms | 20% |
  | SNES, AAAHH!!! Real Monsters (BR, 50 Hz), Snes9x | 256x224 | 50 | 5.0 ms | 14% |
  | NES, The Addams Family, Nestopia | 256x224 | 60 | 4.9 ms | 16% |
  | PC Engine, P-47, Beetle PCE Fast | 256x240 | 60 | 5.1 ms | 17% |
  | Neo Geo, Kizuna Encounter, FinalBurn Neo | 304x224 | 60 | 5.8 ms | 20% |
  | PS1, Double Dragon, pcsx_rearmed (now square) | 320x240 | 60 | 6.3 ms | 22% |
  | Mega Drive, the same game, PicoDrive in retroarch32 | 256x224, then 320x224 | 60 | 5.1 ms | 18% |

  After each run (left by RetroArch's network QUIT): no record left. As for
  any core's first run, RetroArch wrote FBNeo's and the 32-bit PicoDrive's
  defaults (Kizuna's DIP switches among them) into the core options files:
  the owner's put back. Pictures (`shots/cmp/sys-*.png` on the PC): the
  dithering of Mega Drive grass and SNES backgrounds smoothed into flat colour,
  edges rounder and softer - the "cartoon" look.

**On a TV (HDMI), 2026-11-25.** The owner asked for NPU UPSCALE on HDMI too,
starting with the systems that have it; both the x3 picture brought up to the
TV and an x4 network to be tried, the choice by the picture and by not losing
frames in the heavy emulators such as Azahar. Until then `darkos-npusr` said
status 1 with HDMI connected. Now all its systems are upscaled on a 1920x1080
TV as on the panel:

- **RetroArch's gl cores** (`libnpusr_gles.so`, PS1 and the 16-bit consoles).
  RetroArch's integer scale shows a 224- or 240-line frame x4 on 1080 lines
  (256x224 as 1024x896, 320x240 as 1280x960). The library takes a viewport
  that is k > 3 times such a frame, runs the x3 model, composes the x3 picture
  into an image of its own and stretches it over the x4 area with one bilinear
  `glBlitFramebuffer` (npusr-gles/README.md). The panel's path is unchanged
  (x4 does not fit 720 lines).
- **The Vulkan layer** (3DS, PSP) takes a landscape display when
  `DARKOS_NPU_SR` is set (the layer's notes, item 5), and the helper gives the
  step the program shows the frame at there: the 3DS's top screen x4
  (1600x960), the PSP x3 (1440x816), fit or fill as on the panel.
- **The whole screen** (the owner, the same morning: the picture sat in
  RetroArch's x4 with black bars all round; without the upscale his RetroArch
  fills the height, integer scale off). With HDMI connected the helper adds
  `:fit`: `darkos-npusr gles` prints `x3:auto:fit` on a second line (the three
  launchers pass it to the library), the 3DS gets `x3:400x240:a4:fit`. The
  library then stretches the x3 picture over the largest rectangle of the
  frame's shape in the window wherever that is not the x3 area itself (1440x1080
  for 320x240, 1543x1080 for 320x224), the layer fits the 3DS's frame to
  1800x1080 through its decode pass; the PSP was fitted already (the owner's
  PPSSPP has integer scale off). Any TV size: on 1366x768 or 1600x900
  RetroArch's integer scale gives x3 and the x3 picture is stretched from
  there (tried on the 1080p TV with RetroArch's custom viewport at x3:
  1543x1080, 60 fps, Mali 13%; RetroArch would not switch the TV's mode); a
  720p TV is the panel's size: 240 lines x3 in place, 224 lines stretched to
  720. RetroArch's notifications in the bars are drawn over; its menu (more
  than 1% of blocks not one colour) is shown as it draws it, with the bars.
  For the 3DS the x3 network: fitted, the x4 one (1600x960 decoded) took Azahar
  to 53.9 fps at 87%, the x3 one 59.0-59.1 fps at 85% - so
  `espcn_x4_400x240.rknn` stays in the sources and is not installed. Azahar
  filling the TV runs hot: 77-78 C after a minute and a half, the Mali's clock
  down to 700-900 MHz. The decode pass draws instead of storing since the
  same day ("Cheaper passes", below; not measured on the TV yet); a network
  that gives 1800x1080 itself (x4.5, no resample) would make it cheaper still.
- **The resample, once.** For an area of another size than the upscaled
  frame (the PSP's fit and fill, the 3DS's x3 picture on the TV's x4) the layer
  built each pixel from four luma fetches of the NPU's output and their
  unpacking: on the TV the PSP (1440x816 into 1906x1080) ran at 54 fps with the
  Mali at 99%, Azahar 54.8 fps at 88%. Then a decode pass wrote the
  upscaled frame in RGBA once a new NPU output (in the present's command
  buffer, before the pass; `sr_decode.comp`, now `sr_decode.frag`) and a pass
  sampled it once a pixel, bilinearly (`sr_resample.frag`, now
  `sr_rect.frag`): the PSP 60 fps at 77%, Azahar 59.1 fps at 83%. The panel's PSP
  with fit or fill (x3 brought down to 1271x720) takes the same path now.
- **Cheaper passes.** The same day the AI-SR session made the layer's GPU work
  smaller, the picture the same (`vk-rotate-layer/npusr.inc.c`'s header):
  - the native frame of a space-to-depth model (all those in the image) is
    drawn by a fragment pass into a colour attachment (`sr_nat.vert`,
    `sr_nat.frag`) and the NPU's input packed from it by two gathers a cell
    (`sr_nin_s2d.comp`), instead of 12 fetches and 4 image stores a cell; the
    NPU's input is byte for byte the same;
  - the decode is a fragment pass (`sr_decode.frag`): no image has STORAGE
    usage now, so libmali compresses them (AFBC);
  - the frame is a rectangle of its own: `sr_frame.frag` where it is its own
    size, `sr_rect.frag` sampling the decoded frame, the bars around it by the
    plain rotate shader under a scissor, the program's bars under a moved
    frame by `sr_ring.frag`; `sr_rotate.frag` only when the decode pass
    cannot be made.

  On the panel, 60 fps in every run: Super Mario 3D Land x3 in place, Mali
  67% -> 62% (900 MHz), with `:fill` 71% -> 63%; the PSP's Daxter fitted, as
  ES starts it, 58% -> 40% (1000 MHz); the old ESPCN row5 model 75% -> 70%.
  Paused, the screen is byte for byte as before. Offscreen, pass by pass: a
  3DS x3 fitted to a 1080p TV 8.4 -> 6.6 ms a frame at 900 MHz, x4 in place
  6.7 -> 5.8. Not run yet: a TV, `DARKOS_VK_ROTATE=270`, the cells models.
  Then `precision mediump int` in `sr_frame.frag` and `sr_decode.frag` (the
  index into the NPU's buffer kept highp): offscreen the frame pass 2.16 ->
  1.91 ms, the decode 1.97 -> 1.85; Super Mario 3D Land in place 62% -> 61%,
  with `:fill` 63% -> 62%, the paused screen byte for byte the same.

  The GLES library (`npusr-gles/`) the same day: its compose shader was most
  of its GPU cost (1.85 of 3.3 ms a frame offscreen, 64-bit driver). The
  NPU's output is imported one byte a texel (`DRM_FORMAT_R8`; both libmali
  take it, RGBA8 as before where a driver does not), the coordinates come as
  varyings, the integers are mediump: the library's part of a frame 3.3 ->
  2.35 ms on g29p1, 2.15 -> 1.6 on g13p0 (offscreen, 900 MHz). As ES starts
  them, 60 fps: Mega Drive (Old Towers, 64-bit RetroArch) Mali 22.7% ->
  18.6%, PS1 (Double Dragon, retroarch32) 22.7% -> 19.6% (with the builds made
  as the image makes them). The picture: the same bytes on the 32-bit driver;
  on the 64-bit one 1-2% of the pixels off by 1 (the colour's coordinate is
  interpolated now). The lookup-table compose of 2026-11-24 (`_EXP` bit 8)
  is gone: slower than the plain one.
- **x4 networks.** The AI-SR session trained an x4 network and a new x3 one on
  true high-resolution targets (point-sampled inputs, as a game draws them; no
  teacher). The x3 one is in the image since 2026-11-25 (the owner's word; the
  models paragraph above), the x4 one only in the sources (the whole screen,
  above). Before the picture filled the TV, from one saved state,
  the gl cores' x4 gave the picture of x3 stretched (a touch crisper) at the
  same Mali and 1.4 ms more of the NPU, so those keep x3 stretched (no more
  model files). Azahar with x4 in place (one fetch a pixel, no resample) ran at
  59.0 fps with the Mali at 68% and 74 C, against 83% and 77 C for x3
  resampled; so the helper took `espcn_x4_400x240.rknn` on the TV for a few
  hours, until the picture filled the screen.

  | TV, 1920x1080 | frame on the TV | fps | NPU | Mali (nearest) |
  |---|---|---|---|---|
  | Mega Drive, Zombies Ate My Neighbors, Genesis Plus GX, x3 stretched | 256x224 as 1024x896 | 60 | 5.2 ms | 27% (7%) |
  | the same, x4 network | 256x224 as 1024x896 | 59.8 | 6.6 ms | 27% |
  | SNES, AAAHH!!! Real Monsters (50 Hz), Snes9x | 256x224 as 1024x896 | 50 | | 23% |
  | NES, The Addams Family, Nestopia | 256x224 as 1024x896 | 60 | | 26% |
  | Neo Geo, Kizuna Encounter, FinalBurn Neo | 304x224 as 1216x896 | 58.8 (its 59.19 Hz) | | 32% |
  | PS1, Double Dragon, pcsx_rearmed (retroarch32) | 320x240 as 1280x960 | 59.7 | 7.0 ms | 42% (6%) |
  | PS1, the same, SwanStation (retroarch) | 320x240 as 1280x960 | 58.7 (57.5-59.6 each 5 s) | 6.7 ms | 36% (7%, 60 fps) |
  | 3DS, the same game, as installed (the image's x3 model, the decode pass) | 400x240 as 1600x960 | 58.3 (57, 60) | | 73%, 79 C |
  | 3DS, Castlevania: Mirror of Fate, Azahar, x3 resampled (the old pass) | 400x240 as 1600x960 | 54.8 | 9.2 ms | 88% |
  | the same, x3 with the decode pass | 400x240 as 1600x960 | 59.1 | 9.2 ms | 83% |
  | the same, x4 network in place | 400x240 as 1600x960 | 59.0 | 11.2 ms | 68% (layer off: 37%) |
  | PSP, Daxter, x3, fit (the old pass) | 480x272 as 1906x1080 | 54.3 | 11.1 ms | 99% |
  | the same, the decode pass | 480x272 as 1906x1080 | 60 | 11.6 ms | 77% (layer off: 30%) |
  | the same, an x4 network (480x272 to 1920x1088, into the fit rectangle) | 480x272 as 1906x1080 | 60 | 14.5 ms | 94%, 81 C |
  | **The whole screen** (`:fit`, the models of 2026-11-25): | | | | |
  | Mega Drive, Zombies Ate My Neighbors, x3 stretched | 320x224 as 1543x1080 | 59.7 | 5.3 ms | 32% |
  | the same, RetroArch's custom viewport at x3 (a 768- or 900-line TV's path) | 320x224 as 1543x1080 | 59.9 | 6.3 ms | 13% |
  | PS1, Double Dragon, pcsx_rearmed (retroarch32) | 320x240 as 1440x1080 | 59.8 | 7.1 ms | 50% |
  | 3DS, Castlevania: Mirror of Fate, x3 fitted (as installed) | 400x240 as 1800x1080 | 59.0-59.1 | 9.1 ms | 85%, 77-78 C |
  | the same, the x4 network fitted | 400x240 as 1800x1080 | 53.9 | 11.5 ms | 87%, 75 C |

  SwanStation lost a frame or two a second on the TV (60 without the
  upscale; on the panel 60 with it): not looked into yet. Azahar on the TV
  runs hot (77-79 C after a minute and a half): the x4 network's 68% would
  help there.

  The grabs on the TV: kmsgrab tears there as on the panel unless the game is
  paused (it is grabbed paused, on a saved state). Not tried on the TV:
  retroarch-next, PC Engine, Sega CD and 32X (the same code as Mega Drive), a
  TV below 1080p for real (only the path, above). Back on the panel the same
  day with the new x3 (no `:fit` there): Mega Drive 60 fps, Mali 17%; PS1
  pcsx_rearmed 60, 23%; Azahar 60 once its shaders were built; the PSP fitted
  through the decode pass (1271x720) 60, 57%. The first Mega Drive run
  after the cable was plugged in again (the console just rebooted) came out
  1280x720 on the TV, RetroArch's own choice; every run after it 1920x1080.

**Revision A.** No revision A unit was tried. What can be checked without
one: the vendor's firmware for revision A (v10: the RK915 Wi-Fi, no HUSB311)
and for revision B (v14: HUSB311, no RK915) describe `vdd_npu` alike — a
pwm-regulator on `pwm6` (`pwm@ff700020`, `pwm6m0` = GPIO0_C1, 0.8 to 1.1 V,
`pwms = <&pwm6 0 5000 1>`), the regulator, the PWM and the NPU disabled — and
in neither does anything else use GPIO0_C1 (its other functions, `npu-pins`
and `can1m1`, are unused; no GPIO user). The NPU is powered only when NPU
UPSCALE is turned on.

## RetroArch's shaders on the Mali-G52: GLSL presets that do not compile, slang ones that crashed (2026-11-24) — the crash fixed in 1.13

Found while comparing NPU UPSCALE with RetroArch's shaders (above).

- **GLSL (the `gl` driver, the image's default; libretro's glsl-shaders in
  `~/.config/retroarch*/shaders/shaders_glsl`).** Arm's GLES compiler keeps
  to the GLSL ES 3.00 rule that a global's initializer is a constant
  expression; Mesa lets it pass. `xbr/xbr-lv2.glslp`, the xBR preset most
  guides name, has `vec4 delta_u = delta_l.yxwz;` at global scope: "S0012:
  Global variable initializer must be a constant expression", and RetroArch
  falls back to the stock shader with no message on the screen (the picture
  stays nearest; seen with `--verbose`). Compiling every preset's shaders
  as RetroArch does on GLES 3 (`#version 300 es`, `VERTEX`/`FRAGMENT`,
  `PARAMETER_UNIFORM`, a default precision) with glslangValidator, 28 of
  623 presets have that fault — among them `xbr-lv2`, `xbr-lv2-3d`,
  `crt-hyllian`, `crt-royale-kurozumi`, `advcartoon` and procedural demos;
  about 80 more fail the validator for other reasons (GLSL 1.x shaders,
  `##` in macros, type mismatches), not tried on the console. The ones in
  the comparison (`xbr-lv3`, `xbrz-freescale`, `scalefx`) compile and run.
- **slang (the `vulkan` driver: Azahar, or a core set to Vulkan in the
  64-bit RetroArchs; not in the image, libretro's slang-shaders tried from
  `comptest`).** RetroArch 1.22.2 and retroarch-next load them:
  `edge-smoothing/xbrz/xbrz-freescale.slangp` (one pass, the viewport's
  size) on SwanStation runs, 13.4 and 13.6 fps at 99% of Mali. Presets
  whose passes are sized from the source crash RetroArch at the start
  (segmentation fault, back to ES): `xbr-lv3.slangp`, `scalefx.slangp` and
  `artcnn-c4f16-2x-luma.slangp` on SwanStation, right after "[Vulkan]
  Updating framebuffer size 0x0" (the core's first frame is empty), and
  `xbr-lv3.slangp` on Azahar after "Creating framebuffer 24576x24576" (the
  core's largest geometry x3, past the Mali-G52's 16384). Master
  (retroarch-next) does not crash on them: its `shader_vulkan.c` refuses
  such sizes ("Refusing invalid") and checks `vkCreateImage`; 1.22.2's
  `Framebuffer::init` checked nothing and the driver crashed on the null
  image. `retroarch-patches/retroarch-patch-0027-vulkan-slang-framebuffer-size.patch`
  (the owner chose to fix it first): every framebuffer of the chain is kept
  between 1 and 4096 pixels a side (the least `maxImageDimension2D` Vulkan
  guarantees; each frame resizes a pass to what it needs; the console has
  2 GB, and two 8192x8192 passes took 512 MB), and the frame history skips
  an empty frame. Checked on the console with 1.22.2 built as the image
  builds it (in `es-sysroot`, gcc 12.4, every patch but norotation; the
  same size and libraries as the image's binary) and bound over it: the
  build without the patch crashed as the image's does; with it
  SwanStation ran `xbr-lv3` at 25.1 fps, `scalefx` 11.1, `artcnn` 2.6
  (retroarch-next 23 / 10.4 / 2.6), Azahar `xbr-lv3` at 14.4 (59 without),
  and Vulkan without a preset was as before (60 fps, Mali 11%). The heavy
  edge and network shaders stay far from 60 fps at 960x720 on this GPU,
  for any system (the cost follows the output's size): see "NPU UPSCALE".
  The owner asked for the slang shaders in the image (so that no one has
  to fetch them): `build_retroarch.sh` puts them in since 2026-11-25 (one
  copy, 84 MB, for both 64-bit RetroArchs; the GLSL clones' `.git`, 24 MB
  each, left out). 1.13 has upstream's 02bf134 (2026-11-20), still upstream's
  head on 2026-11-28.
- **New sets, checked (2026-11-28, for 1.14).** The review of 1.13 asked
  whether to pin the slang shaders; the owner: take the new ones, "but
  checked: remember there were errors that made them not work here". The
  build takes upstream's head (or `SLANG_COMMIT`, a pin for a set found
  broken) and names the commit in its log; before a release
  `tools/slangcheck/slangdeps.py` lists the presets the new set changes
  against the previous image's (any file RetroArch reads for a preset: the
  `.slangp`, its `#reference`s, the passes with their `#include`s, the
  textures), and `tools/slangcheck/slangcheck.py` loads each in RetroArch's
  Vulkan driver on the console, with the old set and with the new one, over
  RetroArch's network commands (`SET_SHADER`, then `GET_STATUS`, answered
  once the preset is loaded or refused; then two seconds of drawing): `ok`,
  `fail` with RetroArch's error lines, `crash`, `hang` (OTA.md, "Release
  procedure"; tools/slangcheck/README.md). Every preset at each release
  would take hours: crt-geom loads in 1.1 s, xbr-lv3 2.2, scalefx 2.4,
  crt-royale 21.4, a Mega Bezel preset 47.2. On 1.13's set those all load
  and draw (xbr-lv3 and scalefx crashed 1.22.2 before patch 0027); a preset
  naming a missing file gives "[Slang] Failed to open shader file", one with
  a syntax error glslang's "compilation terminated", both `fail`.
  - The update kept a user's own copies of these shaders (fetched with the
    Online Updater) and put the image's beside each that differed as
    `.ota-new` (thousands from 1.12 to 1.13, which RetroArch never reads);
    from 1.14 every package removes them (`ota/hooks/all-drop-shader-leftovers.sh`,
    the owner's word of 2026-11-28; the GLSL folders of both RetroArchs too,
    since they follow upstream as well). The same hook removes the GLSL
    clones' `.git` that images up to 1.12 left on the cards they made (24 MB
    for each RetroArch; an update never looks into a `.git`) and the
    Sharp-Shimmerless clone's inside, when their origin is the image's clone;
    the build leaves that one out too from 1.14.

## OpenEnroth (Might and Magic VII): clicks missed the cursor (2026-11-21) — fixed in 1.12

Seen by the owner with PortMaster's OpenEnroth port and a Russian CD copy of
the game: the cursor moved, the intro could be skipped, but a click on a menu
button did nothing. The port (ben-willmore/OpenEnroth, branch `portmaster`)
draws a cursor of its own: its script sets `USE_GL_CURSOR=true` on every
firmware but ROCKNIX, and `OpenGLRenderer::drawGLCursor()` takes
`SDL_GetMouseState()`, in the window's pixels, and draws it into the game's
640x480 frame before that frame is scaled to the window. Clicks go through
`GameWindowHandler::MapToRender()`, which takes the scale and the bars off.
In a 1280x720 window the drawn cursor was 1.5 times as far from the corner as
the point that clicks, and 160 pixels (the bar) further right: moved to where
"New Game" is in the window's pixels, the button lit up and a click started
the game, with the drawn cursor off the screen. On a 640x480 screen the two
agree, so the port is fine there. The system cursor is no way out: the RK3562
has no cursor plane for SDL (`drmModeMoveCursor() failed`), so without the GL
cursor there is none.

With a 640x480 window they agree here too. `sdl2-patch-0008` (scaled modes)
has 640x480 in exclusive fullscreen, and the game's `[window] mode =
fullscreen` asks for it, but it got 1280x720. OpenEnroth makes its window
hidden at 100x100, sizes it to 640x480, goes fullscreen and only then shows
it. KMSDRM makes a window that is not fullscreen the size of the screen, and
the resize event it sends from `SDL_SetWindowSize` overwrote the windowed
size SDL keeps; fullscreen with no display mode of its own then takes that
size, the panel's. 0008 now keeps the size the app gives a window not shown
yet (`KMSDRM_SetWindowSize`), as SDL does on a desktop and as a window
created fullscreen already got it. A window shown or windowed is as before.

**To play:** in `ports/openenroth/conf/openenroth.ini`, `[window]`, set
`mode = fullscreen`, `width = 640`, `height = 480`. The port's default,
`windowed`, still gets a 1280x720 window and the offset cursor. The game
writes its window's size back at exit, so one run in a 1280x720 window (with
the old SDL, or windowed) leaves `width = 1280`, `height = 720` there, and
fullscreen then asks for the panel's mode: seen on the owner's card. The
port's own fix would be to map the mouse position in `drawGLCursor()` back
the way `MapToRender()` does; not reported upstream.

Checked on the console. A probe making OpenEnroth's calls through ctypes:
1280x720 with the image's SDL, 640x480 with the new one; windowed 1280x720 with
both. OpenEnroth with `mode = fullscreen`: the cursor on "New Game" lights it
and a click opens the party creation, a click on "Paladin" changes the
class. The SDL built alone (BUILDING.md) is byte-identical to the image's
without the change; with it, `.text` is 64 bytes longer.

Nothing else moved. With the new library the smoke set's SDL games ran at
1.11's rates (ARMSX2, DraStic, DSperate, PPSSPP, RetroArch's 64-bit cores,
Flycast, YabaSanshiro, linapple, Mina the Hollower). Only the 64-bit library
was rebuilt for this; the 32-bit one, which RetroArch32 uses, gets the patch
at the next build, not tried. Old against new
on the same console, the image's library bound over the new one for the old
runs, frames a second: YabaSanshiro 59.3 against 58.9 and 59.1, GTA 3 (re3)
26.4 against 30.0, Doom 3 59.8 and 59.8 against 59.7 and 59.7 (each run
after the SoC cooled to 62 C), Need for Speed Underground 27.6 (filling an
empty shader cache) and 30.0 against 30.0 and 30.0; the same picture each
time. The owner checked the mouse in OpenEnroth.

A trap of the A/B: the bind of the old library over the new one could not be
taken off while gptokeyb still mapped it ("target is busy"), and the next
run, and ES restarted after it, got the old SDL. The owner's OpenEnroth then
ran on the old one and wrote 1280x720 into its ini. Kill gptokeyb before the
umount, fall back to `umount -l`, and check the library's checksum after
each run.

## v10052026: the power button rebooted revision A boards — fixed in the kernel

The bootloader v10052026 ships (`uboot-oc-stocktee-shmkept.img`) has the BL31
with the overclocking frequency table, built by `tools/rg52mini/bl31_oc.py`
in the U-Boot fork with `--drop-lowest gpu`. BL31 accepts a clock rate only if
it is in its SCMI list, and that option drops the GPU's 200 MHz step to make
room for 1000 MHz: the GPU list is 300…1000 (checked in the image: the list
`300, 400, … 900, 1000+63` is in the FIT, the stock `200 … 900+63` is not).

The Mali driver parks the GPU at `POWER_DOWN_FREQ` before every runtime
power-off, and that was 200 MHz
(`drivers/gpu/arm/bifrost/platform/rk/mali_kbase_config_rk.c`). The call
failed every time — `mali ff320000.gpu: failed to set power down rate`, 34 times
in one boot on GammaOS — and the GPU powered off at the rate it was running,
up to 900–1000 MHz. On revision A (RK915) that made the power button reboot
the device in any mode; revision B only logs the error. Found and confirmed on
revision A in the GammaOS port (its kernel commit 225c0ee0e).

**Fix:** `POWER_DOWN_FREQ` is 300 MHz (`kernel_rk3562` fa0452d3b), the lowest
step in both the stock and the overclocking list. Check after a build:
`dmesg | grep -c "failed to set power down rate"` gives 0, and at idle
`grep scmi_clk_gpu /sys/kernel/debug/clk/clk_summary` shows 300000000.

The rest of the table was checked against this kernel: the CPU list loses
1896 MHz for 2208, and the kernel has no 1896 OPP (1800, then 2016); the GPU
OPP table starts at 300; the NPU list is untouched. `drivers/rknpu/` also parks
at 200 MHz — fine with this BL31, but needs the same check if a future table
drops the NPU's lowest step.

## Standalone DuckStation: not in the image since 1.4

DuckStation is CC BY-NC-ND 4.0. Its README allows "unmodified releases and
code" to be passed on and says "pre-configured settings and packages are
considered modifications"; newer READMEs also forbid publishing modified
versions, patches included. Up to 1.3.1 the image carried upstream's AppImage
(0.1-10495, the "mini" frontend, the last that runs without a display server)
unmodified, as `/opt/duckstation/duckstationsa`, with our settings.ini and
controller DB in DuckStation's folder. On 2026-10-28 master moved those out,
for the launcher to make on the first start, and the owner wrote to
DuckStation's author. The author did not agree to that, and does not publish
the mini frontend himself; newer DuckStation (0.1-12083) is Qt only and needs
Wayland or X. Standalone DuckStation also brought no speed the image would
miss (TODO.md, "The PlayStation emulators compared"). So on 2026-10-30 the
owner took it out of the image and of the repositories: the AppImage,
`build_duckstationsa.sh`, its settings, the `standalone-duckstation` launcher
and its entry in ES, and rk3566_core_builds' recipe for the old source build
with its patches.

PS1 games run in RetroArch, as ES starts them by default: pcsx_rearmed
(RetroArch32), or the duckstation and swanstation cores.

An update to 1.4 deletes the files of it the old image had and the user did
not change: the program, its launcher, an untouched settings.ini.
`ota/hooks/1.4-duckstation-removed.sh` takes `standalone-duckstation` out of
an es_systems.cfg that is the user's own copy, and out of the games ES was
told to start with it (their gamelist.xml), which then start with the
system's emulator; a system set to it needs nothing, as ES takes the
system's first emulator for a name it does not list. What stays: the memory
cards (per game in `/roms/psx`, `<game>_1.mcd`), the savestates in
`/roms/psx/savestates`, the per-game settings in
`/roms/psx/duckstation_gamesettings`, and a settings.ini the user changed.

## Doom: the player turned by himself — fixed in 1.4

In LZDoom (ES's default for Doom) and GZDoom on the RG52 Mini the player
turned all the time, without a key pressed. Both inis came from the rk3566
one, whose pad has its right stick on axes 2 and 3; the rk3562-joystick has
L2 on axis 2 (an axis that rests at one end of its range), the right stick on
3 and 4 and R2 on 5, so `Axis2map=0` turned the player at full tilt and the
right stick's X looked up and down. The buttons were the rk3566's too: D-pad
up opened the main menu, Home (ogage's) and L3 (which closes by itself here)
changed weapon, and Start, Select and B did nothing. Found with Freedoom on
the console.

`gzdoom/scripts/doompad.py` puts the RG52's layout into an ini: L2 and R2
drive nothing, the right stick turns and looks (the old right stick's scale
and dead zone), the main menu on Start, the automap also on Select, and in
Doom B jumps, D-pad up and down change weapon, D-pad right crouches, nothing
on Home or L3. The RG52 Mini's and RG43H's inis and their backups (which the
Restore Default tools now pick for these consoles; they took the RG503's
before) are made with it, and doom.sh runs it once on a user's inis, which
the engines write back on every exit; it only moves an ini still on the
rk3566 layout. Checked on the console with Freedoom in both engines: the
player stands still, D-pad up changes weapon, Start opens the menu.

## ScummVM opened every game on a dialog — fixed in 1.4

Up to 1.3.1 every ScummVM game started on "The preferred audio device
'fluidsynth' was not found (...) Attempting to fall back to the next available
device", a dialog the pad does not close (Enter on a keyboard does). Our
scummvm.ini sends MIDI to FluidSynth, but ScummVM was built without it: the
recipe never installed FluidSynth's headers (gzdoom.sh lists them, and a
cached GZDoom never runs), and the soundfont the config names, RetroArch's
scummvm `extra/Roland_SC-55.sf2`, is not in this image either. 1.4 builds
ScummVM with FluidSynth (libjack-jackd2-dev first: libfluidsynth-dev alone
pulls JACK 1 and apt swaps out the image's libjack-jackd2-0), the configs of
the RG52 Mini and the RG43H name Debian's `/usr/share/sounds/sf2/FluidR3_GM.sf2`
(fluid-soundfont-gm is installed), and `scummvm.sh` puts that one into a
user's config that names a soundfont that is not there. Day of the Tentacle
starts straight into its intro, the music through FluidSynth (about half a
core of the A53).

## XRoar and openMSX did not start — openMSX fixed in 1.4, XRoar in 1.5

Both link `libGL.so.1`: their OpenGL output is built because the chroot has
GL headers, and neither configure can be told to leave it out. The image has
no desktop GL (only Mali's GLES), so they ended at once with "libGL.so.1:
cannot open shared object file", in 1.3.1 and before. Their launchers
(`coco.sh`, `openmsx`) now put `/usr/lib/gl4es` first in the library path, so
gl4es stands in; XRoar shows the Dragon 32's BASIC prompt, openMSX C-BIOS.

On the 1.4 image (2026-10-31) only half of that held. openMSX runs a
cartridge from C-BIOS. XRoar started and loaded its ROMs, but as a Dragon 32
and as a CoCo 2 its screen stayed on a field of `@` and never got to BASIC.
Not the GPU (SDL's software renderer showed the same), not the sound
(`-ao null` too), not DragonDOS (`-no-machine-cart` too), and not the build:
a CPU trace on the console matched one of XRoar 1.12.1 built on the PC, both
in BASIC's keyboard loop after 2 s. The launchers' `-ram 2048` did it. That
is 2 MB, for a CoCo 3; XRoar 1.12 gives it to a Dragon or a CoCo 1/2 too,
and their screens stay blank. Without it the Dragon 32 shows its BASIC (and
DragonDOS 1.0), the CoCo 2 Extended Color BASIC 1.1.

The Dragon 32 system had an older fault besides: its command starts
`/usr/local/bin/dragon.sh`, which is `xroar/dragon.sh`, but build_xroar.sh
installed only `coco.sh`, so its games never started. For 1.5 coco.sh passes
`-ram 2048` to a CoCo 3 only, and dragon.sh is installed, without it and with
gl4es's libGL; both were checked on the console as ES starts them.
Nothing else in /opt or /usr/local misses a library, apart from Kodi's
visualisation add-ons, which want desktop GL and are not for this build.

openMSX copies its data (Tcl scripts, machines, extensions) to
`/roms/bios/openmsx` on its first start and reads it from there. A card that
ran 17.0 would keep 17.0's scripts under 19.1, so build_openmsxsa.sh stamps
the data with the recipe's cache key and the launcher puts a newer copy over
an older one, keeping the user's `settings.xml` and system ROMs.

## Dolphin: a held hotkey moved the stick's centre, no Sys folder — fixed in 1.4

* The hotkey patches gave the Hotkey button bit 0x2000 of the GameCube pad
  word, which is PAD_GET_ORIGIN: while it was held, the SI device took the
  sticks' position as their origin and the game was told to re-read it, so
  pressing the hotkey with a stick pushed could leave the stick drifting.
  2609a's patch 008 moves the bit into a field of its own.
* The package had Dolphin's binary only; `Data/Sys` was copied into the user
  folder, where it counts as the user's own overrides, and the places Dolphin
  reads its own data from were empty: no `codehandler.bin` (Gecko codes) and
  no IPL fonts. 1.4 installs it as `/opt/dolphin/Sys`; an update deletes the
  user-folder copies the user did not change.

## DSperate stopped at start on an ext4 /roms — fixed in 1.3.1

On the dual-boot card, whose /roms is GammaOS's ext4 storage, every game in
DSperate ended a moment after its window opened: "terminate called after
throwing an instance of 'std::bad_alloc'". nds.sh sets `cheats =
/roms/nds/cheats`, a directory; with no usrcheat.dat in it, DSperate (e04b806)
kept the directory as the database's path and read it as a file. fopen takes
a directory, and on ext4 a directory's end is INT64_MAX (the htree EOF), so
`ftell` gave 2^63-1 and the vector resize asked for that much. On exFAT a
directory reports a small size and the read just fails, which is why the
EASYROMS card never showed it. Found with an LD_PRELOAD hook printing a
backtrace at an `operator new` of more than 1 GB.

`dsperate-patch-0001-cheats-directory` (rk3562_core_builds 6978c9e): a
directory without usrcheat.dat means no database, and the reader takes
regular files only. The recipe also pins DSperate at e04b806 now (it built
main's head of the day), and its patches had never applied: they were copied
into `dsperate/` while the clone is `DSperate/`. Checked on the device:
Diddy Kong Racing DS and the Pokemon demo at 60 fps, START and A work.

Since then the screens are side by side by default (`layout = horizontal` in
the shipped ini; nds.sh adds the line to an ini that has no layout line). A
layout picked with the hotkey is still kept per game in games/<rom>.ini.

## DSperate (NDS) is slow unless the governor is performance — fixed in 1.3

`perfmax` now sets `performance` when no governor was chosen ("Games ran on the
ondemand governors", below), so the workaround below is what every game gets
by default.

DSperate, the second NDS emulator since v10062026, keeps about one CPU core
busy. Under the default `ondemand` governor that reads as light load, and the
CPU spends a third of its time at 1.4 GHz or below: the Pokemon Diamond &
Pearl demo runs at 41-47 fps with crackling sound, the 3D field of the Dragon
Quest Monsters Joker 2 demo at 48. Under `performance` (CPU 2016 MHz, GPU
900 MHz) both run at 59-60 fps with clean sound. Measured on the device on
2026-10-07; the figures are in TODO.

**Workaround, up to 1.2:** in EmulationStation set the CPU governor of the NDS
system, or of the game, to `performance` when using DSperate. DraStic, the
default NDS emulator, is lighter and does not need it. The image was left as
it was then (2026-10-07); 1.3 needs no workaround.

The image's DSperate is built with Vulkan and draws 3D on the GPU
(`gpu3d = true` in its default config); that does not replace the governor
setting.

## Vulkan programs on the portrait panel: VK_LAYER_DARKOS_rotate (after v10072026)

**The problem (up to v10072026).** Vulkan programs that present through
`VK_KHR_display` drew a stretched, sideways picture. That covers RetroArch on the
Vulkan driver, and PortMaster ports on SDL's KMSDRM Vulkan path, Mina the
Hollower for one. The vendor's firmware does the same.
- GL programs get a landscape picture: SDL and RetroArch's `drm_go2` context turn
  every frame onto the 720x1280 panel with the RGA.
- `VK_KHR_display` hands a Vulkan program the panel as it is: display, mode,
  surface and swapchain are all 720x1280.
- The VOP2 planes cannot turn by 90 degrees, and RetroArch's
  `screen_orientation` made no difference.

In RetroArch it seemed tied to "Bilinear Filtering" only because changing the
filter restarts the video driver, which is when a menu switch to Vulkan takes
effect.

**The fix.** `vk-rotate-layer/` holds an implicit Vulkan layer. It is built by
`build_vkrotate.sh`, installed as `/usr/lib/aarch64-linux-gnu/libVkLayer_DARKOS_rotate.so`
with `/usr/share/vulkan/implicit_layer.d/VkLayer_DARKOS_rotate.json`, and the
Khronos loader loads it into every Vulkan program.
1. **Landscape to the program.** For a display whose physical resolution is
   portrait, the layer reports width and height swapped. That covers display
   properties, display modes (their handles are remembered), display plane
   capabilities on those modes, and the capabilities of a surface made on them.
2. **Portrait underneath.** A display mode or display plane surface asked for
   with a landscape extent is created portrait underneath (SDL asks for one the
   size of its 1280x720 window).
3. **The swapchain.** A swapchain on such a surface is created 720x1280. The
   program gets landscape images of the layer's own, with its usage plus
   sampling.
4. **The turn.** In `vkQueuePresentKHR` the layer submits a prerecorded pass
   that waits on the program's semaphores. A full-screen triangle samples the
   program's image turned by 90 degrees into the swapchain image (nearest, 1:1).
   The program's image goes back to PRESENT_SRC, and the real present waits on
   the pass.
5. **Landscape displays are left alone**, so the layer does nothing on other
   devices. One exception since 2026-11-25: with `DARKOS_NPU_SR` set (NPU
   UPSCALE) a landscape display (a TV on HDMI) is taken too, the swapchain at
   the display's size and the pass turning nothing (`Surf.rot0`,
   `Swap.rot` = 0), so that the upscale runs in it.
6. **Scaled modes** (after v1.0), as `sdl2-patch-0008` gives GL.
   - The Mali driver makes no display mode but the panel's own:
     `vkCreateDisplayModeKHR` for 640x480 fails with
     VK_ERROR_INITIALIZATION_FAILED.
   - SDL's KMSDRM Vulkan path wants a mode exactly the size of the window. So
     standalone flycast, whose shipped window was 640x480, could not start
     Vulkan and fell back to GL.
   - The layer lists 960x540, 854x480, 800x600, 640x480 and 640x360 after the
     panel's own mode, so a program that takes the first mode or the biggest
     one still gets 1280x720.
   - It also accepts `vkCreateDisplayModeKHR` for any size up to 1280x720 when
     the driver refuses.
   - These modes are the layer's own handles, which never reach the driver. A
     surface on one is the panel's whole mode underneath, and its capabilities
     report the scaled size.
   - The same pass scales as it turns: bilinear, with the aspect ratio kept and
     centred, so 4:3 gets black bars. 854x480 fills the panel, as in SDL.
7. **The panel as it is, for a program that turns the picture itself** (after
   v1.0).
   - Standalone DuckStation (in the image up to 1.3.1) is an AppImage with its
     own SDL3, which sees the panel as 720x1280; it turns its picture itself
     (`Rotation = Rotate90`).
   - With the layer from v10082026 (1.0) on, it found no 720x1280 mode, and
     the driver makes none, not even of the panel's size. So it stopped with
     "SDL_Vulkan_CreateSurface() failed: Vulkan couldn't find a predefined mode
     for that window size".
   - Now a portrait `vkCreateDisplayModeKHR` of the panel's size gets a handle
     of the layer's own for the panel's mode. The plane capabilities and the
     surface on it are the driver's, nothing turned, as before the layer.

Controls:
- `DARKOS_VK_ROTATE_DISABLE=1` turns the layer off (the loader reads it from the
  manifest);
- `DARKOS_VK_ROTATE=270` turns the other way;
- `DARKOS_VK_SCALED_MODES=0` leaves the scaled modes out;
- `DARKOS_VK_ROTATE_DEBUG=1` logs to stderr.

Tested on the device:
- **RetroArch on Vulkan** (Genesis Plus GX): "[Vulkan] Using resolution
  1280x720". The layer logs "swapchain: program 1280x720, panel 720x1280, 3
  images", and the picture is right way up and full screen.
- **Mina the Hollower**: its log shows display, mode, surface and swapchain at
  1280x720 (720x1280 before), and the picture is right way up.
- **DSperate** (Vulkan 3D, presenting through SDL's GL path): unchanged.
- **Scaled modes**, checked on the device:
  - `vk-rotate-layer/test/vkmodetest.c` lists 1280x720 first and then the five
    scaled modes. Asked for one mode only, it gets 1280x720 with VK_INCOMPLETE.
  - Its test picture on 800x600 (listed) and on 1024x600 (created) comes out
    right way up. The corners are in place, the yellow frame on the image's
    edge is whole, and the bars are black. 1280x720 is still 1:1.
  - Standalone flycast with a 640x480 window: "display surface 640x480 (panel
    720x1280, scaled)", Vulkan, with the picture 960x720 between bars.
  - Mina the Hollower still takes mode[0] = 1280x720.
- **The emulators on Vulkan**, checked on the device (2026-10-12):
  - Standalone **PPSSPP** 1.20.4 (Vulkan by default): it takes the 1280x720
    mode, and `ppsspp-patch-010` sees a landscape swapchain and does not turn,
    so the picture is right way up.
  - **Dolphin** (GameCube demo): it takes the 1280x720 mode, and
    `dolphinsa-patch-011` sees a landscape swapchain and does not turn, so the
    picture is right way up. 2609a (1.4) has no rotation patch at all.
  - **PCSX2** (Vulkan by default) turned the picture by itself
    (`DisplayRotation = 90`), so with the layer it lay on its side. The
    rg52mini template now has 0, and `standalone-pcsx2sa` changes 90 to 0 in
    an ini already on /roms.
  - Standalone **DuckStation**: it failed before item 7; then its picture was
    right way up (it is not in the image since 1.4).
  - **PPSSPP-2021** has no Vulkan on KMSDRM ("Vulkan subsystem 13 not
    supported", then exit). Its rg52mini config asked for Vulkan, so it never
    started. The configs now ask for GL, and `ppsspp.sh` changes an old one.
    On GL its picture is right way up.
  - **RetroArch** with `video_driver = "vulkan"` and the SwanStation core: the
    picture is right way up.
  - Standalone **flycast**: see `build_flycastsa.sh`.

Not done: a program that presents several swapchains in one call gets only
the first one turned.

**Vulkan for 32-bit programs: possible, not in the image.** In the image only
64-bit programs can use Vulkan, and the layer is built for aarch64 only. What
2026-11-09 found (the owner: 32-bit Vulkan could serve some ports):
- **The Mali driver.**
  - No Vulkan in the old armhf blobs. g13p0, which the image uses
    (`arm_release_ver: g13p0-01eac0, rk_so_ver: 11`), and g2p0 in `BSP/mali32`
    export no `vk_icdGetInstanceProcAddr`.
  - The armhf g29p1 has Vulkan but crashes. It is in Rockchip's mirror at the
    commit the 64-bit blob is pinned to (JeffyCN/mirrors 3e59dab3b6, the same
    g29p1-12eac0 release). It crashes in its GLSL ES compiler at the first
    shader, and Debian's armhf vulkaninfo crashes on it too.
  - One cause for both. It reads data of its RW segment 0x10000 below where it
    lies: in the PROT_NONE hole the dynamic loader leaves between the first
    PT_LOAD (R E, 64 KiB aligned) and the RW one. It takes the segments for
    contiguous.
  - The fix: six bytes of the program header. Growing the first PT_LOAD's
    p_filesz and p_memsz to the page the RW segment starts in (0x25b7384 to
    0x25c7000) maps the hole from the file, with the bytes those reads expect.
    Both then work.
- **GLES on it is slower than g13p0**, so 32-bit GLES stays on g13p0:
  - Zelda OoT's intro in parallel_n64: 55.7 fps against 59.9, three runs, the
    main thread 47% against 41%;
  - Crazy Taxi in flycast32: 43.1 against 46.7.
- **Vulkan on it works:**
  - Debian's armhf vulkaninfo reports Vulkan 1.3.303, conformance 1.4.1.0, and
    the same 135 device extensions as the 64-bit driver, VK_KHR_display among
    them.
  - A test program (`vkdisp`: VK_KHR_display, coloured rectangles that show the
    orientation, built for both arches) presents at 60 fps.
  - Without a layer, a 32-bit program gets the portrait 720x1280 panel, and the
    driver offers only the IDENTITY transform.
  - With this layer built for armhf (arm-linux-gnueabihf-gcc; its only
    warning, a `%p` LOG of a 64-bit handle; a manifest with `library_arch` 32),
    it gets 1280x720. The picture is the one the 64-bit reference shows, by
    kmsgrab and by the webcam.
  - g13p0 and g29p1 live in one process without trouble: g13p0 loaded through
    libgbm, as SDL's KMSDRM loads it, and g29p1 as the Vulkan driver.
- **Not a test of the driver:** Debian's vkcube 1.4.304 crashes here with
  `--wsi display` on both arches, inside the loader's
  vkGetPhysicalDeviceDisplayPropertiesKHR.
- **What the image would need:**
  - the fixed g29p1 as a file of its own, the 32-bit Vulkan driver only;
  - an armhf manifest with `library_arch` 32, and `library_arch` 64 in
    `rk_vk.json`;
  - this layer built for armhf too, with its own manifest.
- **The manifest.** `rk_vk.json` names an aarch64 library by absolute path,
  which fits: `libvulkan_darkos.so`, which loads the aarch64 libmali or
  malisx2 (next section).
- **Mesa.** panvk drives this GPU only on the panfrost kernel driver, not on
  Rockchip's Mali kbase.
- **RetroArch.** `retroarch32` is built without a Vulkan driver: with
  `video_driver = "vulkan"` it logs "Couldn't find any video driver named
  \"vulkan\"", and its menu does not offer one. Cores that want Vulkan run in
  the 64-bit `retroarch`, which the layer turns.
- **malisx2 for armhf: not built (the owner, 2026-10-31).** It would need
  Mesa and its Rust shader compiler built for armv7, an armhf Vulkan loader,
  manifest and rotation layer, and `retroarch32` and its cores rebuilt with
  Vulkan, for little: the image's only 32-bit programs are `retroarch32` (51
  cores) and `retrorun32`, and of those cores only parallel_n64
  (paraLLEl-RDP, too heavy for the G52) and flycast (whose 64-bit builds run
  on Vulkan at 60 fps) have a Vulkan renderer. Everything here that needs
  Vulkan is 64-bit. The kernel side would not stand in the way: the armhf
  libmali drives the GPU through the same kbase.

**Mina the Hollower, port side.** The port's launcher sets
`GOTHIC_BACKEND=gles` for `DEVICE_NAME = RG52MINI`, so that the game uses GLES,
which SDL turns. But it starts the game with `$ESUDO env ...`. On dArkOS
`$ESUDO` is `sudo`, which drops exported variables, so the game ran on Vulkan
anyway. It now presents right through the layer.

## Vulkan: Arm's driver or malisx2, chosen per system (1.3)

Two Vulkan drivers can run the Mali-G52: Arm's own, in libmali, and malisx2
(github.com/bmdhacks/malisx2), Mesa's shader compilers and Vulkan runtime over
Arm's kernel driver, written for the ARMSX2 PS2 emulator; GammaOS ships it for
azahar-nano on the G52. Measured here in 1.3 (TODO.md, "malisx2"): it compiled
pipelines about six times faster (a game's first run stutters less), but drew
Castlevania: Lords of Shadow – Mirror of Fate a quarter slower and God of War 5%
slower, implemented Vulkan 1.1 with 24 device extensions against libmali's 1.3
with 135, and in 1.3 Dolphin did not start on it (it does since 1.3.1, below). So
libmali stays the default, except for ARMSX2 since 1.4: malisx2 1c45a6e (IDVS,
index ranges on the GPU) draws God of War and Jak and Daxter in game 10-12%
faster than libmali there, its pictures the same, and vulkan.conf names it for
`armsx2-sdl` (an OTA hook adds the line to a user's own copy that names no
driver for it; MALI in a PS2 game's EMULATOR SETTINGS still takes Arm's). 1.4
ships d398141, and ARMSX2's launcher sets `MALISX2_V7_FP16=1` (fragment shader
arithmetic in FP16 where nothing needs 32 bits): God of War another 5-8%, Jak
level (TODO.md, "malisx2 for 1.4").
Dolphin stays on libmali: the ND Demo 41.4 fps against 45.7 (figures of 1.3
and 1.4). Azahar stayed on it up to 1.13 (Castlevania 13-20% slower on malisx2
in 1.3 and 1.4; on 0.5.0, in 1.9, the smoke set's scenes level on the two
drivers, and libmali ahead at 2x-3x resolution, below). **Since 1.14 the 3DS
core draws with malisx2** (0.7.1; the owner, 2026-12-18): the same fps with
less CPU, as Arm's driver keeps a thread of its own busy (`mali-cmar-backend`,
8-15% of a core). RetroArch's start script (`/usr/local/bin/retroarch`) sets
`DARKOS_VULKAN=malisx2` for `azahar_libretro.so` when it is not set, since a
vulkan.conf line names a program and would move every RetroArch core; MALI in
the 3DS system's VULKAN DRIVER takes Arm's driver back. Measured on 2026-12-18
(1.14's core, the panel, as ES starts a game, 3 rounds each after a warm-up;
CPU as a share of the four cores): Castlevania 59.1-60.0 fps on both, CPU
31-34% on libmali against 26-27%; Super Mario 3D Land 60 on both, 18-20%
against 15-18%; Sonic Generations 60 on both, 15-16% against 12-13%; Luigi's
Mansion 59.8 on both, 19% against 15-19%. The stutter seen there on 2026-12-17
(47-53 fps in two malisx2 runs) did not come back in four runs in a row, the
first one cold. NPU UPSCALE on malisx2: 60 fps, the NPU at 60 jobs a second, as
on libmali. Quitting by the hotkey ends the game cleanly on both drivers. Left
open: the first malisx2 run of Castlevania in a series (the warm-up, after
another game) was slow in its first seconds on both days (31-43-57 fps over
15 s; 39 fps on 2026-12-17), the runs after it were not; malisx2 keeps pipeline
caches of its own, so after the update every game builds them once.

The choice below replaces the old "Vulkan Driver Toggle" tool, which is no
longer in the image.

**One driver per process.** Both drivers cannot be listed to the Vulkan loader:
libmali takes DRM master on the panel's card once it has enumerated its GPU,
and malisx2's VK_KHR_display swapchain then fails ("Failed to create
KHR_display surface" in RetroArch), whichever is listed first. A second GPU in
an emulator's adapter list would not work, so:

- **libvulkan_darkos.so** (`vk-driver-select/`, `build_vkselect.sh`) is the only
  driver the loader sees (`rk_vk.json` points at it). It loads libmali or
  malisx2 and hands the loader that driver's three entry points. Which one: the
  first that says of `DARKOS_VULKAN` in the program's environment (`mali`,
  `malisx2`, or a driver library's path), a line `<program> = <driver>` in
  `/etc/darkos/vulkan.conf` (the program by its executable), that file's
  `default`, mali. A driver that does not load falls back to mali, with a line
  on stderr; `DARKOS_VULKAN_DEBUG=1` reports every choice. A library's path is
  taken as it is, also in the panfrost GPU mode, where `mali` and `malisx2`
  both mean PanVK: whoever turns one of the names into a path checks for
  `/dev/mali0` first.
- **libmali_gpl.so** (1.17; `vk-driver-select/mali_gpl.c`, from the libmali
  session) is such a path: libmali with `VK_EXT_graphics_pipeline_library`
  shown to Azahar. libmali has the extension but does not list it on the G52,
  and without it the same shaders are compiled again for every pipeline.
  RetroArch's start script takes it for the 3DS core when the driver is Arm's
  (VULKAN DRIVER at MALI; the default there is malisx2, which does not offer
  the extension). One kind of part the driver links wrongly, blending with the
  blend constants (the GPU reads address 0, device lost, in Super Mario 3D
  Land): the wrapper refuses it and Azahar builds such a pipeline whole, with
  one "Pipeline library part ... failed: PipelineCompileRequired" in the log.
  It acts only for a program that calls itself "Azahar"; `MALI_GPL=0` turns it
  off, `MALI_GPL_DEBUG=1` says what it did.
- **ES, EMULATOR SETTINGS > a system > VULKAN DRIVER**: AUTO, MALI, MALISX2
  (`es-0002-vulkan-driver-choice.patch`), kept as `<system>.vulkan` like the
  governor. ES launches the system's games with `DARKOS_VULKAN` set to the
  choice; AUTO leaves it unset, so vulkan.conf decides. The choice is offered
  for the systems the file's `es_systems` line names, comma-separated and
  editable on the device: now 3ds, n3ds, ps2, ppsspp, pspminis, psx,
  dreamcast, naomi, Sega Atomiswave, ports and, since 1.3.1, Gamecube: the
  systems whose emulators draw with Vulkan (1.3 left Gamecube out, as
  Dolphin did not start on malisx2). A system ES shows under an alias is
  named by the alias (n3ds is the 3DS folder of a GammaOS card,
  es-aliases.py). The update keeps a user's
  vulkan.conf and adds the line if it has none
  (`ota/hooks/1.3-vulkan-es-systems.sh`), and from 1.3.1 Gamecube to a line
  that has not got it (`ota/hooks/1.3.1-vulkan-gamecube.sh`). Like the other rows of that menu, a
  change is saved when the menu is left with B; START closes all menus without
  saving.
- **PortMaster:** a port that runs its game with `$ESUDO` (sudo with a
  `--preserve-env` list) would lose `DARKOS_VULKAN`; `portmaster-e2big.sh` adds
  it to that list in `mod_dArkOS.txt` when it is set.

Enumerating malisx2 costs nothing measurable (vulkaninfo 5-10 ms, 8 KB).

The image builds malisx2 itself (`build_malisx2.sh`, from 1.3's build on):
1.3 has bmdhacks' commit eae9663 with Mesa at the commit it pins and our
change of the device name to "Mali-G52 (malisx2)" (then
`malisx2/patches/`), -O3 for the Cortex-A53, full LTO and a profile
(`malisx2/pgo/`), installed at `/usr/lib/aarch64-linux-gnu/malisx2/`. After
1.3 the source is our fork, github.com/mamaich/malisx2-rg52mini (077e853:
eae9663 and the device name as a commit), where the driver work goes on.
1.3.1 takes its 5eccf34: occlusion query pools accepted, every result 0
samples (0488ddb); storage-buffer reads in v7 vertex shaders bounds-checked
(80994d9), which costs ARMSX2 nothing measurable (TODO.md); fewer compute
copy jobs per draw on v7 (4c73962-fa1831a: a stage's tables and FAU block
kept across pipelines that would build them the same), with the profile
retrained on it and on ARMSX2's drawing as well (2026-10-26); then
descriptor tables and uniform words filled on the CPU, forward pixel kill
kept under rasterization order access and AFBC for textures (9ca29fd-b74141a),
with the profile retrained again (2026-10-27); and the G52 tiler's lowest
hierarchy levels with AFBC for D32 depth attachments (d2afec5). ARMSX2 on fa1831a against
b1c114a, each with its own profile: God of War 4.5% faster (frames
100-1500), Jak and Daxter 1.3%; on b74141a against f35bacc: God of War on
the ship 1.7% more, Jak and Daxter in game 0.8%, and Castlevania in Azahar
1.4-2.3%; d2afec5 then God of War on the ship 1.7-2.7% more. 1.4 takes
262ad73: Index-Driven Vertex Shading on v7 (98a8fdf), one Indexed Vertex job
per draw instead of a Vertex and a Tiler job, as libmali does
(`MALISX2_V7_IDVS=0` for the old pair); Castlevania 1.9 and 5.6% faster, the
PS2 games within the spread. It changes malisx2's pipelineCacheUUID, so after
the update every game compiles its pipelines once more on malisx2. With LTO and a profile it compiled Castlevania's 368 pipelines in
7.4 s instead of 8.1 (2026-10-25).

**Dolphin on malisx2 (1.3.1).** Two things kept Dolphin off malisx2 in 1.3.
Its Vulkan backend makes a pool of 512 occlusion queries at start and gave
up the whole backend when malisx2, which had timestamp pools only on the job
manager, refused it ("Failed to create query pool"). And without geometry
shaders and wide lines it expands lines in the vertex shader, reading the
other end of a line as `input_buffer[vertex_id - 1]`, while malisx2's v7
Vertex job shades every index from the draw's smallest to its largest, those
no index uses as well: for one of them the read went 16 bytes before Dolphin's
vertex buffer and faulted the GPU (ND Demo, its first draw into the EFB).
malisx2 0488ddb accepts occlusion pools (every result 0, as with perf queries
off) and 80994d9 bounds-checks storage-buffer reads in v7 vertex shaders;
`dolphinsa-patch-014` lets Dolphin run without the pool when a driver refuses
it, with perf queries off (their results read 0; with libmali nothing
changes). On the console: ND Demo 41 fps, Metroid Prime runs and draws right;
other GameCube games are not tried yet (TODO.md, "Dolphin on malisx2").

**malisx2 0.3.1 (4c91f3c, in 1.5).** Upstream's 0.3.1 advertises dynamic
rendering (with depth/stencil resolve and render pass 2), timeline semaphores
and events, and answers occlusion queries for real. A program that takes
another path when it sees them takes a new one, so on 2026-10-31 everything
that runs on Vulkan here was tried on it as a user who picks MALISX2 gets
it: vulkaninfo lists the four extensions; PPSSPP (Final Fantasy, Street
Fighter Alpha 3) 60 fps, flycast (Crazy Taxi, the 240p Test Suite) 60,
Atomiswave's KOV7 30 as before, Azahar's Super Mario 3D Land 60, Dolphin's
ND Demo 46, the Mina the Hollower port 60; no GPU faults. The malisx2
session checked Luigi's Mansion 2, Castlevania, ARMSX2 and Metroid Prime.

**malisx2 0.3.2 (467251a, in 1.7).** Upstream's 0.3.2 and four v7
commits of pjperez' fork (malisx2's docs/changes.md). What a user sees: the
shader cache ID changes (8f2c44eb427e), so every game compiles its pipelines
once more on its first start after the update, and ARMSX2 keeps the old cache
files beside the new ones. The tiler heap ring starts at 4 slots and grows to
16, never shrinking: in God of War it grew to 8, GPU memory 182 MB against
150 (the malisx2 session). Speed, LTO and PGO against 1.6's library: God of
War from the owner's save 26.5-27.6 vsyncs a second on 1.6's, 26.2-28.8 on
this one; Jak and Daxter 40-43 on both (TODO.md, "For 1.7"). As a user who
picks MALISX2 gets it, on 2026-11-04: Azahar's Castlevania and Super Mario
3D Land, PPSSPP's Final Fantasy, flycast's Crazy Taxi and Dolphin's ND Demo
start and draw right, no crash lines, no GPU faults.

**malisx2 bde09ad (in 1.7).** 0.3.2 with three changes to Bifrost's shader
compiler (Mesa 81f988c): spill slots aligned, if conditions known from
uniforms folded, a loop's "PC == label" flags from one counter, and cheap
values recomputed where they are used rather than kept in registers. Luigi's
Mansion 2's intro now runs at libmali's rate (the malisx2 session). The other
games tried run as on 467251a (TODO.md, "For 1.7").
`BIFROST_MESA_DEBUG=nofoldif,noloopflags,notreeremat` turns the three passes
off, for telling whether one of them is behind a wrong picture; the pipeline
cache does not take that variable into its key, so with it set
`MALISX2_NO_PIPELINE_CACHE=1` is needed too.

**malisx2 083892f (1.7's image rebuilt with it).** Two more changes to
how Bifrost's shader compiler spills (Mesa a63666c): a spilled phi takes its
sources' slot, and a shader that spills is compiled again with more
registers to spare. Shaders that do not spill come out the same. Luigi's
Mansion 2 from the malisx2 session's savestate 12.4 -> 13.0 fps, the other
games tried as on bde09ad (TODO.md, "1.7 rebuilt with malisx2 083892f"). The shader cache ID
changes again, so each game compiles its pipelines once more after the
update.

**malisx2 0.4.0 (2a2a2cd, in 1.8).** Upstream's 0.4.0 merged whole, with our
indirect draws through IDVS on top; Mesa as before (3b0e036). It brings what
upstream wrote for the G52 and every GPU: synchronization2, more dynamic state,
local read, descriptor indexing, 8- and 16-bit storage, events, indirect draws
and dispatches, BC textures. It also carries 0.3.3's fixes, in master from
2026-11-07 (11aba31) but in no image: the v7 tiler heap's Top at the end of its
region (ARMSX2 at 3x lost the device in God of War), and instanced draws that
read per-instance attributes from firstInstance. Against 11aba31, on a profile
retrained for it: God of War +0.8%, Jak and Daxter +1.2%, Castlevania within
the spread, the malisx2 session's fitest 12 of 12 (README.md, "New in 1.8").
The shader cache ID changes, so each game compiles its pipelines once more
after the update. After 1.7 -> 1.8 the God of War demo runs on it as ES
starts it.

**malisx2 0.4.1 (02ca776; in the third 1.9 test build only, no release has it).** Upstream's 0.4.1 merged
(seven commits by pjperez, written for Vita3K); Mesa (3b0e036) and the profile
(2026-11-08's) as before: the draw path is not touched, only the functions
that compile shaders and enumerate devices miss their profile data. What it
changes: buffer device addresses and std430 uniform buffers on v7; a shader
that reaches a binding its pipeline layout does not have now fails to build
with an error, where it read past the layout and could take gigabytes of
memory; two more extensions listed on Android. For ARMSX2, Dolphin and Azahar
on the G52 the speed is the same. The malisx2 session measured it on the
console on 2026-11-11 (the 1.9 test build, its own build of this code against
0.4.0's, and the lib of 1.8's image, which matched 0.4.0's driverInfo and
cache ID): God of War 17.66/18.00 against 17.77-18.05, Jak and Daxter 14.29
against 14.25-14.48, Castlevania level at 19.0-19.5, fitest 7 of 7 and 12 of
12 indirect, no GPU fault. driverInfo says 0.4.1 and the shader cache ID
changes (822e9997-... for 56b0bba4-...), so each game compiles its pipelines
once more after the update. The second 1.9 test build (20261109210946) has
0.4.0: the pin moved after it. The third (20261111204040, 2026-11-12) has it
as the recipe built it: 15522496 bytes, sha256 b5022adb..., driverInfo
0.4.1.sb66da8550014 and the cache ID above on the console; the malisx2 session
compared the file with its own build of the same code (the same driverInfo,
cache ID and entry points; the differences are those of another clang, as with
earlier releases). On the console after the update: God of War and Jak start
on it, GameCube and 3DS as before, no GPU fault.

**malisx2 0.5.0 with the whole FAU block for fragment shaders (86b16a8, in
1.9).** Upstream's 0.5.0 merged (the Mali-G610 and G710 and the
other Malis of arches 7 to 11: nothing new for the G52), and one change of
ours: a shader's uniform words go into the whole FAU block, 64 words where 32
were, for fragment shaders; vertex shaders keep 32. Mesa (3b0e036) and the
profile (2026-11-08's) as before. The malisx2 session's numbers on the
console, 2026-11-12, its build of this code against 0.4.1's (LTO and the
profile in both):

| | 0.4.1 | 0.5.0 + FAU |
|---|---|---|
| God of War, 1x, frames 100-800 | 18.25 | 18.21 |
| ND Demo (GameCube), frames 300-1300 | 46.77 / 46.84 | 47.59 / 46.81 |
| ND Demo, frames 1300-2100 | 50.53 / 49.69 | 50.69 / 49.59 |
| Castlevania (3DS), frames 60-360 | 19.03 / 18.97 | 19.59 / 19.55 (+3.0%) |
| Castlevania, frames 360-660 | 19.36 / 19.50 | 20.20 / 19.69 (+2.7%) |

fitest 7 of 7 and 12 of 12 indirect, no GPU fault, no device lost. Metroid
Prime and Jak were level on the build before the last one (64 words for both
stages), and ARMSX2's shaders do not change with it. With 64 words for vertex
shaders as well (`MALISX2_V7_UBO_PUSH_VS=64`) Castlevania gains 4.5% and
Super Mario 3D Land at 3x stays at 29.3, but the ND Demo loses 2%, so only
the RetroArch launcher sets it, and only for the Azahar core (the owner's
word, 2026-11-12), as ARMSX2's launcher sets MALISX2_V7_FP16. driverInfo says
0.5.0 and the shader cache ID changes (7b4bf7cb-... for 822e9997-...), so
each game compiles its pipelines once more after the update. The third 1.9
test build (20261111204040) has 0.4.1; 1.9 as released (20261112155920) has
0.5.0.

**malisx2 with upstream's main after 0.5.0 (in 1.10: our fork's 4636921, which merges upstream's b5bc81a).** Seventeen
upstream commits after 0.5.0, without a tag, most of them v7 work done for
Vita3K. A pipeline barrier's requirements are worked out one barrier at a
time, so a pass's tiling no longer waits for the fragment work of the pass
before it; the tiler heap ring grows in one more case; transfers that would
wait for fragment work run on the fragment slot; an indexed draw with the
indices of the one before reuses its range; a vec4 global load is one
instruction. Mesa stays at 3b0e036. The profile is new (2026-11-13's, the
same training set): 2026-11-08's lost the draw path on this code.
driverInfo still says 0.5.0 (`v1.r44p1-malisx2.0.5.0.s57ef6690777f`); the
shader cache ID changes (41f9e0da-... for 7b4bf7cb-...), so each game
compiles its pipelines once more after the update. The Azahar launcher's
`MALISX2_V7_UBO_PUSH_VS=64` stays, and there is no new knob. The malisx2
session's numbers on the console, 2026-11-13, its build of the merge with the
new profile against 0.5.0 as 1.9 has it (LTO and a profile in both, three
runs each with the order turned):

| | 0.5.0 | the merge |
|---|---|---|
| God of War, 1x, frames 100-800 | 17.72 / 18.10 / 17.78 | 17.84 / 17.79 / 18.28 |
| Jak and Daxter, 1x, frames 100-800 | 14.39 / 14.60 / 14.47 | 14.40 / 14.45 / 14.51 |
| Castlevania (3DS), frames 60-360 | 18.78 / 18.83 / 18.86 | 19.06 / 19.17 / 19.32 (+1.9%) |
| Castlevania, frames 360-660 | 19.85 / 19.89 / 19.41 | 19.28 / 20.34 / 20.43 (+1.5%) |
| ND Demo (GameCube), frames 300-1300 | 46.70 / 46.70 / 46.55 | 46.55 / 46.52 / 47.29 |
| ND Demo, frames 1300-2100 | 46.65 / 48.59 / 47.96 | 47.91 / 48.39 / 48.78 (+1.3%) |
| Metroid Prime (GameCube), frames 300-1300 | 43.70 / 43.58 / 43.70 | 43.67 / 43.70 / 43.67 |

In Castlevania the vertex and tiler work now runs beside the fragment work:
a frame has only the vertex slot busy for 4.7-5.4 ms where it was 12.6, and
both slots busy for 11.0-12.4 ms where it was 5.2. The gain in frames is
smaller than that: the CPU was dropping its clock in those rounds (the SoC at
73-74 degrees with both builds). PS2 and GameCube are within the spread. GPU
memory is the same, fitest passes 7 of 7 and 12 of 12 indirect, bctest its 6
formats, Castlevania's frames match, no GPU fault and no device lost. These
are the malisx2 session's builds; the image's recipe builds the same commit
with the same profile.

**malisx2 0.5.1 (eb79fed, in 1.11).** Upstream's 0.5.1 (308fe12) merged by
the malisx2 session: on v7 logicOp, wide lines, shaderDrawParameters, 8-bit
indices, primitive list restart, float controls, custom border colours,
mirror clamp to edge, non-seamless cube maps; the 1555 formats
(R5G5B5A1/B5G5R5A1) are sampled and rendered; image-to-buffer copies go
through a linear render target; a vertex shader's stores are kept to the
vertices an indexed draw names. Mesa moved to its November base (75e8561,
branch rg52mini-20261117 of our Mesa fork: our compiler changes rebased; upstream
now aligns Bifrost's spill slots itself). The profile is new (2026-11-17's,
the same training set): 2026-11-13's loses 8.9% of its weight on this code.
driverInfo says 0.5.1 (`v1.r44p1-malisx2.0.5.1.s06974f03ff30`); the shader
cache ID changes (6ff1e8cc-...), so each game compiles its pipelines once more
after the update. The launchers are unchanged (`MALISX2_V7_UBO_PUSH_VS=64` for
Azahar stays). The malisx2 session's numbers on the console, 2026-11-17, its
build (LTO and the new profile) against 4636921 as 1.10 has it, three rounds:
God of War 17.89 against 18.00, Jak and Daxter 14.40 against 14.47,
Castlevania 20.15 against 19.84, the ND Demo and Metroid Prime level, all
within the spread; fitest 7/7 and 12/12 indirect, bctest 6/6, no GPU fault
and no device lost, Castlevania's and Mario's shaders the same to the byte.
Which 1555 formats Azahar and PPSSPP now pick was not looked into; the owner
played 3DS and PSP games on this build on 2026-11-17 and saw no change in
their menus and 2D pictures.

**malisx2 867b5fd (2026-12-20, in 1.14)**, 28600a5 with one
compiler commit (Mesa 96d7aa42, branch `rg52mini-20261220` of
mamaich/armsx2-turnip-rg52mini): a texel buffer fetch in a fragment shader
compiles to one LD_ATTR. The malisx2 session's A/B on the console, the rounds
at equal clocks (CPU 1800/2016 MHz, GPU 900 MHz): Luigi's Mansion 2, 18.56 and
18.57 fps before, 19.45 and 19.41 after (+4.7%); Castlevania: Lords of Shadow -
Mirror of Fate, at its 60 fps cap, unchanged (GPU busy 16.31 ms a frame before
and after), the grabs match. (A first report of -5.5% GPU time in Castlevania,
and -4 to -5% in Luigi's Mansion 2, was a measuring error of their bench: the
counters' 20 s window was divided by the frames of a 19.6 or 20.7 s one. They
corrected it on 2026-12-20; the fps figures were not affected.) Their tbtest gives the CPU's values bit for bit, out of bounds reads
included; fitest, fitest2, bctest, rbtest and ztest pass, no GPU fault.
`BIFROST_MESA_DEBUG=nobufattr` turns the change off. The same profile
(`malisx2-20261216`). A new shader cache ID (driverInfo s656aa265b46a), so
each game compiles its pipelines once more.

**malisx2 28600a5 (2026-12-19, in master for 1.14 until 2026-12-20)**, 0.7.1 with the malisx2
session's work of that day, the same profile (`malisx2-20261216`). Mesa
5697a07a: one more compiler commit, the liveness pass keeps its SSA live count
along, so Super Mario 3D Land's 855 pipelines compile cold in 7.6 s instead of
10.2 with the same code out (3978 stages compared). e602b16: on v7 an upload
into a sampled AFBC image of a BGR-ordered format (`R5G6B5_UNORM_PACK16`, which
the hardware holds as B5G6R5, and `B8G8R8A8`) is a render pass whose target
took the image's own swizzle on top of the shader's stored order, so red and
blue came out exchanged. Azahar uploads its RGB565 screens as they are after a
state load: in Super Mario 3D Land about ten frames with red and blue
exchanged (blue coins, a grey-blue floor) in 12 to 18 of 25 loads on 0.7.1,
none in 8 loads on the fix (kmsgrab at 60 fps; the owner saw it too). The
copy pass now writes the plane in the format's RGB twin; the malisx2
session's rbtest checks full and partial 565 and 8888 uploads bit for bit.
Their A/B against 0.7.1 (770ef92): God of War 21.6 against 21.9 fps, Jak and Daxter
16.78 against 16.84, Castlevania 16.84 against 16.80, Super Mario 3D Land
uncapped 121.8 against 123.1, all within the spread (Castlevania on the
recompiler with the frame limit on, ours: 20.9 against 20.3 on 9e123e0); fitest, bctest, ztest
pass, no GPU fault. A new shader cache ID (driverInfo s40787f1642ab), so each
game compiles its pipelines once more.

**malisx2 0.7.1 (9e123e0, in master for 1.14 until 2026-12-19).** Upstream's 0.6.2, 0.7.0 and
0.7.1 (11f03ca) merged by the malisx2 session (b802f9f), handed over on
2026-12-16; the owner: "if within the noise, we update". For v7: draw jobs of
a pass overlap (no Dependency 2 on the previous job) under a controller that
steps in only while the host's waits on the GPU take over 5% of a 100 ms
window (level 0, the old chain, otherwise; `MALISX2_JM_OVERLAP=0/1/2` pins a
level, `MALISX2_MEASURE=overlap` logs it), our IDVS jobs following it as
upstream's tiler jobs do; timestamps where Arm's driver puts them; null
descriptors (a null dynamic uniform buffer pointed at address 0); subgroup
operations, fp16, int64 and 16-bit shader inputs and outputs, Vulkan 1.3
shader features, depth clip enable, `VK_EXT_host_image_copy`,
`VK_KHR_pipeline_executable_properties`, 64-bit buffer and shared atomics;
1555 render targets written as A1B5G5R5 (the channels were swapped), RGB16
filtered nearest only; a command buffer twice in one submit no longer loses
the device; shader TLS buffers from a device pool by size class; multiview;
AFBC read four blocks a call in copies; the `MEM_ALLOC` fallback on kbase
without `MEM_ALLOC_EX`. Mesa moved to upstream Mesa of 2026-12-03 (bmdhacks
2b7d7b5) with our 15 compiler changes unchanged (`git range-diff`: all
equal): branch rg52mini-20261216 of our Mesa fork, 027bf0f.
`VK_EXT_extended_dynamic_state3` (new upstream) is hidden on v7 unless
`MALISX2_V7_EDS3=1` (afeafe6): the Azahar libretro core puts it in its own
list whenever the physical device offers it, but under RetroArch the device
is RetroArch's, created through the libretro negotiation without it, so the
function pointers stay null and the first `vkCmdSetColor...EXT` jumps to 0
(Super Mario 3D Land and Luigi's Mansion crashed in 8 to 14 s, with 1.13's
core and a bench build alike). The real fix is in the core (ask for the
extension in the negotiation, or not use it under RetroArch): TODO.md. The
profile is new (2026-12-16's, the same training set, taken on afeafe6;
2026-11-27's would lose 24.6% of its weight on this code: the draw path and
Mesa's NIR algebraic matching). driverInfo says 0.7.1
(`v1.r44p1-malisx2.0.7.1.s2fda1a333c79`); the pipeline cache UUID changes
(c1c65322-088e-9347-a791-a9225707b6b2), so each game compiles its pipelines
once more after the update. The launchers are unchanged. The malisx2
session's numbers on the console, 2026-12-16 (the console freshly flashed,
newer ARMSX2 and Azahar than on 2026-11-27, so not comparable with those),
its build of afeafe6 with the new profile against e7778ed with 2026-11-27's
(LTO and a profile in both, warm, two rounds with the order turned): God of
War 27.13/26.04 fps against 26.43/27.01, Jak and Daxter 16.67/16.76 against
16.62/16.72, Castlevania 51.9/50.7 ms of GPU a frame against 49.1/51.3,
Metroid Prime 37.74/37.25 against 37.20/36.95, all within the spread; the ND
Demo 35.34/35.34 against 33.98/33.67, 4% faster in every round. The overlap
controller leaves level 0 only in Castlevania (level 2 in 340 windows of 346),
within the spread there. fitest, bctest and the depth-copy test pass, no GPU
fault, no kbase job error. Left for the 1.14 build: its library against the
session's (9d4c0e56...), `vulkaninfo`'s UUID, a smoke run on both drivers.

**malisx2 0.6.1 (ea6960d, in master for 1.14 until 0.7.1 replaced it on
2026-12-16).** Upstream's 0.6.0 and 0.6.1
(9fbc7da) merged by the malisx2 session (c37d311), handed over on 2026-11-28;
the owner the same day: into 1.14, or a newer one if it comes soon. For v7:
forward pixel kill only for draws whose blending writes every colour target;
the job manager's atom stride probed on any kernel (on the RG52 Mini the log
says "64-byte atoms (stock kbase): the kernel refused stride 72", as meant);
formats with a 3, 6 or 12 byte texel are vertex formats only;
`VK_KHR_maintenance4`, `format_feature_flags2`, `copy_commands2`,
`load_store_op_none`, pipeline creation feedback and cache control, host
query reset. AFBC D32 depth planes are copied as upstream copies them
(e7778ed: as R32F depth through the copy pass's depth target, where ours went
as RGBA8 blocks through a colour target; the copy test reads back the same
bits either way, and no game of the set makes such a copy); AFBC for sampled
textures stays ours (upstream compresses attachments only). The rest is for
other GPUs (Vulkan 1.2/1.3 on v9-v12, geometry and tessellation on v10-v12).
Mesa as in 0.5.1 (75e8561). The profile is new (2026-11-27's, the same
training set, taken on c37d311; 2026-11-17's would lose 0.2% of its weight on
this code). driverInfo says 0.6.1; the shader cache ID changes
(1e9d66c5-40fc-9b3e-1417-abc041016fbb), so each game compiles its pipelines
once more after the update. The launchers are unchanged. The malisx2
session's numbers on the console, 2026-11-27, its build of c37d311 with the
new profile against 1.11's code with 2026-11-17's (LTO and a profile in
both, warm, two rounds with the order turned): God of War 17.74/18.07/18.22
against 17.15/17.92/17.82, Jak and Daxter 14.36/14.21/14.41 against
14.39/14.36/14.30, Castlevania on 1.13's Azahar 48.5-48.9 ms of GPU a frame
against 47.8-50.0, the ND Demo and Metroid Prime level: all within the
spread. The same GPU memory, fitest 7/7 and 12/12 indirect, bctest 6/6 and
the depth-copy test pass, no GPU fault, no device lost, the shaders of
Castlevania and Super Mario 3D Land the same to the byte as 1.11's. Left for
the 1.14 build: its library against the session's (fc2f4e8b...), `vulkaninfo`'s
UUID, a smoke run on both drivers.

**Arm's driver against malisx2 in Azahar at a raised resolution (2026-11-09).**
Super Mario 3D Land as ES starts it, flips over 30 s, the owner's settings with
`citra_resolution_factor` raised through a copy. The title demo, three rounds
each, the order flipped every round: at 2x Arm's driver 40.5 fps, malisx2 39.9
(both on vsync's 40 step, 60 x 2/3); at 3x 24.1 against 21.4 (+13% for Arm's).
The owner's savestate (in a level, two rounds): at 1x both 60; at 2x Arm's 60,
malisx2 44-46. malisx2 used 2-3 points less CPU of the four cores (13% against
15-19%). With vsync off the numbers were the same: both drivers present in FIFO
on this display, so a frame rate under 60 keeps vsync's steps.

**`mali ff320000.gpu: Stride 72 passed to job_submit isn't supported by the
kernel` in dmesg is harmless.** malisx2 sends one JOB_SUBMIT with 72-byte atoms
when it opens a kbase context (each start of a game or emulator on it), to
recognise MediaTek's kbase with its `frame_nr` field; Rockchip's answers
EINVAL and prints this line, and malisx2 goes on with 64-byte atoms. Upstream's
probe (bmdhacks 1f0b997, 2026-10-07), in 1.6's 428b5b2 as well: one line a
start, nothing on screen or in the speed (the malisx2 session, 2026-11-06).

**The DuckStation core on RetroArch's Vulkan driver crashed on malisx2**
(SIGSEGV before its first frame), with 1.4's malisx2 and with 4c91f3c alike;
on libmali it ran (Hover Racing, 50 fps). RetroArch's driver is `gl`, so it
took a user who set it to Vulkan and picked MALISX2 for PS1. The malisx2
session found two causes, one after the other. RetroArch makes a 0x0 image
for a core that has given no frame yet and asks its memory without checking
that the image was made; malisx2 6405617 lays an image with a zero extent out
as 1x1, as libmali takes it. Then RetroArch remakes its swapchain, and Mesa's
display WSI freed the old one with a page flip pending, whose handler read
freed memory; Mesa 37083d3 waits for the flips first, up to 1 s. Fixed in
428b5b2, which 1.5 ships; checked on the console (2026-10-31): Hover Racing on
RetroArch's Vulkan driver at 50 fps, as on libmali; PPSSPP, flycast, Azahar,
Dolphin, ARMSX2 and the Mina port start and quit on it, as fast as before.

## gl4es ports rendered black into their own textures: gl4es-fix (after 1.0)

**The problem (1.0 and earlier).** In Don't Starve the HUD showed, but the
world was black. It is a PortMaster port on box64 and gl4es, which turns the
game's OpenGL 2.1 into GLES2 for libmali. Vulkan and the rotate layer play no
part in it.

**The cause.** The game renders into textures of its own (FBOs), the light
map among them, and asks for `GL_LINEAR` on them. A trace of the GLES calls
gl4es makes showed the following.
- gl4es creates each such texture with `glTexImage2D` of level 0 without data.
- gl4es never passes the minifying filter down to the driver.
- All 13 render-target textures of the game stayed at the GLES default,
  `GL_NEAREST_MIPMAP_LINEAR`.
- They have no mipmaps, so they are incomplete, and sampling an incomplete
  texture returns black.

Don't Starve multiplies the world by the light map, so the world was black.
The postprocess pass also reads the scene through such a texture.

The trace: every FBO was complete (`GL_FRAMEBUFFER_COMPLETE`). The light map
was cleared to daylight (1.0, 0.9, 0.62). Forcing full light in the world
shaders brought the world back, and so did giving the textures `GL_LINEAR`
underneath gl4es, with lighting and shadows intact.

gl4es keeps its own copy of each texture's sampler state and calls
`glTexParameteri` only when its copy differs from what it last sent; for
these textures the copy and the driver disagree. The upstream report is
drafted in `gl4es-fix/UPSTREAM.md`.

**The fix.** `gl4es-fix/` builds a `libGLESv2.so.2`
(`/usr/lib/aarch64-linux-gnu/gl4es-fix/`):
- it forwards every `gl*` of the image's libMali; the forwarders are generated
  from its symbol table at build time;
- after a `glTexImage2D` of level 0 without data, it sets `GL_LINEAR` if the
  texture is left with a mipmap filter.

That turns a texture that could only read black into a working one. A program
that allocates level 0 empty, builds mipmaps itself and never sets the filter
again would lose mipmap filtering on it: a softer picture, not a broken one.

gl4es loads its GLES library from `LIBGL_GLES`, and nothing else reads that
variable. `portmaster-e2big.sh` adds to `mod_dArkOS.txt` an export of it,
unless the port set its own. So only ports on gl4es get the fix. EmulationStation,
RetroArch, SDL and native ports keep linking libmali directly.

**Don't Starve, port side.** The postprocess shaders also failed to compile
under gl4es ("S0020: Array subscript too big"): `SAMPLER[SAMPLERCOUNT]`, with
`SAMPLERCOUNT` a sum of nested macros, came out as 2. Writing the number into
each `postprocess*.ksh` fixes them. That is a change to the game's data on the
card, not to the image. The cause, found on 2026-10-25, is gl4es's own shader
preprocessor: it substitutes `#define`s from both branches of an `#if
defined(...)` it does not evaluate (TODO.md, gl4es; the patch is in
`gl4es-fix/`). Ports bring their own gl4es, so the image now has a fixed one:
- `build_gl4es.sh` builds gl4es (pinned commit, the patch, built as
  PortMaster's are: no X11, GLX stubs, its EGL wrapper, GBM) into
  `/usr/lib/gl4es`;
- gl4es ports source `libgl_${CFW_NAME}.txt`, else `libgl_default.txt`, and
  PortMaster has no dArkOS one, so `portmaster-e2big.sh` writes
  `libgl_dArkOS.txt`: the default file's lines, then `/usr/lib/gl4es` for a
  port that has no `gl4es` or `gl4es.aarch64` folder of its own;
- so a port's own (broken) gl4es still wins, and renaming its gl4es folder
  (`gl4es.off`, so it can be put back) or deleting it is all a user has to do
  to take the fixed one; the release notes say so. Without it, the loader would
  find Debian's `libGL.so.1`, which needs X. Our Don't Starve script already
  looks in `/usr/lib/gl4es` after its own folder.

Checked on the console with Don't Starve, bloom and distortion switched on:
with the port's gl4es the screen stays black: 6 of the 8 postprocess shaders,
which the game compiles at start whatever the settings, fail with S0020, and the
one it then draws the frame with is among them. With the folder renamed the
port takes `/usr/lib/gl4es`, all 8 compile and a loaded save looks right. With
bloom and distortion off, as the port runs by default, the frame goes through
the plain shader, one of the two that compile on the port's gl4es.

## The "overclock" governor (after v10062026)

EmulationStation's governor list for emulators (per system, per game, and the
default) is now: performance, **overclock**, ondemand, powersave. The mode is
taken over from GammaOS Next, where it proved stable.

| | performance | overclock |
|---|---|---|
| CPU label (real on bin L3) | 2016 (~2007 MHz) | 2208 (~2135-2165 MHz) |
| GPU label (real) | 900 | 1000 (~960 MHz) |
| memory | performance | performance |
| soc-thermal trips | 75/85 C | 83/93 C |

**Parts:**
- **The BL31 table with the 2208/1000 labels.** It is already in
  `BSP/uboot-rg52mini.img` (uboot-oc-stocktee-shmkept). BL31 only takes
  rates it has, and the kernel clamps to its SCMI list.
- **The OPPs, cherry-picked from the GammaOS kernel** (kernel_rk3562
  `cc3acb8c3`, `76814b747`, `8311d0e31`):
  - CPU 2208 MHz at 1.15 V, `turbo-mode`, so the kernel never picks it
    while cpufreq `boost` is 0;
  - GPU 1000 MHz at 0.975 V;
  - the 2016 MHz step on bin L3 at 1.125 V instead of 1.100 V. At 1.100 V
    it really ran at ~1950 MHz (~1910 when hot); this is in every mode.
- **The Mali `POWER_DOWN_FREQ` of 300 MHz.** It is already in the kernel and
  is required: the overclock table has no GPU 200 MHz (see above).
- **`/etc/udev/rules.d/99-gpu-oc-cap.rules`.** Devfreq has no turbo flag and
  allows the top step from the start, so the GPU is capped at 900 MHz as
  soon as it appears, before the boot animation.
- **`scripts/perfoc on|off|status`.**
  - `on` sets boost, the CPU, GPU and memory governors and ceilings, and
    raises the trips;
  - `off` undoes the boost, the GPU ceiling and the trips, and leaves the
    governors to perfmax and perfnorm;
  - `perfmax overclock` calls `on`, and falls back to performance where the
    OPPs or the table are missing;
  - every other governor, `perfnorm` (game exit and boot) call `off`, so
    overclock never outlives a game or a reboot.
- **ES:** `build_emulationstation-rk3562.sh` adds "overclock" to the fixed
  list in `es-app/src/SystemData.h`. The cache key gets `_oc`.

**Thermal trips.** In overclock they are 83/93 C, not off:
- above 95 C, `rockchip,high-temp` drops the CPU to 1800 MHz until the chip
  cools below 90 C;
- the GPU has no such limit, so power_allocator stays on;
- the 10 C window stays as it is, because the kernel computes the
  regulator's coefficients from the boot-time trips.

**Tested on the device**, with the new DTB swapped into /boot:
- **After boot:** `boost` is 0, 2208000 is only a boost frequency,
  `cpuinfo_max` is 2016000, the GPU `max_freq` is 900000000 with 1000000000
  listed, and there is no "failed to set power down rate".
- **CPU speed:** the same Python loop pinned to one core took 4.26 s in
  performance and 3.97 s in overclock (+7.4 %, matching ~2007 -> ~2150 MHz
  real). So BL31 does take the label.
- **In a game:** DSperate (Pokemon demo) was started through
  `perfmax overclock` and ran for 3 min at CPU 2208 and GPU 1000 with boost
  1. It reached 60 C, far from the trips.
- **After the game:** perfnorm brought back boost 0, the GPU on
  simple_ondemand with a 900 MHz ceiling, and the GPU idle at 300 MHz.

**2208 MHz outlived the game, up to 1.14 (fixed in 1.15).** Once boost has
been on, this kernel keeps `cpuinfo_max_freq` at 2208000 after `perfoc off`
turns boost off (the turbo OPP stays usable; only a reboot puts 2016000
back). `gpu-cpucap` (since 2d09078) took the CPU's top from that file, so
every "performance" game after an "overclock" one ran at 2208 MHz with the
75/85 C trips, and perfnorm left a 2208 ceiling for ondemand on the desktop.
Found on 2026-12-23 from the armsx2 session's runs (Burnout 3 at 2208 under
"performance" in one window, at 2016 in the next, after a reboot). Now
`gpu-cpucap` takes the highest ordinary step while boost is off, and
`perfoc off` puts the ceiling back on it. On the console, overclock then
performance (with and without perfnorm between): 2208 under overclock,
2016 after it, ondemand up to 2016.

**Not yet checked:**
- the ES menu entry on screen; the ES of 1.2 does have it in its list
  (performance, overclock, ondemand, powersave);
- a long session in a heavy game;
- other boards: GammaOS measured bin L3, and a chip that does not take
  2208/1000 shows it only in this mode.

## A desktop-fullscreen window got a scaled surface — in 1.0 to 1.2, fixed in 1.3

Seen on 2026-10-19 with a GTA San Andreas port (the gtasa Android wrapper, R36S
lineage): only the lower left of the picture, about a quarter, magnified to the
whole screen. Its `config_gtasa.txt` has `screen_width -1`, `screen_height -1`
("screen mode: AUTO"), and then it creates its window with 0x0 and
`SDL_WINDOW_FULLSCREEN_DESKTOP` and takes `SDL_GL_GetDrawableSize`, which was
right: 1280x720. The surface under it was not. `sdl2-patch-0008` (scaled modes)
picks the mode closest to the window's size when the window is made, which for
0x0 is the smallest scaled mode, 640x360, and its check for fullscreen,
`(flags & SDL_WINDOW_FULLSCREEN) == SDL_WINDOW_FULLSCREEN`, holds for
FULLSCREEN_DESKTOP too, which has that bit. So the GBM surface was 640x360, the
game drew a 1280x720 viewport into it, and the RGA pass scaled the 640x360 it
got onto the panel. Scaled surfaces are now for exclusive fullscreen only
(`(flags & SDL_WINDOW_FULLSCREEN_DESKTOP) == SDL_WINDOW_FULLSCREEN`).

The size changed under the app: SDL said 1280x720 until the first swaps, where
KMSDRM remakes the surfaces it marked dirty, and the scaled size after them. So
any desktop-fullscreen window asked for smaller than the panel was hit, if the
app took the size once. On the device, with a GL window, its drawable before
and after the context and after three swaps, against EGL_WIDTH/HEIGHT:

| window asked for            | 1.2 SDL, after the swaps | fixed SDL          |
|-----------------------------|--------------------------|--------------------|
| 0x0, FULLSCREEN_DESKTOP     | 640x360 (1280x720 before)| 1280x720 all along |
| 640x480, FULLSCREEN_DESKTOP | 640x480 (1280x720 before)| 1280x720 all along |
| 854x480, FULLSCREEN         | 854x480                  | 854x480            |

The gtasa port, back on AUTO, was whole with the fixed library. A 0x0 window in
exclusive fullscreen still gets 640x360, the smallest mode SDL finds for it, but
SDL says so from the start.

On 1.0 to 1.2, give such a port its size: for gtasa, `screen_width 1280` and
`screen_height 720` in `config_gtasa.txt`, which made it whole on the device.

## SDL2 under KMSDRM re-raised every SIGSEGV (fixed in our SDL after v10062026)

Found with the native Halo: Combat Evolved port (kirklandsig's
halo-ce-anbernic-rg35xx, built for Knulli and aurknix), which crashed on
dArkOS at "starting main menu music" and runs with the workaround below.

**What happens.** When SDL2 reads the keyboard through evdev on a console — the
KMSDRM case, a program run as root or with access to the VT — it mutes the
console keyboard (`KDSKBMODE K_OFF`) and, so that a crash cannot leave the
console dead, installs `kbd_cleanup_signal_action` for the fatal signals,
SIGSEGV and SIGBUS among them (SDL 2.32, `src/core/linux/SDL_evdev_kbd.c`).
That handler does not look at the fault: it puts the previous handler back,
restores the keyboard and calls `raise()`. A program that expects SIGSEGV as
part of normal work therefore never sees the real fault. Its own handler gets
the re-raised signal instead — `si_code` SI_TKILL, the PID where the fault
address should be — cannot recognise it, and treats it as a crash.

Halo protects some of its guest pages read-only to notice writes (texture
write-watch, `port/android/host/host_memory.c` upstream); the first write
faults, and the game's handler is meant to unprotect the page and carry on.
Under gdb on the device: `host_memory_watch_protect` makes 0x8605d000
read-only, the guest writes to it, and `tgkill(SIGSEGV)` then comes from
`libSDL2` inside the signal handler. Under Wayland SDL does not touch the
console keyboard and installs nothing, which is why the port worked there and
why its author found that it "only works with SDL2 on Wayland". The bundled
libmali and the SDL build make no difference; both were swapped and tested.

**Workaround:** `SDL_NO_SIGNAL_HANDLERS=1` in the program's environment. SDL
then skips `kbd_register_emerg_cleanup`; the cost is that a crash can leave the
console keyboard muted until the next reboot (EmulationStation does not use
it). For Halo that is one line in `Halo.sh`, which its author can carry for
every KMSDRM system. `SDL_INPUT_LINUX_KEEP_KBD=1` avoids it as well, by not
muting the keyboard at all.

The same applies to anything else that relies on its own SIGSEGV handler under
SDL on KMSDRM: emulators with fastmem or JIT fault tricks, box64, Mono.

**Fix, in our SDL from the image after v10062026:**
`rk3562_core_builds/patches/sdl2-patch-0007-evdev-kbd-chain-signals.patch`.
The handler no longer re-raises. When the program has a handler of its own, SDL
calls it directly with the original siginfo and ucontext, so a handler that
fixes the fault and returns resumes the program, as it would without SDL. For
the time it runs, the console keyboard is given back, because the handler may
end the process. It is muted again only if the program goes on: SDL's handler
is still installed and the signal is not pending. A handler that decides on a
crash usually puts SIG_DFL back and raises; the raised signal stays pending
until the handler returns, and then kills the process with the keyboard
restored. Without a handler of the program's, a hardware fault returns and
repeats under the default action, so the core dump has the real address.
Signals sent with kill() are re-raised, as before.

Tested on the device with a small program and with Halo:
- the program installs its SIGSEGV handler before SDL_Init and runs three
  cases: a write-watch page, a crash with its own handler, and a crash with
  no handler;
- old SDL: the write-watch case dies, and the handler sees `si_code` -6;
- patched SDL: 1000 write-watch faults are handled with the right address;
- with both, the two crash cases end the process with signal 11, and the
  console is K_UNICODE afterwards;
- Halo, run without the variable, reaches the campaign, and SIGTERM now quits
  it cleanly (exit 0). `SDL_NO_SIGNAL_HANDLERS` had also turned off SDL's
  SIGTERM-to-quit handling, so it used to be killed (143);
- EmulationStation and DSperate (Vulkan) run on the patched library.

The console stays in K_OFF after a game exits. This is the same with the old
library and with the new one, and the same after EmulationStation is stopped,
so it does not come from this patch.

Programs that bundle their own libSDL2 still need the variable, and so do
images up to v10062026. Upstream SDL2 (release-2.32.x) and SDL3 (release-3.4.22)
still have the re-raising handler.

The SDL3 in the image (1.14 on, `build_sdl3.sh`) carries the same change,
`sdl3/sdl3-patch-0005-evdev-kbd-chain-signals.patch`, checked with the same
kind of program (TODO.md, "SDL3 itself"). SDL3 mutes the console keyboard, and
installs these handlers, only while it sees a keyboard; on the RG52 Mini with
none plugged in it touches neither.

## Build flags targeted the wrong CPU

`rk3562_core_builds` came from `rk3566_core_builds`, and the RK3566 is
Cortex-A55. This is an A53 — a different pipeline and an older architecture
level. Sixteen scripts said `-mtune=cortex-a55`, which only costs scheduling,
but `uae4arm.sh` passed `-mcpu=cortex-a55+crypto+crc` with no `-march`, which
raises the baseline to ARMv8.2-A and lets the compiler emit FP16, dotprod and
LSE atomics that this CPU does not have.

Fixed in `mamaich/rk3566_core_builds` `7290d75`. `+crc` stayed (the device
reports `CPU features: detected: CRC32 instructions`); `+crypto` went, because
AES/SHA are optional on Cortex-A53 and nothing in the device's own logs says
this part implements them.

The `uae4arm` half of that is a repository fix with no effect on this image:
dArkOS calls `builds-alt.sh` with twenty-five targets and `uae4arm` is not one
of them. Amiga on the device comes from somewhere else entirely — `amiga.sh`
runs `/usr/local/bin/amiberry.sh`, and RetroArch downloads a prebuilt
`puae_libretro.so` from `christianhaitian/retroarch-cores`. Neither is compiled
here, so neither ever saw the wrong `-mcpu`.

The `-mtune` half does reach real binaries — RetroArch, mupen64plus and the
rest — but only those that actually rebuild. See the next section.

### Prebuilt cores and one recipe still carry A55 code (2026-10-16)

Found by loading every RetroArch core on the device with null drivers and no
content, then disassembling everything in the 1.2 test image for ARMv8.1+
instructions. The Cortex-A53 has none of them. LSE atomics guarded by GCC's
outline-atomics test (`ldrb w16` / `cbz w16` just before) are fine — RetroArch,
flycast standalone, PCSX2, Dolphin have those — and Go's filebrowser tests the
CPU its own way and runs. Inline ones are SIGILL whenever they execute:

| | inline LSE | on the device |
|---|---|---|
| `same_cdi` (CD-i) | 816 | SIGILL on load |
| `mupen64plus_next` (N64) | 676 | SIGILL on load (`ldaddal` at 0x99910) |
| `flycast`, `flycast_rumble` (64-bit) | 300 | loads; a game stops within seconds, its own handler printing "SIGSEGV ... not in vram" (`ldaddal` at 0x14441e4) |
| `uae4arm` (Amiga) | 134 | not run |
| `puzzlescript` | 35 | not run |
| `mednafen_psx_hw` (Beetle PSX HW) | 21 | not run |
| `/opt/gametank/GameTankEmulator` | 82 | built here: fixed, see below |

The cores come prebuilt from christianhaitian/retroarch-cores, branch rg503,
built for the RK3566's Cortex-A55; every older build of `mupen64plus_next` and
`same_cdi` on that branch fails the same way, so this is not a regression. None
of them is a default any more: N64 starts `parallel_n64`, PSX `pcsx_rearmed`
(32-bit), and Dreamcast, Naomi and Atomiswave now the standalone flycast
(Naomi and Atomiswave used to start the 64-bit libretro one, which is why
`kov7sprt` stopped; Dreamcast the 32-bit `flycast32_rumble`, slower — see
"Dreamcast, Naomi and Atomiswave" in PERFORMANCE.md).

Four of them are now built here for the A53, by `build_a53_core` in
`build_retroarch.sh`, over the downloaded ones; each is cached by its recipe
and upstream head. All were built in a trixie arm64 chroot on 2026-10-16 and
run on the device with no unguarded LSE instruction left:

| core | change in `rk3562_core_builds` | on the device |
|---|---|---|
| `mupen64plus_next` | `mupen64plus-nx.sh` no longer turns the Makefile's a53 into a55 (c58d3ad) | AeroGauge, about 49 fps, GLES on the Mali |
| `flycast`, `flycast_rumble` | `flycast.sh` checks out 4c293f3, the commit retroarch-cores builds (master no longer takes the per_pixel patch); the RK3566 block of the Makefile patch says cortex-a53; GCC 14's new C errors are warnings again through `CC`, since the Makefile resets `CFLAGS` (eb88dab) | Crazy Taxi 40-43 fps; Knights of Valour - The Seven Spirits past the point where the old core died. In the image (build 20261016184025) both run in RetroArch and in retrorun |
| `puzzlescript` | none | starts |
| `same_cdi` | none (default flags, ARMv8.0) | loads; no CD-i disc on the card to go further |

The first build with them takes about two hours longer, mupen64plus_next most
of it; later ones take the cache.

Still rg503's, and still A55 code: `uae4arm` (its `capsimg.so` step fails with
the current upstream) and `mednafen_psx_hw` (beetle-psx no longer links:
`retro_vfs_file_*_cdrom` undefined). Neither is a default.

`stella` (the second Atari 2600 core; `stella2014` is the default and works)
cannot load at all: every rg503 build of it needs `libiconv.so.2`, GNU libiconv,
which Debian does not have.

GameTank was the one built here: `gametank-patch-002-performance-tweak.patch`,
rewritten upstream in July, put `-mcpu=cortex-a55` back without `-march`. It
says `cortex-a53` now (`rk3562_core_builds` 0bb7d88), and `build_gametank.sh`
keys its cache on the recipe as well, so it was compiled again; the 1.2 image
has that build.
Other patches with `-mcpu=cortex-a55` either also pass `-march=armv8-a...`,
which keeps the baseline at ARMv8.0 (yabasanshiro), or belong to cores this
build downloads instead of compiling.

### retrorun never ran on the RG52 Mini (2026-10-16)

ES offers retrorun and retrorun32 for Dreamcast, Naomi, Atomiswave and Saturn.
On this device every one of them failed, three times over:

1. **retrorun32 could not start**: `libcurl.so.4` missing. It is built in
   Arkbuild32, where curl comes with the dev packages, but nothing put the
   armhf library in the image. `needed_packages32.txt` now has `libcurl4t64`.
2. **No gamepad, then SIGSEGV.** retrorun knows pads by name and did not know
   `rk3562-joystick`; told the name, it then found no event node and built a
   `std::string` from NULL. `retrorun.cfg.rk3562` now sets
   `retrorun_extra_retrogame_name` and `retrorun_extra_evdev_name`.
3. **Upside down.** The launchers gave it `DEVICE_NAME=RG351P`, whose rotation
   (270 degrees for a landscape game) suits the RG43H Pro's panel; the RG52
   Mini's is mounted the other way round and needs 90. Our retrorun has an
   `RG52MINI` profile, the RG351P's choices turned 180 degrees
   (`retrorun-patch-0002-rg52mini-rotation.patch`, rk3562_core_builds 9e532b9),
   and the launchers pass it when `~/.config/.DEVICE` says RG52MINI.
   `build_retrorun.sh` keys its cache on the recipe too, so the patch gets in.

Checked on the device: with the two config lines retrorun32 runs Crazy Taxi;
the patched retrorun shows the NES 240p test suite upright with RG52MINI and
upside down with RG351P. Its screenshots and on-screen messages go through the
same rotation change and were not looked at. retrorun prints "ALSA mixer
control 'Playback' not found", so its own volume keys do nothing here.

In the image (build 20261016184025, 2026-10-17) every retrorun and retrorun32
core ES offers ran Crazy Taxi and Knights of Valour - The Seven Spirits
upright. retrorun reads only the pad named in `retrorun_extra_evdev_name`, so
input injected through another device (a uinput pad, as the test tools use)
does not reach it.

**Saturn on retrorun did not start at all — fixed in 1.9.**
`yabasanshiro/saturn.sh`, which the build installs over
`retrorun/scripts/saturn.sh`, lacked that file's retrorun and retrorun32
branches (retrorun's config, `--triggers`, DEVICE_NAME): no frame, and the
game ended at once. With christianhaitian's 06738b308 ported (159a688):
Resident Evil 59.9 fps on retrorun and 60.0 on retrorun32, upright (TODO.md,
"Upstream updates for 1.9").

## The build cache is keyed by upstream version, not by build flags

Each component caches to `Arkbuild_package_cache/<chipset>/<name>.tar.gz` with a
`.commit` file holding its key. For most components that is the upstream tag
or commit alone: change a compiler flag, a patch, or anything else on our side
and the key does not move, so the cache is restored and the change does not
happen. Most recipes add a hash to the key, so a change there rebuilds:
of the recipe and its patches (dolphinsa, dsperate, easyrpg, ecwolfsa,
flycastsa, gametank, gzdoom, hypseus-singe, malisx2, mednafen, openbor,
openmsx, pcsx2sa, ppssppsa, retrorun, scummvm, solarus, xroar,
yabasanshirosa), of the
recipe alone (fake08, whose two patches are upstream's and not in its key)
or of the patches alone (emulationstation-rk3562, ogage, and retroarch,
whose `retroarch.sh` is not in it; RetroArch32's also hashes SDL2's recipe
and patches, because its tarball carries the armhf libSDL2); `git grep -l sha1sum -- 'build_*.sh'`. Kodi's key is a constant in
`build_kodi.sh`, bumped by hand.

Two consequences worth knowing:

* A flag change only lands in components that rebuild for some other reason.
  After the Cortex-A53 fix, everything restored from the 2026-09-15 cache was
  still tuned for the A55. Delete the relevant `.tar.gz` and `.commit` pair to
  force a rebuild.
* `build_yabasanshirosa.sh` was worse: it derived its key by curling the
  **upstream** christianhaitian script for its `TAG=`, not our fork's, so
  editing the tag here left the key unchanged and a stale tarball was restored
  over the new build. It reads our recipe's `TAG=` now, and since 2026-10-24
  adds a hash of the recipe and its patches, so a new patch rebuilds it.
* Eight more did the same until 2026-10-28 (scummvm, gzdoom, mednafen,
  openbor, openmsx, solarus, xroar, easyrpg): christianhaitian moved ScummVM
  to v2026.4.0 on 2026-10-22, ours had not, and that day's build compiled
  2026.3.0 and cached it as v2026.4.0, which 1.3 and 1.3.1 ship. They read
  our recipe and hash it with its patches now.

A failed build used to be cached the same way — see below.

## Failures used to be cached like successes

Until 2026-09-16 a component that produced nothing still had its empty
`/opt/<name>` tarred up, 45 bytes, under a key that matched. Every later build
restored the failure instead of retrying it, and printed a line saying it was
using the cache. Six entries were in that state: kodi, bluealsa, freej2me-plus,
yabasanshiro, ecwolf, gametank. The build started to test Kodi would have
skipped Kodi.

`build_kodi.sh` now caches only when `/opt/kodi` holds an ELF (`build_ecwolfsa.sh`
likewise since 2026-10-15), and the audit
lists every cache tarball under 20 KB, which covers the other thirty-odd
components without editing each script. The bad entries were moved to
`Arkbuild_package_cache/failed-2026-09-15/`.

If a component is mysteriously missing and the log says it came from the cache,
look at the size of its tarball first.

Since 2026-10-22 a failed build in the chroot stops the image build instead
(`verify_action` after each one in the recipes, and RetroArch's retries end
the build rather than going on), so no archive of it is made. The same day
showed a second way in: while the network was down the clone of mupen64plus
failed, and so did the `curl` that gives its key, so the entry was saved with
an empty key and a 169-byte archive. The next build's check got no answer
either, found "" equal to "", and the image came out without mupen64plus.
`utils.sh` now drops, as a build starts, every entry whose key is empty or
"null" or starts with one of them, and that package is built again.

A build that stops at every network blip would rarely finish, so git in the
chroots (`call_chroot`, `call_chroot32`, `chroot_run`) tries a clone, fetch,
pull, ls-remote or submodule update again after 15, 30 and 60 s, as git on the
host does; what a failed clone left behind goes first. It is a wrapper in
`/root/.darkos-git`, first in the chroot's PATH, which `write_rootfs*.sh`
remove before the root filesystem is written.

Checked on 2026-10-23: a full build with both changes (88a32cb, 8 h 15 min)
stopped nowhere, gave up only on the four packages every build gives up on
(libfuse2, libpcap0.8, liblc3-0, libreadline7), and its image has
mupen64plus and no `/root/.darkos-git`.

## The Bluetooth driver freed every failed packet twice — fixed

`bt_sdio_recv()` in `drivers/net/wireless/aic8800/aic8800_fdrv/btsdio.c` called
`kfree_skb()` whenever `hci_recv_frame()` returned an error. `hci_recv_frame()`
owns the skb and frees it on each of its own error paths — `-ENXIO` when the
hci device is neither `HCI_UP` nor `HCI_INIT`, `-EINVAL` on an unknown packet
type — so every one of those was a double free.

It fires on shutdown or reboot with Bluetooth on: the hci device goes down
while frames are still arriving, and the log fills with `hci_recv_frame fail
-6`, 150 to 200 per shutdown. The freelist is corrupted and the kernel dies a
moment later somewhere else entirely — in `__skb_try_recv_from_queue()` from
`netlink_recvmsg()`, or inside `kmem_cache_alloc()` reached from `skb_clone()`
while `device_del()` broadcast a uevent. Nothing points back at Bluetooth,
which is why it survived this long.

Two details worth keeping:

* `btsdio.o` is in `aic8800_fdrv.ko` unconditionally. `CONFIG_SDIO_BT=y` is
  hardcoded in the driver's own `Makefile`, not taken from the kernel config,
  so grepping `.config` for it finds nothing and proves nothing.
* `alloc_skb()` failure was logged and then ignored, so the `memcpy(skb_put(…))`
  below it dereferenced NULL. `GFP_ATOMIC` on 2 GB under a heavy game with a
  gamepad connected can fail. Fixed in the same commit.

Fixed in `kernel_rk3562` as *aic8800: stop freeing an skb that
hci_recv_frame() already freed*. The bug was first tracked down in the Android
kernel for this board (`mamaich/kernel_rk3562_rg52mini` 0c34dd591), where the
panic handler overwrote the requested reboot mode and the device stopped
rebooting into eMMC. The same code is in every copy of this vendor driver on
GitHub — `radxa-pkg/aic8800`, `D-Robotics/x5-kernel`,
`unifreq/linux-6.1.y-rockchip` — so it is worth carrying to any other tree
that uses this chip.

## Revision A: black screen after the splash — fixed

Reported from a revision A unit (RK915 Wi-Fi) running v09292026: the
bootloader splash appears, then the screen stays black until the power button
is pressed twice. The system is running all along; two presses are one
suspend/resume cycle through ogage, and after it the picture is there.

What has been ruled out, by test rather than argument:

* **The image.** The published v09292026 and the one confirmed working on a
  revision B unit are byte-identical (sha256 `2e50bda0…2f2150`).
* **The bootloader.** v09292026 with the v09162026 `uboot` partition — old
  U-Boot and old OP-TEE, everything else new — still goes black. Between the
  two releases only U-Boot and OP-TEE differ inside the FIT; ATF, the
  bootloader's DTB and the idbloader are identical.
* **`logo_kernel.bmp`.** Not on the boot partition.

Between the releases the boot partition differs in `Image`, `uInitrd` and the
DTB, and the DTB only by the added `firmware/optee` node. So the kernel is the
remaining suspect — unless v09162026 also goes black on that unit, which has
not been asked yet and would make this no regression at all.

**What the black screen is**, found on a revision B unit, where it can be
produced on purpose by blanking and unblanking fb0 before EmulationStation:

| | gap between off and on | DSI, PHY, VOP runtime-suspended | screen |
|---|---|---|---|
| blank, fbcon restores the mode | 38 ms | no | black, backlight on |
| same, panel supply held off 500 ms (`off-on-delay-us`) | 43 ms for the DSI host | no | black |
| blank 3 s with fbcon unbound | 3 s | yes, within 0.5 s | **works** |
| suspend/resume | 1.8 s | yes | works |

**The runtime-PM explanation first given here was wrong.** The DSI host and
the D-PHY are in no power domain (`rk3562.dtsi`; only the VOP is, in PD_VO),
and the "DSI host suspended" that panel-kick waited for was reached on the
very first check. What cured the panel was the time it stayed off — about
0.24 s in panel-kick. Measured in the GammaOS Next port on revision B, with the
VOP still cycled in 41 ms: 120 ms off → black, 150 ms → picture.

**And why a short off breaks it is in the device tree.** Every stock tree —
`flash-v10.dtb`, `flash-v14.dtb`, `live.dtb` from eMMC, the vendor
`rk3562-ro520c-lp3x-v10/v14-linux.dtb` — powers the panel down with

    05 80 01 28   display off, then 128 ms
    05 1e 01 10   sleep in, then 30 ms

This tree, inherited from the SyachOS-derived one, had both delays at zero, so
panel-simple asserted reset and cut the supply straight after the commands.
With the stock delays a 41 ms off/on gives a picture 3 times out of 3; without
them, black 4 out of 4 (also measured in the Android port).

The panel's own supply (`vcc3v3_lcd_n`) is not the issue, and the RK628 bridge
is not either: its fb notifier does react to blank events, but with the bridge
made silent (moved to an address nobody answers) the result was the same.

**Fix** (`kernel_rk3562`), first published as the pre-release v10032026-test,
confirmed working on a revision A unit by its owner, and in the v09292026
assets since 2026-10-04:

* `23506d78f` — the stock `panel-exit-sequence` delays in `rk3562-darkos.dtsi`;
* `7483a4f83` — from the Android port: a minimum DSI off time,
  `dw_mipi_dsi.rg52_min_off_ms`, 500 ms by default. A re-enable sooner than
  that after a power-off waits out the rest and logs `link off N ms, waiting
  M ms more` — so a revision A log will say whether a fast cycle happened.
  Boottime, so suspend counts as off time. It also moves the DSI host reset
  after `pm_runtime_get_sync()`, where the APB clock is actually running.

What makes revision A go through a fast cycle at boot is still not proven.
Candidates: an extra off/on (closed by the fix above), a failed warm takeover
of the U-Boot link on the first enable (which the off-time wait cannot touch,
since nothing was switched off before), or rk915 power-cycling the Wi-Fi rail
around the time the display first comes up.

Worked around by `panel-kick` (`scripts/rk3562/panel-kick.sh`), in the
v09292026 assets from 2026-10-03: on revision A — no HUSB311 bound, the Type-C
controller only revision B has — and before EmulationStation takes the display,
it unbinds fbcon from fb0, blanks it, and unblanks it about 0.24 s later
(the wait for `suspended` in that version returned at once — the time was what
counted), then rebinds fbcon. Only the display is touched. In the test release
it also waits for `wifi-driver-load` to finish first, on revision A only, keeps
the display off 0.6 s, and `/boot/panel-kick-off` disables it so the kernel and
DT fix can be tried on its own. Revision B exits at once. On a revision B unit, with
the panel deliberately left in the broken state, the same steps brought it
back. `journalctl -t panel-kick` says what it did; an empty
`/boot/panel-kick-force` runs it on any revision, for testing.

**Confirmed on revision A**: the v09292026 assets with this `panel-kick` were
tested on a revision A unit by its owner, and the workaround works there.

An earlier version of the same day did one full suspend/resume instead, which
worked but put the whole device to sleep for it. A fbdev blank without unbinding
fbcon does not work at all: fbcon switches the output back 38 ms later and
produces the very black screen it was meant to cure.

**Revision A on a dual-boot card booting GammaOS: a black screen — fixed in
U-Boot 1.6 (1.8's image).** U-Boot tells the revisions apart by the Type-C
chip (HUSB311 at 0x4e, absent on revision A) and fixes up the kernel's tree
with the answer. It used to ask from `rk_board_fdt_fixup()`, after distro
boot had loaded the kernel's dtb over the blob the live tree points into. With dArkOS alone the two are the same file; booting GammaOS the probe
never took effect: `husb311@4e` stayed enabled, a revision A board was not
recognised, and its panel kick never happened. rg52mini-1.6 asks from
`rk_board_init()`, up to three times, and leaves the answer in
`/chosen/rg52,typec-probe` (HARDWARE.md, "The bootloader"). A dual-boot card
takes its loader from GammaOS, not from dArkOS's update.

## Every card had the same SSH host keys — fixed in 1.2

The keys were made once, when the build installed openssh-server, and nothing
replaced them: every card written from one image, and every dual-boot card made
from it, had the same host keys, and the published image carried the private
halves. With Remote Services on, anyone could impersonate any of them.
(Found in llj503/dArkOS_ngp45ht, which fixes it in its own firstboot.)

`darkos-hostkeys.service` deletes them and runs `ssh-keygen -A` once, before
ssh can start, and leaves `/var/lib/darkos/hostkeys-done`; the image ships no
keys at all (removed at the end of `cleanup_filesystem.sh`, after the last apt
run). `make-ota.py` already leaves the keys out of packages, so a card that
gets the unit by update makes new keys once too — expect ssh's "remote host
identification has changed" from clients that knew the old ones. On the device
on 2026-10-15: 1.7 s, the ED25519 fingerprint changed, a second start is
skipped by the condition.

`machine-id` is shared the same way and is left alone: an empty
`/etc/machine-id` makes systemd treat the boot as the first one and apply the
unit presets, which would enable services the build disables.

## apt and ldconfig could take the GPU libraries back from Mali — fixed in 1.2

The build points `libEGL`, `libGLESv2`, `libgbm` and the rest at `libMali.so`,
and `libvulkan.so.1` at the BSP loader, over files Debian packages own. Two
things undid that on a device, both seen on 2026-10-15:

- **apt.** `apt-get install --reinstall libgbm1` put Mesa's libgbm back over
  the armhf link. Since 1.1 sources.list has trixie-updates and -security, and
  Mesa comes with Debian point releases, so `apt upgrade` would do it on its
  own. Mesa's gbm under the Mali EGL is a black screen for EmulationStation
  (inferred, not tried).
- **ldconfig without -X**, which every library install runs as a dpkg
  trigger. It points each soname link at the newest file with that soname:
  `libvulkan.so.1` went to Debian's 1.4.309 loader and `libwayland-egl.so.1`
  to Debian's. The 1.1 OTA client ran it the same way, so the 1.1 → 1.2 test
  update did it too. Vulkan still worked through Debian's loader (flycast,
  2026-10-15), but it is not what was tested.

`scripts/rk3562/divert-mesa.sh`, run by `cleanup_filesystem.sh` before the
links are made, diverts those files to `/usr/lib/mali-diverted/<triplet>`,
outside `ld.so.conf`, the way Debian's NVIDIA packages divert Mesa: package
files land there, and ldconfig never sees Debian's loader or wayland-egl.
spruceUI/dArkMoss diverts to `<name>.distrib` in the same directory instead,
which still leaves an ELF with the right soname where ldconfig looks. On the
device, after the diversions, reinstalling libgbm1, libegl1, libgles2,
libvulkan1 and libwayland-egl1 for both architectures and a plain `ldconfig`
left every link as the build made it, and EmulationStation and flycast on
Vulkan still ran.

The OTA client and `hooks/all-ldconfig.sh` now run `ldconfig -X`, and
`hooks/all-gpu-links.sh` puts the links back after the 1.1 client's plain
ldconfig. Diversions reach existing cards with the package database.

## Games ran on the ondemand governors unless one was chosen — fixed in 1.3

ES starts nearly every system as `sudo perfmax %GOVERNOR% %ROM%`, and
`%GOVERNOR%` is empty unless a governor was picked for the system or the game.
Then the ROM path is perfmax's first argument: it wrote that path into the
CPU, GPU and memory governors, each write failed with "Invalid argument" (three
lines in every game's journal), and the game ran on `ondemand`,
`simple_ondemand` and `dmc_ondemand`. The loading image was looked up next to
nothing as well, since the ROM was not where perfmax expected it.

`ondemand` reads an emulator that keeps one core about half busy as light
load. Super Mario 3D Land in Azahar, from one savestate:

| Governors | fps (60 is full speed; these are from before azahar-patch-006) |
|---|---|
| left as they were (the bug) | 24.0 |
| `performance` | 26.7 |
| `overclock` | 29.9 |

perfmax now puts `performance` first when its first argument is not a
governor, so a game gets what the menus call the default. DSperate (above) was
the same thing seen from one emulator.

## Emulators never ran at nice -19 — fixed in 1.2

`es_systems.cfg` starts emulators with `nice -n -19` and `limits.conf` gives
ark nice -20, but limits.conf is pam_limits, and EmulationStation is a service
without a PAM session: its limit was 0 (`Max nice priority 0` in its
`/proc/<pid>/limits`), every `nice -19` failed, and emulators ran at nice 0 —
on upstream dArkOS too. `LimitNICE=-20` in `emulationstation.service`
(from cino893/dArkOS). With it PCSX2 ran at -19 while a RetroArch kept another
core busy, and the exit hotkey still closed it within 100 ms: killer_daemon and
the like wake on input and are not starved.

## Zipped ROMs did not start in RetroArch — in 1.1, fixed in 1.2

In 1.1 a zipped Game Boy, GBA, NES, Game Gear, Neo Geo Pocket, SG-1000 ...
game went straight back to ES. RetroArch's log:

    [INFO] [Content] Loading content file: "/roms/gb/game.zip#game.gbc".
    [INFO] [Content] CRC32: 0x0.
    [ERROR] [Content] Could not read content file: "/roms/gb/game.zip#game.gbc".

Our own doing: `retroarch-patch-0022-upstream-security-fixes.patch` (adba262,
before 1.1) took the ZIP bounds checks of upstream 1235db3bd5 and 8b1e35a322
but not their follow-up f52b1196b8. The check bounded a member's
*decompressed* size by the archive's size, so every deflated member was
refused. Cores that open the zip themselves (fbneo, mame2010, flycast) and 7z
archives were not affected. The patch now bounds only the compressed size,
and the size of a STORED member, as upstream does (a6c501e).

Checked on the device on 2026-10-17 with a RetroArch built from the patched
tree: eight systems that had come back to ES each started their zipped game.
The 64-bit and 32-bit RetroArch both carry the patch; the 32-bit one was not
rebuilt for the test. The full set of patches applies to v1.22.2 as the build
applies them.

Building that test RetroArch outside the image build: GCC 14 rejects
`gl_clear()` in `gfx/drivers_context/drm_go2_ctx.c`, which upstream calls
without declaring; the image build gets only a warning there, so it needed
`#include "../common/gl_common.h"` to build by hand.

## Games in GammaOS's folders were invisible here — aliases in 1.2

On a dual-boot card /roms is GammaOS's ROMs folder, and GammaOS lays it out
for ES-DE (every folder has ES-DE's `systeminfo.txt`). Where ES-DE and dArkOS
name a machine differently — `tg16`/`turbografx`, `megacd`/`segacd`,
`fbneo`/`arcade`, `pico8`/`pico-8/carts`, `colecovision`/`coleco` ... — games
put in GammaOS's folder did not show up here: our EmulationStation reads one
`<path>` per system, and it skips a symlinked folder (it takes `d_type`, which
is DT_LNK, not DT_DIR).

`scripts/rk3562/es-aliases.py`, run by `build_emulationstation-rk3562.sh` on the
installed `es_systems.cfg`, adds a system for each of 29 such folders: a copy
of the system dArkOS uses for that machine (command, emulators, extensions,
platform, theme) with the folder's path, both in a group named after the main
system (`<group>arcade</group>`). Folders with no dArkOS emulator behind them
(switch, wii, model2, stv ...) get none. The table is in the script.

EmulationStation-fcamod already has groups, but would show every grouped
system as a group of one, a level deeper, at the end of the list, named by the
bare group name. `Emulationstation/patches-rk3562/es-0001-groups-for-alias-folders.patch`:
a group is made only when two or more of its systems have games, otherwise
each stays an ordinary system; the group takes the main system's full name,
theme and place; its folders are named after their systems. The build applies
the patches after the clone and keys the ES cache on them.

Checked on the device on 2026-10-17 with ES built from the patched tree:
with games in `/roms/arcade` and `/roms/fbneo`, Arcade opened into two
folders, Arcade and FinalBurn Neo, and Cavelon started from the second one
through fbneo; with a game only in `/roms/tg16`, TurboGrafx-16 was an ordinary
system with the game in it; systems whose alias folders are empty looked as
before. The "GROUPED SYSTEMS" option of ES can still split a group.

## Systems were sorted by short names, not by the consoles' — fixed in 1.3

With `SortSystems` = `alpha` (our `es_settings.cfg`) ES sorts the systems by
`<fullname>`, and upstream's `es_systems.cfg` has short internal names in many
of them: `N64`, `NDS`, `NES`, `C64`, `DOS`, `CPC`, `Megadrive` ... The menu
shows the theme's logos, so it read "Nintendo 64, Nintendo DS, Neo Geo, Neo
Geo Pocket, Nintendo, Nintendo 3DS". Our two `es_systems.cfg.rk3562*` now
give the consoles' names (Nintendo 64, Super Nintendo, Amstrad CPC, Commodore
64, MS-DOS, Mega Drive ...; 38 systems and the `snesna` alias). NES is
"Nintendo", as its logo reads, so it comes first of the Nintendo systems. A
group sorts by the full name of its main system (the ES patch above).

ES also shows the full name in its menus (systems to show, emulator settings,
scraper). Nothing else in the image reads it; ES keys its settings, gamelists
and collections on `<name>`, which did not change.

## PICO-8 three times in EMULATOR SETTINGS — fixed in 1.3.1

On a dual-boot card with games in both `/roms/pico-8/carts` and GammaOS's
`/roms/pico8`, EMULATOR SETTINGS listed PICO-8 three times. ES lists every
system there, and with two of the aliases above holding games there were
three: the group, which has no emulators of its own (the first entry, nothing
to choose in it), `pico-8` and the alias `pico8`, which had the same full name.
TurboGrafx-16, TurboGrafx-CD, Nintendo 3DS, ColecoVision, Pokemon Mini and
Macintosh had the same full name for their aliases too; Arcade and its
FinalBurn Neo showed one entry more.

`es-0001-groups-for-alias-folders.patch` now leaves the group out of EMULATOR
SETTINGS, and `es-aliases.py` gives an alias whose full name is its main
system's the folder after it: "PICO-8 (pico8)", "TurboGrafx-16 (tg16)". The
group's folders show the same names. Checked on the device on 2026-10-26:
PICO-8 and PICO-8 (pico8), Arcade and FinalBurn Neo, nothing else twice.

## PS2: the pause menu closed the game — fixed in 1.3

Select+X (PCSX2's `OpenPauseMenu`) showed the pause menu for half a second,
then PCSX2 closed as if the game had ended: the log shows "Pausing...", the
play time being saved and the VM released, and no crash. The fork's SDL
frontend handles a paused VM and a shut down one in the same branch of its CPU
thread loop, and with nothing pending and no FullscreenUI session, which is
every game EmulationStation starts (it passes the ISO on the command line), it
took the paused game for finished. `pcsx2/patches/pcsx2-0001` ends the frontend
only when the VM is gone; a paused one gets the input polling FullscreenUI's
idle state has, so its menu works (Resume, Close Game and the rest).
`build_pcsx2sa.sh` applies `pcsx2/patches/*.patch` and keys its cache on them.
ARMSX2, which replaced the fork in 1.3 (below), has the same frontend and
the same branch; the patch is made against its `armsx2-sdl`, and there the
pause menu stays up and Resume goes back to the game (checked on the device on
2026-10-21).

## PS2: Jak and Daxter hung and drew with glitches — ARMSX2 replaces the fork in 1.3

Up to 1.2, and in 1.3's first test builds, the image built bmdhacks' PCSX2
fork. On the RG52 Mini Jak and
Daxter (PAL) hung in the game and drew with glitches. ARMSX2
(github.com/ARMSX2/ARMSX2) is the fork the work went on in: the same arm64
recompilers and SDL frontend, a newer GS with workarounds for Mali drivers.
It draws Jak and Daxter right. `build_pcsx2sa.sh` builds it at a pinned
commit, with clang (vtlb's JIT handlers use `preserve_most`, which gcc has
not got), a profile trained here and ThinLTO of the core, 8.6% faster than
its plain build on Jak's intro (TODO: "PS2: ARMSX2 with a profile and
ThinLTO"); its binary is `/opt/pcsx2/bin/armsx2-sdl`.

Its data stays where it was: `standalone-pcsx2sa` links
`~/.config/ARMSX2` (ARMSX2's dir under `XDG_CONFIG_HOME`) to the same
`/roms/ps2/pcsx2` that `~/.config/PCSX2` was, so the PCSX2.ini of 1.2 carries
over, and with it the memory cards in `/roms/ps2/memcards`. Whether the old
fork's savestates load was not checked (the test card had none). ARMSX2
ignores the old fork's SPU2 keys in that ini (`Interpolation`, `SynchMode`,
`OutputModule`) and uses its defaults: TimeStretch sync, cubeb.

## PS2: ARMSX2 aborted every game on Mali's driver — fixed before it went in

ARMSX2 enables `VK_EXT_robustness2` (`nullDescriptor`) on every device that
has it, for its LSFG frame generation alone. With it enabled, the Mali-G52's
g29p1 driver crashes in its shader compiler
(`cmpbe_v2_compile_multiple_shaders`) building the first convert pipeline
that reads with `texelFetch` (RGBA8_TO_DEPTH32, bilinear): the GS never
starts and every game aborts at boot, in the SDL frontend and the libretro
core alike. Without the extension all 72 convert pipelines build.
`pcsx2/patches/pcsx2-0002` asks for it only while LSFG is on, as ARMSX2 does
for the fp16 extension next to it. LSFG is off by default and nothing in
the image turns it on.

## PS2: the sound broke up in heavy games — fixed in 1.3.1

ARMSX2 ran on a 50 ms audio buffer: `PCSX2.ini.rg52mini` set its output with
the old SPU2-X keys (`OutputModule`, `Latency = 100`, `SynchMode`), which
ARMSX2 does not read, so `BufferMS` stayed at its default. A frame here often
takes 80-120 ms in a heavy game and the emulation makes sound only as it
advances, so the buffer ran dry and the sound stopped until it refilled.
With `BufferMS = 100` (150 tried too) God of War sounds right to the owner
(2026-10-26). The template sets it, and the launcher adds it once to an ini
made from the old one (TODO.md, "PS2: sound in heavy games").

## PS2: "cycle rate is not at default" at start, and rates below 50% — new in 1.4

ARMSX2 warns at every start that the EE cycle rate is not at its default and
may cause slowdown. That is our setting: `PCSX2.ini.rg52mini` underclocks the
emulated EE (`EECycleRate = -3`, "50% Speed" in the menu, and
`EECycleSkip = 1`), which is a large part of why heavy games run here at all.
The warning stays (the owner, 2026-10-29).

1.4 adds 36%, 31% and 27% Speed (-4, -5, -6) below 50% in ARMSX2's Settings >
Emulation Settings > EE Cycle Rate, for all games or for one
(`pcsx2/patches/pcsx2-0005`). They are offered, not set (the owner,
2026-10-29): at -5 God of War's own time runs about a third faster at the
same frames a second, and Jak and Daxter's intro draws about a fifth more
frames, but no game has been played through at them, and a game that needs
the EE's time may break: cutscenes out of step, sound, a hang. Back to 50% if
so. Measured in TODO.md, "PS2: EE cycle rate below -3".

## PS2: the system list showed its name as plain text — fixed in 1.3

nes-box, the default theme, has no ps2 folder, so ES wrote "PlayStation 2" in
its plain font where the other systems have a logo and a picture. Ours goes in
as the 3ds one does (both of the image's copies of the theme, and by the OTA
hook `1.3-nesbox-folders.sh` into an installed one). The logo is
`PlayStation_2_logo.svg` from Wikimedia Commons in white, as nes-box draws the
PSP's; the picture is Kratos cut out of a God of War II wallpaper the owner
chose, without the flames around the blade, which did not come away from the
fog. Checked on the device on 2026-10-21, in the system list and above the
game list.

## Apple II in linapple did not start — in 1.1 and before, fixed in 1.2

linapple, the default emulator for Apple II, needs `libSDL_image-1.2.so.0`. In
the image that was a link to itself (`/usr/lib/libSDL_image-1.2.so.0` ->
`/lib/libSDL_image-1.2.so.0`, and `/lib` is `usr/lib`), so every game went
back to ES with

    error while loading shared libraries: libSDL_image-1.2.so.0: cannot open shared object file: Error 40

Error 40 is ELOOP. `cleanup_filesystem.sh` meant to point the link at the
library's real file with `$(find /lib/ -name libSDL_image-1.2.so.0.* ...)`, but
inside double quotes the `$(...)` ran on the build host, not in the chroot,
found nothing there, and `ln` got only the link name. Upstream has the same
line. It now runs in the chroot and makes `libSDL_image-1.2.so.0 ->
libSDL_image-1.2.so.0.8.4`, the link a plain `ldconfig` makes.

Found on 2026-10-18 by comparing a card updated by OTA with a fresh image. On
that card `apt install` had run a plain `ldconfig`, which fixed the link, so a
card where anything was installed with apt already works. With the image's
link put back there, linapple failed as above. The 1.1 → 1.2 package carries
the link; cards that ldconfig fixed already have it and skip it. In 1.2 the
Apple II system starts linapple (its own Master.dsk, 2026-10-18).

## Sleep emptied the battery in a day, the black screensaver in ten hours — fixed in 1.3

A report on 1.0: the battery ran flat "in sleep". Measured on revision B on
2026-10-19, on battery, with the RK817's coulomb counter (Q_PRESS, registers
0x74-0x77; the driver's own `cap` before and after a suspend agrees):

| state                                            | current     | 4654 mAh last |
|--------------------------------------------------|-------------|---------------|
| ES, backlight 200                                | ~700 mA     | ~6.5 h        |
| ES with the "black" screensaver (backlight 0)    | ~450-470 mA | ~10 h         |
| no ES, backlight 0                               | ~315 mA     |               |
| suspended, s2idle (`freeze`, up to 1.2)          | ~185 mA     | ~25 h         |
| suspended, deep (`mem`)                          | ~42 mA      | ~4.5 days     |

* **Sleep was s2idle.** `finishing_touches-rk3562.sh` set
  `SuspendState=freeze`, as the RK3566 scripts do, though the kernel offers
  `s2idle [deep]`. In s2idle the cores only idle and the SoC and the PMIC stay
  up. Deep sleep goes through ATF, with the cores, VOP, DSI and the SDIO Wi-Fi
  off. It is `mem` now. Seven wakes from deep sleep by the RTC and three by the
  power key: picture, sound, Wi-Fi and Bluetooth came back every time.
  `SuspendState=` is a list, and a drop-in with only `SuspendState=mem` adds
  to `freeze` (systemd takes the first state the kernel has, and that is still
  s2idle); a drop-in has to clear it with an empty `SuspendState=` first.
* **The "black" screensaver is not sleep.** It only turns the backlight off:
  the device runs on at ~450 mA and looks exactly like it sleeps.
  `screensaver-autosleep` (`scripts/rk3562/screensaver-autosleep.sh`), started
  by ES's sleep event and stopped by its wake event
  (`Emulationstation/scripts.rk3562`), suspends the device when a screensaver,
  any of them, has run for `ScreenSaverTime` again on battery, so twice the
  timeout after the last input; on the charger the count starts over. The
  power key then wakes the device into ES as it was: ES takes the press and
  ends the screensaver. A wake without a press (the RTC alarm) leaves the
  black screensaver dark, since the sleep hook
  does not light the backlight while the screensaver's mark says `on`, and the
  device goes back to sleep after one more timeout. Seen on the device with a
  one-minute timeout: asleep at 2 min, by the alarm awake with the screen dark,
  asleep again a minute later; a 3 h 40 min sleep, then the power key.
* **Two hours asleep on battery, then off.** Even deep sleep empties the
  battery in days, so the sleep hook (`scripts/sleep.rk3562`) sets the RTC
  alarm on the way down, two hours on, and when that alarm wakes the device
  on battery it powers off; a game left suspended is lost. On the charger it
  sleeps on for another two hours. A power key press clears the time.
* **The cable woke the device.** Plugging the charger in or pulling it out
  wakes it from deep sleep: "Resume caused by IRQ 71, rk817" and "IRQ 96,
  husb311" (the USB-C controller), where the power key and the RTC alarm are
  rk817 alone. The hook then lit the screen, and on the charger nothing put
  the device back to sleep. Now, with husb311 among the causes, it goes back
  to sleep with the screen dark, and the time to the power-off runs on. Once,
  with the black screensaver on, ES ended the screensaver itself right after
  such a wake; the next time, under an input logger, no event came and the
  screen stayed dark.
* **logind refuses a power-off or a suspend from the hook**: "Call to
  PowerOff failed: Action suspend already in progress". Both are started from
  a transient unit that waits for the wake to end and retries for 30 s.
  Seen on the device with the time cut to 90 s: asleep, the cable in (awake,
  asleep again), the cable out (the same), off at 90 s, a short press booted
  through U-Boot. With the cable left in, the alarm put it back to sleep every
  two minutes, seven times, the screen dark.
* **The charger plugged into a device that is off** starts U-Boot's charge
  screen (`charge-animation`, `rockchip,uboot-charge-on`), not the system: the
  screen goes dark by itself after 15 s, a short press shows it again, a long
  press boots, and with the cable out U-Boot powers the device off; a short
  press then boots as usual. All four seen on the device on 2026-10-19.
* **A press on the way down could leave the device asleep.** A press of the
  power key while the sleep hook's `pre` runs asks to come back (`pause.sh`
  sets the wake file), and `pre` set the RTC alarm to "+1": the RTC's next
  second, 0-1 s on. An alarm that goes off before the kernel's noirq phase,
  from which an interrupt counts as a wake event, is handled while the system
  is still awake and lost; the system then sleeps on with no alarm at all, its
  two-hour power-off alarm replaced. From the end of `pre` to that phase takes
  about 0.55 s with the panel lit (0.42 s of it the devices' suspend; the same
  in a 3DS game) and 0.2 s with the picture on a TV (2026-11-26, about 40
  suspends timed against the RTC's second boundary), so "+1" lost more than
  half of such wakes on the panel. Seen in a sleep test on the night of
  2026-11-25, on a TV: the device did not come back; four hours later a cable
  wake (most likely the power over USB-C gone for a moment) found it on
  battery past its two hours, it powered off as it should, and U-Boot's charge
  screen came up with the power. From 1.13 the alarm is "+3", two seconds on
  at least: such a press brings the device back 2-3 s after it sleeps.
  Checked on the device: 15 suspends, 10 in ES's menu and 5 in a 3DS game,
  each woken by the alarm with 1.5 s to spare.
* **What deep sleep still draws** is unexplained. Not the radios (wlan and bt
  soft-blocked: the same 42 mA), not the `rockchip-suspend` node (disabled in
  the vendor DT as well; enabled with the vendor's `sleep-mode-config` 0x5e2,
  the same). Every suspend also costs about 300 µAh for the way down and up.
* **"Quit → Shutdown System" powers off.** The report said the battery was
  flat after that too, maybe. ES runs `sudo shutdown -h now`; systemd gets to
  "System Power Off" in about 3 s, and the kernel sets DEV_OFF in the RK817:
  screen and LEDs dark, a short press boots through U-Boot, the battery the
  same 64 % before and after. The same path since the first kernel, so in 1.0
  too. The menu item does not go through `finish.sh`, whose
  `.SWAPPOWERANDSUSPEND` branch ("Switch power button tap to off") suspends
  instead. In 1.3 ES's `shutdown` event, on "yes", also starts
  `darkos-poweroff` in a unit of its own: it waits up to a minute for ES to
  end, then asks for the power-off every second until it happens, so ES dying
  on its way out no longer brings the menu back (TODO.md, "Open questions on
  the device").
* **ES restarted under the black screensaver** (a crash, `systemctl restart`)
  left the backlight at 0: the screensaver's mark in `/run/darkos-screensaver`
  still said `on`, and nothing lit the screen again. Since 1.3 the ES launcher
  (`emulationstation.sh.rg52mini`) finds the mark of an ES that is gone, clears
  it and the autosleep mark, and puts back the brightness from before the
  screensaver (60 if it has none).

## Nintendo 3DS: Azahar in RetroArch (1.3)

The 3DS system runs `azahar_libretro` in RetroArch: Azahar 2126.2 (the
libretro build of Citra's successor; 2126.1.2 up to 1.3.1) with GammaOS's
azahar-nano changes on top (`azahar-patch-000`), then our patches
`azahar-patch-001` to `-029` and `-034` (`rk3562_core_builds/patches/`; 009,
015, 019 and 020 are later azahar-nano commits; 030-033, the OpenGL ES fixes,
are parked on the branch `parked/azahar-gles`). Its folder is `/roms/3ds`; on a
dual-boot card GammaOS's `n3ds` is an alias of it. Encrypted dumps do not run.

- **azahar-nano** is TheGammaSqueeze's fork for GammaOS: about 130 commits of
  speed work for Mali GPUs and in-order cores, such as fastmem and dispatch
  work in the arm64 JIT, a GPU thread (`AzaharGpu`) that runs the PICA command
  lists beside the emulation thread, and no GPU wait on a repeated frame
  (`azahar-patch-000`, from GammaOSNextDistribution-14 8d68e5ecaab). The 1.3
  test build shipped plain 2126.2. In Super Mario 3D Land with the CPU capped
  at 1008 MHz that ran at 24 fps, this core at 30 (half the game's speed: 30
  was then the GPU's limit, see "GammaOS's settings" below); at 2 GHz its
  emulation thread is 29% busy against 54%.
- **Its switches** (about 90; Android properties
  `persist.gammaos.azahar_nano.<name>` on GammaOS) are environment variables
  here, named the same with dots as underscores:
  `persist_gammaos_azahar_nano_fastmem=0` turns fastmem off
  (`azahar-patch-002`). Unset, each keeps its default, which for most is on
  when the GPU is a Mali (`/dev/mali0`), as on Android.
- **Vulkan, not GL.** On RetroArch's gl driver (GLES here) the Mali driver
  links each new shader in `glLinkProgram` on the emulation thread, seconds at
  a time: Super Mario 3D Land stood on its title. A per-core override
  (`~/.config/retroarch/config/Azahar/Azahar.cfg`) puts RetroArch on vulkan for
  this core, where Azahar builds its pipelines on worker threads.
- **Layout** defaults to "Large Screen, Small Screen" (patch on the core's
  default), which fills the 16:9 screen better than the screens stacked.
- **The Back key swaps the screens** (`azahar-patch-011`). The core swapped
  them on L3, the switch under the left stick, and a hard push of the stick
  closes it by itself: two key logs taken while playing caught L3 down for
  0.7 s and for 3 s. Back (BTN_TRIGGER_HAPPY1) is used by nothing else. The
  RetroPad has no button for it, so the core reads it from the pad's event
  device. Checked on the device with Super Mario 3D Land: Back swaps and swaps
  back, L3 does nothing, Select still pauses (TODO.md, 2026-10-24).
- **Speed: PGO.** Built with clang and a profile from playing Super Mario 3D
  Land on this device with an instrumented build of the same recipe, merged
  with GammaOS's own profile for azahar-nano (six games). Theirs alone did
  nothing here: in 1-1 with the CPU capped at 816 MHz the core ran at 24.7 fps
  without a profile, 24.8 with theirs and 30, the GPU's limit then, with the
  merged one.
  Theirs comes from an Android build (libc++, the NDK's clang): 44% of its
  counts are on functions whose code differs in ours, and clang drops them.
- **Frame rate.** The core hands RetroArch a frame on every emulated refresh
  of the 3DS, so the flips counted are emulated refreshes and 60 is full
  speed, as GammaOS's azahar-nano app counts them. The 30 a second in 1-1
  measured until 2026-10-22 was half speed (the game's sound ran at half speed
  too); this bullet used to take it for the game's own rate.
- **Speed: GammaOS's settings (2026-10-23).** Super Mario 3D Land ran at half
  speed here and at full speed in azahar-nano on GammaOS, on the same device.
  Both were measured from one save state with a Mali job trace and the core's
  own GPU timer (GammaOS's swap tracer, Android-only in the sources; since
  `azahar-patch-018` it runs only on request, below). The GPU
  took 23.8 ms a frame here (vertex and tiler 19.5, fragment 19.9 with both
  eyes; clears alone 6.6), against GammaOS's 15.2 with both eyes and 7.9
  without the right one. Clocks are the same in both (GPU 900 MHz, DDR
  928 MHz), and so is the work once the core is set up as there:
  - `azahar-patch-006`: accurate multiplication off by default (GammaOS's
    config default); asynchronous shader builds and "Disable Right Eye
    Render" as core options, both on, as GammaOS's frontend seeds them.
  - `azahar-patch-007`: no geometry shaders on Arm's driver (Android's build
    has none: "extremely expensive on tilers"), and what GammaOS's frontend
    turns on at every launch: vertex depth, render pass and folded clears,
    the hardware scissor, the JIT warm-up.
  - `azahar-patch-008`: the large-screen layout drawn at 1280x640, the
    panel's size, instead of 1920x960 (the core's present pass 2.45 ms, now
    1.21).

  | Super Mario 3D Land 1-1, standing | fps | GPU per frame |
  |---|---|---|
  | before | 32.4 | 23.8 ms |
  | 006 + 007, both eyes | 41.8 | 15.7 ms |
  | 006 + 007 (right eye off) | 60.0 | 9.9 ms |
  | 006-008 | 60.0 | 8.7 ms |
  | GammaOS (right eye off / on) | 59.4 / 50-58 | 7.9 / 15.2 ms |

  The rotate layer's pass costs about 0.3 ms a frame. With both eyes the GPU
  is 64% busy here and the game still runs at 42: the core waits about 15 ms
  a frame for RetroArch's present, where GammaOS presents on a thread of its
  own (TODO).
- **Core options saved before 006** keep accurate multiplication on: RetroArch
  writes every option of a core into `retroarch-core-options.cfg` with its
  value at the time. Images before it had no 3DS core in a release.
- **Games that draw the two eyes interleaved (2026-10-25, patches 013 and
  014).** Some games draw each object into one eye and then into the other:
  Castlevania: Lords of Shadow – Mirror of Fate here, Metroid: Samus Returns
  on GammaOS. "Disable Right Eye Render" does not catch that, and on the Mali
  GPU every switch between the eyes ends a render pass: Castlevania's intro
  ran at 9 fps. Two of GammaOS's switches help, and they are core options
  (Graphics):
  - **Interleaved Right Eye Skip** (`citra_stereo_skip`; GammaOS's
    `stereo_skip`) learns the buffer the game shows as the right eye and
    leaves out what is drawn into it and copied out of it. It works only with
    "Disable Right Eye Render" on and 3D off. The risk: a game that also uses
    that buffer for something it shows loses effects, or its top screen
    stops.
  - **GPU Flush Lag** (`citra_gpu_flush_lag`; `async_gpu_flush_lag`): when
    the game flushes its cache, the GPU thread may stay up to this many jobs
    behind instead of finishing all of them first. The risk: the game reads a
    picture the GPU has not finished, or changes data the GPU has not used
    yet (flicker, garbage). It affects any game, not only stereo ones.

  Both default to **Auto**: on (the skip, a lag of 24) for the titles listed
  in the core (`title_switches` in `core_settings.cpp`; now only
  000400000009E500, the owner's Russian copy of Castlevania), off for the rest,
  as GammaOS has them. Castlevania's intro runs at about 21 fps with Auto (20.3-21.2
  in 1.3), 9 with both off. They are not on for every game because only that one was tried.
  A change applies at once. To keep it for one game: Quick Menu → Core
  Options → Manage Core Options → Save Game Options. At Auto, the environment
  variables of patch 002 (`persist_gammaos_azahar_nano_stereo_skip`,
  `persist_gammaos_azahar_nano_async_gpu_flush_lag`) still win over the list.
- **Realtime Audio** (Audio, patch 016; Azahar's `enable_realtime_audio`):
  when a game runs below full speed, its sound plays at real time instead of
  slowing down with it, so it does not break up, but it can run ahead of the
  picture. On by default, as in GammaOS: in Castlevania's intro (21 fps) the
  owner found the sound much better with it.
- **Cheats (2026-10-25, patch 017).** Quick Menu → Cheats lists the game's
  cheats; switch them and Apply Changes. They come from a folder shared with
  GammaOS, `ROMs/cheats/3ds/azahar` (`/roms/cheats/3ds/azahar`), laid out as
  GammaOS's azahar-nano keeps it:
  - `<title id>.txt`: every cheat of the game with its `*citra_enabled`
    mark. Azahar's cheats folder points here, so its cheat engine loads the
    list when the game boots and saves the marks to it. On a dual-boot card
    a cheat switched on in one system is on in the other.
  - `custom/<title id>.txt`: the user's own cheats, in the Gateway / CTRPF
    text format (a README there shows it). A code typed into RetroArch's
    cheat menu lands here as "RetroArch code N".

  The database is GammaOS's `cheats3ds.zip` (CTRPF, 60FPS and Sharkive
  Action Replay codes, 752 games), unpacked into `/usr/share/azahar/cheats3ds`
  by `build_retroarch.sh`, so a card with dArkOS alone has it too. Before a
  game boots the core rebuilds its list from the user's cheats, then the
  database's, the marks carried over by name, and writes the same list as
  RetroArch's cheat file (`~/.config/retroarch/cheats/Azahar/<rom>.cht`),
  which RetroArch reads right after loading the game. Checked on the console
  with Super Mario 3D Land (Europe): 12 cheats listed, one switched on and
  off through RetroArch, the mark in the shared list each time. Castlevania:
  Lords of Shadow – Mirror of Fate has none in the database.
- **Offscreen draws are never left out** (`azahar-patch-015`, GammaOS's
  e842af2339c). A draw into a texture the game composes once (Pokemon Sun's
  skins) was left out while its pipeline compiled, with a cold cache, as the
  bottom screen's draws were before patch 009. On the console with it:
  Castlevania 21.1 / 20.6 fps, Super Mario 3D Land 59.9, as before.
- **GammaOS's GPU timer only on request** (`azahar-patch-018`). azahar-nano
  put GPU timestamps around every render pass, clear, copy and present in
  every game, while only a profiling session reads them. It now starts only
  with `persist_gammaos_azahar_nano_gputime=1` in the environment.
  Castlevania's intro: 50.1 ms of GPU a frame before, 48.7 after on libmali;
  64.0 and 63.1 on malisx2 (TODO.md, "Where Castlevania's GPU time goes on
  malisx2").
- **A progress bar while the shader cache loads** (`azahar-patch-027`,
  2026-10-28). A game whose cache another build made compiles all its
  pipelines again at start (Castlevania 626, about a minute), and the core did
  it in `context_reset`, where RetroArch presents nothing: a black screen that
  looked like a hang. The load now runs on a thread from the first
  `retro_run`, which meanwhile presents RetroArch's progress message
  ("Compiling shaders: n / m"), shown only once the load has taken a second.
  A savestate RetroArch loads meanwhile (the entry state from ES's "-e") is
  kept and loaded when the cache is done: a first build waited for the cache
  in RetroArch's undo copy before it, on RetroArch's thread, and the screen
  was black again. Checked on the console with Castlevania and an empty
  pipeline cache, without a savestate and from slot 0: the bar went 17, 147,
  325 of 626 at 8, 25 and 45 s, the game ran at 75 s.
- **Internal resolution x2 (2026-10-29).** Users of GammaOS's azahar-nano
  said Super Mario 3D Land plays well at x2. Measured here from one savestate
  (Boom Boom's room, the 1.4 core, two rounds of 30 s; 60 is full speed):

  | `citra_resolution_factor` | libmali | malisx2 7732b3a |
  |---|---|---|
  | 1 (the default) | 60.2 | 60.2 |
  | 2 | 59.8 (11 frames of 1800 late) | 40.2 |
  | 3 | 30.1 | 25.6 |

  At x1 malisx2 takes less CPU for the same 60 (RetroArch's process 69%
  against 82%); at x2 the GPU decides, and Arm's driver draws it faster.
  Screenshots of the same emulated frames (RetroArch's `--max-frames-ss`) at
  x1, x2 and x3 show the same scene, only smoother: the dark shape under a
  shadow that falls across the platform's edge is there at x1 too. Heavier
  games (Castlevania at 21 fps, Luigi's Mansion at 49) are bound by the GPU
  already at x1, so x2 is not a default for all; a light game can be set to
  x2 in its own core options (RetroArch's Quick Menu > Core Options > Game).
  No per-title x2 in the core, as Castlevania's stereo has (patch 013): the
  owner's call of 2026-10-29. x2 runs close to the limit, so heat and the
  scene decide whether it holds 60, and that is the user's choice to make.
- **The texture upload ring is 128 MiB, not 512** (`azahar-patch-028`,
  2026-10-29). The Vulkan renderer stages texture uploads through one ring of
  host-visible memory, and Mali's kernel driver backs all of it with RAM as
  soon as it is made, RAM that cannot go to swap. What goes through it is a
  guest texture at its native size (1024x1024 RGBA8, 4 MiB, at most; the
  internal resolution is scaled on the GPU afterwards) or a custom texture.
  Measured on the console on libmali, with a test core that took the ring's
  size from the environment, 50 s from loading (savestates; Luigi's Mansion
  from boot): RetroArch's peak RSS, which counts the driver's mappings, and
  the GPU's memory, in MB:

  | ring | Super Mario 3D Land | Castlevania | Luigi's Mansion |
  |---|---|---|---|
  | 512 MiB | 1353 / 689 | 1386 / 737 | 1067 / 688 |
  | 128 MiB | 1009 / 305 | 1044 / 352 | 653 / 304 |
  | 64 MiB | 945 / 241 | 978 / 288 | 588 / 239 |

  In none of these runs did the ring fill up and start over, at 64 MiB
  either, so no upload waited for the GPU. 128 MiB keeps room for a
  4096x4096 RGBA8 custom texture (64 MiB); a single upload larger than the
  whole ring would stop the core. With 1 GB of RAM (malisx2's `balloon.py`
  locking 1024 MB, which leaves about what such a device has; ES stopped;
  zram and the SD's swap as the image sets them up):
  - 512 MiB: Super Mario 3D Land's own memory went to swap while it loaded,
    and the console stopped answering for 25 minutes, until the kernel's OOM
    killer ended RetroArch;
  - 128 MiB: Super Mario 3D Land 60.3 fps, Castlevania 21.2, as with 2 GB,
    with up to 240 MB of swap in use; with zram alone Castlevania 21.4; with
    the SD's 256 MB of swap alone the OOM killer ended Castlevania while it
    loaded;
  - 128 MiB and 140 MB more locked, for ES's own memory, which stays while a
    game runs: Castlevania 19.75 fps, frames up to 350 ms apart, 310 MB of
    swap.

  So a 1 GB device runs these 3DS games with the 128 MiB ring as long as
  zram is on.
- **Azahar's colour targets are compressed (AFBC)** (`azahar-patch-029`,
  2026-10-30). GammaOS's `rt_compress` (patch 000) makes an RGBA8 surface
  that no shadow pass has used without MUTABLE_FORMAT, so that the driver can
  compress it, and makes it anew with storage usage once a shadow pass needs
  one. But the format's traits carried storage usage for every RGBA8 image
  anyway, and libmali compresses no image with storage usage: the targets
  stayed uncompressed. Found by the libmali session; 029 leaves storage usage
  out of such surfaces. With it, Castlevania's 240x400 and 240x320 targets
  are AFBC in libmali's memory dump (U-Interleaved before); the surfaces that
  took the shadow path stay uncompressed, as they must. libmali's layer, which
  strips storage usage from such images (`VKT_RT_NOSTORAGE=1`), finds none
  left on 029 in Super Mario 3D Land, Castlevania and both Luigi's Mansions.
  No GPU faults; the pictures as before. Fragment work a frame against the
  028 core (libmali's GPU trace, frames 360-660 from the owner's states, two
  runs each):

  | | 028 | 029 |
  |---|---|---|
  | Castlevania | 36.6 / 36.1 ms | 36.0 / 35.4 ms |
  | Luigi's Mansion 2 | 73.1 / 73.7 ms | 73.9 / 73.7 ms |
  | Super Mario 3D Land | 5.4 ms | 5.1 ms |

  The frame rate is the same within noise: compression saves memory traffic
  where the targets are read and written a lot, and Luigi's Mansion 2 is not
  held back by that. At internal resolution x2 and above, `ScaleUp` still
  makes the scaled image with storage usage and MUTABLE_FORMAT, so it stays
  uncompressed; not changed, since x1 is the default.
- **No null descriptors on Arm's driver** (`azahar-patch-034`, 2026-11-12).
  The owner's report: Super Mario 3D Land, A on the map before world 6-3, the
  "World 6-3" card, and 14-19 s later RetroArch aborts with
  `vk::DeviceLostError` after `mali ... GPU fault 0x58 (DATA_INVALID_FAULT)
  from job slot 0` (0x5b at times). Every time on libmali g29p1: with the
  owner's caches, with none, with vertex shaders on the CPU, and on the
  previous test build after an OTA rollback; on malisx2 the level runs. The
  kernel has CONFIG_MALI_JOB_DUMP: a reader of debugfs `mali0/job_fault`
  gets the registers at the fault and, while kbase holds the context, its GPU
  memory from `ctx/<tgid>_<id>/mem_view`. The faulted fragment job's header
  names the descriptor the GPU refused in its fault pointer: an all-zero
  texture descriptor, third in a draw's texture table, after two valid 64x64
  textures. That is patch 024 (Azahar's #2545): with VK_EXT_robustness2's
  `nullDescriptor` a disabled texture unit gets VK_NULL_HANDLE in place of the
  black texture. libmali offers the feature (malisx2 does not) and writes an
  empty descriptor; a shader that samples that unit then faults the GPU where
  Vulkan promises zeroes. Shaders rarely sample a disabled unit, which is why
  it took this level to show. A copy of the core that cannot find the
  extension (one letter of its name changed in the binary) runs the level at
  60 fps on libmali, no fault. 034 does not take the extension when the
  driver is Arm's; unused units get the black texture as before 024.
- **RetroArch's FPS counter costs about 20%** on the vulkan driver (29.7 fps
  without it, 24.3 with it, same savestate, 2126.2). Measure without it.
- **RGA scaling** (`video_ctx_scaling`) changes nothing on the vulkan driver
  (29.8 against 29.9), so it stays off.
- **Save states in RetroArch take 1.4 s instead of about 27**
  (`azahar-patch-012`, streamed through zstd; `retroarch-patch-0024` skips
  RetroArch's size check on a load; TODO.md, "Azahar: save states in
  RetroArch").
- **Savestates from the 1.3 test build** (2126.2) load and play. Azahar
  refuses a state made by another source revision; `azahar-patch-005` makes
  that a warning in the log.
- A savestate made in New 3DS mode (the core's default) does not load in Old
  3DS mode: RetroArch quits.
- **Stopped by SIGTERM** (`systemctl stop`, as the test scripts end a game),
  about one stop in two ends in dynarmic's "Unhandled SIGSEGV at pc ...", with
  1.7's retroarch as with 1.8's (2026-11-08; the core is the same file), and
  with 1.13's 2127.0.1 (both stops of its smoke, 2026-11-27). Not
  seen while playing; a quit from RetroArch's menu was not tried for it. The
  stack (an LD_PRELOAD reporter, 2026-11-09): `exit()` -> `Core::System::~System`
  -> `~KernelSystem` -> `~ThreadManager` -> `Kernel::Thread::Stop` ->
  `Core::Timing::UnscheduleEvent` on timing already gone, at address 0x18. Upstream
  has it too; the owner: wait for their fix.
  2026-12-30: the `exit()` at the bottom of that stack is RetroArch's own,
  called from its signal handler at the second SIGTERM of the unit's stop
  ("RetroArch with mupen64plus_next could outlive a SIGTERM" below);
  `retroarch-patch-0028` (1.16) no longer calls it. Not confirmed by a run:
  1.15's build did not crash in 6 stops that day (Castlevania, 40 s in), and
  neither did the patched RetroArch in 6.
- **GLES (RetroArch's gl driver, `citra_graphics_api` OpenGL) did not work at
  all**: every game crashed at its first draw. Found on 2026-11-09, three causes
  and a fourth that cost minutes at every start: azahar-nano's async GPU worker
  drove the GL rasterizer from a thread with no context; vs_data's
  `depth_scale`/`depth_offset` clash with fs_data's in GLSL ES, so Mali linked
  no program; RetroArch, sharing the context, rewrote the presenter's vertex
  array with its own draws (black screen while the game rendered); libmali
  g29p1 reports no program binary formats, so the precompiled cache was thrown
  away and every cached shader rebuilt at each start (about 1.4 s a program).
  With the fixes the picture is right and Super Mario 3D Land runs at about 26
  fps at 1x where Vulkan holds 60: not playable, so the owner did not take them.
  They are kept on rk3566_core_builds' branch `parked/azahar-gles` (patches
  030-033 and the LD_PRELOAD shim the vertex array fix was proven with; 032 as
  committed is not enough, its commit says why).
  2026-12-27: `azahar-patch-075` (ROCKNIX's 0118) loads the disk cache on the
  context's thread again, which 027 had moved onto a thread of its own; the
  rest still holds. Super Mario 3D Land on the gl driver, 1.14's core and the
  one with 074-077: with the async GPU on (Auto) both crash at the first draw
  (glCreateShader fails on the worker); with it off (Disabled, or the
  variable at 0) both run with sound and draw no game (blue or black panel),
  and 1.14's core also fails a glCreateShader on its cache thread, the new one
  does not. libmali still reports no program binary formats.
  Where the frame goes on GLES (2026-11-12, the owner asked whether GLES could
  be made to win at 2x-3x; the build of 2026-11-09, Super Mario 3D Land from a
  savestate at 1x, an LD_PRELOAD timer around the core's GL calls and
  RetroArch's eglSwapBuffers): 22 frames a second where Vulkan shows 60, a
  frame of 45 ms = 20 ms in the swap + 7 ms in about 2000 GL calls + 17.5 ms of
  everything else on the emulation thread. That one thread needs 24.5 ms a
  frame before the GPU is counted, a ceiling near 40: the GL rasterizer has to
  stay on the emulation thread (patch 030), where Vulkan spreads the same work
  over the GPU worker and its own workers and leaves the emulation thread 7.7
  ms a frame. The 20 ms in the swap are the GPU not finishing the frame within
  a refresh (every program has a geometry stage on this path; about 20
  framebuffer switches a frame). And each new program is linked on the
  emulation thread at about 1.2 s (38 links in one half minute; the game stood
  for over a minute after the state loaded), with no cache between runs. With
  vertex shaders on the CPU (`citra_use_hw_shader` off) 19. A higher
  resolution only adds GPU time, so GLES does not overtake Vulkan there. Left
  as it is; the lever for 2x-3x is the Vulkan driver.
- The core keeps its NAND and SD card in an `Azahar` folder next to the games,
  as RetroArch keeps saves next to them here.
- Theme: nes-box has no 3ds folder, and ours goes into the theme (both of the
  image's copies, and by an OTA hook into an installed one). Its logo is
  Nintendo's own 3DS logo in nes-box's white and red; the picture is Samus from
  Nintendo's press render for Metroid: Samus Returns.

## Keys: L3 closes by itself, Home toggled Bluetooth — fixed in 1.3

The case names two buttons the code does not: Home is BTN_MODE (SDL's button
10, RetroArch's hotkey enable), Back is BTN_TRIGGER_HAPPY1 (SDL's button 17),
which nothing used. L3 is the switch under the left stick, and a hard push of
the stick closes it by itself: two key logs taken while the owner played
caught it down for 0.7 s and for 3 s (2026-10-24).

- **Azahar** swapped its screens on L3. It swaps them on Back now (above).
- **DraStic** opened its menu on L3. `drastic/hotkey`, an LD_PRELOAD library
  the launchers load when it is there, puts the menu on Home+X, the
  combination that opens RetroArch's menu. Home+X reaches DraStic as L3,
  still the menu's key in `drastic.cfg`; a real L3 is dropped; while Home is
  held no button reaches the game; Home alone still swaps the screens.
  Checked on the device with Diddy Kong Racing DS.
- **Home toggled Bluetooth.** ogage's rg503 branch runs `bttoggle.sh` at every
  BTN_MODE press, so each Home+X for RetroArch's menu turned Bluetooth on or
  off: about 15 toggles in the journal of half an hour of play.
  `ogage/patches/0001` removes it. Bluetooth is switched in Options >
  Bluetooth. The rg43h image gets the patch too: on the RG43V Pro the FN key is
  BTN_MODE (button 10) and RetroArch's hotkey enable, so FN+X toggled
  Bluetooth there in the same way; the RG43H Pro has no BTN_MODE and is not
  changed by it.

## GTA San Andreas: the camera turned by itself — fixed in 1.3.1

The GTA San Andreas port (folder `gtasa`, a wrapper around the Android game;
seen in its builds v15 and v30) reads the pad through evdev itself and grabs
it before SDL starts. It picks a layout by the pad's name, does not know
`rk3562-joystick` ("unknown device — using R36S layout as fallback" in
`gtasa.log`), and in that layout writes ABS_Z into the right stick's X and
ABS_RZ into its Y, where some R36S kernels report the right stick, taking
every axis's rest as (min + max) / 2. Here ABS_Z/ABS_RZ are L2/R2, 0..32767
and 0 at rest: after any event of L2 the right stick sits at full left (0
against 16383) and the camera turns until the right stick is moved; R2 does
it to the vertical. A press does it, and so does the trigger's noise: L2 rose
to 1000-1300, past the kernel's dead zone of 800, a few times in 30 s with
nobody pressing it. The vendor's kernel reports the triggers on the same axes
(`play_joystick`, 0..9, 0 at rest), and by the port's code it takes the same
branch there.

`trigaxes-off` (`trigaxes-off/`, built by `build_trigaxesoff.sh`), which
`runport.sh` preloads for a port script naming a `gtasa` folder, drops
ABS_Z/ABS_RZ from the process's reads of the pad; L2/R2 still reach the port
as BTN_TL2/BTN_TR2, which it binds them to. On the console with v30: the
camera stays, L2/R2 work (2026-10-26).

GTA III and Vice City (re3/reVC from PortMaster) read the pad through SDL's
game controller, which keeps the triggers apart from the right stick; a
camera turning there has another cause, not looked into (their stick dead
zones are 0 in `re3.ini`/`reVC.ini`).

## HDMI output did nothing — hotplug, sound and RetroArch's picture fixed in 1.4

Reported from the device on 2026-10-01: plugging a cable produces no reaction
at all. Fixed in 1.4 (below); the first findings are kept because two of the
three were wrong, and the next session should not start from the wrong guess
again.

**The kernel is not the problem, and this was checked rather than assumed.**
HDMI on this board does not come from the SoC. The panel is DSI, and HDMI comes
off an **RK628 RGB-to-HDMI bridge** — `rk628@50` on i2c4 (`i2c@ffa30000`),
`rk628-rgb-in` and `rk628-hdmi-out`, reached through the `route-rgb` display
route rather than an HDMI one.

The same bridge, the same device tree node and the same kernel config drive
HDMI successfully in the Android image for this board, which settles it:

* `rk628@50` is byte-for-byte identical between our built DTB and the vendor's
  `BSP/rk3562-rg52mini.dtb` — same bus, address `0x50`, enable/reset/interrupt
  GPIOs, and `soc_24M` at 24 MHz.
* Every RK628 and display symbol is identical between this defconfig and
  `mamaich/kernel_rk3562_rg52mini`, where HDMI works: `RK628_MISC`,
  `RK628_MISC_HDMITX`, `VIDEO_RK628_CSI`, `VIDEO_RK628_BT1120`,
  `ROCKCHIP_RGB`, `DRM_ROCKCHIP`, `ROCKCHIP_DW_HDMI`, `ROCKCHIP_INNO_HDMI`.
* The `rockchip_rgb` deferred-probe fix is in both trees.

So the gap is on the dArkOS side, and the first guess — that the bridge fix had
traded HDMI away — is wrong. HARDWARE.md's line "Only HDMI through that bridge
is lost" describes what happens when the bridge is silent, not what happens
here.

**What is on the dArkOS side is `scripts/rk3562/hdmi-test.sh`,** which writes
`/var/run/drmConn` and `/var/run/drmMode` for EmulationStation and RetroArch.
It cannot work as written, for three independent reasons:

    HDMI_STATUS=$(cat /sys/class/drm/card0-HDMI-A-1/status 2>/dev/null)
    if [ "$HDMI_STATUS" == "connected" ]; then
        echo 1 | sudo tee /var/run/drmConn
    fi

1. It reads `card0-HDMI-A-1`. The output here is the RGB route through the
   RK628, so the DRM connector is most likely not called that — and `2>/dev/null`
   makes a missing path indistinguishable from a disconnected display.
2. It runs once, from `@reboot` in crontab. Nothing re-runs it on hotplug. The
   udev rule that does fire on DRM events (`99-hdmi-audio.rules`) calls
   `audio-switch.sh`, which handles audio only.
3. `drmConn=1` assumes the HDMI connector is index 1, which is a guess rather
   than something read from the card.

The kernel command line carried `video=HDMI-A-1:1280x720@60` and named the same
possibly non-existent connector (the name is right, below; the mode was
dropped on 2026-11-16: "A 3DS game went to the panel").

Where to start is in TODO.

### Measured on the device, 2026-10-28: HDMI works, nothing follows the cable

Checked on a running rg52mini (kernel 5.10.226, dArkOS 1.3.1) with a cable
connected, over ssh. This corrects two of the three reasons above and confirms
the third.

* **The connector name is right.** `card0-HDMI-A-1` exists, reads `connected`,
  has a 256-byte EDID and a mode list starting at 1920x1080; extcon `4-0050`
  (the RK628) reports `HDMI=1`. So the hardcoded name, and with it
  `video=HDMI-A-1:1280x720@60` on the kernel command line, are fine (reason 1).
  The mode itself was not: the kernel's console set 720p on HDMI whenever
  nothing held the display, and the line has no `video=` for HDMI since
  2026-11-16 ("A 3DS game went to the panel", below).
* **`drmConn=1` is the right index** (reason 3): EmulationStation started with
  it comes up on `HDMI-A-1`.
* **There is one CRTC.** VOP2 exposes only `video_port0`, shared by `DSI-1` and
  `HDMI-A-1`, so the panel and HDMI are never on at the same time, and the kernel
  logs `drm_client: HDMI connected, disabling internal panel` on a plug. Which
  one EmulationStation drives is decided only when it **starts**, from
  `/var/run/drmConn`.
* **The actual defect is reason 2.** With the cable connected: `drmConn=0` and
  an EmulationStation restart stays on the panel; `drmConn=1` and a restart gives
  a 1920x1080p60 picture through the RK628 (`rk628 4-0050: src 1920x1080
  clock:148500`). A cable present at boot works because `hdmi-test.sh` writes
  `1`. A cable plugged in later does nothing, and unplugging leaves
  EmulationStation on an output that no longer exists, so the panel does not come
  back. (Cable present at boot working, and the unplug behaviour, are the
  owner's observations; the two restarts above are what was run on the device.)

**Fix:** `scripts/rk3562/hdmi-hotplug.sh`, run by
`scripts/rk3562/99-hdmi-hotplug.rules` on every DRM change event (the same event
that already drives `audio-switch.sh`). It waits 2 s for the bridge, compares the
HDMI status with `drmConn`, and on a difference rewrites `drmConn` and restarts
EmulationStation. `finishing_touches-rk3562.sh` installs both. (doster00's pull
request #2, merged 2026-10-29.)

On top of it (2026-10-29, the owner had seen the cable bounce): a burst of events
from a wiggled cable is coalesced (one handler runs, at most one more waits and
reads the cable afresh), and a new state is acted on only when it holds for a
second more (read five times). EmulationStation stays alive while a game runs
(the game is its child), so a restart ends the game with its unsaved progress:
- **Plugged in during a game:** the game goes on on the panel, and the switch to
  HDMI waits until it ends (one waiter, which runs the handler again).
- **Unplugged during a game on HDMI:** the game is ended with the restart, after
  the debounce. Waiting instead was tried in the pull request and leaves a black
  screen until the game is quit, because a game drawing on HDMI cannot move to
  the panel.
- **Games started from Ports** are not children of EmulationStation: their
  launchers run them in a systemd unit of their own (`NAME-port-UID`, from
  `systemd-run`), so restarting it did not end them. Left alone, such a game
  kept drawing to the output that was gone and held the display lock, and the
  next launch closed at once (seen on an RG52 Mini with Cuphead). They count as a
  game for the two cases above, and when the cable is pulled the handler stops the
  running `*-port-*.service` units.

**Found while testing the unplug:** switching to HDMI also leaves the internal
backlight at 0 (`/sys/class/backlight/backlight/brightness`), and nothing puts it
back, so after the switch to the panel the screen was black although
EmulationStation and the DSI link were up. The last non-zero value is kept by
`99-darkos-brightness.rules` in `/run/darkos-brightness`; `hdmi-hotplug.sh`
restores it when it switches back to the panel.

**Sound over HDMI had never worked** (doster00's pull request #3 and kernel
patch, 2026-10-30). The RK628's sound card (`rockchip,hdmi-rk628`, on SAI1) did
not probe: our device tree gave sai1 the `i2s1m0` pins, which the RGB output to
the RK628 holds as video data lines, so the kernel refused them (`pin gpio3-22
already requested by ff060000.syscon:rgb; cannot claim for ff810000.sai`) and
`rk628-sound` stayed deferred. The vendor's device tree (from the eMMC, v10 and
v14) puts sai1 on `i2s1m1`, GPIO3_B2-B5, which nothing else here uses, and so
does kernel eba0d6e. With it the card is there on the console (`card 1:
rockchiphdmirk6`; the speaker stays card 0, the panel as before). Two faults on
our side went with it:
- `audio-switch.sh` pointed `~/.asoundrc` at the HDMI card whenever a cable
  was in, card or no card, and then there was no sound at all, not even on the
  speaker. It now switches only when the card is in `/proc/asound/cards`.
- `.asoundrchdmi` named the card `rockchiphdmirk628`, but ALSA cuts card ids to
  15 characters, so the card is `rockchiphdmirk6`.

**RetroArch's picture lay on its side on HDMI** (pull request #5): patch 0000
turns the frame 90 degrees for the portrait panel, whatever the output.
`retroarch-patch-0025` turns it only when the display libgo2 picked is
portrait. On a landscape one it reports the real size and presents the frame
unrotated, as 0008 does on the landscape units. SDL ports were right already,
since SDL rotates only for a DSI connector.

Not covered: the picture stays 1920x1080, so a port or emulator that wants the
panel's 720x1280 gets whatever it asks of the HDMI mode list; and a game on HDMI
is ended when the cable comes out, so its unsaved progress is lost. **Checked with a cable on 2026-10-30** (the owner moved it, an HDMI grabber on
the PC showed the picture and recorded the sound):
- ES switches once per plug.
- RetroArch's picture on HDMI is upright and fills the height.
- The sound plays over HDMI (the owner again on 2026-11-01, with 1.5's master
  on the console).
- A game on HDMI is ended when the cable is pulled, and ES comes back on the
  lit panel.
- A cable plugged in during a game waits for its end.
- The same two cases with Cuphead, a Port in a `cuphead-port-0` unit, started
  by ES.

**The cable moved in and out every few seconds** while ES was starting on HDMI
made ES exit at once, several times in a row (`rk628: failed to get edid`).
After 5 failures in 10 s systemd stopped restarting it (the start limit), and
the handler's restart for the pull that followed was refused, or skipped as ES
was not running: a black screen until a reboot. The handler now restarts ES when
it runs, is being restarted or has failed, after `systemctl reset-failed`; not
when it was stopped on purpose. Checked the same way: the panel came back.

Not covered: why ES exits when HDMI's EDID cannot be read. While the cable is
moved, it fails until the next change is acted on.

**RetroArch's first start could stay silent on HDMI** (upstream dArkOS's
case): alsathread's write failed with the PCM still in SETUP. His 0017, our
`retroarch-patch-0026` (in 1.8, the retry counter moved out of the loop),
prepares the PCM and writes again, up to 3 times. On the panel the sound plays
as before; the HDMI case itself was not tried here, and the owner's HDMI checks
of 2026-10-30 and 2026-11-01 had sound without it.

### A 3DS game went to the panel; ES in a corner of the TV (2026-11-16) — fixed in 1.10

Reported by the owner: with HDMI in, a 3DS game moved the picture to the
console's panel, where the other emulators stayed on the TV; and now and then
the picture jumped as if the resolution changed, under ES or a game. Then, while
checking the first fix: after the cable was pulled and put back, ES did not
fill the TV.

**Vulkan on the panel.** ES, libgo2 (RetroArch's GL drivers) and SDL's KMSDRM
draw on the connector `/var/run/drmConn` names (`retroarch-patch-0014`,
`sdl2-patch-0005`). A program on Vulkan takes a display from VK_KHR_display,
and Arm's driver offers one: the first connected connector. Seen through
`VK_LAYER_DARKOS_rotate`'s log, with HDMI chosen: one display, "ARM vulkan DRM
display", 720x1280. So Azahar (on RetroArch's Vulkan driver) took the panel,
and the panel and HDMI share the one CRTC: the kernel switched it to the DSI
and HDMI went dark. Listing the panel after HDMI in the layer was tried first
and does nothing, as HDMI is not in the list at all. What works is the
connector's own status: `echo off > /sys/class/drm/card0-DSI-1/status` makes
the panel read "disconnected" and the driver offers HDMI (1920x1080);
`detect` undoes it. `hdmi-hotplug.sh` does that when it switches to HDMI and
undoes it when it switches back, and `hdmi-test.sh` at boot when the cable is
in. The panel is never shown while HDMI is chosen anyway. GL programs and ES
pick the connector by its index, which the status does not change.

**720p from the kernel's console.** The command line had
`video=HDMI-A-1:1280x720@60` (from the first build of the port). Whenever
nothing held the display, between a stop and a start of ES or around a game,
the kernel's console took HDMI back at 1280x720, and the next program set
1920x1080 again: each change made the TV pick the picture up anew. ES, started
while the console's 720p was on, took it for the screen's size and drew
1280x720 into the lower left of the 1920x1080 it set. That is not new: a
restart of ES on HDMI did it with and without the panel forced off (measured
on the console, the lit part of a kmsgrab frame: x 0-1279, y 360-1079 each
time), so every plug-in ended so, unless ES happened to start after the
console's mode change. Without `video=` the console takes the TV's preferred
mode, the one ES sets: after a boot one mode change (to 1920x1080) and none
after; ES fills the frame after a boot and after two restarts; a 3DS game and
a SNES game started as ES starts them and quit changed the mode no time, the
3DS game on HDMI. `finishing_touches-rk3562.sh` writes the line without it,
and an update carries `extlinux/extlinux.conf` (the dual-boot card's loader
takes the line from it too: seen in `/proc/cmdline`).

Checked on the owner's dual-boot card (1.10 test build, HDMI in): a 3DS game
on HDMI with the scripts as above and nothing bound or forced by hand; then the owner, on the TV: a 3DS game started from ES stays on HDMI and
fills it, and ES fills the TV after the cable was pulled (ES on the panel)
and put back.

### Kodi on HDMI: on its side, sound from the speaker; black panel after a pull (2026-11-17) — fixed in 1.10

Reported by the owner, three things.

**The picture lay on its side on the TV.** kodi-gbm draws on KMS itself, past
the SDL that turns every other program, so `kodi-patch-001` turns its frame
with the RGA (built with `-DKODI_GBM_ROTATE=90`). It did so whatever the
output: the panel's 720x1280 needs it, HDMI's 1920x1080 does not. The patch
now decides once the connector is chosen (`InitDrm`, after `FindConnector`):
on when its first mode is taller than wide, off otherwise; kodi.log says
which ("RGA software display rotation on (ROT_90) for DSI-1").

**The sound went to the speaker.** Kodi's ALSA device is `softvol`
(`guisettings.xml`), a PCM that only the speaker's `.asoundrcbak` defines.
`audio-switch.sh` puts `.asoundrchdmi` in place while a cable is in, and that
file had no `softvol`, so Kodi took the first card it found, the speaker.
`.asoundrchdmi` now defines `softvol` on the RK628's card too (a "Master"
control at 100%, which only Kodi goes through; the TV's remote sets the
volume). The default PCM stays plain `plughw`: routing it through softvol as
well made ES and Kodi fight over the card ("Device busy").

**Black panel after a pull, the menu's sounds heard.** Kodi takes the first
connector that is connected *and lit* (has an encoder bound). The kernel's
console sizes its buffer once, at boot, for the output that is there: booted
with HDMI in, 1920x1080. The panel's 720x1280 does not fit it, so after the
cable is pulled the console leaves the panel off (`/sys/kernel/debug/dri/0/state`
with Kodi running: the CRTC and every plane off, DSI-1 on no CRTC); ES picks
its connector itself and showed, Kodi found nothing and drew nowhere
("CWinSystemGbm::InitWindowSystem - failed to initialize Atomic DRM"). Not
new: the same after any boot with HDMI in. `kodi-patch-001` now takes a
connected connector that is not lit when none is, with its first encoder and
the first CRTC that encoder can use, and sets the connector's preferred mode
itself ("no connector is lit, taking connected DSI-1"). The kernel's console
itself stays off on the panel in that case; ES and games do not need it.

Checked by the owner on the dual-boot card (kodi-gbm bound over the image's):
Kodi on HDMI upright, full screen, sound on the TV; Kodi on the panel turned
right after a pull following a boot with HDMI in (kodi.log: "no connector is
lit, taking connected DSI-1", "taking crtc 71").
`build_kodi.sh`'s cache key gained `-rotportrait`, so a cache from before is
rebuilt.

### HDMI: the TV lost the picture once a minute (2026-11-17) — fixed in 1.10

Reported by the owner: under ES, a game or Kodi the TV went dark for a moment
now and then. Measured with an HDMI grabber (mean luma of every frame; a lost
signal reads Y 6-7, the picture 59-137): the signal goes for 0.5 s, four times
in about ten seconds (+0, +2.2, +7.3, +9.5 s), and the four come again every
56-63 s, for as long as it runs. Not under GammaOS on the same card (the owner
watched 3 minutes).

What it was not: no HPD change and no kernel line at a blink; no I2C traffic to
the RK628 (bus 4, 0x50) and no program started (ftrace, `i2c` and
`sched_process_exec`); the memory, GPU and CPU clocks held fixed changed
nothing. ES stopped, the kernel's console alone on HDMI: no blink in 200 s.

What it was: sound at 44.1 kHz. ES keeps a stream open on the HDMI card all the
time (SDL_mixer, 44100 Hz; `/proc/asound/card1/pcm0p/sub0/hw_params`), Kodi
too. With ES stopped and `aplay` playing silence to the card at 44100 Hz the
blinks came back, four groups in 220 s; at 48000 Hz none in 220 s. The RK628
takes its I2S clock (`mclk_sai0`) from the audio PLL, HPLL at 983.04 MHz,
which divides to 48 kHz's 12.288 MHz whole and to 44.1 kHz's 11.2896 MHz only
through the fractional divider (11289598 Hz). Android plays at 48 kHz.

**Fix:** `audio/.asoundrchdmi` (the `~/.asoundrc` while HDMI is in) sends
everything through a `plug` with the card's rate fixed at 48000 (`pcm.hdmi48`),
the default PCM and Kodi's `softvol` both. ES then opens the card at 48000
(hw_params), and under ES no blink in 250 s, where 44.1 kHz gave four groups.
RetroArch already played at 48000 (`audio_out_rate`). 44.1 kHz sound (ES's
music, Kodi's CDs and MP3s) is converted by alsa-lib's linear converter; the
image has no better one (no `libasound2-plugins`). A program that opens
`hw:` itself would still get 44.1 kHz through; no config in this repo names the card.

## Scraper: ScreenScraper's developer login (since 1.4)

ScreenScraper wants a developer login (devid, devpassword) in every request. ES
takes it at build time (`exports.sh`: DEV_ID, DEV_PASS; gitignored). The images
up to 1.3.1 were built without one, so every scrape failed with "Erreur de login :
Vérifier vos identifiants développeur".

`es-0003-screenscraper-dev-login.patch` decides at run time, in this order:
1. The user's own login: `ScreenScraperDevId` and `ScreenScraperDevPassword` in
   `~/.emulationstation/es_settings.cfg`.
2. The build's, if ScreenScraper takes it. It is asked once (`ssinfraInfos`),
   since a login in an image can go out of date. With no answer at all (no
   network) it is kept.
3. One fetched from a friendly project's server, whose address is in the
   patch. Its author asked that the source not be advertised, so release
   notes and these docs do not name it (the owner, 2026-10-31). It is fetched
   once per run while the server answers.

A check or fetch with no answer (curl, 5 s) is tried again a minute later, and
the login is kept in memory only. A user's ScreenScraper account (SCRAPER >
USERNAME, PASSWORD) is sent as before.

Checked on the console on 2026-10-31 with an ES built without a login: a single
game scraped through the fetched login, with cover, rating, developer and
description. The owner scraped on the 1.4 image the same day: it works.
The console's CA store verifies both servers. ScreenScraper's certificate
chains to Let's Encrypt YE2, which Python's certifi on the PC did not take.

## RetroArch from master: retroarch-next, a second choice (since 1.5)

The owner, 2026-10-31: besides the release (v1.22.2, the default), RetroArch
built from libretro's master, 64-bit only, for a user to pick by hand where a
fix of master's matters to a game. It is offered in EMULATOR SETTINGS as
`retroarch-next`, for every system ES starts with RetroArch's own command
line (61 with the alias systems: arcade, the 8- and 16-bit consoles, GB, GBC,
GBA, PS1, MSX ...). Systems started through a script of their own (n64.sh,
dreamcast.sh, saturn.sh, naomi.sh, atomiswave.sh, ppsspp.sh, amiga.sh ...)
are left out: those scripts tell emulators apart by name.

How it is made:
- `rk3562_core_builds/scripts/retroarch-next.sh` builds a pinned master commit
  (fab8d5f of 2026-10-31 in 1.5 to 1.9; a4d0a85 of 2026-11-12 in 1.10, below;
  62eeee4 of 2026-11-18 in 1.11, docs/TODO.md)
  with the 64-bit configure of `retroarch.sh`, and
  `patches/retroarch-next/`, the release's patches ported to master, numbered
  in the order they apply. `build_retroarch.sh` puts it at
  `/opt/retroarch-next/bin/retroarch` on the RG52 Mini, cached by the commit
  and a hash of the recipe and patches, and
  `scripts/rk3562/es-retroarch-next.py` adds the choice to es_systems.cfg.
- The binary is named `retroarch`, so whatever looks for a running RetroArch
  (hotkeys, sleep, the Vulkan driver choice) finds it.
- `/usr/local/bin/retroarch-next` runs it with `~/.config/retroarch-next/
  retroarch.cfg`, copied with the core options from the release's on its
  first start. Every path in that cfg is absolute to `~/.config/retroarch`,
  so the cores, BIOS, saves, states, playlists, remaps and overrides are the
  release's; a cores link there serves ES's `-L` path.
- NPU UPSCALE for PS1 (DuckStation, SwanStation) and the 16-bit consoles'
  cores in it as in the release (since 2026-11-24, "NPU UPSCALE" above).

What porting to master took. Master rewrote the `drm_go2` context (no libgo2:
its own dumb buffers, the RGA blit straight into them, for the Odroid Go
Advance) and moved its menu settings into tables, so ten of the release's
patches did not apply:
- the panel: the frame turned by ROT_90, not the OGA's ROT_270; scanout in
  XRGB8888 read by the RGA in the GL surface's own format, so red and blue
  cannot swap (patch 0020's subject on v1.22.2) and no RGB565 banding; the
  connector from `/var/run/drmConn`; a landscape output (HDMI) driven
  without a turn, where master refused it (0025's subject); the first mode
  where none is preferred (0010);
- Reboot and Shutdown in the main menu as on Lakka, no Reset to Default
  Config (0003); Ozone, its widgets and Material UI scaled for the panel
  (0005, 0006, 0009); the oga driver turned for this panel (0016);
- `/var/run/drmMode` (0011): as it is, it applies with fuzz into
  `drm_get_resources()`, before the connector exists; ported to the end of
  `drm_get_encoder()`, where v1.22.2 has it;
- network commands bound to 127.0.0.1 by default through master's own
  `network_cmd_bind_address` (0023), and no state serialized before a load
  (0024). Patches 0021 and 0022 are in master already.

Checked on the console (2026-10-31), as ES starts the games, against the
release: GBA, SNES, Mega Drive, FBNeo 60 fps, PS1 (pcsx_rearmed and the
DuckStation core) 50; N64 (mupen64plus_next) 50 and Azahar's Super Mario
3D Land on Vulkan 60 not through ES, which offers retroarch-next for neither
(their commands run `n64.sh` and `/usr/local/bin/retroarch` itself); pictures the right way up and colours the same as the
release's; RGUI's Quick Menu and main menu (ArkOS, Reboot, Shutdown).

On HDMI (2026-11-01, through the capture card): SNES and GBA at 60 fps, PS1
at 50, 1920x1080, the right way up, colours right, the games in 4:3, RGUI's
Quick Menu upright; with the cable out again, the picture back on the panel
at 60. Once, the first PS1 start after GBA showed garbage on the capture
card (bits of the GBA frame) while the console's own scanout held the right
PS1 frame; three more starts, that order among them, were clean, so it was
past the console (the RK628 bridge or the capture card).

The oga video driver (not the default) shows the panel the right way up and
in the right colours (RGB565 scanout); v1.22.2's oga swaps red and blue on
this panel and tears. On HDMI, oga turns the picture 90 degrees, in v1.22.2
as here: it is made for the panel, use gl there. Master's own oga turns
(ROT_270) show the panel upside down, as patch 0016 says.

**The pin moved to a4d0a85 for 1.10** (master of 2026-11-12, 717 commits
after fab8d5f; the owner, 2026-11-12: update it). All twelve patches apply as
they are, with line offsets only. Checked on the console on 2026-11-13, the
new binary bound over the installed one, each game started as ES starts it
with the `retroarch-next` emulator, the old binary and the new one in turn:
GBA (mgba_rumble), SNES (snes9x2010), Mega Drive (genesis_plus_gx), FBNeo,
PS1 (the DuckStation core) and GBC (gambatte) at 60 fps on both, sound
playing, no crash lines, the pictures the same (upright, same colours);
RGUI's Quick Menu and its main menu (ArkOS, the battery, Reboot, Shutdown);
with network commands switched on the port listens on 127.0.0.1 only,
answers VERSION and GET_STATUS there, nothing from the network, and QUIT
sent twice ends the game. Not checked again with this pin: HDMI, a 50 Hz
game, the oga driver, Ozone and Material UI.

**An update keeps the user's es_systems.cfg** (OTA: a file under `etc/` that
differs from both builds stays, the new one beside it as `.ota-new`), and the
entries come from `es-retroarch-next.py` at the image's build. So
`ota/hooks/1.5-es-retroarch-next.sh` adds them to such a copy, the same way and
only where missing; an untouched file is the image's already. Seen on the
owner's console, 2026-11-01: its es_systems.cfg was 1.4's, and Mega Drive
offered no retroarch-next; the hook added it for 61 systems.

## USB: ROMs from a PC over MTP (since 1.4)

On a cable to a PC the console shows up as a media device, as an Android phone
does, and ROMs are copied with the PC's file manager. Windows needs no driver.
Asked for by the owner on 2026-10-31.

How it works:
- `umtp-responder` (Debian's 1.3.10) serves `/roms` as storage "ROMs", plus
  `/roms2` as "ROMs (SD2)" when the second card is mounted. It does so through
  a FunctionFS function of a USB gadget that `darkos-mtp.service`
  (`scripts/rk3562/darkos-mtp.sh`) builds in configfs.
- The kernel had all of this already (`CONFIG_USB_CONFIGFS_F_FS`). The USB-C
  controller (`fe500000.usb`, dwc3) is OTG behind a role switch and becomes a
  device on a cable to a PC.
- `umtprd` runs as ark, so copied files are ark's: group `media_rw` with the
  ROM folders' ACLs, umask 002. Files and folders whose names start with a dot
  (`/roms/.darkos` and the like) are shown too; up to 1.8 they were not, and a
  PC could neither see nor copy them.
- The PC sees the model from the device tree without its vendor ("RG52 Mini"),
  maker "dArkOS". The serial is `dArkOS-` plus the board's serial.
- On by default. Options > "Disable USB File Transfer" stops it, and it no longer
  starts at boot; "Enable USB File Transfer" brings it back.
- ES lists new games after SELECT > UPDATE GAMES LISTS in a game list.

Measured on the console on 2026-10-31, with a cable to a Windows PC:
- about 21 MB/s to the console, a 300 MB file with the right checksum;
- browsing the 220 ROM folders;
- the cable pulled during a copy, and the PC finds the console again once it is
  back in.

What it took:
- **`-conf <file>`**, not `-conf:<file>`. With the colon umtprd quietly took
  `/etc/umtprd/umtprd.conf`, the package's example (storage `/var/lib/umtp`,
  maker "Viveris Technologies"). Windows then kept that name for the serial, so
  the serial got the `dArkOS-` prefix.
- **A cable pulled during a copy** left umtprd in a FunctionFS read that no
  signal ends, a zombie even after SIGKILL: the port came back configured, and
  the PC got no answer. Only unbinding the gadget from the controller returns
  the read. So the service unbinds first when it stops (`ExecStop`), and
  `99-darkos-mtp.rules` restarts it at every USB disconnect (`USB_STATE=
  DISCONNECTED` from the kernel's `android_usb` device). It skips the restart
  within 5 s of its own start, as the gadget's own unbinding sends the same
  event.
- A copy cut off this way leaves the partial file on the console. MTP on
  Android does the same.
- While a big file is being copied, the PC's file manager shows the console
  empty: MTP serves one operation at a time.

**A USB device on the port with the gadget up** (2026-10-31, a USB-C flash
drive). The port turned host and source by itself, and the drive came up as
`sda`. The controller's UDC is gone while the port is a host, and the service
restarted once at the disconnect. With the PC's cable back, the port was a
device again, the gadget bound again (umtprd logged one read error and
carried on), and Windows listed the ROMs.

## 351Files: a black screen on the RG52 Mini and the RG43H — fixed in 1.7

351Files started and showed nothing; the log it writes next to itself
(`/opt/351Files/351Files.log`) was full of `Unable to load image
'./res/0/file.png'`. The cause is upstream's: its commit a6a3f49 ("add 1.5x
scaling above 480p") turned the font size, line height, icon size and margins
into globals that start at 0 and are filled in only in the `DEVICE_RG351MP`
branch of `SDLUtils::init`. Every other device, the RG56PRO and RG43H blocks
of `patch_351files_rg52mini.py` included, kept 0: no icon folder (`res/0`), a
font of size 0, lines of no height.

`patch_351files_rg52mini.py` now also patches `src/sdlutils.cpp` to fill them
from the device's macros in the fixed-size branch. The RG43H's icon size is 32
now (28 had no folder in `res/`, which has 24, 32, 48, 58 and 64). The patch
stops, with a message, when `def.h` or `sdlutils.cpp` no longer contain what it
expects: `str.replace` does nothing then, and the image would carry a
half-patched app.

Checked on an RG43V Pro (built in the aarch64 chroot, installed in
`/opt/351Files`): the file list is there again. On the RG52 Mini 1.6's 351Files
starts on a blank screen and the patched build shows the /roms list
(2026-11-04, TODO.md, "For 1.7"). 351Files on the other devices of the project is
the same upstream code and may show the same black screen when built from
today's master; they were not looked at.

## Smaller things

* **No plymouth.** The command line carries `quiet splash` and
  `plymouth.ignore-serial-consoles`, but plymouth is not installed — only the
  leftover `text.plymouth` theme. The screen is simply black until
  EmulationStation starts. The boot logo (see HARDWARE.md) addresses this from
  the kernel side.
* **`enable_bluetooth.service` failed at boot** ("No default controller
  available") on revision B: the AIC8800 registers hci0 a few seconds into
  boot, after the script's `bluetoothctl power on`. bluetoothd powered the
  controller anyway, so only the unit's state was wrong. The script now waits
  up to 15 s for a controller and never fails the unit (1.2).
* **The PC-98 core could not load.** `np2kai` on christianhaitian's rg503
  branch since 2026-09-07 (NP2kai 5939e0c) leaves six `ymzadpcm_*` symbols
  undefined: "Failed to open libretro core". `build_retroarch.sh` takes the
  build before it (retroarch-cores e2a8f88be5), which loads on the device
  (1.2; found in llj503/dArkOS_ngp45ht).
* **fluidsynth runs all the time**, at 7-13 % of one core with nothing
  playing: Debian's `fluidsynth.service` user unit starts with ark's session
  and keeps a MIDI synth on the ALSA sequencer (client 128), with the sound
  device open. Nothing in the image was found to use that port - lzdoom links
  libfluidsynth itself - but a port that plays MIDI through ALSA would.
  Disabled for all users by `finishing_touches-rk3562.sh` in 1.2
  (`systemctl --global disable fluidsynth`); a port that needs it can start
  it with `systemctl --user start fluidsynth`.
* **ScummVM asks about "fluidsynth" in MIDI games** (fixed in 1.4, see "ScummVM
  opened every game on a dialog" above). Day of the Tentacle, for
  one, opens on "The preferred audio device 'fluidsynth' was not found ...
  Attempting to fall back to the next available device"; after OK the game
  runs on the fallback. `~/.config/scummvm/scummvm.ini` sets
  `gm_device=fluidsynth` and `mt32_device=fluidsynth` with
  `soundfont=.../Roland_SC-55.sf2`, but `/opt/scummvm/scummvm` is built
  without FluidSynth (no libfluidsynth linked, no plugin strings) and the
  SoundFont is not on the card. Not caused by the fluidsynth service above:
  ScummVM's device is its own driver. The same in 1.1, whose ScummVM and ini
  are identical (seen on the device on 2026-10-18).
* **A loud speaker on a nearly empty battery resets the console** (revision
  B, measured 2026-10-18 on battery only): the external amplifier's current
  peaks pull VSYS under the RK817's undervoltage threshold, and the PMIC
  restarts the board (ON_SOURCE 0xF5 = 0x10, RESTART_RESETB). With a
  full-scale signal and `DAC Playback Volume` at 252 (−1.1 dB, the most
  `rk817_dac_vol_put` accepts) it reset at 15 % after 20–40 s and at 11 %
  (3.49 V) within a second. dArkOS does not get there by itself: on a fresh
  card `alsactl init` sets the DAC to −20 dB (203), the value is stored and
  restored from then on, and ES and the volume keys only move the softvol
  `Master`. At 203, two 70 s runs at 15 % did not reset it. GammaOS hits it
  because Android puts the DAC at 252. Raising the DAC here needs a limit tied
  to the battery level; the GammaOS port is writing one for the rk817 codec.
* **A PortMaster port on a card without PortMaster** (a fresh card, the port
  copied over by hand) started without `control.txt` and `mod_dArkOS.txt`: no
  PortMaster controls, no E2BIG guard, no `LIBGL_GLES`, so Don't Starve's
  world was black again on the dual-boot card on 2026-10-19 although gl4es-fix
  was in the image. The image only ships the installer, in Tools. Since 1.3,
  `runport.sh` runs it before the first PortMaster port (with
  `~/no_es_restart`, or it restarts EmulationStation under the port), then
  `portmaster-e2big.sh`, then the port: seen on the device, the installer's
  output, then the game with its world, EmulationStation not restarted.
  Don't Starve's own shader fix (above) is in the game's files and has to be
  made again on a fresh copy of the port.
* **`rk3562-poweroff.service` failed at every shutdown**: "Failed to execute
  /usr/local/bin/rk3562-poweroff.sh: No such file or directory". Upstream's
  script has CRLF line ends, so `#!/bin/bash\r` is no interpreter. It is not
  installed any more (since 1.3): the kernel powers the PMIC off itself, after
  systemd-shutdown's last sync, and the script's i2cset would have cut the
  power before that sync.
* **N64 in RetroArch: the threaded renderer (1.3).** `mupen64plus_next` had no
  core options set. With `mupen64plus-ThreadedRenderer = "True"` in the
  image's core options AeroGauge (frames 600-1800) runs at about 57 fps
  instead of 54, Zelda's title (frames 1200-3000) at 57 instead of 52
  (TODO.md, 2026-10-24). An updated card gets the option from
  `ota/hooks/1.3-mupen64plus-threaded.sh` unless the user set it. N64 still
  starts `parallel_n64` in retroarch32 by default; mupen64plus_next and,
  since 1.9, armN64 are choices in ES.
* **RetroArch with mupen64plus_next could outlive a SIGTERM, and a game
  stopped with its unit lost its save memory — cause found 2026-12-30, fixed
  in 1.16** (`retroarch-patch-0028`, `retroarch-next-13`). On 2026-10-25
  `systemctl stop` of a transient unit running it (SIGTERM to the whole
  cgroup: the bash launcher, n64.sh and RetroArch) left RetroArch running,
  the picture frozen, until the 90 s stop timeout's SIGKILL, on libmali
  g29p1-4 and -5 alike. A SIGTERM to RetroArch alone ended it in 0.6 s
  (2026-10-24), and its own quit (the hotkey twice, `quit_press_twice`) in
  1.4 s. retroarch32 with `parallel_n64` did the same once in a test harness
  (2026-10-18).

  What differs is a second SIGTERM. systemd signals every process of a unit
  it stops and, once the unit's main process is gone, signals what is left
  again (stop-sigterm, then final-sigterm); with a launcher script as the
  main process that is 4.3 ms after the first (ftrace's `signal_generate`,
  both from systemd). RetroArch 1.22.2 began its orderly quit on the first
  signal and called `exit(1)` from the signal handler on the second
  (`frontend_unix_sighandler`): the atexit handlers and the static
  destructors ran under threads that were still running, and the save
  memory was never written. Seen on 2026-12-30 with the release build, the
  unit stopped by systemd: mupen64plus_next hung for 90 s (final-sigterm
  timed out, SIGKILL; the Mali blob, 1 of 1), aborted in glibc
  ("pthread_mutex_lock ... assertion failed", 3 of 3 on a trial Mesa setup)
  or, once, crashed in `FrameBufferList::renderBuffer`, its list of
  post-processing steps freed under the emulator's thread; the `.srm` was
  not written in 3 of 4 stops (N64) and 1 of 1 (GBA, mGBA). Two SIGTERM 4 ms
  apart to RetroArch alone did the same. Azahar's crash at a stop ("Stopped
  by SIGTERM" in the 3DS section) has that `exit()` at the bottom of its
  stack.

  ES's unit is stopped the same way at a power-off, a shutdown or an update,
  and its main process is a bash wrapper that leaves SIGTERM at its default
  (`SigCgt` on the console): by that, a power-off with a RetroArch game
  running lost what the game had written to its save memory since its
  start. Not tried from ES itself. `darkos-lowbat` (1.14) sends the game one
  SIGTERM and waits, so a low battery's power-off saved.

  The patch: a SIGTERM or SIGINT within 8 s of the one that began the quit
  is the same request; a later one ends RetroArch with `_exit(1)`, as master
  does on any second signal. Checked 2026-12-30 with trial builds bound over
  the console's: gone in 0.6 s, the `.srm` written, nothing in the journal
  (N64 4 of 4, GBA 1 of 1, and with two SIGTERM 4 ms apart). retroarch-next
  did not hang, it ended with `_exit(1)` and lost the save memory the same
  way; with its patch it logs "Content ran for a total of ..." and its
  buffered output comes out (3 of 3 against 0 of 3). `TimeoutStopSec=10` in
  `emulationstation.service` (1.3, when a power-off during an N64 game took
  a minute and a half) stays for whatever else will not end. To try on the
  first 1.16 build: a power-off from ES with a game running.
* **mupen64plus_next could end in a segmentation fault at a random moment of
  a game — found 2026-12-30, fixed in 1.16**
  (`mupen64plus-nx-patch-drawarrays-overread`). With the threaded renderer
  (the image's setting since 1.3) GLideN64's wrapper copies a draw's vertex
  array into a ring buffer for the GL thread, and `wrDrawArrays` took one
  vertex (88 bytes) more than the draw has. Clipped triangles are drawn from
  a `std::vector`; when clipping fills it to its reserve the extra vertex
  lies past the block, and where that block is the last thing mapped in its
  heap the copy faults (`memmove` under `RingBufferPool::createPoolBuffer`,
  on the emulator's thread). Rare: 3 times in about 40 runs of AeroGauge's
  demo under retroarch-next on a trial Mesa setup, 16-17 s in; not seen in
  ordinary runs on the Mali blob. The read is there with both drivers,
  though: under an LD_PRELOAD allocator that ends every block of a whole
  number of vertices at an unreadable page the release core faulted in every
  run (5 of 5, the Mali blob included), the patched one in none (6 of 6).
  gonetz/GLideN64 master (a04081a) has the same line; the standalone
  mupen64plus built from it did not fault under that allocator (2 runs, the
  Mali blob) and is left as it is.
* **`liblc3-0`, `libreadline7` "could not install"** — these are deliberate.
  `bluetooth_needed_packages.txt` lists the names from several Debian releases
  side by side, and the ones that do not exist in trixie are simply skipped.
  `liblc3-1` installs.
* **`libeatmydata.so` from LD_PRELOAD cannot be preloaded** — harmless, and
  the message says `ignored`. `cleanup_filesystem.sh` removes eatmydata while
  `LD_PRELOAD` still names it. The loader carries on with a real `fsync`.

## J2ME: both cores on the system OpenJDK 21 — not in the images from 1.7 to 1.11, fixed in 1.12

**Found on 2026-11-21: the fix below never reached an image.** `finishing_touches-rk3562.sh`
ran `patch-freej2me.py` and then, further down, copied `scripts/freej2me.sh`
over it, the stock script. 1.11's `freej2me.sh` downloads JDK 11 for both
cores, and the `freej2me` core dies on it with `UnsupportedClassVersionError`
(class file 65); the J2ME list in `es_systems.cfg.rk3562`, the one the image
installs, still offers `freej2me-plus` first (the reorder went into the
`-64bit_Only` file only). The 1.7 check below was made on files edited on the
console, not on a built image.

**For 1.12:**
- The patch runs after the copy.
- It puts **both** cores on the image's OpenJDK 21. `freej2me-plus`'s jar is
  built for Java 8 (`build_retroarch.sh`), so it runs there too, and neither
  core downloads 197 MB over Wi-Fi any more.
- The `freej2me-plus` core comes from rg503's build of 2026-11-17 (f4e04d7,
  retroarch-cores 91b095c), taken alone in `build_retroarch.sh` as np2kai is;
  the branch's head also has the parallel_n64 that draws no 3D. The core at
  the pin (2025-10) with the current jar is what drew the white, torn picture.

Checked on the console with MobileGame.jar (RehanSaeed/Shooter, MIT, MIDP 2.0),
each change bound over the installed file: the stock script and the old core:
the JDK 11 download, then nothing drawn in the window; the new core on JDK 11:
the game's menu; the patched script, `freej2me` core: the menu at 43 fps;
`freej2me-plus` with the new core on OpenJDK 21: in play at 60 fps, the
picture right.

The rest of this section is as written for 1.7:

* **What was wrong.** The `freej2me` core runs `freej2me-lr.jar`, which is
  compiled for Java 21, but `/usr/local/bin/freej2me.sh` (upstream's) downloads
  Azul Zulu JDK 11 (197 MB, needs Wi-Fi) and runs the core on it: the core
  dies with `UnsupportedClassVersionError`. The `freej2me-plus` core, the
  default of the J2ME list, starts on JDK 11 but drew a white, torn picture on
  this RetroArch build on the RG52 Mini (2026-11-03); the cause was not found.
* **What the build does.** `scripts/rk3562/patch-freej2me.py` (called from
  `finishing_touches-rk3562.sh`) makes `freej2me.sh` use the image's
  `/usr/lib/jvm/java-21-openjdk-arm64` for the `freej2me` core, with
  `-Dfile.encoding=ISO_8859_1` (under Java 21 the default is UTF-8, which
  crashed Prince of Persia: Warrior Within with `ArrayIndexOutOfBounds 65533`).
  No download. `freej2me-plus` keeps the JDK 11 path. If `freej2me.sh` is not
  the stock one, the script says so and leaves it as it is; if the OpenJDK 21
  is missing at run time, `freej2me.sh` behaves as before. The J2ME list in
  `es_systems.cfg.rk3562-64bit_Only` now offers `freej2me` first.
* **Tested** on an RG52 Mini: Diamond Rush (Gameloft, K790 v1.0.3), Bounce
  Tales (Nokia v2.0.4) and Prince of Persia: Warrior Within (Gameloft
  v1.0.7), through the same edit applied to the installed files; the patch
  script itself was run against the `freej2me.sh` of an rg43h image (applies,
  second run says "already patched", an unknown script is left alone).
  Not tested on an RG43. Heavy games get warm (about 75 C).
* **Known:** Start+Select may not close a J2ME game (cause not found). Some
  games are not compatible with FreeJ2ME (ViMAP's "Diamonds Duel" needs an XML
  parser it lacks).

## J2ME: freej2me-plus 1.54, the core and its jar from one commit — in 1.17

The core and `freej2me-plus-lr.jar` talk over a pipe and have to be of one
version. Until 1.16 the build took the jar from upstream's head whenever a new
release had come out, and the core from rg503's prebuilt ones, pinned. They
fitted only because the release was the same as the core's: an older core with
a newer jar is what drew the white, torn picture of 2026-11. 1.54 came out on
2027-01-02, in the morning of a test build, and that build would have paired
it with the core of 2026-11-17.

Since then `scripts/freej2me-plus.sh` of the core builds pins one commit, and
`build_retroarch.sh` takes both files from that one build, or stops.
christianhaitian's patch 0001 (saves in `/dev/shm/j2me/rms`) is kept beside
the others and not applied: the image's jar never had it, and the saves would
have moved.

**Saves.** 1.54 names a game's folders of saves and settings differently
(`8a3003de_TXlHYW1l` for `MyGame`: a hash and the name in base64) and renames
the old folder at the game's first start. Seen on the console for the
settings; the code for the saves does the same (read, not run). After a
roll-back to 1.16 the old version does not find the renamed folders: rename
them back by hand.

## J2ME: freej2me at 42 fps — in every image up to 1.14, fixed in 1.15

The 1.14 smoke gave the `freej2me` core (hex007's, not ES's default
`freej2me-plus`) 41.8 fps, where an earlier smoke on another card gave 60.
Not the release: the core, its jar, Java 21 and RetroArch were unchanged, and
that card had its "Game FPS Limit" (`freej2me_fps`) on "Auto".

* **What was wrong.** The core asks the Java side for a frame on every
  `retro_run` and waits for it. `Libretro.java` slept 1000/fps ms ("60", the
  default: 16 ms) on every request and only then read, converted and sent the
  240x320 frame, so a frame took the sleep plus the work, about 24 ms: 42 fps.
  "Auto" (shown as "Disabled") does not sleep and gives 60.
* **Why not "Auto" as the default.** `freej2me-plus` reads the same key from
  RetroArch's one core options file, and there the limit paces the game itself
  ("some even run faster than intended when they get over a certain FPS
  threshold", its own help); it gives 60 with "60".
* **What the build does.** `scripts/rk3562/patch-freej2me-fps.py` (called
  from `build_retroarch.sh` before `ant`) makes the limiter sleep only until a
  period has passed since the last frame began, so "60" gives the display's 60
  and "30"/"15" limit as before. The jar's cache key carries the script's
  hash. The script keeps the file's CRLF; a source it does not recognise stops
  the jar's build (`verify_action`).
* **Tested** on an RG52 Mini, image 1.14, MobileGame.jar as ES starts it, 20 s
  each: the image's jar 41.8 fps; the patched one (built from the same
  upstream commit eb4ac87; the unpatched source compiles to the image's classes
  exactly) 60.0 and 60.0, RetroArch's threads 33% and 10%, the same as "Auto"
  gave; sound running, no crash lines. A first try that timed the period from
  the end of the send gave 52.

## retrorun: red and blue swapped — in 1.2 to 1.7, fixed in 1.8

The owner saw Crazy Taxi blue instead of yellow under retrorun (2026-11-07).
retrorun scans out 24-bit RGB (RG24), and the RK3562's display controller takes
24-bit RGB with its bytes the other way round from the RK3568, whose order the
kernel's `vop2_win_rb_swap()` encodes. `kernel_rk3562` 84be12412 gives the
RK3562 the opposite swap for RGB888 and BGR888. Seen through the webcam: 1.7's
kernel shows Crazy Taxi's title cyan, 1.8's yellow, as a kmsgrab of the buffer
does. The 32-bit formats were right before (ES, RetroArch, every emulator), and
ES is unchanged (TODO.md).

## Zeebo: the zeebx core (since 1.8)

* **What is there.** ZeebxTeam's zeebx-emu v0.5.1 as a RetroArch core
  (`zeebx_libretro.so`), ES system "zeebo" reading `/roms/zeebo` (`.mod`,
  `.zip`, `.7z`). christianhaitian's recipe cloned NextOs-Ports/zeebx-nextos,
  which is gone; ours builds zeebx-emu, whose locked crates want a newer Rust
  than trixie's, so the recipe unpacks a pinned official Rust 1.99.1.
* **A game has to be zipped as the console lays it out:** `mif/<id>.mif` and
  `mod/<id>/...`. A zip with every file at its root stops at "IMICRO3D failed
  creation".
* **Two patches of ours.** `zeebx-patch-0001`: with the hardware rasterizer the
  core delivered its 2D frames (IDisplay/IBitmap) as pixels, which RetroArch's
  GL driver ignores once a hardware framebuffer exists, so the screen stayed
  black; the patch blits them into RetroArch's framebuffer. `zeebx-patch-0002`:
  2D blits without a checked get/set per pixel, and the media list looked at
  once per 0.5 ms of the game's clock instead of at every API call.
* **Speed:** Action Hero 3D, the one game tried, runs its title, menus, story
  and first stage at about 60% of full speed (real-time audio 50% -> 59%
  with patch 0002), playable; upstream's issue 67 reports about half speed for
  dArkOS as well. Other games are not tried.
* **The update** adds the system to a user's own `es_systems.cfg` and makes
  `/roms/zeebo` (`ota/hooks/1.8-zeebo.sh`).

## PS2: PCSX2's game patches in ARMSX2 (patches.zip) — in 1.9

* **What was missing.** Up to 1.8 every game start logged "Failed to open
  patches.zip. Built-in game patches are not available": PCSX2's per-game
  patches (PCSX2/pcsx2_patches: widescreen, no-interlacing, 60 fps and other
  fixes) are a separate download that ARMSX2's source does not carry.
* **What the build does** (`build_pcsx2sa.sh`, 23f58f5): zips pcsx2_patches at a
  pinned commit (b919d7f, 2026-11-09, 4719 files; 192ee9b when it was added,
  the one checked below) as their CI does and installs
  it as `/opt/pcsx2/share/PCSX2/resources/patches.zip`. The zip is cached under
  that commit, apart from ARMSX2's own cache.
* **Nothing changes by itself.** ARMSX2 2.9.2 enables unlabelled patches on its
  own, and every patch in the database sits in a named group, so a game runs as
  before until a player turns one on:
  - for every game, the pause menu (Select+X) -> Settings -> Graphics Settings:
    "Apply Widescreen Patches" (a "Widescreen 16:9" group in 4281 of the files)
    and "Apply No-Interlacing Patches" (332); in `PCSX2.ini`,
    `EnableWideScreenPatches` and `EnableNoInterlacingPatches`, both false in
    our template up to 1.14 (from 1.15 the first is true, the owner's call of
    2026-12-21: the panel is 16:9);
  - per game, the pause menu -> Game Properties -> Patches, which lists the
    game's groups (60 FPS, 480p Mode, Remove Blur and so on); in the game's
    `gamesettings/<serial>_<crc>.ini`, `[Patches]` `Enable = <group>`.
  A pnach of the player's own for the game, in the patches folder, replaces the
  zip's file for that game whole (ARMSX2's rule, unlike PCSX2's). The Patches
  page's online search installs into that folder too, so after installing one
  from there the game's built-in groups are no longer listed.
* **Checked** on 1.8 with the zip bound over the resources (2026-11-09), Jak
  and Daxter from the owner's savestate as ES starts it: as it is, "Found 3
  game patches" and none enabled; with widescreen on, "Enabled patch:
  Widescreen 16:9" and "Setting aspect ratio to 1.7777777 by patch request",
  the picture 16:9 across the whole panel with more of the scene at the sides;
  No-Interlacing turned on in the game's settings, enabled. The speed the same
  in all three. A widescreen patch draws more of the scene, so a heavy game can
  run slower with it; PCSX2 warns that these patches "can cause issues".

## BIOS check before a game starts — in 1.9

* **What it was.** Most emulators started without a BIOS they need quit at
  once and say nothing on the screen. RetroArch exits with status 1 and logs
  nothing without `--verbose` (with it, Genesis Plus GX says `Unable to open
  CD BIOS: "/roms/bios/bios_CD_U.bin"`); ARMSX2 writes "VMManager::Initialize
  failed" to its emulog.txt. The player is back in ES with no word of why (TODO,
  the owner 2026-11-02). Some cores load anyway and stay on a black or error
  screen: FreeIntv, Mini vMac, Beetle Lynx, PX68k, fMSX, blueMSX without its
  machine, 1.8's Opera. The BIOS cannot ship in the image (copyright).
* **What happens now** (`scripts/rk3562/darkos-bios-check`). Before a game
  starts, the retroarch, retroarch32 and retroarch-next wrappers and the
  ARMSX2, Mednafen, NAOMI and Atomiswave launchers ask it for the files the
  chosen core or emulator cannot start the game without. When one is missing, a
  box lists them, says what each is and where they go: EASYROMS/bios with the
  card in a PC, ROMs/bios over USB file transfer; on a card shared with GammaOS,
  ROMs/bios in the internal storage. Back (the default) returns to ES, Start
  anyway starts the game. A file whose name differs only in upper/lower case is
  named as well ("there is Bios_cd_u.BIN: rename it to bios_CD_U.bin"): exFAT
  finds it, the ext4 ROMs folder of a shared card does not. The text is Russian
  when ES is.
* **When RetroArch quits anyway** with status 1 within 10 s (a BIOS of another
  region or a bad dump, a damaged game file, a core the check knows nothing of),
  the wrapper starts it again with `--verbose`, keeps the last 300 lines of its
  output and shows their ERROR lines. A game that loads on the second try just
  runs.
* **What it asks for.** Only what makes a load fail or leaves the game unable
  to run, read from each core's source on 2026-11-09 and, where the image ships
  an older prebuilt core, from that core's commit. The firmware lists of the
  cores' .info files are no guide: FreeChaF has HLE yet lists all three of its
  files as required, O2EM, fMSX and blueMSX list every model's files,
  Gearcoleco misses names it takes. Where the right file depends on the disc's
  region, any one passes, and a failed start then names the right one. Where
  it depends on a core option, the value RetroArch gives the core is read
  (retroarch-core-options.cfg, then the core's, folder's and game's .opt).

  | System and core | Files (in /roms/bios) | When |
  |---|---|---|
  | Sega CD: Genesis Plus GX, PicoDrive | bios_CD_U.bin, bios_CD_E.bin or bios_CD_J.bin (PicoDrive's other names too) | a disc; with PicoDrive not an MSU-MD one (a cartridge of the disc's name beside it) |
  | PC Engine CD: Beetle PCE Fast, SuperGrafx, PCE; Mednafen | syscard3.pce, or the card the core option (mednafen.cfg) names | cue, ccd, chd, toc, m3u |
  | FDS: Nestopia, FCEUmm; Mednafen | disksys.rom | the fds folder, a .fds, a zip with one |
  | Neo Geo: FBNeo | neogeo.zip (or in bios/fbneo, or the game's folder) | the game's zip without the four BIOS ROMs (full non-merged sets carry them) |
  | Neo Geo CD: FBNeo | neocdz.zip or neogeo.zip, the same places | |
  | Neo Geo: Geolith | aes.zip (its default AES) or neogeo.zip; neocdz.zip for discs | .neo; chd, cue |
  | NAOMI, Atomiswave: flycast (RetroArch, standalone, retrorun) | dc/naomi.zip (naomi2.zip, a few games' own), dc/awbios.zip, or in the game's folder | the game's zip without the BIOS ROMs |
  | 3DO: Opera | any 3DO BIOS | builds without the built-in Opera Boot: 1.8's (2024-10), not 1.9's (below) |
  | PS1: SwanStation, DuckStation | any file of a PS1 BIOS's size | SwanStation builds without the built-in OpenBIOS: 1.8's (2024-06), not 1.9's; PCSX ReARMed has HLE |
  | PS2: ARMSX2 | a PS2 BIOS under any name: 4 to 8 MiB with a ROMDIR, as ARMSX2 finds one | |
  | Saturn: YabaSanshiro | saturn_bios.bin, sega_101.bin or mpr-17933.bin | even with its HLE option on; Yabause does without |
  | Intellivision: FreeIntv | exec.bin and grom.bin | |
  | PC-FX: Beetle PC-FX | pcfx.rom | |
  | Lynx: Beetle Lynx; Mednafen | lynxboot.img | a cartridge, not BS93 homebrew |
  | Atari ST: Hatari | tos.img, or the TOS its option names | hatariB only when its option names a file |
  | Mac II: Mini vMac | MacII.ROM or MacIIx.ROM | |
  | X68000: PX68k | keropi/iplrom.dat (or another IPL), keropi/cgrom.dat | |
  | CD-i: SAME CDi | same_cdi/bios/cdimono1.zip (or 7z, a folder, the game's folder) | |
  | Palm: Mu | the ROM of the model in its options (palmos41-en-m515.rom) | |
  | Odyssey 2, Videopac: O2EM | the BIOS its option names (o2rom.bin) | |
  | ColecoVision: Gearcoleco | colecovision.rom or coleco.rom | |
  | MSX, ColecoVision: blueMSX | Machines/<the machine>/config.ini and the ROMs it lists | the image's build has no C-BIOS fallback |
  | MSX: fMSX | the model's ROMs (MSX2P.ROM and MSX2PEXT.ROM by default); DISK.ROM | DISK.ROM for disks |
  | Amiga CD32, CDTV: PUAE, UAE4ARM | the CD32 (CDTV) Kickstart and its extension ROM | a disc, with the default model options |
  | 64DD: parallel_n64 | 64DD_IPL.bin | .ndd, builds without the built-in IPL |
  | Super Cassette Vision: EmuSCV | upd7801g.s01 (or its other names) | |
  | Sufami Turbo, Satellaview: snes9x | STBIOS.bin, BS-X.bin (or in the game's folder) | a Sufami Turbo cartridge; .bs |
  | Enterprise: ep128emu | ep128emu/roms/ide12.rom | .vhd |

  Not asked for, the cores do without: gpSP, NeoCD (the image's has the
  built-in BIOS), Opera and SwanStation as 1.9 builds them, FreeChaF, PUAE and UAE4ARM for floppies and hard disks
  (AROS), Atari800 and a5200 (Altirra), X1, NP2kai, Yabause, flycast's
  Dreamcast (Dreamcast's launcher is not hooked), PCSX ReARMed.
* **The switch.** Options -> Advanced -> Disable BIOS Check (a flag,
  `/home/ark/.config/.NOBIOSCHECK`) turns off the check and the second start
  both; Enable BIOS Check turns them back on. On by default.
* **Cost.** About 0.1 s a game start on the RG52 Mini: python3 -IS with only
  os and sys loaded (re, subprocess when a box is shown), zips read by its own
  few lines instead of zipfile, which alone took 80 ms to import.
* **Checked** on 1.8 (the owner's card shared with GammaOS, 2026-11-09), the
  launchers bound over the image's and an empty folder bound over /roms/bios
  for the runs that needed one:
  - 21 core and game pairs on the card: nothing missing with the owner's BIOS,
    the right files named with the empty folder; Yabause, PCSX ReARMed and the
    cartridges passed in both. The owner's Neo Geo zips carry the BIOS ROMs:
    no box for them either way.
  - Sega CD started as ES does: the box; Back, and nothing started. Start
    anyway: RetroArch failed, started again, and the second box showed
    `[libretro ERROR] Unable to open CD BIOS: "/roms/bios/bios_CD_U.bin"`.
  - PS2 in Russian; Atomiswave on standalone flycast; Lynx in Mednafen: the
    boxes, and nothing started after Back.
  - With the owner's BIOS: the Sega CD BIOS screen and ARMSX2's game, no box.
  - The switch both ways: off, the same start went back to ES in silence as
    before; on again, the box.

## Opera (3DO) and SwanStation (PS1) from upstream — in 1.9

* **Why.** The image downloaded rg503's builds of both: Opera 67a29e6
  (2024-10-25) and SwanStation 7a27436 (2024-06-07). Both cores have since got
  a built-in BIOS. Opera has Opera Boot, its maintainer's open boot ROM, the
  default since 684926fe20 (2026-10-13). SwanStation has a copy of OpenBIOS,
  used when no PS1 BIOS is found (7bd9645, 2026-03-28). Without a BIOS file,
  the old Opera stayed on a black screen ("no BIOS ROM found") and the old
  SwanStation did not load the game. The owner, 2026-11-09: update them if it
  is not much work. SwanStation is not PS1's default; PCSX ReARMed is, with its
  HLE BIOS.
* **What the build does** (`build_retroarch.sh`): `build_a53_core opera pinned
  opera` and `build_a53_core swanstation pinned swanstation` over the
  downloaded cores. Our recipes pin 595fd1d and 631f0fb (rk3566_core_builds).
  SwanStation's recipe looked for `swanstation-libretro/` and cloned into
  `swanstation/`, so a second run failed. christianhaitian's RK3566 rumble
  patch for it is dropped: it no longer applied, and it wrote the motor's duty
  cycle to `/sys/class/pwm/pwmchip0` or `1`. On the RG52 Mini those are the fan
  and the backlight, held by the kernel and not exported, so it never wrote
  anything. The pad rumbles through RetroArch's rumble interface (the joystick's
  force feedback), which the core calls as it is. Built under qemu in the arm64
  chroot: Opera in 1 minute, SwanStation in 6.
* **What changes for a player.**
  - 3DO: Opera Boot is the BIOS by default, even with a BIOS file in
    /roms/bios. This is upstream's choice, kept. Quick Menu -> Core Options ->
    BIOS (rom1) picks a file instead. States of the old build (version 1)
    should load: the new one writes V4 and its loader still takes V1 to V3
    (read in its source; not tried, there is no 3DO game on the card).
  - SwanStation: with a BIOS file nothing changes. Its states: the old build
    wrote version 55, the new one writes 57 and loads down to 42.
  - The BIOS check passes both by itself: Opera's file carries
    `opera-boot-internal`, and SwanStation's lacks "Failed to load %s BIOS"
    (above).
* **Checked** on 1.8 (2026-11-09), the new cores bound over the image's:
  - Opera with no game: the old build stays black without a BIOS and boots
    panafz1.bin with the owner's files. The new one shows Opera Boot's screen
    both ways.
  - SwanStation, Double Dragon as ES starts it, with the owner's BIOS: the old
    build 60.0 fps at 12% of the four cores, the new one 60.0 at 13%. With an
    empty folder over /roms/bios, the new one started the game on OpenBIOS
    (60.0, title screen).

## OpenCL, and FFmpeg 4 for 32-bit ports — in 1.9

* **OpenCL.** Both Mali blobs carry OpenCL 3.0: the 64-bit g29p1 and the
  32-bit g13p0 (`ARM Platform`, device `Mali-G52 r1p0`). A program linked to
  libMali reached it before. Debian's programs and most others go through the
  standard ICD loader (ocl-icd, `libOpenCL.so.1`), which finds a driver by a
  file in /etc/OpenCL/vendors. There was none, so the loader saw no platform,
  and the 32-bit side had no loader at all. Now /etc/OpenCL/vendors/mali.icd
  holds `libmali.so.1`: a bare name, so each arch's loader opens its own blob.
  The armhf loader is installed with the FFmpeg 4 dependencies below
  (`finishing_touches-rk3562.sh`).
* **Why not the link upstream removed.** christianhaitian's 4837de9 ("Fix
  video previews and screensaver for rk3326") took `libOpenCL.so` and
  `libOpenCL.so.1` out of the names linked to libMali: with the loader's own
  name pointing at libMali, video previews broke. The ICD file keeps the
  loader. ES does not load OpenCL at all here: VLC decodes the previews with
  our FFmpeg build, which uses rkmpp and links no OpenCL. The `libOpenCL.so`
  link to libMali stays; it is a name for linking only.
* **FFmpeg 4 for 32-bit ports.** `fetch_compat_libs.sh` puts Debian 11's
  FFmpeg 4.3 libraries in both lib folders for PortMaster ports
  (libavcodec.so.58, libavformat.so.58, libavutil.so.56, libswscale.so.5,
  libswresample.so.3), taken out of their .debs without what they link. The
  64-bit side had all of it already. On the armhf side 22 libraries were
  missing (libOpenCL.so.1, libva, libvdpau, libbluray, libzmq and others), so a
  32-bit program could not load them at all. The build now installs Debian's
  armhf packages for them: 27 with what they pull, 7 MiB.
* **The second fault under it.** Debian 10/11's armhf libx264.so.155 and .160
  ask for an executable stack, and glibc 2.41 refuses such a library to
  dlopen() ("cannot enable executable stack as shared object requires").
  x264 runs nothing from its stack: its assembly only lacks a .note.GNU-stack
  section, which Debian's later builds add. So the build clears the flag
  (`scripts/rk3562/clear-execstack.py`, one byte of the program header). These
  were the only two libraries in either lib folder asking for an executable
  stack.
* **Checked** on the 1.9 test build (2026-11-09), with the packages installed
  and the file written by hand as the build does:
  - OpenCL through the loader: a kernel built and run on the GPU with the
    right results, 64-bit on g29p1 and 32-bit on g13p0. Without the file the
    loader found no platform.
  - ES restarted on a gamelist with a test video, with and without the file:
    the video plays, ES stays up, and its process maps no OpenCL library.
  - 32-bit FFmpeg 4: before, `libavcodec.so.58` failed on `libva-drm.so.2`, and
    with that there, on libx264's stack. After, a 32-bit program loads all
    five, demuxes and decodes 300 frames of H.264 in 1.5 s (64-bit 1.2 s).
  - 32-bit RetroArch unchanged: PS1 (pcsx_rearmed) and N64 (parallel_n64) at
    60 fps.
* **As built** (test build 20261109210946, installed by OTA over the first
  test build, 2026-11-10). The image has the ICD file, both loaders (the arm64
  one marked manual), 299 armhf packages and both libx264 without the flag.
  The update merged the package database with the 27 packages that had been
  installed by hand (`dpkg --audit` and `dpkg -V` clean, no `.ota-new` left).
  On the console the same checks pass with the image's own files: the GPU
  kernel through the loader in both arches, 300 H.264 frames by the 32-bit
  FFmpeg 4 libraries. The usual smoke set of 16 games and five ports (GTA SA,
  Postal 2, Doom 3, Mina the Hollower, PortMaster's window) started, with the
  right picture and the usual frame rates.

## PortMaster: the latest version, and ports copied by hand — in 1.9

* **What happened** (2026-11-09). The owner copied Postal 2 into /roms/ports by
  hand, and neither of its scripts started.
  - The scripts ask harbourmaster for the Westonpack 0.2 runtime with
    `--no-check`, that is, without the network.
  - PortMaster on that card had never fetched its data (it does when PortMaster
    itself runs with the network): `runtimes.json` was empty, so harbourmaster
    logged "Unknown runtime weston_pkg_0.2.squashfs" and nothing was mounted.
  - The lines about NFSU in the port's log are harbourmaster failing on NFSU's
    newer port.json (version 8), which PortMaster 2026.06.23 cannot read. They
    are in every port's log and are not the cause.
* **On such a card**, open PortMaster once with Wi-Fi (Options → Tools →
  PortMaster). harbourmaster run without `--no-check` did the same: it fetched
  the data and Westonpack 0.2 (53 MB), and the port started. PortMaster then
  offers its own update as well. Options → Tools → Install.PortMaster only
  installs the version it carries.
* **The image's installer.** `finishing_touches-rk3562.sh` puts PortMaster's
  installer from the latest release in Tools, and `runport.sh` installs from it,
  without the network, when the first port starts on a card that has no
  PortMaster. That installer was not rebuilt for its release: the one of
  2026.11.02-0433 is byte for byte the one on the card and installs
  2026.06.23-0015. The build now puts the release's PortMaster.zip (checked
  against its .md5) into it with `scripts/rk3562/pm-installer-update.py`. The
  installer's own check (`bash Install.PortMaster.sh --check`) passes, and it
  installs 2026.11.02-0433.
  **Wrong, and undone for 1.13:** the installer is the stable channel's on
  purpose, and the latest release's PortMaster.zip is a beta, so 1.9 to 1.12
  installed the beta ("PortMaster: images 1.9 to 1.12 installed the beta
  channel").
* **PortMaster 2026.11 on the console** (2026-11-09, installed with that
  installer the way `runport.sh` does it):
  - Our additions to `mod_dArkOS.txt` (E2BIG guard, gl4es fix, Vulkan driver
    through sudo) and `libgl_dArkOS.txt` went into the new files.
  - Its window fills the 16:9 screen without our `pugwash` patch: the new
    version takes the screen's size from `device_info.txt` for any device.
    That code now lives in `pylibs.zip`, so `portmaster-e2big.sh` logs "code for
    the screen size not found, left as it is"; nothing is missing.
  - `PortMaster.sh` became a stub that sources `utils/pm_launch.txt` and names
    no `control.txt`. From Options → Tools it runs as ark: the pad's mapping is
    found and A/B are right. Started from Ports, `runport.sh` took it for a
    root-only script and ran it as root: `get_controls` looked for the mapping
    in /root, and A/B and X/Y came out swapped. `runport.sh` now runs scripts
    that source `pm_launch.txt` as ark too.
  - NFSU's port.json (version 8) is newer than this PortMaster reads as well.
  - GTA San Andreas failed at once with "Argument list too long". For a pad it
    does not know, 2026.11's `get_controls` starts the controller file from all
    of gamecontrollerdb.txt (470 KB) where 2026.06 started it empty, and that
    port exports `SDL_GAMECONTROLLERCONFIG` itself without sourcing
    `mod_dArkOS.txt`, where our E2BIG guard was. `portmaster-e2big.sh` now puts
    the guard into `get_controls` in `control.txt` too: when the variable is
    over 100 KB it keeps only the lines mapper.py added for this pad (338
    characters here), and SDL still reads the whole file. Its path unit watches
    `control.txt`. With it GTA SA starts, at 1280x720 ("drawable size 1280x720"
    in its log).
* **A port's folder copied again on a dual-boot card** (2026-11-09). There the
  ports are on Android's ext4, where a file copied over USB or through Android
  has no execute bit. `runport.sh` gave the bit to a port's files only when
  the port's script lacked it, as the mark of a port that had just come in.
  The owner deleted the `gtasa` folder and copied it again, the script stayed
  executable, and the game ended with "gtasa: Permission denied". Now the
  folders the script being started names are checked at every start (about
  0.1 s for a port of 500 files). Checked by taking the bit off all 458 files
  of `gtasa` with the script left executable: the port starts and all have it.
* **Postal 2 itself** (Westonpack: box86, Weston headless, crusty GLX on gl4es)
  runs at the menu at 33–51 fps. Two things to know about it:
  - Its picture is not scaled. The game's 800x600 sat in the bottom-left
    corner of the 1280x720 screen (the script turns 800x600 into 640x480).
    Video options → 1280x720, or `[SDLDrv.SDLClient]` WindowedViewportX/Y in
    `conf/.lgp/postal2/System/Postal2.ini`.
  - The mouse cursor stays within about 730x400 until the first click, then
    reaches the whole screen. One click (R2) after the menu appears is enough.
    The cause was not looked into further (the owner, 2026-11-09).

## N64: the armN64 core (since 1.9)

armN64 (MagnominusGit/armN64, the armGBA author's low-level Nintendo 64 core)
is offered last in N64's `retroarch` list of EMULATOR SETTINGS; parallel_n64
in retroarch32 stays the default. It can start games the other cores do not.

As upstream has it the core draws on the CPU here, at two thirds of the speed
and with three threads busy: RetroArch answers GET_PREFERRED_HW_RENDER with
false when driver switching is off, as dArkOS ships it, and the core takes
that for "no GL". Two patches of ours make its GL renderer work in RetroArch's
gl driver:

- `armn64-patch-0001`: the frontend's answer is used whatever the call
  returns, and the core gets a GLES 3.1 context.
- `armn64-patch-0002`: the core and RetroArch draw in one context, and
  RetroArch's gl driver on GLES points the bound vertex array's attributes at
  its own quad and disables them on the way back, so the core drew without
  vertex attributes: a picture with only the fills. The renderer now sets its
  layout again where it already puts back what the frontend may have left.

With both, Zelda's title runs at 59.8 frames a second with 11-16% of the four
cores (42.4 and 50-75% as upstream has it). At twice the console's resolution
the GPU is the limit, so the image starts the core at `armn64_resolution =
"1"`, and the update hook `1.9-es-armn64.sh` adds the core to a kept
`es_systems.cfg` and sets that option once in a kept core options file.
RetroArch's vulkan driver and the core's standalone app were tried and left.
TODO.md, "Upstream updates for 1.9", has the table and what was tried.

1.14 keeps armN64 2c1889c. Its author renamed it arqN64 (with armGBA, which
1.14 takes as arqGBA), and arqN64 1.8.1 draws through his shared gfx library.
In RetroArch 1.22's gl driver its picture was noise around a corner: gfx leaves
the GL scissor test on with its own box, and RetroArch 1.22 draws its frame
without turning it off (its master does). A patch of ours (`arqn64-patch-0003`,
kept with the recipe in the build host's `~/rg52/sess19/oe/arqn64-parked`)
turns it off for every frame handed over, and the picture is whole; but the core
is slower: Zelda 46.5 fps against 58.3, AeroGauge 42.3 against 59.9, Air Boarder
43.5 against 50.4, with its new Edge Coverage on, as it comes; with it off 56.5,
55.9 and 45.2. The owner (2026-12-17): armN64 stays (TODO.md, "Upstream
updates for 1.14").

1.15 keeps it too. arqN64 1.9.3 (2026-12-22) with our three parked patches,
the second carried into Arqulators' `gfxGlForget`, one pair on 1.15's test
build: Zelda 47.7 fps against 58.8, AeroGauge 45.8 against 60.0, Air Boarder
49.7 against 50.3; with Edge Coverage off 57.4, 57.5 and 50.3. The picture
is whole (TODO.md, "Upstream updates for 1.15").

## Options -> Update passed over a damaged package without a word — fixed in 1.9

A user's report of 2026-11-09: a 1.7 -> 1.8 package put into `update/` was not
offered, and the menu said only "up to date" or showed a network error. The
file was 92 bytes: GitHub's 504 page for that one asset, saved under the
package's name. The client skipped anything in the folder it could not read
as a package.

Since 1.9 `darkos-ota local-problems` names what is in the update folders and
cannot be installed, and Options -> Update shows it before it asks the
network: a .tar whose manifest cannot be read (cut short, or not a package at
all), a package made for another build, a package-like file that is not a
.tar. "Up to date" names the build as well (c1e97ed; OTA.md, the commands).

## OTA rollback forgot packages installed after the update — fixed in 1.9

A rollback put the old build's package database back whole. What had been
installed, removed or upgraded with apt after the update was then wrong in
dpkg's list, while the files stayed as they were. Since 1.9 a rollback merges
the database entry by entry: what the update changed goes back to the old
build's, files included, and the rest stays as it is on the device
(`darkos-ota rollback --dry-run` prints both lists). Checked on the console
on 2026-11-09: 27 packages installed after the update stayed, the three the
update had changed came back, `dpkg --audit` found nothing (81f5fe5; OTA.md,
"The package database").

## ES idle in its menu took a fifth of a core — fixed in 1.8

ES asked for the backlight level every 40 ms while it was on the screen, and
each time through a shell, brightnessctl and awk. `es-0008-brightness-from-sysfs.patch`
reads the backlight's own files instead (bcab12f): the whole system 56% of a
core in the menu before, 36% after. PERFORMANCE.md, "ES at rest: no
brightnessctl twenty times a second", has the measurement.

## A full build stopped at GameTank and still said "completed" — fixed in 1.10

The first 1.10 build (2026-11-15) ended after 37 minutes with "RG52 Mini build
completed. Final image is ready." and status 0. The image file was there
under its final name, with an empty root. Two causes:

- `rk3562_core_builds/scripts/gametank.sh` built upstream's head, whatever it
  was that day. On 2026-11-13 upstream's b352039 ("GLIBC 2.39 backwards
  compatibility") added `-include src/compat.h` to the Makefile line that
  `gametank-patch-002-performance-tweak` edits, and the patch no longer
  applied. The recipe is pinned now at acc608a, the commit 1.6 to 1.9 were
  built from (the cache of 2026-11-03), and `build_gametank.sh` keys its cache
  by that pin instead of asking GitHub's API for the head at every build.
- `build_rg52mini.sh` runs the whole build in a subshell piped into `tee`. A
  step's `exit 1` (verify_action: "Exiting build with return code 1") ended
  the subshell only, and the pipe's status was tee's: the script went on to
  say "completed" and returned 0. It takes the subshell's status now
  (`PIPESTATUS`), says FAILED and returns it. In a log of an older build,
  search for "Exiting build with return code".

Checked: the pinned recipe builds in the test chroot (`cb.sh gametank`, both
patches apply, the source at acc608a). Upstream's two commits after the pin
only add that compatibility header, for binaries run on an older glibc than
they were built with; nothing for an emulator built in the image's own
chroot. Other recipes still build a branch's head (the "follow" rows of
`tools/upstream/components.json`) and can stop a build the same way where
they carry a patch of ours: TODO.md, "Upstream updates for 1.10".

## A prebuilt core nobody asked for: 64-bit parallel_n64 without 3D — fixed in 1.10

The RetroArch cores the image does not build itself come as zips from
christianhaitian/retroarch-cores, branch rg503, and `build_retroarch.sh`
downloaded each from the branch's head at every build. On 2026-11-14 the
branch got a new aarch64 parallel_n64 (2c6afa7, "core to commit f56f7a2"; the
one before was 51aefbd of 2026-04-23), and the 1.10 build of the next morning
(20261115031005) took it. No commit of ours had asked for it. It showed as
one line in the list of files of the update package from 1.9:
`home/ark/.config/retroarch/cores/parallel_n64_libretro.so`, 6.5 MB where
1.9 has 1.95 MB.

On the console, N64 with the `retroarch` emulator and the `parallel_n64` core
(a choice in EMULATOR SETTINGS, not the default), the owner's options
(`parallel-n64-gfxplugin = "auto"`), the screen grabbed 20, 30, 40 and 55 s
after the start, the old core bound over the new one from the update's
snapshot:

| | 1.9's core (51aefbd) | the new prebuilt (f56f7a2) |
|---|---|---|
| Zelda: Ocarina of Time, the title | the scene behind the logo, 19.9 fps | the logo and the text on black, no 3D in any of the four grabs; 59.9 fps |
| AeroGauge, the demo race | the race, 30.0 fps | black in all four; 59.9 fps |

The new core prints "glN64 config stream read error." where the old one
starts Glide64 ("plugin_start_gfx success", "Gfx RomOpen"): at "auto" it
picks another video plugin, and that one draws nothing here. Why, and whether
another plugin of the new core works, was not looked into (TODO.md). The
smoke run did not catch it: it starts N64 on the default choice (retroarch32
with the 32-bit parallel_n64, a file that did not change) and on armN64; the
run added afterwards showed 60 fps, sound and no crash, and only the picture
told.

Fix: the branch is read at a commit, `RETROARCH_CORES_COMMIT` in
`build_retroarch.sh`, for the 64-bit and the 32-bit cores alike: 996dfd5
(2026-10-31), the head 1.6 to 1.9 were built from. np2kai keeps its older
pin. The upstream checker has the branch as a pinned row and lists what it
got since. The image was built again.

Checked before that build: the zip at the pinned commit unpacks to 1.9's file
(1,954,960 bytes, md5 4d051003...), and every core the two lists ask for
is there; the branch's head differs from it by that one zip and a prebuilt
armN64 the image does not use.

For the next release: the list of files in the package from the previous
release is the whole difference between two images, and every line of it
needs a reason, which is a commit since that release, a Debian update, or a
file that carries its build date (the kernel and its initrd, gl4es, root's
crontab, plymouth's text theme). OTA.md, "Release procedure", has it as a
step. The same list of 1.10 had one more line without a commit of ours:
`zfast_crt_geo.glsl` in both RetroArch shader folders (libretro/glsl-shaders
a350698 of 2026-11-12, "match vertex uniform precision with the fragment
shader"), from a clone of that repository's head; left as it came.

## The panfrost GPU mode: what it does not do — by design, from 1.16

Options > Advanced > Switch to Panfrost GPU Driver restarts the console
with the open driver and Mesa (docs/HARDWARE.md, "The panfrost mode"). It
is there for real desktop OpenGL; it is not a faster mode, and until
switched back:

- what draws with Vulkan is slower: in 1.16 by two to three times in the
  heavier emulators (GameCube, PS2, 3DS), from 1.17 by up to a third
  (docs/HARDWARE.md, "In 1.17"). Mesa's Vulkan driver for this GPU is
  experimental. PPSSPP is set to OpenGL in the mode (in 1.16 standalone
  flycast and Dolphin too), and back to what it was in the Mali mode;
- a heavy scene of an OpenGL emulator can be slower as well: Zelda in
  mupen64plus_next holds 60 frames a second in the Mali mode and about 46
  here ("The panfrost mode: Zelda in mupen64plus_next" below);
- there is no malisx2 and no VULKAN DRIVER entry in EMULATOR SETTINGS: one
  Vulkan driver, Mesa's. The choice saved for each system is kept and
  holds again in the Mali mode;
- 32-bit programs have no Vulkan, and nothing has OpenCL;
- a gl4es port runs on gl4es's plain ES2 defaults (`LIBGL_NOTEST=1`, set by
  PortMaster's `libgl_dArkOS.txt` in the mode), so it may look plainer than
  in the Mali mode;
- an update or a roll-back does not start: Options > Update offers to
  switch to the Mali driver and restart, and has to be opened again after
  that (docs/OTA.md, "The panfrost mode").

A console whose panfrost does not come up at boot sets itself back to the
Mali mode and restarts once.

## PortMaster: libgl_dArkOS.txt without PortMaster's part (2026-12-30) — fixed in 1.16

Found on the owner's console while the panfrost mode's part of that file
was tried: `/opt/system/Tools/PortMaster/libgl_dArkOS.txt`, made on
2026-11-27 by 1.13, held our "image's gl4es" block and nothing else. A
gl4es port sources `libgl_dArkOS.txt` in place of PortMaster's
`libgl_default.txt`, so with that file it got no `LIBGL_ES`, `LIBGL_GL` or
`LIBGL_FB`, and its own `gl4es` folder was not put on the library path. A
port that brings its gl4es did not start: Chromium BSU ended at once with
"error while loading shared libraries: libGL.so.1: cannot open shared
object file", back in ES with no message. (A port without a gl4es folder
got the image's and worked.) With the file put right the same port shows
its menu.

The cause was in `portmaster-e2big.sh`. It runs when `mod_dArkOS.txt`
appears, which during PortMaster's installation can be before
`libgl_default.txt` is unpacked; finding nothing to copy, it started the
file empty and added our block, and every later run saw our mark and left
the file alone. From 1.16 it makes the file only when `libgl_default.txt`
is there, `portmaster-e2big.path` watches that file too, and a
`libgl_dArkOS.txt` that holds nothing but our blocks is started again from
`libgl_default.txt` (in place: owner, mode and ACL stay). One with a line
of the user's is left alone. Which cards have such a file is not known:
it depends on the order the installer wrote its files in. Tried on the
owner's console with the new script run by hand: the file went from 509 to
1814 bytes on the same inode, and nothing else of PortMaster's changed.

## USB Drive Mount: the stick is gone after ES restarts — not fixed

Seen by the owner, 2026-11-16: a USB stick mounted with Options -> Tools ->
USB Drive Mount (`/mnt/usbdrive`) was unmounted when EmulationStation
restarted, and ES restarts on every HDMI plug and pull (hdmi-hotplug.sh), so
plugging a cable in loses the stick. The stick was NTFS.

The likely cause, not checked on the console: the tool runs from ES, so
`mount -t ntfs-3g` starts its FUSE daemon inside emulationstation.service's
cgroup, and stopping the service ends every process in it, the daemon too.
A FAT or exFAT stick is mounted by the kernel and would not go that way. A
fix would mount through `systemd-mount` (or `systemd-run`), so that the
daemon lives in a unit of its own; until then: run USB Drive Mount again
after an HDMI plug. The tool itself is upstream's (`dArkOS_Tools/USB Drive
Mount.sh`), mounts `/dev/sda1` only, as uid 1002 (ArkOS's ark; dArkOS' is
1000; NTFS, FAT and exFAT give everybody write access anyway).

## Install OldBits Hub: "could not be reached" on a working network (2026-12-31) — in 1.15, fixed in 1.16

Found in the review before 1.16. The installer (Options > Tools > Install
OldBits Hub, `oldbits-hub-install.sh`) first asks the site for its catalog,
some 290 KB of JSON, and gave that request 30 seconds. On 2026-12-31 the
site took 23 to 78 seconds over the plain answer (three runs of ours: 38.5,
31.8, and one broken off at 77.6; four of a reviewer's eight were over 30),
and 5 to 17 seconds over the gzip one, with a transfer that stops halfway
now and then. So the installer said "oldbits.net could not be reached...
Connect to Wi-Fi" more often than not, on a console that was connected.

From 1.16 the request asks for the compressed answer (`curl --compressed`),
gives an attempt up when it stands still for 20 seconds or lasts over 60,
and is made up to three times. Tried three times from WSL with the
installer's own function: 3.7, 2.6 and 16.5 seconds, each at the first
attempt. An update brings the new installer (it is a file of the image).

## The dual-boot card: boot jobs that did not wait for /roms (2026-12-31) — fixed in 1.16

Found in the review before 1.16. On a dual-boot card (dArkOS beside GammaOS
Next) `/roms` and `/opt/system/Tools` are not in fstab: they are bound by
`darkos-androidroms.service` (docs/OTA.md, "Dual-boot card"), half a second
into the units' start. Three units that read or write files there were not
ordered after it:

- `portmaster-e2big.service` (PortMaster's `mod_dArkOS.txt` and
  `libgl_dArkOS.txt` under `/opt/system/Tools/PortMaster`);
- `portmaster-e2big.path`, whose watches then went on the empty folders
  under the binds and not on PortMaster's files;
- `darkos-gpu-mode.service`, whose `darkos-gpu-settings` switches PPSSPP's
  ini under `/roms/psp` when the GPU mode changes.

On the owner's card at one boot (journal, seconds from the start): the bind
done at 7.69; `portmaster-e2big.service` finished at 7.39, before it, having
found no PortMaster; `darkos-gpu-settings` ran at 7.95, after it, by a
quarter of a second's luck; the PortMaster job ran once more at 19.5,
which is why the card's files were right in the end.

From 1.16 the two services have `After=darkos-androidroms.service`. On any
other card that service does not start (its condition is `/boot/dualboot`),
and the line orders nothing. A card whose `/roms` is in fstab was never
affected: `local-fs.target` covered it. With it, on the owner's card: the
bind done at 7.82, the GPU mode's service started at 7.84 and the PortMaster
job at 7.85.

**The path unit is left as it was, and must be.** The first try gave it the
same line, and the console's journal had, at the next boot:

    basic.target: Found ordering cycle on paths.target/start
    basic.target: Found dependency on portmaster-e2big.path/start
    basic.target: Found dependency on darkos-androidroms.service/start
    basic.target: Found dependency on basic.target/start
    basic.target: Job paths.target/start deleted to break ordering cycle

A path unit is ordered before `paths.target`, which is before
`basic.target`; a service is ordered after `basic.target`. So a path unit
cannot wait for a plain service, on any card, dual-boot or not: systemd
drops a job to get out of the cycle, and which one is its choice. It was
caught by counting "ordering cycle" in the journal after the update's
restart, and the release image was made again without the line. The watches
still end up on the right files: systemd sets a path unit's watches anew
each time the unit it triggers has finished, and that job now runs after
the bind at every boot. Checked on the release build: with the path unit
started 0.75 s before the bind was done, a touch of PortMaster's
`mod_dArkOS.txt` under the bind started the job.

## A roll-back with the next start set to panfrost (2026-12-31) — refused from 1.16

Found in the review before 1.16; never met on a console. An update or a
roll-back is refused in the panfrost mode (docs/OTA.md, "The panfrost
mode"), but the check looked at this boot only. After `darkos-gpu-mode set
panfrost` with no restart (the menu's script restarts at once; the command
by hand does not) a roll-back to 1.15 would have gone through and left
`initcall_blacklist=kbase_driver_init` in `/boot/extlinux/extlinux.conf`,
which no package carries: 1.15 would then start with no GPU driver at all
and with nothing in it that knows the argument, and the file would have to
be put right on a PC. From 1.16 `darkos-ota` also refuses while the
argument is on an `APPEND` line of that file, and says how to set the next
start back (`darkos-gpu-mode set mali`, or the menu). Tried in WSL on eight
made-up files (stock, panfrost, CRLF line ends, tabs and no final newline,
the argument in a comment only, another blacklist, an empty file, no file).

## Found in the review before 1.16 and left as they are (2026-12-31)

The owner asked for a look at what could break in 1.16 and in the two
releases before it. What was fixed has its own sections above and below;
these were found and left, none of them new in 1.16 unless it says so.
1.16 has them all; the ones marked so are fixed in master for 1.17:

- **PPSSPP 2's settings first made in the panfrost mode stay on OpenGL**
  (fixed for 1.17). The launcher makes `ppsspp.ini.sdl2` as a copy of
  `ppsspp.ini.sdl` at the first start of standalone-2.0; in the panfrost
  mode that copy holds OpenGL, and `darkos-gpu-settings` takes a file it
  sees for the first time as a Mali-mode file, so back in the Mali mode it
  is not given Vulkan again. Only for a console whose first PPSSPP 2 start
  is in the panfrost mode; the backend can be set in PPSSPP's own menu. New
  in 1.16. From 1.17 the launcher tells the tool about the copy when it
  makes it (`darkos-gpu-settings copied <from> <to>`), and the copy takes
  what the tool holds for the file it was made from. Tried off the console,
  on made-up files: the copy made in either mode, a switch there and back;
  the same test with 1.16's tool leaves OpenGL in the Mali mode. A card
  where the copy was already made in the panfrost mode under 1.16 is not
  repaired by the update (it cannot be told from a choice of the user's):
  there the backend is set once in PPSSPP's menu.
- **The hotkey daemon ends a program with two SIGTERMs** a few milliseconds
  apart (`killer_daemon.py`: `pkill` by name and then `kill` of the same
  pids; in 1.15 and 1.16; fixed for 1.17). RetroArch needed a fix for a
  second SIGTERM (Smaller things, `retroarch-patch-0028`); DraStic, ScummVM,
  ARMSX2 and PPSSPP were looked at and take it; the other standalone
  emulators and ports were not looked at. From 1.17 it is one `kill` for
  the processes either way of looking finds (by name, by program file). On
  the console a program that counts its SIGTERMs got two, 12 ms apart, from
  1.16's line and one from the new; a program whose main thread has another
  name (flycast's case) got one from each.
- **A roll-back does not look at the battery**, as an update does, and lets
  go of the shutdown lock before it puts the Debian packages back (fixed for
  1.17: 20 % or the charger, asked before anything is touched and not for
  `--dry-run`; the lock is held until the state says `rolled-back`).
- **A hook's output goes to the screen's pipe** (fixed for 1.17). A hook is
  killed by SIGPIPE, and the update undone, when the screen's reader has
  gone away after the client's "hook ..." line and the hook then writes a
  line, to either stream. Not the narrow window this entry first called it:
  a hook's whole run counts (the test for the fix: the reader gone after the
  client's line, 1.16's hook killed at its next line). Never seen on a
  console, where the menu's box stays until the client ends. From 1.17 the
  client reads both streams of a hook and passes the lines on itself, so a
  screen that is gone costs nothing, and it waits for the hook's end, not
  the pipe's: a program a hook leaves running cannot hold the update. The
  update to 1.17 itself is still applied by the client of 1.15 or 1.16, the
  old way; the hook 1.17 adds ignores SIGPIPE for that.
- **A port that brings an old libstdc++** on its library path may not start
  in the panfrost mode: Mesa 26.3.3's `libgallium` needs `GLIBCXX_3.4.29`.
  No port on the owner's card does; PortMaster's catalog was not gone
  through.
- **Save states of PPSSPP 2.0.2 most likely do not load in 1.20.4** (the
  older standalone, still in the image); not tried.
- **Four Mega Bezel presets do not load** on Arm's Vulkan driver, with
  1.15's shader set as with 1.16's: `MBZ__1__ADV`, `MBZ__2__ADV-GLASS`,
  `MBZ__2__ADV-NO-REFLECT` and `MBZ__4__STD-NO-REFLECT` ("Failed to create
  swapchain", GPU fault lines in the kernel log; RetroArch goes on without
  a shader).
- **The sleep hook starts ES after a wake when ES's unit is not active**
  (upstream's line, for an ES it stopped itself as stuck before the sleep).
  A program that stops `emulationstation.service` to run by itself gets ES
  drawing over it after a sleep. Nothing in the image runs that way; our
  test stand did, and the owner saw ES flash over a game during a test.
- **Build leftovers in the image** (gone from 1.17's): SDL3's source tree
  in `/home/ark/sdl3` (196 MB on the owner's card), a `.git` folder in
  `/opt/ppsspp2/assets/debugger` and, from the first images on,
  `patch_351files_rg52mini.py` in `/home/ark` (space only). No package
  carries or deletes the first two (`make-ota.py` leaves such paths out),
  so an updated card kept the SDL3 tree and a card written from the 1.15 or
  1.16 image the `.git` folder: the hook `1.17-drop-build-leftovers.sh`
  removes them, the tree only when it is SDL's. The script goes with the
  update as any file the new build does not have.
- **`roms.tar` is in no package**: an update never changes what the image
  puts on the games partition at first boot. 1.16's is 1.15's (666 members
  compared), so nothing was missed this time.
- **Build inputs that still follow a branch's head** and so can change
  between a test build and the release build with no commit of ours: the
  slang shaders (checked before each release), Sharp-Shimmerless,
  retroarch-assets, libretro-core-info, freej2me, the nes-box theme, the
  PICO-8 carts in `roms.tar`, plutovg and plutosvg for ARMSX2, the image
  viewer, meson, and Debian's security updates (75 to 81 packages a build).
  PortMaster is the stable channel's version of the build's day. The GLSL
  shaders were one of these until 1.16 (next section).

## HDMI: a pulled cable left the panel dark, and no TV after a sleep (2026-12-30) — the RK628 bridge, fixed in the kernel for 1.17

Two faults of the kernel's driver for the RK628 RGB-to-HDMI bridge
(`drivers/misc/rk628`), in every release up to 1.16.

* **Seen, the first.** 2026-12-30, the owner pulled the HDMI cable from a
  console that had booted with it: the panel stayed dark. The console was
  alive (ssh), the kernel still said `card0-HDMI-A-1: connected`, and the
  bridge's interrupt count (`grep 4-0050 /proc/interrupts`) had not moved
  at the pull. Without ssh it looks like a hang; the "console hang after
  HDMI unplug" of 2026-11-25 was most likely this.
* **Why.** The HDMITX block of the chip does not always answer on i2c:
  around a hot-plug a read ends in -ENXIO or a timeout (`rk628_i2c_read:
  i2c err reg=0x70320`), and at rest, read five times a second for sixteen
  minutes, the status register gave -ENXIO three times and a wrong value
  three times. `hdmi_readb()` returned whatever its stack held when the
  read failed, and the interrupt handler wrote that back into `HDMI_STATUS`
  with the hot-plug interrupt masked: from then on no cable change reached
  the kernel until a reboot. The same garbage read as "connected" with no
  cable in.
* **Seen, the second.** After any deep sleep HDMI was gone until a reboot:
  a cable plugged during the sleep or after it gave no picture on the TV
  (the owner, 2026-12-30; first met on 2026-11-26, TODO.md).
* **Why.** The chip does not keep its registers over a deep sleep (they
  read as after a reset, the HDMITX block held in reset), and `rk628.c`
  left its suspend and resume callbacks out under `CONFIG_FB`, expecting
  the framebuffer's blank events, which nothing sends on this system.
* **Fix** (kernel_rk3562 3a96932). Reads are tried again and a failed one
  is never used or written back; the cable's state and a register written
  back take a value only when two reads in a row gave it; detect and the
  interrupt handler unmask the interrupt again; the connector is polled
  every ten seconds as a net. The chip is put down and brought up with the
  system: in the resume path when a cable is known to be in (the display,
  ordered after the chip by a device link, sets its picture on it), and on
  a workqueue when none is, with every register access waiting for that
  work, so that the chip's 140 ms are not put on every wake.
* **Tried** on the owner's console on 2026-12-31, 1.16 with a test kernel
  of the same source: three sleeps with HDMI active, the picture back on
  the TV after each; the owner at the cable - pulled and plugged awake
  (the panel lit 4 s after the pull, the TV 5 s after the plug), pulled
  during a sleep (the panel after the wake), plugged during a sleep (the
  TV 6 s after the wake); the seconds are the user space's own switch
  (`hdmi-hotplug.sh` waits for the state to hold and restarts ES). No i2c
  error lines. The wake with the panel active, to the end of the devices'
  resume: 0.71 s, 0.71, 0.71, against 0.70 with the image's kernel; a
  version with the chip always brought up in the resume path took 0.84.
* **By hand on a kernel without the fix**, over ssh: `echo detect | sudo
  tee /sys/class/drm/card0-HDMI-A-1/status` has the driver read the cable
  again, and the picture comes back on the panel. After a sleep, `echo 4`
  and then `echo 0` to `/sys/class/graphics/fb0/blank` (the driver's own
  power-off and power-on of the chip) brought it back once, the cable seen
  3 s later; otherwise a reboot.

## Dolphin's save states of 1.15 and 1.16 do not load in 1.17 (2026-12-31) — by design, to be said in the release

* **What.** 1.17 builds Dolphin at eb28281 (master of 2026-12-29), whose
  save-state version is 195; 1.15 and 1.16 build 53f2f92, version 194.
  Dolphin loads only states of its own version, so a state made under 1.15
  or 1.16 is refused after the update. The same happened between 1.14 and
  1.15 (192 to 194). Not tried on the console: the version numbers are
  read from the source (`STATE_VERSION` in `Source/Core/Core/State.cpp`).
* **Not touched:** the games' own saves (GameCube memory cards, the Wii's
  NAND) and the settings.
* **What a player can do:** before the update, save inside the game, at a
  save point, and go on from that save afterwards. A roll-back to 1.16
  brings the old Dolphin back, and with it the old states.
* **Why taken anyway.** The owner's word of 2026-12-31: take it, and say
  in the README that the saves do not fit. Staying on 53f2f92 would only
  put the same break off to the next Dolphin worth taking. So the README's
  row for 1.17 and the release's description carry the warning.

## retrorun on a TV: the picture was turned by a quarter (2026-12-31) — fixed for 1.17

* **Seen** on the owner's console with the HDMI cable in, with the build of
  1.16 (4eeeedd) and with 9d9c220 alike: a game started with retrorun (Dead
  or Alive 2 in its flycast core was the one looked at) is drawn turned by
  90 degrees on the TV. On the panel it is the right way up.
* **Why.** `retrorun-patch-0002` gives the RG52 Mini the RG351P's choices
  turned by half a turn, which is right for its portrait panel. On a TV the
  scanout is landscape (the kernel turns the panel off), and nothing of the
  panel's quarter turn applies.
* **Fix**, `retrorun-patch-0003-rg52mini-hdmi.patch` in rk3562_core_builds:
  with a connected HDMI connector in `/sys/class/drm` the RG52 Mini counts
  as a device with a landscape scanout (`hasDeviceRotatedScreen`), and the
  half turn is left out. The connector is read once, when retrorun starts.
  Built on 9d9c220 and tried against the image's build, one pair each as ES
  starts the game. On the panel: Dead or Alive 2 at 58.6 fps against 58.7,
  the same picture. On a TV (2026-12-31, the Mali mode, the cable in a
  capture card): turned with the image's build, upright with the patch,
  58.8 fps against 58.5, sound running, no crash. Only the flycast core was
  looked at, and only the 64-bit build was run; the 32-bit one is the same
  source and is only known to build.

## Pixel Transparency 3.1 on the gl driver: a blue haze, and slower (2026-12-31) — never released; the GLSL shaders are pinned from 1.16

Found in the review before 1.16, on the test build 1.16-20261230203234.

* **What.** The build took libretro's GLSL shaders from upstream's head, as
  it took the slang ones. Between 1.15's build (upstream 4e970d4c,
  2026-12-26) and the test build (5d06afcc, 2026-12-30) upstream took
  "Update Pixel Transparency to 3.1 (#588)". On RetroArch's `gl` driver,
  which is the image's default and the one GLSL presets are for:
  - `handheld/pixel_transparency.glslp`,
    `presets/pixel_transparency/pixel_transparency-authentic_gbc_fast.glslp`
    and `...-lcd-grid-v2.glslp`, which drew a normal picture in 1.15, drew
    a blue haze with the game barely visible;
  - of the new presets `handheld/sunlight_shimmer.glslp` and its
    `-accurate`, `-authentic_gbc_fast` and `-lcd-grid-v2` twins were washed
    out, and `pixel_transparency-accurate.glslp` was a black screen;
  - the `-ags001`, `-dot`, `-lcd1x`, `-lcd3x`, `-simpletex_lcd` and
    `-zfast_lcd` presets were fine with both sets.

  RetroArch's log has "[GL] Floating-point FBO was requested, but is not
  supported. Falling back to UNORM." for each such pass (56 lines over the
  20 presets with the new set, none with the old): 3.1 keeps its
  intermediate pictures in float framebuffers, which RetroArch's gl driver
  does not make on this GLES driver.
* **And slower.** Frames a second in a GBA game (mGBA, the panel's 60 Hz,
  the GPU at its top frequency), 1.15's set / the test build's:
  `handheld/pixel_transparency` 60 / 36, `-authentic_gbc_fast` 43 / 36,
  `-lcd-grid-v2` 25 / 33, `-lcd3x` 49 / 42; the new `-accurate` 31 and
  `handheld/sunlight_shimmer` 26; no shader 60. So the main preset was a
  full-speed one in 1.15, and somebody uses it.
* **Why nothing caught it.** Every one of the 20 presets loads without an
  error, in the 64-bit and in the 32-bit RetroArch; only the picture shows
  it. And the release procedure checked the slang set alone (on Vulkan,
  where the same update draws as before: 20 presets compared picture by
  picture with 1.15's set, 4 new ones looked at).
* **Now.** `GLSL_COMMIT` in `build_retroarch.sh` pins the set at 4e970d4c,
  for both RetroArch trees, and the build stops when the set is not
  fetched. 1.15's image holds exactly that commit (1497 files compared).
  The 1.16 release image has 1.15's two `shaders_glsl` folders. Nothing was
  released with 3.1, so no card and no update needs a repair.
* **To move the pin** (or to take it off): both sets on the console,
  `tools/slangcheck/slangcheck.py --driver gl --shots DIR` over the presets
  that changed, in the 64-bit RetroArch and, with `--ra` and `--cfg`, in the
  32-bit one, and the pictures side by side (docs/OTA.md, "Release
  procedure"). Upstream has not been told: the fault is as much RetroArch's
  gl driver on GLES as the shader's.

## The panfrost mode: the console did not go to sleep, one time in two from ES's menu (2026-12-31) — never released, fixed in 1.16

Found in the review before 1.16, on the test build 1.16-20261230203234; the
Mali mode is not concerned.

* **What.** In the panfrost mode a press of the power key darkened the
  screen and lit it again two seconds on, the console still awake:

      PM: dpm_run_callback(): pm_runtime_force_suspend+0x0/0xf8 returns -16
      panfrost ff320000.gpu: PM: failed to suspend: error -16
      PM: Some devices failed to suspend, or early wake event detected

  and `systemd-suspend.service` failed. With ES's menu in front: 3 of 6
  sleeps in one series, 1 of 2 in another. In a GBA and an N64 game, 8 of
  8 slept.
* **Why.** 5.10's panfrost suspends through `pm_runtime_force_suspend()`,
  and its runtime-suspend callback answers `-EBUSY` while a job is on the
  hardware. The module is loaded last of all drivers, so it is the first
  to be suspended, 5 ms after user space is frozen: a frame of ES's menu
  that was handed to the GPU just before is still being drawn then. (A
  game's frame is done sooner.) The trial of 2026-12-29/30 slept a few
  times and met none ("Sleep and wake work" in docs/HARDWARE.md).
* **Now.** `panfrost/prep.py`, edit 6: the module's system-sleep callback
  first waits until the GPU is seen idle three times in a row, 2 ms apart
  (user space is frozen, so nothing new is queued; half a second at most),
  then suspends, and tries again if a job slipped in between. It logs a
  line when it had to wait.
* **Tried** on the owner's console with the module built from that file
  (the kernel tree and compiler of the image's build; `gpu-sched.ko` came
  out byte for byte the image's): 16 sleeps from ES's menu, 4 in a GBA
  game and 4 in an N64 game, 24 of 24 slept; in 4 of them a job was still
  on the hardware, each gone after one wait of 2 ms. No failed unit, no
  panfrost error in the kernel log, the game going on after each wake.

## The panfrost mode: the picture came in tiles (2026-12-31) — in 1.16, fixed in 1.17

* **What.** In the panfrost mode a moving picture came to the screen in
  pieces: some tiles of the new frame, some of an older one, some black.
  EmulationStation's carousel while it turns, black squares in Crazy Taxi
  in flycast. A still picture was whole. The Mali mode is not concerned.
* **Why.** The panel is portrait, and every frame is turned by the RGA from
  the buffer the GPU draws into to the one the display shows. The copy is
  made right after `eglSwapBuffers`. ARM's driver has drawn the frame by
  then; Mesa has only queued it, and the GPU, which draws tile by tile, was
  caught in the middle.
* **Now.** The kernel (kernel_rk3562 d139b7cfd): panfrost leaves its job's
  fence on every buffer the job writes, the RGA driver waits for it before
  it reads a buffer and the display driver before it shows one. SDL2
  (`sdl2-patch-0009`): with Mesa a thread waits for the GPU, copies and
  flips, so the program is not held while the GPU draws. docs/HARDWARE.md,
  "A frame's way to the screen".
* **Tried** on the owner's console with a preloaded library that makes each
  copy a second time after the GPU is done and compares. 1.16: a torn copy
  for nearly every moving frame of the carousel and for 116-120 of 120 in
  Crazy Taxi. SDL2's thread on 1.16's kernel: none of about 700. 1.17's
  kernel without the thread (RetroArch, PPSSPP 2): none of 120 in each run,
  though 40 and 120 of them were asked for while the GPU still drew. Not
  tried: a TV on HDMI (nothing is turned there, and the display driver's
  wait is what would hold), the 32-bit SDL2.

## The panfrost mode: Zelda in mupen64plus_next at 46 to 48 frames a second, 55 to 60 in the Mali mode (2027-01-01) — 57 with three changes, taken for 1.17's fourth build

* **What.** Zelda: Ocarina of Time in mupen64plus_next, the title's field:
  55.4 to 59.7 frames a second on ARM's driver, 45.9 to 48.0 in the panfrost
  mode, with 1.16's Mesa and with 1.17's. The game runs at three quarters of
  its speed.
* **Why.** The game has a new picture every third frame, and that picture is
  one fragment job of 42.5 ms (960x720). The program waits for it, and the
  frame that brings it takes two refreshes: three frames in four refreshes,
  45 a second. The time is in GLideN64's shader. For every pixel, for both textures and for both corners
  of the filter it worked out clamp, mirror and repeat, with three `mod()`
  each, and multiplied by zero what the tile does not use. Where the shader
  does branch on a uniform, Mesa's GLSL linker made selects of the branches,
  so both sides ran. How long ARM's driver takes for the same job was not
  measured.
* **The changes**, each on its own, all three taken for 1.17's fourth build
  (2027-01-02; the builds up to 1.17-20270101193910 are without them):
  1. `mupen64plus-nx-patch-texture-engine.patch` in rk3562_core_builds: both
     corners at once, and a mode that is not in use is jumped over. Both GPU
     modes get it.
  2. `panfrost/mesa-patches/0013`: an `if` on uniforms stays a branch in a
     fragment shader. OpenGL in the panfrost mode only. PPSSPP's shaders and
     those of the flycast core come out the same as before.
  3. RetroArch's copy thread, one frame ahead, and the fill only when the
     frame moves (`retroarch-patch-0017` and `0018` in rk3562_core_builds).
     The thread is for Mesa only; `GO2_PRESENT_ASYNC=0` in a program's
     environment switches it off. The fill is for both GPU modes.
* **The runs** (1.17-20270101082521, the governors on performance: CPU 2016,
  GPU 900 and memory 928 MHz for the whole window; frames a second over 12 s
  from the 45th second on, one run in each cell; no line from the GPU driver
  in any):

  | | Zelda, panfrost | Zelda, Mali | AeroGauge's demo, panfrost | AeroGauge, Mali |
  |---|---|---|---|---|
  | as the image has it | 48.0 | 55.4 | 56.8 | 60.0 |
  | 1 | 46.2 | 58.0 | 58.9 | 60.0 |
  | 1 and 2 | 53.4 | | 60.0 | |
  | 1, 2 and 3 | 57.6 | 58.2 (1 and 3, the thread off) | | |

  Earlier the same day with ondemand, which the console was set to (the image
  starts games with performance): 45.9 to 46.8, 45.9, 51.4 and 51.8, 57.9.
  With the thread two frames ahead 56.6, 58.3 and 58.4, and with Mesa's queue
  a frame longer besides 58.8 to 59.7. Air Boarder 64 keeps its 50 in each.

  The table's runs had the image's core with the shader's text changed in
  place. The core built whole by the recipe, on 1.17-20270101193910
  (2027-01-02, performance): panfrost 45.8 as the image has it, 51.6 with 1
  and 2, 57.0 with 3 as well; Mali 55.2 and 57.9 with 1.
* **Change 3 elsewhere.** Crazy Taxi in the flycast core, panfrost, old and
  new in turn: 59.1, 58.5, 59.4, 58.9, so it costs about half a frame a
  second there. In the Mali mode RetroArch says `go2: deferred copies off`;
  SNES 60.1 and 60.0, Crazy Taxi 43.1 and 43.4, the menu and the pause as
  before. A game went on at 60 after a deep sleep in the panfrost mode, with
  the right picture. ES's menu with 2: 60 standing and while the
  carousel turns; 36 whole frames taken from the scanout buffers during the
  turning with each Mesa, 20 of them from all three buffers, show no stripe
  and no torn picture. The 32-bit RetroArch with 3 and the 32-bit Mesa with
  2, Zelda in parallel_n64: 60, as before, with the right picture.
* **From a button to the picture** on the panel (snes9x, the 240p Test
  Suite's menu, always the same step of the cursor, 24 presses a run, the
  press written to the pad's event node again every 2 ms, since the driver
  lets it go within 20; TODO.md, "Presses from a script have to be written
  again while held"). Means in ms, before a deep sleep and after it: the
  image 90 and 85, 81 and 97; change 3, one frame ahead, 70 and 70, 66 and
  70. So the thread does not cost time here, and a sleep changes nothing.
  Earlier numbers of that day (112 to 170 ms) came from a meter that lost
  half of the presses and depended on where the cursor stood.
* **What it is not** (frames a second in the same place): `glReadPixels`
  into a buffer done by the GPU, 46.4 (the scene reads nothing back); change
  3 alone, 44.8; a longer queue in Mesa alone, 46.0; no depth written by the
  shader, 46.1. The N64's own resolution gives 60.0 and a coarse picture
  (the job takes 10.9 ms), and the core option "inaccurate texture
  coordinates" 57.2 with texture coordinates less exact than the N64's.
* **Not done.** HDMI in the mode with these changes, and with 3 a core that
  changes its picture's size in a game. The standalone mupen64plus has the
  same shader and is left as it is: `n64.sh` has it draw at the N64's own
  resolution.

## The panfrost mode: Dolphin on Vulkan leaves GPU page faults and a job timeout in every run (2026-12-30) — fixed in 1.17 by Mesa patch 0012 (2027-01-01), and Vulkan is Dolphin's preset in the mode

* **What.** The ND Demo on PanVK: once in a run, some 35 seconds after the
  start, three to six lines `Unhandled Page fault in AS0 at VA 0x...1FFFF0`
  and half a second later `gpu sched timeout, js=1`. The demo goes on. In
  1.16 a hundred and more faults at other addresses came with them in some
  runs; 1.17's patches `0004` to `0011` left only this burst, and `0012`
  takes it away. Dolphin's OpenGL backend leaves none, and it is what 1.16
  sets in the mode; there the fault was met only by choosing Vulkan in
  Dolphin's settings.
* **Why.** It is the fault malisx2 had with the same demo on 2026-10-26
  (TODO.md, "Dolphin on malisx2: why it did not start"), in another driver.
  PanVK has no geometry shaders on this GPU, so Dolphin widens lines and
  points in the vertex shader (`UseVSForLinePointExpand`), with its vertex
  stream buffer bound as a storage buffer. For a line the shader also reads
  the line's other end, `input_buffer[vertex_id - 1]` for the two corners
  numbered 2 and 3 of a vertex. Only corners 0 and 1 of a line's first
  vertex are in the index list, but a Mali's vertex job shades every vertex
  number between the lowest and the highest index. When a line's first
  vertex is the first one of the stream buffer, as it is in the demo's first
  draw (so the malisx2 session found then), that read is one vertex (16
  bytes, a position and a colour) before the buffer's start. PanVK addresses
  a storage buffer as its 64-bit address plus a 32-bit offset with no check
  (`nir_address_format_64bit_global_32bit_offset`) unless the program asked
  for robust buffer access, so the read lands 4 GiB less 16 bytes above the
  buffer: the address in the log. ARM's driver does not get this path from
  Dolphin. Read in Dolphin's and Mesa's sources; the address and the demo
  are the evidence.
* **The fix** (`panfrost/mesa-patches/0012`, in 1.17): on the job manager
  GPUs PanVK compiles a vertex shader as if robust storage buffer access had
  been asked for, so such a read gives zero. It is what malisx2 80994d9
  does. `pan_jm_vs_checked_ssbo=false` (drirc or the environment) switches
  it off. ARMSX2 is open to the same thing: its line expansion reads the
  vertex before too, and with malisx2 Persona 4 lost the device that way
  once ARMSX2's vertex buffer had started from its beginning again (the
  malisx2 session, 2027-01-01; no such fault was seen on PanVK in the runs
  of Jak). Not covered, there or here: a store by a vertex no index names.
* **The run** (2027-01-01; the test build 1.17-20270101082521, kernel #96;
  the build's library with this patch added, bound over the build's own for
  each start; frames a second over 15 s). The ND Demo on Vulkan with the
  check, two runs: no panfrost line in the kernel log, 35.4 and 36.7. The
  same library with the check switched off, two runs: four page faults at
  0x11C1FFFF0 and the timeout in each, 41.7 and 28.7. The runs differ among
  themselves by more than the two settings do, so the check's cost is not
  seen; the picture is the same with and without it. With Dolphin's
  ubershaders (`ShaderCompilationMode = 1`) and the check: no line either,
  at 11.7 frames a second, which is what ubershaders cost on this GPU (the
  fragment slot 79 % busy). Jak's title screen in ARMSX2, 100 s after the
  start: 13.1 and 14.0 with the check, 13.1 and 12.5 without, no kernel line
  in any of the four. A checked load is behind a branch (with its own check
  malisx2 saw ARMSX2's sprite vertex shader grow from 1488 to 2752 bytes,
  and later clamped the offset instead, its f710e7d); Jak does not show it,
  so the clamp was not written here.
* **The games** (the same day, the same build with `0012`): Soulcalibur II's
  demo, Metroid Prime and the ND Demo again, nine runs on Vulkan, one of
  them only to find the place: no panfrost line in the kernel log, the
  picture as on OpenGL, and faster than OpenGL (HARDWARE.md, "In 1.17"). So
  the mode's preset is Vulkan from 1.17 on.
