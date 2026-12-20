#version 450
// sr_frame.frag for a frame the program drew something over at its own resolution (the owner, 2026-12-19: with NPU
// UPSCALE the letters of RetroArch's notifications in Super Mario 3D Land came out broken). RetroArch draws its
// widgets into its whole picture (1280x720), PPSSPP its messages likewise: fine letters there, and the native frame
// keeps one pixel in A x A of them (sr_nat), so the network enlarged a ninth of each letter. Here such pixels are
// shown as the program drew them and the network's output everywhere else. Picked once a frame (npusr.inc.c):
// only while the frame shown has blocks not one colour, so a frame of the game alone costs what it did.
// A pixel is shown as drawn when a block near it is not one colour in the frame the network saw: the flag (the
// native frame's blue, 1 = one colour) sampled bilinearly at the pixel - the fetch that brings the colour anyway -
// and half a block away along the diagonal, both ways; any of the three under 1 and the pixel is the program's.
// That is the pixel's own block and the ones beside it: the network rings a little beside a letter it was given a
// ninth of. (The first version took sixteen flags by four gathers and checked the block in the picture presented
// now by four fetches more: right a frame or two sooner, and 26 points of the Mali at 900 MHz while a notification
// showed, 46 -> 73%; measured on the console, 2026-12-19.)
// Only where the upscaled frame is the program's native frame, pixel for pixel (A = the model's scale, in place).
precision mediump int;
layout(location = 0) in vec2 uv;
layout(location = 0) out vec4 color;
layout(std430, set = 0, binding = 0) readonly buffer Nout { uint w[]; } nout;
layout(set = 0, binding = 1) uniform mediump sampler2D cbcr;
layout(set = 1, binding = 0) uniform sampler2D app;   // the program's picture
// sr_frame.frag's constants
layout(constant_id = 0) const int B = 6;
layout(constant_id = 1) const int GH = 120;
layout(constant_id = 2) const int WSTRIDE = 200;
layout(constant_id = 3) const int ZP = -128;
layout(constant_id = 4) const float SCALE = 0.00392157;
layout(constant_id = 5) const int OW = 1200;
layout(constant_id = 6) const int OH = 720;
layout(constant_id = 9) const bool CLAMP = false;
// the native frame's corner in the program's picture, and half a native pixel as a part of the native frame
layout(constant_id = 11) const int OX = 40;
layout(constant_id = 12) const int OY = 0;
layout(constant_id = 13) const float HX = 0.00125;
layout(constant_id = 14) const float HY = 0.00208333;
void main()
{
    ivec2 r = ivec2(uv * vec2(OW, OH));
    mediump vec3 n = texture(cbcr, uv).rgb;   // Cr, Cb, and the flag mixed over the four blocks around
    mediump float f = min(n.b, min(texture(cbcr, uv - vec2(HX, HY)).b, texture(cbcr, uv + vec2(HX, HY)).b));
    if (f < 0.998) {
        color = vec4(texelFetch(app, ivec2(OX, OY) + r, 0).rgb, 1.0);
        return;
    }
    ivec2 g = r / B;
    ivec2 in_cell = r - g * B;
    int c = in_cell.y * B + in_cell.x;
    highp int row = (c >> 4) * GH + g.y;
    highp int word = int(nout.w[(row * WSTRIDE + g.x) * 4 + ((c & 15) >> 2)]);
    int q = bitfieldExtract(word, (c & 3) * 8, 8);
    mediump float Y = float(q - ZP) * SCALE;
    if (CLAMP) {
        mediump vec4 m = textureGather(cbcr, uv, 3);   // the native luma is the native frame's alpha (sr_nat.frag)
        Y = clamp(Y, min(min(m.x, m.y), min(m.z, m.w)), max(max(m.x, m.y), max(m.z, m.w)));
    } else Y = clamp(Y, 0.0, 1.0);
    mediump float cr = n.r - 0.5, cb = n.g - 0.5;
    color = vec4(clamp(vec3(Y + 1.403 * cr, Y - 0.714 * cr - 0.344 * cb, Y + 1.773 * cb), 0.0, 1.0), 1.0);
}
