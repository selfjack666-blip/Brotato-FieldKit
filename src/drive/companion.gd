extends "res://entities/units/pet/pet.gd"

# PetEffect takes care of acquisition, saving, removal, spawning, opacity,
# highlights and pet-count effects. This script owns a companion's behaviour.
export(String) var species = ""
var radio
var actor
var keeper
var travel = 0.0
var last = Vector2.ZERO
var timer = 0.8
var phase = 0.0
var tick = 0.0
var goal = Vector2.ZERO
var sprint_until = 0.0
var rush = false
var bite_extra = false
var supplies = 0
var seen_dash = 0
var seen_rewind = 0
var flash_left = 0.0
var aim = Vector2.ZERO
var loaded = false
var tint
var intercept_until = -1.0
var blocks_left = 0
var heavy_bite = false
var blast_at = -1.0
var blast_center = Vector2.ZERO
var poses = []
var pose_index = 0
var action_at = -5.0
var action_length = 0.45
var facing_left = false
var winding = false
var trained = false
var snip_at = 0.0
var second_at = -1.0
var second_pos = Vector2.ZERO
var second_power = 0.0
var blades = 0
var blade_at = 0.0
var foot_pos=Vector2.ZERO
var stride=0.0
var walking=false
var altitude=0.0
var lean=0.0
var look_at_time=0.0
var leap_at=0.0


func _enter_tree():
	radio = get_tree().get_nodes_in_group("fieldkit_radio")[0]
	poses = radio.pet_book(species)
	$Animation/Sprite.texture = poses[0] if not poses.empty() else radio.objects[species].icon
	mirror_sprite_with_movement = false
	tint = radio.hues[radio.entries[species].lane]
	phase = radio.pets.find(species)*TAU/6.0
	timer = 0.45 + radio.pets.find(species)*0.19


func update_target():
	if player_index>=0 and player_index<players_ref.size():
		keeper = players_ref[player_index]
		current_target = keeper


func get_current_target() -> Vector2:
	return goal


func get_movement() -> Vector2:
	if not loaded or _end_of_wave:
		return Vector2.ZERO
	if global_position.distance_squared_to(goal)<100:
		return Vector2.ZERO
	return goal - global_position


func get_move_speed() -> float:
	var speed = .get_move_speed()
	if rush:
		return 1560.0
	if is_instance_valid(keeper) and global_position.distance_squared_to(keeper.global_position)>295*295:
		return max(760.0, speed*1.8)
	return speed


func _pet_damage(base, amounts):
	var scale = WeaponService._apply_beast_master_weapon_scaling_stat_effects(amounts,player_index)
	scale = WeaponService._apply_weapon_scaling_stat_effects(scale,player_index)
	var flat = WeaponService.apply_scaling_stats_to_damage(int(base+RunData.current_wave*0.75),scale,player_index)
	return WeaponService.apply_damage_bonus(flat,player_index)


func _mouth():
	return sprite.to_global(sprite.offset+Vector2(-31 if facing_left else 31,0))


func _face(at):
	if abs(at.x-global_position.x)>3:
		facing_left=at.x<global_position.x
	sprite.flip_h=facing_left


func _action(at,length=0.47):
	_face(at)
	action_at=actor.seconds
	action_length=length
	flash_left=0.18
	winding=false
	actor._count("pose_"+species)


func _pose(now):
	if poses.empty():
		return
	var index=int(floor(now*8.0+phase))%4
	var age=now-action_at
	if winding:
		index=4+int(clamp((0.125-timer)*24.0,0,2))
	elif rush:
		index=5 if sprint_until-now>0.31 else 7
	elif age<action_length:
		index=7+int(clamp(floor(9.0*age/action_length),0,8))
	elif species=="volt" and travel>=_capacity()*0.78:
		index=4+int(clamp((travel/_capacity()-0.78)*10,0,2))
	else:
		if walking or species in ["blister","volt"]:
			index=16+int(floor(stride*8.0))%8
		if walking and abs(_current_movement.x)>8:
			facing_left=_current_movement.x<0
		elif not walking and now>=look_at_time:
			look_at_time=now+0.55
			var target=actor._target(global_position,380)
			if target!=null:
				_face(target.global_position)
	sprite.flip_h=facing_left
	if index!=pose_index:
		pose_index=index
		sprite.texture=poses[index]


# Grounded pets plant alternating feet as the body advances. Flying
# companions flap in place. Windup and attack always take precedence.
func _gait(now,delta):
	var step=global_position-foot_pos
	foot_pos=global_position
	walking=step.length_squared()>0.15 and not rush
	var flying=species in ["volt","blister"]
	if flying:
		stride+=delta*((3.8 if walking else 2.6) if species=="volt" else 1.8)
	elif walking:
		stride+=min(step.length()/102.0,delta*5.1)
	stride=fposmod(stride,1.0)
	altitude=0.0
	if flying:
		altitude=18.0+sin(stride*TAU-0.4)*6.5
	elif rush:
		var t=clamp((now-leap_at)/max(0.01,sprint_until-leap_at),0.0,1.0)
		altitude=4.0*t*(1.0-t)*38.0
	elif walking:
		altitude=2.8*abs(sin(stride*TAU))
	var dir=-1 if facing_left else 1
	var age=now-action_at
	var kick=sin(clamp(age/0.19,0,1)*PI)
	var dip=-4 if winding else 0
	var body_tilt=clamp(step.x*0.011,-0.13,0.13) if walking else 0.0
	lean=lerp(lean,body_tilt,min(1.0,delta*13.0))
	sprite.offset=Vector2(-dir*kick*4.0,-8.0-altitude-dip)
	sprite.rotation=lean+dir*(0.11*kick+(0.018 if walking else 0.009)*sin(2*TAU*stride))


func _capacity():
	return 210.0 if trained else 420.0


func _wind(radius):
	var prey=actor._target(global_position,radius)
	if prey==null:
		return
	_face(prey.global_position)
	winding=true
	timer=0.125


func _paint(kind,origin,targets,big=false,radius=0):
	if not targets.empty() and is_instance_valid(actor.pet_tracks):
		actor.pet_tracks.paint(kind,origin,targets,big,radius)


func fieldkit_assist(owner_actor,key,focus):
	# An assist belongs to the matching, live pet. All timers use the wave
	# clock. No enemies, projectiles or callbacks survive a scene change.
	if key!=species or not loaded or actor!=owner_actor or keeper!=owner_actor.pilot:
		return false
	if dead or _pending_die or _end_of_wave or not actor._valid():
		return false
	var lane = radio.entries[species].lane
	var here = keeper.global_position
	actor._line(here,global_position,lane)
	actor.bursts.emit("jackpot",global_position,90,tint,0.35)
	flash_left = 0.30
	match species:
		"volt":
			_chain(true)
		"aegis":
			intercept_until = actor.seconds+3.0
			blocks_left = 3
			timer = 0.0
		"tuber":
			var sites = []
			for side in [-1,1]:
				var pos = actor.drive.bounded(here+Vector2(side*164,0))
				actor._plant(pos,"assist_seed")
				actor.growth.back().ready = actor.seconds
				sites.append(pos)
			_action(here)
			_paint("bloom",_mouth(),sites,true)
		"maw":
			heavy_bite = true
			if not rush:
				timer = 0.0
		"magnet":
			var pulled = _collect(9,1200)
			actor.totals.events["assist_pull"] = actor.totals.events.get("assist_pull",0)+pulled
		"blister":
			_action(focus)
			blast_center = focus
			blast_at = actor.seconds+1.0
			actor._line(global_position,focus,lane)
			actor.bursts.emit("target",focus,153,tint,0.97)
	return true


func _physics_process(delta: float) -> void:
	if dead or _pending_die or _end_of_wave or not is_instance_valid(keeper) or keeper.dead:
		return
	if not is_instance_valid(actor):
		actor = get_tree().current_scene.get_node_or_null("FieldKitPilot"+str(player_index))
		if actor==null:
			return
	if not actor._valid():
		return
	var now = actor.seconds
	var pos = keeper.global_position
	if blast_at>=0 and now>=blast_at:
		blast_at = -1.0
		var scale = clamp(1.0+Utils.get_stat(Keys.explosion_size_hash,player_index)/100.0,0.4,3.0)
		actor._burst(blast_center,252.0*scale,"fuse",1.8)
		actor._count("assist_blast")
	if not loaded:
		last = pos
		foot_pos=global_position
		stride=phase/TAU
		trained = actor.gear.has(radio.entries[species].gear)
		loaded = true
	var dashed = actor.totals.events.get("dash",0) > seen_dash
	var recalled = actor.totals.events.get("rewind",0) > seen_rewind
	seen_dash = actor.totals.events.get("dash",0)
	seen_rewind = actor.totals.events.get("rewind",0)
	var walked = 0.0 if recalled else min(60.0,last.distance_to(pos))
	last = pos
	if recalled:
		if species=="tuber":
			timer = 0.0
		elif species=="blister":
			for i in range(actor.shells.size()-1,-1,-1):
				actor._detonate(i)
			actor._count("blister_recall")
			if trained:
				timer = 0.0
	if species=="volt":
		travel = _capacity() if dashed else min(_capacity(), travel+walked)
	if species=="aegis" and now>=snip_at:
		_snip()
	if species=="magnet" and blades>0 and now>=blade_at:
		_blade()
	if second_at>=0 and now>=second_at:
		second_at=-1.0
		_bite_area(second_pos,224,second_power)
		actor._count("chewtoy")
	if species=="maw" and dashed:
		bite_extra = true
		timer = 0.0
	if rush:
		if global_position.distance_squared_to(aim) < 32*32 or now>=sprint_until:
			_bite()
	if not rush:
		var angle = phase + sin(1.55*now+phase)*(0.16 if species in ["volt","blister"] else 0.0)
		if species=="aegis":
			angle = phase + now*1.85
		goal = pos + Vector2.RIGHT.rotated(angle)*(148.0 if species=="aegis" else 120.0)
		if species=="magnet" and now<sprint_until:
			goal = aim
		var bounds = ZoneService.get_current_zone_rect().grow(-38)
		goal.x = clamp(goal.x,bounds.position.x,bounds.end.x)
		goal.y = clamp(goal.y,bounds.position.y,bounds.end.y)
	_gait(now,delta)
	timer -= delta
	if not rush and timer<=0:
		timer = 0.12
		match species:
			"volt":
				_chain()
			"aegis":
				timer = 0.06
				_intercept()
			"tuber":
				if winding:
					winding=false
					_feed()
				else:
					_wind(510)
			"maw":
				_leap()
			"magnet":
				_collect()
			"blister":
				if winding:
					winding=false
					_spit()
				else:
					_wind(725)
	_pose(now)
	if flash_left>0:
		flash_left = max(0.0,flash_left-delta)
		sprite.self_modulate = Color.white.linear_interpolate(Color(1.55,1.55,1.55),flash_left*3.0)
	update()


func _chain(extra = false):
	if not extra and travel<_capacity():
		return
	var used = []
	var chain = []
	var where = global_position
	var power = _pet_damage(5,[[Keys.stat_elemental_damage_hash,0.85]])
	var jumps = (6 if extra else 3)+(3 if trained else 0)
	for _i in jumps:
		var enemy = actor._target(where,520,used)
		if enemy==null:
			break
		used.append(enemy)
		var dest = enemy.global_position
		chain.append(dest+Vector2.UP*15)
		actor._damage(enemy,power)
		if extra:
			actor._count("assist_zap")
		where = dest
	if not used.empty():
		_action(chain[0],0.36)
		_paint("volt",_mouth(),chain,extra)
		if not extra:
			timer = 0.32
			travel = 0
		flash_left = 0.26
		actor._count(species)


func _intercept():
	var center = keeper.global_position
	var best = null
	var rapid = blocks_left>0 and actor.seconds<intercept_until
	var limit = 330*330 if rapid else 205*205
	for bullet in actor.world._enemy_projectiles.get_children():
		if not (bullet is EnemyProjectile) or not bullet.visible or not bullet._hitbox.active:
			continue
		var dist = center.distance_squared_to(bullet.global_position)
		if dist < limit:
			limit = dist
			best = bullet
	if best==null:
		return
	var where = best.global_position
	# Resolve through the enemy's hitbox so its own return-to-pool callback
	# and any special hit behaviour still run, just as with native shields.
	best._hitbox.hit_something(self,0)
	timer = 0.55 if trained else 1.6
	if rapid:
		blocks_left -= 1
		actor._count("assist_block")
		if blocks_left>0:
			timer = 0.10
	var used = []
	var points = [where]
	_action(where,0.35)
	for _i in (3 if trained else 1):
		var enemy = actor._target(where,805,used)
		if enemy==null:
			break
		used.append(enemy)
		points.append(enemy.global_position+Vector2.UP*16)
		actor._damage(enemy,_pet_damage(14,[[Keys.stat_engineering_hash,1.8]]))
		actor._count("aegis_bolt")
	_paint("aegis",_mouth(),points,rapid)
	flash_left = 0.26
	actor._count(species)


func _snip():
	snip_at=actor.seconds+0.18
	var target=actor._target(global_position,161)
	if target==null:
		return
	var dest=target.global_position+Vector2.UP*17
	_action(dest,0.38)
	_paint("jaw",_mouth(),[dest])
	actor._damage(target,_pet_damage(7,[[Keys.stat_engineering_hash,1.0]]))
	actor._count("aegis_snip")
	snip_at=actor.seconds+2.0


func _feed():
	var enemy = actor._target(global_position,510)
	if enemy==null:
		return
	var target=enemy.global_position+Vector2.UP*18
	_action(target,0.49)
	_paint("tuber",_mouth(),[target])
	actor._damage(enemy,_pet_damage(8,[[Keys.stat_harvesting_hash,0.5]]))
	var hurt=keeper.current_stats.health < keeper.max_stats.health
	if hurt:
		actor._heal(4 if trained else 2)
	if not hurt or trained:
		actor._plant(keeper.global_position,"tuber_seed")
	actor._count(species)
	timer = (3.0 if trained else 6.0)-0.125


func _leap():
	var foe = actor._target(keeper.global_position,480)
	if foe==null:
		return
	aim = foe.global_position
	goal = aim
	leap_at=actor.seconds
	sprint_until = actor.seconds+clamp(aim.distance_to(global_position)/1560.0,0.11,0.36)
	rush = true
	_face(aim)
	_paint("pounce",_mouth(),[aim])


func _bite():
	rush = false
	var power = _pet_damage(10,[[Keys.stat_melee_damage_hash,1.2],[Keys.stat_armor_hash,0.8]])
	_action(aim,0.41)
	_bite_area(global_position,224 if trained else 149,power)
	if trained:
		second_at=actor.seconds+0.30
		second_pos=global_position
		second_power=power
	if heavy_bite:
		heavy_bite = false
		actor._burst(global_position,232.0,"guard",1.6)
		actor._count("assist_slam")
	actor._count("maw_dash" if bite_extra else species)
	flash_left = 0.26
	bite_extra = false
	timer = 2.4


func _bite_area(pos,radius,power):
	for unit in actor.spawner.get_all_enemies().duplicate():
		if actor._alive(unit) and pos.distance_squared_to(unit.global_position)<radius*radius:
			actor._damage(unit,power)
	_paint("maw",pos,[pos+Vector2.UP*16],heavy_bite,radius)


func _collect(limit = 3, radius = 740):
	var picked = 0
	var paths = []
	if trained and limit==3:
		limit = 6
	var receiver = keeper
	if RunData.get_player_effect_bool(Keys.stat_has_lootworm_hash,player_index) and is_instance_valid(actor.spawner.lootworms[player_index]):
		receiver = actor.spawner.lootworms[player_index]
	for gold in actor.world._active_golds:
		if not is_instance_valid(gold) or gold.already_picked_up or is_instance_valid(gold.attracted_by):
			continue
		if global_position.distance_squared_to(gold.global_position)>radius*radius:
			continue
		aim = gold.global_position
		paths.append(aim)
		gold.attracted_by = receiver
		gold.set_physics_process(true)
		actor._count(species)
		supplies += 1
		picked += 1
		if picked>=limit:
			break
	if picked>0:
		_action(aim)
		_paint("magnet",_mouth(),paths,picked>3)
		flash_left = 0.26
		sprint_until = actor.seconds+0.28
		timer = 0.8
		var threshold = 3 if trained else 6
		while supplies>=threshold:
			supplies -= threshold
			blades = min(3,blades+1)
			if actor.drive!=null:
				actor.drive.recharge(1.0)
				actor._count("magnet_charge")
	return picked


func _blade():
	blade_at=actor.seconds+0.16
	var enemy=actor._target(global_position,856)
	if enemy==null:
		return
	blades-=1
	var target=enemy.global_position+Vector2.UP*17
	_action(target,0.38)
	_paint("blade",_mouth(),[target])
	actor._damage(enemy,_pet_damage(12,[[Keys.stat_luck_hash,0.38],[Keys.stat_ranged_damage_hash,1.1]]))
	actor._count("magnet_blade")


func _spit():
	var foe = actor._target(global_position,725)
	if foe==null:
		return
	var spot = foe.global_position
	var other = actor._target(spot,340,[foe])
	var second = other.global_position if other!=null else spot+Vector2(72,0)
	_action(spot,0.56)
	var points = [spot,second]
	if trained:
		points.append(spot+Vector2(-95,-45))
		points.append(spot+Vector2(95,45))
	for i in points.size():
		if actor.shells.size()>=actor.MAX_SHELLS:
			break
		var where=points[i]
		if actor.drive!=null:
			where=actor.drive.bounded(where)
		actor._drop(where,[0.8,1.15,0.94,1.29][i],1.25,"blister_bomb")
		actor.shells.back().launch = _mouth()
	actor._count(species)
	flash_left = 0.26
	timer = 3.0-0.125


func _draw():
	if not loaded or _end_of_wave or dead or not is_instance_valid(keeper):
		return
	var shade=clamp(1.0-altitude/92.0,0.42,1.0)
	draw_set_transform(Vector2(0,2),0.0,Vector2(1,0.27))
	draw_circle(Vector2.ZERO,31*shade,Color(0.09,0.05,0.09,0.34*shade*ProgressData.settings.pet_opacity))
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	if species=="aegis" and (timer<0.14 or flash_left>0):
		var center = Vector2.UP*24
		var angle = (global_position-keeper.global_position).angle()
		var hue = Color(tint,0.78*ProgressData.settings.pet_opacity)
		draw_arc(center,39,angle-0.90,angle+0.90,17,hue,4.0,true)
