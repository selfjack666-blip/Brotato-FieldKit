extends Node
# The inventory is the source of truth. No private save file is required.
const ID = "SpudLab-FieldKit"
var home = ""
var entries = {}
var objects = {}
var identities = {}
var lane_ids = []
var hues = {}
var lane_names = {}
var links = {}
var thresholds = []
var words = {}
var auto_cast = false
var pad = false
const VIEW_BUTTON = 10
var last_wave = {}
var tex_cache = {}
var panel_script
var draft_script
var battle_script
var drive_script
var weapon_script
var fx_script
var tracks_script
var surge_script
var encore_script
var forms = {}
var sounds = {}
var telemetry_script
var character_info
var families = {}
var arms = {}
var arm_ids = {}
var pets = []
var rules = []


func install(folder):
	home = folder
	var file = File.new()
	if file.open(home.plus_file("catalog.json"), File.READ) != OK:
		ModLoaderLog.error("Missing Field Kit catalog", ID)
		return
	var spec = parse_json(file.get_as_text())
	file.close()
	lane_ids = spec.lanes
	links = spec.links
	for wave in spec.waves:
		thresholds.append(int(wave))
	for i in lane_ids.size():
		hues[lane_ids[i]] = Color(spec.colors[i])
		lane_names[lane_ids[i]] = spec.titles[i]
	for row in spec.entries:
		_register(row)
	ModLoaderLog.info("Radio catalog ready: " + str(objects.size()), ID)
	load(home.plus_file("drive/armory.gd")).new().install(self)
	for cue in ["dash","recall","chip","counter","burst","window","finish","volt","aegis","tuber","maw","blade","blister"]:
		var audio = File.new()
		if audio.open(home.plus_file("audio/"+cue+".pcm"), File.READ)!=OK:
			continue
		var clip = AudioStreamSample.new()
		clip.format = AudioStreamSample.FORMAT_16_BITS
		clip.mix_rate = 22050
		clip.data = audio.get_buffer(audio.get_len())
		audio.close()
		sounds[cue] = clip
	panel_script = load(home.plus_file("radio/panel.gd"))
	draft_script = load(home.plus_file("radio/draft.gd"))
	battle_script = load(home.plus_file("radio/battle.gd"))
	drive_script = load(home.plus_file("drive/pilot.gd"))
	weapon_script = load(home.plus_file("drive/weapons.gd"))
	fx_script = load(home.plus_file("drive/spectacle.gd"))
	tracks_script = load(home.plus_file("drive/pet_tracks.gd"))
	surge_script = load(home.plus_file("drive/surge.gd"))
	encore_script = load(home.plus_file("drive/encore.gd"))
	telemetry_script = load(home.plus_file("radio/telemetry.gd"))


func _ready():
	set_process(false)
	add_to_group("fieldkit_radio")
	call_deferred("_translate")
	get_tree().connect("node_added", self, "_entered")


func _entered(node):
	# Inspect root scenes only. Never walk the player's full node tree per frame.
	if node.get_parent() != get_tree().root:
		return
	if node.filename == "res://ui/menus/shop/shop.tscn" or node.filename == "res://main.tscn":
		call_deferred("_mount", node)
	elif node.filename == "res://ui/menus/run/character_selection.tscn":
		call_deferred("_watch_roster", node)


func _watch_roster(scene):
	if is_instance_valid(scene) and scene.is_inside_tree():
		character_info = scene.get("_info_panel")
		set_process(is_instance_valid(character_info))


func _process(_delta):
	# On a clean profile this build prints the literal NOT_SET above an
	# unplayed mod character's record. Leave all actual records untouched.
	if not is_instance_valid(character_info) or not character_info.is_inside_tree():
		set_process(false)
		return
	if not character_info.is_visible_in_tree():
		return
	var lane = identities.get(character_info.character_currently_displayed, "")
	if lane in lane_ids and character_info._max_diff_title.text == "NOT_SET":
		character_info._max_diff_title.text = say("荒野电台 · ", "Radio / ") + lane_names[lane][language()]


func _mount(scene):
	if not is_instance_valid(scene) or not scene.is_inside_tree() or scene.is_queued_for_deletion():
		return
	if RunData.players_data.empty():
		return
	if scene.filename == "res://ui/menus/shop/shop.tscn":
		if not RunData.is_coop_run and not scene.has_node("FieldKitRadio"):
			pad = pad or InputService.using_gamepad
			var radio = draft_script.new()
			radio.name = "FieldKitRadio"
			radio.configure(self, scene)
			scene.add_child(radio)
	elif scene.filename == "res://main.tscn":
		last_wave = {}
		for index in scene._players.size():
			var loadout = inventory(index)
			if loadout.role.empty() and loadout.chips.empty() and loadout.gear.empty() and loadout.arsenal.empty():
				continue
			var node_name = "FieldKitPilot" + str(index)
			if scene.has_node(node_name):
				continue
			pad = pad or InputService.using_gamepad
			var pilot = battle_script.new()
			pilot.name = node_name
			pilot.configure(self, scene, index, loadout)
			pilot.bursts = fx_script.new()
			scene.add_child(pilot.bursts)
			var units = scene.get_node_or_null("Entities")
			if units!=null:
				scene.move_child(pilot.bursts,units.get_index())
			scene.add_child(pilot)


func _image(key):
	if tex_cache.has(key):
		return tex_cache[key]
	var filename = home.plus_file("art/" + key + ".png")
	var pixels = Image.new()
	if pixels.load(filename) != OK:
		ModLoaderLog.error("Missing artwork: " + key, ID)
		return null
	var texture = ImageTexture.new()
	texture.create_from_image(pixels, Texture.FLAG_FILTER)
	# When saving the game only stores the path of an appearance. Keep this
	# resource cached and resolvable at that path before the save is loaded.
	texture.take_over_path(filename)
	tex_cache[key] = texture
	return texture


func pet_book(species):
	var id = "poses_"+species
	if tex_cache.has(id):
		return tex_cache[id]
	# Keep native collision bounds and highlight shaders tied to one frame,
	# rather than a 640 px texture. Decode and upload once per species.
	var atlas = Image.new()
	var file = home.plus_file("motions/"+species+".png")
	if atlas.load(file)!=OK or atlas.get_size()!=Vector2(640,640):
		ModLoaderLog.error("Missing animation: "+species,ID)
		return []
	var frames = []
	for pose in 16:
		var frame = atlas.get_rect(Rect2((pose%4)*160,int(pose/4)*160,160,160))
		frame.resize(96,96,Image.INTERPOLATE_LANCZOS)
		frame.generate_mipmaps()
		var tex = ImageTexture.new()
		tex.create_from_image(frame,Texture.FLAG_FILTER | Texture.FLAG_MIPMAPS)
		frames.append(tex)
	tex_cache[id] = frames
	return frames


func _effect(key, amount, text_key = ""):
	var ef = load("res://items/global/effect.gd").new()
	ef.key = key
	ef.text_key = text_key
	ef.value = amount
	ef.custom_args = []
	ef._generate_hashes()
	return ef


func _appearance(key, position, depth):
	var layer = load("res://items/global/item_appearance_data.gd").new()
	layer.sprite = _image(key)
	layer.is_character_appearance = true
	layer.position = position
	layer.display_priority = 3
	layer.depth = depth
	return layer


func _register(row):
	var is_hero = row.kind == "hero"
	var is_chip = row.kind == "chip"
	var data
	var key = row.key
	if is_hero:
		data = load("res://items/characters/character_data.gd").new()
		data.my_id = "character_fieldkit_" + key
		data.wanted_tags = row.tags
		data.starting_weapons = []
		for weapon_id in row.weapons:
			var wpn = ItemService.get_element_safe(ItemService.weapons, "weapon_" + weapon_id + "_1")
			if wpn != null:
				data.starting_weapons.append(wpn)
		data.item_appearances = [_appearance(key + "_hat", 4, 410.0), _appearance(key + "_face", 6, 510.0)]
	else:
		data = load("res://items/global/item_data.gd").new()
		data.my_id = ("item_fieldkit_module_" if is_chip else "item_fieldkit_") + key
		data.tier = 2 if is_chip else int(row.tier)
		data.value = 0 if is_chip else int(row.price)
		data.max_nb = 1 if is_chip else int(row.limit)
		data.is_lockable = not is_chip
		data.tags = row.tags if row.has("tags") else ([] if is_chip else row.stats.keys().slice(0, 0))
	var pool = ItemService.base_game_item_set.characters if is_hero else ItemService.base_game_item_set.items
	if ItemService.get_element_safe(pool, data.my_id) != null:
		ModLoaderLog.error("Conflicting ID " + data.my_id, ID)
		return
	data.can_be_looted = not is_chip
	data.unlocked_by_default = not is_chip
	data.name = data.my_id.to_upper()
	data.icon = _image(key)
	data.effects = []
	data._generate_hashes()
	if is_chip:
		Utils.fieldkit_disciplines[data.my_id_hash] = row.lane
	words[data.name] = row.name
	var help = ["", ""]
	if is_hero:
		for j in 2:
			help[j] = row.skill[j] + "\n[color=#" + hues[key].to_html(false) + "]Q  " + row.active[j] + "[/color]  " + row.command[j]
			help[j] += "\n[color=#ffcf55]" + ("空格 冲刺免伤    E 回溯    3 金芯开启超频" if j == 0 else "Space: dash    E: rewind    3 cores: overdrive") + "[/color]"
	elif is_chip or not row.detail[0].empty():
		for j in 2:
			if is_chip:
				help[j] = "[color=#" + hues[row.lane].to_html(false) + "]" + lane_names[row.lane][j] + (" · 电台强化" if j == 0 else " · Radio") + "[/color]"
			if not row.detail[j].empty():
				help[j] += ("\n" if is_chip else "") + row.detail[j]
			if row.has("assist"):
				var combo = (lane_names[row.lane][j]+"完美压轴  " if j==0 else "Perfect "+lane_names[row.lane][j]+"  ")
				help[j] += "\n[color=#ffcf55]"+combo+row.assist[j]+"[/color]"
			if row.has("gear"):
				help[j] += "\n[color=#94efc4]"+("装备  " if j==0 else "Gear  ")+entries[row.gear].name[j]+"[/color]"
	if not help[0].empty():
		words[data.name + "_INFO"] = help
		if row.get("wild",false):
			var preview = load(home.plus_file("drive/wild_tip.gd")).new()
			preview.text_key = data.name + "_INFO"
			preview.custom_args = []
			preview._generate_hashes()
			Utils.fieldkit_wild[preview.text_key] = row
			data.effects.append(preview)
		else:
			data.effects.append(_effect("", 0, data.name + "_INFO"))
	for stat in row.stats:
		data.effects.append(_effect(stat, int(row.stats[stat])))
	pool.append(data)
	var unlocked = ProgressData.characters_unlocked if is_hero else ProgressData.items_unlocked
	if not is_chip and not unlocked.has(data.my_id_hash):
		unlocked.append(data.my_id_hash)
	objects[key] = data
	identities[data.my_id] = key
	entries[key] = row


func _translate():
	for locale in ["en", "zh", "zh_CN", "zh_TW"]:
		var table = Translation.new()
		table.locale = locale
		for key in words:
			table.add_message(key, words[key][1 if locale == "en" else 0])
		TranslationServer.add_translation(table)


func language():
	return 0 if TranslationServer.get_locale().begins_with("zh") else 1


func say(zh, en):
	return zh if language() == 0 else en


const PICK_TAG = "fieldkit_pick_"


func module_for_pick(key, number, pinned = ""):
	# Native mutation removes and re-adds an item. Save the choice order on
	# our inert text-only effect so it survives both that path and a reload.
	# Never stamp the shared catalog resource or the player's save format.
	var item = objects[key].duplicate()
	item.effects = objects[key].effects.duplicate()
	var caption = objects[key].effects[0].duplicate()
	caption.custom_key = PICK_TAG+str(number)+("~"+pinned if pinned in lane_ids else "")
	caption._generate_hashes()
	item.effects[0] = caption
	return item


func pick_tag(item):
	for effect in item.effects + item.mutation_removed_effects:
		if effect.custom_key.begins_with(PICK_TAG):
			return effect.custom_key.trim_prefix(PICK_TAG).split("~")
	return ["0"]


func tunable(bag, lane):
	return not bag.chips.empty() and lane in lane_ids and (lane==bag.role or bag.signals[lane]>0)


func tune(index,lane):
	# Store only an optional lane suffix on a copy of the inert description.
	# Do not reapply stats, reorder the inventory or edit the shared catalog.
	var bag = inventory(index)
	if bag.chips.empty() or (lane!="" and not tunable(bag,lane)):
		return false
	var changed = false
	for item in RunData.get_player_items_ref(index):
		var key = identities.get(item.my_id,"")
		if not key in bag.chips or item==objects[key]:
			continue
		var order = pick_tag(item)[0]
		for prop in ["effects","mutation_removed_effects"]:
			var list = item.get(prop)
			for i in list.size():
				var effect = list[i]
				if effect.text_key != objects[key].effects[0].text_key:
					continue
				if not effect.custom_key.empty() and not effect.custom_key.begins_with(PICK_TAG):
					continue
				var updated = list.duplicate()
				var caption = effect.duplicate()
				caption.custom_key = PICK_TAG+order+("~"+lane if lane!="" else "")
				caption._generate_hashes()
				updated[i] = caption
				item.set(prop,updated)
				changed = true
				break
	return changed


func observe(event):
	if (event is InputEventJoypadButton and event.pressed) or (event is InputEventJoypadMotion and abs(event.axis_value)>0.55):
		pad = true
	elif event is InputEventKey or event is InputEventMouseButton or (event is InputEventMouseMotion and event.relative.length_squared()>6.0):
		pad = false


func hint(key,controller_key):
	return controller_key if pad else key


func inventory(index):
	var role = ""
	var character = RunData.get_player_character(index)
	if character != null:
		role = identities.get(character.my_id, "")
	var chips = []
	var order = []
	var pinned = ""
	var gear = {}
	var signals = {}
	for lane in lane_ids:
		signals[lane] = 0
	for item in RunData.get_player_items_ref(index):
		var key = identities.get(item.my_id, "")
		if key.empty():
			continue
		var row = entries[key]
		if row.kind == "chip" and not key in chips:
			var tag = pick_tag(item)
			var index_of_pick = int(tag[0])
			if tag.size()==2 and tag[1] in lane_ids:
				pinned = tag[1]
			var cursor = order.size()
			while cursor>0 and order[cursor-1]>index_of_pick:
				cursor -= 1
			order.insert(cursor,index_of_pick)
			chips.insert(cursor,key)
			signals[row.lane] += 1
		elif row.kind == "good":
			gear[key] = gear.get(key, 0) + 1
	var arsenal = []
	for weapon in RunData.get_player_weapons_ref(index):
		if arm_ids.has(weapon.weapon_id):
			arsenal.append(arm_ids[weapon.weapon_id])
	if pinned!=role and signals.get(pinned,0)==0:
		pinned = ""
	return {"role":role, "chips":chips, "gear":gear, "signals":signals, "arsenal":arsenal,"pinned":pinned}


func available(wave, owned):
	var count = 0
	for threshold in thresholds:
		if wave >= threshold:
			count += 1
	if wave >= 21:
		count += 1 + int((wave - 21) / 5.0)
	return max(0, min(count, 24) - owned.size())


func enabled(bag, lane):
	return bag.role == lane or bag.signals[lane] >= 2


func links_for(bag):
	var result = []
	for pair in links:
		var lanes = pair.split("_")
		if enabled(bag, lanes[0]) and enabled(bag, lanes[1]):
			result.append(pair)
	return result
