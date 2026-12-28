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
var species_size = {"volt":67,"aegis":69,"tuber":68,"maw":72,"magnet":69,"blister":66}


func _enter_tree():
	radio = get_tree().get_nodes_in_group("fieldkit_radio")[0]
	# Share the small version across waves and instances. Never resize the
	# full-resolution inventory icon or read it back from the GPU per wave.
	var key = species+"_sprite"
	if not radio.tex_cache.has(key):
		var tex = ImageTexture.new()
		var art = radio.objects[species].icon.get_data()
		art.resize(species_size[species],species_size[species],Image.INTERPOLATE_LANCZOS)
		art.generate_mipmaps()
		tex.create_from_image(art,Texture.FLAG_FILTER | Texture.FLAG_MIPMAPS)
		radio.tex_cache[key]=tex
	$Animation/Sprite.texture = radio.tex_cache[key]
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


func _strike(target,damage,lane):
	if actor._alive(target):
		actor._line(global_position+Vector2.UP*23,target.global_position+Vector2.UP*16,lane)
		actor._damage(target,damage)
		flash_left = 0.26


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
	if not loaded:
		last = pos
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
	if species=="volt":
		travel = 420.0 if dashed else min(420.0, travel+walked)
	if species=="maw" and dashed:
		bite_extra = true
		timer = 0.0
	if rush:
		if global_position.distance_squared_to(aim) < 32*32 or now>=sprint_until:
			_bite()
	if not rush:
		var angle = phase + sin(1.55*now + phase)*0.29
		if species=="aegis":
			angle = phase + now*1.85
		goal = pos + Vector2.RIGHT.rotated(angle)*(148.0 if species=="aegis" else 120.0)
		if species=="magnet" and now<sprint_until:
			goal = aim
		var bounds = ZoneService.get_current_zone_rect().grow(-38)
		goal.x = clamp(goal.x,bounds.position.x,bounds.end.x)
		goal.y = clamp(goal.y,bounds.position.y,bounds.end.y)
	var walking = _current_movement.length_squared()>1
	var bounce = 4.0 if not walking else 9.0
	if species in ["blister","volt"]:
		sprite.offset.y = -14.0+sin(6.0*now+phase)*5.0
	elif rush:
		sprite.offset.y = -24.0*sin(PI*clamp((sprint_until-now)/0.36,0.0,1.0))
	else:
		sprite.offset.y = -abs(sin((11 if walking else 4)*now+phase))*bounce
	if abs(_current_movement.x)>8:
		sprite.flip_h = _current_movement.x<0
	sprite.rotation = (0.12 if rush else 0.055)*sin(now*9.0+phase)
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
				_feed()
			"maw":
				_leap()
			"magnet":
				_collect()
			"blister":
				_spit()
	if flash_left>0:
		flash_left = max(0.0,flash_left-delta)
		sprite.self_modulate = Color.white.linear_interpolate(Color(1.55,1.55,1.55),flash_left*3.0)
	if species=="aegis" or flash_left>0 or rush:
		update()


func _chain():
	if travel<420:
		return
	var used = []
	var where = global_position
	var power = _pet_damage(5,[[Keys.stat_elemental_damage_hash,0.85]])
	for _i in 3:
		var enemy = actor._target(where,520,used)
		if enemy==null:
			break
		used.append(enemy)
		var dest = enemy.global_position
		actor._line(where+Vector2.UP*20,dest+Vector2.UP*15,"arc")
		actor._damage(enemy,power)
		where = dest
	if not used.empty():
		timer = 0.32
		travel = 0
		flash_left = 0.26
		actor._count(species)


func _intercept():
	var center = keeper.global_position
	var best = null
	var limit = 205*205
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
	timer = 1.6
	actor._line(global_position,where,"rig")
	actor._flash(where,104,tint)
	var enemy = actor._target(where,805)
	if enemy!=null:
		_strike(enemy,_pet_damage(14,[[Keys.stat_engineering_hash,1.8]]),"rig")
	flash_left = 0.26
	actor._count(species)


func _feed():
	var enemy = actor._target(global_position,510)
	if enemy==null:
		return
	_strike(enemy,_pet_damage(8,[[Keys.stat_harvesting_hash,0.5]]),"bloom")
	if keeper.current_stats.health < keeper.max_stats.health:
		actor._heal(2)
	else:
		actor._plant(keeper.global_position,"tuber_seed")
	actor._count(species)
	timer = 6.0


func _leap():
	var foe = actor._target(keeper.global_position,480)
	if foe==null:
		return
	aim = foe.global_position
	goal = aim
	sprint_until = actor.seconds+0.36
	rush = true
	actor._line(global_position+Vector2.UP*19,aim,"guard")


func _bite():
	rush = false
	var power = _pet_damage(10,[[Keys.stat_melee_damage_hash,1.2],[Keys.stat_armor_hash,0.8]])
	for unit in actor.spawner.get_all_enemies().duplicate():
		if actor._alive(unit) and global_position.distance_squared_to(unit.global_position)<149*149:
			actor._damage(unit,power)
	actor._flash(global_position,149,tint)
	actor._count("maw_dash" if bite_extra else species)
	flash_left = 0.26
	bite_extra = false
	timer = 2.4


func _collect():
	var picked = 0
	var receiver = keeper
	if RunData.get_player_effect_bool(Keys.stat_has_lootworm_hash,player_index) and is_instance_valid(actor.spawner.lootworms[player_index]):
		receiver = actor.spawner.lootworms[player_index]
	for gold in actor.world._active_golds:
		if not is_instance_valid(gold) or gold.already_picked_up or is_instance_valid(gold.attracted_by):
			continue
		if global_position.distance_squared_to(gold.global_position)>740*740:
			continue
		aim = gold.global_position
		actor._line(global_position+Vector2.UP*15,aim,"mark")
		gold.attracted_by = receiver
		gold.set_physics_process(true)
		actor._count(species)
		supplies += 1
		picked += 1
		if picked>=3:
			break
	if picked>0:
		flash_left = 0.26
		sprint_until = actor.seconds+0.28
		timer = 0.8
		if supplies>=6:
			supplies -= 6
			if actor.drive!=null:
				actor.drive.recharge(1.0)
				actor._count("magnet_charge")


func _spit():
	var foe = actor._target(global_position,725)
	if foe==null:
		return
	var spot = foe.global_position
	var other = actor._target(spot,340,[foe])
	var second = other.global_position if other!=null else spot+Vector2(72,0)
	actor._line(global_position,spot,"fuse")
	actor._drop(spot,0.8,1.25,"blister_bomb")
	actor._drop(second,1.15,1.25,"blister_bomb")
	actor._count(species)
	flash_left = 0.26
	timer = 3.0


func _draw():
	if not loaded or _end_of_wave or dead or species!="aegis":
		return
	if timer<0.14 or flash_left>0:
		var center = Vector2.UP*24
		var angle = (global_position-keeper.global_position).angle()
		var hue = Color(tint,0.78*ProgressData.settings.pet_opacity)
		draw_arc(center,39,angle-0.90,angle+0.90,17,hue,4.0,true)
