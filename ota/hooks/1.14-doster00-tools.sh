#!/bin/bash
# 1.14 brings Theme Store, Display Tuner and Loading Picker (doster00/dArkOS-tools, MIT; the
# owner, 2026-12-16) to Options -> Tools. A new image has them in /roms/tools; an updated card
# gets them here, from the copy the update brought to /usr/local/share/darkos/tools
# (finishing_touches-rk3562.sh). Each tool is a launcher and a folder beside it; a tool whose
# launcher or folder is there already, the user's own copy or ours, is left alone. Safe to run
# twice.
#
# Never fails the update. The new files are on /roms and not listed in merged: a rollback leaves
# them, and without the image's SDL they only fail to start.
PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
S=/usr/local/share/darkos/tools
T=/roms/tools
[ -d "$S" ] || exit 0
[ -d "$T" ] || exit 0
for t in "Theme Store:themestore" "Display Tuner:displaytuner" "Loading Picker:loadingpicker"; do
  n=${t%%:*}
  d=${t##*:}
  [ -f "$S/$n.sh" ] && [ -d "$S/$d" ] || continue
  [ -e "$T/$n.sh" ] || [ -e "$T/$d" ] && continue
  if cp -r "$S/$d" "$T/$d" 2>/dev/null && cp "$S/$n.sh" "$T/$n.sh" 2>/dev/null; then
    chmod -R u+rwX,g+rwX "$T/$d" 2>/dev/null
    chmod 775 "$T/$n.sh" "$T/$d/$d" 2>/dev/null
    # Owner, mode and ACL as what the card has in roms/tools already: a launcher for the files,
    # a folder for the folders. On a dual-boot card /roms is Android's ext4: what is there is
    # ark:media_rw 770 with no ACL, but what root makes is root's and takes the folders' default
    # ACL (1.14-portmaster-stable-installer.sh says more). On exFAT the mount gives every file
    # the same, and all of this fails quietly.
    python3 - "$T" "$T/$d" "$T/$n.sh" <<'PY'
import os, sys
T, newdir, launcher = sys.argv[1:4]
new = (newdir, launcher)
here = [os.path.join(T, x) for x in sorted(os.listdir(T))]
here = [p for p in here if p not in new and not os.path.islink(p)]
rf = next((p for p in here if p.endswith(".sh") and os.path.isfile(p)), None)
rd = next((p for p in here if os.path.isdir(p)), T)
ACC, DEF = "system.posix_acl_access", "system.posix_acl_default"
def like(ref, p, isdir):
    if ref is None:
        return
    st = os.stat(ref)
    try:
        os.chown(p, st.st_uid, st.st_gid)
    except OSError:
        pass
    for a in (ACC, DEF) if isdir else (ACC,):
        try:
            v = os.getxattr(ref, a)
        except OSError:
            v = None
        try:
            if v is not None:
                os.setxattr(p, a, v)
            elif a in os.listxattr(p):
                os.removexattr(p, a)
        except OSError:
            pass
    try:
        os.chmod(p, st.st_mode & 0o7777)
    except OSError:
        pass
like(rf, launcher, False)
for top, dirs, files in os.walk(newdir):
    like(rd, top, True)
    for f in files:
        like(rf, os.path.join(top, f), False)
PY
    echo "  $T/$n.sh added"
  else
    rm -rf "$T/$d" "$T/$n.sh"
  fi
done
exit 0
