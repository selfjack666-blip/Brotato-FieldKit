extends CanvasLayer
var actor
var db
var ui
var labels = []
var last_pad = null
var layout_language = -1
var sub
var amount
var bar
var indicator
var link_label
var accent
var delay = 0.0
var dash_label
var rewind_label
var pips = []
var return_bar
var return_base
var surge_label
var finish_tag
var finish_key
var finish_scale
var finish_time
var finish_gold
var finish_hint
var pad_guide
var clear_after = -1.0


func configure(source):
	actor = source
	db = source.db
	ui = db.panel_script.new()
	accent = db.hues[actor.skill]
	layer = 2


func _tag(x,w,title,space_for_value):
	var plate = ui.box(self,x,993,w,60,Color(0.025,0.023,0.026,0.83),Color(0,0,0,0.8),2,7)
	var title_label = ui.text(plate,title,11,2,w-space_for_value-13,43,23 if db.language()==0 else 20,Color.white)
	title_label.clip_text = true
	labels.append(title_label)
	return plate


func _floating(y,w,size,tone):
	var line = ui.text(self,"",28,y,w,44,size,tone)
	var font = ui.font(size).duplicate()
	font.outline_size = 4
	font.outline_color = Color.black
	line.add_font_override("font",font)
	return line


func _ready():
	_layout()


func _layout():
	ui.clear(self)
	labels.clear()
	pips.clear()
	last_pad = null
	layout_language = db.language()
	# One row on the game's margin. No permanent portrait or extra backdrop.
	var span = 200 if db.language()==0 else 264
	var primary = _tag(25,span,"Q  " + db.entries[actor.skill].active[db.language()],60)
	amount = ui.text(primary,"",span-76,2,65,43,21,Color.white,2)
	ui.rect(primary,10,46,span-20,5,Color("#514d50"))
	bar = ui.rect(primary,10,46,1,5,accent)
	var extra = 0 if db.language()==0 else 32
	var dash = _tag(span+32,174+extra,db.say("空格 冲刺","Space Dash"),56)
	dash_label = ui.text(dash,"",107+extra,2,56,43,20,Color.white,2)
	for i in 7:
		var track = ui.rect(dash,10,46,12,5,Color("#514d50"))
		var pip = ui.rect(track,0,0,1,5,Color("#e6e4d7"))
		pips.append([track,pip])
	var recall = _tag(span+213+extra,170+extra,db.say("E  回溯","E  Rewind"),62)
	rewind_label = ui.text(recall,"",92+extra,2,66,43,21,Color.white,2)
	return_base = ui.rect(recall,10,46,150+extra,5,Color("#514d50"))
	return_bar = ui.rect(return_base,0,0,1,5,Color("#a5d877"))
	surge_label = _floating(944,402,22,ui.GOLD)
	sub = _floating(944,565,21,Color("#eceae1"))
	finish_tag = ui.box(self,span+390+2*extra,993,271,60,Color(0.025,0.023,0.026,0.9),Color.black,2,7)
	finish_key = ui.text(finish_tag,"",11,2,195,43,22,ui.PAPER)
	finish_scale = ui.text(finish_tag,"",198,2,62,43,21,ui.PAPER,2)
	ui.rect(finish_tag,10,46,251,5,Color("#514d50"))
	finish_time = ui.rect(finish_tag,10,46,251,5,accent)
	finish_gold = ui.rect(finish_tag,10,46,1,5,ui.GOLD)
	finish_hint = _floating(891,815,24,ui.GOLD)
	finish_tag.hide()
	indicator = _floating(891,560,26,Color.white)
	link_label = _floating(847,584,25,ui.GOLD)
	pad_guide = _floating(799,1430,24,ui.PAPER)


func _process(delta):
	delay -= delta
	if delay > 0.0:
		return
	delay = 0.08
	if not is_instance_valid(actor) or actor.settled or actor.pilot.dead or not RunData.wave_in_progress:
		hide()
		return
	show()
	if layout_language!=db.language():
		_layout()
		actor.drive.surge.title = db.forms[actor.drive.surge.lane].name[layout_language]
	# Follow the real notification state and leave room for its exit animation.
	if actor.world._is_chal_ui_displayed:
		clear_after = actor.seconds+0.32
	offset.y = -105.0 if actor.seconds<clear_after else 0.0
	var drive = actor.drive
	if last_pad!=db.prompts:
		last_pad = db.prompts
		labels[0].text = db.bind_hint("cast","Q")+"  "+db.entries[actor.skill].active[db.language()]
		labels[1].text = db.bind_hint("dash",db.say("空格","Space"))+db.say(" 冲刺"," Dash")
		labels[2].text = db.bind_hint("rewind","E")+db.say(" 回溯"," Rewind")
		for label in labels:
			var size=23 if db.language()==0 else 20
			while size>16 and ui.font(size).get_string_size(label.text).x>label.rect_size.x-3:
				size-=1
			label.add_font_override("font",ui.font(size))
		var guide=db.say("%s 冲刺      %s 回溯      %s 主动技      %s 切换自动      %s 压轴","%s Dash      %s Rewind      %s Skill      %s Auto      %s Finish")
		pad_guide.text=guide % [db.controls.binding("dash"),db.controls.binding("rewind"),db.controls.binding("cast",null,true),db.controls.binding("auto"),db.controls.binding("finish",null,true)]
	pad_guide.visible=db.pad and actor.pad_guide_until>actor.seconds
	# Pack only earned actions against the left margin. A single hint
	# below replaces a row of disabled skills and several progress bars.
	var x=25
	var next=""
	for i in 3:
		var action=["cast","dash","rewind"][i]
		var plate=labels[i].get_parent()
		plate.visible=actor.learned(action)
		if plate.visible:
			plate.rect_position.x=x
			x+=int(plate.rect_size.x)+7
		elif next=="" or action=="dash":
			next=action
	finish_tag.rect_position.x=x
	if next=="" and not actor.learned("finish"):
		next="finish"
	var width = ((154.0 if db.language()==0 else 186.0)-(drive.capacity-1)*5.0)/drive.capacity
	for i in pips.size():
		var track = pips[i][0]
		var pip = pips[i][1]
		track.visible = i<drive.capacity
		track.rect_position.x = 10+i*(width+5.0)
		track.rect_size.x = width
		pip.visible = i<drive.charges or (i==drive.charges and drive.refill>0)
		pip.rect_size.x = max(1.0,width*(1.0 if i<drive.charges else drive.refill/drive.RECHARGE))
	dash_label.text = str(drive.charges)+"/"+str(drive.capacity) if drive.charges>0 else "%.1f" % (drive.RECHARGE-drive.refill)
	var saved = drive.lost_health() if drive.can_heal() else 0
	rewind_label.text = ("%.1f" % drive.chronos) if drive.chronos>0 else (("+"+str(saved)) if saved>0 else db.say("就绪","GO"))
	return_bar.rect_size.x = return_base.rect_size.x*clamp(1.0-drive.chronos/(drive.MEMORY if actor.seconds<drive.MEMORY else drive.rewind_period),0.01,1)
	var ready = actor.ready_in <= 0.0
	amount.text = db.say("就绪", "GO") if ready else ("%.1f" % actor.ready_in)
	bar.rect_size.x = (180.0 if db.language()==0 else 244.0)*clamp(1.0-actor.ready_in/actor.COOLDOWN, 0, 1)
	var surge = drive.surge
	var powered = surge.active()
	finish_tag.visible = powered and actor.learned("finish")
	finish_hint.text = ""
	if finish_tag.visible:
		var encore = drive.encore
		var gold = encore.in_window()
		var key = db.bind_hint("finish","R",true)
		var color = ui.GOLD if gold else surge.tint
		var title = db.forms[surge.lane].finisher[db.language()]
		finish_key.text = key+"  "+(db.say("闭环放电","Short circuit") if encore.looped else title)
		var font_size=22
		while font_size>14 and ui.font(font_size).get_string_size(finish_key.text).x>181:
			font_size-=1
		finish_key.add_font_override("font",ui.font(font_size))
		finish_key.add_color_override("font_color",color)
		finish_scale.text = db.say("完美","GO!") if gold else ("×%.1f" % encore.multiplier())
		finish_scale.add_color_override("font_color",ui.GOLD if gold else ui.PAPER)
		finish_time.color = color
		finish_time.rect_size.x = max(1.0,251.0*(surge.until-actor.seconds)/surge.DURATION)
		finish_gold.rect_size.x = min(finish_time.rect_size.x,251*encore.WINDOW/surge.DURATION)
		if gold:
			finish_hint.text = key+db.say("  完美压轴   +1 金芯   +1 冲刺","  Perfect finish   +1 core   +1 dash")
			if actor.gear.has("doublecore"):
				finish_hint.text=key+db.say("  完美压轴   +2 金芯   +1 冲刺   回溯 -4s","  Perfect   +2 cores   +1 dash   Rewind -4s")
			if encore.partner!="":
				finish_hint.text += "  + "+db.entries[encore.partner].name[db.language()]
		elif encore.looped:
			finish_hint.text = key+db.say("  电网已闭合，圈内伤害 +50%","  Circuit closed, +50% damage across the loop")
		elif surge.lane=="arc" and not actor.totals.events.has("circuit"):
			finish_hint.text = key+db.say("  绕一圈放电","  Close the circuit")
		elif RunData.current_wave<=2 and actor.totals.events.get("finish",0)==0:
			finish_hint.text = key+db.say("  金圈亮时压轴可返还充能","  Finish at gold to refuel")
	surge_label.add_color_override("font_color",surge.tint if powered else ui.GOLD)
	var tag = db.say("超频 ","Burst ") + surge.title
	surge_label.text = tag + ("  %.1fs" % (surge.until-actor.seconds) if powered else "  " + str(surge.charge) + "/3")
	sub.rect_position.x = 252 if db.language()==0 else 309
	indicator.text = actor.feedback if actor.feedback_until > actor.seconds and finish_hint.text.empty() else ""
	# A short-lived combat notification takes priority over the next
	# objective, which can wait for a quiet moment.
	if actor.link_until<=actor.seconds and indicator.text=="" and finish_hint.text=="" and not pad_guide.visible and next!="" and (x==25 or actor.seconds<5.0 or fmod(actor.seconds,15.0)<3.0):
		indicator.text=db.skill_goal(actor.progress,next)+"    "+db.say("解锁 ","for ")+db.skill_name(next)
	indicator.rect_position.y=990 if x==25 and not finish_tag.visible else 891
	link_label.text = ""
	if actor.link_until > actor.seconds:
		link_label.text = db.say("合频  ", "Link  ") + db.links[actor.link_flash][db.language()]
	sub.text=db.bind_hint("auto","H")+db.say(" 自动"," Auto") if db.auto_cast and actor.learned("cast") else ""
	if link_label.text!="" and (indicator.text!="" or finish_hint.text!=""):
		link_label.text=""
