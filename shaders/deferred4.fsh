#version 330 compatibility
// =====================================================================
//  DEFERRED (pass 5 of 5): lights every opaque pixel (PBR + PCSS + SSS +
//  SSAO + caustics) and composes sky (LUT), sun, moon, stars and clouds.
// =====================================================================
#include "/lib/settings.glsl"
#include "/lib/common.glsl"
#include "/lib/uniforms.glsl"
#include "/lib/transforms.glsl"
#include "/lib/atmosphere.glsl"
#include "/lib/lightcolors.glsl"
#include "/lib/skylut.glsl"
#include "/lib/clouds.glsl"
#include "/lib/cloudshadow.glsl"
#include "/lib/shadow_distort.glsl"
#include "/lib/water.glsl"

uniform sampler2D colortex0;
uniform sampler2D colortex1;
uniform sampler2D colortex2;
uniform sampler2D colortex9;
uniform sampler2D depthtex0;
uniform sampler2D shadowtex0;
uniform sampler2D shadowtex1;
uniform sampler2D shadowcolor0;
uniform sampler2D shadowcolor1;
#include "/lib/shadows.glsl"

#ifdef LOCK_SUNSET
const bool LOCKED_SKY = true;  // the vanilla moon would show up wherever the real one is
#else
const bool LOCKED_SKY = false;
#endif

in vec2 texcoord;
flat in vec3 sunColor;
flat in vec3 moonColor;
flat in vec3 lightColor;
flat in vec3 skyAmbient;

/* RENDERTARGETS: 0,2 */
layout(location = 0) out vec4 outColor;
layout(location = 1) out vec4 outSpec;

// view transmittance, only evaluated on the few pixels that need it (sun, moon, stars)
vec3 viewTransmittance(vec3 rdW) {
    vec3 d = normalize(vec3(rdW.x, max(rdW.y, 0.0), rdW.z) + vec3(1e-5, 0.0, 0.0));
    return atmTransmittance(atmAltitude(), d, 8);
}

vec3 renderSky(vec3 rdW, vec3 sW, vec3 lW, vec2 uv, vec4 skyTex, bool hasSkyTex) {
    vec3 col = skyLUT(rdW);
    float horizon = smoothstep(-0.02, 0.01, rdW.y);

    // sun disk with limb darkening
    float r = 0.0047 * SUN_DISK_SIZE;
    float cosT = dot(rdW, sW);
    if (cosT > cos(r)) {
        float x = acos(clamp(cosT, -1.0, 1.0)) / r;
        float limb = 1.0 - 0.6 * (1.0 - sqrt(max(1.0 - x * x, 0.0)));
        col += viewTransmittance(rdW) * SUN_INTENSITY * 180.0 * limb * horizon * (1.0 - rainStrength);
    }
    // vanilla moon texture (with phases)
    if (hasSkyTex && skyTex.a > 0.0) col += srgbToLinear(skyTex.rgb) * skyTex.a * MOON_INTENSITY * 60.0 * viewTransmittance(rdW) * horizon * (1.0 - rainStrength);

#ifdef STARS
    float night = 1.0 - smoothstep(-0.12, 0.05, sW.y);
    if (night > 0.0) {
        vec3 sd = mat3(shadowModelView) * rdW * 260.0;
        vec3 cell = floor(sd);
        float h = hash13(cell);
        if (h > 0.9965) {
            vec3 tr = viewTransmittance(rdW);
            vec3 jitter = hash33(cell) * 0.5 + 0.25;
            float d = length(fract(sd) - jitter);
            float star = 1.0 - smoothstep(0.0, 0.3, d);
            float twinkle = 0.7 + 0.3 * sin(frameTimeCounter * (2.0 + h * 40.0) + h * 100.0);
            vec3 tint = mix(vec3(1.0, 0.75, 0.55), vec3(0.65, 0.8, 1.0), hash13(cell + 7.0));
            col += tint * star * twinkle * night * tr * horizon * 0.12 * (1.0 - rainStrength);
        }
    }
#endif

#ifdef VOLUMETRIC_CLOUDS
    vec4 cl = texture(colortex9, uv); // half-res clouds from deferred2
    col = col * cl.a + cl.rgb;
#endif
    return col;
}

float computeSSAO(vec3 vp, vec3 N) {
    float occ = 0.0;
    for (int i = 0; i < SSAO_SAMPLES; i++) {
        vec2 r = hash22(gl_FragCoord.xy + vec2(float(i) * 17.31, float(frameCounter & 1023) * 1.618));
        vec3 dir = cosineHemisphere(N, r);
        float s = (float(i) + 0.5) / float(SSAO_SAMPLES);
        s = mix(0.08, 1.0, s * s) * SSAO_RADIUS;
        vec3 sp = vp + dir * s + N * 0.02;
        vec3 ss = viewToScreen(sp);
        if (ss.x < 0.0 || ss.x > 1.0 || ss.y < 0.0 || ss.y > 1.0) continue;
        float sz = depthToViewZ(texture(depthtex0, ss.xy).r);
        float diff = sz - sp.z;
        if (diff > 0.02) occ += smoothstep(0.0, 1.0, SSAO_RADIUS / diff);
    }
    return pow(saturate(1.0 - occ / float(SSAO_SAMPLES)), SSAO_STRENGTH * 1.5);
}

void main() {
    vec2 uv = texcoord;
    float depth = texture(depthtex0, uv).r;
    vec4 c0 = texture(colortex0, uv);
    vec4 c1 = texture(colortex1, uv);
    vec4 spec = texture(colortex2, uv);
    int mat = int(c1.a * 255.0 + 0.5);
    float dither = ignT(gl_FragCoord.xy, frameCounter);

    vec3 vp = screenToView(vec3(uv, depth));
    vec3 rdV = normalize(vp);
    vec3 rdW = normalize(mat3(gbufferModelViewInverse) * rdV);
    vec3 sW = sunDirWorld();
    vec3 lW = lightDirWorld();
    vec3 lV = normalize(shadowLightPosition);

    // ----------------------------- sky -----------------------------
    if (depth >= 1.0) {
        vec3 sky = hasCeiling ? srgbToLinear(fogColor) * 0.2 : renderSky(rdW, sW, lW, uv, c0, mat == 53 && !LOCKED_SKY);
        outColor = vec4(sky, 1.0);
        outSpec = vec4(0.0);
        return;
    }

    vec3 albedo = srgbToLinear(c0.rgb);
    if (mat == 52) { // unlit / emissive (beacon beam, spider eyes, outlines)
        outColor = vec4(albedo * EMISSION_STRENGTH * 0.5, 1.0);
        outSpec = spec;
        return;
    }

    vec3 N = decodeNormal(c1.rg);
    vec2 lm = unpack2x8(c1.b);
    bool isPlant = mat == 3 || mat == 4 || mat == 5;
    bool isHand = mat == 51;
    if (isPlant) N = normalize(gbufferModelView[1].xyz); // light grass like the ground it grows from
    vec3 Nw = mat3(gbufferModelViewInverse) * N;
    vec3 playerPos = viewToPlayer(vp);
    vec3 worldPos = playerPos + cameraPosition;
    vec3 V = -rdV;
    Material m = decodeSpec(spec, albedo);

    // --------------------------- rain puddles ---------------------------
#ifdef RAIN_PUDDLES
    float wet = wetness * smoothstep(0.7, 0.95, lm.y) * smoothstep(0.6, 0.95, Nw.y);
    if (mat == 2 || isPlant || isHand) wet = 0.0;
    if (wet > 0.001) {
        float pn = noise2(worldPos.xz * 0.35) * 0.65 + noise2(worldPos.xz * 1.3) * 0.35;
        float puddle = smoothstep(0.45, 0.62, pn) * wet;
        albedo *= mix(1.0, 0.55, max(puddle, wet * 0.5 * (1.0 - m.porosity * 0.5)));
        m.smoothness = max(mix(m.smoothness, 0.97, puddle), wet * 0.55);
        if (!m.metal) m.f0 = max(m.f0, vec3(0.02));
        N = normalize(mix(N, normalize(gbufferModelView[1].xyz), puddle));
        Nw = mat3(gbufferModelViewInverse) * N;
    }
#endif
    outSpec = vec4(m.smoothness, spec.g, spec.b, spec.a);

    float sss = m.sss;
#ifdef SUBSURFACE_SCATTERING
    if (mat == 2 || mat == 11) sss = max(sss, 0.85);
    if (isPlant) sss = max(sss, 0.6);
#else
    sss = 0.0;
#endif

    // ----------------------------- shadows -----------------------------
    float NoL = dot(N, lV);
    vec3 shadow = vec3(0.0);
    if (isHand) {
        shadow = vec3(smoothstep(0.7, 1.0, lm.y));
    } else if ((NoL > 0.0 || sss > 0.0) && dot(lightColor, vec3(1.0)) > 1e-5) {
        float f;
        vec3 sp = shadowScreenBiased(playerPos, NoL > 0.0 ? Nw : lW, f);
        shadow = shadowPCSS(sp, f, dither, PCSS_SAMPLES);
        float fade = smoothstep(shadowDistance * 0.8, shadowDistance * 0.95, length(playerPos));
        shadow = mix(shadow, vec3(smoothstep(0.8, 1.0, lm.y)), fade);
#ifdef WATER_CAUSTICS
        if (shadowInBounds(sp)) {
            float d0 = texture(shadowtex0, sp.xy).r;
            if (d0 < sp.z && texture(shadowcolor1, sp.xy).r > 0.5) {
                float wd = (sp.z - d0) / (0.1 * abs(shadowProjection[2][2]));
                vec2 surf = worldPos.xz + lW.xz / max(lW.y, 0.1) * wd;
                float cs = waterCaustics(surf, wd, lW);
                shadow *= mix(vec3(1.0), vec3(cs), saturate(wd * 0.6)) * exp(-WATER_EXT * wd);
            }
        }
#endif
    }
    shadow *= smoothstep(0.0, 0.12, lm.y); // no sun leaking into caves
    shadow *= cloudShadow(worldPos, lW);

    // ----------------------------- shading -----------------------------
    vec3 diffuseCol = m.metal ? vec3(0.0) : albedo;
    vec3 direct = diffuseCol / PI * lightColor * max(NoL, 0.0) * shadow;
    float alpha = max((1.0 - m.smoothness) * (1.0 - m.smoothness), 0.003);
    vec3 spc = isPlant ? vec3(0.0) : specGGX(N, V, lV, alpha, m.f0) * lightColor * shadow;

    if (sss > 0.0) {
        float mu = dot(rdV, lV);
        float ph = phaseHG(mu, 0.55) * 2.5 + 0.12;
        direct += albedo * lightColor * shadow * sss * ph * (1.0 - max(NoL, 0.0) * 0.5) * 0.6;
    }

    float ao = mix(1.0, c0.a, ambientOcclusionLevel);
#if SSAO_SAMPLES > 0
    if (!isHand) ao *= computeSSAO(vp, N);
#endif

    float skyL = pow(lm.y, 2.5);
    vec3 skyIrr = skyAmbient * skyL * mix(0.45, 1.0, Nw.y * 0.5 + 0.5);
    vec3 bounce = lightColor * 0.035 * skyL * (1.0 - Nw.y * 0.5) * (1.0 - rainStrength * 0.8);

    float bl = pow(lm.x, 5.0) * 2.5 + pow(lm.x, 1.5) * 0.04;
    float hl = float(max(heldBlockLightValue, heldBlockLightValue2)) / 15.0;
    if (hl > 0.0) bl = max(bl, hl * hl * 2.5 * pow(saturate(1.0 - length(vp) / (hl * 15.0)), 2.0));
    vec3 blockCol = vec3(1.0, 0.48, 0.17) * BLOCKLIGHT_STRENGTH;

    vec3 irr = (skyIrr + bounce) * ao
             + blockCol * bl * 4.0 * mix(1.0, ao, 0.5)
             + vec3(MIN_LIGHT) * (1.0 + nightVision * 30.0) * ao;

    vec3 col = direct + spc + diffuseCol / PI * irr;
    // rough specular ambient (smooth surfaces get real reflections in composite)
    if (m.smoothness < 0.45) col += F_Schlick(max(dot(N, V), 0.0), m.f0) * skyIrr / PI * ao * 0.5;
    col += albedo * m.emission * EMISSION_STRENGTH;

    outColor = vec4(col, 1.0);
}
