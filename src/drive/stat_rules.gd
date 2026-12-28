extends "res://singletons/utils.gd"

# Kept in the native, per-player memo. The game clears it on item removal,
# linked/temporary stat changes, level-ups, player reset and wave changes.
var fieldkit_keys = {}
const FIELDKIT_MEMO = "SpudLab-FieldKit/rules"


func get_stat(stat_hsh: int, player_index: int) -> float:
	var memo = _stat_caches[player_index]
	if memo.has(stat_hsh):
		return memo[stat_hsh]
	var original = .get_stat(stat_hsh, player_index)
	if fieldkit_keys.empty() or player_index == RunData.DUMMY_PLAYER_INDEX or player_index >= RunData.players_data.size():
		return original
	if not memo.has(FIELDKIT_MEMO):
		var owned = {}
		for item in RunData.get_player_items_ref(player_index):
			if fieldkit_keys.has(item.my_id_hash):
				owned[fieldkit_keys[item.my_id_hash]] = true
		memo[FIELDKIT_MEMO] = fieldkit_rewrite(player_index, owned) if not owned.empty() else {}
	var result = memo[FIELDKIT_MEMO].get(stat_hsh, original)
	memo[stat_hsh] = result
	return result


func fieldkit_raw(key, index):
	# Read the game's permanent, temporary and linked contributions exactly
	# once. Never ask this override for the input to its own formula.
	return RunData.get_stat(key, index) + TempStats.get_stat(key, index) + LinkedStats.get_stat(key, index)


func fieldkit_rewrite(i, own):
	var out = {}
	var velocity = fieldkit_raw(Keys.stat_speed_hash, i)
	var attack = fieldkit_raw(Keys.stat_attack_speed_hash, i)
	var armor = fieldkit_raw(Keys.stat_armor_hash, i)
	var health = fieldkit_raw(Keys.stat_max_hp_hash, i)
	var crit = fieldkit_raw(Keys.stat_crit_chance_hash, i)
	var bonus = fieldkit_raw(Keys.stat_percent_damage_hash, i)
	# Additions occur before conversions, then threshold bonuses, then glass.
	if own.has("flywheel") and velocity > 0:
		attack += floor(velocity * 3)
		out[Keys.stat_speed_hash] = floor(velocity * 0.5)
		out[Keys.stat_attack_speed_hash] = attack
	if own.has("anchor"):
		armor += floor(max(0, -velocity) / 2.0)
		out[Keys.stat_armor_hash] = armor
	if own.has("rings"):
		var harvest = max(0, fieldkit_raw(Keys.stat_harvesting_hash, i))
		health += floor(harvest / 2.0)
		out[Keys.stat_hp_regeneration_hash] = fieldkit_raw(Keys.stat_hp_regeneration_hash, i) + floor(harvest / 10.0)
		out[Keys.stat_max_hp_hash] = health
	if own.has("twin"):
		var engineering = fieldkit_raw(Keys.stat_engineering_hash, i)
		var element = fieldkit_raw(Keys.stat_elemental_damage_hash, i)
		var paired = max(engineering, element) + floor(max(0, min(engineering, element)) / 2.0)
		out[Keys.stat_engineering_hash] = paired
		out[Keys.stat_elemental_damage_hash] = paired
	if own.has("mirror") or own.has("fold"):
		var melee = fieldkit_raw(Keys.stat_melee_damage_hash, i)
		var gun = fieldkit_raw(Keys.stat_ranged_damage_hash, i)
		if own.has("fold"):
			var reach = fieldkit_raw(Keys.stat_range_hash, i)
			melee += floor(max(0, reach) / 5.0)
			gun += floor(max(0, reach) / 5.0)
			out[Keys.stat_range_hash] = min(0, reach)
		if own.has("mirror"):
			melee = floor(0.85 * (max(0, melee) + max(0, gun)))
			gun = melee
		out[Keys.stat_melee_damage_hash] = melee
		out[Keys.stat_ranged_damage_hash] = gun
	if own.has("ticket"):
		crit += max(0, fieldkit_raw(Keys.stat_luck_hash, i))
		out[Keys.stat_crit_chance_hash] = crit
		bonus += 3 * max(0, crit - 100.0)
	if own.has("oath"):
		bonus += 15 * max(0, -armor)
	if own.has("idle"):
		bonus += 6 * max(0, -attack)
	if own.has("glass"):
		out[Keys.stat_max_hp_hash] = max(1, floor(health / 5.0))
		bonus = (100.0 + bonus) * 3.0 - 100.0
	out[Keys.stat_percent_damage_hash] = bonus
	return out
