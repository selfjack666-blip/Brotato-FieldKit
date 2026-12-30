extends Node2D
# Floor effects use the wave clock, never wall time or a timer surviving a room.
# The six finishers spend the current burst. They cannot mint their own cores.
var WINDOW = 1.2
const TRAIL_LIMIT = 32
const MAX_FIELDS = 6
const GARDEN = 246.0
const WIRE = 118.0
const SOCKET = 145.0
const MIN_AREA = 42000.0
const SHIELD = 390.0
const INK = Color("#231c24")
const HOT = Color("#fff9d6")

var actor
var drive
var surge
var trail = []
var ring = PoolVector2Array()
var fill_ring = false
var looped = false
var fields = []
var sampled_at = 0.0
var heard = false
var partner = ""


func configure(host, mobility):
	actor = host
	WINDOW = 2.4 if actor.gear.has("sundial") else 1.2
	drive = mobility
	surge = drive.surge


func begin(here):
	heard = false
	looped = false
	trail.clear()
	ring = PoolVector2Array()
	partner = ""
	for key in actor.db.pets:
		if actor.gear.has(key) and actor.db.entries[key].lane==surge.lane:
			partner = key
			break
	if surge.lane == "arc":
		trail.append(here)
		sampled_at = actor.seconds
	update()


func in_window():
	return surge.active() and surge.until - actor.seconds <= WINDOW


func multiplier():
	return 1.0 + clamp((surge.until - actor.seconds) / surge.DURATION, 0.0, 1.0)


func _trace(here, force = false):
	if trail.empty() or looped:
		return
	var dist = trail.back().distance_squared_to(here)
	if dist < 4.0 or (not force and dist < 80*80 and actor.seconds < sampled_at+0.16):
		return
	sampled_at = actor.seconds
	trail.append(here)
	if trail.size() > TRAIL_LIMIT:
		# Simplify the least important bend, never discard the starting socket.
		var cheapest = INF
		var remove_at = 1
		for i in range(1,trail.size()-1):
			var loss = abs((trail[i]-trail[i-1]).cross(trail[i+1]-trail[i-1]))
			if loss<cheapest:
				cheapest = loss
				remove_at = i
		trail.remove(remove_at)
	if _lock_loop():
		fill_ring = Geometry.triangulate_polygon(ring).size()>0
		looped = true
		actor._count("circuit")
		actor.bursts.emit("branch",ring[0],130,surge.tint,0.39)
		surge.flash = actor.seconds+0.75
		surge.flash_text = actor.db.say("闭环！","Loop locked!")
	update()


func _closes(path):
	if path.size()<4 or path[0].distance_squared_to(path.back())>SOCKET*SOCKET:
		return false
	# Twice the signed area, relative to the socket. A straight out-and-back
	# or tiny circles while standing still cannot trigger the bonus.
	var area = 0.0
	for i in range(2,path.size()):
		area += (path[i-1]-path[0]).cross(path[i]-path[0])
	return abs(area)>=2.0*MIN_AREA


func _lock_loop():
	# A wall or a mid-dash pickup can push the player past the bolt. A real
	# crossing also closes the wire. Keep the lead live but outside the fill.
	var end = trail.size()-1
	if end<3:
		return false
	for i in range(end-3,-1,-1):
		var hit = Geometry.segment_intersects_segment_2d(trail[i],trail[i+1],trail[end-1],trail[end])
		if hit==null:
			continue
		var path = [hit]
		for j in range(i+1,end):
			if path.back().distance_squared_to(trail[j])>1.0:
				path.append(trail[j])
		path.append(hit)
		if _closes(path):
			path.pop_back()
			ring = PoolVector2Array(path)
			trail[end] = hit
			actor._count("crossed_wire")
			return true
	if not _closes(trail):
		return false
	ring = PoolVector2Array(trail)
	if trail[0].distance_squared_to(trail.back())<=1.0:
		ring.remove(ring.size()-1)
	return true


func finish():
	if not actor._valid() or not drive.solo or not actor.learned("finish") or not surge.active():
		return false
	var pace = multiplier()
	var gold = in_window()
	var lane = surge.lane
	var here = actor.pilot.global_position
	var focus = here
	# Spend before resolving hits. Keep the original drop lockout, including
	# the 0.3 second gap, so early finishes cannot farm instant retriggers.
	surge.until = actor.seconds
	actor._count("finish")
	actor._count("finish_"+lane)
	if gold:
		surge.charge = 1
		if actor.gear.has("doublecore"):
			surge.charge = 2
			drive.chronos = max(0,drive.chronos-4.0)
			actor._count("doublecore")
		drive.recharge(drive.RECHARGE)
		actor._count("perfect")
	drive.cue("finish")
	var db = actor.db
	surge.flash = actor.seconds + 1.05
	surge.flash_text = (db.say("完美！ ", "Perfect! ") if gold else "") + db.forms[lane].finisher[db.language()]
	if gold:
		actor.bursts.emit("jackpot",here,148,surge.CORE,0.45)
	actor.bursts.emit("wheel",here,176,surge.tint,0.36,actor.seconds)
	match lane:
		"arc":
			_trace(here,true)
			if looped:
				actor._count("circuit_finish")
				surge.flash_text = (db.say("完美！ ","Perfect! ") if gold else "")+db.say("闭环放电","Short circuit")
			_field(lane, here, pace, 3, 0.52, trail.duplicate())
		"rig":
			for i in 3:
				var at = drive.bounded(here + Vector2.UP.rotated(TAU*i/3.0)*185)
				# Even the far sentry can fire at enemies within 630 of the center.
				drive.arsenal._deploy(at, 2, pace, 630+185)
				actor._line(here,at,"rig")
		"bloom":
			_field(lane, here, pace, 4, 0.9)
		"guard":
			drive.protect(1.2)
			_parry(here,pace)
			actor._burst(here,SHIELD,"guard",2.25*pace)
		"mark":
			_field(lane, here, pace, 3, 0.21)
		"fuse":
			focus = _implode(here,pace)
	if gold and partner!="":
		# Respect pet ownership and only animate one assist, even when another
		# mod allows duplicate pets. No second cast or extra refund.
		for pet in actor.spawner.pets:
			if not is_instance_valid(pet) or not pet.has_method("fieldkit_assist"):
				continue
			if pet.fieldkit_assist(actor,partner,focus):
				actor._count("assist")
				actor._count("assist_"+partner)
				surge.flash_text += "  + "+db.entries[partner].name[db.language()]
				break
	trail.clear()
	ring = PoolVector2Array()
	looped = false
	update()
	return true


func _field(lane, pos, pace, pulses, interval, points = []):
	# Fields hold only scalar data and points. Reacquire pooled enemies
	# on each shot, including when a boss dies or a new target takes over.
	if fields.size() >= MAX_FIELDS:
		fields.pop_front()
	var field = {"lane":lane, "at":pos, "pace":pace, "left":pulses, "period":interval,
		"next":actor.seconds, "end":actor.seconds+interval*(pulses-1)+0.28, "path":points, "paid":false}
	if lane=="arc" and looped:
		field.loop = ring
		if ring[0].distance_squared_to(points.back())>1.0:
			points.append(ring[0])
		field.fill = fill_ring
	fields.append(field)
	_pulse(field)


func _pulse(field):
	field.next += field.period
	field.left -= 1
	var lane = field.lane
	match lane:
		"arc":
			_shock(field)
		"bloom":
			if actor.pilot.global_position.distance_squared_to(field.at)<=GARDEN*GARDEN:
				actor._heal(2)
				actor._count("garden_pulse")
			actor._burst(field.at,GARDEN,"bloom",1.08*field.pace)
		"mark":
			var enemy = _toughest(actor.pilot.global_position,1120)
			if enemy == null:
				return
			var point = enemy.global_position
			actor.bursts.emit("target",point,133,surge.tint,0.26)
			var offset = Vector2((field.left-1)*108,-176)
			actor._line(point+offset,point,"mark")
			actor._damage(enemy,actor._power("mark")*2.45*field.pace)
			actor._count("wanted_shot")
			if not field.paid and (enemy._pending_die or enemy.current_stats.health<=0):
				field.paid = true
				actor._pay(5)
				actor._count("wanted_pay")


func _toughest(here,reach):
	var best = null
	for enemy in actor.spawner.get_all_enemies():
		if not actor._alive(enemy) or enemy.global_position.distance_squared_to(here) > reach*reach:
			continue
		if best == null or enemy.current_stats.health > best.current_stats.health:
			best = enemy
	return best


func _touches(wire,point):
	if wire.empty():
		return false
	if point.distance_squared_to(wire[0])<=WIRE*WIRE:
		return true
	for i in range(1,wire.size()):
		var foot = Geometry.get_closest_point_to_segment_2d(point,wire[i-1],wire[i])
		if foot.distance_squared_to(point)<=WIRE*WIRE:
			return true
	return false


func _shock(field):
	var closed = field.has("loop")
	var power = actor._power("arc")*(3.0 if closed else 2.0)*field.pace
	actor._count("wire_pulse")
	# No double hits at crossings, even for a rewind over the whole route.
	for enemy in actor.spawner.get_all_enemies().duplicate():
		if not actor._alive(enemy):
			continue
		var enclosed = closed and Geometry.is_point_in_polygon(enemy.global_position,field.loop)
		if enclosed or _touches(field.path,enemy.global_position):
			if enclosed:
				actor._count("circuit_hit")
			actor.bursts.emit("branch",enemy.global_position,87,actor.db.hues.arc,0.27,actor.seconds,true)
			actor._damage(enemy,power)
			actor._count("wire_hit")


func _parry(here,pace):
	var caught = 0
	for bullet in actor.world._enemy_projectiles.get_children():
		if not (bullet is EnemyProjectile) or not bullet.visible or not bullet._hitbox.active:
			continue
		var at = bullet.global_position
		if at.distance_squared_to(here) > SHIELD*SHIELD:
			continue
		bullet._hitbox.hit_something(self,0)
		actor.bursts.emit("shatter",at,86,surge.tint,0.27)
		actor._strike("return_fire","guard",1,820,1.55*pace,false,false,at)
		actor._count("return_shot")
		caught += 1
		if caught >= 6:
			break


func _implode(here,pace):
	var enemy = _toughest(here,860)
	var center = enemy.global_position if enemy != null else here
	# Pop only the oldest overflow. Red fragments must not consume any of
	# the six reserved slots while those parent bombs are being resolved.
	var overflow = max(0,actor.shells.size()+6-actor.MAX_SHELLS)
	for _slot in overflow:
		actor._detonate(0,6)
	for i in 6:
		var offset = Vector2.UP.rotated(i*TAU/5.0)*(5-i)*47
		var at = drive.bounded(center+offset)
		actor._drop(at,0.30+0.105*i,pace*(2.6 if i==5 else 0.99),"implosion")
		if i<5:
			actor.bursts.emit("track",at,offset.length(),surge.tint,0.34,(-offset).angle())
		else:
			actor.bursts.emit("target",center,120,surge.tint,0.78)
	return center


func step():
	var now = actor.seconds
	if surge.active():
		if in_window() and not heard:
			heard = true
			drive.cue("window")
			if actor.db.pad and drive.solo:
				actor.db.controls.buzz("window")
		if surge.lane == "arc":
			_trace(actor.pilot.global_position)
	elif not trail.empty():
		trail.clear()
		ring = PoolVector2Array()
		looped = false
		update()
	if fields.empty():
		return
	for i in range(fields.size()-1,-1,-1):
		var field = fields[i]
		if field.left>0 and now>=field.next:
			_pulse(field)
		if field.left==0 and now>=field.end:
			fields.remove(i)
	update()


func _wire(wire, arc, alpha, phase):
	# Draw a moving current over a thin continuous line. Wide translucent
	# segments make square joints and obscure hazards when the path doubles back.
	var path = PoolVector2Array(wire)
	draw_polyline(path,Color(INK,0.8*alpha),13.0,true)
	draw_polyline(path,Color(arc,alpha),8.0,true)
	draw_polyline(path,Color(HOT,alpha),2.5,true)
	var electric = PoolVector2Array([wire[0]])
	for i in range(1,wire.size()):
		var start = wire[i-1]
		var end = wire[i]
		var axis = start.direction_to(end)
		var steps = int(clamp(ceil(start.distance_to(end)/30.0),2,12))
		for k in range(1,steps):
			var q = k/float(steps)
			var offset = sin(phase*TAU*2.0-i*2.2-k*2.7)*min(24.0,start.distance_to(end)*0.31)
			electric.append(start.linear_interpolate(end,q)+axis.tangent()*offset)
		electric.append(end)
	draw_polyline(electric,Color(arc,0.92*alpha),5.0,true)
	draw_polyline(electric,Color(HOT,alpha),1.8,true)
	for j in 3:
		var cursor = fmod(phase+j/3.0,1.0)*(wire.size()-1)
		var i = int(cursor)
		var pos = wire[i].linear_interpolate(wire[i+1],cursor-i)
		draw_circle(pos,14,Color(arc,alpha))
		draw_circle(pos,7,Color(HOT,alpha))
		for dir in [Vector2.RIGHT,Vector2.UP]:
			draw_line(pos-18*dir,pos+18*dir,Color(HOT,alpha),3.0,true)


func _draw():
	var opacity = ProgressData.settings.explosion_opacity
	if opacity<=0.01:
		return
	var now = actor.seconds
	var arc = actor.db.hues.arc
	if not trail.empty():
		var start = trail[0]
		if not looped:
			for i in 8:
				var angle = i*TAU/8
				draw_arc(start,SOCKET,angle,angle+0.48,8,Color(arc,opacity*0.62),3,true)
			if trail.size()>1:
				draw_polyline(PoolVector2Array(trail),Color(arc,opacity*0.6),4.0,true)
		else:
			start = ring[0]
			var path = PoolVector2Array(trail)
			if trail.back().distance_squared_to(start)>1.0:
				path.append(start)
			if fill_ring:
				draw_colored_polygon(ring,Color(arc,opacity*0.09))
			draw_polyline(path,Color(INK,opacity*0.8),11,true)
			draw_polyline(path,Color(arc,opacity),6,true)
		var bolt = PoolVector2Array([start+Vector2(5,-19),start+Vector2(-8,1),start+Vector2(7,1),start+Vector2(-5,20)])
		draw_circle(start,27,Color(INK,opacity*0.86))
		draw_polyline(bolt,Color(HOT if looped else arc,opacity),5,true)
		for i in range(0,trail.size(),3):
			draw_circle(trail[i],5.0,Color(HOT,opacity*0.8))
	for field in fields:
		var a = opacity*clamp((field.end-now)*4,0.0,1.0)
		if a<=0.01:
			continue
		var r = 1.0-clamp((field.next-now)/field.period,0.0,1.0)
		if field.lane == "arc":
			var wire = field.path
			if field.has("loop"):
				# A trail can cross itself. Only draw a filled area when the
				# engine can triangulate it, the outline works either way.
				if field.fill:
					draw_colored_polygon(field.loop,Color(arc,(0.23-r*0.14)*a))
			if wire.size()>1:
				_wire(wire,arc,a,r)
			if not field.has("loop") and not wire.empty():
				draw_arc(wire[0],WIRE*(0.65+r*0.35),0,TAU,48,Color(arc,a),5.0,true)
				if wire[0].distance_squared_to(wire.back())>WIRE*WIRE:
					draw_arc(wire.back(),WIRE*(0.65+r*0.35),0,TAU,48,Color(arc,a),5.0,true)
		elif field.lane == "bloom":
			var c = actor.db.hues.bloom
			draw_circle(field.at,GARDEN,Color(c,0.07*a))
			draw_arc(field.at,GARDEN,0,TAU,64,Color(INK,0.75*a),9.0,true)
			draw_arc(field.at,GARDEN,0,TAU,64,Color(c,a),4.0,true)
			for i in 8:
				var p = field.at + Vector2.UP.rotated(TAU*i/8.0+0.3*now)*(GARDEN-21)
				for dir in [Vector2.RIGHT,Vector2.UP]:
					var v = dir*12.0
					draw_line(p-v,p+v,Color(INK,a),11.0,true)
					draw_line(p-v,p+v,Color(HOT,a),6.0,true)
