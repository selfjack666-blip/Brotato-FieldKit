"""Run the mod in the isolated local Brotato development project, never Steam."""
import argparse
import os
from pathlib import Path
import shutil
import subprocess
from build import ROOT, build

LOCAL = ROOT.parent / "Brotato-Modding" / "local"
PROJECT = LOCAL / "project"
EDITOR = LOCAL / "tools/godot37/Godot_v3.7-dev1_win64.exe"


def stage(project):
    # This runner must not target a retail or Steam installation.
    config = (project / "project.godot").read_text(encoding="utf-8-sig")
    if ('config/custom_user_dir_name="BrotatoBallastLab"' not in config
            or '_custom_features="steam"' in config or (project / "Brotato.exe").exists()):
        raise RuntimeError("Expected the isolated BrotatoBallastLab editor project")
    if not EDITOR.is_file():
        raise FileNotFoundError(EDITOR)
    (project / "lab").mkdir(exist_ok=True)
    package = build()
    if any(path != package for path in package.parent.glob("*.zip")):
        raise RuntimeError("Keep just the current Field Kit ZIP in dist.")
    for name in ("fieldkit.gd", "fieldkit.tscn"):
        shutil.copyfile(ROOT / "tests" / name, project / "lab" / name)
    return package


def run(mode, project):
    automated = mode in ("buy", "resume", "check_demo")
    profile = LOCAL / "fieldkit" / ("profile" if automated else mode)
    env = os.environ.copy()
    for key, folder in [("APPDATA", "Roaming"), ("LOCALAPPDATA", "Local"), ("TEMP", "Temp"), ("TMP", "Temp")]:
        target = profile / folder
        target.mkdir(exist_ok=True, parents=True)
        env[key] = str(target)
    (profile / "Roaming/BrotatoBallastLab/logs").mkdir(exist_ok=True, parents=True)
    env["FIELDKIT_CASE"] = mode
    args = [str(EDITOR), "--path", str(project), "--language", "zh",
            "--mods-path=" + (ROOT / "dist").as_posix()]
    if mode == "editor":
        args += ["--editor"]
    else:
        args += ["--resolution", "1280x720", "--audio-driver", "Dummy"]
        if automated:
            args += ["--no-window"]
        if mode != "play":
            args += ["res://lab/fieldkit.tscn"]
    log = LOCAL / "fieldkit" / "logs" / f"{mode}.log"
    log.parent.mkdir(exist_ok=True)
    with log.open("wb") as stream:
        proc = subprocess.Popen(args, env=env, cwd=project, stdout=stream,
                                stderr=subprocess.STDOUT, creationflags=subprocess.CREATE_NO_WINDOW)
        if not automated:
            return
        try:
            rc = proc.wait(timeout=150)
        except subprocess.TimeoutExpired:
            proc.kill()
            proc.wait()
            raise
    output = log.read_bytes().decode("utf-8", errors="replace")
    for line in output.splitlines():
        if line.startswith(("CHECK", "STATS", "SMG", "NATURAL", "CAPPED", "BATTLE", "RESULT", "SCRIPT ERROR")):
            print(line, flush=True)
    if (rc != 0 or f"RESULT {mode} failures=0" not in output
            or "SCRIPT ERROR" in output or "CHECK FAIL" in output
            or output.count("SpudLab-FieldKit: Registered item_spudlab_") != 5):
        raise RuntimeError(f"Failed {mode}. See {log}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("mode", choices=["demo", "test", "check_demo", "play", "editor", "stage"])
    choice = parser.parse_args().mode
    target = LOCAL / "editor-project" if choice == "editor" else PROJECT
    print(stage(target), flush=True)
    if choice == "test":
        run("buy", target)
        run("resume", target)
    elif choice != "stage":
        run(choice, target)
