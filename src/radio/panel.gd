extends Reference
# Shared layout helpers. Brotato's root viewport uses 1920 x 1080 logical pixels.
const PAPER = Color("#f7f5e5")
const MUTE = Color("#abbcd0")
const INK = Color("#11182a")
const LIFT = Color("#222e46")
const MINT = Color("#74ecd5")
const GOLD = Color("#ffd681")
const RED = Color("#ff8998")
var fonts = {}


func font(size):
	if not fonts.has(size):
		var base = load("res://resources/fonts/actual/base/font_26.tres").duplicate()
		base.size = int(size)
		base.extra_spacing_top = 0
		fonts[size] = base
	return fonts[size]


func put(base, node, x, y, w, h, capture = false):
	base.add_child(node)
	node.rect_position = Vector2(x, y)
	node.rect_size = Vector2(w, h)
	node.mouse_filter = Control.MOUSE_FILTER_STOP if capture else Control.MOUSE_FILTER_IGNORE
	return node


func style(bg, rim, line, radius):
	var theme = StyleBoxFlat.new()
	theme.bg_color = bg
	theme.border_color = rim
	theme.set_border_width_all(line)
	theme.set_corner_radius_all(radius)
	theme.anti_aliasing = true
	return theme


func box(base, x, y, w, h, bg, rim = Color.transparent, line = 0, radius = 16):
	var frame = put(base, Panel.new(), x, y, w, h)
	frame.add_stylebox_override("panel", style(bg, rim, line, radius))
	return frame


func rect(base, x, y, w, h, bg):
	var line = put(base, ColorRect.new(), x, y, w, h)
	line.color = bg
	return line


func pic(base, texture, x, y, size):
	var holder = TextureRect.new()
	holder.texture = texture
	holder.expand = true
	holder.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	return put(base, holder, x, y, size, size)


func text(base, value, x, y, w, h, size = 28, tint = PAPER, align = 0, wrap = false):
	var label = Label.new()
	label.align = align
	label.valign = Label.VALIGN_CENTER
	# A wrapping label measured before it has a width can request one line
	# per glyph. Clip min-size expansion and size it before setting its text.
	label.clip_text = wrap
	label.autowrap = wrap
	label.add_font_override("font", font(size))
	label.add_color_override("font_color", tint)
	label.add_constant_override("line_spacing", 4)
	put(base, label, x, y, w, h)
	label.text = value
	return label


func button(base, title, x, y, w, h, accent, solid = false, size = 26):
	var b = Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_font_override("font", font(size))
	b.add_color_override("font_color", INK if solid else accent)
	b.add_color_override("font_color_hover", INK)
	b.add_color_override("font_color_pressed", INK)
	b.add_color_override("font_color_disabled", MUTE.darkened(0.28))
	b.add_stylebox_override("normal", style(accent if solid else LIFT, accent.darkened(0.33), 2, 13))
	b.add_stylebox_override("pressed", style(accent.darkened(0.16), accent, 2, 13))
	b.add_stylebox_override("hover", style(accent.lightened(0.25), accent, 2, 13))
	b.add_stylebox_override("disabled", style(INK, LIFT, 2, 13))
	b.text = title
	return put(base, b, x, y, w, h, true)


func bars(base, x, y, color):
	var heights = [9, 21, 36, 53, 29, 11, 28, 41, 21, 13]
	for i in heights.size():
		box(base, x + i*10, y - heights[i]/2.0, 6, heights[i], color, Color.transparent, 0, 3)


func backdrop(base):
	var dim = rect(base, 0, 0, 1920, 1080, Color(0.025, 0.034, 0.069, 0.88))
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	box(base, 112, 65, 1696, 950, Color("#0d1525"), Color("#3b516a"), 2, 34)
	box(base, 138, 88, 1644, 112, INK, Color.transparent, 0, 22)
	bars(base, 182, 144, MINT)
	rect(base, 303, 110, 2, 68, LIFT)


func clear(parent):
	for node in parent.get_children():
		parent.remove_child(node)
		node.queue_free()
