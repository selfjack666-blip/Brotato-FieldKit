extends "res://lab/requests.gd"
# Pair identical seeds. Ten offers per sequence, no purchases. Keep the
# original four slots and the usual exclusion of the preceding shelf.
const RUNS=44
const OFFERS=10
const WAVES=[3,7,13,19]


func survey_stream(target, index, requested):
	var wave=WAVES[target.tier]
	var id=target.my_id_hash
	var total=0
	var hit_sequences=0
	var invalid=0
	var weapons=0
	var tiers=[0,0,0,0]
	RunData.current_wave=wave
	check(ItemService.fieldkit_select(id if requested else null),"select "+target.my_id)
	for group in RUNS:
		seed(713597+index*RUNS+group)
		var last=[]
		var hit=false
		for turn in OFFERS:
			var args=ItemServiceGetShopItemsArgs.new([[],[],[],[]],0)
			args.prev_items=last
			args.count=4
			var shop=ItemService.get_player_shop_items(wave,0,args)
			var count=0
			if shop.size()!=4:
				invalid+=1
			for slot in shop:
				var row=slot[0]
				if row is WeaponData:
					weapons+=1
				else:
					tiers[row.tier]+=1
				if row.my_id_hash!=id:
					continue
				count+=1
				if row.tier!=target.tier or ItemService.fieldkit_in_slots(target,last):
					invalid+=1
			if count>1:
				invalid+=1
			if count:
				total+=1
				hit=true
			last=shop
		if hit:
			hit_sequences+=1
	check(invalid==0,"no duplicate, wrong tier or missing slot "+target.my_id)
	return {"hits":total,"sessions":hit_sequences,"weapons":weapons,"tiers":tiers}


func test_request_odds():
	for index in db.requests.grid.size():
		setup("arc",6)
		var key=db.requests.grid[index]
		var target=db.objects[key]
		var normal=survey_stream(target,index,false)
		var boosted=survey_stream(target,index,true)
		check(boosted.hits>0 and ItemService.fieldkit_request()==target,"available "+key)
		print("SURVEY ",to_json({"key":key,"tier":target.tier,"wave":WAVES[target.tier],
			"runs":RUNS,"length":OFFERS,"normal":normal,"boosted":boosted}))
	finish()
