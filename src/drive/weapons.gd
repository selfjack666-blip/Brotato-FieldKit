extends Node2D

# A volley is counted once by the native weapon, independent of pellet,
# piercing or bouncing counts. Counters belong to this particular instance.
const PERIOD = {"rail":4, "hive":4, "sickle":4, "ram":4, "deed":6, "nova":3}
const SIZE = {"rail":77, "hive":73, "sickle":87, "ram":70, "deed":81, "nova":80}
var actor
var drive
var guns = {}
var sentries = []
var queued = []
var refresh_at = 0.0


func configure(host, mobility):
	actor = host
	drive = mobility
	_bind_weapons()


func _bind_weapons():
	var active = {}
	for gun in actor.pilot.current_weapons:
		if not is_instance_valid(gun):
			continue
		var key = actor.db.arm_ids.get(gun.weapon_id,"")
		if key.empty():
			continue
		var id = gun.get_instance_id()
		active[id] = true
		if guns.has(id):
			continue
		var texture = actor.db.tex_cache[key+"_hand"]
		texture.set_size_override(Vector2.ONE*SIZE[key])
		gun._original_sprite = texture
		gun.sprite.texture = texture
		if gun is RangedWeapon:
			gun.not_throwned_projectile_texture = texture
		gun.update_highlighting()
		guns[id] = {"gun":gun,"key":key,"shots":0,"rank":int(gun.tier)+1}
	for id in guns.keys():
		if not active.has(id):
			guns.erase(id)


func _slam(at, rank, kind):
	var radius = 166+19*rank
	var armor = max(0,actor._stat(Keys.stat_armor_hash))
	var bonus = WeaponService.apply_damage_bonus(int(armor*(1.5+0.5*rank)),actor.slot) if armor>0 else 0
	var power = actor._power("guard")*(1.0+rank*0.25) + bonus
	actor._flash(at,radius,actor.db.hues.guard)
	actor.bursts.emit("fault",at,radius,actor.db.hues.guard,0.42,actor.seconds*0.9)
	for enemy in actor.spawner.get_all_enemies().duplicate():
		if actor._alive(enemy) and at.distance_squared_to(enemy.global_position) <= radius*radius:
			actor._damage(enemy,power)
	actor._count(kind)


func on_dash():
	var detonate = false
	for info in guns.values():
		if info.key=="rail":
			actor._strike("rail_chain","arc",3+info.rank,590,1.4+0.35*info.rank,true)
		if info.key=="nova":
			detonate = true
	if detonate and not actor.shells.empty():
		for i in range(actor.shells.size()-1,-1,-1):
			actor._detonate(i)
		actor._count("nova_dash")


func on_landing(at):
	for info in guns.values():
		if info.key=="ram":
			_slam(at,info.rank,"ram_land")


func _trigger(info):
	var key = info.key
	var rank = info.rank
	var here = actor.pilot.global_position
	match key:
		"rail":
			drive.recharge(1.0)
			actor._count("rail_cycle")
		"hive":
			if sentries.size() >= 12:
				sentries.pop_front()
			sentries.append({"pos":here+Vector2(0,-15),"rank":rank,"next":actor.seconds,
				"left":3,"expire":actor.seconds+3.5})
			actor.bursts.emit("nest",here,92,actor.db.hues.rig,0.32)
			actor._count("hive")
		"sickle":
			actor._plant(here,"sickle")
		"ram":
			_slam(here,rank,"ram")
		"deed","nova":
			if queued.size()<12:
				queued.append({"key":key,"rank":rank,"expire":actor.seconds+1.2})


func _release(info):
	var origin = actor.pilot.global_position
	var snipe = info.key=="deed"
	var target = actor._target(origin,1080 if snipe else 620,[],snipe)
	if target==null:
		return false
	var at = target.global_position
	if snipe:
		actor._line(origin,at,"mark")
		actor.bursts.emit("target",at,105,actor.db.hues.mark,0.32)
		actor._flash(at,56,actor.db.hues.mark)
		var power = actor._power("mark")*(2.0+0.55*info.rank)
		actor._damage(target,power)
		actor._count("deed")
		if not actor._alive(target) or target.current_stats.health<=0:
			actor._pay(3)
			actor._count("debt")
	else:
		actor._drop(at,0.68,1.3+0.37*info.rank,"nova")
	return true


func step():
	var now = actor.seconds
	if now>=refresh_at:
		_bind_weapons()
		refresh_at = now+0.35
	for info in guns.values():
		if not is_instance_valid(info.gun) or info.gun.is_queued_for_deletion():
			continue
		var n = info.gun._nb_shots_taken
		if n!=info.shots:
			actor.bursts.fire(info)
			if int(n/PERIOD[info.key]) > int(info.shots/PERIOD[info.key]):
				_trigger(info)
			info.shots = n
	for i in range(queued.size()-1,-1,-1):
		if now >= queued[i].expire or _release(queued[i]):
			queued.remove(i)
	if not sentries.empty():
		for i in range(sentries.size()-1,-1,-1):
			var hive = sentries[i]
			if now >= hive.next:
				if actor._strike("hive_fire","rig",1,630,0.9+0.4*hive.rank,false,false,hive.pos)>0:
					hive.left -= 1
				hive.next = now+0.42
			if hive.left<=0 or now>=hive.expire:
				sentries.remove(i)
		update()


func _draw():
	for hive in sentries:
		var at = hive.pos
		var ink = actor.INK
		var lit = actor.db.hues.rig
		var shape = PoolVector2Array()
		for i in 7:
			shape.append(at+Vector2.RIGHT.rotated(i*TAU/6)*23)
		draw_colored_polygon(shape,ink)
		draw_polyline(shape,lit,3,true)
		for i in 3:
			var offset = Vector2.UP.rotated(i*TAU/3)*10
			draw_circle(at+offset,6,lit if i<hive.left else Color("#535367"))
			if i<hive.left:
				draw_circle(at+offset-Vector2(1.5,1.5),2.5,actor.LIGHT)
