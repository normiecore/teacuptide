class_name CameraPage
extends Control
## The screen where a picture is taken. The world is seen through a plain frame, so turning, pinching and sliding work as
## they always do, and what is in the frame is what is kept, with nothing of the screen on it. Everything else is under it, where
## a thumb is: a row with the length of the lens, the aperture, the shutter and Auto; one slider (ui/lens_slider.gd) for whichever
## of the three was touched last; and the button that takes it, with the last picture in the corner, which opens all of them
## (ui/pictures_page.gd). The lens is named at the foot of the frame, and a touch on it shows the player's others.
## Whoever is touched has a note over that, with their name and a fact.

const NIGHT := Color("0d2230")
const SHUTTER := 38.0  ## Radius of the round button.
const HOLDS := 0.28  ## Seconds a picture stays in the frame once it is taken,
const FALLS := 0.42  ## and then takes to go to the corner.
const CORNER := Vector2(50, 60)

const LOW := 44.0  ## How high the buttons in the frame are,
const IN := 8.0  ## and how far from its edge.
const READ := 14.0  ## Seconds a note stays, unless it is put away before that.
const TOLD := 6.0  ## Seconds words stay at the top of the frame.
const ROW := 46.0  ## How high the row under the frame is,
const SLIDES := 54.0  ## and the slider under that.
const SET := Color("ffcf7a")  ## What somebody has set themselves.
const MARKED := 1.6  ## Seconds that the corners round what is sharp are seen.

signal wants(what: String)  ## "take", "all", "back" or "page".
signal picks(lens: String)
signal slid(what: String, to: float)  ## "length", "aperture" or "time".
signal auto(on: bool)
signal turns  ## The camera is to stand in front of the player, or to be in their hands again.

var last: Texture2D:  ## The newest picture, for the corner.
	set(to):
		last = to
		queue_redraw()
var still := false  ## No blink of light, and nothing flies.
var glass := Glass.new()  ## These are told every frame by play/postcards.gd.
var before := false
var can_turn := true
var films := -1.0  ## How much of a day the tripod has, or -1.
var pair := {"aperture": 4.0, "time": 500.0, "off": 0.0}
var length := 50.0
var focus := Vector2.INF
var note := {}  ## Who was touched, as Spotting.about() gives it.
var _said: Dictionary
var _sets := "length"  ## What the slider is for just now.
var _row := {}  ## {length, aperture, time, auto}
var _slider: LensSlider
var _lens: Button
var _turns: Button  ## Puts the player in the picture, and takes them out.
var _others: PanelContainer  ## The player's lenses, to choose from.
var _card: PanelContainer
var _name: Label
var _under: Label
var _fact: Label
var _none: Label  ## Says that there is no picture of it yet.
var _on_top := false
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


func _init(hud: Hud, words: Dictionary, lenses := ["kit"], none_yet := "") -> void:
	_hud = hud
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	_hint = hud._line("", 17)
	_hint.size.x = 320.0  # Or its first words are laid out one letter to a line.
	add_child(_hint)
	_said = words
	for what: String in ["length", "aperture", "time"]:
		_row[what] = _glazed("", func() -> void: _sets = what)
	_row.auto = _glazed(words.auto, func() -> void: auto.emit(not glass.is_auto()))
	_slider = LensSlider.new()
	_slider.slid.connect(func(to: float) -> void: slid.emit(_sets, to))
	add_child(_slider)
	_lens = _glazed("", func() -> void: _others.visible = not _others.visible)
	_lens.disabled = lenses.size() < 2
	_turns = _glazed("", func() -> void: turns.emit())
	_add_others(lenses)
	_add_note(none_yet)
	_take = _button(words.take, "take")
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		_take.add_theme_color_override(state, Color.TRANSPARENT)  # Everybody knows it. The word is for a phone that reads aloud.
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


## Every lens the player has, over its name.
func _add_others(lenses: Array) -> void:
	_others = PanelContainer.new()
	var glaze := Paper.box(Color(Tray.DEEP, 0.96), 16)
	glaze.set_content_margin_all(IN)
	_others.add_theme_stylebox_override("panel", glaze)
	_others.visible = false
	add_child(_others)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	_others.add_child(column)
	for which: String in lenses:
		var b := _hud._answer(Glass.LENSES[which].name, func() -> void:
			_others.visible = false
			_sets = "length" if Glass.LENSES[which].stops.size() > 1 else "aperture"
			picks.emit(which), 17)
		b.custom_minimum_size = Vector2(0, LOW)
		b.set_meta("lens", which)
		Tray.dress(b)
		column.add_child(b)


## The slider is for the length again, as when two fingers have just changed it.
func show_length() -> void:
	_sets = "length"


func _add_note(none_yet: String) -> void:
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
	_none = _hud._line("", 14, Color(Bubble.INK, 0.8))
	for l: Label in [_name, _under, _fact, _none]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		l.remove_theme_color_override("font_shadow_color")
		l.remove_theme_color_override("font_outline_color")
		l.remove_theme_constant_override("outline_size")
		l.mouse_filter = MOUSE_FILTER_IGNORE
		(column if l in [_fact, _none] else names).add_child(l)
	_none.text = none_yet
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
	_none.visible = about.get("new", false)
	_its_page.visible = about.has("id")
	if not _card.visible:
		_on_top = false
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


## Words at the top of the frame, for a while.
func tell(text: String) -> void:
	_hint.text = text
	_told = TOLD


func hush() -> void:
	_told = 0.0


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
	return Rect2((size.x - wide) * 0.5, bottom - tall, wide, tall)


## Room for what lies under the frame.
func _low() -> float:
	return size.y - _hud._safe.y - _row_top() + 8.0


func _row_top() -> float:
	return _middle().y - SHUTTER - 8.0 - SLIDES - 4.0 - ROW


func _line_high() -> float:
	return _take.get_theme_font("font").get_height(_take.get_theme_font_size("font_size"))


func _middle() -> Vector2:
	return Vector2(size.x * 0.5, size.y - _hud._safe.y - _line_high() - 10.0 - SHUTTER)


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
	var at := window()
	_hint.size = Vector2(at.size.x - 32.0, 0.0)
	_hint.position = at.position + Vector2(16, 12)
	_marked = move_toward(_marked, 0.0, dt)
	_told = move_toward(_told, 0.0, dt)
	if _card.visible:
		_reads -= dt
		if _reads <= 0.0:
			close_note()
	_lay_row()
	_hint.modulate.a = minf(_told * 2.0, 1.0)
	queue_redraw()


func _lay_row() -> void:
	var at := window()
	var covered := _new != null or films >= 0.0  # The picture just taken is looked at without buttons over it.
	var from := 12.0
	var wide := (size.x - from * 2.0 - 18.0) / 4.0
	var macro := glass.is_macro()
	_row.length.text = ("%.1f×" % glass.slid) if macro else "%d mm" % roundi(glass.slid if glass.slid > 0.0 else length)
	_row.aperture.text = "f/" + _plain(pair.aperture)
	_row.time.text = "1/" + _plain(pair.time)
	for i in _row.size():
		var what: String = _row.keys()[i]
		var b: Button = _row[what]
		_put(b, Rect2(from + i * (wide + 6.0), _row_top(), wide, ROW), films < 0.0 and (what == "length" or not glass.is_on_tripod()))
		b.add_theme_font_size_override("font_size", mini(Paper.pt(17), 20))
		_light(b, glass.is_auto() if what == "auto" else _sets == what)
	_ink(_row.aperture, SET if glass.aperture > 0.0 else Tray.RIM)
	_ink(_row.time, SET if glass.time > 0.0 else Tray.RIM)
	_ink(_row.auto, Color(Tray.RIM, 1.0 if glass.is_auto() else 0.75))
	_slider.visible = films < 0.0
	if glass.is_on_tripod():  # It looks after the light by itself, all day.
		_sets = "length"
	_slider.position = Vector2(8, _row_top() + ROW + 4.0)
	_slider.size = Vector2(size.x - 16.0, SLIDES)
	match _sets:
		"length":
			var now: float = glass.slid if glass.slid > 0.0 else length
			_slider.show_these(glass.stops(), now, true, func(mm: float) -> String: return _plain(mm) + ("×" if macro else ""))
		"aperture":
			_slider.show_these(glass.apertures(), pair.aperture, false, _plain)
		"time":
			_slider.show_these(Glass.TIMES, pair.time, false, _plain)
	_lens.text = Glass.LENSES[glass.lens].name
	_lens.add_theme_font_size_override("font_size", mini(Paper.pt(16), 21))
	_put(_lens, Rect2(at.position.x + IN, at.end.y - IN - LOW, _lens.get_minimum_size().x + 28.0, LOW), not covered)
	_turns.text = _said.me_out if before else _said.me_in
	_turns.add_theme_font_size_override("font_size", mini(Paper.pt(16), 21))
	var its := _turns.get_minimum_size().x + 28.0
	_put(_turns, Rect2(at.end.x - IN - its, at.end.y - IN - LOW, its, LOW), can_turn and not covered and not glass.is_on_tripod())
	if _others.visible:
		_others.size = Vector2(minf(maxf(_others.get_minimum_size().x + 24.0, 190.0), at.size.x - IN * 2.0), 0.0)
		_others.position = Vector2(_lens.position.x, _lens.position.y - 6.0 - _others.size.y)
		for b: Button in _others.find_children("*", "Button", true, false):
			_light(b, b.get_meta("lens") == glass.lens)
	if _card.visible:
		_lay_note()


static func _plain(number: float) -> String:
	return str(roundi(number)) if is_equal_approx(number, roundf(number)) else "%.1f" % number


func _ink(b: Button, color: Color) -> void:
	if b.get_meta("ink", Color.BLACK) != color:
		b.set_meta("ink", color)
		for state: String in ["font_color", "font_hover_color", "font_focus_color"]:
			b.add_theme_color_override(state, color)


func _put(b: Button, box: Rect2, shows: bool) -> void:
	b.visible = shows
	b.position = box.position
	b.size = box.size


func _light(b: Button, on: bool) -> void:
	if b.get_meta("lit", false) != on:
		b.set_meta("lit", on)
		Tray.dress(b, on)
		b.remove_meta("ink")


## Over the lens, and never higher than it takes for its words. If whoever it is about would lie under it, it goes to the other end
## of the picture, and stays there until they would lie under it again. It never lies on the white button.
func _lay_note() -> void:
	var at := window()
	_card.size = Vector2(at.size.x - IN * 2.0, 0.0)
	var top := at.position.y + IN
	var low := at.end.y - IN * 2.0 - LOW - _card.size.y
	if focus.y > (top if _on_top else low) - 16.0 and focus.y < (top if _on_top else low) + _card.size.y + 16.0:
		_on_top = not _on_top and low > top + _card.size.y
	_card.position = Vector2(at.position.x + IN, top if _on_top else low)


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
		if _told > 0.0:
			draw_style_box(Paper.box(Color(NIGHT, 0.72 * minf(_told * 2.0, 1.0)), 13), Rect2(_hint.position, _hint.size).grow_individual(8, 5, 8, 6))
		elif pair.off != 0.0:
			_draw_light(at)
	var middle := _middle()
	var down := 0.93 if _take.button_pressed else 1.0
	draw_arc(middle, SHUTTER * down - 2.0, 0, TAU, 64, Color.WHITE, 4.0, true)
	if films < 0.0:
		draw_circle(middle, (SHUTTER - 8.0) * down, Color.WHITE, true, -1.0, true)
	else:  # How far the day has got, and a square to stop it.
		draw_arc(middle, SHUTTER - 7.0, -PI * 0.5, -PI * 0.5 + TAU * films, 48, SET, 5.0, true)
		draw_style_box(Paper.box(Color.WHITE, 5), Rect2(middle - Vector2(11, 11), Vector2(22, 22)))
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


## How many stops too dark or too light it will be, in the corner. When it is right there is nothing there.
func _draw_light(at: Rect2) -> void:
	var panel := Rect2(at.end.x - IN - 140.0, at.position.y + IN, 140.0, 30.0)
	draw_style_box(Paper.box(Color(NIGHT, 0.72), 11), panel)
	var middle := Vector2(panel.get_center().x, panel.position.y + 11.0)
	var step := 19.0
	for i in range(-3, 4):
		var x := middle.x + i * step
		var high := 5.0 if i == 0 else 3.0
		draw_line(Vector2(x, middle.y - high), Vector2(x, middle.y + high), Color(Cloth.CREAM, 1.0 if i == 0 else 0.6), 2.0 if i == 0 else 1.5)
	var tip := Vector2(middle.x + pair.off * step, middle.y + 4.0)
	draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-5, 8), tip + Vector2(5, 8)]), SET)
