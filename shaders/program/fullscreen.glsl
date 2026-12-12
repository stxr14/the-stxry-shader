// Fullscreen-quad vertex shader shared by deferred / composite / final.
// With LIGHT_COLORS it fetches sun, moon, shadow-light and sky-ambient colors
// from the sky LUT row written by deferred.fsh.
#include "/lib/settings.glsl"
#include "/lib/common.glsl"
#include "/lib/uniforms.glsl"
#ifdef LIGHT_COLORS
#include "/lib/skylut.glsl"
#endif

out vec2 texcoord;
#ifdef LIGHT_COLORS
flat out vec3 sunColor;
flat out vec3 moonColor;
flat out vec3 lightColor;
flat out vec3 skyAmbient;
#endif

void main() {
    gl_Position = ftransform();
    texcoord = gl_MultiTexCoord0.xy;
#ifdef LIGHT_COLORS
    readLightColors(sunColor, moonColor, lightColor, skyAmbient);
#endif
}
