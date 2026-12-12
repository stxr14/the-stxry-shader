// Forward-lit translucent stuff drawn after deferred: particles, rain/snow,
// translucent held items, translucent entities.
// Program defines: PROGRAM_TEXTURED, PROGRAM_WEATHER, PROGRAM_HAND_WATER, PROGRAM_ENTITIES_TRANSLUCENT
#include "/lib/settings.glsl"
#include "/lib/common.glsl"
#include "/lib/uniforms.glsl"
#include "/lib/atmosphere.glsl"
#include "/lib/lightcolors.glsl"

#ifdef VERTEX_SHADER
#include "/lib/taa.glsl"
#include "/lib/skylut.glsl"
out vec2 texcoord;
out vec2 lmcoord;
out vec4 glcolor;
out vec3 viewNormal;
out vec3 playerPos;
flat out vec3 lightColorV;
flat out vec3 skyAmbientV;

void main() {
    texcoord = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    vec2 lm = (gl_TextureMatrix[1] * gl_MultiTexCoord1).xy;
    lmcoord = clamp(lm * 33.05 / 32.0 - 1.05 / 32.0, 0.0, 1.0);
    glcolor = gl_Color;
    vec4 viewPos = gl_ModelViewMatrix * gl_Vertex;
    playerPos = (gbufferModelViewInverse * viewPos).xyz;
    gl_Position = gl_ProjectionMatrix * viewPos;
#ifdef TAA
    gl_Position.xy += taaJitter() * gl_Position.w;
#endif
    viewNormal = normalize(gl_NormalMatrix * gl_Normal);
    vec3 sc, mc;
    readLightColors(sc, mc, lightColorV, skyAmbientV); // from the sky LUT
}
#endif

#ifdef FRAGMENT_SHADER
#include "/lib/shadow_distort.glsl"
uniform sampler2D gtexture;
uniform sampler2D shadowtex0;
uniform sampler2D shadowtex1;
uniform sampler2D shadowcolor0;
#include "/lib/shadows.glsl"
#include "/lib/forward.glsl"

in vec2 texcoord;
in vec2 lmcoord;
in vec4 glcolor;
in vec3 viewNormal;
in vec3 playerPos;
flat in vec3 lightColorV;
flat in vec3 skyAmbientV;

/* RENDERTARGETS: 0 */
layout(location = 0) out vec4 outColor;

void main() {
    vec4 albedo = texture(gtexture, texcoord) * glcolor;
    if (albedo.a < 0.004) discard;
    vec3 lin = srgbToLinear(albedo.rgb);
#ifdef PROGRAM_WEATHER
    vec3 lit = lin * (skyAmbientV * 0.25 + lightColorV * 0.02) * lmcoord.y;
    albedo.a *= 0.45;
#else
    vec3 Nw = mat3(gbufferModelViewInverse) * normalize(viewNormal);
#if defined PROGRAM_HAND_WATER || defined PROGRAM_ENTITIES_TRANSLUCENT
    vec3 lit = forwardShade(lin, playerPos, Nw, lmcoord, lightColorV, skyAmbientV, true);
#else
    vec3 lit = forwardShade(lin, playerPos, Nw, lmcoord, lightColorV, skyAmbientV, false);
#endif
#endif
    outColor = vec4(lit, albedo.a);
}
#endif
