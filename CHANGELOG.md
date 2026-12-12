# Changelog

## v1.0.0: first release

**Sky & light**
- Physically based atmosphere with Rayleigh, Mie and ozone scattering, baked into a sky-view LUT every frame
- Sunset Lock (on by default): the sun, sky, shadows and light stay at golden hour, with adjustable sun height and direction
- Volumetric clouds with multiple scattering, a cloud shadow map, and a cloud panorama so every reflection shows real clouds
- God rays through trees, buildings, caves and clouds, in slowly drifting haze, smoothed by TAA

**Water**
- Refraction, absorption, in-water scattering, Snell's window and total internal reflection
- A rolling swell that physically moves the surface, choppy waves, fine wind ripples and rain ripples
- Refractive caustics, shoreline foam, wave-crest glow and a sun-glitter path

**Surfaces & shadows**
- PCSS soft shadows with stained glass tint, subsurface scattering, SSAO and rain puddles
- Auto-generated normal and specular maps, and LabPBR resource pack support

**Camera**
- TAA, auto exposure, bloom, bokeh DOF, AgX and ACES tonemapping, and sharpening

**Install**
- Ships as a one-click Modrinth modpack (`.mrpack`): Fabric, Sodium and Iris with the shader already switched on

**Presets**
- High, Ultra (default), INSANE and MELTDOWN, with tooltips on every setting
