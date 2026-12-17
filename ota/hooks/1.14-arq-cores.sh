#!/bin/bash
# 1.14: armGBA is arqGBA now (its author renamed the project): the core is arq_gba_libretro.so,
# its options arq_gba_*, its RetroArch folder arqGBA. The update deletes the old core if the user
# did not change it. (armN64 stays: arqN64, renamed the same way, was slower here.) This moves
# what pointed at armGBA over to the new names:
# - an es_systems.cfg that is the user's own copy (kept by the update, the image's beside it as
#   es_systems.cfg.ota-new) offers arq_gba where it had armgba;
# - a system set to it in ES (es_settings.cfg) and a game set to it (its gamelist.xml, in the ROM
#   folder or in ~/.emulationstation/gamelists) get the new name;
# - the user's options for it in retroarch-core-options.cfg are copied to the new keys (the same
#   options), the old lines stay;
# - RetroArch's per-core folders (config/armGBA, config/remaps/armGBA) are copied to the new
#   names, their .opt files with the new keys, when the new folder is not there yet.
# Saves are named after the game, not the core: they stay where they are.
#
# Never fails the update. Changed files on the root filesystem go to merged for a rollback; one on
# /roms is left out, as the rollback would delete a path its snapshot has not got. The folders are
# copied, not moved, so a rollback has the old ones as they were.
PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
merged() {
  [ "$(findmnt -n -o TARGET -T "$1" 2>/dev/null)" = / ] && echo "$1" >> /var/lib/darkos-ota/merged
}
# In place (the owner, the mode and an ACL stay): old -> new for each pair; prints nothing, exits 1
# when nothing changed.
subst() {
  python3 - "$@" <<'PY'
import sys
p, pairs = sys.argv[1], sys.argv[2:]
s = open(p, encoding="utf-8", errors="surrogateescape").read()
r = s
for i in range(0, len(pairs), 2):
    r = r.replace(pairs[i], pairs[i + 1])
if r == s:
    sys.exit(1)
if p.endswith(".xml") or p.endswith("es_systems.cfg"):
    import xml.etree.ElementTree as ET
    ET.fromstring(r.encode("utf-8", "surrogateescape"))
open(p, "w", encoding="utf-8", errors="surrogateescape").write(r)
PY
}
F=/etc/emulationstation/es_systems.cfg
if [ -f "$F" ] && subst "$F" "<core>armgba</core>" "<core>arq_gba</core>"; then
  merged "$F"
  echo "  $F: arq_gba in place of armgba"
fi
S=/home/ark/.emulationstation/es_settings.cfg
if [ -f "$S" ] && subst "$S" '.core" value="armgba"' '.core" value="arq_gba"'; then
  merged "$S"
  echo "  $S: a system's core armgba is arq_gba"
fi
for G in /roms/*/gamelist.xml /roms2/*/gamelist.xml /home/ark/.emulationstation/gamelists/*/gamelist.xml; do
  [ -f "$G" ] && grep -q '<core>armgba</core>' "$G" || continue
  subst "$G" "<core>armgba</core>" "<core>arq_gba</core>" || continue
  merged "$G"
  echo "  $G: games set to armgba are set to arq_gba"
done
# Options: each armgba_X line the user has gets an arq_gba_X line with its value, unless that
# key is there already. RetroArch writes every option of a core it ran, so most of these lines
# are the old core's defaults; they are the new core's too (compared in the sources, armGBA
# a250366 and arqGBA 2.4).
copy_keys() {
  python3 - "$1" <<'PY'
import re, sys
p = sys.argv[1]
s = open(p, encoding="utf-8", errors="surrogateescape").read()
lines = s.splitlines()
have = {m.group(1) for m in (re.match(r"\s*([A-Za-z0-9_]+)\s*=", l) for l in lines) if m}
add = []
for l in lines:
    m = re.match(r"\s*armgba_([A-Za-z0-9_]*)(\s*=.*)$", l)
    if not m:
        continue
    k = "arq_gba_" + m.group(1)
    if k in have:
        continue
    have.add(k)
    add.append(k + m.group(2))
if not add:
    sys.exit(1)
if s and not s.endswith("\n"):
    s += "\n"
open(p, "w", encoding="utf-8", errors="surrogateescape").write(s + "\n".join(add) + "\n")
print(len(add))
PY
}
O=/home/ark/.config/retroarch/retroarch-core-options.cfg
if [ -f "$O" ] && n=$(copy_keys "$O"); then
  merged "$O"
  echo "  $O: $n armGBA options copied to arqGBA's keys"
fi
C=/home/ark/.config/retroarch/config
for pair in armGBA:arqGBA; do
  old=${pair%%:*}; new=${pair#*:}
  for d in "$C/$old" "$C/remaps/$old"; do
    nd="$(dirname "$d")/$new"
    [ -d "$d" ] && [ ! -e "$nd" ] || continue
    cp -a "$d" "$nd" || continue
    # the core's own files are named after it
    for f in "$nd/$old".*; do
      [ -e "$f" ] && mv "$f" "$nd/$new.${f##*.}"
    done
    for f in "$nd"/*.opt; do
      [ -f "$f" ] && copy_keys "$f" > /dev/null
    done
    echo "  $d copied to $nd"
  done
done
exit 0
