extends "res://lab/wild.gd"
# Evaluate the shipping resolver in a live, isolated instance of the game.
# Reading the loadout here is deterministic and does not mutate a save.
func test_wild():
	var f=File.new()
	if f.open("user://probes.json",File.READ)!=OK:
		check(false,"missing stat vectors")
		finish()
		return
	var vectors=parse_json(f.get_as_text())
	f.close()
	var answers=[]
	for probe in vectors:
		var kit=probe.context.duplicate()
		kit.own={}
		kit.base={}
		for stat in probe.before:
			var hash_key=Keys.generate_hash("stat_"+stat)
			kit.base[hash_key]=int(probe.before[stat])
		for k in probe.items:
			kit.own[k]=true
			var item=db.entries[k]
			if item.tier==0:
				kit.whites+=1
			for stat in item.stats:
				kit.base[Keys.generate_hash(stat)]+=int(item.stats[stat])
		var result=Utils.fieldkit_resolve(kit)
		var panel={}
		for stat in probe.before:
			panel[stat]=result[Keys.generate_hash("stat_"+stat)]
		answers.append(panel)
	if f.open("user://answers.json",File.WRITE)!=OK:
		check(false,"cannot store native results")
		finish()
		return
	f.store_string(to_json(answers))
	f.close()
	check(answers.size()==vectors.size() and answers.size()>=400,"all panel outputs written")
	finish()
