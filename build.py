"""Only package authored content. Keep lab scripts and game files out."""
from pathlib import Path
from zipfile import ZipFile, ZipInfo, ZIP_DEFLATED
import json

ROOT = Path(__file__).resolve().parent


def build():
    src = ROOT / "src"
    spec = json.loads((src / "manifest.json").read_text(encoding="utf-8"))
    ident = f"{spec['namespace']}-{spec['name']}"
    out = ROOT / "dist" / f"{ident}-{spec['version_number']}.zip"
    out.parent.mkdir(exist_ok=True)
    members = [src / "manifest.json", src / "mod_main.gd"]
    for stem in ("wrench", "nursery", "ember", "mitt", "prism"):
        members.extend([src / (stem + ".tres"), ROOT / "art" / (stem + ".png")])
    expected = {}
    for file in members:
        data = file.read_bytes()
        if file.suffix != ".png":
            data = data.replace(b"\r\n", b"\n")
        expected[f"mods-unpacked/{ident}/{file.name}"] = data
    with ZipFile(out, "w") as archive:
        for name, data in expected.items():
            archive.writestr(ZipInfo(name), data, compress_type=ZIP_DEFLATED)
    with ZipFile(out) as archive:
        if archive.testzip() or archive.namelist() != list(expected):
            raise ValueError("Bad archive structure")
        for name, data in expected.items():
            if archive.read(name) != data:
                raise ValueError(f"Unexpected ZIP content: {name}")
    return out


if __name__ == "__main__":
    print(build())
