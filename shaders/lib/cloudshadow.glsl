#ifndef STXRY_CLOUDSHADOW
#define STXRY_CLOUDSHADOW
// Lookup into the cloud shadow map built by deferred1.fsh. needs: uniforms, clouds

#if defined VOLUMETRIC_CLOUDS && defined CLOUD_SHADOWS
uniform sampler2D colortex10;
#endif

float cloudShadow(vec3 worldPos, vec3 lightW) {
#if defined VOLUMETRIC_CLOUDS && defined CLOUD_SHADOWS
    if (lightW.y < 0.02 || hasCeiling) return 1.0;
    float mid = CLOUD_HEIGHT + CLOUD_THICKNESS * 0.35;
    vec3 p = worldPos + lightW * ((mid - worldPos.y) / lightW.y);
    vec2 uv = (p.xz - cameraPosition.xz) / CLOUD_SHADOW_RANGE + 0.5;
    if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) return 1.0;
    return texture(colortex10, uv).r;
#else
    return 1.0;
#endif
}

#endif
