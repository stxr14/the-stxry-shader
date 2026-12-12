#ifndef STXRY_TAA
#define STXRY_TAA

const vec2 HALTON[8] = vec2[8](
    vec2(0.5, 0.333333), vec2(0.25, 0.666667), vec2(0.75, 0.111111), vec2(0.125, 0.444444),
    vec2(0.625, 0.777778), vec2(0.375, 0.222222), vec2(0.875, 0.555556), vec2(0.0625, 0.888889)
);

// sub-pixel jitter in NDC units (+-half a pixel)
vec2 taaJitter() {
    return (HALTON[frameCounter & 7] * 2.0 - 1.0) / vec2(viewWidth, viewHeight);
}

#endif
