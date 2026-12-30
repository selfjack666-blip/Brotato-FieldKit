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
var buddy
var sandbox_button
var pet_key = ""
var resumed
var buttons = []
var demo_mode
var rehearsal = false
var mode_button
var lab = false
var partner = 1
var preset_idx = 0
var pair_keys = []
var link_id = ""
var pad_sheet
var prompt_version=-1
const COMBOS = [[0,1],[0,2],[0,3],[1,2],[1,3],[2,3]]
# The shopping shortcut follows the selected weapon. Vanilla weapons
# fall back to the selected hero. All four slots are ordinary paid offers.
const EXTRAS = {
	"arc":["flywheel","axle"],
	"rig":["anchor","twin"],
	"bloom":["rings","tape"],
	"guard":["anchor","mirror"],
	"mark":["ticket","fold"],
	"fuse":["idle","glass"]
}
var presets={}

# The equipped shortcut keeps two hero-specific items and one signature
# item. Like a fresh run, no kit can start with more than two stakes.
const BUILDS = {
	"arc":["lastgun","spool"],
	"rig":["abacus","busbar"],
	"bloom":["marrow","yeast"],
	"guard":["bunker","dentures"],
	"mark":["snakeeyes","ticket"],
	"fuse":["firecracker","seedpouch"]
}
const BUILD_NAMES = ["单枪暴走","全能工程","巨人再生","血肉磨牙","暴击暴富","烟花盛宴"]


func practice_stock():
	var arm=db.arm_ids.get(chosen.weapon_id,"")
	return presets[db.arms[arm].lane if arm!="" else hero_key]


func samples():
	return [pet_key,db.entries[pet_key].gear]+BUILDS[hero_key]+[practice_stock()[0]]


func configure(archive, interactive):
	db = archive
	for key in db.requests.grid:
		var entry=db.entries[key]
		if entry.has("partner_weapon"):
			presets[entry.lane]=[key,db.requests.pairs[key]]+EXTRAS[entry.lane]
	lang = db.language()
	ui = db.panel_script.new()
	demo_mode = interactive
	layer = 15


func _ready():
	db.controls.reset_nav()
	if not db.pad:
		db._start_pad()
	root = ui.put(self,Control.new(),0,0,1920,1080)
	draw_menu()
	print("RADIO PANEL READY")


func button_label(parent, label, x, y, w, h, c, selected = false):
	return ui.button(parent, label, x,y,w,h,c,selected,25)


func draw_menu():
	prompt_version=db.prompts
	if pad_sheet!=null:
		pad_sheet.draw()
		return
	ui.clear(root)
	buttons.clear()
	ui.rect(root,0,0,1920,1080,Color("#090d18"))
	ui.backdrop(root)
	if lab:
		draw_pairs()
		return
	ui.text(root,"荒野电台",335,105,350,76,53)
	ui.text(root,"技能试玩    3.4.1" if rehearsal else "悬赏开播    3.4",620,112,239,68,25,ui.MINT)
	button_label(root,db.hint("F1","View")+"  手柄设置",864,108,257,70,ui.MUTE).connect("pressed",self,"pad_open")
	mode_button = button_label(root,db.hint("T","LT")+"    合频试验",1137,108,261,70,ui.GOLD)
	mode_button.connect("pressed", self, "toggle_lab")
	if not demo_mode or not ProgressData.saved_run_state.has_run_state:
		ui.text(root,"单人试玩  ·  独立存档",1416,110,308,68,24,ui.MUTE,2)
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
	var form = db.forms[hero_key]
	ui.text(desc,db.bind_hint("finish","R")+"  "+form.finisher[lang]+"    "+form.finish_tip[lang],145,19,718,46,23,c,2)
	ui.text(desc,row.skill[lang],32,63,847,55,28)
	ui.rect(desc,32,130,833,2,ui.LIFT)
	ui.text(desc,db.bind_hint("cast","Q")+"   "+row.active[lang]+"     /     冷却 14 秒",32,142,848,43,25,ui.GOLD)
	ui.text(desc,row.command[lang],32,184,844,50,28)
	ui.text(desc, PoolStringArray(row.labels[lang]).join("    "),32,249,844,44,25,ui.MUTE)
	var slot = ui.box(root,1106,511,629,313,ui.INK,ui.LIFT,2,21)
	ui.text(slot,"选择起始武器",29,16,480,54,26,c)
	ui.text(slot,str(weapon_idx+1)+" / "+str(db.objects[hero_key].starting_weapons.size()),486,16,108,54,23,ui.MUTE,2)
	var list = db.objects[hero_key].starting_weapons
	chosen = list[posmod(weapon_idx+6,list.size())]
	ui.pic(slot,chosen.get_icon(),250,69,122)
	ui.text(slot,chosen.get_name_text(),86,185,462,56,32,ui.PAPER,1)
	var prev = button_label(slot,db.hint("A","LB")+"   <",35,109,121,64,ui.MUTE)
	prev.connect("pressed",self,"weapon",[-1])
	var next = button_label(slot,">   "+db.hint("D","RB"),473,109,121,64,ui.MUTE)
	next.connect("pressed",self,"weapon",[1])
	var note = db.bind_hint("cast","Q")+"  主动技     "+db.bind_hint("auto","H")+"  自动     "+db.hint("V","View")+"  商店强化"
	if db.arm_ids.has(chosen.weapon_id):
		note = db.arms[db.arm_ids[chosen.weapon_id]].detail[lang]
	ui.text(slot,note,20,234,589,73,21,ui.MUTE,1,true)
	var nav="1–6 选人    A、D 换武器    空格 冲刺    E 回溯"
	if db.pad:
		nav="左摇杆 / 十字键 选人    "+db.controls.binding("dash")+" 冲刺    "+db.controls.binding("rewind")+" 回溯"
	if rehearsal:
		nav = "1–6 选人    回车开始    Q 施放主动技" if not db.pad else "方向键选人    A 开始    "+db.bind_hint("cast","Q")+" 施放主动技"
	ui.text(root,nav,191,838,643,37,23,ui.PAPER)
	pet_key = db.pets[hero_idx]
	var first=db.entries[practice_stock()[0]]
	var hint="试道具    "+first.name[lang]+" ＋ "+db.entries[practice_stock()[1]].name[lang]
	if db.arm_ids.has(chosen.weapon_id):
		hint=first.name[lang]+"    "+first.pair_text[lang].get_slice(" · ",1)
	if rehearsal:
		hint = row.active[lang]+"已解锁，开场 2 秒后就绪"
	ui.text(root,hint,191,879,643,37,23,ui.GOLD)
	fresh = button_label(root,db.hint("","A")+"  从第 1 波开始",831,843,260,70,ui.MINT)
	fresh.connect("pressed",self,"depart",[false])
	buddy = button_label(root,db.hint("F","X")+"    带"+db.entries[pet_key].name[lang],1108,843,300,70,c,true)
	buddy.connect("pressed",self,"depart",[false,true])
	trial = button_label(root,db.hint("Enter","RT")+"   试道具 +300",1425,843,311,70,ui.GOLD)
	trial.connect("pressed",self,"depart",[true])
	sandbox_button = button_label(root,db.hint("G","Y")+"    试配装    "+BUILD_NAMES[hero_idx],184,929,322,65,c,true)
	sandbox_button.connect("pressed",self,"depart",[false,true,true])
	var picked=samples()
	for i in picked.size():
		ui.pic(root,db.objects[picked[i]].icon,540+244*i,929,65)
		ui.text(root,db.entries[picked[i]].name[lang],611+244*i,929,174,65,24,ui.PAPER)
	if demo_mode and ProgressData.saved_run_state.has_run_state:
		resumed = button_label(root,db.hint("","Start")+"   继续存档",1428,108,300,70,ui.GOLD)
		resumed.connect("pressed", self, "continue_demo")


func choose(index):
	if going or index<0 or index>=6:
		return
	hero_idx = index
	weapon_idx = 0
	draw_menu()


func weapon(step):
	weapon_idx = posmod(weapon_idx+step,db.objects[hero_key].starting_weapons.size())
	draw_menu()


func pad_open():
	pad_sheet=db.pad_menu.new()
	pad_sheet.show_menu(self,root)


func pad_closed():
	pad_sheet=null
	draw_menu()


func _process(delta):
	if going or get_tree().paused:
		return
	if prompt_version!=db.prompts:
		draw_menu()
	if pad_sheet!=null:
		pad_sheet.tick(delta)
	elif db.pad:
		step(db.controls.repeat_nav(delta))


func step(direction):
	if not direction:
		return
	if lab:
		tune(posmod(partner+direction,6))
	else:
		choose(posmod(hero_idx+direction,6))


func _input(event):
	if going or get_tree().paused:
		return
	db.observe(event)
	if prompt_version!=db.prompts and not event is InputEventMouseButton:
		draw_menu()
	var controller=event is InputEventJoypadButton or event is InputEventJoypadMotion or event is InputEventAction
	if pad_sheet!=null:
		pad_sheet.input(event)
		if controller or event is InputEventKey:
			get_tree().set_input_as_handled()
		return
	if controller:
		get_tree().set_input_as_handled()
		step(db.controls.navigate(event))
		var joy=db.controls.button(event)
		if joy in [8,10]:
			pad_open()
		elif lab:
			if joy in [JOY_XBOX_B,6]:
				toggle_lab()
			elif joy in [JOY_XBOX_X,JOY_R]:
				cycle_cards()
			elif joy==JOY_L:
				preset_idx=posmod(preset_idx-1,COMBOS.size())
				draw_menu()
			elif joy in [JOY_XBOX_A,7]:
				depart(true)
		else:
			match joy:
				JOY_L: weapon(-1)
				JOY_R: weapon(1)
				JOY_XBOX_A: depart(false)
				JOY_XBOX_X: depart(false,true)
				JOY_XBOX_Y: depart(false,true,true)
				6: toggle_lab()
				7: depart(true)
				11:
					if demo_mode:
						continue_demo()
		return
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var code = event.scancode
	if code==KEY_F1:
		pad_open()
	elif code == KEY_T or (lab and code == KEY_ESCAPE):
		toggle_lab()
	elif lab:
		if code >= KEY_1 and code <= KEY_6:
			tune(code-KEY_1)
		elif code == KEY_LEFT or code == KEY_RIGHT:
			tune(posmod(partner+(-1 if code==KEY_LEFT else 1),6))
		elif code == KEY_F:
			cycle_cards()
		elif code == KEY_ENTER or code == KEY_KP_ENTER:
			depart(true)
		else:
			return
	elif code >= KEY_1 and code <= KEY_6:
		choose(code-KEY_1)
	elif code == KEY_LEFT or code == KEY_RIGHT:
		choose(posmod(hero_idx+(-1 if code == KEY_LEFT else 1),6))
	elif code == KEY_A or code == KEY_D:
		weapon(-1 if code==KEY_A else 1)
	elif code == KEY_F:
		depart(false,true)
	elif code == KEY_G:
		depart(false,true,true)
	elif code == KEY_ENTER or code == KEY_KP_ENTER:
		depart(not rehearsal)
	else:
		return
	get_tree().set_input_as_handled()


func continue_demo():
	if not going and ProgressData.saved_run_state.has_run_state:
		going = true
		RunData.continue_current_run_in_shop()
		transfer(RunData.get_shop_scene_path())


func depart(quick,with_pet = false,with_gear = false):
	if going:
		return
	going = true
	RunData.current_zone = 0
	RunData.reset()
	RunData.add_character(db.objects[hero_key], 0)
	RunData.add_weapon(chosen, 0, true)
	RunData.add_starting_items_and_weapons()
	if rehearsal:
		RunData.fieldkit_advance(RunData.fieldkit_skills(true),"cast",RunData.FIELDKIT_GOALS.cast)
	if with_pet and not quick and not lab:
		for key in (samples() if with_gear else [pet_key]):
			RunData.add_item(db.objects[key],0)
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
		if lab:
			# Use the two normal picks from waves 1 and 4 in advance. The same
			# inventory drives continuation and re-opens the draft at wave 8.
			for i in pair_keys.size():
				RunData.add_item(db.module_for_pick(pair_keys[i],i+1), 0)
		for key in practice_stock():
			RunData.forced_shop_items.append([db.objects[key], 1])
		path = RunData.get_shop_scene_path()
	transfer(path)


func transfer(path):
	db.controls.reset_nav()
	hide()
	set_process_input(false)
	if not demo_mode:
		var bridge = Node.new()
		get_tree().root.add_child(bridge)
		get_tree().current_scene = bridge
	get_tree().change_scene(path)


func toggle_lab():
	if going:
		return
	lab = not lab
	db.controls.reset_nav()
	if lab:
		partner = (hero_idx+1)%6
		preset_idx = 0
	draw_menu()


func tune(index):
	if not going and index >= 0 and index < 6:
		partner = index
		preset_idx = 0
		draw_menu()


func cycle_cards():
	preset_idx = (preset_idx+1)%COMBOS.size()
	draw_menu()


func resolve_pair():
	var other = db.lane_ids[partner]
	link_id = "" if partner == hero_idx else db.lane_ids[min(hero_idx,partner)]+"_"+db.lane_ids[max(hero_idx,partner)]
	var chips = []
	for key in db.entries:
		var item = db.entries[key]
		if item.kind == "chip" and item.lane == other:
			chips.append(key)
	pair_keys = []
	for i in COMBOS[preset_idx]:
		pair_keys.append(chips[i])


func draw_pairs():
	resolve_pair()
	var lane = db.lane_ids[partner]
	var c = db.hues[lane]
	var home = db.entries[hero_key]
	var other = db.entries[lane]
	var title = db.lane_names[lane][lang]+"专精" if link_id.empty() else db.links[link_id][lang]
	var detail = home.mastery[lang] if link_id.empty() else db.links[link_id][lang+2]
	ui.text(root,"合频试验",335,105,350,76,53)
	ui.text(root,"主系   "+home.name[lang]+"    /    "+chosen.get_name_text(),698,108,692,70,28,db.hues[hero_key])
	mode_button = button_label(root,db.hint("Esc","B")+"    返回选人",1426,108,302,70,ui.MINT)
	mode_button.connect("pressed",self,"toggle_lab")
	ui.text(root,db.hint("1 – 6","左摇杆 / 十字键")+"    选择第二个流派",185,213,820,66,32)
	ui.text(root,"选择主系可以直接体验专精",962,217,773,56,25,ui.MUTE,2)
	for i in 6:
		var pick = db.lane_ids[i]
		var tone = db.hues[pick]
		var txt = str(i+1)+"    "+db.lane_names[pick][lang]+("  ·  主" if i==hero_idx else "")
		var b = button_label(root,txt,184+261*i,294,246,74,tone,i==partner)
		b.connect("pressed",self,"tune",[i])
		buttons.append(b)
	var view = ui.box(root,184,396,701,424,ui.INK,c.darkened(0.35),2,24)
	ui.pic(view,db.objects[hero_key].icon,144,10,172)
	ui.pic(view,db.objects[lane].icon,390,10,172)
	ui.text(view,"+",321,50,60,92,46,ui.MUTE,1)
	ui.text(view,title,24,176,653,65,39,c,1)
	ui.text(view,detail,30,245,641,86,27,ui.PAPER,1,true)
	ui.rect(view,45,343,611,2,ui.LIFT)
	ui.text(view,db.bind_hint("cast","Q")+"   "+home.active[lang]+"      /      "+("强化自身被动" if link_id.empty() else "获得"+other.name[lang]+"被动"),14,352,673,62,24,ui.MUTE,1)
	var panel = ui.box(root,910,396,825,424,ui.INK,ui.LIFT,2,24)
	ui.text(panel,"预选两张强化",28,15,431,65,29,c)
	var roll = button_label(panel,db.hint("F","X")+"   换组合    "+str(preset_idx+1)+" / 6",503,17,295,62,ui.GOLD)
	roll.connect("pressed",self,"cycle_cards")
	for i in 2:
		var chip = db.entries[pair_keys[i]]
		var y = 101+i*155
		ui.rect(panel,29,y-8,765,2,ui.LIFT)
		ui.pic(panel,db.objects[chip.key].icon,20,y+7,120)
		ui.text(panel,chip.name[lang],159,y+2,632,47,29,ui.PAPER)
		ui.text(panel,chip.detail[lang],159,y+42,634,57,22,ui.MUTE,0,true)
		ui.text(panel,PoolStringArray(chip.labels[lang]).join("    "),159,y+(93 if not chip.detail[lang].empty() else 60),634,47,23,c)
	ui.text(root,"仅限独立试玩    /    首个商店开始，赠送 300 材料",189,846,988,57,27)
	ui.text(root,"提前使用第 1、4 波的选卡机会。下一次选卡在第 8 波。",189,905,1030,53,24,ui.MUTE)
	trial = button_label(root,db.hint("Enter","A")+"    试试这个组合",1210,865,525,83,c,true)
	trial.connect("pressed",self,"depart",[true])
