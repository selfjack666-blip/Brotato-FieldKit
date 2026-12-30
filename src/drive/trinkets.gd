extends Reference
# Common shop items. Their actions live for one wave and use the original
# movement, pickups, damage and kill credit. They do not create free loot.
var a
var tracks=[]
var distance=0.0
var stop_at=0.0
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
		if rank>0 and a.drive.arsenal._release({"key":"deed","rank":rank}):
			a._count("lens_deed")
	if spark!=null and a.seconds>=fuse:
		_ignite()


func _brake(center,moved):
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
						a._damage(enemy,damage)
						connected=true
						break
			if connected and _tier("rail")>0:
				a.drive.recharge(1.0)
				a._count("fin_rail")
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
				a.drive.arsenal._deploy(peg,rank)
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
			a._damage(enemy,damage)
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
				if a._strike("loam_sickle","bloom",1,545,0.52,false,false,sprout.pos)>0:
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
	a._burst(point,108,"fuse",0.65)
	a._count("flint")
	var target=a._target(point,295) if hops>0 else null
	if target==null:
		spark=null
	else:
		spark=target.global_position
		a._line(point,spark,"fuse")
		fuse=a.seconds+0.24


func paint(center):
	if distance>=400:
		a.draw_line(center+Vector2(-16,6),center+Vector2(16,6),a.db.hues.arc,4,true)
	if peg!=null:
		a.draw_circle(peg,10,a.INK)
		a.draw_circle(peg,6,a.db.hues.rig)
		if wire_until>a.seconds:
			var tip=peg+(center-peg).clamped(580)
			a.draw_line(peg,tip,a.INK,6,true)
			a.draw_line(peg,tip,a.db.hues.rig,3,true)
	if regain>0 and a.seconds<deadline:
		a.draw_arc(center,44,-PI/2,-PI/2+PI*(deadline-a.seconds),20,a.db.hues.bloom,3,true)
