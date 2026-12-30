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
	check(ItemService.fieldkit_catalog.size()==48,"42 rules and six pets")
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
	check(menu.cells.size()==48 and menu.grid[menu.cursor]=="yeast" and menu.kit.wave==4,"RS opens 48 requests, estimates the next wave")
	snapshot("request_yeast")
	gamepad(JOY_DPAD_LEFT)
	gamepad(JOY_DPAD_UP)
	yield(wait_input(),"completed")
	check(menu.cursor==47,"wrap by row and column")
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
	check(menu.cursor==36,"joystick drift does not move the grid")
	axis(1,0.92)
	yield(wait_input(0.46),"completed")
	axis(1,0.0)
	yield(wait_input(0.14),"completed")
	check(menu.cursor in [0,6] and not db.controls.held,"vertical hold repeats to the next row then stops")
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
	click_request(radio.request_button)
	yield(wait_input(0.21),"completed")
	check(radio.open and radio.direct_request and radio.request_sheet!=null,"click shop shortcut")
	press(KEY_I)
	yield(wait_input(0.18),"completed")
	check(not radio.open and shop.is_processing_input(),"direct shortcut returns to shop")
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
	check(radio.on_shelf and "到货" in radio.request_button.text and radio.request_icon.texture==target.icon,"shop notifies the player on arrival")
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
