class_name PostcardPage
extends Control
## The screen where a card is made from a picture (play/postcards.gd). Under it are the edges and, in words, what to do.

const SWATCH := 36.0
const SHARP := 3.0

signal wants(what: String)  ## "send" or "back".
signal words_touched
signal border_chosen(id: String)
signal picture_touched
signal turned(by: float)  ## A finger drawn across a picture of a crab.

var card := Postcard.new()
var _hud: Hud
var _borders: Array
var _dots := Control.new()
var _row := HBoxContainer.new()
var _hint: Label
var _words := Button.new()
var _handle := Control.new()
var _shown := 0.0
var _swatches := {}
var _corners := SubViewport.new()


func _init(hud: Hud, borders: Array, turns: bool) -> void:
	_hud = hud
	_borders = borders
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	add_child(card)
	_handle.mouse_filter = MOUSE_FILTER_STOP if turns else MOUSE_FILTER_IGNORE
	_handle.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventScreenDrag:
			turned.emit(e.relative.x)
		elif e is InputEventScreenTouch and not e.pressed and not turns:
			picture_touched.emit())
	card.add_child(_handle)
	_handle.position = Postcard.WINDOW.position
	_handle.size = Postcard.WINDOW.size
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		_words.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_words.focus_mode = FOCUS_NONE
	_words.position = Vector2(0, Postcard.WINDOW.end.y)
	_words.size = Vector2(Postcard.CARD.x, Postcard.CARD.y - Postcard.WINDOW.end.y)
	_words.pressed.connect(func() -> void: words_touched.emit())
	card.add_child(_words)
	_dots.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_dots)
	_draw_corners()
	for id: String in borders:
		_dots.add_child(_swatch(id))
	_hint = hud._line("", 17)
	_hint.size.x = 320.0  # Or its first words are laid out one letter to a line.
	add_child(_hint)
	_row.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_row)
	for a: Array in [["Back", "back"], ["Send or save", "send"]]:
		var b := hud._answer(a[0], func() -> void: wants.emit(a[1]), roundi(20.0 * minf(1.0, 1.12 / Paper.text)))
		Tray.dress(b, a[1] == "send")
		_row.add_child(b)


## The corner of every border, drawn once into one picture. Drawn afresh for each frame they were a thousand small pieces.
func _draw_corners() -> void:
	_corners.size = Vector2i(_borders.size(), 1) * int(SWATCH * SHARP)
	_corners.size_2d_override = Vector2i(_borders.size(), 1) * int(SWATCH)
	_corners.size_2d_override_stretch = true
	_corners.disable_3d = true
	_corners.msaa_2d = Viewport.MSAA_4X
	_corners.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_corners)
	for i in _borders.size():
		var cut := ColorRect.new()
		cut.color = Color("a9c4cf")
		cut.clip_contents = true
		cut.position.x = i * SWATCH
		cut.size = Vector2.ONE * SWATCH
		_corners.add_child(cut)
		var piece := Postcard.new()
		piece.border = _borders[i]
		cut.add_child(piece)


## A corner of the real border, to touch.
func _swatch(id: String) -> Control:
	var b := Button.new()
	b.name = id
	b.focus_mode = FOCUS_NONE
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var inside := TextureRect.new()
	inside.mouse_filter = MOUSE_FILTER_IGNORE
	inside.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	inside.size = Vector2.ONE * SWATCH
	var part := AtlasTexture.new()
	part.atlas = _corners.get_texture()
	part.region = Rect2(_borders.find(id) * SWATCH * SHARP, 0, SWATCH * SHARP, SWATCH * SHARP)
	inside.texture = part
	b.add_child(inside)
	b.pressed.connect(func() -> void: border_chosen.emit(id))
	_swatches[id] = [b, inside]
	return b


func tell(text: String) -> void:
	_hint.text = text


## Whether a touch on the picture does something.
func answers_touch(does: bool) -> void:
	_handle.mouse_filter = MOUSE_FILTER_STOP if does else MOUSE_FILTER_IGNORE


func _place() -> Rect2:
	var top := _hud._safe.x + 74.0
	var bottom := size.y - _hud._safe.y - 162.0 - (30.0 if Paper.text > 1.1 else 0.0)
	var tall := minf(bottom - top, (size.x - 40.0) * Postcard.CARD.y / Postcard.CARD.x)
	var wide := tall * Postcard.CARD.x / Postcard.CARD.y
	return Rect2((size.x - wide) * 0.5, top + (bottom - top - tall) * 0.5, wide, tall)


func _process(dt: float) -> void:
	_shown = move_toward(_shown, 1.0, dt * 4.0)
	modulate.a = _shown
	var at := _place()
	var s := at.size.x / Postcard.CARD.x
	card.pivot_offset = Postcard.CARD * 0.5
	card.position = at.get_center() - Postcard.CARD * 0.5
	card.scale = Vector2.ONE * s
	var each := minf(48.0, (size.x - 24.0) / _borders.size())
	var more := maxf(0.0, _hint.get_line_count() * _hint.get_line_height() - 30.0)
	_dots.position = Vector2((size.x - each * _borders.size()) * 0.5, size.y - _hud._safe.y - 156.0 - more)
	for i in _borders.size():
		var pair: Array = _swatches[_borders[i]]
		pair[0].position = Vector2(i * each, 0)
		pair[0].size = Vector2(each, 48)
		pair[1].position = Vector2(each * 0.5 - 18.0, 4.0 if _borders[i] == card.border else 8.0)
	_dots.queue_redraw()
	_hint.position = Vector2(24, size.y - _hud._safe.y - 102.0 - more)
	_hint.size = Vector2(size.x - 48.0, 30.0 + more)
	_row.position = Vector2(14, size.y - _hud._safe.y - 60.0)
	_row.size = Vector2(size.x - 28.0, 50)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), CrabBook.PAGE)
