#!/bin/bash
# 1.17: in the panfrost mode the standalone flycast draws with Vulkan (darkos-gpu-settings' preset;
# OpenGL in 1.16, whose Mesa had a slow Vulkan driver). A card that has been in that mode has 1.16's
# preset saved as the mode's own value, and would be given it again at every switch. The saved value
# goes when it is exactly that preset, and the next switch to panfrost takes the new one; any other
# value is the user's and stays. Whoever chose OpenGL there by hand has the same line saved and
# has to choose it once more. The mali mode's set is not touched.
#
# An update is applied in the mali mode only, so flycast's own file holds the mali mode's value now.
# A roll-back does not bring the entry back; 1.16 then uses its preset, the same value.
# Never fails the update. Not killed by the screen's pipe either (1.17-drop-build-leftovers.sh).
trap '' PIPE
PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
S=${GPU_SETTINGS_STATE:-/var/lib/darkos/gpu-settings/state.json}
[ -f "$S" ] || exit 0
python3 - "$S" <<'E' 2>/dev/null
import json, os, sys
p = sys.argv[1]
F = "/home/ark/.config/flycast/emu.cfg"
with open(p) as f:
    st = json.load(f)
if F in st.get("pending", {}):
    sys.exit(0)       # a switch that was cut short: the tool finishes it with what it saved
saved = st.get("saved", {}).get("panfrost", {})
def old(e):
    s, k, line = e
    return s == "config" and k == "pvr.rend" and line is not None and "".join(line.split()) == "pvr.rend=0"
keep = [e for e in saved.get(F, []) if not old(e)]
if keep == saved.get(F, []):
    sys.exit(0)
if keep:
    saved[F] = keep
else:
    del saved[F]
s = os.stat(p)
t = p + ".tmp"
with open(t, "w") as f:
    json.dump(st, f, indent=1, sort_keys=True)
    f.flush()
    os.fsync(f.fileno())
os.chmod(t, s.st_mode & 0o7777)
os.replace(t, p)
print("  flycast in the panfrost mode: Vulkan from the next switch on")
E
exit 0
