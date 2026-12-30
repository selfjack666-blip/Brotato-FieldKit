"""Separate high difficulty smoke test for the isolated developer project."""
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))
import lab
from verify import validate_build


def main():
    lab.HARNESS = "lab/fieldkit34-challenge"
    lab.V1 = lab.V1 / "challenge-340"
    package = lab.stage(lab.PROJECT)
    digest = validate_build(package)
    folder = lab.PROJECT / lab.HARNESS
    source = (ROOT/"tests/challenges/danger5.gd").read_text(encoding="utf-8")
    (folder/"danger5.gd").write_text(source.replace("res://lab/","res://"+lab.HARNESS+"/"),encoding="utf-8")
    assert "drive_tour" in lab.DRIVE
    scene = folder / "drive.tscn"
    reference = scene.read_text(encoding="utf-8")
    assert reference.count("/drive.gd")==1
    scene.write_text(reference.replace("/drive.gd","/danger5.gd"),encoding="utf-8")
    print("DANGER 5",digest,flush=True)
    total = lab.run("drive_tour",lab.PROJECT,package,verbose=False)
    output = (lab.V1 / "logs/drive_tour.log").read_bytes().decode("utf-8","replace")
    assert "DANGER start=5" in output and "CHECK OK native danger 5" in output
    assert validate_build(package)==digest
    for line in output.splitlines():
        if line.startswith(("DANGER ","RADIO FINISHERS","RADIO COMPLETED")):
            print(line)
    print(total,"checks, see",lab.V1/"drive_tour/Roaming/BrotatoBallastLab/result.png")


if __name__=="__main__":
    main()
