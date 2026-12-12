#ifndef STXRY_WATER
#define STXRY_WATER
// needs: uniforms, common

const vec3 WATER_ABSORB = vec3(0.32, 0.075, 0.05);
const vec3 WATER_SCATTER = vec3(0.006, 0.016, 0.02);
const vec3 WATER_EXT = vec3(0.326, 0.091, 0.07);

// Sum of sharp-crested directional waves with domain drag. Returns ~0..1
float waterHeight(vec2 p, int octaves) {
    float t = frameTimeCounter * WATER_WAVE_SPEED;
    float h = 0.0, w = 0.0;
    float amp = 1.0, freq = 0.35, ang = 0.4;
    for (int i = 0; i < octaves; i++) {
        vec2 d = vec2(cos(ang), sin(ang));
        float x = dot(d, p) * freq + t * sqrt(9.81 * freq) * 0.6;
        float wave = exp(sin(x) - 1.0);
        float dw = wave * cos(x);
        p -= d * dw * amp * 0.06;
        h += wave * amp;
        w += amp;
        amp *= 0.78;
        freq *= 1.21;
        ang += 2.39996;
    }
    return h / w;
}

// Long rolling ocean swell (40 / 29 / 21 block wavelengths) that physically moves the surface.
// x = normalized height 0..1, yz = its slope d/dx, d/dz (multiply both by SWELL_AMP).
const float SWELL_AMP = 0.75;
const float CHOP_AMP = 0.2;
vec3 waterSwell(vec2 p) {
    float t = frameTimeCounter * WATER_WAVE_SPEED;
    vec3 r = vec3(0.0);
    float w = 0.0, amp = 1.0, freq = 0.157, ang = 0.9;
    for (int i = 0; i < 3; i++) {
        vec2 d = vec2(cos(ang), sin(ang));
        float x = dot(d, p) * freq + t * sqrt(9.81 * freq) * 0.6;
        float wave = exp(sin(x) - 1.0);
        r.x += wave * amp;
        r.yz += d * (wave * cos(x) * freq * amp);
        w += amp;
        amp *= 0.62; freq *= 1.37; ang += 0.55;
    }
    return r / w;
}
// Bigger waves out in the open, calmer in covered / indoor water
float waveCalm(float skyLm) { return mix(0.3, 1.0, smoothstep(0.5, 1.0, skyLm)); }

// Analytic slope of the same wave sum: one pass instead of three height evaluations
vec3 waterNormal(vec2 p, int octaves, float strength) {
    float t = frameTimeCounter * WATER_WAVE_SPEED;
    vec2 g = vec2(0.0);
    float w = 0.0;
    float amp = 1.0, freq = 0.35, ang = 0.4;
    for (int i = 0; i < octaves; i++) {
        vec2 d = vec2(cos(ang), sin(ang));
        float x = dot(d, p) * freq + t * sqrt(9.81 * freq) * 0.6;
        float wave = exp(sin(x) - 1.0);
        float dw = wave * cos(x);
        g += d * (dw * freq * amp);
        p -= d * dw * amp * 0.06;
        w += amp;
        amp *= 0.78;
        freq *= 1.21;
        ang += 2.39996;
    }
    float H = 0.55 * WATER_WAVE_HEIGHT * strength / w;
    return normalize(vec3(-g.x * H, 1.0, -g.y * H));
}

// Fine wind-driven capillary ripples that break up the regularity of the wave sum.
float capillaryHeight(vec2 p, float t) {
    return noise2(p * 3.0 + vec2(t * 0.35, t * 0.2)) * 0.6
         + noise2(p * 7.0 + vec2(-t * 0.25, t * 0.4)) * 0.4;
}
vec2 capillarySlope(vec2 p) {
    const float e = 0.04;
    float t = frameTimeCounter * WATER_WAVE_SPEED;
    float h0 = capillaryHeight(p, t);
    return vec2(capillaryHeight(p + vec2(e, 0.0), t) - h0, capillaryHeight(p + vec2(0.0, e), t) - h0) / e;
}

// Expanding rings from raindrops (two staggered layers of random drop sites).
vec2 rainRipples(vec2 p) {
    float t = frameTimeCounter;
    vec2 g = vec2(0.0);
    for (int layer = 0; layer < 2; layer++) {
        vec2 q = p * (layer == 0 ? 2.2 : 3.1) + float(layer) * 17.3;
        vec2 cell = floor(q);
        for (int x = -1; x <= 1; x++) {
            for (int y = -1; y <= 1; y++) {
                vec2 c = cell + vec2(float(x), float(y));
                vec2 h = hash22(c + float(layer) * 31.7);
                float phase = fract(t * 0.8 + h.x);
                vec2 d = q - (c + 0.15 + 0.7 * hash22(c + 5.3));
                float r = length(d);
                float w = r - phase * 1.1;
                float env = exp(-w * w * 30.0) * (1.0 - phase) * (1.0 - phase);
                g += (r > 1e-3 ? d / r : vec2(0.0)) * sin(w * 25.0) * env;
            }
        }
    }
    return g;
}

// Caustics from actual refraction of the wave surface: ratio of the area of a
// tiny surface patch to the area of its refracted projection on the floor.
float waterCaustics(vec2 surfXZ, float depth, vec3 lightW) {
    vec3 L = -lightW;
    const float e = 0.12;
    vec3 n0 = waterNormal(surfXZ, 10, 1.0);
    vec3 n1 = waterNormal(surfXZ + vec2(e, 0.0), 10, 1.0);
    vec3 n2 = waterNormal(surfXZ + vec2(0.0, e), 10, 1.0);
    vec3 r0 = refract(L, n0, 0.75);
    vec3 r1 = refract(L, n1, 0.75);
    vec3 r2 = refract(L, n2, 0.75);
    vec2 p0 = surfXZ + r0.xz / max(-r0.y, 0.1) * depth;
    vec2 p1 = surfXZ + vec2(e, 0.0) + r1.xz / max(-r1.y, 0.1) * depth;
    vec2 p2 = surfXZ + vec2(0.0, e) + r2.xz / max(-r2.y, 0.1) * depth;
    vec2 a = p1 - p0;
    vec2 b = p2 - p0;
    float area = abs(a.x * b.y - a.y * b.x);
    return clamp(e * e / max(area, 1e-5), 0.0, 6.0);
}

#endif
