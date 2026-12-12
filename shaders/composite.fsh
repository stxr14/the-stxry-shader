#version 330 compatibility
// =====================================================================
//  COMPOSITE: water (refraction, absorption, scattering, Snell's window),
//  glass, screen-space reflections, rough reflections, rain-wet surfaces,
//  aerial perspective fog, underwater fog and volumetric light shafts.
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
#if defined VOLUMETRIC_CLOUDS && defined REFLECT_CLOUDS
#define CLOUD_PANO_READ
#endif
#include "/lib/cloudpano.glsl"
#include "/lib/shadow_distort.glsl"
#include "/lib/water.glsl"

uniform sampler2D colortex0;
uniform sampler2D colortex1;
uniform sampler2D colortex2;
uniform sampler2D colortex5;
uniform sampler2D colortex6;
uniform sampler2D depthtex0;
uniform sampler2D depthtex1;
uniform sampler2D shadowtex0;
uniform sampler2D shadowtex1;
uniform sampler2D shadowcolor0;
#include "/lib/shadows.glsl"

/*
const int colortex0Format = RGBA16F;
const int colortex1Format = RGBA16;
const int colortex2Format = RGBA8;
const int colortex3Format = RGBA16F;
const int colortex4Format = RGBA16F;
const int colortex5Format = RGBA16F;
const int colortex6Format = RGBA16;
const int colortex7Format = RGBA16F;
const int colortex8Format = RGBA16F;
const int colortex9Format = RGBA16F;
const int colortex10Format = R16F;
const int colortex11Format = RGBA16F;
const vec4 colortex9ClearColor = vec4(0.0, 0.0, 0.0, 1.0);
const bool colortex3Clear = false;
const bool colortex7Clear = false;
const vec4 colortex0ClearColor = vec4(0.0, 0.0, 0.0, 0.0);
const vec4 colortex1ClearColor = vec4(0.0, 0.0, 0.0, 0.0);
const vec4 colortex2ClearColor = vec4(0.0, 0.0, 0.0, 0.0);
const vec4 colortex5ClearColor = vec4(0.0, 0.0, 0.0, 0.0);
const vec4 colortex6ClearColor = vec4(0.0, 0.0, 0.0, 0.0);
const int shadowcolor0Format = RGBA8;
const int shadowcolor1Format = RGBA8;
*/

in vec2 texcoord;
flat in vec3 sunColor;
flat in vec3 moonColor;
flat in vec3 lightColor;
flat in vec3 skyAmbient;

/* RENDERTARGETS: 0 */
layout(location = 0) out vec4 outColor;

vec3 skyInDir(vec3 rdW, float dither, bool withClouds) {
    if (hasCeiling) return srgbToLinear(fogColor) * 0.2;
    vec3 c = skyLUT(rdW);
#if defined VOLUMETRIC_CLOUDS && defined REFLECT_CLOUDS
    if (withClouds) {
        vec4 cl = cloudPano(rdW); // precomputed in deferred3
        c = c * cl.a + cl.rgb;
    }
#endif
    return c;
}

// screen-space ray march with binary-search refinement
vec4 ssr(vec3 vp, vec3 dir, float dither) {
    float stepLen = max(0.08, -vp.z * 0.025);
    vec3 stepV = dir * stepLen;
    vec3 pos = vp + stepV * dither;
    for (int i = 0; i < SSR_STEPS; i++) {
        pos += stepV;
        if (pos.z > -0.05) return vec4(0.0);
        vec3 ss = viewToScreen(pos);
        if (ss.x < 0.0 || ss.x > 1.0 || ss.y < 0.0 || ss.y > 1.0) return vec4(0.0);
        float sz = depthToViewZ(texture(depthtex1, ss.xy).r);
        float diff = sz - pos.z;
        if (diff > 0.0 && diff < length(stepV) * 2.5 + 0.2) {
            vec3 lo = pos - stepV;
            vec3 hi = pos;
            for (int j = 0; j < SSR_REFINE; j++) {
                vec3 mid = 0.5 * (lo + hi);
                vec3 ms = viewToScreen(mid);
                float mz = depthToViewZ(texture(depthtex1, ms.xy).r);
                if (mz - mid.z > 0.0) hi = mid; else lo = mid;
            }
            ss = viewToScreen(hi);
            if (texture(depthtex1, ss.xy).r >= 1.0) return vec4(0.0);
            vec2 e = smoothstep(vec2(0.0), vec2(0.06), ss.xy) * (1.0 - smoothstep(vec2(0.94), vec2(1.0), ss.xy));
            return vec4(texture(colortex0, ss.xy).rgb, e.x * e.y);
        }
        stepV *= 1.12;
    }
    return vec4(0.0);
}

vec3 traceReflection(vec3 vp, vec3 R, float skyLm, float dither, bool withClouds) {
    vec4 h = ssr(vp, R, dither);
    vec3 Rw = mat3(gbufferModelViewInverse) * R;
    vec3 sky = skyInDir(Rw, dither, withClouds) * smoothstep(0.05, 0.8, skyLm) + vec3(MIN_LIGHT * 0.3);
    return mix(sky, h.rgb, h.a);
}

// God rays: sunlight scattered by hazy air, ray-marched against the shadow map
// and the cloud shadow map. Samples are packed near the camera (quadratic
// spacing) where shafts are large on screen, and dithered per frame so TAA
// resolves them into smooth, noise-free beams.
vec3 volumetricLight(vec3 endPP, float dither, bool water, out float transmit) {
    vec3 lW = lightDirWorld();
    float len = length(endPP);
    float maxD = min(len, water ? 48.0 : max(shadowDistance, 192.0));
    vec3 dir = endPP / max(len, 1e-4);
    float mu = dot(dir, lW);
    float invN = 1.0 / float(VL_STEPS);

    vec3 sW = sunDirWorld();
    float golden = 1.0 + 3.0 * exp(-abs(sW.y) * 10.0); // thicker, glowing air near the horizon
    float dens = VL_DENSITY * (1.0 + rainStrength * 5.0) * golden;
    vec3 drift = vec3(frameTimeCounter * 0.8, frameTimeCounter * 0.05, frameTimeCounter * 0.35);

    vec3 sum = vec3(0.0);
    float od = 0.0;
    for (int i = 0; i < VL_STEPS; i++) {
        float x = (float(i) + dither) * invN;
        float t = maxD * x * x;
        float dt = maxD * 2.0 * x * invN;
        vec3 p = dir * t;
        vec3 sp = distortShadow(shadowClip(p)) * 0.5 + 0.5;
        vec3 vis = shadowInBounds(sp) ? shadowTap(sp.xy, sp.z) : vec3(1.0);
        float d = 1.0;
        if (water) {
            vis *= exp(-WATER_EXT * t);
        } else {
            vec3 wp = p + cameraPosition;
            d = exp(-max(wp.y - 63.0, 0.0) / 110.0);
            d *= 0.5 + noise3((wp + drift) * 0.03); // slow drifting banks of haze
#if defined VOLUMETRIC_CLOUDS && defined CLOUD_SHADOWS
            vis *= cloudShadow(wp, lW);             // giant shafts falling from the clouds
#endif
            vis *= exp(-dens * 0.5 * od);
            od += d * dt;
        }
        sum += vis * (d * dt);
    }
    transmit = water ? 1.0 : exp(-dens * 0.5 * od);
    if (water) return sum * lightColor * phaseHG(mu, 0.6) * WATER_SCATTER * VL_STRENGTH * 6.0;

    // strong forward glow around the sun + a broad lobe so the beams show in every direction
    float phase = 0.6 * phaseCS(mu, 0.72) + 0.4 * phaseHG(mu, 0.25);
    float eyeSky = float(eyeBrightnessSmooth.y) / 240.0;
    return sum * lightColor * phase * dens * VL_STRENGTH * (0.45 + 0.55 * eyeSky);
}

void main() {
    vec2 uv = texcoord;
    float d0 = texture(depthtex0, uv).r;
    float d1 = texture(depthtex1, uv).r;
    vec3 vp0 = screenToView(vec3(uv, d0));
    vec3 vp1 = screenToView(vec3(uv, d1));
    vec3 rdV = normalize(vp0);
    vec3 rdW = normalize(mat3(gbufferModelViewInverse) * rdV);
    float dither = ignT(gl_FragCoord.xy, frameCounter);
    vec3 lV = normalize(shadowLightPosition);
    bool underwater = isEyeInWater == 1;

    vec3 color = texture(colortex0, uv).rgb;
    vec4 t6 = texture(colortex6, uv);
    int tmat = int(t6.a * 255.0 + 0.5);

    if (d0 < d1 && tmat > 0) {
        // ======================= water / glass =======================
        vec3 N = decodeNormal(t6.rg);
        bool water = tmat == 1;
        if (dot(N, rdV) > 0.0) N = -N;
        float eta = water ? (underwater ? 1.333 : 1.0 / 1.333) : 1.0 / 1.5;
        vec3 rf = refract(rdV, N, eta);
        bool tir = dot(rf, rf) < 0.01; // total internal reflection (Snell's window)

        vec3 surfShadow = shadowSimple(viewToPlayer(vp0), vec3(0.0, 1.0, 0.0));
        vec3 refr = vec3(0.0);
        if (!tir) {
            float thick = water ? clamp(distance(vp0, vp1), 0.0, 2.5) : 0.25;
            vec2 ruv = viewToScreen(vp0 + rf * thick).xy;
            if (ruv.x < 0.0 || ruv.x > 1.0 || ruv.y < 0.0 || ruv.y > 1.0 || texture(depthtex1, ruv).r <= d0) ruv = uv;
            refr = texture(colortex0, ruv).rgb;
            if (water && !underwater) {
                float rd1 = texture(depthtex1, ruv).r;
                vec3 rvp = screenToView(vec3(ruv, rd1));
                float wd = rd1 >= 1.0 ? 64.0 : distance(vp0, rvp);
                vec3 T = exp(-WATER_EXT * wd);
                vec3 inLight = lightColor * surfShadow * 0.35 + skyAmbient / PI * t6.b * t6.b;
                vec3 scat = inLight * WATER_SCATTER / WATER_EXT * (1.0 - T) * (0.25 / PI) * 4.0;
                refr = refr * T + scat;
            }
        }
        if (!water) {
            vec4 tc = texture(colortex5, uv);
            refr = refr * (1.0 - tc.a) + tc.rgb;
        }

        vec3 R = reflect(rdV, N);
        float NoV = saturate(dot(N, -rdV));
        float f0 = water ? 0.02 : 0.04;
        float F = tir ? 1.0 : f0 + (1.0 - f0) * pow5(1.0 - NoV);
        vec3 refl = traceReflection(vp0, R, underwater ? 0.0 : t6.b, dither, true);

        float dist0 = length(vp0);
        vec3 glint = vec3(0.0);
        if (!underwater) {
            // roughness grows with distance -> a real sun-glitter path instead of a pinpoint
            float ga = water ? clamp(0.0025 + dist0 * 0.0004, 0.0025, 0.06) : 0.01;
            glint = specGGX(N, -rdV, lV, ga, vec3(f0)) * lightColor * surfShadow;
        }
        color = mix(refr, refl, F) + glint;

        if (water && !underwater) {
            vec3 lW = lightDirWorld();
#ifdef WATER_CREST_GLOW
            // sunlight passing through thin wave crests (turquoise glow when facing a low sun)
            float slope = saturate(1.0 - dot(N, normalize(gbufferModelView[1].xyz)));
            vec2 hv = normalize(rdW.xz + vec2(1e-4, 0.0));
            vec2 hl = normalize(lW.xz + vec2(1e-4, 0.0));
            float back = pow(saturate(dot(hv, hl)), 3.0) * (1.0 - lW.y * 0.6);
            color += vec3(0.05, 0.45, 0.35) * lightColor * surfShadow * back * saturate(slope * 8.0) * (1.0 - F) * 0.06;
#endif
#ifdef WATER_FOAM
            // lacy foam where the water is thin against shores and walls
            float th = d1 >= 1.0 ? 100.0 : distance(vp0, vp1);
            float shore = 1.0 - smoothstep(0.0, 0.4, th);
            if (shore > 0.0) {
                vec3 wp = viewToPlayer(vp0) + cameraPosition;
                float t = frameTimeCounter;
                float n = noise2(wp.xz * 2.5 + vec2(t * 0.25, t * 0.1)) * 0.6
                        + noise2(wp.xz * 6.0 - vec2(t * 0.3, -t * 0.2)) * 0.4;
                float bands = 0.5 + 0.5 * sin(th * 25.0 - t * 2.5 + n * 4.0);
                float foam = smoothstep(0.45, 0.8, n * 0.7 + bands * 0.5 * shore + shore * 0.35) * shore;
                vec3 foamCol = 0.8 * (lightColor * surfShadow * max(lW.y, 0.0) + skyAmbient * t6.b * t6.b) / PI;
                color = mix(color, foamCol, foam * 0.85);
            }
#endif
        }
    } else if (d0 < 1.0) {
        // ==================== reflective opaque surfaces ====================
        vec4 spec = texture(colortex2, uv);
        vec4 c1 = texture(colortex1, uv);
        float sm = spec.r;
        int omat = int(c1.a * 255.0 + 0.5);
        if (sm > 0.45 && omat != 51 && omat != 52) {
            vec3 N = decodeNormal(c1.rg);
            float a = (1.0 - sm) * (1.0 - sm);
            vec3 H = N;
#ifdef ROUGH_REFLECTIONS
            H = sampleGGX(N, a, hash22(gl_FragCoord.xy + vec2(float(frameCounter & 1023) * 1.618, 0.0)));
#endif
            vec3 R = reflect(rdV, H);
            if (dot(R, N) < 0.0) R = reflect(rdV, N);
            float NoV = saturate(dot(N, -rdV));
            bool metal = spec.g * 255.0 >= 229.5;
            float f0 = metal ? 0.7 : max(spec.g, 0.02);
            float F = (f0 + (1.0 - f0) * pow5(1.0 - NoV)) * smoothstep(0.45, 0.7, sm);
            vec3 refl = traceReflection(vp0, R, unpack2x8(c1.b).y, dither, true);
            color = mix(color, refl, F);
        }
    }

    // ============================ fog ============================
    float dist = length(vp0);
    vec3 pp = viewToPlayer(vp0);
    if (underwater) {
        vec3 T = exp(-WATER_EXT * dist);
        float eyeSky = float(eyeBrightnessSmooth.y) / 240.0;
        vec3 amb = skyAmbient / PI * eyeSky * eyeSky + lightColor * 0.05 * eyeSky;
        color = color * T + amb * WATER_SCATTER / WATER_EXT * (1.0 - T) * 1.5;
#ifdef VOLUMETRIC_LIGHT
        float vlT;
        color += volumetricLight(pp, dither, true, vlT);
#endif
    } else if (isEyeInWater == 2) {
        color = mix(color, vec3(3.0, 0.7, 0.08), 1.0 - exp(-dist * 1.2));
    } else if (isEyeInWater == 3) {
        color = mix(color, vec3(0.55, 0.65, 0.8) * (skyAmbient + 0.05), 1.0 - exp(-dist * 0.9));
    } else {
        if (d0 < 1.0) {
            float eyeSky = float(eyeBrightnessSmooth.y) / 240.0;
            float hfall = exp(-max(pp.y + cameraPosition.y - 63.0, 0.0) / 400.0);
            float density = FOG_DENSITY * (0.00018 + rainStrength * 0.004) * hfall;
            float fogA = 1.0 - exp(-dist * density);
            vec3 fogC = skyInDir(rdW, dither, false);
            fogC = mix(srgbToLinear(fogColor) * 0.05, fogC, eyeSky * 0.9 + 0.1);
            color = mix(color, fogC, fogA);
            float border = smoothstep(far * 0.75, far, length(pp.xz));
            color = mix(color, fogC, border);
        }
#ifdef VOLUMETRIC_LIGHT
        vec3 endPP = d0 < 1.0 ? pp : rdW * max(shadowDistance, 192.0);
        float vlT;
        vec3 vl = volumetricLight(endPP, dither, false, vlT);
        if (d0 < 1.0) color *= vlT; // distant terrain sinks into the glowing haze
        color += vl;
#endif
    }
    color *= 1.0 - blindness * saturate(dist / 6.0);

    outColor = vec4(max(color, vec3(0.0)), 1.0);
}
