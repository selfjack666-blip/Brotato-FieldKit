extends Node2D
# One floor layer under Entities. The pilot also paints the moving parts on
# its own canvas. These snapshots contain no actors, timers or gameplay RNG.
enum Part { CLOUD, BOLT, HUB, GUN, FLOWER, LEAF, GLOVE, STONE, JAW, BRASS, ROCKET, SMOKE, GRIP, SCOPE, BARREL, FLARE }
const DURATION = {"arc":1.08, "rig":5.0, "bloom":2.24, "guard":0.96, "mark":0.81, "fuse":1.64}
const INK = Color("#22192c")
const HOT = Color("#fffad9")
const GOLD = Color("#ffcd43")
const CYAN = Color("#52ecff")
const GREEN = Color("#9bfa6b")
const RED = Color("#ff5263")
const VIOLET = Color("#d18aff")
const ORANGE = Color("#ff8027")
const OUTLINE = Color("#51344c")
var impact_time = 0.0
var impact_reach = 0.0
var atlas
var lane = ""
var birth = 0.0
var age = 0.0
var origin = Vector2.ZERO
var points = []
var guns = []
var fireworks = []
var hops = []
var beat = 0.0
var inside = true
var paid = false


func begin(key, now, center, path, barrels, delay, radius):
	impact_reach = radius
	impact_time = delay
	lane = key
	birth = now
	age = 0.0
	origin = center
	points = path
	beat = 0.0
	inside = true
	paid = false
	hops = [0.0] if lane=="arc" else []
	fireworks.clear()
	guns.clear()
	if lane == "rig":
		for i in barrels:
			var angle = [-2.8, -0.34, -PI/2][i]
			guns.append({"turn":angle, "previous":angle, "shot":-1.0})
	update()


func clear_cast():
	lane = ""
	points = []
	hops.clear()
	guns.clear()
	fireworks.clear()
	update()


func step(now):
	if lane.empty():
		return
	age = now - birth
	if age >= DURATION[lane]:
		clear_cast()
	else:
		update()


func _ease(t):
	var v = clamp(t, 0.0, 1.0)
	return 1.0-(1.0-v)*(1.0-v)


func _fade(t, start, end):
	return clamp((end-t)/(end-start), 0.0, 1.0)


func _part(canvas, index, pos, size, angle, opacity, scale_xy = Vector2.ONE):
	if opacity < 0.025 or size < 0.5:
		return
	var tile = Vector2(index%4, index>>2)*192.0
	canvas.draw_set_transform(pos,angle,scale_xy)
	canvas.draw_texture_rect_region(atlas, Rect2(-Vector2.ONE*size*0.5,Vector2.ONE*size),
		Rect2(tile,Vector2(192,192)),Color(1,1,1,opacity))
	canvas.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)


func _streak(canvas, a, b, tint, width, opacity):
	canvas.draw_line(a,b,Color(INK,opacity*0.8),width+5,true)
	canvas.draw_line(a,b,Color(tint,opacity),width,true)
	canvas.draw_line(a,b,Color(HOT,opacity),width*0.34,true)


func _glint(canvas, p, angle, size, tint, opacity):
	if size < 0.6 or opacity < 0.025:
		return
	var u = Vector2.RIGHT.rotated(angle)*size
	var v = u.tangent()*0.72
	var a = (u+v)*0.19
	var b = (u-v)*0.19
	canvas.draw_colored_polygon(PoolVector2Array([p+u,p+a,p+v,p-b,p-u,p-a,p-v,p+b]),Color(tint,opacity))
	canvas.draw_line(p-u*0.63,p+u*0.63,Color(HOT,opacity),3.5,true)


func _draw():
	match lane:
		"arc":
			_storm(ProgressData.settings.projectile_opacity)
		"rig":
			_crossfire(ProgressData.settings.projectile_opacity)
		"bloom":
			_garden(ProgressData.settings.explosion_opacity)
		"guard":
			_quake(ProgressData.settings.explosion_opacity)
		"mark":
			_scope(ProgressData.settings.explosion_opacity)
		"fuse":
			_salute(ProgressData.settings.explosion_opacity)


func paint(canvas, center):
	if lane.empty():
		return
	var beam = ProgressData.settings.projectile_opacity
	var blast = ProgressData.settings.explosion_opacity
	match lane:
		"arc":
			_cloud(canvas,beam)
		"rig":
			_turrets(canvas,center,beam)
		"bloom":
			_harvest(canvas,blast)
		"mark":
			_snipe(canvas,beam)



# A new spark appears only when Battle resolves the next link.
func jump(position_hit, now):
	if lane=="arc" and points.size()<9:
		points.append(position_hit)
		hops.append(now-birth)


func bloom_beat(now, in_range):
	beat = now-birth
	inside = in_range
func _bolt(start, end, strength, phase):
	if strength<0.03 or start.distance_squared_to(end)<2:
		return
	var side = start.direction_to(end).tangent()
	var width = min(23.0,start.distance_to(end)*0.13)
	var path = PoolVector2Array([start])
	for k in range(1,7):
		var offset = (0.7+0.4*sin(phase*6.0+k*5.3))*width
		path.append(start.linear_interpolate(end,k/7.0)+side*(offset if k%2 else -offset))
	path.append(end)
	draw_polyline(path,Color(INK,0.85*strength),17,true)
	draw_polyline(path,Color(CYAN,strength),12,true)
	draw_polyline(path,Color(HOT,strength),5,true)
	var tip = path[3]+side*width*2.6+(end-start)*0.19
	draw_polyline(PoolVector2Array([path[3],tip,tip-side*width*0.3+(end-start)*0.14]),
		Color(CYAN,strength),4,true)


func _storm(opacity):
	if opacity<0.025:
		return
	var here = origin+Vector2.UP*36
	var frame = floor(age*21.0)
	_bolt(origin+Vector2.UP*185,here,opacity*_fade(age,0.24,0.47),frame)
	for i in points.size():
		var at = points[i]
		var t = age-hops[i]
		var alpha = opacity*_fade(t,0.09,0.32)
		_bolt(here,at,alpha,i+frame)
		here = at
		if t<0.0 or t>0.48:
			continue
		if i%3==0:
			_bolt(at+Vector2(50,-170),at,alpha*0.78,frame+i)
		var power = _fade(t,0.1,0.48)
		_glint(self,at,0.65+t,62*power,CYAN,opacity*power)
		for j in 3:
			var dir = Vector2.RIGHT.rotated(i*2.4+j*TAU/3)
			_part(self,Part.BOLT,at+dir*(18+66*_ease(t/0.45)),37*power,i+j,opacity*power)


func _cloud(canvas,opacity):
	var t = age/0.91
	var scale_up = 0.62+0.38*_ease(age/0.14)
	var pos = origin+Vector2(sin(17*age)*5,-158-31*scale_up-19*t*t)
	var alpha = opacity*_fade(t,0.48,1.0)
	for side in [-1,1]:
		var puff = pos+Vector2(side*(51+36*t),6+10*sin(age*13+side))
		_part(canvas,Part.CLOUD,puff,75*scale_up,side*0.18,alpha*0.85)
		_part(canvas,Part.BOLT,puff+Vector2(side*(12+t*15),51+31*t),47*scale_up,side*0.4,alpha)
	_part(canvas,Part.CLOUD,pos,147*scale_up,-0.09+sin(19*age)*0.08,alpha)
	for i in points.size():
		var dt = age-hops[i]
		if dt>=0 and dt<0.36:
			var at = points[i]+Vector2(15,-43-52*dt)
			_glint(canvas,at,-1.05+dt,29*_fade(dt,0.06,0.36),GOLD,opacity)



# Crossfire. An idle barrel swivels but has no recoil, flash or spent casing.
func _mount(i, center):
	var extension = min(_ease(age/0.18),_ease((DURATION.rig-age)/0.16))
	var dir = [-1.0,1.0,0.0][i]
	return center+Vector2(dir*(48+49*extension),(-143 if i==2 else -92)+sin(8*age+i)*4)


func _aim(gun):
	var u = 0.85+0.15*_ease((age-gun.shot)/0.05)
	return lerp_angle(gun.previous,gun.turn,u)


func fire(i, center, target):
	var gun = guns[i]
	var base = _mount(i,center)
	gun.previous = _aim(gun)
	gun.turn = base.direction_to(target).angle()
	gun.shot = age
	gun.from = base+base.direction_to(target)*46
	gun.to = target


func _crossfire(opacity):
	if opacity<0.025:
		return
	for gun in guns:
		var t = age-gun.shot
		if t<0.0 or t>0.2:
			continue
		var alpha = opacity*_fade(t,0.063,0.20)
		var u = _ease(t/0.16)
		var start = gun.from.linear_interpolate(gun.to,0.9*u)
		_streak(self,start,gun.to,GOLD,9*alpha,alpha)
		_glint(self,gun.to,0.9,47*alpha,ORANGE,alpha)


func _turrets(canvas, center, opacity):
	if opacity<=0.025:
		return
	var spread = min(0.52+0.48*_ease(age/0.15),_fade(age,4.88,5.0))
	for i in guns.size():
		var gun = guns[i]
		var base = _mount(i,center)
		var aim = _aim(gun)
		var axis = Vector2.RIGHT.rotated(aim)
		var flip = -1.0 if i==0 else 1.0
		var elapsed = age-gun.shot
		var kick = _fade(elapsed,0.03,0.19)
		var joint = center+Vector2(0,-60 if i<2 else -78)
		var elbow = base+Vector2(-flip*26,32) if i<2 else base+Vector2(0,28)
		_streak(canvas,joint,elbow,OUTLINE,10,opacity*spread)
		_streak(canvas,elbow,base,OUTLINE,10,opacity*spread)
		_part(canvas,Part.HUB,base,63*spread,flip*(0.13+kick*0.48),opacity)
		var slide = base+axis*(26-16*kick)*spread
		_part(canvas,Part.GUN,slide,70*spread,aim,opacity)
		if kick>0:
			var nozzle = slide+axis*30*spread
			_part(canvas,Part.FLARE,nozzle+axis*31*kick,67*kick,aim,opacity)
			_streak(canvas,nozzle,nozzle+axis*57*kick,ORANGE,6*kick,opacity*kick)
		if elapsed<0.32:
			var t = elapsed/0.32
			var casing = base+Vector2(flip*(14+t*52),127*t*t-103*t)
			_part(canvas,Part.BRASS,casing,26,flip*(t*6.1-0.3),opacity*_fade(t,0.54,1.0))



# Spring Tide. Germination is a wave spreading over the real pulse radius.
# Returning seeds start at the sprouts harvested by this cast only.
func _garden(opacity):
	if opacity<=0.025:
		return
	var a = opacity*_fade(age,1.82,2.23)
	var elapsed = age-beat
	var pulse = _fade(elapsed,0.04,0.39)
	if pulse>0.01:
		var ring = 315*(1.0-0.81*_ease(elapsed/0.39))
		draw_arc(origin,ring,0,TAU,64,Color(HOT,pulse*a),5,true)
		if inside and beat>0.0:
			for side in [-1,1]:
				var at = origin+Vector2(71*side,-52-131*elapsed)
				for dir in [Vector2.RIGHT,Vector2.UP]:
					draw_line(at-dir*18,at+dir*18,Color(INK,pulse*a),15,true)
					draw_line(at-dir*18,at+dir*18,Color(GREEN,pulse*a),8,true)
	var r = 315*_ease(age/0.34)
	for i in 10:
		var angle = i*TAU/10
		draw_arc(origin,max(1.0,r),angle+0.03,angle+0.54,16,Color(GREEN,a*0.75),7,true)
		var t = clamp((age-0.025*(i%3))/0.38,0.0,1.0)
		if t<=0.0:
			continue
		var direction = Vector2.RIGHT.rotated(angle+0.17)
		var side = direction.tangent()
		var vine = PoolVector2Array()
		for j in 11:
			var u = j*0.1*_ease(t)
			var at = origin+direction*(36+236*u)+side*sin(u*7+age*2)*27*u
			vine.append(at)
			if j in [4,7]:
				var s = 1 if j==4 else -1
				_part(self,Part.LEAF,at+side*s*16,66*_ease(t*1.8),angle+0.54-s*0.87,a)
		draw_polyline(vine,Color(INK,a*0.83),12,true)
		draw_polyline(vine,Color(GREEN,a),6,true)
		var head = vine[10]
		var growing = _ease((t-0.22)*1.6)
		if i%2==0:
			_part(self,Part.FLOWER,head,(69+22*pulse+9*sin(age*12+i))*growing,angle-1.2*growing,a)
		else:
			_part(self,Part.LEAF,head,73*growing,angle+0.44,a)


func _harvest(canvas,opacity):
	if age>=0.91 or opacity<0.025:
		return
	var alpha = opacity*_fade(age,0.41,0.90)
	for pt in points:
		var v = _ease(age/0.52)
		for j in 5:
			var u = max(0.0,v-j*0.045)
			var at = pt.linear_interpolate(origin,u)+Vector2.UP*(121*sin(u*PI)+31*u)
			if j==0:
				_part(canvas,Part.FLOWER,at,75-27*u,3*u,alpha*_fade(u,0.86,1.0))
			else:
				canvas.draw_circle(at,11-j,Color(GREEN,alpha*_fade(u,0.64,1.0)*0.87))
	for i in 9:
		var t = clamp(age/0.88-i%3*0.04,0.0,1.0)
		var flower = origin+Vector2.RIGHT.rotated(i*TAU/9+1.2*t)*(45+126*t)
		var at = flower+Vector2(0,-4*t*(1-t)*(89+32*sin(i*3.51)))
		_part(canvas,Part.LEAF,at,42+22*sin(t*PI),i+4.8*t,alpha,Vector2(1,0.58+0.4*cos(8*t+i)))
		_glint(canvas,at+Vector2(16,12),PI/2,19,Color("#fff467"),alpha)



# One large gauntlet. The knuckles reach the floor exactly on the physics
# deadline. Draw behind units so a player can still see incoming projectiles.
func _quake(opacity):
	if opacity<0.025:
		return
	var t = age-impact_time
	var fall = clamp(age/impact_time,0.0,1.0)
	var depth = fall*fall
	var at = origin
	var flash = opacity*_fade(t,0.09,0.36)
	var reach = impact_reach
	# The shadow and short marks show the locked impact zone before touchdown.
	if t<0.08:
		draw_set_transform(at,0,Vector2(1,0.32))
		draw_circle(Vector2.ZERO,81+depth*81,Color(INK,0.52*flash))
		draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
		for i in 8:
			var angle = i*TAU/8
			draw_arc(at,reach,angle-0.16,angle+0.16,10,Color(RED,0.73*flash),6,true)
	if t>=0:
		var spread = _ease(t/0.23)
		var fade = opacity*_fade(t,0.32,0.77)
		for i in 11:
			var axis = Vector2.RIGHT.rotated(i*TAU/11.0+0.12*sin(i*3.6))
			var side = axis.tangent()
			var span = reach*spread*(0.72+0.22*sin(i*1.19))
			var elbow = at+axis*span*0.54+side*19
			var path = PoolVector2Array([at+axis*22,at+axis*span*0.33-side*13,elbow,
				at+axis*span*0.69-side*7,at+axis*span])
			draw_polyline(path,Color(INK,fade),17,true)
			draw_polyline(path,Color(RED,fade),9,true)
			draw_polyline(path,Color(GOLD,fade),3.5,true)
			draw_line(elbow,elbow+(axis+side)*span*0.20,Color(INK,fade),6,true)
		for i in 9:
			var start = i*TAU/9.0+0.03
			var r = reach*(0.21+0.79*spread)
			draw_arc(at,r,start,start+0.56,12,Color(INK,flash),19,true)
			draw_arc(at,r,start,start+0.56,12,Color(ORANGE,flash),13,true)
			draw_arc(at,r-4,start,start+0.56,12,Color(HOT,flash),6,true)
		for i in 14:
			var axis = Vector2.RIGHT.rotated(i*TAU/14+0.17)
			var u = clamp(t/(0.37+0.10*sin(i)),0.0,1.0)
			var base = at+axis*(73+(148+54*sin(i*4.0))*_ease(u))
			var height = 4*u*(1-u)*(50+42*sin(i*1.29))
			var dust = opacity*_fade(t,0.28,0.63)
			draw_circle(base,11,Color(INK,0.46*dust))
			_part(self,Part.STONE,base+Vector2.UP*height,31+12*sin(i),i+u*6.0,dust)
	# The fist compresses on contact, rebounds once, then lifts off.
	var recoil = sin(24*t)*exp(-t*10.0) if t>0.0 else 0.0
	var lift = _ease((t-0.26)/0.21) if t>0.26 else 0.0
	var size = 229.0+71.0*depth
	var squash = 0.0 if t<0.0 else 0.22*_fade(t,0.018,0.1)
	var ground = at+Vector2(0,12-343*(1.0-depth)-39*recoil-lift*128)
	var pos = ground+Vector2.UP*size*0.43*(1.0-squash)
	var alpha = opacity*_fade(t,0.27,0.45)*clamp(0.38+fall*4.0,0.0,1.0)
	if t<0.055:
		for i in 9:
			var h = 42+67*abs(sin(i*0.926))
			var p = pos+Vector2((i-4)*34,27-61*abs(sin(i*1.14)))
			_streak(self,p,p+Vector2.UP*h,RED,8.0,alpha*0.7)
	_part(self,Part.GLOVE,pos,size,0.11*(1.0-fall)-0.05*recoil,alpha,Vector2(1.0+squash*0.5,1.0-squash))
	if t>=0 and t<0.51:
		for side in [-1,1]:
			for k in 3:
				var u = clamp((t-k*0.032)/0.36,0.0,1.0)
				var at_smoke = at+Vector2(side*(71+k*31+80*u),22-k*19-u*u*71)
				_part(self,Part.SMOKE,at_smoke,(89-k*12)*_ease(u*3.8),side*u,opacity*_fade(u,0.24,1.0))
			_glint(self,at+Vector2(side*(114+74*_ease(t/0.27)),-24),0.67,78*flash,GOLD,flash)



# Cash Out. The reticle closes on the saved hit position, even on a kill.
func _scope(opacity):
	if opacity<0.025:
		return
	var at = points[0]
	var lock = _ease(age/0.16)
	var release = _ease((age-0.18)/0.39)
	var alpha = opacity*_fade(age,0.35,0.7)
	var r = 167-117*lock+110*release
	for i in 4:
		var angle = i*PI/2+0.56*(1.0-lock)-0.32*release
		var dir = Vector2.RIGHT.rotated(angle)
		draw_arc(at,r,angle+0.20,angle+1.37,16,Color(INK,alpha),12,true)
		draw_arc(at,r,angle+0.20,angle+1.37,16,Color(VIOLET,alpha),6,true)
		_streak(self,at+dir*21,at+dir*(r-14),VIOLET,5,alpha)
		_part(self,Part.JAW,at+dir*(r+16),72+15*lock,angle+PI/2,alpha)
	for i in 12:
		var aim = Vector2.RIGHT.rotated(i*TAU/12+0.11)
		draw_line(at+aim*159,at+aim*175,Color(VIOLET,alpha*0.76),5,true)


func _snipe(canvas,opacity):
	if opacity<0.025:
		return
	var start = origin+Vector2.UP*37
	var end = points[0]+Vector2.UP*16
	var delta = end-start
	var dir = delta.normalized()
	var flip = 1.0 if dir.x>=0 else -1.0
	var u = clamp(age/0.56,0.0,1.0)
	var recoil = sin(PI*clamp(age/0.27,0.0,1.0))
	var aim = dir.angle()-flip*(0.27*recoil+0.59*_ease((age-0.34)/0.24))
	var axis = Vector2.RIGHT.rotated(aim)
	var side = dir.tangent()
	var s = clamp(delta.length()/285.0,0.46,1.0)
	var base = start+dir*(40+28*s-26*s*recoil)
	var mirror = Vector2(1,flip)
	var gun_alpha = opacity*_fade(age,0.31,0.55)
	var alpha = opacity*_fade(age,0.12,0.36)
	var fire = start+dir*min(39.0+128*s,delta.length()*0.68)
	if alpha>0.025 and delta.length()>1:
		_streak(canvas,fire,end,VIOLET,14*alpha,alpha)
		for i in [-1,1]:
			var offset = side*i*(8+36*age)
			canvas.draw_line(fire.linear_interpolate(end,0.22)+offset,
				fire.linear_interpolate(end,0.84)+offset,Color(VIOLET,alpha),4,true)
	if delta.length()>1:
		var breech = base+axis*(61-13*recoil)*s
		var optic = base+(axis*17+axis.tangent()*flip*(27+6*recoil))*s
		_part(canvas,Part.SCOPE,optic,50*s,aim,gun_alpha,mirror)
		_part(canvas,Part.BARREL,breech,82*s,aim,gun_alpha,mirror)
		_part(canvas,Part.GRIP,base,83*s,aim,gun_alpha,mirror)
		_part(canvas,Part.FLARE,breech+axis*64*s,79*s,aim,opacity*_fade(age,0.06,0.17))
		var eject = start+dir*(36+s*22)+Vector2(-flip*119*u,-51-278*u+367*u*u)
		_part(canvas,Part.BRASS,eject,36,flip*(0.4+8*u),opacity*_fade(u,0.65,1.0))
	var t = _ease(age/0.32)
	for i in [-1,1]:
		var cross_axis = Vector2.RIGHT.rotated(-PI/4+i*0.88)
		var radius = 47+87*t
		var p = end+cross_axis*(radius-46)
		var q = end+cross_axis*radius
		if alpha>0.025:
			_streak(canvas,p,q,VIOLET,10,alpha)
			_streak(canvas,2*end-p,2*end-q,VIOLET,10,alpha)
	_glint(canvas,end,-PI/4,66*_fade(age,0.07,0.27),GOLD,alpha)
	if paid and age>0.13:
		# Four gold ticks fly back to the gun for the four refunded seconds.
		for i in 4:
			var v = clamp((age-0.13-0.045*i)/0.49,0.0,1.0)
			var tick = end.linear_interpolate(start,v)+Vector2.UP*(49+i*17)*sin(PI*v)
			_glint(canvas,tick,v*PI,28*sin(PI*v),GOLD,opacity)



# Finale. Live shells drive their own flight and the actual detonation
# starts each flower. An early detonation cannot leave a phantom rocket.
func rocket(canvas, at, remaining, radius, fuse):
	var opacity = ProgressData.settings.explosion_opacity
	if opacity<0.025:
		return
	canvas.draw_arc(at, radius, 0, TAU, 52, Color(ORANGE,opacity*0.45), 3, true)
	canvas.draw_arc(at, radius, -PI/2, -PI/2 + TAU*remaining, 48, Color(HOT,opacity*0.62), 3, true)
	var local_time = age-max(0.0,fuse-0.30)
	if local_time<0.0:
		return
	var t = _ease(local_time/0.25)
	var axis = origin.direction_to(at)
	var tail = origin+Vector2.UP*40
	var pt = at
	for j in 8:
		var u = max(0.0,t-j*0.038)
		var pos = tail.linear_interpolate(at,u)+Vector2.UP*(126*sin(u*PI))
		if j==0:
			pt = pos
		elif local_time<0.30:
			canvas.draw_circle(pos,15-j,Color(ORANGE,opacity*(1-0.11*j)*_fade(local_time,0.21,0.30)))
			canvas.draw_circle(pos,8-j,Color(HOT,opacity))
	_part(canvas,Part.ROCKET,pt,74+7*sin(age*23),axis.x*(0.41+0.28*sin(t*PI)),opacity)
	_glint(canvas,pt+Vector2(-axis.x*9,35),PI/2,14+(1.0-remaining)*19,GOLD,opacity)


func ignite(at, radius, now):
	if fireworks.size()<6:
		fireworks.append({"at":at,"r":radius,"start":now-birth})
		update()


func _salute(opacity):
	if opacity<0.025:
		return
	var colors = [GOLD,RED,CYAN,ORANGE,GREEN,VIOLET]
	for i in fireworks.size():
		var event = fireworks[i]
		var t = clamp((age-event.start)/0.56,0.0,1.0)
		if t>=1.0:
			continue
		var tint = colors[i]
		var alpha = opacity*_fade(t,0.32,1.0)
		var r = event.r*_ease(t*1.52)
		var point = event.at
		if r>0.1:
			draw_arc(point,r,0,TAU,44,Color(tint,alpha*0.78),4,true)
		var reach = min(event.r,204.0)
		_glint(self,point,0.9,79*_fade(t,0.02,0.45),HOT,alpha)
		for j in 12:
			var dir = Vector2.RIGHT.rotated(j*PI/6+i*1.91)
			var span = reach*(0.94 if j%2 else 0.68)
			var p = point+dir*span*_ease(t-0.21)+Vector2.DOWN*45*max(0.0,t-0.21)*max(0.0,t-0.21)
			var q = point+dir*span*_ease(t)+Vector2.DOWN*45*t*t
			var c = tint if j%2 else GOLD
			if t>0.02:
				_streak(self,p,q,c,7,alpha)
			_glint(self,q,j*0.3+3*t,17,c,alpha)
