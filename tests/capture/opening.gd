extends "res://lab/radio.gd"
# Record the editor viewport, never the desktop. Use only player inputs.
# No adjustments to enemy spawns, money, stats, clocks, cores or hitboxes.
var frame_number = 0


func capture():
	var image = get_viewport().get_texture().get_data()
	if image == null or image.get_width()!=1280 or image.get_height()!=720:
		check(false,"capture dimensions")
		finish()
		return
	image.flip_y()
	var rc = image.save_png("user://frames/%05d.png" % frame_number)
	if rc!=OK:
		check(false,"frame write")
		finish()
		return
	frame_number+=1


func test_opening():
	seed(4237)
	var launch = show_briefing(false)
	yield(get_tree().create_timer(0.45),"timeout")
	for _i in 36:
		yield(VisualServer,"frame_post_draw")
		capture()
	press(KEY_F)
	var actor = null
	var route = []
	var cursor = 0
	var start = -1.0
	var fired = -1.0
	var moving = false
	var attempted = false
	for _i in 485:
		yield(VisualServer,"frame_post_draw")
		var scene = get_tree().current_scene
		if not is_instance_valid(scene):
			continue
		if not is_instance_valid(actor):
			actor = scene.get_node_or_null("FieldKitPilot0")
		if not is_instance_valid(actor) or not actor._valid():
			continue
		capture()
		var d=actor.drive
		var s=d.surge
		var pos=actor.pilot.global_position
		if start<0.0:
			if s.active():
				start=actor.seconds
				var socket=d.encore.trail[0]
				var rect=ZoneService.get_current_zone_rect()
				var middle=rect.position+rect.size*0.5
				var x=Vector2.RIGHT*318.0*(1.0 if socket.x<middle.x else -1.0)
				var y=Vector2.DOWN*318.0*(1.0 if socket.y<middle.y else -1.0)
				route=[socket+x,socket+x+y,socket+y,socket]
				print("OPENING burst=",start," frame=",frame_number," socket=",socket)
			elif not attempted and actor.seconds>1.6:
				var enemy=actor._target(pos,288)
				if enemy!=null:
					steer(pos.direction_to(enemy.global_position))
					press(KEY_SPACE)
					attempted=true
					moving=true
			elif moving and not d.dashing:
				moving=false
				steer(Vector2.ZERO)
		if start>=0.0 and fired<0.0:
			if cursor<route.size() and pos.distance_to(route[cursor])<23:
				cursor+=1
			if d.encore.looped or cursor==route.size():
				steer(Vector2.ZERO)
			else:
				steer(pos.direction_to(route[cursor]))
			if s.active() and s.until-actor.seconds<0.82:
				fired=actor.seconds
				press(KEY_R)
				steer(Vector2.ZERO)
				print("OPENING press=",fired," frame=",frame_number," loop=",d.encore.looped)
		if fired>=0.0 and actor.seconds-fired>1.65:
			break
	steer(Vector2.ZERO)
	if is_instance_valid(actor):
		var events=actor.totals.events
		print("OPENING frames=",frame_number," events=",events)
		check(RunData.current_wave==1 and RunData.get_nb_pets(0)==1 and db.inventory(0).chips.empty(),"first wave with companion")
		check(events.get("circuit_finish",0)==1 and events.get("perfect",0)==1 and events.get("assist_volt",0)==1,"successful circuit and companion")
	else:
		check(false,"opening scene")
	finish()
