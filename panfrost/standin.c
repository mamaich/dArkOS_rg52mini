/*
 * libMali.so of the panfrost GPU mode: the library darkos-gpu-mode mounts over Arm's blob for a
 * boot in that mode. Every EGL, GLES and gbm name in the image's library path is a link to the
 * blob, and SDL opens the blob by its own name too; with this in its place each of those names
 * leads to glvnd and Mesa. It has no code: build_panfrost-mesa.sh adds the entry libraries it
 * needs, by their paths in /usr/lib/<triplet>/panfrost.
 */
const char darkos_mesa_standin[] = "dArkOS panfrost mode: libmali's stand-in, glvnd and Mesa";
