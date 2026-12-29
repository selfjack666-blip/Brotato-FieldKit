extends Reference
# Shared by the in-game radio and the optional practice screen.
var db
var ui
var controls
var host
var root
var row=0
var pending=[]
var failed=false
var dots=[]
var meters=[]


func show_menu(owner_node,container):
	host=owner_node
	db=host.db
	ui=host.ui
	root=container
	controls=db.controls
	pending=controls.values.duplicate()
	controls.reset_nav()
	draw()


func save():
	if not controls.apply(pending):
		failed=true
		draw()
		return
	db.refresh_buttons()
	controls.reset_nav()
	host.pad_closed()


func cancel():
	controls.reset_nav()
	host.pad_closed()


func defaults():
	pending=controls.DEFAULTS.duplicate()
	draw()


func change(index,by):
	row=index
	pending[row]=posmod(pending[row]+by,controls.COUNTS[row])
	if row==3:
		controls.buzz("dash",pending[row])
	draw()


func step(direction):
	if abs(direction)==2:
		row=posmod(row+int(direction/2),4)
		draw()
	elif direction!=0:
		change(row,direction)


func input(event):
	var direction=controls.navigate(event,true)
	if direction:
		step(direction)
	var key=event.scancode if event is InputEventKey and event.pressed and not event.echo else -1
	var button=controls.button(event)
	if key in [KEY_ENTER,KEY_KP_ENTER] or button==JOY_XBOX_A:
		save()
	elif key in [KEY_ESCAPE,KEY_F1] or button in [JOY_XBOX_B,10]:
		cancel()
	elif key==KEY_R or button==JOY_XBOX_X:
		defaults()
	elif key in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:
		step({KEY_LEFT:-1,KEY_RIGHT:1,KEY_UP:-2,KEY_DOWN:2}[key])


func tick(delta):
	step(controls.repeat_nav(delta))
	if dots.size()==2:
		dots[0].rect_position=Vector2(26,26)+controls.stick*(23.0/max(1.0,controls.stick.length()))
		dots[1].rect_position=Vector2(26,26)+controls.aim*(23.0/max(1.0,controls.aim.length()))
		for i in 2:
			var digital=1.0 if (controls.trigger_mask[i]&1)>0 and (controls.trigger_mask[i]&2)==0 else 0.0
			meters[i].rect_size.x=111.0*max(digital,controls.pressure[i])


func draw():
	ui.clear(root)
	ui.backdrop(root)
	var cn=db.language()==0
	var titles=["战斗布局","按键提示","菜单摇杆灵敏度","振动反馈"] if cn else ["Combat layout","Button prompts","Menu sensitivity","Vibration"]
	var choices=[
		["肩键冲刺","扳机冲刺"] if cn else ["Bumper dash","Trigger dash"],
		[db.say("自动识别","Auto"),"Xbox","PlayStation","Switch"],
		["灵敏","标准","防漂移"] if cn else ["Light","Standard","Anti-drift"],
		["关闭","轻微","标准"] if cn else ["Off","Light","Normal"]]
	var info=[
		db.say("两套布局均保留右摇杆瞄准和按下压轴。","Aim with the right stick. Click it to finish on either layout."),
		db.say("按键提示对应手柄的实际位置。使用 Steam Input 时可选 Xbox。","Match the button artwork to your device. Use Xbox for Steam Input."),
		db.say("只影响电台菜单，不改变角色移动速度。","Menu only. Your movement and aiming settings stay unchanged."),
		db.say("冲刺、施法和金圈出现时提供短振动，默认关闭。","Short pulses on skills and when the gold ring appears. Off by default.")]
	var input_hint=controls.label("A",pending[1]) if db.pad else "Enter"
	var cancel_hint=controls.label("B",pending[1]) if db.pad else "Esc"
	var reset_hint=controls.label("X",pending[1]) if db.pad else "R"
	ui.text(root,db.say("手柄设置","Controller"),332,103,466,76,48)
	# Live stick positions and trigger travel make mapping errors visible
	# without changing the game's own movement or aiming configuration.
	dots.clear()
	meters.clear()
	for i in 2:
		var tint=ui.MINT if i==0 else ui.GOLD
		var wheel=ui.box(root,718+141*i,110,68,68,ui.LIFT,ui.MUTE,2,34)
		dots.append(ui.box(wheel,26,26,16,16,tint,Color.transparent,0,8))
		ui.text(root,controls.label(["LS","RS"][i],pending[1]),669+141*i,110,50,68,22,ui.MUTE)
		ui.text(root,controls.label(["LT","RT"][i],pending[1]),988,106+38*i,51,38,21,ui.MUTE)
		var track=ui.rect(root,1031,119+38*i,111,12,ui.LIFT)
		meters.append(ui.rect(track,0,0,0,12,tint))
	ui.text(root,db.say("仅更改本模组的单人操作","Single-player mod controls only"),1170,105,539,74,25,ui.MUTE,2)
	for i in 4:
		var ink=ui.MINT if row==i else ui.MUTE
		var box=ui.box(root,187,248+137*i,710,115,ui.INK,ink if row==i else ui.LIFT,4 if row==i else 2,14)
		ui.text(box,titles[i],28,23,285,70,30,ink)
		ui.button(box,"<",322,24,65,67,ink).connect("pressed",self,"change",[i,-1])
		ui.text(box,choices[i][pending[i]],389,24,225,67,27,ui.PAPER,1)
		ui.button(box,">",616,24,65,67,ink).connect("pressed",self,"change",[i,1])
	var field=ui.box(root,923,248,808,526,ui.INK,ui.LIFT,2,16)
	ui.text(field,db.say("战斗按键","Combat bindings"),32,16,425,68,34,ui.GOLD)
	var show=controls.family if pending[1]==0 else pending[1]
	ui.text(field,["","Xbox","PlayStation","Switch"][show],496,16,272,68,26,ui.MUTE,2)
	var lines=[["dash","冲刺","Dash"],["rewind","回溯","Rewind"],["cast","主动技","Active skill"],["auto","切换自动施放","Toggle auto cast"],["finish","压轴 / 金圈合击","Finish / pet assist"]]
	for i in lines.size():
		var y=94+67*i
		var action=lines[i]
		ui.rect(field,32,y,740,2,ui.LIFT)
		ui.text(field,controls.binding(action[0],pending,true),42,y,246,68,29,ui.MINT)
		ui.text(field,action[db.language()+1],247,y,513,68,29,ui.PAPER,2)
	ui.text(field,db.say("战斗中按 %s 查看按键","Press %s during combat to see controls") % controls.label("View",pending[1]),38,444,740,60,24,ui.MUTE)
	var message=db.say("未能保存。请重试或取消。","Save failed. Retry or cancel.") if failed else info[row]
	ui.text(root,message,188,780,1560,68,26,ui.RED if failed else ui.MUTE)
	ui.text(root,db.say("上下选择    左右修改","Up / down to select    Left / right to edit"),189,872,644,83,25,ui.PAPER)
	ui.button(root,reset_hint+db.say("   恢复默认","   Defaults"),832,872,284,83,ui.GOLD).connect("pressed",self,"defaults")
	ui.button(root,cancel_hint+db.say("   取消","   Cancel"),1138,872,277,83,ui.MUTE).connect("pressed",self,"cancel")
	ui.button(root,input_hint+db.say("   保存","   Save"),1437,872,291,83,ui.MINT,true).connect("pressed",self,"save")
