"""Levelled weapon blueprints and one-copy rule changes for the native shop."""
from content import LANES, STATS, PERCENT, caption, catalog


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
         "正幸运转暴击，超过 100% 每点 +3% 伤害。骰子额外幸运只计一成，最多 +75",
         "Luck adds Crit. +3% Damage per excess Crit. Only 10% of Dice gains count, up to 75"),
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
         "最大生命仅留 20%，基础总伤害 ×3。与一命通关互斥",
         "Keep 20% Max HP (min 1). Triple base total Damage. Excludes One Hit Wonder"),
]


# One copy per run. The native item handles the small flat stat, the preview
# and actual payout share the same stat computation in drive/stat_rules.gd.
WILD = [
    rule("yeast", "bloom", "巨人酵母", "Giant Yeast", 0, 29, dict(hp=8),
         "每 4 波基础正生命翻倍，最多 ×32。转化出的生命照加",
         "Positive base HP doubles every 4 waves, up to ×32. Converted HP is added afterwards"),
    rule("scrapyard", "guard", "破烂之王", "King of Junk", 0, 26, dict(harvest=5),
         "持有 N 件白色道具，额外获得 N² 收获和 N²% 伤害。计入自身，N 最高 50",
         "Gain N² Harvesting and N²% Damage for N common items. Includes itself, up to 50"),
    rule("spool", "arc", "万转发条", "Redline Spring", 1, 49, dict(attack=15),
         "基础正攻速乘波数，最多 ×20，上限 +3000%。其他转化的攻速照加",
         "Multiply base positive Attack Speed by wave, up to ×20 and +3000%. Add converted Speed once"),
    rule("abacus", "rig", "废铁算盘", "Scrap Abacus", 1, 48, dict(eng=3),
         "每装备 1 把武器，正工程学翻倍。6 把 ×64，最高 9999",
         "Double positive Engineering for each equipped weapon. ×64 at 6, up to 9999"),
    rule("dentures", "guard", "钨钢假牙", "Tungsten Teeth", 1, 44, dict(armor=4),
         "正护甲归零，近战伤害增加原正护甲的平方。最多增加 9999",
         "Spend all positive Armor to gain its square in Melee Damage, up to +9999"),
    rule("circus", "bloom", "怪物园门票", "Freak Show", 1, 49, dict(attack=10),
         "每养 1 只宠物，总伤害翻倍。原版宠物也算，最多 ×64",
         "Double total Damage per pet, including base-game pets, up to ×64"),
    rule("scope", "mark", "天文瞄具", "Deep Sky Sight", 1, 52, dict(range=50),
         "每满 100 正范围，正远程伤害翻倍。先于折叠空间，最多 ×64，最高 9999",
         "Double positive Ranged Damage per 100 Range before Pocket Dimension. Up to ×64 and 9999"),
    rule("snakeeyes", "mark", "灌铅骰子", "Loaded Dice", 2, 74, dict(luck=7),
         "正幸运平方，最高 9999。多出的幸运仅一成转给彩票，最多 +75",
         "Square positive Luck up to 9999. Ticket gets 10% of the extra, up to 75"),
    rule("lastgun", "arc", "独狼弹膛", "Lone Chamber", 2, 79, dict(gun=2),
         "只装备 1 把武器时，总伤害 ×12，额外 +300% 攻速。拿第二把就失效",
         "With exactly one weapon, deal ×12 total Damage and gain +300% Attack Speed"),
    rule("invoice", "fuse", "倒贴发票", "Bad Credit", 2, 77, dict(dodge=-8),
         "16 项基础属性中，每一项负值都让总伤害翻倍。按转换前数值，最多 ×32",
         "Double total Damage per negative primary stat before conversions, up to ×32"),
    rule("busbar", "rig", "万用转接头", "Universal Adapter", 3, 112, dict(elem=4),
         "四系共享最高值。转化增量只传一成，最多 +24，原高值保留",
         "Share the best of four types. Copy 10% of converted gains, up to 24. Keep higher values"),
    rule("martyr", "fuse", "一命通关", "One Hit Wonder", 3, 119, dict(hp=16),
         "生命降到 1，每点 +25% 伤害。转化生命计一成，最多 +40。排斥最后一滴",
         "Keep 1 HP. +25% Damage per HP lost. Count 10% of converted HP, max 40. Excludes Last Drop"),
]


WILD.extend([
    rule("marrow", "bloom", "造血骨髓", "Blood Orchard", 1, 45, dict(leech=3),
         "每 1% 正生命窃取 +10 生命再生。每点正再生再 +2 最大生命，先于巨人酵母",
         "+10 HP Regeneration per positive Life Steal. Each positive Regeneration then grants 2 Max HP before Giant Yeast"),
    rule("bunker", "guard", "肉身堡垒", "Meat Fortress", 2, 61, dict(hp=14),
         "每满 25 最大生命，额外 +3 护甲。先于钨钢假牙和一命通关，最多 +999",
         "+3 Armor per 25 Max HP before Tungsten Teeth and One Hit Wonder. Up to +999"),
    rule("giantstar", "fuse", "红巨星", "Red Giant", 3, 115, dict(attack=-20),
         "每把 IV 阶武器让总伤害变成 3 倍。6 把 ×729，面板伤害最高 +99999%",
         "Triple total Damage per tier IV weapon. ×729 at 6, up to +99999% Damage"),
    rule("insurance", "mark", "过期保险", "Expired Insurance", 1, 47, dict(dodge=12),
         "正闪避每 1% 额外 +2% 暴击率。闪避每超过 60% 一点，再 +20% 伤害",
         "+2% Crit per positive Dodge. Gain +20% Damage per point of Dodge above 60%"),
    rule("reverse", "arc", "倒车档", "Reverse Gear", 0, 26, dict(speed=-12),
         "把负速度翻成正数，每翻转 1% 再 +5% 攻速。陆行锚仍按负速度结算",
         "Turn negative Speed positive and gain 5% Attack Speed for each point flipped. Land Anchor still applies"),
    rule("disco", "rig", "六色灯球", "Disco Reactor", 2, 74, dict(eng=5),
         "每拥有一种不同流派的电台强化，总伤害翻倍。每系只算一次，最多 ×64",
         "Double total Damage for every distinct radio discipline in your cards, up to ×64"),
])

GEAR = [
    rule("thunderbill", "arc", "雷鸣鸟哨", "Thunder Whistle", 0, 28, dict(elem=4),
         "雷喉鸦充能距离减半，连电额外弹跳 3 次",
         "Volt Vulture charges in half the distance and chains to 3 extra enemies"),
    rule("ratchet", "rig", "反击棘轮", "Return Ratchet", 1, 45, dict(eng=5),
         "反甲虫拦弹冷却缩至 0.55 秒，反击同时瞄准 3 个敌人",
         "Shellback blocks every 0.55s and counters up to 3 targets"),
    rule("rootpot", "bloom", "贪吃花盆", "Bottomless Pot", 0, 30, dict(harvest=12),
         "食腐根每 3 秒咬一次，回复 4 生命，受伤时也能播种",
         "Carrion Root bites every 3s, heals 4 HP and plants even while injured"),
    rule("chewtoy", "guard", "磨牙轮胎", "Chew Tire", 1, 45, dict(melee=5),
         "三眼獒扑咬半径 ×1.5，0.3 秒后在落点再咬一次",
         "Tri-Maw pounces in a 50% larger radius and bites again at the landing spot after 0.3s"),
    rule("inductor", "mark", "牵引线圈", "Tractor Coil", 1, 44, dict(luck=18),
         "磁尾蛭每次吸取上限 3 → 6，每吸 3 份就充能并发射磁刃",
         "Magnet Leech retrieves up to 6 materials and charges a magnetic blade every 3"),
    rule("torpedo", "fuse", "鱼雷罐头", "Tinned Torpedoes", 1, 48, dict(elem=5),
         "爆浆豚每次吐 4 枚炸弹，回溯引爆后立刻重新装填",
         "Blowfuse spits 4 bombs per volley and reloads instantly on Rewind"),
]

GADGETS = [
    rule("rollers", "arc", "音爆轮鞋", "Sonic Skates", 1, 52, dict(speed=6),
         "冲刺容量 +2，每第 2 次冲刺从起点发出震波",
         "Hold 2 more dashes. Every second dash sends a shockwave from the starting point"),
    rule("backtrack", "guard", "回程车票", "Return Ticket", 1, 47, dict(armor=2),
         "回溯时补满冲刺，并在出发点与落点各产生一次震地",
         "Rewind restores all dashes and slams both ends of the trip"),
    rule("sundial", "rig", "停摆沙漏", "Still Hourglass", 2, 68, dict(attack=10),
         "超频延长到 8 秒，最后 2.4 秒均能打出完美压轴",
         "Overdrive lasts 8s. Land a perfect finisher in the last 2.4s"),
    rule("doublecore", "mark", "双黄蛋", "Double Yolk", 2, 73, dict(crit=8),
         "完美压轴保留 2 颗金芯，回溯剩余冷却减少 4 秒",
         "Perfect finishers keep 2 cores and shorten remaining Rewind cooldown by 4s"),
    rule("firecracker", "fuse", "开席礼炮", "Party Cannon", 1, 56, dict(damage=12),
         "施放主动技时，向附近生命最高的敌人倾泻 6 枚延时炸弹",
         "On active skill use, drop 6 timed bombs around the toughest nearby enemy"),
    rule("seedpouch", "bloom", "炸芽豆荚", "Pop Seeds", 0, 30, dict(regen=3),
         "每次捡到金芯或冲刺反击充能，在身边播种 2 株爆炸幼苗",
         "Charge a core by pickup or dash counter to plant 2 explosive sprouts nearby"),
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
        "冲刺连电，每 4 发冲刺充能快进 1 秒",
        "Dash to chain lightning. Every 4 shots advance dash recharge by 1s", pierce=[2, 3, 4, 6]),
    arm("hive", "rig", "蜂巢铳", "Hive Driver", "pistol", "tool",
        [5, 8, 12, 17], [22, 21, 19, 17], 430, 0.04, dict(eng=[85, 100, 115, 135], gun=[40, 45, 50, 60]),
        "每 4 发架设一座三连射炮台",
        "Every 4 shots deploy a sentry that fires 3 times", bounce=[1, 1, 2, 3]),
    arm("sickle", "bloom", "丰收弯镰", "Harvest Hook", "hatchet", "blade",
        [9, 14, 21, 30], [28, 26, 24, 21], 175, 0.08, dict(harvest=[20, 25, 30, 40], hp=[35, 40, 45, 55]),
        "每 4 刀播种，成熟后靠近可回血并震击",
        "Every 4 swings grow a sprout. Approach when ripe to heal and strike"),
    arm("ram", "guard", "拆城拳", "Gatecrasher", "fist", "heavy",
        [10, 15, 22, 33], [21, 20, 18, 16], 155, 0.08, dict(melee=[85, 100, 125, 150], armor=[135, 160, 190, 235]),
        "每 4 拳或冲刺落地时震地，受护甲加成",
        "Slam every 4 punches and on dash landing. Slams scale with Armor"),
    arm("deed", "mark", "催债左轮", "Debt Collector", "revolver", "precise",
        [11, 16, 23, 32], [19, 18, 17, 15], 530, 0.18, dict(gun=[90, 105, 125, 150], luck=[12, 15, 18, 22]),
        "第6发狙最远敌人，击杀+3材料",
        "Every sixth shot snipes the farthest target. Earn 3 materials on kill", crit_mult=2.5, pierce=[0, 1, 1, 2]),
    arm("nova", "fuse", "逆火花筒", "Backfire", "double_barrel_shotgun", "explosive",
        [3, 4, 5, 7], [40, 38, 36, 32], 355, 0.03, dict(elem=[40, 45, 50, 60], gun=[25, 30, 35, 40]),
        "每3轮埋雷，冲刺引爆所有烟花",
        "Every third volley plants a bomb. Dash to detonate all fireworks",
        pellets=[4, 5, 6, 7], spread=0.14, pierce=[0, 0, 1, 2]),
]


def companion(key, lane, zh, en, tier, price, tag, text, english):
    return dict(key=key, lane=lane, name=[zh, en], kind="good", tier=tier, price=price,
                limit=1, stats={}, labels=[[], []], pet=True, tags=["pet", "stat_" + STATS[tag][0]],
                detail=["宠物 · " + text, "Pet · " + english])


PETS = [
    companion("volt", "arc", "雷喉鸦", "Volt Vulture", 0, 29, "elem",
              "每移动 420 距离，连电 3 个目标。冲刺直接充满。受元素伤害加成",
              "Move 420 units to chain through 3 enemies. Dash to charge instantly. Scales with Elemental Damage"),
    companion("aegis", "rig", "反甲虫", "Shellback", 1, 46, "eng",
              "每 1.6 秒拦弹反击。近身还能用双钳剪击，受工程学加成",
              "Intercept a shot and counter every 1.6s. Also snaps at close targets. Scales with Engineering"),
    companion("tuber", "bloom", "食腐根", "Carrion Root", 1, 43, "harvest",
              "每 6 秒咬一口敌人，回复 2 生命。满血改为播种，回溯刷新冷却",
              "Bites every 6s. Heal 2 HP or plant a sprout at full health. Rewind resets the bite"),
    companion("maw", "guard", "三眼獒", "Tri-Maw", 0, 32, "melee",
              "每 2.4 秒扑咬一片敌人。冲刺后追加一扑。受近战伤害和护甲加成",
              "Pounces every 2.4s. Dash for an extra pounce. Scales with Melee Damage and Armor"),
    companion("magnet", "mark", "磁尾蛭", "Magnet Leech", 1, 45, "luck",
              "每 0.8 秒吸回 3 份材料。每吸 6 份发射磁刃，冲刺充能快进 1 秒",
              "Retrieve up to 3 materials every 0.8s. Every 6 retrieved fire a blade and advance dash recharge by 1s"),
    companion("blister", "fuse", "爆浆豚", "Blowfuse", 2, 59, "elem",
              "每 3 秒向敌群吐两枚延时炸弹，回溯引爆所有烟花。受元素和爆炸加成",
              "Spit 2 delayed bombs every 3s. Rewind detonates all fireworks. Scales with Elemental and Explosions"),
]


def pet_scene(key):
    # Stable per-species paths for the game's PetEffect save and unapply logic.
    return f'''[gd_scene load_steps=5 format=2]

[ext_resource path="res://entities/units/pet/pet.tscn" type="PackedScene" id=1]
[ext_resource path="res://mods-unpacked/SpudLab-FieldKit/drive/companion.gd" type="Script" id=2]
[ext_resource path="res://entities/units/unit/stats.gd" type="Script" id=3]

[sub_resource type="Resource" id=1]
script = ExtResource( 3 )
health = 10
speed = 375
speed_randomization = 0
damage = 0
knockback_resistance = 1.0
can_drop_consumables = false

[node name="FieldKitPet_{key}" instance=ExtResource( 1 )]
collision_layer = 0
collision_mask = 0
script = ExtResource( 2 )
stats = SubResource( 1 )
can_be_targeted_by_bosses = false
species = "{key}"
'''


# The newest radio choice retunes the five-second burst, without removing
# stat bonuses or the passive effects of the earlier choices.
FORMS = {
    "arc": dict(name=["雷蛇", "Voltage"], detail=["连锁闪电，冲刺加速充能", "Chain lightning and faster dash recharge"]),
    "rig": dict(name=["蜂群", "Swarm"], detail=["左右炮台边走边扫射", "Two flanking cannons fire on the move"]),
    "bloom": dict(name=["繁花", "Bloom"], detail=["脚下开花，回血并震伤周围", "Healing shockwaves at your feet"]),
    "guard": dict(name=["铁壁", "Bulwark"], detail=["先免伤 1.5 秒，连续砸地", "1.5 s immunity and repeated ground slams"]),
    "mark": dict(name=["赏金雨", "Payday"], detail=["连狙远敌，击杀赚材料", "Hunt distant targets for materials"]),
    "fuse": dict(name=["流星雨", "Meteor"], detail=["追着敌群投下一串炸弹", "Drop a barrage of homing bombs"]),
}


# Card, shop guide, HUD and offline planner all read the same six finishers.
FINISHERS = {
    "arc": (["雷网回放", "Live Wire"], ["放电 3 次，绕回起点或交叉走线可闭环", "Shock 3 times. Cross your trail or return to close a loop"]),
    "rig": (["三角炮阵", "Triad"], ["在身边架起三座连射炮台", "Deploy 3 sentries around you"]),
    "bloom": (["回春花园", "Sanctuary"], ["开花震地 4 次，圈内回血", "4 pulses hurt foes and heal you inside"]),
    "guard": (["弹幕奉还", "Reprisal"], ["免伤震地，反弹至多 6 发敌弹", "Guard, slam and return up to 6 shots"]),
    "mark": (["头号通缉", "Most Wanted"], ["三连狙血量最高的敌人，狙杀赚 5 材料", "Triple-tap the healthiest foe, +5 on kill"]),
    "fuse": (["聚星爆", "Implosion"], ["六枚炸弹从外向内引爆", "Collapse a ring of 6 bombs"]),
}


# Only the companion aligned with the current burst answers a perfect finish.
ASSISTS = {
    "volt": ["额外连电最多 6 个敌人", "Chain up to 6 more foes"],
    "aegis": ["3 秒内加速拦截，最多 3 发", "Rapidly block up to 3 shots in 3s"],
    "tuber": ["花园两侧各长出一株成熟幼苗", "Grow two ripe sprouts in the garden"],
    "maw": ["立即出扑，落地再震一次", "Pounce with an extra shockwave"],
    "magnet": ["远距离吸取最多 9 份材料", "Draw in up to 9 distant materials"],
    "blister": ["1 秒后在爆心追加一次大爆炸", "Blast the center again after 1s"],
}


AWAKEN = {
    "rail": ["冲刺留下 2 秒电轨", "Dash leaves a live rail for 2s"],
    "hive": ["冲刺起点和落点都架炮", "Dash deploys a sentry at both ends"],
    "sickle": ["收割时射出 3 枚种子", "Harvest fires seeds at 3 targets"],
    "ram": ["0.4 秒后再震一圈", "Larger aftershock 0.4s after each slam"],
    "deed": ["狙杀可再追 2 人", "Lethal snipes jump to 2 more foes"],
    "nova": ["地雷分裂成 3 枚子雷", "Each planted bomb splits into 3"],
}


def request_book(pets, rules):
    # Keep the grid and its shortcuts identical in game and in the offline guide.
    pairs = {
        "flywheel": "reverse", "oath": "invoice", "rings": "marrow", "twin": "abacus",
        "mirror": "scope", "ticket": "snakeeyes", "anchor": "reverse", "axle": "insurance",
        "fold": "scope", "idle": "invoice", "tape": "backtrack", "glass": "ticket",
        "yeast": "martyr", "scrapyard": "rings", "spool": "lastgun", "abacus": "busbar",
        "dentures": "bunker", "circus": "volt", "scope": "fold", "snakeeyes": "ticket",
        "lastgun": "spool", "invoice": "oath", "busbar": "abacus", "martyr": "yeast",
        "marrow": "rings", "bunker": "dentures", "giantstar": "disco", "insurance": "axle",
        "reverse": "anchor", "disco": "giantstar", "rollers": "backtrack", "backtrack": "tape",
        "sundial": "doublecore", "doublecore": "sundial", "firecracker": "seedpouch", "seedpouch": "rollers",
    }
    for pet in pets:
        pairs[pet["key"]] = pet["gear"]
        pairs[pet["gear"]] = pet["key"]
    ordinary = [r for r in catalog()["entries"] if r["kind"] == "good"]
    # Each page has five rows. Basic combat pairs occupy the first two
    # rows on page two, leaving the pets one Up from their matching gear.
    for a, b in zip(ordinary[::2], ordinary[1::2]):
        pairs[a["key"]] = b["key"]
        pairs[b["key"]] = a["key"]
    grid = [r["key"] for r in WILD + RULES + ordinary[::2] + ordinary[1::2] + GADGETS + pets + GEAR]
    assert len(grid) == len(pairs) == 60 and set(grid) == set(pairs) == {r["key"] for r in pets + rules + ordinary}
    assert all(k != v and v in pairs for k, v in pairs.items())
    labels = [["stat_" + v[0], v[1:], "%" if k in PERCENT else ""] for k, v in STATS.items()]
    return dict(grid=grid, pairs=pairs, stats=labels)


# Shared inventory quota. Costs match the final, non-recursive pass in
# stat_rules and the guide. Native tradeoffs are called out here as well.
STAKES = {
    "yeast": ("速度 −30%", "−30% Speed"),
    "scrapyard": ("速度 −25%", "−25% Speed"),
    "spool": ("范围 −150", "−150 Range"),
    "abacus": ("正攻速减半", "Halve positive Attack Speed"),
    "dentures": ("失去全部正护甲", "Lose positive Armor"),
    "circus": ("每只宠物 −2 护甲，最多 −12", "−2 Armor per pet, up to −12"),
    "scope": ("攻速 −40%", "−40% Attack Speed"),
    "snakeeyes": ("最大生命减半", "Halve Max HP"),
    "lastgun": ("仅限单武器，护甲 −6", "One weapon only, −6 Armor"),
    "invoice": ("正生命再生归零", "Lose positive HP Regen"),
    "busbar": ("闪避 −30%", "−30% Dodge"),
    "martyr": ("只剩 1 点最大生命", "Only 1 Max HP"),
    "marrow": ("转化后正窃取归零", "Lose positive Life Steal after conversion"),
    "bunker": ("速度 −25%", "−25% Speed"),
    "giantstar": ("每波额外 1 只精英", "One extra elite per wave"),
    "insurance": ("护甲 −8", "−8 Armor"),
    "reverse": ("范围 −100", "−100 Range"),
    "disco": ("每系 −5% 速度，最多 −30%", "−5% Speed per discipline, up to −30%"),
    "ticket": ("护甲 −10", "−10 Armor"),
    "glass": ("最大生命只留 1/5", "Keep 1/5 Max HP"),
}


def tuning():
    keys = {r["key"] for r in ARMS + RULES + WILD + GEAR + GADGETS + PETS}
    assert len(keys) == 54 and not keys.intersection(r["key"] for r in catalog()["entries"])
    assert [w["lane"] for w in ARMS] == list(LANES)
    for arm_data in ARMS:
        assert all(len(row) == 4 for row in [arm_data["damage"], arm_data["cooldown"], *arm_data["scales"].values()])
    arms = [dict(row, awaken=AWAKEN[row["key"]]) for row in ARMS]
    assert set(FINISHERS) == set(FORMS) == set(LANES)
    forms = {k: dict(v, finisher=FINISHERS[k][0], finish_tip=FINISHERS[k][1]) for k, v in FORMS.items()}
    assert {p["key"] for p in PETS} == set(ASSISTS) and [p["lane"] for p in PETS] == list(LANES)
    assert [r["lane"] for r in GEAR] == list(LANES)
    pets = [dict(p, assist=ASSISTS[p["key"]], gear=g["key"]) for p,g in zip(PETS,GEAR)]
    rules = RULES + [dict(r, wild=True) for r in WILD]
    rules += [dict(g, buddy=p["key"]) for p,g in zip(PETS,GEAR)]
    rules += [dict(g, gadget=True) for g in GADGETS]
    assert set(STAKES) == {r["key"] for r in WILD} | {"ticket", "glass"}
    rules = [dict(row, risk=STAKES[row["key"]]) if row["key"] in STAKES else row for row in rules]
    for row in rules:
        if row["key"] in ("glass", "martyr"):
            row["conflict"] = "martyr" if row["key"] == "glass" else "glass"
    return {"forms": forms, "pets": pets, "rules": rules, "requests": request_book(pets, rules),
            "arms": arms, "prices": [21, 40, 76, 144]}
