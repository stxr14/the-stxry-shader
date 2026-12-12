#ifndef STXRY_CLOUDS
#define STXRY_CLOUDS
// Full-resolution ray-marched volumetric cumulus with light marching,
// multiple-scattering octaves and dual-lobe phase. Very expensive. On purpose.

const float CLOUD_SHADOW_RANGE = 2048.0;

float cloudDensity(vec3 wp, int oct) {
    float h = (wp.y - CLOUD_HEIGHT) / CLOUD_THICKNESS;
    if (h < 0.0 || h > 1.0) return 0.0;
    vec3 wind = vec3(1.0, 0.0, 0.35) * frameTimeCounter * CLOUD_SPEED * 6.0;
    vec3 p = wp + wind;
    float cov = noise2(p.xz * 0.00022) * 0.65 + noise2(p.xz * 0.0007 + 31.0) * 0.35;
    float coverage = clamp(CLOUD_COVERAGE + rainStrength * 0.35 + (cov - 0.5) * 0.9, 0.0, 1.0);
    float grad = smoothstep(0.0, 0.08, h) * (1.0 - smoothstep(0.3 + coverage * 0.4, 1.0, h));
    if (grad <= 0.0) return 0.0;
    float th = 1.0 - coverage;

    // fbm with early-out: after 2 octaves, bail if even generous remaining
    // octaves couldn't push the shape over the coverage threshold (empty air)
    vec3 q = p * 0.0014 + vec3(0.0, -frameTimeCounter * 0.002, 0.0);
    float n = 1.0 - exp2(-float(oct));
    float s = 0.0, a = 0.5;
    for (int i = 0; i < oct; i++) {
        s += a * noise3(q);
        q = q * 2.03 + vec3(13.1, 7.7, 3.3);
        a *= 0.5;
        if (i == 1 && (s + (n - 0.75) * 0.85) / n < th) return 0.0;
    }
    float d = (s / n - th) * grad;
    return saturate(d * 4.0) * CLOUD_DENSITY;
}

const float CLOUD_SIGMA = 0.035;

// returns (in-scattered light, transmittance)
vec4 renderClouds(vec3 rd, vec3 lightW, vec3 lightCol, vec3 skyAmb, float dither, int steps, int lsteps, int oct) {
    vec3 ro = cameraPosition;
    float bot = CLOUD_HEIGHT;
    float top = CLOUD_HEIGHT + CLOUD_THICKNESS;
    float t0, t1;
    if (ro.y < bot) {
        if (rd.y <= 0.0) return vec4(0.0, 0.0, 0.0, 1.0);
        t0 = (bot - ro.y) / rd.y;
        t1 = (top - ro.y) / rd.y;
    } else if (ro.y > top) {
        if (rd.y >= 0.0) return vec4(0.0, 0.0, 0.0, 1.0);
        t0 = (top - ro.y) / rd.y;
        t1 = (bot - ro.y) / rd.y;
    } else {
        t0 = 0.0;
        t1 = rd.y > 0.0 ? (top - ro.y) / rd.y : (rd.y < 0.0 ? (bot - ro.y) / rd.y : 8000.0);
    }
    if (t0 > 60000.0) return vec4(0.0, 0.0, 0.0, 1.0);
    t1 = min(t1, t0 + 9000.0);

    float dt = (t1 - t0) / float(steps);
    float mu = dot(rd, lightW);
    float lStep = CLOUD_THICKNESS * 0.5 / float(lsteps);
    int lOct = max(oct - 2, 2);

    vec3 S = vec3(0.0);
    float T = 1.0;
    for (int i = 0; i < steps; i++) {
        float t = t0 + dt * (float(i) + dither);
        vec3 p = ro + rd * t;
        float d = cloudDensity(p, oct);
        if (d < 0.002) continue;
        float sigma = d * CLOUD_SIGMA;

        float od = 0.0;
        for (int j = 0; j < lsteps; j++) {
            od += cloudDensity(p + lightW * (lStep * (float(j) + 0.5)), lOct);
        }
        od *= lStep * CLOUD_SIGMA;

        // multiple scattering approximation (Wrenninge octaves)
        float ms = 0.0;
        float a = 1.0, b = 1.0, c = 1.0;
        for (int k = 0; k < 3; k++) {
            ms += a * exp(-od * b) * mix(phaseHG(mu, 0.8 * c), phaseHG(mu, -0.25 * c), 0.25);
            a *= 0.5; b *= 0.4; c *= 0.5;
        }
        float hN = saturate((p.y - bot) / CLOUD_THICKNESS);
        vec3 lum = lightCol * ms * 3.0 + skyAmb / PI * (0.35 + 0.65 * hN);

        float Ts = exp(-sigma * dt);
        S += T * lum * (1.0 - Ts);
        T *= Ts;
        if (T < 0.01) break;
    }

    float fade = exp(-t0 * 0.000035) * smoothstep(0.0, 0.04, abs(rd.y));
    S *= fade;
    T = mix(1.0, T, fade);
    return vec4(S, T);
}

#endif
