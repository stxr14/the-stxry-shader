#version 330 compatibility
// =====================================================================
//  DEFERRED (pass 2 of 4): cloud shadow map -> colortex10 (512x512)
//  Top-down map of cloud-layer transmittance around the player, so terrain
//  and god rays get cloud shadows with one texture fetch.
// =====================================================================
#include "/lib/settings.glsl"
#include "/lib/common.glsl"
#include "/lib/uniforms.glsl"
#include "/lib/atmosphere.glsl"
#include "/lib/lightcolors.glsl"
#include "/lib/clouds.glsl"

in vec2 texcoord;

/* RENDERTARGETS: 10 */
layout(location = 0) out vec4 outShadow;

void main() {
    vec3 lW = lightDirWorld();
    vec2 xz = cameraPosition.xz + (gl_FragCoord.xy / 512.0 - 0.5) * CLOUD_SHADOW_RANGE;
    float mid = CLOUD_HEIGHT + CLOUD_THICKNESS * 0.35;
    vec3 p = vec3(xz.x, mid, xz.y);
    float d = cloudDensity(p, 3) + cloudDensity(p + lW * (CLOUD_THICKNESS * 0.3 / max(lW.y, 0.05)), 3);
    outShadow = vec4(mix(1.0, exp(-d * CLOUD_THICKNESS * CLOUD_SIGMA * 0.25), 0.9), 0.0, 0.0, 1.0);
}
