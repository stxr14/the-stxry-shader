#ifndef STXRY_SKYLUT
#define STXRY_SKYLUT
// Sky-view lookup table (colortex8, 256 x 130), rebuilt once per frame in deferred.fsh.
//   rows 0..127 : sky radiance, x = azimuth, y = sqrt(elevation) (dense near the horizon)
//   row  128    : x=0 sun color, 1 moon color, 2 shadow-light color, 3 sky ambient irradiance
uniform sampler2D colortex8;

const float SKYLUT_W = 256.0;
const float SKYLUT_H = 130.0;
const float SKYLUT_ROWS = 128.0;

vec3 skyLutDir(ivec2 p) {
    float az = (float(p.x) + 0.5) / SKYLUT_W;
    float el = float(p.y) / (SKYLUT_ROWS - 1.0);
    float y = el * el;
    float a = (az - 0.5) * TAU;
    float r = sqrt(max(1.0 - y * y, 0.0));
    return vec3(cos(a) * r, y, sin(a) * r);
}

vec3 skyLUT(vec3 rdW) {
    float az = atan(rdW.z, rdW.x) / TAU + 0.5;
    float el = sqrt(saturate(rdW.y));
    vec2 uv = vec2(az, (el * (SKYLUT_ROWS - 1.0) + 0.5) / SKYLUT_H);
    vec3 col = texture(colortex8, uv).rgb;
    if (rdW.y < 0.0) col *= mix(1.0, 0.2, saturate(-rdW.y / 0.4));
    return col;
}

void readLightColors(out vec3 sunC, out vec3 moonC, out vec3 lightC, out vec3 skyAmb) {
    sunC = texelFetch(colortex8, ivec2(0, 128), 0).rgb;
    moonC = texelFetch(colortex8, ivec2(1, 128), 0).rgb;
    lightC = texelFetch(colortex8, ivec2(2, 128), 0).rgb;
    skyAmb = texelFetch(colortex8, ivec2(3, 128), 0).rgb;
}

#endif
