#ifndef STXRY_COMMON
#define STXRY_COMMON
// Pure math helpers. No uniforms in here.

const float PI = 3.14159265359;
const float TAU = 6.28318530718;
const float GOLDEN_ANGLE = 2.39996322973;

float saturate(float x) { return clamp(x, 0.0, 1.0); }
vec2 saturate(vec2 x) { return clamp(x, 0.0, 1.0); }
vec3 saturate(vec3 x) { return clamp(x, 0.0, 1.0); }
float luma(vec3 c) { return dot(c, vec3(0.2126, 0.7152, 0.0722)); }
float pow5(float x) { float x2 = x * x; return x2 * x2 * x; }

vec3 srgbToLinear(vec3 c) {
    return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}
vec3 linearToSrgb(vec3 c) {
    c = max(c, vec3(0.0));
    return mix(c * 12.92, 1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), c));
}

// ---------- hashes / noise ----------
float hash12(vec2 p) {
    vec3 p3 = fract(vec3(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}
float hash13(vec3 p3) {
    p3 = fract(p3 * 0.1031);
    p3 += dot(p3, p3.zyx + 31.32);
    return fract((p3.x + p3.y) * p3.z);
}
vec2 hash22(vec2 p) {
    vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.xx + p3.yz) * p3.zy);
}
vec3 hash33(vec3 p3) {
    p3 = fract(p3 * vec3(0.1031, 0.1030, 0.0973));
    p3 += dot(p3, p3.yxz + 33.33);
    return fract((p3.xxy + p3.yxx) * p3.zyx);
}

// interleaved gradient noise, animated per frame (TAA resolves it)
float ign(vec2 p) { return fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715)))); }
float ignT(vec2 p, int frame) { return ign(p + 5.588238 * float(frame & 63)); }

float noise2(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    vec2 u = f * f * (3.0 - 2.0 * f);
    float a = hash12(i);
    float b = hash12(i + vec2(1.0, 0.0));
    float c = hash12(i + vec2(0.0, 1.0));
    float d = hash12(i + vec2(1.0, 1.0));
    return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}
float noise3(vec3 p) {
    vec3 i = floor(p);
    vec3 f = fract(p);
    vec3 u = f * f * (3.0 - 2.0 * f);
    float a = hash13(i);
    float b = hash13(i + vec3(1.0, 0.0, 0.0));
    float c = hash13(i + vec3(0.0, 1.0, 0.0));
    float d = hash13(i + vec3(1.0, 1.0, 0.0));
    float e = hash13(i + vec3(0.0, 0.0, 1.0));
    float f1 = hash13(i + vec3(1.0, 0.0, 1.0));
    float g = hash13(i + vec3(0.0, 1.0, 1.0));
    float h = hash13(i + vec3(1.0, 1.0, 1.0));
    return mix(mix(mix(a, b, u.x), mix(c, d, u.x), u.y),
               mix(mix(e, f1, u.x), mix(g, h, u.x), u.y), u.z);
}

vec2 vogel(int i, int n, float phi) {
    float r = sqrt((float(i) + 0.5) / float(n));
    float t = float(i) * GOLDEN_ANGLE + phi;
    return r * vec2(cos(t), sin(t));
}

// ---------- normal / data packing ----------
vec2 octWrap(vec2 v) {
    return (1.0 - abs(v.yx)) * vec2(v.x >= 0.0 ? 1.0 : -1.0, v.y >= 0.0 ? 1.0 : -1.0);
}
vec2 encodeNormal(vec3 n) {
    n /= (abs(n.x) + abs(n.y) + abs(n.z));
    n.xy = n.z >= 0.0 ? n.xy : octWrap(n.xy);
    return n.xy * 0.5 + 0.5;
}
vec3 decodeNormal(vec2 f) {
    f = f * 2.0 - 1.0;
    vec3 n = vec3(f, 1.0 - abs(f.x) - abs(f.y));
    float t = clamp(-n.z, 0.0, 1.0);
    n.x += n.x >= 0.0 ? -t : t;
    n.y += n.y >= 0.0 ? -t : t;
    return normalize(n);
}
float pack2x8(vec2 v) {
    vec2 q = floor(clamp(v, 0.0, 1.0) * 255.0 + 0.5);
    return (q.x * 256.0 + q.y) / 65535.0;
}
vec2 unpack2x8(float f) {
    float v = floor(f * 65535.0 + 0.5);
    return vec2(floor(v / 256.0), mod(v, 256.0)) / 255.0;
}

// ---------- phase functions ----------
float phaseHG(float mu, float g) {
    float g2 = g * g;
    return (1.0 - g2) / (4.0 * PI * pow(1.0 + g2 - 2.0 * g * mu, 1.5));
}
float phaseCS(float mu, float g) {
    float g2 = g * g;
    return 3.0 / (8.0 * PI) * ((1.0 - g2) * (1.0 + mu * mu)) / ((2.0 + g2) * pow(1.0 + g2 - 2.0 * g * mu, 1.5));
}
float phaseRayleigh(float mu) { return 3.0 / (16.0 * PI) * (1.0 + mu * mu); }

// ---------- sampling ----------
void makeBasis(vec3 n, out vec3 t, out vec3 b) {
    t = normalize(abs(n.y) < 0.99 ? cross(n, vec3(0.0, 1.0, 0.0)) : cross(n, vec3(1.0, 0.0, 0.0)));
    b = cross(n, t);
}
vec3 cosineHemisphere(vec3 n, vec2 r) {
    vec3 t, b; makeBasis(n, t, b);
    float phi = TAU * r.x;
    float st = sqrt(r.y);
    float ct = sqrt(1.0 - r.y);
    return normalize(t * cos(phi) * st + b * sin(phi) * st + n * ct);
}
vec3 sampleGGX(vec3 n, float a, vec2 r) {
    vec3 t, b; makeBasis(n, t, b);
    float phi = TAU * r.x;
    float ct = sqrt((1.0 - r.y) / (1.0 + (a * a - 1.0) * r.y));
    float st = sqrt(max(1.0 - ct * ct, 0.0));
    return normalize(t * cos(phi) * st + b * sin(phi) * st + n * ct);
}

// ---------- BRDF ----------
float D_GGX(float NoH, float a) {
    float a2 = a * a;
    float d = NoH * NoH * (a2 - 1.0) + 1.0;
    return a2 / (PI * d * d);
}
float V_SmithGGX(float NoV, float NoL, float a) {
    float a2 = a * a;
    float gv = NoL * sqrt(NoV * NoV * (1.0 - a2) + a2);
    float gl = NoV * sqrt(NoL * NoL * (1.0 - a2) + a2);
    return 0.5 / max(gv + gl, 1e-5);
}
vec3 F_Schlick(float c, vec3 f0) { return f0 + (1.0 - f0) * pow5(1.0 - c); }

// a = GGX alpha (roughness squared). V points to the viewer. Includes NoL.
vec3 specGGX(vec3 N, vec3 V, vec3 L, float a, vec3 f0) {
    vec3 H = normalize(V + L);
    float NoL = saturate(dot(N, L));
    float NoV = max(dot(N, V), 1e-4);
    float NoH = saturate(dot(N, H));
    float VoH = saturate(dot(V, H));
    return D_GGX(NoH, a) * V_SmithGGX(NoV, NoL, a) * F_Schlick(VoH, f0) * NoL;
}

// LabPBR-style specular decode
struct Material {
    float smoothness;
    vec3 f0;
    bool metal;
    float sss;
    float porosity;
    float emission;
};
Material decodeSpec(vec4 s, vec3 albedo) {
    Material m;
    m.smoothness = s.r;
    float g = s.g * 255.0;
    m.metal = g >= 229.5;
    m.f0 = m.metal ? albedo : vec3(s.g);
    float b = s.b * 255.0;
    m.sss = b > 64.5 ? (b - 65.0) / 190.0 : 0.0;
    m.porosity = b <= 64.5 ? b / 64.0 : 0.0;
    m.emission = s.a < 0.999 ? s.a * 255.0 / 254.0 : 0.0;
    return m;
}

#endif
