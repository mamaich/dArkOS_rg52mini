#!/bin/bash
# Offer EasyPSP in a preserved ES configuration without replacing a user's
# launcher, system default or per-game emulator settings.
set -eu
export PATH=/usr/sbin:/usr/bin:/sbin:/bin
cfg=/etc/emulationstation/es_systems.cfg
[ -f "$cfg" ] && [ -x /opt/easypsp/PPSSPPSDL ] || exit 0
python3 - "$cfg" <<'PY'
import re
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

cfg = Path(sys.argv[1])
text = cfg.read_text(encoding="utf-8")
for match in re.finditer(r"<system>.*?</system>", text, re.S):
    block = match.group()
    if not re.search(r"<name>\s*ppsspp\s*</name>", block):
        continue
    if "/usr/local/bin/ppsspp.sh %EMULATOR%" not in block:
        break
    if re.search(r'<emulator\s+name=["\']easypsp["\']', block):
        break
    if block.count("</emulators>") != 1:
        break
    # Append so even an implicit first choice stays the same on an old card.
    pos = match.start() + block.index("</emulators>")
    result = text[:pos] + '\t<emulator name="easypsp"></emulator>\n\t\t' + text[pos:]
    try:
        ET.fromstring(result)
    except ET.ParseError:
        break
    with open("/var/lib/darkos-ota/merged", "a") as log:
        print(cfg, file=log)
    cfg.write_text(result, encoding="utf-8")
    break
PY
