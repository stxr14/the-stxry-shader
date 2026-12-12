#ifndef STXRY_SHADOW_DISTORT
#define STXRY_SHADOW_DISTORT

float shadowDistortFactor(vec2 p) { return length(p) * SHADOW_DISTORT + (1.0 - SHADOW_DISTORT); }
vec3 distortShadow(vec3 p) {
    float f = shadowDistortFactor(p.xy);
    return vec3(p.xy / f, p.z * 0.2);
}

#endif
