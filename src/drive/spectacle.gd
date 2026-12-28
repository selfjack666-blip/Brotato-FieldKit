extends Node2D
# Place this ink on the floor, after the tile map but before the native
# Entities YSort. Enemies, pets, weapons and hostile bullets stay legible.
# Never advance the game's RNG or retain references to units/projectiles.
const LIMIT = 32
const INK = Color("#201929")
const HOT = Color("#fffad5")
const GOLD = Color("#ffcd47")
const RED = Color("#ff5459")
const ICE = Color("#58e7ff")
const MINT = Color("#64ffb2")
const PURPLE = Color("#d69bff")
const TINT = {"rail":ICE,"hive":GOLD,"sickle":MINT,"ram":RED,"nova":Color("#ff922e"),"deed":PURPLE}
var layers = []
var time = 0.0


func step(now):
	time = now
	if layers.empty():
		return
	for i in range(layers.size()-1,-1,-1):
		if now>=layers[i].end:
			layers.remove(i)
	update()


func emit(kind, at, reach, tint, duration, angle = 0.0, shot = false):
	if shot and layers.size() >= 20:
		return
	if layers.size()>=LIMIT:
		layers.pop_front()
	layers.append({"kind":kind,"p":at,"r":reach,"c":tint,"end":time+duration,
		"len":duration,"dir":angle,"shot":shot})
	update()


func fire(info):
	var gun = info.gun
	var aim = gun.global_rotation
	var at = gun.muzzle.global_position
	var key = info.key
	var radius = 50 + info.rank*5
	if key=="sickle":
		emit("slice",gun.global_position,118+info.rank*8,MINT,0.24,aim,true)
	elif key=="ram":
		emit("punch",gun.global_position,90,RED,0.15,aim,true)
	else:
		emit(key,at,radius,TINT[key],0.14,aim,true)


func _shard(at, axis, length, width, tint, alpha):
	var perp = axis.tangent()*width
	var tip = at+axis*length
	var pts = PoolVector2Array([at-axis*length*0.36,at+perp,tip,at-perp])
	draw_colored_polygon(pts,Color(tint,alpha))
	draw_line(at,at+axis*length*0.66,Color(HOT,alpha),min(3.0,width*0.7),true)


func _fork(start, axis, reach, tint, alpha, signum):
	var cross_axis = axis.tangent()*signum
	var joint = start + (axis*0.48 + cross_axis*0.14)*reach
	var split = start + (axis*0.54 - cross_axis*0.12)*reach
	var path = PoolVector2Array([start,joint,split,start+axis*reach])
	draw_polyline(path,Color(INK,alpha*0.75),10,true)
	draw_polyline(path,Color(tint,alpha),6,true)
	draw_polyline(path,Color(HOT,alpha),2.5,true)
	draw_polyline(PoolVector2Array([joint,joint+(axis*0.14+cross_axis*0.24)*reach,
		joint+(axis*0.48+cross_axis*0.25)*reach]),Color(tint,alpha),3,true)


func _dial(point, r, phase, alpha, tint, teeth):
	for i in teeth:
		var axis = Vector2.UP.rotated(phase+TAU*i/float(teeth))
		var length = 17 if i%3==0 else 8
		draw_line(point+axis*(r-length),point+axis*(r+3),Color(INK,alpha),9,true)
		draw_line(point+axis*(r-length),point+axis*(r+3),Color(tint,alpha),4,true)
	for i in 3:
		var a = phase+i*TAU/3
		draw_arc(point,r-5,a,a+1.78,24,Color(tint,0.65*alpha),3,true)


func _draw():
	for fx in layers:
		var u = clamp(1.0-(fx.end-time)/fx.len,0.0,1.0)
		var a = (1.0-u*u)*(ProgressData.settings.projectile_opacity if fx.shot else ProgressData.settings.explosion_opacity)
		if a < 0.025:
			continue
		var r = fx.r*(1.0-0.68*(1-u)*(1-u))
		var at = fx.p
		var axis = Vector2.RIGHT.rotated(fx.dir)
		var perp = axis.tangent()
		var c = fx.c
		match fx.kind:
			"slice":
				var start = fx.dir-1.85+u*2.1
				for i in 9:
					var angle = start+i*0.18
					var start_pos = at+Vector2.RIGHT.rotated(angle)*r
					var end_pos = at+Vector2.RIGHT.rotated(angle+0.19)*r
					var w = 3+sin(i*PI/9)*17
					draw_line(start_pos,end_pos,Color(INK,a*0.8),w+5)
					draw_line(start_pos,end_pos,Color(c,a),w)
					draw_line(start_pos,end_pos,Color(HOT,a),w*0.35)
			"rail","punch":
				for signum in [-1,1]:
					var edge = at+perp*signum*10
					if fx.kind=="rail":
						_fork(edge,axis,r*1.3,c,a,signum)
					else:
						_shard(edge+axis*r*0.65,axis,r,9,c,a)
			"hive","nova","deed":
				var fan = 5 if fx.kind=="nova" else 3
				for i in fan:
					var way = axis.rotated((i-(fan-1)*0.5)*0.28)
					_shard(at+way*r*0.38,way,r*(1.05 if i==fan/2 else 0.62),8,c,a)
			"track":
				var end = at+axis*fx.r
				for side in [-1,1]:
					var offset = perp*side*18
					draw_line(at+offset,end+offset,Color(INK,a*0.72),7,true)
					draw_line(at+offset,end+offset,Color(c,a*0.8),3,true)
				for j in 4:
					var p = at.linear_interpolate(end,fmod(u*2+j*0.25,1.0))
					draw_polyline(PoolVector2Array([p+perp*18,p+axis*12,p-perp*18]),Color(HOT,a),3.0,true)
			"fault":
				for i in 7:
					var ray = axis.rotated(i*TAU/7+sin(i*3.7)*0.14)
					_fork(at+ray*25,ray,r*(0.94+0.12*sin(i*1.71)),c,a,1 if i%2 else -1)
					_shard(at+ray*r*0.77,ray.rotated(0.85),32,11,c,a)
			"branch":
				_fork(at,axis,r,c,a,1)
				_fork(at,axis.rotated(-1.76),r*0.7,c,a,-1)
			"clock","wheel":
				var spin = -u*TAU if fx.kind=="clock" else u*PI
				_dial(at,r,spin*0.5,a,c,12)
				if fx.kind=="clock":
					for hand in [0.52,0.86]:
						var tip = at+Vector2.UP.rotated(spin*hand)*r*hand
						draw_line(at,tip,Color(INK,a),10,true)
						draw_line(at,tip,Color(HOT,a),4,true)
					draw_circle(at,9,Color(c,a))
			"target","nest":
				var sides = 6 if fx.kind=="nest" else 4
				for i in sides:
					var angle = i*TAU/sides - u*0.72
					var way = Vector2.RIGHT.rotated(angle)
					if sides == 4:
						var pos = at+way*(fx.r*1.34-r*0.81)
						_shard(pos,-way,36,13,c,a)
						draw_arc(at,r,angle+0.18,angle+1.36,14,Color(c,a),5,true)
					else:
						var tip = at+way.rotated(TAU/6)*r
						draw_line(at+way*r,tip,Color(INK,a),10,true)
						draw_line(at+way*r,tip,Color(c,a),5,true)
			"petals","burst","shatter","jackpot":
				var n = 12 if fx.kind=="burst" else 8
				for i in n:
					var way = axis.rotated(i*TAU/n+u*0.31)
					var pos = at+way*r*(0.91 if i%2 else 0.67)
					if fx.kind=="petals" and i%2:
						for ray in [Vector2.RIGHT,Vector2.UP]:
							draw_line(pos-ray*14,pos+ray*14,Color(INK,a),12,true)
							draw_line(pos-ray*14,pos+ray*14,Color(HOT,a),6,true)
					elif fx.kind=="jackpot":
						_shard(pos,Vector2.UP,24,6,c,a)
						_shard(pos,Vector2.DOWN,24,6,c,a)
						draw_line(pos+Vector2.LEFT*14,pos+Vector2.RIGHT*14,Color(HOT,a),4,true)
					else:
						_shard(pos,way.rotated(0.6 if fx.kind=="shatter" else 0.0),min(70,r*0.34),13,c,a)
