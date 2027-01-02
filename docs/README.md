# RG52 Mini port notes

Working notes for this fork of [bmdhacks/dArkOS_rg52mini](https://github.com/bmdhacks/dArkOS_rg52mini),
which is itself a fork of [christianhaitian/dArkOS](https://github.com/christianhaitian/dArkOS).

They exist so the next person — or the next AI session — starts from what is
already known instead of rediscovering it. Where something was measured on
hardware it says so; where it is inference it says that too.

| | |
|---|---|
| [BUILDING.md](BUILDING.md) | environment, the WSL story, how to run a build |
| [HARDWARE.md](HARDWARE.md) | the kernel patches and what they fixed; the two GPU modes |
| [KNOWN-ISSUES.md](KNOWN-ISSUES.md) | what is missing from the image and why |
| [OTA.md](OTA.md) | updates over the air from 1.1 on, and how a release is made |
| [PERFORMANCE.md](PERFORMANCE.md) | what actually makes emulators faster here |
| [TODO.md](TODO.md) | what is next: open questions, things to try, and what was measured on the way |

## The device

    SoC       Rockchip RK3562, 4x Cortex-A53 @ 2.0 GHz, ARMv8.0-A
    GPU       Mali-G52 (Bifrost), vendor blob g29p1
    RAM       2 GB
    Panel     DSI 720x1280 portrait, console rotated (fbcon=rotate:1)
    Wi-Fi/BT  AIC8800D80, one combo part over SDIO (mmc2)
    PMIC      RK817 — regulators, codec, charger, fuel gauge
    Type-C    HUSB311 (Hynetek) on i2c@ffa10000, address 0x4e
    eMMC      3.7 GB: uboot, trust, emuelec, swap(256M), STORAGE, eeroms
    Boot      from SD: GPT, p3 FAT32 with extlinux, Image, DTB, uInitrd

The chip is marked D40 but answers as D80 over SDIO (vid `0xC8A1`,
did `0x0082`), and only the D80 code path works.

## Repositories

This fork pins its own submodules, so a fresh clone reproduces a build without
any manual steps:

    mamaich/dArkOS_rg52mini
      kernel_rk3562      -> mamaich/kernel_rk3562        hardware patches
      rk3562_core_builds -> mamaich/rk3566_core_builds   Cortex-A53 build flags, emulator patches
      bootloader         -> bmdhacks/aislpc-bootloader-tool

Clone with `--recursive`. All three are https; an earlier `git@github.com:`
in `.gitmodules` meant submodules only resolved for people with an SSH key.

Two more of our repositories feed the build without being submodules: malisx2
is cloned from mamaich/malisx2-rg52mini at the commit in `build_malisx2.sh`
(the driver is developed there), and U-Boot is a committed binary,
`BSP/uboot-rg52mini.img`, built from mamaich/u-boot-rk3562-rg52mini
(HARDWARE.md, "The bootloader"). Every other pin is in a recipe;
`tools/upstream/components.json` says in which file (BUILDING.md).
[AGENTS.md](../AGENTS.md) at the top of the tree is the entry page for an AI
assistant, or a person, picking the work up: the layout and the rules it has
followed.

## State of the port

The current release is 1.16 (build 12302026, 2026-12-31); from 1.1 on, a card
updates over the air (OTA.md). The first release of this fork was build
09162026, published 2026-09-19.
What was checked on hardware in those first weeks:

| | |
|---|---|
| Wi-Fi | works |
| Bluetooth | works — `hci0 Type: Primary Bus: SDIO`, scanning finds devices |
| USB host | works — a USB mouse enumerates, HID binds, input node appears |
| Speaker | works, and `Playback Path` is `SPK` out of the box |
| Kodi | builds and runs, 21.3-Omega with 67 addons |
| Swap | zram 1.5 GB at priority 100, eMMC partition at 10, both active |
| Kernel modules | 6.3 MB, stripped of debug info (was 100 MB) |
| Bootloader | ours, with power-off, splash, charge animation and a console |
| Bluetooth gamepads | work — the HID gate had to be opened, see HARDWARE.md |
| Kernel | `Image` 32.9 MB; no OP-TEE, no dead GPU drivers, no unread debugging |

Bluetooth and USB host are the two things the upstream port cannot do. Both
come from the device tree and driver changes described in
[HARDWARE.md](HARDWARE.md).

New in 1.3, described in [KNOWN-ISSUES.md](KNOWN-ISSUES.md) and [TODO.md](TODO.md):

| | |
|---|---|
| Nintendo 3DS | Azahar in RetroArch, with GammaOS's azahar-nano changes and a profile (PGO); Super Mario 3D Land at 60 fps |
| PS2 | ARMSX2 in place of bmdhacks' PCSX2 fork, with a profile and ThinLTO; Jak and Daxter draws right |
| Vulkan | Arm's driver or malisx2, chosen per program (`/etc/darkos/vulkan.conf`) or per system in ES; libmali is the default |
| Sleep | deep sleep instead of s2idle (~42 mA against ~185), power-off after two hours asleep on battery |
| GPU driver | Arm's g29p1-5 in place of g29p1-4, pinned by commit and sha256 |
| Ports | a fixed gl4es in `/usr/lib/gl4es` for PortMaster ports that bring none, or whose own one is renamed away |
| Keys | Home no longer toggles Bluetooth; DraStic's menu on Home+X; Azahar swaps the screens on Back |
| N64 | mupen64plus_next draws on a thread of its own (GLideN64 threaded) |

New in 1.3.1 (build 10272026, 2026-10-28):

| | |
|---|---|
| Nintendo DS | DSperate starts games again on the dual-boot card (it took the empty cheats folder there for a cheat database); its screens side by side by default |
| GameCube | Dolphin runs on malisx2 too: occlusion queries, and lines no longer fault the GPU |
| PS2 | ARMSX2's audio buffer is 100 ms; PCSX2.ini had it under old keys ARMSX2 does not read, so it was 50 ms and a slow frame emptied it |
| Ports | GTA San Andreas: the trigger axes are hidden from the port, so the camera no longer turns by itself |
| EmulationStation | QUIT EMULATIONSTATION opens BaRT instead of a black screen; on the dual-boot card a system is listed once in EMULATOR SETTINGS |
| malisx2 | built from our fork; less CPU work a draw, AFBC textures and depth, the tiler's hierarchy levels; God of War about 8% faster than in 1.3 |
| Build | SDL2 and ONScripter built with optimisation (they were -O0) |

New in 1.4 (build 10312026, 2026-10-31):

| | |
|---|---|
| GameCube | Dolphin 2609a in place of February 2023's; savestates of the old one do not load |
| Nintendo 3DS | Azahar 2126.2 and upstream master's fixes after it (patches 021-026); the disk shader cache loads on a thread behind RetroArch's progress bar (027); the texture upload ring is 128 MiB, not 512, about 350 MB less RAM (028); the colour targets are AFBC on libmali (029); on malisx2, Luigi's Mansion 2 gets past its shader preload (Mesa's register allocation, malisx2 da1e3a2) |
| Dreamcast | flycast 2.7 with master's fixes; Atomiswave keeps its NVRAM |
| PS1 | standalone DuckStation is no longer in the image: its author did not agree to the way it was passed on; PS1 games run in RetroArch, as ES starts them by default; an update to 1.4 takes it off and keeps memory cards and savestates ([KNOWN-ISSUES](KNOWN-ISSUES.md#standalone-duckstation-not-in-the-image-since-14)) |
| PS2 | malisx2 by default, 10-12% faster than libmali; malisx2 d398141 (da1e3a2 in the image builds the same code for ARMSX2): one GPU job a draw (IDVS), FP16 fragment arithmetic for ARMSX2 (God of War 5-8% faster); EE Cycle Rate down to 27% in ARMSX2's menu, 50% by default |
| Other emulators | ScummVM 2026.4.0 (MIDI through FluidSynth, no dialog about it) and openMSX 19.1 start again; XRoar 1.12.1 starts too, but its screen stays on the power-on pattern ([KNOWN-ISSUES](KNOWN-ISSUES.md#xroar-and-openmsx-did-not-start--openmsx-fixed-in-14-xroar-in-15)) |
| Doom | LZDoom and GZDoom: no turning by itself, the RG52 pad's layout |
| HDMI | follows the cable on hotplug, debounced, not only at boot; sound over HDMI (the RK628's sound card had no pins, kernel eba0d6e); a game started from Ports counts as a game; RetroArch's picture is no longer on its side on a TV (patch 0025); doster00's pull requests #3-#5 |
| Scraper | ScreenScraper works again: with no developer login of the user's or the build's, ES fetches one from a friendly project's server (es-0003; [KNOWN-ISSUES](KNOWN-ISSUES.md#scraper-screenscrapers-developer-login-since-14)) |
| USB | ROMs from a PC over MTP: the console shows up in Windows as a media device "RG52 Mini" with a ROMs folder, about 21 MB/s; Options > Disable USB File Transfer turns it off ([KNOWN-ISSUES](KNOWN-ISSUES.md#usb-roms-from-a-pc-over-mtp-since-14)) |
| Scheduling | ES and ark may use realtime priority (LimitRTPRIO=99), which libmali asks for the thread that submits GPU jobs of a high-priority queue |
| RG43 Pro | `make rg43v` (doster00's pull request) |

New in 1.5 (build 11012026, 2026-11-02):

| | |
|---|---|
| Build | the plutovg and plutosvg sources build_pcsx2sa.sh leaves in /home/ark when it builds ARMSX2 afresh are removed; 1.4's image has them (3.3 MB), and the update to 1.5 takes their files off: the two folders stay with their `.git` in them, about 600 KB, since make-ota skips `.git` |
| malisx2 | 4c91f3c: upstream's 0.3.1 merged (dynamic rendering, timeline semaphores, events and real occlusion queries advertised; Mesa e07f62e); Castlevania 3-5% faster, a first start's shader compile about 4% longer (Luigi's Mansion 2: 100 s against 96); a profile trained on this code; 428b5b2: the DuckStation core on RetroArch's Vulkan driver no longer crashes on it |
| GameCube | Dolphin master c4856ead (2026-10-31) in place of 2609a: the ND Demo within the spread, 2609a's savestates load (same version) |
| Nintendo DS | DSperate f608b4c: the ARM9's IPC FIFO at send time, the lean rasterizer's attributes as the DS has them, a stylus speed option |
| GBA | armGBA, a core written for ARM, as a choice in EMULATOR SETTINGS beside mGBA, which stays the default; not offered where an update kept a hand-edited es_systems.cfg (TODO.md, "For 1.6") |
| SDL2 | 2.32.10 with release-2.32.x's 21ac66c8b: SDL_AtomicSet with a full barrier on ARM |
| Ports | gl4es bc4314d: wide lines drawn as quads where the driver has only 1 px |
| EmulationStation | UI Settings > START ON SYSTEM > LAST PLAYED SYSTEM, the default in place of NONE, after an update too (NONE can still be chosen): ES opens on the system of the game played last, with that game selected (es-0005; [KNOWN-ISSUES](KNOWN-ISSUES.md#es-start-on-the-system-last-played--since-15)) |
| USB pads | pads in Xbox 360 mode work: the kernel has xpad, with the init read some 360 clones wait for (kernel 1c9d338; [KNOWN-ISSUES](KNOWN-ISSUES.md#usb-pads-in-xbox-360-mode-did-nothing--fixed-in-15)); ES knows a pad it has a config for again (es-0006); in RetroArch the USB pads ES has a mapping for are players 1, 2…, then the console's controls, each pad by a profile made from ES's mapping, the hotkeys on player 1's pad (`ra-extpads.py`; [KNOWN-ISSUES](KNOWN-ISSUES.md#usb-pads-es-ignored-them-retroarch-put-them-after-the-console--fixed-in-15)) |
| Select | on ES's screen Select puts the screen out and lights it again reliably: its release no longer restarts the screensaver, the black screensaver keeps its brightness (es-0007), and Select's release has a 100 ms debounce (kernel; [KNOWN-ISSUES](KNOWN-ISSUES.md#select-on-ess-screen-the-screen-went-out-again-presses-seemed-lost--fixed-in-15)) |
| Headphones | with headphones in, the speaker is silent, during a game too: the playback path follows the jack (`headphone-path.sh`, run by a udev rule), and the codec turns the speaker's amplifier off when the path changes mid-stream (kernel d188e7c); with HDMI in, headphones win ([KNOWN-ISSUES](KNOWN-ISSUES.md#headphones-the-speaker-played-too--fixed-in-15)) |
| EmulationStation | UI Settings > Show Clock shows the clock (at the bottom right, it was below the screen); the battery's percent at the top right is on the screen; nes-box shows a game's logo whole, in the bar at the bottom (es-0004, `1.5-nesbox-marquee.sh`; [KNOWN-ISSUES](KNOWN-ISSUES.md#es-no-clock-the-batterys-percent-off-the-screen-a-games-logo-in-the-corner--fixed-in-15)) |
| PortMaster | its `get_controls` hides the console's own controls from a port when a pad is in (`darkos-portpads`, ES's HIDE BUILT-IN GAMEPAD of the Ports); the screen's size it finds is probed again at boot and at each HDMI switch: `portmaster-e2big.sh` drops its cache (KNOWN-ISSUES, "PortMaster kept the other screen's size"); up to 1.10 it also patched the GUI for the screen's size, which PortMaster 2026.11 finds itself |
| RetroArch | a second choice in EMULATOR SETTINGS, `retroarch-next`: RetroArch from master (fab8d5f up to 1.9, a4d0a85 in 1.10, 62eeee4 in 1.11; 64-bit), our patches ported to it, its own config; v1.22.2 stays the default ([KNOWN-ISSUES](KNOWN-ISSUES.md#retroarch-from-master-retroarch-next-a-second-choice-since-15)) |
| XRoar | the Dragon 32 and the CoCo 1/2 get to BASIC: `-ram 2048` only for a CoCo 3; the Dragon 32 system's launcher `dragon.sh` is installed ([KNOWN-ISSUES](KNOWN-ISSUES.md#xroar-and-openmsx-did-not-start--openmsx-fixed-in-14-xroar-in-15)) |
| Sleep | not changed, but the notes advise unplugging USB devices before sleep and plugging a charger into an awake console: a USB headset on the port turns deep sleep into a loop of wakes ([KNOWN-ISSUES](KNOWN-ISSUES.md#usb-devices-on-the-port-in-sleep-it-woke-again-and-again--advice-in-15-not-fixed)) |

Checked for 1.5 on the dual-boot card: the update 1.4 -> 1.5 from `ROMs/update`
(70 files, every hook, the 1.4 snapshot kept), then the engines that changed,
each game as ES starts it, on 1.4 before the update and on 1.5 after it, the
same card: Dolphin (ND Demo 46.5 -> 47.5 fps), DSperate (59.5 -> 59.1), DraStic,
PPSSPP, flycast (Crazy Taxi, Atomiswave), PS1 in RetroArch32 and the DuckStation
core on Vulkan (Arm's driver, and malisx2, which 1.4 crashed on), Azahar, ARMSX2
on malisx2 (God of War 43.7 -> 44.0), Mina the Hollower, Mega Drive in RetroArch
and retroarch-next, GBA in mGBA and armGBA (6% CPU against 8%), N64; XRoar's
Dragon 32 and CoCo at BASIC's OK. No crash, the sound playing, the speed the
same.

New in 1.6 (build 11032026, 2026-11-04):

| | |
|---|---|
| Emulators | ARMSX2 master f6df1e69 with a profile retrained for it: Jak and Daxter +5%, Guitar Hero +6%, Burnout 3 +2%, God of War within the spread; DSperate v3.2.0 (PGO profiles refreshed, 3D fixes); Dolphin master e8c4246; the SDL3 shim with elderica's audio fix (PS2's sound when the device opens in another format) |
| OTA | `1.6-es-armgba.sh`: armGBA offered for GBA in an es_systems.cfg the update to 1.5 kept |
| Apple II | linapple master c984d03 (Slayer366's work: a startup chooser, an on-screen keyboard, SDL2 fullscreen fixes); our joystick-log patch dropped with upstream's 1857f40; the packages its build installs (imagemagick and 35 more) purged after it (2e2d763) |
| PS2 | AutoTune off by default, as ARMSX2 master has it; EE Cycle Skip up to 4, "Extreme Underclock" (pcsx2-0008), by hand: the game's own speed to full at fewer frames (God of War 28 -> 50 of 50 at the same 21 frames a second) |
| PS2 | ARMSX2's EE Cycle Rate down to 21% (pcsx2-0006), and Full EE Speed in Movies, on by default (pcsx2-0007): movies that stop at a low EE rate play; Guitar Hero at 21% about 59 vps on average ([KNOWN-ISSUES](KNOWN-ISSUES.md#guitar-hero-ps2-its-movie-stopped-its-speed-swung--in-16)) |
| Triggers | the dead zone at rest doubled to 1600 of 32767 (kernel 4e1991c): L2 no longer reads as pressed by itself in ARMSX2 ([KNOWN-ISSUES](KNOWN-ISSUES.md#l2-pressed-by-itself-in-armsx2--fixed-in-16)) |

Checked for 1.6 on the console: the update 1.5 -> 1.6 from `/roms/update` (46
files, every hook, the 1.5 snapshot kept; the files match the image's), and a
rollback to 1.5 from that snapshot before it; then each game as ES starts it:
ARMSX2 (God of War), Dolphin (ND Demo 50.3 fps), DSperate (Diddy Kong 60), GBA,
SNES, PPSSPP, linapple. No crash, the sound playing. ARMSX2's speed was
measured before the build, from the owner's savestates in four games
(TODO.md, "Upstream updates seen 2026-11-02"). The packages from 1.4, 1.3.1,
1.3, 1.2 and 1.1 were made the same way from the published images and not
installed.

New in 1.7 (build 11062026, 2026-11-06):

| | |
|---|---|
| malisx2 | 083892f: upstream's 0.3.2 (a tiler heap ring that grows, linear descriptor pools) and four v7 commits of pjperez' fork (image-only barriers narrowed, by-region barriers inside a pass without a barrier draw, BC1-7 sampled, 37 extensions in place of 28); in Bifrost's shader compiler (Mesa a63666c) spill slots aligned, if conditions known from uniforms folded, loop flags from one counter, cheap values recomputed where used; a profile trained on this code. On the console against 1.6's: God of War and Jak and Daxter from the owner's saves within the spread, Castlevania 3-5% faster, Luigi's Mansion 2's intro about twice as fast, at libmali's rate (the malisx2 session); a new shader cache ID, so each game compiles its pipelines once more ([KNOWN-ISSUES](KNOWN-ISSUES.md#vulkan-arms-driver-or-malisx2-chosen-per-system-13), "malisx2 0.3.2"). Then 083892f, which 1.7's image was rebuilt with: a spilled shader compiled again with more registers to spare, Luigi's Mansion 2 5% faster, the other games the same (TODO.md, "1.7 rebuilt with malisx2 083892f") |
| mupen64plus (standalone) | upstream's master of 2026-11-06: bounds checks in the Rice and Glide64mk2 plugins, Rice's texture cache no longer grows without bound, Game Boy cartridges mirrored and the MBC3 clock started for the Transfer Pak; Zelda Ocarina of Time as fast as before on Rice, Glide64mk2 and GlideN64 |
| 351Files | its file list shows again: since upstream's a6a3f49 its UI sizes were 0 on our devices and the screen stayed blank, 1.6's too (doster00's pull request #6) |
| J2ME | the freej2me core runs on the image's OpenJDK 21, no JDK 11 download, and is offered first (pull request #8) |
| RG43H / RG43V Pro | brought up to the RG52 Mini's level: ECWolf's menu, the FN button and Bluetooth, ES's script, zram sized from the RAM, PS2 and N64 settings, the gl4es builds (pull request #7); on the RG52 Mini nothing changes |
| ARMSX2 | master 1049db37 of 2026-11-04 (75 commits after 1.6's), with a profile retrained for it. From the owner's saves against 1.6: God of War within the spread, Jak and Daxter +7%, Guitar Hero +1%, Burnout 3 the same; 1.6's savestates load (TODO.md, "For 1.7") |
| Dolphin | 584366c; ND Demo and Metroid Prime as fast as 1.6's (45.7 / 45.5 and 35.2 / 35.2) |
| DSperate | v3.3.0 |
| linapple | upstream's SDL2 build (no sdl12-compat), and apple2.sh's HDD1/HDD2 handling from upstream dArkOS; 1.6 still had the SDL 1.2 build, as the recipe's cache was keyed by linapple's commit alone |
| 351Files | Chinese, Japanese and Korean file names drawn with Noto Sans CJK instead of boxes; Latin and Cyrillic ones as before |
| Bootloader | U-Boot rg52mini-1.5 with the overclocking tables (1.8 ships rg52mini-1.6, below): the system menu on a dual-boot card, a long press that leaves the charge screen no longer lost; the OTA writes it to a card with dArkOS alone ([HARDWARE](HARDWARE.md#the-bootloader)) |

Checked for 1.7: on the owner's new dual-boot card (card v1.5) the update
1.5 -> 1.7 from `ROMs/update` (73 files, 124 deleted, every hook, the 1.5
snapshot kept; the files match the image's), U-Boot, `resource` and p5 left
alone ("dual-boot card ... not touched"), up in 16.9 s with no failed unit, and
GammaOS boots from the menu after it. On the console the first 1.7 image went
on over 1.6 by its package (38 files), then the rebuilt image over the test 1.7
by its own; each engine that changed as ES starts it: ARMSX2 (God of War),
Dolphin (ND Demo), DSperate (Castlevania DoS), Azahar, openMSX, linapple,
mupen64plus standalone (Rice, Glide64mk2, GlideN64). No crash, the sound
playing. malisx2's and ARMSX2's speed was measured before the builds against
the versions they replace (TODO.md, "For 1.7" and "1.7 rebuilt with malisx2
083892f"). The packages from 1.6, 1.4, 1.3.1, 1.3, 1.2 and 1.1 were made the
same way from the published images and not installed.

New in 1.8 (build 11082026, 2026-11-08):

- U-Boot rg52mini-1.6 in place of rg52mini-1.5: on a dual-boot card booting
  GammaOS the Type-C probe now works, so a revision A board gets its panel kick
  (HARDWARE.md, The bootloader). The OTA packages to 1.8 write it to a card
  with dArkOS alone.
- Upstreams of 2026-11-07 (docs/TODO.md, "Upstream updates for 1.8"):
  RetroArch recovers a PCM left in SETUP (HDMI sound on its first start),
  Hypseus gets per-game -fastboot and DIP banks, ES starts 1.5 s sooner (it no
  longer waits for the welcome message), DSperate ff08a3c (v3.4.0 and after:
  a menu language and Cyrillic in its menus, filters and colour correction on
  the GPU, less CPU in Diddy Kong Racing), Dolphin 4a70679, retrorun 3.2.5.
- ARMSX2 2.9.2 (ba68927 of 2026-11-06) with a profile retrained for it:
  against 1.7's, Jak and Daxter from the owner's save the same, Burnout 3
  1.7% faster; the owner's savestate loads, our PCSX2.ini reads as before
  (TODO.md, "Upstream updates for 1.8").
- malisx2 0.4.0 (2a2a2cd, Mesa 3b0e036; handed over by the malisx2 session on
  2026-11-08 with the owner's word) with a profile retrained for it:
  upstream's 0.4.0 merged whole (push descriptors, indirect draws and
  dispatches, VkEvent, synchronization2, parallel-RDP) and our indirect draws
  through IDVS on top, with 0.3.3's fixes (master from 2026-11-07: ARMSX2 at
  3x no longer loses the device in God of War, instanced draws take
  firstInstance). Against 0.3.3: God of War +0.8%, Jak and Daxter +1.2%,
  Castlevania the same. Its shader cache ID is new, so emulators on malisx2
  rebuild their pipeline caches once.
- Zeebo: ZeebxTeam's zeebx core (v0.5.1) under RetroArch, ES system "zeebo"
  reading /roms/zeebo (a game zip as the console lays it out: `mif/<id>.mif`
  and `mod/<id>/...`; a zip with every file at its root stops at "IMICRO3D
  failed creation"). Two patches of ours: frames drawn in 2D reached a black
  screen under RetroArch's GL driver, and the 2D blits are cheaper (Action
  Hero 3D at about 60% of full speed, playable). The update adds the system
  to a user's own es_systems.cfg (ota/hooks/1.8-zeebo.sh).
- retrorun's games show their colours right: the kernel now swaps red and blue
  for RGB888 as the RK3562's display controller needs (Crazy Taxi was blue
  instead of yellow).
- ES no longer runs brightnessctl 20 times a second to watch the brightness
  (`es-0008`: it reads the backlight's files in sysfs): idle in the menu the
  whole system takes 36% of a core instead of 56%, the CPU's mean clock 719
  MHz instead of 774 (PERFORMANCE.md).
- Options -> Tools -> DDR Overclock (RG52 Mini): writes the memory loader that
  runs the memory at 928 MHz instead of 798 to the internal eMMC, after a
  warning that has to be accepted, or puts the stock one back; English or
  Russian after ES's language (HARDWARE.md, "The memory clock").

Checked for 1.8: on the owner's dual-boot test card (1.7 with malisx2 0.4.0,
ARMSX2 2.9.2, the DDR tool and a kernel put on by hand) the update 1.7 -> 1.8
from `ROMs/update` (109 files written, the 3 put on by hand among them, 7
deleted, every hook, the 1.7 snapshot kept; the files match the image's), p1,
p2 and p5 left alone ("dual-boot card ... not touched"), up with no failed
unit and the memory at 928 MHz as before. A first try stopped at the space
check (19 MiB free on /boot, 43 needed: a spare kernel of ours lay there) and
changed nothing. Then each as ES starts it: ARMSX2 (God of War), Dolphin (ND
Demo), DraStic and DSperate (Diddy Kong Racing; DSperate also Castlevania
DoS), Azahar (Castlevania), PPSSPP, N64 (AeroGauge), Dreamcast (Crazy Taxi),
Saturn (Resident Evil), Zeebo (Action Hero 3D), GBA, SNES and linapple: the
picture right, the sound playing, no crash while playing. Not new in 1.8:
Azahar stopped by SIGTERM sometimes ends in dynarmic's "Unhandled SIGSEGV"
(one stop in two under 1.7's retroarch as under 1.8's, bound from the OTA
snapshot; the core is the same file), and AeroGauge's attract mode cuts
between cameras with a black wedge under both retroarch32 builds. The
packages from 1.6, 1.5, 1.4, 1.3.1, 1.3, 1.2 and 1.1 were made the same way
from the published images and not installed.

New in 1.9 (build 11122026, 2026-11-12):

- Options -> Update says what is wrong with a file in the update folder
  instead of passing over it: damaged or cut short in the download, made for
  another build, not a .tar (`darkos-ota local-problems`, OTA.md); "up to
  date" names the build. Checked on the console with a 47-byte package, a
  package from 1.5 to 1.7 and a .part file.

- ARMSX2 gets PCSX2's game patch database: `resources/patches.zip` made from
  PCSX2/pcsx2_patches b919d7f (2026-11-09; first taken at 192ee9b of
  2026-10-31, which the checks below used) as their CI makes it; before, every
  game start logged "Failed to open patches.zip" (TODO.md). Nothing is applied
  by itself: every one of its 4719 files keeps its patches in named groups, and
  ARMSX2 enables only unlabelled ones on its own. The pause menu (Select+X) ->
  Settings -> Graphics Settings has "Apply Widescreen Patches" and "Apply
  No-Interlacing Patches" for every game, Game Properties -> Patches the rest
  per game. Checked on 1.8 with the zip bound in (2026-11-09, Jak and Daxter):
  as it is, 3 patches found and none on; with widescreen on, "Widescreen 16:9"
  enabled and the picture 16:9 across the whole panel; No-Interlacing enabled
  from the game's settings; the speed the same in all three (KNOWN-ISSUES.md).

- Before a game starts, the BIOS files its emulator cannot start it without
  are listed on the screen with the folder they go to, instead of a silent
  return to ES; when RetroArch still fails at once, it starts again with its
  log on and its error lines are shown (`darkos-bios-check`, KNOWN-ISSUES.md
  "BIOS check before a game starts"). The rules come from the cores' sources,
  not their .info lists. Options -> Advanced -> Disable BIOS Check turns both
  off. Checked on 1.8 with an empty folder over /roms/bios (2026-11-09): Sega
  CD, PS2 (in Russian), Atomiswave and Lynx boxes, the second start's box with
  the core's own line, no box with the owner's BIOS, the switch both ways.

- Opera (3DO) and SwanStation (PS1) are built from upstream, pinned 595fd1d
  and 631f0fb, instead of rg503's builds of 2024. Both now start a game
  without a BIOS file: Opera on its built-in Opera Boot (its default even with
  a file; Core Options -> BIOS (rom1) picks the file), SwanStation on
  OpenBIOS. SwanStation's RK3566 rumble patch is dropped: it wrote to PWMs that
  are the fan and the backlight here, and never could. Checked on 1.8
  (2026-11-09): Opera Boot's screen with and without files; Double Dragon at
  60 fps on both SwanStation builds, the new one also with no BIOS
  (KNOWN-ISSUES.md).

- OpenCL through the standard loader (ocl-icd), for 64-bit and 32-bit
  programs: /etc/OpenCL/vendors/mali.icd points it at the Mali blobs, OpenCL
  3.0 in both, and the 32-bit loader is installed. Debian 11's FFmpeg 4
  libraries for 32-bit ports could not load at all: 22 libraries they link
  were missing, and libx264 asked for an executable stack, which glibc 2.41
  refuses to dlopen(). The build installs the missing ones and clears the flag.
  Checked on the 1.9 test build (2026-11-09): a kernel on the GPU through the
  loader in both, ES's video previews with and without the file, 300 frames of
  H.264 decoded by the 32-bit libraries (KNOWN-ISSUES.md).

- Options -> Update says when another update follows the one it installs: from
  1.9 a release brings packages from the two releases before it only, and an
  older card updates in steps (`darkos-ota check` lists what follows, `darkos-ota
  next`). A rollback merges the package database instead of putting the old
  one back: what was installed, removed or upgraded with apt after the update
  stays as it is, and what the update changed goes back to the old build's,
  files included. Checked on the console (2026-11-09): a rollback from the 1.9
  test build to 1.8 with 27 packages installed after the update, then 1.9 again
  through the menu from a test feed (OTA.md).

- malisx2 0.5.0 (86b16a8, on top of the 0.4.1 below; handed over by the
  malisx2 session on 2026-11-12 with the owner's word): upstream's 0.5.0
  (other Mali GPUs; nothing new for the G52) and a shader's uniform words in
  the whole 64-word FAU block for fragment shaders: Castlevania on the Azahar
  core 3% faster, 4.5% with the same for vertex shaders, which the RetroArch
  launcher asks for when it starts that core; God of War and the ND Demo as
  they were. A new shader cache ID once more (KNOWN-ISSUES.md, "Vulkan: Arm's
  driver or malisx2").

- malisx2 0.4.1 (02ca776, Mesa 3b0e036 and the profile as in 1.8; handed
  over by the malisx2 session on 2026-11-11 with the owner's word): upstream's
  0.4.1 merged (buffer device addresses and std430 uniform buffers on v7, a
  shader that reaches a binding its pipeline layout lacks fails to build
  instead of reading past the layout). The speed of ARMSX2, Dolphin and Azahar
  is the same. Its shader cache ID is new, so emulators on malisx2 rebuild
  their pipeline caches once (KNOWN-ISSUES.md, "Vulkan: Arm's driver or
  malisx2").

- Saturn on retrorun and retrorun32 starts again: the launcher the image
  installed called retrorun without its config and without the RG52 Mini's
  profile, and the game did not start (christianhaitian's fix of 2026-11-08,
  ported). DSperate main 0688b41 (v3.4.1 and after: local wireless keeps its
  frame phase), PCSX2's patch database of 2026-11-09, gl4es 1e5d45c; armgba no
  longer offers netplay (TODO.md, "Upstream updates for 1.9").

- armN64, a second low-level Nintendo 64 core (the armGBA author's), offered
  last in the N64 list of EMULATOR SETTINGS; parallel_n64 stays the default.
  Two patches of ours let its GL renderer draw in RetroArch's gl driver:
  Zelda's title at 60 frames a second with a sixth of the CPU; as upstream
  has it the core draws on the CPU here, at 42. Dolphin db2afcb, with two CRT post-processing shaders (crt_pi costs
  2.5% in the ND Demo; `PostProcessingShader = crt_pi` in GFX.ini), armGBA
  v1.5, gl4es 8b1a3da (TODO.md, "Upstream updates for 1.9", the second look).

- Over USB (MTP) a PC sees files and folders whose names start with a dot,
  such as `/roms/.darkos`; up to 1.8 umtp-responder was told to hide them.

- The image's PortMaster installer installs the latest PortMaster (2026.11.12-1059
  in 1.9's image). The installer in PortMaster's release was not rebuilt and installed
  2026.06.23, which knows no newer runtime and cannot read newer ports'
  port.json; the build puts the release's PortMaster.zip into it
  (`scripts/rk3562/pm-installer-update.py`). A card made from an earlier image
  keeps its PortMaster, which lives on the ROMs partition that an update does
  not touch: PortMaster offers its own update when started with Wi-Fi
  (KNOWN-ISSUES.md, "PortMaster: the latest version, and ports copied by hand").
  This was a mistake, undone for 1.13. The installer is the stable channel's
  on purpose, and the latest release's PortMaster.zip is a beta, so 1.9 to 1.12
  installed the beta channel.

- Ports with PortMaster 2026.11: PortMaster started from Ports runs as ark
  (A/B and X/Y were swapped in its menus), a port that exports the controller
  config itself no longer fails with "Argument list too long" (GTA San
  Andreas), and a port copied again over USB or through Android gets its
  execute bits at every start (`runport.sh`, `portmaster-e2big.sh`; the same
  KNOWN-ISSUES section).

- The Azahar core no longer binds null descriptors on Arm's driver
  (`azahar-patch-034`): a 3DS game that sampled one lost the Vulkan device on
  the stock libmali and RetroArch ended, as Super Mario 3D Land did entering
  world 6-3 (KNOWN-ISSUES.md, "No null descriptors on Arm's driver").

- Options -> Tools: DDR Overclock and LED Settings say "Select + Start to
  Exit" on their exit button.

Checked for 1.9: the release build (20261112155920) on the owner's dual-boot
test card, installed from `ROMs/update` over the test build before it (the
tests before the release were four builds, each put over the last by a
package; the first went on over 1.8). No failed unit, `dpkg --audit` clean,
the files the repo's, the owner's emulator settings kept; then each as ES
starts it, with sound and the right picture: ARMSX2, Dolphin and Azahar on
both Vulkan drivers, DraStic and DSperate, PPSSPP, N64 on parallel_n64 and on
armN64, Dreamcast, Atomiswave, Saturn standalone and on retrorun, Zeebo, GBA
on both cores, SNES, linapple, PS1 on both cores, Sega CD, and the ports Don't
Starve, GTA San Andreas, Postal 2, Doom 3 and Mina the Hollower (TODO.md,
"Upstream updates for 1.9", has the numbers). Super Mario 3D Land's world 6-3
runs on both drivers. The packages from 1.8 and 1.7 were made the same way
from the published images and not installed as released; their one new hook
(`1.9-es-armn64.sh`) was run on the console by hand, twice.

New in 1.10 (build 11172026, 2026-11-17):

- The screen keeps its brightness over a power-off with the backlight off
  (the sleep hook's power-off after two hours on battery, a power-off under
  ES's black screensaver); up to 1.9 the next boot came up at 5%
  (`darkos-backlight-keep`, KNOWN-ISSUES.md, "The screen at 5% brightness
  after a start").
- `retroarch-next`, the second RetroArch, is built from master of 2026-11-12
  (a4d0a85; fab8d5f of 2026-10-31 up to 1.9). Nothing changes in how it is
  offered or set up (KNOWN-ISSUES.md, "RetroArch from master").
- malisx2 with upstream's main after 0.5.0 (our fork's 4636921, which merges
  upstream's b5bc81a; handed over by the
  malisx2 session on 2026-11-15) and a profile trained on it: a pass's tiling
  no longer waits for the fragment work of the pass before it. Castlevania
  1.5-2% faster, PS2 and GameCube as before; each game compiles its
  pipelines once more (KNOWN-ISSUES.md, "malisx2 with upstream's main after
  0.5.0").
- ES knows the ShanWan "PS3/PC Wired GamePad" (USB 2563:0523) without
  CONFIGURE INPUT; up to 1.9 its buttons did nothing until it was configured.
  An update adds its config to a device's own es_input.cfg unless the pad has
  one there (KNOWN-ISSUES.md, "USB pads: ES ignored them").
- On HDMI: a 3DS game stays on the TV (it went to the panel: Arm's Vulkan
  driver offers the first connected connector, so the panel's is forced off
  while HDMI is chosen), ES fills the TV after the cable is put back, and the
  TV no longer loses the picture for a moment between ES and a game (the
  kernel's console set 720p on HDMI each time nothing held it; the command
  line no longer asks for that). KNOWN-ISSUES.md, "A 3DS game went to the
  panel".
- Kodi on HDMI: upright (it was turned for the panel on the TV too), its
  sound on the TV (it went to the speaker), and on the panel after the cable
  is pulled (black when the console had booted with HDMI in). KNOWN-ISSUES.md,
  "Kodi on HDMI".
- HDMI: the TV no longer loses the picture for half a second four times every
  minute; sound to the RK628 is always 48 kHz (44.1 kHz did it). KNOWN-ISSUES.md,
  "HDMI: the TV lost the picture once a minute".

Checked for 1.10: the release build (20261117053629) on the owner's dual-boot
test card, installed by a package over the test build before it
(20261115080012, which had gone on over 1.9). No failed unit, no bad kernel
line, `dpkg --audit` clean, the files the repo's (the HDMI scripts,
`.asoundrchdmi`, kodi-gbm as checked), the owner's es_input.cfg kept (the new
one beside it as `.ota-new`). Then each as ES starts it, on the panel, with
sound and the right picture, as fast as the test build or faster: ARMSX2,
Dolphin and Azahar on both Vulkan drivers, DraStic and DSperate, PPSSPP, N64
on three cores (parallel_n64 and armN64 among them), Dreamcast, Atomiswave, Saturn
standalone and on retrorun, Zeebo, GBA on both cores and on retroarch-next,
SNES and PS1 on both RetroArchs, WonderSwan, linapple, Sega CD, and the ports
Don't Starve, GTA San Andreas, Postal 2, Doom 3 and Mina the Hollower. The
HDMI fixes were checked on the TV before the build (the owner; the grabber
for the blinks), not again on this image. The ShanWan hook
(`1.10-es-input-shanwan.sh`, in the packages from 1.9 and 1.8, not in one
between two 1.10 builds) was run by hand on copies of es_input.cfg: one with
the pad left as it was, one without it got the entry. The packages from 1.9
and 1.8 were made the same way from the published images and not installed
as released.

New in 1.11 (build 11182026, 2026-11-19):

- PortMaster and its ports get the size of the screen in use: PortMaster
  2026.11 kept the size it found first, so after a start on the TV it laid
  itself out for 1920x1080 on the panel too, and the other way round. Its
  cache is dropped at boot and at each HDMI switch. The patch of PortMaster's
  GUI for the screen's size is gone: since 2026.11 PortMaster finds the size
  itself, and the code it patched is no longer there. KNOWN-ISSUES.md,
  "PortMaster kept the other screen's size".
- Upstream updates: armGBA v1.8 (Mega Duck, Action Replay cartridges,
  states, a Video Threads option), armN64 v1.3, Opera, XRoar 1.13.1, and
  `retroarch-next` from master of 2026-11-18 (62eeee4). docs/TODO.md,
  "Upstream updates for 1.11".
- Ports: a pad plugged in after boot is player 1 (the ports took the
  console's own controls, which come first). EMULATOR SETTINGS > Ports >
  HIDE BUILT-IN GAMEPAD: AUTO (when a pad ES knows is in), YES, NO (es-0010,
  `darkos-portpads`; KNOWN-ISSUES.md, "Ports: a USB pad plugged in after boot
  did nothing").
- CONFIGURE INPUT is left with Select + Start (it took a keyboard's ESC
  only), and says so (es-0009; KNOWN-ISSUES.md, "CONFIGURE INPUT could be
  left only with ESC").
- Bluetooth gamepads that pair the old way and never bond give input again:
  BlueZ's `ClassicBondedOnly=false`, meant to be in the image since September,
  was skipped by the build (1.8 to 1.10 at least shipped without it). The
  update adds it (KNOWN-ISSUES.md, "Bluetooth gamepads: paired, connected, no
  input").
- malisx2 0.5.1 (eb79fed, Mesa on its November base; handed over by the
  malisx2 session on 2026-11-17) and a profile trained on it: more Vulkan
  features (logicOp, wide lines, draw parameters, 8-bit indices, the 1555
  formats among them), speed as in 1.10; each game compiles its pipelines
  once more (KNOWN-ISSUES.md, "malisx2 0.5.1").

Checked for 1.11: the release build (20261118214530, from ee61fce) on the
owner's dual-boot test card, installed by the release's own package over
1.10. What had been put on the console by hand since 1.10 (PortMaster's cache
fix, malisx2 0.5.1, BlueZ's input.conf, ES with es-0009 and es-0010,
`darkos-portpads`, PortMaster's control.txt) was set back to 1.10's files
first, so the package brought each. No failed unit, no bad kernel line,
`dpkg --audit` clean, the files the repo's, the owner's settings kept;
input.conf with `ClassicBondedOnly=false`, ES with both new lines, control.txt
with the E2BIG guard and the pad hiding; malisx2's driverInfo and
pipeline-cache UUID those of the malisx2 session's `pgouse-051` (the sha256
differs: 8272c974... built in the image's chroot, 72f0eb1b... theirs);
armGBA, armN64 and Opera byte for byte the builds tried before. The image's
PortMaster installer has 2026.11.17-0700 (1.10's had 2026.11.12-1059), the
version the console had updated itself to and the pad hiding was tried on;
both control.txt patches apply to its file. Then each as ES starts it, on the
panel, with sound and the right picture, at 1.10's speed: ARMSX2, Dolphin and
Azahar on both Vulkan drivers, DraStic and DSperate, PPSSPP, N64 on three
cores (armN64 among them), Dreamcast, Atomiswave, Saturn standalone and on
retrorun, Zeebo, GBA on the default core, armGBA and retroarch-next, SNES and
PS1 on both RetroArchs (PS1 on three cores), linapple, Sega CD, and the ports
Don't Starve, GTA San Andreas, GTA 3, Postal 2 and Mina the Hollower (Doom 3
is no longer on the card). Azahar's first run after the update was slow in
its first seconds on both drivers (59.3 -> 55.8 fps on Arm's, 59.1 -> 48.4 on
malisx2); a second run was as in 1.10 (59.6, 59.1). The hook
`1.11-bt-classic-bonded.sh` was run on copies of input.conf: an edited file
without the setting got it (once, when run twice), one with its own setting
was left as it was. The package from 1.9 was made the same way from the
published images and not installed.

New in 1.12 (build 11222026, 2026-11-22):

- Options > Advanced > Fix Audio with a TV on HDMI no longer leaves the sound
  on the speaker: it killed ES first, and systemd ended the script with ES's
  service before it was done. ES is now restarted at the end, through its
  own restart mark (KNOWN-ISSUES.md, "Fix Audio with HDMI in left the sound
  on the speaker").
- The Options tools (Wifi, Bluetooth and the rest) show on a TV, upright,
  and on the panel after a switch of screens: they lay on their side on a TV
  the console was started with, and showed nothing on the other screen after
  a switch. The kernel makes the console's buffer fit both screens
  (KNOWN-ISSUES.md, "The Options tools on a TV").
- OpenEnroth (PortMaster's Might and Magic VII): clicks land under the
  cursor once the game's `openenroth.ini` has `mode = fullscreen`,
  `width = 640`, `height = 480`: its window is then 640x480, the size its own
  cursor is drawn for. SDL kept the panel's mode for a window sized before it
  was shown (KNOWN-ISSUES.md, "OpenEnroth (Might and Magic VII)").
- J2ME works again, with both cores on the image's OpenJDK 21: no JDK
  download, and freej2me-plus draws (rg503's core of 2026-11-17). The 1.7 fix
  for it had been overwritten in every image since (KNOWN-ISSUES.md, "J2ME").
- Chargers that stopped charging a second after the plug (the Type-C side's
  PD tries reset the charger to none) keep charging; a charger the BC
  detection does not know charges at 1.5 A; a powered hub no longer gets the
  console's 5 V against its own (kernel 70524fc; KNOWN-ISSUES.md, "Some
  chargers stopped charging").
- Emulators updated: DSperate 3.5.0 (DS, a third less CPU), armGBA 1.8.1,
  armN64 1.4.1, zeebx 0.6.0, Dolphin and the second RetroArch from their
  masters of 2026-11-21, ARMSX2 2.9.5 with a profile retrained for it (PS2,
  about 1% faster than 2.9.2) (TODO.md, "Upstream updates for 1.12").

Checked for 1.12: the release build (20261122092638, from b86c72a) on the
owner's dual-boot card, by the release's package 1.11 -> 1.12 over 1.11, what
had been put on the console by hand since 1.11 (Fix Audio, the HDMI scripts,
the test kernels, the 64-bit libSDL2) set back to 1.11's files first: 741
files written, the two dpkg files merged, no failed unit after the reboot,
the snapshot in place. In the image, before: the kernel with the charger fix
and the console following the output, libSDL2 byte for byte the build of 0008
the owner tried in OpenEnroth, nds.sh, the HDMI scripts, Fix Audio, darkos-ota
and Update.sh as in the repository, ARMSX2 built at 378e6bc with the 2026-11-21
profile, malisx2 as in 1.11, PortMaster's installer as in 1.11. Then each as
ES starts it, on the panel, with sound and the right picture: ARMSX2 (God of
War 37.7, Jak 17.1 fps on the owner's settings; 38.3 and 17.5 in 1.11's
check, one run each), Dolphin (the ND Demo 50.1), DraStic and DSperate
(upright), Azahar 60 (55.8 in 1.11's first run), PPSSPP, N64 on three cores,
Dreamcast, Atomiswave, Saturn standalone and on retrorun, Zeebo, GBA on three
cores, SNES and PS1 on both RetroArchs, WonderSwan, linapple, Sega CD, J2ME on
both cores, and the ports GTA 3, Doom 3, Mina the Hollower, Need for Speed
Underground and OpenEnroth. The charger fix was tried before the build on the
test kernels (KNOWN-ISSUES.md, "Some chargers stopped charging"). The package
from 1.10 was made the same way from the published images and not installed.

New in 1.13 (build 11272026, 2026-11-27):

- Dolphin is built with clang and a profile for its profile-guided
  optimisation, trained on Super Mario Galaxy 2, Metroid Prime and the ND
  Demo: Galaxy 2 +4 to +8% against the gcc build of 1.12, a game outside the
  training (the Soulcalibur II demo) level to +2% (TODO.md, "For 1.13").
  Its upstream stays at b2c2c21: 44a1e00 was slower, with a profile of its
  own too (TODO.md, "second round").
- Wii games take input: an emulated Wiimote with a Nunchuk on the built-in
  pad by default (the right stick the pointer). Wii games run from /roms/gc,
  under GameCube in ES.
- Dolphin no longer hangs in Soulcalibur II: the GPU thread is synchronized
  for that game (KNOWN-ISSUES.md, "Dolphin: Soulcalibur II hung").
- NPU UPSCALE, an option in ES's EMULATOR SETTINGS for the 3DS, the PSP,
  PS1 and the 16-bit consoles (off by default): the emulator's native frame
  enlarged by a small neural network of dArkOS's own on the RK3562's NPU
  instead of by nearest pixels — the 3DS's top screen x3 (Azahar, one screen
  shown), the PSP x3 brought down to the screen's height (PPSSPP standalone,
  rendering at 1x), PS1 x3 (pcsx_rearmed in the 32-bit RetroArch,
  DuckStation and SwanStation in both 64-bit ones), Mega Drive, Sega CD and
  32X, SNES, NES, PC Engine and Neo Geo x3 in RetroArch, with square pixels
  (a little wider than 4:3). The kernel powers the NPU now, as a module loaded
  only for such a game (KNOWN-ISSUES.md, "NPU UPSCALE", where a table says
  which emulators and frames). On a TV over HDMI too, the picture as large as
  the screen allows in the frame's shape (KNOWN-ISSUES.md, "On a TV"). The
  Vulkan layer's part of it and the GLES library's cost the GPU less since
  2026-11-25 (the AI-SR session; on the panel the PSP fitted: Mali 58% ->
  40%, Mega Drive 23% -> 19%, PS1 23% -> 20%; KNOWN-ISSUES.md, "Cheaper
  passes").
- RetroArch's slang shaders come with the image (libretro's slang-shaders in
  `~/.config/retroarch/shaders/shaders_slang`, about 84 MB; the owner,
  2026-11-24/25): its Vulkan driver reads only these — Azahar's 3DS, or a core
  of the 64-bit RetroArchs set to Vulkan — so no one has to fetch them with
  the Online Updater. The presets whose passes are sized from the source
  (xBR-lv3, ScaleFX, ArtCNN) no longer crash RetroArch (patch 0027); on this
  GPU they are slow (KNOWN-ISSUES.md, "RetroArch's shaders on the Mali-G52").
  The GLSL ones, for `gl`, were there already; their clones' `.git` (24 MB in
  each RetroArch) is left out.
- Emulators updated: DSperate 4.0.2 (DS: saves written safely, DSi sound
  and cameras, a tenth less CPU in Diddy Kong Racing DS; its 3D at 2x by
  default, KNOWN-ISSUES.md, "DSperate: the 3D at 2x by default"), armGBA 2.0, the PS2
  game patches (TODO.md, "Upstream updates for 1.13"); Azahar 2127.0.1 with
  GammaOS's changes carried over and a profile trained on it (each game
  compiles its shaders once more on its first run), RetroArch's next branch,
  SDL 2.32.11, GameTank, the PS1 core pcsx_rearmed (TODO.md, "second
  round").
- PortMaster: the image installs the stable channel again (2026.06.23-0015).
  Images 1.9 to 1.12 installed the beta. A card that has the beta keeps it,
  since an update does not touch the ROMs partition. To go back to stable,
  with Wi-Fi on: PortMaster → Options → System → "Release Channel: beta",
  press A and confirm twice (the channel, then the downgrade); PortMaster
  downloads the stable version and restarts. Its
  window fills the screen again through our `pugwash` patch, which 2026.06
  needs (KNOWN-ISSUES.md, "PortMaster: images 1.9 to 1.12 installed the beta
  channel").
- Options → Advanced no longer has "Switch to SD2 for Roms": the RG52 Mini
  has one card slot. The script looked for a second card (mmcblk2), found
  none, and left PortMaster and the other tools out of the menu until a
  reboot, as it unmounts their folder first. The update deletes the old
  copy.
- Sleep: a press of the power key while the console goes to sleep brings it
  back again; the sleep hook's wake alarm was "+1" and could go off before
  the kernel counted it, leaving the console asleep with no alarm
  (KNOWN-ISSUES.md, "A press on the way down could leave the device asleep").

Checked for 1.13: the release build (20261127135106, from 1d3f6b2,
rk3566_core_builds 9190410) on the owner's dual-boot card, by OTA from the
last 1.13 test build (20261126070706), which had come over 1.12 by way of the
first test build (its package 1.12 -> 1.13, made the same way: 5878 files,
no failed unit): 184 files written, no failed unit after the reboot, "Switch
to SD2 for Roms" gone. Nothing was on the console by hand. In the image,
before: Azahar's `.text` the same as the core measured with the new profile,
armGBA and armN64 as built in the test chroot, pcsx_rearmed and yabasanshiro
the prebuilt files expected (e7d06c0's and 996dfd5's), SDL 2.32.11 (2e5b9a860), retroarch-next at 25a1ee8, libnpusr_gles, the layer
and the models as in the test builds, nds.sh, darkos-ota, Update.sh, the
RetroArch launchers and portmaster-e2big as in the repository, malisx2 as in
1.12, PortMaster's installer the stable channel's 2026.06.23-0015, 52 MiB free
on `/boot`. Then each as ES starts it, on the panel, with sound and the right
picture, within a frame of the test build of 2026-11-26: ARMSX2 (God of War
38.1, Jak 17.4), Dolphin (the ND Demo 50.5), DraStic and DSperate, Azahar
(59.3; 60.1 with NPU UPSCALE), PPSSPP (also with NPU UPSCALE), N64 on three
cores (parallel_n64, armN64, and mupen64plus_next, which the build takes from
its branch's head: AeroGauge 60, Zelda's title 58), Dreamcast, Atomiswave,
Saturn standalone and on retrorun, Zeebo, GBA (armGBA too, and on
retroarch-next), SNES, Mega Drive (also with NPU UPSCALE), PS1 on pcsx_rearmed
(also with NPU UPSCALE), SwanStation with NPU UPSCALE, PS1 on retroarch-next,
Sega CD, J2ME, and the ports Doom 3 and Mina the Hollower. same_cdi, also
from its branch's head, was not run (no CD-i game or BIOS on the card); its
libraries resolve. NPU UPSCALE on a TV and the sleep fix were checked on the
test builds and not again. GammaOS
booted from the card with 1.13's dtb on `/boot` (2026-11-26). The release
packages from 1.12 and 1.11 were made the same way from the published images
and not installed.

New in 1.14 (build 12202026, 2026-12-21):

- The 3DS draws with malisx2 instead of Arm's driver: the same fps in
  Castlevania, Luigi's Mansion, Super Mario 3D Land and Sonic Generations, at
  2-6 points less CPU of the four cores (Arm's driver keeps a thread of its own
  busy). MALI in the 3DS system's EMULATOR SETTINGS > VULKAN DRIVER takes Arm's
  driver back. After the update a game may be slower for its first seconds
  once while malisx2 builds its own pipeline caches (KNOWN-ISSUES.md, "One
  driver per process").
- Dreamcast (the standalone flycast): the wait loops of the Dreamcast SDK
  (Crazy Taxi, Sonic Adventure 2, Jet Set Radio, Shenmue, Dead or Alive 2,
  GTA 2) are fast-forwarded instead of run, from EasyCast 0.3.2: the same fps,
  the emulator's thread at about a sixth less CPU in Crazy Taxi and half on
  its title screen (docs/TODO.md, EasyCast). The SH4 recompiler is EasyCast
  0.3.3's: the same fps again, about a quarter less CPU in CPU-heavy games;
  a game takes a few seconds longer to start.
- NPU UPSCALE works for the PSP: 1.13's image had no NPU part in the PSP's
  launcher, as it went into `ppsspp/ppsspp.sh` and this image installs
  `ppsspp/ppsspp.sh.rg52mini`; with the option ON a PSP game started as
  without it (KNOWN-ISSUES.md, "NPU UPSCALE did nothing for the PSP in
  1.13"). Checked on a card written from the 1.13 image, on the panel.
- Ports take a generic USB pad again on a card written from 1.13: the stable
  PortMaster (2026.06) gave a port's SDL no mapping for a pad SDL does not
  know itself, so such a pad was no controller, and with HIDE BUILT-IN GAMEPAD
  on AUTO the port had none (KNOWN-ISSUES.md, "Ports: a generic pad was no
  controller on cards written from 1.13"). On a card still on the stable
  channel from an image up to 1.8, PortMaster's own menu no longer loses the
  console's controls while a pad is in.
- The build: the 32-bit chroot is set up before the NPU library's armhf
  build when RetroArch32 comes from the cache (it stopped the build then);
  RetroArch's slang shaders are cloned with retries and their absence stops
  the build; the RetroArch launchers' second start (after a game failed to
  load) gets NPU UPSCALE's environment too; `make-ota.py` compares the second
  ADC of the dual-boot menu as well.
- NPU UPSCALE, from the review of 1.13's native code: on a TV the window
  itself and a 640x480 frame scaled x2 are no longer taken for a frame; a
  screen of a size the models do not know is shown as drawn; the NPU's
  picture is shown only while it is at most five frames old, so an NPU that
  stops answering brings the game's own picture back; the Vulkan layer does
  not reuse a slot still on the GPU, never waits for ever after a failed
  submit, and keeps its code loaded while its NPU thread lives; the kernel
  refuses a submit whose task buffer is not the caller's (the probable path
  of the 2026-11-24 crash) and lets the interrupt handler finish before an
  aborted job is freed (kernel_rk3562 3845295e6). Checked on the console:
  KNOWN-ISSUES.md, "NPU UPSCALE: what the review of 1.13 found in its native
  code".
- malisx2 0.7.1 (9e123e0, with its profile `malisx2-20261216`; Mesa on its
  December base, 027bf0f): upstream's 0.6.2, 0.7.0 and 0.7.1 merged by the
  malisx2 session, at 0.6.1's speed in its runs and the ND Demo 4% faster;
  `VK_EXT_extended_dynamic_state3` hidden on v7 (the Azahar libretro core
  crashed with it); a new shader cache ID, so each game compiles its pipelines
  once more after the update (KNOWN-ISSUES.md, "malisx2 0.7.1"). Since
  2026-12-19 malisx2 is at 28600a5 (Mesa 5697a07a, the same profile): 3DS
  screens no longer show red and blue exchanged for about ten frames after a
  state load, and pipelines compile about a quarter faster. Since 2026-12-20 it
  is at 867b5fd (Mesa 96d7aa42): texel buffer fetches in fragment shaders are
  one instruction: Luigi's Mansion 2 about 5% faster, Castlevania (at its
  60 fps cap) unchanged (KNOWN-ISSUES.md, "malisx2 867b5fd"); pipelines
  compile once more.
- The update removes the `.ota-new` files it puts beside a user's own copies
  of RetroArch's shaders (fetched with the Online Updater; from 1.12 to 1.13
  there could be thousands) and the GLSL clones' `.git` that images up to
  1.12 left on their cards (48 MB): `ota/hooks/all-drop-shader-leftovers.sh`,
  in every package from 1.14 on. The slang shaders keep following upstream,
  and a release now checks the presets a new set changes on the console
  (`tools/slangcheck`; OTA.md, "Release procedure"), with `SLANG_COMMIT` in
  `build_retroarch.sh` to pin a broken set back.
- A card updated from 1.9-1.12 gets the stable PortMaster's installer in
  `roms/tools` in place of those images' beta one, so a PortMaster installed
  there from now on is the stable one (`ota/hooks/1.14-portmaster-stable-installer.sh`,
  from a copy the image keeps in `/usr/share/darkos/portmaster`; KNOWN-ISSUES.md,
  "PortMaster: images 1.9 to 1.12 installed the beta channel").
- Theme Store, Display Tuner and Loading Picker from
  [doster00/dArkOS-tools](https://github.com/doster00/dArkOS-tools) (MIT; the
  owner, 2026-12-16) in Options → Tools: the releases themestore-v1.1.0,
  displaytuner-v1.1.0 and loadingpicker-v1.0.0, each zip checked by its
  sha256 in `finishing_touches-rk3562.sh`. The image keeps a copy in
  `/usr/local/share/darkos/tools`, from which `ota/hooks/1.14-doster00-tools.sh`
  adds them to `roms/tools` on an updated card (a tool already there, by
  launcher or folder, is left as it is).
  Taken out again for 1.15, with ThemeMaster (the owner, 2026-12-28: they
  do not work on this device, and their themes are not made for its
  screen; TODO.md, "Changed 2026-12-28"). The update to 1.15 removes them
  from `roms/tools` too, unless the user has changed them
  (`ota/hooks/1.15-drop-theme-tools.sh`).
- The picture shown while a game starts (`roms/launchimages/loading.jpg`) is
  drawn for the screen's 1280x720: up to 1.13 it was the RG503's 960x544
  JPEG, enlarged with its compression artifacts. Flat tones, smoothed edges
  and the pixel font redrawn 5x5 (`tools/launchimage-rg52mini.py`). On an
  updated card `ota/hooks/1.14-loading-picture.sh` replaces the old picture
  (and Loading Picker's `loading.jpg.original` of it); one the user chose
  stays.
- 3DS games run their own code on the CPU itself (NCE) instead of through
  Azahar's recompiler: gammaosnext's in-process mode of GammaOS's
  azahar-nano, with the kernel's help (kernel_rk3562 d2c382c93; the owner,
  2026-12-18). Super Mario 3D Land with the frame limit off is a few percent
  faster, and at 60 fps RetroArch takes about a seventh less CPU. Quick Menu
  → Core Options → CPU → Native CPU Execution (NCE) turns it off. The Luigi's
  Mansion remake no longer stays black: a game that reads what the GPU's
  thread has yet to write now waits for it (gammaosnext's fix). 32-bit
  programs' CP15 barriers run in hardware (`abi.cp15_barrier = 2`).
  KNOWN-ISSUES.md, "3DS: the game's code on the CPU itself (NCE)".
- 3DS: Castlevania: Lords of Shadow – Mirror of Fate runs at full speed
  (59.5 core frames a second from the owner's save, where it was 15-20): the
  game drew two or three of its frames in every refresh of the screen,
  because the asynchronous GPU told it each image was shown at once. A second
  image for the top screen now waits for the next refresh (GammaOS's image
  pacing, `azahar-patch-060`), in every game; the other games on the test
  card make one seldom or never and run as before (KNOWN-ISSUES.md, "3DS:
  Castlevania: Mirror of Fate at a quarter of its speed").
- 3DS: no more seconds at 43 or 21 fps after a save state is loaded or after
  a stutter. Realtime Audio made more sound for a longer frame, RetroArch's
  audio write waited on its full buffer inside the frame, and the frame got
  longer still; the game then stayed at one or two ALSA periods a frame until
  the buffer drained (Super Mario 3D Land: 12 seconds after every state
  load, now 2-3). The core leaves RetroArch's audio wait out of the frame
  time Realtime Audio follows (`azahar-patch-066`; KNOWN-ISSUES.md, "3DS: 43
  or 21 fps for seconds after a state load or a stall").
- 3DS: the Luigi's Mansion remake no longer drops to 40 fps for 13 seconds
  after every state load and every 75 seconds of play. GammaOS's tracker of
  GPU work that is never displayed walked every operation of two frames on
  each CPU read of cached memory while it learned; it asks two interval sets
  now (`azahar-patch-067`; KNOWN-ISSUES.md, "3DS: 40 fps for 13 seconds
  after a state load").
- 3DS: the same game holds 59.7 fps where it ran at 56 (82.5 against 78.5
  in fast forward): GammaOS's learned list interrupts and owed wait for the
  asynchronous GPU, with their run loop's idle rewind and spin turns
  (`azahar-patch-061`, `-062`; KNOWN-ISSUES.md, "3DS: the Luigi's Mansion
  remake at 56 fps").
- 3DS: an automatic frame skip, GammaOS's, in every game (the owner,
  2026-12-20). While a game runs far under full speed because the GPU is
  behind, the drawing of every other frame is left out: the game gets closer
  to full speed and shows fewer pictures (Luigi's Mansion 2's title screen:
  37 % of full speed against 21 %, 10.9 pictures a second against 12.5). A
  game at full speed or near it loses no picture. Quick Menu → Core Options
  → Graphics → Frame Skip turns it off (`azahar-patch-068`, `-069`). Found
  on the way: with the GPU's thread a refresh showed, at random, the picture
  swapped in at it or the one before, in every game; it shows its own now
  (`-071`). And a line of the core's log with a "%" in it was read by
  RetroArch as a format (`-070`). KNOWN-ISSUES.md, "3DS: a scene far under
  full speed".
- 3DS: the core's profile retrained on the whole 1.14 series (NCE, the frame
  skip), in play from the owner's save states (2026-12-20): the same fps at
  the 60 fps limit with RetroArch 2-3 points of a core lower, the Luigi's
  Mansion remake 4% faster in fast forward (86.2 core frames a second
  against 83.0).
- RetroArch's XMB menu shows Russian (and any other language that is not
  plain ASCII) instead of question marks: its font setting named a file no
  image had, and RetroArch fell back to a bitmap font with ASCII only. RGUI,
  the default menu, was right. On an updated card
  `ota/hooks/1.14-retroarch-xmb-font.sh` clears that setting (KNOWN-ISSUES.md,
  "RetroArch's XMB menu: question marks instead of Russian").
- Revision B takes the factory's battery and charger values (its v14 device
  tree): `bat_res` 69, `power_off_thresd` 3400, charging to 4.25 V and ending
  at 150 mA. Revision A keeps ours (HARDWARE.md, "The battery's values by
  board revision").
- At 1% battery with no charger, the game is closed as its own exit does and
  the console powers off (`darkos-lowbat`), instead of running on until the
  power is cut. On by default; Options → Advanced → Disable Low Battery
  Shutdown turns it off (HARDWARE.md, "Low battery").
- 3DS: no blue top screen for a few frames after a state is loaded (Super
  Mario 3D Land; azahar-patch-055, the right-eye skips), a state from 2126.2
  (dArkOS before 1.13) or older is refused at the load instead of aborting
  RetroArch (056), and a state load no longer adds one more cheat run event
  (057). KNOWN-ISSUES.md, "3DS: a blue top screen after a state load".
- Azahar takes GammaOS 1.5.1's fixes from azahar-nano 1.0.9 (the owner,
  2026-12-16; recipe patches 037-048 with one of ours, 040): a leaked image
  per moved texture handle, shadow maps of another format (Captain Toad), a
  damaged config save, a shader cache cut off at its last entry, and smaller
  ones; the texture upload ring is 32 MiB, which Mali keeps in RAM whole. The
  same fps as 1.13 on four games. The JIT's warm-up lists are learned once
  more after the update.
- Mupen64Plus-Next no longer freezes on the save after a load of a state that
  is not its own (GammaOS's fix of `savestates.c`: the state lock was kept).
- 32-bit programs get `libjpeg.so.8` (PortMaster's compatibility libraries):
  every image up to 1.13 had only the 64-bit one, the armhf `.deb` being
  looked for where the 2014 snapshot has none (KNOWN-ISSUES.md, "PortMaster
  compatibility libraries").
- NPU UPSCALE for GLES programs checks the right pixel of a block with a x2
  model (Arch R's fix; our models are x3 and x4, so nothing changes on the
  RG52 Mini today).
- NPU UPSCALE does not run the NPU for a frame the game presents again (a
  30 fps game at 60, a pause, a menu): the last upscaled frame is shown on,
  the same byte for byte (the owner, 2026-12-19). Super Mario 3D Land: the
  NPU runs 24 times a second instead of 60, Mali 2 points lower, the battery
  drain 1752 -> 1522 mW; Daxter (PSP): Mali 41% -> 33%, 1740 -> 1427 mW.
  `DARKOS_NPU_SR_SKIP=0` runs it for every frame, as before.
- NPU UPSCALE shows RetroArch's notifications and FPS counter as RetroArch
  drew them, and the game enlarged around them (the owner, 2026-12-19: the
  letters were ragged, and a longer notification took the upscale off the
  whole picture while it showed). Mali 6 points higher while a notification
  is on the screen, nothing otherwise; `DARKOS_NPU_SR_OSD=0` for the old way
  (KNOWN-ISSUES.md, "NPU UPSCALE: ragged letters in RetroArch's
  notifications").
- NPU UPSCALE for the PSP with integer scale has a new x2 model (the owner,
  2026-12-19): trained with no teacher on true 2x targets like the x3 and x4,
  with a fixed bicubic branch; +1.3 dB against an honest 2x render of Super
  Mario 3D Land, 8.2 ms on the NPU instead of 7.4. With it no model in the
  image comes from ESPCN (npusr/NOTICE).
- dArkOS's NPU UPSCALE models (x2, x3, x4: the weights, the `.rknn` files and
  the scripts that make them) are under the MIT License, for any project, not
  only dArkOS-based ones (the owner, 2026-12-19): `npusr/models/LICENSE`,
  installed as `/usr/share/doc/darkos-npusr/LICENSE-models`.

- Upstream updates (TODO.md, "Upstream updates for 1.14"): DSperate 4.6.0,
  SwanStation, Opera, GameTank, zeebx 0.8.0, gl4es, the PS2 patch database;
  Azahar 2127.1.1 with our series ported, rfandango's shader JIT stack fix
  (036) and a profile trained on it: the same speed on four games; Dolphin
  master of 2026-12-14 with a new profile, the same speed on four games. Its
  sound goes through cubeb now (master has no ALSA backend any more), and
  `dolphin.sh` turns a user's `Backend = ALSA` into `Cubeb`.
- ARMSX2 3.0.3 with a new profile: God of War's demo a quarter faster and Jak
  a tenth faster than 2.9.5 in our test scenes. It chooses the VU1, IOP and GS
  threads per game itself; the old on/off settings are cleared at its first
  start, savestates load as before.
- armGBA is arqGBA 2.5 (its author renamed the project): the core `arq_gba`,
  its options `arq_gba_*`. On an updated card `ota/hooks/1.14-arq-cores.sh`
  moves what pointed at armgba over: a kept es_systems.cfg, a system or game
  set to it in ES, its options and RetroArch's per-core folders. armN64 stays:
  its renamed successor arqN64 was slower here (KNOWN-ISSUES.md, the armN64
  section).
- Gamate: a new ES system, `/roms/gamate`, on the superwhizkid core, which
  carries an open BIOS of its own (no BIOS file needed); nes-box shows it, and
  `ota/hooks/1.14-gamate.sh` adds the system, the folder and the theme's art
  on an updated card.
- Read-ahead of 512 KB on the cards and the eMMC (from christianhaitian/dArkOS#38):
  disc images read a sector at a time come in a quarter faster
  (`60-darkos-readahead.rules`).
- SDL3 itself in the image, for the ports and programs that want it: release
  3.4.22 with our SDL2 changes (the picture turned onto the panel, the scaled
  modes, vsync, HDMI chosen as for SDL2). ARMSX2 keeps the SDL3 shim it is
  built against (TODO.md, "SDL3 itself").

Checked for 1.14: the release build (20261220224347, from 385a044,
rk3562_core_builds f10ea83, kernel_rk3562 74b76272a) on the owner's dual-boot
card, by its package from 1.13 over 1.13 (2026-12-21): 2205 files, every step
done, the boot in 48 s, no failed unit; PortMaster's beta installer replaced
by the stable one, armGBA's settings moved to arqGBA, the cores' options
unchanged. Nothing was on the console by hand. Then each as ES starts it, on
the panel, with sound and the right picture, at 1.13's speed: ARMSX2 3.0.3,
Dolphin, DraStic and DSperate, Azahar, PPSSPP, N64 on three cores (armN64
among them), Dreamcast, Atomiswave, Saturn standalone and on retrorun, Zeebo,
GBA (arqGBA, and on retroarch-next), SNES, Mega Drive, PS1 (SwanStation, and
on retroarch-next), Sega CD, J2ME, Gamate (a homebrew ROM, 60 fps) and the
port Mina the Hollower. 3DS: the image's core has the same `.text` as the
build measured before it, NCE on; Castlevania, Super Mario 3D Land and the
Luigi's Mansion remake at 59.6-60, Luigi's Mansion 2's title screen with the
frame skip on at 28.7 core frames a second (about 11 before). NPU UPSCALE on
the panel: 3DS, PSP, PS1 (pcsx_rearmed and SwanStation) and Mega Drive at
60 fps with no failed job, a repeated frame not run again (3DS and PSP: the
NPU at 30 a second). The 53 slang presets the new set changes all load (with
1.13's set 15 do, the rest are new). Sleep: 8 of 8 (5 from the menu, 3 in a
3DS game) woke by the alarm, no kernel error, the game running on. GammaOS
booted from the card after the update. Not checked this time: NPU UPSCALE on
a TV, MTP, the package from 1.12 on the console (made the same way from the
published images, its list of files read). Two figures below 1.13's that are
not the release's (TODO.md, "For 1.15"): J2ME at 42 fps on freej2me, whose
"60" limit sleeps 16 ms a frame (freej2me-plus, ES's default, gives 60; fixed
for 1.15), and
Dolphin's ND Demo at 46-48 against 50-51 in every smoke from 1.10 to 1.13,
the same with 1.13's Dolphin, libraries, kernel or rotate layer put back one
at a time.

New in 1.15 (build 12282026, 2026-12-29):

- Azahar: GammaOS's cover map (`azahar-patch-072`, 2026-12-21). A CPU
  access beside every cached surface, on a page a framebuffer or texture
  shares with the game's own data, no longer waits for all the GPU worker's
  queued work. The Luigi's Mansion remake 12% faster in fast forward and
  8 points of a core lighter at 60 fps; the other five test games the same,
  the picture the same in all six. `sys_gammaos_azahar_nano_write_cells=0`
  and `..._read_cells=0` in the environment turn it off.
- Azahar: GammaOS's native handling of cached pages (`azahar-patch-073`,
  2026-12-22). With native execution a write to a page the renderer's cache
  holds no longer goes to the recompiler every time: the page is opened for
  direct writes, and what the game wrote is found by comparing the page with
  a copy (at GSP cache flushes, every refresh, before a state save and before
  any write-back) and announced to the renderer. The Luigi's Mansion remake
  in fast forward 149 % -> 154 % and 18 % lighter at 60 fps (RetroArch 77 ->
  63 % of a core); Super Mario 3D Land in fast forward 199 % -> 203 %; the
  other four the same; the picture the same in all six.
  `sys_gammaos_azahar_nano_direct_writes=0` and `..._nce_flush_retry=0` in
  the environment turn it off.
- AppleWin (Apple II, "applewin" in EMULATOR SETTINGS) is upstream's latest
  (27fb3fb, 2026-12-27) on SDL3, as its author has it now: upstream dropped
  SDL2 from it that day. It runs on the image's SDL3 with an SDL3_image of its
  own in `/opt/applewin/lib` (2026-12-27, `applewinsa.sh`, the owner's word).
  Checked on the console: the DOS 3.3 System Master boots to its prompt, 60
  frames a second, the same picture as the SDL2 build.
- `ffmpeg` starts again (Debian's libavdevice links libGL, which the image
  keeps out of the library path; `ffmpeg`, `ffprobe` and `ffplay` have a
  private copy), and SDL3's headers are no longer left in the image
  (2026-12-27, `cleanup_filesystem.sh`; docs/TODO.md).
- Azahar: two core options from ROCKNIX's Azahar (`azahar-patch-076`, `-077`,
  2026-12-27), Quick Menu → Core Options → Graphics. Shader Compile Fallback:
  what a draw does while its shader is still compiling, Skip (left out for a
  few frames, the default as before), Ubershader (drawn with a generic shader,
  slower) or Wait (the game waits for the shader). Async GPU: Auto (the
  default as before: on with this console's driver), Enabled or Disabled;
  it applies at the next start of a game. On the console Super Mario 3D Land
  and Castlevania at 60 fps on the defaults, Super Mario 3D Land at 60 on
  Disabled with Ubershader. Two fixes from there too: the shader JIT's calls out of
  generated code (`-074`; no change for this core as it is loaded) and the
  OpenGL renderer's shader cache loaded on the thread with its context
  (`-075`; Azahar on OpenGL still does not draw here, the image uses Vulkan).
- J2ME: the `freej2me` core at 60 fps, was 42 with its default "Game FPS
  Limit 60" (KNOWN-ISSUES.md, "J2ME: freej2me at 42 fps"). `freej2me-plus`,
  ES's default, was at 60 already.
- PS2: "Apply Widescreen Patches" on by default (the owner, 2026-12-21; the
  panel is 16:9). An ini from an earlier image is switched on once by
  `standalone-pcsx2sa` (flag `.widescreen-patches-on` next to it), so a
  player can turn it off again.
- PS2: the IOP's DelayThread() waits without the IOP's kernel when no other
  thread is ready (`pcsx2/patches/pcsx2-0010`, from the armsx2 session). Jak
  and Daxter's sound module polls with it 3 500 times an emulated second;
  in game 33.22 -> 35.78 vsync/s (+7.7 %), the picture bit-identical with
  EECycleSkip=0, five games boot. `PCSX2_DELAYTHREAD_FAST=0` turns it off.
- PS2: ARMSX2's Vulkan renderer acquires the next swap chain image at the
  next present, not right after this one (`pcsx2/patches/pcsx2-0011`, from
  the armsx2 session). On the Mali-G52 the early acquire blocked the GS
  thread 22-24 ms of every frame until the display let an image go. God of
  War's demo, cooled: 29.98 -> 34.29 vsync/s (+14.4 %); hot (CPU held at
  1200-1500 MHz): +6.2 %. Jak and Daxter and Burnout 3, whose acquire does not
  wait, are the same; Jak's frame bit-identical. `PCSX2_VK_EARLY_ACQUIRE=1`
  brings the early acquire back.
- PS2: "Exit And Save State" in the pause menu saves the game's resume state
  (3.0.3's SDL frontend always stopped without saving), and a game started
  from ES that has one asks first: Load State, Default Boot, Delete State or
  Cancel, which goes back to ES (`pcsx2/patches/pcsx2-0012`, from upstream's
  master of 2026-12-22, ported by the armsx2 session). Home+Start still closes
  without saving. The pause menu: Select+X.
- PS2: four more fixes from upstream's master of 2026-12-22 on 3.0.3 (the
  armsx2 session): the VU1 thread with Instant VU1 off keeps a program's end
  over a reset, a thread switch and a state load (`pcsx2-0013`), a SIF1
  transfer that hung (`pcsx2-0014`), IOP code recompiled after the hard disk,
  SPU2 or a TOC read writes over it (`pcsx2-0015`), CSO/ZSO images with a
  short last frame read to the end (`pcsx2-0016`). Jak's frame bit-identical;
  the speed within the stand's spread (Jak +0.2 %, God of War -0.6 %,
  Burnout 3 -0.9 %). Upstream's master itself stays out: with a profile
  trained the same way it was 2-3 % slower than 3.0.3 in Jak and God of War.
- PS2: upstream's fixes of 2026-12-23 on 3.0.3 (the armsx2 session, the
  owner's word of 2026-12-26): EE recompiler (manual blocks, a block ending at
  a page's last word, DSRA32, LDL/LDR into their own base; `pcsx2-0017`), IOP
  (GTE moves, a delay slot, BD; `pcsx2-0018`), a save-state slot keeps its
  state until the new one is complete (`pcsx2-0019`), and quitting (SIGTERM,
  Quit, Shut Down) waits while the game is writing its memory card, up to
  15 s of play, then closes (`pcsx2-0020`; a paused game closes at once).
  Burnout 3 -0.2 % against `pcsx2-0016` (noise), Jak +0.2 %, Jak's frame
  bit-identical, SIGTERM to exit 0.9 s. Upstream's master of 2026-12-25 with
  our patches was 2.4 % slower in Jak and 1.5 % in Burnout 3: not taken.
- PS2: upstream 3.1's GS and Vulkan fixes on 3.0.3 (the armsx2 session, the
  owner's word of 2026-12-27): Vulkan memory taken 32 MB at a time instead
  of 256 MB, so the GS thread waits less while the driver clears a block
  (`pcsx2-0021`), a draw's copy of its own target reuses a texture of the
  frame on "constrained" GPUs such as the RG52 Mini's Mali-G52 MC2, where
  an inverted test gave every copy a new one (`pcsx2-0022`), and a texture
  with an all-black palette blends without a copy of the target (Kingdom
  Hearts' pool of darkness had holes on GPUs without barriers; `pcsx2-0023`).
  Against `pcsx2-0020`, two windows, cooled, the order turned: Burnout 3
  -0.2 %, Jak +0.2 %, God of War -0.3 % (noise); Jak's and Burnout 3's
  frames bit-identical; God of War 526 MB resident after 40 s against 543.
- Select+Start (the exit hotkey of the standalone emulators: flycast, PPSSPP,
  DraStic, ScummVM, ARMSX2, GZDoom and the others `killer_daemon` serves)
  gives the emulator up to 20 s to close after SIGTERM and sends `kill -9`
  only if it is still there. Before, `pidof` ran a few milliseconds after
  `pkill`, when no emulator had closed yet, so every such exit was a
  `kill -9` and nothing written at exit (settings, ARMSX2's memory card
  write) got done; flycast, whose process is named Flycast-rend, got no
  SIGTERM at all (`pkill` goes by that name: it is now also sent to what
  `pidof` finds). Measured from SIGTERM to gone: DraStic 0.4 s, ScummVM
  0.6 s, ARMSX2 0.8 s (up to about 16 s while a game writes its memory
  card), PPSSPP 0.8-1.3 s, flycast 0.9 s.
- Dreamcast, standalone flycast: Resident Evil 2 (Windows CE) no longer goes
  black after its display setup. Its "press A to apply the display mode"
  screen is drawn by the CPU straight into the framebuffer, which flycast
  v2.7 did not notice: the screen stayed black, and unanswered it times out
  into a black screen for good. Upstream's 7db29cc2f ported
  (`flycastsa-patch-011`): the screen shows, and the game goes on to its
  logos and title movie. Press A on that screen within about 10 s.
  Its menus are faster too: about 21 frames a second instead of 14 on the
  "load game" screen (`flycastsa-patch-012`, ours: Windows CE switches
  the address space about 2800 times a frame, and each switch cleared a
  32 KiB table; now only the entries filled since are cleared). Also
  upstream's 09efa700 (`flycastsa-patch-013`, from EasyCast): Vulkan
  texture uploads keep their command pool's memory from frame to frame.
  And upstream's #2706 (`flycastsa-patch-014`, 2026-12-27): when Full MMU
  turns on during a game (homebrew on KallistiOS that maps pages itself,
  such as the Dreamcast port of Super Mario 64), the code compiled before is
  compiled again; it went on without address translation. No game on the
  test card does that: checked that Crazy Taxi, Dead or Alive 2, Hyper Final
  Fight 3 and Resident Evil 2 start and run as before.

- PSP: PPSSPP 2.0.2 ("standalone-2.0") with jokubasver's performance patch
  (`ppsspp2-patch-000`, from christianhaitian's core builds, 2026-12-27): the
  GE runs on a thread of its own beside the emulated CPU, plus ARM64 JIT and
  draw-engine work. In fast forward at 2x Ape Escape Racing 355-369 %
  against 273-276 %, Hot Shots Golf 2 432-447 % against 335-337 %; where the
  GPU is the limit, and at normal speed, the same. God of War, Silent Hill:
  Origins and Syphon Filter: Logan's Shadow are held to 30 fps while "Limit
  to 30 fps" is Auto (Off in the graphics settings lets them run free).
  The default for the PSP and PSP Minis since 2026-12-28 (the owner):
  "standalone-2.0" is first in their lists in `es_systems.cfg`, and ES takes
  the first unless the player chose another in EMULATOR SETTINGS (that choice
  stays). On an updated card with its own `es_systems.cfg`,
  `ota/hooks/1.15-ppsspp2.sh` puts it first too.
- PSP: PPSSPP 2.0 from upstream (2.0.2 of 2026-12-22; measured below as
  2.0.1, 2.0.2 the same) as a second engine, "standalone-2.0" in
  EMULATOR SETTINGS for the PSP and PSP Minis (`/opt/ppsspp2`, SDL3, its own
  SDL3_ttf in `/opt/ppsspp2/lib`; `build_ppsspp2sa.sh`, `ppsspp2-patch-*`:
  ours for 1.20 ported). It shares `/roms/psp/ppsspp` with 1.20.4 (saves,
  states, controls) and keeps its own `ppsspp.ini.sdl2`, started from 1.20's.
  Without that patch 1.20.4 stayed the default: where the CPU limits, 2.0.1 has 5-7 % less
  headroom in fast forward and the same load at 60 fps; where the GPU limits
  (Ape Escape Racing at 8x) it is faster, 82.7 % against 65.8 %
  (PERFORMANCE.md, "PSP: PPSSPP 2.0.1 beside 1.20.4"). From EasyPSP 0.0.5
  (PR #10), taken over upstream PPSSPP rather than the fork: Smart Auto
  Frameskip, in both, off by default, with our own way out of it (Ape at 8x:
  65.8 -> 90 % in 1.20.4, 82.7 -> 91.7 % in 2.0.1); EasyPSP's other speed
  defaults gave nothing here. A device updated from 1.14 with its own
  `es_systems.cfg` gets the entry, first in the list, from `ota/hooks/1.15-ppsspp2.sh`.
- PSP: "Render duplicate frames to 60hz" off in PPSSPP's settings (the
  owner, 2026-12-22). A game drawing 30 frames a second (Ape Escape Racing,
  Hot Shots Golf 2) was presented 60 times; now 30, the same picture with
  less load (Ape: CPU 56 -> 49 %, GPU 30 -> 23 %). A card from an earlier
  image is switched once on the first PSP game (flag
  `/roms/psp/ppsspp/PSP/SYSTEM/.duplicate-frames-off`); turned on again by
  hand, it stays on.

- Updated from upstream (2026-12-22, each tried on the console against 1.15's
  test build: the same speed or within noise): Dolphin to master 413bd3d
  (bounds checks, StereoMode, Shadow the Hedgehog's bloom), retroarch-next to
  master bca42dd, arqGBA 6773f76 (recompiler fixes), gl4es afa2a34 (CMake
  only), the prebuilt RetroArch cores to 7f90a80 (picodrive, the snes9x
  cores, SameBoy, SwanStation, pcsx_rearmed and others). mametiger stays at
  the old build: its new one needs a Cortex-A55. arqN64 1.9.3 was still
  slower than armN64, which stays. TODO.md, "Upstream updates for 1.15".
- Vulkan, malisx2 88607f1 (from the malisx2 session, 2026-12-23): a first
  start compiles a game's shaders faster (it keeps the preprocessed shaders of
  recent stages in memory, `MALISX2_NIR_CACHE=0` turns that off; Azahar's
  first preload: Super Mario 3D Land -30 %, Castlevania -19 %), the same
  shaders out and the same fps; upstream's fixes picked since 1.14's driver,
  and tiled image copies in groups of blocks. A new shader cache ID: after
  the update every game compiles its shaders once more.
- Build: PPSSPP's and ARMSX2's build-only packages (mercurial,
  libxcb-dri2-0, plutovg and plutosvg) no longer get into the image when the
  two are built afresh rather than taken from the package cache; nor does
  cargo's crate registry in `/root/.cargo` (~10 MB, from Dolphin's cubeb;
  1.14 has it).

- Overheating: `gpu-cpucap`, which caps the CPU while the GPU is busy and held
  by the thermal governor, now also lets the CPU back up while the GPU is not
  held (2026-12-22). Before, a GPU 60-79% busy kept the cap low after a hot
  spell. Checked against the old rule on ten games in six emulators: the
  same speed and temperature or better, the Luigi's Mansion remake in fast
  forward 3% faster (PERFORMANCE.md, "gpu-cpucap").
- The "overclock" governor no longer outlives its game: up to 1.14, after
  one game in it every later game in "performance" ran at 2208 MHz, and the
  desktop could reach it, until a reboot (KNOWN-ISSUES.md, "2208 MHz outlived
  the game").
- Options → Tools: Install OldBits Hub, like Install PortMaster, for those
  who want it (the owner, 2026-12-28). OldBits Hub is closed and not in the
  image: the installer downloads it from oldbits.net, checks its SHA-256 and
  puts it into ports. ThemeMaster and doster00's Theme Store, Display Tuner
  and Loading Picker are out of the image, and the update to 1.15 removes
  them from `roms/tools` unless the user has changed them (TODO.md, "Changed
  2026-12-28").

Checked for 1.15: the release build (20261228172926, from 76143fc,
rk3562_core_builds bd68e57, kernel_rk3562 74b76272a as in 1.14; its two
update packages carry the hooks of e43e4b4, the tag v1.15) on the owner's
dual-boot card, by its package from 1.14 over 1.14 (2026-12-28, after a
rollback of the fourth test build): every step done, the boot in 48 s, no
failed unit; ThemeMaster, Theme Store, Display Tuner and Loading Picker
removed from the owner's card, Install OldBits Hub in their place; PPSSPP
2.0.2 first for the PSP and PSP Minis, in the hand-edited `es_systems.cfg`
too; the cores' options unchanged. A rollback to 1.14 by the update's own
means came back and booted with no failed unit. Then each as ES starts it,
with sound and the right picture, at the test builds' speed: ARMSX2,
Dolphin, DraStic and DSperate, Azahar, PPSSPP 2.0.2 and 1.20.4, N64 on
three cores (armN64 among them) and on retroarch-next, Dreamcast,
Atomiswave, Saturn standalone and on retrorun, Zeebo, GBA (arqGBA, and on
retroarch-next), SNES, Mega Drive, PS1 (SwanStation, and on
retroarch-next), Sega CD, J2ME and the port Mina the Hollower. NPU UPSCALE
in the release image: 3DS, PSP, PS1 (32-bit RetroArch and SwanStation) and
Mega Drive; with PPSSPP 2.0.2 on the fourth test build, the same emulator:
all 30 frames a second upscaled, no failed job. ARMSX2 is byte for byte the
build the armsx2 session checked on the console before (five games from a
cold boot, Jak's frame bit for bit, not slower). Both new slang presets load
in RetroArch. The owner checked NPU UPSCALE on a TV on 1.15 (2026-12-29): it
works. Not checked: the package from 1.13 on the console (made the same way
from the published 1.13 image), MTP.

New in 1.16 (build 12302026, 2026-12-31):

- RetroArch (64-bit, 32-bit and retroarch-next): a game ended by the stop of
  its unit, as a power-off does, quits in order and writes its save memory.
  Before, systemd's second SIGTERM cut the quit short, and mupen64plus_next
  could hang for the stop's timeout or crash (`retroarch-patch-0028`,
  `retroarch-next-13`; KNOWN-ISSUES.md, "RetroArch with mupen64plus_next
  could outlive a SIGTERM"). Checked with trial builds on the console.
- mupen64plus_next: a rare segmentation fault during a game, a read one
  vertex past an array in GLideN64's threaded renderer
  (`mupen64plus-nx-patch-drawarrays-overread`; KNOWN-ISSUES.md,
  "mupen64plus_next could end in a segmentation fault"). Checked the same
  way.

- The panfrost GPU mode: Options > Advanced > "Switch to Panfrost GPU
  Driver" restarts the console with the open panfrost driver and Mesa 26.3.3
  in place of Arm's kbase and libmali, and "Switch to Mali GPU Driver"
  brings it back. Real desktop OpenGL for ports that need it; Vulkan there
  is slow, so PPSSPP, the standalone flycast and Dolphin take OpenGL in that
  mode by themselves. The Mali mode stays the default and the faster one for
  the emulators. Updates and roll-backs are done in the Mali mode only
  (HARDWARE.md, "The panfrost mode: desktop OpenGL by a reboot";
  KNOWN-ISSUES.md, "The panfrost GPU mode: what it does not do").
- Dolphin draws through OpenGL on the console's screen too (patches 015 and
  016); the Mali mode goes on using Vulkan.
- PortMaster: `libgl_dArkOS.txt` is no longer made without PortMaster's own
  part, which kept every port with its own gl4es from starting; the update
  repairs such a file (KNOWN-ISSUES.md, "PortMaster: libgl_dArkOS.txt without
  PortMaster's part").
- Install OldBits Hub asks for the catalog compressed and up to three times
  (KNOWN-ISSUES.md, "Install OldBits Hub: "could not be reached" on a working
  network").
- The dual-boot card: `portmaster-e2big.service` and
  `darkos-gpu-mode.service` wait for the bind of `/roms` (KNOWN-ISSUES.md,
  "The dual-boot card: boot jobs that did not wait for /roms").
- RetroArch's slang shaders are libretro's set of the build's day (Pixel
  Transparency 3.1 among them); the GLSL shaders are pinned at 1.15's commit,
  because 3.1 is wrong and slower on the gl driver (KNOWN-ISSUES.md, "Pixel
  Transparency 3.1 on the gl driver").
- EmulationStation: TEXT SCROLL DELAY in UI SETTINGS (from ES-fcamod's own
  tree).
- Debian's security updates of the build's day.

Checked for 1.16. The release image (20261231123402, tag v1.16 at d108785) is
the test image 1.16-20261230203234 (from b9e44fd, rk3562_core_builds 3cb5784,
kernel_rk3562 74b76272a as in 1.14 and 1.15) with the files the review of
2026-12-31 changed put in from d108785: both `shaders_glsl` trees from the
1.15 image, `oldbits-hub-install.sh`, `portmaster-e2big.service`,
`darkos-gpu-mode.service`, `darkos-ota`, `panfrost.ko`, and the build id in
`/etc/darkos-release` (the build date stays 12302026). Every emulator,
RetroArch and library is the test image's file. On the owner's dual-boot
card, 2026-12-31:

- the test image by its package from 1.15 over 1.15: 307 files written, six
  hooks, PortMaster's `libgl_dArkOS.txt` repaired, the cores' options as they
  were, no failed unit; eight emulators in the Mali mode and eighteen
  programs in the panfrost mode, with the picture on HDMI; the switch from
  Options > Advanced; Options > Update in the panfrost mode (the switch to
  Mali offered and done; nothing rolled back); a stop as at a power-off with
  a RetroArch game running (gone in under two seconds, the save memory
  written);
- the release image's files by a package from the test image (25 files and
  112 deletes, nothing but the files named above): no failed unit, no
  "ordering cycle" in the journal, both services started after the bind, the
  files' sums those of the tree; a roll-back to the test image by the
  release's `darkos-ota` came back and booted with no failed unit, and the
  package was installed again;
- then, as ES starts them, with sound and the right picture at the earlier
  builds' speed: mGBA, PPSSPP 2.0.2, Dolphin, ARMSX2, Azahar,
  mupen64plus_next and the standalone flycast;
- `handheld/pixel_transparency.glslp` on the gl driver: 60 frames a second
  with the release's set, 37 with the test image's;
- the panfrost mode with the module the update brought: nine sleeps of nine
  (six from ES's menu, three from a game), after 24 of 24 with the same
  module put in by hand; the test image's module gave up one sleep in two
  from the menu;
- the OldBits catalog fetched three times of three; `darkos-ota` refusing
  while the next start is set to panfrost; `portmaster-e2big.path` still
  starting its job when PortMaster's file under the bind changes.

Not checked: the release's own packages from 1.15 and 1.14 on a console
(their manifests differ from the test image's packages, of which the one from
1.15 was installed, by the files named above alone), a card written from the
image, MTP.

In master for 1.17, not released yet (VERSION says 1.17; TODO.md, "For
1.17", has what was tried and what waits):

- Updates: a hook's lines reach the screen through the update client, so a
  hook is no longer killed, and the update undone, when the screen is gone;
  a roll-back asks for 20 % of battery or the charger, as an update does,
  and holds the shutdown lock to its end (OTA.md).
- Dark boot pictures: the vendor's mark in gold on black from the boot loader,
  which was on white, then a metallic "RG52 MINI" from the kernel (HARDWARE.md).
- The hotkey daemon ends an emulator with one SIGTERM, not two a few
  milliseconds apart.
- PPSSPP 2.0.2 first started in the panfrost mode gets Vulkan back in the
  Mali mode (`darkos-gpu-settings copied`, HARDWARE.md).
- The image no longer carries the SDL3 source tree, a `.git` folder in
  PPSSPP 2's assets and a build script in `/home/ark`; an update takes the
  first two off a card that has them (about 200 MB).
- The standalone flycast with christianhaitian's v2.7 patch set of
  2026-12-27 and ours on top, built with clang, ThinLTO and a profile: the
  same frame rates with less CPU (Resident Evil 2 for Windows CE: the
  emulation thread at 28 % of a core against 87 %), an Atomiswave game 54
  fps against 44 while it loads.
- arqGBA 2.8.1 (2760f0e), SwanStation b3ba834, retroarch-next 4ae7354,
  retrorun 2e2ca9f, AppleWin 0e2da97, Opera 1cff154 (3DO: freely placed
  sprites and polygons drawn as the real chip does).
- freej2me-plus 1.54 (88ddf43), the core and its jar built together from one
  commit. The jar used to follow upstream's newest release beside an older
  prebuilt core. The saves of J2ME games move to folders with new names at a
  game's first start (KNOWN-ISSUES.md, "J2ME: freej2me-plus 1.54").
- HDMI: a pulled cable no longer leaves the panel dark, and a TV is found
  after the console has slept (the RK628 bridge, kernel 3a96932).
- retrorun on a TV draws the picture the right way up (it was turned by a
  quarter).
- Dolphin c0e9ed3 (master of 2026-12-30). **Its save states are a new
  version: those made by 1.15 and 1.16 do not load** (KNOWN-ISSUES.md).
  It keeps its shader cache between starts now, so a game stutters a little
  less from its second start on.
- Mesa's shader cache in the panfrost mode is limited to 256 MB (512 in
  1.16).
- Azahar: a game's first preload of its shaders takes about a fifth less
  time (`azahar-patch-078`: every core compiles until the game starts;
  Castlevania 46 s against 58 on Arm's driver). In the panfrost mode, and
  with VULKAN DRIVER at MALI, it is shorter by another quarter to a half:
  each shader is compiled once (`azahar-patch-079`; Arm's driver through
  `libmali_gpl.so`, KNOWN-ISSUES.md). Castlevania: 41 s -> 14 on Arm's
  driver, 8.9 -> 5.3 in the panfrost mode.
- malisx2 33cf4af: a draw with an empty area no longer leaves a line of
  pixels, and a 3DS game's first start is about two seconds shorter
  (Castlevania 11.0 -> 9.1 s, Super Mario 3D Land 12.3 -> 10.1).
- Azahar: a save state no longer leaks memory (`azahar-patch-080`), and
  Luigi's Mansion 2's title screen runs at 19 frames a second against 10 to
  11 (`azahar-patch-081`).
- Zelda on the N64 (mupen64plus_next): 57 frames a second against 46 in the
  panfrost mode, 58 against 55 in the Mali mode (KNOWN-ISSUES.md).
- The panfrost mode: the picture is whole. In 1.16 a moving picture came
  in tiles (ES's carousel, black squares in some games): the screen copy
  was made before the GPU had drawn the frame. The kernel's RGA and display
  drivers now wait for the GPU, and SDL2 shows Mesa's frames from a thread
  (HARDWARE.md, "A frame's way to the screen").
- The panfrost mode: Vulkan is about twice as fast (nine more patches of
  Mesa's PanVK and panfrost, HARDWARE.md, "In 1.17"): flycast 26.7 -> 52.8
  frames a second in Crazy Taxi, Dolphin 16.4 -> 32-40, Azahar 45.4 -> 60.0
  in Super Mario 3D Land, ARMSX2 7.7 -> 13.3 at Jak's title screen, PPSSPP 2
  with the limit off 152 % -> 354 %. The standalone flycast and Dolphin are
  on Vulkan in the mode again, PPSSPP stays on OpenGL there; Dolphin on
  Vulkan no longer leaves GPU page faults in the kernel log
  (KNOWN-ISSUES.md).

freej2me-plus, silently missing from earlier images, is built and starts (on
a JDK 11 it downloads), but drew a white, torn picture on the RG52 Mini
(2026-11-03, cause not found); since 1.7 the `freej2me` core on the image's
OpenJDK 21 is offered first (KNOWN-ISSUES.md, "J2ME: the freej2me core on the
system OpenJDK 21"). Yabasanshiro was built and never launched until 2026-10-24, when the one game tried
crashed within seconds, in a dynarec template for an instruction as common as
MOV.B; patches 12 and 13 of its recipe make it run (KNOWN-ISSUES.md).

Not verified: whether the speaker click on playback start and stop is gone.
The GPIO behaves correctly in silence, which is necessary and not sufficient;
only an ear settles it.
