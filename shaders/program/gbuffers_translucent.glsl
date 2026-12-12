// Water, stained glass, ice, portals. Water writes only its normal; the
// composite pass does refraction, absorption, reflections and sun glint.
// Glass is forward-lit here and written premultiplied into colortex5.
#include "/lib/settings.glsl"
#include "/lib/common.glsl"
#include "/lib/uniforms.glsl"
#include "/lib/atmosphere.glsl"
#include "/lib/lightcolors.glsl"
#include "/lib/water.glsl"

// ============================== VERTEX ==============================
#ifdef VERTEX_SHADER
#include "/lib/taa.glsl"
#include "/lib/skylut.glsl"

in vec4 mc_Entity;

out vec2 texcoord;
out vec2 lmcoord;
out vec4 glcolor;
out vec3 viewNormal;
out vec3 playerPos;
flat out int matId;
flat out vec3 lightColorV;
flat out vec3 skyAmbientV;

void main() {
    texcoord = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    vec2 lm = (gl_TextureMatrix[1] * gl_MultiTexCoord1).xy;
    lmcoord = clamp(lm * 33.05 / 32.0 - 1.05 / 32.0, 0.0, 1.0);
    glcolor = gl_Color;

    int id = int(mc_Entity.x + 0.5);
    matId = (id >= 10000 && id < 10100) ? id - 10000 : 0;

    vec4 viewPos = gl_ModelViewMatrix * gl_Vertex;
    vec3 pp = (gbufferModelViewInverse * viewPos).xyz;
#ifdef WAVING_WATER
    if (matId == 1 && gl_Normal.y > 0.5) {
        vec3 wp = pp + cameraPosition;
        // crests sit at the normal water line and troughs dip below it, so the surface
        // never lifts away from the shore blocks and leaves a gap
        float sw = waterSwell(wp.xz).x;
        float ch = waterHeight(wp.xz, 6);
        float dy = ((sw - 1.0) * SWELL_AMP + (ch - 1.0) * CHOP_AMP) * WATER_WAVE_HEIGHT * waveCalm(lmcoord.y);
        pp.y += max(dy, -0.8);
    }
#endif
    playerPos = pp;
    viewPos = gbufferModelView * vec4(pp, 1.0);
    gl_Position = gl_ProjectionMatrix * viewPos;
#ifdef TAA
    gl_Position.xy += taaJitter() * gl_Position.w;
#endif
    viewNormal = normalize(gl_NormalMatrix * gl_Normal);

    vec3 sc, mc;
    readLightColors(sc, mc, lightColorV, skyAmbientV); // from the sky LUT
}
#endif

// ============================= FRAGMENT =============================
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
flat in int matId;
flat in vec3 lightColorV;
flat in vec3 skyAmbientV;

/* RENDERTARGETS: 5,6 */
layout(location = 0) out vec4 outColor;
layout(location = 1) out vec4 outData;

void main() {
    vec3 N = normalize(viewNormal);
    if (!gl_FrontFacing) N = -N;
    vec3 Nw = mat3(gbufferModelViewInverse) * N;

    if (matId == 1) {
#ifdef WATER_NORMALS
        if (abs(Nw.y) > 0.5) {
            vec3 wp = playerPos + cameraPosition;
            float fade = exp(-length(playerPos) * 0.006);
            vec3 wn = waterNormal(wp.xz, WATER_WAVE_OCTAVES, 0.25 + 0.75 * fade);
            vec2 extra = capillarySlope(wp.xz) * (0.015 * WATER_WAVE_HEIGHT * fade);
#ifdef WAVING_WATER
            // slope of the displaced swell, so lighting follows the moving geometry
            extra += waterSwell(wp.xz).yz * (SWELL_AMP * WATER_WAVE_HEIGHT * waveCalm(lmcoord.y));
#endif
#ifdef RAIN_RIPPLES
            float rainAmt = rainStrength * smoothstep(0.85, 1.0, lmcoord.y) * fade;
            if (rainAmt > 0.01) extra += rainRipples(wp.xz) * (0.25 * rainAmt);
#endif
            wn = normalize(vec3(wn.x - extra.x, wn.y, wn.z - extra.y));
            if (Nw.y < 0.0) wn = -wn;
            N = normalize(mat3(gbufferModelView) * wn);
        }
#endif
        outColor = vec4(0.0);
        outData = vec4(encodeNormal(N), lmcoord.y, 1.0 / 255.0);
        return;
    }

    vec4 albedo = texture(gtexture, texcoord) * glcolor;
    if (albedo.a < 0.004 && matId != 6) discard;
    vec3 lin = srgbToLinear(albedo.rgb);
    vec3 lit;
    if (matId == 13) lit = lin * EMISSION_STRENGTH * 1.5;
    else lit = forwardShade(lin, playerPos, Nw, lmcoord, lightColorV, skyAmbientV, true);

    outColor = vec4(lit, albedo.a);
    int tm = matId == 0 ? 6 : matId;
    outData = vec4(encodeNormal(N), lmcoord.y, float(tm) / 255.0);
}
#endif
