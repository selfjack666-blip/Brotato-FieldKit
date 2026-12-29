extends "res://lab/encore.gd"
# All purchases, transitions and inventory queries use the editor profile.

func test_v31seed():
	test_tune()


func test_v31resume():
	test_tune_again()


func equip_wild(keys):
	for k in keys:
		RunData.add_item(db.objects[k],0)


func test_wild():
	seed(832)
	setup("vanilla")
	var n = 0
	for key in db.rules:
		if not db.entries[key].get("wild",false):
			continue
		n += 1
		var item = db.objects[key]
		var raw = Utils.fieldkit_bag(0,true).base
		var count = RunData.get_player_items_ref(0).size()
		var tooltip = item.get_effects_text(0)
		check(item.max_nb==1 and "试算" in tooltip and item.icon.get_size()==Vector2(128,128), "unique native preview "+key)
		check(Utils.fieldkit_bag(0,true).base.hash()==raw.hash() and count==RunData.get_player_items_ref(0).size(), "preview has no side effects "+key)
		RunData.add_item(item,0)
		check("现有" in item.get_effects_text(0) and db.inventory(0).gear.has(key), "owned display "+key)
		RunData.remove_item(item,0)
		check(not db.inventory(0).gear.has(key) and raw.hash()==Utils.fieldkit_bag(0,true).base.hash(), "unequip "+key)
	check(n==12,"twelve new unique items")
	setup("vanilla")
	equip_wild(["yeast","rings"])
	set_raw("max_hp",40)
	set_raw("harvesting",40)
	set_raw("percent_damage",0)
	for pair in [[1,60],[3,60],[4,120],[7,120],[8,240],[12,480],[16,960],[19,960],[20,1920],[200,1920]]:
		RunData.current_wave = pair[0]
		check(at("max_hp")==pair[1] and RunData.get_player_max_health(0)==pair[1],"wave scaling "+str(pair[0]))
	equip_wild(["martyr"])
	set_raw("max_hp",40)
	check(at("max_hp")==1 and at("percent_damage")==47975,"sacrifice consumes grown HP once")
	check(WeaponService.apply_damage_bonus(100,0)==48075,"native weapon uses 480.75x multiplier")
	equip_wild(["glass"])
	check(at("max_hp")==1 and at("percent_damage")==99999,"damage safety ceiling")
	RunData.remove_item(db.objects.martyr,0)
	check(at("max_hp")==281 and at("percent_damage")==200 and Utils.fieldkit_raw(Keys.stat_max_hp_hash,0)==24,"remove sacrifice and its flat 16 HP with glass active")
	setup("vanilla")
	equip_wild(["snakeeyes","ticket"])
	set_raw("luck",50)
	set_raw("crit_chance",0)
	set_raw("percent_damage",0)
	check(at("luck")==2500 and at("crit_chance")==2500 and at("percent_damage")==7200,"squared luck becomes 7300 percent total")
	set_raw("luck",-5)
	check(at("luck")==-5 and at("percent_damage")==0,"negative luck stays negative")
	set_raw("luck",400)
	check(at("luck")==9999,"luck ceiling")
	setup("vanilla")
	RunData.current_wave=10
	equip_wild(["spool","lastgun","flywheel"])
	set_raw("speed",10)
	set_raw("attack_speed",20)
	set_raw("percent_damage",0)
	check(at("attack_speed")==3000 and at("percent_damage")==1100,"one weapon redline limit")
	var other = RunData.add_weapon(db.families.ram[0],0)
	check(at("attack_speed")==500 and at("percent_damage")==0,"second weapon disables lone chamber")
	RunData.remove_weapon(other,0)
	check(at("attack_speed")==3000 and at("percent_damage")==1100,"back to one weapon")
	set_raw("attack_speed",-400)
	check(at("attack_speed")==-70,"redline leaves negative attack speed alone")
	setup("vanilla")
	equip_wild(["abacus","twin","busbar"])
	set_raw("engineering",20)
	set_raw("elemental_damage",10)
	for i in range(5):
		RunData.add_weapon(db.families[["rail","ram","sickle","deed","hive"][i]][0],0)
	for key in ["engineering","elemental_damage","melee_damage","ranged_damage"]:
		check(at(key)==1285,"six guns, twin and adapter "+key)
	setup("vanilla")
	equip_wild(["dentures","anchor","scope","fold"])
	set_raw("armor",15)
	set_raw("speed",-10)
	set_raw("range",600)
	set_raw("melee_damage",2)
	set_raw("ranged_damage",9)
	check(at("armor")==0 and at("melee_damage")==522 and at("ranged_damage")==696 and at("range")==0,"armor and range spent once")
	equip_wild(["mirror"])
	set_raw("melee_damage",2)
	check(at("melee_damage")==1035 and at("ranged_damage")==1035,"mirror uses both upgraded stats")
	setup("vanilla")
	equip_wild(["circus","invoice"])
	for key in RunData.primary_stats_list:
		RunData.add_stat(key,-int(Utils.fieldkit_raw(key,0)),0)
	set_raw("max_hp",10)
	set_raw("armor",-3)
	set_raw("lifesteal",-3)
	check(at("percent_damage")==300,"two negative stats include life steal")
	TempStats.add_stat(Keys.stat_armor_hash,4,0)
	check(at("percent_damage")==100,"temporary gains remove one debt")
	TempStats.remove_stat(Keys.stat_armor_hash,4,0)
	set_raw("attack_speed",10)
	var shield = ItemService.get_element_safe(ItemService.items,"item_jellyshield")
	RunData.add_item(shield,0)
	check(at("percent_damage")==700,"base game pet included")
	equip_wild(db.pets)
	check(at("percent_damage")==25500,"total pet payout capped at six")
	for i in 80:
		Utils.reset_stat_cache(0)
		if at("percent_damage")!=25500:
			check(false,"re-read multiplied damage")
			break
	RunData.remove_item(db.objects.circus,0)
	check(at("percent_damage")==300,"pet payout reverses")
	setup("vanilla")
	equip_wild(["scrapyard","flywheel","yeast","rings"])
	set_raw("harvesting",24)
	set_raw("max_hp",20)
	set_raw("percent_damage",0)
	RunData.current_wave=4
	check(at("harvesting")==40 and at("max_hp")==80 and at("percent_damage")==16,"four common items including self feed yeast")
	print("WILD numbers checked")
	finish()


func test_wild_shop():
	setup("arc",6)
	RunData.current_wave = 16
	RunData.add_gold(4000,0)
	set_raw("luck",43)
	set_raw("percent_damage",0)
	set_raw("crit_chance",0)
	set_raw("max_hp",44)
	for key in ["snakeeyes","yeast","spool","ticket"]:
		RunData.forced_shop_items.append([db.objects[key],16])
	var shop = add_scene(RunData.get_shop_scene_path())
	yield(get_tree().create_timer(0.86),"timeout")
	snapshot("wild_offers")
	for j in 4:
		var card = shop._get_shop_items_container(0).get_shop_item_node(j)
		var key = db.identities[card.item_data.my_id]
		var amount = RunData.get_player_gold(0)
		var cost = card.value
		if key=="snakeeyes":
			check("2500" in card.item_data.get_effects_text(0),"dice estimate before purchase")
		card._button.emit_signal("pressed")
		yield(get_tree().create_timer(0.23),"timeout")
		check(RunData.get_player_gold(0)==amount-cost and db.inventory(0).gear.has(key),"normal purchase "+key)
	check(at("max_hp")==832 and at("luck")==4900,"merchant updates HP and Luck")
	check(at("percent_damage")==14400,"merchant applies ticket to dice")
	var before = at("percent_damage")
	snapshot("wild_receipt")
	shop.on_paused()
	yield(get_tree().create_timer(0.45),"timeout")
	check(ProgressData.saved_run_state.has_run_state and at("percent_damage")==before,"save is stat neutral")
	finish()


func test_wild_reload():
	if not ProgressData.saved_run_state.has_run_state:
		check(false,"no 3.2 fixture")
		finish()
		return
	RunData.continue_current_run_in_shop()
	var shop = add_scene(RunData.get_shop_scene_path())
	yield(get_tree().create_timer(0.82),"timeout")
	check(at("luck")==4900 and at("percent_damage")==14400 and at("max_hp")==832,"restored all four rules")
	var dice = RunData.get_player_item(db.objects.snakeeyes.my_id_hash,0)
	check("灌铅骰子" in dice.get_name_text() and "4900" in dice.get_effects_text(0),"restored dynamic item text")
	shop._get_go_button(0).emit_signal("pressed")
	yield(get_tree().create_timer(2.55),"timeout")
	var a=get_tree().current_scene.get_node("FieldKitPilot0")
	check(a.pilot.max_stats.health==832 and a.drive.arsenal.guns.size()==1,"live HP reached 832")
	check(WeaponService.apply_damage_bonus(100,0)==14500,"live 145x after restart")
	var target=spawn_near(a,280,0,1300000)
	var before=target.current_stats.health
	yield(get_tree().create_timer(0.98),"timeout")
	check(target.current_stats.health<before and a._valid(),"real weapon hits a live target with large stats")
	snapshot("wild_fight")
	finish()
