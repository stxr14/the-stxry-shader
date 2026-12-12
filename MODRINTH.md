<!--
  Modrinth listing kit for The Stxry Shader (a modpack).
  Everything between the "PAGE" markers is the project description: paste it into
  Modrinth -> project settings -> Description. The rest is for the other fields.

  Name:        The Stxry Shader
  URL slug:    the-stxry-shader
  Type:        Modpack
  Summary:     Ultra-realistic Minecraft in one click: Iris and Sodium with The Stxry Shader already switched on. Physically based sky, volumetric clouds and god rays, refractive water with rolling waves, and soft colored shadows.
  Icon:        assets/icon.png
  Loaders:     Fabric
  Versions:    26.4
  Categories:  Lightweight, Optimization
  License:     MIT
  Source:      https://github.com/stxr14/the-stxry-shader
  Issues:      https://github.com/stxr14/the-stxry-shader/issues
  Upload:      dist/The-Stxry-Shader-v1.0.0.mrpack (run `python build.py`), version number 1.0.0,
               release channel Release, changelog = the v1.0.0 section of CHANGELOG.md
  Gallery:     add a few in-game screenshots: a sunset over the ocean, god rays in a forest,
               underwater looking up, and a rainy shoreline
-->

<!-- PAGE -->
# 🌅 The Stxry Shader

**Ultra realism for Minecraft, in one click.** Iris and Sodium with a physically based shader pack already switched on, built to push a modern GPU: a real atmosphere, volumetric clouds and god rays, refractive water with a rolling swell, and soft colored shadows.

## ✨ Features

### Sky & light
- **Physically based atmosphere**: real Rayleigh, Mie and ozone scattering, with the planet's shadow rising at dusk
- **Sunset Lock**: keep the world at golden hour forever, with adjustable sun height and direction
- **Volumetric clouds**: multiple scattering, moving cloud shadows, and clouds in every reflection
- **God rays**: beams of light through trees, past buildings, out of caves and down from the clouds

### Water
- Refraction, depth-based color, and Snell's window when you look up from below
- A **rolling swell** that actually moves the surface, with choppy waves and wind ripples on top
- Caustics, shoreline foam, rain ripples, glowing wave crests and a sun-glitter path

### Surfaces & shadows
- Soft shadows that are sharp at contact, up to a 16K shadow map, with stained glass tint
- Light glowing through leaves, ambient occlusion, emissive blocks and rain puddles
- Automatic normal and specular maps, plus full **LabPBR** resource pack support

### Camera
- Temporal anti-aliasing, auto exposure, bloom, bokeh depth of field, and AgX / ACES tonemapping

## ⚙️ Presets

| Preset | For |
|---|---|
| **High** | Mid-range GPUs (RTX 3060 / RX 6600 class) |
| **Ultra** | RTX 5070 at 1440p (default) |
| **INSANE** | High-end GPUs: 8K shadows, depth of field |
| **MELTDOWN** | Screenshots only: 16K shadows and 512 samples of everything |

Every setting has a tooltip in the menu.

## 📦 Install
1. Install this modpack in the **Modrinth App** (or any launcher that imports `.mrpack` files).
2. Press **Play**. Fabric, Sodium and Iris are set up and the shader is already on.

To change presets or settings: **Options → Video Settings → Shader Packs → Shader Pack Settings**.

💡 Pairs beautifully with a 64x resource pack. LabPBR packs unlock the full material system.

## 📝 Notes
- Waves and Sunset Lock are visual only: the game's water and clock don't change.
- Iris only: OptiFine is not supported.

## 💻 Open source
MIT licensed on [GitHub](https://github.com/stxr14/the-stxry-shader). Bug reports, ideas and pull requests are welcome.
<!-- /PAGE -->
