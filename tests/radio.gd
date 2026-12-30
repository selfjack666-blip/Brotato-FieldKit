extends Node
# Exercises the packaged ZIP against the isolated game. Not shipped with the mod.
var mode = OS.get_environment("FIELDKIT_CASE")
var failures = 0
var db
var started


func check(ok, what):
	if not ok:
		failures += 1
		printerr("CHECK FAIL ", what)
	else:
		print("CHECK OK ", what)


func finish():
	print("RESULT ", mode, " failures=", failures)
	get_tree().quit(0 if failures == 0 else 1)


func snapshot(label):
	var image = get_viewport().get_texture().get_data()
	if image == null or image.get_width() == 0:
		check(false, "renderer")
		return
	image.flip_y()
	check(image.save_png("user://" + label + ".png") == OK, "screenshot " + label)


func add_scene(path):
	var scene = load(path).instance()
	get_tree().root.add_child(scene)
	get_tree().current_scene = scene
	return scene


func setup(key, weapon = 0):
	RunData.current_zone = 0
	RunData.reset()
	var hero = db.objects[key] if key != "vanilla" else load("res://items/characters/well_rounded/well_rounded_data.tres")
	RunData.add_character(hero, 0)
	RunData.add_weapon(hero.starting_weapons[weapon], 0, true)
	RunData.add_starting_items_and_weapons()


# Existing combat checks exercise *earned* skills. Fulfil the four goals
# in those fixtures only. New-run and controller routes start from zero.
func trained_fixture():
	var progress=RunData.fieldkit_skills(true)
	for key in RunData.FIELDKIT_GOALS:
		RunData.fieldkit_advance(progress,key,RunData.FIELDKIT_GOALS[key])


func _ready():
	pause_mode = Node.PAUSE_MODE_PROCESS
	yield(get_tree(), "idle_frame")
	yield(get_tree(), "idle_frame")
	if not OS.has_feature("editor") or Platform.get_type_as_string() != "LOCAL" or OS.get_user_data_dir().get_file() != "BrotatoBallastLab":
		check(false, "isolated profile")
		finish()
		return
	print("RADIO LAB ", ProgressData.VERSION, " mode=", mode)
	TranslationServer.set_locale("zh")
	ProgressData.settings.language = "zh"
	ZoneService.set_current_zone(ZoneService.get_zone_data(0))
	var libs = get_tree().get_nodes_in_group("fieldkit_radio")
	if mode == "control":
		check(libs.empty(),"no mod loaded in control run")
	elif mode != "v1seed":
		if libs.size() != 1:
			check(false,"archive")
			finish()
			return
		db = libs[0]
		var expected = 60 if mode in ["v30seed","v31seed"] else 90
		check(db.objects.size() == (42 if mode == "v2seed" else expected), "complete expansion inventory")
	if not has_method("test_" + mode):
		check(false, "missing test " + mode)
		finish()
		return
	call("test_" + mode)


func test_crew():
	RunData.reset()
	var counts = {"hero":0, "good":0, "chip":0}
	for key in db.entries:
		var row = db.entries[key]
		var item = db.objects[key]
		counts[row.kind] += 1
		var base = ItemService.characters if row.kind == "hero" else ItemService.items
		var found = ItemService.get_element_safe(base, item.my_id)
		var good = found == item and item.icon.get_width() == 128
		if row.kind == "hero":
			var n = 0
			for w in item.starting_weapons:
				if w.weapon_id_hash in ProgressData.weapons_unlocked:
					n += 1
			print("RADIO ", key, " starters=", item.starting_weapons.size(), " available=", n)
			good = good and n > 0 and item.starting_weapons.size() == 12 and item.my_id_hash in ProgressData.characters_unlocked
		else:
			var pool = ItemService.get_pool(item.tier, ItemService.TierData.ITEMS)
			good = good and pool.has(item) == (row.kind == "good")
		for lang in ["en","zh"]:
			TranslationServer.set_locale(lang)
			good = good and item.get_name_text() == row.name[db.language()]
			var desc = item.get_effects_text(0)
			if row.kind == "hero":
				good = good and row.active[db.language()] in desc
			if row.kind == "good" and not row.detail[0].empty():
				good = good and row.detail[db.language()] in desc
		check(good, "catalog " + key)
	print("RADIO COUNTS ", counts)
	for key in db.lane_ids:
		if db.objects[key].starting_weapons.empty():
			finish()
			return
		setup(key)
		var ok = db.inventory(0).role == key
		var record = db.objects[key].serialize()
		var twin = db.objects[key].duplicate()
		twin.deserialize_and_merge(record)
		for layer in twin.item_appearances:
			ok = ok and layer.sprite != null and layer.sprite.get_width() == 150
		check(ok and twin.item_appearances.size() == 2, "spawn and serialize " + key)
	RunData.reset()
	var select = add_scene("res://ui/menus/run/character_selection.tscn")
	yield(get_tree().create_timer(0.9), "timeout")
	var found = []
	find_crew(select, found)
	print("RADIO menu elements ",found.size())
	if found.size() > 0:
		Utils.focus_player_control(found[0], 0)
	yield(get_tree().create_timer(0.45), "timeout")
	snapshot("crew")
	check(found.size() == 6, "six characters in selection grid")
	finish()


func find_crew(node, output):
	if node is InventoryElement and node.is_visible_in_tree() and node.item != null and node.item.my_id.begins_with("character_fieldkit_"):
		output.append(node)
	for child in node.get_children():
		find_crew(child, output)


func test_draft():
	setup("arc")
	RunData.add_gold(250, 0)
	seed(2786)
	var shop = add_scene(RunData.get_shop_scene_path())
	yield(get_tree().create_timer(0.85), "timeout")
	var radio = shop.get_node_or_null("FieldKitRadio")
	check(radio != null, "radio mounted")
	check(not radio.open and radio.pending==1 and shop.is_processing_input(),"first shop stays playable")
	radio.badge.emit_signal("pressed")
	if radio == null or not radio.open:
		check(false, "manual draft button")
		finish()
		return
	check(radio.pending == 1 and radio.offers.size() == 3, "first pick")
	print("RADIO offers ", radio.offers)
	yield(get_tree().create_timer(0.15),"timeout")
	snapshot("draft")
	var first = radio.offers.duplicate()
	check(db.entries[first[0]].lane == "arc", "home offered")
	radio.reroll()
	check(first.size() == radio.offers.size() and radio.shuffled, "free reroll")
	for key in radio.offers:
		check(not key in first, "reroll excludes " + key)
	var second = radio.offers.duplicate()
	radio.reroll()
	check(second == radio.offers, "no extra reroll")
	radio.show_page("book")
	yield(get_tree().create_timer(0.32), "timeout")
	snapshot("book")
	radio.show_page("pick")
	radio.close()
	check(shop.is_processing_input() and not radio.open, "return shop control")
	radio.toggle()
	check(radio.shuffled and radio.offers == second, "reopening keeps roll")
	var price = RunData.get_player_gold(0)
	var selected = radio.offers[0]
	radio.switches[0].emit_signal("pressed")
	radio.choose(0)
	yield(get_tree().create_timer(0.45), "timeout")
	check(RunData.get_player_gold(0) == price and not radio.open, "free reward")
	check(radio.pending == 0 and db.inventory(0).chips == [selected], "one exact pick")
	snapshot("after")
	print("RADIO CHOSEN ", selected)
	var audit = true
	for wave in range(1, 130):
		var n = db.available(wave, [])
		audit = audit and n >= 1 and n <= 24
		var used = []
		for i in n:
			used.append(1)
		audit = audit and db.available(wave, used) == 0
	check(audit, "thresholds and deck exhaustion")
	finish()


func test_rejoin():
	if not ProgressData.saved_run_state.has_run_state:
		check(false, "missing saved shop")
		finish()
		return
	RunData.continue_current_run_in_shop()
	var shop = add_scene(RunData.get_shop_scene_path())
	yield(get_tree().create_timer(0.65), "timeout")
	var radio = shop.get_node_or_null("FieldKitRadio")
	var state = db.inventory(0)
	print("RADIO RELOADED ", state)
	check(state.role == "arc" and state.signals.arc == 1, "resumed character and one chip")
	check(not radio.open and radio.pending == 0, "no second draft after reloading")
	var layers = RunData.get_player_appearances(0)
	check(layers.size() == 2 and layers[0].sprite != null and layers[1].sprite != null, "outfit textures still loaded")
	radio.toggle()
	check(radio.open and radio.page == "book", "view collection from shop")
	radio.close()
	finish()


func test_field():
	setup("arc")
	trained_fixture()
	RunData.add_gold(280,0)
	var shop = add_scene(RunData.get_shop_scene_path())
	yield(get_tree().create_timer(0.45), "timeout")
	var radio = shop.get_node("FieldKitRadio")
	radio.toggle()
	radio.choose(0)
	shop._get_go_button(0).emit_signal("pressed")
	yield(get_tree().create_timer(3.85), "timeout")
	var world = get_tree().current_scene
	var actor = world.get_node_or_null("FieldKitPilot0")
	print("RADIO world=",world.filename, " players=", world._players.size())
	check(actor != null and RunData.wave_in_progress and RunData.current_wave == 2, "shop to battle with actor")
	if actor == null:
		finish()
		return
	print("ARENA start ",actor.seconds, " enemies=",actor.spawner.get_all_enemies().size(), " skill=",actor.skill)
	var success = false
	for i in 35:
		if actor.ready_in <= 0 and actor._target(actor.pilot.global_position,710) != null:
			var input = InputEventKey.new()
			input.scancode = KEY_Q
			input.pressed = true
			Input.parse_input_event(input)
			yield(get_tree().create_timer(0.07), "timeout")
			success = actor.totals.skills > 0
			if success:
				break
		yield(get_tree().create_timer(0.1), "timeout")
	snapshot("thunder")
	check(success and actor.totals.damage > 0 and actor.hit_count > 0, "Q dealt damage")
	check(not actor.use_skill(), "cooldown blocks repeat")
	var pos = actor.pilot.global_position
	var training = spawn_near(actor, 305, 0.1, 450)
	var hp = training.current_stats.health
	for i in 72:
		actor.pilot.global_position = pos + Vector2.RIGHT.rotated(i*0.065)*142
		yield(get_tree(), "physics_frame")
	yield(get_tree().create_timer(0.3), "timeout")
	check(actor.totals.events.get("arc",0) >= 1 and training.current_stats.health < hp, "movement-based chain proc")
	print("ARENA ",actor.totals)
	snapshot("field")
	finish()


func spawn_near(actor, radius, direction, durability = 600):
	var unit = load("res://entities/units/enemies/crash_zone/basic/baby_alien/baby_alien.tscn")
	var spot = actor.pilot.global_position+Vector2.RIGHT.rotated(direction)*radius
	var args = EntitySpawner.SpawnEntityArgs.new(spot, EntityType.ENEMY)
	var foe = actor.spawner.spawn_entity(unit, args)
	foe.current_stats.health = durability
	foe.max_stats.health = durability
	return foe


func test_market():
	setup("vanilla")
	RunData.current_wave = 18
	seed(48326)
	var names = {}
	var contaminated = false
	for draw in 3000:
		var arg = ItemServiceGetShopItemsArgs.new([[],[],[],[]],0)
		for slot in ItemService.get_player_shop_items(18,0,arg):
			var id = slot[0].my_id
			if id.begins_with("item_fieldkit_module_"):
				contaminated = true
			elif id.begins_with("item_fieldkit_") or id.begins_with("item_spudlab_"):
				names[id] = true
		if names.size() == 65:
			print("RADIO market complete after ",draw+1," shops")
			break
	check(names.size()==65 and not contaminated,"all 59 shop items plus six pets, no private modules on sale")
	print("RADIO MARKET ",names.keys())
	var gear = []
	for key in db.entries:
		if db.entries[key].kind=="good":
			gear.append(key)
	for group in 6:
		setup("vanilla")
		RunData.add_gold(1500,0)
		for j in 4:
			RunData.forced_shop_items.append([db.objects[gear[group*4+j]],1])
		var shop = add_scene(RunData.get_shop_scene_path())
		yield(get_tree().create_timer(0.5),"timeout")
		var ui = shop.get_node("FieldKitRadio")
		check(not ui.open,"no forced draft for base character")
		var slots = shop._get_shop_items_container(0)
		snapshot("market"+str(group))
		for j in 4:
			var card = slots.get_shop_item_node(j)
			var key = gear[group*4+j]
			var before = RunData.get_player_gold(0)
			var price = card.value
			card._button.emit_signal("pressed")
			yield(get_tree().create_timer(0.16),"timeout")
			check(db.inventory(0).gear.get(key,0)==1 and price>0 and RunData.get_player_gold(0)==before-price,"paid for "+key)
		if group == 2:
			ui.toggle()
			check(ui.open and ui.offers.size()==3,"vanilla can opt in")
			ui.choose(1)
			check(db.inventory(0).chips.size()==1 and not ui.open,"vanilla has first active")
		get_tree().current_scene = self
		shop.queue_free()
		yield(get_tree(),"idle_frame")
		yield(get_tree(),"idle_frame")
	setup("vanilla")
	var empty = db.inventory(0)
	check(empty.role.empty() and empty.gear.empty() and empty.chips.empty(),"new run starts empty")
	finish()


func test_arena():
	var roles = db.lane_ids.duplicate()
	var target = OS.get_environment("FIELDKIT_HERO")
	if not target.empty():
		roles = [target]
	for role in roles:
		setup(role, 0)
		trained_fixture()
		RunData.current_wave = 3
		seed(20261228)
		print("ARENA loading ",role)
		RunData.add_stat(Keys.stat_max_hp_hash, 60, 0)
		var bridge = Node.new()
		get_tree().root.add_child(bridge)
		get_tree().current_scene = bridge
		get_tree().change_scene(MenuData.game_scene)
		yield(get_tree().create_timer(0.48),"timeout")
		var level = get_tree().current_scene
		var a = level.get_node_or_null("FieldKitPilot0")
		if a == null:
			check(false,role + " mounted")
			finish()
			return
		var initial = a.pilot.global_position
		a.pilot.current_stats.health = max(2,a.pilot.max_stats.health-5)
		for n in 8:
			spawn_near(a, 245 if role != "guard" else 184, PI/4*n)
		if role == "guard":
			for n in 6:
				var victim = spawn_near(a, 149, PI/3.0*n, 1)
				victim.take_damage(20, TakeDamageArgs.new(0))
			yield(get_tree().create_timer(0.18),"timeout")
			snapshot(role+"_pulse")
		if role == "arc":
			for i in 60:
				a.pilot.global_position = initial + Vector2.RIGHT.rotated(i*0.105)*86
				yield(get_tree(), "physics_frame")
		if role == "bloom":
			yield(get_tree().create_timer(1.7),"timeout")
			snapshot("sprout")
		if role == "fuse":
			yield(get_tree().create_timer(0.8),"timeout")
			snapshot("firework")
		if role == "mark":
			yield(get_tree().create_timer(0.55),"timeout")
			snapshot("bounty")
			if a._alive(a.bounty):
				a.bounty.take_damage(800,TakeDamageArgs.new(0))
		if role == "rig":
			yield(get_tree().create_timer(0.57),"timeout")
			snapshot("sentry")
		for frame in 230:
			if a.seconds >= 2.92:
				break
			yield(get_tree(), "physics_frame")
		print("ARENA before active ",role," t=",a.seconds," hp=",a.pilot.current_stats.health, " paused=",get_tree().paused)
		var before = a.totals.damage
		var spell = a.use_skill()
		check(spell and a.totals.skills == 1, role + " active")
		var anim = a.cast_fx
		check(anim.lane==role and anim.atlas.get_size()==Vector2(768,768) and anim.get_parent()==a.bursts, role+" floor effect and atlas ready")
		if role=="arc":
			check(anim.points.size()==1 and anim.hops.size()==1,"only first thunder hit lands at cast")
		if role=="mark":
			check(anim.points.size()==1 and anim.points[0] is Vector2,"snapshot bounty impact without retaining target")
		if role == "rig":
			a.pilot.global_position += Vector2(48,0)
		yield(get_tree().create_timer(0.085),"timeout")
		snapshot(role+"_skill")
		if role=="rig":
			check(anim.guns.size()==2 and anim.guns[0].shot>=0,"twin barrels with live recoil")
		if role=="guard":
			yield(get_tree().create_timer(0.18),"timeout")
			snapshot("guard_impact")
		if role == "fuse":
			yield(get_tree().create_timer(0.68),"timeout")
			snapshot("finale")
			yield(get_tree().create_timer(0.32),"timeout")
			check(anim.fireworks.size()==6,"six actual finale blasts")
		yield(get_tree().create_timer(0.4),"timeout")
		print("ARENA ",role, " passive damage ",before," total ",a.totals)
		check(a.totals.events.get(role,0) > 0, role+" passive")
		check(a.hit_count > 0 and a.totals.damage > before, role+" skill damage")
		if role in ["guard","bloom"]:
			check(a.totals.healing > 0,role+" heals")
		if role == "mark":
			var paid = a.totals.events.get("mark",0)
			check(paid >= 1 and paid <= a.totals.events.lock and paid <= a.totals.kills and a.totals.materials == 3*paid, "three materials per distinct bounty")
		get_tree().paused = true
		yield(get_tree(),"idle_frame")
		yield(get_tree(),"idle_frame")
		level.free()
		get_tree().current_scene = self
		get_tree().paused = false
		yield(get_tree(), "idle_frame")
		yield(get_tree(), "idle_frame")
		check(not is_instance_valid(a),role+" scene cleanup")
	finish()


func show_briefing(interactive, rehearsal=false):
	var launch = load("res://lab/briefing.gd").new()
	launch.configure(db,interactive)
	if rehearsal:
		launch.rehearsal = true
		launch.hero_idx = db.lane_ids.find("guard")
	add_child(launch)
	return launch


func test_radio():
	show_briefing(true)


func test_rehearsal():
	show_briefing(true,true)


func test_check_casts():
	var launch = show_briefing(false,true)
	yield(get_tree().create_timer(0.5),"timeout")
	check(launch.rehearsal and launch.hero_key=="guard","launch on Ringsider")
	snapshot("rehearsal")
	press(KEY_ENTER)
	yield(get_tree().create_timer(2.8),"timeout")
	var a = get_tree().current_scene.get_node("FieldKitPilot0")
	check(a.skill=="guard" and a.learned("cast") and not a.learned("rewind") and not a.learned("finish"),"only Q starts trained")
	spawn_near(a,220,0,4000)
	press(KEY_Q)
	yield(get_tree().create_timer(0.28),"timeout")
	check(a.totals.skills==1 and a.cast_fx.lane=="guard" and a.slam_at<0,"Earning Q in the rehearsal still uses normal combat")
	snapshot("rehearsal_impact")
	finish()


func test_check_radio():
	var launch = show_briefing(false)
	yield(get_tree().create_timer(0.7),"timeout")
	snapshot("welcome")
	var ok = true
	for idx in 6:
		launch.buttons[idx].emit_signal("pressed")
		ok = ok and db.entries[launch.pet_key].lane==launch.hero_key and launch.buddy.text.find(db.entries[launch.pet_key].name[0])>=0
		var sample=launch.samples()
		check(sample.size()==5 and db.entries[sample[1]].buddy==sample[0] and db.objects.has(sample[4]),"practice bundle "+str(idx))
		var stakes=0
		for key in sample:
			if db.entries[key].has("risk"):
				stakes+=1
		check(stakes<=2 and sample.has(launch.practice_stock()[0]),"legal signature build "+str(idx))
		for n in 12:
			ok = ok and launch.chosen == db.objects[db.lane_ids[idx]].starting_weapons[(n+6)%12]
			var stock=launch.practice_stock()
			var match_id=ItemService.fieldkit_companions.get(launch.chosen.weapon_id_hash)
			if match_id==null:
				ok=ok and db.entries[stock[0]].lane==launch.hero_key
			else:
				ok=ok and match_id==db.objects[stock[0]].my_id_hash
			ok=ok and stock.size()==4 and stock[1]==db.requests.pairs[stock[0]] and launch.samples()[4]==stock[0]
			for item in stock:
				ok=ok and db.objects.has(item) and stock.count(item)==1
			launch.weapon(1)
		yield(get_tree(),"idle_frame")
	check(ok,"all 72 weapon choices, all six companion shortcuts and all shop presets")
	launch.choose(5)
	yield(get_tree().create_timer(0.25),"timeout")
	snapshot("firestarter")
	var expected=launch.practice_stock()
	launch.trial.emit_signal("pressed")
	yield(get_tree().create_timer(0.65),"timeout")
	var shop = get_tree().current_scene
	var radio = shop.get_node_or_null("FieldKitRadio")
	check(radio!=null and not radio.open and db.inventory(0).role=="fuse","demo opens a playable shop")
	press(KEY_V)
	yield(get_tree().create_timer(0.23),"timeout")
	check(radio.open,"manually open matching radio")
	check(RunData.get_player_gold(0)==330 and RunData.get_nb_pets(0)==0,"shop trial wallet, no free pet")
	snapshot("fire_radio")
	radio.choose(0)
	yield(get_tree().create_timer(0.3),"timeout")
	snapshot("fire_shop")
	check(shop.get_player_shop_items(0).size()==4,"four curated shop items")
	for i in 4:
		check(shop.get_player_shop_items(0)[i][0].my_id_hash==db.objects[expected[i]].my_id_hash,"preview shop in order "+str(i))
	shop._get_go_button(0).emit_signal("pressed")
	yield(get_tree().create_timer(1.6),"timeout")
	var a = get_tree().current_scene.get_node_or_null("FieldKitPilot0")
	check(a != null and a.skill == "fuse" and RunData.wave_in_progress, "demo in battle")
	snapshot("fire_demo")
	finish()


func test_route():
	var launch = show_briefing(false)
	launch.choose(2)
	launch.weapon(2)
	launch.fresh.emit_signal("pressed")
	yield(get_tree().create_timer(1.55),"timeout")
	var a = get_tree().current_scene.get_node_or_null("FieldKitPilot0")
	check(a!=null and a.skill=="bloom" and RunData.current_wave==1, "first wave started")
	check(RunData.get_player_gold(0)<100 and db.inventory(0).chips.empty() and RunData.get_nb_pets(0)==0, "no test bonuses")
	snapshot("fresh")
	finish()


func test_buddy():
	seed(4237)
	var launch = show_briefing(false)
	yield(get_tree().create_timer(0.45),"timeout")
	press(KEY_F)
	yield(get_tree().create_timer(2.65),"timeout")
	var a = get_tree().current_scene.get_node_or_null("FieldKitPilot0")
	if a==null:
		check(false,"F starts the first wave")
		finish()
		return
	check(a.form=="arc" and RunData.current_wave==1 and RunData.get_nb_pets(0)==1 and a.gear.has("volt"),"first wave with exactly one matching companion")
	check(RunData.get_player_gold(0)<100 and db.inventory(0).chips.empty(),"no extra cash or preselected cards")
	# No synthetic enemies, money, cores or timer adjustments on this route.
	var s = a.drive.surge
	while a._valid() and not s.active() and a.seconds<10:
		var target = a._target(a.pilot.global_position,295)
		if target!=null and a.drive.charges==a.drive.capacity:
			steer(a.pilot.global_position.direction_to(target.global_position))
			press(KEY_SPACE)
		yield(get_tree(),"physics_frame")
	steer(Vector2.ZERO)
	var first = a.seconds
	check(s.active() and a.drive.encore.partner=="volt","natural first burst paired with the vulture")
	while s.active() and s.until-a.seconds>0.86:
		yield(get_tree(),"physics_frame")
	snapshot("buddy_ready")
	press(KEY_R)
	yield(get_tree().create_timer(0.18),"timeout")
	snapshot("buddy_finish")
	check(not a.learned("finish") and a.progress.finish==1 and s.active(),"first burst advances the finisher bounty and cannot be spent early")
	check(a.totals.events.get("perfect",0)==0 and a.totals.events.get("assist_volt",0)==0,"no unearned gold press or assist")
	print("RADIO BUDDY first=",first," finish=",a.seconds," events=",a.totals.events)
	finish()


func press(code):
	var event = InputEventKey.new()
	event.pressed = true
	event.scancode = code
	Input.parse_input_event(event)
	var released = event.duplicate()
	released.pressed = false
	Input.parse_input_event(released)


func test_visual():
	setup("rig")
	RunData.current_wave = 12
	for key in ["dew","orchard","kindle","flare"]:
		RunData.add_item(db.objects[key],0)
	var shop = add_scene(RunData.get_shop_scene_path())
	yield(get_tree().create_timer(0.7),"timeout")
	var r = shop.get_node("FieldKitRadio")
	check(not r.open and r.pending==0,"no excess draft")
	press(KEY_V)
	yield(get_tree().create_timer(0.18),"timeout")
	check(r.open and r.page=="book","V opens collection")
	snapshot("guide")
	press(KEY_C)
	yield(get_tree().create_timer(0.22),"timeout")
	check(r.page=="links","C opens link list")
	snapshot("links")
	press(KEY_3)
	yield(get_tree().create_timer(0.15),"timeout")
	check(r.book_lane==2,"number hotkeys switch tabs")
	snapshot("garden")
	press(KEY_ESCAPE)
	yield(get_tree().create_timer(0.2),"timeout")
	check(not r.open and not get_tree().paused,"Esc returns to same shop")
	TranslationServer.set_locale("en")
	ProgressData.settings.language="en"
	RunData.current_wave = 16
	r.refresh()
	press(KEY_V)
	yield(get_tree().create_timer(0.3),"timeout")
	check(r.page=="pick" and r.pending==1,"next choice")
	snapshot("english")
	press(KEY_TAB)
	yield(get_tree().create_timer(0.2),"timeout")
	snapshot("english_guide")
	press(KEY_C)
	yield(get_tree().create_timer(0.18),"timeout")
	snapshot("english_pair")
	press(KEY_TAB)
	yield(get_tree().create_timer(0.1),"timeout")
	var old = r.offers.duplicate()
	press(KEY_R)
	yield(get_tree().create_timer(0.2),"timeout")
	check(r.shuffled and old != r.offers,"R changes offers")
	press(KEY_RIGHT)
	yield(get_tree().create_timer(0.1),"timeout")
	check(r.selected==1,"keyboard focus")
	var choice = r.offers[1]
	press(KEY_ENTER)
	yield(get_tree().create_timer(0.3),"timeout")
	check(not r.open and db.inventory(0).chips.has(choice), "return confirms selected module")
	check(RunData.current_wave==16 and not RunData.wave_in_progress,"no event leaked to shop")
	var works = true
	# Use the real draft logic in 1000 seeded late-game and early-game combinations.
	var deck = []
	for key in db.entries:
		if db.entries[key].kind == "chip":
			deck.append(key)
	for i in 1000:
		r.roll_seed = i*993
		for owned in [0,1,6,15,18,19,20,21,22,23]:
			r.bag.chips = deck.slice(0,owned-1) if owned>0 else []
			var offers = r.deal(false,[])
			var next = r.deal(true,offers)
			works = works and offers.size()==min(3,24-owned)
			works = works and next.size()==min(3,24-owned-offers.size())
			var unique = {}
			for key in offers+next:
				works = works and not unique.has(key) and not key in r.bag.chips
				unique[key]=true
	check(works,"10,000 seeded offer/refresh pairs")
	finish()


func test_v1seed():
	RunData.current_zone = 0
	RunData.reset()
	RunData.add_character(load("res://items/characters/well_rounded/well_rounded_data.tres"), 0)
	RunData.add_weapon(load("res://weapons/ranged/smg/1/smg_data.tres"),0,true)
	RunData.add_starting_items_and_weapons()
	for key in ["glass_nursery","ember_match","medic_mitt","phase_prism","ballast_wrench"]:
		var item = ItemService.get_element_safe(ItemService.items, "item_spudlab_"+key)
		RunData.add_item(item,0)
	RunData.add_gold(326,0)
	RunData.current_wave = 4
	add_scene(RunData.get_shop_scene_path())
	yield(get_tree().create_timer(0.6),"timeout")
	check(ProgressData.saved_run_state.has_run_state,"1.0.0 saved a real shop")
	finish()


func test_legacy():
	if not ProgressData.saved_run_state.has_run_state:
		check(false, "v1 fixture missing")
		finish()
		return
	RunData.continue_current_run_in_shop()
	var shop = add_scene(RunData.get_shop_scene_path())
	yield(get_tree().create_timer(0.55),"timeout")
	check(RunData.get_player_gold(0) == 356 and RunData.current_wave == 4,"old wallet and wave")
	for key in ["glass_nursery","ember_match","medic_mitt","phase_prism","ballast_wrench"]:
		var item = ItemService.get_element_safe(ItemService.items, "item_spudlab_"+key)
		check(RunData.get_nb_item(item.my_id_hash,0)==1, "legacy "+key)
	var smg = WeaponService.init_ranged_stats(load("res://weapons/ranged/smg/1/smg_stats.tres"),0)
	check(smg.piercing==1 and abs(smg.burning_data.chance-0.2)<0.001,"legacy weapon effects")
	check(not shop.get_node("FieldKitRadio").open,"legacy save unchanged by default")
	finish()


func test_showcase():
	# First verify all 15 links are reachable with one character and two picks.
	var seen = []
	for lane in db.lane_ids:
		for other in db.lane_ids:
			if lane == other:
				continue
			setup(lane)
			var taken = 0
			for key in db.entries:
				if db.entries[key].kind=="chip" and db.entries[key].lane==other and taken < 2:
					RunData.add_item(db.objects[key],0)
					taken += 1
			var enabled = db.links_for(db.inventory(0))
			check(enabled.size()==1, "pair " + lane + " / " + other)
			if not enabled.empty() and not enabled[0] in seen:
				seen.append(enabled[0])
	check(seen.size()==15, "all links reachable")
	setup("arc")
	RunData.add_stat(Keys.stat_max_hp_hash, 280, 0)
	var stat_totals = {}
	for key in db.entries:
		var row = db.entries[key]
		# This fixture isolates the 15 radio synergies. Rules, pets and the
		# complete combined loadout have dedicated forge, pets and stress runs.
		if row.kind != "hero" and not key in db.rules and not key in db.pets:
			for stat in row.stats:
				var stat_id = Keys.generate_hash(stat)
				if not stat_totals.has(stat):
					stat_totals[stat] = RunData.get_player_effect(stat_id,0)
				stat_totals[stat] += int(row.stats[stat])
			RunData.add_item(db.objects[key], 0)
	for stat in stat_totals:
		check(RunData.get_player_effect(Keys.generate_hash(stat),0)==stat_totals[stat], "stacked " + stat)
	RunData.current_wave = 6
	trained_fixture()
	var bridge = Node.new()
	get_tree().root.add_child(bridge)
	get_tree().current_scene = bridge
	get_tree().change_scene(MenuData.game_scene)
	yield(get_tree().create_timer(0.4), "timeout")
	var world = get_tree().current_scene
	var a = world.get_node("FieldKitPilot0")
	check(a.pairs.size()==15 and a._master("arc"),"six active branches and mastery")
	a.pilot.current_stats.health = 90
	var center = a.pilot.global_position
	# The soil needs an uncollected fruit. Random enemy drops alone
	# make this combined build depend on the game's loot roll.
	var fruit=ItemService.get_element_safe(ItemService.consumables,"consumable_fruit")
	world.spawn_consumable(fruit,center+Vector2(475,0),center)
	for n in 12:
		spawn_near(a, 310, PI/6*n, 4200)
	var hurt = TakeDamageArgs.new(-1)
	hurt.armor_applied = false
	hurt.dodgeable = false
	a.pilot.take_damage(1, hurt)
	yield(get_tree().create_timer(1.2), "timeout")
	if a._alive(a.bounty):
		a.bounty.take_damage(8000,TakeDamageArgs.new(0))
	for n in 20:
		var victim = spawn_near(a, 150, PI/10*n, 1)
		victim.take_damage(500, TakeDamageArgs.new(0))
	yield(get_tree().create_timer(0.3),"timeout")
	check(a.ready_in==0, "hand dynamo uses stationary time")
	check(a.use_skill(),"cross-branch skill")
	for t in 105:
		a.pilot.global_position = center + Vector2.RIGHT.rotated(0.064*t)*116
		yield(get_tree(),"physics_frame")
	yield(get_tree().create_timer(4.15),"timeout")
	var event_names = a.totals.events.keys()
	print("ARENA COMBO ", a.totals)
	for key in db.links:
		check(key in event_names, "link trigger "+key)
	for key in db.entries:
		var row = db.entries[key]
		if row.kind=="hero" or row.detail[0].empty() or key=="winch" or key in db.rules or key in db.pets:
			continue
		check(key in event_names,"module/gear trigger "+key)
	check(a.totals.healing>0 and a.totals.materials>=8 and a.totals.damage>0,"healing, bounties and damage")
	check(a.totals.kills>=20,"credit for real enemy deaths")
	check(a.shells.size()<=32 and a.growth.size()<=8 and a.effects.size()<=70, "bounded effects")
	snapshot("mixed")
	finish()


func test_expedition():
	expedition(false)


func test_drive_tour():
	expedition(false)


func test_tour():
	expedition(false)


func test_stress():
	expedition(true)


func expedition(boost):
	# Let every in-game wave clock run down. No timer edits or developer
	# buttons. Bonus HP in the separate stress mode ensures we see late waves.
	Engine.time_scale = 3.4
	Engine.iterations_per_second = 120
	seed(942)
	if mode=="drive_tour":
		RunData.current_zone=0
		RunData.reset()
		var bridge = Node.new()
		get_tree().root.add_child(bridge)
		get_tree().current_scene = bridge
		get_tree().change_scene(MenuData.character_selection_scene)
		for id in ["character_fieldkit_arc","weapon_fieldkit_rail_1","difficulty"]:
			yield(get_tree().create_timer(1.6),"timeout")
			var menu = get_tree().current_scene
			var cell = match_item(menu,id)
			if cell==null:
				check(false,"absent "+id)
				finish()
				return
			Utils.focus_player_control(cell,0)
			yield(get_tree().create_timer(0.55),"timeout")
			check(cell.item.my_id.begins_with(id),"selected "+cell.item.my_id)
			snapshot("select_"+id)
			cell.emit_signal("pressed")
	else:
		var launch = show_briefing(false)
		launch.choose(1 if boost else 0)
		launch.weapon(0 if boost else 9)
		launch.fresh.emit_signal("pressed")
	if boost:
		RunData.add_stat(Keys.stat_max_hp_hash, 2200, 0)
		RunData.add_stat(Keys.stat_armor_hash, 120, 0)
		RunData.add_stat(Keys.stat_engineering_hash, 16, 0)
		for key in db.pets + db.rules:
			# Stress needs all 20 waves. The one-life trade has a separate
			# combat test because it explicitly discards the boost above.
			if key=="martyr":
				continue
			RunData.add_item(db.objects[key],0)
		for family in ["ram","sickle","deed","nova","rail"]:
			RunData.add_weapon(db.families[family][2],0)
	db.auto_cast = true
	var last_id = -1
	var shop_count = 0
	var wave_count = 0
	var rewards = 0
	var choices = []
	var bursts = 0
	var finishes = 0
	var perfect = 0
	var assists = 0
	var loops = 0
	var per_wave = {}
	var recovered = 0
	var failed_order = 0
	var shots = 0
	var started_at = OS.get_ticks_msec()
	var arrived_at = started_at
	var entering = 0
	for pass_id in 8500:
		yield(get_tree().create_timer(0.32),"timeout")
		var scene = get_tree().current_scene
		if not is_instance_valid(scene) or scene.is_queued_for_deletion():
			continue
		var new_scene = scene.get_instance_id()!=last_id
		if new_scene:
			last_id = scene.get_instance_id()
			arrived_at = OS.get_ticks_msec()
			entering = 0
			print("RADIO RUN ",mode," wave=",RunData.current_wave," scene=",scene.filename," materials=",RunData.get_player_gold(0)," deck=",db.inventory(0).chips)
		entering += 1
		if OS.get_ticks_msec()-arrived_at>100000:
			print("RADIO STUCK ",scene.filename," wave=",RunData.current_wave)
			snapshot("stuck")
			check(false,"transition timeout")
			break
		if scene.filename == MenuData.game_scene:
			if scene._retry_wave.is_visible_in_tree():
				steer(Vector2.ZERO)
				snapshot("retry")
				scene._retry_wave._on_CancelButton_pressed()
				continue
			var actor = scene.get_node_or_null("FieldKitPilot0")
			if entering == 2:
				wave_count += 1
				check(actor!=null and actor.role==("rig" if boost else "arc"), "player recreated at wave "+str(wave_count))
				if actor!=null:
					print("RADIO TACTICS ",actor.pairs, " hp=",actor.pilot.max_stats.health)
			if not is_instance_valid(actor):
				continue
			if not boost:
				if RunData.wave_in_progress and not actor.settled and not actor.pilot.dead:
					navigate(actor)
					if mode=="drive_tour":
						drive_input(actor)
				else:
					steer(Vector2.ZERO)
			elif RunData.wave_in_progress and not actor.settled and not actor.pilot.dead:
				if entering%10==0:
					steer(Vector2.RIGHT if entering%20==0 else Vector2.LEFT)
					press(KEY_SPACE)
				if entering%37==0:
					press(KEY_E)
			if actor.drive!=null and actor.drive.surge!=null:
				var surge=actor.drive.surge
				if surge.active() and not per_wave.has(RunData.current_wave):
					per_wave[RunData.current_wave] = actor.seconds
					print("RADIO FIRST BURST wave=",RunData.current_wave," time=",actor.seconds," form=",surge.lane)
					if RunData.current_wave in [1,2,5,9,13,17,20]:
						snapshot("surge_"+str(RunData.current_wave))
				# Leave tour hands-off for a comparison. Use the same key
				# as a player in both active runs, never alter the clock.
				if mode!="tour" and actor._valid() and surge.active():
					var seconds_left=surge.until-actor.seconds
					var early=(RunData.current_wave%2==0) if boost else (actor.totals.events.get("surge",0)%3==0)
					if seconds_left<=(3.8 if early else 1.05):
						press(KEY_R)
				if RunData.current_wave in [1,9,17] and actor.totals.events.get("finish",0)==1 and not surge.active() and actor.seconds<surge.until+0.43:
					snapshot("finish_"+str(RunData.current_wave))
			if entering==21 and boost:
				var species = {}
				for pet in actor.spawner.pets:
					if "species" in pet and pet.loaded:
						species[pet.species]=true
				check(species.size()==6 and actor.drive.arsenal.guns.size()==6,"six pets and six weapons live at wave "+str(RunData.current_wave))
				print("RADIO STRESS wave=",RunData.current_wave," layers=",actor.bursts.layers.size()," fps=",Engine.get_frames_per_second()," hp=",actor.pilot.max_stats.health)
			if entering == 21 and RunData.current_wave in [1,5,9,13,17,20]:
				snapshot("wave"+str(RunData.current_wave))
			if scene._upgrades_ui.visible:
				var p = scene._upgrades_ui._player_container1
				if not p._button_pressed and p._take_button.is_visible_in_tree():
					p._discard_button.emit_signal("pressed")
					rewards += 1
				elif not p._button_pressed and p._upgrade_ui_1.button.is_visible_in_tree():
					var best = p._upgrade_ui_1
					var best_score = -1
					for option in p._get_upgrade_uis():
						if not option.button.is_visible_in_tree():
							continue
						var score = rate(option.upgrade_data)
						if score > best_score:
							best = option
							best_score = score
					best.button.emit_signal("pressed")
					rewards += 1
		elif scene.filename == RunData.get_shop_scene_path():
			steer(Vector2.ZERO)
			if entering != 3:
				continue
			shop_count += 1
			var radio = scene.get_node("FieldKitRadio")
			var eligible = RunData.current_wave in [1,4,8,12,16]
			if not radio.report.empty():
				var records = radio.report.stats.events
				bursts += records.get("surge",0)
				finishes += records.get("finish",0)
				perfect += records.get("perfect",0)
				assists += records.get("assist",0)
				loops += records.get("circuit_finish",0)
				check(records.get("assist",0)<=records.get("perfect",0),"no assist without a perfect finish")
				if boost:
					check(records.get("assist",0)==records.get("perfect",0),"exactly one assist with the full pack")
				check(records.get("perfect",0)<=records.get("finish",0) and records.get("finish",0)<=records.get("surge",0),"no duplicated finish rewards")
				recovered += records.get("rewind",0)
				shots += records.get("dash",0)
			if mode=="drive_tour" or boost:
				print("RADIO TALLY ",RunData.current_wave," skill events ",radio.report.stats.events)
				if RunData.current_wave in [1,3,7,11,15,19]:
					snapshot("shelf_"+str(RunData.current_wave))
			check(not radio.report.empty() and radio.report.wave==RunData.current_wave,"wave summary matches completed fight")
			check(not radio.open and scene.is_processing_input(),"native shelf has focus")
			if eligible:
				press(KEY_V)
				yield(get_tree().create_timer(0.45),"timeout")
			if RunData.current_wave in [1,5,13,17]:
				var old_offers = radio.offers.duplicate()
				press(KEY_B)
				yield(get_tree().create_timer(0.55),"timeout")
				check(radio.open and radio.page=="report","review via B")
				if not radio.report.empty():
					print("RADIO REVIEW ",radio.report)
					snapshot("report"+str(RunData.current_wave))
				if eligible:
					press(KEY_B)
				else:
					press(KEY_ESCAPE)
				yield(get_tree().create_timer(0.45),"timeout")
				check(radio.offers==old_offers,"review does not re-deal")
			check(radio.open==eligible,"correct wave for radio "+str(RunData.current_wave))
			if radio.open:
				var goal = "bloom" if radio.bag.signals.bloom<2 else ("fuse" if radio.bag.signals.fuse<2 else "rig")
				if not boost:
					goal = "arc" if radio.bag.signals.arc<2 else ("mark" if radio.bag.signals.mark<2 else "guard")
				var offer = -1
				for attempts in 2:
					for i in radio.offers.size():
						if db.entries[radio.offers[i]].lane == goal:
							offer = i
							break
					if offer<0 and attempts==0:
						radio.reroll()
				if offer < 0:
					offer = 0
				if RunData.current_wave in [1,8,16]:
					radio._select(offer)
					yield(get_tree().create_timer(0.2),"timeout")
					snapshot("draft_"+str(RunData.current_wave))
				choices.append(radio.offers[offer])
				radio.choose(offer)
				yield(get_tree().create_timer(0.5),"timeout")
			if db.inventory(0).chips!=choices:
				failed_order += 1
			check(db.inventory(0).chips==choices, "no lost or doubled choices")
			var shelf = scene._get_shop_items_container(0)
			for turn in (6 if mode in ["tour","drive_tour"] else 1):
				if turn>0:
					var left = RunData.get_player_gold(0)
					if left < scene._reroll_price[0]+28+RunData.current_wave*2:
						break
					scene._get_reroll_button(0).emit_signal("pressed")
					yield(get_tree().create_timer(0.55),"timeout")
				var moves = []
				for j in 4:
					var card = shelf.get_shop_item_node(j)
					if not is_instance_valid(card) or card.item_data==null:
						continue
					var priority = rate(card.item_data)
					if card.item_data is WeaponData:
						priority += 70
						if "wrench" in card.item_data.my_id or "screwdriver" in card.item_data.my_id or "smg" in card.item_data.my_id:
							priority += 100
					if mode=="drive_tour" and card.item_data is WeaponData:
						var tag = card.item_data.weapon_id
						if tag=="weapon_fieldkit_rail":
							priority = 300
						elif tag in ["weapon_fieldkit_nova","weapon_fieldkit_hive","weapon_fieldkit_sickle"]:
							priority = 46
						else:
							continue
					moves.append([priority,j])
				for _idx in range(moves.size()):
					var best = moves[0]
					for m in moves:
						if m[0]>best[0]:
							best=m
					moves.erase(best)
					var card = shelf.get_shop_item_node(best[1])
					if card.item_data == null or card.value>RunData.get_player_gold(0):
						continue
					if not (card.item_data is WeaponData) and best[0] <= (3 if mode=="tour" else 0):
						continue
					if card.item_data is WeaponData and not RunData.can_take_weapon(card.item_data,0):
						if mode!="drive_tour" or card.item_data.weapon_id!="weapon_fieldkit_rail":
							continue
						# Make a slot by combining a real pair when only a lower tier is offered.
						for held in RunData.get_player_weapons_ref(0):
							if held.weapon_id==card.item_data.weapon_id and RunData.can_combine(held,0):
								print("RADIO MANUAL MERGE ",held.my_id)
								scene._on_item_combine_button_pressed(held,0)
								yield(get_tree().create_timer(0.19),"timeout")
								break
						card = shelf.get_shop_item_node(best[1])
						if card.item_data==null or not RunData.can_take_weapon(card.item_data,0):
							continue
					if mode=="drive_tour":
						print("RADIO PURCHASE ",RunData.current_wave," ",card.item_data.my_id," price=",card.value)
					card._button.emit_signal("pressed")
					yield(get_tree().create_timer(0.3),"timeout")
			yield(get_tree().create_timer(0.36),"timeout")
			if mode=="drive_tour":
				var guns = []
				for weapon in RunData.get_player_weapons_ref(0):
					guns.append(weapon.my_id)
				print("RADIO LOADOUT ",RunData.current_wave," ",guns, " hp=",RunData.get_player_max_health(0)," pets=",RunData.get_nb_pets(0)," damage=",Utils.get_stat(Keys.stat_percent_damage_hash,0))
			print("RADIO BOUGHT wave=",RunData.current_wave," gear=",RunData.get_player_items_ref(0).size()," weapons=",RunData.get_player_weapons_ref(0).size())
			scene._get_go_button(0).emit_signal("pressed")
		elif scene is BaseEndRun:
			if entering<4:
				continue
			snapshot("result")
			print("RADIO CAMPAIGN workshops=",shop_count," first_bursts=",per_wave," bursts_through_shops=",bursts," dashes=",shots," rewinds=",recovered," item_errors=",failed_order)
			print("RADIO FINISHERS casts=",finishes," perfect=",perfect," circuits=",loops," assists=",assists)
			if mode=="drive_tour" or boost:
				check(per_wave.has(1) and bursts>=3 and shots>=2,"first wave and sustained overdrive")
				check(finishes>=2 and perfect>=1,"real-time R inputs and refund window")
				if boost:
					check(assists==perfect,"all matching pets support their forms during a full run")
			else:
				check(finishes==0,"no automatic spending of overdrive")
			print("RADIO COMPLETED ",mode," waves=",wave_count," shops=",shop_count," rewards=",rewards," picks=",choices," elapsed_ms=",OS.get_ticks_msec()-started_at)
			check(wave_count==20 and shop_count==19 and choices.size()==5 if boost else wave_count>=5,"campaign coverage")
			finish()
			return
	check(false,"no end screen")
	finish()


func drive_input(a):
	var d = a.drive
	if d==null or a.seconds < 1.6:
		return
	if RunData.current_wave==1 and d.surge.active() and a.totals.events.get("surge",0)==1:
		# Try a circuit by walking a square during the opening burst.
		var elapsed = d.surge.DURATION-(d.surge.until-a.seconds)
		var turn = int(elapsed/0.93)
		steer([Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT,Vector2.UP,Vector2.ZERO][int(clamp(turn,0,4))])
		return
	var hp = a.pilot.current_stats.health
	if d.chronos<=0 and d.lost_health()>0 and hp<=a.pilot.max_stats.health*0.87 and not d.dashing:
		press(KEY_E)
		return
	var center = a.pilot.global_position
	if d.charges>0 and a.seconds-d.last_dash>1.5 and a._target(center,300 if d.charges==d.capacity else 155)!=null:
		var dir=Input.get_vector("button_move_left","button_move_right","button_move_up","button_move_down")
		var goal=d.bounded(center+dir*270.0)
		if center.distance_to(goal)>155 and a._target(goal,115)==null:
			press(KEY_SPACE)


func rate(item):
	if mode=="stress" and db.identities.get(item.my_id,"")=="martyr":
		return -1
	var score = 0
	var priority = {"stat_engineering":16 if mode=="stress" else 0, "stat_elemental_damage":12, "stat_speed":5,"stat_armor":12,"stat_max_hp":8,"stat_hp_regeneration":7,
		"stat_dodge":6,"stat_attack_speed":4,"stat_harvesting":4,"stat_lifesteal":4,"stat_melee_damage":3,
		"stat_luck":2,"stat_percent_damage":6,"stat_range":1,"stat_crit_chance":1,"stat_ranged_damage":1}
	if mode=="drive_tour":
		var tag = db.identities.get(item.my_id,"")
		if tag in db.pets:
			return 83
		if tag in db.rules:
			return {"flywheel":85,"twin":68,"rings":62,"ticket":51,"axle":78,"tape":57,"idle":37,"oath":20 if Utils.get_stat(Keys.stat_armor_hash,0)<=-1 else -1}.get(tag,-20)
		priority.stat_armor = 15
		priority.stat_elemental_damage = 15
		priority.stat_dodge = 11
		priority.stat_max_hp = 11
		priority.stat_hp_regeneration = 10
		priority.stat_speed = 9
		priority.stat_attack_speed = 9
		priority.stat_percent_damage = 9
	if mode == "tour":
		priority.stat_dodge = 11
		priority.stat_armor = 15
		priority.stat_percent_damage = 9
		priority.stat_ranged_damage = 8
		priority.stat_harvesting = 2 if RunData.current_wave<10 else 0
		priority.stat_hp_regeneration = 9
		priority.stat_attack_speed = 7
		priority.stat_crit_chance = 5
		priority.stat_lifesteal = 7
		priority.stat_speed = 2
		priority.stat_range = 0
	for ef in item.effects:
		score += priority.get(ef.key,0)*sign(ef.value)
	return score


func steer(axis):
	for d in ["left","right","up","down"]:
		Input.action_release("button_move_"+d)
	if abs(axis.x)>0.38:
		Input.action_press("button_move_right" if axis.x>0 else "button_move_left")
	if abs(axis.y)>0.38:
		Input.action_press("button_move_down" if axis.y>0 else "button_move_up")


func navigate(actor):
	# Lab-only movement through normal input actions, limited to this test.
	var sum = Vector2.ZERO
	var center = actor.pilot.global_position
	var start = actor.spawner._zone_min_pos
	var end = actor.spawner._zone_max_pos
	var near = []
	var coins = []
	for enemy in actor.spawner.get_all_enemies():
		if actor._alive(enemy) and center.distance_to(enemy.global_position)<385:
			near.append(enemy.global_position)
	for g in actor.world._active_golds:
		if is_instance_valid(g) and center.distance_to(g.global_position)<650:
			coins.append(g.global_position)
	var best = -999999
	var dir = Vector2.ZERO
	var walk_to = (start + end)*0.5 + Vector2.RIGHT.rotated(actor.seconds*0.52)*375
	for i in 8:
		var axis = Vector2.RIGHT.rotated(0.25*PI*i)
		var spot = center + axis*137
		var margin = min(min(spot.x-start.x,end.x-spot.x),min(spot.y-start.y,end.y-spot.y))
		var value = 0.0
		if margin<90:
			value -= 40+0.6*(90-margin)
		value -= walk_to.distance_to(spot)*0.020
		for e in near:
			var dist = max(spot.distance_to(e), 24)
			if dist<290:
				value -= pow(300/dist,2.1)
			if (center+axis*66).distance_to(e)<68:
				value-=28
		for gold in coins:
			value += 1450.0 / max(65,gold.distance_to(spot))
		if value>best:
			best = value
			dir = axis
	steer(dir)


func match_item(root, ident):
	if root is InventoryElement and root.is_visible_in_tree() and root.item != null:
		if (ident == "difficulty" and root.item.value == 0) or root.item.my_id == ident:
			return root
	for child in root.get_children():
		var result = match_item(child,ident)
		if result != null:
			return result
	return null


func test_native():
	RunData.current_zone=0
	RunData.reset()
	var bridge = Node.new()
	get_tree().root.add_child(bridge)
	get_tree().current_scene = bridge
	get_tree().change_scene(MenuData.character_selection_scene)
	var steps=[["character_fieldkit_arc","character"],["weapon_fieldkit_rail_1","weapon"],["difficulty","difficulty"]]
	for step in steps:
		yield(get_tree().create_timer(0.9),"timeout")
		var scene = get_tree().current_scene
		var cell = match_item(scene,step[0])
		if cell==null:
			print("RADIO STEP failed ",step," in ",scene.filename)
			snapshot("native_failed")
			check(false, "native "+step[0])
			finish()
			return
		Utils.focus_player_control(cell,0)
		yield(get_tree().create_timer(0.38),"timeout")
		snapshot("native_"+step[1])
		if step[1]=="character":
			check(scene._info_panel._max_diff_title.text!="NOT_SET","fresh player record title")
		print("RADIO STEP ",step," found ",cell.item.my_id)
		cell.emit_signal("pressed")
	yield(get_tree().create_timer(1.6),"timeout")
	var world = get_tree().current_scene
	var actor = world.get_node_or_null("FieldKitPilot0")
	check(actor!=null and actor.role=="arc" and RunData.current_wave==1,"normal selection to combat")
	if actor!=null:
		check(not db.auto_cast, "manual by default")
		press(KEY_H)
		yield(get_tree().create_timer(0.12),"timeout")
		check(db.auto_cast, "H turns on auto")
		yield(get_tree().create_timer(2.25),"timeout")
		check(actor.totals.skills==0 and not actor.learned("cast"),"auto respects the locked bounty past the initial cooldown")
		for i in 28:
			var target=spawn_near(actor,240,PI*i/14.0,1)
			target.take_damage(80,TakeDamageArgs.new(0))
		# Arc will not spend a cooldown without a live target.
		spawn_near(actor,365,0.6,9900)
		yield(get_tree().create_timer(0.56),"timeout")
		check(actor.totals.kills>=28 and actor.learned("cast"),"native kills satisfy the cast bounty")
		check(actor.totals.skills==1 and actor.ready_in>0,"automatic cast after real kill credit")
		snapshot("native_play")
	finish()


func test_handoff():
	var launch = show_briefing(false)
	var workable = true
	var unique = {}
	for i in 6:
		for j in 6:
			for n in 6:
				launch.hero_idx = i
				launch.partner = j
				launch.preset_idx = n
				launch.resolve_pair()
				var a = launch.pair_keys[0]
				var b = launch.pair_keys[1]
				workable = workable and a!=b and db.entries[a].lane==db.lane_ids[j] and db.entries[b].lane==db.lane_ids[j]
				workable = workable and (launch.link_id=="" if i==j else launch.link_id in db.links)
				unique[str(i)+"_"+a+"_"+b] = true
	check(workable and unique.size()==216,"216 distinct starting combinations")
	launch.choose(1)
	yield(get_tree().create_timer(0.24),"timeout")
	press(KEY_T)
	yield(get_tree().create_timer(0.28),"timeout")
	check(launch.lab and launch.link_id=="rig_bloom" and launch.pair_keys==["dew","rhizome"],"T opens autofarm")
	snapshot("mix")
	press(KEY_F)
	yield(get_tree().create_timer(0.15),"timeout")
	check(launch.pair_keys==["dew","orchard"],"F switches preset")
	launch.buttons[1].emit_signal("pressed")
	yield(get_tree().create_timer(0.15),"timeout")
	check(launch.link_id=="" and launch.pair_keys==["drone","winch"],"mastery preview")
	snapshot("mastery")
	press(KEY_ESCAPE)
	yield(get_tree().create_timer(0.12),"timeout")
	check(not launch.lab and launch.hero_key=="rig","return keeps hero")
	launch.mode_button.emit_signal("pressed")
	press(KEY_6)
	yield(get_tree().create_timer(0.14),"timeout")
	check(launch.link_id=="rig_fuse","alternate mortar loadout")
	press(KEY_3)
	yield(get_tree().create_timer(0.14),"timeout")
	press(KEY_ENTER)
	yield(get_tree().create_timer(0.8),"timeout")
	var shop = get_tree().current_scene
	var r = shop.get_node_or_null("FieldKitRadio")
	var state = db.inventory(0)
	check(r!=null and not r.open and r.pending==0,"no extra draft on handoff")
	check(state.role=="rig" and state.chips==["dew","rhizome"] and db.links_for(state)==["rig_bloom"],"exact pair granted at shop")
	check(RunData.current_wave==1 and RunData.get_player_gold(0)==330,"mix wallet and wave")
	check(db.available(4,state.chips)==0 and db.available(8,state.chips)==1,"real credits resume at wave 8")
	snapshot("paired")
	finish()


func test_repeat():
	if not ProgressData.saved_run_state.has_run_state:
		check(false,"missing trial save")
		finish()
		return
	var launch = show_briefing(true)
	yield(get_tree().create_timer(0.36),"timeout")
	snapshot("saved")
	launch.demo_mode = false
	launch.resumed.emit_signal("pressed")
	yield(get_tree().create_timer(0.65),"timeout")
	var s = get_tree().current_scene
	var r = s.get_node_or_null("FieldKitRadio")
	check(r!=null and not r.open and r.bag.chips==["dew","rhizome"] and db.links_for(r.bag)==["rig_bloom"],"resume button restores exact build")
	press(KEY_V)
	yield(get_tree().create_timer(0.1),"timeout")
	press(KEY_C)
	yield(get_tree().create_timer(0.16),"timeout")
	check(r.open and r.page=="links", "live links after continue")
	snapshot("actual")
	press(KEY_ESCAPE)
	yield(get_tree().create_timer(0.13),"timeout")
	s._get_go_button(0).emit_signal("pressed")
	yield(get_tree().create_timer(4.1),"timeout")
	var actor = get_tree().current_scene.get_node_or_null("FieldKitPilot0")
	check(actor!=null and actor.skill=="rig" and actor.abilities.bloom and not actor._master("rig"),"mix fight restores correct skill and passives")
	check(actor.totals.events.get("rig_bloom",0)>=1 and actor.totals.events.harvest>=1, "sentry harvested a mature sprout")
	check(actor.hud.link_label.text.find("自动温室")>=0 and actor.hud.indicator.text.empty(),"live link takes priority over bounty hint")
	snapshot("harvest")
	finish()


# Clock-boundary checks with one real player, real enemies and the same
# cast routines as the live arena. Step time explicitly to isolate each rule.
func test_signature():
	setup("rig")
	trained_fixture()
	DebugService.no_enemies = true
	RunData.remove_weapon(RunData.get_player_weapons_ref(0)[0],0)
	var bridge = Node.new()
	get_tree().root.add_child(bridge)
	get_tree().current_scene = bridge
	get_tree().change_scene(MenuData.game_scene)
	yield(get_tree().create_timer(0.5),"timeout")
	var a = get_tree().current_scene.get_node("FieldKitPilot0")
	var fx = a.cast_fx
	a.set_physics_process(false)
	var home = a.pilot.global_position
	var west = spawn_near(a,381,PI,5000)
	var east = spawn_near(a,221,0,5000)
	var close = spawn_near(a,158,0.13,5000)
	a.ready_in = 0
	check(a.use_skill() and a.heat==5.0,"five seconds of mobile crossfire")
	a._strike("rig","rig",2,550)
	check(west.current_stats.health<5000 and close.current_stats.health<5000 and east.current_stats.health==5000,"crossfire covers both sides even with two closer targets on the right")
	check(fx.guns[0].to.x>home.x and fx.guns[1].to.x<home.x,"arms point across the player")
	west.global_position = home+Vector2(-1380,0)
	var prev = a.hit_count
	a._strike("rig","rig",2,550)
	check(a.hit_count==prev+2 and east.current_stats.health<5000,"both arms can cover a single occupied flank")
	a.seconds += 5.11
	fx.step(a.seconds)
	check(fx.lane.empty() and fx.guns.empty(),"fully retract the barrels")

	a.skill = "arc"
	a.ready_in = 0
	prev = a.hit_count
	check(a.use_skill() and a.hit_count==prev+1,"one initial lightning strike")
	east.global_position = home+Vector2(-1400,0)
	# A new arrival during a jump can be targeted instead.
	var late = spawn_near(a,198,PI/2,5000)
	a.seconds += a.LINK_INTERVAL
	a._step_cast()
	check(late.current_stats.health<5000 and a.hit_count==prev+2 and fx.hops.size()==2,"next link finds a current target")
	a.seconds += a.LINK_INTERVAL
	a._step_cast()
	check(a.next_link<0 and a.storm_ids.empty() and a.hit_count==prev+2,"no repeat lightning even when the chain runs out of enemies")

	a.skill = "bloom"
	a.ready_in = 0
	a.pilot.current_stats.health = 3
	check(a.use_skill() and a.pilot.current_stats.health==4,"first garden beat is immediate")
	a.pilot.global_position = home+Vector2(0,370)
	a.seconds += a.GARDEN_BEAT
	a._step_cast()
	check(a.pilot.current_stats.health==4 and not fx.inside and a.pulses_left==1,"miss one beat outside garden")
	a.pilot.global_position = home
	a.seconds += a.GARDEN_BEAT
	a._step_cast()
	check(a.pilot.current_stats.health==5 and fx.inside and a.pulses_left==0,"re-enter for the last beat only")

	a.skill = "mark"
	a.ready_in = 0
	a.bounty = close
	a.bounty_ttl = 3.0
	var splash = spawn_near(a,215,0.06,1)
	check(a.use_skill() and not a._alive(splash) and a._alive(close) and a.ready_in==14 and not fx.paid,"collateral kills do not refund cooldown")
	a.ready_in = 0
	close.current_stats.health = 1
	check(a.use_skill() and a.ready_in==10 and fx.paid,"direct bounty kill refunds four seconds")
	a.ready_in = 0
	late.current_stats.health = 1
	check(a.use_skill() and a.ready_in==14 and not fx.paid,"unmarked fallback kill cannot refund")

	a.skill = "fuse"
	a.ready_in = 0
	check(a.use_skill() and a.shells.size()==6 and fx.fireworks.empty(),"only six initial rockets")
	check(abs(a.shells.back().time-a.seconds-1.0)<0.001,"clockwise cycle ends one second after cast")
	var pos = a.shells[2].pos
	a._detonate(2)
	check(fx.fireworks.size()==1 and fx.fireworks[0].at==pos and a.shells.size()==5,"early ignition at the actual shell without a duplicate")
	a._drop(home,0.9,1.0,"firecracker")
	a._detonate(5)
	check(fx.fireworks.size()==1,"item charges cannot masquerade as the Q salute")
	a._settle()
	check(a.storm_ids.empty() and fx.fireworks.empty() and a.pulses_left==0,"cast state released on settlement")
	finish()


func test_slam():
	setup("guard")
	trained_fixture()
	DebugService.no_enemies = true
	RunData.remove_weapon(RunData.get_player_weapons_ref(0)[0],0)
	var bridge = Node.new()
	get_tree().root.add_child(bridge)
	get_tree().current_scene = bridge
	get_tree().change_scene(MenuData.game_scene)
	yield(get_tree().create_timer(0.5),"timeout")
	var a = get_tree().current_scene.get_node("FieldKitPilot0")
	var fx = a.cast_fx
	var start = a.pilot.global_position
	a.ready_in = 0
	a.pilot.current_stats.health = 4
	check(not a.use_skill() and a.ready_in==0.22 and fx.lane.empty() and a.slam_at<0,"empty area retries without an animation")
	var near = spawn_near(a,165,PI,900)
	var edge = spawn_near(a,296,0,900)
	var outside = spawn_near(a,337,0,900)
	for foe in [near,edge,outside]:
		foe._can_move = false
	edge.global_position = start + Vector2(296,0)
	a.ready_in = 0
	var amount = int(round(a._power("guard")*2.55))
	check(a.use_skill() and not a.use_skill() and fx.lane=="guard" and a.totals.skills==1,"single cast despite repeated input")
	check(fx.origin==start and fx.impact_time==a.SLAM_DELAY and a.hit_count==0,"no pre-impact damage")
	yield(get_tree().create_timer(0.066),"timeout")
	get_tree().paused = true
	var t = fx.age
	yield(get_tree().create_timer(0.22,true),"timeout")
	check(t>0 and t<a.SLAM_DELAY and fx.age==t and a.hit_count==0 and a.pilot.current_stats.health==4,"pause freezes fist and damage together")
	get_tree().paused = false
	# Moving away cannot drag the impact along. A newly arrived enemy is hit.
	a.pilot.global_position = start+Vector2(0,390)
	var arrive = spawn_near(a,430,PI,900)
	arrive.global_position = start + Vector2(0,-170)
	arrive._can_move = false
	yield(get_tree().create_timer(0.155),"timeout")
	check(a.slam_at<0 and fx.origin==start and a.hit_count==3 and a.totals.damage==amount*3,"three hits at the original position, including exact edge")
	check(near.current_stats.health==900-amount and edge.current_stats.health==900-amount and arrive.current_stats.health==900-amount and outside.current_stats.health==900,"new arrivals hit, distant enemies safe")
	check(a.pilot.current_stats.health==8 and a.totals.healing==4,"heal once for the whole area")
	yield(get_tree().create_timer(0.82),"timeout")
	check(fx.lane.empty() and fx.points.empty() and a.hit_count==3,"no damage from dust, no lingering artwork")
	a.pilot.global_position = start
	near.global_position = start+Vector2.LEFT*156
	a.ready_in = 0
	check(a.use_skill(),"second descent")
	for foe in [near,edge,outside,arrive]:
		foe.global_position = start + Vector2(500,0)
	yield(get_tree().create_timer(0.25),"timeout")
	check(a.hit_count==3 and a.totals.healing==4 and a.slam_at<0,"no damage or healing if all targets leave")
	near.global_position = start+Vector2.LEFT*156
	a.ready_in = 0
	check(a.use_skill() and a.slam_at>0,"pending hit before end of wave")
	a._settle()
	yield(get_tree().create_timer(0.25),"timeout")
	check(a.slam_at<0 and fx.lane.empty() and not fx.is_visible_in_tree() and a.hit_count==3,"wave end cancels the pending hit and artwork")
	finish()


func test_edges():
	setup("guard")
	for key in ["salve","tips","salvo"]:
		RunData.add_item(db.objects[key],0)
	RunData.add_stat(Keys.stat_max_hp_hash, 52, 0)
	var bridge = Node.new()
	get_tree().root.add_child(bridge)
	get_tree().current_scene = bridge
	trained_fixture()
	get_tree().change_scene(MenuData.game_scene)
	yield(get_tree().create_timer(0.4),"timeout")
	var level = get_tree().current_scene
	var a = level.get_node("FieldKitPilot0")
	for step in 150:
		if a._valid() and a.seconds>0.12:
			break
		yield(get_tree(),"physics_frame")
	check(a._valid(),"live edge test arena")
	var bounty = spawn_near(a, 290, PI, 1)
	a.bounty = bounty
	a.bounty_ttl = 0.001
	var before = RunData.get_player_gold(0)
	bounty.take_damage(100, TakeDamageArgs.new(0))
	check(bounty._pending_die,"native deferred death")
	a._mark(0.05)
	check(a.bounty==bounty,"do not forget fatal hit at the deadline")
	yield(get_tree().create_timer(0.09),"timeout")
	check(a.totals.materials==3 and RunData.get_player_gold(0)-before==3,"pay once after the deferred kill")
	for n in 12:
		var target = spawn_near(a,158,PI*n/6.0,1)
		target.take_damage(100, TakeDamageArgs.new(0))
	yield(get_tree().create_timer(0.14),"timeout")
	check(a.totals.events.get("guard",0)==2 and a.guard_pulses==0,"two pulses for twelve simultaneous nearby deaths")
	check(a.totals.materials==5,"one bonus per twelve deaths")
	var survivor = spawn_near(a,216,0.1,4000)
	a.pilot.current_stats.health = int(a.pilot.max_stats.health/2.0)-1
	var hp = a.pilot.current_stats.health
	a.ready_in = 0
	check(a.use_skill() and a.totals.events.get("salve",0)==1 and a.pilot.current_stats.health==hp+5,"salve triggers at cast before the fist lands")
	yield(get_tree().create_timer(0.225),"timeout")
	check(a.pilot.current_stats.health==hp+9 and a.slam_at<0,"low hp checked before haymaker healing")
	a.ready_in = 0
	a.pilot.current_stats.health = int(ceil(a.pilot.max_stats.health/2.0))
	hp = a.pilot.current_stats.health
	check(a.use_skill() and a.pilot.current_stats.health==hp,"no early healing at half hp")
	yield(get_tree().create_timer(0.225),"timeout")
	check(a.totals.events.get("salve",0)==1 and a.pilot.current_stats.health==hp+4,"salve stays idle at half or higher")
	check(a._alive(survivor),"both skills found a durable target")
	a._settle()
	check(db.last_wave.stats.materials==a.totals.materials and db.last_wave.stats.damage==a.totals.damage and db.last_wave.stats.events.salve==1 and db.last_wave.links==["guard_mark"], "immutable report content")
	a.totals.materials = 999
	check(db.last_wave.stats.materials==5,"shop summary owns no mutable actor state")
	# Exercise the last two pages of an endless-mode report independently
	# of combat. This layout-only fixture never enters the save.
	db.last_wave.links = db.links.keys()
	get_tree().change_scene(RunData.get_shop_scene_path())
	yield(get_tree().create_timer(0.68),"timeout")
	var shop = get_tree().current_scene
	var r = shop.get_node("FieldKitRadio")
	press(KEY_B)
	yield(get_tree().create_timer(0.12),"timeout")
	check(r.open and r.page=="report" and r.report.links.size()==15,"endless report opens")
	press(KEY_LEFT)
	yield(get_tree().create_timer(0.14),"timeout")
	check(r.report_offset==2,"report pagination wraps")
	snapshot("late_report")
	press(KEY_RIGHT)
	yield(get_tree().create_timer(0.16),"timeout")
	check(r.report_offset==0,"report returns to first page")
	finish()


func test_control():
	shop_sequence()


func test_loaded():
	shop_sequence()


func shop_sequence():
	seed(942)
	setup("vanilla",0)
	RunData.add_gold(45000,0)
	RunData.current_wave = 9
	# Identical full inventory and first shelf in both processes, exercising
	# an automatic merge in the first occupied weapon slot.
	for key in ["weapon_fist_1","weapon_fist_2","weapon_pruner_2","weapon_torch_2","weapon_hand_1"]:
		RunData.add_weapon(ItemService.get_element_safe(ItemService.weapons,key),0,true)
	for key in ["weapon_knife_1","weapon_fist_1","weapon_torch_2","weapon_hand_1"]:
		RunData.forced_shop_items.append([ItemService.get_element_safe(ItemService.weapons,key),1])
	var shop = add_scene(RunData.get_shop_scene_path())
	yield(get_tree().create_timer(0.6),"timeout")
	var shelf = shop._get_shop_items_container(0)
	check(RunData.get_player_weapons_ref(0).size()==6, "full weapon inventory")
	var bought = 0
	var swaps = 0
	var radio = shop.get_node_or_null("FieldKitRadio")
	check((radio==null)==(mode=="control"),"expected loader state")
	for r in 22:
		if mode=="loaded" and r%3==0:
			press(KEY_V)
			yield(get_tree().create_timer(0.08),"timeout")
			press(KEY_ESCAPE)
			yield(get_tree().create_timer(0.1),"timeout")
		for j in 4:
			var card = shelf.get_shop_item_node(j)
			if not is_instance_valid(card) or card.item_data==null or not card._button.is_visible_in_tree():
				continue
			if card.item_data is WeaponData and not RunData.can_take_weapon(card.item_data,0):
				continue
			var wallet = RunData.get_player_gold(0)
			printerr("LAB BUY ",r," ",card.item_data.my_id)
			card._button.emit_signal("pressed")
			yield(get_tree().create_timer(0.105),"timeout")
			if RunData.get_player_gold(0)<wallet:
				bought+=1
		var old_count = shop._reroll_count[0]
		printerr("LAB ROLL ",r)
		shop._get_reroll_button(0).emit_signal("pressed")
		yield(get_tree().create_timer(0.18),"timeout")
		if shop._reroll_count[0]>old_count:
			swaps+=1
	check(swaps==22 and bought>=24,"repeated buys="+str(bought)+" and rerolls="+str(swaps))
	check(shop.is_processing_input() and not get_tree().paused, "input returned to the shop")
	snapshot("run")
	finish()


func test_listener():
	for lane in db.lane_ids:
		var names = []
		for gun in db.objects[lane].starting_weapons:
			names.append(gun.get_name_text())
		print("RADIO WEAPONS ",lane," ",names)
	setup("vanilla",0)
	RunData.current_wave = 4
	seed(299)
	var shop = add_scene(RunData.get_shop_scene_path())
	yield(get_tree().create_timer(0.65),"timeout")
	var r = shop.get_node("FieldKitRadio")
	check(not r.open and r.pending==2,"both missed choices are held without a modal")
	press(KEY_V)
	yield(get_tree().create_timer(0.16),"timeout")
	check(r.open and r.page=="pick" and r.offers.size()==3,"original character can join")
	snapshot("join")
	var lane = db.entries[r.offers[0]].lane
	var cash = RunData.get_player_gold(0)
	press(KEY_1)
	yield(get_tree().create_timer(0.27),"timeout")
	check(not r.open and r.pending==1 and not db.enabled(r.bag,lane),"one chip assigns Q but not a passive")
	press(KEY_V)
	yield(get_tree().create_timer(0.17),"timeout")
	check(r.open and r.page=="pick" and db.entries[r.offers[0]].lane==lane,"follow-up card offered for first pair")
	press(KEY_1)
	yield(get_tree().create_timer(0.26),"timeout")
	check(not r.open and r.pending==0 and r.bag.role.empty() and r.bag.signals[lane]==2,"original character with one learned passive")
	check(RunData.get_player_gold(0)==cash,"late join costs no materials")
	snapshot("paired")
	print("RADIO LISTENER ",r.bag)
	finish()


func test_listen_again():
	check(ProgressData.saved_run_state.has_run_state,"listener save on disk")
	RunData.continue_current_run_in_shop()
	var s = add_scene(RunData.get_shop_scene_path())
	yield(get_tree().create_timer(0.65),"timeout")
	var radio = s.get_node("FieldKitRadio")
	var bag = radio.bag
	check(bag.chips.size()==2 and not radio.open and radio.pending==0,"both picks survived restart")
	var lane = db.entries[bag.chips[0]].lane
	check(RunData.get_player_character(0).my_id=="character_well_rounded" and bag.role.empty(),"unchanged base character")
	check(RunData.fieldkit_locked(RunData.fieldkit_skills()).size()==2,"two distinct prizes survived restart")
	trained_fixture()
	s._get_go_button(0).emit_signal("pressed")
	yield(get_tree().create_timer(1.02),"timeout")
	var a = get_tree().current_scene.get_node_or_null("FieldKitPilot0")
	check(a!=null and a.skill==lane and a.abilities[lane] and not a._master(lane) and a.pairs.empty(),"first chip skill and learned passive restored")
	spawn_near(a,209,0.3,800)
	yield(get_tree().create_timer(1.8),"timeout")
	press(KEY_Q)
	yield(get_tree().create_timer(0.12),"timeout")
	check(a.totals.skills==1 and a.ready_in>0, "original character casts learned ability")
	snapshot("borrowed")
	print("RADIO LISTENER ABILITY ",lane," ",a.totals)
	finish()
