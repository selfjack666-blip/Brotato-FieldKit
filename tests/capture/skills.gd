extends "res://lab/opening.gd"
# Editor-only targets. The real mod handles Q, damage, healing and drawing.
const ROLES = ["arc","rig","bloom","guard","mark","fuse"]
const CAPTIONS = [
	"闪电跳跃，同一敌人只劈一次",
	"双炮交叉，移动扫射 5 秒",
	"收割幼苗，留在花园里分次回血",
	"巨拳砸地，命中回复 4 生命",
	"主弹击杀悬赏目标，冷却减 4 秒",
	"六枚礼炮绕身顺时针炸开"
]
const ZOOM = [0.64,0.68,0.75,0.93,0.63,0.78]
const AFTER = [72,126,137,84,72,106]
const PREROLL = 24


func card_for(a, i):
	var layer=CanvasLayer.new()
	layer.layer=24
	a.world.add_child(layer)
	var ui=db.panel_script.new()
	var hero=db.entries[a.skill]
	var hue=db.hues[a.skill]
	var dark=Color(0.055,0.05,0.065,0.94)
	var panel=ui.box(layer,1300,887,590,164,dark,hue,3,16)
	ui.pic(panel,db.objects[a.skill].icon,14,15,125)
	ui.text(panel,"0"+str(i+1)+" / 06    "+hero.name[0]+"    ·    半速演示",158,8,416,40,23,hue)
	ui.text(panel,hero.active[0],158,45,320,61,43,ui.PAPER)
	ui.text(panel,CAPTIONS[i],158,106,420,48,26,ui.PAPER)
	var key=ui.box(panel,510,24,55,52,ui.LIFT,ui.MUTE,2,9)
	var letter=ui.text(key,"Q",0,0,55,50,33,ui.PAPER,1)
	return [key,letter,ui,hue]


func enemies(a,center):
	var spots={
		"arc":[[-144,-64],[-233,-157],[-361,-95],[-325,65],[-199,156],[-48,175],[121,143],[264,85],[325,-63]],
		"rig":[[-385,-54],[361,-115],[-336,147],[335,92]],
		"bloom":[[-384,12],[-192,-135],[183,-62],[336,89]],
		"guard":[[-226,67],[-107,-152],[154,-119],[251,88],[-10,213]],
		"mark":[[330,22],[202,-77],[177,81],[261,152]],
		"fuse":[[-271,-110],[-221,118],[192,-154],[294,57],[-11,207]]
	}
	var group=[]
	for xy in spots[a.skill]:
		var offset=Vector2(xy[0],xy[1])
		var reward=a.skill=="mark" and group.empty()
		var foe=spawn_near(a,offset.length(),offset.angle(),25 if reward else 500)
		foe.global_position=center+offset
		foe._can_move=false
		foe.stats=foe.stats.duplicate()
		foe.stats.knockback_resistance=1.0
		group.append(foe)
	return group


func test_skillfilm():
	for i in ROLES.size():
		var lane=ROLES[i]
		seed(34103+i)
		setup(lane)
		trained_fixture()
		DebugService.no_enemies=true
		# Hide stock hit particles only, keeping normal damage and healing values.
		ProgressData.settings.visual_effects=false
		# No bullets or pets competing with the hero's own animation.
		RunData.remove_weapon(RunData.get_player_weapons_ref(0)[0],0)
		var bridge=Node.new()
		get_tree().root.add_child(bridge)
		get_tree().current_scene=bridge
		get_tree().change_scene(MenuData.game_scene)
		yield(get_tree().create_timer(2.55),"timeout")
		var scene=get_tree().current_scene
		var a=scene.get_node("FieldKitPilot0")
		var p=a.pilot
		if lane=="guard":
			# Walk away from the map boundary before offsetting the camera.
			steer(Vector2.LEFT)
			yield(get_tree().create_timer(0.42),"timeout")
			steer(Vector2.ZERO)
			yield(get_tree().create_timer(0.16),"timeout")
		var center=p.global_position
		var cam=scene._camera
		cam.set_process(false)
		cam.set_physics_process(false)
		cam.zoom=Vector2.ONE*ZOOM[i]
		cam.global_position=center+Vector2(100 if lane=="mark" else 0,-12)
		if lane=="guard":
			# Leave headroom for a fist reaching 565 units above the player.
			# Offset it from the native timer and leave the lower HUD visible.
			cam.global_position=center+Vector2(236,-131)
		cam.force_update_scroll()
		var card=card_for(a,i)
		var events=a.totals.events
		for _wait in 120:
			if a.seconds>=2.25:
				break
			yield(get_tree(),"idle_frame")
		if lane=="bloom":
			a.growth.clear()
			a._plant(center+Vector2(-242,49),"bloom")
			a._plant(center+Vector2(240,-67),"bloom")
			yield(get_tree().create_timer(2.1),"timeout")
		if lane in ["bloom","guard"]:
			p.current_stats.health-=8
			p.emit_signal("health_updated",p,p.current_stats.health,p.max_stats.health)
		if lane=="fuse":
			for _wait in 90:
				if not a.shells.empty():
					break
				yield(get_tree(),"idle_frame")
		if lane=="rig":
			steer(Vector2.LEFT)
			yield(get_tree().create_timer(0.21),"timeout")
			steer(Vector2.RIGHT)
		var foes=enemies(a,center)
		var first=frame_number
		Engine.time_scale=0.5
		var hits=0
		var impact=-1
		var healed=0
		var payments=0
		var travel=0.0
		var originally=0.0
		var pops=0
		var seed_count=0
		var previous=p.global_position
		for tick in PREROLL+AFTER[i]:
			if tick==PREROLL:
				check(a._valid() and a.learned("cast") and a.ready_in<=0 and a.skill==lane and a.totals.skills==0,lane+" ready")
				if lane=="mark":
					check(a.bounty==foes[0],"lock is visible before firing")
				if lane=="fuse":
					check(not a.shells.empty(),"existing firework")
				hits=a.hit_count
				healed=a.totals.healing
				payments=a.totals.materials
				pops=events.get("detonation",0)
				seed_count=events.get("harvest",0)
				originally=a.seconds
				card[0].add_stylebox_override("panel",card[2].style(card[3],card[3],2,9))
				card[1].add_color_override("font_color",card[2].INK)
				press(KEY_Q)
			if lane=="rig":
				var dx=p.global_position.x-center.x
				if dx>115:
					steer(Vector2.LEFT)
				elif dx< -115:
					steer(Vector2.RIGHT)
			if tick==PREROLL+15:
				card[0].add_stylebox_override("panel",card[2].style(card[2].LIFT,card[2].MUTE,2,9))
				card[1].add_color_override("font_color",card[2].PAPER)
			yield(VisualServer,"frame_post_draw")
			if tick>=PREROLL:
				travel+=previous.distance_to(p.global_position)
				if tick==PREROLL+6 and lane=="arc":
					check(a.hit_count-hits in [2,3],"lightning traveling through the group")
				if tick==PREROLL+12 and lane=="bloom":
					check(a.totals.healing-healed==5,"reap and first beat")
				if tick==PREROLL+68 and lane=="bloom":
					check(a.totals.healing-healed==6,"second beat")
				if tick==PREROLL+29 and lane=="fuse":
					check(a.cast_fx.fireworks.size()==2,"first two rockets popped before the rest")
				if impact<0 and a.hit_count>hits:
					impact=frame_number
			previous=p.global_position
			capture()
		steer(Vector2.ZERO)
		Engine.time_scale=1.0
		var landed=a.hit_count-hits
		var health=a.totals.healing-healed
		var bounty=a.totals.materials-payments
		var duration=a.seconds-originally
		print("SKILL ",lane," first=",first," press=",first+PREROLL," last=",frame_number-1," impact=",impact," seconds=",duration," hits=",landed," hp=",health," bounty=",bounty)
		check(a.totals.skills==1 and landed>0 and impact>=first+PREROLL and a.ready_in>0 and duration>=1.1,lane+" Q landed once")
		match lane:
			"arc":
				check(landed==9 and events.get("thunder",0)==1,"nine lightning targets")
			"rig":
				check(travel>150 and landed>=8 and a.heat>0,"moving twin sentries")
			"bloom":
				check(events.get("harvest",0)-seed_count==2 and health==7,"two sprouts and bonus heal")
			"guard":
				check(landed==foes.size() and health==4,"close hits and heal")
				check(impact-first-PREROLL in [10,11],"slam lands at 0.18s within one rendered frame")
			"mark":
				check(landed>=3 and bounty==3,"bounty and splash")
				check(events.get("cash_out",0)==1 and a.ready_in<10,"primary bullet earns one refund")
			"fuse":
				check(events.get("finale",0)==6 and events.get("detonation",0)-pops>=7 and duration>=1.5,"existing and six new fireworks")
		get_tree().paused=true
		yield(get_tree(),"idle_frame")
		yield(get_tree(),"idle_frame")
		scene.free()
		get_tree().current_scene=self
		get_tree().paused=false
		yield(get_tree(),"idle_frame")
		yield(get_tree(),"idle_frame")
	finish()
