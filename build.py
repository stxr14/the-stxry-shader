"""Build the release:  python build.py  ->  dist/The-Stxry-Shader-v<VERSION>.mrpack

A Modrinth modpack: Minecraft + Fabric, with Sodium and Iris listed by their Modrinth
download URL and hash (the launcher fetches them), and the shader pack plus an Iris config
that switches it on shipped as overrides.
"""
import io, json, pathlib, re, sys, zipfile

ROOT = pathlib.Path(__file__).resolve().parent
version = (ROOT / "VERSION").read_text().strip()

# the in-game menu shows the version too: keep them in step
lang = (ROOT / "shaders/lang/en_us.lang").read_text(encoding="utf-8")
shown = re.search(r"^value\.STXRY_VERSION\.0=.*?v([\d.]+)\s*$", lang, re.M)
if not shown or shown.group(1) != version:
    sys.exit(f"VERSION is {version} but the in-game menu shows {shown.group(1) if shown else '?'}: update shaders/lang/en_us.lang")

# The shader pack, built in memory. Its file name has no version in it, so Iris keeps the
# player's selection and their tweaked settings when the modpack updates.
SHADERPACK = "The-Stxry-Shader.zip"
files = sorted(p for p in (ROOT / "shaders").rglob("*") if p.is_file())
buf = io.BytesIO()
with zipfile.ZipFile(buf, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
    for p in files:
        z.write(p, p.relative_to(ROOT).as_posix())  # forward slashes, as Iris requires
    z.write(ROOT / "LICENSE", "LICENSE")

index = json.loads((ROOT / "modpack/modrinth.index.json").read_text(encoding="utf-8"))
index["versionId"] = version
iris_cfg = (ROOT / "modpack/iris.properties").read_text(encoding="utf-8").replace("{SHADERPACK}", SHADERPACK)

pack = ROOT / "dist" / f"The-Stxry-Shader-v{version}.mrpack"
pack.parent.mkdir(exist_ok=True)
with zipfile.ZipFile(pack, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
    z.writestr("modrinth.index.json", json.dumps(index, indent=2))
    z.writestr(f"overrides/shaderpacks/{SHADERPACK}", buf.getvalue(), compress_type=zipfile.ZIP_STORED)
    z.writestr("overrides/config/iris.properties", iris_cfg)
print(f"{pack.relative_to(ROOT)}  ({len(files)} shader files, {len(index['files'])} mods, {pack.stat().st_size:,} bytes)")
