extends "res://lab/radio.gd"
# Optional diagnostic for the native jellyshield and enemy projectile callback.
# Run only on a disposable LOCAL editor profile.
var contact = null


func test_control():
	probe()


func test_loaded():
	probe()


func remember_target(target, _damage):
	contact = target


func probe():
	seed(289)
	setup("vanilla", 0)
	# An unrelated melee hit can make the player invulnerable between shots.
	DebugService.no_enemies = true
	DebugService.custom_wave_duration = 45
	var intercept = OS.get_environment("FIELDKIT_PROBE_TARGET") == "shield"
	if intercept:
		RunData.add_item(ItemService.get_element_safe(ItemService.items, "item_jellyshield"), 0)
	RunData.add_stat(Keys.stat_max_hp_hash, 500, 0)
	var bridge = Node.new()
	get_tree().root.add_child(bridge)
	get_tree().current_scene = bridge
	get_tree().change_scene(MenuData.game_scene)
	yield(get_tree().create_timer(3.4), "timeout")
	var level = get_tree().current_scene
	var player = level._players[0]
	while get_tree().paused or level._wave_timer.wait_time - level._wave_timer.time_left < 1.7:
		yield(get_tree(), "idle_frame")
	check(player.jellyshields.size() == int(intercept), "expected native shield count")
	if failures:
		finish()
		return
	var target = player.jellyshields[0] if intercept else player
	var bullet = load("res://projectiles/bullet_enemy/enemy_projectile.tscn")
	for kind in [0, 2, 1]:
		for i in 3:
			while not player._invincibility_timer.is_stopped():
				yield(get_tree(), "idle_frame")
			player.global_position = Vector2(840 + i * 165, 680 + kind * 170)
			yield(get_tree().create_timer(0.12), "timeout")
			print("PROBE begin kind=", kind, " n=", i)
			var shot = level.get_node_from_pool(bullet.get_instance_id(), level._enemy_projectiles)
			if shot == null:
				shot = bullet.instance()
				shot.set_meta("pool_id", bullet.get_instance_id())
				shot.evolution_puddle_type = kind
				level.add_enemy_projectile(shot)
			else:
				shot.evolution_puddle_type = kind
				shot.shoot()
			contact = null
			shot._hitbox.connect("hit_something", self, "remember_target", [], CONNECT_ONESHOT)
			shot.set_damage(1)
			shot.global_position = target.global_position
			shot.velocity = Vector2.LEFT * 10
			yield(get_tree().create_timer(0.85), "timeout")
			if contact != target:
				print("MISS target=",target," pos=",target.global_position," got=",contact," shot=",shot.position," velocity=",shot.velocity," hp=",player.current_stats.health)
			check(contact == target, "projectile contacted the intended target")
			print("PROBE end kind=", kind, " n=", i)
	finish()
