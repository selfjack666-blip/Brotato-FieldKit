extends CanvasLayer
# Shop-only radio. Ownership is derived from registered, non-lootable items.
var db
var shop
var ui
var screen
var badge
var bag
var lang
var open = false
var page = "pick"
var cards = []
var switches = []
var offers = []
var original = []
var shuffled = false
var selected = 0
var book_lane = 0
var choice_number = -1
var previous_focus
var previous_input
var consumed = false
var roll_seed = 0
var pending = 0
var pick_hint
var receipt
var receipt_time = 0.0
var report = {}
var report_from = "book"
var report_offset = 0
var tune_button
var pad_sheet
var request_sheet
var badge_source
var opened_at=-1000
var opened_by=-1
var request_icon
var direct_request=false
var request_index=-1
var on_shelf=false
var check_shelf=0.0
var prompt_version=-1
var more=false
var more_index=0
var menu_rows=[]
var menu_buttons=[]


func configure(archive, scene):
	db = archive
	shop = scene
	layer = 34
	ui = db.panel_script.new()


func _ready():
	lang = db.language()
	if db.last_wave.get("wave", -1) == RunData.current_wave and db.last_wave.get("player", -1) == RunData.players_data[0].get_instance_id():
		report = db.last_wave
	db.last_wave = {}
	screen = ui.put(self, Control.new(), 0, 0, 1920, 1080)
	screen.hide()
	var shelf = ""
	for slot in shop.get_player_shop_items(0):
		if slot.size() > 0 and slot[0] != null:
			shelf += slot[0].my_id
	roll_seed = (shelf + RunData.get_player_character(0).my_id + str(RunData.current_wave)).hash()
	# One focusable entry. Keep the native upgrade, lock and refresh rows.
	badge = ui.button(self, "", 340, 34, 421, 58, ui.PAPER, false, 25)
	request_icon=ui.pic(badge,null,10,7,44)
	badge.focus_mode=Control.FOCUS_CLICK
	badge.add_stylebox_override("normal",ui.style(Color(0,0,0,0.78),Color.transparent,0,8))
	badge.add_stylebox_override("hover",ui.style(Color("#edeae3"),Color.black,2,8))
	badge.add_stylebox_override("focus",ui.style(Color(0,0,0,0),ui.MINT,4,8))
	badge.connect("pressed",self,"toggle")
	badge.connect("focus_entered",self,"refresh")
	badge.connect("focus_exited",self,"refresh")
	refresh()
	if not bag.role.empty():
		book_lane = db.lane_ids.find(bag.role)
	# Enter the native shop first. Unused drafts are held until V or a click.


func refresh():
	prompt_version=db.prompts
	bag = db.inventory(0)
	pending = db.available(RunData.current_wave, bag.chips)
	var target=ItemService.fieldkit_request()
	on_shelf=target!=null and ItemService.fieldkit_in_slots(target,shop.get_player_shop_items(0))
	request_icon.texture=target.icon if target!=null else null
	var key=db.hint("V","LS")
	if badge.has_focus() and db.pad:
		key=db.hint("Enter","A")
	var label=key+db.say("  电台","  Radio")
	if pending>0:
		label+=db.say("    强化 ×","    Pick ×")+str(pending)
	if on_shelf:
		label+=db.say("    到货","    Ready")
	elif not badge.has_focus() and db.pad:
		label+=db.say("    ↑ 选择","    ↑ Select")
	badge.text=("       " if target!=null else "")+label
	badge.add_color_override("font_color",ui.MINT if pending>0 or on_shelf else ui.PAPER)
	badge.visible = not open


func _process(delta):
	if get_tree().paused:
		return
	if prompt_version!=db.prompts:
		refresh()
		if open:
			redraw()
	if open and pad_sheet!=null:
		pad_sheet.tick(delta)
	elif open and request_sheet!=null:
		request_sheet.tick(delta)
	elif open and db.pad:
		var move=db.controls.repeat_nav(delta)
		if move!=0:
			step(move)
	if not open and is_instance_valid(shop):
		badge.visible = shop.get_node("Content").visible and not shop._block_background.visible and not get_tree().paused
		check_shelf-=delta
		if badge.visible and check_shelf<=0:
			check_shelf=0.15
			var target=ItemService.fieldkit_request()
			if (request_icon.texture!=null)!=(target!=null) or on_shelf!=(target!=null and ItemService.fieldkit_in_slots(target,shop.get_player_shop_items(0))):
				refresh()
	if is_instance_valid(receipt):
		receipt.visible = not open and badge.visible
		receipt_time -= delta
		receipt.modulate.a = clamp(receipt_time*3, 0, 1)
		if receipt_time <= 0:
			receipt.queue_free()
			receipt = null


func toggle():
	if open:
		close()
	else:
		show_page("pick" if pending > 0 else "book")


func toggle_report():
	if report.empty():
		return
	if open and page == "report":
		show_page(report_from)
	else:
		report_from = page if open else ("pick" if pending > 0 else "book")
		show_page("report")


func show_page(target):
	if not is_instance_valid(shop) or shop.is_queued_for_deletion() or get_tree().paused:
		return
	if not open and (shop._block_background.visible or not shop.get_node("Content").visible):
		return
	if not open:
		previous_focus = badge_source if badge.has_focus() else shop.get_focus_owner()
		opened_at=OS.get_ticks_msec()
		opened_by=db.controls.device
		previous_input = shop.is_processing_input()
		# The radio consumes releases. Stop the native hold timers before
		# moving focus or they can spend money underneath the overlay.
		var reroll = shop._get_reroll_button(0)
		if is_instance_valid(reroll) and reroll.has_method("cancel_loading"):
			reroll.cancel_loading()
		if shop.has_method("_on_ban_shortcut_released"):
			shop._on_ban_shortcut_released(null, 0)
		shop.set_process_input(false)
		if is_instance_valid(previous_focus):
			previous_focus.release_focus()
	open = true
	db.controls.reset_nav()
	refresh()
	consumed = false
	lang = db.language()
	if target=="request":
		direct_request=true
		open_requests()
		screen.show()
		return
	page = "book" if target == "pick" and pending <= 0 else target
	if page == "pick" and choice_number != bag.chips.size():
		choice_number = bag.chips.size()
		shuffled = false
		selected = 0
		original = deal(false, [])
		offers = original.duplicate()
	redraw()
	screen.show()


func close():
	open = false
	more=false
	pad_sheet=null
	if request_sheet!=null:
		request_index=request_sheet.cursor
	request_sheet=null
	direct_request=false
	db.controls.reset_nav()
	screen.hide()
	refresh()
	if is_instance_valid(shop):
		shop.set_process_input(previous_input)
	call_deferred("_restore_focus", previous_focus)


func _restore_focus(node):
	# The shop may replace an item button before the idle frame.
	if open or not is_inside_tree() or not is_instance_valid(shop) or get_tree().paused:
		return
	if db.pad and (not is_instance_valid(node) or node.is_queued_for_deletion() or not node.is_visible_in_tree()):
		node=shop._get_reroll_button(0)
		if not is_instance_valid(node) or node.disabled:
			node=shop._get_go_button(0)
	if not is_instance_valid(node) or node.is_queued_for_deletion():
		return
	if node.is_inside_tree() and node.is_visible_in_tree() and node.get_focus_owner() == null:
		node.grab_focus()


func _take(pool, rng):
	var idx = rng.randi_range(0, pool.size() - 1)
	var result = pool[idx]
	pool.remove(idx)
	return result


func deal(again, excluded):
	var rng = RandomNumberGenerator.new()
	rng.seed = int(roll_seed) + 1009 * bag.chips.size() + (107 if again else 0)
	var lanes = {}
	for key in db.entries:
		var row = db.entries[key]
		if row.kind != "chip" or key in bag.chips or key in excluded:
			continue
		if not lanes.has(row.lane):
			lanes[row.lane] = []
		lanes[row.lane].append(key)
	var result = []
	var priority = []
	for lane in lanes:
		if bag.signals[lane] == 1 and lane != bag.role:
			priority.append(lane)
	# Early offers always include your home discipline while you still have room
	# to specialise. Prefer one open pair to make hybrid builds attainable.
	if lanes.has(bag.role) and bag.signals[bag.role] < 2:
		result.append(_take(lanes[bag.role], rng))
	if not priority.empty():
		var other = _take(priority, rng)
		result.append(_take(lanes[other], rng))
	while result.size() < 3:
		var choices = []
		var fallback = []
		for lane in lanes:
			if lanes[lane].empty():
				continue
			fallback.append(lane)
			var present = false
			for key in result:
				if db.entries[key].lane == lane:
					present = true
					break
			if not present:
				choices.append(lane)
		if choices.empty():
			choices = fallback
		if choices.empty():
			break
		result.append(_take(lanes[_take(choices, rng)], rng))
	return result


func reroll():
	if not open or page != "pick" or consumed or shuffled or 24 - bag.chips.size() - offers.size() < offers.size():
		return
	var next = deal(true, offers)
	if next.size() != offers.size():
		return
	offers = next
	shuffled = true
	selected = 0
	redraw()


func choose(i):
	if not open or page != "pick" or consumed or i < 0 or i >= offers.size():
		return
	var latest = db.inventory(0)
	var key = offers[i]
	if latest.chips.has(key) or db.available(RunData.current_wave, latest.chips) <= 0:
		close()
		return
	consumed = true
	var summary = preview(key, true)
	# A free draw is attached to the existing pick. A local RNG leaves
	# native prices and the next shelf untouched. Save before celebrating.
	var draw=RunData.fieldkit_draw_skill(roll_seed+latest.chips.size()*103)
	if not draw.empty():
		var name_text=db.skill_name(draw)
		if draw=="cast":
			var lane=latest.role
			if lane.empty():
				lane=db.entries[latest.chips[0] if not latest.chips.empty() else key].lane
			name_text=db.entries[lane].active[lang]
		summary=db.say("抽中技能    ","Skill drawn    ")+name_text
	# Skip purchase effects, duplication and mutation. Grant exactly one module.
	RunData.add_item(db.module_for_pick(key, latest.chips.size()+1, latest.pinned), 0)
	shop._get_gear_container(0).set_items_data(RunData.get_player_items(0))
	shop._update_stats(0)
	_save_shop()
	book_lane = db.lane_ids.find(db.entries[key].lane)
	close()
	var c = db.hues[db.entries[key].lane]
	if is_instance_valid(receipt):
		receipt.queue_free()
	receipt = ui.box(self, 32, 949, 997, 99, ui.INK, c, 2, 16)
	receipt_time = 3.1
	ui.pic(receipt, db.objects[key].icon, 12, 9, 80)
	var active_form = latest.pinned if not latest.pinned.empty() else db.entries[key].lane
	ui.text(receipt, db.say("已获得   ", "Received   ") + db.entries[key].name[lang], 109, 5, 493, 43, 26, c)
	var label = db.say("超频  ", "Burst  ") if latest.pinned.empty() else db.say("已固定  ", "Pinned  ")
	if latest.pinned.empty() and latest.chips.empty():
		label = db.hint("V","View")+db.say(" 可固定超频  "," to pin  ")
	ui.text(receipt, label+db.forms[active_form].name[lang], 604, 5, 366, 43, 23, db.hues[active_form], 2)
	ui.text(receipt, summary, 109, 46, 865, 44, 23, ui.PAPER, 0, true)


func _save_shop():
	ProgressData.save_run_state(shop._shop_items, shop._reroll_count, shop._paid_reroll_count,
		shop._initial_free_rerolls, shop._free_rerolls, shop._item_steals)


func toggle_pin():
	if not open or page!="book" or get_tree().paused:
		return
	var lane = db.lane_ids[book_lane]
	var latest = db.inventory(0)
	if not db.tunable(latest,lane):
		return
	var next = "" if latest.pinned == lane else lane
	if db.tune(0,next):
		_save_shop()
		refresh()
		redraw()


func preview(key, confirmed = false):
	var lane = db.entries[key].lane
	var here = bag.signals[lane]
	if here == 1:
		if lane == bag.role:
			return db.say("专精    ", "Mastery    ") + db.entries[lane].mastery[lang]
		var next = bag.duplicate(true)
		next.signals[lane] = 2
		var known = db.links_for(bag)
		var titles = []
		for pair in db.links_for(next):
			if not pair in known:
				titles.append(db.links[pair][lang])
		if not titles.empty():
			return db.say("合频    ", "Link    ") + PoolStringArray(titles).join("  +  ")
		return db.say("解锁被动    ", "Passive    ") + db.lane_names[lane][lang]
	if bag.role.empty() and bag.chips.empty():
		return db.say("加入电台    ", "Join radio    ") + db.lane_names[lane][lang]
	if here == 0:
		if lane == bag.role:
			return db.say("再选一张本系卡可获得专精    ", "One more for mastery    ") + db.lane_names[lane][lang]
		return db.say("再选一张本系卡可解锁被动    ", "One more for passive    ") + db.lane_names[lane][lang]
	if confirmed:
		return db.hint(db.say("V 打开电台，C 查看合频图谱", "Press V for your radio, then C for links"),db.say("View 打开电台，RB 查看合频图谱","View opens the radio, RB opens links"))
	return db.say("同系两张解锁该系被动，主系两张升级为专精。", "Pair two modules to learn a passive, or master your own.")


func _select(i):
	if i < 0 or i >= cards.size():
		return
	selected = i
	if is_instance_valid(pick_hint):
		var lane=db.entries[offers[i]].lane
		var form = db.forms[lane]
		var follow = preview(offers[i])
		if bag.pinned.empty() or bag.pinned==lane:
			follow=db.say("超频  ","Burst  ")+form.name[lang]+"   ·   "+form.detail[lang]
		var size = 25
		while size>18 and ui.font(size).get_string_size(follow).x>pick_hint.rect_size.x-8:
			size -= 1
		pick_hint.add_font_override("font",ui.font(size))
		pick_hint.text = follow
		pick_hint.add_color_override("font_color",db.hues[db.entries[offers[i]].lane])
	for j in cards.size():
		var accent = db.hues[db.entries[offers[j]].lane]
		cards[j].add_stylebox_override("panel", ui.style(Color("#302e2c") if i == j else ui.INK,
			accent if i == j else Color("#514e4d"), 4 if i == j else 2, 10))
		switches[j].add_stylebox_override("normal", ui.style(accent if i == j else ui.LIFT, accent, 2, 8))
		switches[j].add_color_override("font_color", ui.INK if i == j else accent)


func pad_open():
	pad_sheet=db.pad_menu.new()
	pad_sheet.show_menu(self,screen)


func pad_closed():
	pad_sheet=null
	refresh()
	redraw()


func open_requests():
	request_sheet=db.request_menu.new()
	request_sheet.show_menu(self,screen)


func request_closed():
	if direct_request:
		close()
		return
	request_index=request_sheet.cursor
	request_sheet=null
	db.controls.reset_nav()
	refresh()
	redraw()


# A D-pad / stick path for pads where Steam consumes View or clicking
# the stick is inconvenient. Enter from the top row or the reroll button.
func badge_input(event):
	if open or not badge.visible or shop._block_background.visible or not shop.get_node("Content").visible:
		return false
	var joy=event.button_index if event is InputEventJoypadButton and event.pressed else -1
	var stick=event is InputEventJoypadMotion and event.axis==1
	var up=joy==JOY_DPAD_UP or event.is_action_pressed("ui_up") or (stick and event.axis_value < -0.65)
	var focus=shop.get_focus_owner()
	var reroll=shop._get_reroll_button(0)
	if focus==badge:
		if joy==JOY_XBOX_A or event.is_action_pressed("ui_accept"):
			toggle()
			return true
		if joy==JOY_DPAD_RIGHT or event.is_action_pressed("ui_right"):
			reroll.grab_focus()
			return true
		if joy in [JOY_DPAD_DOWN,JOY_XBOX_B] or event.is_action_pressed("ui_down") or event.is_action_pressed("ui_cancel") or (stick and event.axis_value>0.65):
			badge.release_focus()
			_restore_focus(badge_source)
			return true
		return up or joy==JOY_DPAD_LEFT or event.is_action_pressed("ui_left")
	if not up and not (focus==reroll and (joy==JOY_DPAD_LEFT or event.is_action_pressed("ui_left"))):
		return false
	var enter=focus==null or focus==reroll
	if not enter:
		var shelf=shop._get_shop_items_container(0)
		# Leave Up on the rightmost card for the original reroll route.
		for i in 3:
			var card=shelf.get_shop_item_node(i)
			if card!=null and card.active and focus==card._button and not card._effect_button_0.visible:
				enter=true
				break
	if enter:
		badge_source=focus
		badge.grab_focus()
	return enter


func _input(event):
	if get_tree().paused:
		return
	db.observe(event)
	if prompt_version!=db.prompts:
		# Avoid replacing the button under a click while changing devices.
		if open and event is InputEventMouseButton:
			return
		refresh()
		if open:
			redraw()
	if badge_input(event):
		get_tree().set_input_as_handled()
		return
	# Some pads report one physical press through both XInput and Steam.
	if open and event is InputEventJoypadButton and event.pressed and event.device!=opened_by and event.button_index in [db.VIEW_BUTTON,8,9,JOY_XBOX_A] and OS.get_ticks_msec()-opened_at<130:
		get_tree().set_input_as_handled()
		return
	var controller=event is InputEventJoypadMotion or event is InputEventJoypadButton or event is InputEventAction
	if open and request_sheet!=null:
		request_sheet.input(event)
		if controller or event is InputEventKey:
			get_tree().set_input_as_handled()
		return
	if open and pad_sheet!=null:
		pad_sheet.input(event)
		if controller or event is InputEventKey:
			get_tree().set_input_as_handled()
		return
	if open and more:
		more_input(event)
		if controller or event is InputEventKey:
			get_tree().set_input_as_handled()
		return
	if open and controller:
		var direction=db.controls.navigate(event)
		if direction!=0:
			step(direction)
		# The game's stick-repeat actions should never leak to shop focus.
		if not (event is InputEventJoypadButton and event.pressed):
			get_tree().set_input_as_handled()
			return
	var code = -1
	var joy = -1
	if event is InputEventKey and event.pressed and not event.echo:
		code = event.scancode
	elif event is InputEventJoypadButton and event.pressed:
		joy = event.button_index
	else:
		return
	if code == KEY_V or (not open and joy in [db.VIEW_BUTTON,8]):
		toggle()
	elif code==KEY_I or joy==9:
		if open:
			open_requests()
		else:
			show_page("request")
	elif open and (code in [KEY_UP,KEY_M] or joy==JOY_DPAD_UP):
		toggle_more()
	elif open and (code==KEY_F1 or joy==JOY_XBOX_Y):
		pad_open()
	elif (code == KEY_B or (open and joy==JOY_L)) and not report.empty():
		toggle_report()
	elif not open:
		return
	elif code == KEY_ESCAPE or joy in [JOY_XBOX_B,8]:
		close()
	elif code == KEY_C or joy == JOY_R:
		show_page("book" if page == "links" else "links")
	elif code == KEY_TAB or joy == db.VIEW_BUTTON:
		show_page("book" if page == "pick" else "pick")
	elif page=="book" and (code==KEY_T or joy==JOY_XBOX_A):
		toggle_pin()
	elif code == KEY_R or joy == JOY_XBOX_X:
		reroll()
	elif code in [KEY_LEFT, KEY_A]:
		step(-1)
	elif code in [KEY_RIGHT, KEY_D]:
		step(1)
	elif page == "pick" and code in [KEY_1, KEY_2, KEY_3]:
		choose(code - KEY_1)
	elif page == "pick" and (code in [KEY_ENTER, KEY_SPACE] or joy == JOY_XBOX_A):
		choose(selected)
	elif page in ["book","links"] and code in [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6]:
		set_lane(code - KEY_1)
	get_tree().set_input_as_handled()


func step(direction):
	if more:
		if not menu_buttons.empty():
			menu_select(posmod(more_index+int(sign(direction)),menu_buttons.size()))
		return
	if page == "report" and report.links.size() > 5:
		report_offset = posmod(report_offset+direction, int(ceil(report.links.size()/5.0)))
		redraw()
	elif page == "pick" and not offers.empty():
		_select(posmod(selected + direction, offers.size()))
	elif page in ["book","links"]:
		set_lane(posmod(book_lane + direction, db.lane_ids.size()))


func set_lane(idx):
	book_lane = idx
	redraw()


func redraw():
	if request_sheet!=null:
		request_sheet.draw()
		return
	if pad_sheet!=null:
		pad_sheet.draw()
		return
	ui.clear(screen)
	cards = []
	switches = []
	ui.backdrop(screen)
	if more:
		draw_more()
		return
	var heading = db.say("电台强化","Radio draft") if page=="pick" else db.say("荒野电台","Wildwave")
	ui.text(screen,heading,338,104,400,80,40)
	ui.text(screen,db.say("第 %d 波","Wave %d")%RunData.current_wave,676,105,304,80,25,ui.MUTE)
	var ask=db.hint("I","RS")+db.say("   点播","   Request")
	ui.button(screen,ask,1000,112,218,64,ui.GOLD,ItemService.fieldkit_request()!=null,24).connect("pressed",self,"open_requests")
	var options=db.hint("M","↑")+db.say("    更多","    More")
	ui.button(screen,options,1244,112,216,64,ui.PAPER,false,24).connect("pressed",self,"toggle_more")
	var book=page!="pick"
	var cancel = ui.button(screen, db.hint("Esc","B")+db.say("   返回", "   Close"), 1512, 113, 217, 62, ui.PAPER)
	cancel.connect("pressed", self, "close")
	if page == "report":
		draw_report()
	elif page == "links":
		draw_links()
	elif book:
		draw_book()
	else:
		draw_pick()


func toggle_more():
	more=not more
	more_index=0
	db.controls.reset_nav()
	redraw()


func menu_select(index):
	more_index=index
	for i in menu_buttons.size():
		var button=menu_buttons[i]
		var active=i==index
		button.add_stylebox_override("normal",ui.style(ui.MINT if active else ui.INK,ui.MINT if active else ui.LIFT,2,9))
		button.add_color_override("font_color",ui.INK if active else ui.PAPER)


func menu_go(index):
	if index<0 or index>=menu_rows.size():
		return
	var target=menu_rows[index][0]
	more=false
	db.controls.reset_nav()
	if target=="pad":
		pad_open()
	elif target=="report":
		toggle_report()
	else:
		show_page(target)


func more_input(event):
	var direction=db.controls.navigate(event,true)
	if direction!=0:
		step(direction)
		return
	var key=event.scancode if event is InputEventKey and event.pressed and not event.echo else -1
	var joy=event.button_index if event is InputEventJoypadButton and event.pressed else -1
	if key in [KEY_UP,KEY_W,KEY_LEFT] or joy==JOY_DPAD_UP:
		step(-1)
	elif key in [KEY_DOWN,KEY_S,KEY_RIGHT] or joy==JOY_DPAD_DOWN:
		step(1)
	elif key in [KEY_SPACE,KEY_ENTER] or joy==JOY_XBOX_A:
		menu_go(more_index)
	elif key in [KEY_M,KEY_ESCAPE] or joy in [JOY_XBOX_B,8]:
		toggle_more()


func draw_more():
	ui.text(screen,db.say("更多","More"),338,104,520,80,40)
	ui.button(screen,db.hint("Esc","B")+db.say("    返回","    Back"),1512,112,217,64,ui.PAPER).connect("pressed",self,"toggle_more")
	menu_buttons=[]
	menu_rows=[]
	if page!="pick" and pending>0:
		menu_rows.append(["pick",db.say("返回选卡","Draft")])
	menu_rows.append(["book",db.say("流派手册","Guide")])
	menu_rows.append(["links",db.say("合频图谱","Links")])
	if not report.empty():
		menu_rows.append(["report",db.say("本波战报","Wave report")])
	menu_rows.append(["pad",db.say("手柄设置","Controller")])
	for i in menu_rows.size():
		var button=ui.button(screen,menu_rows[i][1],187,269+124*i,522,100,ui.MINT,false,31)
		button.connect("mouse_entered",self,"menu_select",[i])
		button.connect("pressed",self,"menu_go",[i])
		menu_buttons.append(button)
	menu_select(int(clamp(more_index,0,menu_rows.size()-1)))
	var progress=RunData.fieldkit_skills()
	ui.box(screen,770,266,943,601,ui.INK,Color.transparent,0,10)
	ui.text(screen,db.say("本局技能","Skills this run"),829,291,754,74,36)
	var row=0
	for key in RunData.FIELDKIT_GOALS:
		var y=400+90*row
		var done=progress.get(key,0.0)>=RunData.FIELDKIT_GOALS[key]
		ui.text(screen,db.skill_name(key),829,y,329,67,29,ui.PAPER)
		ui.text(screen,db.say("已解锁","Unlocked") if done else db.skill_goal(progress,key),1130,y,517,67,27,ui.MINT if done else ui.GOLD,2)
		row+=1
	ui.text(screen,db.say("完成目标或选择强化，技能本局一直有效。","Meet the goal or draft a module. Skills last this run."),829,770,835,70,24,ui.MUTE)
	ui.text(screen,db.hint(db.say("上下选择    回车确认","Arrows    Enter"),db.say("方向键选择    ","Move    ")+db.controls.label("A")+db.say(" 确认"," Confirm")),188,899,1150,85,25,ui.MUTE)


func draw_pick():
	var heading=db.say("选择一张强化","Choose a module")
	var left=RunData.fieldkit_locked(RunData.fieldkit_skills())
	if not left.empty():
		heading=db.say("选择强化，随机解锁一项技能","Choose a module and draw a new skill")
	elif not bag.pinned.empty():
		heading=db.say("已固定  ","Pinned  ")+db.forms[bag.pinned].name[lang]
	ui.text(screen, heading, 189, 216, 1020, 63, 34)
	var swap = ui.button(screen, db.hint("R","X")+db.say("    免费刷新   ", "   Reroll   ") + ("0 / 1" if shuffled else "1 / 1"),
		1395, 218, 332, 60, ui.GOLD)
	swap.disabled = shuffled or 24 - bag.chips.size() - offers.size() < offers.size()
	swap.connect("pressed", self, "reroll")
	var start_x = 960 - 261 * offers.size() + 11
	for i in offers.size():
		draw_card(i, start_x + i*522)
	pick_hint = ui.text(screen, "", 190, 900, 955, 87, 26, ui.MUTE, 0, true)
	_select(selected)
	var pad_pick=db.say("左右切换    %s 确认    %s 稍后选","Left / Right    %s Confirm    %s Later") % [db.controls.label("A"),db.controls.label("B")]
	ui.text(screen,db.hint(db.say("左右切换     回车确认     V 稍后选", "Arrows   Enter   V to defer"),pad_pick),1150,906,575,78,24,ui.MINT,2)


func draw_card(i, x):
	var key = offers[i]
	var row = db.entries[key]
	var lane = row.lane
	var c = db.hues[lane]
	var here = bag.signals[lane]
	var card = ui.box(screen, x, 305, 500, 580, ui.INK, c, 2, 10)
	cards.append(card)
	ui.box(card, 27, 25, 136, 48, c.darkened(0.67), Color.transparent, 0, 12)
	ui.text(card, db.lane_names[lane][lang], 27, 25, 136, 48, 23, c, 1)
	var label = ["", db.say("配对", "Pair"), db.say("已激活", "Active")][min(2,here)]
	if lane == bag.role:
		label = db.say("主系", "Home") if here < 1 else db.say("专精", "Mastery")
	ui.text(card, label + "  " + str(min(2, here + 1)) + " / 2", 227, 22, 239, 54, 24, c, 2)
	ui.pic(card, db.objects[key].icon, 185, 68, 130)
	ui.text(card, row.name[lang], 12, 191, 476, 57, 38 if lang == 0 else 34, ui.PAPER, 1)
	ui.rect(card, 55, 273, 390, 2, Color("#54504d"))
	var description=row.detail[lang]
	var size=25
	if lang==0 and description.length()<=21:
		while size>21 and ui.font(size).get_string_size(description).x>450:
			size-=1
	ui.text(card,description,20,290,460,97,size,ui.PAPER,1,true)
	var labels = row.labels[lang]
	var start = 390 if not row.detail[lang].empty() else 327
	for j in labels.size():
		var color = ui.RED if labels[j].begins_with("-") else ui.MINT
		ui.text(card, labels[j], 23, start+39*j, 454, 42, 27, color, 1)
	var choose_button = ui.button(card, db.hint(str(i+1)+"     ","") + db.say("选择", "Take"), 34, 481, 432, 70, c, false, 29)
	choose_button.connect("pressed", self, "choose", [i])
	choose_button.connect("mouse_entered", self, "_select", [i])
	switches.append(choose_button)
	# Clicking the art also selects the module.
	var surface = ui.put(card, Button.new(), 10, 10, 480, 464, true)
	surface.flat = true
	surface.focus_mode = Control.FOCUS_NONE
	surface.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for keyname in ["normal", "hover", "pressed", "focus"]:
		surface.add_stylebox_override(keyname, StyleBoxEmpty.new())
	surface.connect("mouse_entered", self, "_select", [i])
	surface.connect("pressed", self, "choose", [i])


func draw_book():
	draw_tabs()
	draw_guide()


func draw_tabs():
	for i in db.lane_ids.size():
		var lane_id = db.lane_ids[i]
		var count = bag.signals[lane_id]
		var name_text = db.lane_names[lane_id][lang] + "   " + str(count) + " / 4"
		if bag.pinned==lane_id:
			name_text = db.lane_names[lane_id][lang]+db.say("   已固定","   Pinned")
		var tab = ui.button(screen, name_text, 184 + i*261, 227, 246, 67, db.hues[lane_id], i == book_lane, 24)
		tab.connect("pressed", self, "set_lane", [i])


func draw_guide():
	var lane = db.lane_ids[book_lane]
	var row = db.entries[lane]
	var c = db.hues[lane]
	var own = bag.role == lane
	var active = own or bag.signals[lane] >= 2
	var portrait = ui.box(screen, 184, 321, 526, 575, ui.INK, c.darkened(0.4), 2, 22)
	ui.pic(portrait, db.objects[lane].icon, 173, 6, 180)
	ui.text(portrait, row.name[lang], 7, 177, 512, 61, 39, ui.PAPER, 1)
	var message = db.say("两张解锁被动", "Pair to unlock")
	if active:
		message = db.say("主系被动", "Home passive") if own else db.say("已习得被动", "Passive online")
		if own and bag.signals[lane] >= 2:
			message = db.say("已专精", "Mastered")
	ui.text(portrait, message, 15, 241, 496, 48, 28, c, 1)
	ui.text(portrait, row.skill[lang], 32, 291, 462, 111, 25, ui.PAPER, 1, true)
	ui.rect(portrait, 50, 410, 427, 2, ui.LIFT)
	var caption = db.say("主系专精", "Mastery") if own else db.bind_hint("cast","Q")+"   " + row.active[lang]
	ui.text(portrait, caption, 18, 418, 490, 45, 23, ui.GOLD, 1)
	var detail = row.mastery[lang] if own else row.command[lang]
	ui.text(portrait, detail, 30, 464, 466, 90, 24, ui.MUTE, 1, true)
	var number = 0
	for key in db.entries:
		var item = db.entries[key]
		if item.kind != "chip" or item.lane != lane:
			continue
		var have = key in bag.chips
		var tile = ui.box(screen, 735, 321 + 146*number, 1000, 136, ui.LIFT if have else ui.INK, c if have else ui.LIFT, 2, 17)
		ui.pic(tile, db.objects[key].icon, 22, 18, 98)
		ui.text(tile, item.name[lang], 144, 8, 615, 43, 29, c)
		var info = db.say("已装备", "Equipped") if have else ("0" + str(number + 1))
		ui.text(tile, info, 779, 9, 185, 41, 24, ui.MINT if have else ui.MUTE, 2)
		ui.text(tile, item.detail[lang], 144, 47, 834, 40, 23, ui.PAPER)
		ui.text(tile, PoolStringArray(item.labels[lang]).join("    "), 144, 83, 834, 40, 22, ui.MUTE)
		number += 1
	var form = db.forms[lane]
	var window="2.4" if bag.gear.has("sundial") else "1.2"
	var cores="2" if bag.gear.has("doublecore") else "1"
	var amount=cores+db.say(" 金芯"," cores" if cores=="2" else " core")
	var hint=db.say("按 %s 压轴，越早伤害越高。最后 %s 秒按下返还 %s 和 1 格冲刺。","%s to finish. Early hits harder. Last %ss refunds %s and 1 dash.") % [db.bind_hint("finish","R",true),window,amount]
	ui.text(screen, form.name[lang]+"   ›   "+form.finisher[lang]+"      "+form.finish_tip[lang],188,908,1180,43,26,c)
	ui.text(screen, hint, 188, 948, 1190, 44, 22, ui.MUTE)
	var eligible = db.tunable(bag,lane)
	var pin_text = db.say("先拿一张本系卡","Take a module here")
	if bag.chips.empty():
		pin_text = db.say("选卡后可固定","Pick a module first")
	if eligible:
		pin_text = db.hint("T","A")+db.say("   固定超频","   Pin form")
		if bag.pinned==lane:
			pin_text = db.hint("T","A")+db.say("   取消固定","   Unpin form")
	tune_button=ui.button(screen,pin_text,1400,921,335,61,c,bag.pinned==lane,24)
	tune_button.disabled=not eligible
	tune_button.connect("pressed",self,"toggle_pin")


func draw_links():
	draw_tabs()
	var here = db.lane_ids[book_lane]
	var unlocked = db.links_for(bag)
	var color = db.hues[here]
	var chart = ui.box(screen,184,321,438,576,ui.INK,color.darkened(0.4),2,22)
	ui.pic(chart,db.objects[here].icon,119,8,200)
	ui.text(chart,db.lane_names[here][lang],15,199,408,62,40,color,1)
	var state = db.say("被动已启用","Passive online") if db.enabled(bag,here) else db.say("需要两张本系卡","Pair to activate")
	ui.text(chart,state,15,266,408,45,26,ui.MINT if db.enabled(bag,here) else ui.MUTE,1)
	ui.rect(chart,48,335,342,2,ui.LIFT)
	ui.text(chart,db.say("已激活合频","Active links")+"   "+str(unlocked.size()),12,349,414,54,28,ui.GOLD,1)
	var help = db.say("主系自带被动。任意两种被动同时生效，就能触发对应的合频效果。","Your home passive is innate. Each pair of active passives creates a link.")
	ui.text(chart,help,34,411,370,134,25,ui.MUTE,1,true)
	var i = 0
	for key in db.links:
		var pair = key.split("_")
		if here != pair[0] and here != pair[1]:
			continue
		var other = pair[1] if here == pair[0] else pair[0]
		var on = key in unlocked
		var tile = ui.box(screen,647,321+117*i,1088,107,ui.LIFT if on else ui.INK,color if on else ui.LIFT,2,14)
		ui.pic(tile,db.objects[other].icon,12,7,91)
		var phrase = db.links[key]
		ui.text(tile,db.lane_names[other][lang]+"    /    "+phrase[lang],118,8,664,39,27,db.hues[other])
		ui.text(tile,phrase[2+lang],118,50,916,42,25,ui.PAPER)
		var flag = db.say("已合频","Linked") if on else db.say("未合频","Offline")
		ui.text(tile,flag,876,6,180,45,24,ui.MINT if on else ui.MUTE,2)
		i += 1
	ui.text(screen,db.say("两种被动组成 1 个合频，三种被动组成 3 个合频，效果可同时生效。","Two passives give one link. Three give three links. All can run at once."),188,911,1368,75,26,ui.MUTE)
	ui.text(screen,db.say("1 – 6 切换","1 – 6"),1480,911,241,76,26,ui.MINT,2)


func draw_report():
	var sums = report.stats
	var wave_text = db.say("第 %d 波    /    荒野电台战报", "Wave %d    /    Radio report") % report.wave
	ui.text(screen,wave_text,185,210,951,65,33)
	var record = db.say("仅记录电台技能与道具直接产生的效果","Direct radio effects only")
	if sums.events.has("surge"):
		record = db.say("超频 %d 次      压轴 %d 次      完美 %d 次","Bursts  %d      Finishers  %d      Perfect  %d") % [sums.events.surge,sums.events.get("finish",0),sums.events.get("perfect",0)]
		if sums.events.has("assist"):
			record = db.say("超频 %d     压轴 %d     完美 %d     宠物合击 %d","Bursts %d    Finishers %d    Perfect %d    Pet assists %d") % [sums.events.surge,sums.events.get("finish",0),sums.events.get("perfect",0),sums.events.assist]
	ui.text(screen,record,1012,214,719,55,25,ui.GOLD if sums.events.has("perfect") else ui.MUTE,2)
	var labels = [db.say("直接伤害","Direct damage"), db.say("实际回血","Healing"), db.say("额外材料","Materials"), db.say("主动施放","Casts")]
	var values = [sums.damage, sums.healing, sums.materials, sums.skills]
	var colors = [db.hues.arc, db.hues.bloom, ui.GOLD, db.hues.mark]
	for i in 4:
		var box = ui.box(screen,184+393*i,291,372,124,ui.INK,ui.LIFT,2,18)
		ui.rect(box,20,25,6,74,colors[i])
		ui.text(box,labels[i],45,8,314,44,24,ui.MUTE)
		ui.text(box,str(values[i]),43,48,318,69,43,colors[i])
	ui.text(screen,db.say("被动触发次数","Passive triggers"),188,431,710,60,27,ui.MINT)
	ui.text(screen,db.say("合频触发次数","Link triggers"),994,431,474,60,27,ui.GOLD)
	for i in 6:
		var lane = db.lane_ids[i]
		var c = db.hues[lane] if report.active[lane] else ui.MUTE
		var entry = ui.box(screen,184+389*(i%2),508+140*int(i/2.0),370,125,ui.INK,ui.LIFT,2,16)
		var image = ui.pic(entry,db.objects[lane].icon,8,12,100)
		if not report.active[lane]:
			image.modulate = Color(0.62,0.62,0.68,0.66)
		ui.text(entry,db.lane_names[lane][lang],123,9,225,45,24,c)
		var txt = str(sums.events.get(lane,0)) if report.active[lane] else db.say("未启用","Offline")
		ui.text(entry,txt,123,53,222,60,34 if report.active[lane] else 24,c)
	if report.links.empty():
		var info = ui.box(screen,984,508,750,405,ui.INK,ui.LIFT,2,18)
		ui.bars(info,329,91,ui.GOLD)
		ui.text(info,db.say("本波尚未合频","No active links this wave"),20,146,710,61,34,ui.PAPER,1)
		ui.text(info,db.say("拿两张其他同系强化，获得第二种被动。\n按 %s 查看合频图谱。","Take a pair in another discipline.\nPress %s to explore links.") % db.hint("C","RB"),42,218,666,131,26,ui.MUTE,1,true)
	else:
		if report.links.size()>5:
			var n = int(ceil(report.links.size()/5.0))
			ui.button(screen,"<",1450,430,65,55,ui.MUTE).connect("pressed",self,"step",[-1])
			ui.text(screen,str(report_offset+1)+" / "+str(n),1518,430,140,55,23,ui.MUTE,1)
			ui.button(screen,">",1667,430,65,55,ui.MUTE).connect("pressed",self,"step",[1])
		for i in min(5,report.links.size()-report_offset*5):
			var key = report.links[report_offset*5+i]
			var split = key.split("_")
			var entry = ui.box(screen,984,508+82*i,750,75,ui.INK,ui.LIFT,2,14)
			ui.pic(entry,db.objects[split[0]].icon,12,6,62)
			ui.pic(entry,db.objects[split[1]].icon,72,6,62)
			ui.text(entry,db.links[key][lang],150,10,412,55,26)
			ui.text(entry,str(sums.events.get(key,0)),548,8,172,59,32,ui.GOLD,2)
	var foot = db.say("冲刺 %d    反击 %d    拦弹 %d    回溯 %d    ·    不计武器普攻", "Dash %d    Counter %d    Deflect %d    Rewind %d    ·    Direct radio effects only")
	foot = foot % [sums.events.get("dash",0),sums.events.get("counter",0),sums.events.get("deflect",0)+sums.events.get("return_shot",0),sums.events.get("rewind",0)]
	ui.text(screen,foot,186,932,1160,55,24,ui.MUTE)
	ui.text(screen,db.hint("B","LB")+db.say(" 返回     "," Back     ")+db.hint("Esc","B")+db.say(" 关闭"," Close"),1360,932,362,55,24,ui.MINT,2)
