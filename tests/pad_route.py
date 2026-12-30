"""Play the opening through controller events and native menu focus in an isolated game."""
from argparse import ArgumentParser
from hashlib import sha256
import json
from pathlib import Path
import os
import sys

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))
import lab
from overdrive import ARMS
from verify import validate_build


def main():
    kits = {arm["lane"]:arm["key"] for arm in ARMS}
    parser = ArgumentParser()
    parser.add_argument("--hero",choices=["all",*kits],default="arc")
    choice = parser.parse_args().hero
    lab.HARNESS = "lab/fieldkit34-route"
    profiles = lab.V1 / "controller-route-340"
    package = lab.stage(lab.PROJECT)
    digest = validate_build(package)
    folder = lab.PROJECT / lab.HARNESS
    scene = folder / "controller.tscn"
    script = (ROOT / "tests/challenges/pad_route.gd").read_text(encoding="utf-8")
    assert not any(k in script for k in ["grab_focus(", "focus_player_control(", "emit_signal(",
                                        "RunData.add_", "Input.action_press(", "forced_shop_items"])
    (folder / "pad_route.gd").write_text(script.replace("res://lab/", "res://"+lab.HARNESS+"/"), encoding="utf-8")
    contents = scene.read_text(encoding="utf-8")
    assert contents.count("/controller.gd") == 1
    scene.write_text(contents.replace("/controller.gd", "/pad_route.gd"), encoding="utf-8")
    print("Controller route", digest, flush=True)
    passed = {}
    failures = []
    for hero in kits if choice=="all" else [choice]:
        print("Starting",hero,kits[hero],flush=True)
        lab.V1 = profiles / hero
        os.environ.update(FIELDKIT_TEST_HERO=hero,FIELDKIT_TEST_WEAPON=kits[hero])
        try:
            total = lab.run("pad_native", lab.PROJECT, package, False)
        except RuntimeError as error:
            print("FAIL",hero,error,flush=True)
            failures.append(hero)
            continue
        log = (lab.V1/"logs/pad_native.log").read_bytes().decode("utf8","replace")
        assert "CHECK OK reached wave two through controller events" in log
        assert "CHECK OK restore natural focus after request" in log and "PAD ROUTE requested=" in log
        assert "CHECK OK A reaches the draft without View" in log and "CHECK OK B returns to the same shelf button" in log
        assert "CHECK OK open on matching tactical item" in log
        assert "CHECK OK analog RT dashes" in log and "CHECK OK one ordinary purchase" in log
        assert validate_build(package) == digest
        events = [line for line in log.splitlines() if line.startswith(("PAD ROUTE", "RESULT "))]
        for event in events:
            print(event)
        passed[hero] = dict(weapon=kits[hero],checks=total,events=events)
        print(hero,total,"checks",flush=True)
    report = dict(sha256=digest,script=sha256(script.encode()).hexdigest(),routes=passed,failed=failures)
    (profiles/(choice+".json")).write_text(json.dumps(report,indent=2),encoding="utf-8")
    if failures:
        raise SystemExit("Failed routes: "+", ".join(failures))
    print("PASS",len(passed),"routes,",sum(entry["checks"] for entry in passed.values()),"checks")


if __name__ == "__main__":
    main()
