extends "res://lab/pad_route.gd"
# Use the opt-in preview shop as a player would: RT, two paid items,
# then a short opening with a single white weapon and no companion.
func test_pad_native():
	seed(5231)
	var hero=OS.get_environment("FIELDKIT_TEST_HERO")
	var gun=OS.get_environment("FIELDKIT_TEST_WEAPON")
	var menu=show_briefing(false)
	yield(wait_input(0.58),"completed")
	for _i in db.lane_ids.find(hero):
		yield(push(JOY_DPAD_RIGHT),"completed")
	var stock=menu.practice_stock()
	var key=stock[0]
	var mate=stock[1]
	check(menu.hero_key==hero and db.arm_ids[menu.chosen.weapon_id]==gun,"selected hero and default weapon")
	check(db.entries[key].partner_weapon==gun and db.requests.pairs[key]==mate,"matching practice pair")
	snapshot("practice_hero")
	yield(push(7,1.8),"completed")
	var shop=get_tree().current_scene
	if not shop.has_node("FieldKitRadio"):
		check(false,"RT did not reach practice shop")
		finish()
		return
	var shelf=shop._get_shop_items_container(0)
	var wallet=RunData.get_player_gold(0)
	check(wallet==330 and RunData.get_nb_pets(0)==0,"practice budget and no pet")
	snapshot("practice_shop")
	for i in 2:
		var card=shelf.get_shop_item_node(i)
		var item=db.objects[stock[i]]
		if card.item_data==null or card.item_data.my_id_hash!=item.my_id_hash:
			check(false,"matching item in slot "+str(i))
			finish()
			return
		if not yield(reach(shop,card._button,stock[i]),"completed"):
			finish()
			return
		wallet-=card.value
		yield(push(JOY_XBOX_A,0.46),"completed")
		check(RunData.get_player_gold(0)==wallet and RunData.get_nb_item(item.my_id_hash,0)==1,"paid exactly once for "+stock[i])
	if not yield(reach(shop,shop._get_go_button(0),"Go"),"completed"):
		finish()
		return
	yield(push(JOY_XBOX_A,2.9),"completed")
	var actor=get_tree().current_scene.get_node_or_null("FieldKitPilot0")
	if actor==null or not actor._valid():
		check(false,"trial enters a live wave")
		finish()
		return
	check(actor.trinkets!=null and actor.gear.has(key) and actor.gear.has(mate),"both items live")
	check(actor.drive.arsenal.family_tier(gun)==1 and ItemService.fieldkit_count(0)==0,"tier I weapon without stakes")
	Engine.time_scale=2.0
	Engine.iterations_per_second=120
	var seen=false
	var elapsed=0.0
	var events={}
	var count=0
	var partner_count=0
	var brake_until=0.0
	var echo_seen=false
	for i in 125:
		if not is_instance_valid(actor) or not actor._valid():
			break
		var t=actor.seconds
		elapsed=t
		var move=Vector2.RIGHT.rotated(int(t/2.6)*PI/2)
		var pos=actor.pilot.global_position
		var closest=actor._target(pos,900)
		var gap=pos.distance_to(closest.global_position) if closest!=null else INF
		var toward=pos.direction_to(closest.global_position) if closest!=null else move
		if hero=="rig":
			if fmod(t,5.25)<1.8:
				move=Vector2.ZERO
			elif closest!=null:
				move=toward.rotated(1.35 if gap<145 else 0.18)
		elif hero=="arc":
			# Brake near a pack, or leave a charge when turning back.
			move=toward.rotated(0.8 if gap<105 else 0.0)
			if actor.trinkets.distance>=400 and (gap<115 or fmod(t,2.6)>2.06) and brake_until<t:
				brake_until=t+0.36
			if t<brake_until:
				move=Vector2.ZERO
		elif hero=="guard":
			move=toward
		elif hero=="mark":
			if gap<110 or (actor.trinkets.lens_side<0 and gap<425):
				move=-toward.rotated(0.35)
			elif gap<175 or actor.trinkets.lens_side<0:
				move=toward.rotated(PI/2)
			else:
				move=toward
		axis(0,move.x)
		axis(1,move.y)
		events=actor.totals.events.duplicate()
		count=RunData.tracked_item_effects[0].get(db.objects[key].my_id_hash,0)
		partner_count=RunData.tracked_item_effects[0].get(db.objects[mate].my_id_hash,0)
		if not echo_seen and actor.trinkets.echo_at!=null:
			echo_seen=true
			snapshot("practice_charge")
		if not seen and (events.get(key,0)>0 or events.get(key+"_"+gun,0)>0):
			seen=true
			snapshot("practice_trigger")
		yield(wait_input(0.15),"completed")
	axis(0,0)
	axis(1,0)
	Engine.time_scale=1.0
	check(elapsed>=6,"live movement sample")
	# Natural drops, wounds and kill distances are random. Record observed
	# procs here. Fixed combat scenarios in requests.gd assert each effect.
	print("PAD ROUTE trial=",key," partner=",mate," seconds=",elapsed," events=",events.get(key,0)," linked=",events.get(key+"_"+gun,0)," tracked=",count," partner_total=",partner_count," echoes=",events.get("fin_echo",0))
	finish()
