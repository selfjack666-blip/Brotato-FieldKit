extends Reference
# No InputMap edits. Native menus, the right-stick aim vector, movement
# settings and pause continue to belong to the game.
const FILE = "user://fieldkit-pad.cfg"
const OPTIONS = ["layout","prompts","sensitivity","rumble"]
const DEFAULTS = [0,0,1,0]
const COUNTS = [2,4,3,3]
const GATES = [0.45,0.58,0.74]
const PRIMARY = {"cast":"X","dash":"RB","rewind":"LB","auto":"Y","finish":"RT"}
const ALTERNATE = {"cast":"RB","dash":"RT","rewind":"LT","auto":"Y","finish":"LB"}
const PS = {"A":"X","B":"○","X":"□","Y":"△","LB":"L1","RB":"R1","LT":"L2","RT":"R2","LS":"L3","RS":"R3","View":"Share","Start":"Options"}
const NINTENDO = {"A":"B","B":"A","X":"Y","Y":"X","LB":"L","RB":"R","LT":"ZL","RT":"ZR","View":"−","Start":"+"}
var values=DEFAULTS.duplicate()
var device=-1
var family=1
var generation=0
var held=0
var countdown=0.0
var nav_source=-1
var trigger_mask=[0,0]
var stick=Vector2.ZERO
var aim=Vector2.ZERO
var pressure=Vector2.ZERO
var moving=false


func restore():
	var file=File.new()
	if not file.file_exists(FILE):
		return
	var config=ConfigFile.new()
	if config.load(FILE)!=OK:
		return
	for i in OPTIONS.size():
		var value=config.get_value("pad",OPTIONS[i],DEFAULTS[i])
		if typeof(value)==TYPE_INT and value>=0 and value<COUNTS[i]:
			values[i]=value


func apply(options):
	if values==options:
		return true
	var config=ConfigFile.new()
	for i in OPTIONS.size():
		config.set_value("pad",OPTIONS[i],options[i])
	if config.save(FILE)!=OK:
		return false
	values=options.duplicate()
	generation+=1
	return true


func identify(label):
	var lower=label.to_lower()
	for part in ["playstation","ps4","ps5","dualsense","dualshock","sony interactive","wireless controller ps"]:
		if part in lower:
			return 2
	for part in ["nintendo","switch","joy-con"]:
		if part in lower:
			return 3
	return 1


func use(id):
	if device==id:
		return
	release()
	device=id
	family=identify(Input.get_joy_name(id)) if id in Input.get_connected_joypads() else 1
	generation+=1


func release():
	device=-1
	reset_nav()
	stick=Vector2.ZERO
	aim=Vector2.ZERO
	pressure=Vector2.ZERO
	moving=false
	trigger_mask=[0,0]


func label(id,choice=-1):
	if choice<0:
		choice=values[1]
	if choice==0:
		choice=family
	if choice==2:
		return PS.get(id,id)
	if choice==3:
		return NINTENDO.get(id,id)
	return id


func binding(action,options=null,extra=false):
	var cfg=values if options==null else options
	var key=(PRIMARY if cfg[0]==0 else ALTERNATE)[action]
	var token=label(key,cfg[1])
	if not extra:
		return token
	if action=="finish":
		return label("RS",cfg[1])+"/"+token
	if action=="cast":
		return (token+"/"+label("LT",cfg[1])) if cfg[0]==0 else (token+"/"+label("X",cfg[1]))
	return token


func buzz(action,setting=-1):
	if setting<0:
		setting=values[3]
	if setting==0 or device<0 or not device in Input.get_connected_joypads():
		return
	var force=0.40 if setting==1 else 0.80
	var power={"dash":[0.7,0.10,0.075],"cast":[0.5,0.23,0.09],"rewind":[0.2,0.55,0.12],
		"finish":[0.90,0.67,0.15],"perfect":[1.0,0.9,0.19],"window":[0.48,0.0,0.06]}
	if power.has(action):
		var row=power[action]
		Input.start_joy_vibration(device,row[0]*force,row[1]*force,row[2])


func observe(event):
	if event is InputEventJoypadButton:
		if event.pressed:
			use(event.device)
			return true
	elif event is InputEventJoypadMotion:
		var live=(event.axis_value>=0.60) if event.axis in [6,7] else (abs(event.axis_value)>=min(0.55,GATES[values[2]]))
		if live:
			use(event.device)
		if event.device==device and event.axis in [0,1]:
			stick[event.axis]=clamp(event.axis_value,-1.0,1.0)
			moving=stick.length()>=0.36
		if event.device==device and event.axis in [2,3]:
			aim[event.axis-2]=clamp(event.axis_value,-1.0,1.0)
		if event.device==device and event.axis in [6,7]:
			pressure[event.axis-6]=clamp(event.axis_value,0.0,1.0)
		return live
	return false


func reset_nav():
	held=0
	nav_source=-1
	countdown=0.0


func navigate(event,vertical=false):
	# Interpret raw directions only. InputService also emits ui_* events
	# for the same physical movement, which must not advance a second card.
	if event.device!=device:
		return 0
	var direction=0
	var source=-1
	if event is InputEventJoypadMotion and (event.axis==0 or (vertical and event.axis==1)):
		source=event.axis
		if abs(event.axis_value)<GATES[values[2]]:
			if source==nav_source and abs(event.axis_value)<0.30:
				reset_nav()
			return 0
		direction=(1 if event.axis_value>0 else -1)*(event.axis+1)
	elif event is InputEventJoypadButton:
		source=event.button_index
		if not event.pressed:
			if source==nav_source:
				reset_nav()
			return 0
		match source:
			JOY_DPAD_LEFT: direction=-1
			JOY_DPAD_RIGHT: direction=1
			JOY_DPAD_UP: direction=-2 if vertical else 0
			JOY_DPAD_DOWN: direction=2 if vertical else 0
	if not direction or direction==held:
		return 0
	# A diagonal must not bounce back and forth between rows and values.
	if held!=0 and source in [0,1] and source!=nav_source:
		return 0
	nav_source=source
	held=direction
	countdown=0.39
	return direction


func repeat_nav(delta):
	if not held:
		return 0
	countdown-=delta
	if countdown>0:
		return 0
	countdown=0.16
	return held


func button(event):
	# Some drivers send an axis and a button for one trigger. Track them
	# together, with hysteresis and a single rising edge per squeeze.
	var id=-1
	var flag=0
	var down=false
	if event is InputEventJoypadButton:
		id=event.button_index
		if not id in [6,7]:
			return id if event.pressed else -1
		flag=1
		down=event.pressed
	elif event is InputEventJoypadMotion and event.axis in [6,7]:
		id=event.axis
		flag=2
		if event.axis_value>0.30 and event.axis_value<0.60:
			return -1
		down=event.axis_value>=0.60
	else:
		return -1
	if event.device!=device:
		return -1
	var previous=trigger_mask[id-6]
	trigger_mask[id-6]=(previous|flag) if down else (previous & ~flag)
	return id if down and previous==0 else -1


func battle_key(event):
	var id=button(event)
	match id:
		JOY_XBOX_X: return KEY_Q
		JOY_XBOX_Y: return KEY_H
		9: return KEY_R
		JOY_L: return KEY_E if values[0]==0 else KEY_R
		JOY_R: return KEY_SPACE if values[0]==0 else KEY_Q
		6: return KEY_Q if values[0]==0 else KEY_E
		7: return KEY_R if values[0]==0 else KEY_SPACE
	return -1
