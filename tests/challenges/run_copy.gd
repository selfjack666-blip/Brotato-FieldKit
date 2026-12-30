extends "res://lab/controller.gd"
# Feed no run data through the controller. The native game must restore
# the supplied copy on its own before the request UI is allowed to open.
func signatures(items):
	var result=[]
	for item in items:
		result.append(item.my_id+"#"+str(int(item.tier)))
	result.sort()
	return result


func shelf_signatures(store):
	var items=[]
	for slot in store.get_player_shop_items(0):
		if not slot.empty() and slot[0]!=null:
			items.append(slot[0])
	return signatures(items)


func test_requests():
	var f=File.new()
	if f.open("user://expected.json",File.READ)!=OK or not ProgressData.saved_run_state.has_run_state:
		check(false,"run copy not loaded")
		finish()
		return
	var expected=parse_json(f.get_as_text())
	f.close()
	# Missing zones fall back to the first zone in the native service.
	var zone=ZoneService.get_zone_data(int(expected.zone))
	if zone==null or zone.my_id!=expected.zone:
		check(false,"zone unavailable in isolated project")
		finish()
		return
	RunData.continue_current_run_in_shop()
	var shop=add_scene(RunData.get_shop_scene_path())
	yield(wait_input(1.2),"completed")
	check(RunData.current_wave==expected.wave and RunData.current_zone==expected.zone,"same wave and zone")
	check(RunData.current_difficulty==expected.danger and not RunData.is_coop_run,"same difficulty and mode")
	check(RunData.get_player_gold(0)==expected.gold,"same materials")
	check(signatures(RunData.get_player_items_ref(0))==expected.items,"same items and character")
	check(signatures(RunData.get_player_weapons_ref(0))==expected.weapons,"same weapons and tiers")
	check(shelf_signatures(shop)==expected.stock,"same shop stock")
	var radio=shop.get_node_or_null("FieldKitRadio")
	if radio==null or failures:
		check(radio!=null,"shop extension")
		finish()
		return
	check(ItemService.fieldkit_count(0)==expected.stakes,"count all original high-stakes items")
	if expected.stakes>=2:
		var blocked=0
		for id in ItemService.fieldkit_stakes:
			if ItemService.fieldkit_full(id,0) and not ItemService.fieldkit_select(id):
				blocked+=1
		check(blocked==20,"full or over-cap save rejects all high-stakes requests")
	if expected.legacy and expected.wave>1 and RunData.fieldkit_participates():
		check(RunData.fieldkit_locked(RunData.fieldkit_skills()).empty(),"legacy participant keeps all four skills")
	check(ItemService.fieldkit_request()==null,"no inherited request")
	gamepad(9)
	yield(wait_input(0.25),"completed")
	check(radio.open and radio.direct_request and radio.request_sheet!=null,"shop shortcut after migration")
	if radio.request_sheet!=null:
		for key in db.requests.grid:
			var is_owned=RunData.get_nb_item(db.objects[key].my_id_hash,0)>0
			if radio.request_sheet.owned.has(key)!=is_owned:
				check(false,"inventory matches request exclusions")
				break
	gamepad(JOY_XBOX_B)
	yield(wait_input(0.23),"completed")
	check(not radio.open and shop.is_processing_input(),"restore input after request preview")
	check(RunData.get_player_gold(0)==expected.gold and shelf_signatures(shop)==expected.stock,"unchanged wallet and shelf")
	shop._get_go_button(0).emit_signal("pressed")
	yield(wait_input(3.3),"completed")
	var pilot=get_tree().current_scene.get_node_or_null("FieldKitPilot0")
	check(RunData.current_wave==expected.wave+1 and RunData.wave_in_progress,"advance to the next wave")
	check(ZoneService.current_zone.my_id==expected.zone,"actual gameplay loaded the saved zone")
	check(pilot!=null and pilot._valid(),"live pilot after migration")
	check(signatures(RunData.get_player_weapons_ref(0))==expected.weapons and signatures(RunData.get_player_items_ref(0))==expected.items,"loadout survives the wave transition")
	finish()
