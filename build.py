"""Only package authored content. Keep lab scripts and game files out."""
from io import BytesIO
from pathlib import Path
from tempfile import NamedTemporaryFile
from zipfile import ZipFile, ZipInfo, ZIP_DEFLATED
import json
from content import catalog
from overdrive import tuning, pet_scene
from sounds import LENGTHS, samples

ROOT = Path(__file__).resolve().parent


def build():
    src = ROOT / "src"
    spec = json.loads((src / "manifest.json").read_text(encoding="utf-8"))
    ident = f"{spec['namespace']}-{spec['name']}"
    out = ROOT / "dist" / f"{ident}-{spec['version_number']}.zip"
    out.parent.mkdir(exist_ok=True)
    members = [src / "manifest.json", src / "mod_main.gd"]
    data = catalog()
    members += [src / "radio" / f"{stem}.gd" for stem in
                ("archive", "battle", "panel", "draft", "telemetry", "controls", "pad_panel", "request_panel")]
    for stem in ("wrench", "nursery", "ember", "mitt", "prism"):
        members.extend([src / (stem + ".tres"), ROOT / "art" / (stem + ".png")])
    prefix = f"mods-unpacked/{ident}"
    expected = {f"{prefix}/catalog.json": json.dumps(data, ensure_ascii=False, separators=(",", ":")).encode("utf-8")}
    drive = tuning()
    expected[f"{prefix}/tuning.json"] = json.dumps(drive, ensure_ascii=False, separators=(",", ":")).encode("utf-8")
    members += [src / "drive" / f"{stem}.gd" for stem in
                ("stat_rules", "wild_tip", "shop_weights", "shop_limits", "bounties", "trinkets", "armory", "pilot", "weapons", "companion", "pet_tracks", "spectacle", "skill_fx", "surge", "encore")]
    parts = (ROOT / "art/radio/cast_parts.png").read_bytes()
    if parts[16:24] != (768).to_bytes(4, "big") + (768).to_bytes(4, "big"):
        raise ValueError("Expected a 4 × 4 atlas of cast animation parts")
    expected[f"{prefix}/art/cast_parts.png"] = parts
    for cue in LENGTHS:
        expected[f"{prefix}/audio/{cue}.pcm"] = samples(cue)
    for pet in drive["pets"]:
        expected[f"{prefix}/drive/{pet['key']}.tscn"] = pet_scene(pet["key"]).encode("utf-8")
        book = ROOT / "art/motions" / (pet["key"] + ".png")
        pixels = book.read_bytes()
        if not pixels.startswith(b"\x89PNG\r\n\x1a\n") or pixels[16:24] != (640).to_bytes(4, "big") + (960).to_bytes(4, "big"):
            raise ValueError(f"Expected a four by six pet atlas: {book}")
        expected[f"{prefix}/motions/{book.name}"] = pixels
    for row in data["entries"] + drive["rules"] + drive["arms"] + drive["pets"]:
        for part in ("", "_hat", "_face") if row.get("kind") == "hero" else (("", "_hand") if "source" in row else ("",)):
            file = ROOT / "art" / "radio" / (row["key"] + part + ".png")
            raw = file.read_bytes()
            size = 150 if part in ("_hat", "_face") else 128
            if not raw.startswith(b"\x89PNG\r\n\x1a\n") or raw[16:24] != size.to_bytes(4, "big") * 2:
                raise ValueError(f"Unexpected icon format: {file}")
            expected[f"{prefix}/art/{file.name}"] = raw
    for file in members:
        data = file.read_bytes()
        if file.suffix != ".png":
            data = data.replace(b"\r\n", b"\n")
        expected[f"{prefix}/{file.relative_to(src).as_posix() if file.is_relative_to(src) else file.name}"] = data
    expected[f"{prefix}/LICENSE.txt"] = (ROOT / "LICENSE").read_bytes().replace(b"\r\n", b"\n")
    buffer = BytesIO()
    with ZipFile(buffer, "w") as archive:
        for name, data in expected.items():
            archive.writestr(ZipInfo(name), data, compress_type=ZIP_DEFLATED)
    with ZipFile(buffer) as archive:
        if archive.testzip() or archive.namelist() != list(expected):
            raise ValueError("Bad archive structure")
        for name, data in expected.items():
            if archive.read(name) != data:
                raise ValueError(f"Unexpected ZIP content: {name}")
    payload = buffer.getvalue()
    if not out.is_file() or out.read_bytes() != payload:
        with NamedTemporaryFile(dir=out.parent, delete=False) as stream:
            stream.write(payload)
        Path(stream.name).replace(out)
    return out


if __name__ == "__main__":
    print(build())
