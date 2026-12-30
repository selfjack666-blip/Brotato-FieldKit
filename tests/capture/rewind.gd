extends "res://lab/opening.gd"
# A controlled lesson. The projectile, health, timer, rewind and HUD are live.
const CYAN = Color("#65f6da")
const DARK = Color("#171417")
const WALK = 10
const RECALL = 139
const FRAMES = 214


func helpers(a):
	var layer=CanvasLayer.new()
	layer.layer=24
	a.world.add_child(layer)
	var ui=db.panel_script.new()
	var panel=ui.box(layer,1180,876,710,176,Color(0.056,0.05,0.065,0.95),CYAN,3,15)
	var key=ui.box(panel,24,51,72,73,ui.LIFT,ui.MUTE,2,11)
	var letter=ui.text(key,"E",0,0,72,69,43,ui.PAPER,1)
	ui.text(panel,"回溯    /    半速演示",123,10,552,38,23,CYAN)
	var title=ui.text(panel,"移动后看青色时钟",123,45,560,66,42,ui.PAPER)
	var note=ui.text(panel,"它标记你大约 2.4 秒前的位置",123,111,568,48,27,ui.PAPER)
	var tag=ui.box(layer,0,0,152,46,DARK,CYAN,2,9)
	ui.text(tag,"回溯落点",0,0,152,46,26,CYAN,1)
	tag.hide()
	return {"ui":ui,"key":key,"letter":letter,"title":title,"note":note,"tag":tag}


func fire(a,foe):
	var scene=load("res://projectiles/bullet_enemy/enemy_projectile.tscn")
	var shot=a.world.get_node_from_pool(scene.get_instance_id(),a.world._enemy_projectiles)
	if shot==null:
		shot=scene.instance()
		shot.set_meta("pool_id",scene.get_instance_id())
		a.world.add_enemy_projectile(shot)
	else:
		shot.shoot()
	shot.global_position=foe.global_position+Vector2(-35,-22)
	shot.set_from(foe)
	shot.set_damage(12)
	shot.velocity=Vector2(-355,0)


func test_rewindfilm():
	seed(77134)
	setup("guard")
	trained_fixture()
	DebugService.no_enemies=true
	RunData.remove_weapon(RunData.get_player_weapons_ref(0)[0],0)
	RunData.add_stat(Keys.stat_max_hp_hash,15,0)
	var bridge=Node.new()
	get_tree().root.add_child(bridge)
	get_tree().current_scene=bridge
	get_tree().change_scene(MenuData.game_scene)
	yield(get_tree().create_timer(2.6),"timeout")
	var level=get_tree().current_scene
	var a=level.get_node("FieldKitPilot0")
	var p=a.pilot
	var d=a.drive
	var start=p.global_position
	var cam=level._camera
	cam.set_process(false)
	cam.set_physics_process(false)
	cam.zoom=Vector2(0.61,0.61)
	cam.global_position=start+Vector2(240,0)
	cam.force_update_scroll()
	var cue=helpers(a)
	for _wait in 130:
		if d.chronos<=0:
			break
		yield(get_tree(),"idle_frame")
	check(a._valid() and a.learned("rewind") and d.chronos<=0,"rewind earned and ready")
	var pack=[]
	for offset in [Vector2(628,0),Vector2(480,-149),Vector2(552,125),Vector2(372,154),Vector2(654,-121)]:
		var foe=spawn_near(a,offset.length(),offset.angle())
		foe.global_position=start+offset
		foe._can_move=false
		pack.append(foe)
	var cash=RunData.get_player_gold(0)
	a.world.spawn_gold(1,start+Vector2(218,-7),0)
	var initial=p.current_stats.health
	var hit=-1
	var loss=0
	var wounded=0
	var back=-1
	var earned=0
	var departure=Vector2.ZERO
	var origin=Vector2.ZERO
	var remaining=0.0
	var enemy_start=Vector2.ZERO
	var preview=false
	var elapsed=a.seconds
	Engine.time_scale=0.5
	for tick in FRAMES:
		if tick==WALK:
			steer(Vector2.RIGHT)
		if tick==WALK+36:
			fire(a,pack[0])
		if p.global_position.x-start.x>402:
			steer(Vector2.ZERO)
		if tick==RECALL-12:
			pack[1]._can_move=true
			pack[2]._can_move=true
		if tick==RECALL:
			steer(Vector2.ZERO)
			wounded=p.current_stats.health
			earned=RunData.get_player_gold(0)
			departure=p.global_position
			origin=d.history[0].pos
			remaining=level._wave_timer.time_left
			enemy_start=pack[1].global_position
			check(hit>0 and hit<=tick-26 and loss==12 and initial-wounded==loss and d.lost_health()==loss,"projectile hit and readable lost HP")
			check(preview and d.can_heal() and cue.tag.visible,"native +HP preview and clock visible")
			check(origin.distance_to(start)<8 and origin.distance_to(departure)>330,"safe landing away from attackers")
			check(earned>cash,"picked up a material en route")
			var ui=cue.ui
			cue.key.add_stylebox_override("panel",ui.style(CYAN,CYAN,2,11))
			cue.letter.add_color_override("font_color",ui.INK)
			press(KEY_E)
		if tick==RECALL+21:
			var ui=cue.ui
			cue.key.add_stylebox_override("panel",ui.style(ui.LIFT,ui.MUTE,2,11))
			cue.letter.add_color_override("font_color",ui.PAPER)
		cue.tag.visible=d.chronos<=0 and not d.history.empty() and d.history[0].pos.distance_to(p.global_position)>130
		if cue.tag.visible:
			cue.tag.rect_position=a.get_canvas_transform().xform(d.history[0].pos)+Vector2(-76,81)
		yield(VisualServer,"frame_post_draw")
		if hit<0 and p.current_stats.health<initial:
			hit=frame_number
			loss=initial-p.current_stats.health
			cue.title.text="受击后，按 E 脱身"
			cue.note.text="左下角的 +"+str(loss)+" 是现在能回的生命"
		if hit>=0 and tick<RECALL and a.hud.rewind_label.text=="+"+str(loss):
			preview=true
		if back<0 and a.totals.events.get("rewind",0)==1:
			back=frame_number
			var restored=p.current_stats.health-wounded
			cue.title.text="回到落点，回复 "+str(restored)+" 生命"
			cue.note.text="敌人还在，材料保留，倒计时继续"
			check(p.global_position.distance_to(origin)<10 and restored==loss and p.current_stats.health==initial,"position and health restored")
			check(d.chronos>9 and d.shield_end>a.seconds,"cooldown and protected landing")
			check(pack[1].global_position.distance_to(enemy_start)<20 and level._wave_timer.time_left<=remaining,"time and enemies do not jump back")
		capture()
	Engine.time_scale=1
	steer(Vector2.ZERO)
	check(back>=RECALL and back<=RECALL+2 and a.totals.events.get("rewind",0)==1,"one E press")
	check(abs(a.seconds-elapsed-FRAMES/60.0)<0.05 and level._wave_timer.time_left<remaining-1.1,"wave clock continues")
	check(RunData.get_player_gold(0)==earned and p.current_stats.health==initial,"retain the pickup and escape intact")
	check(pack[1].global_position.distance_to(enemy_start)>35 and a._alive(pack[0]) and a._alive(pack[1]),"pursuit continues")
	print("REWIND frames=",frame_number," hit=",hit," press=",RECALL," return=",back," hp=",initial," lost=",loss," distance=",round(origin.distance_to(departure))," gold=",earned," clock=",remaining,"->",level._wave_timer.time_left)
	finish()
