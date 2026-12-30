extends Node2D
# Wave-local mobility. Native player stats, purchases, coins, the wave clock
# and already defeated enemies are never rolled back.
const RECHARGE = 3.2
const TRAVEL_TIME = 0.16
const MEMORY = 2.4
const REPLAY_TIME = 0.43
const GRID = Color("#45ecff")
const TEAL = Color("#69ffcd")
const DEEP = Color("#101626")
const PEARL = Color("#e2fff5")
const LIME = Color("#acff89")
var actor
var player
var arsenal
var surge
var encore
var motion_sound
var impact_sound
var solo = false
var capacity = 2
var charges = 2
var refill = 0.0
var shield_end = -1.0
var chronos = MEMORY
var rewind_period = 10.0
var history = []
var record_at = 0.0
var trail = []
var dashing = false
var direction = Vector2.RIGHT
var origin = Vector2.ZERO
var goal = Vector2.ZERO
var start = 0.0
var victims = {}
var last_dash = -1.0
var dash_dist = 0.0
var afterglow = []
var replay_end = 0.0
var portrait


func configure(unit):
	actor = unit
	player = actor.pilot
	solo = not RunData.is_coop_run
	portrait = actor.db.objects[actor.skill].icon
	if actor.gear.has("tape"):
		rewind_period = 6.0
	_set_slots()
	charges = capacity
	arsenal = actor.db.weapon_script.new()
	arsenal.configure(actor, self)
	add_child(arsenal)
	if solo:
		motion_sound = _channel()
		impact_sound = _channel()
		surge = actor.db.surge_script.new()
		surge.configure(actor,self)
		add_child(surge)
		encore = actor.db.encore_script.new()
		encore.configure(actor,self)
		actor.bursts.add_child(encore)


func _channel():
	var voice = AudioStreamPlayer.new()
	voice.bus = "Sound"
	add_child(voice)
	return voice


func cue(key):
	if not solo or not actor.db.sounds.has(key) or AudioServer.get_bus_index("Sound")<0:
		return
	var voice = motion_sound if key=="dash" or key=="recall" else impact_sound
	if voice.playing and voice.stream in [actor.db.sounds.burst,actor.db.sounds.finish] and key!="finish":
		return
	voice.stream = actor.db.sounds[key]
	voice.volume_db = {"dash":-14,"recall":-11,"chip":-15,"counter":-11,"burst":-8,"window":-13,"finish":-9}[key]
	voice.play()


func _set_slots():
	capacity = 4 if actor.gear.has("rollers") else 2
	if actor.gear.has("axle"):
		capacity += int(clamp(floor(Utils.get_capped_stat(Keys.stat_dodge_hash, actor.slot)/10.0),0,3))
	charges = min(charges,capacity)


func protect(duration):
	# Extend, never shorten, hit protection. The native timeout re-enables
	# the hurtbox. Deliberate bypass damage retains its original behaviour.
	var timer = player._invincibility_timer
	if timer.time_left < duration:
		var old_wait = timer.wait_time
		timer.start(duration)
		timer.wait_time = old_wait
		player.disable_hurtbox()
	shield_end = max(shield_end, actor.seconds + duration)


func bounded(pos):
	var rect = ZoneService.get_current_zone_rect()
	var low = rect.position + Vector2(30,30)
	var high = rect.end - Vector2(30,30)
	return Vector2(clamp(pos.x,low.x,high.x),clamp(pos.y,low.y,high.y))


func recharge(delta):
	if charges >= capacity:
		refill = 0.0
		return
	refill += delta
	while refill >= RECHARGE and charges < capacity:
		refill -= RECHARGE
		charges += 1
	if charges >= capacity:
		refill = 0.0


func dash(wanted = Vector2.ZERO):
	if not solo or not actor.learned("dash") or not actor._valid() or dashing or charges < 1 or actor.seconds - last_dash < 0.24:
		return false
	if player._animation_player.current_animation == player.animation_landing:
		return false
	if wanted.length_squared() < 0.01:
		wanted = Input.get_vector("button_move_left","button_move_right","button_move_up","button_move_down")
	if wanted.length_squared() < 0.01:
		wanted = player._current_movement
	if wanted.length_squared() < 0.01:
		wanted = direction
	origin = player.global_position
	var length = 540.0 if actor.gear.has("anchor") else 270.0
	goal = bounded(origin + wanted.normalized() * length)
	if goal.distance_squared_to(origin)<144:
		return false
	start = actor.seconds
	last_dash = start
	dashing = true
	charges -= 1
	victims.clear()
	surge.risked = false
	surge.parried = false
	if actor.gear.has("flywheel") or actor.gear.has("anchor"):
		actor.bursts.emit("wheel",origin,130,GRID,0.32)
	protect(0.32)
	cue("dash")
	actor._count("dash")
	if actor.gear.has("rollers") and actor.totals.events.dash%2==0:
		actor._burst(origin,285,"guard",1.9)
		actor._count("rollers")
	actor._flash(origin,60,GRID)
	if actor.gear.has("axle"):
		actor._drop(origin,0.52,1.8,"axle")
	arsenal.on_dash()
	return true


func _move_dash():
	var fraction = clamp((actor.seconds-start)/TRAVEL_TIME,0.0,1.0)
	var previous = player.global_position
	var next = origin.linear_interpolate(goal,1.0-pow(1.0-fraction,1.7))
	var blocked = false
	if player.mode==RigidBody2D.MODE_KINEMATIC:
		var motion = Physics2DTestMotionResult.new()
		blocked = player.test_motion(next - previous,true,0.08,motion)
		if blocked:
			next = previous + motion.motion
	player.global_position = next
	dash_dist = previous.distance_to(next)
	if dash_dist > 0.01:
		if trail.empty() or previous.distance_squared_to(trail.back().pos)>750:
			trail.append({"pos":previous, "end":actor.seconds+0.23})
		surge.intercept(previous,next)
		var power = WeaponService.apply_damage_bonus(int(8+RunData.current_wave+max(0,max(actor._stat(Keys.stat_melee_damage_hash),actor._stat(Keys.stat_elemental_damage_hash)))*0.8),actor.slot)
		for enemy in actor.spawner.get_all_enemies().duplicate():
			if not actor._alive(enemy) or victims.has(enemy.get_instance_id()):
				continue
			var spot = enemy.global_position
			if spot.distance_squared_to(Geometry.get_closest_point_to_segment_2d(spot,previous,next)) <= 85*85:
				victims[enemy.get_instance_id()] = true
				actor._count("dash_hit")
				actor._damage(enemy,power)
				surge.counter(spot)
				actor._flash(spot,46,GRID)
	if fraction>=1.0 or blocked:
		dashing = false
		actor._flash(next,73,GRID)
		arsenal.on_landing(next)


func lost_health():
	if history.empty() or player.uses_materials_as_health():
		return 0
	return int(max(0,min(player.max_stats.health,history[0].hp)-player.current_stats.health))


func can_heal():
	return not RunData.get_player_effect_bool(Keys.no_heal_hash,actor.slot) and RunData.get_player_effect(Keys.torture_hash,actor.slot)<=0


func rewind():
	if not solo or not actor.learned("rewind") or not actor._valid() or dashing or chronos>0.0 or history.empty():
		return false
	var damage_taken = lost_health()
	var now = player.global_position
	var then = bounded(history[0].pos)
	var before = player.current_stats.health
	# Space the replay by distance. Standing still at either end must not
	# eat most of the animation and turn a long dash into a single frame.
	afterglow = [{"pos":then, "dist":0.0}]
	for i in range(2,history.size()+2,2):
		var point = history[i].pos if i<history.size() else now
		var gap = afterglow.back().pos.distance_to(point)
		if gap>4:
			afterglow.append({"pos":point, "dist":afterglow.back().dist+gap})
	replay_end = actor.seconds+REPLAY_TIME
	actor.bursts.emit("clock",now,280 if actor.gear.has("tape") else 146,TEAL,0.54)
	protect(0.62)
	player.global_position = then
	actor.last_pos = then
	if damage_taken > 0:
		actor._heal(damage_taken)
	var healed = int(player.current_stats.health-before)
	cue("recall")
	actor._count("rewind")
	actor._flash(now,130,TEAL)
	actor._flash(then,104,TEAL)
	if actor.gear.has("backtrack"):
		recharge(capacity*RECHARGE)
		for spot in [now,then]:
			actor._burst(spot,237,"guard",1.65)
			actor._count("backtrack")
	if actor.gear.has("tape"):
		var power = WeaponService.apply_damage_bonus(15 + 12*damage_taken,actor.slot)
		for enemy in actor.spawner.get_all_enemies().duplicate():
			if actor._alive(enemy) and enemy.global_position.distance_squared_to(now)<280*280:
				actor._damage(enemy,power)
		actor._flash(now,280,TEAL)
		actor._count("tape")
	actor._announce(actor.db.say("回溯  ","Rewind  ") + ("+"+str(healed)+" HP" if healed>0 else "2.4 s"))
	history.clear()
	record_at = actor.seconds
	chronos = rewind_period
	return true


func step(delta):
	dash_dist = 0.0
	if solo:
		var now = actor.seconds
		if player._current_movement.length_squared()>0.01:
			direction = player._current_movement.normalized()
		if now>=record_at:
			record_at = now + 0.05
			_set_slots()
			history.append({"time":now,"pos":player.global_position,"hp":player.current_stats.health})
			while history.size()>1 and history[1].time <= now-MEMORY:
				history.pop_front()
		chronos = max(0.0,chronos-delta)
		recharge(delta)
		if dashing:
			_move_dash()
		while not trail.empty() and trail[0].end < now:
			trail.pop_front()
		if not afterglow.empty() and replay_end <= now:
			afterglow.clear()
		surge.step(delta)
		encore.step()
		update()
	arsenal.step()


func _back_arrow(at, axis, alpha):
	var edge = axis.tangent()*12
	var mark = PoolVector2Array([at+edge,at+axis*13,at-edge])
	draw_polyline(mark,Color(DEEP,alpha),11,true)
	draw_polyline(mark,Color(TEAL,alpha),5,true)


func _clock(at, radius, spin, alpha):
	var edge = -PI*0.57
	draw_arc(at,radius,edge,edge+TAU-0.72,32,Color(DEEP,alpha),10,true)
	draw_arc(at,radius,edge,edge+TAU-0.72,32,Color(TEAL,alpha),5,true)
	_back_arrow(at+Vector2.RIGHT.rotated(edge)*radius,Vector2.UP.rotated(edge),alpha)
	var hands = PoolVector2Array([at+Vector2.RIGHT.rotated(0.42+spin*0.21)*radius*0.47,
		at,at+Vector2.UP.rotated(spin)*radius*0.70])
	draw_polyline(hands,Color(DEEP,alpha),10,true)
	draw_polyline(hands,Color(PEARL,alpha),5,true)


func _return_point(now):
	var at = bounded(history[0].pos)
	var restore = lost_health()>0 and can_heal()
	var near_player = at.distance_squared_to(player.global_position)<96*96
	if not near_player:
		_clock(at,34 if restore else 30,-now*1.6,1.0 if restore else 0.74)
	if restore:
		# Never put a clock face over the player for an in-place heal.
		var badge = player.global_position+Vector2.DOWN*44 if near_player else at+Vector2(26,-25)
		var arm = 10.0+1.7*sin(now*8)
		draw_circle(badge,arm+5,DEEP)
		for axis in [Vector2.RIGHT,Vector2.UP]:
			draw_line(badge-axis*arm,badge+axis*arm,LIME,7,true)


func _replay(now):
	var life = clamp((replay_end-now)/REPLAY_TIME,0.0,1.0)
	var alpha = min(1.0,life*4.0)*ProgressData.settings.projectile_opacity
	if alpha<0.025 or afterglow.back().dist<48:
		return
	var distance = afterglow.back().dist*life
	var path = PoolVector2Array([afterglow[0].pos])
	for i in range(1,afterglow.size()):
		var prev = afterglow[i-1]
		var next = afterglow[i]
		if next.dist<distance:
			path.append(next.pos)
			continue
		var axis = next.pos.direction_to(prev.pos)
		var head = next.pos+axis*(next.dist-distance)
		path.append(head)
		draw_polyline(path,Color(DEEP,0.62*alpha),9,true)
		draw_polyline(path,Color(TEAL,0.88*alpha),4,true)
		_back_arrow(head-axis*39,axis,alpha)
		_back_arrow(head-axis*60,axis,alpha*0.72)
		if head.distance_squared_to(player.global_position)>78*78:
			_clock(head,24,-TAU*(1.0-life),alpha)
		break


func _draw():
	if not solo or actor.settled or not is_instance_valid(player) or player.dead:
		return
	var center = player.global_position + Vector2.UP*18
	var now = actor.seconds
	for ghost in trail:
		var alpha = clamp((ghost.end-now)/0.23,0,1)
		draw_texture_rect(portrait,Rect2(ghost.pos+Vector2(-46,-64),Vector2(92,92)),false,Color(0.22,0.93,1.0,alpha*0.46))
	if dashing:
		for side in [-1,1]:
			var offset = (goal-origin).normalized().tangent()*23*side + Vector2.UP*18
			draw_line(origin+offset,player.global_position+offset,Color(GRID,0.65),3.5,true)
	if shield_end > now:
		var color = TEAL if chronos>2.5 else GRID
		var angle = now*4.0
		for i in 4:
			var arc = angle+i*TAU/4.0
			draw_arc(center,62,arc,arc+1.21,18,DEEP,8.0,true)
			draw_arc(center,62,arc,arc+1.21,18,color,4.5,true)
		draw_circle(center,59,Color(color,0.12))
	if chronos<=0 and not history.empty() and actor.learned("rewind"):
		_return_point(now)
	if afterglow.size()>1:
		_replay(now)
