extends Node
# Fixture for the local editor project only. No test code is exported.
const PREFIX = "item_spudlab_"
const CONTENT = {
	"glass_nursery": ["玻璃苗圃", "Glass Nursery"],
	"ember_match": ["余烬火柴", "Ember Match"],
	"medic_mitt": ["急救拳套", "Medic Mitt"],
	"phase_prism": ["相位棱镜", "Phase Prism"],
	"ballast_wrench": ["配重扳手", "Ballast Wrench"]
}
var mode = OS.get_environment("FIELDKIT_CASE")
var failures = 0
var catalog = {}


func check(ok, label):
	if ok:
		print("CHECK OK ", label)
	else:
		failures += 1
		printerr("CHECK FAIL ", label)


func count_id(items, id):
	var count = 0
	for entry in items:
		if entry.my_id == id:
			count += 1
	return count


func verify_inventory(n, phase):
	for stem in CONTENT:
		check(count_id(RunData.get_player_items_ref(0), PREFIX + stem) == n, phase + " " + stem)
	var actual = []
	for key in [Keys.stat_harvesting_hash, Keys.stat_max_hp_hash, Keys.stat_ranged_damage_hash,
			Keys.stat_melee_damage_hash, Keys.stat_lifesteal_hash, Keys.stat_range_hash,
			Keys.stat_attack_speed_hash, Keys.stat_engineering_hash, Keys.stat_speed_hash]:
		actual.append(int(RunData.get_stat(key, 0)))
	var expected = [8+10*n, 15-2*n, -n, 3*n, 3*n, -25*n, -8*n, 2*n, 5-2*n]
	print("STATS ", phase, " ", actual, " expected ", expected)
	check(actual == expected, phase + " attributes")
	var smg = load("res://weapons/ranged/smg/1/smg_stats.tres")
	var stats = WeaponService.init_ranged_stats(smg, 0)
	var burn = stats.burning_data
	print("SMG ", phase, " pierce=", stats.piercing, " loss=", stats.piercing_dmg_reduction,
			" burn=", burn.chance, " dmg=", burn.damage, " ticks=", burn.duration)
	check(stats.piercing == n and abs(stats.piercing_dmg_reduction - (0.5-0.1*n)) < 0.001, phase + " piercing")
	check(abs(burn.chance-0.2*n) < 0.001 and burn.damage == 2*n and burn.duration == (3 if n > 0 else 0), phase + " burn")


func draw_test(at_limit = false):
	seed(1712)
	var observed = {}
	var last = RunData.current_wave
	RunData.current_wave = 18
	for n in range(500 if at_limit else 2500):
		var args = ItemServiceGetShopItemsArgs.new([[], [], [], []], 0)
		for slot in ItemService.get_player_shop_items(18, 0, args):
			if slot[0].my_id.begins_with(PREFIX):
				observed[slot[0].my_id] = true
		if not at_limit and observed.size() == CONTENT.size():
			print("NATURAL after ", n + 1, " shops: ", observed.keys())
			break
	RunData.current_wave = last
	if at_limit:
		print("CAPPED after 500 shops: ", observed.keys())
		check(observed.size() > 0, "uncapped items still available")
		for key in ["ember_match", "phase_prism"]:
			check(not observed.has(PREFIX + key), key + " excluded after three")
	else:
		check(observed.size() == CONTENT.size(), "all items rolled without forced slots")


func screenshot(label):
	var img = get_viewport().get_texture().get_data()
	if img != null and img.get_width() > 0:
		img.flip_y()
		check(img.save_png("user://" + label + ".png") == OK, "screenshot " + label)
	else:
		check(false, "rendered shop")


func finish():
	print("RESULT ", mode, " failures=", failures)
	get_tree().quit(0 if failures == 0 else 1)


func _ready():
	pause_mode = Node.PAUSE_MODE_PROCESS
	yield(get_tree(), "idle_frame")
	yield(get_tree(), "idle_frame")
	if not OS.has_feature("editor") or Platform.get_type_as_string() != "LOCAL" or OS.get_user_data_dir().get_file() != "BrotatoBallastLab":
		check(false, "isolated profile")
		finish()
		return
	print("LAB ", ProgressData.VERSION, " ", OS.get_user_data_dir())
	for stem in CONTENT:
		var id = PREFIX + stem
		var it = ItemService.get_element_safe(ItemService.items, id)
		if it == null:
			check(false, "missing " + stem)
			finish()
			return
		catalog[stem] = it
		check(count_id(ItemService.items, id) == 1 and it.icon != null and it.icon.get_width() == 128, stem + " registered")
		check(ProgressData.items_unlocked.has(it.my_id_hash) and ItemService.get_item_from_id(it.my_id_hash) == it, stem + " unlocked")
	TranslationServer.set_locale("en")
	for key in CONTENT:
		check(tr(catalog[key].name) == CONTENT[key][1], key + " English")
	TranslationServer.set_locale("zh")
	for key in CONTENT:
		check(tr(catalog[key].name) == CONTENT[key][0], key + " Chinese")
	ProgressData.settings.language = "zh"
	ZoneService.set_current_zone(ZoneService.get_zone_data(0))
	var demo = mode in ["demo", "check_demo"]
	if mode == "resume":
		if not ProgressData.saved_run_state.has_run_state:
			check(false, "previous run exists")
			finish()
			return
		RunData.continue_current_run_in_shop()
	else:
		RunData.current_zone = 0
		RunData.reset()
		var hero = load("res://items/characters/well_rounded/well_rounded_data.tres")
		RunData.add_character(hero, 0)
		RunData.add_weapon(load("res://weapons/ranged/smg/1/smg_data.tres"), 0, true)
		RunData.add_starting_items_and_weapons()
		RunData.add_gold(300, 0)
		for key in catalog:
			var it = catalog[key]
			check(count_id(ItemService.get_pool(it.tier, ItemService.TierData.ITEMS), it.my_id) == 1, key + " shop pool")
		if not demo:
			verify_inventory(0, "initial")
			draw_test()
		# Force stock for purchase tests only after we verified actual random draws.
		RunData.add_item(catalog.ballast_wrench, 0)
		for key in ["glass_nursery", "ember_match", "medic_mitt", "phase_prism"]:
			RunData.forced_shop_items.append([catalog[key], 1])

	var shop = load(RunData.get_shop_scene_path()).instance()
	get_tree().root.add_child(shop)
	get_tree().current_scene = shop
	yield(get_tree().create_timer(0.7), "timeout")
	if demo:
		print("SHOP READY")
		if mode == "check_demo":
			check(shop.get_player_shop_items(0).size() == 4, "demo shelf")
			for i in range(4):
				var demo_card = shop._get_shop_items_container(0).get_shop_item_node(i)
				check(demo_card.item_data.my_id == PREFIX + CONTENT.keys()[i], "demo slot " + str(i))
			check(RunData.get_player_gold(0) == 330, "demo materials")
			check(count_id(RunData.get_player_items_ref(0), catalog.ballast_wrench.my_id) == 1, "demo wrench")
			screenshot("preview")
			finish()
		return
	if mode == "resume":
		verify_inventory(2, "reloaded")
		for key in catalog:
			RunData.add_item(catalog[key], 0)
		verify_inventory(3, "third")
		for key in catalog:
			var remaining = RunData.get_remaining_max_nb_item(catalog[key], 0)
			var limited = key in ["ember_match", "phase_prism"]
			check(remaining == 0 if limited else remaining > 0, key + " shop limit")
		draw_test(true)
		RunData.reset()
		for key in catalog:
			check(count_id(RunData.get_player_items_ref(0), PREFIX + key) == 0, "reset " + key)
		finish()
		return

	var shelf = shop._get_shop_items_container(0)
	screenshot("shop")
	for i in range(4):
		var card = shelf.get_shop_item_node(i)
		var id = card.item_data.my_id
		var price = card.value
		var before = RunData.get_player_gold(0)
		card._button.emit_signal("pressed")
		yield(get_tree().create_timer(0.24), "timeout")
		check(price > 0 and before - RunData.get_player_gold(0) == price and count_id(RunData.get_player_items_ref(0), id) == 1, id + " bought " + str(price))
	verify_inventory(1, "one")
	screenshot("bought")
	for key in catalog:
		RunData.add_item(catalog[key], 0)
	yield(get_tree(), "idle_frame")
	verify_inventory(2, "stacked")
	shop._get_go_button(0).emit_signal("pressed")
	yield(get_tree().create_timer(2.0), "timeout")
	print("BATTLE wave=", RunData.current_wave, " active=", RunData.wave_in_progress)
	check(RunData.current_wave == 2 and RunData.wave_in_progress, "next wave")
	verify_inventory(2, "battle")
	finish()
