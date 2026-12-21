#!/usr/bin/env python3
"""freej2me (hex007): the libretro frame limiter keeps frames at least a period
apart instead of sleeping a whole period before each one. Applies to
src/org/recompile/freej2me/Libretro.java.

The core asks the Java side for a frame on every retro_run and waits for it.
Libretro.java slept 1000/fps ms ("60": 16 ms) on every request and only then
read, converted and sent the 240x320 frame, so a frame took the sleep plus the
work, about 24 ms: 42 fps for the default "Game FPS Limit 60". It now sleeps
only until a period has passed since the last frame began, so "60" gives the
display's 60 and "30"/"15" still limit as before.

usage: patch-fps.py PATH-TO-Libretro.java
"""
import sys

path = sys.argv[1]
s = open(path, newline='').read()
nl = '\r\n' if '\r\n' in s else '\n'   # upstream's file has CRLF: keep it
if 'lastFrameStart' in s:
    print("Libretro.java: already patched")
    sys.exit(0)

EDITS = [
    ('\tprivate int limitFPS = 0;\n',
     '\tprivate int limitFPS = 0;\n'
     '\t/* when the last frame for the core began, for the limiter below */\n'
     '\tprivate long lastFrameStart = 0;\n'),
    ('''											if(limitFPS>0)
											{
												Thread.sleep(limitFPS);
											}''',
     '''											if(limitFPS>0)
											{
												/* sleep only until a period has passed since the last
												 * frame began: a whole period before each frame, on top
												 * of the work, gave 42 fps for "60" */
												long wait = limitFPS - (System.currentTimeMillis() - lastFrameStart);
												if(wait>0) { Thread.sleep(wait); }
												lastFrameStart = System.currentTimeMillis();
											}'''),
]
for old, new in EDITS:
    old, new = old.replace('\n', nl), new.replace('\n', nl)
    if s.count(old) != 1:
        print("Libretro.java: not the expected source, left as it is")
        sys.exit(1)
    s = s.replace(old, new)
open(path, 'w', newline='').write(s)
print("Libretro.java: frame limiter patched")
