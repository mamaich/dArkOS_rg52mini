#!/bin/bash
# 1.15: PPSSPP 2 (/opt/ppsspp2) for the PSP and PSP Minis as "standalone-2.0", first in their lists:
# their default (the owner, 2026-12-28; ES takes the first emulator unless the player chose one in
# EMULATOR SETTINGS, and a choice made there stays). The update puts it only into the image's
# es_systems.cfg; a device whose es_systems.cfg is the user's own copy (kept by the update, the
# image's beside it as es_systems.cfg.ota-new) gets the same entry here, at the head of the list (an
# entry that is there already, from a 1.15 test build, is moved there); the rest of the file stays.
# An untouched file is the image's already. Safe to run twice.
#
# Never fails the update. Changed files go to merged for a rollback.
PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
F=/etc/emulationstation/es_systems.cfg
[ -x /opt/ppsspp2/PPSSPPSDL ] || exit 0
[ -f "$F" ] || exit 0
python3 - "$F" <<'PY' || exit 0
import re, sys
import xml.etree.ElementTree as ET
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
added = []
def system(m):
    blk = m.group(0)
    name = re.search(r"<name>\s*(.*?)\s*</name>", blk)
    if not name or name.group(1) not in ("ppsspp", "pspminis"):
        return blk
    # only the image's own launcher knows the name
    if "/usr/local/bin/ppsspp.sh %EMULATOR%" not in blk:
        return blk
    if blk.count("<emulators>") != 1 or blk.count("</emulators>") != 1:
        return blk
    first = re.search(r"<emulators>\s*<emulator\s+name=\"([^\"]*)\"", blk)
    if first and first.group(1) == "standalone-2.0":
        return blk
    # an entry from a 1.15 test build (last in the list) goes, with its line
    blk = re.sub(r"[ \t]*<emulator\s+name=\"standalone-2\.0\"\s*>\s*</emulator>[ \t]*\r?\n?", "", blk)
    end = re.search(r"([ \t]*)</emulators>", blk)
    head = re.search(r"<emulators>[ \t]*\r?\n", blk)
    if not end or not head:
        return blk
    indent = end.group(1)
    nl = "\r\n" if head.group(0).endswith("\r\n") else "\n"
    added.append(name.group(1))
    return (blk[:head.end()] + indent + '\t<emulator name="standalone-2.0">' + nl + indent +
            '      </emulator>' + nl + blk[head.end():])
r = re.sub(r"<system>.*?</system>", system, s, flags=re.S)
if not added:
    sys.exit(1)
ET.fromstring(r.encode("utf-8"))
open(p, "w", encoding="utf-8").write(r)
print("  %s: PPSSPP 2 the default for %s" % (p, ", ".join(added)))
PY
echo "$F" >> /var/lib/darkos-ota/merged
exit 0
