#ifndef STXRY_TRANSFORMS
#define STXRY_TRANSFORMS

vec3 screenToView(vec3 s) {
    vec4 v = gbufferProjectionInverse * vec4(s * 2.0 - 1.0, 1.0);
    return v.xyz / v.w;
}
vec3 viewToScreen(vec3 v) {
    vec4 c = gbufferProjection * vec4(v, 1.0);
    return c.xyz / c.w * 0.5 + 0.5;
}
vec3 viewToPlayer(vec3 v) { return mat3(gbufferModelViewInverse) * v + gbufferModelViewInverse[3].xyz; }
vec3 playerToView(vec3 p) { return mat3(gbufferModelView) * p + gbufferModelView[3].xyz; }

// view-space z (negative in front of the camera) from a depth buffer value
float depthToViewZ(float d) {
    float z = d * 2.0 - 1.0;
    return (gbufferProjectionInverse[2][2] * z + gbufferProjectionInverse[3][2]) /
           (gbufferProjectionInverse[2][3] * z + gbufferProjectionInverse[3][3]);
}

#endif
