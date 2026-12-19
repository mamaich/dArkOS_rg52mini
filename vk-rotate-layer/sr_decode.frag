#version 450
// The upscaled frame once, for a rectangle that is not its size (fit, fill, a TV): each of its OW x OH pixels from
// the NPU's output (luma, NC1HWC2 C2=16, channel dy*B+dx of a cell) and the native frame's colour (Cr,Cb,
// bilinear as align_corners=False) into an RGBA image, which sr_rect.frag then samples once a pixel, bilinearly,
// by the hardware. Run once a new NPU output, not once a present. A fragment pass into a colour attachment (it
// was a compute pass storing into a storage image: 2.6 ms of the Mali for 1200x720, this 2.1): the image has no
// STORAGE usage, so the driver compresses it and writes it from the tile buffer. rotate.vert with rot 0: uv 0..1.
// The integers are mediump (16 bits are enough for a pixel, a cell and a channel: the frame shader took 2.2 ms of
// the Mali for 1200x720, with them 1.9); only the index into the NPU's buffer needs more and is highp.
precision mediump int;
layout(location = 0) in vec2 uv;
layout(location = 0) out vec4 color;
layout(std430, set = 0, binding = 0) readonly buffer Nout { uint w[]; } nout;
layout(set = 0, binding = 1) uniform mediump sampler2D cbcr;
// the model's values: as constants the divisions by B become multiplies
layout(constant_id = 0) const int B = 6;
layout(constant_id = 1) const int GH = 120;
layout(constant_id = 2) const int WSTRIDE = 200;
layout(constant_id = 3) const int ZP = -128;
layout(constant_id = 4) const float SCALE = 0.00392157;
// A test switch (2026-12-18, DARKOS_NPU_SR_CLAMP=1; the space-to-depth models only): the luma kept within the four
// native pixels around the output pixel - the ones a bilinear fetch would mix - so the network can neither overshoot
// an edge nor ring beside it. One gather more a pixel.
layout(constant_id = 5) const bool CLAMP = false;
// For a frame the program drew something over at its own resolution (a notification): the alpha is 0 where a block
// within one of this pixel's own is not one colour in the native frame (sixteen flags, four gathers), 1 elsewhere,
// and sr_rect_osd.frag shows the program's own picture where it is 0. A pipeline of its own, used for such frames only.
layout(constant_id = 6) const bool OSD = false;

void main()
{
    ivec2 r = ivec2(gl_FragCoord.xy);
    ivec2 g = r / B;
    ivec2 in_cell = r - g * B;
    int c = in_cell.y * B + in_cell.x;
    highp int row = (c >> 4) * GH + g.y;
    highp int word = int(nout.w[(row * WSTRIDE + g.x) * 4 + ((c & 15) >> 2)]);
    int q = bitfieldExtract(word, (c & 3) * 8, 8);
    mediump float Y = float(q - ZP) * SCALE;
    if (CLAMP) {
        mediump vec4 n = textureGather(cbcr, uv, 3);   // the native luma is the native frame's alpha (sr_nat.frag)
        Y = clamp(Y, min(min(n.x, n.y), min(n.z, n.w)), max(max(n.x, n.y), max(n.z, n.w)));
    } else Y = clamp(Y, 0.0, 1.0);
    mediump vec2 cc = texture(cbcr, uv).rg - 0.5;
    mediump float cr = cc.x, cb = cc.y;
    mediump float a = 1.0;
    if (OSD) {
        mediump vec2 t = 1.0 / vec2(textureSize(cbcr, 0));
        mediump vec4 f = textureGather(cbcr, uv - t, 2) * textureGather(cbcr, uv + vec2(t.x, -t.y), 2) *
                         textureGather(cbcr, uv + vec2(-t.x, t.y), 2) * textureGather(cbcr, uv + t, 2);
        a = f.x * f.y * f.z * f.w;
    }
    color = vec4(clamp(vec3(Y + 1.403 * cr, Y - 0.714 * cr - 0.344 * cb, Y + 1.773 * cb), 0.0, 1.0), a);
}
