class_name NamePlate
extends CanvasLayer
## Who somebody is and where: two lines low in the picture, straight on it as on a painting, while play/introduces.gd shows them.
## Nothing under it can be touched meanwhile, and a touch anywhere is passed on.

signal touched

const UP := 0.19  ## How much of the screen's height lies under it.

var _lines := VBoxContainer.new()


func _init(who: String, where: String) -> void:
	layer = 40
	var all := Control.new()
	all.theme = Paper.theme()
	all.set_anchors_preset(Control.PRESET_FULL_RECT)
	all.mouse_filter = Control.MOUSE_FILTER_STOP
	all.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed or e is InputEventScreenTouch and e.pressed:
			touched.emit())
	add_child(all)
	_lines.anchor_right = 1.0
	_lines.anchor_top = 1.0 - UP
	_lines.anchor_bottom = 1.0 - UP
	_lines.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_lines.offset_left = 24
	_lines.offset_right = -24
	_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lines.add_theme_constant_override("separation", 0)
	_lines.modulate.a = 0.0
	all.add_child(_lines)
	for l: Label in [Paper.title(who, 34), Paper.label(where, 17)]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.add_theme_color_override("font_color", Color("fff7e6"))
		l.add_theme_color_override("font_outline_color", Color(0.10, 0.16, 0.18, 0.78))
		l.add_theme_constant_override("outline_size", 9)
		_lines.add_child(l)


func show_up(k: float) -> void:
	_lines.modulate.a = k
