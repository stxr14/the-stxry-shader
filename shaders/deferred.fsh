#version 330 compatibility
// =====================================================================
//  DEFERRED (pass 1 of 4): sky-view LUT + light colors -> colortex8 (256x130)
//  The full physically based atmosphere is ray-marched here for ~33k texels
//  instead of for every pixel on screen.
// =====================================================================
#include "/lib/settings.glsl"
#include "/lib/common.glsl"
#include "/lib/uniforms.glsl"
#include "/lib/atmosphere.glsl"
#include "/lib/lightcolors.glsl"

in vec2 texcoord;

/* RENDERTARGETS: 8 */
layout(location = 0) out vec4 outLut;

void main() {
    ivec2 p = ivec2(gl_FragCoord.xy);
    if (p.y >= 128) {
        vec3 v = vec3(0.0);
        if (p.y == 128 && p.x < 4) {
            vec3 s, m, l, a;
            getLightColors(1, s, m, l, a);
            v = p.x == 0 ? s : (p.x == 1 ? m : (p.x == 2 ? l : a));
        }
        outLut = vec4(v, 1.0);
        return;
    }
    // same direction mapping as lib/skylut.glsl
    float az = (float(p.x) + 0.5) / 256.0;
    float el = float(p.y) / 127.0;
    float y = el * el;
    float a = (az - 0.5) * TAU;
    float r = sqrt(max(1.0 - y * y, 0.0));
    vec3 d = vec3(cos(a) * r, y, sin(a) * r);
    vec3 tr;
    outLut = vec4(atmScatter(d, sunDirWorld(), atmAltitude(), ATMOS_STEPS, ATMOS_LIGHT_STEPS, tr), 1.0);
}
