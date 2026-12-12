#version 330 compatibility
// =====================================================================
//  DEFERRED (pass 4 of 5): cloud panorama for reflections -> colortex11 (256x64)
//  16k cloud rays per frame instead of a cloud ray-march per reflecting pixel.
// =====================================================================
#include "/lib/settings.glsl"
#include "/lib/common.glsl"
#include "/lib/uniforms.glsl"
#include "/lib/atmosphere.glsl"
#include "/lib/lightcolors.glsl"
#include "/lib/skylut.glsl"
#include "/lib/clouds.glsl"
#include "/lib/cloudpano.glsl"

in vec2 texcoord;

/* RENDERTARGETS: 11 */
layout(location = 0) out vec4 outPano;

void main() {
    if (hasCeiling) { outPano = vec4(0.0, 0.0, 0.0, 1.0); return; }
    vec3 d = cloudPanoDir(ivec2(gl_FragCoord.xy));
    vec3 sunC, moonC, lightC, skyAmb;
    readLightColors(sunC, moonC, lightC, skyAmb);
    float dither = ignT(gl_FragCoord.xy, frameCounter);
    outPano = renderClouds(d, lightDirWorld(), lightC, skyAmb, dither,
                           max(CLOUD_STEPS / 2, 16), max(CLOUD_LIGHT_STEPS / 2, 3), max(CLOUD_OCTAVES - 1, 3));
}
