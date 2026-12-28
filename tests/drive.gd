extends "res://lab/radio.gd"
# This harness is run by a private local editor instance, never in Steam.

func at(key):
	return Utils.get_stat(Keys.generate_hash("stat_" + key), 0)


func set_raw(key, amount):
	var id = Keys.generate_hash("stat_" + key)
	RunData.add_stat(id, int(amount - Utils.fieldkit_raw(id, 0)), 0)


func test_forge():
	setup("vanilla")
	check(db.families.size()==6 and db.rules.size()==12,"six families and twelve rules")
	for key in db.arms:
		var ok = true
		for tier in 4:
			var w = db.families[key][tier]
			ok = ok and w.my_id_hash != Keys.empty_hash and w.weapon_id_hash in ProgressData.weapons_unlocked
			ok = ok and w in ItemService.get_pool(tier,ItemService.TierData.WEAPONS)
			ok = ok and w.stats.scaling_stats.size()==2 and w.get_current_stats(0).damage > 0
			ok = ok and w.get_weapon_stats_text(0).length() > 2
			ok = ok and w.get_name_text().begins_with(db.arms[key].name[0]) and db.arms[key].detail[0] in w.get_effects_text(0)
			var copy = w.duplicate()
			copy.deserialize_and_merge(w.serialize())
			ok = ok and copy.get_current_stats(0).damage==w.get_current_stats(0).damage and copy.scene==w.scene and copy.weapon_id_hash==w.weapon_id_hash
			if tier<3:
				ok = ok and w.upgrades_into==db.families[key][tier+1] and w.upgrades_into.previous_upgrade==w
			else:
				ok = ok and w.upgrades_into==null
		for hero in db.lane_ids + ["vanilla"]:
			setup(hero)
			ok = ok and db.families[key][0] in RunData.get_player_character(0).starting_weapons
		check(ok,"native tooltip / tier pools / seven rosters / serialize " + key)
		setup(db.arms[key].lane,6)
		var current = RunData.get_player_weapons_ref(0)[0]
		for tier in 3:
			var match_item = RunData.add_weapon(db.families[key][tier],0)
			check(RunData.can_combine(match_item,0), "combinable " + key + " " + str(tier+1))
			current = RunData.combine_weapon(current,match_item,0)
			check(current.my_id==db.families[key][tier+1].my_id and RunData.get_player_weapons_ref(0).size()==1,"combine " + key + " -> " + str(tier+2))
	setup("vanilla")
	for key in db.rules:
		RunData.add_item(db.objects[key],0)
	var vals = {"armor":-12,"speed":-10,"max_hp":72,"harvesting":56,"luck":119,"crit_chance":11,
		"engineering":19,"elemental_damage":8,"range":65,"melee_damage":10,"ranged_damage":0,"percent_damage":10,
		"attack_speed":-20,"hp_regeneration":5}
	for key in vals:
		set_raw(key,vals[key])
	var expected = {"armor":-7, "speed":-10,"max_hp":20,"hp_regeneration":10,"crit_chance":130,
		"engineering":23,"elemental_damage":23, "melee_damage":30,"ranged_damage":30,"range":0,
		"percent_damage":1175, "attack_speed":-20}
	for key in expected:
		print("STATS ",key," ",vals[key]," -> ",at(key)," expected=",expected[key])
		check(at(key)==expected[key],"formula " + key)
	check(RunData.get_player_max_health(0)==20,"real health cap")
	check(WeaponService.apply_damage_bonus(100,0)==1275,"real weapon multiplier")
	set_raw("speed",18)
	check(at("speed")==9 and at("attack_speed")==34 and at("armor")==-12,"speed conversion before negative threshold")
	TempStats.add_stat(Keys.stat_speed_hash,10,0)
	check(at("speed")==14 and at("attack_speed")==64,"temporary input invalidates cache")
	TempStats.remove_stat(Keys.stat_speed_hash,10,0)
	for turn in 80:
		Utils.reset_stat_cache(0)
		if at("max_hp")!=20 or at("speed")!=9:
			check(false,"compound growth")
			break
	RunData.remove_item(db.objects.glass,0)
	check(at("max_hp")==100,"remove glass without permanent change")
	RunData.remove_item(db.objects.flywheel,0)
	check(at("speed")==10 and at("attack_speed")==-20,"remove flywheel and unwind")
	setup("vanilla")
	check(at("attack_speed")==Utils.fieldkit_raw(Keys.stat_attack_speed_hash,0),"new player no retained rules")
	finish()


func test_odds():
	var n = 800
	var result = []
	for boosted in [false,true]:
		ItemService.fieldkit_weighted = boosted
		var total = [0,0,0,0,0,0,0]
		for wave in [1,6,12,18]:
			setup("arc",6)
			RunData.current_wave = wave
			seed(86171+wave)
			var previous = []
			var counts = [0,0,0,0,0,0,0]
			for _roll in n:
				var args = ItemServiceGetShopItemsArgs.new([[],[],[],[]],0)
				args.prev_items = previous
				var offers = ItemService.get_player_shop_items(wave,0,args)
				var flags = [false,false,false]
				for slot in offers:
					var item = slot[0]
					if item is WeaponData:
						counts[3]+=1
						if item.weapon_id in db.arm_ids:
							flags[1]=true
						if item.weapon_id=="weapon_fieldkit_rail":
							flags[2]=true
							counts[6]+=1
					else:
						counts[4]+=1
						if item.my_id_hash in ItemService.fieldkit_shelf:
							flags[0]=true
							counts[5]+=1
						if item.my_id.begins_with("item_fieldkit_module_"):
							check(false,"private card in shop")
				for k in 3:
					counts[k] += int(flags[k])
				previous=offers
			print("RADIO ODDS boosted=",boosted," wave=",wave," n=",n," rules/arms/match/armslots/goodslots/rulehits/matchhits=",counts)
			for k in 7:
				total[k]+=counts[k]
		result.append(total)
		print("RADIO TOTAL boosted=",boosted," n=",n*4," counts=",total)
	check(result[1][0] > result[0][0]*1.7, "rule discovery boost")
	check(result[1][1] > result[0][1]*1.15,"weapon discovery boost")
	check(result[1][2] > result[0][2]*1.12,"held family boost")
	check(result[1][5] < result[1][4]*0.52,"reserve regular item slots")
	for key in db.rules:
		RunData.add_item(db.objects[key],0)
	var respected = true
	for _roll in 250:
		var args = ItemServiceGetShopItemsArgs.new([[],[],[],[]],0)
		for slot in ItemService.get_player_shop_items(18,0,args):
			if slot[0] is ItemData and slot[0].my_id_hash in ItemService.fieldkit_shelf:
				respected=false
	check(respected,"all twelve native purchase limits")
	finish()


func begin_arena():
	var bridge = Node.new()
	get_tree().root.add_child(bridge)
	get_tree().current_scene = bridge
	get_tree().change_scene(MenuData.game_scene)


func test_flight():
	setup("arc",6)
	RunData.add_stat(Keys.stat_max_hp_hash,100,0)
	RunData.add_item(db.objects.tape,0)
	RunData.add_item(db.objects.axle,0)
	RunData.add_item(db.objects.anchor,0)
	set_raw("dodge",30)
	begin_arena()
	yield(get_tree().create_timer(1.45),"timeout")
	var level = get_tree().current_scene
	var a = level.get_node("FieldKitPilot0")
	var d = a.drive
	var p = a.pilot
	var start = p.global_position
	print("RADIO FLIGHT start ",start," size=",ZoneService.get_current_zone_rect()," t=",a.seconds," stat=",d.capacity)
	check(d.capacity==5 and d.charges==5 and d.rewind_period==6.0,"dash and rewind modifiers")
	check(not d.rewind(),"no rewind before history")
	var foe = spawn_near(a,242,0,9999)
	foe._can_move = false
	press(KEY_SPACE)
	yield(get_tree().create_timer(0.07),"timeout")
	var full = p.current_stats.health
	var args = TakeDamageArgs.new(0)
	args.dodgeable = false
	args.armor_applied = false
	p.take_damage(10,args)
	check(d.dashing and d.charges==4 and p.current_stats.health==full and p._invincibility_timer.time_left>0,"Space starts protected dash")
	snapshot("transit")
	check(not d.dash(Vector2.LEFT),"do not spend a second charge in transit")
	yield(get_tree().create_timer(0.25),"timeout")
	print("RADIO FLIGHT finish ",p.global_position," vs ",start," events=",a.totals.events)
	check(not d.dashing and abs(p.global_position.distance_to(start)-540)<12,"anchor doubles displacement")
	check(a.totals.events.get("dash_hit",0)>=1 and a.totals.events.get("rail_chain",0)==1,"swept hit and chain effect")
	yield(get_tree().create_timer(0.37),"timeout")
	check(a.totals.events.get("axle",0)==1 and a.totals.events.get("detonation",0)>=1,"dash time bomb")
	check(p._invincibility_timer.is_stopped(),"iframes expire")
	while a.seconds<2.48:
		yield(get_tree(),"physics_frame")
	var pre = p.current_stats.health
	p.take_damage(17,args)
	var hp = p.current_stats.health
	check(hp==pre-17,"ordinary hit after dash")
	var cash = RunData.get_player_gold(0)
	check(d.lost_health() >= 17, "history knows missing health")
	var at_origin = spawn_near(a,99,0,9999)
	at_origin._can_move = false
	var previous = at_origin.current_stats.health
	snapshot("rewind_ready")
	press(KEY_E)
	yield(get_tree().create_timer(0.10),"timeout")
	print("RADIO REWIND pos=",p.global_position," start=",start," hp=",p.current_stats.health," prior=",hp," timer=",d.chronos)
	check(d.chronos>5.6 and p.global_position.distance_to(start)<10 and p.current_stats.health>=pre,"E restores position and HP")
	check(at_origin.current_stats.health<=previous-15-12*17,"rewind cassette damages at departure")
	check(RunData.get_player_gold(0)==cash and not d.rewind(),"no gold rewind or double use")
	pre = p.current_stats.health
	p.take_damage(6,args)
	check(p.current_stats.health==pre,"protected landing")
	snapshot("recalled")
	get_tree().paused = true
	var paused_time = d.chronos
	var saved_charge = d.charges
	press(KEY_SPACE)
	yield(get_tree().create_timer(0.18,true),"timeout")
	check(d.charges==saved_charge and abs(d.chronos-paused_time)<0.0001,"paused input ignored")
	get_tree().paused = false
	yield(get_tree().create_timer(1.18),"timeout")
	check(d.charges==d.capacity and p._invincibility_timer.is_stopped(),"dash recharge and no permanent immunity")
	p.global_position = d.bounded(Vector2(-99999,-99999))
	check(not d.dash(Vector2(-1,-1)) and d.charges==d.capacity,"wall cannot spend a charge")
	finish()


func test_arsenal():
	setup("fuse",6)
	for key in ["rail","deed","ram","hive","sickle"]:
		RunData.add_weapon(db.families[key][2],0)
	RunData.add_stat(Keys.stat_attack_speed_hash,100,0)
	RunData.add_stat(Keys.stat_max_hp_hash,150,0)
	begin_arena()
	yield(get_tree().create_timer(0.58),"timeout")
	var a = get_tree().current_scene.get_node("FieldKitPilot0")
	for i in 9:
		var enemy = spawn_near(a,121 if i%2==0 else 263,i*TAU/9,99999)
		# Hold the range targets in place under combined knockback from six
		# weapons. A moving crowd is covered by the full-wave test.
		enemy._can_move = false
		enemy.stats = enemy.stats.duplicate()
		enemy.stats.knockback_resistance = 1.0
	var inv = a.drive.arsenal
	check(inv.guns.size()==6,"all weapon scripts bound")
	for info in inv.guns.values():
		var gun = info.gun
		print("RADIO HAND ",info.key," dim=",gun.sprite.texture.get_size()," dmg=",gun.current_stats.damage," period=",gun.current_stats.cooldown)
		check(gun.sprite.texture==db.tex_cache[info.key+"_hand"] and gun.current_stats.damage>0, "custom texture and damage " + info.key)
	yield(get_tree().create_timer(2.01),"timeout")
	snapshot("arsenal")
	yield(get_tree().create_timer(3.95),"timeout")
	for info in inv.guns.values():
		print("RADIO SHOTS ",info.key," ",info.shots)
		check(info.shots>=inv.PERIOD[info.key],"actual volleys " + info.key)
	var events = a.totals.events
	print("RADIO GUNS ",events)
	for key in ["hive","hive_fire","sickle","harvest","rail_cycle","deed","nova","ram"]:
		check(events.get(key,0)>0,"native attack callback "+key)
	var victim = spawn_near(a,1000,0,1)
	check(inv._release({"key":"deed","rank":3}) and events.get("debt",0)>0,"a lethal sixth shot pays out")
	a._drop(a.pilot.global_position,1.5,1.0,"manual_test")
	var n = events.get("detonation",0)
	a.drive.dash(Vector2.RIGHT)
	yield(get_tree().create_timer(0.26),"timeout")
	check(events.get("nova_dash",0)==1 and events.get("detonation",0)>n,"dash lights the fuses")
	check(events.get("ram_land",0)==1 and events.get("rail_chain",0)==1,"dash lands punch and chain")
	snapshot("slam")
	finish()
