#version 330 compatibility
// Sharpen -> bloom -> exposure -> tonemap (AgX / ACES) -> grade -> sRGB.
#include "/lib/settings.glsl"
#include "/lib/common.glsl"
#include "/lib/uniforms.glsl"

uniform sampler2D colortex0;
uniform sampler2D colortex4;
uniform sampler2D colortex7;

in vec2 texcoord;

layout(location = 0) out vec4 fragColor;

vec3 bloomSample(float lod, vec2 off) {
    float s = exp2(-lod);
    vec2 hp = 1.5 / vec2(viewWidth, viewHeight);
    vec2 c = clamp(texcoord * s + off, off + hp, off + s - hp);
    return texture(colortex4, c).rgb;
}

// ---- AgX (Troy Sobotka's AgX, polynomial fit) ----
const mat3 AGX_IN = mat3(0.842479062253094, 0.0423282422610123, 0.0423756549057051,
                         0.0784335999999992, 0.878468636469772, 0.0784336,
                         0.0792237451477643, 0.0791661274605434, 0.879142973793104);
const mat3 AGX_OUT = mat3(1.19687900512017, -0.0528968517574562, -0.0529716355144438,
                          -0.0980208811401368, 1.15190312990417, -0.0980434501171241,
                          -0.0990297440797205, -0.0989611768448433, 1.15107367264116);
vec3 agxCurve(vec3 x) {
    vec3 x2 = x * x;
    vec3 x4 = x2 * x2;
    return 15.5 * x4 * x2 - 40.14 * x4 * x + 31.96 * x4 - 6.868 * x2 * x + 0.4298 * x2 + 0.1191 * x - 0.00232;
}
vec3 tonemapAgX(vec3 c) {
    const float minEv = -12.47393;
    const float maxEv = 4.026069;
    c = AGX_IN * c;
    c = clamp(log2(max(c, vec3(1e-10))), minEv, maxEv);
    c = (c - minEv) / (maxEv - minEv);
    c = agxCurve(c);
    // "punchy" look
    float l = luma(c);
    c = pow(max(c, vec3(0.0)), vec3(1.25));
    c = l + 1.3 * (c - l);
    c = AGX_OUT * c;
    return pow(max(c, vec3(0.0)), vec3(2.2)); // back to linear
}

// ---- ACES fitted (Stephen Hill) ----
const mat3 ACES_IN = mat3(0.59719, 0.07600, 0.02840, 0.35458, 0.90834, 0.13383, 0.04823, 0.01566, 0.83777);
const mat3 ACES_OUT = mat3(1.60475, -0.10208, -0.00327, -0.53108, 1.10813, -0.07276, -0.07367, -0.00605, 1.07602);
vec3 tonemapACES(vec3 c) {
    c = ACES_IN * c;
    vec3 a = c * (c + 0.0245786) - 0.000090537;
    vec3 b = c * (0.983729 * c + 0.4329510) + 0.238081;
    return saturate(ACES_OUT * (a / b));
}

void main() {
    ivec2 px = ivec2(gl_FragCoord.xy);
    ivec2 mx = ivec2(int(viewWidth) - 1, int(viewHeight) - 1);
    vec3 col = texelFetch(colortex0, px, 0).rgb;

    // contrast-limited sharpen (undoes TAA softness)
    vec3 n = texelFetch(colortex0, clamp(px + ivec2(1, 0), ivec2(0), mx), 0).rgb
           + texelFetch(colortex0, clamp(px - ivec2(1, 0), ivec2(0), mx), 0).rgb
           + texelFetch(colortex0, clamp(px + ivec2(0, 1), ivec2(0), mx), 0).rgb
           + texelFetch(colortex0, clamp(px - ivec2(0, 1), ivec2(0), mx), 0).rgb;
    vec3 sharp = col + (col - n * 0.25) * SHARPEN;
    col = clamp(sharp, col * 0.5, col * 2.0);

#ifdef BLOOM
    vec3 bloom = (bloomSample(2.0, vec2(0.0, 0.0)) + bloomSample(3.0, vec2(0.3, 0.0))
                + bloomSample(4.0, vec2(0.0, 0.3)) + bloomSample(5.0, vec2(0.1, 0.3))
                + bloomSample(6.0, vec2(0.2, 0.3)) + bloomSample(7.0, vec2(0.3, 0.3))) / 6.0;
    col = mix(col, bloom, BLOOM_STRENGTH);
#endif

    float expo = texelFetch(colortex7, ivec2(0), 0).r;
    if (isnan(expo) || isinf(expo)) expo = 0.0;
    col *= exp2(expo + EXPOSURE_BIAS);

#if TONEMAP == 0
    col = tonemapACES(col);
#else
    col = tonemapAgX(col);
#endif

    float l = luma(col);
    col = max(mix(vec3(l), col, SATURATION), vec3(0.0));
    col = saturate((col - 0.18) * CONTRAST + 0.18);
    vec2 vc = texcoord - 0.5;
    col *= 1.0 - VIGNETTE * dot(vc, vc) * 1.5;

    col = linearToSrgb(col);
    col += (hash12(gl_FragCoord.xy + float(frameCounter & 255)) - 0.5) / 255.0;
    fragColor = vec4(col, 1.0);
}
