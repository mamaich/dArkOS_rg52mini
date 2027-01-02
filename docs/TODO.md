# What is next

A working list, not a roadmap. Ordered by what a build would answer soonest.

## For 1.17

**Where 1.17 stands** (2027-01-02; VERSION says 1.17). The third test build,
1.17-20270101193910 (master 9b2cdd5), is on the owner's console: a roll-back
to 1.16, then the update from 1.16 in the Mali mode (the files' sums, the
hooks, no ordering cycle, no failed unit). Then one short run of each of 18
programs in the Mali mode and 17 in the panfrost mode, as ES starts them, the
governors on performance: no crash, no kernel error, the picture right.
Frames a second, Mali and panfrost: Crazy Taxi 56.3 and 51.9, Dolphin's ND
Demo 46.3 and 40.3 (Vulkan in both now; 27.0 on OpenGL in the second build),
Jak's title demo 13.5 and 9.5, Zelda in mupen64plus_next 56.5 and 45.5,
Crazy Taxi in retrorun 45.5 and 45.3, in the 32-bit one 45.1 and 40.3, and
the same in both for DraStic, Azahar (Super Mario 3D Land), PPSSPP, the
32-bit N64 and PS1 cores, Saturn, Mega Drive, AppleWin, arqGBA and Mina. The
second build (1.17-20270101082521) was checked the same way the day before;
there ES's carousel showed no tiles to a webcam in the panfrost mode, and a
game went on at 60 after a deep sleep. A screen grab by kmsgrab can show a
black wedge or a seam in either mode, in 1.15 too: it reads a buffer the game
already draws into; the panel showed none of it. Also right on the third
build: retroarch-next's menus (Ozone, Material UI and RGUI, patch 09's sizes)
and Super Mario 3D Land with VULKAN DRIVER = MALI, 60 fps with
`libmali_gpl.so` loaded. Not checked: HDMI in the panfrost mode with the new
kernel and SDL2, the update from 1.15, a card written from the image.

Measuring on the owner's console: since 2026-12-30 ES's "Default Emulator
Governor" there is ondemand (the image's default is performance; who chose it
is not known). The GPU then stays at 300-400 MHz in many games, and runs made
"as ES starts them" from that day until 2027-01-01 are low by up to 9 frames
a second. Back on performance since 2027-01-02, the owner's word. Set the
governor in the test all the same.

For the fourth test build, in master after the third:

- Three changes for Zelda in the panfrost mode, 45.8 -> 57.0 frames a second,
  and 55.2 -> 57.9 in the Mali mode (the panfrost session; KNOWN-ISSUES.md,
  "The panfrost mode: Zelda in mupen64plus_next"): GLideN64's texture shader,
  Mesa's patch `0013`, RetroArch's `0017` and `0018`. The Mesa patch makes the
  next build compile Mesa again, both architectures.
- Azahar's `080`: a save state no longer leaks the surface cache.
  `RasterizerCache::ClearAll`, which every save and load calls, dropped the
  page table and left its surfaces registered, with their images and memory.
  Found and measured by the libmali session, Arm's driver, Super Mario 3D
  Land: twelve loads took the driver's memory from 193 to 248 MB and the
  images from 126 to 1227, now about 194 MB and 127-141; three saves 126 to
  390 images, now 125. The pause of a save is the same 1.6 s. On
  the third build (2027-01-02, one run each, a load every 18 s), 24 loads on
  Arm's driver with the wrapper: 193.5 MB and 127 images at the third and at
  the last, what malloc has in use 356 -> 360 MB; RSS after `malloc_trim`
  grew by 21 MB, which looks like the heap's fragmentation. Nine loads on
  malisx2, which leaked the same way with the old core: 127 images, the
  driver's pages the same from the second load to the last.
- Azahar's `081`: Luigi's Mansion 2's title screen at 19.4 frames a second
  on Arm's driver (9.8 before) and 19.6 on malisx2 (11.5). The game draws its
  scene twice, half a pixel apart, and blends the two, an antialiasing of its
  own; the title gets the 3D slider at 10%, which makes them two eyes, and
  the right one is left out. Found by the libmali session, the console on
  performance, one run each: no flash in 770 pictures from the first minutes
  of the game; 15 times in 5 minutes a changing scene broke the skip, which
  costs one frame and is learned again within two seconds. Super Mario 3D
  Land and Castlevania as before. A state saved without the
  patch loads with it and goes over to the single scene in two seconds, and
  one saved with it loads without (malisx2). The game loses its
  antialiasing. Not checked: playing in the mansion, the other regions' versions.
- malisx2 33cf4af: a fragment shader's cache key without the whole vertex
  shader's hash, so fewer compilations at a first start: Castlevania 11.0 ->
  9.1 s, Super Mario 3D Land 12.3 -> 10.1 (the malisx2 session, two rounds on
  the third build; God of War and Jak and Daxter within the spread, its
  driver tests pass, no GPU fault). The games compile their shaders once more
  after the update, which c787867 asked for already.
- The upstream check of 2027-01-02 (the owner: take these three in 1.17),
  built by the recipes in the test chroot and run on the third build in the
  Mali mode, old against new, one run each, performance:
  - freej2me-plus 88ddf43 (1.54 and two fixes), the core and its jar from one
    recipe (KNOWN-ISSUES.md, "J2ME: freej2me-plus 1.54"): MobileGame.jar at
    60 fps with both, the same menu, the game's settings moved by the new
    version to its new folder.
  - Opera 1cff154 (the rasterizer of freely placed cels rewritten against a
    real MADAM): two homebrew discs of gameblabla/exp3DOsdk, 60 fps with
    both; on the new core a rotating picture, rotating solids with their
    hidden faces and the bouncing balls are drawn right; upstream's own
    tests of the cel engine pass (x86). No commercial 3DO game was tried:
    there is none here.
  - AppleWin 0e2da97 (vsync set through the renderer in use): the DOS 3.3
    master disk to its prompt, 60 fps, sa2 at 33 % of a core against 32, the
    log says "VSync interval: 1".
- mupen64plus-nx and parallel-n64 compile on all the cores: the recipes gave
  make `-lto`, which it reads as `-l 0`, a load limit that leaves one job at
  a time.
- The build's copy of meson is out of the image, and the hook
  `1.17-drop-build-leftovers.sh` takes it off an updated card.

Since v1.16:

- The panfrost mode's fixes (the panfrost session, 2027-01-01; HARDWARE.md
  has the numbers): the kernel's RGA and display drivers wait for the GPU
  (d139b7c), SDL2 shows Mesa's frames from a thread (`sdl2-patch-0009`),
  eight more patches of Mesa (`panfrost/mesa-patches/0004` to `0011`), the
  standalone flycast on Vulkan in the mode. A card that has been in the mode
  has 1.16's preset for flycast, OpenGL, saved as its own: the hook
  `1.17-flycast-panfrost-vulkan.sh` drops that one value and the next switch
  takes the new preset (seen on the owner's card). After that build: a ninth
  patch of Mesa, `0012`, which ends the GPU page faults Dolphin left on
  PanVK (run on the console on the build's library with it added;
  KNOWN-ISSUES.md). With it Vulkan is Dolphin's preset in the mode too, and
  `1.17-dolphin-panfrost-vulkan.sh` drops a saved 1.16 preset as flycast's
  hook does (tried on made-up states, not in an update yet).

- Azahar compiles on every core while the disk shader cache loads
  (`azahar-patch-078`): the pipeline and shader workers have spare threads
  that take work only until the game starts, then two compile, as before.
  Measured by the libmali session on the console, Arm's driver. Castlevania,
  612 pipelines: with the driver's cache empty the preload takes 45.6 and
  46.7 s against 57.7 and 59.3; with it full 0.12 s against 0.16, and the
  same frame rate in the game (59.4 and 59.0 fps against 59.4 and 59.1).
  Super Mario 3D Land with the cache empty: 2689 pipelines in 44.3 s, then
  59.9 fps, the picture right (the old core was not timed on it).
- Azahar compiles a shader once while that cache loads (`azahar-patch-079`)
  where the driver has pipeline libraries, and the 3DS core gets Arm's driver
  through `libmali_gpl.so`, which shows them (KNOWN-ISSUES.md; the libmali
  session's wrapper and find; the owner's word of 2027-01-01). After the
  second test build. Castlevania with the driver's cache empty: 41.4 s on
  plain libmali, 26.4 with the wrapper, 13.6 with both; on PanVK 8.9 -> 5.3.
  On malisx2, the default, nothing changes (8.5 and 8.9 s, one run each).
  Sonic Lost World ran 6.5 minutes at 60 with both. Luigi's
  Mansion 2 on the third build (2027-01-02, one run each, 117 pipelines, the
  driver's cache empty): 42.0 s on plain libmali, 25.3 with the wrapper, 0.08
  the second time. Its title screen runs at a third of its speed on either
  driver (9.9 frames a second, 11.6 on malisx2), the GPU busy at 900 MHz:
  `081` above. RetroArch
  grew by 24-27 MB a minute when a state was loaded every minute, with or
  without the wrapper: the surface cache's leak, `080` above.
- arqGBA 2.8.1, AppleWin 2f7570f, Dolphin c0e9ed3, retrorun 2e2ca9f and
  retroarch-next 4ae7354 (the upstream check of 2027-01-01, the owner: in
  1.17). In the third test build, each run there in both modes but for
  retroarch-next, which ran in the Mali mode. retroarch-next's 301 commits are mostly menus:
  look at its menu's sizes (patch 09) there.
- Dolphin keeps its shader cache (`dolphin/scripts/dolphin.sh`). The build
  without a GUI never calls `UICommon::CreateDirectories`, and the folder
  for the shaders is made by a `CreateDir` that does not make its parent:
  without `~/.local/share/dolphin-emu/Cache` nothing was written, in either
  mode, and a game's list of pipelines was lost at every exit. The launcher
  makes the folder now. Soulcalibur II's demo (the panfrost session,
  2027-01-01), stops over 250 ms in the first 1300 frames without the folder
  and at the second start with it: 3 and 2 on Arm's driver in two runs each
  (the two longest, at the start of the fight, 1183 + 967 and 1217 + 950 ms
  against 1000 + 783 and 983 + 800), 5 and 2 on PanVK in one. The start that
  fills the folder is like one without it; the frame rate in the fight (36.2
  on Arm's driver) and the time to the first frame are the same, no GPU line
  in the kernel log, 528 KB on the card. After the second test build.
- malisx2 c787867 (6a31787 before): a draw whose viewport and scissor have
  no overlap draws nothing; it left a line of pixels. The malisx2 session's
  LTO build with the image's profile on the console, one run each: its
  tests pass, no GPU fault, Castlevania 58.0 fps, God of War 24.7.

- What the review before 1.16 left (KNOWN-ISSUES.md, "Found in the review
  before 1.16 and left as they are"), fixed: PPSSPP 2.0.2's backend when its
  ini was first written in the panfrost mode (`darkos-gpu-settings copied`),
  `killer_daemon`'s two SIGTERMs (one now, counted on the console), a
  roll-back without a battery check and with the shutdown lock let go early,
  a hook killed by SIGPIPE when the screen is gone (the client passes a
  hook's lines on itself), and the build's leftovers in the image (the hook
  `1.17-drop-build-leftovers.sh` takes the SDL3 source tree, 196 MB, off an
  updated card). The update client's and the settings tool's changes were
  tried off the console only, on made-up hooks, states and files: the first
  update or roll-back with 1.17's client is their first real run.
- The upstream round of 2026-12-30 (the owner: by the usual rule), each
  tried on the console on 2026-12-30/31, one pair old against new as ES
  starts the game, the same frame rate and picture, no crash, and pinned in
  rk3562_core_builds (6e5af6d): arqGBA bc4a0da (v2.7 and four after;
  "598a908", written here before, was a slip), SwanStation b3ba834,
  retroarch-next bb2f258, retrorun 9d9c220 (built 32-bit too) and AppleWin
  4271373 (its DOS 3.3 master disk boots to the prompt with the old build
  and the new, 60 fps, `sa2` at 33 % of a core against 48 %).
- The standalone flycast: v2.7 with christianhaitian's patch set of
  2026-12-27 (`flycastsa-patch-001` to `010`: an ALSA writer thread with a
  time stretch, AICA on a thread of its own, guest memory read and written
  directly, SH4 registers in fixed host registers, the wait loops of Windows
  CE games, Vulkan's depth and sorting) and ours renumbered 020 to 027;
  EasyCast's idle skip and recompiler side (1.14) and our address table
  flush (1.15) went, being in that set in a newer form. Built with clang,
  ThinLTO and their profile (`build_flycastsa.sh` takes the xtool's clang,
  as Dolphin's stage does). Against 1.16's build on the console: Crazy Taxi
  and Dead or Alive 2 the same; Resident Evil 2 (Windows CE) 59.9 fps
  against 60.0 with the emulation thread at 28 % of a core against 87 %;
  Knights of Valour (Atomiswave) 54.3 fps against 43.8 while it loads;
  picture and sound in each. The recipe as it is in rk3562_core_builds was
  built once more: the binary that was tried but for the build time flycast
  writes into itself (the same size, sections and strings). A save state
  made by 1.16's flycast loads in it (2026-12-31, Dead or Alive 2: "Loaded
  state ver 854", 60 fps from the first second, no loading dip). The set's
  ALSA writer is not what plays the sound: the image's `emu.cfg` says
  `backend = auto`, as upstream dArkOS's does, and flycast's auto takes
  SDL2 when it is built in, so the sound goes the way it does in 1.16 (my
  earlier note here, that a new sound path was waiting to be listened to,
  was wrong). Chosen by hand (`backend = alsa`), the writer holds its tempo
  near 0.97 and the game runs that much slower: Dead or Alive 2 at 57.9
  fps against 59.9, Knights of Valour at 56.5 against 58.3, one underrun at
  each start ("ALSA: average tempo ..., underruns ..." in the journal
  every five seconds). Not a default to change as it is.
- Dolphin eb28281 (master of 2026-12-29, 15 commits after 53f2f92), pinned
  in rk3562_core_builds on the owner's word of 2026-12-31 (take it, and
  say in the README that the saves do not fit): as fast as the pin before
  (ND Demo 46.7 and 46.7 fps against 47.6 and 46.1), our six patches apply.
  Its save-state version is 195 against 194, so **Dolphin's save states of
  1.15 and 1.16 do not load in 1.17** (the games' own saves on the memory
  card and the Wii's NAND are not touched). **The README's row for 1.17
  and the release's description have to say so** (KNOWN-ISSUES.md,
  "Dolphin's save states of 1.15 and 1.16 do not load in 1.17"). The
  commits between bring nothing for this console (DSP LLE clean-ups, the
  broadband adapter's netmask, a libusb include, a CPU feature of Apple's).
- retrorun on a TV draws the picture upright (`retrorun-patch-0003`; turned
  by a quarter before). Tried with the cable in on 2026-12-31: Dead or
  Alive 2 upright at 58.8 fps against 58.5 turned, and nothing changes on
  the panel (KNOWN-ISSUES.md, "retrorun on a TV").
- The RK628 HDMI bridge's two kernel faults (kernel 3a96932;
  KNOWN-ISSUES.md, "HDMI: a pulled cable left the panel dark, and no TV
  after a sleep"): a failed read no longer mutes the hot-plug interrupt,
  and the chip is set up again after a deep sleep, in the background when
  no cable is known. On the console with the owner at the cable
  (2026-12-31, 1.16 with the test kernel, the same source): three sleeps
  with HDMI active, the cable pulled and plugged awake and during a sleep,
  the picture on the right output each time; the wake with the panel takes
  0.71 s, as with the image's kernel (0.70; the third version of the fix
  took 0.84). In 1.17's test builds.
- Mesa's shader cache in the panfrost mode is limited to 256 MB, not 512
  (the owner, 2026-12-31: that will do; two days of tests of every emulator
  had filled 55 MB in 12080 files). It is a build option of Mesa, so the
  next image build makes Mesa again (about 50 minutes an architecture).

Waiting:

- Left: arqN64 1.13 (618048d, 2027-01-01) against armN64, still slower: Zelda
  52.7 against 60, AeroGauge 44.2 against 59.1 on performance, Air Boarder 64
  49.4 against 50.3 on ondemand; 1.12 was no better. The libretro flycast
  v2.7 with christianhaitian's performance patch: the trial build does not
  read a GD-ROM CHD the image's core reads (cause not found). ARMSX2 3.1 is
  the armsx2 session's.
- Not checked for 1.16: the release's own packages from 1.15 and 1.14 on a
  console, a card written from the image, MTP.

## For 1.16 (released 2026-12-31)

**Where 1.16 stands**: released 2026-12-31 as build 20261231123402 (tag
v1.16 at d108785), which is the test image below with the review's files
put in (docs/README.md, "Checked for 1.16"; KNOWN-ISSUES.md, the sections of
2026-12-31). In master since
v1.15: RetroArch's repeated SIGTERM (`retroarch-patch-0028`,
`retroarch-next-13`) and mupen64plus_next's read past its vertex array
(`mupen64plus-nx-patch-drawarrays-overread`), both in docs/KNOWN-ISSUES.md;
the panfrost GPU mode (the next section), and with it `portmaster-e2big.sh`
no longer making an empty `libgl_dArkOS.txt` (docs/KNOWN-ISSUES.md,
"PortMaster: libgl_dArkOS.txt without PortMaster's part").

A test image, 1.16-20261230203234 (master b9e44fd), was built on 2026-12-30
and put on the owner's console the next day by its update package from 1.15.
Checked there:

- the update: 307 files written, the six hooks run, PortMaster's
  `libgl_dArkOS.txt` repaired (509 bytes before, 1814 after), RetroArch's
  core options as they were, no failed unit after the restart;
- eight emulators in the Mali mode and the short set of eighteen in the
  panfrost mode, with the picture on HDMI: each starts and draws, the
  frame rates those of 1.15 and of the trial (the port of Doom 3 does not
  start on this console in either mode, as before the update);
- the switch to the panfrost driver from Options > Advanced (the entry
  reads "Switch to Mali GPU Driver" afterwards);
- Options > Update in the panfrost mode, the roll-back entry chosen: the
  switch to the Mali driver offered and done, which was the way back;
  nothing rolled back;
- a stop as at a power-off with a RetroArch game running (mGBA,
  mupen64plus_next, DuckStation in the newer RetroArch): gone in under
  two seconds, the save memory written, no fault.

Not checked on the test image: the package from 1.14, a card written from the image.

Open, from 1.15 and before:

- Dolphin's ND Demo at 46-48 fps since 1.14, against 50-51 up to 1.13: the
  console's state rather than a release ("For 1.15" below), not looked at
  again.
- ARMSX2 3.0.3 below 2.9.5 in Jak (the armsx2 session's lead, "For 1.15"
  below).
- Throttling: the 75/85 °C trip points are a kernel change, the owner's
  decision when the fan comes (January 2027).
- The image's `libav*` are Debian's 7.1.6, not `build_ffmpeg.sh`'s rkmpp
  build ("For 1.15" below); nothing in the image uses them.
- Not checked on 1.15: the package from 1.13 on a console, MTP.

## The panfrost mode: desktop OpenGL by a reboot (the owner's idea, 2026-12-29; in master since 2026-12-30, first built into the 1.16 test image of that day)

A second GPU mode, panfrost and Mesa instead of kbase and ARM's blob, for
what wants desktop OpenGL and got llvmpipe or gl4es. docs/HARDWARE.md, "The
panfrost mode", has what it is made of, what it gives and the numbers;
OTA.md and BUILDING.md have their parts. Tried on the owner's console over
1.15 on 2026-12-29/30, first as a trial by hand, then with the branch's
files.

The owner's decisions of 2026-12-30: the mode goes into the image; the
switch is a pair of entries in Options > Advanced and holds until switched
back; the module is built outside the kernel tree; an update is done in the
Mali mode only, and Options > Update offers the switch; VULKAN DRIVER is
hidden in the mode; Mesa's shader cache is limited to 512 MB for now (256
MB since 2026-12-31); the
emulators' driver-bound settings are kept for each mode, with presets.

Checked on the console with the branch's files: the module loads and the
mode comes up at boot; the switch entries; ES without VULKAN DRIVER in the
mode and with it in the Mali mode; `darkos-ota` refusing in the mode;
Options > Update in the mode (the roll-back entry chosen: the question
about the Mali driver comes first, "Switch and restart" sets the Mali
mode, says to open Options > Update again and restarts; nothing was
rolled back); the settings both ways (three keys in three files into the
panfrost mode and back at the restart, owner, mode, size and ACL of each
file as before; with Dolphin's key added, four in four); NPU UPSCALE both
ways; Nanosaur on desktop OpenGL and Chromium BSU on gl4es; the Mesa stage
in a scratch chroot, both halves, with patches 0001 and 0002 (the same file
lists as the trial's for arm64 and armhf, the same dynamic section in every
library, the package list as before); Dolphin on OpenGL in both modes, its
exit by Hotkey + Start, and the short set of games on Mesa with patch 0003.

Open:

- **Dolphin on OpenGL in the mode**: done on the owner's word of
  2026-12-30 (`dolphinsa-patch-015`, `-016`, the preset in
  `darkos-gpu-settings`; HARDWARE.md, "Dolphin on OpenGL"). ND Demo 25.5
  frames a second against PanVK's 16.4, ARM's driver 48. Left: a profile
  for the recipe's build that has an OpenGL run in it (the backend's own
  code is laid out as cold now); whether that is worth a training session
  is not measured.
- **Mesa's shader cache**: 13 MB + 1.7 MB (`~/.cache/mesa_shader_cache`,
  `mesa_shader_cache_db`) on the morning of 2026-12-30 after two days of
  tests, 40 MB + 2 MB by that afternoon (a day of A/B runs of seven
  emulators, each with three builds of Mesa, which do not share entries).
  Look again in the first days of January 2027 and bring the numbers to
  the owner, who decides on the limit then.
- HDMI in the mode: checked on 2026-12-30 with the cable in from boot
  (HARDWARE.md, "HDMI in the mode"), and with the cable pulled and put
  back while ES was in front. Not tried: either with a game running.
- Merged on the owner's word of 2026-12-30: master b9e44fd, and
  rk3562_core_builds' master 3cb5784 for Dolphin's patches 015 and 016.
  The 1.16 test build of that evening was the first image build with the
  module and Mesa stages, and the first run of the Mesa stage as a whole
  with patch 0003: both came out as the trial's (the file lists, and the
  short set of games on the console, "Where 1.16 stands" above).
- Seen once in that HDMI check, with ARM's driver, so the image as released:
  RetroArch (mupen64plus_next) died of a segmentation fault at its start,
  the first game after a boot with the cable in, 30 ms after the kernel's
  "HDMI connected, disabling internal panel" line. Three more starts of the
  same game were fine. Not looked into.
- Seen once in the same check, in the mode but not the GPU's doing: ES,
  restarted by `hdmi-hotplug.sh` after the cable was pulled, could not open
  its sound ("MUSIC Error - Unable to open SDLMixer audio: ALSA: Couldn't
  open audio device: No such device") - `~/.asoundrc` still named the HDMI
  card three seconds after the restart. The cable went back six seconds
  later, so whether ES stays silent on the panel after a pull was not seen.
  Tried on 2026-12-31 (the Mali mode, the kernel with the RK628 fix), three
  pulls: `~/.asoundrc` was the speaker's 3 to 4 s before ES restarted each
  time, ES held the speaker's PCM open afterwards, no error in its log, and
  the owner heard Kodi's sound from the speaker. ES's own menu makes no
  sound on that console (no music files, and the theme names no sounds),
  so there is nothing of ES's to listen to. Not seen again; the status
  flaps of the unfixed bridge driver are the likely cause of the one time.
  If it does come back: `hdmi-hotplug.sh` could run `audio-switch.sh`
  itself right before it restarts ES.
- **Dolphin on PanVK** leaves GPU page faults and a job timeout in the ND
  Demo (HARDWARE.md, "PanVK's job submission"). Not looked into, since the
  image sets OpenGL for it in the mode.
- gl4es ports in the mode run with `LIBGL_NOTEST=1` (HARDWARE.md,
  "PortMaster"): gl4es's ES2 defaults, fewer than its test finds on ARM's
  driver. One port tried (Chromium BSU). If ports turn out to need more: a
  gl4es whose test uses a surfaceless context, and the image's gl4es in
  place of a port's own in the mode; or an SDL that gives desktop OpenGL
  by default in the mode and no gl4es at all, as ROCKNIX has it.
- PanVK further: done in 1.17 (`mesa-patches/0004`-`0011`; HARDWARE.md,
  "PanVK's draws" and "Rasterization-order attachment access"): the compute
  job for each draw is gone, the two job slots run side by side, and ARMSX2
  reads the tile. A panfrost backend for malisx2 would be a project of its
  own and is not planned.

What the round of 2027-01-01 left (the panfrost session; HARDWARE.md has the
numbers):

- Zelda in mupen64plus_next at 48 frames a second against 55 in the Mali
  mode: it is GLideN64's shader, one job of 42.5 ms. Three changes bring it
  to 58, and were run in both modes (KNOWN-ISSUES.md, "The panfrost mode:
  Zelda in mupen64plus_next"). Left: HDMI in the mode with them, and with
  RetroArch's patches a core that changes its picture's size in a game.
- Dolphin on PanVK is the mode's preset from 1.17 on
  (`panfrost/mesa-patches/0012` ended the page fault; HARDWARE.md, "In
  1.17", has the games). Left: a run over HDMI in the mode, and a Wii game.
  Not written, since Jak does not show the check's cost: the clamp in place
  of the branch (malisx2 f710e7d), and the mask of used vertices for stores
  (malisx2 c1ba8c9).
- ARMSX2 on PanVK: about a hundred batches a frame in Jak's title screen
  with the extension on, and no game but Jak tried with it. ARMSX2 has a
  path of its own for PanVK on this GPU (the pass opened over the draw's
  area only, and opened again when a draw reaches outside); the malisx2
  session's note says which lines. Count the passes that path adds before
  anything is changed.
- glthread for single programs by a drirc profile: flycast on OpenGL 38.8
  and 39.6, Dolphin 25.7 and 26.5. Small, and the min/max index cache is not
  guarded against the application's thread; not set anywhere.
- SDL3's copy thread (`sdl3/not-applied/`): the port of SDL2's, run with
  PPSSPP 2 only, which holds its 30 frames without it. To be tried where
  an SDL3 program on OpenGL is short of frames in the mode.
- Not checked with 1.17's kernel and SDL2: a TV on HDMI in the mode, the
  32-bit SDL2 (the 32-bit RetroArch), a sleep from inside a game that
  draws through SDL2's thread (ES on it slept and woke).
- flycast's Vulkan preset in the mode rests on one game, Crazy Taxi. A
  second Dreamcast game on Vulkan in the mode, with an eye on the picture,
  is worth the minutes.

The emulators' tests for "is this a Mali?", read through in their sources
on 2027-01-01 (a helper's reading of upstream code without our patches; not
tried on the console unless it says so):

- Azahar: GammaOS's switches (`IsMaliDevice()`, which is "`/dev/mali0` is
  there") are all off in the mode. Switched on by hand, all at once, they
  made Super Mario 3D Land slower on 1.16's Mesa (38.5 frames a second
  against 47, on the console); with 1.17's Mesa it holds 60 without them.
  One by one was not tried. On Vulkan its dynamic blend state and a flush
  after a large render pass are tied to ARM's driver id, and PanVK goes
  without both.
- Dolphin on OpenGL reads Mesa's version as 0 out of a version string
  without "(Core Profile)", and so takes `glCopyImageSubData` for broken.
  Checked in Mesa's code: on panfrost that call and the blit Dolphin uses
  instead go the same way, so there is nothing to gain and no patch.
- PPSSPP on Vulkan takes PanVK for an old ARM driver by its version number:
  MSAA is off, 1.20 also forces accurate depth, and the blob's workarounds
  are on by the vendor id (one of them writes the depth in shaders that
  use the stencil alone). It counts only when Vulkan is chosen in the mode
  by hand; the preset is OpenGL.
- PPSSPP 2 on OpenGL has a depth-copy workaround for the vendor ARM alone
  (shadows in Silent Hill: Origins on a G57). Whether a G52 under Mesa
  needs it is not known.
- Nothing that misfires under Mesa was found in GLideN64, paraLLEl-RDP,
  SwanStation, RetroArch's gl drivers, flycast, ARMSX2 (it tells PanVK
  apart), melonDS and Yaba Sanshiro. Not read: DuckStation, and the cores
  the image takes as binaries.

Seen in other systems with panfrost and not taken (a helper's survey of
2026-12-31; Zenith for the RK3326, Peel-3DS and Batocera for the G52,
BananaLinux and Arch-R for the RK3562). What was taken is in HARDWARE.md:
the index range on the CPU, the descriptor copy, the two slots side by
side, glthread's caps, the varying linkage fix.

- Zenith: the CRC of a frame kept for shown buffers only
  (`PAN_MESA_DEBUG=nocrc` switches it off everywhere, for a quick look);
  more than one frame in flight (`PAN_THROTTLE_DEPTH`); readback through
  cached memory for emulators that read the GPU's results; PanVK not
  storing attachments whose store op is "don't care" and the fragment job
  bound to the draws' box.
- Batocera's PanVK patch for the G52: a lost device reported when a job
  fails, and a DRM file of its own for each Vulkan device (the GPU's
  address space is 4 GiB for all of them otherwise).
- Peel-3DS: shader variants reused and a cache of NIR (shorter pauses).
- BananaLinux turns the picture by the GPU inside SDL2 and has no RGA pass:
  one more full-screen draw instead, its cost not measured there or here.

The two mupen64plus_next faults the trial ran into were not the driver's:
docs/KNOWN-ISSUES.md, "RetroArch with mupen64plus_next could outlive a
SIGTERM" and "mupen64plus_next could end in a segmentation fault".

## For 1.15 (released 2026-12-29)

**Released as 1.15 on 2026-12-29**: build 20261228172926, from 76143fc (its
two update packages with the hooks of e43e4b4, tag v1.15), rk3562_core_builds
bd68e57, kernel_rk3562 74b76272a (as in 1.14). What was checked on the
release build: docs/README.md, "Checked for 1.15".

**Where 1.15 stands** (2026-12-23; VERSION says 1.15). In master since
v1.14: Azahar's cover map (`azahar-patch-072`, docs/README.md) and native
execution's open pages (`azahar-patch-073`, from GammaOS), freej2me's frame
limiter fixed (60 fps, was 42), ARMSX2's "Apply Widescreen Patches" on by
default (the owner, 2026-12-21), ARMSX2's DelayThread() without the IOP's
kernel (`pcsx2-0010`, Jak +7.7 %; the measurements ran at volume 0, and the
owner listened to Jak on the third test build, 2026-12-27: the sound is right; in heavy scenes it
dragged, the game below full speed with time stretching on, and with the EE underclocked further
(EECycleRate -8, EECycleSkip 4 where the image's default is -3 and 1; set in the menu by the owner, read from their PCSX2.ini)
it is right in the same places), ARMSX2's Vulkan acquire at
the next present (`pcsx2-0011`, God of War +14.4 % cooled), `gpu-cpucap`
lets the CPU back up while the GPU is not held (the owner, 2026-12-22;
PERFORMANCE.md), PPSSPP 2.0.1 as a second PSP engine and Smart Auto
Frameskip in both PPSSPPs (from EasyPSP, with our way out of it), PSP's
duplicate frames off (the owner checked Ape Escape Racing), the upstream
updates of 2026-12-22 (below: Dolphin 413bd3d, PPSSPP 2.0.2 as the second
engine, retroarch-next bca42dd, arqGBA 6773f76, gl4es afa2a34, the rg503
cores at 7f90a80), malisx2 88607f1 (the malisx2 session, 2026-12-23: a
faster first compile, with the profile of 2026-12-16; it ran on the console
in no build before the second test build's smoke). The second test build
20261223101203 (master 3b0dd48, 2026-12-23) has all of these: it went onto
the console by an update from 1.14 (268 files, after a rollback of the first
test build 20261222235415) and its smoke matched the first's. In master
since, in no image yet: `/root/.cargo` out of the image (a1934e3), the
CPU's ceiling after an "overclock" game (KNOWN-ISSUES.md, "2208 MHz outlived
the game"), the second round of upstream updates (2026-12-23, below:
Dolphin 9548f1e, retroarch-next 09cedfc, arqGBA a4156f5, EasyRPG 0.8.2), the third
(2026-12-26: arqGBA 2.6.1, retroarch-next 38436c2, SwanStation 2f1c400), the fourth (2026-12-27:
SwanStation 23910d4, retroarch-next 623e255, PPSSPP 2.0.2 with jokubasver's patch, Dolphin 53f2f92) and
ARMSX2's upstream fixes of 2026-12-22 ported to 3.0.3 (`pcsx2-0012`..`0016`,
the armsx2 session, checked on the console 2026-12-24: Exit And Save State
saves and a game from ES offers its resume state; the VU1 thread, SIF1, IOP
code, CSO), and the next ones of 2026-12-23 (`pcsx2-0017`..`0020`, the owner's
word of 2026-12-26: EE and IOP recompiler fixes, a save-state slot kept until the new
state is complete, quitting waits up to 15 s while the game writes its memory card;
Burnout 3 -0.2 % against `0016`, noise, Jak's frame bit for bit), upstream 3.1's GS and
Vulkan fixes on 3.0.3 (`pcsx2-0021`..`0023`, the owner's word of 2026-12-27: 32-MB Vulkan memory
blocks, texture reuse for a draw's copy of its target, black palettes; within the noise, frames
bit for bit), killer_daemon's wait
of up to 20 s before `kill -9` (the owner, 2026-12-26; it used to `kill -9` at once: every
Select+Start exit was a SIGKILL, and flycast, named Flycast-rend, got no SIGTERM at all; on the
console flycast closed 1.3 s after the press, a process ignoring SIGTERM got `kill -9` after 20.6 s)
and standalone flycast's Resident Evil 2 fix
(`flycastsa-patch-011`, below). For the smoke: Select+Start in a game, then `journalctl -u
killer_daemon`: the game gone without `kill -9`; in a PS2 game Select+X, Close Game, Exit And Save
State, then the game again from ES: the question; Cancel goes back to ES.
Azahar's core options Shader Compile Fallback and Async GPU and two fixes from
ROCKNIX's Azahar (`azahar-patch-074`..`077`, 2026-12-27; docs/README.md): a core built
with them on the console, Super Mario 3D Land and Castlevania at 60 fps with the defaults,
Super Mario 3D Land at 60 with Async GPU Disabled and the Ubershader fallback.
Azahar's profile, trained before 072, was trained again on the series 000-077 on
2026-12-27 (`azahar.sh`, `pgo/azahar-nano-21271-20261227.profdata.gz`), for the fourth
test build.

**Changed 2026-12-28** (the owner's word that day; in the 1.15 image, the hooks in its packages): Options → Tools no longer
gets ThemeMaster (upstream's, from its master branch) or doster00's Theme Store, Display Tuner
and Loading Picker (1.14, "Added 2026-12-16" below): they do not work on this device, and the
themes they offer are not made for its screen. `ota/hooks/1.14-doster00-tools.sh` is gone with
them. At first they were to stay on cards updated from 1.14 or older; later the same day the
owner changed that: an update to 1.15 removes them from `roms/tools` unless the user has
changed them (`ota/hooks/1.15-drop-theme-tools.sh`). A tool goes, launcher and folder, when
every file of it is one we shipped (any version in ThemeMaster's history, which images took
unpinned; doster00's from 1.14's pinned zips) or one the tool writes itself (settings, logs,
caches, downloads: ThemeMaster's `ThemeMaster.cfg`, `paramcontrols.txt`, `data/`, `debug/` and
its versions' debug files, Theme Store's `cache/`, Loading Picker's `cache/` and the online
photos it keeps in `gallery/` as `picsum-*.jpg`); a file edited or added by the user, the
user's own pictures in Loading Picker's `gallery/` or Display Tuner's `images/`, or a link
keeps it whole, and so does Display
Tuner's helper or saved settings (`displaytuner.service`, `/usr/local/bin/displaytuner`,
`~/.config/displaytuner.cfg`: without the tool that adjustment could not be changed or undone)
or a "Display Tuner - Update.sh" beside it (never ours: a hand install). Tried in WSL on the
1.13 and 1.14 images' `roms/tools` in 18 cases, and without deleting on the owner's card,
where all four would go (ThemeMaster had been started once: its `ThemeMaster.cfg`). The release image was already built, so only
its two packages were made again. In their place, **Install OldBits
Hub** (the owner: like Install PortMaster, for those who want it; its games run well here):
`scripts/rk3562/oldbits/`, the launcher in `roms/tools`, the installer in
`/usr/local/bin/oldbits-hub-install.sh`, and `ota/hooks/1.15-oldbits-installer.sh` for updated
cards. OldBits Hub (oldbits.net: PC, Xbox and PS2 games rebuilt for ARM handhelds; the RG52 Mini
is in its list of handhelds) is closed and, by its NOTICE.txt, not licensed for redistribution,
so the image has none of it: the installer asks the site's catalog
(`/api/v1/catalog?kind=web`, what its own download button reads; no device id is sent) for the
package, checks the download's SHA-256 against it, accepts only `OldBits Hub.sh` and
`oldbits-hub/` in it, unpacks them into `roms/ports` (over an install there, keeping whatever
else the Hub's folder holds) and restarts ES. The Hub stops sshd when it starts (the owner); Enable Remote Services brings
it back. Tried in WSL against the live server (2026-12-28, 2026.12.22-1306, 14 MB: installed,
then installed again over it), and on the console from Options → Tools with a test launcher
into a test folder on the owner's dual-boot card: the question, the download, the message, then
"installed already" and Exit; the files ark:media_rw and group-writable like the rest of ports
(tar's 755 was not: hence the `chmod -R g+rwX`).

Open, from the checks of 1.14:

- Dolphin's ND Demo at 46-48 fps on 1.14, against 50-51 in every smoke from
  1.10 to 1.13. Put back one at a time on 1.14, 46-48 each: 1.13's whole
  `/opt/dolphin` and the A/B build, 1.13's libraries (the interpreter and
  `LD_LIBRARY_PATH` from the update's snapshot), 1.13's kernel (#77), 1.13's
  rotate layer. The CPU thread is 99% user with no faults, the CPU at about
  1978 MHz (perf's cycles), the DMC at 928 and the GPU at 900 MHz. So the
  console's state, not the release: to find. There is no shader cache under
  `~/.local/share/dolphin-emu` on that card.
- ARMSX2: 1.14 ships 3.0.3 (the owner published it so on 2026-12-21). The
  armsx2 session's count (vsyncs a second over the same emulated frames, in
  game, from 57-58 °C, image 1.14; 50 is full speed): 1.14 is not slower
  than 1.13 as a system, but 3.0.3 is 4.2% below 2.9.5 in Jak (33.6 / 33.3
  against 34.8 / 35.1; the night of 2026-12-20: 3.5%), the same scene in
  every run. Where 3.0.3 loses is not looked into yet. Not proposed, each
  measured: the IOP thread on four cores (a trial patch; Jak -1 to -2%, God
  of War +6.5% with the GS split and from +5 to -4% without; five threads for
  four cores, upstream's rule holds), SPU2's LightweightMode (Jak +1-2%, no
  reverb), a profile trained in game (nothing). God of War from its state is
  no repeatable scene (frames at the same vsync differ in every run), so its
  figures are indicative only; it is not bound by the EE (the EE waits for
  the GS 30-47% of its time while the GS thread works 27-56%): what the GS
  thread waits for is the session's next lead.
- Throttling: ten minutes of Jak cost 3% (82-83 °C from the fifth minute,
  the CPU's mean 1995 -> 1790 MHz, the GPU 885 -> 430-870 MHz; the image's
  governor power_allocator, sustainable_power 685 mW). The armsx2 session
  advises no change of the 75/85 °C trip points for Jak's sake; a GPU-bound
  game is not measured yet. Moving them is a kernel change, the owner's
  decision (the fan comes in January 2027).
- The image has no libGL, libGLX or libGLdispatch, so its `ffmpeg` does not
  start (so in earlier images too). The build leaves `/usr/include/SDL3` in
  the image (and `/root/.cargo`, ~10 MB, up to the second test build:
  Dolphin's cubeb builds its Rust PulseAudio backend when cargo is there;
  the cleanup removes it since a1934e3). Both fixed in 1.15 (the
  owner, 2026-12-27): the cleanup removes SDL3's headers,
  cmake and pkg-config files, and keeps a copy of the three GL libraries in
  `/usr/lib/aarch64-linux-gnu/ffmpeg-gl`, which only `ffmpeg`, `ffprobe` and
  `ffplay` find, through their RPATH (patchelf). Found on the way: the image's
  `libav*` are Debian's 7.1.6, not the rkmpp build of `build_ffmpeg.sh`: the
  cleanup's security upgrade holds only the `ffmpeg` package and reinstalls
  `libavcodec61` and the others over it (since 9c2753d, 2026-10-13), so the
  binaries are ours and the libraries have no rkmpp codecs. Nothing in the
  image uses them (no Kodi; VLC, for ES's videos, decodes in software either
  way). Checked on the console: a copy of `ffmpeg` with that RPATH (the trio
  in a scratch folder) starts and writes a frame, the plain one still lacks
  libGL.so.1.
- Azahar: Super Mario 3D Land's slow mode in GammaOS was native faults on a
  page shared by a framebuffer the GPU wrote and a game structure (about 43 a
  second, each flushing the whole page); gammaosnext flush only when the
  access touches the dirty bytes. Our core may take the same path; they will
  share the patch.

## Upstream updates for 1.15 (2026-12-22, the owner: everything new, by the old rules; ARMSX2 and malisx2 are checked by their own sessions)

From the check of 2026-12-22 (`~/rg52/sess19/upstream-20261222.log`), after the 1.15 test
build 20261222235415. Built one at a time in the component sysroot
(`~/rg52/sess19/upd1222/build-light.sh`, `oe/cbx.sh`, `oe/dpgo/use-n.sh`; PPSSPP 2.0.2
also by the recipe, `builds-alt.sh ppsspp2`). Each was tried on the console with 1.15 on
it, bound over the image's file (`oe/ab-core.sh`, `pp201/bench`, `oe/dpgo/check-n.sh`,
`upd1222/ranext115.sh`, `upd1222/rg503-test.sh`). Not yet built by an image build.

| Component | Pin | What changed | On the console |
|---|---|---|---|
| Dolphin | a33da04 -> 413bd3d (master of 2026-12-22) | 22 commits: bounds checks (BBA's receive ring, DDS textures, the traversal server), a bad StereoMode setting falls back to off, Shadow the Hedgehog's bloom definitions, the sensor bar at the bottom by default; our patches apply. Built with a33da04's profile, not trained again | after a warm-up, 3 rounds: Metroid Prime 26.77 fps against 26.77, the ND Demo 49.93 against 50.03; the same CPU, sound, a clean exit on SIGTERM, no GPU faults |
| PPSSPP, the second engine | v2.0.1 -> v2.0.2 | 203 commits of fixes (crashes, Vulkan swap chain recreation). 001-010 apply (006, 008 and 010 with offsets); 011 (Smart Auto Frameskip) regenerated on 2.0.2 | 2 rounds, A B B A (`pp201/bench`, matrix m12). At normal speed every game the same (30 or 60 fps, 100 %). Emulated speed in fast forward: Ape Escape Racing at 2x 289.0 % against 287.7, Hot Shots Golf 2 at 2x 349.9 against 346.4. Ape at 8x, GPU-bound: 53.6 % against 53.6 at normal speed; in fast forward 96.0 against 98.2, with the GPU held at 757-825 MHz by the heat. Daxter's opening film in fast forward: 1910 % against 1984 (-3.7 %, at 19x). No error lines in the log |
| retroarch-next | 25a1ee8 -> bca42dd (master of 2026-12-22) | 08 (Reboot and Shutdown, no Reset to Default Config), 09 (menu sizes) and 12 (loads over network commands) carried by hand: master has no menu driver id in `gfx_display` now, so 09 asks for the driver by name; the rest apply with offsets | six systems (GBA, SNES, Mega Drive, FBNeo, PS1, GBC): 60 fps, the same CPU and picture, no crash. The Quick Menu is drawn; a state was saved and loaded over network commands |
| arqGBA | 17e84e8 -> 6773f76 (main, 3 commits after v2.5) | the recompiler's fixes for rewritten code (a rewritten word has every flag to read; Arqulators b7652e0); a JOY_RECV write leaves the register as it is | Apotris: 60 / 60 fps, CPU 8 % against 8-9 %, 2 rounds |
| gl4es | 806c808 -> afa2a34 | CMake can take gl4es in as a subproject. A standalone build such as ours keeps its output paths; the library's sources are unchanged | not run |
| RetroArch prebuilt cores (rg503) | e7d06c0 -> 7f90a80 | 32 of the aarch64 cores in `retroarch_cores.txt` were rebuilt, and the 32-bit pcsx_rearmed. The image ships 29 of them: swanstation and puzzlescript are replaced by our own builds (`build_a53_core`), mametiger is held (below). Scanned for ARMv8.1+ instructions (`upd1222/rg503-scan.sh`): only libgcc's outline-atomics helpers, which test the CPU first. The exception is mametiger, with 1 207 inline LSE atomics (christianhaitian's Cortex-A55 recipe of 2026-12-04); it stays at e7d06c0 (`MAMETIGER_REF`) | the twelve with a game on the test card, against e7d06c0's: picodrive, quicknes, race, sameboy, tgbdual, snes9x, snes9x2010, snes9x2005, swanstation (rg503's, which the image does not ship), pcsx_rearmed, vba_next, vbam. 60 fps each (race 59.4 against 59.3), the same CPU and picture. bluemsx, fuse, pokemini, potator, puae, puzzlescript, sameduck, theodore, uzem, the vice cores, vircon32 and wasm4 have no game there: not run |

Not taken:
- **arqN64 1.9.3** (88239f4). Our parked 0001-0003 apply; 0002 is carried into
  Arqulators' `gfxGlForget`. RetroArch's gl driver, one pair against armN64 2c1889c:
  Zelda 47.7 fps against 58.8, AeroGauge 45.8 against 60.0, Air Boarder 49.7 against 50.3.
  With its Edge Coverage off: 57.4, 57.5 and 50.3. The picture is whole. It is still
  slower, so armN64 stays (KNOWN-ISSUES.md, the armN64 section).
- openMSX 22 and OpenBOR v7533: the owner's "не обновляем" of 2026-11-26 holds.
- ARMSX2 3.0.5 (c1bd6b2; 3.0.4 before it): the armsx2 session ported our patches (0009
  dropped: upstream 54889509f has the same fix), all compile, and measured it against 3.0.3
  on 1.15's test build (the owner's word of 2026-12-23), both without a profile, in the
  order 3.0.5 3.0.3 3.0.3 3.0.5, vsyncs a second: Jak 30.81 against 31.10 (-0.9 %), God of
  War 30.92 against 31.42 (-1.6 %), Burnout 3 37.01 against 38.31 (-3.4 %); slower in every
  pair. Guitar Hero boots. 1.15 stays on 3.0.3.
- malisx2 0.7.3 (bmdhacks): the malisx2 session's. Its 88607f1 goes into 1.15's second
  test build (above).

The 1.15 test build also brought PPSSPP's and ARMSX2's build-only packages into the image:
mercurial, mercurial-common, libxcb-dri2-0 and plutovg/plutosvg under `/usr/local`. They
come in when a component is rebuilt rather than taken from the package cache. Since 6f0653e
the recipes keep them out. A card updated from that test build keeps them.

## Upstream updates for 1.15, second round (2026-12-23, the owner: everything new, by the old rules)

From the check of 2026-12-23 (`~/rg52/sess19/upstream-20261223.log`), after the second
test build 20261223101203. The light ones were built one at a time in the component
sysroot (`~/rg52/sess19/upd1222/build-light1223.sh`, `oe/dpgo/cbx.sh`, cpus 6-9): rc 0
each. None was tried on the console before the image (the console was the armsx2
session's): the third test build's smoke runs arqGBA (Apotris), retroarch-next (GBA, PS1)
and Dolphin (the ND Demo). Not yet built by an image build.

| Component | Pin | What changed | On the console |
|---|---|---|---|
| Dolphin | 413bd3d -> 9548f1e (master of 2026-12-23) | 26 commits: JitArm64 flushes the icache for far code, a PAL game without PAL60 boots without progressive scan, game settings (`Data/Sys/GameSettings`). None touches the files our patches change. Built with the same profile | the third test build's smoke (the ND Demo; 47.9 in the second test build's) |
| retroarch-next | bca42dd -> 09cedfc (master of 2026-12-23) | 182 commits, mostly the menu (procedural icons, dual image view, thumbnails), the overlay canvas, widgets and tasks; every one of our 12 patches applies as it is (`patch --dry-run`) | the third test build's smoke |
| arqGBA | 6773f76 -> a4156f5 (main) | 5 commits: Arqulators 2579eab (the Game Boy: register writes in the middle of a line, the OAM bug, a line's first tile), the clock the same in every time zone and a Fixed Start clock source, a games-list name compare that read past its end | the third test build's smoke (Apotris) |
| EasyRPG Player | 0.8.1.1 -> 0.8.2, liblcf 0.8.2 (2df84eb) | the 0.8.2 release; liblcf's master is its 0.8.2 tag | no RPG Maker game on the test card: built only |
| AppleWin (sa2) | follows master, unpinned (christianhaitian's recipe): b218caa -> 21727fe at the time | 18 commits (2026-12-17..23): the ncurses frontend's scaling, sa2's audio, focus and refresh-rate fixes, imgui fixes. Found by the third test build's first attempt (2026-12-24 02:17), which stopped after 87 min: a context line of `AppleWinsa-patch-build-fix.patch` had changed (a comment in `utils.cpp`), so the patch is updated; built in the component sysroot (`cbx.sh applewinsa`, rc 0) | not run: the smoke has no Apple II game. On 2026-12-27 upstream made sa2 SDL3-only (977d361 "sa2: drop SDL2", 02a9d8a) and the patch no longer applied (the fourth test build would have stopped). The owner: take it as its author has it. Now pinned at 27fb3fb (master of that day; `applewinsa.sh` `commit=`), built after `build_sdl3.sh` against the image's SDL3, with SDL3_image 3.4.10 built in the recipe (no external image libraries) and kept in `/opt/applewin/lib` (sa2's RUNPATH); the patch is gone, nothing of ours is needed. The cache is keyed to the commit, the recipe and SDL3. Checked on the console by binding the build over `/opt/applewin`: the DOS 3.3 System Master boots, 60 fps, the same picture as 21727fe's SDL2 build, sa2 maps `libSDL3.so.0.4.22`. |

Not taken:
- arqN64: 2 commits after 1.9.3; still parked as slower (above).
- openMSX and OpenBOR: the owner's "не обновляем" holds.
- ARMSX2's upstream master (e8512f1): with a profile trained the same way, 2-3 % slower
  than 3.0.3 in Jak and God of War (the armsx2 session, 2026-12-23). Its useful fixes
  are ported to 3.0.3 instead (`pcsx2-0012`..`0016`, the owner's word of 2026-12-24;
  docs/README.md). The in-play 3.0.3 profile is not taken: unproven on God of War.
  Master of 2026-12-25 (cae5f600e) with our patches, both without a profile, against
  3.0.3 with `0002`..`0011`: Jak -2.4 %, Burnout 3 -1.5 % (the armsx2 session,
  2026-12-26); its fixes of 2026-12-23 are ported instead (`pcsx2-0017`..`0020`).
- malisx2: the malisx2 session's.

## Upstream updates for 1.15, third round (2026-12-26, the owner: take them; test on the console minimally or not at all)

From the check of 2026-12-26 (`~/rg52/sess19/upstream-20261226.log`). Built one at a time in
the component sysroot (`~/rg52/sess19/upd1222/build-light1226.sh`, `oe/dpgo/cbx.sh`, cpus
6-9): rc 0 each. Not run on the console: the owner (2026-12-26) wants 1.15's test builds
checked at most for "the emulator starts and there is a picture", or not at all, and the
time spent on bringing upstream's changes in.

| Component | Pin | What changed | On the console |
|---|---|---|---|
| arqGBA | a4156f5 -> 06ce1ec (v2.6.1) | 5 commits: Arqulators ff0bf48 (Game Boy mid-line writes land where the hardware puts them), the row tables of an affine sprite aligned for 32-bit ARM (a crash with clang there) | not run |
| retroarch-next | 09cedfc -> 38436c2 (master of 2026-12-26) | 700 commits: the menu, the overlay canvas (colour pickers), widgets, Vulkan, FSR and more. 09 (menu sizes) carried by hand: Material UI takes its scale from `materialui_display_scale()` now, so the factor goes on its render and init calls (not on the ticker's, as before); the rest apply with offsets. Both RetroArchs on the console use rgui, which 09 does not touch | not run |
| SwanStation | c79458a -> 2f1c400 (main of 2026-12-26) | 79 commits of 2026-12-24..26: the core rewritten in C89, the recompiler with its own AArch64 emitter in place of vixl, libretro-common for hashing, CHD (rchd), replacement textures and the GL/Vulkan entry points; GPU, CD-ROM, MDEC and timer fixes. PS1's NPU UPSCALE in the 64-bit RetroArch runs through it: look at it first if PS1 misbehaves | not run |

malisx2 88607f1 -> 6a31787 (the owner, 2026-12-26, through the malisx2 session;
the same Mesa e6439c1 and profile malisx2-20261216): upstream's picks up to
0.8.1 and the index range of indexed draws found on the CPU with NEON, 8-bit
indices too; RetroArch's launcher sets MALISX2_V7_GPU_INDEX_RANGE=0 for the
Azahar core only (GPU cycles a frame -1.3% in Castlevania, -0.6% in Luigi's
Mansion 2, the same fps). Their LTO+PGO build has not run on a console: after
the third test build, start Azahar (with the setting), one PS2 game, Dolphin
and PPSSPP and look for a picture. Back: 88607f1 without the setting.

Not taken:
- arqN64 1.10 (8d228ef; RDP accuracy, the GPU renderer grows only the triangles that need
  it): built with our parked 0001-0003, which apply. Not measured against armN64; parked.
- Dolphin 2612 and master (+116 after 9548f1e): x64's JIT, Android, Externals moved to
  FetchContent (the build would download sources); nothing for ARM64. Our four patches
  apply on master 7700022 (the checker tries them now).
- ARMSX2 3.0.6 and malisx2 0.8.1: their sessions'. OpenBOR, openMSX and christianhaitian's
  UZDoom recipe update: not wanted.

Next (the owner, 2026-12-26): EasyCast's flycast work, sent upstream as about twenty pull
requests on flycast's dev branch (#2683-#2699, artmanul7, 2026-12-19..21), ported onto
our v2.7: the Windows CE / Full MMU paths (#2683; Resident Evil 2 "slowed down a lot" on
the owner's console), SH4 wait loops of three kinds (#2685, wider than our 009), the
scheduler (#2688), PVR strips (#2689), Vulkan uploads, descriptors and pipeline warm-up
(#2696-#2698), the AICA thread (#2687), movie textures (#2684).

Resident Evil 2 (the owner's RU Claire disc, CrazyOwl v1.0; T7004D 50, Windows CE) went
black after the display setup on standalone flycast (1.14, the 1.15 test builds, PAL or
NTSC). The cause (2026-12-26): after the info screen the game asks "press A to apply the
display mode, B to cancel", drawn by the CPU straight into the framebuffer, which v2.7 does
not detect - the screen stays black, and when it times out unanswered (about 10 s) the game
stays black for good (upstream's dev does the same then). Upstream's 7db29cc2f (dev,
2026-09-03, "pvr: improved framebuffer writes detection") shows it: ported as
`flycastsa-patch-011-fb-write-detection.patch` (rk3562_core_builds), v2.7's save-state format
kept. With it the game goes on to the Capcom logo and the title movie, 46 frames a second,
the SH4 thread at 96-98 %. Crazy Taxi and Hyper Final Fight 3 as before (Hyper Final Fight
3's title, drawn by the CPU, now counts 1-5 flips a second instead of ~50: a frame is
presented only when a pixel changes; the picture is the same). Full framebuffer emulation
(`rend.EmulateFramebuffer`) also shows that screen but runs at ~40 % speed. RetroArch's
flycast core: 16 fps on the game's first menu.

EasyCast's pull requests on our v2.7 (2026-12-26), measured on the console against the
image's flycast with patch 011. Taken: our own `flycastsa-patch-012` (Full MMU: the
recompiler's address table flushed by clearing only the entries filled since the last
flush; memset had 17.6 % of the SH4 thread on Resident Evil 2's "load game" screen, where
the game switches the address space about 2800 times a frame: 21 frames a second there
instead of 14) and upstream's 09efa700 (`flycastsa-patch-013`, EasyCast's #2680, merged on
2026-12-20: Vulkan texture uploads keep their command pool's memory). Crazy Taxi, Dead or
Alive 2 and Hyper Final Fight 3: the same fps and CPU, the same pictures byte for byte.
Not taken: #2683's cache of full-table lookups by page and ASID (no change on that screen,
with or without 012; not merged upstream), the disc read-ahead (#2693) and the Vulkan
pipeline history (#2698) (opt-in, off by default in EasyCast too); the SH4 scheduler
deadline (#2688) and PVR vertices (#2689) not ported. Upstream's #2706 (2026-12-26, the code
compiled again when Full MMU turns on during a game) taken on 2026-12-27 as `flycastsa-patch-014`
(the owner; its common part, the arm32 part is not for arm64; no game here to show it, docs/README.md).
Kernel help for Full MMU (the owner's question, 2026-12-26): not worth it. A page mapping
per guest page in the host's tables would need a system call or an address space switch
for each of Windows CE's 100-170 thousand ASID changes a second, more than the whole gain;
with 012 the MMU's C++ code (mmu_full_lookup, mmuDynarecLookup, the PTEH write) has about
5 % of the SH4 thread on that screen, the rest is the JIT's code and the other hardware.

## Upstream updates for 1.15, fourth round (2026-12-27, the owner: take everything before the release, the heavy ones after measuring)

From the check of 2026-12-27 (`~/rg52/sess19/upstream-20261227.log`). The fourth test build of 21:01 was
stopped for them; built one at a time in the component sysroot (cpus 0-9 or 6-9) and measured on the console.

| Component | Pin | What changed | On the console |
|---|---|---|---|
| SwanStation | 2f1c400 -> 23910d4 (main of 2026-12-27) | 26 commits: GPU fixes (palettes, poly-lines, sprites at odd texels, interlaced fields, the dot clock), the hardware renderers (texels and blending at 1x, VRAM over a change of resolution), LibCrypt discs without an SBI file | Double Dragon (.pbp), Hover Racing (.chd), Final Fantasy IX (.cue): 60 fps, the same CPU, no crash lines (`upd1222/swan1227.sh`) |
| retroarch-next | 38436c2 -> 623e255 (master of 2026-12-27) | 288 commits: the overlay canvas and its procedural controls, widgets, media playback, cloud sync, recording, C89 builds; every patch applies with offsets | GBA, SNES, Mega Drive, FBNeo, PS1, GBC: 60 fps, the same CPU and pictures (`upd1222/ranext1227.sh`) |
| PPSSPP 2.0.2 | + `ppsspp2-patch-000` | jokubasver's performance patch (christianhaitian's rk3566_core_builds 91a8a17): the GE on its own thread (GeThread), ARM64 JIT and draw-engine work, the SAS thread on by default; its display rotation, toolchain file and `-O0` for `GPU/Software` left out (the patch's header) | fast forward at 2x: Ape Escape Racing 355-369 % against 273-276 % (GeThread off 303 %), Hot Shots Golf 2 432-447 % against 335-337 %; at 8x and at normal speed the same; picture and rotation the same (`pp201/m14.sh`..`m16.sh`) |
| Dolphin | 9548f1e -> 53f2f92 (master of 2026-12-27) | 129 commits: x64's JIT, Android, Qt, bounds checks; Externals by FetchContent (downloaded at configure). Savestates version 194: those of 1.14 and the test images do not load (the owner: not a concern) | the ND Demo, Metroid Prime and the Soulcalibur II demo from boot: the same fps (`oe/dpgo/check-o.sh`, `check-o2.sh`) |
| ARMSX2 | + `pcsx2-0021`..`0023` | upstream 3.1's GS/Vulkan fixes on 3.0.3 (the armsx2 session; the list above) | Burnout 3 -0.2 %, Jak +0.2 %, God of War -0.3 %; frames bit for bit |

Not taken:
- arqN64 main 055e903 (1.10 and 155 commits; parked recipe with 0001-0003): against armN64 2c1889c
  with Edge Coverage on, Zelda 44.4 fps against 58.2, AeroGauge 45.7 against 60.0, Air Boarder 49.7
  against 50.3; with it off 56.7, 59.7, 50.4: not faster (`upd1222/arqn64-1227-test.sh`).
- ARMSX2 3.1 itself: the armsx2 session's (its fixes are ported above). OpenBOR, openMSX: not wanted.

PPSSPP 2.0.2 with the patch is now faster in fast forward than 1.20.4 was on 2026-12-22 (Ape Escape
Racing 293-295 %, Hot Shots Golf 2 356-357 %, the same bench); 1.20.4 was not run again (the bench's
vblank offset for the image's 1.20.4 is to be found again). The owner, 2026-12-28: 2.0.2 with the patch is
the default for the PSP and PSP Minis (`standalone-2.0` first in `es_systems.cfg`; `ota/hooks/1.15-ppsspp2.sh`
does the same in a user's own copy; a choice made in EMULATOR SETTINGS stays). The release build of that day was
stopped for it, 2 h 20 min in, and started again.

## For 1.14 (released 2026-12-21)

**Released as 1.14 on 2026-12-21**: build 20261220224347, from 385a044 (tag
v1.14), rk3562_core_builds f10ea83, kernel_rk3562 74b76272a, the second full
build of 1.14 (the review's fixes of 2026-12-20 in it). What was checked on
the release build: docs/README.md, "Checked for 1.14".

**Where 1.14 stands** (2026-11-28; VERSION says 1.14, no image built yet). In
master since v1.13 (docs/README.md, "New in 1.14"): NPU UPSCALE for the
PSP in the launcher the image installs; ports take a generic USB pad again on
a card written from 1.13 (PortMaster 2026.06's `get_controls` from the whole
controller database), and PortMaster's own menu keeps the console's controls
on an old stable card; the native NPU fixes of the review (the GLES library,
the Vulkan layer, kernel_rk3562 3845295e6); build fixes (the 32-bit chroot
before the NPU library, the slang clone, the launchers' second start,
`make-ota.py`'s second ADC). Two of these were 1.13's known issues, written
into its release notes on GitHub on 2026-11-28: PSP's NPU UPSCALE, and
generic pads in ports on a card from the 1.13 image. Also in master: malisx2
0.7.1 (below); the hooks that remove the shaders' `.ota-new` files and the
GLSL clones' `.git`, and that put the stable PortMaster installer over 1.9-1.12's
beta one; the slang shaders' check (below, "What the review of 1.13 left").

**Added 2026-12-16** (the owner's word that day; docs/README.md, "New
in 1.14"): doster00's Theme Store, Display Tuner and Loading Picker in
Options → Tools, with `ota/hooks/1.14-doster00-tools.sh` for updated cards;
revision B's factory battery and charger values (kernel_rk3562 b9c60403d;
this settles "Charging parameters", which was in "Decisions nobody has made
yet": the vendor's 4280/150/69/3400 were revision B's v14, and revision A's
v10 is ours near enough); the power-off at 1% battery, `darkos-lowbat`, with
Disable Low Battery Shutdown in Options → Advanced (HARDWARE.md). The kernel
change was checked on the console; the rest was checked on the console on
2026-12-17 from comptest copies on 1.13 (taken off again afterwards):
  - each of the three tools (the release zips, sha256 as pinned) started from
    Options → Tools with the pad, and left with B: all three draw and return
    to ES, and nothing is installed (Display Tuner installs its service only
    after a Save). Loading Picker's own text is Portuguese only ("A usar,
    B sair"); Theme Store files a 16:9 screen under its 854x480 class (it has
    no 1280x720 one), which is how it means it;
  - `darkos-lowbat` with `LOWBAT_CAPACITY`/`LOWBAT_STATUS` files and
    `LOWBAT_NOPOWEROFF=1`, the game started with ES's own command under a
    stand-in for ES: RetroArch (mGBA, Apotris: its `.srm` written at the
    close), ARMSX2 (God of War demo), PPSSPP, Dolphin and a port (Mina the
    Hollower, PortMaster) each closed by the one SIGTERM within 2 s, no crash
    lines, 7.5 s from the first 1% reading to "would power off". With a
    shutdown lock held (`systemd-inhibit --what=shutdown`) it waited for the
    lock and went on when it went; `systemctl --dry-run poweroff
    --check-inhibitors=yes` refuses meanwhile;
  - both entries of Options → Advanced, in English and in Russian (ES's
    language ru): the message, the flag file, and the entry swapped for the
    other one.
Left for the test update (step 6): once to the end, the real power-off (it
needs someone to switch the console on again).

**Added 2026-12-18** (the owner: "включаем malisx2 по умолчанию для 3ds"):
the 3DS core on malisx2 0.7.1 by default (RetroArch's start script sets
`DARKOS_VULKAN=malisx2` for the Azahar core unless ES set a driver), after an
A/B with 1.14's core (`~/rg52/sess19/gos151/azmx2.sh`, its log azmx2.log): the
same fps, 2-6 points less CPU of the four cores, NPU UPSCALE working, Luigi's
Mansion's 2026-12-17 stutter not seen again; the figures are in KNOWN-ISSUES.md,
"One driver per process". Checked with the script bound over the console's
(`gos151/ra14/check.sh`): AUTO maps malisx2, MALI libmali, the hotkey quit is
clean on both.

**Added 2026-12-17** (the owner's word of 2026-12-16: take from GammaOS 1.5.1's
sources what makes sense, after checks): Azahar's patches 037-048
(rk3562_core_builds 47e4145; eleven fixes of azahar-nano 1.0.9 and our 040,
the recipe's note lists them), built with 1.13's profile: the same fps as 1.13
on Castlevania, Luigi's Mansion, Super Mario 3D Land and Sonic Generations, no
new crash lines. A 1.13 card's JIT warm-up lists are learned once more (046).
Mupen64Plus-Next's save state lock (42c7d46): a state with a wrong signature
left the lock held and the next save froze the game; on the console 8623e49 as
shipped hangs, with the patch the next state is written. (The core crashes at
"Init new dynarec" when RetroArch loads it from outside its cores folder, the
shipped file too: bind it over the shipped one to test.)

EasyCast 0.3.2 (flycast for the RG DS) has the same fps as ours (kov7 46.3,
Crazy Taxi 60; the quick test's +6.5% was our first, cold run) and less CPU,
nearly all of it from `EASYCAST_IDLE`, which fast-forwards the Dreamcast SDK's
wait loops, matched by their code. The owner took that part (2026-12-17):
`flycastsa-patch-009-idle-skip.patch` (rk3562_core_builds fe75f2e), without
EasyCast's diagnostics hook, `FLYCAST_IDLE_SKIP=0` turns it off and `=2` logs
how many slices it skipped. Our build against the shipped one, two rounds
each, `~/rg52/sess19/idle/idleab.sh`: the same fps everywhere (Crazy Taxi's
attract mode 59.5-59.6, with A pressed at 31 s and measured from 45 s;
Knights of Valour 7 46.2; HFF3 58.6; the 240p Test Suite 59.8); the SH4
thread at 69% of a core against 83% in Crazy Taxi's attract mode, 26%
against 48% on its title screen, 48% against 65% in kov7, the four cores
together 32% against 36%. HFF3 (no SDK loop, CPU-bound) and the 240p Test
Suite skip nothing. No crash lines. The libretro flycast (pinned at 4c293f3)
has not got it: low priority, it is not the default.

EasyCast 0.3.3 (5b5982c1) has the same fps again and less CPU still. On the
console, two rounds each with the same harness (`~/rg52/sess19/ec/ec3ab.sh`),
most of the saving comes from its SH4 recompiler: in Hyper Final Fight 3 the
four cores at 28% with ours, 25% with 0.3.2 or with 0.3.3 on 0.3.2's
recompiler, 19% with 0.3.3; in Crazy Taxi 31%, 28-29%, 25-26%. The rest of
EasyCast (AICA in a thread of its own, sh4_sched) gives the other 2-3 points.
Its "-5%" in Knights of Valour 7 was a boot that takes about 4 s longer,
which moves a fixed window into another scene: aligned on the same scene the
fps are equal (46.15). The owner took the recompiler (2026-12-18):
`flycastsa-patch-010-easycast-recompiler.patch` (rk3562_core_builds e1de4fb),
the files of its recompiler side as they are (rec_arm64, the register
allocators, FTRV with NEON, the 4 GiB window over guest RAM with the fault
handler mapping it back, the cached Full MMU page, sh4_sched_request's early
return), its time-slice stub calling our idle_skip. Against 1.14's build,
two rounds each, `~/rg52/sess19/ec/ec3-port.sh`: the same fps (HFF3 58.67,
Crazy Taxi 59.5, kov7 46.15 aligned, the 240p Test Suite 59.82 with the same
picture to the pixel); the four cores 22% instead of 30% in HFF3 (the SH4
thread 61% of a core instead of 94%), 29% instead of 33% in Crazy Taxi (54%
instead of 70%). A game's first picture comes about 4 s later (kov7 18.0 s
instead of 14.0, HFF3 and Crazy Taxi about 3 s), as with EasyCast itself;
why is not known yet. No crash lines, every run exited cleanly. No Windows
CE game was at hand to try the Full MMU path. The upstream check follows
artmanul7/easycast from now on.

Looked at on the console on 2026-12-17 and not taken without the owner:
  - Peel-3DS r21's core (azahar-rf 249b6c5 with its patches): not faster
    (Castlevania 51.5 fps against 59, Luigi's Mansion the same);
  - NCE, as a prototype (GammaOS 1.5.1's whole Azahar tree as a libretro core,
    its helper built with glibc): runs Super Mario 3D Land, Castlevania and
    Luigi's Mansion 2; Luigi's Mansion (2018, 00040000001D1A00) writes through
    a null pointer 3 s in (not on the recompiler; none of the `nce_*` switches
    changes it; GammaOS 1.5.1 itself does the same, 2356 writes at the same
    PCs: NCE's own bug, not the port's; 2026-12-18: neither, the asynchronous
    GPU's, below). Their tree is slower here than ours: Castlevania 54 fps with
    NCE, 50-52 without, ours 60; Mario 60 in all three, ours with about 40%
    less CPU. NCE takes about a third off the emulator's thread and puts the
    game's code into a helper process (25-60% of a core). Our test games are
    at 60 already, so nothing shows; it would pay only in CPU-bound games, and
    only by rebasing our 000 onto azahar-nano 1.0.9: the owner's decision.
    At 2x (`citra_resolution_factor = "2"`, Super Mario 3D Land; the
    owner asked, 2026-12-17) the GPU is the limit and NCE does not change
    that: their tree 25.3 and 27.1 fps with NCE, 24.0 and 24.0 without,
    ours 46.0 and 48.1 at less CPU (17-18% of the four cores against
    20-28%); their GPU thread is twice as busy as ours.

**Added 2026-12-18** (the owner: NCE goes in): the in-process NCE of
gammaosnext for GammaOS's azahar-nano, ported into our Azahar as patches
049-052 and 054 (rk3562_core_builds), with the kernel's prctl (kernel_rk3562
d2c382c93) and `abi.cp15_barrier = 2`; the Luigi's Mansion remake's black
screen (the asynchronous GPU) is fixed by gammaosnext's holds, 054, which
replaced the per-title 053 on 2026-12-19 (the owner) (KNOWN-ISSUES.md, "3DS:
the game's code on the CPU itself (NCE)"). Checked
on the console with a test build of the kernel and the core bound over the
system's. The owner played the Luigi's Mansion remake with NCE on the console
(2026-12-18): it works, and the option shows in Core Options → CPU.
Castlevania was slower with NCE (15.4 against 20.4 core frames a second); it
was the game drawing two or three frames a refresh, fixed on 2026-12-20 by
GammaOS's image pacing, 060 (59.5; KNOWN-ISSUES.md, "3DS: Castlevania: Mirror
of Fate at a quarter of its speed").

**Open after 2026-12-20's measurements** (3DS, against GammaOS's speed):
- The Luigi's Mansion remake's 42-55 fps from the owner's state were the
  realtime audio's loop with RetroArch's audio wait, fixed by 066 (56.3-56.7
  in the same 15 s). The guest's clock under NCE and more swapchain images
  were tried and are not it (the runs differed by where the plateau fell).
  Its 12 seconds at 40 fps after a state load, back every 75 s of play, were
  the dead work tracker's walk on each CPU read (067, found with perf on the
  console). The 4 seconds at 46-53 fps around a stall of 120-170 ms went
  with GammaOS's learned list interrupts and owed wait (062, with 061):
  59.7.
- The remake's emulation thread at full speed (perf, 5 s): 46 % in the
  core, 19 % in the recompiler's code although NCE is on, 12 % in the
  game's own code, 11 % in the kernel. About 18 % of the thread is the slow
  path of single reads and writes of cached memory (`Memory::Read32` 4.6 %,
  `AsyncGpuDrain` 2.7 %, `GPU::CpuAccess` 2.6 %, the rasterizer cache's
  `InvalidateRegion` 2.4 % and `FlushRegion` 1.5 %, `Write32` 2.0 %,
  the atomics' helper 2.0 %). Not looked into: which pages the game reads
  there, and why that code runs in the recompiler.
- Where the GPU is the limit, 062 makes the emulated time slow down
  (Luigi's Mansion 2's title screen: 21 % of full speed against 30 %).
  GammaOS's answers are its frame skip and the eager hold (an early list
  interrupt held back by the host GPU's lag). The frame skip is ported (068,
  with 069-071; the owner, 2026-12-20: in every game, as in GammaOS, into
  1.14): 37 % on that screen (KNOWN-ISSUES.md, "3DS: a scene far under full
  speed"). The eager hold is not ported.
- The frame skip never decides in a game that hands both eyes to the screen
  in one transfer (the Luigi's Mansion remake, Sonic Lost World; the same in
  GammaOS). Both hold full speed, so nothing is lost today. Taking a buffer
  of 480-512 x 400 for the top screen's picture needs picture tests of its
  own first.
- The owner, 2026-12-20: a fractional internal resolution for the 3DS is not
  taken for now (GammaOS's newer tree has a `ResScale` through the
  rasterizer cache; ours takes whole factors only). GammaOS's GPU hold per
  title (their azahar-gpu-hold-per-title.diff: a list of titles, or 64
  writes to the null page and a reset with the hold on) waits for GammaOS's
  own recheck on the console, then the owner decides; 1.14 keeps the hold on
  for every title (054).
- Luigi's Mansion 2's start at 18 fps: bound by fragment shading (the
  lighting), not by passes (candidate 065 took them from 28.7 to 8.7 with no
  gain). The lighting savings (candidate 063) and malisx2's compiler are the
  levers.
- The output path: the core draws both screens into its image, RetroArch
  copies that into its own, the rotate layer turns it: three full-screen
  passes. Without the layer's pass Castlevania's GPU load goes from 94-95%
  to 90%. A program that draws turned already could skip it
  (`DARKOS_VK_PRETRANSFORM`, a test build of the layer; PPSSPP does that by
  itself, RetroArch's Vulkan driver would need a patch).

**To do for the release**, in this order (the build only on the owner's word):

1. The upstream check (`tools/upstream/check.py`, at most once a day); what is
   new goes to the owner, the pins are not moved without the owner's word.
2. malisx2: 0.7.1 is in `build_malisx2.sh` (2026-12-16; it replaced 0.6.1,
   which the owner took on 2026-11-28 "or a newer one if it comes soon").
   The Azahar core should ask for `VK_EXT_extended_dynamic_state3` in the
   libretro negotiation, or not use it under RetroArch, before anyone lets
   malisx2 offer it on v7 again (`MALISX2_V7_EDS3=1`; KNOWN-ISSUES.md,
   "malisx2 0.7.1").
3. The owner's decisions on what the review of 1.13 left (below), all of
   2026-11-28 and in master: the shaders' `.ota-new` files and the GLSL
   clones' `.git` go (`ota/hooks/all-drop-shader-leftovers.sh`), the beta
   PortMaster installer of cards updated from 1.9-1.12 is replaced by the
   stable one (`ota/hooks/1.14-portmaster-stable-installer.sh`, from the copy
   the image now keeps at `/usr/share/darkos/portmaster`: 24 MB more in the
   image and in the packages), the slang shaders follow upstream with a check
   (step 4), ARMSX2's cache key stays as it is.
4. The build; then the post-build check with what 1.13 lacked (OTA.md,
   "Release procedure", step 2): every runtime file changed since v1.13 found
   in the image with its new content, `ppsspp.sh` among them. And the slang
   shaders (OTA.md, step 2): the build's log names the commit it took
   (1.13 has 02bf134); `tools/slangcheck/slangdeps.py` lists the presets the
   new set changes against 1.13's image, and `slangcheck.py` loads each on the
   console with 1.13's set and with the new one. One that worked and does not
   any more: pin `SLANG_COMMIT` in `build_retroarch.sh` back and build again.
5. Packages from 1.13 and 1.12 (N-1, N-2); the list of files of each read
   line by line.
6. On the console, by the package from 1.13, on a card whose system files are
   the image's (the owner's new dual-boot card has `ppsspp.sh` and
   `portmaster-e2big.sh` from master by hand: the same as 1.14's, so the update
   finds them new already): the usual smoke run; NPU UPSCALE for 3DS, PSP,
   PS1 and Mega Drive on the panel and on a TV (the geometry fixes are for the
   TV, and the PSP's launcher has not run there); a port with a generic USB
   pad if one is at hand (else the virtual pads of 2026-11-28); PortMaster's
   menu with a pad in. The new hooks on that update: before it, 1.12's beta
   installer in `roms/tools`, a `shaders_glsl/.git` with libretro's origin and
   a few `.ota-new` beside the shaders (the files of 2026-11-28 are in
   `/home/ark/comptest/pmhook`); after it, the image's installer, no `.git`, no
   `.ota-new`, the hooks' lines in the update's log.
   The 3DS core of the image has the profile retrained on the whole series
   (2026-12-20; the frame skip's runs on the console were on the 2026-12-17
   profile, whose recipe build has the same code byte for byte): Frame Skip shows in Quick Menu → Core Options → Graphics;
   Luigi's Mansion 2's title screen logs "frame skip: on" and Castlevania:
   Mirror of Fate holds 59-60 from the owner's state; a 3DS game on a TV, which
   the frame skip has not seen.
7. The release notes in general words, the draft beside the scripts in
   `~/rg52/sess19` (not in the repo): 1.13's two known issues fixed; the NPU
   more robust (a picture that stops is no longer frozen on screen); the
   kernel's NPU driver; malisx2 0.7.1 (each emulator builds its shader caches
   once more after the update); on a card updated from 1.9-1.12 the update
   replaces the beta PortMaster installer with the stable one, while a
   PortMaster installed already stays on its channel (the switch to stable,
   as in 1.13's notes); the update clears what it left beside the shaders.

Found by the check of the 1.13 release on 2026-11-28 (the owner asked whether
pads over USB and Bluetooth, or anything else, got broken or slower again; the
tree, the image and the package from 1.12 compared file by file, the kernel's
and Debian's parts too). Input came out as it was in 1.12 but for one thing on
cards written from the 1.13 image, found by the review and fixed in master:
a generic USB pad was no controller in ports (KNOWN-ISSUES.md, "Ports: a
generic pad was no controller on cards written from 1.13"). The rest: the kernel's change
is the NPU's nodes and `rknpu` as a module, Debian's packages differ in krb5,
zstd and shadow only, SDL 2.32.11's joystick code differs from 2.32.10's in a
sensor axis order for Nintendo pads, three device ids and a libusb check, our
SDL patches all applied in the release build (its log) and the ES binary has
es-0010's pad hiding beside es-0011, `es_input.cfg`, `darkos-portpads` and
`ra-extpads.py` are 1.12's byte for byte, the RetroArch launchers start
RetroArch as before with the option off and keep the pads' order with it on,
PortMaster's stable 2026.06.23 on a card written from the image has all of
`portmaster-e2big.sh`'s parts (the pad hiding too; its journal on that card).
On that card, with no real pad at hand, two virtual ones (uinput: an Xbox 360
pad on the USB bus, a DualShock 4 on the Bluetooth one): SDL lists each beside
the console's controls, `ra-extpads.py` makes each player 1 with the console's
controls second and writes its RetroArch profile from ES's mapping,
`darkos-portpads auto` hides the console's controls from a port while one is
in and not otherwise. A real pad's own path (xpad, the Bluetooth stack) is in
the parts that did not change.

* **NPU UPSCALE: the notifications shown as drawn, on a TV and in PPSSPP.**
  In master and checked on the panel with the 3DS (KNOWN-ISSUES.md, "NPU
  UPSCALE: ragged letters in RetroArch's notifications"). Left: a TV
  (`x3:400x240:a4:fit`, the notification across the frame's edge), with the
  AI-SR session when the owner has plugged HDMI in; and PPSSPP's own messages
  over the frame (in the run of 2026-12-20 its FPS counter did not show with
  either layer, `ShowFPSCounter` 2 or 3 in `ppsspp.ini.sdl`).
* **NPU UPSCALE for the PSP: the fixed launcher on a TV.** The fix is in
  master (KNOWN-ISSUES.md, "NPU UPSCALE did nothing for the PSP in 1.13") and
  checked on a card written from the 1.13 image, on the panel: the option OFF
  (the launch unchanged), ON, and PPSSPP's ini files back as they were. Left:
  one run on a TV with the option ON, and PSP Minis. The owner's working card
  still has the launcher put in by hand on 2026-11-23 (`ppsspp/ppsspp.sh` with
  the NPU part): it is not the release's, and the next update replaces it.
* **After a test update, compare the console with the image.** `darkos-ota`
  looks only at the files its package carries, so a file put on the console by
  hand that the two images do not differ in stays, and stands in for what the
  image lacks: that is how the PSP's launcher passed every check of 1.13. A
  list of sha256 of the image's system files (the package's manifest has them
  for what it carries; the rest from the image) checked on the console after
  the update's reboot, the differences printed. The post-build check should
  also compare every launcher with the tree, `ppsspp.sh` among them.
* **malisx2 867b5fd** (2026-12-20; the owner, on the malisx2 session's A/B:
  "предлагаю malisx2 брать"). **In master**: `MALISX2_COMMIT`
  867b5fd6c8b4ccd429a7bacc1247d15c57b87bb8 (Mesa 96d7aa42, texel buffer fetches
  in fragment shaders as one LD_ATTR), the same profile; the only driver change
  since 28600a5. Their tested LTO+PGO build is b7b7d720...
  (`~/rg52/malisx2-work/out/libvulkan_malisx2-pgouse-tb.so`, built from 28600a5
  + Mesa 915103fb, the same tree as 96d7aa42). Left for the build: the recipe's
  library against theirs (it logs 867b5fd and differs in bytes, another
  clang), their `tools/tests/tbtest` on the image's own library, `vulkaninfo`,
  a smoke run on both drivers.
* **malisx2 28600a5** (replaced by 867b5fd on 2026-12-20; 2026-12-19; the owner, after the red/blue swap of 3DS
  screens after a state load was shown on dArkOS: "делаем правку"). **In
  master**: `MALISX2_COMMIT` 28600a5580106798c716237f00140833ab59f331 (Mesa
  5697a07a), the same profile. The malisx2 session's LTO+PGO build of it,
  8ef8e9b0... (`~/rg52/malisx2-work/out/libvulkan_malisx2-pgouse-rb1219.so`,
  built against es-sysroot; the same src/ as e602b16), is what the recipe's
  library is compared with; on the console 8 state loads of Super Mario 3D
  Land, no swapped frame. Left for the build: the recipe's library against
  theirs, `vulkaninfo`, a smoke run on both drivers.
* **malisx2 0.7.1** (replaced by 28600a5 on 2026-12-19; the malisx2 session's handoff of 2026-12-16; the owner:
  "if within the noise, we update"). **In master**: `MALISX2_COMMIT`
  9e123e03595cbc9976231638f29062cb7ca2aa72 (the code is afeafe6, docs on top;
  Mesa 027bf0fc, branch rg52mini-20261216 of our Mesa fork) and its profile
  `malisx2/pgo/malisx2-20261216.profdata.gz` (sha256 3b4fc669..., trained on
  afeafe6) in `build_malisx2.sh`; KNOWN-ISSUES.md, "malisx2 0.7.1". Their
  LTO+PGO build of it, 9d4c0e56... (`~/rg52/malisx2-work/out/libvulkan_malisx2-pgouse-071.so`),
  is what the recipe's library is compared with. A new pipeline cache UUID
  (c1c65322-088e-9347-a791-a9225707b6b2). Their runs of 2026-12-16 on the
  console against 0.6.1: within the spread, the ND Demo 4% faster. Left for
  the build: the recipe's library against theirs, `vulkaninfo`, a smoke run
  on both drivers.
* **malisx2 0.6.1** (replaced by 0.7.1 on 2026-12-16; the handoff of
  2026-11-28, the owner the same day: into 1.14, or a newer one if it comes
  soon). **Was in master**:
  `MALISX2_COMMIT` ea6960d495f5bef88f42c8142e6cf3bfc8d38e3f (the code is
  e7778ed, docs on top; Mesa unchanged, 75e85610) and its profile
  `malisx2/pgo/malisx2-20261127.profdata.gz` (sha256 6b5fe87f...; trained on
  c37d311, builds e7778ed with the same 12 warnings as 0.5.1) in
  `build_malisx2.sh`; KNOWN-ISSUES.md, "malisx2 0.6.1". Their LTO+PGO build
  of it, fc2f4e8b... (`~/rg52/malisx2-work/out/libvulkan_malisx2-pgouse-061f.so`),
  is what the recipe's library is compared with. A new pipeline cache UUID
  (1e9d66c5-40fc-9b3e-1417-abc041016fbb): each emulator builds its pipeline
  and shader caches once more after the update, as with 1.11. Their runs of
  2026-11-27 on the console against 0.5.1 (God of War, Jak, the ND Demo,
  Metroid Prime, Castlevania on 1.13's Azahar): within the spread. Left for
  the build: the recipe's library against theirs (driverInfo, the cache
  UUID; the sha256 differs, as with 0.5.1), `vulkaninfo`, a smoke run on both
  drivers.
* **What the review of 1.13 left** (the owner's `/code-review` of the range
  v1.12..v1.13, 2026-11-27/28; four of its finders reported before the usage
  limit stopped it, each candidate then checked here). Fixed in master: the
  PSP launcher, ports and generic pads, the pad-hiding block of old stable
  cards, the 32-bit chroot before the NPU library's armhf build, the slang
  clone, the RetroArch launchers' second start, the second ADC in
  `make-ota.py` (README.md, "New in 1.14"). Wrong on checking: an Xbox
  360 pad's buttons swapped in ports (SDL's own mapping is used, right), the
  rumble PS1 core's config folder (it reports "PCSX-ReARMed" too). Left:
  - The native NPU code, reviewed on 2026-11-28 by four finders (each file
    read whole). Nothing that crashes or hangs in normal play; with NPU
    UPSCALE off the Vulkan layer is as in 1.12. NPU UPSCALE with the malisx2
    driver, which nobody had tried, works (3DS and PSP: 60 fps, the NPU at 60
    jobs a second). What it found is fixed in master the same day (the owner:
    "чини", for 1.14), checked on the console: KNOWN-ISSUES.md, "NPU UPSCALE:
    what the review of 1.13 found in its native code". Left of it:
    - GLES, `fit` on a TV: the stretched picture is written over a larger
      rectangle than the one the menu check reads, so RetroArch's notices in
      the margins are drawn over (a notice inside the frame was the owner's
      call already: "it reads badly either way"). Reading the margins too
      would cost a pass every frame.
    - The abort of a job that times out (the kernel's `synchronize_irq` and
      the core taken off the job) has not run: that needs the test build of
      2026-11-24 that drops completion interrupts on request.
    - Small, not fixed: the test-only `ALLOC=heap` mode leaks a file and a
      mapping per buffer; an exit() from a signal handler while the frame's
      thread holds the library's lock would wait for ever (a window of
      microseconds a frame); a program that destroys its Vulkan device in an
      `atexit()` handler registered before librknnrt was loaded would destroy
      the NPU context after the runtime's destructors (no launcher does).
  - An updated card from 1.9-1.12 keeps the beta PortMaster's installer in
    `roms/tools` (the update does not touch the ROMs partition): a card where
    PortMaster is not installed yet, or is reinstalled, gets the beta again.
    **Done** (the owner, 2026-11-28: replace it with a hook):
    `ota/hooks/1.14-portmaster-stable-installer.sh` puts the image's installer
    over it, from a copy the image keeps on the root since then
    (`/usr/share/darkos/portmaster/Install.PortMaster.sh`,
    `finishing_touches-rk3562.sh`; roms.tar is no part of a package). It knows
    those installers by what their repack left (the 2026.06 stable header,
    `CRCsum="0000000000"`), not by sha256: of 1.9's to 1.11's only 1.12's is at
    hand. Tried on the console: 1.12's replaced, an installer of the user's
    (another CRC, or another header) and a card without the copy untouched,
    twice. The new file keeps the old one's owner, mode and ACL: on the
    dual-boot card `/roms` is Android's ext4 (`ark:media_rw`, 770, folders
    with a default ACL that a new file takes, and the console's `cp` does not
    take it off), which the first version of the hook turned into a root-owned
    file with an ACL; on exFAT the mount sets them (tried on vfat in WSL, whose
    kernel has no exFAT). A PortMaster installed already keeps its channel
    (KNOWN-ISSUES.md says how to go back).
  - The slang shaders under `/home`: the update keeps a user's own copy of a
    file that differs (fetched with the Online Updater) and puts the image's
    beside it as `.ota-new`, possibly thousands of them; and the clone follows
    upstream's head, so each image carries its churn into the next package
    (OTA.md's rule says pin such things). **Decided** (the owner, 2026-11-28):
    the `.ota-new` files go, in every package from 1.14 on
    (`ota/hooks/all-drop-shader-leftovers.sh`: under the two RetroArchs'
    `shaders` folders only, the user's copies kept; tried on the console with
    files made as the client makes them); the shaders follow upstream's head,
    "but checked: remember the errors that made them not work here" (1.13's
    crash of RetroArch on presets sized from the source). The check:
    `tools/slangcheck` (KNOWN-ISSUES.md, "RetroArch's shaders on the
    Mali-G52"), a pin for a broken set: `SLANG_COMMIT` in `build_retroarch.sh`.
    The GLSL clones' `.git` (about 48 MB on a card updated from an image up to
    1.12; make-ota never looks into `.git`) goes too (the owner, the same day):
    the same hook removes `shaders_glsl/.git` and the Sharp-Shimmerless clone's
    inside it (132 KB, in the 1.13 image as well; the build leaves it out from
    1.14) of both RetroArchs when their origin is the image's clone, and keeps
    any other. Tried on the console the same way.
  - ARMSX2's cache key hashes `build_pcsx2sa.sh` whole, so moving the PS2
    game patches' pin in it rebuilt ARMSX2 for 1.13 (same source and profile,
    another binary; God of War 38.1 and Jak 17.4 against 1.12's 37.7 and 17.1,
    so not slower). The key could leave that line out. **The owner,
    2026-11-28: leave it as it is.**
  - `build_retroarch.sh`: the hold-back of parallel_n64 and yabasanshiro to the
    old prebuilt builds is in the 64-bit loop only; the 32-bit one takes both
    from whatever pin is set (no effect in 1.13: the armhf files did not change).
  - `build_sdl2_ondevice.sh` (a developer tool) still builds 2.32.10 and links
    `libSDL2-2.0.so.0` to its file; on a 1.13 console it would take SDL back.
  - `resume_body.sh` lacks build_vkselect, build_malisx2, build_trigaxesoff and
    build_gl4es of `build_rg52mini.sh` (older than 1.13): a resumed build makes
    an image without them.
  - NPU UPSCALE is not offered for megadrivemsu, snesmsu, satellaview, nor the
    arcade folders with Neo Geo sets, though the launchers would serve them.
  - retroarch-next 25a1ee8 rewrote how `udev_joypad.c` reads pads (epoll); a
    pad plugged in or out during a game there was not tried.
  - Dolphin: a Wii game that takes a GameCube pad too (Mario Kart Wii, Brawl)
    gets each press of the console's controls from both the new Wiimote and the
    GameCube pad; not seen in a game yet.
* **SDL3 itself** (the owner, 2026-12-17: "more and more programs want it";
  carry our SDL2 changes: the rotation, the non-native modes, the mouse and
  the buttons). `build_sdl3.sh` builds libsdl-org/SDL release-3.4.22 with
  `sdl3/sdl3-patch-0001` to `0008` and installs it into /usr; its header says
  which SDL2 change each patch carries. It runs after the emulators, so that
  no recipe before it finds an SDL3 it was not built against. The shim in
  /opt/sdl3-shim stays: ARMSX2 is built against it and finds it through its
  RPATH. The patches were written on a branch of SDL (`~/rg52/sess19/sdl3/SDL3`,
  branch rg52) and checked on the console with nothing installed
  (LD_LIBRARY_PATH; `rgtest.c`, `sigtest.c` and SDL's own test programs,
  `~/rg52/sess19/sdl3/PLAN.md`), 2026-12-18. The recipe itself ran as the
  build sources it, on an overlay of the ES sysroot
  (`~/rg52/sess19/sdl3/recipe-test.sh`): the eight patches apply to the tag,
  `libSDL3.so.0.4.22` (revision `SDL-release-3.4.22-darkos-<recipe sha>`,
  needing only libc, libm and librga.so.2), headers, cmake and pkg-config files
  in the cache tarball, nothing left in /home/ark. On the console:
  - the desktop 1280x720 on the whole panel, the right way round (kmsgrab and
    the camera), 59.7 fps; an exclusive 640x480 as 4:3 with bars, 59.9 fps;
    testdisplayinfo lists 1280x720 and the five scaled modes;
  - testgles2 windowed and fullscreen 59.9 fps; testvulkan's 640x480 window
    4:3 with bars, 60.4 fps (VK_LAYER_DARKOS_rotate turns Vulkan, not SDL);
    testaudioinfo finds the rk817, HDMI and the default device;
  - HDMI (the owner's cable into a capture card; drmConn 1): one display,
    HDMI-A-1 at 1920x1080, nothing turned, the corners in place, 60 fps; a
    640x480 request gets 1920x1080, there being no scaled modes on HDMI, as
    with SDL2; testgles2 60 fps;
  - the built-in pad gets the same mapping as from our SDL2, button for
    button, with no SDL_GAMECONTROLLERCONFIG;
  - the crash handler of the console keyboard: with a keyboard plugged in
    (a uinput one) SDL3 installs it, and 1000 faults of a write-watch page
    reach the program's own handler with their address; a crash with and
    without a handler of the program's ends the process with signal 11, and
    the console is K_UNICODE afterwards. With no keyboard, as on the bare RG52
    Mini, SDL3 leaves the console keyboard alone and installs nothing (SDL2
    muted it in any case).

  Not carried: the cursor rotation of `sdl2-patch-0005-odroidgoa-rotate-cursor`.
  The VOP2 gives the panel's video port no cursor plane, so
  `drmModeSetCursor` fails with ENXIO in SDL2 and SDL3 alike and there is no
  hardware cursor to turn (KNOWN-ISSUES.md, OpenEnroth). Nor `sdl2.sh`'s older
  `SDL_gamecontroller.c`, which matched a mapping with a `crc:` to a pad with
  another CRC: SDL3 maps the built-in pad by itself as our SDL2 does; an
  external pad with such a mapping is not tried.
  Open:
  - nothing in the image uses it yet. PPSSPP 2.0 and Hypseus 3 need SDL3_ttf
    (and _image, _mixer) as well; ARMSX2 on the real SDL3 instead of the shim
    is a change of its own, to be measured;
  - Vulkan on HDMI: SDL's own testvulkan gives a black picture there, with our
    SDL2 as well (built against it) and on libmali and malisx2 alike, though
    the HDMI plane scans out its swapchain image. testvulkan fills the image
    with a transfer clear, not a draw; the shipped flycast (SDL2, Vulkan) shows
    on HDMI. Not looked into; a real SDL3 Vulkan program is still to be tried;
  - only 64-bit; no 32-bit SDL3;
  - `SDL_KMSDRM_ATOMIC=1` turns SDL3's atomic page flips back on where nothing
    is turned (HDMI); not tried.

## Upstream updates for 1.14 (2026-12-17, the owner: the light ones and the arq cores; Gamate if ES has a picture for it and a free ROM can be found; arqPSX and arqSAT, and the heavy ones, if not slower; released 2026-12-21)

From the check of 2026-12-16 (`~/.cache/darkos-upstream/report-20261216-1858.txt`). Built
in the test chroot (`~/rg52/cb.sh`, `~/rg52/sess19/oe/build-light114.sh`), each tried on
the console bound over the image's file (`oe/light114-test.sh`, `oe/ab-core.sh`, `up14/smoke.sh`).

| Component | Pin | What changed | On the console |
|---|---|---|---|
| DSperate | 70af4fc -> 6e87946 (v4.6.0) | 116 commits: save types, microphone, ROM read-ahead, Vulkan present fixes, PGO profiles refreshed | Diddy Kong Racing DS: 59.9 / 59.9 fps, CPU 28% of the four cores, as before (59.9 / 59.9, 28%) |
| Opera | e01f1dc -> ad9d717 | MADAM timing (44 ticks per CCoB), a system and CEL engine overclock option, back-facing texels culled | no 3DO game on the card: with a blank disc image both show the Opera Boot screen, at other moments (the boot's timing changed), 60 fps |
| SwanStation | 631f0fb -> c79458a | poly-line checks in the GPU | Hover Racing (PAL): 50.5 / 50.4 fps, as before (50.1 / 50.5) |
| GameTank | 6ac0c0a -> fe1fff3 | DAC centre at start, softer audio ramps, text inputs | the emulator's own test ROMs (Cubicle Knight, Tetris): the same screens, 60 fps |
| zeebx | v0.6.0 -> v0.8.0 | patch 0001 ported (`gpu()` read once, `on_gpu`/`through_bridge`), 0002 applies | Action Hero 3D: 21.3 fps against 21.2, the 2D opening drawn |
| gl4es | 8b1a3da -> 806c808 | libhybris X11, a NULL check (neither is our path) | openMSX (its GL through /usr/lib/gl4es) on C-BIOS: the same screen, 59.9 fps, CPU 6%, as before; Don't Starve is not on the test card |
| pcsx2_patches | 1fd9810 -> 1b2f908 (835dc05 first, 1b2f908 on 2026-12-20) | 15 games' patches extended; Midnight Club 2 (NTSC): the 60 fps patch no longer doubles the game's speed; 4719 files as before | (data) |
| arqGBA (was armGBA) | a250366 -> 17e84e8 (v2.5; v2.4 57068b1 first) | renamed: the core arq_gba, options arq_gba_* (the defaults unchanged); `ota/hooks/1.14-arq-cores.sh` moves a user's settings over | Apotris: 60 / 60 fps, CPU 8-9%, as before; v2.5 (2026-12-20: Link Mode's netplay session from the shared Arqulators code, instruction tables filled when the machine is made): 60.0 / 60.0 fps, CPU 10 / 9% |
| Azahar | 2127.0.1 -> 2127.1.1 | our series ported (000 keeps 2127.0.1's right eye disabler; 034 also keeps VK_EXT_robustness2 off the libretro device on Arm's driver: 2127.1.1's aee5fcfcf gave it null descriptors and every game crashed in libmali at its start, found by turning each new extension off in turn); 036 (rfandango's shader JIT stack fix) on top; a new profile | fps of 2127.1.1 with the new profile / 2127.0.1 with 036 / 2127.1.1 with 2127's profile (`gos151/ab21271c.sh`): Castlevania 58.7 / 55.1 (its first 5 s at 48) / 59.5, Luigi's Mansion 59.8 / 59.7 / 59.8, Super Mario 3D Land 60.0 / 60.0 / 60.1, Sonic Generations 60 / 60 / 60, the same CPU; no new crash lines (the one at a game's exit is Azahar's known one) |
| Gamate (new) | superwhizkid v0.8.0 (2d3672a) | a libretro core with an open BIOS of its own (built with cc65); nes-box has a `gamate` folder | Cross Snake (Fabrizio Caruso's free homebrew) runs to its title, 60 fps, CPU 6%, no crash lines; the smoke test's kmsgrab frame is black for this core, RetroArch's own screenshot has the picture |
| mupen64plus-core | follows its branch | nothing to do | |
| Dolphin | b2c2c21 -> a33da04 (master of 2026-12-14) | 79 commits: an ARM64 JIT fix (fctiwx NaN), the JIT register cache reworked, evdev with poll(), NetPlay/BBA bounds checks. Master dropped the ALSA and PulseAudio backends: the recipe turns cubeb on (its ALSA backend; cubeb comes by FetchContent at configure, so the build needs the network there), `Dolphin.ini` says `Backend = Cubeb`, `dolphin.sh` rewrites a user's `ALSA`. Our four patches apply as they are; a new profile (same three games) | both with sound, after a warm-up (`oe/smg2/dmp-series.sh`, `oe/dpgo/check-m.sh`): Galaxy 2 25.80 fps against 25.93, Soulcalibur II (SyncGPU) 27.97 against 27.70, Metroid Prime 27.3 against 27.2, the ND Demo 50.2 / 50.1 against 50.1 / 50.0; the same CPU; a clean exit on SIGTERM, no GPU faults. (A first build without cubeb was silent, and looked 4% faster in Soulcalibur II for it) |

Readahead (cino893's christianhaitian/dArkOS#38): 512 KB in place of 128 on the cards and
the eMMC (`scripts/rk3562/60-darkos-readahead.rules`, the owner, 2026-12-17). On the console
(`oe/readahead-ab.sh`, three rounds alternating, the page cache dropped before each): 2 KB
reads one after another, as emulators read disc sectors, 81 MB/s against 65; 1 MB reads 83
against 83; 64 KB every 4 MB 12.1 against 12.1.

Not taken (built and measured, 2026-12-17):

| Core | Against | Result |
|---|---|---|
| arqN64 1.8.1 (d8cd35e; armN64 renamed) | armN64 2c1889c, the image's | the renderer draws through Arqulators' gfx now. Its picture in RetroArch's gl driver was noise around a corner: gfx's GL forget leaves the scissor test on, and RetroArch 1.22's `gl2_frame` doesn't turn it off (its master does, 25a1ee8); our 0003 hands every frame over with it off, and the picture is whole. Even so it is slower: Zelda 46.5 fps (58.3), AeroGauge 42.3 (59.9), Air Boarder 43.5 (50.4) with its new Edge Coverage on, the default; 56.5, 55.9, 45.2 with it off. The owner: armN64 stays. The recipe and the three patches are kept in `~/rg52/sess19/oe/arqn64-parked` |
| arqPSX 1.2.1 (ebd76f3) | SwanStation (bound over it), PCSX-ReARMed 32-bit | Double Dragon 60 / 60 fps, CPU 10-11% against 11-12%; Final Fantasy IX 59.5 against 60.07, CPU 16% against 14-15%; Hover Racing (PAL) ran at 56 (50 the first 5 s, then 59) against 50.5: not the PAL speed. PCSX-ReARMed: 60 / 50 at 6-10% |
| arqSAT 1.0 (f41cfd4), open BIOS | YabaSanshiro libretro (bound over it), YabaSanshiro standalone | Bulk Slash 43-44 fps, one thread at 100%, against 49.9 (libretro) and 60 at 25% (standalone); Resident Evil (Europe) 49.3-49.7 against 56.2-56.5 (libretro) and 60 (standalone) |

ARMSX2 3.0.3 (3df0d59, 2026-12-10; `build_pcsx2sa.sh`): our series ported (`oe/armsx2-303/patches-new`):
0001 and 0004 dropped (upstream keeps the game behind the pause menu now, and its new
thread placement puts the limiter to sleep at full speed), 0007's settings entry moved,
the rest as they were; new 0009: 3.0.3 aborted at every exit by SIGTERM ("terminate
called without an active exception": the SDL frontend left a Stopping VM as it was, and
the placement's sampler thread was still joinable at exit), so the frontend shuts the VM
down now; found with a SIGABRT handler preloaded (`oe/armsx2-303/abrt`). On malisx2
0.7.1 (3.0.3 draws runs of rows through its vkCmdDrawRunARMSX2) with a profile retrained
on it, the owner's settings, 3 rounds after a warm-up against 2.9.5 on the same driver
(`oe/armsx2-night303.sh`): God of War 48.4 vsyncs a second against 38.8 (+25%), Jak
27.9 against 25.1 (+11%), the same picture, no GPU faults (on the title screens:
the stand loaded no state, A293_STATE where the launcher reads A293_ARGS, found by the
armsx2 session on 2026-12-20; its count in game over the same emulated frames has
Jak 4.2% below 2.9.5: "For 1.15"). 3.0.3 places the VU1, IOP
and GS threads per game itself (cache/placement); the old on/off keys of a user's
PCSX2.ini are deleted at its first start (Auto), the template has no vuThread now.
PPSSPP 2.0 needs SDL3; the owner (2026-12-17): port SDL3 itself, with our SDL2 patches,
after the current work (below, "SDL3 itself").

## For 1.13 (the owner, 2026-11-22: not into the 1.12 build, which was released that day; released 2026-11-27)

**Released as 1.13 on 2026-11-27**: build 20261127135106, from 1d3f6b2 (tag
v1.13), rk3566_core_builds 9190410, with both rounds of upstream updates
(below). Two test builds came first (20261125202936 and 20261126070706, not
released). What was checked on the release build: docs/README.md, "Checked
for 1.13". Still open from this list: the card check in Tools and the
PortMaster chmod fallback; the CRT shader and Galaxy 2 EFB items are findings,
not work.

* **NPU UPSCALE for the 3DS, the PSP, PS1 and the 16-bit consoles** (the owner, 2026-11-23: into 1.13,
  both systems, off by default). **In master** and checked on the owner's
  console (KNOWN-ISSUES.md, "NPU UPSCALE"); both systems on space-to-depth
  models of dArkOS's own (the 3DS 8.3 ms at 600 MHz instead of ESPCN's
  13.6, the PSP 7.65 instead of ESPCN's 15.1 at 800). On battery it costs
  about 0.75 W and 8 C for the 3DS, 0.45 W and 8 C for the PSP
  (KNOWN-ISSUES; about half of it is the NPU itself, a two-pass bicubic
  shader costs 0.45 W). Still open: nothing to try on revision A (its
  firmware's dtb describes the NPU's rail as revision B's does).
  PS1 too (the owner, 2026-11-24: of the GLES emulators, PS1 only):
  pcsx_rearmed in the 32-bit RetroArch, through `libnpusr_gles.so`
  (`npusr-gles/`), and the same day DuckStation and SwanStation in the
  64-bit ones, the release and retroarch-next (the owner asked), with the
  library built for aarch64. In
  master, checked on the console as ES starts it (KNOWN-ISSUES); the option
  in ES's menu for PlayStation and the builds in the image's own chroots
  (Arkbuild32's gcc 12, Arkbuild's) come with the next test image.
  pcsx_rearmed gets RetroArch's square pixels too since 2026-11-24, so all its
  256/320/368 x 224/240 frames are enlarged (the owner: a little wider than
  4:3 is fine). The same day the 16-bit consoles (Mega Drive, Sega CD, 32X,
  SNES, NES, PC Engine, Neo Geo, with a new 304x224 model for Neo Geo), in
  master and checked on the console as ES starts them (KNOWN-ISSUES, "The
  16-bit consoles"); the ES option for those systems comes with the next
  test image's ES too. Not tried: Geolith and NeoCD (no game for them on the
  card), Sega CD and the CD PC Engines in a game.
  On a TV over HDMI too since 2026-11-25 (the owner asked; KNOWN-ISSUES, "On
  a TV"): the gl cores' x3 stretched to RetroArch's x4, the layer on a
  landscape display, its resample as a decode pass. The AI-SR session's
  better x3 (all sizes) in master since 2026-11-25 with its licence notes
  (npusr/NOTICE, item 5); the same day the picture fills the TV (`:fit`, any
  TV size; KNOWN-ISSUES, "The whole screen"), so its x4 for Azahar stays in
  the sources only. Open: Azahar filling the TV runs hot (85%, 78 C, the
  Mali's clock down to 700 MHz). The same day the AI-SR session made the
  layer's passes cheaper (KNOWN-ISSUES, "Cheaper passes"; the decode draws
  now): on the panel the PSP fitted 57-58% -> 40%, offscreen the 3DS fitted
  to a 1080p TV 8.4 -> 6.6 ms a frame; and the GLES library's compose (Mega
  Drive 23% -> 19%, PS1 23% -> 20%). To run on the TV when the cable is in,
  with `DARKOS_VK_ROTATE=270` and the cells models (neither run yet). Further:
  an x4.5 network (400x240 to 1800x1080, no resample), or a 1280x720 output
  the display scales (the AI-SR session's idea, the owner's call); a TV below
  1080p for real. On the panel (HDMI out, the same day, the new x3): Mega
  Drive 60 fps (Mali 17%), PS1 pcsx_rearmed 60 (23%), Azahar 60 once its
  shaders were built, the PSP fitted through the decode pass 60 (57%,
  1271x720; 40% with the cheaper passes).
  On 2026-11-25 ~07:20 MSK the console, left on the TV, was found with a black
  panel after the HDMI cable was pulled: not on the network, the power key lit
  the LED, a long press switched it off. The journal is not kept across boots,
  so the cause is not known (asleep when the cable went? hdmi-hotplug.sh
  switching back to the panel?). Try it again on purpose.
  On 2026-11-25 ~23:55 MSK (the AI-SR session) a cable put in while the
  console was in deep suspend was not seen after the wake: HDMI-A-1 stayed
  "disconnected", and dmesg after "PM: suspend exit" had no HDMI line. No
  hotplug re-probe on resume; a reboot brought the TV up. The pulled cable
  above may be the same thing the other way round. To look at: a re-probe
  from the wake hook (the connector's `status` file takes `detect`), then
  hdmi-hotplug.sh as for a real hotplug. It needs someone at the cable.
  On 2026-11-26 the cable stayed in through 22 deep suspends (sleep tests,
  ES's menu on the TV): the connector went on saying "connected", as nothing
  probed it. When ES was then stopped (a test starting a game), the hotplug
  event that came as the CRTC went off probed it "disconnected",
  hdmi-hotplug.sh moved the picture to the panel, and `detect` on the status
  file found nothing either; a reboot brought the TV back. So after a deep
  suspend the TV is not found at all, cable in or not, until a reboot (the
  rk628 bridge's hot-plug detection after the wake?); a re-probe from the
  wake hook alone would not help. **Found and fixed for 1.17**: the chip
  does not keep its registers over a deep sleep (KNOWN-ISSUES.md, "HDMI: a
  pulled cable left the panel dark, and no TV after a sleep").
  Once in 30 stops on 2026-11-25 (the AI-SR session's runs) RetroArch with
  Azahar, paused, under the layer before cf25a84, did not end on SIGTERM:
  systemd killed it after 90 s; ES came back, no NPU timeout, nothing left
  behind. Not seen with the new layer (10 stops). Watch for it.

* **RetroArch's slang shaders in the image** (the owner, 2026-11-24: so that
  no one has to fetch them for Vulkan). The change to `build_retroarch.sh` is
  written (slang-shaders in `~/.config/retroarch/shaders/shaders_slang`, 84
  MB, read by both 64-bit RetroArchs; the GLSL clones' `.git`, 24 MB each,
  dropped; `slang-shaders` in `tools/upstream/components.json`), not in master:
  the multi-pass presets sized from the source (xBR-lv3, ScaleFX, ArtCNN)
  crashed RetroArch at the start with SwanStation and with Azahar; the owner
  chose to fix that first: retroarch-patch-0027 in master, checked on the
  console (KNOWN-ISSUES.md, "RetroArch's shaders on the Mali-G52"). They run
  now, but at 2.6-25 fps where nearest keeps 60. The pack itself in master
  since 2026-11-25 (the owner: fix and ship); to be checked in the next test
  image (the menu lists them, a preset loads). Also open: the GLSL
  `xbr-lv2` and `xbr-lv2-3d` do not compile on Mali (their `delta`,
  `delta_l` and `delta_u` made `const` would do: `XBR_SCALE` is a `#define`).

* **Dolphin: a Wiimote on the console's pad by default.** The image ships
  `dolphin/Config/WiimoteNew.ini` empty, so Wii games start and take no input.
  Wii games already show under GameCube in ES (the system takes `.wbfs`,
  `.rvz`, `.wad`, `.iso`; `/roms/wii` is no system). The mapping in use on the
  owner's console since 2026-11-22 (an emulated Wiimote with a Nunchuk, device
  `evdev/0/rk3562-joystick`): A = Wii A, R1 = Wii B, B = shake, X/Y = 1/2,
  Select/Start = -/+, the d-pad, the left stick and L1/L2 (axis 2+) the
  Nunchuk's stick and C/Z, the right stick the pointer; Home unmapped (ogage
  toggles Bluetooth on it). **In master**: `dolphin/configs/rk3562/WiimoteNew.ini`,
  copied by `build_dolphinsa.sh` as `GCPadNew.ini` is (an OTA replaces a
  user's empty file, keeps one the user set up). Select is also the hotkey of
  patch 008 (Select+Start quits), so Select and Start reach a Wii game as - and
  + too.

* **Dolphin: Soulcalibur II hangs in dual core** (the owner, 2026-11-22, the
  USA demo DRSEAF): "GFX FIFO: Unknown Opcode (0xff ...)", "the emulated GPU
  desyncing with the emulated CPU", then the CPU and video threads stop (the
  journal of the ES launch). From boot with no input it hung within 90 s in 3
  of 3 runs (once with no FIFO line); with `SyncGPU = True` 3 of 3 ran, the
  attract fight at 26-28 fps. SyncGPU for every game costs 11% in Super Mario
  Galaxy 2 (24.5 -> 21.6), so per game: on the owner's console since
  2026-11-22 as `~/.local/share/dolphin-emu/GameSettings/DRSEAF.ini`. **In
  master**: `GRS.ini` and `DRS.ini` (`[Core] SyncGPU = True`) into the image's
  Sys/GameSettings (upstream has only GRSPAF.ini, with cheats); KNOWN-ISSUES.md,
  "Dolphin: Soulcalibur II hung".

* **Dolphin with clang and PGO** (the owner asked, 2026-11-22). Built in the
  test chroot with the xtool tree's clang 19, the recipe's CMake options,
  ThinLTO (`-fuse-ld=lld` in the compile flags too, or CMake's IPO check
  fails on bfd ld without LLVMgold and the build goes without LTO); profile
  from the instrumented build playing Super Mario Galaxy 2 and Metroid Prime
  from the owner's savestates and the ND Demo from boot, 150 s each
  (`~/rg52/sess19/oe/dpgo/`: build.sh, train.sh, merge.sh;
  `dolphin.profdata`, 28473 functions). Galaxy 2 from its savestate, 2
  rounds: the image's gcc 24.1, clang 25.2 (+4.4%), clang+PGO 26.1 (+8.3%),
  with `-mcpu=cortex-a53` 26.15 (nothing more). On a game not trained, the
  Soulcalibur II demo's attract fight (SyncGPU on): gcc 27.6, clang 27.1,
  clang+PGO 27.7 - level, within that scene's spread. Libmali stays: malisx2
  ran Galaxy 2 at 19.4 against 24.0. **Taken (the owner, 2026-11-22).** The
  profile was trained again from a build in the recipe's own tree and build
  dir (`/home/ark/rk3562_core_builds/dolphin`, where the image build compiles
  it: the profile names file-local functions by their source's path):
  `rk3562_core_builds/pgo/dolphin-b2c2c21-20261122.profdata.gz`. Built from
  it, Galaxy 2, 2 rounds: gcc 25.60 / 25.25, the first profile 26.40 / 26.50,
  this one 26.50 / 26.50 (+4%; the gcc build ran faster than in the morning's
  series, the profiled ones the same); Soulcalibur II (SyncGPU): gcc 27.00 /
  27.15, this one 28.35 / 27.05. The recipe (`dolphinsa.sh`) takes
  CLANG_CC/CLANG_CXX, as azahar.sh does, and `build_dolphinsa.sh` hands in the
  xtool's amd64 clang (natively, not under qemu); the profile is part of the
  recipe's cache key. Its own scripts: `~/rg52/sess19/oe/dpgo/` (build.sh,
  train.sh, merge.sh, cbx.sh = cb.sh with the xtool, as the image build).

* **A card check in Tools** (an idea of the owner's for later, 2026-11-22, after
  the PortMaster report below). A dialog tool like the Wi-Fi one that:
  - shows how each partition is mounted and flags a read-only one (`/`,
    `/boot`, `/roms`; `findmnt -no OPTIONS`);
  - looks for read/write errors since boot: `dmesg` and the journal for
    `mmcblk1` errors, `I/O error`, `EXT4-fs error`, "Remounting filesystem
    read-only", exFAT/FAT and btrfs errors, plus `btrfs device stats /`;
  - checks the file systems: the root btrfs with `btrfs scrub` (mounted;
    it repairs what its duplicated metadata allows), `/boot` (FAT) with
    `fsck.fat` after a short umount, the roms partition after ES is stopped
    and it is unmounted (`fsck.exfat` or `e2fsck`); a mounted ext4/exFAT
    cannot be checked;
  - repairs simple errors only on dArkOS's own partitions and with a
    confirmation; on the dual-boot card the roms partition is GammaOS's
    userdata (`mmcblk1p9`, ext4): check only, never repair it from here;
  - writes a report to the roms partition (e.g. `logs/card-check-<date>.txt`)
    for a user to send. Maybe a short write test as well (fake or worn cards).

* **PortMaster's folder writable again at boot** (the owner, 2026-11-22). A
  user who updated 1.9 -> 1.12: PortMaster updated itself (2026.06.23 ->
  2026.11.17, "and reset"), then after picking a dark colour scheme it quits
  after its splash on every start; reinstalling from Tools does not help; he
  had "no rights" to delete `config/config.json`. The pugwash.txt he sent was
  old (2026-11-14, dArkOS 1.9, PortMaster 2026.06.23): nothing logged since. Not
  reproduced on the owner's console (2026.11.17, all three colour schemes of
  the default theme start). What permissions do: PortMaster's GUI runs as root
  (`$ESUDO ./pugwash`), so they cannot crash it; but its self-update writes as
  root, and on an ext4 roms partition outside the dual-boot card's Android one
  (which gives `root:media_rw` 2777/777 through its setgid and ACLs) new files
  would be `root:root` 644/755: ark cannot delete them over MTP (umtprd runs as
  ark) or from a file manager, and the launcher, which truncates `log.txt` as
  ark without sudo, silently stops logging. To do: `portmaster-e2big.sh --boot`
  also runs `chmod -R a+rwX` on the PortMaster folder (write bits only; owner
  and group untouched for the dual-boot card). Advice given meanwhile: rename
  `config/config.json`; if that is not enough, rename the whole PortMaster
  folder and install it again from Tools; send fresh log.txt and pugwash.txt.
  **The owner's main hypothesis: the user's SD card is failing.** A card that
  throws write errors gets its partition remounted read-only, which explains
  every symptom at once: "no rights" to delete, a log that stopped on
  2026-11-14 (nothing can be written, not even pugwash.txt), a self-update and
  a scheme change cut off half-written (the GUI then dies on the broken files),
  and a reinstall that changes nothing. Advice: copy any file onto the console
  (network or MTP); if nothing can be written, save the data from a PC first,
  check the card (chkdsk on an exFAT roms partition, H2testw or f3 for its real
  size and errors) and move to a new one. The chmod item above stays as a
  fallback for the case where the card proves fine.

* **What a CRT shader costs** (the owner asked whether the NPU could take such
  post-processing off the GPU, 2026-11-22). Dolphin, Galaxy 2 from the owner's
  savestate, 2 rounds: none 25.90 / 25.60, crt_pi 25.65 / 25.70,
  crt_lottes_fast 25.60 / 25.75 - nothing (the game waits on the CPU).
  RetroArch's gl driver, armN64, Air Boarder 64 (50 fps is its full speed): none
  50.40 / 50.30, crt-pi 50.30 / 50.25, crt-easymode 40.00 / 40.00 (-20%),
  crt-geom 17.50 / 17.50 (-65%; its curvature and the multi-tap sampling per
  screen pixel, which suit the NPU badly). So the light presets cost nothing and
  the heavy ones are not NPU work: not pursued; a tip for the notes instead
  (crt-pi / crt-lottes-fast on heavy systems). Until 1.13 the Vulkan driver had no CRT
  shaders here at all (only shaders_glsl), so 3DS (Azahar on Vulkan) could not
  use RetroArch's; 1.13 ships the slang ones (above). Scripts: `~/rg52/sess19/oe/crt/`.

* **Super Mario Galaxy 2: EFB access from the CPU costs 20-25%, and the
  star pointer needs it.** From the owner's savestate: 24.0 -> 30.0 fps with
  `EFBAccessEnable = False` over the game's own ini (its SB4.ini turns it on;
  30.2 unthrottled, so not a cap). But then the pointer only moves: hovering
  it over falling star bits no longer collects them (the owner, with and
  without, 2026-11-22). Not taken. The tile size (256, 1024) does not help,
  the emulated CPU at 75%/50% gives +2%, no arbitrary mipmap detection
  nothing. OpenGL is not an option here (the nogui DRM platform has Vulkan
  only, patch 006).

## Shipped in v09162026

All of it is on the device and released, so it is history rather than a list to
work through: the boot logo from both halves, `Playback Path = SPK` by default,
zram on lzo-rle with the eMMC partition as a second tier, stripped modules,
Cortex-A53 flags for everything that rebuilt, Kodi, Yabasanshiro, freej2me-plus,
our own U-Boot, and the component audit that runs at the end of every build.

The kernel changes that landed after the build finished — the RK628 bridge
fix, the hang detectors, the bootloader log — were rebuilt and written into the
released image by hand rather than left waiting.

## Shipped in v09292026

Everything the previous list was waiting on, plus what was found while building
it. Confirmed on the device.

* **flycast and fake-08 are optimised now** — they had been built at `-O0` and
  `-g`. PPSSPP's `flags.make` was read out of the running build to prove the
  flags arrive, and the cache key change meant it rebuilt from source rather
  than restoring the artifact made under the old flags.
* **`perfmax` sets the GPU governor**, which it never did on this SoC — it was
  writing to the RK3566 node, so every game ran on `simple_ondemand`.
* **BlueZ accepts HID from unbonded devices**, which is most legacy Bluetooth
  gamepads. It was in the released image by hand; now it is in the build.
* **The Bluetooth driver no longer frees every failed packet twice.**
  `bt_sdio_recv()` in aic8800 called `kfree_skb()` after `hci_recv_frame()`
  had already freed it — 150 to 200 double frees per shutdown with Bluetooth
  on, a corrupted slab, and a panic somewhere unrelated a moment later. See
  KNOWN-ISSUES.
* **The two GPU drivers that cannot bind here are gone**, and so is the
  debugging the device never reads: `Image` is 6.0 MB smaller. See
  PERFORMANCE and HARDWARE.
* **OP-TEE is off on both sides** — driver and bootloader — which returns the
  2 MiB SHM window. See HARDWARE. (v10052026 went back to the stock BL32
  v1.07, whose region is 2 MiB larger.)
* **RetroArch gets its cores even when GitHub says 429.** 269 cores
  downloaded, 8 of them only after a retry; plain `wget -t` counts network
  failures and treats an HTTP error as a final answer, so those 8 used to go
  missing silently.
* **A workaround for the revision A black screen**, added to the assets on
  2026-10-03: `panel-kick` re-initialises the display before EmulationStation,
  letting the DSI host and its PHY runtime-suspend first. The mechanism was
  found on revision B; confirmed working on a revision A unit by its owner.
  KNOWN-ISSUES has the evidence.

## 1.7 rebuilt with malisx2 083892f (2026-11-06, released the same day)

- malisx2 083892f (Mesa a63666c: a spilled phi takes its sources' slot, so
  the edges lose their slot-to-slot copies, and a shader spilled in SSA is
  compiled again with 12 registers to spare, not 8, when LCRA has to spill)
  with a profile trained on it (`malisx2-20261106.profdata.gz`), handed over
  by the malisx2 session. The owner: try it in the emulators that use it and
  make a test package if it is not worse. On the console over 1.7, its
  library against 1.7's (bde09ad) by DARKOS_VULKAN, a warm-up and three
  rounds in alternation, each build with its own Azahar and ARMSX2 pipeline
  caches (the two have different cache IDs, so taking turns on one cache
  would make every run compile cold):
  - Luigi's Mansion 2 from the malisx2 session's savestate 12.42 / 12.44 /
    12.46 against 13.04 / 13.03 / 13.04 (+5%); Castlevania 59.5 / 60.0 /
    59.5 against 59.1 / 59.6 / 59.2 (60 at most; the new one's first 5 s at
    55 against 57, compiling); ND Demo 47.0-47.1 against 46.9-47.5; God of
    War from the owner's save 26.3 / 26.7 / 26.3 against 26.6 / 26.3 / 26.6;
    Jak and Daxter 46.3 / 45.7 / 42.9 against 46.8 / 46.9 / 46.2 (the
    scene's 26-28 stretch in 1.7's third). The pictures the same, no GPU
    faults.
  - The recipe's build (28736883...; the malisx2 session's own was 83f8fddd,
    not the same bytes, as before) in a package 1.7 -> 1.7 (BUILD_ID
    20261106052439, 2.7 MiB: the library and darkos-release), installed from
    /roms/update, rc 0, up in 21.6 s. Castlevania 59.7, Luigi's Mansion 2
    13.03, ND Demo 47.4, God of War 26.5, Jak 45.7 (the 26-28 stretch at the
    end), the pictures right.
  - The test image is a copy of 1.7's with the library and BUILD_ID changed.
    Its btrfs got a new fsid (`btrfstune -u`): make-ota mounts both images,
    and btrfs refuses a second one with the same fsid ("File exists"). The
    boot and fstab name /dev/mmcblk1p4, not the UUID.
- The owner then: rebuild 1.7 with it. The image, BUILD_ID 20261106083357
  (BUILD_DATE 11062026), built in 114 min with malisx2 from the package
  cache (the recipe's build above, 28736883...). Against the first 1.7
  (20261105212915) 12 files differ: the library; mupen64plus standalone's
  core, rsp-hle, Rice and Glide64mk2, which build upstream's master (of
  2026-11-06: bounds checks in the video plugins, Rice's texture cache
  bounded, Game Boy cartridges mirrored and the MBC3 clock started for the
  Transfer Pak, HVQM's chroma step); and the kernel, uInitrd, gl4es,
  darkos-release, .VERSION, the boot title and root's crontab, which differ
  in the build's date and time only (the kernel in 38 bytes, gl4es in 26).
  - On the console, from the test 1.7 by its package (22 MiB, 11 files)
    from /roms/update: rc 0, up in 21.5 s, no failed units. Zelda Ocarina
    of Time's title in mupen64plus standalone as ES starts it, before and
    after: Rice 20.0 / 20.0, Glide64mk2 20.0 / 19.9, GlideN64 53.4 / 59.5
    (the first run compiled its shaders), the same picture.
  - Packages to it: 1.6, 1.5, 1.4, 1.3.1, 1.3, 1.2 and 1.1 -> 1.7 (42, 45,
    58, 204, 212, 261 and 269 MiB), and for testers the first and the test
    1.7 -> 1.7 (24 and 22 MiB, not in the feed).

## Seen while checking 1.8 (2026-11-08, not new in 1.8)

- **Azahar sometimes crashes when stopped by SIGTERM.** Castlevania ended by
  `systemctl stop` (as the test scripts end a game) prints dynarmic's
  "Unhandled SIGSEGV at pc ..." about one stop in two, under 1.7's retroarch
  as under 1.8's (bound from the OTA snapshot); azahar_libretro.so is the same
  file in both. Not seen while playing; whether a quit from RetroArch's menu
  does it too is not known yet. 2026-11-09: the stack is the System's
  destructor at exit() reaching Core::Timing::UnscheduleEvent after timing is
  gone (KNOWN-ISSUES.md, the Azahar section); upstream has it too, and the
  owner: wait for their fix, not ours.
- **Azahar on GLES** works with four patches, at about 26 fps where Vulkan
  holds 60 (Mario 3D Land, 1x): not taken (the owner, 2026-11-09), kept on
  rk3566_core_builds' branch `parked/azahar-gles` (KNOWN-ISSUES.md).

## Upstream updates for 1.13, second round (2026-11-26/27, the owner: all of them, the deferred too; released 2026-11-27)

The owner's answer of 2026-11-26: every upstream update into 1.13, the heavy
ones still measured on the console and taken if nothing gets slower. Then
"OpenBOR и openMSX тогда не обновляем" (OpenBOR's 2022 pin is for 3.x paks,
openMSX 20+ wants OpenGL 2.1). Builds in the test chroot one at a time
(`~/rg52/sess19/oe/queue113b.sh`, caches dropped meanwhile; GitHub's HTTP/2
kept breaking big clones that day: `http.version HTTP/1.1`), A/B on the test
card (1.13 test build 20261126070706). Commits: rk3566_core_builds 7ccad31,
this repository's `build_retroarch.sh`.

Taken:
- **armGBA a250366** (main after v2.0): 60 fps, the same CPU.
- **armN64 2c1889c** (licence headers only).
- **GameTank 6ac0c0a** (audio pop fixes): `gametank-patch-002` rewritten for
  the line that now includes `src/compat.h`. Built; no GameTank ROM on the
  test card, so not run.
- **retroarch-next 25a1ee8**: six systems (GBA, SNES, Mega Drive, FBNeo,
  PS1, GBC) at 60 fps, the same CPU, no crash, core options unchanged.
- **RetroArch prebuilt cores e7d06c0** (rg503): pcsx_rearmed 0f544ce, 60 fps.
  parallel_n64 and yabasanshiro stay at 996dfd5's builds (`OLD_CORES_REF`):
  yabasanshiro's 8a5b78e has 21 LSE atomics (ARMv8.1, "Illegal instruction"
  on the A53; rg503 is a Cortex-A55). Check every new rg503 core for LSE
  (`aarch64-linux-gnu-objdump -d`, ldadd/cas/swp) before taking it.
- **SDL2 2.32.11** (release-2.32.x 2e5b9a8): `sdl2.sh` `extension="3200.11"`
  (else build_sdl2.sh's libSDL2.so link dangles), patch 0009 dropped
  (upstream 21ac66c8b). 22 runs as at 2.32.10, no crash.
- **Azahar 2127.0.1**: the series rebased with git (each patch a commit on
  2126.2, `git rebase --onto`), 000's 37 conflicts resolved by hand: 2127's
  MSAA beside GammaOS's render pass slots and deferred clears, its min/max
  blend emulation inside GammaOS's ResolveBlend, its framebuffer address
  checks beside GammaOS's GPU worker, its PositionOutput before GammaOS's
  vertex depth. 010 and 021-026 dropped (in 2127). New 035: 000's code on
  2127's API where the merge showed no conflict (it failed to compile). The
  2126.2 profile. Warm (the second run: 2127 changes the shader cache's key,
  so every game compiles its shaders once more): Castlevania 59.1 fps against
  59.1-59.3, Luigi's Mansion 59.9 against 59.7, Super Mario 3D Land and Sonic
  Generations 60 with both. 3D Land's main thread took 37-38% against 34%,
  its GPU thread 14% against 11%; the other three the same. 2026-11-27 (the
  owner's word): a profile trained on 2127,
  `pgo/azahar-nano-2127-20261127.profdata.gz` (3D Land, Castlevania, Luigi's
  Mansion, Sonic Generations, 150 s each from boot with an instrumented build
  in the recipe's path, merged with 2126's at the same total count; the crash
  on exit still leaves the profile written). Against 2126's profile on the
  same core, both warm: the same fps, the main thread 37 against 38% (3D
  Land), 36-37 against 38% (Luigi's Mansion), the GPU thread 10-13 against
  11-14% (Sonic Generations 10-11 against 14). Taken.

Not taken:
- **Dolphin 44a1e00** (21 commits after b2c2c21: JitArm64 fctiwx NaN, SDL
  hotplug, SPSCQueue): built with b2c2c21's profile, the Soulcalibur II demo
  (SyncGPU) 26.98 fps against 27.84 over four runs each, Galaxy 2 26.40
  against 26.55. 2026-11-27 (the owner's word): with a profile of its own,
  trained as b2c2c21's (Galaxy 2, Metroid Prime, the ND Demo, 150 s each; the
  instrumented build ran them at the speed b2c2c21's did), three rounds:
  Galaxy 2 26.42 against 26.43, Soulcalibur II 26.98 against 27.22. 44a1e00
  ran as fast as with b2c2c21's profile, so the profile was not what cost.
  Not taken; the profile is `~/rg52/sess19/oe/dpgo/dolphin-44a1e00-20261127.profdata.gz`
  (sha256 67e59bb9...), the recipe `~/rg52/sess19/oe/up113b/dolphinsa.sh.44a1e00`.
- **ARMSX2 2.9.7** (d4fe08fae, 339 commits; 0001 upstream): trained (Jak, God
  of War, Burnout 3) and merged with the 2.9.5 profile as before; three rounds
  against 2.9.5's build: Jak 28.8-29.2 vsync/s against 34.95-35.2 (the GS
  thread 92% against 82%), God of War at full speed with both. 2.9.7's
  hardware renderer queues draws as rows for the Vulkan driver's run entry
  (`gs-draw-rows`); here the GS thread pays for it.
- **OpenBOR, openMSX**: the owner.

## Upstream updates for 1.13 (2026-11-25, the owner: the light ones and armN64; released 2026-11-27)

The check of 2026-11-25 (`report-20261125-1550.txt`). Each built in the test
chroot (`cb.sh`) and tried on the owner's dual-boot card (1.12 with the hand
installs of 2026-11-23/25), the new binary bound over the one there for its
run against it, each run after the SoC cooled below 62 C
(`~/rg52/sess19/oe/ab-core.sh`):

**armGBA: df6b263 (v1.8.1) -> fad6c4b (v2.0)**, 50 commits: the recompiler
reuses the code a game copies back into RAM, a CPU Emulation option
(recompiler or interpreter), interrupt and fetch timing fixes, HD affine
backgrounds, Threaded Video off by default again. Apotris: 60.00 fps with
both, the CPU 8% of the four cores with both. RetroArch writes the new sound
channel options into retroarch-core-options.cfg at the first run.

**DSperate: 3a2bcd2 (v3.5.0) -> 70af4fc (v4.0.2)**, 122 commits: saves, states
and the config written safely, NAND and DeSmuME `.dsv` saves, the DSi's sound
processor and cameras, accuracy fixes, faster DSi Menu launches, PGO profiles
refreshed. Nothing new linked, our patch applies, `dsperate.ini` as it was
after the run. Diddy Kong Racing DS: 59.93 -> 60.00 fps, the CPU 28% -> 25%
of the four cores (the main thread 47% -> 38%). A `.sav` it cannot read now
stops the launch instead of starting the game without it.

**armN64: 10141db (v1.4.1) -> 33680bc**, Quit Twice and Quit Hold in the
standalone app; the core built from it is byte for byte the one before.

**pcsx2_patches: b919d7f -> 1fd9810**, Haunted Mansion (SLUS-20681): 480p,
HUD and camera fixes; still 4719 patches.

Not taken now: ARMSX2 2.9.6, Azahar 2127.0.1, Dolphin master and RetroArch
next (heavy: to be measured first, and Azahar's patches and ARMSX2's profile
redone); OpenBOR, openMSX 22, SDL2's release-2.32.x branch and GameTank, as
before. mupen64plus_next and same_cdi follow their branches and come with the
build.

## Upstream updates for 1.12 (2026-11-21, the owner: take the light ones, armN64, zeebx, and the heavy ones if nothing gets worse; released 2026-11-22)

**Released as 1.12 on 2026-11-22**: build 20261122092638, from b86c72a (tag
v1.12), with the fixes of 2026-11-19/22 (KNOWN-ISSUES.md: Fix Audio with HDMI,
the Options tools on a TV, OpenEnroth, J2ME, chargers) and ARMSX2 2.9.5. A
first build of 2026-11-21 (20261121205810, before ARMSX2 2.9.5 and the charger
fix) was not released. What was checked on the release build:
docs/README.md, "Checked for 1.12".

The check of 2026-11-21 13:43 (`report-20261121-1343.txt`). Each built in the
test chroot (`cb.sh`) and tried on the owner's dual-boot card (1.11 with the
hand installs of 2026-11-19/21), the new binary bound over the image's for its
runs, old and new alternating, each run after the SoC cooled below 62 C
(`~/rg52/sess19/oe/ab-core.sh`):

**armGBA: a06ea8c (v1.8) -> df6b263 (v1.8.1)**, a timer interrupt fix. Apotris:
60.00 fps with both, the CPU 9% of the four cores against 8%.

**DSperate: 0688b41 -> 3a2bcd2 (v3.5.0)**, 17 commits: GPU 3D at 1x/2x/4x, the
RGA present removed, PGO profiles refreshed. Diddy Kong Racing DS: 59.87 fps
with both, the CPU 18% against 29% (the main thread 34% against 56-60%, each
2D engine 7% against 14%). **Its picture came out upside down**: the new KMS
sink turns the picture itself where SDL reports the panel turned, by 270
unless `DS_ROTATE` says otherwise (upstream ec5ba05, written for ArkOS's
rotate patch and not run on such a device). `nds.sh` sets `DS_ROTATE=90` on
the RG52 Mini's panel, not with a TV connected (a landscape mode, nothing to
turn); with it upright, 59.8 fps, 19%. Not tried on a TV.

**armN64: c5c1a4c (v1.3) -> 10141db (v1.4.1)**, 25 commits: the GL renderer on
Vulkan for Vulkan frontends, an HLE texture-rectangle fix. Our two patches
apply with offsets. RetroArch's gl driver, as the image has it: Zelda's title
59.73 -> 59.80, AeroGauge 60.00 -> 60.00, Air Boarder 50.33 -> 50.40, the same
CPU, the 3D drawn.

**zeebx: v0.5.1 -> v0.6.0.** Upstream translated the libretro frontend and the
core from Portuguese to English (b4f71a8), and neither of our patches applied.
Both are ported to the new names with the logic unchanged (0001: the CPU's
frame blitted into the frontend's framebuffer on the GPU path; 0002: row-wise
transforms and media polling every half millisecond). Upstream has not fixed
the black 2D frames itself: in GPU mode it still delivers only the sentinel.
Action Hero 3D: 22.73/22.87 fps against 22.67/23.00, the opening's 2D layers
drawn over the 3D.

**Dolphin: db2afcb -> b2c2c21** (master, 97 commits: the JIT's icache
invalidated only on dcbf, interpreter carry fixes, AX surround, faster EFB/XFB
clears). The ND Demo: 50.27/49.40 fps against 50.33/50.20, the same picture.

**retroarch-next: 62eeee4 -> 4c5d1de** (master of 2026-11-21). The twelve
patches apply with offsets. GBA, SNES, Mega Drive, FBNeo, PS1 and GBC at 60
fps with both, the same CPU and pictures.

**ARMSX2: 2.9.2 (ba68927) -> 2.9.5 (378e6bc)**, with a profile of its own
(the owner, 2026-11-21: retrain and compare again). Our patch 0003 (the GS
clear's prefetch) did not apply, as upstream rewrote those loops with one BIF
and an unroll; ported, the run calling upstream's KeepMaskedBits, so each word
written is upstream's. The other patches apply as they are; every key of our
PCSX2.ini template is looked up as in 2.9.2 (the config changes: the GS device
reopened with the vsync mode asked for, smaller GIF buffers below 2 GiB of
RAM). With 2.9.2's profile it was 4-5% slower (Jak 32.45/32.05 against
32.85/34.20, God of War 46.20/46.33 against 47.33/50.00). The profile
(`pcsx2/pgo/armsx2-20261121.profdata.gz`): the instrumented build on the
console (the test kernel of the charger fix, the same otherwise), Jak 200 s
and God of War 120 s from the owner's savestates, Burnout 3 120 s from boot,
merged with 2.9.2's at equal totals (`~/rg52/sess19/oe/armsx2-train.sh`,
`armsx2-merge.sh`). Then 3 rounds, the order turned each round, in play:
God of War 51.20 / 51.07 / 51.20 against 46.53 / 50.60 / 50.40, Jak 33.25 /
34.05 / 34.35 against 33.05 / 33.75 / 33.50: ahead in all six pairs, +1.3% in
both without 2.9.2's first God of War run. No crash lines, no GPU fault.

**freej2me-plus**: rg503's core of 2026-11-17 (see KNOWN-ISSUES, J2ME), with
the J2ME fix of 581027a.

**Not taken:**
- GameTank after acc608a: only the compatibility header for an older glibc.
- christianhaitian's core builds since f24bc2a: azahar 034 is ours already;
  armn64.sh is his take of ours; the miniloong Vulkan menu patch and the HDMI
  audio retry (6bd22be) were dropped before; parallel-n64 with Vulkan
  (2235aef) is the rg503 build that draws no 3D here; freej2me-plus's patches
  follow the head the image does not build (the core comes from rg503's zips,
  the jar from build_retroarch.sh); its new rg503 core is taken alone (above).
- openMSX 22 and OpenBOR (not wanted), SDL2 2.32.x after 2.32.10 (no release).

## Upstream updates for 1.11 (2026-11-18, the owner: take the ones proposed; released 2026-11-19)

**Released as 1.11 on 2026-11-19**: build 20261118214530, from ee61fce (tag
v1.11), with the fixes of 2026-11-17/18 (KNOWN-ISSUES.md: Bluetooth gamepads,
the Ports' HIDE BUILT-IN GAMEPAD, CONFIGURE INPUT, PortMaster's screen size)
and malisx2 0.5.1. What was checked on the release build: docs/README.md,
"Checked for 1.11".

The check of 2026-11-18 22:13 (`report-20261118-2213.txt`). Taken, each built in
the test chroot and tried on the owner's dual-boot card (1.10 with the hand
installs of 2026-11-17/18), the new binary bound over the image's for its runs:

**armGBA: b1c4a69 (v1.5) -> a06ea8c (v1.8)**, 106 commits: core and recompiler
changes from ratherDashing's 3DS port (built with -fwrapv), states the same on 32
and 64 bits and with compiled code or stepping, a Video Threads option, frames
fast-forward will not show left undrawn, Device Motion for tilt and gyro
cartridges, Mega Duck games, Action Replay and GameShark cartridges. Apotris as
ES starts it: 60.00 fps, sound, no crash.

**armN64: 58e58ca -> c5c1a4c (v1.3)**, 88 commits: GL and RDP fixes, HLE clipping
and task timing, options that take effect while the game runs. Our patches
armn64-patch-0001 and 0002 apply with offsets; neither is upstream. On
RetroArch's gl driver as the image has it: Zelda's title 59.2 fps, AeroGauge
60.07, Air Boarder 50.33 (1.9's build: 59.8 / 60.1 / 50.3), pictures right (the
black wedge on two grabs is the grab catching a buffer the RGA is still writing:
1.10's core shows it too), no GPU fault.

**Opera: 595fd1d -> e01f1dc**, 4 commits (CHD hunks from the frontend's mapping,
libretro-common resynced). Loads and reports itself; no 3DO game on the card to
play.

**XRoar: 1.12.1 -> 1.13.1.** Dragon 32 started as ES starts it: 50.3 fps, sound,
no crash; the test file (a BASIC listing as text) shows the same picture on
1.12.1, so it says nothing of either.

**retroarch-next: a4d0a85 -> 62eeee4** (master of 2026-11-18, 418 commits:
mostly Vulkan recording, streaming and DLSS; KMS pacing on the CRTC's vblanks).
The twelve patches apply with offsets only. Against a4d0a85, each game as ES
starts it with the `retroarch-next` emulator: GBA, SNES, Mega Drive, FBNeo,
PS1 and GBC all at 60 fps with both, sound in all twelve runs, no crash lines,
the grabs the same pair by pair.

Not taken (the owner agreed): Dolphin master after db2afcb (no release; ARM64
JIT details and `dcbx` not clearing the icache would need an A/B), ARMSX2 2.9.5
(only if faster, with a profile retrained), SDL2's release-2.32.x after 2.32.10
(no release), GameTank (glibc compatibility; our patch 002 would stop applying),
retroarch-cores' rg503 zips (parallel_n64 f56f7a2 draws no 3D),
christianhaitian's RetroArch HDMI-audio patch 6bd22be (its retry counter is reset
on every pass of the loop; we carry 0026 for the same state). GammaOS's
azahar-nano after 8d68e5e was judged before (below).

## Upstream updates for 1.10 (released 2026-11-17)

**Released as 1.10 on 2026-11-17**: build 20261117053629, from 95f7803 (tag
v1.10). The build of 2026-11-15 (20261115080012, from 687d754) before it was
put on the owner's console by its package, but the owner held 1.10 back on
2026-11-16 for a bug with HDMI; fixed in master since, each checked on the
console (KNOWN-ISSUES.md): a 3DS game on the panel and ES in a corner of the
TV (c1268f5), Kodi on HDMI (a3a9fbd), the TV losing the picture once a minute
(44.1 kHz sound to the RK628, 95f7803). What was checked on the release
build: docs/README.md, "Checked for 1.10".


**retroarch-next: fab8d5f -> a4d0a85** (libretro/RetroArch master of
2026-11-12, 717 commits; the owner, 2026-11-12: update it for 1.10). The
twelve patches of `patches/retroarch-next/` apply with offsets only; built in
the test chroot (`cb.sh retroarch-next`, 17 minutes). On the owner's dual-boot
card (1.9) on 2026-11-13, the new binary bound over
`/opt/retroarch-next/bin/retroarch` for its runs, each game started as ES
does with the `retroarch-next` emulator, 25 s to settle and 15 s counted:

| Game (core) | fab8d5f | a4d0a85 |
|---|---|---|
| GBA, Goodboy Galaxy demo (mgba_rumble) | 60.00 fps, CPU 8% of the four cores | 60.00, 12% |
| SNES, 240p Test Suite (snes9x2010) | 60.07, 12% | 60.07, 9% |
| Mega Drive, Miniplanets (genesis_plus_gx) | 60.07, 11% | 60.07, 13% |
| FBNeo, sparkman | 60.00, 15% | 60.00, 13% |
| PS1, Double Dragon (DuckStation core) | 60.00, 10% | 60.00, 12% |
| GBC, Tobu Tobu Girl Deluxe (gambatte) | 60.00, 7% | 60.00, 6% |

Sound playing and no crash lines in all twelve runs; the screen grabs match
pair by pair (upright, same colours). The CPU figures are one run each and
differ by less than they vary between runs. RGUI on the new binary: Quick
Menu, the main menu with ArkOS, the battery, Reboot and Shutdown. Network
commands (patch 12), switched on for one run: the port on 127.0.0.1 only,
VERSION and GET_STATUS answered there and not from the network, QUIT twice
ends the game; the settings file came back unchanged but for the switch.
Not checked with this pin: HDMI, a 50 Hz game, the oga driver, Ozone and
Material UI (KNOWN-ISSUES.md, "RetroArch from master", has what 1.5 checked).

**malisx2: 86b16a8 -> 4636921** (our fork's main: upstream's main b5bc81a, 17 commits after 0.5.0,
merged by the malisx2 session; the owner, 2026-11-13: that session tests it
and decides, and the full build waits for its word). Taken on its word of
2026-11-15, with `malisx2/pgo/malisx2-20261113.profdata.gz`, which has to go
with the commit. Measured by that session on the console with its own
builds; the table is in KNOWN-ISSUES.md, "malisx2 with upstream's main after
0.5.0". The launchers are unchanged. Left for after the image build: its
library goes to the malisx2 session, which compares it with its own.

**malisx2: 4636921 -> eb79fed** (0.5.1, merged by the malisx2 session and
pushed with the owner's word, 2026-11-17), with
`malisx2/pgo/malisx2-20261117.profdata.gz`, which has to go with the commit.
The owner the same day: install it on the console and use it in the next
build. Installed by hand from the malisx2 session's build (pgouse-051,
sha256 72f0eb1b...; 1.10's library kept beside it as
`libvulkan_malisx2.so.1.10-4636921`). Measured by that session; KNOWN-ISSUES.md,
"malisx2 0.5.1". Left for the 1.11 build: its library goes to the malisx2
session to compare with pgouse-051. The 3DS and PSP menus and 2D pictures
(the 1555 formats): the owner saw no change on the console, 2026-11-17.

**GameTankEmulator pinned at acc608a** (2026-11-15): the recipe built
upstream's head, upstream moved the Makefile line our patch 002 edits, and
the first 1.10 build stopped there while reporting success (KNOWN-ISSUES.md,
"A full build stopped at GameTank"). To do: go through the "follow" rows of
`tools/upstream/components.json` (45 of them after the two pinned for 1.10),
find the ones the image builds from a branch's head, and pin each at the
commit its cache holds or 1.9 was built from: one with a patch of ours can
stop a build as GameTank did, and any of them can bring a binary nobody has
tried, as the prebuilt cores did. And port patch 002 to GameTank's head when
that emulator is next looked at.

**The prebuilt cores pinned at 996dfd5** (2026-11-15; christianhaitian's
retroarch-cores, branch rg503, was read at its head): the second 1.10 build
took a new 64-bit parallel_n64 that draws no 3D on the console
(KNOWN-ISSUES.md, "A prebuilt core nobody asked for"). To look at before the
pin moves: that core (f56f7a2, three times the size of 51aefbd) ran Zelda's
title and AeroGauge at a full 60 where the old one gives 20 and 30, drawing
only 2D; at `parallel-n64-gfxplugin = "auto"` it starts glN64 where the old
one starts Glide64. Try it with each plugin named: if one draws right at that
speed, the 64-bit core becomes worth offering first. The branch also has a
prebuilt armN64 (96ba6ad) since that day; ours is built from source.

## Upstream updates for 1.9 (2026-11-11, the owner: take the ones proposed, and look at christianhaitian's dArkOS; released 2026-11-12)

`tools/upstream/check.py` of 2026-11-11 before the next full build; no pull
request or issue open in our nine repos. Each one taken was built in the test
chroot and tried on the owner's dual-boot card (the second 1.9 test build),
bound over the installed file.

| Component | Taken | On the console |
|---|---|---|
| DSperate | ff08a3c -> main 0688b41: v3.4.1 (PGO profiles refreshed, the display-engine framebuffers cleared on exit, DS_CHEEVOS_HOST) and 6 commits after it (writes to VCOUNT honoured, which local wireless uses to line a guest's frames up with the host's; a --lan-join guest keeps trying; the LAN MP wait configurable); our cheats-directory patch applies | against the image's, both as ES starts them: Diddy Kong Racing 59.87 against 59.87, its emulation thread 59% of a core against 60%; Castlevania DoS 59.80 against 59.87; the same pictures, sound, no crash |
| pcsx2_patches | 192ee9b -> b919d7f (one broken patch of one game disabled); 4719 files as before | not tried: data only |
| gl4es | bc4314d -> 1e5d45c: the accumulation buffer emulated with a framebuffer object, viewport and scissor state that starts off-screen, a texture parameter; our preprocessor patch applies | Don't Starve with the new libGL bound over the port's own folder: 29.87 fps against 29.93, the same screen, sound |
| Saturn launcher | christianhaitian's 06738b308, ported: `yabasanshiro/saturn.sh`, which the build installs over `retrorun/scripts/saturn.sh`, takes that file's retrorun and retrorun32 branches (retrorun's config, `--triggers`, DEVICE_NAME; ours with the RG52MINI profile) | with the image's saturn.sh Resident Evil does not start on retrorun at all (no frame, the unit ends); with the fix 59.93 fps on retrorun and 60.00 on retrorun32, sound, the picture the right way up as Dreamcast's on retrorun; the standalone emulator as before (60.00) |
| RetroArch launcher | his 83244776c, one word: armgba in the list of cores without netplay | not tried |

Not taken:
- **ARMSX2 2.9.3** (1d68034, 2026-11-09, 84 commits after our 2.9.2: ARM64
  GS, IPU and sound code, shadow volumes counted in the stencil buffer, fewer
  hazard-copy clears, the IOP thread on the slow cores). Measured on
  2026-11-11 and **not taken: no faster anywhere** (the owner's rule for
  ARMSX2: only what gives speed). Our eight patches apply as they are. Its own
  profile: the instrumented build played Jak (200 s) and God of War (120 s)
  from the owner's savestates and Burnout 3 from boot (120 s), merged with
  2.9.2's at the same total count (2.9.2's x 1, the new runs x 1159). Speed
  in vsyncs a second on the GS thread (50 is full speed; uprobes on GSvsync
  and PerformanceMetrics::Update), the image's template settings
  (EECycleRate -3, EECycleSkip 1), malisx2 0.4.0, 3 rounds, the order of the
  builds turned every round, each run started below 58 C:

  | Scene | 2.9.2 (ba68927) | 2.9.3, its own profile | 2.9.3, 2.9.2's profile |
  |---|---|---|---|
  | Jak in play (past the memory-card notice) | 36.80 / 36.00 / 36.80 | 35.70 / 37.00 / 36.00 (-0.8%, within the spread) | 35.10 |
  | God of War in play (the ship, enemies) | 28.47 / 28.73 / 29.20 | 27.80 / 28.40 / 28.87 (-1.5%, lower every round) | 27.20 |
  | Burnout 3's title screen (EE-bound) | 40.00 / 40.00 / 39.65 | 39.90 / 39.00 / 39.10 (-1.4%) | 38.50 |
  | Jak on its memory-card notice | 37.90 / 38.30 / 38.20 | 38.30 / 38.40 / 36.60 | 35.80 |

  God of War's pause menu runs at the full 50 on every build. Frames shown
  follow the speed (half of it in Jak and Burnout 3). The runs end at
  75-79 C, at the throttle, the same for every build. One thing not held
  equal: 2.9.3's profile was trained with the owner's settings of the day
  (EECycleRate -8, EECycleSkip 4), under which the EE does less work than in
  the measured runs. With the owner's settings Jak runs at the full 50 in
  this scene on 2.9.2 already. Master after 2.9.3 (146 commits in two days:
  the "run machine", the burst memo, a compile queue) is too fresh to take;
  worth another look once it has a release.

  How it was measured, for the next time: `~/rg52/armsx2-test.sh` builds a
  commit in the test chroot and now keeps the addresses of the vsync
  functions beside the binary; the amd64 cross clang has no aarch64 profile
  runtime, so the instrumented build takes it from the chroot's own clang
  through `-resource-dir`. The owner's savestates stand on service screens:
  Cross (the console's A) passes Jak's notice, Triangle (the console's X)
  leaves God of War's pause menu.
- **Dolphin** 4a70679 -> 36982a2: macOS packaging, Skylanders audio, one game's
  setting, AGENTS.md. Nothing for us.
- christianhaitian's dArkOS, the rest of its three commits since 1.8's review:
  the yabadabadoo core in Saturn's lists (our image has no such core), zram
  for the Azahar core under 1.9 GB of memory (the RG52 Mini reports 1965 MiB),
  `build_advanced_drastic.sh` (we have no such recipe). His rk3566_core_builds:
  the two commits seen before (the HDMI sound workaround is our
  retroarch-patch-0026 since 1.8; the other is for the Miniloong).
- OpenBOR v7533, openMSX 20+, SDL2's release branch, azahar-nano: as decided
  before, nothing new.
- mupen64plus-core follows its branch: the next build takes its 8 commits by
  itself (Pokemon Stadium's GB Tower, bounds of 64DD transfers).

**As built**: the third 1.9 test build (20261111204040, built 2026-11-11/12
from b5e2578 in 129 min, installed by OTA over the second test build). The
image's files are the repo's (saturn.sh, the RetroArch launcher, the DDR and
LED tools with "Select + Start to Exit", the malisx2 library); DSperate says
v3.4.1 (0688b410), patches.zip has 4719 files, the build's PortMaster
installer carries 2026.11.11-1004 (the release's latest; its control.txt
still has the line our E2BIG guard goes after). On the console: no failed
unit, `dpkg --audit` clean, OpenCL in both arches, 300 H.264 frames by the
32-bit FFmpeg 4. The smoke set, each as ES starts it, with sound and the
right picture: PS2 God of War 37.7 and Jak from boot, GameCube 49.9, DS on
DraStic 60 and on DSperate 59.9, 3DS 59.3, PSP 59.9, N64 59.9, Dreamcast
59.9, Saturn 60 standalone, 59.9 on retrorun and 60.1 on retrorun32, Zeebo
22.6, Atomiswave 38.8, GBA, SNES, Apple II, PS1 on both cores and Sega CD at
60; ports: Don't Starve on the image's gl4es 29.9, GTA SA 59.4, Postal 2 45.8,
Doom 3 60, Mina the Hollower 59.9, PortMaster's window (it offers its own
update to 2026.11.11). The one crash line in the journal is the Azahar core's
at the stop of the 3DS game, as before.

**A second look on 2026-11-12** (the owner, while the malisx2 session finished
its 0.5.0: "check the upstreams and their forks out of turn, something useful
for the release may have come"). Each one built in the test chroot and tried on
the console (the third test build), bound over the installed file.

| Component | Taken | On the console |
|---|---|---|
| Dolphin | 4a70679 -> db2afcb (15 commits), the owner's word, for its two CRT post-processing shaders, `crt_pi` and `crt_lottes_fast` (two files in Sys/Shaders; the rest is macOS packaging, Skylanders audio, one game's setting, glslang's headers under clang); our three patches apply. No tool to choose a shader (the owner: a line in this release's description is enough): `PostProcessingShader = crt_pi` under `[Enhancements]` in `~/.local/share/dolphin-emu/Config/GFX.ini` | the ND Demo 50.27 / 50.27 against 49.47 / 50.27 for 4a70679; with crt_pi 49.00 on Arm's driver and 50.13 on malisx2, scanlines and the mask in a full-size grab; with crt_lottes_fast 34.40 (a third slower: not for this GPU) |
| gl4es | 1e5d45c -> 8b1a3da (3 commits: GL_COMBINE_RGB and GL_COMBINE_ALPHA start as GL_MODULATE, a warning hidden) | Don't Starve 29.87 against 29.93, the same screen |
| armGBA | 20061e2 -> v1.5 (b1c4a69, 60 commits; it was not in `components.json` and had fallen behind unseen: a row for it now): LCD effects, cartridge clocks, a CPU clock option, e-Reader cards and the Game Boy Printer, SRAM for reproduction cartridges' images, a JIT fix. Main, 15 commits further with recompiler changes of 2026-11-10, is left for the next check | Goodboy Galaxy and 007: Everything or Nothing 60.0 on both versions, 5-6% of the four cores, the same pictures |
| armN64 | **new**: MagnominusGit/armN64 (the armGBA author's low-level N64 core; christianhaitian's recipe of 2026-11-11), pinned at 58e58ca (3 commits after v1.1), built for the Cortex-A53; offered last in N64's "retroarch" list, parallel_n64 stays the default (the owner: first "not now", then "take it as an extra engine") | see below |

**armN64 on the RG52 Mini.** As upstream has it, the core draws on the CPU
here: RetroArch answers GET_PREFERRED_HW_RENDER with false when driver
switching is off (as dArkOS and ArkOS ship it), though it has named its
context; the core takes that for "no GL", asks for no context and falls back
without a word. Three threads at 60-80% of a core each: Zelda's title 42.4
frames a second (parallel_n64 59.9, mupen64plus_next 58.3), AeroGauge 56.9
(60), Air Boarder 50.3 (as the others), 50-75% of the four cores against
10-20%. Its GL options then change nothing, and neither did link-time
optimisation (42.2 / 58.4).

Two patches of ours make its GL renderer work in RetroArch's gl driver
(rk3562_core_builds `patches/armn64-patch-0001` and `-0002`):
- **0001**, one line: the frontend's answer is used whatever the call
  returns. The core then gets a GLES 3.1 context from RetroArch.
- **0002**: with that alone the game ran at full speed on a picture that had
  only the RDP's fills (black in Zelda and AeroGauge, the sky's blue in Air
  Boarder), about 70 draws a frame and no GL error in a call tracer. The same
  trace showed two eglMakeCurrent calls in all: RetroArch makes no second
  context for the core here, both draw in one. The renderer sets its vertex
  array's layout once and leaves the array bound; RetroArch's gl driver on
  GLES has no vertex array of its own, points the bound one's attributes at
  its quad's buffer (`gl_glsl_set_attribs`) and disables them when it hands
  the context back (`gl_glsl_reset_attrib`, RetroArch 1.22.2), so from the
  frontend's first frame the renderer drew without vertex attributes. The
  renderer's `glrForget`, which already puts back what the frontend may have
  left, now sets the layout again. (A first try, unbinding the array where
  the frame is handed over, changed nothing: the core returns to the frontend
  on other paths too.)

With both, on the gl driver, warm shader cache, each as ES starts it:

| | Zelda's title | AeroGauge | Air Boarder | of the four cores |
|---|---|---|---|---|
| parallel_n64 (the default) | 59.9 | 60.0 | 49.6 | 10-13% |
| mupen64plus_next | 58.3 | 60.0 | 50.2 | 16-21% |
| armN64 as upstream (CPU renderer) | 42.4 | 56.9 | 50.3 | 50-75% |
| armN64 patched, the console's resolution | 59.8 | 60.1 | 50.3 | 11-16% |
| armN64 patched, twice that ("Auto" here) | 41.8 | 55.8 | 50.3 | 12-14% |

The pictures are right, and stay right through RetroArch's menu over the
game, a pause, a savestate saved and loaded and fast-forward (58.5 frames a
second straight after). At twice the resolution the GPU is the limit, so the
image starts the core at `armn64_resolution = "1"` (the core options file,
and the update hook `1.9-es-armn64.sh` for a device that keeps its own).

Tried on the way and left:
- RetroArch's **vulkan** driver for the core (a one-line override, as the
  Azahar core has; no patch needed): beside a Vulkan frontend the core makes a
  GLES context of its own and hands over the VI's picture from RDRAM. As fast
  at the console's resolution (60.0 / 60.0 / 50.3, 14-21% of the four cores)
  and 46.0 / 60.1 / 50.2 at "twice", but the picture it hands over is never
  larger than the console's 640x480, so a higher resolution shows nothing for
  its cost. It was in master for an hour (a46840e) and gave way to the
  patches.
- Its standalone app (`armn64`, `-DARMN64_APP=ON`, SDL2): the right picture,
  but 11-13 frames a second shown with vsync on and 33 with it off, at 13-19%
  of the four cores: something in how it presents through our SDL (KMSDRM
  with the RGA rotation). It would also want a launcher, pad mapping and save
  folders of its own.
Both patches are fit to send upstream; nothing is sent without the owner's
word.

Forks looked at: bmdhacks' dArkOS_rg52mini (no commit since June),
llj503/dArkOS_ngp45ht (a port to the XIFAN NGP45HT, nothing since 2026-10-20),
doster00's forks (every branch is in our master but his own OTA channel for
the RG43H).

**As built, with the second look in it**: the fourth 1.9 test build, which
became the release (20261112155920, tag v1.9 at bc9ef41, built 2026-11-12 in
125 min, installed by OTA
over the third test build; the package is 37 MiB, the one from 1.8 56 MiB and
carries the armN64 hook). The image's files are the repo's; malisx2 says
`v1.r44p1-malisx2.0.5.0.s16d8fde8ac24`, cache UUID 7b4bf7cb-…, and the launcher
has the Azahar knob; the Azahar core has `azahar-patch-034` (KNOWN-ISSUES, "No
null descriptors on Arm's driver"); armN64 is in N64's list and the hook for
updates sets its resolution once; armGBA says 1.5; Dolphin has the two CRT
shaders; the build's PortMaster installer carries 2026.11.12-1059. On the
console: no failed unit, `dpkg --audit` clean, OpenCL in both arches, the
owner's settings as they were. The smoke set, each as ES starts it, with sound
and the right picture: PS2 God of War 38.1 and Jak 17.5, GameCube 50.1 on
Arm's driver and 50.2 on malisx2, DS on DraStic 60 and on DSperate 59.9, 3DS
Castlevania 56.9 on Arm's driver (52 in the first five seconds, then 59-60)
and 59.4 on malisx2 0.5.0, PSP 59.9, N64 59.9 on the default core, armN64
AeroGauge 60 and Zelda's title 57.4 (54 in the first five seconds, then 59),
Dreamcast 60, Saturn 60 standalone and 59.9 on retrorun, Zeebo 22.7,
Atomiswave 38.9, GBA on both cores, SNES, Apple II, PS1 on both cores and
Sega CD at 60; ports: Don't Starve 29.9, GTA SA 59.4, Postal 2 44.5, Doom 3
60.1, Mina the Hollower 59.9. Super Mario 3D Land, world 6-3, the report that
brought patch 034: from the state on the map (A, the "World 6-3" card, the
level) 60 fps on Arm's driver with no GPU fault, 45 s watched with the stick
held up for 8 of them; the same from a state inside the level, on Arm's driver
and on malisx2 0.5.0. The crash lines in the journal are the Azahar core's at
the stop of each 3DS game, as before.

The packaging step after the build failed once: wsl-pro-service still held the
build's root file system mounted (`Arkbuild`, a loop of the deleted
ArkOS_File_System.img), and btrfs will not mount the image's copy of the same
file system beside it ("duplicate device" in dmesg, mount's exit 32).
`nsenter -t <its pid> -m umount -l …/Arkbuild`, detach the loops make-ota
left, run the packaging again.

## Upstream updates for 1.8 (2026-11-07, the owner: "take what you think is needed"; released 2026-11-08)

`tools/upstream/check.py` of 2026-11-07, then each candidate built in the test
chroot and tried on the owner's dual-boot card (dArkOS 1.7) against 1.7's, bound
over the installed one. Test games copied to that card for it (it had none):
PS2 GoW demo, Jak, Burnout 3 demo with the BIOS, GC ND Demo, DC Crazy Taxi, DS
Diddy Kong Racing and Castlevania DoS, Daphne Dragon's Lair (lair.zip + DLCDROM).

| Component | Taken | On the console |
|---|---|---|
| RetroArch | retroarch-patch-0026 (christianhaitian's 0017: a PCM in SETUP is prepared, up to 3 times; his retry counter sat inside the loop) | SNES with sound, PCM RUNNING, as before; the HDMI case itself not tried |
| Hypseus | daphne.sh: per-game -fastboot and DIP banks (dae9fd9f); an unknown game starts as before; flightkey.ini left out (no such file anywhere) | Dragon's Lair 60 fps with `-fastboot -bank 1 00110111 -bank 0 10011001`; 57.5 without |
| boot | welcome-message.service without Before=emulationstation (e752dfdb) | ES at 3.0 s of userspace instead of 4.55; no failed units |
| DSperate | v3.3.0 -> main a165843 | Diddy Kong Racing and Castlevania DoS 59.9 / 59.9 |
| DSperate | **taken** (the owner's word, 2026-11-08, the upstream check before the 1.8 build): main a165843 -> ff08a3c, v3.4.0 and 6 commits after it (PGO profiles refreshed, incremental VRAMCNT remap, filters and colour correction on the GPU presenters; the ARM9 stopped in system sleep, a paused game out of the real-time class, SIGINT/SIGTERM to one waiting thread, rcheevos reset with the power-off reboot); our cheats-directory patch applies | against a165843, both bound: Diddy Kong Racing 59.87 / 59.90 against 59.83 / 59.87, its emulation thread 57% of a core against 63%; Castlevania DoS 59.87 against 59.83 / 59.83 (the second round cut short); the same picture, no crash |
| Dolphin | 584366c -> 4a70679 (bounds fixes) | ND Demo 45.6 / 45.6 over 3 rounds |
| retrorun | 0784f21 -> 4eeeedd (3.2.5) | Crazy Taxi 40.2 / 40.1, Hyper Final Fight 3 59.8 / 59.9 |
| ARMSX2 | **not taken**: 2.9.2 (ba68927) with 1.7's profile | Jak 31.6 against 34.8 (-9%, 3 rounds, steady), Burnout 3 from boot 37.3 / 36.9, GoW's save 50 / 50 (a PAL menu, tells nothing) |
| ARMSX2 | **taken** (the owner's word, 2026-11-08): 2.9.2 with its own profile (`pcsx2/pgo/armsx2-20261108.profdata.gz`; our patches apply as they are, and of our PCSX2.ini it reads the same keys as 1.7; 2026-11-08: the instrumented build played on Jak and GoW from the owner's saves and Burnout 3 from boot, merged with 1.7's profile at equal weight) | Jak 35.7 / 34.5 / 35.1 against 1.7's 35.1 / 35.2 / 35.1 (level), Burnout 3 37.6 / 37.5 / 37.0 against 36.5 / 36.8 / 36.9 (+1.7%, every round) |
| ARMSX2 patches.zip | **in 1.9** (in master after 1.8's build of 2026-11-08; 1.9 ships the database at b919d7f) (the owner: "надо его к нам добавить", not into the build already running): PCSX2's game patch database, made from PCSX2/pcsx2_patches 192ee9b (2026-10-31) as their CI makes it, 4719 .pnach at the zip's root, in /opt/pcsx2/share/PCSX2/resources; reported by the malisx2 session: every game start logged "Failed to open patches.zip" | the zip the same list as upstream's "latest"; on the console (bound over the resources, 2026-11-08): the warning gone, Jak and Daxter "Found 3 game patches in SCES-50361_9C712FF0.pnach"; 2026-11-09 on 1.8, Jak from the owner's save: none on by itself (all 4719 files keep their patches in named groups, ARMSX2 auto-enables only unlabelled ones), EnableWideScreenPatches gives "Enabled patch: Widescreen 16:9" and a 16:9 picture, a per-game `[Patches] Enable = No-Interlacing` enables that one; flips the same (12.5/12.6/12.5, the game on its memory-card notice) |
| Zeebo | in master (merge 1948065): core_builds a900997, `zeebx-patch-0001` (black screen) and `0002` (speed) | see below |

* **Zeebo (zeebx).** christianhaitian's recipe clones NextOs-Ports/zeebx-nextos,
  which is gone; ours builds ZeebxTeam/zeebx-emu v0.5.1 (`zeebx-lr.sh`), whose
  locked crates want rustc 1.93+ (trixie: 1.85), so the recipe unpacks a pinned
  official Rust 1.99.1 into the core builds directory (sha256 checked; 48 min
  under qemu). The core loads in RetroArch and gets GLES 3.2 (its `#version 330`
  shader is refused and the `300 es` one taken). Action Hero 3D as the owner's
  zip has it (every file at the root) stops at once: "IMICRO3D failed creation"
  — zeebx finds an extension module only in the console layout,
  `mif/<id>.mif` + `mod/<id>/x.mod` (`library.rs`, `extensoes`). Repacked so
  (12875 = imicro3d, 274259 = a3d), it runs, but the screen stayed black.
  **The black screen** (found 2026-11-07, `patches/zeebx-patch-0001`): with
  the hardware rasterizer zeebx hands a frame the GPU did not draw — 2D by
  IDisplay/IBitmap — to RetroArch as pixels, and RetroArch's `gl` driver
  ignores pixels once a HW framebuffer exists (`gl2_frame` copies a frame only
  without `GL2_FLAG_HW_RENDER_FBO_INIT`; libretro.h allows only the sentinel or
  NULL there). Action Hero draws everything that way — title, menus, story and
  play: an LD_PRELOAD GL tracer (KHR_debug on, glGetError after each call)
  counted 0 draws and 0 GL errors in 30 s. The core option "Rasterizador =
  software" showed the picture. The patch uploads such a frame into an RGB565
  texture, blits it into RetroArch's framebuffer and delivers the sentinel; a
  repeated frame stays NULL. On the console: title, menu, difficulty, story and
  the first stage on the panel (webcam) and in kmsgrab, no GL error, ~22 frames
  a second uploaded in play. A game that draws through the GPU (3D) takes the
  old path; none was tried (no such ROM here).
  **Speed** (upstream's open issue 67, "slow in dArkOS"): the core's own count
  of real-time audio was 50% (median, perfmax as ES runs it, one core at
  91%), the same with the software rasterizer and the "portátil" profile.
  perf (Debian's linux-perf 6.12 unpacked into /home/ark/comptest with its
  libraries, not installed): 69% in the core's own code, 18% in dynarmic's
  JIT. `Machine::transforma` (ITransform blits) 20%: a bounds-checked
  `get_pixel` and `set_pixel_native` per pixel; `poll_media` 7.8%: every live
  IMedia walked at each API boundary. `zeebx-patch-0002` copies rows, writes
  pixels straight (same per-pixel arithmetic, the same pixels) and looks at
  the media list once per 0.5 ms of the game's clock: 50% -> 59% (median, 2
  rounds each; mean 53.0 -> 60.6). The owner played it with 0001 alone:
  "playable". Left: guest byte reads through dynarmic's callbacks (~5%),
  `retro_run` itself 4%, SipHash maps.
* **retrorun showed red and blue swapped** (the owner saw a blue Crazy Taxi,
  2026-11-07) — fixed in the kernel (kernel_rk3562 84be12412). retrorun scans
  out RG24, and the RK3562's VOP takes 24-bit RGB with its bytes the other way
  round from the RK3568, whose order `vop2_win_rb_swap()` encodes; VOP1 keeps
  the same rule for its full framework in `has_rb_swapped()`. On the RK3562
  both RGB888 and BGR888 now take the opposite swap. Seen through the webcam on
  the console: 1.7's kernel shows Crazy Taxi's title cyan, the fixed one yellow
  as a kmsgrab of the buffer; ES (XR24) unchanged. The 32-bit formats were
  right before (ES, RetroArch, every emulator); BG24, the 16-bit and the YUV
  formats were not looked at on the panel (no program here uses them for
  scanout).
* **A dumb buffer written by the CPU does not reach the panel** (seen
  2026-11-07 while checking the formats above): modetest's SMPTE bars are in
  the buffer (kmsgrab shows them) and VOP2's debugfs has the plane on that
  buffer, but the panel shows what was in those pages before (fbcon's black,
  or an earlier pattern written to /dev/fb0); with fbcon unbound the same.
  Buffers written by the GPU or RGA (ES, retrorun, every emulator) show at
  once, retrorun's at the very same IOVA. Looks like the CPU's writes through
  the mmap (write-combined, `vm_map_pages()` of `rk_obj->pages`) and the VOP's
  reads through its IOMMU not meeting. Nothing we ship draws its frames that
  way; to look at before trusting modetest on this kernel.

## For 1.7 (released 2026-11-06)

- malisx2 467251a (2026-11-04, handed over by the malisx2 session with the
  owner's word) in build_malisx2.sh, with its profile
  `malisx2/pgo/malisx2-20261104.profdata.gz`; the recipe built it against
  1.6's rootfs in 36 min (0.3.2, cache ID 8f2c44eb427e). The malisx2 session
  saw God of War 3% slower and asked for a check here: ARMSX2 1.6 as ES starts
  it, 1.6's library against this one bound over it, 60 s from 10 s after the
  first frame, vsyncs a second, a warm-up each then turns in alternation:
  - God of War from the owner's save: 1.6's 26.5 / 26.5 / 26.5 / 27.6, this
    one 26.6 / 28.8 / 26.8 / 26.2. Within the spread.
  - Jak and Daxter from the owner's save: 1.6's 42.9 / 43.2 / 43.1 / 43.0 and
    40.4 / 42.7 / 40.0; this one 40.5 / 43.4 / 42.5 / 41.0 and 42.8 / 43.0 /
    40.6; with MALISX2_JM_HEAP_SLOTS=16 42.2 / 42.8 / 43.2, MALISX2_DEBUG=vtcwait
    43.2 / 40.4 / 40.8, fbbarrier 40.7 / 40.9 / 43.3. The 40s are runs where
    the game drops to 26-28 for 8-9 s at the same moment; it does so on 1.6's
    library too (2 of 7 runs, 3 of 7 on this one), so it is the scene's.
- malisx2 fd3408c (Mesa 9d239e8: spill slots aligned) and then bde09ad (Mesa
  81f988c: if conditions known from uniforms folded, a loop's "PC == label"
  flags from one counter, cheap values recomputed where used), each with a
  profile trained on it (`malisx2-20261105.profdata.gz`,
  `malisx2-20261105b.profdata.gz`), handed over by the malisx2 session on
  2026-11-05 with the owner's word. The malisx2 session: Luigi's Mansion 2's
  intro 12.6 / 17.1 / 20.8 -> 23.9 / 31.4 / 39.5 fps (libmali 24.9 / 30.4 /
  37.9), GPU time a frame 58 -> 32 ms, no GPU faults. Here, as above, a
  warm-up and four turns in alternation:
  - 467251a against fd3408c: Castlevania 59.5 both, Mario 60, ND Demo 46.7-47.2
    / 47.1-47.7, Metroid Prime 35.5-35.9 / 35.4-35.8, God of War 26.2-26.6 /
    26.3-27.7, Jak 41.2 / 41.9 / 43.4 / 40.9 against 43.5 / 43.8 / 43.4 / 43.6.
  - fd3408c against bde09ad: Castlevania 59.5-59.6 / 59.5-59.7, Mario 60, ND
    Demo 47.2-47.4 / 47.0-47.5, Metroid Prime 35.0-35.5 / 35.4-35.6, God of
    War 26.2-26.9 / 26.1-26.9, Jak 41.3 / 41.1 / 40.6 / 43.1 against 43.4 /
    41.0 / 43.6 / 41.4 (the 26-28 stretch of the scene in 3 and 2 of the 4).
- 1.7's first full image with bde09ad lost two files and was not used: linapple,
  built from source for the first time since its cache key took in the recipe,
  installs imagemagick, whose fonts-droid-fallback takes over
  /usr/share/fonts/truetype/droid/DroidSansFallbackFull.ttf, and the purge of
  what the build added deleted it; and snapshot.debian.org answered "503 first
  byte timeout" for the armhf libavcodec.so.58, which `wget -t 3` does not
  retry. build_linapple.sh now keeps /usr/share/fonts through its window, and
  fetch_compat_libs.sh retries on 5xx and keeps the .debs in
  Arkbuild_package_cache/compat-debs. python3-mako (a build dependency of
  malisx2's Mesa) is purged in cleanup_filesystem.sh.
- 1.7's image (BUILD_ID 20261105212915) and its 1.6 -> 1.7 package (41 MiB,
  38 files, 12 deleted, the boot loader) on the console, 2026-11-06: installed
  from /roms/update over 1.6, rc 0, every file of the package new afterwards,
  /var/lib/dpkg/status merged (3 entries from the update, 8 of the device
  kept), the dual-boot card's U-Boot left alone; up in 21 s, no failed units,
  no `failed to set power down rate`. The recipe's malisx2 build against the
  malisx2 session's own: Castlevania 59.5 / 59.5 / 59.5 against 59.6 / 58.2 /
  59.5, ND Demo 46.8 / 47.0 / 47.5 against 47.1 / 47.5 / 47.4. As ES starts
  them: ARMSX2 God of War 44.6 at its menu, Dolphin ND 47.3, DSperate
  Castlevania DoS 59.9, openMSX (C-BIOS, an empty cartridge) and linapple
  (Master.dsk) 60, all with sound and no crash lines.
- doster00's pull requests #6, #7 and #8 merged (the owner, 2026-11-04),
  checked on the RG52 Mini first: 1.6's 351Files starts on a blank screen and
  #6's build (made in 1.6's rootfs, upstream 7888f79) shows the /roms list;
  #8's patch-freej2me.py on 1.6's freej2me.sh (a second run says "already
  patched"), then jtReversi 0.87 (MIDP 1.0, SourceForge) and two MIT games of
  agneay/j2me-100-games on the freej2me core reach their menus on
  /usr/lib/jvm/java-21-openjdk-arm64, nothing downloaded; #7's zram size on
  the RG52 Mini's 2012508 kB stays 1536M, lzo-rle first. #7 is not tried on an
  RG43H here.

- Upstream updates of 2026-11-04 (the owner's word, 2026-11-05), each tried
  on the RG52 Mini before the build, against 1.6 as ES starts it:
  - ARMSX2 1049db37 with 1.6's profile alone, from the owner's saves, 3
    rounds: God of War 26.1 / 26.6 (-2%), Burnout 3 23.9 / 24.2 (-1.5%), Jak
    45.8 / 42.2, Guitar Hero 49.9 / 49.0. A profile trained on it (1.6's
    merged with 1049db37 instrumented, from boot: Jak 200 s, Guitar Hero and
    Burnout 3 120 s each; `pcsx2/pgo/armsx2-20261105.profdata.gz`): God of
    War 26.8 / 26.0 / 26.6 against 26.4 / 26.2 / 28.5, Jak 44.4 / 47.3 / 43.7
    against 43.1 / 41.6 / 41.2 (both drop to 26-28 for a while in some runs,
    the scene's), Guitar Hero 49.3 / 49.5 / 50.9 against 50.3 / 50.0 / 48.2,
    Burnout 3 24.3 / 24.2 / 24.4 against 24.1 / 24.1 / 24.3. llvm-profdata
    warns "invalid profile created" for Guitar Hero's run: duplicate targets
    in its indirect-call value data, a race of the instrumented threads; the
    counts are kept.
  - Dolphin 584366c, its binary and Data/Sys bound over /opt/dolphin, DRM
    flips over 30 s: ND Demo 45.6 / 45.8 / 45.6 against 45.5 / 45.7 / 45.4;
    Metroid Prime 35.0 / 35.3 / 34.9 run second, 35.4 / 35.3 / 35.3 / 35.3 run
    first, against 35.5 / 35.3 / 35.3 and 35.2 / 35.1 / 35.3 / 34.9: the one
    run second is the slower. It writes nothing new to Dolphin.ini.
  - DSperate v3.3.0: Diddy Kong Racing 59.9 against 59.5. linapple on SDL2:
    Master.dsk boots to the same screen at 59.9.
  - Not taken: openMSX 22.0 includes `<format>`, which bookworm's g++ 12 lacks;
    21.0 builds, but it has only the OpenGL renderer, SDL's KMSDRM cannot make
    its window ("Can't window GBM/EGL surfaces"), and where 19.1 falls back to
    the SDL renderer 21.0 crashes (SIGSEGV); it also lacks keyjoystick1 for our
    commands.txt. OpenBOR v7533 (upstream's master moved to CMake) starts on
    "No Mods In Paks Folder", but its config differs (bor.cfg 324 bytes
    against master.cfg's 320) and its menu shows keyboard labels; upstream
    went back to 7f6f175 on purpose. Both stay as in 1.6 (their package
    cache). The openMSX launcher moves an older share/scripts aside when the
    version stamp changes, for a later update.

## For 1.6 (released 2026-11-04)

- **armGBA in a kept es_systems.cfg.** The update to 1.5 adds armGBA to
  EMULATOR SETTINGS only with the stock `/etc/emulationstation/es_systems.cfg`;
  where the owner of a device had edited the file, the update keeps it (the new
  one beside it as `.ota-new`) and nothing adds `<core>armgba</core>` there, as
  `1.5-es-retroarch-next.sh` does for retroarch-next. Done in 1.6:
  `ota/hooks/1.6-es-armgba.sh` adds it after mgba in GBA's `retroarch` and
  `retroarch-next` emulators of a kept file; tried on copies of the console's
  file (the image's untouched, a 1.5 file without armgba made byte for byte the
  image's, a 1.4 file without retroarch-next, a second run changing nothing).

- **A missing BIOS shows as "the emulator does not work"** (the owner,
  2026-11-02, to do after Guitar Hero). **Done in 1.9** (2026-11-09, the
  owner: "да, возьмись", with a switch to turn it off): `darkos-bios-check`
  before the start, RetroArch's log after a failed one (KNOWN-ISSUES, "BIOS
  check before a game starts"). Some emulators, started without the
  BIOS they need, write "BIOS not found" to their log and quit with nothing on
  the screen; the user is back in ES with no idea why. The BIOS cannot ship in
  the image (copyright). Ideas: when a game ends within a few seconds of its
  start, show the tail of the emulator's log on the screen (the launcher knows
  the log's path); or, better, check the system's BIOS files before the start
  (the names and md5s RetroArch's core info files and the standalone launchers
  already list) and say which file is missing and where it goes. To try it,
  rename /roms/bios on the card for a while.

- **ARMSX2's `spu2Mix` takes ~18% of the EE thread** (Guitar Hero's heavy
  part, KNOWN-ISSUES "Guitar Hero's speed"): every voice, playing or not,
  reads its ADPCM block's header from SPU2 RAM every sample (48 voices x 48
  kHz of scattered reads). Reading it once a block (28 samples), invalidated
  when a DMA writes that block, or less work for stopped voices when SPU2
  IRQs cannot fire from them, might bring the heavy parts at 21% from 52-55
  to 60. Tried 2026-11-02: the header kept per voice, read again only when
  the voice moves to another block, sound RAM is written (a generation bumped
  by DMA, the data port, a savestate, a reset) or LoopFlags change. Worse, not
  better: 58.0 vps on average against 58.7, the heavy part 51-52 against
  52-55, two rounds each; spu2Mix 6.9% of the samples against 7.3%, and
  DoReverb no longer inlined (1.6%): the header load was not the cost, the
  per-voice bookkeeping is, and the changed code lost the PGO profile's hold
  on it. Not kept (the patch: session 81455c62 scratchpad, ghprobe). What
  would help is mixing the voices together (structure of arrays, NEON across
  voices), a rewrite of the mixer.
- **libc memcpy, ~8% of the EE thread in the same heavy part**, is
  vifCode_Direct<1> (VIF1 DIRECT, from vifMFIFOInterrupt): GIF data copied
  into the GS ring. Needed as it is; not looked into further.

## Upstream updates seen 2026-11-02 (for 1.6, the owner: take them)

Checked by tools/upstream/check.py, decided by the owner's rule (heavy emulators
when faster or within the noise, ARMSX2 only when faster, light ones always):
- **DSperate v3.2.0** (f8a575f) taken, core builds b1de9ae: Diddy Kong Racing
  59.7 fps (59.4-59.5), its thread 64-65% (67%), GTA Chinatown Wars 59.9 as
  before; our patch 0001 applies.
- **Dolphin master e8c4246** taken, core builds 8c18141: the ND Demo 49.1 fps
  against 49.5, three rounds each, within its spread.
- **SDL3 shim** from christianhaitian's fork (38199f5): elderica's audio fix,
  the SDL2 device opened allowing no format change; God of War 37.7-37.8 against
  37.7-37.9, the sound playing.
- **ARMSX2 master f6df1e69** (2026-10-31) taken, with a profile retrained for
  it (build_pcsx2sa.sh), by the owner's rule of 2026-11-03: no slower in any
  game. Our patches 0001-0007 apply (0005's context ported). Measured from the
  owner's savestates on fresh-card settings, 60 s of play each, the whole
  /opt/pcsx2 swapped (the build's own `templates` too: without it the launcher
  seeds no PCSX2.ini and ARMSX2 writes one with `Bios = bios`, which finds no
  BIOS; it stayed on the card after a reboot), each build's shaders warmed
  first, fps (emulated vsyncs a second):

  | Game | a7ad453 | master, a7ad453's profile | master, its profile |
  |---|---|---|---|
  | God of War (demo) | 28.6 | 27.7 (-3%) | 28.2 (8 and 7 rounds, a7ad453 27.5-29.6) |
  | Jak and Daxter | 38.8 | 39.8 | 40.3 (+5%) |
  | Guitar Hero | 51.0 | 51.6 | 55.3 (+6%) |
  | Burnout 3 (demo) | 24.6 | 24.1 (-2%) | 25.4 (+2%) |

  The new profile is a7ad453's merged, at about the same total count, with
  master instrumented from boot (Jak 200 s, Guitar Hero and Burnout 3 120 s);
  the `.backup` savestates were left out, being saved seconds before the
  measured ones. 2.9.1 was no faster on Guitar Hero (58.8 against 58.5-58.8).
  God of War's lows are higher on master (24-25 fps against 17-24).
- **AutoTune stays off by default** (the owner, 2026-11-03), as ARMSX2 has it
  since d279a66 (2026-10-21; its message gives no reason, there is no PR or
  issue). a7ad453 had it on, our template has no key, so with master it is off
  on a fresh card and after the update alike. Its EE governor never ran here
  anyway: `EECycleRate.cpp` makes it ineligible while EE Cycle Skip is not 0,
  and our template sets 1. A governor floor of -5 was built and not taken.
- **EE Cycle Skip 4** ("Extreme Underclock", pcsx2-0008), by hand only; the
  default stays 1. After each VU program the EE's cycle counter moves on by
  min(the program's cycles, 3000) times the setting (MTVU too), so 4 needs only
  the limit. Master with its profile, from the owner's savestates, rate -3:
  emulated vsyncs a second (50 is full speed, Guitar Hero 60) and frames shown
  a second (DRM flips, 10-70 s):

  | Game | Skip 1 | Skip 3 | Skip 4 | frames, Skip 1 / 4 |
  |---|---|---|---|---|
  | God of War | 28.3 | 48.6 | 50.6 | 21.3 / 21.2 |
  | Jak and Daxter | 40.2 | 40.7 | 50.7 | 19.8 / 16.6 |
  | Guitar Hero | 54.6 | 59.0 | 60.8 | 53.1 / 40.8 |
  | Burnout 3 | 25.5 | 36.9 | 46.5 | 24.4 / 21.9 |

  It brings the game's own time to full speed, not more frames: God of War
  gains outright (the same frames of a game at full speed), the others trade
  frames for the right tempo. Screens at 60 s show nothing broken.
- christianhaitian's core builds: armGBA we have; his Azahar update is our
  patches 026-029; yabasanshirosa-pirry we do not build.
- GammaOS azahar-nano: the 16 commits are its own Android frontend (menus,
  Restart Game, system language, the right stick, sleep, LiveDisplay); the
  defaults it seeds are its frontend's, ours are core options (patch 006).
- Not wanted: openMSX 22, OpenBOR v7533, the U-Boot fork's boot menu; SDL2
  release-2.32.x stays as decided 2026-10-31; malisx2's upstream commit is for
  Mali v9.

## After 1.4 (the owner, 2026-10-31: right after the release, with malisx2's update)

- Done the same day, in 1.5: malisx2 4c91f3c in the recipe (upstream
  0.3.1 merged, Mesa e07f62e, the pipeline cache's fragment-reads mask fixed in
  ebebd37), with a profile trained on it; checked on the console
  (KNOWN-ISSUES, "malisx2 0.3.1"). Then 428b5b2: the DuckStation core on
  RetroArch's Vulkan driver no longer crashes on malisx2 (1.4's did too).
- Done the same day, in 1.5: XRoar showed only a field of `@` as a
  Dragon 32 and as a CoCo 2 (the launchers' `-ram 2048`), and the Dragon 32
  system's `dragon.sh` was never installed (KNOWN-ISSUES, XRoar and openMSX).
- Upstream seen 2026-10-31, tried the same day (the owner: take what is faster;
  OpenBOR v7533, openMSX 22 and the U-Boot fork's boot-menu commits not wanted).
  Built in a chroot of the 1.4 build's rootfs cache, measured on the console as
  ES starts the games, against 1.4's build:
  - **ARMSX2**: the upstream commits read for speed; the four that were never
    measured here (EE recompiler: fde237e8c, c9d83f216, 364df45d9; 8330ebc02,
    the event test after MTC0 Status) on a7ad453 with its profile, against the
    same build without them, three rounds each: Jak's intro 35.31 fps against
    35.82, God of War on the ship 23.10 against 23.37. Not taken; ARMSX2 stays.
  - **Dolphin** master c4856ead (2026-10-31; #14853 among 129 commits, our
    patches apply with offsets): the ND Demo 46.10 fps against 45.90 for 2609a,
    three rounds, within the spread; Metroid Prime starts. Taken after all (the
    owner: a change within the noise is taken too), eb48282 in the fork.
  - **DSperate** main f608b4c (IPC FIFO words delivered at their send time, the
    frontend no longer realtime, a stylus speed option): Diddy Kong Racing 59.2
    fps against 59.7, its main thread 68% of a core against 59%. Taken after all
    (the owner: an emulator not bound here takes everything; DS games run at full
    speed), e60d3df in the fork.
  - **gl4es** bc4314d: taken (wide lines as quads where the driver has 1 px).
  - **armGBA** (MagnominusGit/armGBA, christianhaitian's new recipe): draws
    right; 007 Everything or Nothing and PeterLemon's 3DEngine at 60 fps as with
    mGBA and gpSP, 5-6% of the CPU against mGBA's 7%. A choice for GBA from 1.5
    (the owner), mGBA stays the default; it plays GB and GBC too, not offered there.
  - **azahar-nano** after 8d68e5ecaab: what the GammaOS session recommends for
    the core is in our patches already (009, 015, 019, 020). It also found that
    Castlevania's cyan frames in the intro are the game's own fade, drawn with
    both eyes as well, and that with 020 its intro still takes the timing rule.
  - **SDL2** release-2.32.x, 88 commits: nothing we have seen fixed and no speed;
    the head is an untagged 2.32.11-dev (scripts/sdl2.sh's extension would need
    3200.11), and 0dcfa78be makes ALSA's device list open every hw PCM. Not
    moved. 21ac66c8b (SDL_AtomicSet with a full barrier on ARM) is taken as
    sdl2-patch-0009, tried with every 64-bit SDL program and ES on the console;
    the 32-bit build has it since 1.5's image.

## Upstream updates for 1.4 (2026-10-28)

`tools/upstream/check.py` on 2026-10-27 found newer releases of ten components
and twelve commits in christianhaitian's recipes. Each was read (what changed,
whether our patches apply, what the recipe needs), built in a chroot of the
cached rootfs as the image build does, and tried on the console against
1.3.1's build, with the new files bound over the image's for the run.

| Component | Taken | On the console (fps, against 1.3.1) |
|---|---|---|
| Azahar | 2126.1.2 -> 2126.2, GammaOS's 1feeb9c2d16 as patch 019 | Super Mario 3D Land 58.8 / 59.1 (seven runs each, within the spread), Castlevania 21.5 / 21.5; 1.3 states and pipeline caches load |
| ARMSX2 | stays at a7ad453 (2.9 tried, the owner's call of 2026-10-29: speed comes before keeping up with upstream) | 2.9 with its profile retrained: Jak's intro 34.1 / 34.2, God of War on the ship 20.7 / 21.1 |
| Dolphin | e6583f8 (2023) -> 2609a | ND Demo 45.7 / 45.6, 46.3 with AccurateFmadds and PrecisionFrameTiming off (the image's setting); Metroid Prime starts, Hotkey+Start quits |
| flycast | v2.6 -> v2.7 and four fixes from master | Crazy Taxi 59.9; kov7sprt keeps its NVRAM |
| ScummVM | 2026.3.0 -> 2026.4.0 | Day of the Tentacle, now with FluidSynth |
| openMSX | 17.0 -> 19.1 | C-BIOS (no MSX game on the card) |
| XRoar | 1.11 -> 1.12.1 | the Dragon 32's BASIC (no game on the card) |
| gl4es | 2037865 -> 1891af3 | not run: Don't Starve brings its own |
| retrorun | pinned at 0784f21, what 1.3.1 ships | — |
| christianhaitian's recipes | merged to ef273c8 | of the image only ScummVM |

* **ARMSX2 2.9, tried and not taken** (dce7905, reverted 2026-10-29). It
  brings fixes in the GS hardware renderer's texture cache and Vulkan render
  passes, none of them seen in our games, and was no faster even with its own
  profile (above), so the owner kept a7ad453 and its 2026-10-21 profile. A
  newer ARMSX2 is taken only if it is faster here. What was learnt with it:
* **ARMSX2's profile.** With a7ad453's profile 2.9 was 3% slower on Jak's
  intro and 4% on God of War: the GS code 2.9 changed (GSRendererHW::Draw,
  the texture cache) had no profile data, and the Vulkan changes were not it
  (2.9 without them measured the same). An instrumented 2.9 was run on the
  console (Jak from boot to its title, Jak and God of War from the owner's
  savestates, God of War on the ship; one Jak run gave an "invalid profile",
  probably counters racing between threads, and was run again) and merged
  with the old profile, each about the same total count: clang takes for a
  function the record that fits its code, so unchanged functions keep the
  owner's play and changed ones get 2.9's. The God of War savestate of the
  owner stops in its pause menu; the run presses Cross 15 s in. The amd64
  clang of xtool has no aarch64 profile runtime: an instrumented build
  passes `-resource-dir=/usr/lib/llvm-19/lib/clang/19`, the chroot's.
* **ARMSX2's AutoTune** is off by default in 2.9 and was on in 1.3 (our
  template had no key): Jak's intro 32.2 without it, 33.2 with it. With 2.9
  the template said AutoTune = true and the launcher added the key once; a
  later ARMSX2 needs that again.
* **Dolphin 2609a** turned AccurateFmadds and PrecisionFrameTiming on; off
  again in our Dolphin.ini and, once, in a user's (dolphin.sh).
* **Not tried yet** (as of 1.4; Dolphin, PPSSPP, flycast and a port were
  tried on malisx2 since: KNOWN-ISSUES, "malisx2 0.3.1"; Don't Starve on the
  image's gl4es: "Upstream updates for 1.9"): Dolphin on malisx2 (it starts there since 1.3.1),
  flycast on its other renderers, gl4es 1891af3 with a port that uses the
  system's, openMSX and XRoar with real games.

Left, and why:

* **DuckStation**: taken out of the image and the repositories in 1.4 (owner,
  2026-10-30): its author did not agree to the way the image passed it on,
  and 12083 is Qt only, needing Wayland or X (KNOWN-ISSUES, "Standalone
  DuckStation").
* **UZDoom** (GZDoom's continuation, 4.14.3 / 5.0.3; GZDoom has had no
  release since g4.14.2): a migration, not an update (binary, config and save
  paths renamed; 5.x reworks controller input and dynamic lights). The owner
  decided on 2026-10-28: not until users ask for it, or the work may be for
  nothing; the upstream check lists it as kept on purpose.
* **openMSX 20 and later**: OpenGL 2.1 only (gl4es), an ImGui GUI, scale
  factor 2 at least. A project of its own.
* **Hypseus-Singe 3.x**: SDL3 with SDL3_ttf, _image and _mixer; the sdl2 line
  stopped at v2.12.1, which we have.
* **OpenBOR**: the 2022 pin is deliberate (christianhaitian went back to it
  for 3.x paks); master dropped its Makefile.
* **Azahar 2127.0** (alpha: new save state fields, every shader cache
  rebuilt) and azahar-nano's e62a0042457 (the right-eye disabler by
  framebuffer), which as it is would switch off our stereo_skip (patches
  013/014): it needs adapting and a check on Castlevania. The GammaOS session
  measured it on Mali (2026-10-31, Android, its Azahar core): Castlevania
  7.0-7.5 fps against 17-18 with the timing rule, eye_lists=1 no help; the
  timing rule now and then drops the left eye's lighting pass (2-3 cyan
  frames in 12). GammaOS v1.16 keeps the timing rule for that game by title
  ID (eye_rule=timing). Not to be taken for Castlevania as it is.
* **ARMSX2 after 2.9** (we stay at a7ad453, above): the VU program cache rewritten as one pack per game
  in RAM (a day old, up to 128 MB here) and a COP2 clamp change in the JIT.
  master e3c7d21 tried once with 2.9's profile (2026-10-28): Jak's intro 30.2
  fps against 33.9, God of War on the ship 21.6 against 20.7; the first run
  may have been rebuilding its new cache. Measure it again before taking it.
* **The PlayStation emulators compared** (2026-10-28, as ES starts them, 15 s
  after the warm-up, CPU of the whole system): Hover Racing, Double Dragon and
  Final Fantasy IX run at full speed on all four. CPU: RetroArch32
  pcsx_rearmed (ES's default) 9 / 6 / 7%, standalone DuckStation 6 / 7 / 10%,
  the RetroArch duckstation and swanstation cores 15-17 / 10-11 / 17%. So
  standalone DuckStation brings no speed the image would miss without it.
  Side note: pcsx_rearmed shows Final Fantasy IX (the RGR Russian disc,
  SLUS-01251) at 50 fps with the region at auto, the others at 60.
* **GZDoom on the RG52**: checked with Freedoom, and fixed for LZDoom too
  (KNOWN-ISSUES, "Doom: the player turned by himself").
* **Dolphin after 2609a**: #14388 and #14853 (JIT) apply with offsets;
  measured with master c4856ead on 2026-10-31 and taken in 1.5 ("After 1.4",
  above).

## Check on the device what the upstream sync of 2026-10-05 brought

The sync with christianhaitian/dArkOS and rk3566_core_builds (see the commits
of that date) was done by reading, not by running. Each of these needs a look
on the device:

1. **DSperate** — checked on the device on 2026-10-07 (v10062026, revision B),
   with the Pokemon Diamond & Pearl and Dragon Quest Monsters Joker 2 demos and
   the BIOS and firmware dumps in /roms/bios:
   * **Rotation: fine.** It does not take the KMS page-flip path on this panel
     ("drm: display 0 has no 1280x720 mode (panel is 720x1280)"); it presents
     through an SDL window surface on KMSDRM, so our SDL rotation patch turns
     the picture. Both DS screens stacked, centred, upright.
   * **Input: fine.** nds.sh's RG52 mapping is picked up; DSperate notices that
     SDL's a/b and x/y are swapped against the kernel's button positions and
     corrects it itself. Start+Select quits.
   * **Sound** through ALSA at 48 kHz; one underrun at start.
   * **Speed is the CPU governor, not the build.** Pokemon DP demo, first
     field, walking; clocks sampled twice a second for 10 s:

     | | ondemand (CPU) / simple_ondemand (GPU) / dmc_ondemand | performance |
     |---|---|---|
     | fps | 41-47, audio underruns | 60, none |
     | CPU | 816-2016 MHz, under 1.5 GHz a third of the time | 2016 MHz |
     | GPU | 300 MHz | 900 MHz |
     | DMC | 928 MHz | 928 MHz |

     DSperate keeps about one core busy, which ondemand reads as light load.
     The 3D field of the Joker 2 demo behaves the same way: 48 fps under
     ondemand, 59-60 under performance. Nothing in the image changes this
     (decided 2026-10-07); KNOWN-ISSUES tells users to pick the performance
     governor for NDS in ES. (Superseded in 1.3: perfmax puts `performance`
     first when no governor was chosen, KNOWN-ISSUES.)
   * **Vulkan, in the image since 2026-10-07.** The first 10062026 build had
     DSperate without Vulkan ("gpu3d: unavailable (built without Vulkan)"):
     the presenter and GPU 3D raster need `vulkan/vulkan.h` at build time and
     the chroot had no libvulkan-dev. build_dsperate.sh now installs it (cache
     key suffix `_vk`), the v10062026 image carries that build, and
     dsperate.ini.rk3562 sets `gpu3d = true`. On the device it logs
     "gpu3d: on". In the two demos it made no measurable difference to the
     frame rate - the governor is what matters there - but it moves 3D off the
     CPU for heavier games. Existing cards keep their /roms/nds/dsperate/
     dsperate.ini; nds.sh copies the new default only where there is none.
   * Not yet checked: the stylus on the stick, savestates, a heavier 3D game.
2. **Dolphin hotkeys** — the one recompiled emulator (patch 012).
3. **PPSSPP-2021** now keeps its config and saves in /roms/psp/ppsspp-2021.
   Saves made with it before are still in /roms/psp/ppsspp and are not moved.
4. **Shutdown image** (bye.gif through ffplay in finish.sh / pause.sh): does
   it show the right way up through our SDL rotation?
5. **wifi_importer**: a wifikeyfile.txt in Tools is imported at boot.
6. Not taken, to be decided on the device: Dolphin Stretch option, batteryplus,
   headphone auto-switch (done our own way in 1.5: KNOWN-ISSUES, "Headphones"), bluealsa conf path.
   The libOpenCL.so.1 link to libMali that upstream dropped (it broke video
   previews) stays out: OpenCL goes through the ICD loader's mali.icd instead
   (1.9, KNOWN-ISSUES, "OpenCL, and FFmpeg 4 for 32-bit ports").

## Left by the patch audit after 1.3 (2026-10-26, to do)

Every patch we carry is applied by a recipe and applied cleanly in the 1.3
build or in the build its cached binary comes from; none came up reversed or
failed. Fixed the same day: the OTA packages run the hooks of the releases
they skip (OTA.md), PPSSPP's and ECWolf's cache keys take in their patches,
retrorun's key is stored as it is looked up (it never matched: the clone's
HEAD is the miniloong branch by then), and a failed gl4es build stops the
image build. Left, each costing a rebuild of something big, so best done
with the next change there:

- **RetroArch** (one rebuild for all of it): `retroarch.sh` is not in the
  cache key; `retroarch-patch-0000` applies with fuzz 2 (patch's limit, so the
  next context change stops the build) and `0008` with fuzz 1; regenerate both
  against the tree as patched so far. `0008` only goes into the second,
  unrotated build, which the RK3562 never installs: drop it for every RK3562
  unit, as `build_retroarch.sh` does for the units other than rg52mini.
  Its "restore pristine patches" step (`git -C ... checkout -- patches/`)
  never runs: the copied submodule's `.git` points at a gitdir outside the
  copy, so it fails silently; harmless while each build gets a fresh copy.
  Our `retroarch-patch-0016` reuses the number of upstream's deleted 0016, so
  an upstream change to that file will conflict in a merge.
- **SDL2**: `sdl2-patch-0005-odroidgoa-rotate-cursor` (2023, against 2.28)
  applies with fuzz 1; regenerate it. `build_sdl2.sh` copies this repo's 0004
  and 0005 in as 0005 and 0006, next to the core builds' own different 0005
  (`drm-connector`); both edit `SDL_kmsdrmvideo.c` and the build works only
  because the glob sorts `d` before `k`. Name them as they apply. Its comment
  about "the odroidgoa skip logic in sdl2.sh" describes logic our sdl2.sh no
  longer has. `build_sdl2_ondevice.sh` applies the core patches before the
  rotation and never 0008, so a rebuild on the device loses the scaled modes:
  bring it up to date or delete it.
- **Kodi**: its key is a constant bumped by hand, and `build_kodi.sh` has no
  `verify_action`; kodi-install's "There was an issue applying" is not one of
  the messages `scripts/audit-components.sh` looks for.
- **ScummVM**: `build_scummvmsa.sh` keyed on christianhaitian's network copy
  of the recipe (v2026.4.0) while our fork built v2026.3.0 — fixed on
  2026-10-28 for it and seven more recipes (KNOWN-ISSUES, the build cache).
- **Patches without a header** (what and why): `azahar-patch-001`,
  `retrorun-patch-0002`, `ppsspp-patch-010`, the core
  builds' `sdl2-patch-0005-drm-connector`, this repo's `sdl2-patch-0004` and
  `-0005`, `kodi-patch-001`; and upstream's `gametank-002`,
  `flycast-patch-makefile` and `ecwolf-001` as we edited them for the A53
  (KNOWN-ISSUES.md has the why). `azahar-009` and `-010` are GammaOS's and
  upstream's code under "From: dArkOS RG52 Mini port", where 015 names
  GammaOS. A header changes the patch and so the key: add one when the patch
  is next touched.
- **Rotation patches the rotate layer made idle**: `ppsspp-patch-010` (the
  layer gives PPSSPP a landscape swapchain; KNOWN-ISSUES.md,
  VK_LAYER_DARKOS_rotate), a candidate for removal once checked on the
  device. `flycastsa-patch-004` and `dolphinsa-patch-011` went with flycast
  2.7 and Dolphin 2609a.

## Found while testing 1.2 (2026-10-18)

* **ScummVM's MIDI device** — done in 1.4: ScummVM is built with
  FluidSynth and the config names Debian's FluidR3_GM soundfont
  (KNOWN-ISSUES, "ScummVM opened every game on a dialog").
* **Speaker volume.** The DAC stays at −20 dB, which is what keeps the
  low-battery reset away (KNOWN-ISSUES). If the speaker is to get louder,
  take the battery-dependent limit the GammaOS port is writing for the rk817
  codec rather than raising the DAC.
* **`create_image.sh` packed every `*.img` in the build directory** into 7z,
  so OTA base images kept next to the build cost a few minutes and 4 GB each
  per build — fixed in 1.9 (0adb2f5): only the image the build made is packed.
* **`ota/make-ota.py -o DIR`** fails at the very end, after three minutes of
  comparing, when DIR does not exist. Create it first, or let the script.
* **`retroarch32` with `parallel_n64` ignored SIGTERM** in the test harness:
  systemd killed it after 90 s. The exit hotkey was not tried; worth a look.
  (Since then the same with mupen64plus_next, 2026-10-25, see "libmali
  g29p1-5"; ES's unit now stops after 10 s.)

## Nintendo 3DS: Azahar is in (2026-10-20)

`azahar_libretro` (2126.1.2 with GammaOS's azahar-nano) with clang and PGO,
RetroArch on vulkan for it, the large screen layout, the `n3ds` alias and our
nes-box folder (KNOWN-ISSUES). Left:

* **Our part of the profile comes from one game.** GammaOS's part covers six,
  but only where their code and ours compile alike. Train ours on two or three
  more (a 3D one with many effects, a 2D one) and merge them:
  `llvm-profdata merge -weighted-input=<w>,<file>`, with weights that give each
  part about the same total count (`llvm-profdata show --detailed-summary`).
  The recipe names the file.
* **A new profile needs the chroot's paths.** clang names file-local functions
  in a profile by the path of their source. Ours was trained from a tree on
  the host, and the image builds in `/home/ark/rk3562_core_builds/azahar`
  in the chroot: the recipe's run there (2026-10-21, 573 min under qemu,
  exit 0) made a core 600 KB larger than the measured one, without the
  profile of those functions (6% of its counts). The profile now carries
  the chroot's paths, and a host build from that path matches the measured
  core (`.text` within 64 bytes). For a new one: `llvm-profdata merge
  --text`, the training tree's path replaced, merged back; ARMSX2's has the
  same treatment.
* **How well a profile fits the code:** build with `-fprofile-use=<it>
  -Wno-everything -Wbackend-plugin -Wno-error=backend-plugin -mllvm
  -pgo-warn-missing-function`, with the externals' `-w` taken out of
  `externals/CMakeLists.txt` (it reaches everything built against boost).
  clang names each function whose code changed since training (hash mismatch,
  its data dropped); their share of the profile's counts (`llvm-profdata show
  --all-functions --counts`) is what is lost. GammaOS's profile lost 44%.
* **More games.** Super Mario 3D Land was played; Castlevania's intro and
  Luigi's Mansion's start were measured (below). Check a heavier one
  (Monster Hunter, Zelda) and what speed it reaches.
* **azahar-nano's switches:** their defaults were measured, and on
  Castlevania the stereo skip and the GPU flush lag (below). Since
  006-008 (2026-10-23) the core is set up as GammaOS's frontend sets it
  (KNOWN-ISSUES, "GammaOS's settings").
* **Presenting on a thread of its own.** With both eyes drawn Super Mario 3D
  Land runs at 42 here with the GPU 64% busy, at 50-58 on GammaOS with the
  same GPU work: the core waits about 15 ms a frame inside RetroArch's
  present (acquire of the next swapchain image), and the emulation does not
  go on meanwhile. GammaOS's azahar-nano presents on its own thread and shows
  the newest frame. Right eye off (the default) it is 60 either way; a game
  heavier on the GPU would show it again.
* **The libretro core's Vulkan device has few extensions.** RetroArch lets the
  core create the device (`CreateVulkanDevice` in `libretro_vk.cpp`), and it
  enables only swapchain, image format list, external host memory, tooling
  info and custom border colour. The renderer then finds no function pointers
  for extended dynamic state or timeline semaphores and goes without
  ("disabling" in the log), so each shader pair needs a pipeline per fixed
  state, where GammaOS on Mali makes cull, depth, stencil and blend dynamic:
  more pipelines to build and cache. It also logs "Enabling extension:
  VK_EXT_index_type_uint8" and uses 8-bit indices on a device that never
  enabled it; Arm's driver takes them.
* **The JIT warm-up does nothing yet.** `azahar-patch-007` sets
  `gammaos_jit_warmup` as GammaOS's frontend does, but only that frontend
  calls `GammaJitWarm` (at boot) and `GammaJitSave` (every 30 s and at exit);
  core.cpp calls the warm-up only after its own state load, which the libretro
  core does not use. No list is written (`jit/` under the user directory).
  Calls in `retro_load_game`, `retro_unserialize` and `retro_unload_game`
  would give the faster first seconds after a boot or a state load.
* **A newer azahar-nano** means a new `azahar-patch-000`: the diff of their
  tree against the tag the recipe builds (2126.2 since 1.4) with its
  submodules, made as its header says, then 001-029 and 034 checked on top
  (009, 015, 019 and 020 are azahar-nano commits a newer 000 would already
  have).
* **At 600 MHz**, a CPU cap used only for measuring, every build (2126.2 too)
  stops drawing about a minute into Super Mario 3D Land. Not seen at 816 MHz
  and up.

## Build: what still runs under qemu (2026-10-21)

ARMSX2 and Azahar compile with the amd64 build of the chroot's clang now
(BUILDING.md, "Compilers that run natively in the chroot"); Azahar's core went
from 573 minutes to 11 with the same code. The bootstrap and the dependency
stage, nearly four hours, come from a copy when nothing they are made of has
changed (BUILDING.md, "The chroot from the cache"). Left under qemu, largest
first, with the times of the 2026-10-19 build:

* **cleanup_filesystem.sh**, 2 h 6 min. Most of it goes to the loops over
  `needed_packages*.txt` that put back what the removal of the dev packages
  took: a dpkg -s and an `apt-mark manual` for each line, each a start of apt
  under qemu. One `dpkg-query` and one `apt-mark` for each list would leave the
  installs alone.
* **The 32-bit chroot**, 1 h 13 min: `setup_arkbuild32` debootstraps it and
  runs `build_deps.sh 32` and SDL2 in it on every build. It is only for
  building; a copy kept as the 64-bit one is would do.
* **Recipes that build with gcc.** Debian's gcc-14-aarch64-linux-gnu is the
  same compiler built as a cross compiler; whether its output matches the
  native gcc's has to be checked as Azahar's was, component by component.
* **cmake and ninja themselves**: Azahar's configure took 5 minutes under qemu.
  Kodi's 71 addons spent most of a 43-hour build there (KNOWN-ISSUES); it is
  cached, so this matters only when it has to be built again.

## Dolphin on malisx2: why it did not start (found 2026-10-26, fixed in 1.3.1)

1.3 left Gamecube out of the systems that offer MALISX2: Dolphin did not
start on malisx2. Two causes, both fixed (KNOWN-ISSUES.md, "Dolphin on
malisx2"):

- **No occlusion query pool.** Dolphin's Vulkan PerfQuery (`VKPerfQuery.cpp`)
  makes 512 occlusion queries at start and fails the backend without them;
  malisx2 on the job manager had timestamp pools only (`mali_jm_query.c`), so
  `vkCreateQueryPool` said VK_ERROR_FEATURE_NOT_PRESENT. The pool is only used
  with `PerfQueriesEnable` on (off unless a game's settings turn it on).
  Fixed twice: malisx2 0488ddb accepts the pool (every result 0 samples), and
  `dolphinsa-patch-014` runs Dolphin without perf queries when a driver
  refuses it. Found with Dolphin's log on the console
  (`-C Logger.Options.WriteToConsole=True -C Logger.Logs.VIDEO=True`).
- **A GPU fault in ND Demo.** Past the pool (a test layer handing Dolphin a
  timestamp pool), ND Demo's first draw into the EFB faulted the GPU at
  Dolphin's 48 MiB vertex stream buffer + 0xFFFFFFF0. Without geometry shaders
  and wide lines Dolphin expands lines in the vertex shader and reads the
  other end of a line as `input_buffer[vertex_id - 1]`; malisx2's v7 Vertex
  job, without IDVS, shades every index in [min, max], those no index uses as
  well, and for one of them that read was index -1. malisx2 80994d9
  bounds-checks storage-buffer reads in v7 vertex shaders (found by the
  malisx2 session).

Checked on the console with patch 014's build over the image's Dolphin
(2026-10-26): ND Demo on libmali 37 fps, no errors; on malisx2 1.3 Dolphin
starts and Metroid Prime runs (31 fps), ND Demo faults as above; on malisx2
80994d9 ND Demo 41 fps, no errors. Metroid Prime on 80994d9 with the image's
Dolphin: 39.6 fps (the malisx2 session).

**What the bounds checks cost ARMSX2**, which expands sprites in the vertex
shader too: none measurable. The image's ARMSX2 through ES's command, after a
reboot, three rounds in turn, malisx2 3a8c885 against 80994d9 (both LTO and
the profile, as the image builds it), fps by the kernel's flips:

| | 3a8c885 | 80994d9 |
|---|---|---|
| Jak and Daxter's intro, frames 300-1850 | 32.91 / 36.04 / 35.16 | 35.62 / 35.30 / 35.51 |
| God of War demo from a savestate on the ship, frames 100-1500 | 21.71 / 21.96 / 22.19 | 21.72 / 22.28 / 21.43 |

Frame times' p95 and p99 are the same (they fall on the 16.7 ms grid). The
savestate is new (the owner's earlier one went with the card's reflash):
`T:\Dump\RG52Mini\dArkOS\malisx2\states\gow-ship-20261026.p2s`, made on
libmali at the start of the ship level, Kratos standing in the rain. The
bench is in that folder's `tools/ps2-bench/` (`drv-ab.sh`).

Open: other GameCube games on malisx2; whether a game that relies on perf
queries (with `PerfQueriesEnable` in its settings) misbehaves with results
of 0.

## PS2: sound in heavy games like Azahar's realtime audio (2026-10-26: a setting was enough)

The owner's idea, after Azahar's realtime audio made a 21 fps 3DS game sound
much better (KNOWN-ISSUES.md, Azahar): in a PS2 game running below full
speed the sound breaks up the same way. Read in ARMSX2 a7ad453 (the image's):

**How the sound is paced.** The SPU2 mixes one 48 kHz sample per 768 IOP
cycles of emulated time (`TimeUpdate` in `pcsx2/SPU2/spu2sys.cpp`,
`TickInterval`), called from the IOP whenever it touches the SPU2 and from
`SPU2async`. The samples go to an `AudioStream` (`pcsx2/Host/AudioStream.cpp`,
Cubeb), which a host callback drains at 48 kHz of real time. Time stretching
(SoundTouch, `SyncMode = TimeStretch`, the default) is on: when the game runs
slow the buffer empties, its tempo follows the buffer's fullness, and the
sound slows down with the game instead of stopping. When the buffer runs dry
anyway, the stream plays silence until it has refilled 1/32 of itself
(`ReadFrames`, `m_filling`): that is the breaking up.

**The cause here: our ini set nothing of it.** `PCSX2.ini.rg52mini` had
`[SPU2/Output] OutputModule = cubeb, Latency = 100, SynchMode = 0`, the old
SPU2-X keys; ARMSX2 reads `Backend`, `SyncMode`, `BufferMS`,
`OutputLatencyMS` (`Pcsx2Config::SPU2Options::LoadSave`,
`AudioStreamParameters::LoadSave`), so it ran on its defaults: a **50 ms**
buffer target where 100 was meant, while frames here often take 80-120 ms
(God of War's ship: p95 116 ms) and the IOP makes sound only while the
emulation advances.

**Fixed with the setting (2026-10-26):** the owner listened to God of War
with `BufferMS = 150`, then 100: both sound right, and 100 stays (less
latency). The templates now carry `Backend = Cubeb`, `SyncMode =
TimeStretch`, `BufferMS = 100`; `standalone-pcsx2sa` adds `BufferMS = 100`
once to an ini made from the old template (flag `.spu2-buffer-100` next to
it, as `.selfread-defaults`), so a value set by hand stays. ARMSX2's SDL
frontend writes `OutputModule = sdl` into an ini that lacks it
(`pcsx2-sdl/Main.cpp`); nothing reads it.

Not done, as the owner decided the setting is enough; kept for the record:

**Azahar's way, for the SPU2: possible, as a patch.** Azahar makes its HLE
DSP's audio tick follow the frame time, so a slow game still makes a frame's
worth of sound per frame of real time. The SPU2's equivalent is a
`TickInterval` shorter than 768 while the game is slow: 768 x speed, the speed
from the frame time (`PerformanceMetrics::GetSpeed`, or better a loop on the
output buffer's fullness: shorten the interval while the buffer is below its
target), clamped to 1/4-1, never longer than 768 (fast forward has its own
nominal rate). What it would do:
- Voices advance per mixed sample, so pitch is right and sampled sound (sound
  effects, streamed music and speech) plays at real speed. Music a game
  sequences itself on the IOP (note on/off from its own timers) keeps the
  game's slowed tempo at the right pitch.
- Streams are read faster in emulated time: SPU2 IRQs at buffer addresses come
  sooner, so the game's IOP driver must refill sooner. The IOP is mostly idle
  and the disc far faster than an ADPCM stream, so it should keep up; AutoDMA
  input (`ReadInput`) is the same. Where it does not, stale data plays.
- Sound can run ahead of the picture (lip sync, cutscenes timed by the
  stream); an FMV player that syncs video to its audio would drop frames.
- Emulation is no longer deterministic: the IOP sees the SPU2 at timings that
  depend on the host's speed, so benchmarks between fixed frame numbers need
  it off.
It would be an option (`[SPU2/Output] RealtimeAudio`), time stretching
staying for the jitter.

## PS2: EE cycle rate below -3 (2026-10-29: in the menu for 1.4, the default unchanged)

ARMSX2 says at start that the cycle rate is not at its default and may cause
slowdown: our `PCSX2.ini` sets `EECycleRate = -3`, `EECycleSkip = 1` (from
bmdhacks 067a27d). The warning stays (the owner). -3 is the lowest the build
takes: `MIN_EE_CYCLE_RATE` in `pcsx2/Config.h`, `kMinSelector` in
`EECycleRateController.cpp`; upstream PCSX2 stops there too (50%). The arm64
recompiler counts `(5 - 2*(rate+1))/32` of a block's cycles where the default
counts 4/32 (`scaleblockcycles_calculation_for`), so the EE runs at 44% of its
clock at -3, 36% at -4, 31% at -5, 27% at -6.

Measured with a7ad453 and its profile, built with both limits at -6
(`armsx2-cyclerate-min6.patch`, the session's scratchpad), malisx2 7732b3a
with FP16 off, as ES starts it, two rounds in opposite orders, 75 s each.
fps is frames the game drew a second (SkipDuplicateFrames is on); speed is
ARMSX2's PerfLog "fps", emulated vsyncs a second, from its second line
(about 30-60 s in, after the state is loaded); 50 is full speed for these PAL
games:

| rate/skip | 0/0 (ARMSX2's default) | 0/1 | -1/1 | -2/1 | -3/1 (ours) | -4/1 | -5/1 |
|---|---|---|---|---|---|---|---|
| God of War, ship, fps 100-1500 | 22.04 | 24.53 | 24.12 | 23.49 | 22.77 | 22.50 | 23.86 |
| speed | 19.4 | 22.2 | 22.9 | 24.2 | 25.7 | 29.0 | 35.7 |
| God of War, owner's save, fps | 24.35 | 26.88 | 27.24 | 25.55 | 24.29 | 25.81 | 24.90 |
| speed | 18.5 | 21.8 | 23.0 | 24.1 | 25.0 | 30.8 | 33.4 |
| Jak's intro, fps 300-1850 | 32.21 | 32.50 | 35.11 | 36.94 | 35.35 | 37.30 | 43.52 |
| speed | 21.1 | 25.5 | 26.4 | 26.4 | 34.4 | 36.2 | 40.1 |

God of War: the lower the rate, the faster the game's own time runs (35.7
against 25.7 at -5, +39%; from the owner's save +34%) at the same frames a
second: the game draws a frame every more vsyncs, so it moves faster but no
smoother. Higher rates draw more frames of a slower game (0/1: 8-11% more
frames, 14% less speed than -3). Jak gains both: at -5 23% more frames and
17% more speed. `EECycleSkip = 1` alone is worth 8-11% of both (0/0 against
0/1). The screen at the end of every run shows nothing broken; in 75 s Jak at
-3 and -5 got further into the intro than at 0.

Not checked: whether games break with the EE this slow (their logic, cutscene
and sound timing, games that count on CPU time); only two games, 75 s each,
sound off. a7ad453's `DynamicEECycleRate` (off; AutoTune can turn it on, and
it needs `EECycleSkip = 0`) lowers the rate by up to two steps on its own.

**Taken (the owner, 2026-10-29): -4, -5 and -6 in the menu, the default
stays -3, the user chooses.** `pcsx2/patches/pcsx2-0005`: both limits at -6,
FullscreenUI's list from "27% Speed", the governor's floor kept at -3 (or it
would have taken our -3 down to -5 when AutoTune turns it on), and VU0's
micro programs charged at -4..-6 as the EE's blocks are, (5 - 2*(rate+1))/4,
where the switch in `mVUtestCycles` and `VU0microInterp.cpp` left them at
100% for a rate it did not know. The numbers above are from the scratch
patch, with VU0 at 100% below -3. With `pcsx2-0005` itself, the same way
(two rounds, opposite orders):

| rate/skip | -3/1 (ours) | -4/1 | -5/1 | -6/1 |
|---|---|---|---|---|
| God of War, ship, fps 100-1500 | 22.49 | 22.46 | 22.62 | 23.94 |
| speed | 26.3 | 29.5 | 33.5 | 38.8 |
| God of War, owner's save, fps | 24.64 | 24.54 | 25.16 | 25.06 |
| speed | 25.9 | 29.4 | 33.7 | 37.5 |
| Jak's intro, fps 300-1850 | 35.47 | 38.36 | 44.20 | 46.36 |
| speed | 34.5 | 35.8 | 40.0 | 41.5 |

-6 runs God of War's time 43-48% faster than -3 at the same frames, and Jak's
intro draws 31% more frames. The screens at the end of the runs are whole. The
menu checked on the console: the list reads 27%, 31%, 36%, 50% ... 300%, the
-5 set in the ini shows as 31%, and choosing 27% wrote `EECycleRate = -6`.

## PS2: the GPU gets the heat; what else was tried (2026-10-22)

Measured as in the next section (fps between fixed frames, builds in turn, after a
reboot), on the charger at 99%, the SoC at 67-81 C: Jak and Daxter's intro (frames
300-1850) and God of War's demo resumed from the owner's savestate on the ship
(Continue pressed at 15 s, frames 600-2000).

**Where the time goes** (`perf`, the recipe's build with a JIT perf map):
- Jak's intro waits on the EE thread: 92% of a core, half of it JIT; `spu2Mix` is
  15.6% of the thread, all IOP and SPU2 work about a third. GS is next (58-92%).
  Both run 0.44-0.47 instructions a cycle with 4-5 million L2 refills a second:
  they wait on memory.
- God of War waits on the GPU: 80-93% busy, while the thermal governor
  (`power_allocator`, its trip at 75 C) holds it at 300-900 MHz, mostly 400-700,
  and the CPU stays near 2 GHz.

**Kept: `gpu-cpucap`** (`scripts/`, started by perfmax for every game under the
performance and overclock governors, stopped by perfnorm). The CPU and the GPU
share one thermal budget. With the CPU capped at 1608 MHz, God of War's GPU
stayed at 900 MHz and the SoC at 74 C: 28.36 fps against 25.33 (+12%); the same
cap cost Jak's intro 11% (31.06 against 34.89), where the GPU is 30% busy at 900
MHz. So the cap follows the GPU: every 2 s the CPU's limit goes a step down while
the GPU is 80% busy or more and the thermal governor holds it (its devfreq cooling
device in a state above 0), and a step up while the GPU is under 60% busy or the
SoC is 5 C under the first trip. A CPU taken too low starves the GPU, whose load
then falls and stops the steps, so how far it goes is found on the device and in
the room, down to 1200 MHz at the most; the CPU's top (2208 MHz under overclock)
is put back when the game ends, before perfoc takes boost away. The top comes
from `cpuinfo_max_freq`: `scaling_max_freq` reads the thermal governor's limit
as well (policy->max on 5.10), so a game started on a hot device would have
taken the held frequency for the top and kept it after the game.
- GammaOS ported it (Android, same kernel) and measured Minecraft on a hot
  console (78-83 C), four ABBA pairs of 3-minute windows: under its "max" mode
  32.6 fps against 29.8 (+9%, every pair), the GPU at 835 MHz on average
  against 472; under schedutil 33.8 against 33.6, no difference (that scene
  waits on its main CPU thread). It runs there by default in Normal, Max and
  Overclock, and replaced the fixed 1416 MHz "3D Games" mode.
- Charging, its first version (a 1608 MHz floor, the PS2 launcher only), two
  rounds: God of War 28.02 and 28.19 against 27.03 and 24.96; Jak 34.69 and 34.60
  against 34.02 and 34.67, its limit untouched.
- On a full battery (no charging current, no throttling but in God of War's
  heaviest moments), two rounds each:

| Scene | performance | overclock | performance + cap | overclock + cap |
|---|---|---|---|---|
| God of War, frames 600-2000 | 28.91, 27.58 | 29.51, 29.28 | 28.68, 28.23 | 29.27, 28.92 |
| Jak's intro, frames 300-1850 | 34.38, 34.99 | 35.80, 35.66 | 34.23, 34.63 | 35.19, 35.98 |
| Doom 3 (the port), arrival scene | 11.38, 11.43 | 12.28, 12.26 | 11.43, 11.40 | 12.26, 12.23 |

  The cap took God of War's CPU to 1800-1608 MHz under performance and left the
  others alone: no change either way when cool. Overclock gives 3-4% in the PS2
  games and 8% in Doom 3, which waits on the GPU (1000 MHz there); under its trips
  (83/93 C) the GPU was not held, and the cap stayed at 2208.
- Doom 3 is measured on its first level (`+map game/mars_city1`), whose arrival
  scene runs on the game's clock: fps over 90 s from 5 s after the level's load.
  Its timedemo cannot be used: dhewm3 stops `demo1` with "Bad render demo token".
- The devfreq `max_freq` is the governor's limit while it throttles, so the cap
  asks the cooling device instead: one read of `max_freq` at a hot start would
  take the held frequency for the GPU's top.

**Kept: the masked GS memory clears prefetch a kilobyte ahead**
(`pcsx2-0003`). In God of War the function fell from 3.9% to 2.8% of the
samples; clearing a 640x448 frame out of the caches on the device: 468 us
against 617 (-24%), 2 and 4 KB ahead the same, `PRFM PSTL1STRM` -11%, storing
the three low bytes of each 24-bit pixel without loading (ST3 lane stores)
+37%. The memory written is the same; the frame rates do not show it (God of
War waits on the GPU), but nothing gets slower.

**Kept: ARMSX2 chooses how a draw reads its own target** (2026-10-23). The
template had `DisableFramebufferFetch = true` and `OverrideTextureBarriers = 0`
since June, set for the bmdhacks PCSX2 fork ("artifacts on Mali g29p1"). On
ARMSX2 they force its slowest road on Mali, `self-read road = copy`: every draw
that reads the target (Mali blends in the shader, so many do) copies it and
breaks the render pass. The driver has rasterization-order attachment access,
and ARMSX2 left to itself (both at their defaults, false and -1) reads the
destination in the tile: `self-read road = in-pass, driver-ordered, in-tile fetch`.
God of War from the savestate, GPU held at 600 MHz and CPU at 1608 MHz (under the
thermal limit), 10 s of Mali job trace, two rounds:

| Road | GPU per frame | fragment jobs (passes) per frame | fps |
|---|---|---|---|
| copy (the old template) | 30.8, 30.5 ms | 74.6, 73.7 | 25.2, 25.1 |
| in-tile fetch (defaults) | 26.3, 22.5 ms | 53.9, 54.1 | 26.5, 26.7 |
| barriers, no fetch (`DisableFramebufferFetch = true`, -1) | 28.9, 28.1 ms | 56.0, 56.1 | 25.5, 25.4 |

At the usual clocks, hot (76-80 C, the GPU held by the thermal governor), the
fps barely move: Jak's intro 34.60 and 34.72 against 34.11 and 34.43, God of War
27.46 and 26.88 against 27.50 and 26.08. The GPU does 15-27% less work a frame,
which shows as speed only where it is the limit, and as heat everywhere. No
artifacts on either game's screens (taken at different moments, not compared
pixel by pixel). `OverrideTextureBarriers = 0` alone keeps the copy road
whatever fetch is set to: the in-tile read comes only with barriers
(`GSSelfReadRoadPolicy.h`). Only the RG52 Mini's template is changed. An ini
already made from the old one on /roms is put on the defaults by the launcher
(`standalone-pcsx2sa`) once, on the first PS2 game after the update: it leaves
`.selfread-defaults` beside the ini, so a value set by hand later stays. A flag
rather than the ini's date against the update's: an OTA unpacks its files with
the build's times, and the clock on exFAT is local time.

**Tried, not kept** (the change against the same build without it):

| Change | Jak's intro | God of War |
|---|---|---|
| ARMSX2's IOP thread, forced on four cores | +0.8% | about -4% |
| the same, a 2 us idle watch, the largest lag | +1.3% | about -4% |
| the same, asleep until the EE is half the lag ahead | +0.7% | about -5% |
| GS multi-threading (`GSBackThreadMode = 1`) | -1.3% | -1% |
| transparent huge pages (a 5.10.226-thp kernel, `always`, shmem too) | +1.3% | -1.4% |

- The IOP thread watches the EE's watermark for 500 us before it sleeps, and the
  EE publishes every few: 64% of a core, taken from GS, MTVU and Mali's thread,
  and from the GPU's share of the heat. In God of War, which streams from the
  disc through the IOP, the EE also waits on it.
- Huge pages were in use (250 MB anonymous, GS memory's 4 MB of shmem): TLB
  misses are not what costs. The image's kernel config is unchanged.
- `spu2Mix` is flat: all 48 voices every sample.
- DDR runs at its top, 928 MHz, during games already (perfmax).
- ARMSX2's **AutoTune** (on by default, off for these measurements) has the IOP
  thread and GS multi-threading among its levers, and keeps one only where it
  measured a gain.

Left:
* **`gpu-cpucap` was measured on the RG52 Mini alone**, and in PS2 games and
  Doom 3. Dolphin's ND Demo waits on the CPU (the GPU 45% busy at 900 MHz), so
  the cap does nothing there.
* **`pcsx2-0003` changed `ClearGSLocalMemory`**, so the profile no longer fits
  it and clang builds it without; retraining would put that back.
* **`spu2Mix` runs every voice every sample**, stopped ones too (their addresses
  still move and can raise IRQs). A faster path for stopped voices has to keep
  that timing exact.

## PS2: ARMSX2 with a profile and ThinLTO (2026-10-21)

ARMSX2 replaced the old PCSX2 fork (KNOWN-ISSUES). `build_pcsx2sa.sh` builds
it with clang 19, a profile trained here (Jak and Daxter's intro, its menus,
the BIOS screens, and since 2026-10-21 the owner's play, below) and
`LTO_PCSX2_CORE`, ARMSX2's switch for ThinLTO of the
core. Measured as in the next section: fps over frames 300-1850 of the PAL
intro, the SDL frontend on Vulkan, volume 0, ES stopped, and ARMSX2's AutoTune
off (it changes settings while the game runs). Each series rebooted first and
ran its builds in turn, three rounds; the base is ARMSX2 with the old recipe's
flags (`-march=armv8-a -moutline-atomics -O3`) and no profile.

| Build: the base flags and | Series 1 | 2 | 3 | 4 |
|---|---|---|---|---|
| nothing (base) | 31.59 | 31.29 | 31.54 | 31.49 |
| the profile | 33.23 | | | |
| the profile, `-mcpu=cortex-a53` | 33.98 | 33.75 | 33.70 | 33.30 |
| **the profile, ThinLTO (the recipe)** | | **34.28** | **34.06** | **34.09** |
| the profile, ThinLTO, `-mcpu` | 33.95 | | | |
| ThinLTO | | 31.96 | | |
| ThinLTO, `-mcpu` | 31.90 | | | |
| the IOP thread forced on | | 30.58 | | |
| the profile, `-mcpu`, `-mno-outline-atomics` | | | 33.70 | |
| the same, `-fomit-frame-pointer` | | | 33.76 | |
| the profile, ThinLTO, `-mno-outline-atomics -fomit-frame-pointer` | | | | 34.05 |
| the same, `-mcpu` | | | | 33.98 |
| the profile, `-mcpu`, SPU2 `LightweightMode` | | | 34.13 | |

The recipe's build is 8.6% faster than the base (34.1 against 31.4); the
profile alone gives 7%, ThinLTO without it 1.5-2%. Runs of one build spread
by 1-2%.
- **`-mcpu=cortex-a53`** gains nothing with the profile and LTO; without a
  profile it lost 2.4%. `-mno-outline-atomics` (the A53 has no LSE, so every
  atomic goes through a helper that checks for it) and
  `-fomit-frame-pointer` changed nothing measurable either.
- **The IOP thread** (forced on in a test build; ARMSX2 turns it on only with
  six cores or more) costs 2% on four: it takes a core from the EE, GS and
  MTVU threads.
- **`LightweightMode`** (`[SPU2/Output]`, skips the reverb) gained 1.3% over
  the same build in the same series, within the spread, and changes the
  sound. Not set.
- **Where the time goes** (`perf`, 30 s of the intro, the profile build): the
  EE thread 40% of the busy samples, GS 28%, MTVU 12%, Mali's driver thread
  9%. About half the EE thread is ARMSX2's own code, and 39% of that is audio
  (`spu2Mix` 25%, reverb 6%, TimeStretch 4%). In GS: vertex kicks 13%,
  `GSState::Transfer` 13%, `GSRendererHW::Draw` 10%, and about 12% in the
  software rasteriser, which the GameIndex's `cpuSpriteRenderBW: 4` for Jak
  asks for (a correctness fix, kept).
- **Hot device.** It was on the charger: the SoC at 80-82 C during runs, the
  GPU held at its lowest step by the thermal governor and the CPU at times at
  1608 MHz. The absolute numbers belong to that; the builds ran in turn, so
  the differences hold.
- **Off the training.** A savestate in Jak and Daxter's opening cutscene
  (after New Game, in the game engine; `armsx2-sdl --state-from-file`
  resumes it), frames 100-800, three rounds: base 21.29, the profile and
  `-mcpu` 23.84 (+12.0%), the recipe's build 24.48 (+15.0%); over frames
  100-1500, which the first base run after the reboot fell short of, +11%
  and +14%. The profile helps more here than on the intro it was trained
  on. The cutscene is heavier than the intro (21-24 fps).
- **Presses from a script have to be written again while held.** The
  joystick driver polls B, X, Y and the d-pad and reports their real state
  every 20 ms, so a press written into its evdev node (as rg52remote does)
  is released again within 6-20 ms; A and Start it leaves alone. ARMSX2 saw
  some of those short presses and Jak none, so at first the d-pad, Select+X
  and Select+R1 seemed dead. Written again every 3 ms while held, they work:
  the pause menu (`pcsx2-0001`) opens on ARMSX2 started from ES, stays, and
  Resume goes back to the game.
- **The owner's play in the profile** (2026-10-21). An instrumented build
  (`-fprofile-generate`, the same tree at `/home/ark/armsx2`) was
  bind-mounted over `/opt/pcsx2/bin/armsx2-sdl` behind a script that runs it
  under another name: killer_daemon's hotkey sends `pkill` and at once
  `kill -9` to what `pidof` still finds by that name, and a profile is
  written only on a clean exit, so the script passes the SIGTERM on and
  waits. The owner played Jak and Daxter, God of War's demo, Burnout 3's
  demo and the Sopranos disc (its BIOS screen, a minute and a half). Merged
  with `-weighted-input` so that the old profile, Jak, God of War and
  Burnout have about the same total count each (17, 10, 26, 34; Sopranos 10,
  its own size). The core is 340 KB larger with it. Three rounds of each in
  turn after a reboot, old profile against new: Jak's intro (300-1850)
  34.57 and 34.31, Jak's opening cutscene (100-1500) 24.86 and 24.79, God of
  War on the ship from the owner's savestate (600-2000) 26.25 and 26.36: all
  within the spread. What other games run hot, the profile from Jak's intro
  covered already: the recompilers, GS, SPU2 and the VUs are ARMSX2's own
  code, and a game's own code runs as JIT output, which clang never sees.
  The new one is kept: it is trained on the owner's games and costs nothing
  measurable. The God of War savestate was made in the game's pause menu
  (50 fps, PAL's limit); the harness presses Cross 15 s after the launch.

Left:
* **The chroot's build was not measured.** The recipe ran in the arm64
  chroot on 2026-10-21 with the amd64 clang (`xtool.sh`), in 7 minutes.
  With the first profile its binary (clang 19.1.7) was 3.7 KB larger than
  the host cross-build of the same tree, profile and flags (19.1.1) that
  the numbers above are for.
* **Burnout 3's demo disc** opens from its `.bin` (the owner played it,
  2026-10-21), but from its `.cue`, which ES lists too, ARMSX2 exits at
  once (earlier: "Opening CDVD... VMManager::Initialize failed"). Not
  looked into.
* **No `patches.zip`.** ARMSX2 logs "Failed to open patches.zip. Built-in game
  patches are not available": PCSX2's per-game patches (pcsx2_patches) are a
  separate download, not in the source, and the old fork's build lacked them
  too. GameIndex.yaml's fixes do apply. **In 1.9** (23f58f5: the
  recipe zips pcsx2_patches at a pinned commit; "Upstream updates for 1.8").

## Heavy emulators: compiler flags measured, none kept (1.3, 2026-10-20)

Measured on the 1.3 test build (OTA from 1.1), volume at 0, no input, ES
stopped. Frames are counted by the kernel (ftrace `drm_vblank_event_delivered`,
one per flip of GL, RetroArch KMS or Mali's Vulkan display alike); it matched
Dolphin's own counter.

| Game | Emulator | FPS | Busiest thread |
|---|---|---|---|
| PS2 Jak and Daxter (PAL), intro | PCSX2 | 42-48, 17-18 in its heaviest part | EE 95% |
| GC ND Demo | Dolphin | 40-41 | CPU 86%, video 76% |
| PSP FF Anniversary | PPSSPP | 60 | 46% |
| DC Crazy Taxi | flycast | 60 | 67% |
| Atomiswave kov7sprt, attract | flycast | 60 (30 on its title) | 79% |
| N64 AeroGauge | RetroArch32 parallel_n64 | 59 | 55% |

Only PS2 and GameCube run below full speed. `perf` (linux-perf from Debian
installed on the test device, not in the image) splits them:
- **PCSX2:** the EE thread is about half its own compiled code and half JIT.
  The compiled half is flat: the top function, `spu2Mix`, has 4.6%.
- **Dolphin:** the CPU thread, which holds the frame rate, is about 90% JIT.

**PCSX2 builds**, against the image's (gcc 14, `-O3 -march=armv8-a
-moutline-atomics`), in fps over frames 300-1850 of the intro:

| Build | Difference from the image |
|---|---|
| clang 18, same flags | -3% |
| clang + ThinLTO | -2% |
| clang + ThinLTO + `-mcpu=cortex-a53` | -1% |
| clang + full LTO + `-mcpu=cortex-a53` | 0% |
| clang + `-mcpu=cortex-a53` | -4% |
| clang `-O2` | -5% |
| gcc 14 + `-mcpu=cortex-a53` | -3% |
| gcc 14 full LTO | starts and exits at once (below) |

Spread between runs of one build is about 1.5%.
- **gcc LTO** links only with `common/FastJmp.cpp` built without LTO, because
  GCC LTO drops the symbols of its top-level asm. The binary then exits at start
  without a line of log. Not pursued, since clang's LTO gained nothing.
- **How it was measured.** Fps averaged over a wall-clock window cannot compare
  builds on a scripted intro: the faster one reaches a heavier part sooner, and
  a run at 1.6 GHz scored the same as at 2.0. Fps between fixed frame numbers
  of the deterministic intro does see the clock: -17% for -20% of it.
- **Thermal.** Runs go back to back only after the SoC cools below 62 C. The
  thermal governor holds 75 C, and a warm device lost 3% within an hour.

**Dolphin** is built with LTO already (`ENABLE_LTO=ON` in its recipe). The same
build with `-mcpu=cortex-a53` added ran the ND Demo at 41.0 fps against the
image's 41.5 (two interleaved runs each, spread about 1%): no gain either.

**Decision: no flag changes in the build scripts.** On the in-order A53 these
emulators wait on memory and JIT code, and the compiler does not reach either.
PGO stays the one untried option for them. It needs a training run in real
gameplay with the owner, and the flat profile leaves it little to work on.
Azahar (3DS) got it: a profile trained here took azahar-nano from 24.7 fps to
30 (above; the GPU's limit then, half speed, until GammaOS's settings). So did PS2, with ARMSX2 in place of the old fork:
the profile and ThinLTO gave it 8.6% on the intro (above).

## PSP and Dreamcast: nothing to fix (2026-10-23)

Azahar and ARMSX2 had GPU settings for Mali that only their Android builds, or
an old template, left out here. PPSSPP 1.20.4 and flycast 2.6 have none:
- **PPSSPP:** its Mali workarounds go by the GPU's vendor (a tiler, two
  driver bugs), so they apply on Linux as on Android. The one Android-only
  rendering change, dropping destination alpha, is for unbuffered rendering
  (`SkipBufferEffects`), which is off.
- **flycast:** on Android it adds loading its own driver for Adreno, nothing
  for Mali, and the present mode is FIFO on ARM there as here.
- **`ppsspp.ini.rg52mini`** still has keys 1.20.4 no longer reads:
  `ForceMaxEmulatedFPS = 30`, `ShowFPSCounter`, `RenderingMode`,
  `DisableSlowFramebufEffects`. They do nothing; `InflightFrames = 2` (its
  default is 3) is read.

Measured as ES starts them, cool (58-67 C, no throttling, GPU 900 MHz, CPU
2016), 8 s windows of Mali job and flip trace, the screen grabbed after each:

| Game | Emulator | Scene | fps | GPU busy | GPU per frame | Busiest thread |
|---|---|---|---|---|---|---|
| Crazy Taxi | flycast, Vulkan, 640x480 | attract run in the city | 59.6-59.8 | 47-62% | 7.9-10.3 ms | 78-81% (render 39-44%) |
| Ape Escape Racing (demo) | PPSSPP, Vulkan, 2x | a race | 60.0 | 29% | 4.8 ms | 28% |
| Hot Shots Golf 2 (demo) | PPSSPP, Vulkan, 2x | on the course | 60.1 | 30-32% | 5.0-5.3 ms | 25-27% |
| Street Fighter Alpha 3 Max | PPSSPP, Vulkan, 2x | a menu (2D) | 60 | 22% | 3.6 ms | 9% |

All at full speed with room, so `InflightFrames` was not compared. flycast's
SH4 thread is the closer limit: in a heavier Dreamcast game the CPU runs out
before the GPU. The card's games are light ones; nothing like God of War:
Chains of Olympus or Shenmue was measured. A game that runs slow here is
compared with GammaOS on the same card, as Azahar was.

## Forks of the emulators read for speed (2026-10-24)

The emulators' forks and copies were read for speed changes: Chinese mirrors,
handheld vendors' trees, Dolphin's MMJ/MMJR/MMJR2(-VBI) and Ishiiruka, the
ROCKNIX/Batocera/Knulli package trees, and ARMSX2's 190 forks. Most of them
change only the UI.

### Settings, measured: none changed

Measured on 1.3 (20261024000117, by OTA from 20261020063016), as ES starts the
games, volume 0, cooled below 62 C before each run. Each figure is two runs
after a warm-up, fps between fixed frames.

* **ARMSX2 spin wait.** `WAIT_SPIN_MICROSECONDS` (`common/HostSys.cpp`,
  default 50 us) was tried at 2 and 10 us. A shorter spin does not help and
  costs Jak 2-3%.

  | Scene | 50 us | 2 us | 10 us |
  |---|---|---|---|
  | God of War savestate, frames 600-2000 | 29.69 | 29.69 | 29.52 |
  | Jak's intro, frames 300-1850 | 34.93 | 33.81 | 34.18 |
* **N64, standalone GLideN64.** The template's `[Video-GLideN64]` has
  `configVersion = 26`, the plugin's own is 29. On its first run GLideN64
  deletes the section and writes its defaults. Of the template's values, only
  two differ from those defaults and are not set by `n64.sh` with `--set`:
  `EnableLegacyBlending = 1` and `BackgroundsMode = 0`. Both are slower here.

  | Config (AeroGauge, frames 600-1800) | fps |
  |---|---|
  | GLideN64's defaults, as after the reset | 59.36, 59.36 (the game's cap) |
  | The template as version 29 (`MaxAnisotropy` renamed `anisotropy`, `EnableNoise` dropped) | 57.38, 57.56 |
  | The same with `EnableHybridFilter = False` | 59.02, 58.78 |

  The template stays as it is: the reset drops only the slower values. The
  first run on a fresh image compiles shaders (54.8).
* **Dolphin, ND Demo.** Frames 300-2400; base runs spread 2.7%. Nothing to
  change.

  | Setting | fps |
  |---|---|
  | As shipped | 45.76, 44.54 |
  | `EnableGPUTextureDecoding = True` | 45.82, 45.36 |
  | `ArbitraryMipmapDetection = False` | 44.97, 45.71 |
  | `SyncOnSkipIdle = False` | 43.92, 44.70 |

  The SoC reached 81-84 C by the end of each 75 s run.

### Code from them, taken (2026-10-24, in 1.3)

Each measured on the device against a build made the same way without it (the
A/B builds are not the image's: Dolphin and ARMSX2 cross-built with clang,
without LTO or the profile; Yaba Sanshiro in a trixie chroot with GCC 12, as
the image).

* **Saturn, Yaba Sanshiro: it crashed.** Resident Evil died with SIGSEGV about
  10 s in, BIOS or not. Patch 13: the dynarec kept values in w4-w6 across
  memory calls (devMiyax fixed most of it upstream in 57af8f86; AND_B, XOR_B
  and one register of LDC_SR_INC only here). Patch 12: the sound thread's
  timed wait got `ctime()`'s string as its deadline, failed with EINVAL and
  polled. Resident Evil, 90 s:

  | | fps | process | sound thread | 4 cores busy | end |
  |---|---|---|---|---|---|
  | 13 | 59.8, 59.9 | 186-195% | 98% | 49-51% | 78 C |
  | 12 + 13 | 59.9, 59.9 | 105% | 17% | 28% | 73-75 C |

  The review's other report, a wrong decode of a backward `bra`, was not
  checked.
* **Dolphin: patch 013**, PR #12319 (conditional branches stay in near code)
  and the `dcbz_l` line of #13929. ND Demo, frames 300-2400, three runs:
  45.33, 45.28, 44.81 without; 47.30, 47.36, 47.20 with #12319 (+4.8%);
  46.84, 47.12, 47.36 with both. The image's own build (GCC, LTO) did 45.33,
  45.61, 45.86. Dolphin builds under qemu in the image, about 3 hours.
* **N64 in RetroArch: `mupen64plus-ThreadedRenderer = "True"`** in the image's
  core options, and for updated devices `ota/hooks/1.3-mupen64plus-threaded.sh`
  adds it unless the user has set it. mupen64plus_next had no options set:

  | | AeroGauge 600-1800 | Zelda's title 600-2400 | 1200-3000 |
  |---|---|---|---|
  | defaults | 53.86, 54.06 | 53.05, 53.10 | 51.80, 51.80 |
  | ThreadedRenderer | 56.92 | 56.11, 56.11 | 57.42, 57.45 |
  | EnableCopyDepthToRDRAM Off | 55.05 | | |
  | HybridFilter False | 53.82 | | |
  | 320x240 | 56.52 | | |
  | all four | 56.97 | | |

  Only the thread was kept: copying depth off breaks what reads it (Zelda's
  sun), 320x240 is a smaller picture. RetroArch exits on SIGTERM in 0.6 s with
  it (a SIGTERM to RetroArch alone; a stop of its whole unit did not end it,
  see "libmali g29p1-5"). The standalone GLideN64 still does 59.36 in AeroGauge.
* **Azahar: patches 009 and 010.** 009 is GammaOS's three azahar-nano commits
  of 2026-10-20 (frame pacing after a long frame; the right-eye skip no longer
  drops the bottom screen's draws in Super Mario 3D Land). 010 is upstream's
  SIMD texture codec (9ee6bc70f, PR #2564). Super Mario 3D Land from its
  savestates, with the same profile: slot 0, 60 s, 58.47 and 58.62 without,
  58.42 and 58.68 with 009; slot 9, 40 s, about 59.3 either way, with 010
  too. The blue bottom-screen frames 009 fixes did not show in our slot 9
  even without it (0 of 160 screen grabs). Neither showed a gain here; the
  codec is for texture loads, which these scenes do not have, and both were
  taken as fixes and for other games. 011, from a user's report: the core
  swapped the screens on L3, the switch under the RG52 Mini's left stick, which
  a hard push of the stick closes (a key log while playing caught L3 down for
  0.7 and 3 s). They swap on the Back key now (KEY_FN in the device tree,
  BTN_TRIGGER_HAPPY1 from the pad), which nothing else uses; the RetroPad has
  no button for it, so the core reads its state from the pad's event device
  (EVIOCGKEY). Checked on the device with Super Mario 3D Land: Back swaps and
  swaps back, L3 does nothing, Select still pauses. The build started on
  2026-10-24 at 13:50 has an earlier version of 011 (Select+R1, Select seen
  by the game); the next one has this.
* **ARMSX2: `pcsx2-0004`**, the frame limiter of deurefdfgdf's BKFT fork
  (4bdbd0a23e, the limiter only): it sleeps to 200 us before its deadline
  instead of spinning up to 2 ms twice a frame. The Sopranos' disc in the
  BIOS's browser at full speed, four runs each: the EE thread 46% of a core
  before, 38-39% after; the process 80-81% against 73-74%; 50.48 fps both.
  It does nothing in games that run slower than full speed.

### Code from them, not taken

* **Dolphin.** We ship e6583f8 (5.0-18516, February 2023), 7,308 commits
  behind master. No fork carries speed work that upstream lacks.
  * The real gain is upstream's ARM64 JIT work since then. Moving to it is
    2-4 days: forward-port patches 006/007/011 (DRM) and 012 (hotkeys), and
    set `AccurateFmadds = False`.
  * Next backports to try: the dispatcher series from #11737.
  * Measure with `PerfMapDir=/tmp` and perf.
  * (Done since: Dolphin 2609a in 1.4, then upstream's master; db2afcb in
    1.9.)
* **ARMSX2.**
  * IOP recompiler fast paths: koundinyalanka1 61deb199d6 and 9c28867a00. They
    do not apply to our tree (2,600 lines, a port of 1-2 days), and the IOP is
    a small part of the CPU thread: the JIT of EE and IOP together is 19% of
    all samples in Jak.
  * A rebase onto ARMSX2's master, 29 commits, among them a CPU sprite path
    (85ce3417f1). The profile must be trained again after it. (Done since:
    master f6df1e69 in 1.6, 2.9.2 in 1.8, each with a profile trained anew.)
  * Cached readback memory on Mali: one line, but perf first.
  * Worth watching: bmdhacks/malisx2, Mesa's Vulkan on kbase, at parity with
    libmali. (Since 2026-10-25 in the image as a choice beside libmali, see
    "malisx2 measured against libmali".)
* **Azahar:** dekopon c5e09fe36 (`IsReadOnlyMemory`); tico dcfb1027c,
  658038a14 and 6cd2fb7b0.
* **N64 in RetroArch:** its GLideN64 builds without NEON; the makefile change
  is about 5 lines.
* **Left alone.**
  * DuckStation: not in the image since 1.4 (KNOWN-ISSUES, "Standalone
    DuckStation").
  * PPSSPP: wait for 1.21.
  * The libretro flycast is 4c293f3, from 2022.

## Keys: L3 closes by itself, Home toggled Bluetooth (2026-10-24, in 1.3)

The case names two buttons the code does not:
* Home is BTN_MODE, SDL's button 10, and RetroArch's hotkey enable.
* Back is BTN_TRIGGER_HAPPY1, SDL's button 17. Nothing else uses it.

The problems found:
* **L3 closes by itself.** L3 is the switch under the left stick. In two key
  logs taken while the owner played, it closed by itself when the stick was
  pushed hard: once for 0.7 s, once for 3 s.
  * Azahar swapped its screens on L3. Patch 011 moves that to Back (above).
  * DraStic opened its menu on L3. `drastic/hotkey`, an LD_PRELOAD library
    that the launchers load when it is there, puts the menu on Home+X, the
    combination that opens RetroArch's menu. It wraps SDL_PollEvent:
    * Home+X goes to DraStic as L3, still the menu's key in `drastic.cfg`.
    * A real L3 is dropped.
    * While Home is held, no button reaches the game.
    * Home alone still swaps the screens.
    Checked on the device with Diddy Kong Racing DS:
    * L3: nothing.
    * Home alone: the screens swapped.
    * The owner's Home+X: the menu.
* **Home toggled Bluetooth.** ogage's rg503 branch runs `bttoggle.sh` at
  every BTN_MODE press, so each Home+X for RetroArch's menu turned Bluetooth
  on or off. About 15 toggles are in the journal of half an hour of play.
  `ogage/patches/0001` removes it. Bluetooth is still switched in Options >
  Bluetooth.

## Azahar: save states in RetroArch (2026-10-24, in 1.3)

The owner found saves and loads slow. Measured with Super Mario 3D Land: its
state is 292 MB serialized and 23 MB compressed. A test launched RetroArch with
network commands and timestamped logs (SAVE_STATE and LOAD_STATE twice).

|   | Before | After (patch 012) |
|---|---|---|
| One serialize and compress | 9 s | 1.4 s |
| A save | about 27 s (3 of them) | 1.4 s (1) |
| Deserializing a load | 3.5 s | 1.9 s |
| A load (2 states, then the load) | about 30 s | about 5 s |
| Free memory after 2 saves and 2 loads | 47 MB, 843 MB in swap | 234 MB, no swap |

Where the time went:
* RetroArch 1.22.2 asks the core for the state's size two or three times per
  save. Before a load it asks again only to see that the size is not 0
  (`command_event_main_state`), and then saves its undo buffer. The core made
  a whole new state for each question.
* Patch 012 makes one state per frame, and it streams RetroArch's buffer path
  through zstd: level 1 on four threads while serializing, decompressed while
  deserializing. GammaOS had done this only for its file path. The patch's
  header has the details.

Measured, not changed:
* zstd level 3 takes 3.5 s for a 10% smaller file.
* RetroArch's own rzip of the state file runs on its task thread after the
  save: no pause, and 3% smaller files.

Two of a load's 5 s were RetroArch's: the size check and the undo buffer,
1.4 s each.
* `retroarch-patches/retroarch-patch-0024` skips the size check for loads,
  which should make a load about 3.5 s. 1.3 has it; not measured yet.
* The undo buffer stays: it is a feature (Undo Load State).

## Azahar: Castlevania: Lords of Shadow – Mirror of Fate (2026-10-25, in 1.3)

The owner found it slow. Measured on its intro, a cutscene in the game's
engine: frames 60 to 660 after a RetroArch save state, each run from the same
state, with a uprobe on `retro_run` counting emulated frames. The console was
on the charger, so the CPU ran at 1.3 to 2.0 GHz.

| | fps | GPU busy |
|---|---|---|
| Before | 9.2 | 95% |
| GammaOS's `stereo_skip` | 11.1 | 43% |
| and `async_gpu_flush_lag=24` | 14.4 | 57% |
| and no copies out of the right eye (patch 013) | 20.1 | 75% |

Where the time went:
* The game draws the two eyes object by object, each draw into the other
  eye's target. On Mali every switch ends a render pass: about 330 a frame.
  `stereo_skip` (a GammaOS switch, off by default) learns the right eye's
  target and leaves its draws out.
* The game flushes the CPU cache before each of its command lists, about 15 a
  frame. The core drained the GPU worker at each flush, so the emulation
  thread waited half the time. `async_gpu_flush_lag=24` leaves up to 24 jobs
  queued instead. With no wait at all it ran the same; a lag of 8 gave 11.7.
* Each eye's image is copied into one texture for post-processing. The right
  eye's copy went to the CPU, which first downloaded the left eye's copy from
  the GPU and had it uploaded again, three times a frame. Patch 013 leaves such
  copies out while `stereo_skip` holds a right eye target.

Patch 013 set both switches for this title (000400000009E500, the owner's
copy) in `retro_load_game`, unless the environment already set them.
Grabs at frames 700, 1300, 1900 and 2500 match the build without any of this.
The image with 013 (20261025042625) ran it at 22.4 / 21.1 fps (frames 60-360 /
360-660), GPU 82% busy.

Patch 014 makes the two switches core options, Interleaved Right Eye Skip and
GPU Flush Lag (KNOWN-ISSUES.md, Azahar), at Auto by default: on for the titles
in `title_switches` (`core_settings.cpp`), off for the rest. The core reads
them at every display transfer and cache flush, so a change in the menu
applies at once; turning the skip off forgets the learned target. Measured
with the 014 core over image 20261025042625: Auto 21.4 / 20.9 fps (the log
says "stereo_skip 1, async_gpu_flush_lag 24" for the title), both Disabled
in the game's options file 9.2 / 9.3; frame 700 the same in both. The owner
chose options over turning them on for every game: a misjudged target hides
what the screen shows, and the flush lag touches every game.

Open:
* Only the intro was measured; the game itself was not played.
* The game's other releases have other title IDs. Add them to
  `title_switches` when known.
* `stereo_skip` may help other games that draw the eyes interleaved (GammaOS
  wrote it for Metroid: Samus Returns). It is off by default there. No other
  game was tried with either switch.

## Azahar: GammaOS's azahar-nano after 8d68e5ecaab, read (2026-10-25)

GammaOSNextDistribution-14 `develop` up to f0b2a23405e: 12 commits touch
azahar-nano, the core (`gammaos/emulators/azahar-nano`) or its Android
frontend (`frameworks/base/cmds/azahar-nano`). 43f1f504258, cfd0c22df98 and
afb19857d2c are patch 009 already.

Taken:
* **e842af2339c**, patch 015: a draw into an offscreen target (a texture the
  game composes once, Pokemon Sun's skins) is never left out while its
  pipeline compiles; the hybrid path left it out with a cold cache, as it
  did for the bottom screen before 009. Applies as is. On the console:
  Castlevania 21.1 / 20.6 fps, Super Mario 3D Land 59.9, as before.
* **dbb613ef825**, cheats, the database and the merge: patch 017, with a
  folder shared with GammaOS (`ROMs/cheats/3ds/azahar`, agreed with the
  GammaOS session; they take the same path when they port the commit) and
  RetroArch's cheat menu instead of their frontend's (KNOWN-ISSUES.md,
  Azahar).
* **0e442662ca4**, realtime audio only: patch 016 makes it a core option,
  on by default: the owner listened to Castlevania's intro both ways under
  RetroArch, and with it the sound is much better.

Not taken:
* **0e442662ca4**, "performance defaults on" (frontend). Of the five values
  it seeds, hardware shaders and the disk shader cache are on here already
  (core options); audio stretching stays off because RetroArch paces the
  audio. Skip duplicate frames would skip the present when the game has not
  drawn a new frame, but here that skips the frame handed to RetroArch too,
  and the core would have to hand it a dupe (`video_cb(NULL)`); the gain is
  the core's present pass, about 1.2 ms, in 30 fps games only. Realtime
  audio is an option now (above). The CPU clock ladder fixes their menu;
  ours is in order.
* **c88869e5bf1**: malisx2 (bmdhacks/malisx2, a Mesa-based Vulkan driver
  over kbase, written for ARMSX2) bundled and the default on the Mali-G52.
  It accepts job-manager kbase from UK 11.22; the console's is 11.47 (DDK
  g25p0), and it has a Linux build (ROCKNIX, VK_KHR_display). Not measured
  anywhere on the RG52: a project of its own (open). (Since then measured
  here and built by the image as a choice, libmali staying the default: next
  section.) GammaOS measured their
  build on the RG52 under Android: Castlevania 16.7-17.0 fps against
  17.4-20.0 on libmali, Super Mario 3D Land the same at 60 (+9% uncapped),
  200 MB more memory, and lmkd killed the emulator once.
* Frontend and Android only: the DRM presenter's pacing (9a28c805178,
  f66a67211f5), a start screen (aeb2ab4a6fe), colour matrices (076b8fcef48),
  panels and sleep (e2c4505db64, f0e49ef952a), menu labels, data folders.

## malisx2 measured against libmali (2026-10-25)

malisx2 main eae9663 (0.2.3, Mali-G52 support merged from GammaOS's g52-azahar
branch, nothing of theirs left out), built on the WSL host: clang-19 and lld
against the azroot sysroot, rustup's stable rustc, bindgen 0.71.1, meson 1.12
(`~/rg52/malisx2-work`, cross file `darkos-aarch64.ini`); one change of ours,
the deviceName "Mali-G52 (malisx2)". It runs on the console's kbase (g25p0, JM
UK 11.47, negotiated 11.36; 64-byte atoms after the kernel refuses stride 72;
no JIT zone). Its Linux WSI presents through VK_KHR_display with libmali's GBM.

| | libmali | malisx2 |
|---|---|---|
| Luigi's Mansion, ~390 pipelines compiled at boot (preload) | 24.3, 25.4 s | 3.8, 3.9 s |
| the same, cold cache, flips in the first 120 s | 4904-4988 | 5380-5487 |
| Castlevania's intro, fps (frames 60-360 / 360-660) | 21.2 / 20.3 | 14.2-16.9 / 15.7-16.0 |
| Super Mario 3D Land, fps | 59.8 | 59.7-59.8 |
| God of War demo (ARMSX2), fps | 42.2 | 40.0 (CPU 54% against 70%) |
| ND Demo (Dolphin) | 44.5 | does not start |

Pictures match (Super Mario 3D Land's first run on malisx2 showed Mario as a
dark shape for the frames his pipeline was still compiling, as Azahar's hybrid
path draws). Azahar takes its vertex-depth shaders on malisx2, which has
shaderClipDistance, so its shader caches there are separate (`*_vd_hs.vkch`).
vulkaninfo: Vulkan 1.1 against 1.3; 24 device extensions against 135 (none of
dynamic rendering, synchronization2, timeline semaphores, extended dynamic
state, buffer device address, 8/16-bit storage, float16, robustness2, custom
border colours, transform feedback; it adds memory_budget and push_descriptor);
no geometry or tessellation shaders, logicOp, wide lines, shaderInt64; 16
vertex attributes and bindings against 32; one queue against two.
How it is chosen: KNOWN-ISSUES.md, "Vulkan: Arm's driver or malisx2".

Done since:
* The image builds it (`build_malisx2.sh`, 2026-10-25): xtool's clang for the C
  and C++, the chroot's rustc under qemu for kraid (Valhall's Rust compiler,
  which the build cannot leave out), bindgen 0.71 from Debian, meson 1.12.1
  from its release tarball (trixie's 1.7.0 dies writing the build of Mesa's
  structured-sources Rust crate: "'CustomTargetIndex' object has no attribute
  'subdir'"), Mesa fetched at the commit malisx2's meson.build pins. Tried on a
  dArkOS root mounted as the chroot: 33 minutes from nothing, cached by commit,
  recipe, patches and profile after that.
* Its compiler on the CPU, see "malisx2's compiler: LTO and a profile" below.
* ARMSX2's draw path on v7 (the fork's f35bacc, in 1.3.1; the malisx2 session,
  its docs/changes.md): fewer compute copy jobs per draw, a stage's tables and
  FAU block kept when a new pipeline would build them the same (copies per
  draw: God of War 2.53 to 2.12, Jak and Daxter 1.97 to 1.82), the same
  picture. Against b1c114a, three rounds each: God of War 4.5% faster (frames
  100-1500; 7.1% over 800-1500), Jak 1.3%, each on its own profile; 0.7% and
  1.4% with neither profiled. Luigi's Mansion's 269 pipelines compile in
  2.93 s against 2.92.
* On top of it the fork's 38e50a5 (b74141a's code, 2026-10-27; in 1.3.1): v7
  descriptor tables without images and the uniform words filled on the CPU,
  the words read from uncached memory in runs by memcpy
  (`mali_v7_host_ubo_run` 0.95% of Jak and Daxter's samples before, under
  0.3% after); forward pixel kill kept for draws that read no colour
  attachment under rasterization order access (`MALISX2_V7_FPK_ROA=0` for
  the old way); AFBC for textures too (`MALISX2_V7_AFBC_TEX=0`; God of War
  reads 8-9% less texture data from memory). With the profile retrained on
  it, against f35bacc on its own, three rounds: Castlevania 16.39 to 16.77
  fps (frames 60-360) and 15.68 to 15.90 (360-660), God of War on the ship
  21.71 to 22.09 (100-1500), Jak and Daxter in game 15.46 to 15.59
  (100-800), each faster in every round; Jak's intro and God of War from the
  owner's save within the spread. The same picture. Pipelines compile as
  fast as before (compbench, malisx2's cache deleted, builds in turn):
  Castlevania's 415 in 8674 ms against 8650 (+0.3%, four runs each), Luigi's
  Mansion's 288 in 2991 against 2970 (+0.7%, two runs), within the spread.
* Then 5eccf34 (d2afec5's code, 2026-10-27; in 1.3.1): the tiler's hierarchy
  mask on the G52 is 0x0a, bins of 32 and 128 px as libmali uses, instead of
  0x82 (`MALISX2_JM_HIER_MASK=130` for the old one), and D32 depth
  attachments are AFBC (`MALISX2_V7_AFBC_DEPTH=0` to turn it off). Three
  rounds, both together: God of War on the ship 1.7-2.7% faster, from the
  owner's save (100-800) 1.9%; Jak and Daxter and Castlevania within the
  spread. Tiler work 16% less, tile writes to memory 20% less, texture reads
  14-17% less. The profile stays the one trained on b74141a.
* Then 262ad73 (98a8fdf's code, 2026-10-28; in 1.4): IDVS on v7, the
  compiler splits a vertex shader into its position and varying parts and a
  draw is one Indexed Vertex job instead of Vertex + Tiler (1.2 jobs a draw
  in God of War instead of 2, GPU per quad 1-2% less). Castlevania 1.9 and
  5.6% faster (two rounds), God of War and Jak and Daxter within the spread
  (-0.9 to +1.3%), the same picture. `MALISX2_V7_IDVS=0` turns it off and has
  its own pipeline cache; the pipelineCacheUUID changes, so games compile
  their pipelines again once. Not tried then with PPSSPP, flycast or ports
  (tried since: KNOWN-ISSUES, "malisx2 0.3.1").
* Where Castlevania's time goes on it, see below. The vertex side is the work:
  IDVS and descriptors/uniforms written by the CPU, in malisx2 (upstream's to
  do).

Open:
* GammaOS measured it under Android: no gain, 200 MB more memory, lmkd killed
  the emulator once. Here RetroArch's peak was 1067 MB against 1132 on libmali.

### Where Castlevania's GPU time goes on malisx2 (2026-10-25)

Both drivers through the same window: kbase's `mali_job_slots_event`
tracepoint (the kernel has Gator support), every atom's start and end per
job slot, frames 360-660 of the intro (bench.sh `GPUTRACE=1`, analysis
`slots.py`/`overlap.py` in the session's scratchpad `msx/`). ms a frame:

| | libmali | malisx2 |
|---|---|---|
| frame | 50.1 | 64.0 |
| slot 1, vertex/tiler/compute, busy | 12.6 | 25.5 |
| slot 0, fragment, busy | 33.5 | 37.1 |
| both slots at once | 6.1 | 1.1 |
| GPU idle | 10.0 | 2.5 |

So malisx2 loses on the vertex side (twice the time), a little on fragments,
and runs the next pass's vertex work beside the current pass's fragments
far less. Its own `MALISX2_MEASURE=timing` (per pass; per draw only on CSF
GPUs) agrees: 240x400 passes, about 20 a frame, 1.45 ms of fragment and
1.34 ms of vertex/tiler each; the 3DS bottom screen and the output to the
panel are under 1 ms a frame together. A capture of its job chains
(`MALISX2_MEASURE=csf`, decoded with `jcdec.py`): per draw a Vertex job
(330 vertices on average, all varyings written to memory: no IDVS on its
Bifrost path), a Tiler job and 2.7 Compute jobs that copy descriptor tables
and uniform words for the draw.

1.05 write-value jobs a draw, each with a barrier, were timestamp queries
from the core: GammaOS's GPU timer in azahar-nano (`vk_gammaos_gpu_timer.h`)
ran in every game. Patch 018 starts it only on request: libmali 50.1 -> 48.7
ms a frame (vertex-slot atoms 86 -> 40 a frame), malisx2 64.0 -> 63.1. Not
the cause of malisx2's missing overlap, then.

What would make malisx2 faster here is in its draw path, upstream's to do:
IDVS on v7, and descriptor tables and uniform words written by the CPU at
record time instead of copy jobs on the GPU.

Seen on the way: the system-sleep hook logs errors on every sleep (`top -p`
with no pid; a GPU devfreq path of the RK3566, `fde60000.gpu`, where the
RK3562's is `ff320000.gpu`). Harmless so far; to fix with the next look at
sleep. Fixed since (19e5bee): `sleep.rk3562` skips the ES CPU check when ES is
not running, and `sleep_governors.sh` uses `ff320000.gpu` on the RK3562.

### malisx2's compiler: LTO and a profile (2026-10-25)

What a game's first start waits for. A fixed workload: Castlevania's boot
preload with Azahar's list of its pipelines kept and malisx2's own pipeline
cache deleted before each boot, so every boot compiles the same 368
("Preload: N pipelines compiled by the driver in X ms", `compbench.sh` in the
session's scratchpad `msx/`). Three boots each, one session:

| malisx2 build | Castlevania, 368 pipelines | Luigi's Mansion, 277 |
|---|---|---|
| -O3 -mcpu=cortex-a53 (as before) | 8.09-8.13 s | 3.13-3.17 s |
| + full LTO | 7.80-7.89 s (-3%) | |
| + LTO and the profile, host build | 7.40-7.41 s (-8.6%) | |
| + LTO and the profile, `build_malisx2.sh` in a chroot | 7.39-7.45 s (-8.6%) | 2.92-2.97 s (-7%) |

-mcpu=cortex-a53 was already there, and with it NEON (always on for aarch64).
The profile: the instrumented driver compiling Super Mario 3D Land's 445
pipelines from an empty cache and Luigi's Mansion's as it starts, then running
(Castlevania, which measures it, left out). Mesa's sources reach the compiler
by absolute paths, which name a profile's file-local functions, so it was made
with the tree at /home/ark/malisx2, the chroot's path; the recipe's build
matching the host's shows it is taken there. Castlevania's speed on malisx2
does not move with it (16.7-16.9 / 15.5-15.8 fps either way; the GPU is the
limit).

Retrained 2026-10-26 on fa1831a (the image's f35bacc, same sources), with
`-fprofile-update=atomic`, as the code of ARMSX2's draw path had changed and a
changed function loses its profile (2026-10-25's left `draw`, `cmd_gfx_fau`,
the push descriptors, `mali_v7_desc_refresh`, `mali_v7_ubo_copy` and
`queue_submit` without it): the same two 3DS games, and ARMSX2 started as ES
does, 75-90 s each of Jak and Daxter (its intro and a save), God of War (a
savestate on the ship) and the Burnout 3 demo, as on the A53 ARMSX2 waits on
the driver's CPU side too. How to make one: malisx2's docs/building.md.
Retrained 2026-10-27 on b74141a (the image's 38e50a5, same sources) after
the CPU-side copies and AFBC for textures: the two 3DS games, God of War on
the ship, Jak and Daxter's intro and Jak and Daxter in game from the owner's
save (no Burnout 3 this time).

perf over the preload: 79% in the driver, 11% libc (malloc/free and their
internals), 7% kernel. In the driver no hot spot: Bifrost register allocation
about 13%, NIR's algebraic passes about 11%, hash sets 6%, then many passes of
1-3% each. A faster allocator could take a few % more; not tried.

## libmali g29p1-5 in place of g29p1-4 (2026-10-25, in 1.3)

Rockchip's libmali mirror (JeffyCN/mirrors) carries g29p1 releases up to -5 on
its `libmali-next` branch (3e59dab3b6, 2026-06-24); the image had -4 from
`BSP/mali.tar.gz`. Both report `g29p1-12eac0` to Vulkan; `rk_so_ver` tells them
apart (4 and 5). Rockchip publishes no change log. Tried on the console bound
over the system blob, the same tests as for a release:

| | g29p1-4 | g29p1-5 |
|---|---|---|
| God of War demo (ARMSX2), fps | 42.2 (earlier run) | 41.2 |
| ND Demo (Dolphin), fps | 44.5 (earlier run) | 46.9 |
| Resident Evil (YabaSanshiro), fps | 60 | 60 |
| AeroGauge (RetroArch, mupen64plus_next), fps (window not noted; not the 54/57 of frames 600-1800) | 59.53 | 59.47 |
| Super Mario 3D Land (Azahar) | 59.8 | compiles its pipelines again on the first start |

ES, its menus and the Vulkan selector work on it. The owner took -5 for the
image (expecting fixes in the shader compiler); `build_deps.sh` fetches it
pinned by commit and sha256. Castlevania's intro on -5: 21.1-21.2 / 20.3-20.4
fps against 21.2 / 20.3 on -4; its first start compiled the 629 pipelines
again in 58 s, the next loaded them in 2.4 s.

Seen on the way, on both: RetroArch with mupen64plus_next does not end on
SIGTERM. `systemctl stop` of the test unit waits its 90 s and kills it, the
picture frozen meanwhile; RetroArch's own quit (the hotkey twice,
`quit_press_twice`) ends it in 1.4 s. Matters if anything stops RetroArch by
signal (a shutdown with a game running): check what ES and the power-off path
send.

Since then (19e5bee): ES's own stop does the same, since systemd sends SIGTERM
to the whole cgroup of `emulationstation.service`, the game included, so a
power-off during an N64 game took a minute and a half. `TimeoutStopSec=10` in
the unit cuts it to 10 s; that is a limit, not a fix. Both observations stand:
the stop of the test unit sent SIGTERM to the whole cgroup (the bash launcher,
n64.sh and RetroArch), and RetroArch did not end; the 0.6 s under "Code from
them, taken" was a SIGTERM to RetroArch alone. Why one ends it and the other
does not is the open question. Cause not found.

## Battery in sleep (2026-10-19)

Sleep is deep now, the black screensaver ends in sleep on battery, two hours
asleep on battery end in a power-off, and the cable no longer wakes the device
for good (KNOWN-ISSUES). Left:

* **~42 mA in deep sleep**, about 4.5 days from full; mostly the board
  itself. GammaOS (Android 14) on the same unit, measured the same way on
  2026-10-19: 37-38 mA in deep sleep, Wi-Fi on or off within 1 mA, and its DT
  has the same regulator states in suspend as ours (on: vcc_ddr, vcc_3v3,
  vcca1v8_pmu, vdda0v9_pmu, vcc3v3_pmu; `rockchip-suspend` disabled in both).
  The 4-5 mA left between the two (about 12 %) is small; if it is worth
  chasing, compare what the drivers leave on: the pwm-fan's `fan-vcc` GPIO
  rail (no state-mem), the stick-RGB LED MCU, Bluetooth (off in the Android
  run), the USB-C controller (husb311).

## Revision A black screen: fixed — decide whether panel-kick can go

What breaks the panel is known (KNOWN-ISSUES): switched off and on again too
quickly, with no delays in its exit sequence, it stays black. Fixed in the
kernel by the stock exit-sequence delays (`23506d78f`) and a 500 ms minimum
DSI off time (`7483a4f83`, from the Android port). panel-kick, which cured
revision A by keeping the display off for about 0.24 s, stays until that is
confirmed. In order:

The fix was confirmed on a revision A unit (v10032026-test, 2026-10-04) and
is in the v09292026 assets. What is left is whether panel-kick is still needed:

1. Test on revision A with `/boot/panel-kick-off`:
   if the picture comes up by itself, panel-kick can go. `link off … waiting`
   in `dmesg` tells whether a fast cycle happened.
2. If it still goes black with `panel-kick-off`, the cycle is not the cause.
   The other candidates: a failed warm takeover of the U-Boot link on the
   first enable, where nothing was switched off before and the off-time wait
   cannot act; or rk915 power-cycling the Wi-Fi rail around the time the
   display first comes up. A `dmesg` from the unit decides between them.
3. Does v09162026 also go black on revision A? Still unasked, and it says
   whether something between the releases introduced it.

## HDMI: find the real connector name, then make detection follow the cable (done in 1.4)

**Status 2026-10-28.** Steps 1-3 were checked on the device (see KNOWN-ISSUES,
"Measured on the device"): the connector is `HDMI-A-1`, index 1 is right, and
hotplug is now handled by `scripts/rk3562/hdmi-hotplug.sh` + its udev rule. Step 4
stands as advice. What is left is verifying the unplug event on hardware and
deciding what resolution a plugged display should get. Since 2026-10-29 the
handler debounces and defers a plug-in during a game to its end (KNOWN-ISSUES);
to check with a cable: wiggle it in the menu (one restart, not several), plug
it in during a game (the game goes on, HDMI after quitting), pull it during a
game on HDMI (the game ends, the panel comes back lit). All of it, with the sound, RetroArch's picture and a game from Ports in a
`*-port-*` unit, was checked with a cable on 2026-10-30 (KNOWN-ISSUES). Left:
- ES exits when it starts on HDMI and the RK628 cannot read the EDID, as
  happens while a cable is being moved. It could start on the panel instead.
- `audio-switch.sh` moves the sound to HDMI at once when the cable goes in
  during a game, while the picture waits for the game's end. The game keeps the
  device it opened, so it is heard only by programs that open sound later.

HDMI does nothing on the device. KNOWN-ISSUES has the evidence that the kernel
side matches the Android image where HDMI works, so this is dArkOS-side work.
In order, and the first step is one command:

1. **Ask the card what its connectors are called.** On the device:

       ls /sys/class/drm/
       for c in /sys/class/drm/card0-*/status; do echo "$c $(cat $c)"; done

   HDMI arrives through `route-rgb` and the RK628, so expect something other
   than `HDMI-A-1`. Whatever the name is, it has to replace the hardcoded one
   in `scripts/rk3562/hdmi-test.sh` and in `KCMD_VIDEO` in
   `finishing_touches-rk3562.sh`, which then said
   `video=HDMI-A-1:1280x720@60`. (The name was right; the mode was dropped
   on 2026-11-16, KNOWN-ISSUES.md, "A 3DS game went to the panel".)

2. **Read the connector index rather than assuming it.** The script writes
   `drmConn=1` for HDMI and `0` for the panel. The index EmulationStation and
   RetroArch expect is a position on the card, so derive it from the same
   enumeration as step 1 instead of hardcoding.

3. **Make it run on hotplug, not only at boot.** It is on `@reboot` in crontab
   today. There is already a udev rule firing on DRM events —
   `audio/99-hdmi-audio.rules`, `SUBSYSTEM=="drm"` — which calls
   `audio-switch.sh`. Call the display side from the same place so plugging a
   cable does something.

4. **Drop the `2>/dev/null` while debugging.** It is what turned "that path
   does not exist" into "no display connected", which is why this looked like a
   hardware problem for a while.

Worth knowing before touching the kernel: `rockchip_rgb` binds without the RGB
output if the bridge has not answered by the time initcalls finish, so if the
connector is genuinely absent from `/sys/class/drm`, check `dmesg` for the rgb
and rk628 probe order before concluding anything about the hardware.

## USB: ROMs from a PC over MTP (owner, 2026-10-31; done the same night, in 1.4)

**Done 2026-10-31.** It is in master and checked on the console (KNOWN-ISSUES,
"USB: ROMs from a PC over MTP"). Left:
- /roms2 is added only if it is mounted when the service starts.
- ES could reload its lists by itself after a copy (on the disconnect, say).
The notes from before the work follow.


Today the USB-C port only charges the console when it is connected to a PC. The
owner wants ROMs copied from Windows the way an Android device takes them: over
MTP, which Windows Explorer shows as a media device without a driver. Planned
for a night when the console is free of other work, or earlier if the owner asks.

What is already there (checked 2026-10-31):
- The kernel has the gadget side: `CONFIG_USB_GADGET`, `CONFIG_USB_CONFIGFS`,
  `CONFIG_USB_CONFIGFS_F_FS` (FunctionFS), mass storage, ACM.
- The USB-C controller `fe500000.usb` is `dr_mode = otg` behind a role switch
  (`fe500000.usb-role-switch`, TCPM with FUSB302/HUSB311). On a cable to a PC
  the role is `device`, and `/sys/class/udc` lists `fe500000.usb`.
- Debian trixie has `umtp-responder` 1.3.10, an MTP responder on FunctionFS
  (github.com/viveris/uMTP-Responder). GammaOS does MTP on the same port, so the
  hardware side works.

The plan:
1. `umtp-responder` in the image.
2. A service that builds the configfs gadget, mounts FunctionFS, starts `umtprd`
   and binds the UDC when the port turns to the device role with a PC behind it,
   and tears it all down when the cable goes. Storage "ROMs" is `/roms`, and
   `/roms2` too when the second card is there. ext4 is fine: MTP serves files,
   not the block device, so nothing has to be unmounted.
3. An Options switch for it, like Enable Remote Services.
4. ES shows the new games after it reloads its lists, or after a restart.

Notes:
- Mass storage is no use: Windows does not read ext4, and the partition would
  have to leave Linux while it is shared. A network over USB (NCM/ECM) needs
  kernel options that are off.
- MTP over USB 2.0 runs at about 15-25 MB/s, so a 4 GB PS2 image takes minutes.
- Decide whether the gadget is up from the configfs/UDC state itself. GammaOS's
  nano looked for `function*` links in configfs, but on this kernel they are
  `f1`/`f2`. So it took MTP for off, switched the USB function every ~14 s, and
  the transfer broke (found by the GammaOS session, 2026-10-31).
- Charging has to keep working with the gadget up. Check it on the console with
  a cable to the PC, along with a copy of a big file and an unplug mid-copy.

## Open questions on the device

* **USB to a PC on revision A** (2026-10-31). Nothing here was tried on a
  revision A board: MTP (1.4) and OTG only on revision B, whose HUSB311 gives
  the role. On A, U-Boot's fixup (55f7bc4d2c) disables the HUSB311 node and
  points dwc3 at the USB2 PHY's extcon, as the vendor's V10 tree does. The
  GammaOS session has a report from an A owner: on a PC the device "comes and
  goes", with any cable; OTG host works there (a mouse). Its suspects: the
  PHY's VBUS poll (bvalid once a second, the PHY off and BC1.2 again when it
  drops) and BC1.2 taking the PC for a charger (DCP, not SDP). A report from
  an A board on dArkOS 1.4 (does Explorer keep "RG52 Mini", `journalctl -u
  darkos-mtp`, `dmesg | grep -i -e dwc3 -e u2phy -e bc12`) would narrow it;
  pass it on to the GammaOS session.
  The GammaOS session then tried revision A's tree on a B board: MTP copies of
  1.85 GB and 512 MB went through. With the owner's loose cable it found the
  cause of drops: dwc3 takes bvalid straight from the PHY's VBUS comparator,
  so a VBUS dip of ~0.6 s ends the session. Its fix, in
  mamaich/kernel_rk3562_rg52mini d329ba734 (phy-rockchip-inno-usb2.c only,
  `rg52_vbus_hold`, GammaOS v1.16): in B_PERIPHERAL the controller's bvalid is
  forced from the GRF, the real VBUS read from the charger (power supply
  "usb"), and the session held up to 2 s without it; a pull is noticed after
  2 s. Write-up: GammaOSNext-RG52mini doc/rg52mini/02-план.md (186bfe160e4).
  To take only if an A board shows the same drops on dArkOS (owner's word).
* **L2's noise passed the kernel's dead zone** (2026-10-26) — done in 1.6: a
  game did react (Guitar Hero in ARMSX2), and kernel 4e1991c doubled the dead
  zone to 1600 (KNOWN-ISSUES, "L2 pressed by itself in ARMSX2"). Still open
  from that run: the right stick's Y showed one jump to -4793, and its dead
  zone is unchanged. As found then: with a game
  running and nobody pressing it, ABS_Z rose to 1073 and 1272 a few times in
  30 s (`TRIG_DZ_OUTPUT` 800 in `rk3562-joystick.c`, whose comment has the
  noise peaking at 536); R2 stayed 0. Harmless to programs that read the
  trigger as a trigger, and the GTA San Andreas port, which did not, has
  `trigaxes-off` (KNOWN-ISSUES.md). The vendor's driver starts its 0..9 at
  about 125 mV of a trigger resting near 11 mV. If a game is found to react,
  widen the dead zone (and scale the rest of the travel to the full range),
  after a measurement with the console lying untouched; the right stick's Y
  showed one jump to -4793 in the same run, which also wants that.
* **Is the speaker click gone?** `spk-mute-delay-ms = <100>` is in the device
  tree and the GPIO reads `out lo` in silence, which is necessary but does not
  prove the click went away. Needs an ear.
* **Does a USB mouse do anything?** It enumerates and binds `hid-generic`, and
  an input node appears, but no cursor is visible. EmulationStation may simply
  not use one — that would be expected, not a fault.
* **`OF: graph: no port node found`** in the husb311 connector. Role switching
  works anyway. `live.dtb` from the vendor's EmuELEC (the owner's backup,
  `backup/dtb/live.dtb`, not in this repository) has the complete
  port/endpoint graph if this is ever worth tightening.
* **"Does not turn off the first time"** (a user's report, 2026-10-23): the
  screen goes dark with the lights still on until B is pressed, then the menu
  comes back, several times before it is off. Asked, the user says: 1.2,
  revision A, "shut down" in ES's menu, on battery, a card with dArkOS alone;
  B a few seconds after the screen went dark, and the menu at once, without
  the boot logo. So no reset, and no power-off begun either: once systemd has
  started one, nothing brings ES back. ES asks for it (`sudo shutdown -h now`,
  and `/tmp/es-shutdown` for its launcher) only after its whole exit (saving
  its data, the window closed); a crash on the way has no shutdown, and
  `Restart=on-failure` starts ES again. ES's launcher and service, and ES's
  code for this, are as in 1.2.
  Hence `darkos-poweroff`: ES's `shutdown` event, on "yes", starts it in a
  unit of its own; it waits up to a minute for ES to end, then asks for the
  power-off every second until it happens (attempts in the journal, tag
  `darkos-poweroff`). On the test device: ES killed with SIGSEGV after the
  event, systemd started it again 0.3 s later (the menu would be back), and
  the device was off 3 s after the crash; "shut down" from the menu as
  before, off 5.4 s after "yes". What stops ES on revision A
  is still unknown: the journal of that boot and `~/.emulationstation/
  es_log.txt*` right after a failed try would say.
  Before the user's answers, on the test device (revision B, 1.3), not
  reproduced on battery or on the charger, with the stick LEDs on. The power
  key alone is sleep (ogage runs `pause.sh`), R3 + power is
  `finish.sh`, and a real sleep has the screen and the stick LEDs dark (the
  LEDs 1.3 s after the screen). Checked, all as designed: a press in ES (dark
  in 0.3 s, asleep about 2.8 s later, after the kernel's sync); a press during
  the black screensaver (ES ends it itself); the screensaver's autosleep on
  battery, woken by a press (screen and menu at once); a press on the charger,
  nothing waking it for 45 s, then a press (screen at once). Two things seen
  on the way:
  - A second press in the 2-3 s between the hook's end of `pre` ("asleep")
    and the kernel's freeze (its filesystem sync) is lost: `pause.sh` takes
    it for the press that woke the system, and the device sleeps until the
    next one. A press during `pre` sets the RTC alarm a second on, which
    can fire inside that same sync and be lost as well. Fixed on 2026-11-26:
    it was lost more than half the time on the panel, and the alarm is "+3"
    now (KNOWN-ISSUES, "A press on the way down could leave the device
    asleep").
  - Fixed: the power LEDs (gpio 96/97) stayed off after the first sleep after
    boot. The hook exported them and wrote "out" as the direction, which
    drives a pin low, before it saved their state. It reads them first now and
    writes "low" (output, off) after; on the device, the red LED (U-Boot's
    "charging") is lit again after the wake.
  Not yet tried: during a game.

## malisx2 for 1.4: d398141, and FP16 for ARMSX2 (2026-10-29)

malisx2 ce57011 (on 1c45a6e, not yet in the fork) computes fragment shader
arithmetic in FP16 where nothing needs 32 bits, with `MALISX2_V7_FP16=1`
in the program's environment (off by default; its first run compiles the
fragment shaders again). ARMSX2 stays at a7ad453 (2026-10-29), and on it
(the image's own, 7732b3a, four rounds, two in each order; off / 1 / 3):
God of War from the owner's save 24.87 / 25.57 / 25.96 fps over 100-1500
(+2.8%, +4.4%), on the ship 22.62 / 22.71 / 23.13 (+0.4%, +2.3%; over
800-1500 -1.0% and +1.5%), Jak's intro 35.62 / 35.44 / 35.83 (-0.5%,
+0.6%). `=3` (both builds compiled, the better kept) is nowhere behind `=1`
and ahead on God of War; it compiles 78% longer (Castlevania's preload 16.9 s
against 9.5 s without FP16, 10.3 s with `=1`), and ARMSX2 compiles while a
game plays, the first time each shader is met. The malisx2 session is looking
for a count that chooses as `=3` does. The 2.9 numbers that follow came first. Measured here with ARMSX2 2.9 and its 2026-10-28
profile, as ES starts it, after a warm-up, off against on: God of War on
the ship 22.48 against 22.80 fps over frames 100-1500 (+1.4%, five rounds,
on ahead in four), 28.29 against 29.10 over 100-800 (+2.9%, ahead in all
five), 18.64 against 18.74 over 800-1500; Jak and Daxter's intro 35.98
against 35.89 (five rounds), Jak in game from the owner's save 16.47
against 16.41 (two). The pictures are the same. The malisx2 session saw
+4.1% on God of War with 1.3.1's ARMSX2.
7732b3a (e09815b on ce57011) picks FP16 by counting the shader's
operations instead of compiling it twice (Castlevania's preload 10.3 s
against 16.9; 9.5 without FP16; `MALISX2_V7_FP16=3` is the old choice).
Measured the same way, four rounds, two in each order: God of War on the
ship 22.97 against 22.82 over 100-1500 (-0.7%), 28.03 against 29.08 over
100-800 (+3.7%, ahead in all four) but 19.46 against 18.77 over 800-1500
(-3.5%, behind in all four); from the owner's save (left by pressing
Cross 12 s in, as the malisx2 session's drv-ab.sh does) 24.98 against 25.53
(+2.2%, ahead in all four); Jak's intro 36.01 against 35.63 (-1.1%, behind
in all four, in both orders). So the count takes FP16 for shaders the two
compiles kept at 32 bits, and loses where ce57011 did not; told to the
malisx2 session. To take either: the commit pushed to the fork,
`MALISX2_COMMIT` moved, and the variable exported for ARMSX2 only (its
launcher); Azahar and Dolphin are on libmali (Azahar on malisx2 since 1.14).
The fork's main is d398141 since 2026-10-29 (pushed by the malisx2 session
with the owner's leave): `=1` is the new rule (2c219dc; its four rounds
against off: God of War +2.0-3.6%, Jak 0, level with `=3`; Castlevania's
preload 10.5 s), and `MALISX2_V7_AFBC_FMT` is 3 by default (af9083f):
B8G8R8A8 and RGB565 images are AFBC-compressed (Mario -10% GPU a quad,
Castlevania +1.5%). Before 1.4 takes it, here: ARMSX2 with `=1` and the
AFBC default against 1c45a6e, and, the owner's request, PPSSPP and flycast
on malisx2, which may upload many RGB565 and BGRA8 textures (the RGB565 to
AFBC copy was checked on Mario only): red and blue swapped, broken
textures, GPU faults in dmesg. `MALISX2_V7_AFBC_FMT=1` keeps only
B8G8R8A8 compressed, `0` neither; findings go to the malisx2 session.
Done 2026-10-29, both built by this recipe (the 1.3.1 rootfs in an
overlay, the profile applied: .text 6.09 and 6.11 MB), on ARMSX2 1.4's
build (a7ad453 with patches 0001-0005), two rounds of 75 s, 1c45a6e against
d398141 with `=1`: God of War on the ship 22.57 / 22.46 against 25.51 /
23.13 over 100-1500 (+7.8%), from the owner's save 24.90 / 25.17 against
26.08 / 26.70 (+5.4%); Jak's intro 35.98 / 35.61 against 35.57 / 35.34
(-0.9%); Jak in game 1248 / 1244 frames in 75 s against 1262 / 1262
(+1.3%). The pictures are right on both. PPSSPP (Final Fantasy
Anniversary, Street Fighter Alpha 3 Max), flycast (Crazy Taxi, the 240p
Test Suite) and Atomiswave (kov7sprt) with DARKOS_VULKAN on each build:
the same fps (60, kov7 29.2 and 29.9), no crash, the colours right (Crazy
Taxi's yellow, the 240p menu's blue frame and red text), the textures
whole, no GPU fault in dmesg (both builds log two or three "Stride 72
passed to job_submit isn't supported by the kernel" lines at each start).
Taken (the owner, 2026-10-29): `MALISX2_COMMIT` is d398141, and ARMSX2's launcher
(`pcsx2/scripts/standalone-pcsx2sa`) exports `MALISX2_V7_FP16=1`; Azahar and
Dolphin are on libmali, and other programs on malisx2 run without it.

## Decisions nobody has made yet

* **Thermal headroom.** Raising `trip-point-1` or `sustainable-power` would buy
  measurable performance and has been deliberately refused; PERFORMANCE.md
  explains why and what to do instead. Open only in the sense that a heatsink
  would change the answer.
* **`CONFIG_ZRAM_WRITEBACK`.** Compiled in, unused. It is the other way to
  spend the eMMC partition — see PERFORMANCE.md.
## Repairs, each its own small job

None open. The three bit-rotted patches are fixed — KNOWN-ISSUES.md says how.

The seven PortMaster compatibility libraries that used to 404 are fixed:
upstream found them on snapshot.debian.org and this fork took the change. All
twenty-one URLs answer now.

Done since this list was written: Yabasanshiro, whose upstream repository is
gone, builds from a pinned commit of a surviving fork; freej2me-plus needed a
java level a current JDK still accepts and a jar name that had been renamed
under it; Kodi's two patch conflicts are resolved and built; Hypseus Singe and
GameTank build since the upstream merge of 2026-10-05 brought their rewritten
patches; and ECWolf builds again (2026-10-15).

## RetroArch fixes after v1.22.2 that need porting by hand

Releases 1.1 to 1.3 carry upstream's fixes that apply as they are
(`retroarch-patch-0021`, `-0022`; 0022 with the zip fix of 1.2). These are in v1.22.2 too, but master
rewrote the code around them, so each needs a small port. Recheck whether a
tag newer than v1.22.2 has appeared first: moving to it would replace all of
this.

* **HTTP client against a hostile server** (66155ff344, eb86df008d). With
  both Content-Length and chunked, the chunk parser reads wild. A huge chunk
  length or a negative Content-Length gets through, and `realloc` results go
  unchecked. The updater talks plain http, so anyone on the network can be
  the server. Port: `response->len = 0` on entering `P_BODY_CHUNKLEN`,
  Content-Length as `size_t` capped at 256 MiB, a capped chunk length, and
  checked reallocs.
* **Cloud sync path traversal** (4ee62a575f, its `cloud_sync` part). A
  hostile server writes outside the sync directory. Matters only if cloud
  sync is turned on.
* **Network commands** (fa49a43dc2). `READ_CORE_RAM` with a large count
  wraps the allocation size, and one UDP packet to port 55355 overflows the
  heap. Off unless `network_cmd_enable`, which Quick Mode turns on; since 0023 the socket listens on 127.0.0.1 only, so it is local. Port:
  cap the byte count at 16 KiB.
* **Saves and config survive a power cut** (250e2d1b48, bb583943fd,
  b867454de3 with d20c1a344e, edb8facc19, 163ef5e698). Write a temporary
  file and rename it, not in place.
* **ALSA can wait forever** (48394abbb2, 6abd13a0d1). Use a finite timeout
  for `snd_pcm_wait`.
* Smaller, clean or nearly so:
  * 9a19e7a94d: netplay client number from the host, one hunk by hand;
  * c7a261ce54: ozone selection past a shrunk playlist;
  * 3eedad0aa5: autosave thread after core deinit;
  * db91cdbf89: gl2.c GLES 3 context for cores;
  * e092c37228, d5e598aedc, f85119508e;
  * 44a041cf96: decompress use-after-free, by hand.

## Worth sending upstream

### armN64: its GL renderer in RetroArch's gl driver

`armn64-patch-0001` and `-0002` ("Upstream updates for 1.9", above): without
them the core draws on the CPU wherever RetroArch runs with driver switching
off. Not sent; the owner decides.

Six build-system defects were fixed in this fork. Four of them have nothing
to do with this hardware and would help anyone building dArkOS, so they belong
in a pull request to bmdhacks rather than only here:

| | |
|---|---|
| `utils.sh` | `install_package`'s `updateapt` flag is global, so the 32-bit chroot never gets contrib/non-free and never runs `apt update` |
| `setup_partition-rk3562.sh` | the result of `mount` was not checked — a failed mount let the build write past the image for hours |
| `build_retroarch.sh` | `while true` with no attempt counter, which turns one broken patch into a build that spins overnight |
| `utils.sh` | `protect_package` reports `"$${protectedlib} has been marked..."` — `$$` is the shell PID, so every line reads `531{protectedlib}` and never names the package |

The other two — the absolute toolchain path and the 32-bit chroot cloning
upstream's core builds instead of the local fork — only bite in this fork's
layout.

### gl4es: render targets left with a mipmap filter

The report is drafted in `gl4es-fix/UPSTREAM.md`, for an issue at
ptitSeb/gl4es. It is not posted yet: the owner decides when. It covers two
things:
- render-target textures keep `GL_NEAREST_MIPMAP_LINEAR` on the GLES side;
- `SAMPLER[n]` sized by nested macros comes out too small.

Before posting:
- check another gl4es port with the current image, so that the report can say
  whether more than Don't Starve is affected;
- if possible, build gl4es with one of the two suspected spots changed, and
  name the cause instead of a suspicion.

Once gl4es is fixed upstream and ports carry the new build, `gl4es-fix/` and
its line in `portmaster-e2big.sh` can go.

The second one is found (2026-10-25, the owner asked for a fix for every gl4es
port, not only Don't Starve's `postprocess*.ksh`): gl4es's `preproc()` records
`#define N 1` and `#define N 0` from both branches of an `#if defined(...)` it
only writes through, and substitutes the last one in the lines after
(UPSTREAM.md has the details). `gl4es-fix/gl4es-preproc-conditional-defines.patch`
fixes it; `preproc.c` run alone on the game's 104 shaders changes exactly the 8
broken ones, and glslang compiles them. It cannot be fixed under gl4es: the text
`gl4es-fix` gets is already `(2 + 0 + 0)`, with nothing left to tell which
zeros were names, and `preproc` is not exported to interpose. Ports bring
their own gl4es, so: upstream (post the report with the patch when the owner
says), and the image's own fixed gl4es in `/usr/lib/gl4es` with
`libgl_dArkOS.txt` taking it for a port without a gl4es folder; a user deletes
a port's folder to switch (KNOWN-ISSUES.md). Built on 2026-10-25 in the build
chroot (4.5 minutes with the cortex-a53 qemu). Run on the console since
(KNOWN-ISSUES.md, gl4es): Don't Starve with its gl4es folder renamed, the
original `postprocess*.ksh` back and bloom and distortion on (its script
turns them off because those shaders broke). The port takes `/usr/lib/gl4es`,
all 8 postprocess shaders compile and a loaded save looks right.

On the side: libmali's GLSL compiler is closed. malisx2's is ours (Mesa's NIR
and Bifrost back end), but only for Vulkan programs on it; per-program shader
workarounds there would go the way Mesa's driconf does them. GL on malisx2
through zink is out: zink needs far more of Vulkan than malisx2's 1.1 and 24
extensions.

## The dependency stage costs two hours of emulation, not of work

Measured while resuming the 2026-09-29 build, where every package was already
installed and the stage still took the same order of time: about 34 seconds per
entry in `needed_packages.txt`, against 41 seconds when they were being
installed for real. Almost none of that is installing anything.

Each entry of that list runs two separate commands inside the arm64 chroot, and
every one of them is a full process start under qemu:

* `install_package` -> `chroot Arkbuild dpkg -s <pkg>:arm64`, purely a question
* `protect_package` -> `chroot Arkbuild apt-mark manual <pkg>`

`needed_dev_packages.txt` runs at half that, near 17 seconds, because its
`protect_package` call is commented out — which is the measurement that says
where the time goes.

Two ways out, both straightforward:

* Batch. `apt-mark manual` and `dpkg -s` both take any number of package names,
  so the whole list is one chroot invocation instead of 101 or 202.
* Ask on the host. Whether a package is installed is a question about
  `Arkbuild/var/lib/dpkg/status`, readable from outside without emulating
  anything.

Batching is the smaller change and gets nearly all of it, and it is upstream's
code rather than ours.

The saving is twice what the paragraph above assumed, because the lists are
walked a second time. After `cleanup_filesystem.sh` purges the build
dependencies it reinstalls what the finished system needs by reading the same
files again: `needed_packages32.txt` (27), `needed_packages.txt` (101) and
`bluetooth_needed_packages.txt` (17) — 145 entries, each with the same
`dpkg -s` plus `apt-mark manual` pair inside the chroot. Measured on the
2026-10-01 build, that one step ran from 00:12 to roughly 02:00 with nothing
to install: every package was already present. `kodi_needed_dev_packages.txt`
is skipped there, but only by accident of a chipset test that reads `*3566*`
and so never matches this board.

So the whole build pays the per-package emulation cost twice, in `build_deps.sh`
and again in `cleanup_filesystem.sh`. Batching both would return roughly two
and a half hours per build.

Since then the 64-bit `build_deps.sh` comes from a copy when nothing it is made
of has changed (BUILDING.md, "The chroot from the cache"), so such a build pays
the cost in `cleanup_filesystem.sh` (2 h 6 min in the 2026-10-19 build) and in
the 32-bit chroot's `build_deps.sh 32` only ("Build: what still runs under
qemu", above). Batching those two is still open.
