"""Isolated integration suite for the shipping ZIP. Requires the sibling lab."""
from argparse import ArgumentParser
from collections import Counter
from contextlib import redirect_stdout
import io
import json
from hashlib import sha256
from zipfile import ZipFile

from lab import AUTOMATED, PROJECT, V1, run, stage

# Cases that share a profile are consecutive, with the writer always first.
QUICK = ("buy", "resume", "check_demo", "crew", "native", "draft", "rejoin",
         "market", "v1seed", "legacy", "route", "check_radio", "handoff",
         "repeat", "field", "arena", "showcase", "visual", "edges", "control", "loaded",
         "listener", "listen_again", "forge", "odds", "drive_shop", "flight", "arsenal",
         "red", "overclock", "pad", "pets", "kennel", "pets_again", "v2seed", "v2resume",
         "v3seed", "v3resume", "v30seed", "v30resume", "encore", "finishers", "circuit",
         "tune", "tune_again")
CAMPAIGNS = ("tour", "drive_tour", "stress")


def validate_build(package):
    with ZipFile(package) as archive:
        names = archive.namelist()
        prefix = "mods-unpacked/SpudLab-FieldKit/"
        assert all(n.startswith(prefix) and ".." not in n for n in names)
        assert len(set(names)) == len(names)
        assert Counter(n.rsplit(".", 1)[1] for n in names) == dict(png=89, tres=5, gd=15, json=3, pcm=7, tscn=6)
        assert not any(p in n for n in names for p in ("tests/", "lab/", "user://", ".import/"))
        data = json.loads(archive.read(prefix+"catalog.json"))
        assert len(data["links"]) == 15 and len(data["entries"]) == 42
        manifest = json.loads(archive.read(prefix+"manifest.json"))
        assert package.stem == "SpudLab-FieldKit-" + manifest["version_number"]
        tuning = json.loads(archive.read(prefix+"tuning.json"))
        assert set(tuning["forms"]) == set(data["lanes"])
        for form in tuning["forms"].values():
            for key in ("finisher", "finish_tip"):
                assert len(form[key]) == 2 and all(form[key])
        assert len(tuning["rules"]) == 12 and len(tuning["arms"]) == len(tuning["pets"]) == 6
        for row in tuning["arms"]:
            assert len(row["damage"]) == 4 and all(row["awaken"])
        for pet in tuning["pets"]:
            key = pet["key"]
            scene = archive.read(prefix+"drive/"+key+".tscn").decode()
            assert "res://entities/units/pet/pet.tscn" in scene
            assert f'species = "{key}"' in scene
        for cue in ("dash", "counter", "recall", "burst", "chip", "window", "finish"):
            clip = archive.read(prefix+"audio/"+cue+".pcm")
            assert 3000 <= len(clip) < 22050 and len(clip) % 2 == 0 and any(clip)
        assert not any(b"FIELDKIT_CASE" in archive.read(n) for n in names if n.endswith(".gd"))
        assert archive.testzip() is None
    return sha256(package.read_bytes()).hexdigest()


def main():
    parser = ArgumentParser()
    parser.add_argument("--full", action="store_true", help="Include two regular runs and a boosted late-game stress test")
    parser.add_argument("--check", action="store_true", help="Validate only the archive")
    parser.add_argument("cases", nargs="*")
    args = parser.parse_args()
    cases = tuple(args.cases) or QUICK + (CAMPAIGNS if args.full else ())
    if not all(mode in AUTOMATED for mode in cases):
        parser.error("Choose a lab test: " + ", ".join(AUTOMATED))
    if args.check:
        from build import build
        print(validate_build(build()))
        return
    package = stage(PROJECT)
    digest = validate_build(package)
    print("Package", package.name, digest, flush=True)
    results = {}
    for mode in cases:
        if sha256(package.read_bytes()).hexdigest() != digest:
            raise RuntimeError("Package changed during the suite")
        print("Testing", mode, flush=True)
        output = io.StringIO()
        ok = True
        try:
            with redirect_stdout(output):
                run(mode, PROJECT, package)
        except Exception as exc:
            ok = False
            print(str(exc), flush=True)
        checks = sum(line.startswith("CHECK OK") for line in output.getvalue().splitlines())
        results[mode] = dict(passed=ok, checks=checks)
        print("PASS" if ok else "FAIL", mode, checks, flush=True)

    if sha256(package.read_bytes()).hexdigest() != digest:
        raise RuntimeError("Package changed before the last case finished")
    record = dict(package=package.name, sha256=digest, tests=results)
    report = V1 / "logs" / ("full.json" if args.full else "suite.json")
    report.write_text(json.dumps(record, indent=2), encoding="utf-8")
    print(report)
    failed = [name for name, result in results.items() if not result["passed"]]
    if failed:
        raise SystemExit("Failed: " + ", ".join(failed))
    print("PASS", len(results), "cases,", sum(t["checks"] for t in results.values()), "checks")


if __name__ == "__main__":
    main()
