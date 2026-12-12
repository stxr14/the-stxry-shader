#version 330 compatibility
#include "/lib/settings.glsl"

uniform sampler2D gtexture;

in vec2 texcoord;
in vec4 glcolor;
flat in int matId;

/* RENDERTARGETS: 0,1 */
layout(location = 0) out vec4 outColor0; // shadowcolor0: stained glass tint
layout(location = 1) out vec4 outColor1; // shadowcolor1: r = water surface flag

void main() {
    if (matId == 1) {
        outColor0 = vec4(1.0, 1.0, 1.0, 0.0);
        outColor1 = vec4(1.0, 0.0, 0.0, 1.0);
        return;
    }
    vec4 c = texture(gtexture, texcoord) * glcolor;
    if (c.a < 0.1) discard;
    outColor0 = c;
    outColor1 = vec4(0.0, 0.0, 0.0, 1.0);
}
