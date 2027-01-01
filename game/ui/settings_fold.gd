class_name SettingsFold
extends VBoxContainer
## Settings, on the tray. The light comes first, because it is the one people come back for, then what can be switched, and
## behind "More" the pages. The world stays in view, so a change of light is seen at once.
## The buttons for the light and the switches only take touches. The cloth draws all their signs, and then all their words,
## which costs a few drawings in place of a hundred.

const WIDE := 440.0  ## On an iPad. A phone gives it all of its width.
const HIGH := 62.0  ## One switch.
const GAP := 6.0

var out := 0.0
var still := false
var _wants := 0.0
var _chosen := ""
var _touched := {}  ## How far a time of day is pressed in.
var _lights: Array[Button] = []
var _rows: Array[Button] = []
var _wide: Array[Button] = []  ## Those with a row of their own under the switches.
var _foot: Button  ## One across the whole width, under everything else.
var _pair := GridContainer.new()
var _grid := GridContainer.new()
var _caption := Label.new()
var _bold := Paper.font("Alegreya", 700)
var _small := Paper.font("Nunito", 750)


func _init() -> void:
	add_theme_constant_override("separation", int(GAP))
	mouse_filter = MOUSE_FILTER_STOP  # A touch between two rows must not close it.
	_grid.mouse_filter = MOUSE_FILTER_IGNORE
	_grid.columns = 4 if Paper.text < 1.2 else 3
	_grid.add_theme_constant_override("h_separation", int(GAP))
	_grid.add_theme_constant_override("v_separation", int(GAP))
	_pair.mouse_filter = MOUSE_FILTER_IGNORE
	_pair.add_theme_constant_override("h_separation", int(GAP))
	_pair.add_theme_constant_override("v_separation", int(GAP))


## A list of things to go to, one under the other, each with a line under its name. The one that is `lit` is on, or where the
## player is now. The name may be one the player typed, so it is kept apart from the answer.
func add_row(what: String, name_: String, answer: String, lit: bool, action: Callable) -> void:
	add_wide(what, "%s: %s" % [name_, answer], action)
	_wide[-1].set_meta("name", name_)
	_wide[-1].set_meta("lit", lit)
	_pair.columns = 1


## Takes touches and says what it is to tests and to whatever reads the screen aloud, but is never drawn itself.
func _bare(says: String, high: float, action: Callable) -> Button:
	var b := Button.new()
	b.text = says
	b.clip_text = true
	b.focus_mode = FOCUS_NONE
	b.custom_minimum_size = Vector2(0, high)
	b.size_flags_horizontal = SIZE_EXPAND_FILL
	b.modulate.a = 0.0
	b.pressed.connect(action)
	b.button_down.connect(queue_redraw)
	b.button_up.connect(queue_redraw)
	return b


## The four times of day, side by side. `choose` is given one of SkyDial.LIGHTS.
func add_lights(choose: Callable, caption: Label) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	for light: String in SkyDial.LIGHTS:
		var b := _bare(light, SkyDial.SIZE + 2.0, func() -> void:
			_touched[light] = 1.0
			choose.call(light))
		_lights.append(b)
		row.add_child(b)
	add_child(row)
	_caption = caption
	add_child(caption)


func show_light(light: String, says: String, wants := 0.0) -> void:
	_chosen = light
	_wants = wants
	_caption.text = says
	queue_redraw()


## One switch. `says` is such as "Sound: on", and is drawn as a sign with its name and the answer under it. Without an
## answer it leads somewhere. Eight of them fill two rows.
func add_switch(what: String, says: String, action: Callable) -> void:
	var b := _bare(says, HIGH + 32.0 * (Paper.text - 1.0), action)
	b.set_meta("sign", what)
	_rows.append(b)
	if _grid.get_parent() == null:
		add_child(_grid)
	_grid.add_child(b)


## A wider one under the switches, for what people look for by name. `says` is as for a switch. Two lie side by side, or
## under each other when the words are large.
func add_wide(what: String, says: String, action: Callable) -> void:
	var b := _bare(says, maxf(46.0, 50.0 + 34.0 * (Paper.text - 1.0)), action)
	b.set_meta("sign", what)
	_wide.append(b)
	if _pair.get_parent() == null:
		add_child(_pair)
	_pair.add_child(b)
	_pair.columns = mini(_wide.size(), 2 if Paper.text < 1.2 else 1)


## One across the whole tray, with its sign and its words in the middle.
func add_foot(what: String, says: String, action: Callable) -> void:
	_foot = _bare(says, maxf(46.0, 50.0 + 34.0 * (Paper.text - 1.0)), action)
	_foot.set_meta("sign", what)
	add_child(_foot)


func _process(dt: float) -> void:
	var was := out
	out = 1.0 if still else move_toward(out, 1.0, dt * 4.5)
	for light: String in _touched.keys():
		_touched[light] -= dt * 3.5
		if _touched[light] <= 0.0:
			_touched.erase(light)
		queue_redraw()
	if _wants > 0.0 or out != was or get_meta("high", 0.0) != size.y:
		set_meta("high", size.y)
		queue_redraw()


static func is_off(b: Button) -> bool:
	if b.has_meta("lit"):
		return not b.get_meta("lit")
	return b.text.get_slice(": ", 1) in ["off", "less"] or ": " not in b.text


## The hollows first, then the signs and then the words, so that each lot is drawn in one go.
func _draw() -> void:
	for b in _lights:
		var at := b.position + (b.get_parent() as Control).position + b.size * 0.5
		var scale := 0.96 - 0.14 * sin(_touched.get(b.text, 0.0) * PI) + 0.07 * _wants * (0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006))
		Glyphs.put(self, b.text, at, scale)
		if b.text == _chosen:
			Glyphs.put(self, "chosen", at, scale)
	for b in _rows:
		Tray.well(self, Rect2(_grid.position + b.position, b.size), not is_off(b), b.is_pressed())
	for b in _wide:
		Tray.well(self, Rect2(_pair.position + b.position, b.size), not is_off(b), b.is_pressed())
	if _foot:
		Tray.well(self, Rect2(_foot.position, _foot.size), false, _foot.is_pressed())
		var wide := _bold.get_string_size(_foot.text, HORIZONTAL_ALIGNMENT_LEFT, -1, Paper.pt(17))
		var from := _foot.position + Vector2((_foot.size.x - wide.x - 30.0) * 0.5, _foot.size.y * 0.5)
		Glyphs.mark(self, _foot.get_meta("sign"), from + Vector2(10, 0), 10.0, Cloth.CREAM, Tray.WELL)
		draw_string(_bold, from + Vector2(30, 5.5 * Paper.text), _foot.text, HORIZONTAL_ALIGNMENT_LEFT, -1, Paper.pt(17), Cloth.CREAM)
	for b in _rows:
		var off := is_off(b)
		Glyphs.mark(self, b.get_meta("sign"), _grid.position + b.position + Vector2(b.size.x * 0.5, 16.0 if ": " in b.text else 21.0), 9.0, Cloth.SOFT if off and ": " in b.text else Cloth.CREAM, Tray.WELL if off else Tray.LIT)
	for b in _wide:
		Glyphs.mark(self, b.get_meta("sign"), _pair.position + b.position + Vector2(24, b.size.y * 0.5), 11.0, Cloth.SOFT if is_off(b) and ": " in b.text and not b.has_meta("lit") else Cloth.CREAM, Tray.WELL if is_off(b) else Tray.LIT)
	for b in _rows:
		var name := b.text.get_slice(": ", 0)
		var points := Paper.pt(15)
		while points > 11 and _bold.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > b.size.x - 8.0:
			points -= 1
		var from := _grid.position + b.position + Vector2(0, 27.0 + 13.0 * Paper.text + (5.0 if ": " not in b.text else 0.0))
		draw_string(_bold, from, name, HORIZONTAL_ALIGNMENT_CENTER, b.size.x, points, Cloth.CREAM)
		if ": " in b.text:
			draw_string(_small, from + Vector2(0, 14.0 * Paper.text), b.text.get_slice(": ", 1), HORIZONTAL_ALIGNMENT_CENTER, b.size.x, Paper.pt(12), Cloth.SOFT if is_off(b) else Cloth.CREAM)
	for b in _wide:
		var name: String = b.get_meta("name", b.text.get_slice(": ", 0))
		var answer := b.text.trim_prefix(name).trim_prefix(": ")
		var from := _pair.position + b.position + Vector2(46, b.size.y * 0.5 + (-3.0 if answer else 5.0 * Paper.text))
		_put(_bold, from, name, b.size.x - 52.0, 15, Cloth.CREAM)
		if answer:
			_put(_small, from + Vector2(0, 16.0 * Paper.text), answer, b.size.x - 52.0, 12, Cloth.SOFT if is_off(b) else Cloth.CREAM)


## One line from the left, made smaller if it wouldn't fit.
func _put(font: Font, at: Vector2, says: String, room: float, size_there: int, ink: Color) -> void:
	var points := Paper.pt(size_there)
	while points > 10 and font.get_string_size(says, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > room:
		points -= 1
	draw_string(font, at, says, HORIZONTAL_ALIGNMENT_LEFT, room, points, ink)
