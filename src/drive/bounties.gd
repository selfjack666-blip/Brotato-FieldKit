extends "res://singletons/run_data.gd"

# The only persistent values are the four capped counters of this run.
# A draw completes one missing skill. No wallet, ticket or extra save file.
var fieldkit_skill_gear = {}
const FIELDKIT_RECORD = "spudlab_fieldkit_skills_v1"
const FIELDKIT_GOALS = {"dash":800.0,"cast":28.0,"rewind":90.0,"finish":3.0}


func fieldkit_skills(create=false):
	if is_coop_run or players_data.size()!=1:
		return {}
	var p=players_data[0]
	if not p.has_meta(FIELDKIT_RECORD):
		if not create:
			return {}
		p.set_meta(FIELDKIT_RECORD,{"dash":0.0,"cast":0.0,"rewind":0.0,"finish":0.0})
	return p.get_meta(FIELDKIT_RECORD)


func fieldkit_advance(progress,key,amount):
	if progress.empty() or progress[key]>=FIELDKIT_GOALS[key] or amount<=0:
		return false
	progress[key]=min(FIELDKIT_GOALS[key],progress[key]+amount)
	return progress[key]>=FIELDKIT_GOALS[key]


func fieldkit_locked(progress):
	var pending=[]
	for key in FIELDKIT_GOALS:
		if progress.get(key,0.0)<FIELDKIT_GOALS[key]:
			pending.append(key)
	return pending


func fieldkit_draw_skill(seed_value):
	var progress=fieldkit_skills(true)
	var pending=fieldkit_locked(progress)
	if progress.empty() or pending.empty():
		return ""
	var rng=RandomNumberGenerator.new()
	rng.seed=seed_value
	var chosen=pending[rng.randi_range(0,pending.size()-1)]
	fieldkit_advance(progress,chosen,FIELDKIT_GOALS[chosen])
	return chosen


func fieldkit_participates():
	if is_coop_run or players_data.size()!=1:
		return false
	var hero=get_player_character(0)
	if hero!=null and hero.my_id.begins_with("character_fieldkit_"):
		return true
	for item in get_player_items_ref(0):
		if item.my_id.begins_with("item_fieldkit_module_"):
			return true
		if item.my_id.begins_with("item_fieldkit_") and fieldkit_skill_gear.has(item.my_id.trim_prefix("item_fieldkit_")):
			return true
	for weapon in get_player_weapons_ref(0):
		if weapon.weapon_id.begins_with("weapon_fieldkit_"):
			return true
	return false


func get_state() -> Dictionary:
	var state=.get_state()
	var progress=fieldkit_skills()
	# Saving immediately after joining in a shop must serialize zeroes.
	# Otherwise this new run would look like a pre-bounty save on reload.
	if progress.empty() and fieldkit_participates():
		progress=fieldkit_skills(true)
	if not progress.empty():
		state[FIELDKIT_RECORD]=progress.duplicate()
	return state


func resume_from_state(state: Dictionary) -> void:
	.resume_from_state(state)
	if is_coop_run or players_data.size()!=1:
		return
	var saved=state.get(FIELDKIT_RECORD,null)
	if saved is Dictionary:
		var progress=fieldkit_skills(true)
		for key in FIELDKIT_GOALS:
			var value=saved.get(key,0.0)
			progress[key]=clamp(float(value),0.0,FIELDKIT_GOALS[key]) if typeof(value) in [TYPE_INT,TYPE_REAL] else 0.0
	elif current_wave>1 and fieldkit_participates():
		# Legacy participants already had immediate access, including
		# original characters who joined via equipment only.
		players_data[0].set_meta(FIELDKIT_RECORD,FIELDKIT_GOALS.duplicate())
