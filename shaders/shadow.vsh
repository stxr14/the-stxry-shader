#version 330 compatibility
#include "/lib/settings.glsl"
#include "/lib/common.glsl"
#include "/lib/uniforms.glsl"
#include "/lib/waving.glsl"
#include "/lib/shadow_distort.glsl"

in vec4 mc_Entity;
in vec4 mc_midTexCoord;

out vec2 texcoord;
out vec4 glcolor;
flat out int matId;

void main() {
    texcoord = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    glcolor = gl_Color;
    int id = int(mc_Entity.x + 0.5);
    matId = (id >= 10000 && id < 10100) ? id - 10000 : 0;

    // back to camera-relative world space, then into our shadow camera
    // (the game's one, or the locked-sunset one)
    vec3 pp = (realShadowModelViewInverse() * (gl_ModelViewMatrix * gl_Vertex)).xyz;
#ifdef WAVING_FOLIAGE
    if (matId >= 2 && matId <= 11) {
        vec2 lm = clamp((gl_TextureMatrix[1] * gl_MultiTexCoord1).xy * 33.05 / 32.0 - 1.05 / 32.0, 0.0, 1.0);
        pp += wavingOffset(pp + cameraPosition, matId, texcoord.y < mc_midTexCoord.y, lm.y);
    }
#endif
    gl_Position = shadowProjection * (shadowModelView * vec4(pp, 1.0));
    gl_Position.xyz = distortShadow(gl_Position.xyz);
}
