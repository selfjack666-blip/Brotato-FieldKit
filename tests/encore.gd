extends "res://lab/drive.gd"
# Use real physics, hitboxes and input events in the isolated editor only.

func test_v30seed():
	test_v3seed()


func test_v30resume():
	test_v3resume()


func test_tune():
	seed(4704)
	setup("rig",6)
	RunData.current_wave=8
	# This setup also runs under the archived 3.1 ZIP, which predates
	# bounties. Only a 3.4 writer can save a partial finisher goal.
	if mode=="tune":
		RunData.fieldkit_advance(RunData.fieldkit_skills(true),"finish",2)
	RunData.add_gold(500,0)
	RunData.add_item(db.module_for_pick("static",1),0)
	RunData.add_item(db.module_for_pick("dew",2),0)
	var shop=add_scene(RunData.get_shop_scene_path())
	yield(get_tree().create_timer(0.65),"timeout")
	var r=shop.get_node("FieldKitRadio")
	var cash=RunData.get_player_gold(0)
	var before=at("speed")
	var rolls=shop._reroll_count[0]
	press(KEY_V)
	yield(get_tree().create_timer(0.18),"timeout")
	var cards=r.offers.duplicate()
	check(cards.size()==3 and r.pending==1 and r.bag.pinned.empty(),"shop offers all three choices before tuning")
	press(KEY_TAB)
	press(KEY_6)
	yield(get_tree().create_timer(0.15),"timeout")
	check(r.page=="book" and r.tune_button.disabled and not db.tune(0,"fuse"),"cannot tune an unowned channel")
	press(KEY_2)
	press(KEY_T)
	yield(get_tree().create_timer(0.18),"timeout")
	check(r.bag.pinned=="rig" and not r.tune_button.disabled,"hero available even without its own module")
	press(KEY_1)
	press(KEY_T)
	yield(get_tree().create_timer(0.2),"timeout")
	check(r.bag.pinned=="arc" and r.tune_button.text.find("取消")>=0,"keyboard pins a side discipline")
	snapshot("pinned")
	gamepad(JOY_XBOX_A)
	yield(get_tree().create_timer(0.17),"timeout")
	check(r.bag.pinned.empty() and r.page=="book","A unpins in book without selecting a module")
	r.tune_button.emit_signal("pressed")
	yield(get_tree().create_timer(0.12),"timeout")
	check(r.bag.pinned=="arc" and db.inventory(0).chips==["static","dew"],"mouse pin does not reorder cards")
	check(at("speed")==before and shop._reroll_count[0]==rolls and RunData.get_player_gold(0)==cash,"no double stats, charge or reroll")
	for key in ["static","dew"]:
		check(db.objects[key].effects[0].custom_key.empty(),"catalog remains inert "+key)
	check(r.pending==1 and not r.shuffled and r.offers==cards,"draft remains intact")
	press(KEY_TAB)
	yield(get_tree().create_timer(0.18),"timeout")
	snapshot("pinned_draft")
	check(db.entries[cards[0]].lane=="rig","next pick is off the pinned channel")
	press(KEY_1)
	yield(get_tree().create_timer(0.36),"timeout")
	check(not r.open and r.bag.chips==["static","dew",cards[0]] and r.bag.pinned=="arc","other pick does not displace the pinned form")
	var carrier=RunData.get_player_item(db.objects[cards[0]].my_id_hash,0)
	check(db.pick_tag(carrier)[1]=="arc","new item carries the channel through mutation or removal")
	snapshot("pinned_receipt")
	# Native item mutation can move a description into the removed array.
	var module=RunData.get_player_item(db.objects["static"].my_id_hash,0)
	var upgraded=RunData.mutate_item(module,0)
	if upgraded==null:
		RunData.remove_item(module,0,false,false)
		RunData.add_item(module,0)
	check(db.inventory(0).pinned=="arc" and db.inventory(0).chips[0]=="static","mutation or native reordering preserves tuning")
	shop.on_paused()
	yield(get_tree().create_timer(0.42),"timeout")
	check(ProgressData.saved_run_state.has_run_state,"tuned native save")
	finish()


func test_tune_again():
	if not ProgressData.saved_run_state.has_run_state:
		check(false,"no tuning fixture")
		finish()
		return
	RunData.continue_current_run_in_shop()
	var shop=add_scene(RunData.get_shop_scene_path())
	yield(get_tree().create_timer(0.75),"timeout")
	var r=shop.get_node("FieldKitRadio")
	check(r.bag.pinned=="arc" and r.bag.role=="rig" and db.entries[r.bag.chips.back()].lane=="rig","pin survives a full restart independent of latest card")
	TranslationServer.set_locale("en")
	gamepad(10)
	yield(get_tree().create_timer(0.14),"timeout")
	r.set_lane(0)
	yield(get_tree().create_timer(0.16),"timeout")
	check(r.page=="book" and "Unpin" in r.tune_button.text,"saved selection shown in English")
	snapshot("english_pin")
	gamepad(JOY_XBOX_A)
	yield(get_tree().create_timer(0.09),"timeout")
	check(r.bag.pinned.empty() and r.pending==0,"unpin after load")
	r.set_lane(2)
	gamepad(JOY_XBOX_A)
	yield(get_tree().create_timer(0.23),"timeout")
	check(r.bag.pinned=="bloom","controller retunes an existing save")
	gamepad(JOY_XBOX_B)
	yield(get_tree().create_timer(0.15),"timeout")
	check(not r.open and shop.is_processing_input(),"native shop control restored")
	shop._get_go_button(0).emit_signal("pressed")
	yield(get_tree().create_timer(2.0),"timeout")
	var a=get_tree().current_scene.get_node("FieldKitPilot0")
	if mode=="v31resume":
		check(RunData.fieldkit_locked(a.progress).empty(),"3.1 participant keeps all four skills")
	else:
		check(a.progress.finish>=2,"pinning and reloading preserve finisher progress")
	check(a.skill=="rig" and a.form=="bloom" and a.drive.surge.lane=="bloom" and not a.abilities.bloom,"changing burst leaves skill and passive untouched")
	var s=a.drive.surge
	for _i in 3:
		s.collect("core")
	press(KEY_R)
	yield(get_tree().create_timer(0.18),"timeout")
	check(a.totals.events.get("finish_bloom",0)==1 and a.totals.events.get("finish_rig",0)==0,"pinned finisher executes in the next fight")
	snapshot("retuned")
	finish()


func test_circuit():
	seed(4703)
	setup("arc",6)
	RunData.current_wave=4
	RunData.add_stat(Keys.stat_max_hp_hash,320,0)
	begin_arena()
	yield(get_tree().create_timer(1.32),"timeout")
	var a=get_tree().current_scene.get_node("FieldKitPilot0")
	var d=a.drive
	var f=d.encore
	var p=a.pilot
	var start=p.global_position
	var e=a.totals.events
	prime_form(a,"arc")
	check(not f._closes([start,start+Vector2(180,0),start+Vector2(340,0),start]), "no flat dash exploit")
	check(not f._closes([start,start+Vector2(60,0),start+Vector2(60,80),start+Vector2(0,80),start]), "small circles cannot lock")
	var path=[start]
	for dir in [Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT,Vector2.UP]:
		steer(dir)
		var from=p.global_position
		while (p.global_position-from).dot(dir)<350 and s_left(a)>0.16:
			yield(get_tree(),"physics_frame")
		path.append(p.global_position)
	steer(Vector2.ZERO)
	yield(get_tree().create_timer(0.09),"timeout")
	print("RADIO CIRCUIT positions=",path," samples=",f.trail.size()," time_left=",s_left(a))
	check(f.looped and f.trail.size()<=f.TRAIL_LIMIT and e.get("circuit",0)==1,"running around closes one circuit")
	if f.trail.empty():
		finish()
		return
	var point=(path[0]+path[2])*0.5
	var victim=held_foe(a,280,0.71,60000)
	victim.global_position=point
	check(not f._touches(f.trail,point),"center outside ordinary wire damage")
	var hp=victim.current_stats.health
	var out=held_foe(a,550,PI,60000)
	var safe=out.current_stats.health
	snapshot("loop")
	var expected=int(round(a._power("arc")*3.0*f.multiplier()))
	check(f.finish() and e.get("circuit_finish",0)==1 and e.get("circuit_hit",0)>=1,"closed circuit hits interior")
	check(hp-victim.current_stats.health==expected and out.current_stats.health==safe,"single enhanced hit inside, no damage outside")
	yield(get_tree().create_timer(0.19),"timeout")
	snapshot("live")
	yield(get_tree().create_timer(1.35),"timeout")
	check(e.get("wire_pulse",0)==3 and f.fields.empty() and not f.looped,"loop is wave-local and expires")
	prime_form(a,"arc")
	for j in 150:
		f._trace(start+Vector2(4*j,0),true)
	check(f.trail.size()==f.TRAIL_LIMIT and f.trail[0].distance_to(p.global_position)<2 and not f.looped,"simplification retains socket and cap")
	check(f.finish() and not f.looped,"spend the open wire before starting another burst")
	yield(get_tree().create_timer(1.38),"timeout")
	# Reproduce a wall-side path recorded during the opening of drive_tour.
	# It crosses the outgoing wire far from the bolt. The approach must not
	# become part of the polygon or gain an imaginary diagonal hit.
	var socket=p.global_position
	var corner=socket+Vector2(300,0)
	prime_form(a,"arc")
	for offset in [Vector2(660,0),Vector2(660,360),Vector2(300,360),Vector2(300,45)]:
		f._trace(socket+offset,true)
	check(not f.looped,"near miss far from the original bolt")
	f._trace(socket+Vector2(300,-80),true)
	# The near-miss sample on the final edge is collinear. Check the area,
	# not a vertex count, to include both dense and simplified paths.
	var area = 0.0
	for i in range(2,f.ring.size()):
		area += (f.ring[i-1]-corner).cross(f.ring[i]-corner)*0.5
	print("RADIO CROSS size=",f.ring.size()," area=",area," crossed=",e.get("crossed_wire",0))
	check(f.looped and abs(abs(area)-360.0*360.0)<1.0 and f.ring[0].distance_to(corner)<1 and e.get("crossed_wire",0)>0,"cross the wire to lock a real loop")
	var interior=corner+Vector2(180,180)
	var exterior=socket+Vector2(100,180)
	check(Geometry.is_point_in_polygon(interior,f.ring) and not Geometry.is_point_in_polygon(exterior,f.ring),"exclude approach from circuit interior")
	victim.global_position=interior
	out.global_position=exterior
	hp=victim.current_stats.health
	safe=out.current_stats.health
	check(f.finish() and victim.current_stats.health<hp and out.current_stats.health==safe,"no phantom diagonal across the lead")
	check(f.fields.back().path.front()==socket and f.fields.back().path.back().distance_to(corner)<1 and f.fields.back().fill,"lead stays live and the ring can be drawn")
	yield(get_tree().create_timer(0.17),"timeout")
	snapshot("crossing")
	prime_form(a,"arc")
	for offset in [Vector2(400,0),Vector2(400,65),Vector2(340,65),Vector2(340,-100)]:
		f._trace(socket+offset,true)
	check(not f.looped and f.ring.empty(),"tiny crossings cannot earn a circuit")
	finish()


func s_left(a):
	return a.drive.surge.until-a.seconds


func prime_form(a, lane):
	var s = a.drive.surge
	# Combat may already have triggered a burst. Begin this controlled
	# setup outside it, or the intentional lockout will ignore our core.
	s.until=-1.0
	a.form = lane
	s.configure(a,a.drive)
	s.gems.clear()
	s.prime = false
	s.charge = 2
	s.collect("core")
	check(s.active() and s.lane==lane and s.charge==0,"armed "+lane)


func held_foe(a, radius, angle, hp):
	var unit = spawn_near(a,radius,angle,hp)
	unit._can_move = false
	unit.stats = unit.stats.duplicate()
	unit.stats.knockback_resistance = 1.0
	return unit


func test_encore():
	seed(4701)
	setup("arc",6)
	RunData.add_stat(Keys.stat_max_hp_hash,200,0)
	begin_arena()
	yield(get_tree().create_timer(1.5),"timeout")
	var a = get_tree().current_scene.get_node("FieldKitPilot0")
	var d = a.drive
	var s = d.surge
	var f = d.encore
	var events = a.totals.events
	check(not f.finish() and s.charge==2 and not a.hud.finish_tag.visible,"R harmless before overdrive")
	var start = a.pilot.global_position
	var enemy = held_foe(a,160,0,50000)
	check(d.dash(Vector2.RIGHT),"dash to charge")
	yield(get_tree().create_timer(0.29),"timeout")
	check(s.active() and a.hud.finish_tag.visible and a.hud.finish_key.text.begins_with("R"),"first dash arms R")
	check(f.multiplier()>1.88 and not f.in_window(),"opening scale")
	steer(Vector2.DOWN)
	yield(get_tree().create_timer(0.8),"timeout")
	steer(Vector2.LEFT)
	yield(get_tree().create_timer(0.83),"timeout")
	steer(Vector2.ZERO)
	check(f.trail.size()>6 and f.trail.size()<=f.TRAIL_LIMIT,"bounded real path")
	snapshot("trace")
	var before = a.seconds
	get_tree().paused = true
	press(KEY_R)
	yield(get_tree().create_timer(0.19,true),"timeout")
	check(a.seconds==before and s.active() and not events.has("finish"),"no spending in pause")
	get_tree().paused = false
	while s.active() and not f.in_window():
		yield(get_tree(),"physics_frame")
	yield(get_tree().create_timer(0.16),"timeout")
	check(f.in_window() and f.heard and a.hud.finish_hint.text.find("完美")>=0,"gold ring and live prompt")
	check(d.impact_sound.stream==db.sounds.window,"audible perfect timing")
	snapshot("gold")
	d.charges=0
	d.refill=0.1
	var lockout = s.next_drop
	var hp = enemy.current_stats.health
	press(KEY_R)
	yield(get_tree().create_timer(0.16),"timeout")
	check(events.get("finish",0)==1 and events.get("perfect",0)==1 and not s.active(),"perfect finish spends exactly once")
	check(s.charge==1 and d.charges==1 and s.next_drop==lockout,"one free core and dash, no free drops")
	check(d.impact_sound.stream==db.sounds.finish and not a.hud.finish_tag.visible,"sound and HUD switch")
	check(not f.finish() and events.get("finish",0)==1,"no double spending")
	check(f.trail.empty() and f.fields.size()==1 and events.get("wire_hit",0)>0 and enemy.current_stats.health<hp,"back end of trail deals damage")
	check(f._touches([start,start+Vector2(300,0)],start+Vector2(141,116)) and not f._touches([start,start+Vector2(300,0)],start+Vector2(141,125)),"wire thickness")
	snapshot("replay")
	yield(get_tree().create_timer(1.27),"timeout")
	check(f.fields.empty() and events.get("wire_pulse",0)==3,"three wire pulses expire")
	TranslationServer.set_locale("en")
	var edge = held_foe(a,611,PI/2.0,60000)
	check(edge.global_position.distance_to(a.pilot.global_position)>600,"target near the edge of shared sentry range")
	prime_form(a,"rig")
	gamepad(JOY_XBOX_Y)
	yield(get_tree().create_timer(0.21),"timeout")
	check(a.hud.finish_key.text.begins_with("RS") and db.pad,"live right stick hint")
	check(a.hud.labels[0].get_font("font").get_string_size(a.hud.labels[0].text).x<=a.hud.labels[0].rect_size.x,"English HUD rebuilt without clipping")
	snapshot("rig_pad")
	gamepad(9)
	yield(get_tree().create_timer(0.12),"timeout")
	check(events.get("finish_rig",0)==1 and s.charge==0 and events.get("perfect",0)==1,"early stick click spends with no refund")
	check(d.arsenal.sentries.size()==3 and d.arsenal.sentries[0].multiplier>1.85 and events.get("hive_fire",0)>0,"three powered sentries")
	snapshot("crossfire")
	db.auto_cast = false
	yield(get_tree().create_timer(1.15),"timeout")
	check(d.arsenal.sentries.empty() and events.get("hive_fire",0)==9,"three sentries spent all nine shots")
	prime_form(a,"arc")
	var prior = events.get("finish",0)
	yield(get_tree().create_timer(5.15),"timeout")
	press(KEY_R)
	yield(get_tree().create_timer(0.12),"timeout")
	check(events.get("finish",0)==prior and not s.active() and f.trail.empty() and not a.hud.finish_tag.visible,"natural end cannot be spent")
	print("RADIO ENCORE ",events)
	finish()


func test_finishers():
	seed(4702)
	setup("arc",6)
	RunData.current_wave=6
	RunData.add_stat(Keys.stat_max_hp_hash,200,0)
	begin_arena()
	yield(get_tree().create_timer(1.45),"timeout")
	var a = get_tree().current_scene.get_node("FieldKitPilot0")
	var d = a.drive
	var f = d.encore
	var p = a.pilot
	var events = a.totals.events
	var start = p.global_position
	var strong = held_foe(a,215,0,70000)
	var near = held_foe(a,117,PI,30000)
	p.current_stats.health -= 30
	var old_hp = p.current_stats.health
	prime_form(a,"bloom")
	var former = strong.current_stats.health
	check(f.finish() and p.current_stats.health==old_hp+2 and strong.current_stats.health<former,"garden first heal and hit")
	yield(get_tree().create_timer(0.17),"timeout")
	snapshot("garden")
	p.global_position=start+Vector2(0,350)
	yield(get_tree().create_timer(0.96),"timeout")
	check(events.get("garden_pulse",0)==1,"leaving the garden suspends healing")
	p.global_position=start
	yield(get_tree().create_timer(1.98),"timeout")
	check(events.get("garden_pulse",0)==3 and f.fields.empty(),"reenter and garden fades")
	var bullet = load("res://projectiles/bullet_enemy/enemy_projectile.tscn")
	for i in 8:
		var shot = a.world.get_node_from_pool(bullet.get_instance_id(),a.world._enemy_projectiles)
		if shot == null:
			shot = bullet.instance()
			shot.set_meta("pool_id",bullet.get_instance_id())
			a.world.add_enemy_projectile(shot)
		else:
			shot.shoot()
		shot.global_position = start + Vector2.RIGHT.rotated(i*0.78)*300
		shot.velocity = Vector2.RIGHT*0.1
	prime_form(a,"guard")
	var guard_started = a.seconds
	var guard_hp = p.current_stats.health
	var guard_end = []
	check(abs(p._invincibility_timer.time_left-1.5)<0.02,"Bulwark starts with 1.5 seconds of protection")
	check(f.finish() and abs(p._invincibility_timer.time_left-1.5)<0.02,"immediate Reprisal cannot shorten the existing shield")
	# An ordinary hit can restart this same native timer. Observe its first
	# expiry, even if the player is hit again while the screenshot is taken.
	p._invincibility_timer.connect("timeout",self,"record_iframe_end",[guard_end,a],CONNECT_ONESHOT)
	check(events.get("return_shot",0)==6 and events.get("return_fire",0)==6,"six native counter shots, not eight")
	yield(get_tree().create_timer(0.18),"timeout")
	check(guard_end.empty() and p._invincibility_timer.time_left>0.8 and p.current_stats.health==guard_hp,"shield stays up during counter shots")
	snapshot("reprisal")
	yield(get_tree().create_timer(1.45),"timeout")
	print("RADIO REPRISAL start=",guard_started," expired=",guard_end," timer=",p._invincibility_timer.time_left," hp=",guard_hp,"->",p.current_stats.health)
	check(guard_end.size()==1 and abs(guard_end[0]-guard_started-1.5)<0.10 and a.seconds>d.shield_end,"early Reprisal keeps the original shield expiry")
	prime_form(a,"guard")
	yield(get_tree().create_timer(0.55),"timeout")
	guard_started = a.seconds
	guard_end = []
	check(p._invincibility_timer.time_left<1.1 and f.finish() and abs(p._invincibility_timer.time_left-1.2)<0.02,"later Reprisal extends the remaining shield")
	p._invincibility_timer.connect("timeout",self,"record_iframe_end",[guard_end,a],CONNECT_ONESHOT)
	yield(get_tree().create_timer(1.42),"timeout")
	print("RADIO LATE REPRISAL start=",guard_started," expired=",guard_end)
	check(guard_end.size()==1 and abs(guard_end[0]-guard_started-1.2)<0.10 and a.seconds>d.shield_end,"late Reprisal lasts 1.2 seconds")
	prime_form(a,"mark")
	former = strong.current_stats.health
	var near_hp = near.current_stats.health
	check(f.finish() and strong.current_stats.health<former and near.current_stats.health==near_hp,"Most Wanted picks highest HP before distance")
	yield(get_tree().create_timer(0.25),"timeout")
	snapshot("wanted")
	yield(get_tree().create_timer(0.47),"timeout")
	check(events.get("wanted_shot",0)==3 and not events.has("wanted_pay"),"three shots, no payout for mere damage")
	# Arrange a first-shot kill. Even when all three enemies die the same
	# cast cannot pay the five-material bonus more than once.
	for foe in a.spawner.get_all_enemies():
		if a._alive(foe):
			foe.current_stats.health=1
	var paid = a.totals.materials
	prime_form(a,"mark")
	check(f.finish() and a.totals.materials==paid+5,"finish pays on kill")
	yield(get_tree().create_timer(0.62),"timeout")
	check(events.get("wanted_pay",0)==1,"one bounty per volley")
	var target = held_foe(a,360,0.38,90000)
	prime_form(a,"fuse")
	check(f.finish() and a.shells.size()==6 and events.get("implosion",0)==6,"six timed charges")
	check(a.shells.back().pos.distance_to(target.global_position)<1 and a.shells.front().time<a.shells.back().time,"blast converges on strongest")
	yield(get_tree().create_timer(0.17),"timeout")
	snapshot("implosion")
	yield(get_tree().create_timer(0.92),"timeout")
	check(a.shells.empty() and events.get("detonation",0)>=6,"cluster resolves")
	for _i in 32:
		a._drop(start,4.0,0.1,"test",true)
	prime_form(a,"fuse")
	var pops = events.get("detonation",0)
	check(f.finish() and a.shells.size()==32 and events.get("implosion",0)==12,"full red mine queue remains bounded")
	check(events.get("detonation",0)==pops+6,"only six oldest mines detonate to make room")
	prime_form(a,"bloom")
	a._settle()
	check(not f.finish() and not a.bursts.visible and not a.hud.visible,"wave end freezes all fields and input")
	print("RADIO FINALE ",events)
	finish()


func cue_duet(a,lane,pet_key):
	prime_form(a,lane)
	var d = a.drive
	var events = a.totals.events
	var before = events.get("assist",0)
	var number = events.get("assist_"+pet_key,0)
	d.surge.until = a.seconds+0.95
	check(d.encore.partner==pet_key and d.encore.in_window(),"paired "+lane)
	press(KEY_R)
	yield(get_tree().create_timer(0.08),"timeout")
	check(events.get("assist",0)==before+1 and events.get("assist_"+pet_key,0)==number+1,"one matching pet "+pet_key)
	check(not d.encore.finish() and d.surge.charge==1 and events.get("assist",0)==before+1,"no second assist or core "+lane)


func test_assists():
	seed(4821)
	setup("arc",6)
	RunData.add_stat(Keys.stat_max_hp_hash,400,0)
	for key in db.pets:
		RunData.add_item(db.objects[key],0)
	begin_arena()
	yield(get_tree().create_timer(2.45),"timeout")
	var a = get_tree().current_scene.get_node("FieldKitPilot0")
	var d = a.drive
	var p = a.pilot
	var origin = p.global_position
	var pets = {}
	var events = a.totals.events
	for pet in a.spawner.pets:
		print("RADIO MATCH ",pet.name," supports_assist=",pet.has_method("fieldkit_assist"))
		if pet.has_method("fieldkit_assist"):
			pets[pet.species] = pet
			pet.timer = 30.0
	check(pets.size()==6,"all matching pets loaded")
	if pets.size()!=6:
		finish()
		return
	check(not pets.volt.fieldkit_assist(a,"maw",origin) and not pets.volt.fieldkit_assist(self,"volt",origin),"species and owner checks")
	for i in 8:
		held_foe(a,318,TAU*i/8.0,75000+i*1000)
	prime_form(a,"arc")
	check(d.encore.finish() and not events.has("assist"),"no pet response to an early cast")
	pets.volt.travel = 211
	yield(cue_duet(a,"arc","volt"),"completed")
	check(events.get("assist_zap",0)==6 and pets.volt.travel==211,"six hits without spending passive charge")
	yield(get_tree().create_timer(0.15),"timeout")
	snapshot("vulture")
	yield(cue_duet(a,"rig","aegis"),"completed")
	var bullet = load("res://projectiles/bullet_enemy/enemy_projectile.tscn")
	for i in 5:
		var shot = a.world.get_node_from_pool(bullet.get_instance_id(),a.world._enemy_projectiles)
		if shot==null:
			shot = bullet.instance()
			shot.set_meta("pool_id",bullet.get_instance_id())
			a.world.add_enemy_projectile(shot)
		else:
			shot.shoot()
		shot.global_position = origin + Vector2.RIGHT.rotated(i*1.1)*275
		shot.velocity = Vector2.RIGHT*0.1
	yield(get_tree().create_timer(0.50),"timeout")
	check(events.get("assist_block",0)==3 and pets.aegis.blocks_left==0,"block three out of five real projectiles beyond normal reach")
	yield(cue_duet(a,"bloom","tuber"),"completed")
	check(a.growth.size()==2 and a.growth[0].ready<=a.seconds and a.growth[1].ready<=a.seconds,"two immediately harvestable sprouts")
	yield(get_tree().create_timer(0.2),"timeout")
	snapshot("twins")
	if not a.growth.empty():
		p.global_position = a.growth[0].pos
		yield(get_tree().create_timer(0.16),"timeout")
	check(events.get("harvest",0)==1,"walk to harvest one ripe sprout")
	p.global_position = origin
	yield(cue_duet(a,"guard","maw"),"completed")
	yield(get_tree().create_timer(0.67),"timeout")
	check(events.get("assist_slam",0)==1 and not pets.maw.heavy_bite,"one heavy landing")
	for i in 12:
		a.world.spawn_gold(1,origin+Vector2.RIGHT.rotated(TAU*i/12.0)*950,0)
	# New materials are added to the game tree on the next frame.
	yield(get_tree().create_timer(0.15),"timeout")
	pets.magnet.supplies = 5
	var prior = events.get("magnet_charge",0)
	yield(cue_duet(a,"mark","magnet"),"completed")
	check(events.get("assist_pull",0)==9 and pets.magnet.supplies==2 and events.get("magnet_charge",0)==prior+2,"pull nine distant drops and resolve both charge thresholds")
	var biggest = held_foe(a,294,0,96000)
	var focus = biggest.global_position
	yield(cue_duet(a,"fuse","blister"),"completed")
	check(pets.blister.blast_center.distance_to(focus)<1 and a.shells.size()==6,"aftershock follows the marked blast, no extra bomb slot")
	yield(get_tree().create_timer(0.18),"timeout")
	snapshot("blowfuse")
	get_tree().paused = true
	yield(get_tree().create_timer(1.1,true),"timeout")
	check(not events.has("assist_blast"),"pause freezes aftershock")
	get_tree().paused = false
	yield(get_tree().create_timer(1.26),"timeout")
	check(events.get("assist_blast",0)==1 and pets.blister.blast_at<0,"one delayed pet explosion")
	check(events.get("assist",0)==6 and events.get("perfect",0)==6 and events.get("finish",0)==7,"one assist per gold finisher across all builds")
	prime_form(a,"rig")
	d.surge.until = a.seconds+1.0
	yield(get_tree().create_timer(0.14),"timeout")
	check(a.hud.finish_hint.text.find(db.entries.aegis.name[0])>=0,"gold window names the active pet")
	snapshot("assist_prompt")
	a._settle()
	check(not pets.blister.fieldkit_assist(a,"blister",origin),"no pet assists after wave end")
	print("RADIO ASSISTS ",events)
	finish()
