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
	var cn = TranslationServer.get_locale().begins_with("zh")
	var used=ItemService.fieldkit_count(player_index)
	var slots=("极限 " if cn else "Risk ")+str(used)+"/"+str(ItemService.FIELDKIT_SLOTS)
	if used>ItemService.FIELDKIT_SLOTS:
		slots=("旧局已满" if cn else "Legacy · Full")
	caption=caption.replace("极限 · 共两格" if cn else "High stakes · 2 slots",slots)
	var id=Keys.generate_hash("item_fieldkit_"+key)
	if not owned and ItemService.fieldkit_full(id,player_index):
		return caption
	var next=not owned and not RunData.wave_in_progress
	if next:
		kit.wave=max(1,RunData.get_next_wave())
	var before=Utils.fieldkit_resolve(kit)
	var incoming=kit if owned else Utils.fieldkit_with_item(kit,row,player_index)
	var after=before if owned else Utils.fieldkit_resolve(incoming)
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
		"ticket":
			if after[Keys.stat_percent_damage_hash]!=before[Keys.stat_percent_damage_hash]:
				info=("伤害 " if cn else "DMG ")+delta(before,after,Keys.stat_percent_damage_hash,owned)+"%"
			else:
				info=("暴击 " if cn else "Crit ")+delta(before,after,Keys.stat_crit_chance_hash,owned)+"%"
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
	if next:
		head=("下波试算 " if cn else "Next ")
	var line=head+info
	if not owned:
		var need=requirement(key,incoming,cn)
		if need!="":
			line=("试算 · " if cn else "Est. ")+need
	if colored:
		line = "[color=#ffcf55]"+line+"[/color]"
	return caption+"\n"+line


func requirement(key,kit,cn):
	match key:
		"giantstar":
			if kit.reds==0:
				return "缺红武，精英照来" if cn else "No red weapon, still adds an elite"
		"disco":
			if kit.lanes==0:
				return "先选一张强化" if cn else "Draft a module first"
		"circus":
			if kit.pets==0:
				return "先养宠物" if cn else "Needs a pet"
		"lastgun":
			if kit.guns!=1:
				return "须只留一把武器" if cn else "Keep only one weapon"
		"scope":
			if kit.base[Keys.stat_range_hash]<100:
				return "范围还差 "+str(int(100-kit.base[Keys.stat_range_hash])) if cn else "Needs 100 Range"
		"spool":
			if kit.base[Keys.stat_attack_speed_hash]<=0:
				return "攻速仍非正数" if cn else "Needs positive Speed"
	return ""


func delta(left,right,stat,owned):
	var value_now = int(right[stat])
	if owned or int(left[stat])==value_now:
		return str(value_now)
	return str(int(left[stat]))+" → "+str(value_now)
