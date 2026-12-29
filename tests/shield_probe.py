"""Compare native projectile contacts with and without the packaged mod.

This optional diagnostic deliberately tries to reproduce an engine error.
It reports the observed counts even if the two builds behave identically.
"""
import json
import os
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))
import lab
from verify import validate_build


def count_errors(log):
    # The merged stdout/stderr log can reorder messages on Windows. Use the
    # engine's chronological log and verify all shots are accounted for.
    text = log.read_text(encoding="utf-8", errors="replace")
    pattern = r"PROBE begin kind=(\d+) n=(\d+)(.*?)PROBE end kind=\1 n=\2"
    shots = re.findall(pattern, text, re.S)
    assert [(int(k), int(i)) for k, i, _ in shots] == [(k, i) for k in (0, 2, 1) for i in range(3)]
    signature = "at: area_set_shape_disabled"
    totals = {name: sum(body.count(signature) for k, _, body in shots if k == key)
              for key, name in (("0", "plain"), ("2", "petrol"), ("1", "acid"))}
    assert sum(totals.values()) == text.count(signature), "unattributed collision messages"
    return totals


def main():
    base = lab.V1 / "native-contacts"
    lab.HARNESS = "lab/fieldkit-contacts"
    package = lab.stage(lab.PROJECT)
    digest = validate_build(package)
    folder = lab.PROJECT / lab.HARNESS
    source = (ROOT / "tests/challenges/shield.gd").read_text(encoding="utf-8")
    (folder / "shield.gd").write_text(source.replace("res://lab/", "res://" + lab.HARNESS + "/"), encoding="utf-8")
    scene = folder / "radio.tscn"
    original = scene.read_text(encoding="utf-8")
    assert original.count("/radio.gd") == 1
    scene.write_text(original.replace("/radio.gd", "/shield.gd"), encoding="utf-8")
    report = {"sha256": digest}
    for target in ("player", "shield"):
        report[target] = {}
        lab.V1 = base / target
        os.environ["FIELDKIT_PROBE_TARGET"] = target
        for mode in ("control", "loaded"):
            lab.run(mode, lab.PROJECT, package, verbose=False)
            log = lab.V1 / lab.profile_for(mode) / "Roaming/BrotatoBallastLab/logs/godot.log"
            counts = count_errors(log)
            print(target, mode, counts, flush=True)
            report[target][mode] = counts
    assert validate_build(package) == digest
    (base / "contacts.json").write_text(json.dumps(report, indent=2), encoding="utf-8")
    for target in ("player", "shield"):
        assert report[target]["control"] == report[target]["loaded"], "different collision profiles"


if __name__ == "__main__":
    main()
