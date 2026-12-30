extends "res://lab/controller.gd"
# The 3.2 archive remains immutable. Buy and save with that ZIP, then
# check quantities, live combat, and native dynamic tips on the new one.
func test_v32seed():
	test_wild_shop()


func test_v32resume():
	test_wild_reload()


func shop_stream(target,active,wave,n,lock_target=false):
	var seen=0
	var illegal=0
	var duplicates=0
	var last=[]
	var id=target.my_id_hash
	var locked=[[target,wave]] if lock_target else []
	seed(81723+wave)
	ItemService.fieldkit_select(id if active else null)
	for round_index in n:
		var args=ItemServiceGetShopItemsArgs.new([locked,[],[],[]],0)
		args.prev_items=last+locked
		args.locked_items=locked
		args.count=4-locked.size()
		var slots=ItemService.get_player_shop_items(wave,0,args)
		var count=0
		for pair in slots:
			if pair[0].my_id_hash==id:
				count+=1
				if pair[0].tier!=target.tier or ItemService.fieldkit_in_slots(target,args.prev_items):
					illegal+=1
		if count>1:
			duplicates+=1
		if count:
			seen+=1
		last=slots
	check(illegal==0 and duplicates==0,"eligibility and no duplicates "+target.my_id)
	return [seen,randi()]


func test_request_odds():
	check(ItemService.fieldkit_catalog.size()==60,"54 items and six pets")
	var sum_before=0
	var sum_after=0
	for key in ["yeast","spool","snakeeyes","busbar","volt","thunderbill"]:
		setup("arc",6)
		var target=db.objects[key]
		var wave=[3,7,13,19][target.tier]
		RunData.current_wave=wave
		var before=shop_stream(target,false,wave,440)
		var after=shop_stream(target,true,wave,440)
		print("REQUEST ",key," wave=",wave," base=",before[0]," selected=",after[0])
		sum_before+=before[0]
		sum_after+=after[0]
		check(after[0]>before[0],"specific target improves "+key)
		check(ItemService.fieldkit_request()==target,"offers alone do not end the request")
	print("REQUEST TOTAL shelves=2640 base=",sum_before," selected=",sum_after)
	check(sum_after>=2*sum_before,"fewer refreshes required in aggregate")
	var item=db.objects.volt
	var regular=shop_stream(item,false,3,50,true)
	var locked=shop_stream(item,true,3,50,true)
	check(locked==regular and locked[0]==0,"locked target leaves native RNG unchanged")
	RunData.players_data[0].banned_items.append(item.my_id_hash)
	check(ItemService.fieldkit_request()==null and not ItemService.fieldkit_select(item.my_id_hash),"honour ban list")
	check(not ItemService.fieldkit_select(db.objects.arc.my_id_hash),"heroes cannot be requested")
	check(ItemService.fieldkit_select(db.objects.yeast.my_id_hash),"new eligible request")
	RunData.add_item(db.objects.yeast,0)
	check(ItemService.fieldkit_request()==null and not ItemService.fieldkit_select(db.objects.yeast.my_id_hash),"acquisition completes request")
	ItemService.fieldkit_select(db.objects.thunderbill.my_id_hash)
	setup("vanilla")
	check(ItemService.fieldkit_request()==null,"fresh run cannot inherit last request")
	finish()


func click_request(button):
	var center=button.rect_global_position+button.rect_size*0.5
	center=get_viewport().get_final_transform().xform(center)
	var motion=InputEventMouseMotion.new()
	motion.position=center
	motion.global_position=center
	motion.relative=Vector2(30,12)
	Input.parse_input_event(motion)
	for down in [true,false]:
		var event=InputEventMouseButton.new()
		event.button_index=BUTTON_LEFT
		event.button_mask=BUTTON_MASK_LEFT if down else 0
		event.pressed=down
		event.position=center
		event.global_position=center
		Input.parse_input_event(event)


func test_requests():
	setup("arc",6)
	RunData.current_wave=3
	RunData.add_gold(602,0)
	set_raw("max_hp",32)
	set_raw("percent_damage",17)
	set_raw("luck",53)
	var shop=add_scene(RunData.get_shop_scene_path())
	yield(wait_input(0.95),"completed")
	var radio=shop.get_node("FieldKitRadio")
	var old_gold=RunData.get_player_gold(0)
	var old_raw=Utils.fieldkit_bag(0,true).hash()
	var old_roll=shop.get_player_shop_items(0).duplicate(true)
	var origin=shop._get_reroll_button(0)
	Utils.focus_player_control(origin,0)
	yield(wait_input(),"completed")
	gamepad(10)
	yield(wait_input(0.18),"completed")
	check(radio.open and radio.page=="pick","open draft without altering original shop")
	var cards=radio.offers.duplicate()
	var pending=radio.pending
	snapshot("request_entry")
	gamepad(9)
	yield(wait_input(0.22),"completed")
	var menu=radio.request_sheet
	if menu==null:
		check(false,"open request board")
		finish()
		return
	check(menu.grid[menu.cursor]=="fin" and menu.matches.has("fin") and ItemService.fieldkit_request()==null,"equipped rail suggests a fin without ordering it")
	gamepad(JOY_XBOX_Y)
	yield(wait_input(),"completed")
	check(menu.cells.size()==60 and menu.grid[menu.cursor]=="yeast" and menu.kit.wave==4,"RS opens 60 requests, estimates the next wave")
	snapshot("request_yeast")
	press(KEY_TAB)
	yield(wait_input(),"completed")
	check(menu.grid[menu.cursor]=="fin" and menu.cells[0]==null,"keyboard swaps to tactics")
	press(KEY_ENTER)
	yield(wait_input(),"completed")
	check(ItemService.fieldkit_request()==db.objects.fin,"ordinary tactical items are requestable")
	snapshot("request_fin")
	press(KEY_R)
	press(KEY_TAB)
	yield(wait_input(),"completed")
	gamepad(JOY_DPAD_LEFT)
	gamepad(JOY_DPAD_UP)
	yield(wait_input(),"completed")
	check(menu.cursor==59,"wrap by row and column")
	gamepad(JOY_DPAD_UP)
	gamepad(JOY_DPAD_RIGHT)
	yield(wait_input(),"completed")
	check(menu.grid[menu.cursor]=="volt","pet row")
	gamepad(JOY_R)
	yield(wait_input(),"completed")
	check(menu.grid[menu.cursor]=="thunderbill","jump to matching equipment")
	gamepad(JOY_L)
	gamepad(JOY_XBOX_A)
	yield(wait_input(0.21),"completed")
	check(ItemService.fieldkit_request()==db.objects.volt and radio.open,"previous and request")
	snapshot("request_pet")
	axis(1,0.25)
	yield(wait_input(),"completed")
	check(menu.cursor==48,"joystick drift does not move the grid")
	axis(1,0.92)
	yield(wait_input(0.46),"completed")
	axis(1,0.0)
	yield(wait_input(0.14),"completed")
	check(menu.cursor in [0,6] and not db.controls.held,"vertical hold repeats to the next row then stops")
	gamepad(JOY_XBOX_Y)
	yield(wait_input(),"completed")
	check(menu.cursor>=30 and menu.cells[30]!=null and menu.cells[0]==null,"only one page of thirty icons is rendered")
	snapshot("request_tools")
	gamepad(JOY_XBOX_Y)
	gamepad(JOY_XBOX_X)
	yield(wait_input(),"completed")
	check(radio.pad_sheet==null and not radio.shuffled and ItemService.fieldkit_request()==null,"settings and draft reroll never fire behind requests")
	gamepad(JOY_XBOX_B)
	yield(wait_input(),"completed")
	check(radio.request_sheet==null and radio.open and radio.offers==cards and radio.pending==pending,"back preserves cards and entitlement")
	press(KEY_I)
	yield(wait_input(),"completed")
	menu=radio.request_sheet
	click_request(menu.cells[7])
	yield(wait_input(),"completed")
	check(menu.grid[menu.cursor]=="snakeeyes" and ItemService.fieldkit_request()==null,"mouse selects without committing")
	click_request(menu.accept)
	yield(wait_input(0.2),"completed")
	check(ItemService.fieldkit_request()==db.objects.snakeeyes,"mouse confirms one choice")
	snapshot("request_pair")
	press(KEY_E)
	press(KEY_ENTER)
	yield(wait_input(),"completed")
	check(ItemService.fieldkit_request()==db.objects.ticket,"keyboard replaces request with selected partner")
	press(KEY_Q)
	press(KEY_R)
	yield(wait_input(),"completed")
	check(menu.grid[menu.cursor]=="snakeeyes" and ItemService.fieldkit_request()==null,"keyboard undo and clear")
	TranslationServer.set_locale("en")
	gamepad(JOY_DPAD_DOWN)
	yield(wait_input(0.21),"completed")
	check(menu.lang==1 and menu.cursor==13,"keep cursor on changing device")
	snapshot("request_english")
	press(KEY_ESCAPE)
	press(KEY_ESCAPE)
	yield(wait_input(0.25),"completed")
	check(not radio.open and shop.get_focus_owner()==origin and shop.is_processing_input(),"return to original native focus")
	check(RunData.get_player_gold(0)==old_gold and Utils.fieldkit_bag(0,true).hash()==old_raw,"preview never spends materials or equips")
	check(shop.get_player_shop_items(0)==old_roll and radio.pending==pending,"no roll or draft mutation")
	click_request(radio.badge)
	yield(wait_input(0.18),"completed")
	check(radio.open and radio.page=="pick","mouse opens the single radio entry")
	press(KEY_I)
	yield(wait_input(0.21),"completed")
	check(radio.open and not radio.direct_request and radio.request_sheet!=null,"request from the radio")
	press(KEY_I)
	yield(wait_input(0.18),"completed")
	check(radio.open and radio.request_sheet==null,"request back returns to the same page")
	press(KEY_V)
	yield(wait_input(0.18),"completed")
	check(not radio.open and shop.is_processing_input(),"single entry restores shop")
	finish()


func test_request_shop():
	setup("arc",6)
	ProgressData.settings.holding_button=false
	RunData.current_wave=3
	RunData.add_gold(3200,0)
	var shop=add_scene(RunData.get_shop_scene_path())
	yield(wait_input(0.75),"completed")
	var radio=shop.get_node("FieldKitRadio")
	var shelf=shop._get_shop_items_container(0)
	var target=db.objects.yeast
	var initial=RunData.get_player_gold(0)
	var payment=0
	var attempts=0
	seed(538716)
	gamepad(9)
	yield(wait_input(0.16),"completed")
	check(radio.direct_request and radio.offers.empty(),"shop RS opens requests without drawing cards")
	check(radio.request_sheet.cursor==30 and ItemService.fieldkit_request()==null,"offer the signature item without committing")
	gamepad(JOY_XBOX_Y)
	yield(wait_input(),"completed")
	gamepad(JOY_XBOX_A)
	gamepad(JOY_XBOX_B)
	yield(wait_input(0.2),"completed")
	check(not radio.open and radio.request_sheet==null and ItemService.fieldkit_request()==target,"B closes with the choice saved")
	check(RunData.get_player_gold(0)==initial and shop._reroll_count[0]==0,"setting the request is free and never rerolls")
	var card=null
	for _attempt in 56:
		for i in 4:
			var item=shelf.get_shop_item_node(i)
			if is_instance_valid(item) and item.active and item.item_data.my_id_hash==target.my_id_hash:
				card=item
				break
		if card!=null:
			break
		payment+=shop._reroll_price[0]
		shop._get_reroll_button(0).emit_signal("pressed")
		attempts+=1
		yield(wait_input(0.07),"completed")
	check(card!=null and RunData.get_player_gold(0)==initial-payment,"native stock and reroll prices")
	if card==null:
		finish()
		return
	yield(wait_input(0.28),"completed")
	check(radio.on_shelf and "到货" in radio.badge.text and radio.request_icon.texture==target.icon,"shop notifies the player on arrival")
	Utils.focus_player_control(card._button,0)
	yield(wait_input(),"completed")
	gamepad(JOY_XBOX_X)
	yield(wait_input(0.19),"completed")
	check(card.locked,"target uses original lock action")
	snapshot("request_delivery")
	var due=card.value
	hold(JOY_XBOX_A,true)
	yield(wait_input(0.12),"completed")
	hold(JOY_XBOX_A,false)
	yield(wait_input(0.4),"completed")
	check(db.inventory(0).gear.has("yeast") and RunData.get_player_gold(0)==initial-payment-due,"buying charges once")
	check(ItemService.fieldkit_request()==null and not radio.on_shelf and radio.request_icon.texture==null,"sale ends preference and arrival notice")
	gamepad(10)
	gamepad(9)
	yield(wait_input(0.23),"completed")
	check(radio.request_sheet.accept.disabled and radio.request_sheet.cursor==0,"owned item disabled on return")
	gamepad(JOY_XBOX_A)
	check(ItemService.fieldkit_request()==null,"owned item cannot be re-requested")
	gamepad(JOY_R)
	gamepad(JOY_XBOX_A)
	gamepad(10)
	yield(wait_input(0.18),"completed")
	check(ItemService.fieldkit_request()==db.objects.martyr,"set up the second half of a combo")
	shop._get_go_button(0).emit_signal("pressed")
	yield(wait_input(3.1),"completed")
	check(RunData.current_wave==4 and ItemService.fieldkit_request()==db.objects.martyr,"pending request follows player into combat")
	print("REQUEST SHOP rolls=",attempts," spent=",payment," price=",due)
	finish()


func matches_stats(result):
	for stat in db.requests.stats:
		var id=Keys.generate_hash(stat[0])
		var actual=Utils.get_stat(id,0)
		if result[id]!=actual:
			print("REQUEST mismatch ",stat[0]," forecast=",result[id]," actual=",actual)
			return false
	return true


func test_request_preview():
	for key in db.requests.grid:
		setup("vanilla")
		RunData.current_wave=11
		set_raw("luck",43)
		set_raw("max_hp",36)
		set_raw("speed",-17)
		set_raw("engineering",9)
		set_raw("armor",12)
		set_raw("attack_speed",17)
		set_raw("range",221)
		set_raw("harvesting",41)
		set_raw("dodge",73)
		set_raw("lifesteal",4)
		var base=Utils.fieldkit_bag(0,true)
		var raw=base.hash()
		var count=RunData.get_player_items_ref(0).size()
		var other=db.requests.pairs[key]
		base.wave+=1
		var solo=Utils.fieldkit_with_item(base,db.entries[key],0)
		var first=Utils.fieldkit_resolve(solo)
		var combo=Utils.fieldkit_preview(solo,db.entries[other],0)
		check(Utils.fieldkit_bag(0,true).hash()==raw and RunData.get_player_items_ref(0).size()==count,"detached preview "+key)
		RunData.add_item(db.objects[key],0)
		RunData.current_wave+=1
		check(matches_stats(first),"16 values after first purchase "+key)
		RunData.add_item(db.objects[other],0)
		check(matches_stats(combo),"16 values after pairing "+key+" with "+other)
		if key in ["yeast","snakeeyes","lastgun"]:
			print("REQUEST COMBO ",key," + ",other," hp=",at("max_hp")," attack=",at("attack_speed")," luck=",at("luck")," damage=",at("percent_damage"))
	finish()


func test_v33seed():
	test_wild_shop()


func test_v33resume():
	test_wild_reload()


func test_quota():
	setup("arc",6)
	RunData.current_wave=9
	RunData.add_gold(6000,0)
	set_raw("range",170)
	set_raw("max_hp",61)
	set_raw("attack_speed",35)
	var carry=Utils.fieldkit_bag(0,true)
	carry.own={"yeast":true,"scrapyard":true,"bunker":true,"disco":true}
	for lanes in [0,2,6]:
		carry.lanes=lanes
		var result=Utils.fieldkit_resolve(carry)
		var cost=carry.base[Keys.stat_speed_hash]-result[Keys.stat_speed_hash]
		check(cost==(60 if lanes==6 else 55),"older runs pay only the two largest movement costs "+str(lanes))
	carry.own={"bunker":true,"scrapyard":true}
	check(Utils.fieldkit_resolve(carry)[Keys.stat_speed_hash]==carry.base[Keys.stat_speed_hash]-50,"legal pairs still pay both slowdowns")
	for key in ["spool","snakeeyes","giantstar","rollers"]:
		RunData.forced_shop_items.append([db.objects[key],9])
	check(ItemService.fieldkit_stakes.size()==20 and ItemService.fieldkit_count(0)==0,"twenty high stakes and fresh budget")
	check("精英照来" in db.objects.giantstar.get_effects_text(0),"warn of inactive multiplier with active drawback")
	check("500%" in db.objects.spool.get_effects_text(0),"spring preview uses the next combat wave")
	var shop=add_scene(RunData.get_shop_scene_path())
	yield(wait_input(0.86),"completed")
	var shelf=shop._get_shop_items_container(0)
	var third=shelf.get_shop_item_node(2)
	third.change_lock_status(true)
	check(ItemService.fieldkit_select(db.objects.martyr.my_id_hash),"can request before purchase")
	snapshot("risk_before")
	for i in 2:
		var card=shelf.get_shop_item_node(i)
		var gold=RunData.get_player_gold(0)
		var due=card.value
		check("极限" in card.item_data.get_effects_text(0) and not card._button.disabled,"risk shown before paying")
		card._button.emit_signal("pressed")
		yield(wait_input(0.27),"completed")
		check(RunData.get_player_gold(0)==gold-due and ItemService.fieldkit_count(0)==i+1,"deduct once for each slot")
	check(at("range")==20 and at("attack_speed")==450 and at("max_hp")==30,"high multiplier with range and HP costs")
	check(third.locked and third.active and third._button.disabled and third._steal_button.disabled,"locked card remains unlockable, purchase and steal blocked")
	check(ItemService.fieldkit_request()==null and not ItemService.fieldkit_select(db.objects.martyr.my_id_hash),"full drops request and rejects another one")
	var held=RunData.get_player_gold(0)
	shelf.on_shop_item_buy_button_pressed(third)
	shelf.on_shop_item_steal_button_pressed(third)
	check(held==RunData.get_player_gold(0) and third.active and not db.inventory(0).gear.has("giantstar"),"no cost, roll or depletion on stale clicks")
	snapshot("risk_full")
	press(KEY_I)
	yield(wait_input(0.23),"completed")
	var sheet=shop.get_node("FieldKitRadio").request_sheet
	sheet.select(db.requests.grid.find("martyr"))
	sheet.confirm()
	check(sheet.accept.disabled and not sheet.can_preview and not sheet.can_pair and ItemService.fieldkit_request()==null,"no fake third purchase or comparison")
	snapshot("risk_panel")
	press(KEY_ESCAPE)
	yield(wait_input(0.25),"completed")
	third.change_lock_status(false)
	var normal=shelf.get_shop_item_node(3)
	normal._button.emit_signal("pressed")
	yield(wait_input(0.26),"completed")
	check(db.inventory(0).gear.has("rollers") and ItemService.fieldkit_count(0)==2,"ordinary items still available")
	var leaks=0
	for _roll in 120:
		var args=ItemServiceGetShopItemsArgs.new([[],[],[],[]],0)
		for slot in ItemService.get_player_shop_items(15,0,args):
			if ItemService.fieldkit_stakes.has(slot[0].my_id_hash):
				leaks+=1
		if ItemService.fieldkit_stakes.has(ItemService.get_rand_item_of_tier(_roll%4,0).my_id_hash):
			leaks+=1
	check(leaks==0,"full removes all twenty from normal and fixed-tier offers")
	RunData.remove_item(db.objects.snakeeyes,0)
	shelf.reload_shop_items()
	check(not third._button.disabled and at("max_hp")==61,"removing an item frees a slot and restores HP")
	third._button.emit_signal("pressed")
	yield(wait_input(0.27),"completed")
	check(RunData.get_player_effect(Keys.extra_elite_next_wave_chance_hash,0)==100,"red giant uses native zone elite chance")
	check(ItemService.fieldkit_count(0)==2,"released slot can be filled")
	RunData.remove_item(db.objects.giantstar,0)
	check(RunData.get_player_effect(Keys.extra_elite_next_wave_chance_hash,0)==0,"elite risk removed cleanly")
	RunData.remove_item(db.objects.spool,0)
	for key in ["glass","martyr"]:
		var other=db.entries[key].conflict
		RunData.add_item(db.objects[key],0)
		check(ItemService.fieldkit_count(0)==1 and not ItemService.fieldkit_select(db.objects[other].my_id_hash),"no double HP payment or request "+key)
		check(ItemService.fieldkit_select(db.objects.ticket.my_id_hash),"second slot remains usable")
		for i in 40:
			if ItemService.get_rand_item_of_tier(3,0).my_id_hash==db.objects[other].my_id_hash:
				check(false,"no conflicting tier IV card")
		RunData.remove_item(db.objects[key],0)
		check(ItemService.fieldkit_select(db.objects[other].my_id_hash),"mutual exclusion released")
	finish()


func test_radio_entry():
	setup("arc",6)
	ProgressData.settings.holding_button=false
	RunData.current_wave=1
	RunData.add_gold(500,0)
	var shop=add_scene(RunData.get_shop_scene_path())
	yield(wait_input(0.78),"completed")
	var radio=shop.get_node("FieldKitRadio")
	var home=shop._get_shop_items_container(0).get_shop_item_node(0)._button
	Utils.focus_player_control(home,0)
	yield(wait_input(),"completed")
	var gold=RunData.get_player_gold(0)
	gamepad(JOY_DPAD_UP)
	yield(wait_input(0.18),"completed")
	check(shop.get_focus_owner()==radio.badge and not radio.open and "电台" in radio.badge.text,"D-pad up reaches visible radio")
	snapshot("radio_focus")
	gamepad(JOY_XBOX_A)
	yield(wait_input(0.18),"completed")
	check(radio.open and radio.page=="pick" and radio.pending==1,"A opens without buying or choosing")
	gamepad(JOY_XBOX_B)
	yield(wait_input(0.18),"completed")
	check(shop.get_focus_owner()==home and shop.is_processing_input() and not radio.open,"B goes directly back to product")
	axis(1,-0.95)
	axis(1,0.0)
	yield(wait_input(),"completed")
	check(shop.get_focus_owner()==radio.badge,"analog stick reaches same radio")
	gamepad(JOY_DPAD_RIGHT)
	yield(wait_input(),"completed")
	check(shop.get_focus_owner()==shop._get_reroll_button(0),"right returns to reroll")
	gamepad(JOY_DPAD_LEFT)
	gamepad(JOY_DPAD_DOWN)
	yield(wait_input(),"completed")
	check(shop.get_focus_owner()==shop._get_reroll_button(0),"left then down restores native focus")
	gamepad(8)
	var repeat=InputEventJoypadButton.new()
	repeat.button_index=8
	repeat.pressed=true
	repeat.device=6
	Input.parse_input_event(repeat)
	yield(wait_input(0.18),"completed")
	check(radio.open,"duplicate LS from second device cannot re-close")
	gamepad(JOY_XBOX_B)
	yield(wait_input(0.19),"completed")
	gamepad(10)
	yield(wait_input(0.16),"completed")
	check(radio.open and not shop.is_processing_input(),"View remains a one-press shortcut")
	gamepad(JOY_XBOX_B)
	yield(wait_input(0.13),"completed")
	check(RunData.get_player_gold(0)==gold and shop._reroll_count[0]==0 and db.inventory(0).chips.empty(),"no unintended purchase, draw or refresh")
	finish()


func test_skills():
	setup("rig",6)
	DebugService.no_enemies=true
	begin_arena(false)
	yield(wait_input(2.7),"completed")
	var a=get_tree().current_scene.get_node("FieldKitPilot0")
	var d=a.drive
	db.auto_cast=true
	yield(wait_input(0.15),"completed")
	check(a._valid() and RunData.fieldkit_locked(a.progress).size()==4 and a.totals.skills==0,"new run has no free abilities, including auto")
	check(not d.dash(Vector2.RIGHT) and not a.use_skill() and not d.rewind() and d.charges==2,"locked actions spend nothing")
	press(KEY_SPACE)
	yield(wait_input(0.15),"completed")
	check("移动" in a.feedback and not a.hud.labels[1].get_parent().visible,"locked action explains the goal without an empty tray")
	snapshot("locked")
	db.auto_cast=false
	get_tree().paused=true
	var before=a.progress.duplicate()
	yield(wait_input(0.21),"completed")
	check(a.progress.hash()==before.hash(),"paused time not banked")
	get_tree().paused=false
	Input.action_press("button_move_right")
	for i in 55:
		yield(wait_input(0.1),"completed")
		if a.learned("dash"):
			break
	Input.action_release("button_move_right")
	print("SKILLS movement=",a.progress)
	check(a.learned("dash") and d.dash(Vector2.LEFT),"real movement earns a usable dash")
	yield(wait_input(0.4),"completed")
	snapshot("one_skill")
	for i in 28:
		var foe=spawn_near(a,200,PI*i/14.0,1)
		foe.take_damage(80,TakeDamageArgs.new(0))
	yield(wait_input(0.38),"completed")
	check(a.totals.kills>=28 and a.learned("cast") and a.use_skill(),"native kill credit unlocks the role ability")
	check(not a.learned("rewind") and not d.rewind(),"history alone does not grant rewind")
	a.earn("rewind",89.75-a.progress.rewind)
	yield(wait_input(0.43),"completed")
	check(a.learned("rewind") and d.rewind(),"survival crosses the threshold with real physics ticks")
	var s=d.surge
	for i in 3:
		s.until=a.seconds-1.0
		s.charge=2
		s.collect("test_core")
		if i==0:
			check(s.active() and not d.encore.finish(),"overdrive stays available before finisher")
	check(a.learned("finish") and d.encore.finish(),"third overdrive earns the finisher")
	check(RunData.fieldkit_draw_skill(456)=="" and RunData.fieldkit_locked(a.progress).empty(),"no repeated skill rewards")
	yield(wait_input(0.3),"completed")
	snapshot("learned")
	finish()


func test_lottery():
	setup("vanilla")
	check(not RunData.get_state().has(RunData.FIELDKIT_RECORD),"untouched native save contains no progress payload")
	for first in ["anchor","rollers","deed"]:
		setup("vanilla")
		RunData.current_wave=7
		if first=="deed":
			RunData.add_weapon(db.families.deed[0],0)
		else:
			RunData.add_item(db.objects[first],0)
		var joined=RunData.get_state()
		check(joined.has(RunData.FIELDKIT_RECORD),"serialize entry before the first fight "+first)
		RunData.resume_from_state(joined)
		check(RunData.fieldkit_locked(RunData.fieldkit_skills()).size()==4,"shop reload cannot skip bounties "+first)
		joined.erase(RunData.FIELDKIT_RECORD)
		RunData.resume_from_state(joined)
		check(RunData.fieldkit_locked(RunData.fieldkit_skills()).empty(),"retain legacy skill access "+first)
	setup("arc",6)
	ProgressData.settings.holding_button=false
	var progress=RunData.fieldkit_skills(true)
	RunData.fieldkit_advance(progress,"dash",800)
	RunData.fieldkit_advance(progress,"rewind",22.5)
	var shop=add_scene(RunData.get_shop_scene_path())
	yield(wait_input(0.83),"completed")
	var radio=shop.get_node("FieldKitRadio")
	var gold=RunData.get_player_gold(0)
	gamepad(8)
	yield(wait_input(0.18),"completed")
	snapshot("pick")
	var first=radio.offers.duplicate()
	gamepad(JOY_DPAD_UP)
	yield(wait_input(0.2),"completed")
	check(radio.more and radio.menu_buttons.size()>=3,"up opens secondary options")
	snapshot("more")
	gamepad(JOY_DPAD_DOWN)
	yield(wait_input(0.18),"completed")
	check(radio.more_index==1,"controller navigates more")
	gamepad(JOY_XBOX_A)
	yield(wait_input(0.15),"completed")
	check(radio.page=="links" and not radio.more,"open link guide through simplified menu")
	gamepad(JOY_DPAD_UP)
	yield(wait_input(),"completed")
	gamepad(JOY_XBOX_A)
	yield(wait_input(0.18),"completed")
	check(radio.page=="pick" and not radio.more and radio.offers==first,"return to identical draft from guide")
	gamepad(JOY_DPAD_UP)
	yield(wait_input(),"completed")
	gamepad(JOY_XBOX_B)
	yield(wait_input(0.18),"completed")
	check(radio.open and not radio.more and radio.offers==first,"return keeps three cards")
	gamepad(JOY_XBOX_X)
	yield(wait_input(0.2),"completed")
	check(RunData.fieldkit_locked(progress).size()==3,"a reroll cannot farm skills")
	gamepad(JOY_XBOX_A)
	yield(wait_input(0.6),"completed")
	check(not radio.open and radio.pending==0 and db.inventory(0).chips.size()==1,"one input picks one card")
	check(RunData.fieldkit_locked(progress).size()==2 and progress.dash==800 and RunData.get_player_gold(0)==gold,"one free new skill only")
	snapshot("draw")
	var saved=ProgressData.saved_run_state
	check(saved.has(RunData.FIELDKIT_RECORD) and saved[RunData.FIELDKIT_RECORD].hash()==progress.hash(),"skill and card saved together")
	if saved.has(RunData.FIELDKIT_RECORD):
		var state=saved[RunData.FIELDKIT_RECORD].duplicate()
		RunData.fieldkit_draw_skill(1)
		check(state.hash()==saved[RunData.FIELDKIT_RECORD].hash(),"later rewards cannot mutate snapshot")
	finish()


func test_lottery_reload():
	var saved=ProgressData.saved_run_state
	check(saved.has(RunData.FIELDKIT_RECORD),"progress survives process restart")
	if not saved.has(RunData.FIELDKIT_RECORD):
		finish()
		return
	RunData.continue_current_run_in_shop()
	var p=RunData.fieldkit_skills()
	check(RunData.fieldkit_locked(p).size()==2 and p.dash==800 and p.rewind>=22.5,"restore earned and random abilities, including partial time")
	for key in RunData.FIELDKIT_GOALS:
		check(p[key]==saved[RunData.FIELDKIT_RECORD][key],"restore "+key)
	var start=RunData.get_state()
	RunData.fieldkit_draw_skill(4308)
	RunData.resume_from_state(start)
	check(RunData.fieldkit_locked(RunData.fieldkit_skills()).size()==2,"retry cannot keep unbanked progress")
	setup("arc",6)
	check(RunData.fieldkit_locked(RunData.fieldkit_skills(true)).size()==4,"new run starts fresh")
	finish()


func tally(key):
	return RunData.tracked_item_effects[0].get(db.objects[key].my_id_hash,0)


func has_tally(key):
	var item=RunData.get_player_item(db.objects[key].my_id_hash,0)
	var amount=tally(key)
	if item==null or amount<=0:
		return false
	var line=item._get_tracking_text(0)
	return not line.empty() and Text.get_formatted_number(amount) in line and line in item.get_effects_text(0)


func test_trinkets():
	setup("vanilla")
	DebugService.no_enemies=true
	RunData.remove_weapon(RunData.get_player_weapons_ref(0)[0],0)
	for key in ["fin","ruler","loam","wrap","lens","flint"]:
		check(db.objects[key].max_nb==1 and not db.entries[key].detail[0].empty(),"single ordinary trigger "+key)
		check(db.objects[key]._get_tracking_text(0).empty(),"no zero tally on new card "+key)
		RunData.add_item(db.objects[key],0)
	set_raw("max_hp",180)
	set_raw("hp_regeneration",0)
	set_raw("dodge",0)
	check(ItemService.fieldkit_count(0)==0,"ordinary tactical items use no stakes")
	begin_arena(false)
	yield(wait_input(2.7),"completed")
	var a=get_tree().current_scene.get_node("FieldKitPilot0")
	var p=a.pilot
	var tools=a.trinkets
	var e=a.totals.events
	check(a.drive==null and tools!=null,"original potato, without starter, modules or active skill")
	yield(wait_input(0.88),"completed")
	check(tools.peg!=null and tools.wire_until<0,"standing arms a single peg")
	var start=p.global_position
	var pin=held_foe(a,238,0,9999)
	var original=pin.current_stats.health
	Input.action_press("button_move_right")
	for _i in 60:
		yield(wait_input(0.05),"completed")
		if p.global_position.distance_to(start)>440:
			break
	Input.action_release("button_move_right")
	yield(wait_input(0.21),"completed")
	check(e.get("fin",0)==1 and pin.current_stats.health<original,"braking zaps the actual trail")
	check(e.get("ruler",0)==1 and e.get("wire_hit",0)==1,"wire detects crossing without repeated hits")
	snapshot("fin_and_peg")
	yield(wait_input(0.33),"completed")
	check(e.get("fin",0)==1 and e.get("wire_hit",0)==1,"standing still does not farm procs")
	var fruit=ItemService.get_element_safe(ItemService.consumables,"consumable_fruit")
	var box=ItemService.get_element_safe(ItemService.consumables,"consumable_item_box")
	var center=p.global_position
	for i in 5:
		a.world.spawn_consumable(box if i==0 else fruit,center+Vector2(-275,85*i-140),center)
	yield(wait_input(0.27),"completed")
	a.clocks.fruit_shot=a.seconds+8
	var former=e.get("loam",0)
	tools._fruit()
	check(e.get("loam",0)==former+3,"three fruit shots, boxes ignored")
	var left=0
	for food in a.world._consumables:
		if food.consumable_data==fruit:
			food.already_picked_up=true
		else:
			left+=1
	former=e.get("loam",0)
	tools._fruit()
	check(e.get("loam",0)==former and left==1,"picked fruit and unopened crates are not turrets")
	var blunt=TakeDamageArgs.new(0)
	blunt.dodgeable=false
	blunt.armor_applied=false
	p.take_damage(11,blunt)
	var lost=p.current_stats.health
	var foe=held_foe(a,130,PI/2,1)
	foe.take_damage(500,TakeDamageArgs.new(0))
	yield(wait_input(0.23),"completed")
	check(e.get("wrap",0)==1 and p.current_stats.health==lost+6 and tools.regain==0,"one close kill pays at most six")
	tools.wound(3)
	tools.deadline=a.seconds-0.01
	tools.kill(center+Vector2(40,0))
	check(e.get("wrap",0)==1,"expired wounds never heal")
	foe=held_foe(a,420,PI,1)
	foe.take_damage(500,TakeDamageArgs.new(0))
	yield(wait_input(0.24),"completed")
	check(e.get("lens",0)==1 and tools.lens_ready>a.seconds,"alternating real kill distances triggers one volley")
	tools.kill(center+Vector2(30,0))
	tools.kill(center+Vector2(410,0))
	check(not tools.lens_fire,"no repeat during lens cooldown")
	for i in 8:
		if tools.spark!=null:
			break
		tools.kill(pin.global_position)
	yield(wait_input(0.19),"completed")
	snapshot("flint")
	for i in 28:
		tools.kill(center)
	check(tools.ignition==0 and tools.hops<=2,"a busy chain cannot light its own next fuse")
	yield(wait_input(1.16),"completed")
	check(e.get("flint",0)==3 and tools.spark==null,"chain ends after three blasts")
	var total=0
	for key in ["fin","ruler","loam","lens","flint"]:
		check(has_tally(key),"native damage tooltip "+key)
		total+=tally(key)
	check(total==a.totals.damage and total>0,"all five direct effects credited once")
	check(has_tally("wrap") and tally("wrap")==6,"only health restored is credited")
	var target=held_foe(a,200,PI/4,1)
	var previous=tally("fin")
	a._damage(target,2500,"fin")
	check(tally("fin")==previous+1,"do not credit overkill")
	print("TRINKETS hits=",e," damage=",a.totals.damage)
	ProgressData.save_run_state()
	yield(wait_input(0.46),"completed")
	check(ProgressData.saved_run_state.has_run_state,"save the native counters")
	finish()


func test_trinkets_reload():
	if not ProgressData.saved_run_state.has_run_state:
		check(false,"missing tactical item save")
		finish()
		return
	# Resolve the saved combat end state before generating its first shop.
	RunData.resume_from_state(ProgressData.saved_run_state)
	for locale in ["zh","en"]:
		TranslationServer.set_locale(locale)
		for key in ["fin","ruler","loam","lens","flint","wrap"]:
			check(has_tally(key),"localized native counter after reload "+key+" "+locale)
	check(tally("wrap")==6,"health count survives a new process")
	TranslationServer.set_locale("zh")
	var shop=add_scene(RunData.get_shop_scene_path())
	yield(wait_input(0.84),"completed")
	for key in ["fin","ruler","loam","wrap","lens","flint"]:
		var cell=match_item(shop._get_gear_container(0),db.objects[key].my_id)
		check(cell!=null,"owned inventory icon "+key)
		if cell!=null:
			Utils.focus_player_control(cell,0)
			yield(wait_input(0.27),"completed")
			var popup=shop._get_item_popup(0)
			check(popup.visible and popup._item_data==cell.item,"native popup shows the tracked item "+key)
			var scroll=popup._panel.get_description_scroll()
			var bar=scroll.get_v_scrollbar()
			print("TALLY ",key," height=",bar.max_value," available=",bar.page," overflow=",max(0,bar.max_value-bar.page))
			check(bar.page>0 and bar.max_value<=bar.page,"full Chinese item detail without scrolling "+key)
			snapshot("tally_"+key)
	shop.queue_free()
	setup("vanilla")
	check(tally("fin")==0 and tally("wrap")==0,"new run clears totals")
	DebugService.no_enemies=true
	RunData.remove_weapon(RunData.get_player_weapons_ref(0)[0],0)
	for key in ["cell","tripod","clock","cress","gong","voucher"]:
		RunData.add_item(db.objects[key],0)
	begin_arena(false)
	yield(wait_input(2.5),"completed")
	var a=get_tree().current_scene.get_node("FieldKitPilot0")
	var target=held_foe(a,144,0,400000)
	var point=target.global_position
	a._charge("cell",505,500,2,0.90)
	a._strike("tripod","rig",1,660,1.35)
	a._counter("gong")
	a._plant(point,"cress")
	a._reap(a.growth.size()-1)
	a._drop(point,0.1,1.0,"clock")
	a._detonate(a.shells.size()-1)
	var total=0
	for key in ["cell","tripod","clock","cress","gong"]:
		check(has_tally(key),"original tactical item credits damage "+key)
		total+=tally(key)
	check(total==a.totals.damage,"all five other damage sources credited once")
	for i in 20:
		var victim=held_foe(a,245,PI*i/10,1)
		victim.take_damage(200,TakeDamageArgs.new(0))
	yield(wait_input(0.42),"completed")
	check(has_tally("voucher") and tally("voucher")==3,"native materials counter for twenty kills")
	finish()


func test_partners():
	setup("arc",6)
	DebugService.no_enemies=true
	for k in ["ram","hive","sickle","nova","deed"]:
		RunData.add_weapon(db.families[k][0],0)
	for k in ["fin","ruler","loam","wrap","lens","flint"]:
		var row=db.entries[k]
		RunData.add_item(db.objects[k],0)
		var weapon=db.families[row.partner_weapon][0]
		check(ItemService.fieldkit_companions.get(weapon.weapon_id_hash)==db.objects[k].my_id_hash and row.pair_text[0] in db.objects[k].get_effects_text(0),"clear weapon connection "+k)
	set_raw("max_hp",150)
	begin_arena()
	yield(wait_input(2.6),"completed")
	var a=get_tree().current_scene.get_node("FieldKitPilot0")
	var tools=a.trinkets
	var arm=a.drive.arsenal
	var d=a.drive
	var e=a.totals.events
	var home=a.pilot.global_position
	var foe=held_foe(a,248,PI,300000)
	var old=foe.current_stats.health
	var top=0
	for k in ["ram","hive","sickle","nova","deed","rail"]:
		top+=arm.family_tier(k)
	check(top==6 and ItemService.fieldkit_count(0)==0,"six tier I weapon interactions, no stakes")
	d.charges=0
	d.refill=0
	tools.tracks=[home+Vector2.LEFT*410,home+Vector2.LEFT*200]
	tools.distance=400
	a.held=0.9
	tools._brake(home,0)
	check(foe.current_stats.health<old and d.refill==1.0 and e.get("fin_rail",0)==1,"brake recharges once when connecting")
	check(tools.echo_at==null,"direct hits never leave a second charge")
	var previous=tally("fin")
	for expired in [true,false]:
		tools.tracks=[home+Vector2.RIGHT*410,home+Vector2.RIGHT*200]
		tools.distance=400
		tools.stop_at=a.seconds
		tools._brake(home,0)
		tools._echo()
		check(tools.echo_at==home and is_equal_approx(tools.echo_until-a.seconds,1.5) and tally("fin")==previous,"clean miss stores exactly one timed charge")
		tools.echo_check=a.seconds
		if expired:
			tools.echo_until=a.seconds
		tools._echo()
		tools._echo()
		if expired:
			check(tools.echo_at==null and tally("fin")==previous and d.refill==1.0,"expired charge cannot damage or recharge")
	check(tools.echo_at==null and e.get("fin_echo",0)==1 and tally("fin")>previous,"one late target credits the fin exactly once")
	check(e.get("fin_rail",0)==2 and d.refill==2.0,"only a hit refunds cooldown")
	tools.peg=home+Vector2.LEFT*300
	tools.wire_until=-1
	var n=arm.sentries.size()
	tools._measure(home)
	check(arm.sentries.size()==n+1 and e.get("ruler_hive",0)==1,"one turret at the peg")
	previous=tally("ruler")
	arm.step()
	check(tally("ruler")>previous,"only the extra peg turret credits its item")
	previous=tally("ruler")
	var fires=e.get("hive_fire",0)
	arm._deploy(home,1)
	arm.step()
	check(e.get("hive_fire",0)==fires+1 and tally("ruler")==previous,"ordinary hive shots never inflate item damage")
	for i in 5:
		a._plant(home+Vector2(-250,i*25),"lab")
		a.growth.back().ready=a.seconds
	tools._fruit()
	check(e.get("loam_sickle",0)==3,"sprouts share the same three shot limit")
	a.pilot.current_stats.health=90
	tools.wound(4)
	tools.kill(home+Vector2(44,0))
	tools.kill(home+Vector2(377,0))
	tools.step(home,0)
	check(e.get("wrap_ram",0)==1 and a.pilot.current_stats.health==94,"return a paid heal as a slam")
	check(e.get("lens_deed",0)==1 and e.get("lens",0)==1,"alternate distances to snipe")
	a._drop(home,3.0,1.0,"lab")
	a._drop(home,3.0,1.0,"lab")
	a._drop(home+Vector2(653,0),3.0,1.0,"lab")
	tools.spark=home
	tools.hops=3
	n=a.shells.size()
	tools._ignite()
	tools._ignite()
	check(a.shells.size()==n-1 and e.get("flint_nova",0)==1,"first hop lights just one nearby bomb")
	var w=arm.guns.values()[0].duplicate()
	w.key="hive"
	w.rank=4
	arm.guns[-1]=w
	check(arm.family_tier("hive")==4,"highest matching tier wins")
	arm.guns.erase(-1)
	yield(wait_input(0.1),"completed")
	snapshot("paired")
	print("PAIRED events=",e)
	finish()
