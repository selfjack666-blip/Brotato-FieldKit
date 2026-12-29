extends "res://singletons/item_service.gd"

# Only the shop's normal slots enter this scope. Guarantees, locked slots,
# loot crates, drafting, and level-ups keep their native code path.
var fieldkit_weighted = true
var fieldkit_shelf = {}
var fieldkit_pets = {}
var fieldkit_bonds = {}
var fieldkit_wanted = {}
var fieldkit_customer = -1
var fieldkit_loadout = {}
var fieldkit_seen = 0


func get_player_shop_items(wave: int, player_index: int, args: ItemServiceGetShopItemsArgs) -> Array:
	if not fieldkit_weighted or fieldkit_shelf.empty():
		return .get_player_shop_items(wave, player_index, args)
	fieldkit_customer = player_index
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
	var offers = .get_player_shop_items(wave, player_index, args)
	fieldkit_customer = -1
	return offers


func _get_rand_item_for_wave(wave: int, player_index: int, type: int, args: GetRandItemForWaveArgs) -> ItemParentData:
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
		# Ease off after a hit so four offers rarely all contain new stock.
		var attempts = 5 if fieldkit_seen == 0 else 1
		for _try in attempts:
			if fieldkit_shelf.has(pick.my_id_hash) or fieldkit_pets.has(pick.my_id_hash):
				break
			var extra = ._get_rand_item_for_wave(wave, player_index, type, args)
			if fieldkit_shelf.has(extra.my_id_hash) or (_try<3 and fieldkit_pets.has(extra.my_id_hash)):
				pick = extra
		# Look for a pet's matching piece (or vice versa) within the rolled
		# tier. Never force an offer or touch the player's locked items.
		if fieldkit_seen==0 and not fieldkit_wanted.empty() and not fieldkit_wanted.has(pick.my_id_hash):
			for _match in 5:
				var candidate = ._get_rand_item_for_wave(wave,player_index,type,args)
				if fieldkit_wanted.has(candidate.my_id_hash):
					pick = candidate
					break
		if fieldkit_shelf.has(pick.my_id_hash) or fieldkit_pets.has(pick.my_id_hash):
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
