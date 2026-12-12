#version 330 compatibility
// Depth of field: physically-ish sized circle of confusion, golden-angle bokeh gather.
#include "/lib/settings.glsl"
#include "/lib/common.glsl"
#include "/lib/uniforms.glsl"
#include "/lib/transforms.glsl"

uniform sampler2D colortex0;
uniform sampler2D depthtex0;

in vec2 texcoord;

/* RENDERTARGETS: 0 */
layout(location = 0) out vec4 outColor;

void main() {
    vec3 col = texture(colortex0, texcoord).rgb;
#ifdef DOF
    float d = texture(depthtex0, texcoord).r;
    if (d > 0.56) {
        float z = -depthToViewZ(d);
        float fz = -depthToViewZ(centerDepthSmooth);
        float coc = clamp(abs(z - fz) / max(z, 0.01) * 0.012 * DOF_STRENGTH, 0.0, 0.02 * DOF_STRENGTH);
        if (coc > 0.0005) {
            float dither = ignT(gl_FragCoord.xy, frameCounter);
            vec2 aspect = vec2(viewHeight / viewWidth, 1.0);
            vec3 sum = vec3(0.0);
            float wsum = 0.0;
            for (int i = 0; i < DOF_SAMPLES; i++) {
                vec2 o = vogel(i, DOF_SAMPLES, dither * TAU) * coc * aspect;
                vec3 s = texture(colortex0, texcoord + o).rgb;
                float w = 1.0 + luma(s) * 0.5; // bright bokeh discs
                sum += s * w;
                wsum += w;
            }
            col = sum / wsum;
        }
    }
#endif
    outColor = vec4(col, 1.0);
}
