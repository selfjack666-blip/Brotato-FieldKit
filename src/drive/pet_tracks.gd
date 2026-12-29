extends Node2D

# One paint surface per player, between floor effects and the skill HUD.
# Geometry captures world positions at impact, never enemy references.
const LIMIT = 24
const BLACK = Color("#1b1626")
const WHITE = Color("#fff8d9")
const BLUE = Color("#49defa")
const HONEY = Color("#ffc139")
const LIME = Color("#96ef5d")
const SCARLET = Color("#ff4358")
const LILAC = Color("#ba83ff")
const SILVER = Color("#cee7ff")
const LENGTH = {"volt":0.38, "aegis":0.44, "tuber":0.58, "maw":0.41, "magnet":0.46,
	"blister":0.34,"jaw":0.32,"blade":0.32,"pounce":0.24,"bloom":0.53}
var layers = []
var now = 0.0
var channels = []
var voice_ready = {}
var clips = {}
var last_audio = -1.0


func configure(book):
	clips = book.sounds
	z_index = -8
	if AudioServer.get_bus_index("Sound")>=0:
		for _i in 3:
			var voice = AudioStreamPlayer.new()
			voice.bus = "Sound"
			voice.volume_db = -15.5
			add_child(voice)
			channels.append(voice)


func step(clock):
	now = clock
	if layers.empty():
		return
	for i in range(layers.size()-1,-1,-1):
		if clock>=layers[i].end:
			layers.remove(i)
	update()


func stop_all():
	layers.clear()
	for voice in channels:
		voice.stop()
	hide()


func paint(kind,at,points,big=false,reach=0.0):
	if layers.size()>=LIMIT:
		layers.pop_front()
	layers.append({"kind":kind, "p":at, "targets":points.duplicate(), "big":big, "r":reach,
		"end":now+LENGTH[kind], "len":LENGTH[kind]})
	if now-last_audio>0.065 and now>=voice_ready.get(kind,0) and clips.has(kind):
		for voice in channels:
			if not voice.playing:
				voice.stream=clips[kind]
				voice.volume_db=-13.5 if big else -16.5
				voice.play()
				voice_ready[kind]=now+0.27
				last_audio=now
				break
	update()


func _stroke(path,hue,a,w):
	draw_polyline(path,Color(BLACK,a*0.85),w+4,true)
	draw_polyline(path,Color(hue,a),w,true)
	draw_polyline(path,Color(WHITE,a*0.92),max(1.5,w*0.32),true)


func _star(at,r,hue,a,spin=0.0):
	if r<0.6:
		return
	var rays=PoolVector2Array()
	for i in 8:
		rays.append(at+Vector2.UP.rotated(spin+TAU*i/8.0)*r*(1.0 if i%2==0 else 0.27))
	draw_colored_polygon(rays,Color(hue,a))
	draw_circle(at,r*0.28,Color(WHITE,a))


func _zap(p,q,u,a,big):
	var side=p.direction_to(q).tangent()
	var points=PoolVector2Array([p])
	for n in range(1,8):
		var lateral=(7+8*sin(u*14+n*1.7))*(1 if n%2 else -1)
		var knot=p.linear_interpolate(q,n/8.0)+side*lateral
		points.append(knot)
		if n==3 or n==5:
			draw_line(knot,knot+side*(27+u*33)*(1 if n==3 else -1),Color(BLUE,a),3.5,true)
	points.append(q)
	_stroke(points,BLUE,a,10.5 if big else 7.5)
	_star(q,37+15*sin(u*PI),WHITE,a,0.15+u*0.48)
	for n in 4:
		var ray=Vector2.UP.rotated(n*PI/2.0+u*0.8)
		draw_line(q+ray*(14+u*34),q+ray*(36+u*42),Color(BLUE,a),5,true)


func _plate(p,q,foes,u,a):
	var axis=p.direction_to(q)
	if axis==Vector2.ZERO:
		axis=Vector2.RIGHT
	var r=50+23*sin(PI*u)
	var polygon=PoolVector2Array()
	for n in 6:
		polygon.append(q+axis.rotated(n*TAU/6.0+0.15)*r)
	draw_colored_polygon(polygon,Color(HONEY,a*0.23))
	polygon.append(polygon[0])
	_stroke(polygon,HONEY,a,7)
	for n in range(1,foes.size()):
		var dest=foes[n]
		var edge=q.linear_interpolate(dest,min(1.0,u*6.0+0.2))
		_stroke(PoolVector2Array([q,edge]),HONEY,a,5)
		_star(dest,30,HONEY,a,u)
	_star(q,45*(1.1-u),WHITE,a,0.32)
	for n in 6:
		var v=axis.rotated(n*TAU/6)
		var at=q+v*(r+u*47)
		draw_line(at,at+v*19,Color(HONEY,a),6,true)


func _vine(p,q,u,a):
	var s=p.direction_to(q).tangent()
	var path=PoolVector2Array()
	var root=p.linear_interpolate(q,clamp((u-0.49)*2.5,0.0,1.0))
	for i in 19:
		var frac=i/18.0
		var at=root.linear_interpolate(q,frac)+s*sin(PI*frac)*sin(8*frac+10*u)*24
		path.append(at)
		if i==6 or i==12:
			var side=1 if i==6 else -1
			draw_colored_polygon(PoolVector2Array([at,at+s*side*28+s.tangent()*21,at+s*side*9-s.tangent()*7]),Color(LIME,a))
		if abs(frac-(1-u))<0.037:
			draw_circle(at,10,Color(WHITE,a))
	if u<0.86:
		_stroke(path,LIME,a,9)
	_jaws(q,u,a,LIME,68)
	var plus=p.linear_interpolate(q,pow(1.0-u,2))
	draw_line(plus-Vector2(14,0),plus+Vector2(14,0),Color(LIME,a),9,true)
	draw_line(plus-Vector2(0,14),plus+Vector2(0,14),Color(LIME,a),9,true)


func _jaws(q,u,a,hue,size):
	var gap=pow(max(0.0,1.0-u*2.8),2)*size*0.53
	for signum in [-1,1]:
		var arc=PoolVector2Array()
		for i in 13:
			var x=(i-6)/6.0
			var pos=q+Vector2(x*size,(gap+(1-x*x)*size*0.4)*signum)
			arc.append(pos)
			if i%2==1:
				var t=signum*(16+size*0.1)*(1.25-abs(x)*0.5)
				var w=size*0.112
				var tri=PoolVector2Array([pos-Vector2(w,0),pos+Vector2(w,0),pos-Vector2(x*4.0,t)])
				draw_colored_polygon(tri,Color(WHITE,a))
				tri.append(tri[0])
				draw_polyline(tri,Color(BLACK,a),2.5,true)
		_stroke(arc,hue,a,9)


func _claws(q,r,u,a):
	_jaws(q,u,a,SCARLET,min(125,r*0.63))
	for n in 3:
		var start=Vector2.UP.rotated(0.8+n*0.14)
		var mid=q+Vector2(39*(n-1),3)
		var arc=PoolVector2Array()
		for i in 9:
			var t=i/8.0
			arc.append(mid+start*r*(0.9-1.72*t+0.15-u*.45)+start.tangent()*r*.17*sin(t*PI))
		_stroke(arc,SCARLET,a,9.5-6*u)
	if u>0.18:
		_star(q,49*(1-u),WHITE,a,0.3)

func _pull(p,targets,u,a):
	for i in targets.size():
		var q=targets[i]
		var side=p.direction_to(q).tangent()
		var end=q.linear_interpolate(p,1.0-pow(1.0-u,2))
		var bend=side*(27 if i%2==0 else -27)*sin(PI*u)
		end+=bend
		var pts=PoolVector2Array([p,p.linear_interpolate(end,0.45)-bend,end])
		if u<0.88:
			draw_polyline(pts,Color(LILAC,0.7*a),3.0,true)
		var gem=PoolVector2Array()
		for j in 4:
			gem.append(end+Vector2.UP.rotated(j*PI*0.5+u*PI*2)*12.0)
		draw_colored_polygon(gem,Color(HONEY,a))
		_star(end,8,WHITE,a)
	for n in 3:
		var t=fmod(u+n/3.0,1.0)
		draw_arc(p,27+(1-t)*55,u*TAU+n*2.0,u*TAU+n*2.0+1.76,20,Color(LILAC,a),4,true)


func _blade(p,q,u,a):
	var at=p.linear_interpolate(q,min(1,u*5))
	var axis=p.direction_to(q)
	draw_line(p,at,Color(LILAC,0.7*a),7,true)
	for j in 3:
		var angle=TAU*j/3.0+u*12
		draw_arc(at,38,angle,angle+1.58,19,Color(BLACK,a),12,true)
		draw_arc(at,38,angle,angle+1.58,19,Color(LILAC,a),7,true)
		_star(at+Vector2.RIGHT.rotated(angle)*38,17,WHITE,a,angle)
	_star(at,26,HONEY,a,axis.angle()+u*6)


func _draw():
	for fx in layers:
		var u=clamp(1.0-(fx.end-now)/fx.len,0.0,1.0)
		var opacity=ProgressData.settings.pet_opacity
		if fx.kind in ["maw","jaw","blister"]:
			opacity*=ProgressData.settings.explosion_opacity
		else:
			opacity*=ProgressData.settings.projectile_opacity
		var a=opacity*clamp((1-u)*2.6,0.0,1.0)
		if a<0.02:
			continue
		var p=fx.p
		var q=fx.targets[0]
		match fx.kind:
			"volt":
				for i in fx.targets.size():
					var endpoint=fx.targets[i]
					_zap(p,endpoint,u,a*(1.0 if i<3 else 0.84),fx.big)
					p=endpoint
			"aegis":
				_plate(p,q,fx.targets,u,a)
			"tuber":
				_vine(p,q,u,a)
			"bloom":
				for dest in fx.targets:
					var leaf=p.linear_interpolate(dest,u)+Vector2.UP*100*sin(PI*u)
					_star(leaf,24,LIME,a,u*TAU)
			"pounce":
				var side=p.direction_to(q).tangent()
				for i in [-1,1]:
					var off=side*16*i
					draw_line(p+off,p.linear_interpolate(q,u)+off,Color(SCARLET,0.8*a),5,true)
			"maw":
				_claws(q,fx.r,u,a)
			"jaw":
				_jaws(q,u,a,HONEY,76)
			"magnet":
				_pull(p,fx.targets,u,a)
			"blade":
				_blade(p,q,u,a)
			"blister":
				for i in 7:
					var v=Vector2.UP.rotated(i*TAU/7.0+u*0.6)
					var at=q+v*fx.r*(0.32+u*0.68)
					draw_circle(at,13*(1-u)+4,Color(BLACK,a))
					draw_circle(at,11*(1-u)+3,Color(HONEY,a))
					_star(at,22*(1-u),WHITE,a,u*TAU)
