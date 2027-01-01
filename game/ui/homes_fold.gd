class_name HomesFold
extends SettingsFold
## The player's homes on the tray: the one that is open at the top with a larger picture, the others under it in a list that
## slides, and below that an empty place for a new one, which stays in sight however many there are.

const HERE := 92.0  ## The side of the picture of the home that is open,
const SIDE := 60.0  ## of each of the others,
const ROUND := 10
const MOST := 0.72  ## As much of the screen as the whole page takes. The list slides before it is more.

var _here: Button
var _list: ScrollContainer
var _inside: VBoxContainer


func add_here(called: String, under: String, picture: Texture2D, action: Callable) -> void:
	_here = _card(called, under, picture, HERE, "here", action)
	add_child(_here)


## The picture has only just been taken.
func show_here(picture: Texture2D) -> void:
	if is_instance_valid(_here):
		_here.set_meta("picture", picture)
		_here.queue_redraw()


func add_home(called: String, under: String, picture: Texture2D, action: Callable) -> void:
	if _list == null:
		_list = ScrollContainer.new()
		_list.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		_list.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		_list.scroll_deadzone = 12
		_inside = VBoxContainer.new()
		_inside.size_flags_horizontal = SIZE_EXPAND_FILL
		_inside.mouse_filter = MOUSE_FILTER_PASS
		_inside.add_theme_constant_override("separation", int(GAP))
		_list.add_child(_inside)
		add_child(_list)
	var b := _card(called, under, picture, SIDE, "other", action)
	b.mouse_filter = MOUSE_FILTER_PASS  # Or the list wouldn't slide under a finger.
	_inside.add_child(b)


func add_empty(called: String, under: String, action: Callable) -> void:
	add_child(_card(called, under, null, SIDE, "empty", action))


## The list takes what the rest leaves it, with half of one more showing when it slides, so that anybody can see that it does.
func fit(high: float) -> void:
	if _list == null:
		return
	var rest := 0.0
	for part: Control in get_children():
		if part != _list:
			rest += part.get_combined_minimum_size().y + GAP
	var one := (_inside.get_child(0) as Control).custom_minimum_size.y + GAP
	var all := one * _inside.get_child_count() - GAP
	var room := maxf(high * MOST - rest, one * 1.5)
	if all > room:
		_list.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
		all = (floorf(room / one - 0.5) + 0.5) * one
	_list.custom_minimum_size.y = all


func _card(called: String, under: String, picture: Texture2D, side: float, kind: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = "%s: %s" % [called, under]  # For tests and for whatever reads the screen aloud. What is seen is drawn.
	b.set_meta("bare", true)
	b.set_meta("drawn", true)  # What is seen is written smaller if need be, in _put_on.
	b.set_meta("name", called)
	b.set_meta("picture", picture)
	b.clip_text = true
	b.focus_mode = FOCUS_NONE
	for state: String in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(state, Color.TRANSPARENT)
	b.custom_minimum_size.y = maxf(side + 12.0, 24.0 + 46.0 * Paper.text)
	b.size_flags_horizontal = SIZE_EXPAND_FILL
	if action.is_valid():
		b.pressed.connect(action)
	else:
		b.disabled = true
		b.mouse_filter = MOUSE_FILTER_IGNORE
	b.draw.connect(_draw_card.bind(b, side, kind, under))
	return b


func _draw_card(b: Button, side: float, kind: String, under: String) -> void:
	var box := Rect2(Vector2.ZERO, b.size)
	if kind == "empty":
		_dashes(b, box.grow(-1.5), Cloth.CREAM if b.is_pressed() else Cloth.SOFT)
	else:
		Tray.well(b, box, kind == "here", b.is_pressed())
	var at := Rect2(6.0, (b.size.y - side) * 0.5, side, side)
	var picture: Texture2D = b.get_meta("picture") if b.has_meta("picture") else null  # Null is the same as none to an Object.
	if kind == "empty":
		var middle := at.get_center()
		for to: Vector2 in [Vector2(11, 0), Vector2(0, 11)]:
			b.draw_line(middle - to, middle + to, Cloth.CREAM, 3.0, true)
	elif picture:
		var frame := StyleBoxTexture.new()
		frame.texture = picture
		b.draw_style_box(frame, at)
		b.draw_rect(at, Color(Cloth.CREAM, 0.85), false, 2.0)
	else:
		Glyphs.mark(b, "home", at.get_center(), side * 0.26, Cloth.CREAM, Tray.LIT if kind == "here" else Tray.WELL)
	var left := at.end.x + 12.0
	var room := b.size.x - left - 10.0
	var line := 9.0 * Paper.text
	_put_on(b, _bold, Vector2(left, b.size.y * 0.5 - 2.0), b.get_meta("name"), room, 17, Cloth.CREAM)
	_put_on(b, _small, Vector2(left, b.size.y * 0.5 + 8.0 + line), under, room, 13, Cloth.CREAM if kind == "here" else Cloth.SOFT)


func _put_on(on: CanvasItem, font: Font, at: Vector2, says: String, room: float, size_there: int, ink: Color) -> void:
	var points := Paper.pt(size_there)
	while points > 11 and font.get_string_size(says, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > room:
		points -= 1
	on.draw_string(font, at, says, HORIZONTAL_ALIGNMENT_LEFT, room, points, ink)


static func _dashes(on: CanvasItem, box: Rect2, ink: Color) -> void:
	var r := float(ROUND)
	for side: Array in [[box.position + Vector2(r, 0), Vector2(box.end.x - r, box.position.y)], [Vector2(box.position.x + r, box.end.y), box.end - Vector2(r, 0)],
			[box.position + Vector2(0, r), Vector2(box.position.x, box.end.y - r)], [Vector2(box.end.x, box.position.y + r), box.end - Vector2(0, r)]]:
		on.draw_dashed_line(side[0], side[1], ink, 2.0, 7.0)
	for c: Array in [[box.position + Vector2(r, r), PI], [Vector2(box.end.x - r, box.position.y + r), PI * 1.5], [box.end - Vector2(r, r), 0.0], [Vector2(box.position.x + r, box.end.y - r), PI * 0.5]]:
		on.draw_arc(c[0], r, c[1], c[1] + PI * 0.5, 6, ink, 2.0, true)
