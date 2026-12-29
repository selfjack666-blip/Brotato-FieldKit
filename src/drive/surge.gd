extends Node2D
# One bar, one burst. The most recently selected module sets the playstyle.
# World pickups live only in this wave and never replace money or loot.
const CORE = Color("#ffd553")
const INK = Color("#251928")
const HOT = Color("#fff9c6")
var DURATION = 5.0
const REQUIRED = 3
var actor
var drive
var lane = ""
var tint
var title
var gems = []
var charge = 0
var next_drop = 0.0
var until = -1.0
var pulse_at = 0.0
var beat = 0
var risked = false
var parried = false
var flash = -1.0
var flash_text = ""
var last_pos = Vector2.ZERO
var callout_font
var prime = false


func configure(host,mobility):
	actor = host
	DURATION = 8.0 if actor.gear.has("sundial") else 5.0
	drive = mobility
	lane = actor.form
	title = actor.db.forms[lane].name[actor.db.language()]
	tint = actor.db.hues[lane]
	last_pos = actor.pilot.global_position
	prime = RunData.current_wave==1
	charge = 2 if prime else 0
	callout_font = actor.db.panel_script.new().font(24)
	callout_font.outline_color = INK
	callout_font.outline_size = 4


func active():
	return actor.seconds < until


func drop(at):
	if active() or actor.seconds < next_drop or gems.size()>=3:
		return
	# Start close enough to see the first opportunity even on sniper builds.
	var here = actor.pilot.global_position
	var pos = drive.bounded(here+here.direction_to(at)*min(176.0 if prime else 405.0,here.distance_to(at)))
	gems.append({"p":pos,"start":actor.seconds,"end":actor.seconds+10.0})
	next_drop = actor.seconds + (3.1 if RunData.current_wave<=2 else 4.1)
	actor._count("core_drop")


func collect(source):
	if active():
		return
	charge += 1
	actor.ready_in = max(0.0,actor.ready_in-1.0)
	actor._count(source)
	var here = actor.pilot.global_position
	actor.bursts.emit("jackpot",here,102,CORE,0.3)
	if actor.gear.has("seedpouch"):
		for side in [-1,1]:
			var site = drive.bounded(here+Vector2(side*147,0))
			actor._plant(site,"seedpouch")
			actor.bursts.emit("petals",site,88,actor.db.hues.bloom,0.4)
	if charge < REQUIRED:
		drive.cue("chip" if source=="core" else "counter")
		flash = actor.seconds+0.82
		flash_text = actor.db.say("金芯 ","Core ") if source=="core" else actor.db.say("反击！ ","Counter! ")
		flash_text += str(charge)+"/3"
		return
	prime = false
	drive.cue("burst")
	charge = 0
	until = actor.seconds+DURATION
	pulse_at = actor.seconds
	beat = 0
	next_drop = until+0.3
	gems.clear()
	drive.encore.begin(here)
	drive.recharge(drive.RECHARGE)
	if lane=="guard":
		drive.protect(1.5)
	actor.bursts.emit("wheel",here,204,tint,0.58)
	actor.bursts.emit("burst",here,272,tint,0.44)
	flash = actor.seconds+1.1
	flash_text = actor.db.say("超频！ ","Overdrive! ") + title
	actor._count("surge")
	actor._count("surge_"+lane)


func intercept(a,b):
	# Resolve at most one real projectile and earn at most one counter per
	# dash, even when the sweep crosses multiple overlapping enemies.
	if not parried:
		for bullet in actor.world._enemy_projectiles.get_children():
			if not (bullet is EnemyProjectile) or not bullet.visible or not bullet._hitbox.active:
				continue
			var pos = bullet.global_position
			if pos.distance_squared_to(Geometry.get_closest_point_to_segment_2d(pos,a,b))>69*69:
				continue
			parried = true
			bullet._hitbox.hit_something(self,0)
			actor._count("deflect")
			counter(pos)
			break


func counter(at):
	if risked:
		return
	risked = true
	actor._count("counter")
	actor.bursts.emit("target",at,94,CORE,0.27)
	collect("risk_core")
	actor._strike("riposte",lane,2,660,1.12,true,false,at)


func step(delta):
	var now = actor.seconds
	var here = actor.pilot.global_position
	if active():
		if lane=="arc":
			drive.recharge(delta*1.5)
		if now>=pulse_at:
			_pulse(here)
	elif not gems.empty():
		for i in range(gems.size()-1,-1,-1):
			var gem = gems[i]
			if now >= gem.end:
				gems.remove(i)
				continue
			# Auto-retrieve for stationary builds, at a noticeably slower pace.
			var nearest = Geometry.get_closest_point_to_segment_2d(gem.p,last_pos,here) if drive.dash_dist>0 else here
			var distance = gem.p.distance_to(nearest)
			if distance < (118 if drive.dash_dist>0 else 78):
				gems.remove(i)
				collect("core")
				if active():
					break
			elif distance<170 or now>=gem.start+(1.4 if prime else 4.0):
				gem.p = gem.p.move_toward(here,delta*(860 if distance<170 else 350))
	last_pos = here
	update()


func _pulse(here):
	var origin = here+Vector2.UP*22
	var now = actor.seconds
	beat += 1
	actor._count("pulse_"+lane)
	match lane:
		"arc":
			actor._strike("surge_chain","arc",5,720,1.35,true)
			pulse_at = now+0.64
		"rig":
			var offset = Vector2.RIGHT.rotated(now*3.5)*105
			for side in [-1,1]:
				actor._strike("surge_fire","rig",1,680,1.25,false,false,origin+offset*side)
			pulse_at = now+0.38
		"bloom":
			actor._heal(2)
			actor._burst(here,278,"bloom",1.12)
			pulse_at = now+1.3
		"guard":
			actor._burst(here,235,"guard",1.34)
			pulse_at = now+0.85
		"mark":
			var target = actor._target(here,1040,[],true)
			if target!=null:
				var point = target.global_position
				actor._line(origin,point,"mark")
				actor.bursts.emit("target",point,105,tint,0.33)
				actor._damage(target,actor._power("mark")*2.15)
				if not actor._alive(target) or target.current_stats.health<=0:
					actor._pay(2)
			pulse_at = now+0.6
		"fuse":
			var enemy = actor._target(here,760,[],beat%2==0)
			if enemy!=null:
				actor._drop(enemy.global_position,0.36,1.4,"surge_bomb")
			pulse_at = now+0.42


func _draw():
	var now = actor.seconds
	if now<flash:
		var t = clamp(flash-now,0.0,1.0)
		var lift = 46 if active() and lane=="rig" else 14
		var origin = actor.pilot.global_position+Vector2(-callout_font.get_string_size(flash_text).x*0.5,-154+t*35-lift)
		draw_string(callout_font,origin,flash_text,Color(tint if active() else CORE,min(1.0,t*3.0)))
	if active():
		var center = actor.pilot.global_position+Vector2.UP*22
		var size = 105 if lane=="rig" else 67
		var gold = drive.encore.in_window()
		var glow = CORE if gold else tint
		var sweep = TAU*clamp((until-now)/DURATION,0.0,1.0)
		var start = -PI/2.0
		var ring = size+16
		draw_arc(center,ring,start,start+TAU,64,Color(INK,0.72),7.0,true)
		draw_arc(center,ring,start,start+sweep,64,glow,5.0,true)
		draw_arc(center,ring,start,start+min(sweep,TAU*drive.encore.WINDOW/DURATION),24,CORE,5.0,true)
		if gold:
			draw_arc(center,ring+6,start,start+TAU,64,Color(CORE,0.86),2.5,true)
			var key = actor.db.bind_hint("finish","R",true)
			draw_string(callout_font,center+Vector2(-callout_font.get_string_size(key).x/2.0,ring+30),key,CORE)
		for i in (2 if lane=="rig" else 3):
			var angle = now*3.5+TAU*i/(2 if lane=="rig" else 3)
			var pos = center + Vector2.RIGHT.rotated(angle)*size
			draw_arc(center,size,angle-0.79,angle,12,Color(glow,0.67),4,true)
			draw_circle(pos,14 if lane=="rig" else 9,INK)
			draw_circle(pos,10 if lane=="rig" else 6,glow)
			draw_circle(pos,4,HOT)
	for gem in gems:
		var pos = gem.p+Vector2.UP*(8+4*sin(now*6))
		draw_arc(gem.p,31,0,TAU,24,Color(CORE,0.44),3,true)
		var diamond = PoolVector2Array([pos+Vector2(0,-25),pos+Vector2(18,0),pos+Vector2(0,25),pos+Vector2(-18,0)])
		draw_colored_polygon(diamond,CORE)
		diamond.append(diamond[0])
		draw_polyline(diamond,INK,5,true)
		draw_polyline(PoolVector2Array([pos+Vector2(4,-13),pos+Vector2(-4,1),pos+Vector2(5,1),pos+Vector2(-3,12)]),INK,4,true)
		draw_line(pos+Vector2(-7,-6),pos+Vector2(-3,-11),HOT,4,true)
