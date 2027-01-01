"""Build the two GitHub downloads from a fixed list of distributable files."""
from hashlib import sha256
from io import BytesIO
import json
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo

from build import ROOT, build
from guide import generate
from verify import validate_build


def package():
    raw = build()
    digest = validate_build(raw)
    version = json.loads((ROOT / "src/manifest.json").read_text(encoding="utf-8"))["version_number"]
    public = ROOT / "dist/public"
    public.mkdir(parents=True, exist_ok=True)

    def render(filename):
        text = (ROOT / "packaging" / filename).read_text(encoding="utf-8")
        text = text.replace("@MOD@", raw.name).replace("@HASH@", digest).replace("@VERSION@", version)
        return text.replace("\n", "\r\n")

    installer = render("Install.cmd.in")
    if len(installer.encode("utf-8")) >= 8000:
        raise ValueError("Installer exceeds the cmd.exe command length budget")
    files = {
        raw.name: raw.read_bytes(),
        "Install.cmd": installer.encode("utf-8"),
        "安装说明.txt": render("install.txt").encode("utf-8-sig"),
        "LICENSE.txt": (ROOT / "LICENSE").read_text(encoding="utf-8").encode("utf-8"),
        "荒野电台图鉴.html": generate().read_bytes(),
    }
    buffer = BytesIO()
    with ZipFile(buffer, "w") as archive:
        for name, data in files.items():
            archive.writestr(ZipInfo(name), data, compress_type=ZIP_DEFLATED)
    with ZipFile(buffer) as archive:
        assert archive.namelist() == list(files)
        for name, data in files.items():
            assert archive.read(name) == data, name
    assets = {"FieldKit-Windows.zip": buffer.getvalue(), raw.name: files[raw.name]}
    lines = []
    for name, data in assets.items():
        (public / name).write_bytes(data)
        lines.append(f"{sha256(data).hexdigest()}  {name}\n")
    checksums = "".join(lines)
    (public / "SHA256SUMS.txt").write_text(checksums, encoding="ascii", newline="\n")
    print(checksums, end="")


if __name__ == "__main__":
    package()
