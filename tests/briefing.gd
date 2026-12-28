extends CanvasLayer
# Exclusive to the local playable demo, deliberately excluded from release.
var db
var ui
var root
var hero_idx = 0
var weapon_idx = 0
var hero_key = "arc"
var chosen
var lang
var going = false
var launch
var fresh
var trial
var resumed
var buttons = []
var demo_mode
var presets = {
	"arc":["cell","fin","ember_match","lens"],
	"rig":["tripod","ruler","ballast_wrench","clock"],
	"bloom":["loam","cress","glass_nursery","wrap"],
	"guard":["wrap","gong","medic_mitt","loam"],
	"mark":["lens","voucher","phase_prism","fin"],
	"fuse":["flint","clock","ember_match","cell"]
}


func configure(archive, interactive):
	db = archive
	lang = db.language()
	ui = db.panel_script.new()
	demo_mode = interactive
	layer = 15


func _ready():
	root = ui.put(self,Control.new(),0,0,1920,1080)
	draw_menu()
	print("RADIO PANEL READY")


func button_label(parent, label, x, y, w, h, c, selected = false):
	return ui.button(parent, label, x,y,w,h,c,selected,25)


func draw_menu():
	ui.clear(root)
	buttons.clear()
	ui.rect(root,0,0,1920,1080,Color("#090d18"))
	ui.backdrop(root)
	ui.text(root,"荒野电台",335,105,350,76,53)
	ui.text(root,"FIELD KIT    /    WILDWAVE    2.0",702,112,636,68,25,ui.MINT)
	if not demo_mode or not ProgressData.saved_run_state.has_run_state:
		ui.text(root,"单人试玩    ·    独立存档",1280,110,444,68,26,ui.MUTE,2)
	var row
	hero_key = db.lane_ids[hero_idx]
	var c = db.hues[hero_key]
	for i in db.lane_ids.size():
		var key = db.lane_ids[i]
		row = db.entries[key]
		var tone = db.hues[key]
		var selected = i==hero_idx
		var tile = ui.box(root,184+261*i,228,247,256, tone.darkened(0.78) if selected else ui.INK,
			tone if selected else ui.LIFT,4 if selected else 2,20)
		ui.text(tile, "0"+str(i+1), 14, 9, 48, 36, 20, tone)
		ui.pic(tile,db.objects[key].icon,46,4,158)
		ui.text(tile,row.name[lang],0,157,247,50,32,ui.PAPER,1)
		ui.text(tile,db.lane_names[key][lang],0,202,247,40,23,tone,1)
		var button = ui.put(tile,Button.new(),0,0,247,256,true)
		button.flat = true
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.add_stylebox_override("normal",StyleBoxEmpty.new())
		button.add_stylebox_override("hover",ui.style(Color(1.0,1.0,1.0,0.06),tone,3,20))
		button.add_stylebox_override("pressed",ui.style(Color(1.0,1.0,1.0,0.10),tone,3,20))
		button.connect("pressed", self, "choose", [i])
		buttons.append(button)
	row = db.entries[hero_key]
	var desc = ui.box(root,184,511,900,313,ui.INK,ui.LIFT,2,21)
	ui.text(desc,"天赋",32,19,156,46,25,c)
	ui.text(desc,row.skill[lang],32,63,847,55,28)
	ui.rect(desc,32,130,833,2,ui.LIFT)
	ui.text(desc,"Q   "+row.active[lang]+"     /     冷却 14 秒",32,142,848,43,25,ui.GOLD)
	ui.text(desc,row.command[lang],32,184,844,50,28)
	ui.text(desc, PoolStringArray(row.labels[lang]).join("    "),32,249,844,44,25,ui.MUTE)
	var slot = ui.box(root,1106,511,629,313,ui.INK,ui.LIFT,2,21)
	ui.text(slot,"选择起始武器",29,16,480,54,26,c)
	ui.text(slot,str(weapon_idx+1)+" / 6",486,16,108,54,23,ui.MUTE,2)
	chosen = db.objects[hero_key].starting_weapons[weapon_idx]
	ui.pic(slot,chosen.get_icon(),250,69,122)
	ui.text(slot,chosen.get_name_text(),86,185,462,56,32,ui.PAPER,1)
	var prev = button_label(slot,"A    <",35,109,121,64,ui.MUTE)
	prev.connect("pressed",self,"weapon",[-1])
	var next = button_label(slot,">    D",473,109,121,64,ui.MUTE)
	next.connect("pressed",self,"weapon",[1])
	ui.text(slot,"Q  施放主动技      H  切换自动      V  商店电台",10,250,609,44,23,ui.MUTE,1)
	ui.text(root,"1 – 6  选人     /     A、D  换武器",191,846,685,60,25,ui.PAPER)
	ui.text(root,"快速试玩从首个商店起步，赠送 300 材料。",191,901,702,56,24,ui.MUTE)
	fresh = button_label(root,"从第 1 波开始",845,865,365,83,ui.MINT)
	fresh.connect("pressed",self,"depart",[false])
	trial = button_label(root,"Enter    快速试玩",1231,865,505,83,c,true)
	trial.connect("pressed",self,"depart",[true])
	if demo_mode and ProgressData.saved_run_state.has_run_state:
		resumed = button_label(root,"继续独立存档",1428,108,300,70,ui.GOLD)
		resumed.connect("pressed", self, "continue_demo")


func choose(index):
	if going or index<0 or index>=6:
		return
	hero_idx = index
	weapon_idx = 0
	draw_menu()


func weapon(step):
	weapon_idx = posmod(weapon_idx+step,6)
	draw_menu()


func _input(event):
	if going or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var code = event.scancode
	if code >= KEY_1 and code <= KEY_6:
		choose(code-KEY_1)
	elif code == KEY_LEFT or code == KEY_RIGHT:
		choose(posmod(hero_idx+(-1 if code == KEY_LEFT else 1),6))
	elif code == KEY_A or code == KEY_D:
		weapon(-1 if code==KEY_A else 1)
	elif code == KEY_ENTER or code == KEY_KP_ENTER:
		depart(true)
	else:
		return
	get_tree().set_input_as_handled()


func continue_demo():
	if not going and ProgressData.saved_run_state.has_run_state:
		going = true
		RunData.continue_current_run_in_shop()
		get_tree().change_scene(RunData.get_shop_scene_path())


func depart(quick):
	if going:
		return
	going = true
	RunData.current_zone = 0
	RunData.reset()
	RunData.add_character(db.objects[hero_key], 0)
	RunData.add_weapon(chosen, 0, true)
	RunData.add_starting_items_and_weapons()
	RunData.reset_elites_spawn()
	RunData.init_elites_spawn()
	RunData.init_events_nightmare()
	RunData.init_bosses_spawn()
	for effect in ItemService.get_element(ItemService.difficulties, Keys.empty_hash, 0).effects:
		effect.apply(0)
	RunData.current_run_accessibility_settings = ProgressData.settings.enemy_scaling.duplicate()
	ProgressData.load_status = LoadStatus.SAVE_OK
	var path = MenuData.game_scene
	if quick:
		RunData.add_gold(300, 0)
		for key in presets[hero_key]:
			var item = db.objects.get(key)
			if item == null:
				item = ItemService.get_element_safe(ItemService.items, "item_spudlab_" + key)
			if item != null:
				RunData.forced_shop_items.append([item, 1])
		path = RunData.get_shop_scene_path()
	hide()
	set_process_input(false)
	if not demo_mode:
		var bridge = Node.new()
		get_tree().root.add_child(bridge)
		get_tree().current_scene = bridge
	get_tree().change_scene(path)
