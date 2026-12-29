extends "res://lab/reel.gd"
# Isolated stage. Pet, projectile, damage and healing code come from the ZIP.
# The inset simply follows the texture the native animated pet is showing.
const NAMES = ["连锁放电","钳击反射","食腐藤蔓","双重撕咬","磁刃回收","鱼雷连射"]
const TIPS = ["充能距离减半，连电 6 个目标","挡住来弹，反击 3 个目标","咬住敌人，回复 4 生命并播种","扑落后间隔 0.3 秒，再咬一口","吸回 6 份材料，连发两枚磁刃","一次吐出 4 枚炸弹，交错引爆"]
const METRICS = ["volt","aegis_bolt","tuber_seed","chewtoy","magnet_blade","blister_bomb"]
const MINIMUM = [1,3,1,1,2,4]


func inset(a,pet,index):
	var layer=CanvasLayer.new()
	layer.layer=24
	a.world.add_child(layer)
	var ui=db.panel_script.new()
	var row=db.entries[pet.species]
	var hue=db.hues[row.lane]
	var dark=Color(0.055,0.05,0.065,0.94)
	var shelf=ui.box(layer,29,831,720,218,dark,hue,3,18)
	var port=ui.box(shelf,14,14,190,190,hue.darkened(0.75),Color.transparent,0,13)
	var view=ui.pic(port,pet.sprite.texture,-4,-4,198)
	ui.text(shelf,"0"+str(index+1)+"  /  06     "+row.name[0],227,13,463,46,28,hue)
	ui.text(shelf,NAMES[index],227,53,466,77,48,ui.PAPER)
	ui.text(shelf,TIPS[index],227,131,468,67,26,ui.PAPER,0,true)
	var tag=ui.box(layer,1471,34,417,126,dark,Color.transparent,0,16)
	ui.pic(tag,db.objects[row.gear].icon,15,10,104)
	ui.text(tag,"专属装备    /    半速回放",135,11,278,43,21,ui.MUTE)
	ui.text(tag,db.entries[row.gear].name[0],134,51,278,59,35,ui.GOLD)
	return view


func prop(a,offset):
	var foe=spawn_near(a,offset.length(),offset.angle(),50000)
	foe._can_move=false
	foe.stats=foe.stats.duplicate()
	foe.stats.knockback_resistance=1.0
	return foe


func test_attacks():
	for i in 6:
		var key=db.pets[i]
		var row=db.entries[key]
		seed(32000+i)
		setup("vanilla")
		DebugService.no_enemies=true
		# Remove the starter for a clean shot of this pet's hits.
		RunData.remove_weapon(RunData.get_player_weapons_ref(0)[0],0)
		RunData.add_stat(Keys.stat_max_hp_hash,120,0)
		RunData.add_item(db.objects[key],0)
		RunData.add_item(db.objects[row.gear],0)
		var bridge=Node.new()
		get_tree().root.add_child(bridge)
		get_tree().current_scene=bridge
		get_tree().change_scene(MenuData.game_scene)
		yield(get_tree().create_timer(2.58),"timeout")
		var scene=get_tree().current_scene
		var a=scene.get_node("FieldKitPilot0")
		var pet=a.spawner.pets[0]
		var p=a.pilot
		var center=p.global_position
		var cam=scene._camera
		cam.set_process(false)
		cam.set_physics_process(false)
		cam.zoom=Vector2(0.62,0.62)
		cam.global_position=center+Vector2(0,26)
		cam.force_update_scroll()
		var view=inset(a,pet,i)
		var first=frame_number
		var impact=-1
		var seen={}
		var events=a.totals.events
		var metric=METRICS[i]
		pet.timer=18
		pet.snip_at=18
		if key=="tuber":
			p.current_stats.health-=33
		var targets=[
			[Vector2(198,-82),Vector2(335,-95),Vector2(458,15),Vector2(357,133),Vector2(185,179),Vector2(14,163)],
			[Vector2(307,-108),Vector2(378,18),Vector2(296,152)],
			[Vector2(-384,95)],
			[Vector2(-314,-11),Vector2(-379,65),Vector2(-306,-124)],
			[Vector2(-285,-65),Vector2(-370,39)],
			[Vector2(275,83),Vector2(405,-35),Vector2(331,186)]
		]
		for spot in targets[i]:
			prop(a,spot)
		Engine.time_scale=0.5
		yield(get_tree().create_timer(0.10),"timeout")
		for tick in 135:
			if key=="volt" and tick>=15 and tick<=37:
				pet.travel=min(210.0,(tick-14)*10.0)
			if tick==28:
				if key=="magnet":
					for n in 6:
						a.world.spawn_gold(1,center+Vector2.RIGHT.rotated(-0.56+0.23*n)*(322.0+66*(n%2)),0)
				elif key=="aegis":
					shots(a,1,215)
			if tick==32:
				pet.timer=0
			if key=="aegis" and tick==84:
				var near_by=pet.global_position-center+Vector2(99,-32)
				prop(a,near_by)
				pet.snip_at=0
			if key=="volt" and tick==86:
				pet.travel=210
			view.texture=pet.sprite.texture
			view.flip_h=pet.sprite.flip_h
			yield(VisualServer,"frame_post_draw")
			if impact<0 and events.get("pose_"+key,0)>0:
				impact=frame_number
			seen[pet.pose_index]=true
			capture()
		Engine.time_scale=1.0
		print("ATTACK ",row.lane," first=",first," hit=",impact," last=",frame_number-1," frames=",seen.size()," events=",events)
		check(pet.trained and impact>=first and seen.size()>=9,key+" trained pet changes pose")
		check(events.get(metric,0)>=MINIMUM[i] and a.totals.damage>0,key+" lands actual attacks")
		if i==5:
			check(events.get("detonation",0)==4,"four detonations on screen")
		get_tree().paused=true
		yield(get_tree(),"idle_frame")
		yield(get_tree(),"idle_frame")
		scene.free()
		get_tree().current_scene=self
		get_tree().paused=false
		yield(get_tree(),"idle_frame")
		yield(get_tree(),"idle_frame")
	finish()
