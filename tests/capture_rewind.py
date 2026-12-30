"""Record one silent, half-speed rewind lesson from the installed lab tools."""
from argparse import ArgumentParser
from hashlib import sha256
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
from tempfile import TemporaryDirectory
from zipfile import ZipFile

from capture_skills import FLAGS, FPS, ROOT, lab, stage


def record(package, tmp, folder, log):
    harness = "res://" + folder.relative_to(lab.PROJECT).as_posix() + "/"
    for name in ("radio.gd", "capture/opening.gd", "capture/rewind.gd", "radio.tscn"):
        text = (ROOT / "tests" / name).read_text(encoding="utf-8")
        if name.endswith(".tscn"):
            text = text.replace("/radio.gd", "/rewind.gd")
        (folder / Path(name).name).write_text(text.replace("res://lab/", harness), encoding="utf-8")
    env = dict(os.environ, FIELDKIT_CASE="rewindfilm")
    for var, sub in [("APPDATA", "Roaming"), ("LOCALAPPDATA", "Local"), ("TMP", "Temp"), ("TEMP", "Temp")]:
        (tmp / sub).mkdir(exist_ok=True)
        env[var] = str(tmp / sub)
    profile = tmp / "Roaming/BrotatoBallastLab"
    (profile / "logs").mkdir(parents=True)
    frames = profile / "frames"
    frames.mkdir()
    mods = tmp / "mods"
    mods.mkdir()
    copied = mods / package.name
    shutil.copyfile(package, copied)
    digest = sha256(copied.read_bytes()).hexdigest()
    with ZipFile(copied) as archive:
        manifest = json.loads(archive.read("mods-unpacked/SpudLab-FieldKit/manifest.json"))
        assert package.stem == "SpudLab-FieldKit-" + manifest["version_number"]
        assert archive.testzip() is None
    cmd = [str(lab.EDITOR), "--path", str(lab.PROJECT), "--language", "zh",
           "--resolution", "1280x720", "--no-window", "--audio-driver", "Dummy",
           "--fixed-fps", str(FPS), "--mods-path=" + mods.as_posix(), harness + "radio.tscn"]
    print("Recording", package.name, digest, flush=True)
    with log.open("wb") as stream:
        result = subprocess.run(cmd, cwd=lab.PROJECT, env=env, stdout=stream,
                                stderr=subprocess.STDOUT, timeout=125, creationflags=FLAGS)
    record = log.read_bytes().decode("utf-8", "replace")
    messages = [s for s in record.splitlines() if s.startswith(("REWIND ", "CHECK ", "SCRIPT ERROR", "RESULT "))]
    print("\n".join(messages), flush=True)
    if result.returncode or "RESULT rewindfilm failures=0" not in messages or "SCRIPT ERROR" in record:
        raise RuntimeError("Inspect " + str(log))
    assert sha256(package.read_bytes()).hexdigest() == digest
    return frames, digest, messages


def main():
    revision = json.loads((ROOT / "src/manifest.json").read_text(encoding="utf-8"))["version_number"]
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("--package", type=Path, default=ROOT / "dist" / f"SpudLab-FieldKit-{revision}.zip")
    parser.add_argument("--out", type=Path, default=ROOT / "local/playtest-341")
    args = parser.parse_args()
    if not all(shutil.which(key) for key in ("ffmpeg", "ffprobe")):
        raise RuntimeError("Add ffmpeg and ffprobe to PATH")
    if not args.package.is_file():
        raise FileNotFoundError(f"Build the package first with verify.py --check: {args.package}")
    out = args.out
    out.mkdir(exist_ok=True, parents=True)
    lab.V1.mkdir(exist_ok=True, parents=True)
    with TemporaryDirectory(dir=lab.V1, prefix="rewind-") as temp, stage() as harness:
        tmp = Path(temp)
        frames, digest, messages = record(args.package, tmp, Path(harness), out / "rewind.log")
        summary = next(line for line in messages if line.startswith("REWIND "))
        shots = {k: int(v) for k, v in re.findall(r"(\w+)=(\d+)", summary)}
        count = shots["frames"]
        assert 5 * FPS <= count <= 9 * FPS and count == len(list(frames.glob("*.png")))
        assert 0 < shots["hit"] < shots["press"] <= shots["return"] < count - 20
        clip = tmp / "rewind.mp4"
        subprocess.run(["ffmpeg", "-nostdin", "-hide_banner", "-loglevel", "error",
                        "-framerate", str(FPS), "-i", str(frames / "%05d.png"), "-an",
                        "-c:v", "libx264", "-threads", "3", "-preset", "fast", "-crf", "16",
                        "-pix_fmt", "yuv420p", "-movflags", "+faststart", str(clip)],
                       check=True, creationflags=FLAGS, timeout=90)
        streams = json.loads(subprocess.check_output(["ffprobe", "-v", "error", "-of", "json",
            "-show_entries", "stream=codec_name,codec_type,width,height,nb_frames,duration", str(clip)],
            creationflags=FLAGS, timeout=20))["streams"]
        assert len(streams) == 1 and streams[0]["codec_name"] == "h264"
        assert (streams[0]["width"], streams[0]["height"], int(streams[0]["nb_frames"])) == (1280, 720, count)
        for key, frame in [("before", shots["press"] - 10), ("after", shots["return"] + 7)]:
            shutil.copyfile(frames / f"{frame:05d}.png", out / f"rewind-{key}.png")
        shutil.copyfile(clip, out / clip.name)
        proof = dict(sha256=digest, video=streams[0], frames=shots,
                     clip_sha256=sha256(clip.read_bytes()).hexdigest(), events=messages)
        (out / "rewind.json").write_text(json.dumps(proof, indent=2), encoding="utf-8")
        print(out / clip.name, streams[0])


if __name__ == "__main__":
    main()
