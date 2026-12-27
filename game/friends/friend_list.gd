class_name FriendList
extends ScrollContainer
## Friends as a list: a row for each, with their first letter on a bead in the colour of the scarf the two of you share,
## what they are called, and how they are. A touch on a row brings up what can be done. It is as high as its rows, up to a
## part of the screen, and then slides. No row is cut in half before somebody slides it.

const SHARE := 0.36  ## Of the screen's height, at most. With the rest of the page that leaves home in view.
const BEAD := 18.0  ## Half as wide as the bead.
const SIDE := 12.0  ## From the edge of the list to the bead, and from the arrow to the other edge.
const LIGHT := Color("ffd27a")  ## The lit window beside whoever was home not long ago.
const UNKNOWN := Color("6f97a0")  ## The bead of somebody there is no scarf with yet.

var _rows := VBoxContainer.new()


## `rows` are {name, says, lit, dye, open}: `open` is called by a touch, and `dye` may be "".
func _init(rows: Array, tall: float) -> void:
	horizontal_scroll_mode = SCROLL_MODE_DISABLED
	scroll_deadzone = 12
	size_flags_horizontal = SIZE_EXPAND_FILL
	add_theme_stylebox_override("panel", Paper.box(Tray.WELL, 13, 1, 0))
	(get_theme_stylebox("panel") as StyleBoxFlat).border_color = Color(Tray.RIM, 0.16)
	_rows.add_theme_constant_override("separation", 0)
	_rows.size_flags_horizontal = SIZE_EXPAND_FILL
	_rows.mouse_filter = MOUSE_FILTER_PASS
	add_child(_rows)
	for i in rows.size():
		_rows.add_child(Row.new(rows[i], i > 0))
	var high := Row.high()
	var fit := clampi(floori(tall * SHARE / high), 2, maxi(2, rows.size()))
	custom_minimum_size.y = high * mini(fit, rows.size()) + 2.0
	vertical_scroll_mode = SCROLL_MODE_SHOW_ALWAYS if rows.size() > fit else SCROLL_MODE_DISABLED  # The bar says that there are more.
	var bar := get_v_scroll_bar()
	bar.custom_minimum_size.x = 6
	bar.mouse_filter = MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("scroll", StyleBoxEmpty.new())
	for state: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
		bar.add_theme_stylebox_override(state, Paper.box(Color(Tray.RIM, 0.5), 3, 0, 0))


class Row extends Button:
	var _about: Dictionary
	var _ruled: bool
	var _says := Label.new()

	## Room for a thumb at any size of words.
	static func high() -> float:
		return maxf(56.0, Paper.pt(19) * 1.25 + Paper.pt(14) * 1.25 + 12.0)

	func _init(about: Dictionary, ruled: bool) -> void:
		_about = about
		_ruled = ruled
		text = about.name
		set_meta("bare", true)
		focus_mode = FOCUS_NONE
		mouse_filter = MOUSE_FILTER_PASS
		alignment = HORIZONTAL_ALIGNMENT_LEFT
		text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		clip_text = true
		size_flags_horizontal = SIZE_EXPAND_FILL
		custom_minimum_size.y = Row.high()
		var left := SIDE + BEAD * 2.0 + 12.0
		for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			var s: StyleBox = Paper.box(Color(Tray.LIT, 0.9), 13, 0, 0) if state in ["pressed", "hover_pressed"] else StyleBoxEmpty.new()
			s.content_margin_left = left
			s.content_margin_right = SIDE + 18.0
			s.content_margin_top = 5.0
			s.content_margin_bottom = Paper.pt(14) * 1.25 + 5.0
			add_theme_stylebox_override(state, s)
		add_theme_font_override("font", Paper.font("Alegreya", 700))
		add_theme_font_size_override("font_size", Paper.pt(19))
		for state: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
			add_theme_color_override(state, Tray.RIM)
		_says.text = about.says
		_says.mouse_filter = MOUSE_FILTER_IGNORE
		_says.add_theme_font_override("font", Paper.font("Alegreya", 500))
		_says.add_theme_font_size_override("font_size", Paper.pt(14))
		_says.add_theme_color_override("font_color", Hud.THREAD)
		_says.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
		_says.offset_left = left
		_says.offset_right = -SIDE - 18.0
		_says.offset_top = -Paper.pt(14) * 1.25 - 8.0
		_says.offset_bottom = -6.0
		add_child(_says)
		pressed.connect(about.open)

	func _draw() -> void:
		if _ruled:
			draw_rect(Rect2(SIDE, 0, size.x - SIDE * 2.0, 1), Color(Tray.RIM, 0.16))
		var middle := Vector2(SIDE + BEAD, size.y * 0.5)
		var color := Color(Wardrobe.dyes()[_about.dye]) if Wardrobe.dyes().has(_about.dye) else UNKNOWN
		draw_circle(middle, BEAD, Color(Tray.RIM, 0.9), true, -1.0, true)
		draw_circle(middle, BEAD - 1.5, color, true, -1.0, true)
		draw_arc(middle, BEAD - 5.0, PI * 1.08, PI * 1.45, 10, Color(1, 1, 1, 0.45), 2.0, true)  # It has caught the light.
		var font := get_theme_font("font")
		var letter := text.trim_prefix("the other ").left(1).to_upper()
		var points := 20
		var wide := font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
		draw_string(font, middle + Vector2(-wide * 0.5, points * 0.32), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, points, Tray.INK if color.get_luminance() > 0.5 else Color.WHITE)
		if _about.lit:
			var window := Rect2(middle + Vector2(BEAD * 0.35, BEAD * 0.25), Vector2(12, 13))
			draw_style_box(Paper.box(Tray.WELL, 4, 0, 0), window.grow(2))
			draw_style_box(Paper.box(LIGHT, 3, 0, 0), window)
			draw_line(Vector2(window.get_center().x, window.position.y), Vector2(window.get_center().x, window.end.y), Tray.WELL, 1.2)
			draw_line(Vector2(window.position.x, window.get_center().y), Vector2(window.end.x, window.get_center().y), Tray.WELL, 1.2)
		var tip := Vector2(size.x - SIDE - 2.0, size.y * 0.5)
		draw_polyline([tip + Vector2(-6, -6), tip, tip + Vector2(-6, 6)], Color(Tray.RIM, 0.7), 2.0, true)
