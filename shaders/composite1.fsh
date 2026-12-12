#version 330 compatibility
// TAA (reprojection + Catmull-Rom history + variance clipping) and auto exposure.
#include "/lib/settings.glsl"
#include "/lib/common.glsl"
#include "/lib/uniforms.glsl"
#include "/lib/transforms.glsl"

const bool colortex0MipmapEnabled = true;

uniform sampler2D colortex0;
uniform sampler2D colortex3;
uniform sampler2D colortex7;
uniform sampler2D depthtex0;

in vec2 texcoord;

/* RENDERTARGETS: 0,3,7 */
layout(location = 0) out vec4 outColor;
layout(location = 1) out vec4 outHistory;
layout(location = 2) out vec4 outExposure;

vec3 rgb2ycocg(vec3 c) { return vec3(0.25 * c.r + 0.5 * c.g + 0.25 * c.b, 0.5 * c.r - 0.5 * c.b, -0.25 * c.r + 0.5 * c.g - 0.25 * c.b); }
vec3 ycocg2rgb(vec3 c) { return vec3(c.x + c.y - c.z, c.x + c.z, c.x - c.y - c.z); }
vec3 tmap(vec3 c) { return c / (1.0 + luma(c)); }
vec3 itmap(vec3 c) { return c / max(1.0 - luma(c), 1e-4); }

vec3 textureCatmullRom(sampler2D tex, vec2 uv) {
    vec2 res = vec2(viewWidth, viewHeight);
    vec2 sp = uv * res;
    vec2 tp = floor(sp - 0.5) + 0.5;
    vec2 f = sp - tp;
    vec2 w0 = f * (-0.5 + f * (1.0 - 0.5 * f));
    vec2 w1 = 1.0 + f * f * (-2.5 + 1.5 * f);
    vec2 w2 = f * (0.5 + f * (2.0 - 1.5 * f));
    vec2 w3 = f * f * (-0.5 + 0.5 * f);
    vec2 w12 = w1 + w2;
    vec2 off12 = w2 / w12;
    vec2 tp0 = (tp - 1.0) / res;
    vec2 tp3 = (tp + 2.0) / res;
    vec2 tp12 = (tp + off12) / res;
    vec3 r = texture(tex, vec2(tp12.x, tp0.y)).rgb * (w12.x * w0.y)
           + texture(tex, vec2(tp0.x, tp12.y)).rgb * (w0.x * w12.y)
           + texture(tex, tp12).rgb * (w12.x * w12.y)
           + texture(tex, vec2(tp3.x, tp12.y)).rgb * (w3.x * w12.y)
           + texture(tex, vec2(tp12.x, tp3.y)).rgb * (w12.x * w3.y);
    float ws = w12.x * w0.y + w0.x * w12.y + w12.x * w12.y + w3.x * w12.y + w12.x * w3.y;
    return max(r / ws, vec3(0.0));
}

float targetExposure() {
    float lod = floor(log2(max(viewWidth, viewHeight))) - 4.0;
    float sum = 0.0, wsum = 0.0;
    for (int x = 0; x < 8; x++) {
        for (int y = 0; y < 8; y++) {
            vec2 p = (vec2(float(x), float(y)) + 0.5) / 8.0;
            float w = exp(-dot(p - 0.5, p - 0.5) * 5.0);
            float l = luma(textureLod(colortex0, p, lod).rgb);
            sum += log2(max(l, 1e-5)) * w;
            wsum += w;
        }
    }
    float avg = clamp(exp2(sum / wsum), 0.0015, 60.0);
    return log2(0.13 / avg);
}

void main() {
    ivec2 px = ivec2(gl_FragCoord.xy);
    vec3 cur = texelFetch(colortex0, px, 0).rgb;
    vec3 result = cur;

#ifdef TAA
    float d = texelFetch(depthtex0, px, 0).r;
    vec2 prevUv = texcoord;
    if (d > 0.56) {
        vec3 vp = screenToView(vec3(texcoord, d));
        vec3 ppos = viewToPlayer(vp);
        if (d < 1.0) ppos += cameraPosition - previousCameraPosition;
        vec4 pc = gbufferPreviousProjection * (gbufferPreviousModelView * vec4(ppos, 1.0));
        prevUv = pc.xy / pc.w * 0.5 + 0.5;
    }

    vec3 m1 = vec3(0.0), m2 = vec3(0.0);
    vec3 mn = vec3(1e9), mx = vec3(-1e9);
    ivec2 maxPx = ivec2(int(viewWidth) - 1, int(viewHeight) - 1);
    for (int x = -1; x <= 1; x++) {
        for (int y = -1; y <= 1; y++) {
            vec3 c = rgb2ycocg(tmap(texelFetch(colortex0, clamp(px + ivec2(x, y), ivec2(0), maxPx), 0).rgb));
            m1 += c; m2 += c * c;
            mn = min(mn, c); mx = max(mx, c);
        }
    }
    m1 /= 9.0;
    vec3 sigma = sqrt(max(m2 / 9.0 - m1 * m1, vec3(0.0)));
    vec3 bmin = max(mn, m1 - 1.25 * sigma);
    vec3 bmax = min(mx, m1 + 1.25 * sigma);

    if (prevUv.x > 0.0 && prevUv.x < 1.0 && prevUv.y > 0.0 && prevUv.y < 1.0) {
        vec3 hist = rgb2ycocg(tmap(textureCatmullRom(colortex3, prevUv)));
        vec3 cc = 0.5 * (bmax + bmin);
        vec3 ext = 0.5 * (bmax - bmin) + 1e-5;
        vec3 v = hist - cc;
        vec3 a = abs(v / ext);
        float ma = max(a.x, max(a.y, a.z));
        if (ma > 1.0) hist = cc + v / ma;
        float vel = length((prevUv - texcoord) * vec2(viewWidth, viewHeight));
        float blend = mix(TAA_BLEND, 0.8, saturate(vel / 10.0));
        result = itmap(ycocg2rgb(mix(rgb2ycocg(tmap(cur)), hist, blend)));
    }
#endif

    // auto exposure (stored as log2, every pixel writes the same value)
#ifdef AUTO_EXPOSURE
    float prev = texelFetch(colortex7, ivec2(0), 0).r;
    float target = targetExposure();
    if (isnan(prev) || isinf(prev) || prev == 0.0) prev = target;
    float expo = mix(prev, target, 1.0 - exp(-frameTime * 1.5));
#else
    float expo = 0.0;
#endif

    result = max(result, vec3(0.0));
    outColor = vec4(result, 1.0);
    outHistory = vec4(result, 1.0);
    outExposure = vec4(expo, 0.0, 0.0, 1.0);
}
