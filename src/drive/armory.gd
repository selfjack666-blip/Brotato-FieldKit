extends Reference

# The live game supplies its standard swing / ranged behaviours. Only
# author-owned data, icons and in-hand artwork ship in the mod.
func install(db):
	var file = File.new()
	if file.open(db.home.plus_file("tuning.json"), File.READ) != OK:
		ModLoaderLog.error("Missing tuning.json", db.ID)
		return
	var book = parse_json(file.get_as_text())
	file.close()
	db.forms = book.forms
	db.requests = book.requests
	for key in db.entries:
		if db.entries[key].kind=="good":
			var existing = db.objects[key]
			ItemService.fieldkit_catalog[existing.my_id_hash] = existing
			if db.entries[key].has("partner_weapon"):
				var family_id=Keys.generate_hash("weapon_fieldkit_"+db.entries[key].partner_weapon)
				ItemService.fieldkit_companions[family_id]=existing.my_id_hash
	# Native load restores each effect by ID. Register the read-only tip
	# before a saved shop is deserialized, as for any other item effect.
	var tip_script = load(db.home.plus_file("drive/wild_tip.gd"))
	if not tip_script in ItemService.effects:
		ItemService.effects.append(tip_script)
	for rule in book.rules:
		db._register(rule)
		var item = db.objects[rule.key]
		Utils.fieldkit_keys[item.my_id_hash] = rule.key
		if rule.key in ["anchor","tape","axle"] or rule.get("gadget",false):
			RunData.fieldkit_skill_gear[rule.key]=true
		ItemService.fieldkit_shelf[item.my_id_hash] = true
		ItemService.fieldkit_catalog[item.my_id_hash] = item
		if rule.has("risk"):
			ItemService.fieldkit_stakes[item.my_id_hash] = item
		db.rules.append(rule.key)
	for rule in book.rules:
		if rule.has("conflict"):
			ItemService.fieldkit_conflicts[db.objects[rule.key].my_id_hash] = db.objects[rule.conflict].my_id_hash
	for row in book.pets:
		db._register(row)
		var item = db.objects[row.key]
		var pet = load("res://effects/items/pet_effect.gd").new()
		pet.key = ""
		pet.text_key = item.name + "_INFO"
		pet.value = 1
		pet.custom_args = []
		pet.scene = load(db.home.plus_file("drive/" + row.key + ".tscn"))
		pet._generate_hashes()
		item.effects = [pet]
		db.pets.append(row.key)
		ItemService.fieldkit_pets[item.my_id_hash] = true
		ItemService.fieldkit_catalog[item.my_id_hash] = item
		var equipment = db.objects[row.gear]
		ItemService.fieldkit_bonds[item.my_id_hash] = equipment.my_id_hash
		ItemService.fieldkit_bonds[equipment.my_id_hash] = item.my_id_hash
	for row in book.arms:
		var stock = ItemService.get_element_safe(ItemService.weapons, "weapon_" + row.source + "_1")
		if stock == null:
			ModLoaderLog.error("Missing weapon behaviour " + row.source, db.ID)
			continue
		var family = []
		var weapon_id = "weapon_fieldkit_" + row.key
		var label = weapon_id.to_upper()
		db.words[label] = row.name
		db.words[label + "_INFO"] = row.detail
		db.words[label + "_RED"] = ["[color=#ff8169]觉醒  " + row.awaken[0]+"[/color]",
			"[color=#ff8169]Awake  "+row.awaken[1]+"[/color]"]
		db.words[label + "_NEXT"] = ["[color=#e8ad76]升红后  "+row.awaken[0]+"[/color]",
			"[color=#e8ad76]At IV  "+row.awaken[1]+"[/color]"]
		var extra = load("res://items/sets/%s/%s_set_data.tres" % [row.extra_set, row.extra_set])
		for tier in 4:
			var w = load("res://items/global/weapon_data.gd").new()
			w.my_id = weapon_id + "_" + str(tier + 1)
			w.weapon_id = weapon_id
			w.name = label
			w.type = stock.type
			w.icon = db._image(row.key)
			w.scene = stock.scene
			w.unlocked_by_default = true
			w.can_be_looted = true
			w.tier = tier
			w.value = int(book.prices[tier])
			w.sets = stock.sets.duplicate()
			if extra != null and not extra in w.sets:
				w.sets.append(extra)
			w.stats = _stats(stock, row, tier)
			w.effects = [db._effect("", 0, label + "_INFO")]
			if tier>=2:
				w.effects.append(db._effect("", 0, label + ("_RED" if tier==3 else "_NEXT")))
			w._generate_hashes()
			if tier > 0:
				family.back().upgrades_into = w
				w.previous_upgrade = family.back()
			family.append(w)
			ItemService.base_game_item_set.weapons.append(w)
			ItemService.fieldkit_shelf[w.my_id_hash] = true
		db.families[row.key] = family
		db.arms[row.key] = row
		db.arm_ids[weapon_id] = row.key
		db._image(row.key + "_hand")
		if not family[0].weapon_id_hash in ProgressData.weapons_unlocked:
			ProgressData.weapons_unlocked.append(family[0].weapon_id_hash)
	ItemService.invalidate_weapons_cache()
	# Keep the six original choices in place for compatibility. Put each
	# character's signature at the front of the additional six.
	for lane in db.lane_ids:
		var start = db.objects[lane].starting_weapons
		for own in [true, false]:
			for key in db.arms:
				if (db.arms[key].lane == lane) == own:
					start.append(db.families[key][0])
	var general = ItemService.get_element_safe(ItemService.characters, "character_well_rounded")
	if general != null:
		general.starting_weapons = general.starting_weapons.duplicate()
		for key in db.families:
			if not db.families[key][0] in general.starting_weapons:
				general.starting_weapons.append(db.families[key][0])
	Utils.reset_stat_caches()
	ModLoaderLog.info("Overdrive ready: %d rules / %d weapons" % [db.rules.size(), db.arms.size()*4], db.ID)


func _stats(stock, row, tier):
	var stats = stock.stats.duplicate()
	stats.damage = int(row.damage[tier])
	stats.cooldown = int(row.cooldown[tier])
	stats.max_range = int(row.reach)
	stats.crit_chance = float(row.crit)
	stats.crit_damage = float(row.crit_mult)
	stats.custom_on_cooldown_sprite = null
	stats.scaling_stats = []
	for name in row.scales:
		stats.scaling_stats.append([Keys.generate_hash(name), row.scales[name][tier]/100.0])
	if stock.type == WeaponData.Type.RANGED:
		stats.nb_projectiles = int(row.pellets[tier])
		stats.projectile_spread = float(row.spread)
		stats.piercing = int(row.pierce[tier])
		stats.piercing_dmg_reduction = 0.20
		stats.bounce = int(row.bounce[tier])
		stats.bounce_dmg_reduction = 0.25
		stats.can_bounce = true
		stats.recoil = min(16, stats.recoil)
		stats.recoil_duration = min(0.1, stats.recoil_duration)
	return stats
