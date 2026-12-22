#!/bin/bash
# 1.15: EMULATOR SETTINGS offers PPSSPP 2 (/opt/ppsspp2) for the PSP and PSP Minis as
# "standalone-2.0", last in their lists (the default stays as it was). The update puts it only into
# the image's es_systems.cfg; a device whose es_systems.cfg is the user's own copy (kept by the
# update, the image's beside it as es_systems.cfg.ota-new) gets the same entry in it here; the rest
# of the file stays. An untouched file is the image's already. Safe to run twice.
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
    if "/usr/local/bin/ppsspp.sh %EMULATOR%" not in blk or 'name="standalone-2.0"' in blk:
        return blk
    if blk.count("</emulators>") != 1:
        return blk
    end = re.search(r"([ \t]*)</emulators>", blk)
    indent = end.group(1)
    added.append(name.group(1))
    return (blk[:end.start()] + indent + '\t<emulator name="standalone-2.0">\n' + indent +
            '      </emulator>\n' + blk[end.start():])
r = re.sub(r"<system>.*?</system>", system, s, flags=re.S)
if not added:
    sys.exit(1)
ET.fromstring(r.encode("utf-8"))
open(p, "w", encoding="utf-8").write(r)
print("  %s: PPSSPP 2 offered for %s" % (p, ", ".join(added)))
PY
echo "$F" >> /var/lib/darkos-ota/merged
exit 0
