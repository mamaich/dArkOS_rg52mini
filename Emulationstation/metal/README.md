# RG52 Metal in EmulationStation

Local integration candidate for the RG52 Mini. The build includes an optional
frontend. Users keep their current XML theme until they explicitly choose
**START → UI Settings → Theme → RG52 Metal** in full UI mode. No PortMaster
entry, autostart edit or new system service is required.

## Switching and recovery

* In Metal, press START and go to System → Interface theme. The previously
  selected XML set is listed first after Metal if still present. The last row
  in System opens the real ES menu, including the stock scraper. Return with B.
* SELECT on the carousel opens Recent. B returns to the Recent tile. In a game
  list START opens search and SELECT opens sorting and filters. On the
  keyboard L1 toggles digits and symbols and returns to the previous letters.
  X cycles through available letter layouts and cases.
* System → Refresh game list scans the ROM and Ports directories in the
  running process. It also checks files when the normal startup uses lists
  only. The ScummVM menu and the ALG, Wolf and ScummVM scan helpers are in
  Applications. Confirmation for shutdown and restart starts on the action.
  B still cancels.
* Crossing the XML/Metal boundary asks the existing ES loop to restart ES.
  The Metal flag is separate from ThemeSet. Selecting the previous XML set
  keeps its subsets. Selecting a different set resets theme-specific options.
  Direct XML-to-XML changes stay on the original code path.
* User state lives in /home/ark/.config/rg52-metal. The enabled marker opts in.
  A starting marker is renamed to running after the first buffer swap.
  A load failure, stale starting marker or abnormal session exit can deactivate
  Metal. An empty /roms/disable-metal file bypasses it on the next launch.
  To stay on XML remove the enabled marker while ES is stopped. Keep profile.json.
  A missing or hanging system executable needs separate recovery.
* The module loads only from /usr/lib/rg52-metal. Treat the executable, module
  and resources as one build. The versioned entry point still uses C++ types
  from ES. Never load a third-party module from a theme directory.

## Runtime boundaries

The ES library, launch commands, favorites and last-played metadata are shared.
Play time and Metal preferences have a separate profile. No automatic import
from a Ports installation. Closing the frontend before opening GuiMenu allows
ES to rescan games without leaving stale FileData pointers in the overlay.

The optional in-game HUD uses the target game's DRM session and an ABI-specific
adapter. Hold L3 + R3 for two seconds. Opening it does not pause a game.
A no-hud file in the Metal state directory disables injection on subsequent
launches. Check games without a usable plane, HDMI, titles with their own
preload and 32-bit programs separately. The optional CPU policy only affects
known launch templates and leaves explicit overclock requests intact.
The analog noise gate can clip the first sound after silence. Quiet output
depends on ALSA routing. Display, Bluetooth, audio and LED commands can change
real hardware settings. Keep the existing dArkOS sleep and critical battery
handlers. Check their handoff on hardware.

### Launchers and sound

Metal can use an overlay only if the program runs as the same user, keeps
the adapter and has a free hardware plane on the internal display. On 1.13
runport.sh sends unrecognized ports through sudo. A port intended for ark
can declare the pm_launch.txt marker in its launcher as EasyPSP does. Do
not force this on third-party root ports. The game-launch.py helper only
combines preloads in memory for three known launcher hashes. Other versions
run unchanged. Do not copy the resulting LD_PRELOAD into a system service.

The RK817 may return to DAC 252 on waking despite starting at 203. Metal
guards the transition with software volume at zero and restores both
channels before unmuting. The session marker records the recovery values.

## Building and tests

The recipe pins ES and applies the RK3562 patches, then es-0012-metal.patch.
RG52_METAL=n omits the integration on clean builds. The cache key includes
the recipe, patches, module, UI and armhf option. prepare.py verifies the
QuickJS and Skia archives and C headers, and sounds.py synthesizes the cues.
The build runs the installed executable with --metal-check /usr/share/rg52-metal/ui.
It exercises dlopen, the JS frontend and simulated input without opening SDL
or running an emulator.

On an x86-64 Linux host with Python 3, GCC, curl and tar, from the repository root,
choose an unused output path for the last argument.

    python3 Emulationstation/metal/prepare.py /path/to/metal-cache
    bash Emulationstation/metal/tests/run.sh /path/to/metal-cache /path/to/new-results

The host suite uses ES test doubles for theme transitions and a software
renderer for layout, input and HUD variations. The edge cases cover missing
dates in both sort directions, damaged profile fields, selection changes on
the preview deadline and keyboard submission and cancellation. The loader
keeps even a rejected module mapped until exit. A mismatched library can
start a worker in its constructor before the entry point check. For hardware review record
the board revision, card type, OS build, ES revision and both return paths.
Verify a previous and a different XML set, library rescan, games, sleep,
power, audio recovery, HDMI hotplug and an interrupted start.

The owner tested switching between
Metal and XML on a revision B handheld with a standalone dArkOS 1.13 card.
The same ES process refreshed the library. The owner heard the speakers go
quiet at idle on gate level 1. The earlier EasyPSP overlay check used a
separate Ports launcher fix on that card. Other wrapper variants were
checked offline. A clean upstream image build and wider game testing are
pending.
