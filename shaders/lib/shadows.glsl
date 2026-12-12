#ifndef STXRY_SHADOWS
#define STXRY_SHADOWS
// needs: uniforms, common, shadow_distort, and samplers shadowtex0, shadowtex1, shadowcolor0

vec3 shadowClip(vec3 playerPos) {
    vec3 sv = (shadowModelView * vec4(playerPos, 1.0)).xyz;
    return (shadowProjection * vec4(sv, 1.0)).xyz;
}

// shadow-map coordinate with resolution-aware normal offset bias
vec3 shadowScreenBiased(vec3 playerPos, vec3 offsetDir, out float distortF) {
    vec3 c = shadowClip(playerPos);
    distortF = shadowDistortFactor(c.xy);
    float texelWorld = distortF * 2.0 * shadowDistance / float(shadowMapResolution);
    playerPos += offsetDir * (texelWorld * 2.0 + 0.008);
    c = shadowClip(playerPos);
    distortF = shadowDistortFactor(c.xy);
    vec3 sp = distortShadow(c) * 0.5 + 0.5;
    sp.z -= 0.00002;
    return sp;
}

bool shadowInBounds(vec3 sp) {
    return sp.x > 0.0 && sp.x < 1.0 && sp.y > 0.0 && sp.y < 1.0 && sp.z < 1.0;
}

// one filtered tap: opaque visibility, tinted by stained glass when COLORED_SHADOWS is on
vec3 shadowTap(vec2 uv, float z) {
    float o = step(z, texture(shadowtex1, uv).r);
#ifdef COLORED_SHADOWS
    if (o > 0.5 && texture(shadowtex0, uv).r < z) {
        vec4 c = texture(shadowcolor0, uv);
        return mix(vec3(1.0), c.rgb * c.rgb, c.a) * (1.0 - c.a * 0.35);
    }
#endif
    return vec3(o);
}

// Percentage-closer soft shadows: blocker search -> physically sized penumbra -> big filter
vec3 shadowPCSS(vec3 sp, float distortF, float dither, int samples) {
    if (!shadowInBounds(sp)) return vec3(1.0);
    float uvPerBlock = shadowProjection[0][0] * 0.5 / distortF;
    float searchR = SUN_SIZE * 0.35 * uvPerBlock;
    float blk = 0.0, cnt = 0.0;
    for (int i = 0; i < BLOCKER_SAMPLES; i++) {
        vec2 o = vogel(i, BLOCKER_SAMPLES, dither * TAU) * searchR;
        float d = texture(shadowtex0, sp.xy + o).r;
        if (d < sp.z) { blk += d; cnt += 1.0; }
    }
    if (cnt < 0.5) return vec3(1.0);
    // every search tap blocked and the center is behind opaque geometry: deep umbra
    if (cnt > float(BLOCKER_SAMPLES) - 0.5 && texture(shadowtex1, sp.xy).r < sp.z) return vec3(0.0);
    blk /= cnt;

    float depthScale = 0.1 * abs(shadowProjection[2][2]); // shadow depth units per block
    float dz = (sp.z - blk) / depthScale;
    float pen = dz * 0.0093 * SUN_SIZE * uvPerBlock;
    float texel = 1.0 / float(shadowMapResolution);
    float r = clamp(pen, texel * 1.2, searchR);

    // spend samples only where the penumbra is wide enough to need them
    int n = int(clamp(r / texel * 3.0, 12.0, float(samples)));
    vec3 sum = vec3(0.0);
    for (int i = 0; i < samples; i++) {
        if (i >= n) break;
        vec2 o = vogel(i, n, dither * TAU + 1.3) * r;
        sum += shadowTap(sp.xy + o, sp.z);
    }
    return sum / float(n);
}

vec3 shadowSimple(vec3 playerPos, vec3 offsetDir) {
    float f;
    vec3 sp = shadowScreenBiased(playerPos, offsetDir, f);
    if (!shadowInBounds(sp)) return vec3(1.0);
    return shadowTap(sp.xy, sp.z);
}

#endif
