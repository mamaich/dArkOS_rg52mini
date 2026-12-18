#!/bin/bash
# 1.14: RetroArch's XMB menu drew a question mark for every letter outside ASCII (Russian and
# the rest): retroarch.cfg names xmb_font = "~/Cabin-Bold.ttf", a font no image of ours had (the
# line came with the config from ArkOS). With the file missing XMB's font does not load and
# RetroArch draws with its built-in bitmap font, which has ASCII only. An empty xmb_font makes XMB
# take its theme's font (M+ 1p, which has Cyrillic), or the fallback fonts for Chinese, Korean,
# Arabic and Persian. RGUI (the default menu), Ozone and the messages over a game have their own
# fonts and were right. Only that line changes, and only while the font is not there: a font the
# user chose stays. The .bak copies are the settings Options -> Advanced puts back.
#
# Never fails the update. Changed files go to merged for a rollback.
PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
[ -e /home/ark/Cabin-Bold.ttf ] && exit 0
for F in /home/ark/.config/retroarch*/retroarch.cfg /home/ark/.config/retroarch*/retroarch.cfg.bak; do
  [ -f "$F" ] || continue
  grep -q '^xmb_font = "~/Cabin-Bold.ttf"$' "$F" || continue
  # rewritten in place: the file keeps its inode, owner and mode
  python3 - "$F" <<'PY' || continue
import sys
p = sys.argv[1]
with open(p, 'r+', encoding='utf-8', errors='surrogateescape', newline='') as f:
    s = f.read()
    t = s.replace('\nxmb_font = "~/Cabin-Bold.ttf"\n', '\nxmb_font = ""\n')
    if t == s:
        sys.exit(1)
    f.seek(0); f.write(t); f.truncate()
PY
  echo "$F" >> /var/lib/darkos-ota/merged
  echo "  $F: xmb_font emptied (the font it named is not on the card)"
done
exit 0
