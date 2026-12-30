"""Run the mod in the isolated local Brotato development project, never Steam."""
import argparse
import os
from pathlib import Path
import shutil
import subprocess
import time
from build import ROOT, build

LOCAL = ROOT.parent / "Brotato-Modding" / "local"
PROJECT = LOCAL / "project-1208"
if not (PROJECT / "project.godot").is_file():
    PROJECT = LOCAL / "project"
EDITOR = LOCAL / "tools/godot37/Godot_v3.7-dev1_win64.exe"
DRIVE = ("pets", "kennel", "pets_again", "forge", "odds", "flight", "arsenal", "v2seed", "v2resume", "v3seed", "v3resume",
         "drive_shop", "overclock", "pad", "red", "restore_probe", "drive_tour")
ENCORE = ("encore", "finishers", "circuit", "v30seed", "v30resume", "tune", "tune_again", "assists")
WILD = ("wild", "wild_shop", "wild_reload", "v31seed", "v31resume", "gadgets", "choreography", "bonds", "glass_cannon", "practice")
CONTROLLER = ("pad_menu","pad_shop","pad_load","pad_flight","pad_pair","pad_native","pad_trade")
REQUESTS = ("partners", "trinkets", "trinkets_reload", "skills", "lottery", "lottery_reload", "radio_entry", "quota", "v33seed", "v33resume", "request_odds", "requests", "request_shop", "request_preview", "v32seed", "v32resume")
AUTOMATED = DRIVE + ENCORE + WILD + CONTROLLER + REQUESTS + ("buy", "resume", "check_demo", "crew", "draft", "rejoin", "market", "showcase", "buddy",
             "visual", "route", "check_radio", "arena", "legacy", "v1seed", "field", "expedition", "stress",
             "native", "handoff", "repeat", "tour", "edges", "slam", "signature", "check_casts", "control", "loaded",
             "listener", "listen_again")
V1 = LOCAL / "fieldkit"
HARNESS = "lab/fieldkit34"  # keep previous checkpoint scripts separate


def sync_file(source, target):
    if not target.is_file() or source.read_bytes() != target.read_bytes():
        shutil.copyfile(source, target)


def stage(project):
    # This runner must not target a retail or Steam installation.
    config = (project / "project.godot").read_text(encoding="utf-8-sig")
    if ('config/custom_user_dir_name="BrotatoBallastLab"' not in config
            or '_custom_features="steam"' in config or (project / "Brotato.exe").exists()):
        raise RuntimeError("Expected the isolated BrotatoBallastLab editor project")
    if not EDITOR.is_file():
        raise FileNotFoundError(EDITOR)
    (project / HARNESS).mkdir(exist_ok=True, parents=True)
    package = build()
    for name in ("fieldkit.gd", "fieldkit.tscn", "radio.gd", "radio.tscn", "briefing.gd",
                 "drive.gd", "drive.tscn", "encore.gd", "encore.tscn", "wild.gd", "wild.tscn",
                 "controller.gd","controller.tscn","requests.gd","requests.tscn"):
        path = ROOT / "tests" / name
        data = path.read_bytes().replace(b"res://lab/", ("res://"+HARNESS+"/").encode())
        dst = project / HARNESS / name
        if not dst.is_file() or dst.read_bytes() != data:
            dst.write_bytes(data)
    return package


def profile_for(mode):
    return {"buy":"profile", "resume":"profile", "check_demo":"profile",
             "draft":"signal_save", "rejoin":"signal_save", "v1seed":"old_save", "legacy":"old_save",
             "handoff":"mix_save", "repeat":"mix_save",
             "listener":"listener_save", "listen_again":"listener_save",
             "v2seed":"v2_save", "v2resume":"v2_save", "v3seed":"v3_save", "v3resume":"v3_save",
             "v30seed":"v30_save", "v30resume":"v30_save",
             "v31seed":"v31_save", "v31resume":"v31_save",
             "v33seed":"v33_save", "v33resume":"v33_save",
             "v32seed":"v32_save", "v32resume":"v32_save",
             "wild_shop":"wild_save", "wild_reload":"wild_save",
             "lottery":"lottery_save", "lottery_reload":"lottery_save",
             "trinkets":"trinkets_save", "trinkets_reload":"trinkets_save",
             "pad_shop":"pad_save", "pad_load":"pad_save",
             "tune":"dial_save", "tune_again":"dial_save",
             "kennel":"pet_save", "pets_again":"pet_save"}.get(mode, mode)


def run(mode, project, package, verbose=True):
    automated = mode in AUTOMATED
    profile = V1 / profile_for(mode)
    if mode == "v1seed":
        package = ROOT / "dist/SpudLab-FieldKit-1.0.0.zip"
    elif mode == "v2seed":
        package = ROOT / "dist/SpudLab-FieldKit-2.0.0.zip"
    elif mode == "v30seed":
        package = ROOT / "dist/SpudLab-FieldKit-3.0.0.zip"
    elif mode == "v31seed":
        package = ROOT / "dist/SpudLab-FieldKit-3.1.0.zip"
    elif mode == "v32seed":
        package = ROOT / "dist/SpudLab-FieldKit-3.2.0.zip"
    elif mode == "v33seed":
        package = ROOT / "dist/SpudLab-FieldKit-3.3.0.zip"
    vanilla = mode == "control"
    mods = profile / "mods" / ("empty" if vanilla else package.stem)
    mods.mkdir(exist_ok=True, parents=True)
    if not vanilla:
        sync_file(package, mods / package.name)
    if len(list(mods.glob("*.zip"))) != (0 if vanilla else 1):
        raise RuntimeError(f"Unexpected additional mod in {mods}")
    env = os.environ.copy()
    for key, folder in [("APPDATA", "Roaming"), ("LOCALAPPDATA", "Local"), ("TEMP", "Temp"), ("TMP", "Temp")]:
        target = profile / folder
        target.mkdir(exist_ok=True, parents=True)
        env[key] = str(target)
    (profile / "Roaming/BrotatoBallastLab/logs").mkdir(exist_ok=True, parents=True)
    env["FIELDKIT_CASE"] = mode
    args = [str(EDITOR), "--path", str(project), "--language", "zh",
            "--mods-path=" + mods.as_posix()]
    if mode == "editor":
        args += ["--editor"]
    else:
        args += ["--resolution", "1280x720"]
        if automated or env.get("FIELDKIT_MUTE") == "1":
            args += ["--audio-driver", "Dummy"]
        if automated:
            args += ["--no-window"]
        if mode != "play":
            scene = "fieldkit" if mode in ("buy", "resume", "check_demo", "demo") else "radio"
            if mode in ENCORE or mode in DRIVE:
                scene = "encore" if mode in ENCORE else "drive"
            if mode in WILD:
                scene = "wild"
            if mode in CONTROLLER:
                scene = "controller"
            if mode in REQUESTS:
                scene = "requests"
            args += [f"res://{HARNESS}/{scene}.tscn"]
    log = V1 / "logs" / f"{mode}.log"
    log.parent.mkdir(exist_ok=True)
    engine_log = profile / "Roaming/BrotatoBallastLab/logs/godot.log"
    old_stamp = engine_log.stat().st_mtime_ns if engine_log.is_file() else None
    def fresh_errors():
        # Redirected stdout can lag behind Godot's native log on Windows.
        try:
            return (engine_log.stat().st_mtime_ns != old_stamp and
                    b"SCRIPT ERROR" in engine_log.read_bytes())
        except (FileNotFoundError, PermissionError):
            return False
    with log.open("wb") as stream:
        proc = subprocess.Popen(args, env=env, cwd=project, stdout=stream,
                                stderr=subprocess.STDOUT, creationflags=subprocess.CREATE_NO_WINDOW)
        if not automated:
            return
        try:
            timeout = 900 if mode in ("expedition", "stress", "tour", "drive_tour", "odds", "drive_shop", "request_odds") else 270
            until = time.monotonic() + timeout
            while proc.poll() is None:
                if time.monotonic() > until:
                    raise subprocess.TimeoutExpired(args, timeout)
                time.sleep(0.35)
                if b"SCRIPT ERROR" in log.read_bytes() or fresh_errors():
                    try:
                        proc.wait(timeout=2)
                    except subprocess.TimeoutExpired:
                        proc.kill()
                    break
            rc = proc.wait()
        except subprocess.TimeoutExpired:
            proc.kill()
            proc.wait()
            raise
    raw = log.read_bytes()
    try:
        output = raw.decode("utf-8")
    except UnicodeDecodeError:
        # The zh editor writes GBK on this machine even though the Windows
        # ANSI code page is Western. GB18030 also covers GBK.
        output = raw.decode("gb18030", errors="replace")
    for line in output.splitlines():
        if verbose and line.startswith(("CHECK", "STATS", "SMG", "NATURAL", "CAPPED", "BATTLE", "RESULT", "SCRIPT ERROR", "RADIO", "ARENA")):
            print(line, flush=True)
    if (rc != 0 or f"RESULT {mode} failures=0" not in output
            or "SCRIPT ERROR" in output or "CHECK FAIL" in output or fresh_errors()
            or output.count("SpudLab-FieldKit: Registered item_spudlab_") != (0 if vanilla else 5)
            or mode not in ("v1seed", "control") and "Radio catalog ready: 42" not in output
            or mode not in ("v1seed", "control", "v2seed") and
            ("Overdrive ready: %d rules / 24 weapons" % (12 if mode in ("v30seed","v31seed") else 42)) not in output):
        raise RuntimeError(f"Failed {mode}. See {log}")
    return sum(line.startswith("CHECK OK") for line in output.splitlines())


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("mode", choices=["demo", "test", "play", "editor", "stage", "radio", "rehearsal", *AUTOMATED])
    choice = parser.parse_args().mode
    target = LOCAL / "editor-project" if choice == "editor" else PROJECT
    package = stage(target)
    print(package, flush=True)
    if choice == "test":
        run("buy", target, package)
        run("resume", target, package)
    elif choice != "stage":
        run(choice, target, package)
