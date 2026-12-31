#!/bin/bash
# 1.17: two things the image's build left behind, which no package carries or deletes (make-ota.py
# leaves such paths out as build leftovers), so that an updated card kept them:
# - /home/ark/sdl3, the source tree of the SDL3-on-SDL2 shim (build_sdl3shim.sh clones and builds it
#   there; about 200 MB with its .git folder), in the images up to 1.16. Nothing uses it: the shim
#   itself is /opt/sdl3-shim. It goes when it is that tree: SDL's CMakeLists.txt, its include/SDL3
#   and its src beside it. A folder of that name with anything else in it is the user's and stays.
# - /opt/ppsspp2/assets/debugger/.git, on a card written from the 1.15 or 1.16 image (an update
#   never brought it).
# The image no longer has either (cleanup_filesystem.sh, build_ppsspp2sa.sh).
#
# Never fails the update. A roll-back does not bring them back; nothing needs them.
# The clients of 1.15 and 1.16, which run this hook, let a hook write to the screen's pipe itself:
# with the screen gone a line written there would kill the hook, and undo the update. Not this one.
trap '' PIPE
PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
D=/home/ark/sdl3
G=/opt/ppsspp2/assets/debugger/.git
if [ -d "$D" ] && [ ! -L "$D" ] && [ -f "$D/CMakeLists.txt" ] && [ -f "$D/include/SDL3/SDL.h" ] &&
   [ -d "$D/src" ] && grep -q -m1 'project(SDL3' "$D/CMakeLists.txt" 2>/dev/null; then
  mb=$(du -sm "$D" 2>/dev/null | cut -f1)
  rm -rf --one-file-system "$D" 2>/dev/null && echo "  $D: the build's SDL3 source tree removed (${mb:-?} MB)"
fi
if [ ! -L "$G" ] && { [ -f "$G" ] || [ -f "$G/HEAD" ]; }; then
  rm -rf --one-file-system "$G" 2>/dev/null && echo "  $G: removed"
fi
exit 0
