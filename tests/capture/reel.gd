extends "res://lab/opening.gd"
# Six controlled combat fixtures with live enemies and the shipping ZIP.
# This overlay and the staged targets only exist inside the demo recording.


func legend(actor,index,key):
	var layer = CanvasLayer.new()
	layer.layer=19
	actor.world.add_child(layer)
	var ui=db.panel_script.new()
	var lane=actor.form
	var c=db.hues[lane]
	var panel=ui.box(layer,1262,875,626,174,Color(0.05,0.05,0.055,0.93),c,3,15)
	ui.pic(panel,db.objects[key].icon,17,26,112)
	ui.text(panel,str(index+1)+" / 6    "+db.entries[lane].name[0]+"    ×    "+db.entries[key].name[0],148,8,460,44,24,c)
	ui.text(panel,db.forms[lane].finisher[0],148,47,446,54,37,ui.PAPER)
	ui.text(panel,db.entries[key].assist[0],148,103,463,58,23,ui.GOLD,0,true)
	var note=ui.box(layer,1582,28,310,53,Color(0.05,0.05,0.055,0.84),Color.transparent,0,10)
	ui.text(note,"荒野电台  /  合击演示",0,0,310,53,23,ui.PAPER,1)


func shots(a,n,r):
	var bullet=load("res://projectiles/bullet_enemy/enemy_projectile.tscn")
	for i in n:
		var shot = a.world.get_node_from_pool(bullet.get_instance_id(),a.world._enemy_projectiles)
		if shot==null:
			shot=bullet.instance()
			shot.set_meta("pool_id",bullet.get_instance_id())
			a.world.add_enemy_projectile(shot)
		else:
			shot.shoot()
		var dir=Vector2.RIGHT.rotated(i*TAU/n+0.25)
		shot.global_position=a.pilot.global_position+dir*r
		shot.velocity=-dir*116


func test_reel():
	var metrics=["assist_zap","assist_block","assist_seed","assist_slam","assist_pull","assist_blast"]
	for index in 6:
		var lane=db.lane_ids[index]
		var key=db.pets[index]
		seed(31000+index)
		setup(lane,6)
		RunData.current_wave=6
		RunData.add_stat(Keys.stat_max_hp_hash,70,0)
		RunData.add_item(db.objects[key],0)
		var bridge=Node.new()
		get_tree().root.add_child(bridge)
		get_tree().current_scene=bridge
		get_tree().change_scene(MenuData.game_scene)
		yield(get_tree().create_timer(2.55),"timeout")
		var scene=get_tree().current_scene
		var a=scene.get_node("FieldKitPilot0")
		var s=a.drive.surge
		var p=a.pilot
		var socket=p.global_position
		legend(a,index,key)
		if lane=="bloom":
			p.current_stats.health-=30
		for _i in 3:
			s.collect("core")
		var elapsed=0.0
		var start=a.seconds
		var tick=0
		var first_frame=frame_number
		var cast=0
		while tick<216:
			yield(VisualServer,"frame_post_draw")
			elapsed=a.seconds-start
			if lane=="arc":
				var turn=int(elapsed/0.88)
				steer([Vector2.LEFT,Vector2.DOWN,Vector2.RIGHT,Vector2.UP,Vector2.ZERO][int(min(turn,4))])
			if tick==91:
				for i in 10:
					# Keep the hero readable as the moving targets close in.
					var radius=520+(i%3)*78
					if lane in ["guard","bloom"]:
						radius=385+(i%3)*55
					var target=spawn_near(a,radius,TAU*(i+0.24)/10.0,70+i%4*11)
					if lane=="arc":
						target.global_position=socket+Vector2(-174,171)+Vector2.RIGHT.rotated(TAU*i/10.0)*(99+34*(i%3))
						target._can_move=false
					elif lane in ["guard","bloom"] and i%2==0:
						target.global_position=p.global_position+Vector2.RIGHT.rotated(TAU*(i+0.28)/10.0)*(168+6*i)
						target._can_move=false
					elif lane in ["fuse","mark"] and i==4:
						target.current_stats.health=490
						target.max_stats.health=490
						target._can_move=false
						target.global_position=p.global_position+Vector2(-310,-115)
			if tick==114 and lane=="guard":
				shots(a,8,339)
			if tick==124 and lane=="mark":
				for i in 11:
					a.world.spawn_gold(1,p.global_position+Vector2.RIGHT.rotated(TAU*i/11.0)*679,0)
			if tick==129:
				cast=frame_number
				press(KEY_R)
			if tick==131 and lane=="rig":
				shots(a,5,322)
			if tick==147 and lane=="bloom":
				steer(Vector2.LEFT)
			if tick==156 and lane=="bloom":
				steer(Vector2.RIGHT)
			if tick==174 and lane=="bloom":
				steer(Vector2.ZERO)
			if tick>=81:
				capture()
			tick+=1
		steer(Vector2.ZERO)
		var events=a.totals.events
		print("REEL ",lane," first=",first_frame," press=",cast," last=",frame_number-1," assist_hits=",events.get(metrics[index],0))
		check(events.get("perfect",0)==1 and events.get("assist_"+key,0)==1 and events.get("finish_"+lane,0)==1,lane+" correct pet")
		check(events.get(metrics[index],0)>0,lane+" visible assist effect")
		if lane=="arc":
			check(events.get("circuit_hit",0)>0 and events.get("circuit_finish",0)==1,"live enemies inside loop")
		get_tree().paused=true
		yield(get_tree(),"idle_frame")
		yield(get_tree(),"idle_frame")
		scene.free()
		get_tree().current_scene=self
		get_tree().paused=false
		yield(get_tree(),"idle_frame")
		yield(get_tree(),"idle_frame")
		check(not is_instance_valid(a),lane+" wave freed")
	finish()
