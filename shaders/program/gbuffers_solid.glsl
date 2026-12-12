// Opaque geometry -> G-buffer. Lit later in deferred.fsh.
// Program defines: PROGRAM_TERRAIN, PROGRAM_ENTITIES, PROGRAM_HAND, PROGRAM_BLOCK,
//                  PROGRAM_BASIC, PROGRAM_UNLIT, PROGRAM_SKYTEXTURED
#include "/lib/settings.glsl"
#include "/lib/common.glsl"
#include "/lib/uniforms.glsl"

// ============================== VERTEX ==============================
#ifdef VERTEX_SHADER
#include "/lib/taa.glsl"
#include "/lib/waving.glsl"

in vec4 mc_Entity;
in vec4 mc_midTexCoord;
in vec4 at_tangent;

out vec2 texcoord;
out vec2 lmcoord;
out vec4 glcolor;
out vec3 viewNormal;
out vec4 viewTangent;
out vec2 tileMid;
out vec2 tileHalf;
flat out int matId;

void main() {
    texcoord = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    vec2 lm = (gl_TextureMatrix[1] * gl_MultiTexCoord1).xy;
    lmcoord = clamp(lm * 33.05 / 32.0 - 1.05 / 32.0, 0.0, 1.0);
    glcolor = gl_Color;

    matId = 0;
#ifdef PROGRAM_TERRAIN
    int id = int(mc_Entity.x + 0.5);
    if (id >= 10000 && id < 10100) matId = id - 10000;
#endif
#ifdef PROGRAM_ENTITIES
    matId = 50;
#endif
#ifdef PROGRAM_HAND
    matId = 51;
#endif
#ifdef PROGRAM_UNLIT
    matId = 52;
#endif
#ifdef PROGRAM_SKYTEXTURED
    matId = 53;
#endif

    vec4 viewPos = gl_ModelViewMatrix * gl_Vertex;
#if defined PROGRAM_TERRAIN && defined WAVING_FOLIAGE
    if (matId >= 2 && matId <= 11) {
        vec3 pp = (gbufferModelViewInverse * viewPos).xyz;
        pp += wavingOffset(pp + cameraPosition, matId, texcoord.y < mc_midTexCoord.y, lmcoord.y);
        viewPos = gbufferModelView * vec4(pp, 1.0);
    }
#endif
    gl_Position = gl_ProjectionMatrix * viewPos;
#ifdef TAA
    gl_Position.xy += taaJitter() * gl_Position.w;
#endif

    viewNormal = normalize(gl_NormalMatrix * gl_Normal);
    viewTangent = vec4(normalize(gl_NormalMatrix * at_tangent.xyz), at_tangent.w < 0.0 ? -1.0 : 1.0);
    tileMid = mc_midTexCoord.xy;
    tileHalf = abs(texcoord - mc_midTexCoord.xy);
}
#endif

// ============================= FRAGMENT =============================
#ifdef FRAGMENT_SHADER
uniform sampler2D gtexture;
uniform sampler2D normals;
uniform sampler2D specular;
uniform vec4 entityColor;

in vec2 texcoord;
in vec2 lmcoord;
in vec4 glcolor;
in vec3 viewNormal;
in vec4 viewTangent;
in vec2 tileMid;
in vec2 tileHalf;
flat in int matId;

/* RENDERTARGETS: 0,1,2 */
layout(location = 0) out vec4 outAlbedo;
layout(location = 1) out vec4 outData;
layout(location = 2) out vec4 outSpec;

// luminance "height" of a texel, wrapped inside its own atlas tile
float texHeight(ivec2 tmin, ivec2 tsz, ivec2 lp) {
    ivec2 q = tmin + (lp + tsz * 4) % tsz;
    return luma(texelFetch(gtexture, q, 0).rgb);
}

// generates per-texel normals from the vanilla textures (no resource pack needed)
vec3 autoNormal() {
    vec2 atlas = vec2(textureSize(gtexture, 0));
    ivec2 tsz = max(ivec2(tileHalf * 2.0 * atlas + 0.5), ivec2(1));
    ivec2 tmin = ivec2((tileMid - tileHalf) * atlas + 0.5);
    ivec2 lp = ivec2(texcoord * atlas) - tmin;
    float hx0 = texHeight(tmin, tsz, lp - ivec2(1, 0));
    float hx1 = texHeight(tmin, tsz, lp + ivec2(1, 0));
    float hy0 = texHeight(tmin, tsz, lp - ivec2(0, 1));
    float hy1 = texHeight(tmin, tsz, lp + ivec2(0, 1));
    return normalize(vec3(-(hx1 - hx0), hy1 - hy0, 0.6 / AUTO_NORMAL_STRENGTH));
}

// r = smoothness, g = F0 (>=230/255 metal), b = porosity/SSS, a = emission  (LabPBR layout)
vec4 specData(vec3 albedo, int mat) {
#if SPECULAR_MODE == 1
    return texture(specular, texcoord);
#else
    float l = luma(albedo);
    float f0 = 10.0 / 255.0;
    vec4 s = vec4(0.1 + l * 0.12, f0, 0.0, 0.0);
    if (mat == 2) s = vec4(0.4, f0, (65.0 + 0.85 * 190.0) / 255.0, 0.0);
    else if (mat == 3 || mat == 4 || mat == 5 || mat == 11) s = vec4(0.25, f0, (65.0 + 0.6 * 190.0) / 255.0, 0.0);
    else if (mat == 7) s = vec4(0.72, 12.0 / 255.0, 0.0, 0.0);
    else if (mat == 8) s = vec4(0.82, 1.0, 0.0, 0.0);
    else if (mat == 9) s = vec4(0.3, f0, 0.0, 0.99 * smoothstep(0.55, 0.9, l));
    else if (mat == 10) s = vec4(0.2, f0, 0.0, 0.95);
    else if (mat == 12) s = vec4(0.9, 5.0 / 255.0, 0.0, 0.0);
    else if (mat == 13) s = vec4(0.6, f0, 0.0, 0.9);
    else if (mat == 14) s = vec4(0.25, f0, (65.0 + 0.45 * 190.0) / 255.0, 0.0);
    else if (mat == 50 || mat == 51) s = vec4(0.18, f0, 0.0, 0.0);
    else if (mat == 52) s = vec4(0.0, f0, 0.0, 0.99);
    return s;
#endif
}

void main() {
#ifdef PROGRAM_BASIC
    vec4 albedo = glcolor;
#else
    vec4 albedo = texture(gtexture, texcoord);
#endif
    float vao = 1.0;
#ifdef PROGRAM_TERRAIN
    albedo.rgb *= glcolor.rgb;
    vao = glcolor.a;
#elif !defined PROGRAM_BASIC
    albedo *= glcolor;
#endif
    if (albedo.a < 0.1) discard;
#ifdef PROGRAM_ENTITIES
    albedo.rgb = mix(albedo.rgb, entityColor.rgb, entityColor.a);
#endif

#ifdef PROGRAM_SKYTEXTURED
    outAlbedo = albedo;
    outData = vec4(0.0, 0.0, 0.0, 53.0 / 255.0);
    outSpec = vec4(0.0);
#else
    vec3 N = normalize(viewNormal);
    if (!gl_FrontFacing) N = -N;
    vec3 T = normalize(viewTangent.xyz - N * dot(N, viewTangent.xyz));
    vec3 B = cross(N, T) * viewTangent.w;
    mat3 tbn = mat3(T, B, N);
#if NORMAL_MODE == 2
    vec4 nt = texture(normals, texcoord);
    vec3 tn = vec3(nt.rg * 2.0 - 1.0, 0.0);
    tn.z = sqrt(saturate(1.0 - dot(tn.xy, tn.xy)));
    N = normalize(tbn * tn);
#elif NORMAL_MODE == 1 && defined PROGRAM_TERRAIN
    if (!(matId >= 3 && matId <= 5)) N = normalize(tbn * autoNormal());
#endif

    outAlbedo = vec4(albedo.rgb, vao);
    outData = vec4(encodeNormal(N), pack2x8(lmcoord), float(matId) / 255.0);
    outSpec = specData(albedo.rgb, matId);
#endif
}
#endif
