#ifndef STXRY_ATMOSPHERE
#define STXRY_ATMOSPHERE
// Physically based single-scattering atmosphere (Rayleigh + Mie + ozone),
// ray marched per pixel against a real-size planet. 1 block = 1 meter.

const float ATM_RG = 6371e3;
const float ATM_RA = 6471e3;
const vec3 ATM_BR = vec3(5.802e-6, 13.558e-6, 33.1e-6);
const vec3 ATM_BM = vec3(3.996e-6);
const vec3 ATM_BME = vec3(4.44e-6);
const vec3 ATM_BO = vec3(0.650e-6, 1.881e-6, 0.085e-6);
const vec3 MOON_TINT = vec3(0.55, 0.7, 1.0);

vec2 raySphere(vec3 ro, vec3 rd, float r) {
    float b = dot(ro, rd);
    float c = dot(ro, ro) - r * r;
    float d = b * b - c;
    if (d < 0.0) return vec2(-1.0);
    d = sqrt(d);
    return vec2(-b - d, -b + d);
}

vec3 atmDensity(float h) {
    return vec3(exp(-h / 8000.0), exp(-h / 1200.0), max(0.0, 1.0 - abs(h - 25000.0) / 15000.0));
}
vec3 atmExt(vec3 od) {
    return exp(-(ATM_BR * od.x + ATM_BME * od.y + ATM_BO * od.z));
}

// soft planet shadow (avoids a hard pop at sunset)
float planetShadow(vec3 p, vec3 dir) {
    float r = length(p);
    float muH = -sqrt(max(0.0, 1.0 - (ATM_RG * ATM_RG) / (r * r)));
    float mu = dot(p / r, dir);
    return smoothstep(muH - 0.004, muH + 0.004, mu);
}

vec3 atmLightOD(vec3 p, vec3 dir, int steps) {
    float t = max(raySphere(p, dir, ATM_RA).y, 0.0);
    float ds = t / float(steps);
    vec3 od = vec3(0.0);
    for (int i = 0; i < steps; i++) {
        vec3 q = p + dir * (ds * (float(i) + 0.5));
        od += atmDensity(length(q) - ATM_RG);
    }
    return od * ds;
}

vec3 atmTransmittance(float altitude, vec3 dir, int steps) {
    vec3 p = vec3(0.0, ATM_RG + altitude, 0.0);
    return atmExt(atmLightOD(p, dir, steps)) * planetShadow(p, dir);
}

// Full sky radiance in direction rd (world space). Sun and moon both scatter.
vec3 atmScatter(vec3 rd, vec3 sunDir, float altitude, int steps, int lsteps, out vec3 transmittance) {
    vec3 ro = vec3(0.0, ATM_RG + altitude, 0.0);
    float below = rd.y;
    vec3 r = rd;
    if (r.y < 0.0) { r.y = 0.0; r = normalize(r + vec3(1e-5, 0.0, 0.0)); }

    float tEnd = raySphere(ro, r, ATM_RA).y;
    vec3 moonDir = -sunDir;
    float muS = dot(r, sunDir);
    float muM = -muS;
    bool doSun = sunDir.y > -0.25;
    bool doMoon = moonDir.y > -0.25;

    vec3 sumRS = vec3(0.0), sumMS = vec3(0.0), sumRM = vec3(0.0), sumMM = vec3(0.0);
    vec3 od = vec3(0.0);
    float invN = 1.0 / float(steps);
    for (int i = 0; i < steps; i++) {
        // quadratic step distribution: dense near the viewer where air is thick
        float x0 = float(i) * invN;
        float x1 = float(i + 1) * invN;
        float t0 = tEnd * x0 * x0;
        float t1 = tEnd * x1 * x1;
        float dt = t1 - t0;
        vec3 p = ro + r * (0.5 * (t0 + t1));
        vec3 dens = atmDensity(length(p) - ATM_RG) * dt;
        vec3 odMid = od + 0.5 * dens;
        od += dens;
        if (doSun) {
            vec3 Ts = atmExt(odMid + atmLightOD(p, sunDir, lsteps)) * planetShadow(p, sunDir);
            sumRS += dens.x * Ts;
            sumMS += dens.y * Ts;
        }
        if (doMoon) {
            vec3 Tm = atmExt(odMid + atmLightOD(p, moonDir, lsteps)) * planetShadow(p, moonDir);
            sumRM += dens.x * Tm;
            sumMM += dens.y * Tm;
        }
    }
    transmittance = atmExt(od);

    vec3 sun = SUN_INTENSITY * (sumRS * ATM_BR * phaseRayleigh(muS) + sumMS * ATM_BM * phaseCS(muS, 0.76));
    vec3 moon = MOON_INTENSITY * MOON_TINT * (sumRM * ATM_BR * phaseRayleigh(muM) + sumMM * ATM_BM * phaseCS(muM, 0.76));
    // cheap isotropic multiple-scattering term so the sky isn't too dark/saturated
    vec3 ms = (sumRS * ATM_BR + sumMS * ATM_BM) * SUN_INTENSITY * 0.02
            + (sumRM * ATM_BR + sumMM * ATM_BM) * MOON_INTENSITY * MOON_TINT * 0.02;

    vec3 col = sun + moon + ms + vec3(0.00012, 0.00016, 0.00032); // airglow
    if (below < 0.0) col *= mix(1.0, 0.2, saturate(-below / 0.4));
    return col;
}

#endif
