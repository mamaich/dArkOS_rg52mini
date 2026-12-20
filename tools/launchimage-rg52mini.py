#!/usr/bin/env python3
# tools/launchimage-rg52mini.py <in.jpg> <out.jpg> - how launchimages/loading.jpg.rg52mini was made (2026-12-18).
# The input is the picture before it, the RG503's (git show adb77d4:launchimages/loading.jpg.rg52mini > old.jpg);
# needs python3-pil and python3-numpy.
# The dArkOS "Please wait..." loading picture for the RG52 Mini (1280x720) without the
# JPEG artifacts of the 960x544 original it is made from (launchimages/loading.jpg.rg52mini before 1.14).
# Background: one flat tone (34) - the JPEG's noise around it goes.
# Logo: three flat tones (outline 0, background 34, fill 85). Its area is enlarged x8 (bicubic), each pixel takes the
# nearest tone, each tone's mask is blurred (Gaussian, 0.8 px of the original) and the strongest wins - that smooths
# the JPEG's wobble off the edges and keeps the corners - then drawn in the pure tones and reduced by area averaging
# to x4/3 of the original: clean antialiased edges.
# Text: a pixel font. Its bitmap is read off the original on the font's grid (3.98 x 3.624 px a font pixel there,
# found from the edge positions) and drawn again with square 5x5 blocks, centred where the text was: crisp at 1:1.
import sys
import numpy as np
from PIL import Image, ImageFilter
src, dst = sys.argv[1], sys.argv[2]
W, H, BG = 1280, 720, 34
im = Image.open(src).convert('L')
w, h = im.size
assert (w, h) == (960, 544), (w, h)
A = np.asarray(im, dtype=np.float32)
S = W / w                                   # 4/3
TOP = (round(h * S) - H) // 2               # 2: 725 rows scaled, 720 kept
LX0, LX1, LY0, LY1 = 198, 771, 195, 306     # logo area in the original (multiples of 3: whole pixels at 4/3)
TX0, TX1, TY0, TY1 = 340, 692, 326, 376     # text area in the original
# everything else must be background
rest = A.copy(); rest[LY0:LY1, LX0:LX1] = BG; rest[TY0:TY1, TX0:TX1] = BG
assert np.abs(rest - BG).max() < 20, np.abs(rest - BG).max()
out = np.full((H, W), BG, np.float32)

# --- logo
TONES = np.array([0, BG, 85], np.float32)
K = 8
a = A[LY0:LY1, LX0:LX1]
up = np.asarray(Image.fromarray(a, 'F').resize((a.shape[1] * K, a.shape[0] * K), Image.BICUBIC))
cls = np.digitize(up, (TONES[:-1] + TONES[1:]) / 2)
st = [np.asarray(Image.fromarray(((cls == c) * 255).astype(np.uint8), 'L').filter(ImageFilter.GaussianBlur(0.8 * K)),
                 np.float32) for c in range(3)]
logo = Image.fromarray(TONES[np.argmax(np.stack(st), 0)], 'F').resize(
    (round(a.shape[1] * S), round(a.shape[0] * S)), Image.BOX)
ox, oy = round(LX0 * S), round(LY0 * S) - TOP
out[oy:oy + logo.height, ox:ox + logo.width] = np.asarray(logo)

# --- text
PX, OX, PY, OY = 3.980, 2.16, 3.624, 1.82
B = (A - BG) / (255 - BG)
kx = range(int((TX0 - OX) / PX), int((TX1 - OX) / PX) + 1)
ky = range(int((TY0 - OY) / PY), int((TY1 - OY) / PY) + 1)
bits = np.zeros((len(ky), len(kx)), bool)
for j, y in enumerate(ky):
    for i, x in enumerate(kx):
        xa, xb, ya, yb = OX + x * PX, OX + (x + 1) * PX, OY + y * PY, OY + (y + 1) * PY
        c = B[int(round(ya + PY / 4)):int(round(yb - PY / 4)) + 1, int(round(xa + PX / 4)):int(round(xb - PX / 4)) + 1]
        bits[j, i] = c.mean() > 0.5
rows, cols = np.where(bits)
cx = (OX + (kx[0] + (cols.min() + cols.max() + 1) / 2) * PX) * S
cy = (OY + (ky[0] + (rows.min() + rows.max() + 1) / 2) * PY) * S - TOP
U = 5
bh, bw = rows.max() - rows.min() + 1, cols.max() - cols.min() + 1
x0 = int(round(cx - bw * U / 2)); y0 = int(round(cy - bh * U / 2))
for r, c in zip(rows, cols):
    out[y0 + (r - rows.min()) * U:y0 + (r - rows.min() + 1) * U, x0 + (c - cols.min()) * U:x0 + (c - cols.min() + 1) * U] = 255

g = Image.fromarray(np.clip(out + 0.5, 0, 255).astype(np.uint8), 'L').convert('RGB')
g.save(dst, quality=100, subsampling=0, optimize=True)
print(dst, g.size, 'logo at (%d,%d) %dx%d, text %dx%d font px at (%d,%d)' % (ox, oy, logo.width, logo.height, bw, bh, x0, y0))
