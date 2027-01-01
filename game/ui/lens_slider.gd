class_name LensSlider
extends Control
## The one slider under the camera's frame (ui/camera_page.gd). It has a stop for everything worth stopping at, with its number
## under it. A touch on a stop goes there. A length can be anything between as well, and holds for a moment at each stop on the way.

const SIDE := 24.0  ## From its ends to the first and the last stop.
const RAIL := 20.0  ## How far down the line runs.
const KNOB := 15.0
const HOLDS := 0.022  ## How near a stop it is held there, as a part of the whole,
const JUMPS := 0.08  ## and how near a touch counts as one on the stop.
const ROUND := 96  ## Dots across the picture of a dot.

static var _round: Texture2D

signal slid(to: float)

var stops: Array = []
var at := 0.0
var between := false  ## It may also stand between two stops.
var says := Callable()  ## The word under each.
var _down := false


func _init() -> void:
	focus_mode = FOCUS_NONE


func show_these(these: Array, now: float, any: bool, words: Callable) -> void:
	stops = these
	at = now
	between = any
	says = words
	queue_redraw()


## Where something stands along it, 0 to 1.
func part_of(value: float) -> float:
	if stops.size() < 2:
		return 0.5
	if between:
		return clampf(log(value / stops[0]) / log(stops[-1] / stops[0]), 0.0, 1.0)
	return float(stops.find(value)) / (stops.size() - 1)


func place_of(value: float) -> Vector2:
	return Vector2(SIDE + (size.x - SIDE * 2.0) * part_of(value), RAIL)


func _gui_input(event: InputEvent) -> void:
	if stops.size() < 2:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_down = event.pressed
		if _down:
			_go(event.position.x, JUMPS)
		accept_event()
	elif event is InputEventMouseMotion and _down:
		_go(event.position.x, HOLDS)
		accept_event()


func _go(x: float, holds: float) -> void:
	var part := clampf((x - SIDE) / (size.x - SIDE * 2.0), 0.0, 1.0)
	var to: float = stops[roundi(part * (stops.size() - 1))]
	if between:
		to = stops[0] * pow(stops[-1] / stops[0], part)
		for stop: float in stops:
			if absf(part_of(stop) - part) < holds:
				to = stop
	if to != at:
		at = to
		slid.emit(to)
		queue_redraw()


func _draw() -> void:
	var font := Paper.font("Nunito", 750)
	var points := mini(Paper.pt(14), 17)
	if stops.size() < 2:
		return
	draw_rect(Rect2(SIDE, RAIL - 2.0, size.x - SIDE * 2.0, 4.0), Color(Cloth.CREAM, 0.4))
	for stop: float in stops:
		_dot(place_of(stop), 5.5, Cloth.CREAM)
	var knob := place_of(at)
	_dot(knob + Vector2(0, 1.5), KNOB + 1.0, Color(0, 0, 0, 0.3))
	_dot(knob, KNOB, Cloth.CREAM)
	_dot(knob, KNOB - 3.0, Tray.LIT)
	var free := -INF  # Where the last number ended. One that would touch it is left out.
	for stop: float in stops:
		var word: String = says.call(stop)
		var wide := font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
		var from := clampf(place_of(stop).x - wide * 0.5, 0.0, size.x - wide)
		if from > free + 7.0:
			draw_string(font, Vector2(from, RAIL + 20.0 + points * 0.8), word, HORIZONTAL_ALIGNMENT_LEFT, -1, points, Cloth.CREAM if is_equal_approx(stop, at) else Color(Cloth.CREAM, 0.82))
			free = from + wide


## Dots that share one picture are drawn in one go. As circles each would be two draws, and with a wide lens the world needs them.
func _dot(middle: Vector2, r: float, color: Color) -> void:
	if _round == null:
		var image := Image.create_empty(ROUND, ROUND, false, Image.FORMAT_RGBA8)
		for y in ROUND:
			for x in ROUND:
				image.set_pixel(x, y, Color(1, 1, 1, clampf(ROUND * 0.5 - Vector2(x + 0.5, y + 0.5).distance_to(Vector2.ONE * ROUND * 0.5), 0.0, 1.0)))
		image.generate_mipmaps()
		_round = ImageTexture.create_from_image(image)
	draw_texture_rect(_round, Rect2(middle - Vector2(r, r), Vector2(r, r) * 2.0), false, color)
