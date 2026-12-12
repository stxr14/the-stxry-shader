#ifndef STXRY_CLOUDPANO
#define STXRY_CLOUDPANO
// Cloud panorama (colortex11, 256 x 64): upper-hemisphere clouds as seen from the
// camera, built once per frame in deferred3.fsh and used by every reflection.
// Same azimuth / sqrt-elevation mapping as the sky LUT.

const float CPANO_W = 256.0;
const float CPANO_H = 64.0;

vec3 cloudPanoDir(ivec2 p) {
    float az = (float(p.x) + 0.5) / CPANO_W;
    float el = float(p.y) / (CPANO_H - 1.0);
    float y = max(el * el, 0.002);
    float a = (az - 0.5) * TAU;
    float r = sqrt(max(1.0 - y * y, 0.0));
    return vec3(cos(a) * r, y, sin(a) * r);
}

#ifdef CLOUD_PANO_READ
uniform sampler2D colortex11;
vec4 cloudPano(vec3 rdW) {
    if (rdW.y <= 0.0) return vec4(0.0, 0.0, 0.0, 1.0);
    float az = atan(rdW.z, rdW.x) / TAU + 0.5;
    float el = sqrt(rdW.y);
    return texture(colortex11, vec2(az, (el * (CPANO_H - 1.0) + 0.5) / CPANO_H));
}
#endif

#endif
