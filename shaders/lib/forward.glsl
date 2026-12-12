#ifndef STXRY_FORWARD
#define STXRY_FORWARD
// Forward lighting for things drawn after the deferred pass (glass, particles, rain).
// needs: uniforms, common, lightcolors, shadows (+ shadow samplers)

vec3 forwardShade(vec3 albedo, vec3 playerPos, vec3 Nw, vec2 lm, vec3 lightCol, vec3 skyAmb, bool hasNormal) {
    vec3 lW = lightDirWorld();
    float NoL = hasNormal ? max(dot(Nw, lW), 0.0) : 0.6;
    vec3 sh = vec3(0.0);
    if (NoL > 0.0) sh = shadowSimple(playerPos, hasNormal ? Nw : lW);
    sh *= smoothstep(0.0, 0.12, lm.y);
    float bl = pow(lm.x, 5.0) * 2.5 + pow(lm.x, 1.5) * 0.04;
    vec3 irr = skyAmb * pow(lm.y, 2.5)
             + vec3(1.0, 0.48, 0.17) * BLOCKLIGHT_STRENGTH * bl * 4.0
             + vec3(MIN_LIGHT) * (1.0 + nightVision * 30.0);
    return albedo / PI * (lightCol * NoL * sh + irr);
}

#endif
