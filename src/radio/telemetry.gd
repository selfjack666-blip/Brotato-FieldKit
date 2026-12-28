extends CanvasLayer
var actor
var db
var ui
var skill_label
var sub
var amount
var bar
var indicator
var link_label
var accent
var delay = 0.0


func configure(source):
	actor = source
	db = source.db
	ui = db.panel_script.new()
	accent = db.hues[actor.skill]
	layer = 2


func _ready():
	var plate = ui.box(self, 30, 923, 370, 120, Color(0.04,0.07,0.13,0.89), Color(accent,0.57), 2, 16)
	ui.pic(plate, db.objects[actor.skill].icon, 7, 14, 80)
	skill_label = ui.text(plate, "Q  " + db.entries[actor.skill].active[db.language()], 91, 10, 203, 42, 25)
	amount = ui.text(plate, "", 281, 10, 72, 42, 23, accent, 2)
	sub = ui.text(plate, "", 92, 52, 267, 41, 21, ui.MUTE)
	ui.box(plate, 16, 98, 336, 8, ui.LIFT, Color.transparent, 0, 4)
	bar = ui.box(plate, 16, 98, 1, 8, accent, Color.transparent, 0, 4)
	indicator = ui.text(self, "", 32, 858, 420, 59, 30, accent)
	indicator.add_color_override("font_color_shadow", Color.black)
	indicator.add_constant_override("shadow_offset_x", 2)
	indicator.add_constant_override("shadow_offset_y", 2)
	link_label = ui.text(self, "", 32, 813, 480, 49, 26, ui.GOLD)
	link_label.add_color_override("font_color_shadow", Color.black)
	link_label.add_constant_override("shadow_offset_x", 2)
	link_label.add_constant_override("shadow_offset_y", 2)


func _process(delta):
	delay -= delta
	if delay > 0.0:
		return
	delay = 0.08
	if not is_instance_valid(actor) or actor.settled or actor.pilot.dead or not RunData.wave_in_progress:
		hide()
		return
	show()
	var ready = actor.ready_in <= 0.0
	amount.text = db.say("就绪", "GO") if ready else ("%.1f" % actor.ready_in)
	bar.rect_size.x = 336.0*clamp(1.0-actor.ready_in/actor.COOLDOWN, 0, 1)
	indicator.text = actor.feedback if actor.feedback_until > actor.seconds else ""
	link_label.text = ""
	if actor.link_until > actor.seconds:
		link_label.text = db.say("合频  ", "Link  ") + db.links[actor.link_flash][db.language()]
	var state = db.say("H 自动", "H Auto") if db.auto_cast else db.say("H 手动", "H Manual")
	var detail = ""
	match actor.skill:
		"arc":
			detail = db.say("蓄电 ", "Charge ") + str(int(100*actor.distances.get("arc",0.0)/(270 if actor._master("arc") else 360))) + "%"
		"rig":
			detail = db.say("架炮中", "Turret") if actor.visible_counter else db.say("站定架炮", "Hold still")
		"bloom":
			detail = db.say("幼苗 ", "Sprouts ") + str(actor.growth.size())
		"guard":
			detail = db.say("连击 ", "Kills ") + str(actor.punch_meter) + ("/4" if actor._master("guard") else "/6")
		"mark":
			detail = db.say("赏金 ", "Bounty ") + str(actor.totals.materials)
		"fuse":
			detail = db.say("引信 ", "Fuses ") + str(actor.shells.size())
	sub.text = state + "   /   " + detail
