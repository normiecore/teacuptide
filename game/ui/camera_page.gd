class_name CameraPage
extends Control
## The screen where a picture is taken. The world is seen through a plain frame, so turning, pinching and sliding work as
## they always do, and what is in the frame is what is kept, with nothing of the screen on it. Under it are the button that
## takes it and, in the corner, the last one, which opens all of them (ui/pictures_page.gd).

const NIGHT := Color("0d2230")
const SHUTTER := 38.0  ## Radius of the round button.
const HOLDS := 0.28  ## Seconds a picture stays in the frame once it is taken,
const FALLS := 0.42  ## and then takes to go to the corner.
const CORNER := Vector2(50, 60)

signal wants(what: String)  ## "take", "all" or "back".

var last: Texture2D:  ## The newest picture, for the corner.
	set(to):
		last = to
		queue_redraw()
var still := false  ## No blink of light, and nothing flies.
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


func tell(text: String) -> void:
	_hint.text = text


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
	queue_redraw()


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
