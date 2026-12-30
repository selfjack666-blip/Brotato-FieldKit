extends "res://lab/radio.gd"
# This harness is run by a private local editor instance, never in Steam.

func at(key):
	return Utils.get_stat(Keys.generate_hash("stat_" + key), 0)


func set_raw(key, amount):
	var id = Keys.generate_hash("stat_" + key)
	RunData.add_stat(id, int(amount - Utils.fieldkit_raw(id, 0)), 0)


func test_forge():
	setup("vanilla")
	check(db.families.size()==6 and db.rules.size()==42,"six families and forty-two unique rules")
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
		if not (db.entries[key].get("wild",false) or db.entries[key].has("buddy") or db.entries[key].get("gadget",false)):
			RunData.add_item(db.objects[key],0)
	var vals = {"armor":-12,"speed":-10,"max_hp":72,"harvesting":56,"luck":119,"crit_chance":11,
		"engineering":19,"elemental_damage":8,"range":65,"melee_damage":10,"ranged_damage":0,"percent_damage":10,
		"attack_speed":-20,"hp_regeneration":5}
	for key in vals:
		set_raw(key,vals[key])
	var expected = {"armor":-17, "speed":-10,"max_hp":20,"hp_regeneration":10,"crit_chance":130,
		"engineering":23,"elemental_damage":23, "melee_damage":30,"ranged_damage":30,"range":0,
		"percent_damage":545, "attack_speed":-20}
	for key in expected:
		print("STATS ",key," ",vals[key]," -> ",at(key)," expected=",expected[key])
		check(at(key)==expected[key],"formula " + key)
	check(RunData.get_player_max_health(0)==20,"real health cap")
	check(WeaponService.apply_damage_bonus(100,0)==645,"real weapon multiplier")
	set_raw("speed",18)
	check(at("speed")==9 and at("attack_speed")==34 and at("armor")==-22,"speed conversion before negative threshold, then ticket cost")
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
	var newcomers = {}
	var all_goods={}
	for item in ItemService.items:
		if item.my_id.begins_with("item_spudlab_") or (item.my_id.begins_with("item_fieldkit_") and not item.my_id.begins_with("item_fieldkit_module_")):
			all_goods[item.my_id_hash]=true
	for key in db.rules:
		var row = db.entries[key]
		if row.get("wild",false) or row.has("buddy") or row.get("gadget",false):
			newcomers[db.objects[key].my_id_hash] = true
	check(newcomers.size()==30,"new store items only")
	for boosted in [false,true]:
		ItemService.fieldkit_weighted = boosted
		var total = [0,0,0,0,0,0,0,0,0,0,0]
		for wave in [1,6,12,18]:
			setup("arc",6)
			RunData.current_wave = wave
			seed(86171+wave)
			var previous = []
			var counts = [0,0,0,0,0,0,0,0,0,0,0]
			for _roll in n:
				var args = ItemServiceGetShopItemsArgs.new([[],[],[],[]],0)
				args.prev_items = previous
				var offers = ItemService.get_player_shop_items(wave,0,args)
				var flags = [false,false,false,false,false]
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
						if item.my_id_hash in all_goods:
							counts[10]+=1
						if newcomers.has(item.my_id_hash):
							flags[4]=true
						if item.my_id_hash in ItemService.fieldkit_shelf:
							flags[0]=true
							counts[5]+=1
						if item.my_id_hash in ItemService.fieldkit_pets:
							flags[3]=true
							counts[8]+=1
						if item.my_id.begins_with("item_fieldkit_module_"):
							check(false,"private card in shop")
				for k in 3:
					counts[k] += int(flags[k])
				counts[7] += int(flags[3])
				counts[9] += int(flags[4])
				previous=offers
			print("RADIO ODDS boosted=",boosted," wave=",wave," n=",n," rules/arms/match/armslots/goodslots/rulehits/matchhits/pets/pethits/new/allgoods=",counts)
			for k in counts.size():
				total[k]+=counts[k]
		result.append(total)
		print("RADIO TOTAL boosted=",boosted," n=",n*4," counts=",total)
	check(result[1][0] > result[0][0]*1.7, "rule discovery boost")
	check(result[1][1] > result[0][1]*1.15,"weapon discovery boost")
	check(result[1][2] > result[0][2]*1.12,"held family boost")
	check(result[1][10]>result[1][4]*0.70 and result[1][10]<result[1][4]*0.88,"70-88% mod item slots including pets and earlier stock")
	check(result[1][7]>result[0][7]*1.2,"pets found more often")
	check(result[1][9]>result[0][9]*1.7,"thirty newest items found more often")
	for key in db.rules + db.pets:
		RunData.add_item(db.objects[key],0)
	var respected = true
	for _roll in 250:
		var args = ItemServiceGetShopItemsArgs.new([[],[],[],[]],0)
		for slot in ItemService.get_player_shop_items(18,0,args):
			if slot[0] is ItemData and (slot[0].my_id_hash in ItemService.fieldkit_shelf or slot[0].my_id_hash in ItemService.fieldkit_pets):
				respected=false
	check(respected,"all forty-eight native purchase limits")
	finish()


func begin_arena(trained=true):
	if trained:
		trained_fixture()
	var bridge = Node.new()
	get_tree().root.add_child(bridge)
	get_tree().current_scene = bridge
	get_tree().change_scene(MenuData.game_scene)


func record_iframe_end(clock,actor):
	clock.append(actor.seconds)


func test_flight():
	seed(4714)
	setup("arc",6)
	# Unrelated wave enemies can start a second i-frame before the
	# controlled 17 HP hit. Keep both real, stationary hit targets below.
	DebugService.no_enemies=true
	RunData.current_wave=2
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
	# A later contact can restart the native timer. Observe the actual end
	# of the landing protection, independently from any subsequent hit.
	var expired = []
	var limit = a.seconds + p._invincibility_timer.time_left
	p._invincibility_timer.connect("timeout",self,"record_iframe_end",[expired,a],CONNECT_ONESHOT)
	snapshot("recalled")
	get_tree().paused = true
	var paused_time = d.chronos
	var saved_charge = d.charges
	press(KEY_SPACE)
	yield(get_tree().create_timer(0.18,true),"timeout")
	check(d.charges==saved_charge and abs(d.chronos-paused_time)<0.0001,"paused input ignored")
	get_tree().paused = false
	yield(get_tree().create_timer(1.18),"timeout")
	print("RADIO LANDING expected=",limit," ended=",expired," timer=",p._invincibility_timer.time_left," hp=",p.current_stats.health)
	check(expired.size()==1 and abs(expired[0]-limit)<0.10 and a.seconds>d.shield_end,"native timer ends landing protection on time")
	check(d.charges==d.capacity and (p._invincibility_timer.is_stopped() or p.current_stats.health<pre),"dash recharge and vulnerable again")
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


func test_pets():
	setup("arc",6)
	RunData.add_stat(Keys.stat_max_hp_hash,150,0)
	for key in db.pets:
		var item = db.objects[key]
		var ef = item.effects[0]
		check(ef is PetEffect and ef.scene!=null and "pet" in item.tags,"real PetEffect "+key)
		RunData.add_item(item,0)
	check(RunData.get_nb_pets(0)==6 and RunData.get_scaling_bonus(2,"pet",1,true,0)==12,"native pet count scaling 2x6")
	RunData.remove_item(db.objects.maw,0)
	check(RunData.get_nb_pets(0)==5,"unapply only one companion")
	RunData.add_item(db.objects.maw,0)
	begin_arena()
	yield(get_tree().create_timer(2.45),"timeout")
	var a = get_tree().current_scene.get_node("FieldKitPilot0")
	var pets = {}
	for pet in a.spawner.pets:
		if "species" in pet:
			pets[pet.species] = pet
			print("RADIO PET ",pet.species," size=",pet.sprite.texture.get_size()," pos=",pet.global_position," delta=",pet.global_position.distance_to(a.pilot.global_position))
			check(pet.loaded and pet.keeper==a.pilot and pet.sprite.texture.get_width()==106 and pet.poses.size()==24,"attached animated pet "+pet.species)
	check(pets.size()==6,"spawned six different species")
	if pets.size()!=6:
		finish()
		return
	for i in 6:
		var foe = spawn_near(a,314,TAU*i/6,9999)
		foe._can_move = false
		foe.stats = foe.stats.duplicate()
		foe.stats.knockback_resistance = 1.0
	var p = a.pilot
	a.world.spawn_gold(9,p.global_position + Vector2(417,187),0)
	p.current_stats.health -= 11
	pets.tuber.timer = 0.0
	var scene = load("res://projectiles/bullet_enemy/enemy_projectile.tscn")
	var proj = a.world.get_node_from_pool(scene.get_instance_id(),a.world._enemy_projectiles)
	if proj==null:
		proj = scene.instance()
		proj.set_meta("pool_id",scene.get_instance_id())
		a.world.add_enemy_projectile(proj)
	else:
		proj.shoot()
	proj.global_position = p.global_position+Vector2(145,0)
	proj.velocity = Vector2.LEFT*26
	pets.aegis.timer = 0.0
	var start = p.global_position
	yield(get_tree().create_timer(0.44),"timeout")
	snapshot("companions")
	var e = a.totals.events
	check(e.get("aegis",0)==1 and not proj._hitbox.active,"block a native enemy shot thru its hitbox")
	check(e.get("tuber",0)>=1 and a.totals.healing>=2,"bite and recover")
	yield(get_tree().create_timer(1.24),"timeout")
	press(KEY_SPACE)
	yield(get_tree().create_timer(0.76),"timeout")
	a._drop(p.global_position,3.0,1.0,"pet_test")
	pets.tuber.timer = 5.0
	press(KEY_E)
	yield(get_tree().create_timer(0.42),"timeout")
	print("RADIO PET EVENTS ", e)
	for k in ["volt","maw","magnet","magnet_charge","blister","blister_recall","maw_dash"]:
		check(e.get(k,0)>0, "companion mechanic "+k)
	check(e.get("tuber",0)>=2,"rewind resets companion bite")
	check(RunData.get_player_gold(0)>=36,"materials actually picked up")
	var original = pets.volt._animation.modulate.a
	pets.volt._update_transparency(0.42)
	check(abs(pets.volt._animation.modulate.a-0.42)<0.001,"native pet opacity setting")
	pets.volt._update_transparency(original)
	snapshot("pet_follow")
	yield(get_tree().create_timer(1.38),"timeout")
	for k in pets:
		check(pets[k].global_position.distance_to(start)<560,"follows player "+k)
	finish()


func test_kennel():
	setup("vanilla")
	RunData.add_gold(1500,0)
	RunData.current_wave = 8
	for key in ["magnet","tuber"]:
		RunData.add_item(db.objects[key],0)
	for key in ["volt","aegis","maw","blister"]:
		RunData.forced_shop_items.append([db.objects[key],8])
	var shop = add_scene(RunData.get_shop_scene_path())
	yield(get_tree().create_timer(0.82),"timeout")
	snapshot("pets_for_sale")
	for i in 4:
		var card = shop._get_shop_items_container(0).get_shop_item_node(i)
		var before = RunData.get_player_gold(0)
		var price = card.value
		card._button.emit_signal("pressed")
		yield(get_tree().create_timer(0.19),"timeout")
		check(RunData.get_nb_pets(0)==i+3 and RunData.get_player_gold(0)==before-price, "buy pet "+str(i))
	# Like the pause/exit path, persist the post-purchase shop state.
	shop.on_paused()
	yield(get_tree().create_timer(0.38),"timeout")
	check(ProgressData.saved_run_state.has_run_state, "pet inventory saved by the game")
	finish()


func test_pets_again():
	if not ProgressData.saved_run_state.has_run_state:
		check(false,"no pet fixture")
		finish()
		return
	RunData.continue_current_run_in_shop()
	var shop = add_scene(RunData.get_shop_scene_path())
	yield(get_tree().create_timer(0.65),"timeout")
	check(RunData.get_nb_pets(0)==6,"all pet effects restored")
	for key in db.pets:
		var item = RunData.get_player_item(db.objects[key].my_id_hash,0)
		check(item!=null and item.effects[0] is PetEffect and item.effects[0].scene!=null,"restored effect scene "+key)
	shop._get_go_button(0).emit_signal("pressed")
	yield(get_tree().create_timer(2.42),"timeout")
	var a = get_tree().current_scene.get_node_or_null("FieldKitPilot0")
	check(a!=null and a.spawner.pets.size()==6 and a.hud==null,"vanilla character continues with six pets and no hotkey HUD")
	snapshot("pets_restored")
	finish()


func test_v2seed():
	setup("bloom",1)
	for key in ["dew","rhizome","cress"]:
		RunData.add_item(db.objects[key],0)
	RunData.add_gold(347,0)
	RunData.current_wave=4
	add_scene(RunData.get_shop_scene_path())
	yield(get_tree().create_timer(0.85),"timeout")
	check(ProgressData.saved_run_state.has_run_state, "2.0 real save fixture")
	finish()


func test_v2resume():
	RunData.continue_current_run_in_shop()
	var shop = add_scene(RunData.get_shop_scene_path())
	yield(get_tree().create_timer(0.67),"timeout")
	var data=db.inventory(0)
	check(data.role=="bloom" and data.chips==["dew","rhizome"] and data.gear.has("cress"),"2.0 loadout unchanged")
	check(RunData.current_wave==4 and RunData.get_player_gold(0)==377,"2.0 wallet and wave")
	check(db.tune(0,"bloom") and db.inventory(0).pinned=="bloom","2.0 unnumbered cards can be retuned")
	check(db.tune(0,"") and db.inventory(0).chips==["dew","rhizome"],"unpin old cards without changing their order")
	shop._get_go_button(0).emit_signal("pressed")
	yield(get_tree().create_timer(1.9),"timeout")
	var a=get_tree().current_scene.get_node_or_null("FieldKitPilot0")
	check(a!=null and a._master("bloom") and a.drive.charges==2 and a.growth.size()>0,"continued a 2.0 run in a 3.0 battle")
	snapshot("migrated")
	finish()


func test_v3seed():
	setup("arc",6)
	RunData.current_wave = 16
	RunData.add_gold(2600,0)
	for key in ["deed","hive","nova","ram","rail"]:
		RunData.add_weapon(db.families[key][2],0)
	var order = ["static","capacitor","lucky","salvo","salve"]
	for i in order.size():
		RunData.add_item(db.module_for_pick(order[i],i+1),0)
	var lucky = RunData.get_player_item(db.objects.lucky.my_id_hash,0)
	var after = RunData.mutate_item(lucky,0)
	if after==null:
		RunData.remove_item(lucky,0,false,false)
		RunData.add_item(lucky,0)
	check(db.inventory(0).chips==order and db.objects.lucky.effects[0].custom_key=="","native item reorder preserves acquisition order and shared catalog")
	print("RADIO MUTATION ",after!=null," deck=",db.inventory(0).chips)
	for item in [db.families.rail[2],db.objects.flywheel,db.objects.tape,db.objects.maw]:
		RunData.forced_shop_items.append([item,16])
	var shop=add_scene(RunData.get_shop_scene_path())
	yield(get_tree().create_timer(0.9),"timeout")
	snapshot("full_inventory")
	for j in 4:
		var card=shop._get_shop_items_container(0).get_shop_item_node(j)
		var price=card.value
		var before=RunData.get_player_gold(0)
		card._button.emit_signal("pressed")
		yield(get_tree().create_timer(0.24),"timeout")
		check(price>0 and RunData.get_player_gold(0)==before-price,"actual price paid "+str(j))
	check(has_red() and RunData.get_player_weapons_ref(0).size()==6,"native full inventory auto-combine to IV")
	check(at("attack_speed")>0 and db.inventory(0).gear.has("tape") and RunData.get_nb_pets(0)==1,"combination of rule, pet and weapon")
	snapshot("auto_combined")
	shop.on_paused()
	yield(get_tree().create_timer(0.42),"timeout")
	check(ProgressData.saved_run_state.has_run_state,"saved rule and weapon progress")
	finish()


func has_red():
	for gun in RunData.get_player_weapons_ref(0):
		if gun.my_id=="weapon_fieldkit_rail_4":
			return gun.upgrades_into==null and gun.get_current_stats(0).damage>0
	return false


func test_v3resume():
	if not ProgressData.saved_run_state.has_run_state:
		check(false,"no v3 fixture")
		finish()
		return
	RunData.continue_current_run_in_shop()
	var shop=add_scene(RunData.get_shop_scene_path())
	yield(get_tree().create_timer(0.76),"timeout")
	var bag = db.inventory(0)
	check(bag.chips==["static","capacitor","lucky","salvo","salve"],"module chronology survived a complete restart")
	check(bag.gear.has("flywheel") and bag.gear.has("tape") and has_red() and RunData.get_nb_pets(0)==1,"rules, red weapon and pet reloaded")
	shop._get_go_button(0).emit_signal("pressed")
	yield(get_tree().create_timer(2.4),"timeout")
	var a = get_tree().current_scene.get_node("FieldKitPilot0")
	check(a.drive.arsenal.guns.size()==6 and a.drive.rewind_period==6.0 and a.spawner.pets.size()==1,"restored equipment bound to live actors")
	check(a.skill=="arc" and a.form=="guard" and a.drive.surge.lane=="guard" and a.abilities.mark,"separate hero, latest form and paired passives")
	check(a.drive.encore!=null and not a.drive.encore.finish() and a.totals.events.get("finish",0)==0,"no phantom finisher on a restored loadout")
	snapshot("v3_restored")
	finish()


func test_overclock():
	setup("arc",6)
	RunData.add_stat(Keys.stat_max_hp_hash,650,0)
	begin_arena()
	yield(get_tree().create_timer(1.38),"timeout")
	var a=get_tree().current_scene.get_node("FieldKitPilot0")
	var d=a.drive
	var s=d.surge
	check(s.prime and s.charge==2 and not s.active(),"first wave has two free initial cores")
	check(db.sounds.size()==13 and AudioServer.get_bus_index("Sound")>=0 and d.impact_sound.bus=="Sound","skill and pet cues use game sound volume")
	for i in 4:
		var foe=spawn_near(a,370,i*PI/2,90000)
		foe._can_move=false
	var bullet=load("res://projectiles/bullet_enemy/enemy_projectile.tscn")
	var shot=a.world.get_node_from_pool(bullet.get_instance_id(),a.world._enemy_projectiles)
	if shot==null:
		shot=bullet.instance()
		shot.set_meta("pool_id",bullet.get_instance_id())
		a.world.add_enemy_projectile(shot)
	else:
		shot.shoot()
	shot.global_position=a.pilot.global_position+Vector2(135,0)
	shot.velocity=Vector2.LEFT*16
	press(KEY_SPACE)
	yield(get_tree().create_timer(0.21),"timeout")
	check(a.totals.events.get("deflect",0)==1 and not shot._hitbox.active,"dash catches active enemy shot via the native hitbox")
	check(s.active() and s.charge==0 and a.totals.events.get("counter",0)==1 and a.totals.events.get("surge",0)==1,"one counter activates first overdrive")
	check(d.impact_sound.stream==db.sounds.burst and d.motion_sound.stream==db.sounds.dash,"distinct impact and dash streams")
	var until=s.until
	var check_time=a.seconds
	get_tree().paused=true
	yield(get_tree().create_timer(0.27,true),"timeout")
	check(abs(check_time-a.seconds)<0.001 and s.until==until,"pause freezes overdrive")
	get_tree().paused=false
	snapshot("first_counter")
	s.collect("test_extra")
	check(s.charge==0 and s.until==until,"no charge or extension while active")
	yield(get_tree().create_timer(5.1),"timeout")
	a.world.on_chal_popup()
	yield(get_tree().create_timer(0.15),"timeout")
	check(a.hud.offset.y<=-100,"clear the native achievement panel")
	a.world.on_chal_popout()
	yield(get_tree().create_timer(0.54),"timeout")
	check(a.hud.offset.y==0,"return to the lower margin")
	check(not s.active() and a.totals.events.get("pulse_arc",0)>=7,"five-second burst ends in real time")
	Engine.time_scale=2.0
	for lane in db.lane_ids:
		s.until=-1.0
		s.next_drop=0
		s.gems.clear()
		s.charge=0
		a.form=lane
		s.configure(a,d)
		s.prime=false
		s.charge=0
		s.drop(a.pilot.global_position)
		yield(get_tree().create_timer(0.08),"timeout")
		check(s.charge==1 and s.gems.empty(),"floor pickup "+lane)
		s.collect("core")
		s.collect("risk_core")
		yield(get_tree().create_timer(0.22),"timeout")
		check(s.active() and a.totals.events.get("pulse_"+lane,0)>=1 and s.title==db.forms[lane].name[0],"running form "+lane)
		if lane=="guard":
			check(a.pilot._invincibility_timer.time_left>0.95,"temporary protection on Bulwark")
		if lane=="fuse":
			check(a.totals.events.get("surge_bomb",0)>0,"targeted barrage")
		snapshot("form_"+lane)
	for i in 92:
		a.bursts.emit("burst",a.pilot.global_position,85,s.CORE,0.4)
	check(a.bursts.layers.size()==a.bursts.LIMIT,"bounded effect list")
	print("RADIO OVERCLOCK ",a.totals.events)
	finish()


func test_drive_shop():
	seed(1674)
	for rule in ["melee","ranged","empty","red","ban","lock"]:
		setup("arc",6)
		var fx=RunData.get_player_effects(0)
		match rule:
			"melee":
				fx[Keys.no_ranged_weapons_hash]=1
			"ranged":
				fx[Keys.no_melee_weapons_hash]=1
			"empty":
				fx[Keys.effect_no_weapon_in_shop_hash]=1
			"red":
				fx[Keys.min_weapon_tier_hash]=3
			"ban":
				RunData.players_data[0].banned_items.append(db.families.rail[0].my_id_hash)
				RunData.players_data[0].banned_items.append(db.objects.oath.my_id_hash)
			"lock":
				fx[Keys.guaranteed_shop_items_hash]=[[db.objects.rings.my_id_hash,1]]
		var ok = true
		for trial in 110:
			var args=ItemServiceGetShopItemsArgs.new([[],[],[],[]],0)
			var offers=ItemService.get_player_shop_items(1,0,args)
			var count = 0
			for offer in offers:
				var item=offer[0]
				if item is WeaponData:
					count+=1
					if rule=="melee":
						ok=ok and item.type==WeaponData.Type.MELEE
					if rule=="ranged":
						ok=ok and item.type==WeaponData.Type.RANGED
					if rule=="red":
						ok=ok and int(item.tier)==3
				if rule=="ban":
					ok=ok and not item.my_id_hash in RunData.players_data[0].banned_items
			if rule=="lock":
				ok=ok and offers[2][0].my_id_hash==db.objects.rings.my_id_hash
			ok=ok and count==(0 if rule=="empty" else 2)
		check(ok,"native shop constraints "+rule)
	setup("arc",6)
	var picked = 0
	var good = 0
	for key in ["rail","deed","ram","hive","nova"]:
		RunData.add_weapon(db.families[key][2],0)
	RunData.current_wave=14
	for boost in [false,true]:
		ItemService.fieldkit_weighted=boost
		var usable = 0
		var weapons = 0
		seed(12345)
		for trial in 500:
			var args = ItemServiceGetShopItemsArgs.new([[],[],[],[]],0)
			for offer in ItemService.get_player_shop_items(14,0,args):
				var item=offer[0]
				if item is WeaponData:
					weapons+=1
					if item.weapon_id in db.arm_ids and RunData.can_take_weapon(item,0):
						usable+=1
		print("RADIO USABLE boost=",boost," n=",weapons," direct_merges=",usable)
		if boost:
			check(usable*float(picked)>weapons*float(good)*1.3,"weight ready-to-merge weapons at full inventory")
		picked=weapons
		good=usable
	finish()


func gamepad(button):
	var event = InputEventJoypadButton.new()
	event.button_index = button
	event.device = 0
	event.pressed = true
	Input.parse_input_event(event)
	var released=event.duplicate()
	released.pressed=false
	Input.parse_input_event(released)


func test_pad():
	setup("rig",6)
	RunData.current_wave=1
	RunData.add_gold(450,0)
	var shop=add_scene(RunData.get_shop_scene_path())
	yield(get_tree().create_timer(0.68),"timeout")
	var radio=shop.get_node("FieldKitRadio")
	ProgressData.settings.holding_button=false
	var rolls=shop._reroll_count[0]
	gamepad(JOY_XBOX_Y)
	yield(get_tree().create_timer(0.37),"timeout")
	check(shop._reroll_count[0]==rolls+1 and not radio.open,"Y is the native shop reroll")
	var price=RunData.get_player_gold(0)
	gamepad(10)
	yield(get_tree().create_timer(0.22),"timeout")
	check(radio.open and radio.page=="pick" and db.pad,"View opens radio")
	gamepad(JOY_DPAD_RIGHT)
	yield(get_tree().create_timer(0.12),"timeout")
	check(radio.selected==1 and not radio.shuffled,"D-pad moves card focus")
	gamepad(JOY_XBOX_X)
	yield(get_tree().create_timer(0.16),"timeout")
	check(radio.shuffled and RunData.get_player_gold(0)==price and shop._reroll_count[0]==rolls+1,"X refreshes only the free draft")
	snapshot("controller_draft")
	gamepad(JOY_R)
	yield(get_tree().create_timer(0.12),"timeout")
	check(radio.page=="links","RB shows synergy chart")
	gamepad(10)
	yield(get_tree().create_timer(0.12),"timeout")
	gamepad(JOY_XBOX_B)
	yield(get_tree().create_timer(0.16),"timeout")
	check(not radio.open and radio.pending==1 and shop.is_processing_input(),"B defers and preserves the draft")
	TranslationServer.set_locale("en")
	gamepad(10)
	yield(get_tree().create_timer(0.21),"timeout")
	snapshot("en_draft")
	var first=radio.offers[radio.selected]
	gamepad(JOY_XBOX_A)
	yield(get_tree().create_timer(0.19),"timeout")
	check(not radio.open and db.inventory(0).chips==[first],"A chooses exactly once")
	check(RunData.fieldkit_locked(RunData.fieldkit_skills()).size()==3,"first pad choice earns exactly one skill")
	trained_fixture()
	shop._get_go_button(0).emit_signal("pressed")
	yield(get_tree().create_timer(2.72),"timeout")
	var a=get_tree().current_scene.get_node("FieldKitPilot0")
	gamepad(JOY_R)
	yield(get_tree().create_timer(0.23),"timeout")
	check(a.totals.events.get("dash",0)==1 and a.hud.labels[1].text.begins_with("RB"),"RB dash and live prompt")
	gamepad(JOY_L)
	yield(get_tree().create_timer(0.12),"timeout")
	check(a.totals.events.get("rewind",0)==1,"LB rewind")
	gamepad(JOY_XBOX_X)
	yield(get_tree().create_timer(0.11),"timeout")
	check(a.totals.skills==1,"X active")
	gamepad(JOY_XBOX_Y)
	yield(get_tree().create_timer(0.2),"timeout")
	check(db.auto_cast and a.hud.labels[0].text.begins_with("X"),"Y in battle enables auto")
	snapshot("pad_battle")
	press(KEY_H)
	yield(get_tree().create_timer(0.24),"timeout")
	check(not db.auto_cast and a.hud.labels[0].text.begins_with("Q") and a.hud.labels[1].text.begins_with("Space"),"switch back to keyboard")
	snapshot("en_keys")
	finish()


func test_red():
	setup("guard",6)
	trained_fixture()
	RunData.remove_weapon_by_index(0,0)
	RunData.current_wave=3
	for family in db.families:
		var row=db.arms[family]
		var guns=db.families[family]
		check(not row.awaken[0] in guns[1].get_effects_text(0) and row.awaken[0] in guns[2].get_effects_text(0) and row.awaken[0] in guns[3].get_effects_text(0),"III preview and IV description "+family)
		RunData.add_weapon(guns[3],0)
	RunData.add_stat(Keys.stat_max_hp_hash,200,0)
	RunData.add_gold(1800,0)
	for key in ["deed","hive","sickle","nova"]:
		RunData.forced_shop_items.append([db.families[key][2 if key=="hive" else 3],3])
	var shop=add_scene(RunData.get_shop_scene_path())
	yield(get_tree().create_timer(0.8),"timeout")
	snapshot("red_stock")
	shop._get_go_button(0).emit_signal("pressed")
	yield(get_tree().create_timer(1.57),"timeout")
	var a=get_tree().current_scene.get_node("FieldKitPilot0")
	var inv=a.drive.arsenal
	check(inv.awakened.size()==6 and inv.guns.size()==6,"all six red evolutions bound")
	var events=a.totals.events
	for i in 3:
		var weak=spawn_near(a,1078-i*31,0.47+i*0.026,1)
		weak._can_move=false
	var payout=RunData.get_player_gold(0)
	inv._release({"key":"deed","rank":4})
	check(events.get("deed_chain",0)==2 and RunData.get_player_gold(0)==payout+9,"three distinct lethal snipes pay exactly 9")
	for i in 5:
		var foe=spawn_near(a,150+i*65,(i%2)*0.18,160000)
		foe._can_move=false
		foe.stats=foe.stats.duplicate()
		foe.stats.knockback_resistance=1.0
	a.shells.clear()
	inv._release({"key":"nova","rank":4})
	a._detonate(0)
	check(a.shells.size()==3 and events.get("nova_split",0)==3,"three fragments")
	for i in range(2,-1,-1):
		a._detonate(i)
	check(a.shells.empty() and events.get("nova_split",0)==3,"child bombs cannot split recursively")
	a._plant(a.pilot.global_position,"test_harvest")
	a._reap(a.growth.size()-1)
	check(events.get("sickle_seeds",0)==1,"harvest seeks three targets")
	press(KEY_SPACE)
	yield(get_tree().create_timer(0.31),"timeout")
	check(inv.rails.size()==1 and events.get("rail_zap",0)>0,"swept electrified rail damage")
	check(events.get("hive_bridge",0)==1 and inv.sentries.size()>=2,"hive at each end")
	snapshot("rail")
	yield(get_tree().create_timer(0.46),"timeout")
	check(events.get("ram_echo",0)>0 and events.get("ram_land",0)>0,"delayed larger aftershock")
	snapshot("shock")
	yield(get_tree().create_timer(1.7),"timeout")
	check(inv.rails.empty(),"rail expires")
	print("RADIO AWAKE ",events)
	finish()


# Optional migration test. Only reads an explicitly staged fixture inside the
# sandbox. Do not consult Steam directories or publish player data.
func test_restore_probe():
	var src=File.new()
	if src.open("user://fixture.json",File.READ)!=OK or not ProgressData.saved_run_state.has_run_state:
		check(false,"local migration fixture not available")
		finish()
		return
	var data=parse_json(src.get_as_text()).current_run_state
	src.close()
	var known=data.players_data[0]
	RunData.continue_current_run_in_shop()
	var shop=add_scene(RunData.get_shop_scene_path())
	yield(get_tree().create_timer(0.8),"timeout")
	var bag=db.inventory(0)
	check(RunData.current_wave==int(data.current_wave) and RunData.get_player_gold(0)==int(known.gold),"preserved wave and materials")
	check(RunData.get_player_character(0).my_id==known.current_character,"preserved character")
	for group in ["items","weapons"]:
		var ids=[]
		var expected=[]
		for item in RunData.players_data[0][group]:
			ids.append(item.my_id)
		for original in known[group]:
			expected.append(original.my_id)
		ids.sort()
		expected.sort()
		check(ids==expected,group+" match original saved inventory")
	var offers=shop.get_player_shop_items(0)
	var same=offers.size()==data.shop_items[0].size()
	if same:
		for i in offers.size():
			var ref=data.shop_items[0][i]
			if ref.empty():
				same=same and offers[i].empty()
			else:
				same=same and not offers[i].empty() and offers[i][0].my_id==ref[0].my_id
	check(same,"same native shop items")
	check(not shop.get_node("FieldKitRadio").open and db.available(RunData.current_wave,bag.chips)==shop.get_node("FieldKitRadio").pending,"shop controls and draft availability")
	snapshot("resumed_shop")
	shop._get_go_button(0).emit_signal("pressed")
	yield(get_tree().create_timer(3.8),"timeout")
	var a=get_tree().current_scene.get_node_or_null("FieldKitPilot0")
	check(a!=null and a.skill==bag.role and RunData.current_wave==int(data.current_wave)+1 and RunData.wave_in_progress,"playable next wave with prior hero and skill")
	if a!=null and not bag.chips.empty():
		check(a.form==db.entries[bag.chips.back()].lane,"previous module selects appropriate overdrive")
	snapshot("resumed_battle")
	finish()
