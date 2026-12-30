extends Node

const ID = "SpudLab-FieldKit"
# Key is the asset stem. Locales are applied after the game's own resources.
const LABELS = {
	"wrench": ["Ballast Wrench", "配重扳手", "配重扳手"],
	"nursery": ["Glass Nursery", "玻璃苗圃", "玻璃苗圃"],
	"ember": ["Ember Match", "余烬火柴", "餘燼火柴"],
	"mitt": ["Medic Mitt", "急救拳套", "急救拳套"],
	"prism": ["Phase Prism", "相位棱镜", "相位稜鏡"]
}
const LANGUAGES = {"en": 0, "zh": 1, "zh_CN": 1, "zh_TW": 2}
var names = {}
var archive


func _init() -> void:
	var drive = ModLoaderMod.get_unpacked_dir().plus_file(ID).plus_file("drive")
	ModLoaderMod.install_script_extension(drive.plus_file("stat_rules.gd"))
	ModLoaderMod.install_script_extension(drive.plus_file("shop_weights.gd"))
	ModLoaderMod.install_script_extension(drive.plus_file("shop_limits.gd"))
	ModLoaderMod.install_script_extension(drive.plus_file("bounties.gd"))
	for path in ["items/global/effect.gd", "items/global/item_data.gd",
			"effects/burning_data.gd", "effects/items/burn_chance_effect.gd"]:
		load("res://" + path)


func _ready() -> void:
	if ItemService.base_game_item_set == null:
		ModLoaderLog.error("Base item set unavailable", ID)
		return
	var root = ModLoaderMod.get_unpacked_dir().plus_file(ID)
	var pool = ItemService.base_game_item_set.items
	var known = {}
	for current in pool:
		known[current.my_id] = true
	for stem in LABELS:
		var data = load(root.plus_file(stem + ".tres"))
		if data == null:
			ModLoaderLog.error("Resource missing: " + stem, ID)
			continue
		# Both editions share the wrench's ID. Never register or roll it twice.
		if known.has(data.my_id):
			ModLoaderLog.info("Already registered: " + data.my_id, ID)
			continue
		var pixels = Image.new()
		if pixels.load(root.plus_file(stem + ".png")) != OK:
			ModLoaderLog.error("Icon missing: " + stem, ID)
			continue
		var tex = ImageTexture.new()
		tex.create_from_image(pixels, Texture.FLAG_FILTER)
		data.icon = tex
		data._generate_hashes()
		for effect in data.effects:
			effect._generate_hashes()
		pool.append(data)
		known[data.my_id] = true
		if not ProgressData.items_unlocked.has(data.my_id_hash):
			ProgressData.items_unlocked.append(data.my_id_hash)
		names[data.name] = LABELS[stem]
		ModLoaderLog.info("Registered " + data.my_id, ID)
	archive = load(root.plus_file("radio/archive.gd")).new()
	archive.name = "FieldKitArchive"
	archive.install(root)
	add_child(archive)
	ItemService.invalidate_items_cache()
	ItemService.invalidate_characters_cache()
	call_deferred("_localize")


func _localize() -> void:
	for locale in LANGUAGES:
		var table = Translation.new()
		table.locale = locale
		for key in names:
			table.add_message(key, names[key][LANGUAGES[locale]])
		TranslationServer.add_translation(table)
