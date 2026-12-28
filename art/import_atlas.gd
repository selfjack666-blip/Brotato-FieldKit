extends SceneTree
# Offline Godot 3 sprite atlas importer, deliberately not shipped to Steam.
# Each sheet is original artwork. Art is divided by its transparent gutters.
var art_dir = OS.get_environment("FIELDKIT_ART")
var total = 0


func _init():
	if art_dir.empty():
		quit(1)
		return
	import_sheet("heads", 3, 2, "arc rig bloom guard mark fuse")
	import_sheet("arms", 3, 2, "rail hive sickle ram deed nova")
	import_sheet("rules", 4, 3, "flywheel oath rings twin mirror ticket anchor axle fold idle tape glass")
	import_sheet("pets", 3, 2, "volt aegis tuber maw magnet blister")
	print("ATLAS EXPORTED ",total)
	quit()


func blank(size):
	var img = Image.new()
	img.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0,0,0,0))
	return img


func crop_cell(sheet, cell):
	var l = int(cell.end.x)
	var t = int(cell.end.y)
	var r = int(cell.position.x)
	var b = int(cell.position.y)
	sheet.lock()
	for y in range(int(cell.position.y),int(cell.end.y)):
		for x in range(int(cell.position.x),int(cell.end.x)):
			if sheet.get_pixel(x,y).a > 0.42:
				l = min(l,x)
				r = max(r,x)
				t = min(t,y)
				b = max(b,y)
	sheet.unlock()
	assert(r > l and b > t)
	var rect = Rect2(l-2, t-2, r-l+5, b-t+5).clip(Rect2(Vector2.ZERO,sheet.get_size()))
	return sheet.get_rect(rect)


func asset(img, name):
	var dest = name if name.begins_with("@") else "radio/" + name
	var result = img.save_png(art_dir.plus_file(dest.replace("@","") + ".png"))
	assert(result==OK)
	total+=1


func fit(img, width, height):
	var part = img.duplicate()
	var ratio = min(float(width)/img.get_width(),float(height)/img.get_height())
	part.resize(int(round(img.get_width()*ratio)),int(round(img.get_height()*ratio)),Image.INTERPOLATE_LANCZOS)
	part.fix_alpha_edges()
	return part


func import_sheet(source, columns, rows, labels):
	var sheet = Image.new()
	var result = sheet.load(art_dir.plus_file("sheets/" + source + ".png"))
	assert(result==OK)
	var names = labels.split(" ")
	assert(names.size()==columns*rows)
	var cell_size = sheet.get_size()/Vector2(columns,rows)
	var preview = Image.new()
	preview.create(columns*156,rows*156,false,Image.FORMAT_RGBA8)
	preview.fill(Color("#121b29"))
	for i in names.size():
		var key = names[i]
		var index = Vector2(i%columns, int(i/columns))
		var location = index*cell_size
		var cut = Rect2(location,cell_size)
		if source in ["heads","pets"] and i==5:
			cut.position.x-=12
			cut.size.x+=12
		var sprite = crop_cell(sheet, cut)
		var normal = fit(sprite, 123, 123)
		var icon = blank(128)
		icon.blit_rect(normal,Rect2(Vector2.ZERO,normal.get_size()),((icon.get_size()-normal.get_size())*0.5).floor())
		asset(icon,key)
		preview.blend_rect(icon,Rect2(0,0,128,128),index*156+Vector2(14,14))
		if source=="arms":
			var hand = blank(128)
			var full = fit(sprite,128,128)
			hand.blit_rect(full,Rect2(Vector2.ZERO,full.get_size()),((hand.get_size()-full.get_size())*0.5).floor())
			asset(hand,key + "_hand")
		if source=="heads":
			var head = fit(sprite,100,103)
			var face = blank(150)
			var hat = blank(150)
			var pos = Vector2(floor((150-head.get_width())/2.0),112-head.get_height())
			if key=="arc":
				pos.x-=7
			var seam = 57 - pos.y
			hat.blit_rect(head, Rect2(0,0,head.get_width(),seam), pos)
			face.blit_rect(head, Rect2(0,seam,head.get_width(),head.get_height()-seam), pos+Vector2(0,seam))
			asset(hat,key + "_hat")
			asset(face,key + "_face")
	assert(preview.save_png(art_dir.plus_file(source + "_d_preview.png"))==OK)
