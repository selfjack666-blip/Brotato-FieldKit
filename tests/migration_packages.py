"""Recover the original migration inputs from this project's local Git history."""
from argparse import ArgumentParser
from hashlib import sha256
from io import BytesIO
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parents[1]
# Each fixture is the exact ZIP used to write a run on the older version.
RELEASES = {
    "3.3.0": ("4e92e2645b0d65ca3eb84bdb816ebf76586248e9", "a105857e3a37c7a5e4075adc1eedeb7778431263304327d5b20cfd10314e7c0e"),
    "1.0.0": ("2900e6e2081f83a5554bd726f0409d900de0635c", "dd703ab45fcdd4eac7c86c81ee636c2fdf4c29396c6077577ecb64c23fcf0c53"),
    "2.0.0": ("7723fec00301508d41a87eaf35d2da9d0b07d0f5", "96bc793a126569928f6df149f789706fe0f9744529a62178383a6a1aa426480c"),
    "3.0.0": ("09bc35ef41e1b8bf22d9fa9a4898eabf369f4e50", "77f0d11fdec89fbe0d054875de98783d602b3a5bbfbd341bdd51d7b41e14b58e"),
    "3.1.0": ("05e949a99eef9d1e1aab8b78b74325de7afcd865", "6a55253f09e91ef7958aca6305dd5fb89ee774d3b71c7f0f37cf25809fcdf00f"),
    "3.2.0": ("8e88c1ec13455e1d93bcc7487f14d8a0312be975", "289595fd8511758cf713be82bb3d0cc464de884c07ce24bd7e3a7d6223443a39"),
}


def build_snapshot(commit, filename):
    raw = subprocess.check_output(
        ["git", "--no-replace-objects", "archive", "--format=zip", commit], cwd=ROOT)
    with TemporaryDirectory(prefix="fieldkit-build-") as tmp:
        with ZipFile(BytesIO(raw)) as tree:
            tree.extractall(tmp)
        subprocess.run([sys.executable, "-E", "-s", "-B", "-X", "utf8", "build.py"],
                       cwd=tmp, stdout=subprocess.DEVNULL, check=True, timeout=90)
        return (Path(tmp) / "dist" / filename).read_bytes()


def prepare(dest, verify_all=False):
    dest.mkdir(parents=True, exist_ok=True)
    for version, (commit, digest) in RELEASES.items():
        package = dest / f"SpudLab-FieldKit-{version}.zip"
        existed = package.exists()
        if existed and sha256(package.read_bytes()).hexdigest() != digest:
            raise ValueError(f"Different ZIP for {version}. Left the existing file unchanged.")
        if not existed or verify_all:
            payload = build_snapshot(commit, package.name)
            if sha256(payload).hexdigest() != digest:
                raise ValueError(f"Unrecognised build for {version}. Check Python and zlib before continuing.")
            if not existed:
                with package.open("xb") as out:
                    out.write(payload)
        print("Verified" if existed else "Restored", version, digest[:12], flush=True)


if __name__ == "__main__":
    parser = ArgumentParser()
    parser.add_argument("--verify-all", action="store_true", help="Also rebuild existing archives in a temporary directory")
    prepare(ROOT / "dist", parser.parse_args().verify_all)
