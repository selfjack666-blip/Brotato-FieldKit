"""Optional migration check on a local backup. Never test in the live profile."""
from argparse import ArgumentParser
import json
from pathlib import Path
import sys
from tempfile import TemporaryDirectory

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))
import lab
from overdrive import tuning
from verify import validate_build


def signatures(items):
    return sorted(row["my_id"] + "#" + str(int(row["tier"])) for row in items)


def main():
    parser = ArgumentParser()
    parser.add_argument("backup", type=Path, help="directory with a copy of run_v3_0.json and save_v3_0.json")
    args = parser.parse_args()
    source = args.backup.resolve(strict=True)
    files = [source / name for name in ("run_v3_0.json", "save_v3_0.json")]
    contents = {f.name: f.read_bytes() for f in files}
    state = json.loads(contents[files[0].name])["current_run_state"]
    if not state["has_run_state"] or state["is_coop_run"] or len(state["players_data"]) != 1:
        raise ValueError("Choose a backup of an unfinished solo run")
    player = state["players_data"][0]
    stakes = {"item_fieldkit_" + row["key"] for row in tuning()["rules"] if "risk" in row}
    expected = dict(wave=state["current_wave"], danger=state["current_difficulty"], zone=state["current_zone"],
                    stakes=sum(item["my_id"] in stakes for item in player["items"]),
                    legacy="spudlab_fieldkit_skills_v1" not in state,
                    gold=player["gold"], items=signatures(player["items"]), weapons=signatures(player["weapons"]),
                    stock=signatures(slot[0] for slot in state["shop_items"][0] if slot and slot[0]))
    lab.HARNESS = "lab/fieldkit34-copy"
    package = lab.stage(lab.PROJECT)
    digest = validate_build(package)
    folder = lab.PROJECT / lab.HARNESS
    text = (ROOT / "tests/challenges/run_copy.gd").read_text(encoding="utf-8")
    (folder / "run_copy.gd").write_text(text.replace("res://lab/", "res://"+lab.HARNESS+"/"), encoding="utf-8")
    scene = folder / "requests.tscn"
    body = scene.read_text(encoding="utf-8")
    assert body.count("/requests.gd") == 1
    scene.write_text(body.replace("/requests.gd", "/run_copy.gd"), encoding="utf-8")
    lab.V1.mkdir(exist_ok=True, parents=True)
    with TemporaryDirectory(dir=lab.V1, prefix="fieldkit-copy-") as temp:
        lab.V1 = Path(temp)
        profile = lab.V1 / "requests" / "Roaming/BrotatoBallastLab"
        store = profile / "user"
        store.mkdir(parents=True)
        for name, data in contents.items():
            (store / name).write_bytes(data)
        (profile / "expected.json").write_text(json.dumps(expected), encoding="utf-8")
        try:
            checks = lab.run("requests", lab.PROJECT, package, False)
        except Exception:
            # Even in failure reports, avoid copying player data or printing file paths.
            engine_log = profile / "logs/godot.log"
            if engine_log.exists():
                lines = engine_log.read_text(encoding="utf-8", errors="replace").splitlines()
                for line in lines:
                    if line.startswith(("CHECK OK ", "CHECK FAIL ", "RESULT requests", "SCRIPT ERROR:")):
                        print(line[:170])
                    if " at: " in line and "run_copy.gd:" in line:
                        print("Harness line", line.split("run_copy.gd:", 1)[1].split(")", 1)[0])
            raise RuntimeError("Copy did not pass the compatibility check") from None
        finally:
            if any(f.read_bytes() != contents[f.name] for f in files):
                raise RuntimeError("Backup files changed during the test")
    assert validate_build(package) == digest
    print(f"PASS native restore, request preview and next wave, {checks} checks, original files unchanged, package {digest}")


if __name__ == "__main__":
    main()
