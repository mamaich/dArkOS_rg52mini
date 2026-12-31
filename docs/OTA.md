# Over-the-air updates (RG52 Mini)

From 1.1 on, dArkOS for the RG52 Mini updates itself over the network
(Options → Update), without rewriting the card. 1.0 and earlier have the
upstream updater, so moving from them to 1.1 means writing the card once.
The first package over the air, 1.1 → 1.2, was published with 1.2 on
2026-10-18. From 1.3 to 1.8 every release came with a package from each
older release that has OTA (1.8: from 1.7, 1.6, 1.5, 1.4, 1.3.1, 1.3, 1.2 and
1.1). From 1.9 on, a release comes with packages from the two releases before
it only (1.9: from 1.8 and 1.7; owner, 2026-11-09). The feed keeps every
package published, and the client takes the newest one for its build, so an
older card gets there in steps: a card on 1.1 to 1.6 updates to 1.8 by the
package 1.8 brought, then to 1.9. Each step is one more Update and reboot.

The upstream `Update.sh` is not used on this device. It fetches
christianhaitian/darkos-updates, whose packages are built for RK3326 and
RK3566 and pick files with "rk3566, else rk3326". On the RK3562 that would
install binaries for the RK3326. The 1.0 image carries the `.update*` flags up
to 08272026, so there it answers "no updates" until upstream publishes the
next one.

## Pieces

| | |
|---|---|
| `ota/make-ota.py` | builds a package from two release images (runs in the build host, as root) |
| `ota/rg52mini.json` | the feed the devices read: every package published so far (52 with 1.16), one entry each; `make-ota.py --feed` adds an entry and replaces one with the same two builds |
| `ota/hooks/<version>[-name].sh` | scripts a release needs run after its files are in place |
| `ota/hooks/all-<name>.sh` | scripts every package runs, after the release's own, in name order (`all-fix-root-dir.sh`, `all-gpu-links.sh`, `all-keep-quickmode.sh`, `all-ldconfig.sh`, `all-merge-dpkg.sh`) |
| `scripts/rk3562/darkos-ota` | the client, `/usr/local/sbin/darkos-ota` on the device |
| `dArkOS_Tools/rk3562/Update.sh` | Options → Update: the menu over the client |
| `scripts/rk3562/darkos-ota-boot.service` | marks an update as booted |
| `/etc/darkos-release` | `DEVICE`, `VERSION`, `BUILD_ID`, `BUILD_DATE`, written by `finishing_touches-rk3562.sh` |

## What a package is

It is a plain tar with these members:

- `manifest.json`;
- `payload.tar.zst`: the new and changed files, under `root/` (p4) and `boot/` (p3);
- `uboot.img`, if the boot loader changed;
- `hooks/`, and in `hooks/base/` the old build's copy of each file of the
  package database the update changes (see below).

A package updates exactly one build: `from_build_id` must equal `BUILD_ID` in
`/etc/darkos-release`. Each build gets a fresh `BUILD_ID` (UTC time of
`finishing_touches`, or `DARKOS_BUILD_ID` if set). Test builds between releases
work the same way as releases: build test1 and test2, then make a package from
test1 to test2.

Each entry in `files` carries:

- the sha256 the file had in the old build (`old_sha256`, `null` if new) and has in the new one;
- its type (`file`, `link`, `dir`);
- mode and owner.

`meta: true` means only the mode or owner changed. `delete` lists what the new
build no longer has, but for what was inside a folder that the new build has as
a file or a link: the client replaces the folder with all that is in it, and
deleting its old contents afterwards would go through the new link, or fail and
undo the update (`make-ota.py` leaves them out from 1.14 on, and says so).

Not in a package (see `ROOT_EXCLUDE` in `make-ota.py`):

- per-device state: ssh host keys, `/etc/shadow`, `machine-id`, `hostname`, Wi-Fi connections, `/var/lib/systemd`, bluetooth pairings;
- caches and logs;
- `/etc/ld.so.cache`, which is made from the libraries. On a device where
  it differs from the build's (anything installed with apt), the client
  would keep the old one as a file the user changed, and new libraries
  would be missing from it. `hooks/all-ldconfig.sh` in every package
  rebuilds it, and so does the client from 1.1 on. Both run `ldconfig -X`,
  which leaves the links alone; plain `ldconfig` points libvulkan.so.1 and
  libwayland-egl.so.1 at Debian's files rather than the BSP loader and libMali.
  The 1.1 client does run it plain, so `hooks/all-gpu-links.sh` puts the
  build's links back after it (measured on the 1.1 → 1.2 test update,
  2026-10-15; Vulkan still worked through Debian's loader);
- what firstboot consumes: `/roms.tar`, `/tempthemes`, everything under `/roms`;
- firstboot itself, which on a fresh card expands the root and formats the
  games partition as exFAT: its unit and the link that enables it, and on p3
  `firstboot.sh`, `expandtoexfat.sh`, `fstab.exfat`, `fstab.dualboot`,
  `doneit` (`BOOT_EXCLUDE`). It is disabled after the first boot anyway; up
  to 1.3 a package could still carry a changed `expandtoexfat.sh` (the 1.3
  packages do), which nothing ran;
- build leftovers in the image: `/meson`, `*/.git`, `/home/ark/pcsx2`, `/home/ark/armsx2`, `/home/ark/sdl3`;
- `/boot` of the root filesystem, which p3 hides.

## How the client applies it

1. **Checks before touching anything:**
   - the device;
   - the build;
   - the battery (`min_battery`, default 20%, or the charger);
   - free space on `/` and on `/boot`;
   - no update half applied;
   - the GPU mode: ARM's driver, not panfrost ("The panfrost mode" below).
2. **Takes a read-only btrfs snapshot of `/`** (`/.ota-snapshot-<old build>`).
   Only the latest one is kept: the one of the update before goes once the
   package has been checked (step 3; clients up to 1.13 dropped it here, so a
   damaged package also took the way back from the update before), or already
   in step 1 (and before a download) if `/` is short of space without it, since
   it pins the files that update replaced. Downloads live in a subvolume of their own
   (`/var/cache/darkos-ota/dl`), so the snapshot does not pin them. A download
   cut short is resumed; a `.part` already of the full size is checked and
   used, or downloaded again (up to 1.13 the server's 416 for a range past its
   end failed every try).
3. **Unpacks the payload** into `/var/cache/darkos-ota/stage` and checks every
   file's sha256. On a mismatch the update stops there, and only the snapshot
   just taken goes.
4. **Decides per file:**
   - the file is as in the old build → replace it;
   - it is already as in the new build → skip it;
   - it is under `etc/`, `home/`, `root/` or `var/lib/` and differs from both builds (the user changed it) → keep it, and put the new one beside it as `<name>.ota-new` (the package database is then merged by a hook, see below);
   - it is elsewhere and differs from both builds → overwrite it and log it (Quick Mode's scripts are then put back by a hook, see below).
5. **Copies aside the boot files** about to change (`/var/lib/darkos-ota/boot-backup`),
   and writes the plan: every path about to change, before the first one does
   (`/var/lib/darkos-ota/plan`, from 1.14's client).
6. **Writes**, in this order:
   - the directories, then the root files;
   - then p3, last, so that an update cut short leaves the old kernel with a consistent root;
   - then removes what `delete` lists, not through a folder that is a link
     here (from 1.14's client).

   Each file goes to a temporary name in the same directory and is renamed into place.
   What was done goes to the journal in `state.json`, saved every 200 files
   and after the deletions. From here to the end of step 8 the client holds a
   shutdown lock (`systemd-inhibit --what=shutdown`, from 1.14's client), which
   `darkos-lowbat` waits for at 1% rather than close the update half way.
7. **Writes the boot loader,** if the package has one, the card is not
   dual-boot, and the partition named `uboot` on the card holds the boot loader
   of the old build. A loader on the card that matches neither build (written
   there by hand) is left alone and logged. (The DDR 928 MHz loader of
   `install-ddr928.sh` is on the eMMC, which an update never touches.) The
   written loader is read back and compared.
8. **Runs the hooks** with `OTA_FROM`, `OTA_TO` and `OTA_DUALBOOT` in the environment.
   From 1.17's client a hook's lines, errors too, are read by the client and
   passed to the screen; up to 1.16 a hook wrote to the screen's pipe itself
   and was killed by SIGPIPE, the update undone with it, if the screen's
   reader had gone. The client waits for the hook's end, not for the pipe to
   close: a program a hook leaves running does not hold the update.
9. **On any failure in steps 6–8,** puts everything back:
   - root files from the snapshot, with the ones a hook changed
     (`/var/lib/darkos-ota/merged`);
   - boot files from the copy;
   - the old boot loader;
   - new files removed;
   - the library cache made again (`ldconfig -X`, from 1.14's client; up to
     1.13 it stayed the new build's).

   One file that cannot be put back (a failed `cp`) is logged and the rest go
   on; the state is saved after (from 1.14's client: up to 1.13 a full disk
   or a failed `cp` could stop the restore half way, `applying` left).

`darkos-ota rollback` does the same later, from the booted new system, except
for the package databases, which it merges (below). Options → Update offers it
while the snapshot exists, and says that every file the update changed goes
back, settings changed since the update among them. From 1.17's client it
needs what an update needs of the battery (20 % or the charger; asked before
anything is touched, and not by `--dry-run`), and holds the shutdown lock
until the package databases are back and the state says `rolled-back` (up to
1.16 it asked nothing and let the lock go after the files).

**An update cut short** (the power went, the process was killed) stays
`applying`: `darkos-ota install` refuses to run until it is undone, and Options
→ Update offers *Undo the unfinished update*, which is `darkos-ota rollback`
(from 1.14; up to 1.13 the menu offered nothing, and said a failed install had
changed nothing). The journal does not have the last files written before the
cut (up to 199) or the deletions, so from 1.14's client the restore goes through
the plan too: a path the journal does not list is put back from the snapshot
unless it is still the snapshot's own (the same inode and change time: a
snapshot keeps both). An update applied by a client up to 1.13 has no plan,
and those last files stay the new build's.

## The package database

`/var/lib/dpkg/status` differs from the build's on any device where something
was installed or removed with apt. By step 4 it would be kept, and dpkg would
not know the packages the update added: their files are there, `dpkg -l` does
not list them. Taking the new one instead would make dpkg forget the user's.

So `hooks/all-merge-dpkg.sh`, in every package and run last, merges it with
the old build's copy the package carries (`hooks/base/`, gzipped; the list is
`MERGE_BASE` in `make-ota.py`):

- **`dpkg/status`, apt's `extended_states`,** entry by entry (Package and
  Architecture): if the update changed an entry, the new build's wins, else the
  device's stays. A package the user removed with apt (installed in the old
  build, not on the device) stays removed even when the update changed it
  (from the 1.14 packages: before, it came back as installed, with its files
  gone and its `dpkg/info` files only as `.ota-new`);
- **`dpkg/triggers/File`,** line by line, the same way;
- **files of `dpkg/info/` that both changed** (a package the user upgraded and
  the update changed too) take the new build's, as the entry did.

It runs only on what the client kept, removes the `.ota-new` files it used, and
logs what it merged. A failure leaves them as kept and does not fail the update.

**On a rollback** (the updater of 1.9 on), the client merges the same files the
other way instead of putting the old build's back. The old build's alone would
forget what was installed, removed or upgraded with apt after the update, whose
files stay as they are. Or it would call a package installed whose files the
user has removed since. So, entry by entry: what the update changed goes back
to the old build's, the rest stays as it is on the device.

- **What the update changed** it tells by the databases as the update left
  them, which the updater keeps in `/var/lib/darkos-ota/after/`. An update that
  an updater before 1.9 applied has none; then it goes by the `dpkg/info` files
  in the journal and the merged list (an entry the update changed has its
  `.md5sums` changed too).
- **A package that goes back** gets its files and `dpkg/info` from the snapshot
  where they are missing or differ. Under `etc/`, `home/`, `root/` and
  `var/lib/`, only missing ones: an edit stays.
- **An entry that goes away** takes its `dpkg/info` files with it.
- `darkos-ota rollback --dry-run` prints what would go back and what would stay.

Checked on the console (2026-11-09): the 1.9 test build rolled back to 1.8,
with 27 packages installed with apt after the update. They stayed in dpkg's
list. The three packages the update had changed (it had removed two and
upgraded one) came back as they were in 1.8. `dpkg --audit` and `dpkg -V`
found nothing.

## More than one update in a row

From 1.9 on a release brings packages from the two releases before it only
(top of this page), so an older card gets to the newest in steps.

- `darkos-ota check` adds `after` to the entry it prints: the versions that
  follow it, one more update each, read from the feed the same way (the newest
  package for each build).
- `darkos-ota next` says what follows an update just applied (with none
  pending, this build): a package for it in the update folders, else the feed,
  with a 15-second wait for the network.
- Options → Update says both. Before installing: "This is update 1 of 2:
  dArkOS 1.10 comes after it". After: "Another update follows: dArkOS 1.10.
  After the restart, open Options > Update again."

Checked on the console (2026-11-09) with a test feed: the real 1.8 → 1.9
package and a made-up 1.9 → 1.10 one. Update showed both lines, installed 1.9
and restarted. `rollback --dry-run` then told what the update had changed by
its record: 3 entries would go back, none kept.

## The panfrost mode

An update or a roll-back is done with ARM's GPU driver only (the owner's
call of 2026-12-30). In the panfrost mode (HARDWARE.md, "The panfrost
mode") a stand-in library is mounted over ARM's blob and Mesa's names are
linked into the library directories: a package that brought a new blob, or
a roll-back that put an old one back, would meet a mount where the file
should be, and its hooks would run with another driver than the one they
were tried with. So `darkos-ota install`, `update` and `rollback` say so
and stop before they touch anything when the kernel was started with
`initcall_blacklist=kbase_driver_init` (`rollback --dry-run` still
answers). From 1.16's release build they also stop while that argument is in
`/boot/extlinux/extlinux.conf` for the next start (`darkos-gpu-mode set
panfrost` with no restart yet): no package carries that file, so a roll-back
to a build without the mode would start with no GPU driver at all
(KNOWN-ISSUES.md, "A roll-back with the next start set to panfrost").

Options > Update makes it one question: "The Panfrost GPU driver is on.
Updates and roll-backs are done with the Mali driver only. Switch to the
Mali driver now?" "Switch and restart" sets the Mali mode
(`darkos-gpu-mode set mali`), says that Options > Update has to be opened
again after the restart, and restarts; "Cancel" changes nothing. The
update itself is not started by this: an extra restart is no price for
something that happens a few times a year. Afterwards Options > Advanced >
Switch to Panfrost GPU Driver brings the mode back; the update does not
remember it.

## Quick Mode

Options → Advanced → Enable Quick Mode copies `pause.sh.qm` and `finish.sh.qm`
over `/usr/local/bin/pause.sh` and `finish.sh`, and replaces its own menu entry
with Disable Quick Mode. None of that is where step 4 keeps the user's
changes, so an update that brings new versions of these scripts would leave
Quick Mode half on. `hooks/all-keep-quickmode.sh`, in every package, does it
again with the update's versions when `quickmode.sh` is there,
and lists what it changed for a rollback. It is not the first hook: the
package lists the releases' own hooks first (`1.3-*.sh`; a package that
skips a release has that release's too, oldest first, `make-ota.py`), then
the `all-*.sh` ones by name, and the client runs them in that order, so it
comes after the releases' hooks, `all-fix-root-dir.sh` and
`all-gpu-links.sh`. No hook before it touches `pause.sh` or `finish.sh`. What
Quick Mode changes in `/etc` and `/home` is kept by step 4 anyway.

State and log are in `/var/lib/darkos-ota/` (`state.json`, `ota.log`).

Commands:

- `darkos-ota version | check | next [--build ID] | local | local-problems | update | install <pkg> | rollback [--dry-run] | status | clean` (and `boot-ok`, which `darkos-ota-boot.service` runs);
- `--feed URL` overrides the feed, and so does a URL in `/home/ark/.config/darkos-ota-feed`. Use it for a test channel.

A package copied to `/roms/update/` (or `/roms/tools/update/`) is offered
before the network is asked. What is there and cannot be installed is said
before the network is asked, too (`local-problems`, since 1.9): a .tar whose
manifest cannot be read (a download cut short, or an error page saved under
the package's name), a package made for another build, a package-like file
that is not a .tar. Up to 1.8 such a file was passed over without a word: on
2026-11-09 a user's 1.7 -> 1.8 package, saved while GitHub answered 504 for
that one asset (92 bytes), left only "up to date" or a network error on the
screen. "Up to date" now names the build as well.

There is no A/B copy of the system. If the system does not boot after an
update, the card has to be written again, as with GammaOS.

## Dual-boot card (dArkOS + GammaOS Next)

The card is recognised by `/boot/dualboot`. Its layout is in the
RG52mini-dualboot repository: p3 `darkos_boot`, p4 `rootfs`, p5–p11 GammaOS.
The numbers and GPT names are fixed for all versions of the card; the sizes
may change, so the client checks free space and assumes no sizes.

- **p1 (`uboot`):** the menu boot loader. GammaOS's own OTA writes it with
  every GammaOS release. dArkOS never writes it, and never writes p2
  `resource`.
- **Files of the dual-boot builder on p3:** `dualboot` and `bootmenu*_*.bmp`.
  They are never in a package (`BOOT_EXCLUDE`), and the client refuses to
  replace or delete them (`BOOT_PROTECTED`).
- **What the boot loader reads from p3 for every system,** not only dArkOS:
  - `extlinux/extlinux.conf` — without it the menu is off;
  - `logo.bmp` and `battery_*.bmp`;
  - **the device tree** `rk3562-rg52mini.dtb` — the loader's menu takes its
    keys and display from it.

  `make-ota.py` compares the nodes the menu uses between the two images:
  `play_joystick`, `adc-keys`, `saradc@ffaa0000`, `dsi@ffb10000`, `panel@0`
  and `backlight`. It refuses the package if they differ, unless
  `--allow-dtb-change` after the menu was checked on a dual-boot card.
  Each phandle is compared as the path of the node it points to, not as its
  number. The numbers shift when a node elsewhere in the tree is enabled:
  1.13's NPU renumbered every reference in `play_joystick`. Before
  2026-11-26 only the first cell of each `<...>` was normalised, so 1.13 was
  refused, and a changed `pwms` in `backlight` would have passed. The nodes
  referred to are not compared themselves: the pinctrl groups `play_joystick`
  points to, for example. So a change of key pins there still needs the same
  manual check.
- **p3 is small.** On the test card it is 97 MiB.
  - `Image` and `uInitrd` take 44 MB and differ in every build, so every
    package carries them.
  - The client wants their whole size plus 1 MiB free (`boot_bytes`), although
    it writes one file at a time and the old copy goes when the new one is
    renamed over it.
  - With 52 MiB free that passes now. A kernel and initrd about 7 MB bigger
    would fail it on dual-boot cards, as a second kernel left on p3 did on
    2026-10-24 (8 MiB free) and again on 2026-11-08 (1.7 -> 1.8 on the owner's
    test card: 19 MiB free, 43 needed; refused, nothing changed).
  - The check could ask for the growth plus the largest file instead.
- **Do not touch:**
  - the partition table and the bootable flag (only p3 has `legacy_boot`; two bootable partitions broke the loader);
  - GammaOS's partitions;
  - the vendor storage of the card (sector 7168 on), where the loader keeps the menu choice.

## Release procedure

1. Build the release image; `VERSION` in the tree is its number. Keep the
   images of the two releases before it in the repo's folder
   (`dArkOS_rg52mini_<N-1>.img`, `<N-2>.img`): they are make-ota's bases, and
   the new image becomes one for the next two releases. Tag the commit the
   image was built from `v<new>` and make the GitHub release from that tag,
   as a draft, with the image's 7z volumes (only on the owner's word).
2. `sudo ota/make-ota.py <previous release>.img <new>.img -o <dir>
   --url-base https://github.com/mamaich/dArkOS_rg52mini/releases/download/v<new>
   --feed ota/rg52mini.json`.
   This prints the package and its sha256 and adds the entry to the feed.
   Create `<dir>` first: the script fails at the very end, after the three
   minutes of comparing, when it does not exist (TODO.md, "Found while
   testing 1.2").
   Read the list of files the package brings (`tar -xOf <package>
   manifest.json`, its "files"): it is the whole difference between the two
   images, and every line needs a reason, which is a commit since the
   previous release, a Debian update, or a file that carries its build date
   (the kernel and its initrd, gl4es, root's crontab, plymouth's text theme).
   A line without one is something the build fetched from a branch's head:
   try it on the console before the release, or pin it back. 1.10's first
   image had a prebuilt core that way, drawing no 3D (KNOWN-ISSUES.md, "A
   prebuilt core nobody asked for").
   Then the same for the release before the previous one (N-2 -> N), and no
   older: from 1.9 on older cards go through the releases in between (top of
   this page). The client picks the newest entry for its build. A package
   from an older release also
   runs the hooks of the releases it skips (`ota/hooks/<version>*.sh` of every
   version after the old one, oldest first), so a hook has to work on any
   later build too. Up to 2026-10-26 make-ota took the new release's hooks
   only; the 1.1 → 1.3 package lost nothing by it, since 1.2 had none.
   The other way round too: every runtime file changed since the previous
   release (`git diff --name-status v<N-1> HEAD`, the scripts, launchers and
   configs that go into the image) has to be found in the new image with its
   new content (sha256 of `git show HEAD:<file>` against the image's files).
   A file the image does not take is a change that reaches no one: where a
   plain file has a twin with the unit's name (`ppsspp/ppsspp.sh.rg52mini`),
   the build installs the twin. 1.13 shipped the PSP's NPU UPSCALE in the
   plain launcher and so not at all (KNOWN-ISSUES.md, "NPU UPSCALE did nothing
   for the PSP in 1.13").
   And a test update on the console proves only what the package carries:
   `darkos-ota` looks at the files in its manifest, so a file put on the
   console by hand that the two images do not differ in stays and stands in
   for the image's. Before the release's checks, compare the console's system
   files with the new image's (or test on a card written from the image).
   RetroArch's slang shaders follow upstream's head (the owner, 2026-11-28:
   the new ones, but checked), so they are in the list whenever upstream
   moved; the build's log names the commit taken. Then
   `tools/slangcheck/slangdeps.py <old>/home/ark/.config/retroarch/shaders/shaders_slang
   <new>/home/ark/.config/retroarch/shaders/shaders_slang -o changed.txt` (the
   two images mounted) lists the presets the new set changes, new ones
   included, and on the console `sudo tools/slangcheck/slangcheck.py --root
   <set> --list changed.txt --out <set>.tsv` loads each in RetroArch's Vulkan
   driver, once with the old set and once with the new (both copied to
   `comptest`, the new image's RetroArch). A preset that works with the old
   set and fails, crashes or hangs with the new one holds the release: pin
   `SLANG_COMMIT` in `build_retroarch.sh` at the old commit, or find out why.
   Loading is not drawing: for the presets that changed take RetroArch's own
   screenshot with each set (`slangcheck.py --shots DIR`) and look at the
   pairs. 1.16's test build had a shader update every preset of which loaded
   and three of which drew a blue haze (KNOWN-ISSUES.md, "Pixel Transparency
   3.1 on the gl driver").
   The GLSL shaders (`shaders_glsl`, RetroArch's default `gl` driver) are
   pinned (`GLSL_COMMIT` in `build_retroarch.sh`), so they are not in the
   list; when the pin is moved, the same two steps with `--driver gl`, in the
   64-bit RetroArch and in the 32-bit one (`--ra`, `--cfg`, a 32-bit core).
   `roms.tar`, which fills the games partition at first boot, is in no
   package and in no manifest: compare its member list and sizes with the
   previous image's (`tar -tvf`), since a theme and the PICO-8 carts in it
   are fetched at build time.
   After the update's restart count "ordering cycle" in the journal
   (`journalctl -b | grep -c -i 'ordering cycle'`, 0 wanted) whenever a unit
   file changed: a cycle starts everything this time and drops another job
   the next (KNOWN-ISSUES.md, "The dual-boot card: boot jobs that did not
   wait for /roms").
   In each GPU mode put the console to sleep several times, from ES's menu
   and from a game, and read the kernel's lines of each: a sleep the kernel
   gives up looks like a console that woke by itself (KNOWN-ISSUES.md, "The
   panfrost mode: the console did not go to sleep").
3. Upload the package as an asset of the release, next to the image volumes.
4. Only then commit and push `ota/rg52mini.json`; devices see the update from
   that moment.
5. Bump `VERSION` for the next release, and bring the docs in step in the same
   commit (72bbc08 and 819f30d show the set): the table row and the
   "Готовится" line in README.md; in docs/README.md the current release, "In
   master for N" turned into "New in N", and "Checked for N"; the loader
   paragraph of HARDWARE.md; the feed's count and the example at the top of
   this page; the release's section in TODO.md marked released; the titles in
   KNOWN-ISSUES.md that say "for N" or "in master for N" turned into "in N".

Comparing two images takes about three minutes. Between 10072026 and 10082026
the difference was 99 changed files of 295 MiB and 39 deletions on the root,
and 4 files of 42 MiB on p3. The boot loader was the same.
