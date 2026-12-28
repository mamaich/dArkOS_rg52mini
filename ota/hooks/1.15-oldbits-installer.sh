#!/bin/bash
# 1.15 brings Install OldBits Hub to Options -> Tools (the owner, 2026-12-28: like Install
# PortMaster, for those who want it). A new image has its launcher in /roms/tools; an updated card
# gets it here, from the copy the update brought to /usr/share/darkos/oldbits
# (finishing_touches-rk3562.sh). The installer itself, /usr/local/bin/oldbits-hub-install.sh, comes
# with the update's files. A launcher there already, the user's own or ours, is left alone. Safe to
# run twice.
#
# Never fails the update. The file is on /roms and not listed in merged: a rollback leaves it, and
# without the installer it only says that it needs 1.15.
PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
N="Install OldBits Hub.sh"
S=/usr/share/darkos/oldbits/$N
T=/roms/tools
[ -f "$S" ] && [ -d "$T" ] || exit 0
[ -e "$T/$N" ] && exit 0
cp "$S" "$T/$N" 2>/dev/null || { rm -f "$T/$N"; exit 0; }
chmod 775 "$T/$N" 2>/dev/null
# Owner, mode and ACL as a launcher the card has in roms/tools already. On a dual-boot card /roms
# is Android's ext4: what is there is ark:media_rw 770 with no ACL, but what root makes is root's
# and takes the folder's default ACL (1.14-portmaster-stable-installer.sh says more). On exFAT the
# mount gives every file the same, and all of this fails quietly.
python3 - "$T" "$T/$N" <<'PY'
import os, sys
T, new = sys.argv[1:3]
here = [os.path.join(T, x) for x in sorted(os.listdir(T))]
ref = next((p for p in here if p != new and p.endswith(".sh") and os.path.isfile(p)
            and not os.path.islink(p)), None)
if ref is None:
    sys.exit(0)
st = os.stat(ref)
try:
    os.chown(new, st.st_uid, st.st_gid)
except OSError:
    pass
A = "system.posix_acl_access"
try:
    v = os.getxattr(ref, A)
except OSError:
    v = None
try:
    if v is not None:
        os.setxattr(new, A, v)
    elif A in os.listxattr(new):
        os.removexattr(new, A)
except OSError:
    pass
try:
    os.chmod(new, st.st_mode & 0o7777)
except OSError:
    pass
PY
echo "  $T/$N added"
exit 0
