extends "res://lab/opening.gd"
# Show a seeded native shelf. Configure the lab's starting wave, purse, HP
# and focus, but never inject a shop offer, a purchase or a locked item.
func frames(n):
	for _i in n:
		yield(VisualServer,"frame_post_draw")
		capture()


func tap_pad(id,after):
	var event=InputEventJoypadButton.new()
	event.button_index=id
	event.device=0
	event.pressed=true
	Input.parse_input_event(event)
	yield(frames(4),"completed")
	var release=event.duplicate()
	release.pressed=false
	Input.parse_input_event(release)
	yield(frames(after-4),"completed")


func mark_step(key):
	print("ORDER ",key," first=",frame_number)


func test_orders():
	seed(944)
	setup("arc",6)
	ProgressData.settings.holding_button=false
	RunData.current_wave=3
	RunData.add_gold(130,0)
	RunData.add_stat(Keys.stat_max_hp_hash,22,0)
	var shop=add_scene(RunData.get_shop_scene_path())
	yield(get_tree().create_timer(0.87),"timeout")
	var r=shop.get_node("FieldKitRadio")
	var want=db.objects.yeast
	var wallet=RunData.get_player_gold(0)
	Utils.focus_player_control(shop._get_reroll_button(0),0)
	seed(538716)
	mark_step("open")
	yield(frames(32),"completed")
	yield(tap_pad(9,69),"completed")
	check(r.request_sheet!=null and r.request_sheet.kit.wave==4,"wave-four quote")
	mark_step("pair")
	yield(tap_pad(JOY_R,69),"completed")
	yield(tap_pad(JOY_L,21),"completed")
	mark_step("pick")
	yield(tap_pad(JOY_XBOX_A,54),"completed")
	check(ItemService.fieldkit_request()==want and wallet==RunData.get_player_gold(0),"choose at no cost")
	yield(tap_pad(JOY_XBOX_B,31),"completed")
	mark_step("roll")
	for i in 12:
		if r.on_shelf:
			break
		wallet-=shop._reroll_price[0]
		yield(tap_pad(JOY_XBOX_Y,31),"completed")
		check(RunData.get_player_gold(0)==wallet,"pay normal reroll price")
	if not r.on_shelf:
		check(false,"normal reroll reached target")
		finish()
		return
	var shelf=shop._get_shop_items_container(0)
	var card=null
	for i in 4:
		var offer=shelf.get_shop_item_node(i)
		if offer.active and offer.item_data.my_id_hash==want.my_id_hash:
			card=offer
			break
	if card==null:
		check(false,"live product")
		finish()
		return
	mark_step("lock")
	Utils.focus_player_control(card._button,0)
	yield(frames(28),"completed")
	yield(tap_pad(JOY_XBOX_X,37),"completed")
	check(card.locked,"lock requested item")
	var due=RunData.get_player_gold(0)-card.value
	mark_step("pay")
	yield(tap_pad(JOY_XBOX_A,56),"completed")
	check(due==RunData.get_player_gold(0) and ItemService.fieldkit_request()==null and db.inventory(0).gear.has("yeast"),"purchase and clear")
	yield(tap_pad(9,53),"completed")
	check(r.request_sheet!=null and r.request_sheet.accept.disabled,"cannot duplicate")
	finish()
