#!/bin/bash
# Linux x86_64, run after prepare.py. Use a fresh, writable output directory.
set -euo pipefail
m=$(cd "$(dirname "$0")/.." && pwd)
cache=$(realpath "${1:?pass the directory used by prepare.py}")
out=${2:?pass a fresh output directory}
mkdir "$out"
cd "$out"
mkdir checks tmp
cp -R "$m/ui" .
python3 "$m/tests/host.py"
for t in idle load power; do
    g++ -std=c++14 "$m/tests/$t.cpp" -o "$t"
    "./$t"
done
python3 - "$cache/skia.zip" <<'PY'
import hashlib, sys, zipfile
from pathlib import Path
src = Path(sys.argv[1])
if hashlib.sha256(src.read_bytes()).hexdigest() != '5a3a5c33bf10ea4696d1e5398aa0d1e7e7c6705fb4ebfb5ac161ec2512b9ec4b':
    raise SystemExit('Unexpected Skia archive')
with zipfile.ZipFile(src) as z:
    Path('libSkiaSharp.so.88.1.0').write_bytes(z.read('runtimes/linux-x64/native/libSkiaSharp.so'))
PY
q="$cache/deps/quick"
gcc -O1 -D_GNU_SOURCE -DCONFIG_VERSION='"2025-09-13"' -c "$q"/{quickjs,dtoa,libregexp,libunicode,cutils}.c
g++ -O2 -std=c++14 -I"$q" -I"$m" -I"$cache/deps/include" -I"$cache/deps" "$m/tests/render.cpp" \
    ./*.o ./libSkiaSharp.so.88.1.0 -Wl,-rpath,'$ORIGIN' -lm -ldl -pthread -o render
for t in frontend edges smart sleep focus hud07 layout07 changes; do
    ./render < "$m/tests/$t.in" >"$t.log" 2>&1 || { tail -5 "$t.log"; exit 1; }
    grep 'PASS' "$t.log"
done
