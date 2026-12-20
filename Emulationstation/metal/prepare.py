#!/usr/bin/env python3
"""Stage pinned upstream files in the build cache. No changes inside a running OS."""
import hashlib
from pathlib import Path
import shutil
import sys
import subprocess
import zipfile

src = Path(__file__).resolve().parent
cache = Path(sys.argv[1]).resolve()
cache.mkdir(parents=True, exist_ok=True)
deps = cache / 'deps'
deps.mkdir(exist_ok=True)
licenses = deps / 'licenses'
licenses.mkdir(exist_ok=True)

def fetch(name, url, expected):
    dest = cache / name
    def matches(path):
        return path.is_file() and hashlib.sha256(path.read_bytes()).hexdigest() == expected
    if not matches(dest):
        part = dest.with_suffix('.partial')
        subprocess.run(['curl', '-fsSL', '--retry', '3', '--proto', '=https',
                        '--max-time', '180', '-o', str(part), url], check=True)
        if not matches(part):
            raise SystemExit('Metal: bad SHA-256 for ' + name)
        part.replace(dest)
    return dest

quick = fetch('quick.tar.xz','https://bellard.org/quickjs/quickjs-2025-09-13-2.tar.xz',
              '996c6b5018fc955ad4d06426d0e9cb713685a00c825aa5c0418bd53f7df8b0b4')
(deps / 'quick').mkdir(exist_ok=True)
subprocess.run(['tar','-xJf',str(quick),'--strip-components=1','-C',str(deps/'quick')],check=True)
shutil.copyfile(deps/'quick/LICENSE', licenses/'QuickJS.txt')
skia = fetch('skia.zip', 'https://api.nuget.org/v3-flatcontainer/skiasharp.nativeassets.linux.nodependencies/2.88.9/skiasharp.nativeassets.linux.nodependencies.2.88.9.nupkg',
             '5a3a5c33bf10ea4696d1e5398aa0d1e7e7c6705fb4ebfb5ac161ec2512b9ec4b')
with zipfile.ZipFile(skia) as z:
    (deps/'libSkiaSharp.so.88.1.0').write_bytes(z.read('runtimes/linux-arm64/native/libSkiaSharp.so'))
    for name in ['LICENSE.txt','THIRD-PARTY-NOTICES.txt']:
        (licenses/('SkiaSharp-'+name)).write_bytes(z.read(name))
sha = '4bed689c9c9eb77a120c6a9d54af6a572c85d1c2'
headers = deps/'include'
(headers/'c').mkdir(parents=True, exist_ok=True)
for line in (src/'headers.sha256').read_text().splitlines():
    digest, name = line.split()
    header = fetch(name, 'https://raw.githubusercontent.com/mono/skia/'+sha+'/include/c/'+name, digest)
    shutil.copyfile(header,headers/name)
shutil.copyfile(headers/'sk_types.h',headers/'c/sk_types.h')
