extends CanvasLayer

const INK = Color("113c36")
const PINE = Color("1d5349")
const MINT = Color("d8eedb")
const PAPER = Color("fff9e9")
const HONEY = Color("ffbd51")
const CLAY = Color("b94429")
const SOFT = Color("55726a")
const WHITE = Color("fffef6")
var lang = preload("res://language.gd").new()
var root := Control.new()
var live := {}
signal command(key: String)

func _ready():
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE

func t(en: String,el: String) -> String:
	return lang.t(en,el)

func money(x: float, places := 0) -> String:
	return lang.euro(x,places)

func clear_ui():
	live.clear()
	for node in root.get_children():
		root.remove_child(node)
		node.queue_free()

func refresh():
	for label in live:
		label.text = live[label].call()

func style(color: Color, radius := 12, padding := 0, shadow := 0) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	box.set_content_margin_all(padding)
	box.shadow_color = Color(0.03,0.12,0.08,0.21)
	box.shadow_size = shadow
	box.shadow_offset = Vector2(0,shadow * 0.45)
	return box

func card(rect: Rect2, color := INK, padding := 16, right := false, bottom := false) -> VBoxContainer:
	var panel := PanelContainer.new()
	root.add_child(panel)
	panel.anchor_left = int(right)
	panel.anchor_right = int(right)
	panel.anchor_top = int(bottom)
	panel.anchor_bottom = int(bottom)
	panel.offset_left = rect.position.x
	panel.offset_top = rect.position.y
	panel.offset_right = rect.end.x
	panel.offset_bottom = rect.end.y
	panel.add_theme_stylebox_override("panel",style(color,18,padding,8))
	return stack(panel)

func row(parent, gap := 8) -> HBoxContainer:
	var h := HBoxContainer.new()
	parent.add_child(h)
	h.add_theme_constant_override("separation",gap)
	return h

func stack(parent,gap := 9) -> VBoxContainer:
	var v := VBoxContainer.new()
	parent.add_child(v)
	v.add_theme_constant_override("separation",gap)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return v

func space(parent):
	var node := Control.new()
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	node.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(node)

func text(parent, value, size := 18, color := INK, wrap := false) -> Label:
	var l := Label.new()
	parent.add_child(l)
	l.add_theme_color_override("font_color",color)
	l.add_theme_font_size_override("font_size",size)
	if value is Callable:
		live[l] = value
		l.text = value.call()
	else:
		l.text = value
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

func btn(parent, caption: String, key: String, bg := MINT, height := 40) -> Button:
	var b := Button.new()
	b.text = caption
	b.custom_minimum_size.y = height
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size",17)
	var fg := WHITE if bg == PINE or bg == INK or bg == CLAY else INK
	for state in ["normal","pressed","hover"]:
		var tint := bg as Color
		if state == "pressed":
			tint = bg.darkened(0.15)
		elif state == "hover":
			tint = bg.lightened(0.12) if fg == WHITE else bg.darkened(0.08)
		b.add_theme_stylebox_override(state,style(tint,10,6))
	for tag in ["font_color","font_hover_color","font_pressed_color"]:
		b.add_theme_color_override(tag,fg)
	b.pressed.connect(func():command.emit(key))
	parent.add_child(b)
	return b

func stat(parent, title: String, value, color := INK):
	var line := row(parent)
	text(line,title,17,SOFT)
	space(line)
	text(line,value,18,color)

func band(parent,title: String):
	var panel := PanelContainer.new()
	parent.add_child(panel)
	panel.add_theme_stylebox_override("panel",style(Color("ede9d7"),7,6))
	text(panel,title.to_upper(),14,PINE)
