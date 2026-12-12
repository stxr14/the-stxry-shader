// Overlays drawn on top of existing albedo (armor glint, block breaking cracks),
// or programs we replace entirely (PROGRAM_DISCARD: vanilla sky, vanilla clouds).
#include "/lib/settings.glsl"
#include "/lib/common.glsl"
#include "/lib/uniforms.glsl"

#ifdef VERTEX_SHADER
#include "/lib/taa.glsl"
out vec2 texcoord;
out vec4 glcolor;
void main() {
    texcoord = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    glcolor = gl_Color;
    gl_Position = ftransform();
#ifdef TAA
    gl_Position.xy += taaJitter() * gl_Position.w;
#endif
}
#endif

#ifdef FRAGMENT_SHADER
uniform sampler2D gtexture;
in vec2 texcoord;
in vec4 glcolor;

/* RENDERTARGETS: 0 */
layout(location = 0) out vec4 outColor;

void main() {
#ifdef PROGRAM_DISCARD
    discard;
#else
    vec4 c = texture(gtexture, texcoord) * glcolor;
    if (c.a < 0.004) discard;
    outColor = c;
#endif
}
#endif
