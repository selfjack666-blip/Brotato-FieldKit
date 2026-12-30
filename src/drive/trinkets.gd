extends Reference
# Common shop items. Their actions live for one wave and use the original
# movement, pickups, damage and kill credit. They do not create free loot.
var a
var tracks=[]
var distance=0.0
var stop_at=0.0
const ECHO_TIME=1.5
var echo_at=null
var echo_until=0.0
var echo_check=0.0
var peg=null
var wire_until=-1.0
var wire_check=0.0
var wire_hits={}
var regain=0
var deadline=-1.0
var lens_side=0
var lens_ready=0.0
var lens_fire=false
var counter=0
var ignition=0
var spark=null
var hops=0
var fuse=0.0
var reignite=0.0


func _init(actor):
	a=actor


func _tier(key):
	return a.drive.arsenal.family_tier(key) if a.drive!=null else 0


func wound(value):
	regain=int(clamp(value,0,6))
	deadline=a.seconds+2.0


func kill(point):
	var d=point.distance_squared_to(a.pilot.global_position)
	if a.gear.has("wrap") and regain>0 and a.seconds<=deadline and d<=180*180:
		var paid=regain
		regain=0
		var hp=a.pilot.current_stats.health
		a._heal(paid)
		if hp<a.pilot.current_stats.health:
			a._credit("wrap",a.pilot.current_stats.health-hp)
			counter=_tier("ram")
		a._count("wrap")
	if a.gear.has("lens") and a.seconds>=lens_ready:
		var side=1 if d>=350*350 else (-1 if d<=180*180 else 0)
		if side and lens_side==-side:
			lens_ready=a.seconds+2.0
			lens_fire=true
			lens_side=0
		elif side:
			lens_side=side
	if a.gear.has("flint") and spark==null and a.seconds>=reignite:
		ignition=min(8,ignition+1)
		# Queue work for the next tick. No re-entry into native kill signals.
		if ignition==8:
			ignition=0
			spark=point
			hops=3
			fuse=a.seconds+0.12


func step(center,moved):
	if a.gear.has("fin"):
		_brake(center,moved)
	if a.gear.has("ruler"):
		_measure(center)
	if a.gear.has("loam") and a._timer("fruit_shot",2.0,2.0):
		_fruit()
	if counter>0:
		var punch=counter
		counter=0
		a.drive.arsenal._slam(center,punch,"wrap_ram")
	if lens_fire:
		lens_fire=false
		var rank=_tier("deed")
		a._strike("lens","mark",2 if rank>0 else 3,780,0.80)
		if rank>0 and a.drive.arsenal._release({"key":"deed","rank":rank,"source":"lens"}):
			a._count("lens_deed")
	if spark!=null and a.seconds>=fuse:
		_ignite()


func _contact():
	if _tier("rail")>0:
		a.drive.recharge(1.0)
		a._count("fin_rail")


func _echo():
	if echo_at==null:
		return
	if a.seconds>=echo_until:
		echo_at=null
		return
	if a.seconds<echo_check:
		return
	echo_check=a.seconds+0.10
	if a._strike("fin_echo","arc",1,360,1.0,false,false,echo_at,"fin")>0:
		echo_at=null
		_contact()


func _brake(center,moved):
	_echo()
	if a.seconds<stop_at:
		return
	if moved>0.4:
		distance=min(400.0,distance+moved)
		if tracks.empty() or tracks.back().distance_squared_to(center)>40*40:
			tracks.append(center)
			if tracks.size()>12:
				tracks.pop_front()
	elif a.held>=0.14:
		if distance>=400.0 and tracks.size()>=2:
			tracks.append(center)
			var damage=a._power("arc")*1.45
			var connected=false
			for i in range(1,tracks.size()):
				a._line(tracks[i-1]+Vector2.UP*12,tracks[i]+Vector2.UP*12,"arc")
			for enemy in a.spawner.get_all_enemies().duplicate():
				if not a._alive(enemy) or enemy.global_position.distance_squared_to(center)>760*760:
					continue
				for i in range(1,tracks.size()):
					var hit=Geometry.get_closest_point_to_segment_2d(enemy.global_position,tracks[i-1],tracks[i])
					if hit.distance_squared_to(enemy.global_position)<66*66:
						a._damage(enemy,damage,"fin")
						connected=true
						break
			# A clean hit already paid. A miss leaves one weaker, stationary
			# charge. The next brake replaces it, so charges never stack.
			echo_at=null
			if connected:
				_contact()
			else:
				echo_at=center
				echo_until=a.seconds+ECHO_TIME
				echo_check=a.seconds+0.16
			a._count("fin")
			stop_at=a.seconds+0.45
		tracks.clear()
		distance=0


func _measure(center):
	if peg==null:
		if a.held>=0.8:
			peg=center
			wire_until=-1.0
			wire_hits.clear()
			a._flash(peg,48,a.db.hues.rig)
		return
	if wire_until<0:
		if peg.distance_squared_to(center)>44*44:
			wire_until=a.seconds+3.0
			var rank=_tier("hive")
			if rank>0:
				a.drive.arsenal._deploy(peg,rank,1.0,630,"ruler")
				a._count("ruler_hive")
			a._count("ruler")
		return
	if a.seconds>=wire_until:
		peg=null
		wire_hits.clear()
		return
	if a.seconds<wire_check:
		return
	wire_check=a.seconds+0.075
	var tip=peg+(center-peg).clamped(580)
	var damage=a._power("rig")*1.2
	for enemy in a.spawner.get_all_enemies().duplicate():
		if not a._alive(enemy) or wire_hits.has(enemy.get_instance_id()):
			continue
		var contact=Geometry.get_closest_point_to_segment_2d(enemy.global_position,peg,tip)
		if contact.distance_squared_to(enemy.global_position)<=43*43:
			wire_hits[enemy.get_instance_id()]=true
			a._flash(contact,34,a.db.hues.rig)
			a._damage(enemy,damage,"ruler")
			a._count("wire_hit")


func _fruit():
	var count=0
	for pickup in a.world._consumables:
		if not is_instance_valid(pickup) or pickup.already_picked_up or not pickup.is_inside_tree() or pickup.consumable_data==null:
			continue
		if not pickup.consumable_data.my_id_hash in [Keys.consumable_fruit_hash,Keys.consumable_poisoned_fruit_hash,Keys.consumable_mutant_fruit_hash,Keys.consumable_meca_fruit_hash,Keys.consumable_mutation_fruit_hash]:
			continue
		if a._strike("loam","bloom",1,545,0.52,false,false,pickup.global_position)>0:
			a.bursts.emit("petals",pickup.global_position,42,a.db.hues.bloom,0.35)
			count+=1
			if count>=3:
				return
	if _tier("sickle")>0:
		for sprout in a.growth:
			if sprout.ready<=a.seconds and sprout.expires>a.seconds:
				if a._strike("loam_sickle","bloom",1,545,0.52,false,false,sprout.pos,"loam")>0:
					a.bursts.emit("petals",sprout.pos,42,a.db.hues.bloom,0.35)
					count+=1
					if count>=3:
						break


func _ignite():
	var point=spark
	hops-=1
	# Death signals from this blast are deferred to the next physics
	# tick. Do not let a chain pay for another chain, even in a horde.
	reignite=a.seconds+0.12
	if hops==2 and _tier("nova")>0:
		for i in a.shells.size():
			if point.distance_squared_to(a.shells[i].pos)<=310*310:
				a._detonate(i)
				a._count("flint_nova")
				break
	a._burst(point,108,"fuse",0.65,"flint")
	a._count("flint")
	var target=a._target(point,295) if hops>0 else null
	if target==null:
		spark=null
	else:
		spark=target.global_position
		a._line(point,spark,"fuse")
		fuse=a.seconds+0.24


func paint(center):
	var opacity=ProgressData.settings.projectile_opacity
	if opacity<=0:
		return
	var ink=Color(a.INK,opacity)
	# A charged brake shows two short vanes behind the runner. They
	# vanish on release, leaving the flash itself to describe the hit.
	if distance>=400 and tracks.size()>1:
		var dir=tracks[-2].direction_to(center)
		var side=dir.tangent()
		var light=Color(a.db.hues.arc,opacity)
		for i in 2:
			var point=center-dir*(42+13*i)+Vector2(0,-8)
			for sign_value in [-1,1]:
				var end=point-dir*10+side*12*sign_value
				a.draw_line(point,end,ink,7,true)
				a.draw_line(point,end,light,3.5,true)
	if echo_at!=null and a.seconds<echo_until:
		var pos=echo_at+Vector2(0,-10)
		var arc=Color(a.db.hues.arc,opacity)
		var end_angle=2*PI*(echo_until-a.seconds)/ECHO_TIME-PI/2
		a.draw_circle(pos,16,ink)
		a.draw_arc(pos,15,-PI/2,end_angle,24,arc,3,true)
		for bit in [[3,-9,-5,1],[-5,1,5,-1],[5,-1,-3,9]]:
			a.draw_line(pos+Vector2(bit[0],bit[1]),pos+Vector2(bit[2],bit[3]),arc,3,true)
	if peg!=null:
		var gold=Color(a.db.hues.rig,opacity)
		if wire_until>a.seconds:
			var span=(center-peg).clamped(580)
			var cross=span.normalized().tangent()*5
			a.draw_line(peg,peg+span,ink,6,true)
			a.draw_line(peg,peg+span,gold,3,true)
			for i in range(1,int(span.length()/80)+1):
				var notch=peg+span.normalized()*80*i
				a.draw_line(notch-cross,notch+cross,ink,5,true)
				a.draw_line(notch-cross,notch+cross,gold,2,true)
			# The ring runs down over the actual three-second window.
			a.draw_arc(peg,19,-PI/2,-PI/2+TAU*min(1.0,(wire_until-a.seconds)/3.0),24,gold,3,true)
		a.draw_line(peg+Vector2(0,7),peg+Vector2(0,-22),ink,9,true)
		a.draw_line(peg+Vector2(0,4),peg+Vector2(0,-19),gold,4,true)
		a.draw_circle(peg+Vector2(0,-14),10,ink)
		a.draw_circle(peg+Vector2(0,-14),6,gold)
	if regain>0 and a.seconds<deadline:
		var until=-PI/2+PI*(deadline-a.seconds)
		a.draw_arc(center,44,-PI/2,until,28,ink,6,true)
		a.draw_arc(center,44,-PI/2,until,28,Color(a.db.hues.bloom,opacity),3,true)
