"""Cross-check the offline guide against the actual ZIP, using Node.js and the isolated editor."""
import json
from pathlib import Path
from random import Random
from itertools import combinations
import subprocess
import sys
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))
import lab
from content import STATS
from verify import validate_build


def vectors(rules, book):
    rng = Random(3192432)
    stats = [s[0] for s in STATS.values()]
    keys = [r["key"] for r in rules]
    samples = [[], keys] + [[key] for key in keys]
    # All 190 pairs in two different contexts, including excluded old inventories.
    first_pair = len(samples)
    for a, b in combinations([r["key"] for r in rules if "risk" in r], 2):
        samples.extend([[a,b], [b,a]])
    end_pair = len(samples)
    for _ in range(480):
        samples.append(rng.sample(keys, rng.choice([2, 3, 4, 6, 8, 12, 20, 30, 38])))
    # Exercise the same set semantics as the guide, including pets that
    # feed Circus and white equipment that counts towards Scrap King.
    for key in book["grid"]:
        partner = book["pairs"][key]
        samples.extend(([key], [key, partner], list(dict.fromkeys([key, partner, "circus", "scrapyard"]))))
    cases = []
    for pick in samples:
        base = {k:rng.randint(-36,97) for k in stats}
        base.update(max_hp=rng.choice([1, 10, 75, 300, 3901]), range=rng.choice([-5, 0, 99, 100, 210, 625]),
                    harvesting=rng.randint(-30, 1650), luck=rng.choice([-36, 1, 23, 88, 100, 210]),
                    percent_damage=rng.choice([-99, 0, 20, 75, 500, 1800]))
        guns = rng.choice([0, 1, 2, 4, 6, 12])
        context = dict(whites=rng.randint(0,60), guns=guns, reds=rng.randint(0,min(6,guns)), pets=rng.randint(0,9),
                       lanes=rng.randint(0,6), wave=rng.choice([1, 3, 4, 7, 8, 16, 19, 20, 21, 34, 140]))
        cases.append(dict(before=base, items=pick, context=context))
    # Keep the original probes, and replay each pair in the opposite order
    # with identical starting stats, wave, weapons, white items and pets.
    mirrors = []
    for i in range(first_pair, end_pair):
        mirrors.append((i, len(cases)))
        cases.append(dict(cases[i], items=cases[i]["items"][::-1]))
    return cases, mirrors


def main():
    lab.V1 = lab.V1 / "numbers-340"
    lab.HARNESS = "lab/fieldkit34-numbers"
    package = lab.stage(lab.PROJECT)
    digest = validate_build(package)
    with ZipFile(package) as archive:
        tuning = json.loads(archive.read("mods-unpacked/SpudLab-FieldKit/tuning.json"))
        basic = json.loads(archive.read("mods-unpacked/SpudLab-FieldKit/catalog.json"))["entries"]
    rules = tuning["rules"] + [r for r in basic if r["kind"]=="good"]
    entries = rules + [dict(p, kind="pet") for p in tuning["pets"]]
    samples, mirrors = vectors(rules, tuning["requests"])
    folder = lab.PROJECT / lab.HARNESS
    source = (ROOT/"tests/challenges/compare_stats.gd").read_text(encoding="utf8")
    (folder/"compare_stats.gd").write_text(source.replace("res://lab/","res://"+lab.HARNESS+"/"),encoding="utf8")
    scene = folder/"wild.tscn"
    scene.write_text(scene.read_text(encoding="utf8").replace("/wild.gd","/compare_stats.gd"),encoding="utf8")
    profile = lab.V1/"wild/Roaming/BrotatoBallastLab"
    profile.mkdir(exist_ok=True,parents=True)
    (profile/"probes.json").write_text(json.dumps(samples),encoding="utf8")
    print("Compare native and guide stats",digest,flush=True)
    lab.run("wild",lab.PROJECT,package,False)
    actual = json.loads((profile/"answers.json").read_text(encoding="utf8"))
    source = (ROOT/"docs/calculator.js").read_text(encoding="utf8").split("function displayTotals()")[0]
    code = """const db=JSON.parse(require('fs').readFileSync(0,'utf8'))
const rows=Object.fromEntries(db.entries.map(r=>[r.key,r]))
""" + source + """
process.stdout.write(JSON.stringify(db.cases.map(s=>calculate(s.before,new Set(s.items),s.context))))
"""
    guide = json.loads(subprocess.check_output(["node","-e",code],input=json.dumps(dict(entries=entries,requests=tuning["requests"],cases=samples)).encode(),
                                               creationflags=subprocess.CREATE_NO_WINDOW, timeout=20))
    assert len(actual)==len(guide)==len(samples) and validate_build(package)==digest
    for i, (a,b) in enumerate(zip(actual,guide)):
        assert len(a)==16 and a==b,(samples[i],{key:(a[key],b.get(key)) for key in a if a[key]!=b.get(key)})
    pairs = {frozenset(samples[i]["items"]) for i, _ in mirrors}
    assert len(pairs) == 190 and len(mirrors) == 2 * len(pairs)
    for left, right in mirrors:
        assert actual[left] == actual[right], (samples[left], actual[left], actual[right])
    print(f"PASS {len(pairs)} pairs, {len(mirrors)} order checks on identical inputs")
    print(f"PASS {len(samples)} builds x 16 stats = {16*len(samples)} matches, package {digest}")


if __name__=="__main__":
    main()
