"""Carry the Metal HUD alongside the bundled graphics/hotkey libraries."""
import hashlib
import os
import sys
from pathlib import Path

# Only the audited RG52 1.13 scripts. Never rewrite a port or a file on disk.
known = {
    "/usr/local/bin/nds.sh": "81468f99f339c3b8d893348e3681e5636721ba34eeb6b0f6267bc9d05e7bde52",
    "/usr/local/bin/drastic.sh": "b66dc875085887a2e15b3b051c3dd8f16f2ade24c521024f3d8fd60db3905516",
    "/usr/local/bin/bigpemu.sh": "fd7640a9624459be26f92482e209dd6998be3ff9ad10510ce56b66fc0cff4f20",
}
adapter = "/usr/lib/rg52-metal/$LIB/libmetalgame.so"


def command(args, source, preload):
    if (preload != adapter or hashlib.sha256(source).hexdigest() != known.get(args[0])):
        return args
    script = source.decode().replace("  unset LD_PRELOAD\n", "")
    for lib in ("./libOpenGL.so", "/opt/drastic/drastic-hotkey.so",
                "/opt/advanced_drastic/libs/libadvdrastic.so"):
        script = script.replace("LD_PRELOAD=" + lib, "LD_PRELOAD=" + lib + ':"$LD_PRELOAD"')
    # Preserve $0 and all positional arguments. Never interpolate ROM names.
    return ["/bin/bash", "-c", script, *args]


if __name__ == "__main__":
    path = sys.argv[1]
    if path not in known or os.geteuid() == 0 or not os.access(path, os.X_OK):
        sys.exit(1)
    argv = command(sys.argv[1:], Path(path).read_bytes(), os.environ.get("LD_PRELOAD"))
    os.execv(argv[0], argv)
