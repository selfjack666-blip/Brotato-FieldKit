extends Node2D
# One short-lived actor per participating player. The containing main scene
# frees it, the HUD, signal connections, projectiles and timers as a unit.
const DAMAGE_ARGS = preload("res://entities/units/unit/take_damage_args.gd")
const INK = Color("#171325")
const LIGHT = Color("#fffce6")
const COOLDOWN = 14.0
const MAX_FX = 70
const MAX_SHELLS = 32
const SLAM_DELAY = 0.18
const SLAM_RADIUS = 296.0
const LINK_INTERVAL = 0.07
const GARDEN_RADIUS = 315.0
const GARDEN_BEAT = 0.9
const SALUTE_FIRST = 0.30
const SALUTE_INTERVAL = 0.14
# Godot 3 uses button 9 for clicking the right stick (not the trigger).
var db
var world
var pilot
var spawner
var slot = 0
var role = ""
var skill = ""
var counts = {}
var modules = {}
var abilities = {}
var pairs = []
var gear = {}
var trinkets
var tracked={}
var totals = {"damage":0, "healing":0, "materials":0, "skills":0, "kills":0, "events":{}}
var seconds = 0.0
var ready_in = 2.0
var last_pos = Vector2.ZERO
var held = 0.0
var distances = {}
var clocks = {}
var heat = 0.0
var hurt_charges = 3
var hurt_last = 0.0
var punch_meter = 0
var guard_pulses = 0
var bounty = null
var bounty_ttl = 0.0
var next_bounty = 0.45
var growth = []
var shells = []
var effects = []
var hud
var drive
var bursts
var cast_fx
var slam_at = -1.0
var slam_center = Vector2.ZERO
var slam_pad = false
var storm_ids = {}
var storm_origin = Vector2.ZERO
var storm_power = 0.0
var next_link = -1.0
var garden_origin = Vector2.ZERO
var next_pulse = -1.0
var pulses_left = 0
var pet_tracks
var form = ""
var settled = false
var visible_counter = false
var feedback = ""
var feedback_until = 0.0
var link_flash = ""
var link_until = 0.0
var hit_count = 0
var pad_guide_until=0.0


var progress={}


func learned(key):
	return progress.empty() or progress[key]>=RunData.FIELDKIT_GOALS[key]


func earn(key,amount):
	if RunData.fieldkit_advance(progress,key,amount):
		var hotkey=db.bind_hint(key,{"dash":db.say("空格","Space"),"cast":"Q","rewind":"E","finish":"R"}[key])
		_announce(db.say("解锁  ","Unlocked  ")+hotkey+"  "+db.skill_name(key))
		feedback_until=seconds+2.3
		drive.cue("chip")
		_flash(pilot.global_position,90,bursts.GOLD)


func configure(archive, scene, player_index, loadout):
	db = archive
	world = scene
	slot = player_index
	gear = loadout.gear
	role = loadout.role
	skill = role
	if skill.empty() and not loadout.chips.empty():
		skill = db.entries[loadout.chips[0]].lane
	if skill.empty() and not loadout.arsenal.empty():
		skill = db.arms[loadout.arsenal[0]].lane
	if skill.empty():
		for key in gear:
			if RunData.fieldkit_skill_gear.has(key):
				skill = db.entries[key].lane
				break
	form = skill if loadout.chips.empty() else db.entries[loadout.chips.back()].lane
	if not loadout.get("pinned","").empty():
		form = loadout.pinned
	for key in loadout.chips:
		modules[key] = true
	counts = loadout.signals
	pairs = db.links_for(loadout)
	for lane in db.lane_ids:
		abilities[lane] = db.enabled(loadout, lane)
	pilot = world._players[slot]
	spawner = world._entity_spawner
	last_pos = pilot.global_position
	z_index = 11
	pause_mode = Node.PAUSE_MODE_STOP


func _ready():
	# Earlier saves contain copies without tracking_text. Reuse the game's
	# own inventory line, numeric formatting, per-player save and retry data.
	for item in RunData.get_player_items_ref(slot):
		var key=db.identities.get(item.my_id,"")
		if gear.has(key) and db.entries[key].has("tracking"):
			item.tracking_text=db.entries[key].tracking
			tracked[key]=item.my_id_hash
	for key in ["fin","ruler","loam","wrap","lens","flint"]:
		if gear.has(key):
			trinkets=load(db.home.plus_file("drive/trinkets.gd")).new(self)
			break
	for species in db.pets:
		if gear.has(species):
			pet_tracks = db.tracks_script.new()
			pet_tracks.name = "PetTracks"
			pet_tracks.configure(db)
			add_child(pet_tracks)
			break
	if not skill.empty():
		cast_fx = load(db.home.plus_file("drive/skill_fx.gd")).new()
		cast_fx.atlas = db._image("cast_parts")
		bursts.add_child(cast_fx)
		drive = db.drive_script.new()
		drive.name = "Overdrive"
		drive.configure(self)
		add_child(drive)
	if not skill.empty() and not RunData.is_coop_run:
		progress=RunData.fieldkit_skills(true)
		hud = db.telemetry_script.new()
		hud.configure(self)
		add_child(hud)
	if (drive!=null and drive.solo) or abilities.guard or abilities.mark or modules.has("tips") or modules.has("ash") or gear.has("voucher") or gear.has("wrap") or gear.has("lens") or gear.has("flint"):
		spawner.connect("enemy_spawned", self, "_watch")
		spawner.connect("enemy_respawned", self, "_watch")
		for enemy in spawner.get_all_enemies():
			_watch(enemy)
	if modules.has("parry") or gear.has("gong") or gear.has("oath") or gear.has("glass") or gear.has("wrap"):
		pilot.connect("took_damage", self, "_hurt")
	world.connect("end_of_the_wave", self, "_settle")
	set_process_input(not skill.empty() and not RunData.is_coop_run)


func _watch(enemy):
	if is_instance_valid(enemy) and not enemy.is_connected("died", self, "_killed"):
		enemy.connect("died", self, "_killed")


func _settle():
	if not RunData.is_coop_run and slot == 0:
		# Keep a value snapshot only for the next shop. No enemies, nodes or
		# additional save data survive the end of a wave.
		db.last_wave = {"player":RunData.players_data[slot].get_instance_id(), "wave":RunData.current_wave,
			"stats":totals.duplicate(true), "active":abilities.duplicate(), "links":pairs.duplicate(), "skill":skill}
	settled = true
	storm_ids.clear()
	next_link = -1.0
	next_pulse = -1.0
	pulses_left = 0
	slam_at = -1.0
	slam_pad = false
	if is_instance_valid(cast_fx):
		cast_fx.clear_cast()
	if is_instance_valid(pet_tracks):
		pet_tracks.stop_all()
	bursts.hide()
	hide()
	if is_instance_valid(hud):
		hud.hide()
	set_physics_process(false)
	set_process_input(false)


func _valid():
	return not settled and RunData.wave_in_progress and is_instance_valid(pilot) and not pilot.dead and not pilot._pending_die and not get_tree().paused


func _alive(enemy):
	return is_instance_valid(enemy) and enemy.is_inside_tree() and not enemy.dead and not enemy._pending_die and not enemy._is_charmed and not enemy.is_queued_for_deletion()


func _master(key):
	return role == key and counts[key] >= 2


func _count(key):
	if key=="surge":
		earn("finish",1)
	totals.events[key] = totals.events.get(key, 0) + 1
	if key in pairs and seconds >= link_until - 0.15:
		link_flash = key
		link_until = seconds + 1.45


func _announce(message):
	feedback = message
	feedback_until = seconds + 1.55


func _credit(key,amount):
	if amount<=0 or not tracked.has(key):
		return
	var id=tracked[key]
	# Lazy keys keep zero-value rows off unpurchased shop cards.
	if not RunData.tracked_item_effects[slot].has(id):
		RunData.tracked_item_effects[slot][id]=0
	RunData.add_tracked_value(slot,id,amount)


func _heal(amount):
	if not _valid():
		return
	var restored = pilot.on_healing_effect(amount)
	totals.healing += max(0, restored)
	if restored > 0:
		_flash(pilot.global_position, 70.0, db.hues.bloom)


func _pay(amount):
	if not _valid():
		return
	RunData.add_gold(amount, slot)
	totals.materials += amount
	_announce(db.say("赏金  +", "Bounty  +") + str(amount))


func _killed(enemy, args):
	if not _valid() or args.cleaning_up or not args.enemy_killed_by_player or args.killed_by_player_index != slot:
		return
	totals.kills += 1
	if not progress.empty():
		earn("cast",1)
	var where = enemy.global_position
	if trinkets!=null:
		trinkets.kill(where)
	if drive!=null and drive.solo:
		drive.surge.drop(where)
	var paid = abilities.mark and is_instance_valid(bounty) and bounty == enemy and bounty_ttl > 0.0
	if paid:
		_count("mark")
		_pay(5 if _master("mark") else 3)
		_flash(where, 95, db.hues.mark)
		bounty = null
		next_bounty = seconds + (0.95 if _master("mark") else 1.6)
		if "bloom_mark" in pairs:
			_plant(where, "bloom_mark")
		if "mark_fuse" in pairs:
			_count("mark_fuse")
			_burst(where, 198.0, "fuse", 1.2)
		if "guard_mark" in pairs:
			_count("guard_mark")
			punch_meter += 3
	if abilities.guard:
		if where.distance_squared_to(pilot.global_position) <= 57600.0:
			punch_meter += 1
		if punch_meter >= (4 if _master("guard") else 6):
			guard_pulses += 1
			punch_meter -= 4 if _master("guard") else 6
	if modules.has("tips") and totals.kills % 12 == 0:
		_count("tips")
		_pay(2)
	if gear.has("voucher") and totals.kills % 20 == 0:
		_count("voucher")
		var wallet=RunData.get_player_gold(slot)
		_pay(3)
		_credit("voucher",RunData.get_player_gold(slot)-wallet)
	if modules.has("ash") and totals.kills % 8 == 0:
		_drop(where, 1.3, 0.9, "ash")


func _hurt(_who, value, _knockback, _crit, dodge, protected_hit, _armor, _args, _type, _fatal):
	if not _valid() or value <= 0 or dodge or protected_hit:
		return
	if trinkets!=null and gear.has("wrap") and not _fatal:
		trinkets.wound(value)
	if gear.has("glass") or gear.has("oath"):
		bursts.emit("shatter",pilot.global_position,135,bursts.RED if gear.has("glass") else bursts.GOLD,0.34,seconds)
	# Defer area hits until the engine is done iterating its collision list.
	if modules.has("parry") and seconds >= hurt_last:
		hurt_last = seconds + 2.0
		call_deferred("_counter", "parry")
	if gear.has("gong") and hurt_charges > 0:
		hurt_charges -= 1
		call_deferred("_counter", "gong")


func _counter(key):
	if _valid():
		_count(key)
		_burst(pilot.global_position, 202, "guard", 1.0, key)


func _stat(key):
	return Utils.get_stat(key, slot)


func _power(lane):
	var wave = float(min(RunData.current_wave, 35))
	var amount = 1.0
	match lane:
		"arc":
			amount = 2 + wave*0.45 + 0.9*_stat(Keys.stat_elemental_damage_hash)
		"rig":
			amount = 2 + wave*0.60 + 1.1*_stat(Keys.stat_engineering_hash)
		"bloom":
			amount = 7 + wave*1.25 + 0.40*max(0, _stat(Keys.stat_harvesting_hash))
		"guard":
			amount = 5 + wave*0.85 + 1.2*_stat(Keys.stat_melee_damage_hash)
		"mark":
			amount = 7 + wave*1.2 + 1.75*_stat(Keys.stat_ranged_damage_hash)
		"fuse":
			amount = 6 + wave*1.0 + 1.4*_stat(Keys.stat_elemental_damage_hash)
			amount *= max(0.1, 1.0 + Utils.get_stat(Keys.explosion_damage_hash, slot)/100.0)
	return max(1, amount * max(0.1, 1.0 + _stat(Keys.stat_percent_damage_hash)/100.0))


func _damage(enemy, value, source=""):
	if not _alive(enemy):
		return
	var args = DAMAGE_ARGS.new(slot)
	args.from = pilot
	var before = enemy.current_stats.health
	enemy.take_damage(int(max(1, round(value))), args)
	var result = max(0, before - max(0, enemy.current_stats.health))
	totals.damage += result
	if result > 0:
		hit_count += 1
		if source!="":
			_credit(source,result)


func _target(origin, radius, ignore = [], far = false, half = 0):
	var chosen = null
	var limit = radius * radius
	var best = -1.0 if far else limit
	for enemy in spawner.get_all_enemies():
		if not _alive(enemy):
			continue
		if not ignore.empty() and ignore.has(enemy.get_instance_id() if ignore is Dictionary else enemy):
			continue
		if half!=0 and (enemy.global_position.x-origin.x)*half<0.0:
			continue
		var dist = origin.distance_squared_to(enemy.global_position)
		if dist <= limit and ((far and dist > best) or (not far and dist <= best)):
			best = dist
			chosen = enemy
	return chosen


func _strike(key, lane, n, radius, scale = 1.0, chain = false, far = false, start = null, source = ""):
	var origin = pilot.global_position if start == null else start
	var targets = []
	var power = _power(lane)*scale
	var crossfire = key=="rig" and cast_fx!=null and cast_fx.lane=="rig"
	for i in n:
		# The left arm covers the right flank and vice versa. If a side
		# is empty the cannon can still fire at a distinct nearby enemy.
		var half = (1 if i==0 else -1) if crossfire and i<2 else 0
		var enemy = _target(origin, radius, targets, far, half)
		if enemy==null and half!=0:
			enemy = _target(origin, radius, targets)
		if enemy == null:
			break
		targets.append(enemy)
		var destination = enemy.global_position
		var from = origin + Vector2(0,-25)
		if lane == "rig":
			from += Vector2(-46 if i % 2 == 0 else 46, -27)
		var point = destination + Vector2(0,-15)
		if crossfire:
			cast_fx.fire(i, origin, point)
		else:
			_line(from, point, lane)
		_damage(enemy, power, source if source!="" else key)
		if chain:
			origin = destination
	if not targets.empty():
		_count(key)
	return targets.size()


func _burst(center, radius, lane, scale, source="", paint=true):
	var r2 = radius*radius
	var power = _power(lane)*scale
	var hits = 0
	if paint:
		match lane:
			"fuse":
				bursts.emit("burst",center,radius,db.hues.fuse,0.4,seconds)
			"guard":
				bursts.emit("fault",center,radius,db.hues.guard,0.44,seconds)
			"bloom":
				bursts.emit("petals",center,radius,db.hues.bloom,0.48,seconds)
			"mark":
				bursts.emit("target",center,radius,db.hues.mark,0.3)
		_flash(center, radius, db.hues[lane])
	for enemy in spawner.get_all_enemies().duplicate():
		if _alive(enemy) and center.distance_squared_to(enemy.global_position) <= r2:
			_damage(enemy, power, source)
			hits += 1
	return hits


func _plant(origin, source):
	if growth.size() >= 8:
		growth.pop_front()
	growth.append({"pos":origin, "source":source, "ready":seconds+2.0, "expires":seconds+13.0})
	_count(source)


func _reap(i):
	var sprout = growth[i]
	growth.remove(i)
	_heal(3 if _master("bloom") else 2)
	_burst(sprout.pos, 220.0, "bloom", 1.0, sprout.get("source",""))
	_count("harvest")
	if drive!=null:
		drive.arsenal.on_harvest(sprout.pos)
	if "arc_bloom" in pairs:
		_strike("arc_bloom", "arc", 3, 480.0, 0.9, true, false, sprout.pos)
	if "bloom_fuse" in pairs:
		_drop(sprout.pos, 0.6, 0.9, "bloom_fuse")


func _drop(center, duration, multiplier, source, split = false):
	if shells.size() >= MAX_SHELLS:
		return
	var scale = clamp(1.0 + Utils.get_stat(Keys.explosion_size_hash, slot)/100.0, 0.4, 3.0)
	var radius = (214.0 if _master("fuse") else 164.0)*scale
	shells.append({"pos":center,"source":source,"time":seconds + duration,"length":duration,"r":radius,"power":multiplier,"split":split})
	_count(source)


func _detonate(i, reserved_slots = 0):
	var bomb = shells[i]
	shells.remove(i)
	var salute = bomb.source=="finale" and cast_fx!=null and cast_fx.lane=="fuse"
	if salute:
		cast_fx.ignite(bomb.pos, bomb.r, seconds)
	_burst(bomb.pos, bomb.r, "fuse", bomb.power, bomb.get("source",""), not salute)
	if bomb.has("launch") and is_instance_valid(pet_tracks):
		pet_tracks.paint("blister",bomb.launch,[bomb.pos],false,bomb.r)
	_count("detonation")
	if bomb.split:
		# Child bombs never inherit the splitter, even on a forced detonation.
		for j in 3:
			if shells.size() >= MAX_SHELLS - reserved_slots:
				break
			var point = bomb.pos+Vector2.RIGHT.rotated(seconds+j*TAU/3.0)*bomb.r*0.82
			_drop(point,0.29+0.07*j,bomb.power*0.46,"nova_split")
	if "arc_fuse" in pairs and totals.events.detonation % 2 == 0:
		_strike("arc_fuse", "arc", 2, 490.0, 0.9, true, false, bomb.pos)


func _snipe_bounty(lane, link):
	_count(link)
	_line(pilot.global_position + Vector2.UP*30, bounty.global_position, lane)
	_damage(bounty, _power(lane))


func _mark(delta):
	if is_instance_valid(bounty):
		# Native units defer die() until after collision processing. Keep the
		# original target for that signal, including a kill just before expiry.
		if bounty._pending_die and not bounty.dead and bounty.is_inside_tree():
			return
		bounty_ttl -= delta
		if not _alive(bounty) or bounty_ttl <= 0:
			bounty = null
			next_bounty = seconds + 0.5
	if not is_instance_valid(bounty) and seconds >= next_bounty:
		bounty = _target(pilot.global_position, 920.0, [], true)
		if is_instance_valid(bounty):
			bounty_ttl = 4.0
			_count("lock")
			if "arc_mark" in pairs:
				_snipe_bounty("arc", "arc_mark")
		else:
			next_bounty = seconds + 0.2


func _input(event):
	if not _valid() or skill.empty():
		return
	db.observe(event)
	var key = -1
	if event is InputEventKey and event.pressed and not event.echo:
		key = event.scancode
	elif event is InputEventJoypadButton and event.pressed and event.button_index==db.VIEW_BUTTON:
		pad_guide_until=0.0 if seconds<pad_guide_until else seconds+5.0
		get_tree().set_input_as_handled()
		return
	elif event is InputEventJoypadButton or event is InputEventJoypadMotion:
		key=db.controls.battle_key(event)
	var action={KEY_SPACE:"dash",KEY_E:"rewind",KEY_Q:"cast",KEY_R:"finish"}.get(key,"")
	if action!="" and not learned(action):
		_announce(db.skill_name(action)+"    "+db.skill_goal(progress,action))
		get_tree().set_input_as_handled()
		return
	var pulse=""
	match key:
		KEY_SPACE:
			# Sample this pad's latest left-stick direction even when the
			# player changes aim and presses Dash in the same physics tick.
			var aim=Vector2.ZERO
			if db.pad and db.controls.moving and ProgressData.settings.movement_with_gamepad:
				aim=db.controls.stick
			if drive.dash(aim):
				pulse="dash"
		KEY_E:
			if drive.rewind():
				pulse="rewind"
		KEY_R:
			var gold=drive.encore.in_window()
			if not drive.encore.finish():
				return
			pulse="perfect" if gold else "finish"
		KEY_Q:
			if use_skill():
				if skill=="guard":
					slam_pad = db.pad
				else:
					pulse="cast"
		KEY_H:
			db.auto_cast = not db.auto_cast
			_announce(db.say("自动施放", "Auto") if db.auto_cast else db.say("手动施放", "Manual"))
		_:
			return
	if db.pad and pulse!="":
		db.controls.buzz(pulse)
	get_tree().set_input_as_handled()


# Resolve one real jump at a time. Only instance ids survive a kill;
# no delayed attack retains a target that can die between physics ticks.
func _jump(origin, path):
	var enemy = _target(origin, 740, storm_ids)
	if enemy==null:
		return false
	storm_origin = enemy.global_position
	storm_ids[enemy.get_instance_id()] = true
	path.append(storm_origin+Vector2.UP*15)
	_damage(enemy, storm_power)
	return true


func _step_cast():
	if next_link>=0.0 and seconds>=next_link:
		var jump = []
		if _jump(storm_origin, jump):
			cast_fx.jump(jump[0], seconds)
			next_link += LINK_INTERVAL
		if jump.empty() or storm_ids.size()>=9:
			storm_ids.clear()
			next_link = -1.0
	if pulses_left>0 and seconds>=next_pulse:
		pulses_left -= 1
		next_pulse += GARDEN_BEAT
		var inside = pilot.global_position.distance_squared_to(garden_origin)<=GARDEN_RADIUS*GARDEN_RADIUS
		if inside:
			_heal(1)
		cast_fx.bloom_beat(seconds, inside)
	if slam_at>=0 and seconds>=slam_at:
		slam_at = -1.0
		drive.cue("counter")
		if slam_pad:
			db.controls.buzz("cast")
			slam_pad = false
		if _burst(slam_center, SLAM_RADIUS, "guard", 2.55, "", false)>0:
			_heal(4)


func use_skill():
	if not _valid() or skill.empty() or ready_in > 0 or not learned("cast"):
		return false
	var center = pilot.global_position
	var trigger = true
	var cash_out = false
	var path = []
	var salve_ready = modules.has("salve") and pilot.current_stats.health*2 < pilot.max_stats.health
	match skill:
		"arc":
			storm_ids.clear()
			storm_power = _power("arc")*2.25
			trigger = _jump(center,path)
			if trigger:
				next_link = seconds + LINK_INTERVAL
				_count("thunder")
		"rig":
			heat = 5.0
			clocks.rig = seconds
		"bloom":
			for i in range(growth.size()-1, -1, -1):
				path.append(growth[i].pos)
				_reap(i)
			# Three one-point heals in total. Sprouts still pay immediately.
			garden_origin = center
			pulses_left = 2
			next_pulse = seconds + GARDEN_BEAT
			_heal(1)
			_burst(center, GARDEN_RADIUS, "bloom", 1.55, "", false)
		"guard":
			# Lock the ground under the caster, not the enemies. The same
			# physics clock drives the descent, area hit and healing.
			trigger = _target(center, SLAM_RADIUS) != null
			if trigger:
				slam_center = center
				slam_at = seconds+SLAM_DELAY
		"mark":
			var enemy = bounty if _alive(bounty) else _target(center, 940)
			if enemy != null:
				var spot = enemy.global_position
				path.append(spot)
				var locked = enemy==bounty and bounty_ttl>0.0
				_damage(enemy, _power("mark")*2.8)
				# Only the direct bullet can refund time, never collateral kills.
				cash_out = locked and not _alive(enemy)
				_burst(spot, 175.0, "mark", 1.0, "", false)
			else:
				trigger = false
		"fuse":
			for i in range(shells.size()-1, -1, -1):
				_detonate(i)
			for i in 6:
				_drop(center + Vector2.RIGHT.rotated(i*PI/3.0)*209, SALUTE_FIRST+i*SALUTE_INTERVAL, 1.15, "finale")
	if not trigger:
		ready_in = 0.22
		_announce(db.say("射程内没有目标", "No target in reach"))
		return false
	cast_fx.begin(skill, seconds, center, path, 3 if _master("rig") else 2, SLAM_DELAY, SLAM_RADIUS)
	if modules.has("capacitor"):
		_strike("capacitor", "arc", 4, 630, 1.0, true)
	if gear.has("firecracker") and drive!=null and drive.solo:
		var focus = drive.encore._toughest(center,920)
		if focus!=null:
			var point = focus.global_position
			bursts.emit("target",point,162,db.hues.fuse,0.45)
			for i in 6:
				_drop(drive.bounded(point+Vector2.RIGHT.rotated(i*TAU/6.0)*82),0.38+i*0.075,1.1,"firecracker")
	if salve_ready:
		_heal(5)
		_count("salve")
	if modules.has("rhizome"):
		_plant(center, "rhizome")
	if modules.has("flare"):
		var seen = []
		for i in 2:
			var enemy = _target(center, 780.0, seen)
			if enemy != null:
				seen.append(enemy)
				_drop(enemy.global_position, 0.65, 1.0, "flare")
	if gear.has("ticket"):
		bursts.emit("jackpot",center,180,bursts.GOLD,0.54)
	if gear.has("glass") or gear.has("idle"):
		bursts.emit("shatter",center,225,bursts.RED,0.42,seconds)
	if gear.has("fold") or gear.has("mirror"):
		for side in [-1,1]:
			bursts.emit("slice",center,165,bursts.PURPLE,0.34,PI/2*side)
	if gear.has("twin") or gear.has("rings"):
		bursts.emit("nest",center,128,bursts.MINT,0.42)
	ready_in = COOLDOWN
	if cash_out:
		ready_in -= 4.0
		cast_fx.paid = true
		_count("cash_out")
	totals.skills += 1
	_announce(db.entries[skill].active[db.language()]+("  -4s" if cash_out else ""))
	return true


func _timer(key, period, first = -1.0):
	var when = clocks.get(key, period if first < 0 else first)
	if seconds < when:
		return false
	clocks[key] = seconds + period
	return true


func _charge(key, distance, threshold, targets, scale):
	var progress = min(threshold + distance, distances.get(key, 0.0) + distance)
	if progress >= threshold and _timer(key, 0.16, 0.0):
		if _strike(key, "arc", targets, 505.0, scale, true) > 0:
			progress -= threshold
	distances[key] = min(threshold, progress)


func _physics_process(delta):
	if not _valid():
		return
	seconds += delta
	bursts.step(seconds)
	if cast_fx!=null:
		cast_fx.step(seconds)
		_step_cast()
	if is_instance_valid(pet_tracks):
		pet_tracks.step(seconds)
	if drive!=null:
		drive.step(delta)
	var center = pilot.global_position
	var moved = last_pos.distance_to(center)
	last_pos = center
	held = held + delta if moved < 0.36 else 0.0
	# Ignore discontinuous teleports and reuse accumulated distance in the
	# absence of targets. Sampling unscaled screen pixels would break co-op.
	moved = min(moved, 1100.0*delta + (drive.dash_dist if drive!=null else 0.0))
	if not progress.empty():
		if not learned("dash") and moved>0.3:
			earn("dash",min(moved,820*delta))
		if not learned("rewind"):
			earn("rewind",delta)
	if trinkets!=null:
		trinkets.step(center,moved)
	heat = max(0.0, heat - delta)
	var recharge = 2.0 if modules.has("winch") and held >= 0.3 else 1.0
	ready_in = max(0.0, ready_in - delta*recharge)
	if abilities.mark:
		_mark(delta)
	if not skill.empty() and ready_in <= 0 and (RunData.is_coop_run or db.auto_cast):
		if skill != "guard" or _target(center, 265) != null:
			use_skill()
	if abilities.arc:
		_charge("arc", moved, 270.0 if _master("arc") else 360.0, 5 if _master("arc") else 3, 1.0)
	if modules.has("static"):
		_charge("static", moved, 240.0, 1, 0.82)
	if gear.has("cell"):
		_charge("cell", moved, 500.0, 2, 0.90)
	if abilities.rig or heat > 0.0:
		visible_counter = held >= (0.4 if _master("rig") else 0.9) or heat > 0.0
		if visible_counter and _timer("rig", 0.36 if heat > 0.0 else 0.84, 0.0):
			var fired = _strike("rig", "rig", 3 if _master("rig") else 2, 550.0)
			if fired > 0 and "rig_fuse" in pairs and totals.events.rig % 3 == 0:
				var far = _target(center, 750.0, [], true)
				if far != null:
					_drop(far.global_position, 0.55, 1.0, "rig_fuse")
		if visible_counter and "arc_rig" in pairs and _timer("arc_rig", 2.2, 1.0):
			_strike("arc_rig", "arc", 2, 510, 0.85, true)
		if visible_counter and "rig_mark" in pairs and _alive(bounty) and _timer("rig_mark", 1.5, 0.9):
			_snipe_bounty("rig", "rig_mark")
	else:
		visible_counter = false
	if modules.has("drone") and _timer("drone", 3.0):
		_strike("drone", "rig", 2, 690.0)
	if gear.has("tripod"):
		if held < 0.12:
			clocks.tripod = seconds + 1.5
		elif _timer("tripod", 1.5):
			_strike("tripod", "rig", 1, 660.0, 1.35)
	if abilities.bloom and _timer("bloom", 4.0 if _master("bloom") else 6.0, 0.7):
		_plant(center, "bloom")
	if gear.has("cress") and _timer("cress", 10.0, 3.0):
		_plant(center, "cress")
	if modules.has("dew") and _timer("dew", 5.0):
		_heal(1)
		_count("dew")
	for i in range(growth.size()-1, -1, -1):
		var sprout = growth[i]
		if seconds >= sprout.expires:
			growth.remove(i)
		elif seconds >= sprout.ready and visible_counter and "rig_bloom" in pairs:
			_count("rig_bloom")
			_reap(i)
		elif seconds >= sprout.ready and center.distance_squared_to(sprout.pos) < 9216:
			_reap(i)
	if guard_pulses > 0:
		guard_pulses -= 1
		_count("guard")
		_burst(center, 265.0 if _master("guard") else 210.0, "guard", 1.0)
		_heal(1)
		if "arc_guard" in pairs:
			_strike("arc_guard", "arc", 3, 430, 0.9, true)
		if "rig_guard" in pairs:
			_count("rig_guard")
			heat = max(heat, 2.0)
			clocks.rig = seconds
		if "bloom_guard" in pairs:
			_plant(center, "bloom_guard")
		if "guard_fuse" in pairs:
			_count("guard_fuse")
			for dir in [-1, 1]:
				_drop(center + Vector2(170*dir, 0), 0.85, 0.7, "side_fuse")
	if modules.has("salvo") and _timer("salvo", 4.0):
		_strike("salvo", "mark", 1, 790.0, 1.3, false, true)
	if abilities.fuse and _timer("fuse", 2.6, 0.5):
		_drop(center, 0.9 if _master("fuse") else 1.3, 1.0, "fuse")
	if gear.has("clock") and _timer("clock", 5.0, 1.5):
		_drop(center, 1.3, 1.0, "clock")
	for i in range(shells.size()-1, -1, -1):
		if seconds >= shells[i].time:
			_detonate(i)
	for i in range(effects.size()-1, -1, -1):
		if seconds >= effects[i].end:
			effects.remove(i)
	update()


func _flash(at, radius, tint):
	if effects.size() >= MAX_FX:
		effects.pop_front()
	effects.append({"kind":"pulse", "pos":at, "r":radius, "c":tint, "end":seconds+0.38})


func _line(a, b, lane):
	var points = PoolVector2Array([a])
	if lane == "arc":
		if a.distance_squared_to(b)>125*125:
			bursts.emit("branch",a.linear_interpolate(b,0.63),min(130,a.distance_to(b)*0.45),db.hues.arc,0.2,(b-a).angle()+0.82,true)
		var side = a.direction_to(b).tangent()
		for i in range(1, 8):
			var offset = (7.0 + 7.0*abs(sin(i*11.1 + seconds*3.0))) * (1 if i%2 else -1)
			points.append(a.linear_interpolate(b, i/8.0) + side*offset)
	points.append(b)
	if effects.size() >= MAX_FX:
		effects.pop_front()
	effects.append({"kind":"ray","pos":b,"pts":points,"c":db.hues[lane],"end":seconds+0.22})


func _ring(point, radius, tint, width):
	draw_arc(point, max(1.0,radius), 0.0, TAU, 56, tint, width, true)


func _draw():
	if settled or not is_instance_valid(pilot) or pilot.dead:
		return
	var center = pilot.global_position
	if trinkets!=null:
		trinkets.paint(center)
	# Sentries flank the character. Keeping decorations away from the body
	# makes hostile projectiles easier to see.
	if visible_counter and (cast_fx==null or cast_fx.lane!="rig"):
		var glow = db.hues.rig if heat <= 0.0 else db.hues.fuse
		for side in ([-1, 0, 1] if _master("rig") else [-1, 1]):
			var pos = center + Vector2(48*side, (-105 if side == 0 else -53)+sin(seconds*7)*3.0)
			draw_line(pos, pos + Vector2(12*side,-8), INK, 10.0)
			draw_line(pos, pos + Vector2(12*side,-8), glow, 4.0)
			draw_circle(pos, 14, INK)
			draw_circle(pos, 10, glow)
			draw_circle(pos, 5, INK)
			draw_circle(pos, 3, LIGHT)
	if is_instance_valid(bounty) and _alive(bounty):
		var at = bounty.global_position + Vector2.UP*20.0
		var tint = db.hues.mark
		_ring(at, 41.0, INK, 6.0)
		draw_arc(at, 41.0, -PI/2.0, -PI/2.0+TAU*clamp(bounty_ttl/4.0,0.0,1.0), 48, tint, 3.5, true)
		for i in 4:
			var vec = Vector2.RIGHT.rotated(PI/2.0*i)
			draw_line(at + vec*31, at + vec*53, INK, 8.0)
			draw_line(at + vec*31, at + vec*53, LIGHT, 3.0)
	for sprout in growth:
		var at = sprout.pos
		var ripe = seconds >= sprout.ready
		var tint = db.hues.bloom if ripe else Color("#cebb88")
		_ring(at, 87.0 if ripe else 47.0, Color(tint, 0.7), 2.8)
		var stem = at + Vector2.UP * (40.0 if ripe else 23.0)
		draw_line(at, stem, INK, 10.0)
		draw_line(at, stem, tint, 5.0)
		for side in [-1, 1]:
			var tip = stem + Vector2(side*11.0, -4.0)
			draw_circle(tip, 11.0, INK)
			draw_circle(tip, 8.0, tint)
		if ripe:
			var plus = stem + Vector2.UP*(28.0 + 4.0*sin(seconds*5.0))
			draw_line(plus+Vector2.UP*9,plus+Vector2.DOWN*9,LIGHT,6.0)
			draw_line(plus+Vector2.LEFT*9,plus+Vector2.RIGHT*9,LIGHT,6.0)
	for bomb in shells:
		var at = bomb.pos
		var remaining = clamp((bomb.time-seconds)/bomb.length, 0.0, 1.0)
		var tint = db.hues.fuse
		if bomb.has("launch") and remaining>0.5:
			var t = 2.0*(1.0-remaining)
			var lift = min(162.0,70+bomb.launch.distance_to(at)*0.2)
			var a = ProgressData.settings.pet_opacity*ProgressData.settings.projectile_opacity
			if a>0.02:
				_ring(at,26,Color(tint,a*0.75),3)
				for j in range(4,-1,-1):
					var u = max(0,t-j*0.055)
					var spot = bomb.launch.linear_interpolate(at,u)+Vector2.UP*lift*sin(PI*u)
					if j==0:
						draw_circle(spot,19,Color(INK,a))
						draw_circle(spot,14,Color(tint,a))
						draw_circle(spot+Vector2(-5,-4),6,Color(LIGHT,a))
						draw_line(spot+Vector2.UP*15,spot+Vector2(-8,-26),Color(INK,a),5,true)
						draw_circle(spot+Vector2(-8,-26),6,Color(bursts.GOLD,a))
					else:
						draw_circle(spot,13-j*2,Color(tint,a*(1.0-j*0.16)))
			continue
		if bomb.source=="finale" and cast_fx!=null and cast_fx.lane=="fuse":
			cast_fx.rocket(self, at, remaining, bomb.r, bomb.length)
			continue
		_ring(at, bomb.r, Color(tint,0.58), 2.5)
		draw_arc(at, bomb.r, -PI/2.0, -PI/2.0 + TAU*remaining, 50, Color(LIGHT,0.78), 3.0, true)
		draw_circle(at, 18.0, INK)
		draw_circle(at, 13.5, tint)
		draw_line(at+Vector2(-6,-3),at+Vector2(6,3),INK,5.0)
		draw_line(at+Vector2(6,-3),at+Vector2(-6,3),INK,5.0)
		draw_line(at+Vector2(5,-15),at+Vector2(12,-24),INK,5.0)
		draw_circle(at+Vector2(12,-24), 6+sin(seconds*30)*2, LIGHT)
	for fx in effects:
		if fx.kind == "pulse":
			var life = clamp((fx.end-seconds)/0.38,0.0,1.0)
			var left = life*ProgressData.settings.explosion_opacity
			var radius = fx.r*(1.0 - 0.83*life*life)
			draw_circle(fx.pos, radius, Color(fx.c, 0.14*left))
			_ring(fx.pos, radius, Color(fx.c, left), 5.0 + left*5.0)
			_ring(fx.pos, radius*0.88, Color(LIGHT, left), 3.0)
			for s in 10:
				var dir = Vector2.RIGHT.rotated(s*TAU/10.0+left*0.38)
				draw_line(fx.pos+dir*radius*1.04,fx.pos+dir*radius*1.13, Color(fx.c, left),4.5)
		else:
			var left = clamp((fx.end-seconds)/0.22,0.0,1.0)*ProgressData.settings.projectile_opacity
			draw_polyline(fx.pts,Color(INK,0.48*left),12,true)
			draw_polyline(fx.pts,Color(fx.c,left),8.5,true)
			draw_polyline(fx.pts,Color(LIGHT,left),3.0,true)
			draw_circle(fx.pos,14.0*left, Color(LIGHT,left))
	if cast_fx!=null:
		cast_fx.paint(self,center)
