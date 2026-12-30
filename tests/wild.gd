extends "res://lab/encore.gd"
# All purchases, transitions and inventory queries use the editor profile.

func test_v31seed():
	test_tune()


func test_v31resume():
	test_tune_again()


func equip_wild(keys):
	for k in keys:
		RunData.add_item(db.objects[k],0)


func test_wild():
	seed(832)
	setup("vanilla")
	var n = 0
	for key in db.rules:
		if not db.entries[key].get("wild",false):
			continue
		n += 1
		var item = db.objects[key]
		var raw = Utils.fieldkit_bag(0,true).base
		var count = RunData.get_player_items_ref(0).size()
		var tooltip = item.get_effects_text(0)
		check(item.max_nb==1 and "试算" in tooltip and item.icon.get_size()==Vector2(128,128), "unique native preview "+key)
		check(Utils.fieldkit_bag(0,true).base.hash()==raw.hash() and count==RunData.get_player_items_ref(0).size(), "preview has no side effects "+key)
		RunData.add_item(item,0)
		check("现有" in item.get_effects_text(0) and db.inventory(0).gear.has(key), "owned display "+key)
		RunData.remove_item(item,0)
		check(not db.inventory(0).gear.has(key) and raw.hash()==Utils.fieldkit_bag(0,true).base.hash(), "unequip "+key)
	check(n==18,"eighteen new stat items")
	setup("vanilla")
	equip_wild(["yeast","rings"])
	set_raw("max_hp",40)
	set_raw("harvesting",40)
	set_raw("percent_damage",0)
	for pair in [[1,60],[3,60],[4,100],[7,100],[8,180],[12,340],[16,660],[19,660],[20,1300],[200,1300]]:
		RunData.current_wave = pair[0]
		check(at("max_hp")==pair[1] and RunData.get_player_max_health(0)==pair[1],"wave scaling "+str(pair[0]))
	equip_wild(["martyr"])
	set_raw("max_hp",40)
	check(at("max_hp")==1 and at("percent_damage")==1975,"sacrifice uses at most forty converted HP")
	check(WeaponService.apply_damage_bonus(100,0)==2075,"native weapon uses 20.75x multiplier")
	equip_wild(["glass"])
	check(at("max_hp")==1 and at("percent_damage")==2175,"grandfathered glass no longer multiplies converted damage")
	set_raw("max_hp",5500)
	check(at("percent_damage")==99999,"damage safety ceiling")
	set_raw("max_hp",40)
	RunData.remove_item(db.objects.martyr,0)
	check(at("max_hp")==157 and at("percent_damage")==200 and Utils.fieldkit_raw(Keys.stat_max_hp_hash,0)==24,"remove sacrifice and its flat 16 HP with glass active")
	setup("vanilla")
	equip_wild(["snakeeyes","ticket"])
	set_raw("luck",50)
	set_raw("crit_chance",0)
	set_raw("percent_damage",0)
	check(at("luck")==2500 and at("crit_chance")==125 and at("percent_damage")==75,"125 effective luck without losing 2500 real Luck")
	set_raw("luck",-5)
	check(at("luck")==-5 and at("percent_damage")==0,"negative luck stays negative")
	set_raw("luck",400)
	check(at("luck")==9999,"luck ceiling")
	setup("vanilla")
	RunData.current_wave=10
	equip_wild(["spool","lastgun","flywheel"])
	set_raw("speed",10)
	set_raw("attack_speed",20)
	set_raw("percent_damage",0)
	check(at("attack_speed")==530 and at("percent_damage")==1100,"redline only multiplies base attack speed")
	var other = RunData.add_weapon(db.families.ram[0],0)
	check(at("attack_speed")==230 and at("percent_damage")==0,"second weapon disables lone chamber")
	RunData.remove_weapon(other,0)
	check(at("attack_speed")==530 and at("percent_damage")==1100,"back to one weapon")
	set_raw("attack_speed",-400)
	check(at("attack_speed")==-70,"redline leaves negative attack speed alone")
	setup("vanilla")
	equip_wild(["abacus","twin","busbar"])
	set_raw("engineering",20)
	set_raw("elemental_damage",10)
	for i in range(5):
		RunData.add_weapon(db.families[["rail","ram","sickle","deed","hive"][i]][0],0)
	for key in ["engineering","elemental_damage","melee_damage","ranged_damage"]:
		check(at(key)==(1280 if key=="engineering" else 49),"six guns, twin and adapter "+key)
	setup("vanilla")
	equip_wild(["dentures","anchor","scope","fold"])
	set_raw("armor",15)
	set_raw("speed",-10)
	set_raw("range",600)
	set_raw("melee_damage",2)
	set_raw("ranged_damage",9)
	check(at("armor")==0 and at("melee_damage")==347 and at("ranged_damage")==696 and at("range")==0,"armor and range spent once")
	equip_wild(["mirror"])
	set_raw("melee_damage",2)
	check(at("melee_damage")==347 and at("ranged_damage")==696,"mirror preserves raised sources without duplicating them")
	setup("vanilla")
	equip_wild(["circus","invoice"])
	for key in RunData.primary_stats_list:
		RunData.add_stat(key,-int(Utils.fieldkit_raw(key,0)),0)
	set_raw("max_hp",10)
	set_raw("armor",-3)
	set_raw("lifesteal",-3)
	check(at("percent_damage")==300,"two negative stats include life steal")
	TempStats.add_stat(Keys.stat_armor_hash,4,0)
	check(at("percent_damage")==100,"temporary gains remove one debt")
	TempStats.remove_stat(Keys.stat_armor_hash,4,0)
	set_raw("attack_speed",10)
	var shield = ItemService.get_element_safe(ItemService.items,"item_jellyshield")
	RunData.add_item(shield,0)
	check(at("percent_damage")==400,"base game pet adds one factor without multiplying the other")
	equip_wild(db.pets)
	check(at("percent_damage")==6600,"total pet payout capped at six")
	for i in 80:
		Utils.reset_stat_cache(0)
		if at("percent_damage")!=6600:
			check(false,"re-read multiplied damage")
			break
	RunData.remove_item(db.objects.circus,0)
	check(at("percent_damage")==300,"pet payout reverses")
	setup("vanilla")
	equip_wild(["scrapyard","flywheel","yeast","rings"])
	set_raw("harvesting",24)
	set_raw("max_hp",20)
	set_raw("percent_damage",0)
	RunData.current_wave=4
	check(at("harvesting")==40 and at("max_hp")==52 and at("percent_damage")==16,"four common items including self feed yeast")
	setup("vanilla")
	equip_wild(["marrow","bunker","yeast","rings"])
	RunData.current_wave = 12
	set_raw("armor",4)
	set_raw("max_hp",20)
	set_raw("harvesting",60)
	set_raw("hp_regeneration",4)
	set_raw("lifesteal",5)
	check(at("hp_regeneration")==60 and at("max_hp")==310 and at("armor")==7,"blood orchard feeds giant yeast and fortress")
	equip_wild(["dentures"])
	set_raw("melee_damage",1)
	check(at("armor")==0 and at("melee_damage")==65,"base 4 plus 4 from teeth, no compound armor growth")
	setup("vanilla")
	equip_wild(["insurance","ticket"])
	set_raw("dodge",80)
	set_raw("luck",10)
	set_raw("crit_chance",0)
	set_raw("percent_damage",0)
	check(at("crit_chance")==170 and at("percent_damage")==400 and Utils.get_capped_stat(Keys.stat_dodge_hash,0)==60,"dodge overcap retained without disabling native cap")
	setup("vanilla")
	equip_wild(["reverse","flywheel","anchor"])
	set_raw("armor",0)
	set_raw("speed",-30)
	set_raw("attack_speed",0)
	check(at("armor")==15 and at("speed")==15 and at("attack_speed")==240,"negative speed flips before flywheel")
	setup("vanilla")
	equip_wild(["disco","static","capacitor","dew"])
	set_raw("percent_damage",0)
	check(at("percent_damage")==300,"two disciplines from three cards")
	RunData.remove_item(db.objects.dew,0)
	check(at("percent_damage")==100,"lost second channel")
	setup("vanilla")
	RunData.remove_weapon(RunData.get_player_weapons_ref(0)[0],0)
	equip_wild(["giantstar"])
	for key in ["ram","rail","nova","sickle","deed","hive"]:
		RunData.add_weapon(db.families[key][3],0)
	set_raw("percent_damage",0)
	check(at("percent_damage")==72800 and WeaponService.apply_damage_bonus(100,0)==72900,"six red weapons give exactly 729x")
	print("WILD numbers checked")
	finish()


func test_gadgets():
	setup("vanilla")
	equip_wild(["rollers","backtrack","sundial","doublecore","firecracker","seedpouch","axle"])
	set_raw("dodge",30)
	RunData.current_wave = 4
	RunData.add_stat(Keys.stat_max_hp_hash,200,0)
	begin_arena()
	yield(get_tree().create_timer(3.4),"timeout")
	var a=get_tree().current_scene.get_node("FieldKitPilot0")
	var d=a.drive
	var s=d.surge
	var e=a.totals.events
	check(a.skill=="arc" and d.charges==7 and a.hud.pips.size()==7,"active gadget unlocks the native-character hotkeys and seven pips")
	check(d.dash(Vector2.RIGHT),"first skate dash")
	yield(get_tree().create_timer(0.42),"timeout")
	check(d.dash(Vector2.LEFT) and e.get("rollers",0)==1,"second skate dash slams")
	yield(get_tree().create_timer(0.42),"timeout")
	d.charges=0
	check(d.rewind() and e.get("backtrack",0)==2 and d.charges==7,"return at full charge")
	var target=held_foe(a,275,0.1,800000)
	a.ready_in=0
	check(a.use_skill() and e.get("firecracker",0)==6 and a._alive(target),"Q triggers six rockets")
	var before=e.get("seedpouch",0)
	prime_form(a,"arc")
	check(e.get("seedpouch",0)==before+2,"a core plants two sprouts")
	check(abs(s.until-a.seconds-8)<0.01 and a.drive.encore.WINDOW==2.4,"hourglass widens both timers")
	s.until=a.seconds+2.15
	d.chronos=8.5
	check(d.encore.finish() and s.charge==2 and d.chronos==4.5,"two cores and four seconds refunded late")
	check(not d.encore.finish() and e.get("doublecore",0)==1,"no repeated refund")
	yield(get_tree().create_timer(0.23),"timeout")
	snapshot("gadgets")
	finish()


func test_wild_shop():
	setup("arc",6)
	RunData.current_wave = 16
	RunData.add_gold(4000,0)
	set_raw("luck",43)
	set_raw("percent_damage",0)
	set_raw("crit_chance",0)
	set_raw("max_hp",44)
	var current=mode=="wild_shop"
	var keys=["snakeeyes","rollers","sundial","ticket"] if current else ["snakeeyes","yeast","spool","ticket"]
	for key in keys:
		RunData.forced_shop_items.append([db.objects[key],16])
	var shop = add_scene(RunData.get_shop_scene_path())
	yield(get_tree().create_timer(0.86),"timeout")
	snapshot("wild_offers")
	for j in 4:
		var card = shop._get_shop_items_container(0).get_shop_item_node(j)
		var key = db.identities[card.item_data.my_id]
		var amount = RunData.get_player_gold(0)
		var cost = card.value
		if key=="snakeeyes":
			check("2500" in card.item_data.get_effects_text(0),"dice estimate before purchase")
		card._button.emit_signal("pressed")
		yield(get_tree().create_timer(0.23),"timeout")
		check(RunData.get_player_gold(0)==amount-cost and db.inventory(0).gear.has(key),"normal purchase "+key)
	check(at("max_hp")== (22 if current else 832) and at("luck")==4900,"merchant updates HP and Luck")
	check(at("percent_damage")== (135 if current else 14400),"version specific payout for 70 raw Luck")
	var before = at("percent_damage")
	snapshot("wild_receipt")
	if mode=="wild_shop":
		check(ItemService.fieldkit_select(db.objects.axle.my_id_hash),"save with a pending shop request")
	shop.on_paused()
	yield(get_tree().create_timer(0.45),"timeout")
	check(ProgressData.saved_run_state.has_run_state and at("percent_damage")==before,"save is stat neutral")
	finish()


func test_wild_reload():
	if not ProgressData.saved_run_state.has_run_state:
		check(false,"no 3.2 fixture")
		finish()
		return
	RunData.continue_current_run_in_shop()
	var shop = add_scene(RunData.get_shop_scene_path())
	yield(get_tree().create_timer(0.82),"timeout")
	if mode=="wild_reload":
		check(ItemService.fieldkit_request()==null,"requests do not change native save files")
	var expected_hp=22 if mode=="wild_reload" else 416
	check(at("luck")==4900 and at("percent_damage")==135 and at("max_hp")==expected_hp,"restored four purchases with new stakes")
	check(ItemService.fieldkit_count(0)==(2 if mode=="wild_reload" else 4),"older inventories above cap stay intact")
	check(not ItemService.fieldkit_select(db.objects.martyr.my_id_hash),"full after load")
	var dice = RunData.get_player_item(db.objects.snakeeyes.my_id_hash,0)
	check("灌铅骰子" in dice.get_name_text() and "4900" in dice.get_effects_text(0),"restored dynamic item text")
	shop._get_go_button(0).emit_signal("pressed")
	yield(get_tree().create_timer(2.55),"timeout")
	var a=get_tree().current_scene.get_node("FieldKitPilot0")
	check(a.pilot.max_stats.health==expected_hp and a.drive.arsenal.guns.size()==1,"live HP matches receipt")
	check(WeaponService.apply_damage_bonus(100,0)==235,"live 2.35x after restart")
	var target=spawn_near(a,280,0,1300000)
	var before=target.current_stats.health
	yield(get_tree().create_timer(0.98),"timeout")
	check(target.current_stats.health<before and a._valid(),"real weapon hits a live target with large stats")
	snapshot("wild_fight")
	finish()


func test_choreography():
	setup("arc",6)
	RunData.add_stat(Keys.stat_max_hp_hash,300,0)
	DebugService.no_enemies=true
	for key in db.pets:
		equip_wild([key,db.entries[key].gear])
	begin_arena()
	yield(get_tree().create_timer(2.65),"timeout")
	var a=get_tree().current_scene.get_node("FieldKitPilot0")
	var p=a.pilot
	var pets={}
	var events=a.totals.events
	var fx=a.pet_tracks
	for pet in a.spawner.pets:
		if not "species" in pet:
			continue
		var key=pet.species
		pets[key]=pet
		pet.timer=30.0
		pet.winding=false
		pet.snip_at=30.0
		var frames=db.pet_book(key)
		check(pet.trained and pet.loaded and frames.size()==24 and frames[8]==pet.poses[8],"cached poses and matching gear "+key)
	check(pets.size()==6 and is_instance_valid(fx) and fx.channels.size()==3,"six trained pets share one effect surface and three voices")
	if pets.size()!=6 or not is_instance_valid(fx):
		finish()
		return
	for i in 9:
		held_foe(a,278,TAU*i/9.0,200000)
	for i in 6:
		a.world.spawn_gold(1,p.global_position+Vector2.RIGHT.rotated(0.23*i)*432,0)
	yield(get_tree().create_timer(0.15),"timeout")
	var pose0=pets.volt.sprite.texture
	var before=a.totals.damage
	pets.volt.travel=209
	pets.volt._chain()
	check(pets.volt.travel==209,"no early discharge")
	pets.volt.travel=210
	pets.volt._chain()
	check(pets.volt.travel==0 and a.totals.damage>before and fx.layers.back().kind=="volt" and fx.layers.back().targets.size()==6,"half charge triggers six real chain hits")
	yield(get_tree().create_timer(0.08),"timeout")
	check(pets.volt.pose_index>=7 and pets.volt.sprite.texture!=pose0,"real attack swaps the native sprite")
	get_tree().paused=true
	var frozen=[pets.volt.pose_index,a.seconds,fx.now]
	yield(get_tree().create_timer(0.18,true),"timeout")
	check(frozen==[pets.volt.pose_index,a.seconds,fx.now],"pause freezes impact and animation together")
	get_tree().paused=false
	yield(get_tree().create_timer(0.07),"timeout")
	snapshot("six_zaps")
	var proj_scene=load("res://projectiles/bullet_enemy/enemy_projectile.tscn")
	var proj=a.world.get_node_from_pool(proj_scene.get_instance_id(),a.world._enemy_projectiles)
	if proj==null:
		proj=proj_scene.instance()
		proj.set_meta("pool_id",proj_scene.get_instance_id())
		a.world.add_enemy_projectile(proj)
	else:
		proj.shoot()
	proj.global_position=p.global_position+Vector2(140,0)
	proj.velocity=Vector2.LEFT*26
	pets.aegis._intercept()
	check(not proj._hitbox.active and events.get("aegis_bolt",0)==3 and pets.aegis.timer==0.55 and fx.layers.back().targets.size()==4,"shield interrupts a real shot and retaliates on three targets")
	var close=held_foe(a,206,0,80000)
	close.global_position=pets.aegis.global_position+Vector2.RIGHT*78
	pets.aegis._snip()
	check(events.get("aegis_snip",0)==1 and fx.layers.back().kind=="jaw","beetle can attack before ranged enemies arrive")
	p.current_stats.health-=25
	var old_heal=a.totals.healing
	var old_seed=events.get("tuber_seed",0)
	pets.tuber.timer=0.0
	pets.blister.timer=0.0
	yield(get_tree().create_timer(0.065),"timeout")
	check(pets.tuber.winding and pets.blister.winding and pets.tuber.pose_index in [4,5,6] and pets.blister.pose_index in [4,5,6],"tongue and bombs telegraph before the hit")
	yield(get_tree().create_timer(0.155),"timeout")
	check(a.totals.healing==old_heal+4 and events.get("tuber_seed",0)==old_seed+1 and pets.tuber.timer<3,"root feeds and plants on the same bite")
	check(a.shells.size()==4 and a.shells[0].has("launch") and a.shells[3].length>1.2,"four staggered arcing bombs")
	snapshot("food_fight")
	var picked=pets.magnet._collect()
	check(picked==6 and pets.magnet.blades==2 and fx.layers.back().targets.size()==6,"two blades from six real material pickups")
	pets.magnet._blade()
	check(pets.magnet.blades==1 and fx.layers.back().kind=="blade","first magnetic blade emitted")
	pets.maw._leap()
	check(pets.maw.rush and fx.layers.back().kind=="pounce","hound begins a visible lunge")
	yield(get_tree().create_timer(0.49),"timeout")
	check(not pets.maw.rush and pets.maw.second_power>0,"hound lands, records follow-up power")
	yield(get_tree().create_timer(0.25),"timeout")
	check(events.get("magnet_blade",0)==2 and events.get("chewtoy",0)==1 and pets.maw.second_at<0,"one delayed bite and two independent blades")
	var radius=0.0
	for layer in fx.layers:
		if layer.kind=="maw" and layer.p==pets.maw.second_pos:
			radius=layer.r
	# The second impact can already have faded after a very short pounce.
	check(radius==224 or (radius==0 and a.seconds-pets.maw.action_at>=0.71),"bites use the enlarged landing radius")
	yield(get_tree().create_timer(0.27),"timeout")
	check(events.get("detonation",0)>0,"pet projectile bursts on its own timer")
	snapshot("return_bite")
	check(a.drive.rewind(),"recall trained blowfuse")
	yield(get_tree().create_timer(0.28),"timeout")
	check(events.get("blister_recall",0)==1 and events.get("detonation",0)>=4 and a.shells.size()==4,"rewind detonates leftovers then refills the volley")
	for k in pets:
		check(events.get("pose_"+k,0)>0 and pets[k].sprite.texture==pets[k].poses[pets[k].pose_index],"attack reached sprite "+k)
	for i in 37:
		fx.paint("blade",p.global_position,[p.global_position+Vector2(50,60)])
	check(fx.layers.size()==24,"bounded simultaneous effects")
	yield(get_tree().create_timer(1.89),"timeout")
	check(not pets.blister.pose_index in range(4,16) and not pets.tuber.pose_index in range(4,16),"animators recover to locomotion")
	a._settle()
	check(fx.layers.empty() and not fx.visible and not a._valid(),"nothing lingers after the wave")
	finish()


func test_glass_cannon():
	setup("arc",6)
	DebugService.no_enemies=true
	equip_wild(["yeast","martyr","lastgun","spool"])
	RunData.current_wave=8
	set_raw("max_hp",64)
	set_raw("attack_speed",100)
	set_raw("percent_damage",0)
	check(at("max_hp")==1 and at("attack_speed")==1100 and at("percent_damage")==3150,"legacy four stakes capped and additive")
	begin_arena()
	yield(get_tree().create_timer(2.75),"timeout")
	var a=get_tree().current_scene.get_node("FieldKitPilot0")
	check(a._valid() and a.pilot.current_stats.health==1 and a.pilot.max_stats.health==1,"the one-life build spawns alive with exactly 1 HP")
	var target=held_foe(a,228,0,20000000)
	var before=target.current_stats.health
	yield(get_tree().create_timer(0.84),"timeout")
	print("MARTYR hp=",a.pilot.current_stats.health," damage=",before-target.current_stats.health," percent=",at("percent_damage"))
	check(target.current_stats.health<before-500 and target.current_stats.health>before-5000 and a._valid(),"live legacy damage stays in the lowered band")
	snapshot("glass_cannon")
	finish()


func test_bonds():
	var gears=[]
	for k in db.pets:
		gears.append(db.entries[k].gear)
	var registered=ItemService.fieldkit_bonds.duplicate()
	check(registered.size()==12,"six two-way shop pairings")
	for first in [db.pets,gears]:
		var tallies=[]
		setup("vanilla")
		equip_wild(first)
		RunData.current_wave=9
		var wanted={}
		for k in first:
			wanted[registered[db.objects[k].my_id_hash]]=true
		for enabled in [false,true]:
			seed(11203)
			ItemService.fieldkit_bonds=registered if enabled else {}
			var hits=0
			var previous=[]
			for roll in 960:
				var args=ItemServiceGetShopItemsArgs.new([[],[],[],[]],0)
				args.prev_items=previous
				previous=ItemService.get_player_shop_items(9,0,args)
				for slot in previous:
					if wanted.has(slot[0].my_id_hash):
						hits+=1
			tallies.append(hits)
		print("PAIR ROLLS owned=",first[0]," off/on=",tallies)
		check(tallies[1]>tallies[0]*1.15,"holding one side helps discover the other "+first[0])
	equip_wild(db.pets)
	ItemService.get_player_shop_items(9,0,ItemServiceGetShopItemsArgs.new([[],[],[],[]],0))
	check(ItemService.fieldkit_wanted.empty(),"completed sets leave the boosted pool")
	finish()


func test_practice():
	var menu=show_briefing(false)
	yield(get_tree().create_timer(0.44),"timeout")
	press(KEY_5)
	yield(get_tree().create_timer(0.35),"timeout")
	snapshot("practice")
	check(menu.hero_key=="mark" and menu.samples()==["magnet","inductor","snakeeyes","ticket","lens"],"pick the lucky training kit")
	press(KEY_G)
	yield(get_tree().create_timer(2.87),"timeout")
	var a=get_tree().current_scene.get_node("FieldKitPilot0")
	check(a._valid() and a.gear.has("ticket") and a.gear.has("snakeeyes") and a.spawner.pets[0].trained,"G loads both rules and a trained pet")
	check(a.gear.has("lens") and ItemService.fieldkit_count(0)==2,"tactical item alongside two stakes")
	check(at("luck")>1400 and at("percent_damage")>0 and at("percent_damage")<500,"real stacked stats in the first wave")
	check(RunData.current_wave==1 and RunData.get_player_gold(0)<100 and db.inventory(0).chips.empty(),"first wave economy unchanged")
	snapshot("practice_wave")
	finish()
