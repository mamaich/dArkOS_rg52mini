#!/bin/bash
# 1.14: the picture shown while a game starts (loading image mode "PIC", the default:
# perfmax and perfnorm show /roms/launchimages/loading.jpg) is drawn again for the RG52 Mini's
# 1280x720: up to 1.13 it was the RG503's 960x544 JPEG, enlarged on the screen with its compression
# artifacts (tools/launchimage-rg52mini.py says how the new one is made). It lives on the ROMs
# partition, which an update never touches (make-ota leaves roms.tar out), so a card updated from
# an older image gets it here, from the copy the update brought to
# /usr/local/share/darkos/launchimages (finishing_touches-rk3562.sh). Only the old picture itself
# is replaced: loading.jpg, and loading.jpg.original, where Loading Picker keeps the picture it
# replaced. A picture the user chose stays. The owner, 2026-12-18.
#
# Not in the merged list: /roms is no part of the snapshot, so a rollback would delete the file
# rather than put the old one back. Never fails the update; safe to run twice.
PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
N=/usr/local/share/darkos/launchimages/loading.jpg
# sha256 of the 960x544 loading.jpg of images up to 1.13
OLD=580ab1b1be0c937f6d2a7e50a8d6aa62e439909716b732d85fd4cf266b43fb25
[ -f "$N" ] || exit 0
for F in /roms/launchimages/loading.jpg /roms/launchimages/loading.jpg.original; do
  [ -f "$F" ] || continue
  [ "$(sha256sum < "$F" | cut -d' ' -f1)" = "$OLD" ] || continue
  # The new content under the old file's owner, mode and ACL (1.14-portmaster-stable-installer.sh
  # says why: on a dual-boot card /roms is Android's ext4 with a default ACL on the folders).
  tmp="$(dirname "$F")/.ota-tmp.$(basename "$F")"
  rm -f "$tmp"
  cp -p --attributes-only "$F" "$tmp" 2>/dev/null
  [ -e "$tmp" ] && python3 - "$F" "$tmp" <<'PY'
import os, sys
src, dst, a = sys.argv[1], sys.argv[2], "system.posix_acl_access"
try:
    v = os.getxattr(src, a)
except OSError:
    v = None
try:
    if v is not None:
        os.setxattr(dst, a, v)
    elif a in os.listxattr(dst):
        os.removexattr(dst, a)
except OSError:
    pass
PY
  if cat "$N" > "$tmp" && mv -f "$tmp" "$F"; then
    echo "  $F: the loading picture drawn for 1280x720"
  else
    rm -f "$tmp"
  fi
done
exit 0
