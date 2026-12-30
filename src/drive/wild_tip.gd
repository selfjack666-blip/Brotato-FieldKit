extends "res://items/global/effect.gd"

# A dynamic native item description. Red Giant also carries the elite roll.
static func get_id() -> String:
	return "spudlab_fieldkit_wild_tip"


func get_text(player_index: int, colored: bool = true) -> String:
	var caption = .get_text(player_index,colored)
	if player_index<0 or player_index>=RunData.players_data.size() or not Utils.fieldkit_wild.has(text_key):
		return caption
	var row = Utils.fieldkit_wild[text_key]
	var kit = Utils.fieldkit_bag(player_index,true)
	var key = row.key
	var owned = kit.own.has(key)
	var before = Utils.fieldkit_resolve(kit)
	var after = Utils.fieldkit_preview(kit,row,player_index) if not owned else before
	var cn = TranslationServer.get_locale().begins_with("zh")
	var info = ""
	match key:
		"yeast","marrow":
			info = ("生命 " if cn else "HP ")+delta(before,after,Keys.stat_max_hp_hash,owned)
		"spool","reverse":
			info = ("攻速 " if cn else "Speed ")+delta(before,after,Keys.stat_attack_speed_hash,owned)+"%"
		"abacus","busbar":
			info = ("工程 " if cn else "Eng ")+delta(before,after,Keys.stat_engineering_hash,owned)
		"dentures":
			info = ("近战 " if cn else "Melee ")+delta(before,after,Keys.stat_melee_damage_hash,owned)
		"bunker":
			info = ("护甲 " if cn else "Armor ")+delta(before,after,Keys.stat_armor_hash,owned)
		"insurance":
			info = ("暴击 " if cn else "Crit ")+delta(before,after,Keys.stat_crit_chance_hash,owned)+"%"
		"scope":
			info = ("远程 " if cn else "Ranged ")+delta(before,after,Keys.stat_ranged_damage_hash,owned)
		"snakeeyes":
			info = ("幸运 " if cn else "Luck ")+delta(before,after,Keys.stat_luck_hash,owned)
		"scrapyard":
			info = ("收获 " if cn else "Harvest ")+delta(before,after,Keys.stat_harvesting_hash,owned)
		_:
			info = ("伤害 " if cn else "DMG ")+delta(before,after,Keys.stat_percent_damage_hash,owned)+"%"
	var head = ("现有 " if cn else "Now ") if owned else ("试算 " if cn else "Est. ")
	var line = head+info
	if colored:
		line = "[color=#ffcf55]"+line+"[/color]"
	var used = ItemService.fieldkit_count(player_index)
	var slots = ("极限 " if cn else "Risk ")+str(used)+"/"+str(ItemService.FIELDKIT_SLOTS)
	caption = caption.replace("极限 · 共两格" if cn else "High stakes · 2 slots",slots)
	return caption+"\n"+line


func delta(left,right,stat,owned):
	var value_now = int(right[stat])
	if owned or int(left[stat])==value_now:
		return str(value_now)
	return str(int(left[stat]))+" → "+str(value_now)
