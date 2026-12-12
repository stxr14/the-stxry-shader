#ifndef STXRY_WAVING
#define STXRY_WAVING
// Wind animation for foliage. Offsets depend only on world position, so
// shared vertices between neighbouring quads stay welded together.

vec3 windWave(vec3 wp, float strength) {
    float t = frameTimeCounter * WAVE_SPEED;
    float gust = 0.55 + 0.45 * sin(t * 0.37 + wp.x * 0.031 + wp.z * 0.027);
    gust *= 0.8 + 0.2 * sin(t * 1.13 + wp.x * 0.11);
    vec3 o;
    o.x = sin(t * 1.9 + wp.x * 0.9 + wp.z * 0.4 + wp.y * 0.3) * 0.6 + sin(t * 3.7 + wp.z * 1.7 + wp.y) * 0.25;
    o.z = sin(t * 1.5 + wp.z * 0.8 - wp.x * 0.5 + wp.y * 0.2) * 0.5 + cos(t * 4.1 + wp.x * 1.9) * 0.2;
    o.y = sin(t * 2.3 + wp.x * 1.1 + wp.z * 1.3) * 0.15;
    return o * strength * gust * (1.0 + rainStrength * 1.5) * WAVE_STRENGTH;
}

// mat ids: 2 leaves, 3 small plants, 4 tall plant (lower), 5 tall plant (upper), 11 vines
vec3 wavingOffset(vec3 worldPos, int mat, bool isTop, float skyLight) {
    float s = smoothstep(0.2, 0.6, skyLight);
    if (s <= 0.0) return vec3(0.0);
    if (mat == 2) return windWave(worldPos, 0.06) * s;
    if (mat == 11) return windWave(worldPos, 0.05) * s;
    if (mat == 3 && isTop) return windWave(worldPos, 0.12) * s;
    if (mat == 4 && isTop) return windWave(worldPos, 0.08) * s;
    if (mat == 5) return windWave(worldPos, isTop ? 0.15 : 0.08) * s;
    return vec3(0.0);
}

#endif
