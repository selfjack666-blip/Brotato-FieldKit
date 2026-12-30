"""Compare native shop odds with and without a request for each available item."""
from collections import Counter
from hashlib import sha256
import json
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))
import lab
from overdrive import tuning
from verify import validate_build


def summarize(rows):
    print("tier wave items shelves regular/requested | sequences regular/requested")
    for tier in [0, 1, 2, 3, None]:
        items = [r for r in rows if tier is None or r["tier"] == tier]
        if not items:
            continue
        shelves = sum(i["length"] * i["runs"] for i in items)
        groups = sum(i["runs"] for i in items)
        hits, sessions = [], []
        for setting in ("normal", "boosted"):
            hits.append(sum(i[setting]["hits"] for i in items))
            sessions.append(sum(i[setting]["sessions"] for i in items))
            assert sum(i[setting]["weapons"] + sum(i[setting]["tiers"]) for i in items) == 4 * shelves
        print("all" if tier is None else tier, "-" if tier is None else items[0]["wave"],
              len(items), shelves, hits, "|", groups, sessions)
    print("Changes", Counter("up" if r["normal"]["hits"] < r["boosted"]["hits"] else "flat or down" for r in rows))
    for setting in ("normal", "boosted"):
        print(setting, "weapons", sum(i[setting]["weapons"] for i in rows),
              "items by tier", [sum(i[setting]["tiers"][j] for i in rows) for j in range(4)])


def main():
    lab.HARNESS = "lab/fieldkit33-survey"
    lab.V1 = lab.V1 / "shop-survey-330"
    package = lab.stage(lab.PROJECT)
    digest = validate_build(package)
    folder = lab.PROJECT / lab.HARNESS
    script = (ROOT / "tests/challenges/request_survey.gd").read_text(encoding="utf-8")
    (folder / "request_survey.gd").write_text(script.replace("res://lab/", "res://"+lab.HARNESS+"/"), encoding="utf-8")
    scene = folder / "requests.tscn"
    text = scene.read_text(encoding="utf-8")
    assert text.count("/requests.gd") == 1
    scene.write_text(text.replace("/requests.gd", "/request_survey.gd"), encoding="utf-8")
    print("Survey", digest, flush=True)
    checks = lab.run("request_odds", lab.PROJECT, package, False)
    output = (lab.V1 / "logs/request_odds.log").read_bytes().decode("utf-8", errors="replace")
    rows = [json.loads(line[7:]) for line in output.splitlines() if line.startswith("SURVEY ")]
    assert [r["key"] for r in rows] == tuning()["requests"]["grid"]
    assert validate_build(package) == digest
    report = dict(sha256=digest, script=sha256(script.encode()).hexdigest(), checks=checks, rows=rows)
    (lab.V1 / "survey.json").write_text(json.dumps(report, indent=2), encoding="utf-8")
    summarize(rows)
    print("PASS", len(rows), "items,", checks, "checks")


if __name__ == "__main__":
    main()
