#version 330 compatibility
// =====================================================================
//  DEFERRED (pass 3 of 4): volumetric clouds at half resolution -> colortex9
//  Only half-res pixels near visible sky are marched; TAA hides the upscale.
// =====================================================================
#include "/lib/settings.glsl"
#include "/lib/common.glsl"
#include "/lib/uniforms.glsl"
#include "/lib/transforms.glsl"
#include "/lib/atmosphere.glsl"
#include "/lib/lightcolors.glsl"
#include "/lib/skylut.glsl"
#include "/lib/clouds.glsl"

uniform sampler2D depthtex0;

in vec2 texcoord;

/* RENDERTARGETS: 9 */
layout(location = 0) out vec4 outClouds;

void main() {
    ivec2 base = ivec2(gl_FragCoord.xy) * 2;
    ivec2 mx = ivec2(int(viewWidth) - 1, int(viewHeight) - 1);
    bool sky = false;
    for (int x = -1; x <= 2 && !sky; x++) {
        for (int y = -1; y <= 2 && !sky; y++) {
            sky = texelFetch(depthtex0, clamp(base + ivec2(x, y), ivec2(0), mx), 0).r >= 1.0;
        }
    }
    if (!sky || hasCeiling) { outClouds = vec4(0.0, 0.0, 0.0, 1.0); return; }

    vec2 uv = (gl_FragCoord.xy * 2.0) / vec2(viewWidth, viewHeight);
    vec3 rdW = normalize(mat3(gbufferModelViewInverse) * screenToView(vec3(uv, 1.0)));
    vec3 sunC, moonC, lightC, skyAmb;
    readLightColors(sunC, moonC, lightC, skyAmb);
    float dither = ignT(gl_FragCoord.xy, frameCounter);
    outClouds = renderClouds(rdW, lightDirWorld(), lightC, skyAmb, dither, CLOUD_STEPS, CLOUD_LIGHT_STEPS, CLOUD_OCTAVES);
}
