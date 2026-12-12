#ifndef STXRY_UNIFORMS
#define STXRY_UNIFORMS

uniform mat4 gbufferModelView;
uniform mat4 gbufferModelViewInverse;
uniform mat4 gbufferProjection;
uniform mat4 gbufferProjectionInverse;
uniform mat4 gbufferPreviousModelView;
uniform mat4 gbufferPreviousProjection;
uniform mat4 shadowModelView;
uniform mat4 shadowModelViewInverse;
uniform mat4 shadowProjection;

uniform vec3 cameraPosition;
uniform vec3 previousCameraPosition;
uniform vec3 sunPosition;
uniform vec3 moonPosition;
uniform vec3 shadowLightPosition;
uniform vec3 fogColor;

uniform float frameTimeCounter;
uniform float frameTime;
uniform int frameCounter;
uniform float viewWidth;
uniform float viewHeight;
uniform float near;
uniform float far;
uniform float rainStrength;
uniform float wetness;
uniform float nightVision;
uniform float blindness;
uniform float centerDepthSmooth;
uniform int isEyeInWater;
uniform int heldBlockLightValue;
uniform int heldBlockLightValue2;
uniform int worldTime;
uniform ivec2 eyeBrightnessSmooth;
uniform bool hasCeiling; // Iris dimension uniform (false when unsupported -> overworld path)

// the game's own shadow camera, needed by the shadow pass to undo gl_ModelViewMatrix
mat4 realShadowModelViewInverse() { return shadowModelViewInverse; }

#ifdef LOCK_SUNSET
// ---------------------------------------------------------------------
//  Sunset Lock: a fixed golden-hour sun low in the west. Every use of the
//  sun / shadow-light position and of the shadow matrices below this point
//  is redirected here, so sky, clouds, shadows, god rays and water all agree.
// ---------------------------------------------------------------------
vec3 lockedSunWorld() {
    float el = radians(SUNSET_ELEVATION);
    float az = radians(SUNSET_AZIMUTH);
    return normalize(vec3(-cos(el) * cos(az), sin(el), cos(el) * sin(az)));
}
void lockedShadowBasis(out vec3 x, out vec3 y, out vec3 z, out vec2 snapOff) {
    z = lockedSunWorld();
    x = normalize(cross(vec3(0.0, 1.0, 0.0), z));
    y = cross(z, x);
    // keep the shadow texel grid fixed in the world so edges don't crawl while walking
    vec2 o = vec2(dot(x, cameraPosition), dot(y, cameraPosition));
    snapOff = o - 2.0 * floor(o * 0.5);
}
mat4 lockedShadowView() {
    vec3 x, y, z; vec2 s;
    lockedShadowBasis(x, y, z, s);
    return mat4(vec4(x.x, y.x, z.x, 0.0), vec4(x.y, y.y, z.y, 0.0),
                vec4(x.z, y.z, z.z, 0.0), vec4(s, 0.0, 1.0));
}
mat4 lockedShadowViewInverse() {
    vec3 x, y, z; vec2 s;
    lockedShadowBasis(x, y, z, s);
    return mat4(vec4(x, 0.0), vec4(y, 0.0), vec4(z, 0.0), vec4(-(x * s.x + y * s.y), 1.0));
}
mat4 lockedShadowProjection() {
    float k = 1.0 / shadowDistance;
    return mat4(vec4(k, 0.0, 0.0, 0.0), vec4(0.0, k, 0.0, 0.0),
                vec4(0.0, 0.0, -2.0 / 256.0, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
}
#define sunPosition (mat3(gbufferModelView) * lockedSunWorld() * 100.0)
#define moonPosition (-sunPosition)
#define shadowLightPosition sunPosition
#define shadowModelView lockedShadowView()
#define shadowModelViewInverse lockedShadowViewInverse()
#define shadowProjection lockedShadowProjection()
#endif

#endif
