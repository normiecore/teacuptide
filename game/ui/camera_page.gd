class_name CameraPage
extends Control
## The screen where a picture is taken. The world is seen through a plain frame, so turning, pinching and sliding work as
## they always do, and what is in the frame is what is kept, with nothing of the screen on it. Under it are the button that
## takes it and, in the corner, the last one, which opens all of them (ui/pictures_page.gd). Along the foot of the frame lie
## the three lenses. "By hand" puts an aperture and a shutter where the words under the frame were, and a scale in the corner
## that says how light the picture will be. Whoever is touched has a note over the lenses, with their name and a fact.

const NIGHT := Color("0d2230")
const SHUTTER := 38.0  ## Radius of the round button.
const HOLDS := 0.28  ## Seconds a picture stays in the frame once it is taken,
const FALLS := 0.42  ## and then takes to go to the corner.
const CORNER := Vector2(50, 60)

const LOW := 44.0  ## How high the buttons in the frame are,
const IN := 8.0  ## and how far from its edge.
const READ := 14.0  ## Seconds a note stays, unless it is put away before that.
const TOLD := 3.5  ## Seconds words take the place of the aperture and the shutter.
const MARKED := 1.6  ## Seconds that the corners round what is sharp are seen.

signal wants(what: String)  ## "take", "all", "back", "page", or one of Glass.LENSES.
signal turned(what: String, by: int)  ## "hand", "stop" or "time".

var last: Texture2D:  ## The newest picture, for the corner.
	set(to):
		last = to
		queue_redraw()
var still := false  ## No blink of light, and nothing flies.
var lens := "normal"  ## These five are told every frame by play/postcards.gd.
var length := 50.0
var off_by := 0.0
var focus := Vector2.INF
var note := {}  ## Who was touched, as Spotting.about() gives it.
var _said: Dictionary
var _lenses := {}
var _hand: Button
var _steps := {}  ## {stop: [less, more], time: [less, more]}
var _card: PanelContainer
var _name: Label
var _under: Label
var _fact: Label
var _its_page: Button
var _reads := 0.0
var _marked := 0.0
var _told := 0.0
var _hud: Hud
var _hint: Label
var _take: Button
var _all: Button
var _close: Button
var _new: Texture2D  ## The one that has just been taken, on its way to the corner.
var _since := 0.0
var _flash := 0.0
var _shown := 0.0


func _init(hud: Hud, words: Dictionary) -> void:
	_hud = hud
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	_hint = hud._line("", 17)
	_hint.size.x = 320.0  # Or its first words are laid out one letter to a line.
	add_child(_hint)
	_said = words
	for which: String in Glass.LENSES:
		_lenses[which] = _glazed(words.lenses[which], func() -> void: wants.emit(which))
	_hand = _glazed(words.hand, func() -> void: turned.emit("hand", 0))
	for what: String in ["stop", "time"]:
		_steps[what] = [_glazed("−", func() -> void: turned.emit(what, -1)), _glazed("+", func() -> void: turned.emit(what, 1))]
	_add_note()
	_take = _button(words.take, "take")
	_all = _button(words.all, "all")
	_close = hud._answer("Close", func() -> void: wants.emit("back"), 20)
	Tray.dress(_close)
	add_child(_close)


## A round button or a picture, with its word under it. Both are drawn in _draw, and this is what is touched.
func _button(text: String, what: String) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = FOCUS_NONE
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	var low := StyleBoxEmpty.new()
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(state, low)
	b.add_theme_font_override("font", Paper.font("Nunito", 750))
	b.add_theme_font_size_override("font_size", maxi(Paper.LEAST, Paper.pt(14)))
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(state, Cloth.CREAM)
	b.pressed.connect(func() -> void: wants.emit(what))
	b.button_down.connect(queue_redraw)
	b.button_up.connect(queue_redraw)
	add_child(b)
	return b


func _glazed(text: String, does: Callable) -> Button:
	var b := _hud._answer(text, does, 17)
	b.custom_minimum_size = Vector2(LOW, LOW)
	Tray.dress(b)
	add_child(b)
	return b


func _add_note() -> void:
	_card = PanelContainer.new()
	var paper := Paper.box(Bubble.PAPER, 14)
	paper.set_content_margin_all(10.0)
	paper.content_margin_left = 14.0
	paper.content_margin_right = 14.0
	_card.add_theme_stylebox_override("panel", paper)
	_card.visible = false
	_card.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			close_note())
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 1)
	column.mouse_filter = MOUSE_FILTER_IGNORE
	_card.add_child(column)
	var top := HBoxContainer.new()
	top.mouse_filter = MOUSE_FILTER_IGNORE
	column.add_child(top)
	var names := VBoxContainer.new()
	names.size_flags_horizontal = SIZE_EXPAND_FILL
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	names.add_theme_constant_override("separation", -2)
	names.mouse_filter = MOUSE_FILTER_IGNORE
	top.add_child(names)
	_name = _hud._line("", 20, Bubble.NAME)
	_under = _hud._line("", 14, Color(Bubble.INK, 0.8))
	_fact = _hud._line("", 16, Bubble.INK)
	for l: Label in [_name, _under, _fact]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		l.remove_theme_color_override("font_shadow_color")
		l.remove_theme_color_override("font_outline_color")
		l.remove_theme_constant_override("outline_size")
		l.mouse_filter = MOUSE_FILTER_IGNORE
		(column if l == _fact else names).add_child(l)
	_its_page = _hud._answer(_said.page, func() -> void: wants.emit("page"), 17)
	_its_page.custom_minimum_size = Vector2(110, LOW)
	_its_page.size_flags_horizontal = SIZE_SHRINK_END
	_its_page.size_flags_vertical = SIZE_SHRINK_BEGIN
	Tray.dress(_its_page)
	top.add_child(_its_page)
	add_child(_card)


func show_note(about: Dictionary) -> void:
	note = about
	_reads = READ
	_name.text = about.name
	_under.text = about.under
	_under.visible = about.under != ""
	_fact.text = about.fact
	_fact.visible = about.fact != ""
	_its_page.visible = about.has("id")
	_card.visible = true
	_lay_note()


func has_note() -> bool:
	return _card.visible


func close_note() -> void:
	note = {}
	_card.visible = false


## Shows for a moment what is sharp.
func mark() -> void:
	_marked = MARKED


## By hand the words under the frame make room for the aperture and the shutter, but for a moment when there is something to say.
func tell(text: String) -> void:
	_hint.text = text
	_told = TOLD if Glass.by_hand else 0.0


func hint() -> String:
	return _hint.text


## A blink of light. The picture stays in the frame for a moment and goes to the corner.
func took(picture: Texture2D) -> void:
	_flash = 0.0 if still else 1.0
	_new = picture
	_since = 0.0


## While the one just taken covers the frame.
func is_showing_new() -> bool:
	return _new != null


## What is in the picture, on the screen.
func window() -> Rect2:
	var top := _hud._safe.x + 74.0
	var bottom := size.y - _hud._safe.y - _low()
	var wide := minf(size.x - 20.0, (bottom - top) * Postcard.WINDOW.size.x / Postcard.WINDOW.size.y)
	var tall := wide * Postcard.WINDOW.size.y / Postcard.WINDOW.size.x
	return Rect2((size.x - wide) * 0.5, top + (bottom - top - tall) * 0.5, wide, tall)


## Room for what lies under the frame: the buttons and two lines of words, whether or not there are two, so that the frame
## never moves while somebody holds it to something.
func _low() -> float:
	return 124.0 + _line_high() + 2.0 * _hint.get_line_height()


func _line_high() -> float:
	return _take.get_theme_font("font").get_height(_take.get_theme_font_size("font_size"))


func _middle() -> Vector2:
	return Vector2(size.x * 0.5, size.y - _hud._safe.y - _line_high() - 14.0 - SHUTTER)


func _corner() -> Rect2:
	var middle := _middle()
	var x := size.x - 62.0 if _hud.left_hand else 62.0
	return Rect2(Vector2(x, middle.y) - CORNER * 0.5, CORNER)


func _process(dt: float) -> void:
	_shown = move_toward(_shown, 1.0, dt * 4.0)
	_flash = move_toward(_flash, 0.0, dt * 2.6)
	modulate.a = _shown
	if _new:
		_since += dt
		if _since > (HOLDS if still else HOLDS + FALLS):
			last = _new
			_new = null
	var middle := _middle()
	var word := _line_high() + 4.0
	_lay(_take, middle, SHUTTER, word)
	_lay(_all, _corner().get_center(), SHUTTER, word)
	_close.size = Vector2(minf(96.0 * maxf(1.0, Paper.text), 116.0), 50)
	_close.position = Vector2(size.x - 14.0 - _close.size.x if not _hud.left_hand else 14.0, middle.y - 25.0)
	_hint.size = Vector2(size.x - 40.0, 30.0)
	_hint.position = Vector2(20, window().end.y + 8.0)
	_marked = move_toward(_marked, 0.0, dt)
	_told = move_toward(_told, 0.0, dt)
	if _card.visible:
		_reads -= dt
		if _reads <= 0.0:
			close_note()
	_lay_lenses()
	queue_redraw()


## Whether the aperture and the shutter are where the words otherwise are.
func has_steps() -> bool:
	return Glass.by_hand and _told <= 0.0


func _lay_lenses() -> void:
	var at := window()
	var wide := (at.size.x - IN * 4.0) / 3.0
	var covered := _new != null  # The picture just taken is looked at without buttons over it.
	for i in Glass.LENSES.size():
		var b: Button = _lenses[Glass.LENSES[i]]
		_put(b, Rect2(at.position.x + IN + i * (wide + IN), at.end.y - IN - LOW, wide, LOW), not covered)
		_light(b, lens == Glass.LENSES[i])
	_put(_hand, Rect2(at.position + Vector2(IN, IN), Vector2(maxf(_hand.get_minimum_size().x + 24.0, 92.0), LOW)), not covered)
	_light(_hand, Glass.by_hand)
	for what: String in _steps:
		var box := _step_box(what)
		_put(_steps[what][0], Rect2(box.position, Vector2(LOW, LOW)), has_steps())
		_put(_steps[what][1], Rect2(box.end - Vector2(LOW, LOW), Vector2(LOW, LOW)), has_steps())
		var now: int = Glass.stop if what == "stop" else Glass.time
		_steps[what][0].disabled = now == 0
		_steps[what][1].disabled = now == (Glass.STOPS if what == "stop" else Glass.TIMES).size() - 1
		for b: Button in _steps[what]:
			b.modulate.a = 0.45 if b.disabled else 1.0
	_hint.visible = not has_steps()
	if _card.visible:
		_lay_note()


func _put(b: Button, box: Rect2, shows: bool) -> void:
	b.visible = shows
	b.position = box.position
	b.size = box.size


func _light(b: Button, on: bool) -> void:
	if b.get_meta("lit", false) != on:
		b.set_meta("lit", on)
		Tray.dress(b, on)


func _step_box(what: String) -> Rect2:
	var at := window()
	var wide := (at.size.x - IN * 2.0) * 0.5
	return Rect2(at.position.x + (0.0 if what == "stop" else wide + IN * 2.0), at.end.y + 8.0, wide, LOW)


## Over the lenses, and never higher than it takes for its words.
func _lay_note() -> void:
	var at := window()
	_card.size = Vector2(at.size.x - IN * 2.0, 0.0)
	_card.position = Vector2(at.position.x + IN, at.end.y - IN * 2.0 - LOW - _card.size.y)


## The words lie at the foot of what is touched.
func _lay(b: Button, middle: Vector2, r: float, word: float) -> void:
	var wide := maxf(r * 2.0, b.get_minimum_size().x)
	b.size = Vector2(wide, r * 2.0 + word * 2.0)
	b.position = middle - Vector2(wide * 0.5, r + word)
	(b.get_theme_stylebox("normal") as StyleBoxEmpty).content_margin_top = r * 2.0 + word


func _draw() -> void:
	var at := window()
	var shade := Color(NIGHT, 0.62)
	draw_rect(Rect2(0, 0, size.x, at.position.y), shade)
	draw_rect(Rect2(0, at.end.y, size.x, size.y - at.end.y), shade)
	draw_rect(Rect2(0, at.position.y, at.position.x, at.size.y), shade)
	draw_rect(Rect2(at.end.x, at.position.y, size.x - at.end.x, at.size.y), shade)
	draw_rect(at.grow(1.5), Color(Cloth.CREAM, 0.9), false, 3.0)
	_draw_corner()
	if _new == null:
		_draw_focus(at)
	if Glass.by_hand:
		_draw_by_hand(at)
	var middle := _middle()
	var down := 0.93 if _take.button_pressed else 1.0
	Glyphs.disc(self, middle, SHUTTER * down)
	draw_arc(middle, SHUTTER * 0.62 * down, 0, TAU, 48, Color(Cloth.CREAM, 0.9), 2.5, true)
	if _new:
		if still or _since < HOLDS:
			draw_texture_rect(_new, at, false)
		else:
			var k := smoothstep(0.0, 1.0, (_since - HOLDS) / FALLS)
			var to := _corner()
			var now := Rect2(at.position.lerp(to.position, k), at.size.lerp(to.size, k))
			draw_rect(now.grow(2.0), Cloth.CREAM)
			draw_texture_rect(_new, now, false)
	if _flash > 0.0:
		draw_rect(at, Color(1.0, 0.98, 0.94, 0.18 * _flash * _flash))  # A soft one: a bright blink is hard on some eyes.


## The newest, with the edge of another behind it, or an empty frame.
func _draw_corner() -> void:
	var to := _corner()
	draw_set_transform(to.get_center(), 0.09)
	draw_rect(Rect2(-CORNER * 0.5, CORNER).grow(2.5), Cloth.CREAM.darkened(0.18))
	draw_set_transform(Vector2.ZERO)
	draw_rect(to.grow(2.5), Cloth.CREAM)
	if last:
		draw_texture_rect(last, to, false)
	else:
		draw_rect(to, Color("a9c4cf"))


## Four corners round what is sharp.
func _draw_focus(at: Rect2) -> void:
	if _marked <= 0.0 or not focus.is_finite() or not at.grow(-20.0).has_point(focus):
		return
	var clear := minf(_marked * 2.0, 1.0)
	var r := 26.0 if still else 26.0 + 14.0 * smoothstep(MARKED - 0.3, MARKED, _marked)
	for way: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var c := focus + way * r
		var line := PackedVector2Array([c - Vector2(way.x * 10.0, 0), c, c - Vector2(0, way.y * 10.0)])
		draw_polyline(line, Color(NIGHT, 0.5 * clear), 4.0, true)
		draw_polyline(line, Color(Cloth.CREAM, clear), 2.0, true)


## What the two stand at, and in the corner of the frame how light that is, in stops, with the length of the lens under it.
func _draw_by_hand(at: Rect2) -> void:
	var font := Paper.font("Nunito", 750)
	if has_steps():
		for what: String in _steps:
			var box := _step_box(what)
			var says: String = "f/" + Glass.STOPS[Glass.stop] if what == "stop" else "1/" + Glass.TIMES[Glass.time]
			var points := mini(Paper.pt(18), 24)
			var wide := font.get_string_size(says, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
			draw_string(font, box.get_center() + Vector2(-wide * 0.5, points * 0.36), says, HORIZONTAL_ALIGNMENT_LEFT, -1, points, Cloth.CREAM)
	if _new:
		return
	var panel := Rect2(at.end.x - IN - 148.0, at.position.y + IN, 148.0, LOW)
	draw_style_box(Paper.box(Color(NIGHT, 0.72), 13), panel)
	var middle := Vector2(panel.get_center().x, panel.position.y + 12.0)
	var step := 19.0
	for i in range(-3, 4):
		var x := middle.x + i * step
		draw_line(Vector2(x, middle.y - (5.0 if i == 0 else 3.0)), Vector2(x, middle.y + (5.0 if i == 0 else 3.0)), Color(Cloth.CREAM, 1.0 if i == 0 else 0.6), 2.0 if i == 0 else 1.5)
	var tip := Vector2(middle.x + off_by * step, middle.y + 3.0)
	draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-5, 8), tip + Vector2(5, 8)]), Cloth.CREAM)
	var says: String = "%d mm" % roundi(length)
	if absf(off_by) >= 0.5:
		says += ", " + (_said.dark if off_by < 0.0 else _said.light)
	var points := mini(Paper.pt(13), 14)
	var wide := minf(font.get_string_size(says, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x, panel.size.x - 8.0)
	draw_string(font, Vector2(middle.x - wide * 0.5, panel.end.y - 7.0), says, HORIZONTAL_ALIGNMENT_LEFT, panel.size.x - 8.0, points, Cloth.CREAM)
