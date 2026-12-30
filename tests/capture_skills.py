"""Record six silent Q demonstrations in the isolated editor from a built ZIP."""
from argparse import ArgumentParser
from hashlib import sha256
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
from tempfile import TemporaryDirectory
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))
import lab

HEROES = ("arc", "rig", "bloom", "guard", "mark", "fuse")
FPS = 30
FLAGS = subprocess.CREATE_NO_WINDOW


def stage():
    # Require an existing isolated game. Never write into the retail game.
    config = (lab.PROJECT / "project.godot").read_text(encoding="utf-8-sig")
    if ('config/custom_user_dir_name="BrotatoBallastLab"' not in config
            or '_custom_features="steam"' in config or (lab.PROJECT / "Brotato.exe").exists()):
        raise RuntimeError("Expected the isolated BrotatoBallastLab editor project")
    if not lab.EDITOR.is_file():
        raise FileNotFoundError(lab.EDITOR)
    folder = lab.PROJECT / "lab"
    folder.mkdir(exist_ok=True)
    return TemporaryDirectory(prefix="capture-skills-", dir=folder)


def record(package, tmp, folder, log):
    harness = "res://" + folder.relative_to(lab.PROJECT).as_posix() + "/"
    for name in ("radio.gd", "capture/opening.gd", "capture/skills.gd", "radio.tscn"):
        script = (ROOT / "tests" / name).read_text(encoding="utf-8")
        if name.endswith(".tscn"):
            script = script.replace("/radio.gd", "/skills.gd")
        (folder / Path(name).name).write_text(script.replace("res://lab/", harness), encoding="utf-8")
    env = dict(os.environ, FIELDKIT_CASE="skillfilm")
    for var, sub in [("APPDATA", "Roaming"), ("LOCALAPPDATA", "Local"), ("TMP", "Temp"), ("TEMP", "Temp")]:
        (tmp / sub).mkdir(exist_ok=True)
        env[var] = str(tmp / sub)
    profile = tmp / "Roaming/BrotatoBallastLab"
    (profile / "logs").mkdir(parents=True)
    frames = profile / "frames"
    frames.mkdir()
    mods = tmp / "mods"
    mods.mkdir()
    staged = mods / package.name
    shutil.copyfile(package, staged)
    digest = sha256(staged.read_bytes()).hexdigest()
    with ZipFile(staged) as archive:
        manifest = json.loads(archive.read("mods-unpacked/SpudLab-FieldKit/manifest.json"))
        assert package.stem == "SpudLab-FieldKit-" + manifest["version_number"]
        assert archive.testzip() is None
    cmd = [str(lab.EDITOR), "--path", str(lab.PROJECT), "--language", "zh",
           "--resolution", "1280x720", "--no-window", "--audio-driver", "Dummy",
           "--fixed-fps", str(FPS), "--mods-path=" + mods.as_posix(), harness + "radio.tscn"]
    print("Recording", package.name, digest, flush=True)
    with log.open("wb") as stream:
        result = subprocess.run(cmd, cwd=lab.PROJECT, env=env, stdout=stream,
                                stderr=subprocess.STDOUT, timeout=240, creationflags=FLAGS)
    record = log.read_bytes().decode("utf-8", "replace")
    messages = [s for s in record.splitlines() if s.startswith(("SKILL ", "CHECK ", "SCRIPT ERROR", "RESULT "))]
    print("\n".join(messages), flush=True)
    if result.returncode or "RESULT skillfilm failures=0" not in messages or "SCRIPT ERROR" in record:
        raise RuntimeError("Inspect " + str(log))
    assert sha256(package.read_bytes()).hexdigest() == digest
    return frames, digest, messages


def encode(frames, messages, clip):
    shots = re.findall(r"SKILL (\w+) first=(\d+) press=(\d+) last=(\d+) impact=(\d+)", "\n".join(messages))
    assert [x[0] for x in shots] == list(HEROES)
    count = 0
    chapters = {}
    for key, first, press, last, impact in shots:
        assert int(first) == count and count < int(press) <= int(impact) < int(last)
        count = int(last) + 1
        chapters[key] = {"start": int(first) / FPS, "press": int(press) / FPS, "impact": int(impact) / FPS}
    assert len(list(frames.glob("*.png"))) == count
    subprocess.run(["ffmpeg", "-nostdin", "-hide_banner", "-loglevel", "error",
                    "-framerate", str(FPS), "-i", str(frames / "%05d.png"), "-an",
                    "-c:v", "libx264", "-threads", "3", "-preset", "fast", "-crf", "16",
                    "-pix_fmt", "yuv420p", "-movflags", "+faststart", str(clip)],
                   check=True, creationflags=FLAGS, timeout=180)
    meta = json.loads(subprocess.check_output(["ffprobe", "-v", "error", "-of", "json",
        "-show_entries", "stream=codec_name,codec_type,width,height,nb_frames,duration", str(clip)],
        creationflags=FLAGS, timeout=20))
    streams = meta["streams"]
    assert len(streams) == 1 and streams[0]["codec_name"] == "h264"
    assert (streams[0]["width"], streams[0]["height"], int(streams[0]["nb_frames"])) == (1280, 720, count)
    return streams[0], chapters


def main():
    revision = json.loads((ROOT / "src/manifest.json").read_text(encoding="utf-8"))["version_number"]
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("--package", type=Path, default=ROOT / "dist" / f"SpudLab-FieldKit-{revision}.zip",
                        help="Capture an already built ZIP without rebuilding it")
    parser.add_argument("--out", type=Path, default=ROOT / "local/playtest-341")
    args = parser.parse_args()
    if not all(shutil.which(key) for key in ("ffmpeg", "ffprobe")):
        raise RuntimeError("Add ffmpeg and ffprobe to PATH")
    if not args.package.is_file():
        raise FileNotFoundError(f"Build the package first with verify.py --check: {args.package}")
    lab.V1.mkdir(exist_ok=True, parents=True)
    out = args.out
    out.mkdir(exist_ok=True, parents=True)
    with TemporaryDirectory(dir=lab.V1, prefix="skills-") as temp, stage() as harness:
        tmp = Path(temp)
        frames, digest, messages = record(args.package, tmp, Path(harness), out / "skills.log")
        clip = tmp / "skills.mp4"
        video, chapters = encode(frames, messages, clip)
        for lane, offset in zip(HEROES, (18, 23, 18, 4, 5, 44)):
            lead = round(chapters[lane]["press"] * FPS)
            frame = lead + offset
            if lane == "guard":
                hit = round(chapters[lane]["impact"] * FPS)
                frame = hit + offset
                if hit > lead:
                    fall = lead + (hit - lead) // 2
                    shutil.copyfile(frames / f"{fall:05d}.png", out / "skills-guard-fall.png")
            shutil.copyfile(frames / f"{frame:05d}.png", out / f"skills-{lane}.png")
        shutil.copyfile(clip, out / clip.name)
        proof = dict(sha256=digest, video=video, chapters=chapters,
                     clip_sha256=sha256(clip.read_bytes()).hexdigest(), events=messages)
        (out / "skills.json").write_text(json.dumps(proof, indent=2), encoding="utf-8")
        print(out / clip.name, video)


if __name__ == "__main__":
    main()
