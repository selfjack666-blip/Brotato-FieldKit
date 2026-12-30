extends Reference
# An optional single-player shop preference. Only the native shop can sell
# the items. Comparing a pair never applies either one to the actual player.
const TINT=[Color("#c7c5c0"),Color("#82bdff"),Color("#c796ff"),Color("#fc838b")]
const NAMES=[[["极限","Risk"],["转化","Rules"]],[["战术","Basic"],["技能","Skills"],["宠物","Pets"],["装备","Gear"]]]
const ROWS=[[0,3,5],[0,2,3,4,5]]
const PAGE=30
var tabs=[]
var host
var db
var root
var ui
var grid
var cells=[]
var owned={}
var stock={}
var target=""
var cursor=0
var matches={}
var kit
var before
var detail
var accept
var partner
var can_preview=false
var can_pair=false
var lang
var trail=[]


func show_menu(owner_node,container):
	host=owner_node
	db=host.db
	ui=host.ui
	root=container
	grid=db.requests.grid
	db.controls.reset_nav()
	for item in RunData.get_player_items_ref(0):
		if db.identities.has(item.my_id):
			owned[db.identities[item.my_id]]=true
	for slot in host.shop.get_player_shop_items(0):
		if not slot.empty() and slot[0]!=null and db.identities.has(slot[0].my_id):
			stock[db.identities[slot[0].my_id]]=true
	kit=Utils.fieldkit_bag(0,true)
	kit.wave=max(1,RunData.get_next_wave())
	before=Utils.fieldkit_resolve(kit)
	var item=ItemService.fieldkit_request()
	# Offer a useful first cursor, never place an order for the player.
	# An explicit preference or a previous selection always wins.
	cursor=host.request_index if item==null else grid.find(db.identities[item.my_id])
	for weapon in RunData.get_player_weapons_ref(0):
		var id=ItemService.fieldkit_companions.get(weapon.weapon_id_hash)
		if id==null:
			continue
		var mate=ItemService.fieldkit_catalog[id]
		var key=db.identities[mate.my_id]
		matches[key]=true
		if cursor<0 and not owned.has(key) and not banned(key) and RunData.get_remaining_max_nb_item(mate,0)>0:
			cursor=grid.find(key)
	if cursor<0:
		cursor=0
	draw()


func banned(key):
	return db.objects[key].my_id_hash in RunData.players_data[0].banned_items


func draw():
	ui.clear(root)
	cells.clear()
	lang=db.language()
	var wanted=ItemService.fieldkit_request()
	target="" if wanted==null else db.identities[wanted.my_id]
	ui.backdrop(root)
	ui.text(root,db.say("道具点播","Requests"),337,99,283,85,43)
	ui.rect(root,614,112,2,64,ui.LIFT)
	if target.empty():
		ui.text(root,db.say("选择一件，后续商店会优先寻找它","Pick one item to boost its shop odds"),653,105,598,76,26,ui.MUTE)
	else:
		ui.pic(root,db.objects[target].icon,649,109,68)
		ui.text(root,db.say("正在点播","On request"),738,102,427,35,21,ui.MUTE)
		ui.text(root,db.entries[target].name[lang],738,134,450,50,30,ui.GOLD)
	var reset=ui.button(root,db.hint("R","X")+db.say("   清空","   Clear"),1274,113,216,61,ui.GOLD)
	reset.disabled=target.empty()
	reset.connect("pressed",self,"clear_request")
	ui.button(root,db.hint("Esc","B")+db.say("   返回","   Back"),1512,113,217,61,ui.PAPER).connect("pressed",host,"request_closed")
	ui.box(root,138,218,729,682,ui.INK,Color.transparent,0,10)
	var page=int(cursor/PAGE)
	tabs=[]
	for i in 2:
		var title=[db.say("属性","Stats"),db.say("实战","Combat")][i]
		var tab=ui.button(root,title,160+i*344,238,335,66,ui.MINT,i==page,27)
		tab.connect("pressed",self,"select",[i*PAGE])
		tabs.append(tab)
	ui.text(root,db.hint("Tab","Y")+db.say("  换页","  Page"),161,316,674,43,21,ui.MUTE,2)
	var taken=ItemService.fieldkit_count(0)
	var counter=db.say("极限格  ","High stakes  ")+str(taken)+"/"+str(ItemService.FIELDKIT_SLOTS)
	if taken>ItemService.FIELDKIT_SLOTS:
		counter=db.say("极限已满 · 旧局保留 %d 件","Full · %d retained from older run")%taken
	ui.text(root,counter,161,316,429,43,23,ui.GOLD)
	for i in ROWS[page].size()-1:
		var y=373+ROWS[page][i]*101
		var h=101*(ROWS[page][i+1]-ROWS[page][i])-11
		ui.box(root,156,y,109,h,Color("#272526"),Color.transparent,0,7)
		ui.text(root,NAMES[page][i][lang],156,y,109,h,22,ui.MUTE,1)
	cells.resize(grid.size())
	for i in range(page*PAGE,(page+1)*PAGE):
		var key=grid[i]
		var rim=TINT[db.objects[key].tier]
		var button=ui.button(root,"",280+(i%6)*95,373+int((i%PAGE)/6)*101,87,90,ui.MINT)
		cells[i]=button
		var icon=ui.pic(button,db.objects[key].icon,9,6,69)
		ui.box(button,26,80,35,4,rim,Color.transparent,0,2)
		if db.entries[key].has("risk"):
			ui.box(button,5,5,13,13,ui.RED,ui.INK,2,6)
		if owned.has(key) or banned(key) or full(key):
			icon.modulate.a=0.45
			var tint=ui.MINT if owned.has(key) else ui.RED
			ui.box(button,56,5,23,23,ui.INK,tint,2,11)
			ui.text(button,"+" if owned.has(key) else "×",56,2,23,28,20,tint,1)
		elif key==target or stock.has(key):
			ui.box(button,59,6,18,18,ui.GOLD if key==target else ui.PAPER,ui.INK,2,9)
		button.connect("pressed",self,"select",[i])
		decorate(i)
	detail=ui.put(root,Control.new(),885,218,897,682)
	ui.box(root,138,917,1644,72,ui.INK,Color.transparent,0,10)
	ui.text(root,db.hint("WASD",db.say("方向键","D-pad"))+db.say("   移动","   Move"),170,927,230,51,22,ui.MUTE)
	ui.button(root,db.hint("Q","LB")+db.say("   回看","   Previous"),408,928,214,49,ui.MUTE,false,21).connect("pressed",self,"previous")
	ui.text(root,db.say("同品质优先，价格不变。买到或读档后清除。","Same tier and price. Buying clears your request. Select again after loading."),650,924,1092,58,23,ui.MUTE,2)
	describe()


func decorate(i):
	var rim=TINT[db.objects[grid[i]].tier]
	var fill=Color("#32312f")
	if i==cursor:
		rim=ui.MINT
		fill=Color("#40532e")
	elif grid[i]==target:
		rim=ui.GOLD
		fill=Color("#5d4827")
	else:
		rim=rim.darkened(0.48)
	cells[i].add_stylebox_override("normal",ui.style(fill,rim,4 if i==cursor else 2,9))
	cells[i].add_stylebox_override("hover",ui.style(fill.lightened(0.14),ui.MINT if i==cursor else ui.PAPER,3,9))


func full(key):
	return ItemService.fieldkit_full(db.objects[key].my_id_hash,0)


func status(key):
	if owned.has(key):
		return db.say("已拥有","Owned")
	if banned(key):
		return db.say("已禁用","Banned")
	if ItemService.fieldkit_conflict(db.objects[key].my_id_hash,0):
		return db.say("道具互斥","Conflict")
	if full(key):
		return db.say("极限已满","Slots full")
	if stock.has(key):
		return db.say("本店有售","In stock")
	if key==target:
		return db.say("正在点播","Requested")
	if matches.has(key):
		return db.say("匹配手中武器","Weapon match")
	return ""


func describe():
	ui.clear(detail)
	var key=grid[cursor]
	var row=db.entries[key]
	var other=db.requests.pairs[key]
	var pair=db.entries[other]
	var tint=TINT[int(row.tier)]
	ui.box(detail,0,0,897,682,ui.INK,Color.transparent,0,10)
	ui.box(detail,25,24,115,115,ui.LIFT,tint,3,10)
	ui.pic(detail,db.objects[key].icon,30,29,105)
	ui.text(detail,row.name[lang],167,24,493,62,38,tint)
	var labels=PoolStringArray(row.labels[lang]).join("    ")
	if labels.empty():
		labels=db.say("完美压轴  ","Perfect finisher  ")+row.assist[lang] if row.has("assist") else db.say("独特道具","Unique item")
	ui.text(detail,labels,169,87,695,46,24,ui.PAPER)
	ui.text(detail,status(key),643,28,218,49,24,ui.GOLD,2)
	ui.text(detail,row.detail[lang],32,149,827,104,26,ui.PAPER,0,true)
	ui.rect(detail,32,263,833,2,ui.LIFT)
	# Never advertise the stats of an impossible third purchase. Keep
	# navigation to the partner available as a way to compare alternatives.
	can_preview=owned.has(key) or (not full(key) and not banned(key))
	var reserved=ItemService.fieldkit_count(0)+int(row.has("risk") and not owned.has(key))
	var room=not pair.has("risk") or reserved<ItemService.FIELDKIT_SLOTS
	can_pair=can_preview and (owned.has(other) or (room and not banned(other) and not full(other) and row.get("conflict","")!=other))
	var snapshot=kit if owned.has(key) or not can_preview else Utils.fieldkit_with_item(kit,row,0)
	var solo=Utils.fieldkit_resolve(snapshot)
	var both=solo if owned.has(other) or not can_pair else Utils.fieldkit_preview(snapshot,pair,0)
	var title=db.say("第 %d 波试算","Wave %d estimate")%kit.wave
	ui.text(detail,title,32,274,265,47,24,ui.GOLD)
	ui.text(detail,db.say("原有","Base"),285,274,153,47,21,ui.MUTE,2)
	ui.text(detail,db.say("这件","With item"),471,274,162,47,21,ui.MUTE,2)
	var pair_label=db.say("再加搭档","With both") if can_pair else db.say("不可同购","Unavailable")
	ui.text(detail,pair_label,672,274,178,47,21,ui.MUTE if can_pair else ui.RED,2)
	var changed=[]
	var synergy=[]
	for stat in db.requests.stats:
		var id=Keys.generate_hash(stat[0])
		if int(before[id])!=int(solo[id]):
			changed.append(stat)
		elif int(solo[id])!=int(both[id]):
			synergy.append(stat)
	changed+=synergy
	for i in min(4,changed.size()):
		var stat=changed[i]
		var id=Keys.generate_hash(stat[0])
		var y=325+i*45
		if i%2==0:
			ui.box(detail,26,y,845,44,Color("#292726"),Color.transparent,0,5)
		ui.text(detail,stat[1][lang],41,y,245,44,23)
		ui.text(detail,str(int(before[id]))+stat[2],280,y,158,44,24,ui.MUTE,2)
		ui.text(detail,str(int(solo[id]))+stat[2],461,y,172,44,24,change_color(solo[id],before[id]),2)
		ui.text(detail,str(int(both[id]))+stat[2] if can_pair else "—",670,y,180,44,24,change_color(both[id],solo[id]),2)
	if changed.empty():
		var empty=db.say("当前搭配不会改变面板属性","No stat changes for this loadout")
		if not can_preview:
			empty=status(key)+db.say("，可以改选其他道具"," — choose another item")
		ui.text(detail,empty,38,338,815,80,25,ui.MUTE,1)
	var note=db.say("不计诅咒，最多显示四项变化","Without curses. Up to four changes.")
	if row.has("partner_weapon"):
		note=row.pair_text[lang]
		if matches.has(key) and owned.has(key):
			note=db.say("已联动    ","Active    ")+note
	if row.has("risk"):
		note=db.say("代价    ","Cost    ")+row.risk[lang]
		if reserved==2 and not owned.has(key) and can_preview:
			note+=db.say("    ·    占用最后一格","    ·    Last slot")
	ui.text(detail,note,33,512,830,39,22 if row.has("risk") else 21,ui.RED if row.has("risk") else (ui.GOLD if row.has("partner_weapon") else ui.MUTE))
	partner=ui.button(detail,"",27,571,467,83,ui.GOLD)
	partner.add_stylebox_override("hover",ui.style(Color("#594b32"),ui.GOLD,2,8))
	partner.add_stylebox_override("pressed",ui.style(Color("#433623"),ui.GOLD,2,8))
	partner.connect("pressed",self,"jump")
	ui.pic(partner,db.objects[other].icon,11,9,65)
	var hint=db.hint("E","RB")+db.say("    推荐搭档","    Pair with")
	ui.text(partner,hint+"    "+status(other),87,6,362,30,19,ui.GOLD)
	ui.text(partner,pair.name[lang],87,34,362,42,26)
	var action=db.say("点播这件","Request")
	if not target.empty():
		action=db.say("更换点播","Replace") if key!=target else db.say("取消点播","Cancel")
	accept=ui.button(detail,db.hint("Enter","A")+"   "+action,513,571,356,83,ui.MINT,true,28)
	accept.disabled=owned.has(key) or banned(key) or full(key)
	if accept.disabled:
		accept.text=status(key)
	accept.connect("pressed",self,"confirm")


func change_color(value,old):
	if int(value)==int(old):
		return ui.PAPER
	return ui.MINT if value>old else ui.RED


func select(i):
	if i==cursor:
		return
	if i<0 or i>=grid.size():
		return
	var old=cursor
	cursor=i
	if int(old/PAGE)!=int(cursor/PAGE):
		draw()
		return
	decorate(old)
	decorate(cursor)
	describe()


func move(direction):
	if direction==0:
		return
	if abs(direction)==1:
		select(cursor-cursor%6+posmod(cursor%6+direction,6))
	else:
		select(posmod(cursor+3*direction,grid.size()))


func jump():
	if trail.size()>=16:
		trail.pop_front()
	trail.append(cursor)
	select(grid.find(db.requests.pairs[grid[cursor]]))


func previous():
	select(trail.pop_back() if not trail.empty() else (grid.find(target) if not target.empty() else 0))


func clear_request():
	if ItemService.fieldkit_select(null):
		draw()


func confirm():
	if accept.disabled:
		return
	var key=grid[cursor]
	if ItemService.fieldkit_select(null if key==target else db.objects[key].my_id_hash):
		draw()


func tick(delta):
	if db.pad:
		move(db.controls.repeat_nav(delta))


func input(event):
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		move(db.controls.navigate(event,true))
	var code=-1
	var joy=-1
	if event is InputEventJoypadButton and event.pressed:
		joy=event.button_index
	elif event is InputEventKey and event.pressed and not event.echo:
		code=event.scancode
	else:
		return
	if code in [KEY_ESCAPE,KEY_I] or joy in [JOY_XBOX_B,9]:
		host.request_closed()
	elif code==KEY_V or joy in [8,db.VIEW_BUTTON]:
		host.close()
	elif code==KEY_TAB or joy==JOY_XBOX_Y:
		select(posmod(cursor+PAGE,grid.size()))
	elif code in [KEY_LEFT,KEY_A]:
		move(-1)
	elif code in [KEY_RIGHT,KEY_D]:
		move(1)
	elif code in [KEY_UP,KEY_W]:
		move(-2)
	elif code in [KEY_DOWN,KEY_S]:
		move(2)
	elif code in [KEY_ENTER,KEY_SPACE] or joy==JOY_XBOX_A:
		confirm()
	elif code==KEY_R or joy==JOY_XBOX_X:
		clear_request()
	elif code==KEY_E or joy==JOY_R:
		jump()
	elif code==KEY_Q or joy==JOY_L:
		previous()
