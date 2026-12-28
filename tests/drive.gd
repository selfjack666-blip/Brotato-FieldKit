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
