<p align="center"><img src="assets/icon.png" width="160" alt="The Stxry Shader"></p>

<h1 align="center">The Stxry Shader</h1>

<p align="center"><b>Ultra realism for Minecraft Java.</b><br>
A physically based shader pack for Iris: a real atmosphere, volumetric clouds and god rays,<br>
refractive water with a rolling swell, soft colored shadows and a cinematic camera.</p>

<p align="center">
<img alt="Minecraft 26.4" src="https://img.shields.io/badge/Minecraft-26.4-62b47a">
<img alt="Iris" src="https://img.shields.io/badge/Iris-1.12.4%2B-7b5cd6">
<img alt="License: MIT" src="https://img.shields.io/badge/license-MIT-blue">
</p>

---

## Features

**Sky & light**
- Physically based atmosphere (Rayleigh, Mie and ozone) with a real planet shadow at dusk
- **Sunset Lock**: keep the whole world at golden hour, with adjustable sun height and direction
- Volumetric clouds with multiple scattering, cloud shadows and clouds in every reflection
- **God rays** through trees, past buildings, out of caves and down from the clouds, in drifting haze
- Stars, a sun disk with limb darkening and the vanilla moon with its phases

**Water**
- Refraction, depth-based absorption and scattering, and Snell's window from below
- A rolling swell that physically moves the surface, with choppy waves and fine wind ripples on top
- Caustics on the floor, shoreline foam, rain ripples, turquoise wave-crest glow and a sun-glitter path
- Screen-space reflections with a sky and cloud fallback

**Surfaces & shadows**
- Soft shadows that harden at contact (PCSS), up to a 16K shadow map, and stained glass shadows
- Subsurface scattering in leaves and plants, SSAO, emissive blocks and wet rain puddles
- Auto-generated normal and specular maps, or full LabPBR resource pack support

**Camera**
- Temporal anti-aliasing, auto exposure, bloom, bokeh depth of field, AgX and ACES tonemapping, and sharpening

## Presets

| Preset | For | Notes |
|---|---|---|
| **High** | Mid-range GPUs (RTX 3060 / RX 6600 class) | Still gorgeous |
| **Ultra** | RTX 5070 at 1440p | The default |
| **INSANE** | High-end GPUs | 8K shadows, 512-block shadow distance, depth of field |
| **MELTDOWN** | Screenshots | 16K shadows, 1024 blocks, 512 samples of everything. Single-digit FPS; may need 16 GB of VRAM |

Every setting has a tooltip in the in-game menu.

## Install

**Requires [Iris](https://modrinth.com/mod/iris)** for Minecraft 26.4. **[Sodium](https://modrinth.com/mod/sodium) is recommended** (current Iris builds for Fabric need it anyway, and the Modrinth App adds it for you).

1. Install Iris (and Sodium) in your Minecraft 26.4 instance.
2. Download `The-Stxry-Shader-v*.zip` from [Modrinth](https://modrinth.com/shader/the-stxry-shader) or the [releases](../../releases) page. Don't unzip it.
3. Put the zip in your `.minecraft/shaderpacks` folder. For a Modrinth App instance, use that instance's `shaderpacks` folder, or install it straight from the app's Shaders tab.
4. In game, open **Options → Video Settings → Shader Packs**, pick **The Stxry Shader** and press **Apply**.

A 64x resource pack such as Faithful 64x looks great with it, and LabPBR packs unlock the full material system (set **Surfaces → Normal Maps / Specular Maps** to *Resource pack*).

## Known limitations

- Waves and Sunset Lock are visual only: boats float on the flat game water and the game clock keeps running.
- The Nether and the End use simplified fog and sky.
- Built and tested on Iris for Fabric. OptiFine is not supported.

## Building from source

```
python build.py
```

This writes `dist/The-Stxry-Shader-v<VERSION>.zip`, the shader pack ready for the `shaderpacks` folder. To ship a release, bump `VERSION` and the version line in `shaders/lang/en_us.lang`, add a `CHANGELOG.md` entry, then push a `v<VERSION>` tag. GitHub Actions builds the zip and attaches it to the release.

### Layout

```
shaders/
  shaders.properties    presets, menu, buffers and pass toggles
  block.properties      material IDs (water, leaves, glass, metals, light sources ...)
  lang/en_us.lang       option names and tooltips
  lib/                  shared code: atmosphere, clouds, shadows, water, PBR ...
  program/              shared gbuffer programs (solid, translucent, forward, overlay)
  deferred*.fsh         sky LUT, cloud shadows, clouds, cloud panorama, lighting
  composite*.fsh        water and reflections, god rays and fog, TAA, DOF, bloom
  final.fsh             tonemapping and grading
```

## Credits

The techniques draw on published graphics research, including Hillaire's sky-view LUT, Wrenninge's multiple-scattering approximation for clouds, Fernando's PCSS, Karis's temporal AA and Sobotka's AgX tonemapper.

## License

[MIT](LICENSE). Use it, learn from it, fork it, and include it in modpacks.
