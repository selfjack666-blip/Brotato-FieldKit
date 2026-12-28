"""Levelled weapon blueprints and one-copy rule changes for the native shop."""
from content import LANES, STATS, caption, catalog


def rule(key, lane, zh, en, tier, price, stats, text, english):
    return dict(key=key, kind="good", lane=lane, name=[zh, en], tier=tier, price=price,
                limit=1, labels=[caption(stats, j) for j in range(2)],
                stats={"stat_" + STATS[k][0]: n for k, n in stats.items()},
                detail=[text, english], drive=True)


RULES = [
    rule("flywheel", "arc", "飞轮心脏", "Flywheel Heart", 0, 21, dict(speed=8),
         "正速度减半。每 1% 原正速度额外提供 3% 攻速",
         "Halve positive Speed. Gain 3% Attack Speed per 1% original positive Speed"),
    rule("oath", "guard", "纸甲王冠", "Paper Crown", 0, 19, dict(armor=-5),
         "护甲每低于 0 一点，+15% 伤害",
         "Gain 15% Damage per point of Armor below zero"),
    rule("rings", "bloom", "千层年轮", "Heartwood", 0, 23, dict(harvest=10),
         "每 2 收获 +1 最大生命，每 10 收获再 +1 生命再生",
         "Gain 1 Max HP per 2 Harvesting and 1 HP Regeneration per 10"),
    rule("twin", "rig", "双相电池", "Twin Cell", 0, 24, dict(eng=3),
         "工程学与元素伤害都变为两者中的较高值，再加较低正值的一半",
         "Engineering and Elemental Damage both become the higher plus half the positive lower value"),
    rule("mirror", "guard", "左右互搏", "Switch Hitter", 1, 34, dict(melee=3),
         "近战、远程伤害各变为两者正值之和的 85%",
         "Melee and Ranged Damage each become 85% of their combined positive values"),
    rule("ticket", "mark", "必中彩票", "Winning Ticket", 1, 38, dict(luck=20),
         "每 1 幸运 +1% 暴击率。暴击率每超过 100% 一点，+3% 伤害",
         "+1% Crit Chance per Luck. Each point of Crit above 100% adds 3% Damage"),
    rule("anchor", "rig", "陆行锚", "Land Anchor", 1, 35, dict(speed=-20),
         "每负 2% 速度 +1 护甲。冲刺距离翻倍",
         "+1 Armor per 2% negative Speed. Double dash distance"),
    rule("axle", "arc", "残影轴承", "Afterimage Bearing", 1, 32, dict(dodge=10),
         "每 10% 闪避多存 1 次冲刺（最多多 3 次）。冲刺留下延时爆弹",
         "+1 dash per 10% Dodge (up to 3 extra). Leave a time bomb on dash"),
    rule("fold", "mark", "折叠空间", "Pocket Dimension", 2, 58, dict(range=60),
         "正范围归零。每折叠 5 范围 +1 近战和远程伤害",
         "Convert all positive Range into 1 Melee and 1 Ranged Damage per 5 Range"),
    rule("idle", "fuse", "怠速反应炉", "Idle Reactor", 2, 61, dict(attack=-40),
         "攻速每低于 0 一点，+6% 伤害",
         "Gain 6% Damage per point of Attack Speed below zero"),
    rule("tape", "bloom", "倒放磁带", "Rewind Cassette", 2, 57, dict(regen=4),
         "回溯冷却 10 → 6 秒。离开的地方炸开，每点失血再加 12 伤害",
         "Rewind cooldown 10 → 6s. Blast the point of departure for 12 extra damage per lost HP"),
    rule("glass", "fuse", "最后一滴", "The Last Drop", 3, 90, dict(crit=15),
         "最大生命仅保留 20%（至少 1）。所有伤害加成结算后，总伤害倍率 ×3",
         "Keep 20% Max HP (at least 1). Triple your total Damage multiplier after bonuses"),
]


def arm(key, lane, zh, en, source, extra_set, damage, cooldown, reach, critical, scales,
        text, english, *, pellets=None, pierce=None, bounce=None, spread=0.0, crit_mult=2.0):
    return dict(key=key, lane=lane, name=[zh, en], source=source, extra_set=extra_set,
                damage=damage, cooldown=cooldown, reach=reach, crit=critical, crit_mult=crit_mult,
                scales={"stat_" + STATS[k][0]: n for k, n in scales.items()},
                pellets=pellets or [1]*4, pierce=pierce or [0]*4, bounce=bounce or [0]*4,
                spread=spread, detail=[text, english])


# Four numbers in each array correspond to I, II, III and IV. Ratios in scales are percentages.
ARMS = [
    arm("rail", "arc", "逐电轨道枪", "Sliprail", "laser_gun", "fire",
        [8, 12, 18, 27], [26, 24, 22, 20], 540, 0.06, dict(elem=[85, 95, 110, 130], speed=[35, 40, 45, 55]),
        "冲刺放出连锁闪电。每射击 4 次，冲刺充能快进 1 秒",
        "Dash to chain lightning. Every 4 shots advance dash recharge by 1s", pierce=[2, 3, 4, 6]),
    arm("hive", "rig", "蜂巢铳", "Hive Driver", "pistol", "tool",
        [5, 8, 12, 17], [22, 21, 19, 17], 430, 0.04, dict(eng=[85, 100, 115, 135], gun=[40, 45, 50, 60]),
        "每 4 次射击在脚下部署一座会连射 3 次的蜂巢炮台",
        "Every 4 shots deploy a sentry that fires 3 times", bounce=[1, 1, 2, 3]),
    arm("sickle", "bloom", "丰收弯镰", "Harvest Hook", "hatchet", "blade",
        [9, 14, 21, 30], [28, 26, 24, 21], 175, 0.08, dict(harvest=[20, 25, 30, 40], hp=[35, 40, 45, 55]),
        "每挥 4 次生长一株幼苗。成熟后靠近可回血并震击",
        "Every 4 swings grow a sprout. Approach when ripe to heal and strike"),
    arm("ram", "guard", "拆城拳", "Gatecrasher", "fist", "heavy",
        [10, 15, 22, 33], [21, 20, 18, 16], 155, 0.08, dict(melee=[85, 100, 125, 150], armor=[135, 160, 190, 235]),
        "每 4 拳震地。冲刺落地时再震一次，叠加护甲伤害",
        "Slam every 4 punches and on dash landing. Slams scale with Armor"),
    arm("deed", "mark", "催债左轮", "Debt Collector", "revolver", "precise",
        [11, 16, 23, 32], [19, 18, 17, 15], 530, 0.18, dict(gun=[90, 105, 125, 150], luck=[12, 15, 18, 22]),
        "每第 6 发额外狙击最远目标，击杀赚 3 材料",
        "Every sixth shot snipes the farthest target. Earn 3 materials on kill", crit_mult=2.5, pierce=[0, 1, 1, 2]),
    arm("nova", "fuse", "逆火花筒", "Backfire", "double_barrel_shotgun", "explosive",
        [3, 4, 5, 7], [40, 38, 36, 32], 355, 0.03, dict(elem=[40, 45, 50, 60], gun=[25, 30, 35, 40]),
        "每 3 轮射击在敌群中埋雷。冲刺引爆场上所有烟花",
        "Every third volley plants a bomb. Dash to detonate all fireworks",
        pellets=[4, 5, 6, 7], spread=0.14, pierce=[0, 0, 1, 2]),
]


def tuning():
    keys = {r["key"] for r in ARMS + RULES}
    assert len(keys) == 18 and not keys.intersection(r["key"] for r in catalog()["entries"])
    assert [w["lane"] for w in ARMS] == list(LANES)
    for arm_data in ARMS:
        assert all(len(row) == 4 for row in [arm_data["damage"], arm_data["cooldown"], *arm_data["scales"].values()])
    return {"rules": RULES, "arms": ARMS, "prices": [21, 40, 76, 144]}
