"""Build the release:  python build.py  ->  dist/The-Stxry-Shader-v<VERSION>.zip

The shader pack, with shaders/ at the zip root as Iris expects. Players need Iris
(Sodium recommended) and drop this zip into their shaderpacks folder.
"""
import pathlib, re, sys, zipfile

ROOT = pathlib.Path(__file__).resolve().parent
version = (ROOT / "VERSION").read_text().strip()

# the in-game menu shows the version too: keep them in step
lang = (ROOT / "shaders/lang/en_us.lang").read_text(encoding="utf-8")
shown = re.search(r"^value\.STXRY_VERSION\.0=.*?v([\d.]+)\s*$", lang, re.M)
if not shown or shown.group(1) != version:
    sys.exit(f"VERSION is {version} but the in-game menu shows {shown.group(1) if shown else '?'}: update shaders/lang/en_us.lang")

out = ROOT / "dist" / f"The-Stxry-Shader-v{version}.zip"
out.parent.mkdir(exist_ok=True)
files = sorted(p for p in (ROOT / "shaders").rglob("*") if p.is_file())
with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
    for p in files:
        z.write(p, p.relative_to(ROOT).as_posix())  # forward slashes, as Iris requires
    z.write(ROOT / "LICENSE", "LICENSE")
print(f"{out.relative_to(ROOT)}  ({len(files)} files, {out.stat().st_size:,} bytes)")
