"""Authored character, module and shop data. Compiled to JSON by build.py."""

# Keys are part of the save format. Positions in these lists are not IDs.
LANES = ("arc", "rig", "bloom", "guard", "mark", "fuse")
COLORS = ("52DFFC", "FFC051", "8CE574", "FF7187", "C39BFF", "FF8D4C")
TITLES = [
    ("逐电", "Storm"), ("阵地", "Fort"), ("培育", "Garden"),
    ("搏击", "Boxing"), ("悬赏", "Hunt"), ("焰火", "Demolition"),
]
STATS = {
    "hp": ("max_hp", "最大生命", "Max HP"),
    "armor": ("armor", "护甲", "Armor"),
    "attack": ("attack_speed", "攻速", "Attack speed"),
    "damage": ("percent_damage", "伤害", "Damage"),
    "dodge": ("dodge", "闪避", "Dodge"),
    "eng": ("engineering", "工程学", "Engineering"),
    "elem": ("elemental_damage", "元素伤害", "Elemental damage"),
    "range": ("range", "范围", "Range"),
    "gun": ("ranged_damage", "远程伤害", "Ranged damage"),
    "melee": ("melee_damage", "近战伤害", "Melee damage"),
    "harvest": ("harvesting", "收获", "Harvesting"),
    "luck": ("luck", "幸运", "Luck"),
    "speed": ("speed", "速度", "Speed"),
    "crit": ("crit_chance", "暴击率", "Crit chance"),
    "regen": ("hp_regeneration", "生命再生", "HP regeneration"),
    "leech": ("lifesteal", "生命窃取", "Life steal"),
}
PERCENT = {"speed", "attack", "damage", "dodge", "leech", "crit"}

# The keys follow LANES order. A build can activate several distinct pairs.
LINKS = {
    "arc_rig": ("静电炮台", "Tesla Turret", "架炮时每 2.2 秒额外连击 2 个敌人", "Chain to 2 foes every 2.2s while deployed"),
    "arc_bloom": ("闪芽", "Flash Bud", "收割时从幼苗处放出 3 段闪电", "Harvesting releases a 3-target chain"),
    "arc_guard": ("雷拳", "Thunder Fist", "连击冲击波额外触发 3 段闪电", "Combo pulses add 3 lightning hits"),
    "arc_mark": ("锁定放电", "Live Wire", "每次锁定新悬赏目标时电击它", "Zap newly marked enemies"),
    "arc_fuse": ("雷管", "Blasting Cap", "每 2 枚烟花炸开时再电击 2 个敌人", "Every other detonation zaps 2 enemies"),
    "rig_bloom": ("自动温室", "Autofarm", "架炮时自动收割全场成熟的幼苗", "Harvest all ripe sprouts while deployed"),
    "rig_guard": ("铁拳过载", "Iron Rush", "连击冲击波让双管炮移动开火 2 秒", "Combo pulses allow 2s of mobile fire"),
    "rig_mark": ("火控雷达", "Fire Control", "架炮时每 1.5 秒额外射击悬赏目标", "Sentries fire at the bounty every 1.5s"),
    "rig_fuse": ("迫击炮", "Mortar", "炮台每 3 轮齐射向远处敌人投弹", "Every third volley lobs a distant bomb"),
    "bloom_guard": ("回春拳", "Rebound", "连击冲击波在脚下播种一株幼苗", "Combo pulses plant a sprout"),
    "bloom_mark": ("赏金果", "Prize Fruit", "击杀悬赏目标后在原地播种", "Bounty kills plant a sprout at the target"),
    "bloom_fuse": ("爆裂花粉", "Blast Pollen", "收割时留下一枚 0.6 秒引信的烟花", "Harvesting leaves a 0.6s firework"),
    "guard_mark": ("格斗委托", "Prizefight", "悬赏击杀额外计入 3 次近身击杀", "Each bounty adds 3 combo points"),
    "guard_fuse": ("拳套引线", "Fire Gloves", "连击冲击波在左右各点燃一枚烟花", "Combo pulses launch 2 side fireworks"),
    "mark_fuse": ("高危悬赏", "Hot Target", "悬赏目标被击杀时在原地爆炸", "Bounty kills trigger an explosion"),
}


def hero(key, zh, en, skill, active, command, stats, weapons, tags, mastery):
    return dict(key=key, lane=key, name=[zh, en], skill=skill, active=active, command=command,
                stats=stats, weapons=weapons.split(), tags=tags.split(), mastery=mastery)


HEROES = [
    hero("arc", "引雷员", "Storm Runner",
         ["每移动 360 距离，闪电连击至多 3 个敌人", "Move 360 units to chain lightning through up to 3 enemies"],
         ["雷暴", "Thunderstorm"], ["雷暴逐个跳向近敌，最多 9 个目标，不重复命中", "Lightning jumps up to 9 times, hitting each enemy once"],
         dict(elem=3, speed=10, armor=-3), "wand taser lightning_shiv smg stick shuriken",
         "stat_elemental_damage stat_speed", ["连击增至 5 个目标，充能距离降至 270", "5 targets, charges in 270 units"]),
    hero("rig", "铆钉师", "Riveter",
         ["站定 0.9 秒架起双管炮，移动时收起", "Stand still for 0.9s to deploy a twin sentry. Moving recalls it"],
         ["交叉火力", "Crossfire"], ["双臂交叉扫射 5 秒，移动时持续开火", "Mobile crossfire covers both flanks for 5s"],
         dict(eng=5, armor=2, speed=-10), "wrench screwdriver plank rock pistol stick",
         "stat_engineering structure", ["架炮只需 0.4 秒，并加装第三根炮管", "Deploy in 0.4s with a third barrel"]),
    hero("bloom", "育种师", "Seedkeeper",
         ["每 6 秒播种，2 秒后靠近收割，回复 2 生命并震伤敌人", "Plant every 6s. Step near a 2s-old sprout to heal 2 and hit nearby enemies"],
         ["春雷", "Spring Tide"], ["收割并震击，留在花园内分 3 次共回 3 生命", "Reap and strike. Stay in the garden for 3 heals of 1 HP"],
         dict(harvest=15, hp=4, attack=-15), "pruner hand chopper scissors stick wand",
         "stat_harvesting stat_max_hp", ["播种间隔降至 4 秒，每次收割额外回复 1", "Plant every 4s and heal 1 more per harvest"]),
    hero("guard", "擂台手", "Ringsider",
         ["近身击杀 6 个敌人后打出冲击波，回复 1 生命", "Every 6 kills within 240 units, release a shockwave and heal 1"],
         ["重锤", "Haymaker"], ["巨拳在脚下砸落，0.18 秒后震击，命中回复 4 生命", "A giant fist strikes your cast position after 0.18s. Heal 4 on hit"],
         dict(melee=4, hp=5, range=-45, gun=-3), "fist knife rock spiky_shield scissors stick",
         "stat_melee_damage stat_lifesteal", ["只需击杀 4 个，冲击波半径增加 55", "Only 4 kills needed. Radius +55"]),
    hero("mark", "悬赏客", "Bounty Scout",
         ["猎杀带准星的目标，4 秒内击杀可得 3 材料", "Kill the marked enemy within 4s to earn 3 materials"],
         ["结算", "Cash Out"], ["狙击并溅射，主弹击杀悬赏目标减 4 秒冷却", "Snipe with splash. Kill the bounty directly for -4s cooldown"],
         dict(gun=3, range=55, harvest=-15), "pistol smg revolver crossbow slingshot knife",
         "stat_ranged_damage stat_crit_chance", ["每次赏金增至 5，换目标更快", "Earn 5 per bounty, shorter delay"]),
    hero("fuse", "烟火师", "Fusekeeper",
         ["每 2.6 秒在脚下埋一枚烟花，1.3 秒后炸开", "Drop a firework every 2.6s. It detonates after 1.3s"],
         ["压轴礼炮", "Finale"], ["引爆场上烟花，身边 6 发礼炮顺时针起爆", "Detonate all fuses. Six rockets burst clockwise"],
         dict(elem=3, damage=12, speed=-7, armor=-1), "shredder plank torch double_barrel_shotgun pistol wand",
         "stat_elemental_damage explosion", ["引信缩至 0.9 秒，炸开半径增加 50", "0.9s fuse and +50 blast radius"]),
]


def card(key, zh, en, stats, text="", eng=""):
    return dict(key=key, name=[zh, en], stats=stats, detail=[text, eng])


# Each channel offers two trigger modules and two stat packages.
MODULES = {
    "arc": [
        card("static", "静电鞋", "Static Soles", dict(speed=4),
             "每移动 240 距离，向最近敌人放电一次", "Zap the nearest enemy every 240 units moved"),
        card("capacitor", "并联电容", "Capacitor", dict(elem=2),
             "施放主动技时，额外连击 4 个敌人", "Your active skill also chains to 4 enemies"),
        card("slipstream", "顺风道", "Slipstream", dict(speed=9, dodge=7, hp=-2)),
        card("ion", "离子风", "Ion Wind", dict(elem=5, attack=7, armor=-1)),
    ],
    "rig": [
        card("drone", "蜂鸟机", "Hummingbird", dict(eng=2),
             "每 3 秒自动向至多 2 个目标开火，可移动", "Shoot up to 2 targets every 3s, even while moving"),
        card("winch", "手摇发电机", "Hand Dynamo", dict(armor=1),
             "站定时主动技冷却速度翻倍", "Recharge your active twice as fast while stationary"),
        card("bulkhead", "铆接壁垒", "Bulkhead", dict(armor=4, eng=3, speed=-5)),
        card("gears", "精密齿轮", "Gear Train", dict(eng=5, range=35)),
    ],
    "bloom": [
        card("dew", "晨露", "Morning Dew", dict(harvest=6),
             "每 5 秒回复 1 生命", "Heal 1 every 5s"),
        card("rhizome", "共生根", "Root Network", dict(hp=3),
             "施放主动技时播种一株可回复 2 生命的爆裂幼苗", "Using your active plants a burst sprout that heals 2"),
        card("orchard", "立体果园", "Orchard", dict(harvest=16, luck=6, damage=-6)),
        card("graft", "嫁接", "Grafting", dict(regen=4, hp=5, speed=-3)),
    ],
    "guard": [
        card("parry", "反震拳", "Counterpunch", dict(melee=2),
             "受伤时震击近身敌人，冷却 2 秒", "Release a pulse when hurt. 2s cooldown"),
        card("salve", "止血带", "Tourniquet", dict(hp=3),
             "生命不足一半时，主动技额外回复 5 生命", "Actives heal 5 more below half HP"),
        card("spar", "贴身缠斗", "Infighting", dict(melee=5, leech=4, range=-30)),
        card("footwork", "蝴蝶步", "Footwork", dict(dodge=10, speed=5, armor=-1)),
    ],
    "mark": [
        card("tips", "零头赏金", "Loose Change", dict(luck=5),
             "每击杀 12 个敌人获得 2 材料", "Gain 2 materials per 12 enemies killed"),
        card("salvo", "狙击手记", "Spotter", dict(crit=4),
             "每 4 秒狙击范围内最远的敌人", "Snipe the farthest target in reach every 4s"),
        card("eagle", "鹰眼", "Eagle Eye", dict(gun=4, range=50, hp=-3)),
        card("lucky", "幸运弹壳", "Lucky Brass", dict(crit=10, luck=12, attack=-5)),
    ],
    "fuse": [
        card("ash", "余烬接力", "Ash Relay", dict(elem=2),
             "每击杀 8 个敌人，在其脚下埋一枚烟花", "Drop a firework at every 8th kill"),
        card("flare", "信号弹", "Signal Flare", dict(damage=6),
             "主动技额外向附近 2 个敌人投掷烟花", "Actives lob fireworks at 2 enemies"),
        card("kindle", "烈性燃料", "Hot Fuel", dict(damage=17, armor=-2)),
        card("fanfare", "连珠炮", "Cannonade", dict(attack=14, elem=3, range=-20)),
    ],
}


def gear(key, zh, en, tier, price, limit, stats, text="", eng=""):
    return dict(card(key, zh, en, stats, text, eng), tier=tier, price=price, limit=limit)


GOODS = {
    "arc": [
        gear("fin", "尾翼", "Tail Fin", 0, 18, 1, dict(speed=4, attack=3, hp=-1),
             "跑满400后急停，电击来路。落空留电1.5秒，补击1人", "Run 400, then stop to zap your trail. Misses leave one zap for 1.5s"),
        gear("cell", "摩擦电池", "Friction Cell", 1, 42, 1, dict(elem=1),
             "每移动 500 距离，向 2 个敌人放电", "Zap 2 enemies every 500 units moved"),
    ],
    "rig": [
        gear("ruler", "游标卡尺", "Calipers", 0, 21, 1, dict(eng=2, range=15, attack=-4),
             "站定0.8秒打桩，移动拉线3秒。每个敌人只伤一次", "Stop for 0.8s, then move. 3s wire hits each foe once"),
        gear("tripod", "折叠脚架", "Tripod", 2, 72, 1, dict(armor=1),
             "站定后每 1.5 秒发射一发工程弹", "Fire an engineering shot every 1.5s standing still"),
    ],
    "bloom": [
        gear("loam", "营养土", "Rich Soil", 0, 21, 1, dict(harvest=6, regen=1, speed=-2),
             "最多3枚落地水果每2秒射刺", "Up to 3 uncollected fruits each fire a thorn every 2s"),
        gear("cress", "口袋菜园", "Pocket Garden", 2, 69, 1, dict(harvest=4),
             "每 10 秒播种一株幼苗，2 秒后靠近可回血并震击", "Every 10s plant a sprout. Approach after 2s to heal and pulse"),
    ],
    "guard": [
        gear("wrap", "拳击绷带", "Hand Wraps", 0, 19, 1, dict(hp=3, melee=1, range=-12),
             "受伤后2秒内贴身击杀，夺回最多6点损失的生命", "Kill up close within 2s of a hit to reclaim up to 6 of the HP lost"),
        gear("gong", "开场锣", "Opening Bell", 1, 40, 1, dict(melee=2),
             "每波前 3 次受伤时震击近身敌人", "Pulse the first 3 times you take damage each wave"),
    ],
    "mark": [
        gear("lens", "单筒镜", "Monocular", 1, 36, 1, dict(gun=2, crit=4, speed=-3),
             "近（≤180）远（≥350）交替击杀，加射3枪。冷却2秒", "Alternate close (≤180) and far (≥350) kills for 3 shots. 2s cooldown"),
        gear("voucher", "委托单", "Contract", 2, 68, 1, dict(luck=4),
             "每击杀 20 个敌人获得 3 材料", "Gain 3 materials per 20 enemies killed"),
    ],
    "fuse": [
        gear("flint", "打火石", "Flint", 0, 20, 1, dict(elem=2, damage=3, regen=-1),
             "每8杀连爆最多3次。连爆期间不计数", "Every 8 kills, chain up to 3 blasts. Kills during a chain do not count"),
        gear("clock", "发条雷", "Clock Mine", 1, 45, 1, dict(speed=-2),
             "每 5 秒埋一枚烟花，1.3 秒后炸开", "Drop a firework every 5s. It detonates after 1.3s"),
    ],
}


def caption(stats, lang):
    return ["{:+d}{} {} ".format(n, "%" if key in PERCENT else "", STATS[key][lang+1]).strip()
            for key, n in stats.items()]


# One low-tier item changes each weapon's behaviour, once per player.
PARTNERS = {
    "fin": ("rail", "逐电轨道枪 · 冲刺冷却−1秒", "Sliprail · Hit to recharge Dash by 1s"),
    "ruler": ("hive", "蜂巢铳 · 拉线时在桩上架炮", "Hive Driver · Drawing the wire deploys a turret"),
    "loam": ("sickle", "丰收弯镰 · 成熟幼苗也射刺", "Harvest Hook · Ripe sprouts fire too"),
    "wrap": ("ram", "拆城拳 · 夺回生命时震地", "Gatecrasher · Slam when reclaiming HP"),
    "lens": ("deed", "催债左轮 · 第三枪变狙击", "Debt Collector · Shot three becomes a bounty shot"),
    "flint": ("nova", "逆火花筒 · 首爆引燃一枚烟花", "Backfire · The first blast lights one nearby bomb"),
}


def catalog():
    entries = []
    for i, lane in enumerate(LANES):
        for kind, group in (("hero", [HEROES[i]]), ("chip", MODULES[lane]), ("good", GOODS[lane])):
            for source in group:
                entry = dict(source, kind=kind, lane=lane)
                entry["labels"] = [caption(source["stats"], j) for j in range(2)]
                entry["stats"] = {"stat_" + STATS[k][0]: n for k, n in source["stats"].items()}
                if kind == "good":
                    entry["tracking"] = {"wrap":"HEALTH_RECOVERED", "voucher":"MATERIALS_GAINED"}.get(entry["key"], "DAMAGE_DEALT")
                if entry["key"] in PARTNERS:
                    weapon, zh, en = PARTNERS[entry["key"]]
                    entry.update(partner_weapon=weapon, pair_text=[zh, en])
                entries.append(entry)
    assert len({d["key"] for d in entries}) == len(entries) == 42
    assert list(LINKS) == [a + "_" + b for i, a in enumerate(LANES) for b in LANES[i+1:]]
    return dict(lanes=LANES, colors=COLORS, titles=TITLES, entries=entries, links=LINKS, waves=[1, 4, 8, 12, 16])
