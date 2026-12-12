#ifndef STXRY_SETTINGS
#define STXRY_SETTINGS
// =====================================================================
//  The Stxry Shader  -  settings
//  Every option here shows up in the in-game shader options menu.
// =====================================================================

// ---------------- About (menu header only) ----------------
#define STXRY_INFO 0 //[0]
#define STXRY_VERSION 0 //[0]
#if STXRY_INFO > 0 || STXRY_VERSION > 0
#endif

// ---------------- Shadows ----------------
const int shadowMapResolution = 4096; //[1024 2048 4096 8192 16384]
const float shadowDistance = 256.0; //[128.0 192.0 256.0 384.0 512.0 768.0 1024.0]
const float shadowDistanceRenderMul = 1.0; //[-1.0 1.0]
const bool shadowHardwareFiltering = false;
#define LOCK_SUNSET
#define SUNSET_ELEVATION 5.0 //[1.0 2.0 3.0 5.0 7.0 10.0 15.0 20.0]
#define SUNSET_AZIMUTH 15.0 //[-45.0 -30.0 -15.0 0.0 15.0 30.0 45.0]
const float sunPathRotation = -25.0; //[-45.0 -35.0 -25.0 -15.0 0.0 15.0 25.0 35.0 45.0]
const float ambientOcclusionLevel = 1.0; //[0.0 0.25 0.5 0.75 1.0]
const float eyeBrightnessHalflife = 4.0;
const float centerDepthHalflife = 1.5;
const float wetnessHalflife = 300.0;
const float drynessHalflife = 120.0;

#define SHADOW_DISTORT 0.85 //[0.0 0.5 0.7 0.8 0.85 0.9 0.95]
#define PCSS_SAMPLES 64 //[8 16 32 64 128 256 512]
#define BLOCKER_SAMPLES 16 //[8 16 32 64 128]
#define SUN_SIZE 3.0 //[0.5 1.0 2.0 3.0 4.0 6.0 8.0]
#define COLORED_SHADOWS
#define SUBSURFACE_SCATTERING
#define WATER_CAUSTICS
#define CLOUD_SHADOWS

// ---------------- Lighting ----------------
#define SSAO_SAMPLES 16 //[0 4 8 16 32 64 128 256]
#define SSAO_RADIUS 1.0 //[0.25 0.5 0.75 1.0 1.5 2.0 3.0]
#define SSAO_STRENGTH 1.0 //[0.5 0.75 1.0 1.25 1.5 2.0]
#define BLOCKLIGHT_STRENGTH 1.0 //[0.25 0.5 0.75 1.0 1.25 1.5 2.0 3.0]
#define EMISSION_STRENGTH 6.0 //[1.0 2.0 4.0 6.0 8.0 12.0 16.0]
#define MIN_LIGHT 0.003 //[0.0 0.001 0.003 0.006 0.01 0.02]
#define SUN_INTENSITY 24.0 //[12.0 16.0 20.0 24.0 32.0 40.0]
#define MOON_INTENSITY 0.06 //[0.02 0.04 0.06 0.1 0.15 0.25]

// ---------------- Sky & clouds ----------------
#define ATMOS_STEPS 32 //[8 16 24 32 48 64 96 128 256]
#define ATMOS_LIGHT_STEPS 8 //[4 6 8 12 16 24 32 64]
#define SUN_DISK_SIZE 2.0 //[1.0 1.5 2.0 3.0 4.0]
#define STARS
#define VOLUMETRIC_CLOUDS
#define CLOUD_STEPS 48 //[16 24 32 48 64 96 128 192 256 384]
#define CLOUD_LIGHT_STEPS 6 //[2 3 4 6 8 12 16 24 32 48]
#define CLOUD_OCTAVES 5 //[3 4 5 6 7 8]
#define CLOUD_COVERAGE 0.45 //[0.2 0.3 0.4 0.45 0.5 0.6 0.7 0.8]
#define CLOUD_DENSITY 1.0 //[0.25 0.5 0.75 1.0 1.5 2.0 3.0]
#define CLOUD_HEIGHT 700.0 //[300.0 400.0 500.0 700.0 900.0 1200.0]
#define CLOUD_THICKNESS 900.0 //[300.0 500.0 700.0 900.0 1200.0 1600.0]
#define CLOUD_SPEED 1.0 //[0.0 0.5 1.0 2.0 4.0]
#define REFLECT_CLOUDS

// ---------------- Atmosphere / fog ----------------
#define VOLUMETRIC_LIGHT
#define VL_STEPS 32 //[8 12 16 24 32 48 64 96 128 256]
#define VL_STRENGTH 1.0 //[0.25 0.5 0.75 1.0 1.5 2.0 3.0 4.0]
#define VL_DENSITY 0.0018 //[0.0004 0.0008 0.0012 0.0018 0.0025 0.0035 0.005 0.008]
#define FOG_DENSITY 1.0 //[0.0 0.5 1.0 1.5 2.0 4.0]

// ---------------- Reflections & water ----------------
#define SSR_STEPS 48 //[16 24 32 48 64 96 128 256 512]
#define SSR_REFINE 8 //[0 4 6 8 12 16 32]
#define ROUGH_REFLECTIONS
#define WATER_NORMALS
#define WATER_WAVE_OCTAVES 24 //[8 12 16 24 32 48 64 96 128]
#define WATER_WAVE_HEIGHT 1.0 //[0.25 0.5 0.75 1.0 1.25 1.5 2.0 2.5 3.0]
#define WATER_WAVE_SPEED 1.0 //[0.25 0.5 1.0 1.5 2.0]
#define WAVING_WATER
#define RAIN_RIPPLES
#define WATER_FOAM
#define WATER_CREST_GLOW

// ---------------- Surfaces ----------------
#define NORMAL_MODE 1 //[0 1 2]
#define AUTO_NORMAL_STRENGTH 1.0 //[0.25 0.5 0.75 1.0 1.5 2.0 3.0]
#define SPECULAR_MODE 0 //[0 1]
#define RAIN_PUDDLES

// ---------------- Waving ----------------
#define WAVING_FOLIAGE
#define WAVE_STRENGTH 1.0 //[0.25 0.5 0.75 1.0 1.5 2.0 3.0]
#define WAVE_SPEED 1.0 //[0.5 0.75 1.0 1.5 2.0]

// ---------------- Post ----------------
#define TAA
#define TAA_BLEND 0.93 //[0.8 0.85 0.9 0.93 0.95 0.97]
#define BLOOM
#define BLOOM_STRENGTH 0.06 //[0.0 0.02 0.04 0.06 0.08 0.12 0.18 0.25]
//#define DOF
#define DOF_SAMPLES 64 //[16 32 64 128 256 512]
#define DOF_STRENGTH 1.0 //[0.25 0.5 1.0 1.5 2.0 4.0]
#define TONEMAP 1 //[0 1]
#define AUTO_EXPOSURE
#define EXPOSURE_BIAS 0.0 //[-2.0 -1.5 -1.0 -0.5 0.0 0.5 1.0 1.5 2.0]
#define SATURATION 1.05 //[0.8 0.9 1.0 1.05 1.1 1.2 1.3]
#define CONTRAST 1.0 //[0.8 0.9 1.0 1.05 1.1 1.2]
#define VIGNETTE 0.25 //[0.0 0.1 0.25 0.4 0.6]
#define SHARPEN 0.35 //[0.0 0.2 0.35 0.5 0.75 1.0]

#endif
