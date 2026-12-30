extends "res://singletons/item_service.gd"

# Only the shop's normal slots enter this scope. Guarantees, locked slots,
# loot crates, drafting, and level-ups keep their native code path.
var fieldkit_weighted = true
var fieldkit_shelf = {}
var fieldkit_stakes = {}
var fieldkit_conflicts = {}
const FIELDKIT_SLOTS = 2
var fieldkit_pets = {}
var fieldkit_bonds = {}
var fieldkit_companions = {}
var fieldkit_wanted = {}
var fieldkit_customer = -1
var fieldkit_loadout = {}
var fieldkit_seen = 0
var fieldkit_catalog = {}
var fieldkit_target = null
const FIELDKIT_REQUEST = "SpudLab-FieldKit/request"
const FIELDKIT_EXTRA_DRAWS = 26


# Read the real inventory (including cursed copies and legacy runs).
# Locked cards reserve neither a slot nor the player's money.
func fieldkit_count(i):
	var n=0
	if i>=0 and i<RunData.players_data.size():
		for item in RunData.get_player_items_ref(i):
			if fieldkit_stakes.has(item.my_id_hash):
				n+=1
	return n


func fieldkit_conflict(id,i):
	return fieldkit_conflicts.has(id) and RunData.get_nb_item(fieldkit_conflicts[id],i)>0


func fieldkit_full(id,i):
	return fieldkit_stakes.has(id) and (fieldkit_count(i)>=FIELDKIT_SLOTS or fieldkit_conflict(id,i))


func fieldkit_good(item):
	return fieldkit_catalog.has(item.my_id_hash) or item.my_id.begins_with("item_spudlab_") or (item.my_id.begins_with("item_fieldkit_") and not item.my_id.begins_with("item_fieldkit_module_"))


# The player object lives for the current run only. No synthetic items,
# inventory effects or save fields are needed for this preference.
func fieldkit_select(item_hash):
	if RunData.is_coop_run or RunData.players_data.size()!=1:
		return false
	var player=RunData.players_data[0]
	if item_hash==null:
		if player.has_meta(FIELDKIT_REQUEST):
			player.remove_meta(FIELDKIT_REQUEST)
		return true
	if fieldkit_full(item_hash,0) or not fieldkit_catalog.has(item_hash) or item_hash in player.banned_items:
		return false
	if RunData.get_remaining_max_nb_item(fieldkit_catalog[item_hash],0)<=0:
		return false
	player.set_meta(FIELDKIT_REQUEST,item_hash)
	return true


func fieldkit_request():
	if RunData.is_coop_run or RunData.players_data.size()!=1:
		return null
	var player=RunData.players_data[0]
	if not player.has_meta(FIELDKIT_REQUEST):
		return null
	var id=player.get_meta(FIELDKIT_REQUEST)
	var item=fieldkit_catalog.get(id)
	if item==null or fieldkit_full(id,0) or id in player.banned_items or RunData.get_remaining_max_nb_item(item,0)<=0:
		player.remove_meta(FIELDKIT_REQUEST)
		return null
	return item


func fieldkit_in_slots(item,slots):
	for slot in slots:
		if not slot.empty() and slot[0]!=null and slot[0].my_id_hash==item.my_id_hash:
			return true
	return false


func get_player_shop_items(wave: int, player_index: int, args: ItemServiceGetShopItemsArgs) -> Array:
	if not fieldkit_weighted or fieldkit_shelf.empty():
		return .get_player_shop_items(wave, player_index, args)
	fieldkit_customer = player_index
	fieldkit_target = fieldkit_request() if player_index==0 else null
	if fieldkit_target!=null and (fieldkit_in_slots(fieldkit_target,args.prev_items) or fieldkit_in_slots(fieldkit_target,args.locked_items)):
		fieldkit_target = null
	fieldkit_loadout.clear()
	fieldkit_wanted.clear()
	var held = {}
	for item in RunData.get_player_items_ref(player_index):
		if fieldkit_bonds.has(item.my_id_hash):
			held[item.my_id_hash] = true
	for id in held:
		if not held.has(fieldkit_bonds[id]):
			fieldkit_wanted[fieldkit_bonds[id]] = true
	fieldkit_seen = 0
	for weapon in RunData.get_player_weapons_ref(player_index):
		if weapon.weapon_id.begins_with("weapon_fieldkit_"):
			fieldkit_loadout[weapon.weapon_id_hash] = true
			var mate=fieldkit_companions.get(weapon.weapon_id_hash)
			if mate!=null and RunData.get_nb_item(mate,player_index)==0:
				fieldkit_wanted[mate]=true
	var offers = .get_player_shop_items(wave, player_index, args)
	fieldkit_customer = -1
	fieldkit_target = null
	return offers


func _get_rand_item_for_wave(wave: int, player_index: int, type: int, args: GetRandItemForWaveArgs) -> ItemParentData:
	# Let the native picker enforce max_nb, even on its backup pools.
	# Never mutate the list used by the next slot, or another player.
	var original = args.owned_and_shop_items
	if type==TierData.ITEMS:
		var used = fieldkit_count(player_index)
		if used>=FIELDKIT_SLOTS:
			args.owned_and_shop_items = original + fieldkit_stakes.values()
		elif used>0:
			for id in fieldkit_conflicts:
				if fieldkit_conflict(id,player_index):
					args.owned_and_shop_items = original + [fieldkit_stakes[id]]
					break
	var result = fieldkit_draw(wave,player_index,type,args)
	args.owned_and_shop_items = original
	return result


func fieldkit_draw(wave,player_index,type,args):
	if player_index != fieldkit_customer or args.skip_item_effect_modifications:
		return ._get_rand_item_for_wave(wave, player_index, type, args)
	# Ask the native picker for eligible candidates. Fix the original tier,
	# skip any curse/price/effect processing until the winner is known, and
	# leave the original pool and exclusions unmodified.
	var old_tier = args.fixed_tier
	args.skip_item_effect_modifications = true
	var pick = ._get_rand_item_for_wave(wave, player_index, type, args)
	args.fixed_tier = pick.tier
	if type == TierData.ITEMS:
		# Include the 17 earlier items too. Relax the bias after the
		# first hit without suppressing the rest of a themed shelf.
		var attempts = 6 if fieldkit_seen == 0 else 3
		for _try in attempts:
			if fieldkit_good(pick):
				break
			var extra = ._get_rand_item_for_wave(wave, player_index, type, args)
			if fieldkit_good(extra):
				pick = extra
		# Look for a pet's matching piece (or vice versa) within the rolled
		# tier. Never force an offer or touch the player's locked items.
		if fieldkit_seen==0 and not fieldkit_wanted.empty() and not fieldkit_wanted.has(pick.my_id_hash) and (fieldkit_target==null or fieldkit_target.my_id_hash!=pick.my_id_hash):
			for _match in 5:
				var candidate = ._get_rand_item_for_wave(wave,player_index,type,args)
				if fieldkit_wanted.has(candidate.my_id_hash):
					pick = candidate
					break
		# One matching-tier item slot per shelf. Only accept the target
		# if the native picker itself returns it. Keep the original roll on
		# a miss, and leave pricing, curse and mutation to the final call.
		if fieldkit_target!=null and pick.tier==fieldkit_target.tier:
			var target=fieldkit_target
			fieldkit_target=null
			if pick.my_id_hash!=target.my_id_hash and not fieldkit_in_slots(target,args.excluded_items):
				for _draw in FIELDKIT_EXTRA_DRAWS:
					var candidate=._get_rand_item_for_wave(wave,player_index,type,args)
					if candidate.my_id_hash==target.my_id_hash and candidate.tier==pick.tier:
						pick=candidate
						break
		if fieldkit_good(pick):
			fieldkit_seen += 1
	elif type == TierData.WEAPONS:
		# A held family has priority. Each extra roll still respects tags,
		# the shop's previous offers and the character's weapon constraints.
		var attempts = 2 if not fieldkit_loadout.empty() else 1
		for _try in attempts:
			if fieldkit_loadout.has(pick.weapon_id_hash) and RunData.can_take_weapon(pick,player_index):
				break
			var extra = ._get_rand_item_for_wave(wave, player_index, type, args)
			# At six weapons a lower-grade duplicate may be unusable. Keep
			# the native roll, but only boost candidates the player can buy.
			if not fieldkit_shelf.has(extra.my_id_hash) or not RunData.can_take_weapon(extra,player_index):
				continue
			if fieldkit_loadout.has(extra.weapon_id_hash) or not fieldkit_shelf.has(pick.my_id_hash) or not RunData.can_take_weapon(pick,player_index):
				pick = extra
	args.fixed_tier = old_tier
	args.skip_item_effect_modifications = false
	return apply_item_effect_modifications(pick, player_index)
