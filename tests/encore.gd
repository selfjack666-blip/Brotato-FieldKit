extends "res://lab/drive.gd"
# Use real physics, hitboxes and input events in the isolated editor only.

func test_v30seed():
	test_v3seed()


func test_v30resume():
	test_v3resume()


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
	finish()


func s_left(a):
	return a.drive.surge.until-a.seconds


func prime_form(a, lane):
	var s = a.drive.surge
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
	check(f.finish() and p._invincibility_timer.time_left>1.1,"Reprisal shield")
	check(events.get("return_shot",0)==6 and events.get("return_fire",0)==6,"six native counter shots, not eight")
	yield(get_tree().create_timer(0.18),"timeout")
	snapshot("reprisal")
	yield(get_tree().create_timer(1.45),"timeout")
	check(p._invincibility_timer.is_stopped(),"guard ends")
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
