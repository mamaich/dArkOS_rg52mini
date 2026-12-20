#version 450
// sr_rect.frag for a frame the program drew something over at its own resolution (a notification; see
// sr_frame_osd.frag): the decoded frame's alpha (sr_decode.frag with OSD) is 0 where the frame the network saw has
// a block not one colour within one block of the pixel, and there the program's own picture is shown, sampled
// bilinearly at the place this pixel of the rectangle stands for - its letters resampled once, to the rectangle's
// size, rather than a quarter or a sixteenth of them enlarged by the network. Picked once a frame (npusr.inc.c).
layout(location = 0) in vec2 uv;
layout(location = 0) out vec4 color;
layout(set = 0, binding = 0) uniform sampler2D rgb;
layout(set = 1, binding = 0) uniform sampler2D app;   // the program's picture, bilinear
// the native frame as the program shows it, in its picture: the corner and the size, as parts of the picture
layout(constant_id = 0) const float AX = 0.0;
layout(constant_id = 1) const float AY = 0.0;
layout(constant_id = 2) const float AW = 1.0;
layout(constant_id = 3) const float AH = 1.0;

void main()
{
    vec4 c = texture(rgb, uv);
    if (c.a < 0.998)
        c.rgb = mix(textureLod(app, vec2(AX, AY) + uv * vec2(AW, AH), 0.0).rgb, c.rgb, c.a);
    color = vec4(c.rgb, 1.0);
}
