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

# The lead item comes from the same partner_weapon field used by the shop.
BUILDS = {
    "arc": ("rail", "volt", "flywheel axle", "static ion", "元素伤害、速度",
            "跑满 400 距离后急停，电击来路。落空时会留下 1.5 秒余电，补击一个靠近的敌人。命中返还 1 秒冲刺冷却。"),
    "rig": ("hive", "aegis", "anchor twin", "drone winch", "工程学、护甲",
            "站稳 0.8 秒打桩，再从怪群侧面跑开。桩上架起炮台，身后拉出 3 秒绊线。"),
    "bloom": ("sickle", "tuber", "rings tape", "dew rhizome", "收获、最大生命",
              "先别吃水果，让它和成熟幼苗每 2 秒射一轮刺。两者共用 3 个位置，掉血后再收割。"),
    "guard": ("ram", "maw", "anchor mirror", "parry salve", "近战伤害、护甲",
              "受伤后有 2 秒反击。贴身击杀可夺回最多 6 点刚损失的生命，实际回血时再震地一次。"),
    "mark": ("deed", "magnet", "ticket fold", "tips salvo", "远程伤害、暴击率",
             "先在 180 距离内收掉一只，再拉到 350 以外击杀。额外三枪中，第三枪会变成催债狙击。"),
    "fuse": ("nova", "blister", "idle glass", "ash flare", "元素伤害、爆炸范围",
             "第 8 次击杀前，把怪群引到烟花旁。连爆第一跳会引燃附近一枚烟花，最多连爆 3 次。"),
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
    starters = {r["partner_weapon"]: r["key"] for r in data["entries"] if "partner_weapon" in r}
    assert set(starters) == {arm["key"] for arm in drive["arms"]}
    for row in data["entries"]:
        if row["kind"] == "hero":
            row["weapons"] = [WEAPONS[k] for k in row["weapons"]]
            gun, pet, rules, chips, scale, tip = BUILDS[row["key"]]
            row.update(tip=tip, scale=scale, opener=starters[gun], picks=chips.split(),
                       kit=[gun, pet, *rules.split()])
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
