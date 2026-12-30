extends "res://lab/controller.gd"
# Read the game's focus graph, then actually press each direction and check
# where focus landed. No injected gold, items, aim actions or menu callbacks.
const DIRECTIONS = [JOY_DPAD_LEFT,JOY_DPAD_UP,JOY_DPAD_RIGHT,JOY_DPAD_DOWN]
var directions=0
var accepted=0
var visited=0


func push(id,rest=0.13):
	hold(id,true)
	yield(wait_input(0.08),"completed")
	hold(id,false)
	yield(wait_input(rest),"completed")


func direction_towards(origin,goal,avoid):
	# Explicit neighbours take priority, with screen geometry for automatic ones.
	var queue=[[origin,-1]]
	var seen={origin:true}
	while not queue.empty() and seen.size()<400:
		var here=queue.pop_front()
		for side in 4:
			var node=here[0]
			var path=node.get_focus_neighbour(side)
			if path.is_empty() or not node.has_node(path):
				continue
			var next=node.get_node(path)
			if seen.has(next) or not next.is_visible_in_tree() or next.focus_mode==Control.FOCUS_NONE:
				continue
			var step=side if here[1]<0 else here[1]
			if avoid.has(step):
				continue
			if next==goal:
				return step
			queue.append([next,step])
			seen[next]=true
	var diff=goal.rect_global_position+goal.rect_size*0.5-origin.rect_global_position-origin.rect_size*0.5
	var dot=[-diff.x,-diff.y,diff.x,diff.y]
	var pick=-1
	for i in 4:
		if not avoid.has(i) and (pick<0 or dot[i]>dot[pick]):
			pick=i
	return pick


func reach(scene,target,label,count_visit=true):
	yield(wait_input(0.08),"completed")
	var used={}
	var moves=0
	for turn in 65:
		var cell=scene.get_focus_owner()
		if is_instance_valid(cell) and cell==target:
			print("PAD ROUTE ",label," via ",moves," directions")
			check(true,"natural focus on "+label)
			if count_visit:
				visited+=1
			return true
		var side=2
		if cell!=null:
			if not used.has(cell):
				used[cell]=[]
			side=direction_towards(cell,target,used[cell])
			if side<0:
				break
			used[cell].append(side)
		if moves<20:
			print("PAD STEP ",label," ",cell," -> ",side)
		moves+=1
		directions+=1
		yield(push(DIRECTIONS[side],0.08),"completed")
	check(false,"unreachable target "+label)
	snapshot("stalled")
	return false


func test_pad_native():
	seed(942)
	var hero=OS.get_environment("FIELDKIT_TEST_HERO")
	var weapon=OS.get_environment("FIELDKIT_TEST_WEAPON")
	RunData.current_zone=0
	RunData.reset()
	var bridge=Node.new()
	get_tree().root.add_child(bridge)
	get_tree().current_scene=bridge
	gamepad(10)
	get_tree().change_scene(MenuData.character_selection_scene)
	for id in ["character_fieldkit_"+hero,"weapon_fieldkit_"+weapon+"_1","difficulty"]:
		yield(wait_input(1.50),"completed")
		var scene=get_tree().current_scene
		var cell=match_item(scene,id)
		if cell==null:
			check(false,"missing "+id)
			finish()
			return
		if not yield(reach(scene,cell,id),"completed"):
			finish()
			return
		snapshot("route_"+id)
		yield(push(JOY_XBOX_A),"completed")
	yield(wait_input(2.85),"completed")
	var wave=get_tree().current_scene
	var a=wave.get_node_or_null("FieldKitPilot0")
	if a==null or a.role!=hero or not a._valid():
		check(false,"start via physical button positions")
		finish()
		return
	check(RunData.current_wave==1 and RunData.current_difficulty==0 and a.gear.empty(),"unassisted wave one")
	check(not a.learned("dash"),"fresh run must earn mobility")
	axis(0,0.9)
	for i in 65:
		if a.learned("dash"):
			break
		yield(wait_input(0.09),"completed")
	axis(0,-0.9)
	yield(push(JOY_R if db.controls.values[0]==0 else 7),"completed")
	check(a.learned("dash") and a.totals.events.get("dash",0)==1,"earn and use one dash with the original stick and binding")
	axis(0,0.0)
	yield(push(JOY_XBOX_Y),"completed")
	check(db.auto_cast,"enable auto cast with Y")
	Engine.time_scale=2.4
	Engine.iterations_per_second=120
	var cast=false
	for i in 180:
		yield(wait_input(0.28),"completed")
		if get_tree().current_scene!=wave:
			break
		if wave._upgrades_ui.visible:
			axis(0,0.0)
			axis(1,0.0)
			var rewards=wave._upgrades_ui._player_container1
			if rewards._button_pressed:
				continue
			# Moving at the wave boundary can leave focus in the native
			# stats tabs. Confirm only the actual crate or upgrade button.
			var target=rewards.get_focus_control()
			if not is_instance_valid(target) or not target.is_visible_in_tree() or target.disabled:
				continue
			var label="crate" if rewards._take_button.is_visible_in_tree() else "upgrade"
			if not yield(reach(rewards,target,label,false),"completed"):
				finish()
				return
			yield(push(JOY_XBOX_A,0.40),"completed")
			accepted+=1
		elif a._valid():
			if i%8==0:
				var angle=float(i/8)*PI/2
				axis(0,cos(angle))
				axis(1,sin(angle))
			if not cast and a.learned("finish") and a.drive.surge.active() and a.drive.encore.in_window():
				yield(push(7),"completed")
				cast=a.totals.events.get("perfect",0)>0
	Engine.time_scale=1.0
	axis(0,0.0)
	axis(1,0.0)
	yield(wait_input(1.5),"completed")
	var shop=get_tree().current_scene
	if not shop.has_node("FieldKitRadio"):
		check(false,"natural first shop")
		snapshot("stalled_shop")
		finish()
		return
	print("PAD ROUTE rewards=",accepted," perfect=",cast," gold=",RunData.get_player_gold(0))
	var radio=shop.get_node("FieldKitRadio")
	var shelf=shop._get_shop_items_container(0)
	var card=null
	var origin=shop._get_reroll_button(0)
	for i in 4:
		var slot=shelf.get_shop_item_node(i)
		if i<3 and slot.active and slot.item_data!=null and not slot._effect_button_0.visible:
			origin=slot._button
		if slot.active and slot.item_data!=null and (card==null or slot.value<card.value):
			card=slot
	if not yield(reach(shop,origin,"radio entry"),"completed"):
		finish()
		return
	var wallet=RunData.get_player_gold(0)
	yield(push(JOY_DPAD_UP),"completed")
	check(shop.get_focus_owner()==radio.badge and not radio.open,"D-pad up selects radio on a live shelf")
	snapshot("focus_radio")
	yield(push(JOY_XBOX_A,0.25),"completed")
	check(radio.open and radio.page=="pick" and radio.pending==1,"A reaches the draft without View")
	if not radio.open:
		finish()
		return
	yield(push(JOY_XBOX_B,0.24),"completed")
	check(not radio.open and shop.get_focus_owner()==origin and RunData.get_player_gold(0)==wallet,"B returns to the same shelf button without payment")
	var initial_offers=radio.offers.duplicate()
	if card==null or not yield(reach(shop,card._button,"shop item"),"completed"):
		check(false,"first live item on shelf")
		finish()
		return
	var gold=RunData.get_player_gold(0)
	var price=card.value
	var item_id=card.item_data.my_id_hash
	var wanted=db.objects[db.pets[db.lane_ids.find(hero)]]
	var inventory=RunData.get_player_items_ref(0).size()
	yield(push(9),"completed")
	if radio.request_sheet==null:
		check(false,"natural shop RS opens requests")
		finish()
		return
	var board=radio.request_sheet
	var suggested=db.entries[board.grid[board.cursor]]
	check(suggested.get("partner_weapon","")==weapon and ItemService.fieldkit_request()==null,"open on matching tactical item without a forced order")
	snapshot("weapon_hint")
	for _row in 3:
		yield(push(JOY_DPAD_DOWN),"completed")
	check(db.objects[board.grid[board.cursor]]==wanted,"directional pet selection")
	yield(push(JOY_R),"completed")
	check(db.entries[board.grid[board.cursor]].buddy==db.identities[wanted.my_id],"matching equipment shortcut")
	yield(push(JOY_L),"completed")
	yield(push(JOY_XBOX_A,0.28),"completed")
	check(ItemService.fieldkit_request()==wanted and RunData.get_player_items_ref(0).size()==inventory,"request follows pet without granting it")
	snapshot("pet_request")
	yield(push(JOY_XBOX_B,0.25),"completed")
	check(not radio.open and shop.get_focus_owner()==card._button and not card.locked,"restore natural focus after request")
	check(gold==RunData.get_player_gold(0) and radio.pending==1 and radio.offers==initial_offers,"request preserves funds and draft")
	print("PAD ROUTE requested=",wanted.my_id)
	yield(push(10),"completed")
	check(radio.open and radio.page=="pick" and radio.offers==initial_offers,"View returns to the same draft")
	yield(push(JOY_DPAD_RIGHT),"completed")
	var locked=RunData.fieldkit_locked(RunData.fieldkit_skills()).size()
	var key=radio.offers[radio.selected]
	yield(push(JOY_XBOX_A,0.45),"completed")
	check(db.inventory(0).chips==[key] and not radio.open,"one chip selected")
	check(RunData.fieldkit_locked(RunData.fieldkit_skills()).size()==max(0,locked-1),"pick grants exactly one missing skill")
	check(gold==RunData.get_player_gold(0) and shop.get_focus_owner()==card._button,"focus and funds survive radio")
	snapshot("after_draft")
	yield(push(JOY_XBOX_X),"completed")
	check(card.locked,"native lock on restored focus")
	yield(push(JOY_XBOX_X),"completed")
	check(not card.locked,"native unlock on restored focus")
	check(price<=gold and price>=0,"affordable item from real shop rolls")
	yield(push(JOY_XBOX_A,0.47),"completed")
	check(RunData.get_player_gold(0)==gold-price,"one ordinary purchase")
	var expected=null if item_id==wanted.my_id_hash else wanted
	check(ItemService.fieldkit_request()==expected,"only a matching purchase clears the order")
	print("PAD ROUTE paid=",price)
	yield(push(10),"completed")
	yield(push(JOY_XBOX_Y),"completed")
	yield(push(JOY_XBOX_X),"completed")
	yield(push(JOY_DPAD_RIGHT),"completed")
	if radio.pad_sheet==null:
		check(false,"open settings via radio")
		finish()
		return
	snapshot("settings")
	yield(push(JOY_XBOX_A),"completed")
	yield(push(JOY_XBOX_B),"completed")
	check(db.controls.values[0]==1 and not radio.open and RunData.get_player_gold(0)==gold-price,"layout change never spends materials")
	if not yield(reach(shop,shop._get_go_button(0),"Go"),"completed"):
		finish()
		return
	yield(push(JOY_XBOX_A,3.2),"completed")
	var next=get_tree().current_scene.get_node_or_null("FieldKitPilot0")
	check(ItemService.fieldkit_request()==expected,"request remains consistent across waves")
	check(visited==6 and directions>0 and next!=null and next._valid() and RunData.current_wave==2 and db.inventory(0).chips==[key],"reached wave two through controller events")
	if next!=null and next._valid():
		axis(7,0.92)
		yield(wait_input(0.12),"completed")
		axis(7,0)
		check(next.totals.events.get("dash",0)==1,"analog RT dashes on the newly selected layout")
	snapshot("route_second_wave")
	print("PAD ROUTE visited=",visited," directional inputs=",directions)
	finish()
