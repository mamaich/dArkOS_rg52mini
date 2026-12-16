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
  # The same owner as the folder (ark on a dual-boot card's ext4, where a file made here also
  # takes the folder's default ACL); on exFAT the mount gives every file the same and these fail.
  if cp -r "$S/$d" "$T/$d" 2>/dev/null && cp "$S/$n.sh" "$T/$n.sh" 2>/dev/null; then
    chown -R --reference="$T" "$T/$d" "$T/$n.sh" 2>/dev/null
    chmod -R u+rwX,g+rwX "$T/$d" 2>/dev/null
    chmod 775 "$T/$n.sh" "$T/$d/$d" 2>/dev/null
    echo "  $T/$n.sh added"
  else
    rm -rf "$T/$d" "$T/$n.sh"
  fi
done
exit 0
