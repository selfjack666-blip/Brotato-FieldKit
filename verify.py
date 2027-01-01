"""Isolated integration suite for the shipping ZIP. Requires the sibling lab."""
from argparse import ArgumentParser
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
from threading import Lock
import json
from hashlib import sha256
from zipfile import ZipFile

from lab import AUTOMATED, PROJECT, REQUESTS, ROOT, V1, profile_for, run, stage

# Cases that share a profile are consecutive, with the writer always first.
QUICK = ("buy", "resume", "check_demo", "crew", "native", "draft", "rejoin",
         "market", "v1seed", "legacy", "route", "buddy", "check_radio", "handoff",
         "repeat", "field", "arena", "showcase", "visual", "edges", "slam", "signature", "check_casts", "control", "loaded",
         "listener", "listen_again", "forge", "odds", "drive_shop", "flight", "arsenal",
         "red", "overclock", "pad", "pets", "kennel", "pets_again", "v2seed", "v2resume",
         "v3seed", "v3resume", "v30seed", "v30resume", "encore", "finishers", "circuit",
         "tune", "tune_again", "assists", "v31seed", "v31resume", "wild", "wild_shop", "wild_reload", "gadgets",
         "choreography", "bonds", "glass_cannon", "practice",
         "pad_menu", "pad_shop", "pad_load", "pad_flight", "pad_pair", "pad_native", "pad_trade") + REQUESTS
CAMPAIGNS = ("tour", "drive_tour", "stress")


def validate_build(package):
    with ZipFile(package) as archive:
        names = archive.namelist()
        prefix = "mods-unpacked/SpudLab-FieldKit/"
        assert all(n.startswith(prefix) and ".." not in n for n in names)
        assert len(set(names)) == len(names)
        assert Counter(n.rsplit(".", 1)[1] for n in names) == dict(png=126, tres=5, gd=24, json=3, pcm=13, tscn=6, txt=1)
        license_text = archive.read(prefix+"LICENSE.txt").decode("utf-8")
        assert license_text == (ROOT / "LICENSE").read_text(encoding="utf-8")
        assert license_text.startswith("MIT License\n") and license_text.endswith("SOFTWARE.\n")
        assert not any(p in n for n in names for p in ("tests/", "lab/", "user://", ".import/"))
        assert archive.read(prefix+"art/cast_parts.png")[16:24] == (768).to_bytes(4,"big")+(768).to_bytes(4,"big")
        assert prefix+"drive/skill_fx.gd" in names
        data = json.loads(archive.read(prefix+"catalog.json"))
        assert len(data["links"]) == 15 and len(data["entries"]) == 42
        manifest = json.loads(archive.read(prefix+"manifest.json"))
        assert package.stem == "SpudLab-FieldKit-" + manifest["version_number"]
        tuning = json.loads(archive.read(prefix+"tuning.json"))
        assert set(tuning["forms"]) == set(data["lanes"])
        for form in tuning["forms"].values():
            for key in ("finisher", "finish_tip"):
                assert len(form[key]) == 2 and all(form[key])
        assert len(tuning["rules"]) == 42 and len(tuning["arms"]) == len(tuning["pets"]) == 6
        book = tuning["requests"]
        assert len(book["grid"]) == 60 and len(book["stats"]) == 16
        ordinary = [r for r in data["entries"] if r["kind"] == "good"]
        assert len(ordinary) == 12 and all(r["limit"] == 1 for r in ordinary)
        assert Counter(r["tracking"] for r in ordinary) == dict(DAMAGE_DEALT=10, HEALTH_RECOVERED=1, MATERIALS_GAINED=1)
        assert all(r["tracking"] == {"wrap": "HEALTH_RECOVERED", "voucher": "MATERIALS_GAINED"}.get(r["key"], "DAMAGE_DEALT") for r in ordinary)
        assert [r["key"] for r in ordinary if "partner_weapon" in r] == book["grid"][30:36]
        assert {r["partner_weapon"] for r in ordinary if "pair_text" in r} == {r["key"] for r in tuning["arms"]}
        assert set(book["grid"]) == set(book["pairs"]) == {r["key"] for r in tuning["rules"]+tuning["pets"]+ordinary if r["limit"] == 1}
        assert all(k != v and v in book["grid"] for k,v in book["pairs"].items())
        assert book["grid"][-6:] == [book["pairs"][key] for key in book["grid"][-12:-6]]
        stakes = [r for r in tuning["rules"] if "risk" in r]
        assert len(stakes) == 20 and all(len(r["risk"]) == 2 and all(r["risk"]) and r["limit"] == 1 for r in stakes)
        assert len([r for r in tuning["rules"] if r.get("wild") and r["limit"] == 1]) == 18
        assert len([r for r in tuning["rules"] if r.get("gadget") and r["limit"] == 1]) == 6
        assert {r["buddy"]:r["key"] for r in tuning["rules"] if "buddy" in r} == {p["key"]:p["gear"] for p in tuning["pets"]}
        for row in tuning["arms"]:
            assert len(row["damage"]) == 4 and all(row["awaken"])
        assert len({p["lane"] for p in tuning["pets"]}) == 6
        for pet in tuning["pets"]:
            key = pet["key"]
            assert len(pet["assist"]) == 2 and all(pet["assist"])
            hero = next(e for e in data["entries"] if e["key"] == pet["lane"])
            assert all(x != y for x,y in zip(tuning["forms"][pet["lane"]]["finisher"],hero["active"]))
            scene = archive.read(prefix+"drive/"+key+".tscn").decode()
            assert "res://entities/units/pet/pet.tscn" in scene
            assert f'species = "{key}"' in scene
            assert archive.read(prefix+"motions/"+key+".png")[16:24] == (640).to_bytes(4, "big") + (960).to_bytes(4, "big")
        for cue in ("dash", "counter", "recall", "burst", "chip", "window", "finish", "volt", "aegis", "tuber", "maw", "blade", "blister"):
            clip = archive.read(prefix+"audio/"+cue+".pcm")
            assert 3000 <= len(clip) < 22050 and len(clip) % 2 == 0 and any(clip)
        assert not any(b"FIELDKIT_CASE" in archive.read(n) for n in names if n.endswith(".gd"))
        assert archive.testzip() is None
    return sha256(package.read_bytes()).hexdigest()


def test_fingerprint(cases):
    # A resumable run must use the same scenarios, migration inputs and driver.
    key = sha256(json.dumps(cases).encode())
    sources = [ROOT/"verify.py", ROOT/"lab.py", *sorted((ROOT/"tests").glob("*.gd")),
               *sorted((ROOT/"tests").glob("*.tscn")), PROJECT/"project.godot"]
    for version, mode in (("1.0.0","v1seed"),("2.0.0","v2seed"),("3.0.0","v30seed"),("3.1.0","v31seed"),("3.2.0","v32seed"),("3.3.0","v33seed")):
        if mode in cases:
            sources.append(ROOT / "dist" / f"SpudLab-FieldKit-{version}.zip")
    for source in sources:
        key.update(sha256(source.read_bytes()).digest())
    return key.hexdigest()


def main():
    parser = ArgumentParser()
    parser.add_argument("--full", action="store_true", help="Include two regular runs and a boosted late-game stress test")
    parser.add_argument("--check", action="store_true", help="Validate only the archive")
    parser.add_argument("--parallel", action="store_true", help="Run the full campaigns alongside the shorter tests")
    parser.add_argument("--resume", action="store_true", help="Reuse complete profiles from an identical interrupted run")
    parser.add_argument("cases", nargs="*")
    args = parser.parse_args()
    cases = tuple(args.cases) or QUICK + (CAMPAIGNS if args.full else ())
    if not all(mode in AUTOMATED for mode in cases):
        parser.error("Choose a lab test: " + ", ".join(AUTOMATED))
    if args.cases and (args.full or args.parallel):
        parser.error("Pass named tests on their own, or use --full for the whole suite.")
    if args.parallel and not args.full:
        parser.error("--parallel requires --full")
    if args.check:
        from build import build
        print(validate_build(build()))
        return
    package = stage(PROJECT)
    digest = validate_build(package)
    print("Package", package.name, digest, flush=True)
    fingerprint = test_fingerprint(cases)
    name = "full" if args.full else "suite" if args.cases else "quick"
    report = V1 / "logs" / f"{name}-{package.stem}.json"
    report.parent.mkdir(exist_ok=True,parents=True)
    results = {}
    if args.resume and report.is_file():
        old = json.loads(report.read_text(encoding="utf-8"))
        if old.get("sha256") == digest and old.get("runner") == fingerprint:
            # When a reader failed or never ran, repeat the writer first.
            incomplete = {profile_for(m) for m in cases if not old["tests"].get(m,{}).get("passed")}
            results = {m:old["tests"][m] for m in cases if profile_for(m) not in incomplete}
            print("Reusing",len(results),"verified cases",flush=True)
    record = dict(package=package.name, sha256=digest, runner=fingerprint, cases=cases, tests=results)
    lock = Lock()
    def checkpoint():
        tmp = report.with_suffix(".tmp")
        tmp.write_text(json.dumps(record, indent=2), encoding="utf-8")
        tmp.replace(report)

    def execute(queue):
        for mode in queue:
            if mode in results:
                continue
            if sha256(package.read_bytes()).hexdigest() != digest:
                raise RuntimeError("Package changed during the suite")
            print("Testing "+mode,flush=True)
            try:
                checks = run(mode, PROJECT, package, verbose=False)
                ok = True
            except Exception as exc:
                print(str(exc),flush=True)
                ok, checks = False, 0
            with lock:
                results[mode] = dict(passed=ok,checks=checks)
                checkpoint()
                print("PASS" if ok else "FAIL",mode,checks,flush=True)

    checkpoint()
    if args.parallel:
        assert set(map(profile_for,QUICK)).isdisjoint(map(profile_for,CAMPAIGNS))
        # A profile is the unit of scheduling. Keep each writer and its
        # readers together, even after the long campaigns have finished.
        profiles = {}
        for mode in QUICK:
            profiles.setdefault(profile_for(mode), []).append(mode)
        with ThreadPoolExecutor(max_workers=2) as pool:
            list(pool.map(execute, (CAMPAIGNS, *profiles.values())))
    else:
        execute(cases)
    if sha256(package.read_bytes()).hexdigest()!=digest or test_fingerprint(cases)!=fingerprint:
        raise RuntimeError("Package or test inputs changed during verification")
    assert set(results)==set(cases)
    print(report)
    failed = [name for name, result in results.items() if not result["passed"]]
    if failed:
        raise SystemExit("Failed: " + ", ".join(failed))
    print("PASS", len(results), "cases,", sum(t["checks"] for t in results.values()), "checks")


if __name__ == "__main__":
    main()
