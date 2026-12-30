extends "res://singletons/utils.gd"

# The game owns the lifetime of the stat cache. Use an unmodified input
# snapshot per player, never feed a converted stat back to the next read.
var fieldkit_keys = {}
var fieldkit_wild = {}
var fieldkit_disciplines = {}
const FIELDKIT_MEMO = "SpudLab-FieldKit/rules"
const FIELDKIT_WAVE = "SpudLab-FieldKit/wave"


func get_stat(stat_hsh: int, player_index: int) -> float:
	if fieldkit_keys.empty() or player_index == RunData.DUMMY_PLAYER_INDEX or player_index >= RunData.players_data.size():
		return .get_stat(stat_hsh, player_index)
	var memo = _stat_caches[player_index]
	# The wave can change between the shop and combat without a purchase.
	if memo.has(FIELDKIT_WAVE) and memo[FIELDKIT_WAVE] != RunData.current_wave:
		memo.clear()
	if memo.has(stat_hsh):
		return memo[stat_hsh]
	var original = .get_stat(stat_hsh, player_index)
	if not memo.has(FIELDKIT_MEMO):
		var kit = fieldkit_bag(player_index)
		memo[FIELDKIT_WAVE] = RunData.current_wave
		memo[FIELDKIT_MEMO] = fieldkit_resolve(kit) if not kit.own.empty() else {}
	var result = memo[FIELDKIT_MEMO].get(stat_hsh, original)
	memo[stat_hsh] = result
	return result


func fieldkit_raw(key, index):
	return RunData.get_stat(key, index) + TempStats.get_stat(key, index) + LinkedStats.get_stat(key, index)


func fieldkit_bag(i, preview = false):
	var own = {}
	var whites = 0
	var lanes = {}
	for item in RunData.get_player_items_ref(i):
		if item.tier==0 and not (item is CharacterData):
			whites += 1
		if fieldkit_keys.has(item.my_id_hash):
			own[fieldkit_keys[item.my_id_hash]] = true
		if fieldkit_disciplines.has(item.my_id_hash):
			lanes[fieldkit_disciplines[item.my_id_hash]] = true
	if own.empty() and not preview:
		return {"own":own}
	var base = {}
	for key in RunData.primary_stats_list:
		base[key] = fieldkit_raw(key,i)
	var weapons = RunData.get_player_weapons_ref(i)
	var red = 0
	if preview or own.has("giantstar"):
		for w in weapons:
			if w.tier==3:
				red += 1
	return {"own":own, "base":base, "whites":whites, "wave":max(1, RunData.current_wave),
		"guns":weapons.size(), "reds":red, "lanes":lanes.size(),
		"pets":RunData.get_nb_pets(i) if preview or own.has("circus") else 0}


func fieldkit_grow(x, factor, ceiling):
	# Never reduce a value that already exceeds this mechanic's ceiling.
	return max(x, min(ceiling, floor(x*factor))) if x>0 else x


# A high-stakes stat stays intact on the panel. Only the part passed
# into another conversion is discounted. A negative input stays negative.
func fieldkit_relay(raw, boosted, allowance):
	if boosted<=raw:
		return boosted
	return raw + min(allowance,floor((boosted-raw)/10.0))


# Compare a single ordinary item against a detached snapshot. Both the
# native tooltip and the request page use exactly the same conversion order.
func fieldkit_with_item(kit, row, player_index):
	var next=kit.duplicate(true)
	if row.get("pet",false):
		next.pets+=1
	else:
		next.own[row.key]=true
	if row.tier==0:
		next.whites+=1
	for stat in row.stats:
		var hash_key=Keys.generate_hash(stat)
		next.base[hash_key]+=row.stats[stat]*RunData.get_stat_gain(hash_key,player_index)
	return next


func fieldkit_preview(kit, row, player_index):
	return fieldkit_resolve(fieldkit_with_item(kit,row,player_index))


func fieldkit_resolve(kit):
	var own = kit.own
	var base = kit.base
	var out = base.duplicate()
	var velocity = base[Keys.stat_speed_hash]
	var attack = base[Keys.stat_attack_speed_hash]
	var armor = base[Keys.stat_armor_hash]
	var health = base[Keys.stat_max_hp_hash]
	var crit = base[Keys.stat_crit_chance_hash]
	var bonus = base[Keys.stat_percent_damage_hash]
	var harvest = base[Keys.stat_harvesting_hash]
	var luck = base[Keys.stat_luck_hash]
	var engineering = base[Keys.stat_engineering_hash]
	var element = base[Keys.stat_elemental_damage_hash]
	var melee = base[Keys.stat_melee_damage_hash]
	var gun = base[Keys.stat_ranged_damage_hash]
	var reach = base[Keys.stat_range_hash]
	var multiplier = 1
	# Inventory and wave growth use the raw native values and whole counts.
	if own.has("invoice"):
		var debts = 0
		for key in base:
			if base[key]<0:
				debts += 1
		multiplier += (1 << int(min(5,debts))) - 1
	if own.has("circus"):
		multiplier += (1 << int(clamp(kit.pets,0,6))) - 1
	if own.has("disco"):
		multiplier += (1 << int(clamp(kit.lanes,0,6))) - 1
	if own.has("giantstar"):
		multiplier += (int(pow(3,min(6,kit.reds)))) - 1
	if own.has("scrapyard"):
		var n = int(min(50,kit.whites))
		harvest += n*n
		bonus += n*n
		out[Keys.stat_harvesting_hash] = harvest
	if own.has("snakeeyes"):
		luck = fieldkit_grow(luck,luck,9999)
		out[Keys.stat_luck_hash] = luck
	if own.has("anchor"):
		armor += floor(max(0,-velocity)/2.0)
	if own.has("reverse") and velocity<0:
		velocity = -velocity
		attack += floor(velocity*5)
		out[Keys.stat_speed_hash] = velocity
	if own.has("flywheel") and velocity > 0:
		attack += floor(velocity*3)
		out[Keys.stat_speed_hash] = floor(velocity*0.5)
	if own.has("lastgun") and kit.guns==1:
		attack += 300
		multiplier += (12) - 1
	if own.has("spool"):
		var raw_attack=base[Keys.stat_attack_speed_hash]
		attack=max(attack,min(3000,attack+max(0,raw_attack)*(clamp(kit.wave,1,20)-1)))
	if own.has("rings"):
		var usable_harvest=max(0,fieldkit_relay(base[Keys.stat_harvesting_hash],harvest,60))
		health += floor(usable_harvest/2.0)
		out[Keys.stat_hp_regeneration_hash] = base[Keys.stat_hp_regeneration_hash]+floor(usable_harvest/10.0)
	if own.has("marrow"):
		out[Keys.stat_hp_regeneration_hash] += floor(10*max(0,base[Keys.stat_lifesteal_hash]))
		health += floor(2*max(0,out[Keys.stat_hp_regeneration_hash]))
	if own.has("yeast"):
		var factor=1 << int(min(5,floor(kit.wave/4.0)))
		health=max(health,min(99999,health+max(0,base[Keys.stat_max_hp_hash])*(factor-1)))
	if own.has("bunker"):
		var eligible=fieldkit_relay(base[Keys.stat_max_hp_hash],health,40)
		armor += min(999,3*floor(max(0,eligible)/25.0))
	if own.has("abacus"):
		engineering = fieldkit_grow(engineering,1 << int(min(6,kit.guns)),9999)
	if own.has("twin"):
		var shared=fieldkit_relay(base[Keys.stat_engineering_hash],engineering,24)
		var paired = max(shared,element)+floor(max(0,min(shared,element))/2.0)
		engineering = max(engineering,paired)
		element = paired
	if own.has("scope"):
		gun = fieldkit_grow(gun,1 << int(clamp(floor(reach/100.0),0,6)),9999)
	if own.has("dentures") and armor>0:
		var usable=fieldkit_relay(base[Keys.stat_armor_hash],armor,8)
		melee += min(9999,floor(pow(max(0,usable),2)))
		armor = 0
	if own.has("fold"):
		melee += floor(max(0,reach)/5.0)
		gun += floor(max(0,reach)/5.0)
		out[Keys.stat_range_hash] = min(0,reach)
	if own.has("mirror"):
		var left = fieldkit_relay(base[Keys.stat_melee_damage_hash],melee,24) if own.has("dentures") else melee
		var right = fieldkit_relay(base[Keys.stat_ranged_damage_hash],gun,24) if own.has("scope") else gun
		var mix = floor(0.85*(max(0,left)+max(0,right)))
		melee = max(melee,mix) if own.has("dentures") else mix
		gun = max(gun,mix) if own.has("scope") else mix
	if own.has("busbar"):
		var transfer_eng = fieldkit_relay(base[Keys.stat_engineering_hash],engineering,24)
		var transfer_melee = fieldkit_relay(base[Keys.stat_melee_damage_hash],melee,24)
		var transfer_gun = fieldkit_relay(base[Keys.stat_ranged_damage_hash],gun,24)
		var highest = max(max(transfer_eng,element),max(transfer_melee,transfer_gun))
		melee = max(melee,highest)
		gun = max(gun,highest)
		engineering = max(engineering,highest)
		element = highest
	if own.has("insurance"):
		crit += 2*max(0,base[Keys.stat_dodge_hash])
		bonus += 20*max(0,base[Keys.stat_dodge_hash]-60)
	if own.has("ticket"):
		var usable_luck = max(0,fieldkit_relay(base[Keys.stat_luck_hash],luck,75))
		var ticket_crit = fieldkit_relay(base[Keys.stat_crit_chance_hash],crit,30)+usable_luck
		crit += usable_luck
		bonus += 3*max(0,ticket_crit-100.0)
	if own.has("oath"):
		bonus += 15*max(0,-armor)
	if own.has("idle"):
		bonus += 6*max(0,-attack)
	if own.has("martyr"):
		var paid = fieldkit_relay(base[Keys.stat_max_hp_hash],health,40)
		bonus += 25*max(0,paid-1)
		health = 1
	if own.has("glass"):
		health = max(1,floor(health/5.0))
		multiplier += (3) - 1
	# Each multiplier acts once on the original damage. Converted
	# percentages are paid afterwards, never folded into another factor.
	bonus += (100.0+base[Keys.stat_percent_damage_hash])*(multiplier-1)
	# Bound only runaway new combinations. Ordinary stats and characters
	# without the new rules retain the game's existing behaviour.
	if bonus>99999.0 and (multiplier>3 or own.has("martyr") or own.has("invoice") or own.has("circus") or own.has("snakeeyes") or own.has("scrapyard") or own.has("disco") or own.has("giantstar") or own.has("insurance")):
		bonus = max(base[Keys.stat_percent_damage_hash],99999.0)
	# Pay after conversions. A drawback cannot become fuel for a new
	# multiplier (e.g. negative Speed with Reverse Gear or a new debt).
	if own.has("snakeeyes"):
		health = max(1,floor(health*0.5))
	if own.has("ticket"):
		armor -= 10
	# Pre-3.4 inventories can contain three or four movement penalties.
	# Respect the same two-slot limit for their largest slowdowns, without
	# removing old items or changing the price of any legal new build.
	var slows=[]
	if own.has("yeast"):
		slows.append(30)
	if own.has("scrapyard"):
		slows.append(25)
	if own.has("bunker"):
		slows.append(25)
	if own.has("disco"):
		slows.append(5*min(6,kit.lanes))
	if not slows.empty():
		slows.sort()
		for _i in min(ItemService.FIELDKIT_SLOTS,slows.size()):
			out[Keys.stat_speed_hash] -= slows.pop_back()
	if own.has("spool"):
		out[Keys.stat_range_hash] -= 150
	if own.has("abacus") and attack>0:
		attack = floor(attack*0.5)
	if own.has("circus"):
		armor -= 2*min(6,kit.pets)
	if own.has("scope"):
		attack -= 40
	if own.has("lastgun"):
		armor -= 6
	if own.has("invoice"):
		out[Keys.stat_hp_regeneration_hash] = min(0,out[Keys.stat_hp_regeneration_hash])
	if own.has("busbar"):
		out[Keys.stat_dodge_hash] -= 30
	if own.has("marrow"):
		out[Keys.stat_lifesteal_hash] = min(0,out[Keys.stat_lifesteal_hash])
	if own.has("insurance"):
		armor -= 8
	if own.has("reverse"):
		out[Keys.stat_range_hash] -= 100
	out[Keys.stat_max_hp_hash] = health
	out[Keys.stat_attack_speed_hash] = attack
	out[Keys.stat_armor_hash] = armor
	out[Keys.stat_engineering_hash] = engineering
	out[Keys.stat_elemental_damage_hash] = element
	out[Keys.stat_melee_damage_hash] = melee
	out[Keys.stat_ranged_damage_hash] = gun
	out[Keys.stat_crit_chance_hash] = crit
	out[Keys.stat_percent_damage_hash] = bonus
	return out
