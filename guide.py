"""Build a portable, local-only guide using the same data and icons as the ZIP."""
from base64 import b64encode
import json
from pathlib import Path
import re

from content import catalog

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
    "wand":"魔杖", "taser":"电击枪", "lightning_shiv":"闪电刀", "smg":"冲锋枪", "stick":"树枝",
    "shuriken":"手里剑", "wrench":"扳手", "screwdriver":"螺丝刀", "plank":"木板", "rock":"石头",
    "pistol":"手枪", "pruner":"修枝剪刀", "hand":"手掌", "chopper":"切肉刀", "scissors":"剪刀",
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


def generate():
    data = catalog()
    for key, (name, lane, tags, detail) in LEGACY.items():
        text = (ROOT / "src" / (key + ".tres")).read_text(encoding="utf-8").split("[resource]")[-1]
        values = {k: int(v) for k, v in re.findall(r"^(tier|value|max_nb) = (-?\d+)", text, re.M)}
        data["entries"].append(dict(key=key, name=[name], lane=lane, kind="good", labels=[tags.split("|")],
                                    detail=[detail], price=values["value"], limit=values["max_nb"],
                                    tier=values["tier"], legacy=True))
    assert len({row["key"] for row in data["entries"]}) == 47
    for row in data["entries"]:
        if row["kind"] == "hero":
            row["weapons"] = [WEAPONS[k] for k in row["weapons"]]
            tip, scale, goods, chips = TIPS[row["key"]]
            row.update(tip=tip, scale=scale, goods=goods.split(), picks=chips.split())
        folder = ROOT / "art" if row.get("legacy") else ROOT / "art/radio"
        icon = (folder / (row["key"] + ".png")).read_bytes()
        row["img"] = "data:image/png;base64," + b64encode(icon).decode("ascii")
    template = (ROOT / "docs/guide.html").read_text(encoding="utf-8")
    assert template.count("/*CATALOG*/null") == 1
    data_json = json.dumps(data, ensure_ascii=False, separators=(",", ":")).replace("</", "<\\/")
    html = template.replace("/*CATALOG*/null", data_json)
    OUT.write_text(html, encoding="utf-8", newline="\n")
    return OUT


if __name__ == "__main__":
    print(generate())
