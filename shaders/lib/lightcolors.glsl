#ifndef STXRY_LIGHTCOLORS
#define STXRY_LIGHTCOLORS
// needs: uniforms, common, atmosphere

float atmAltitude() { return clamp(cameraPosition.y - 62.0, 0.0, 8000.0) + 20.0; }
vec3 sunDirWorld() { return normalize(mat3(gbufferModelViewInverse) * sunPosition); }
vec3 lightDirWorld() { return normalize(mat3(gbufferModelViewInverse) * shadowLightPosition); }

// quality 0 = cheap (per-vertex), 1 = full (fullscreen passes)
void getLightColors(int quality, out vec3 sunColor, out vec3 moonColor, out vec3 lightColor, out vec3 skyAmbient) {
    vec3 sW = sunDirWorld();
    vec3 lW = lightDirWorld();
    float alt = atmAltitude();
    int ts = quality > 0 ? 16 : 6;
    sunColor = SUN_INTENSITY * atmTransmittance(alt, sW, ts);
    moonColor = MOON_INTENSITY * MOON_TINT * atmTransmittance(alt, -sW, ts);
    lightColor = dot(lW, sW) > 0.0 ? sunColor : moonColor;
    lightColor *= smoothstep(0.0, 0.05, abs(lW.y));

    vec3 tr;
    if (quality > 0) {
        skyAmbient = vec3(0.0);
        for (int i = 0; i < 5; i++) {
            float a = float(i) * 1.5707963;
            vec3 d = i == 0 ? vec3(0.0, 1.0, 0.0) : normalize(vec3(cos(a), 0.6, sin(a)));
            skyAmbient += atmScatter(d, sW, alt, 12, 4, tr);
        }
        skyAmbient *= PI / 5.0;
    } else {
        skyAmbient = atmScatter(vec3(0.0, 1.0, 0.0), sW, alt, 6, 3, tr) * PI;
    }

    float r = rainStrength;
    lightColor *= 1.0 - 0.92 * r;
    sunColor *= 1.0 - 0.92 * r;
    skyAmbient = mix(skyAmbient, vec3(luma(skyAmbient)) * 0.55, r);
    skyAmbient += vec3(0.0004, 0.0005, 0.0008); // starlight
}

#endif
