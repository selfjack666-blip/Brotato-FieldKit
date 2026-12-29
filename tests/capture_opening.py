"""Optional silent real-game clip. Requires the isolated editor, FFmpeg and ffprobe."""
from argparse import ArgumentParser
from base64 import b64encode
from hashlib import sha256
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
from tempfile import TemporaryDirectory

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))
import lab
from content import catalog
from overdrive import tuning
from verify import validate_build


def player(out,digest):
    # Reference three local movies. Game footage is never in the mod or Git.
    records = {}
    for key in ("opening","reel","attacks"):
        record = out/(key+".json")
        media = out/(key+".mp4")
        if not record.is_file() or not media.is_file():
            return
        info = json.loads(record.read_text(encoding="utf-8"))
        if info["sha256"]!=digest or info["clip_sha256"]!=sha256(media.read_bytes()).hexdigest():
            print("Capture all clips for the same package before building the player.")
            return
        records[key] = info
    def chapters(key,tag):
        return {name:int(n)/30 for name,n in re.findall(tag+r" (\w+) first=(\d+)","\n".join(records[key]["events"]))}
    times = chapters("reel","REEL")
    impacts = chapters("attacks","ATTACK")
    data = catalog()
    rows = {row["key"]:row for row in data["entries"]}
    drive = tuning()
    gear = {r["key"]:r for r in drive["rules"]}
    def icon(key):
        png = (ROOT/"art/radio"/(key+".png")).read_bytes()
        return "data:image/png;base64," + b64encode(png).decode("ascii")
    roster = []
    for i,pet in enumerate(drive["pets"]):
        lane = pet["lane"]
        form = drive["forms"][lane]
        item = gear[pet["gear"]]
        roster.append(dict(time=times[lane],at=impacts[lane],hero=rows[lane]["name"][0],move=form["finisher"][0],
                           gearArt=icon(pet["gear"]),gear=item["name"][0],effect=item["detail"][0],
                           pet=pet["name"][0],heroArt=icon(lane),petArt=icon(pet["key"]),
                           color="#"+data["colors"][i],assist=pet["assist"][0],tip=form["finish_tip"][0]))
    html = (ROOT/"tests/capture/player.html").read_text(encoding="utf-8")
    assert html.count("/*MOVES*/null")==1
    html = html.replace("/*MOVES*/null",json.dumps(roster,ensure_ascii=False).replace("</","<\\/"))
    (out/"index.html").write_text(html,encoding="utf-8",newline="\n")
    print("Player",out/"index.html")


def main():
    parser = ArgumentParser()
    modes = parser.add_mutually_exclusive_group()
    modes.add_argument("--reel",action="store_true",help="Record six controlled combat demonstrations")
    modes.add_argument("--attacks",action="store_true",help="Record six slow-motion pet equipment scenes")
    modes.add_argument("--index",action="store_true",help="Rebuild the player from three existing clips")
    args = parser.parse_args()
    out = ROOT / "local" / "playtest-320"
    if args.index:
        player(out,validate_build(lab.build()))
        return
    mode = "reel" if args.reel else "attacks" if args.attacks else "opening"
    com = {key:shutil.which(key) for key in ("ffmpeg","ffprobe")}
    if not all(com.values()):
        raise RuntimeError("Add ffmpeg and ffprobe to PATH")
    lab.HARNESS = "lab/fieldkit320-"+mode
    package = lab.stage(lab.PROJECT)
    digest = validate_build(package)
    folder = lab.PROJECT / lab.HARNESS
    for name in ("opening.gd","reel.gd","attacks.gd",mode+".tscn"):
        script = (ROOT / "tests/capture" / name if name.endswith(".gd")
                  else ROOT / "tests/radio.tscn").read_text(encoding="utf-8")
        script = script.replace("res://lab/", "res://" + lab.HARNESS + "/")
        if name.endswith(".tscn"):
            script = script.replace("/radio.gd", "/"+mode+".gd")
        (folder/name).write_text(script,encoding="utf-8")
    out.mkdir(parents=True, exist_ok=True)
    log = lab.V1 / "logs" / (mode+".log")
    log.parent.mkdir(parents=True, exist_ok=True)
    flags = subprocess.CREATE_NO_WINDOW
    with TemporaryDirectory(dir=lab.V1, prefix="opening-") as root:
        tmp = Path(root)
        env = dict(os.environ, FIELDKIT_CASE=mode)
        for var,sub in [("APPDATA","Roaming"),("LOCALAPPDATA","Local"),("TMP","Temp"),("TEMP","Temp")]:
            (tmp / sub).mkdir(exist_ok=True)
            env[var] = str(tmp / sub)
        private = tmp / "Roaming/BrotatoBallastLab"
        (private / "logs").mkdir(parents=True)
        frames = private / "frames"
        frames.mkdir()
        mods = tmp / "mods"
        mods.mkdir()
        shutil.copyfile(package,mods/package.name)
        cmd = [str(lab.EDITOR),"--path",str(lab.PROJECT),"--language","zh",
               "--resolution","1280x720","--no-window","--audio-driver","Dummy",
               "--fixed-fps","30","--mods-path="+mods.as_posix(),
               "res://"+lab.HARNESS+"/"+mode+".tscn"]
        print("Recording isolated viewport", digest, flush=True)
        with log.open("wb") as stream:
            result = subprocess.run(cmd,cwd=lab.PROJECT,env=env,stdout=stream,
                                    stderr=subprocess.STDOUT,timeout=300,creationflags=flags)
        record = log.read_bytes().decode("utf-8","replace")
        messages = [s for s in record.splitlines() if s.startswith(("OPENING ","REEL ","ATTACK ","CHECK ","SCRIPT ERROR","RESULT "))]
        print("\n".join(messages),flush=True)
        count = len(list(frames.glob("*.png")))
        if result.returncode or f"RESULT {mode} failures=0" not in messages or "SCRIPT ERROR" in record:
            raise RuntimeError("Inspect "+str(log))
        if args.reel:
            presses = re.findall(r"REEL (\w+) first=\d+ press=(\d+)",record)
            assert len(presses)==6 and count==810
            shots = [(lane,int(frame)+n) for (lane,frame),n in zip(presses,(6,11,9,5,6,31))]
        elif args.attacks:
            hits=re.findall(r"ATTACK (\w+) first=\d+ hit=(\d+)",record)
            assert len(hits)==6 and count==810
            shots=[(lane,int(frame)+n) for (lane,frame),n in zip(hits,(8,9,8,6,5,10))]
        else:
            stats = re.search(r"OPENING press=[\d.]+ frame=(\d+)",record)
            assert stats and 200 <= count <= 521
            press = int(stats[1])
            assert press+32<count
            shots = [("ready",press-6),("finish",press+7),("live",press+21)]
        clip = tmp / (mode+".mp4")
        subprocess.run([com["ffmpeg"],"-nostdin","-hide_banner","-loglevel","error",
                        "-framerate","30","-i",str(frames/"%05d.png"),"-an",
                        "-c:v","libx264","-threads","3","-preset","fast","-crf","16",
                        "-pix_fmt","yuv420p","-movflags","+faststart",str(clip)],
                        check=True,creationflags=flags,timeout=180)
        meta = json.loads(subprocess.check_output([com["ffprobe"],"-v","error","-of","json",
            "-show_entries","stream=codec_name,codec_type,width,height,nb_frames,duration",str(clip)],
            creationflags=flags,timeout=20))
        streams = meta["streams"]
        assert len(streams)==1 and streams[0]["codec_name"]=="h264"
        assert (streams[0]["width"],streams[0]["height"],int(streams[0]["nb_frames"]))==(1280,720,count)
        assert sha256(package.read_bytes()).hexdigest()==digest
        for name,idx in shots:
            shutil.copyfile(frames/("%05d.png"%idx),out/(mode+"-"+name+".png"))
        shutil.copyfile(clip,out/clip.name)
        (out/(mode+".json")).write_text(json.dumps(dict(sha256=digest,video=streams[0],
            clip_sha256=sha256(clip.read_bytes()).hexdigest(),events=messages),indent=2),encoding="utf-8")
        print(out/clip.name,streams[0])
        player(out,digest)


if __name__=="__main__":
    main()
