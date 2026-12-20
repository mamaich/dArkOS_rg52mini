#!/bin/bash
# 1.14 brings the Gamate: the superwhizkid core under RetroArch, which runs games on its own BIOS,
# ES system "gamate" reading /roms/gamate. Here:
# - the ROM folder a new image has;
# - nes-box's gamate folder (the system's logo), when the installed copy of the theme is older than
#   2026-11-23 and has none: from the image's copy in /usr/share/darkos; a folder the user made is
#   left alone;
# - a device whose es_systems.cfg is the user's own copy (kept by the update, the image's beside it
#   as es_systems.cfg.ota-new) gets the system in it, after "supervision" (else before "videos", or
#   at the end of the list); the rest of the file stays. An untouched file is the image's already.
# Safe to run twice.
#
# Never fails the update. A changed es_systems.cfg goes to merged for a rollback; the new folders
# are not listed (a rollback leaves them; the old ES has no gamate system to use them).
PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
if [ -d /roms/nds ] && [ ! -e /roms/gamate ]; then
  mkdir /roms/gamate && chown --reference=/roms/nds /roms/gamate 2>/dev/null
  echo "  /roms/gamate added"
fi
SRC=/usr/share/darkos/themes/es-theme-nes-box/gamate
for T in /roms/themes/es-theme-nes-box /roms2/themes/es-theme-nes-box; do
  [ -d "$SRC" ] && [ -f "$T/theme.xml" ] && [ ! -e "$T/gamate" ] || continue
  cp -r "$SRC" "$T/gamate" && chown -R --reference="$T" "$T/gamate" 2>/dev/null
  echo "  nes-box: $T/gamate added"
done
F=/etc/emulationstation/es_systems.cfg
[ -f "$F" ] || exit 0
[ -f /home/ark/.config/retroarch/cores/superwhizkid_libretro.so ] || exit 0
grep -q "<name>gamate</name>" "$F" && exit 0
python3 - "$F" <<'PY' || exit 0
import re, sys
import xml.etree.ElementTree as ET
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
blk = """	<system>
		<name>gamate</name>
		<fullname>Gamate</fullname>
		<path>/roms/gamate/</path>
		<extension>.bin .BIN .gam .GAM .zip .ZIP .7z .7Z</extension>
		<command>sudo perfmax %GOVERNOR% %ROM%; nice -n -19 /usr/local/bin/%EMULATOR% -L /home/ark/.config/%EMULATOR%/cores/%CORE%_libretro.so %ROM%; sudo perfnorm</command>
		<emulators>
			<emulator name="retroarch">
				<cores>
					<core>superwhizkid</core>
				</cores>
			</emulator>
		</emulators>
		<platform>gamate</platform>
		<theme>gamate</theme>
		<manufacturer>Bit Corporation</manufacturer>
		<release>1990</release>
		<hardware>handheld</hardware>
	</system>
"""
m = re.search(r"[ \t]*<system>\s*<name>supervision</name>.*?</system>[ \t]*\n", s, re.S)
a = "\t<system>\n\t\t<name>videos</name>"
if m:
    r = s[:m.end()] + blk + s[m.end():]
elif s.count(a) == 1:
    r = s.replace(a, blk + a)
elif s.count("</systemList>") == 1:
    r = s.replace("</systemList>", blk + "</systemList>")
else:
    sys.exit(1)
ET.fromstring(r.encode("utf-8"))
open(p, "w", encoding="utf-8").write(r)
print("  %s: Gamate added" % p)
PY
echo "$F" >> /var/lib/darkos-ota/merged
exit 0
