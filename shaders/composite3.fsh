#version 330 compatibility
// Bloom: 6 gaussian-blurred mip tiles packed into colortex4.
#include "/lib/settings.glsl"
#include "/lib/common.glsl"
#include "/lib/uniforms.glsl"

const bool colortex0MipmapEnabled = true;

uniform sampler2D colortex0;

in vec2 texcoord;

/* RENDERTARGETS: 4 */
layout(location = 0) out vec4 outBloom;

vec3 bloomTile(float lod, vec2 offset) {
    float scale = exp2(lod);
    vec2 c = (texcoord - offset) * scale;
    vec2 pad = 3.0 * scale / vec2(viewWidth, viewHeight);
    if (c.x < -pad.x || c.y < -pad.y || c.x > 1.0 + pad.x || c.y > 1.0 + pad.y) return vec3(0.0);
    vec2 texel = scale / vec2(viewWidth, viewHeight);
    vec3 s = vec3(0.0);
    float w = 0.0;
    for (int x = -3; x <= 3; x++) {
        for (int y = -3; y <= 3; y++) {
            float wt = exp(-float(x * x + y * y) / 4.5);
            s += min(textureLod(colortex0, c + vec2(float(x), float(y)) * texel, lod).rgb, vec3(4000.0)) * wt;
            w += wt;
        }
    }
    return s / w;
}

void main() {
    vec3 b = bloomTile(2.0, vec2(0.0, 0.0))
           + bloomTile(3.0, vec2(0.3, 0.0))
           + bloomTile(4.0, vec2(0.0, 0.3))
           + bloomTile(5.0, vec2(0.1, 0.3))
           + bloomTile(6.0, vec2(0.2, 0.3))
           + bloomTile(7.0, vec2(0.3, 0.3));
    outBloom = vec4(b, 1.0);
}
