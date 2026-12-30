"""Build a portable, local-only guide using the same data and icons as the ZIP."""
from base64 import b64encode
import json
from pathlib import Path
import re

from content import PERCENT, STATS, catalog
from overdrive import tuning

ROOT = Path(__file__).resolve().parent
OUT = ROOT / "荒野电台图鉴.html"

# Text for the original five .tres items. Read prices and limits from resources.
LEGACY = {
    "wrench": ("配重扳手", "rig", "+2 工程学|-2% 速度", ""),
    "nursery": ("玻璃苗圃", "bloom", "+10 收获|-2 最大生命", ""),
    "ember": ("余烬火柴", "fuse", "-1 远程伤害", "攻击有 20% 概率点燃。每跳 2 点基础伤害，加成 100% 元素伤害，共 3 跳。"),
    "mitt": ("急救拳套", "guard", "+3 近战伤害|+3% 生命窃取|-25 范围", ""),
    "prism": ("相位棱镜", "mark", "+1 穿透|-8% 攻速", "每次穿透的伤害衰减减少 10 个百分点。"),
}

WEAPONS = {
    "wand":"魔杖", "taser":"电击枪", "lightning_shiv":"雷光刀", "smg":"冲锋枪", "stick":"树枝",
    "shuriken":"手里剑", "wrench":"扳手", "screwdriver":"螺丝刀", "plank":"木板", "rock":"石头",
    "pistol":"手枪", "pruner":"修枝剪刀", "hand":"掌", "chopper":"砍刀", "scissors":"剪刀",
    "fist":"拳", "knife":"小刀", "spiky_shield":"尖刺盾", "revolver":"左轮手枪", "crossbow":"十字弓",
    "slingshot":"弹弓", "shredder":"粉碎者", "torch":"火把", "double_barrel_shotgun":"双管霰弹枪",
}

TIPS = {
    "arc": ("绕着敌群跑弧线，靠近材料时转向。留一段空地，在怪物围上来前用雷暴清路。", "元素伤害、速度", "cell fin ember", "static ion"),
    "rig": ("选能站住的位置先架炮。遇到冲锋时按 Q，边撤边打，换个位置再架炮。", "工程学、护甲", "tripod ruler wrench", "drone winch"),
    "bloom": ("绕一小圈回到发光的绿苗旁收割。血量低时按 Q，一次收掉场上所有幼苗。", "收获、最大生命", "loam cress nursery", "dew rhizome"),
    "guard": ("把敌人引到 240 距离内再击杀。等敌人聚齐再出重锤，命中才会回血。", "近战伤害、护甲", "gong wrap mitt", "parry salve"),
    "mark": ("看到紫色准星就转向目标。对准星怪用 Q 快速拿赏金，靠额外材料提升武器品质。", "远程伤害、暴击率", "voucher lens prism", "tips salvo"),
    "fuse": ("在怪群前方留下烟花，转弯把追兵领进爆区。被包围时引爆存量，再用礼炮开路。", "元素伤害、爆炸范围", "clock flint ember", "ash flare"),
}


BUILDS = {
    "arc": ("rail", "volt", "flywheel axle", "冲刺切入怪群，让雷喉鸦追着放电。红武成型后，把追兵带回电轨。"),
    "rig": ("hive", "aegis", "anchor twin", "用负速度换护甲。炮台开火时让反甲虫挡弹，冲刺换位后在两端架起新炮台。"),
    "bloom": ("sickle", "tuber", "rings tape", "堆收获和最大生命，满血让食腐根播种。受伤后按 E 回到原点，立刻再咬一口。"),
    "guard": ("ram", "maw", "anchor mirror", "用护甲放大拳伤。找准怪群落地，让三眼獒追击，再用红拳余震封路。"),
    "mark": ("deed", "magnet", "ticket fold", "把幸运变成暴击，收回材料给冲刺充能。红武狙杀能继续找目标，每次击杀赚 3 材料。"),
    "fuse": ("nova", "blister", "idle glass", "故意放慢攻速换伤害，让爆浆豚往人堆里埋雷。冲刺或回溯引爆。拿最后一滴之前，先算好还能剩多少血。"),
}


def generate():
    data = catalog()
    for key, (name, lane, tags, detail) in LEGACY.items():
        text = (ROOT / "src" / (key + ".tres")).read_text(encoding="utf-8").split("[resource]")[-1]
        values = {k: int(v) for k, v in re.findall(r"^(tier|value|max_nb) = (-?\d+)", text, re.M)}
        data["entries"].append(dict(key=key, name=[name], lane=lane, kind="good", labels=[tags.split("|")],
                                    detail=[detail], price=values["value"], limit=values["max_nb"],
                                    tier=values["tier"], legacy=True))
    drive = tuning()
    data["forms"] = drive["forms"]
    data["requests"] = drive["requests"]
    data["statNames"] = {"stat_" + stat: label for stat, label, _ in STATS.values()}
    data["percents"] = ["stat_" + STATS[k][0] for k in sorted(PERCENT)]
    data["entries"].extend(drive["rules"])
    data["entries"].extend(dict(row, kind="pet") for row in drive["pets"])
    for gun in drive["arms"]:
        tags = [data["statNames"][k] for k in gun["scales"]]
        data["entries"].append(dict(gun, kind="arm", labels=[tags], prices=drive["prices"]))
    assert len({row["key"] for row in data["entries"]}) == len(data["entries"]) == 101
    assert sum(row["kind"]=="good" for row in data["entries"]) == 59
    for row in data["entries"]:
        if row["kind"] == "hero":
            row["weapons"] = [WEAPONS[k] for k in row["weapons"]]
            tip, scale, goods, chips = TIPS[row["key"]]
            gun, pet, rules, combo = BUILDS[row["key"]]
            row.update(tip=tip, scale=scale, goods=goods.split(), picks=chips.split(),
                       kit=[gun, pet, *rules.split()], combo=combo)
        folder = ROOT / "art" if row.get("legacy") else ROOT / "art/radio"
        icon = (folder / (row["key"] + ".png")).read_bytes()
        row["img"] = "data:image/png;base64," + b64encode(icon).decode("ascii")
        if row["kind"] == "pet":
            frames = (ROOT/"art/motions"/(row["key"]+".png")).read_bytes()
            row["frames"] = "data:image/png;base64," + b64encode(frames).decode("ascii")
    template = (ROOT / "docs/guide.html").read_text(encoding="utf-8")
    controls = (ROOT / "src/radio/controls.gd").read_text(encoding="utf-8")
    data["pad"] = {key:json.loads(re.search(r"^const "+key+r" = (.+)$",controls,re.M)[1])
                   for key in ("PRIMARY","ALTERNATE","PS","NINTENDO")}
    assert template.count("/*CATALOG*/null") == 1
    data_json = json.dumps(data, ensure_ascii=False, separators=(",", ":")).replace("</", "<\\/")
    html = template.replace("/*CATALOG*/null", data_json)
    assert html.count("/*CALCULATOR*/") == 1
    html = html.replace("/*CALCULATOR*/", (ROOT / "docs/calculator.js").read_text(encoding="utf-8"))
    assert html.count("/*REQUESTS*/") == 1
    html = html.replace("/*REQUESTS*/", (ROOT / "docs/requests.js").read_text(encoding="utf-8"))
    assert html.count("/*ENCORE*/") == 1
    html = html.replace("/*ENCORE*/", (ROOT / "docs/encore.js").read_text(encoding="utf-8"))
    assert html.count("/*CONTROLLER*/") == 1
    html = html.replace("/*CONTROLLER*/", (ROOT / "docs/controller.js").read_text(encoding="utf-8"))
    OUT.write_text(html, encoding="utf-8", newline="\n")
    return OUT


if __name__ == "__main__":
    print(generate())
