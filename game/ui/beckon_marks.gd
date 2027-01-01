class_name BeckonMarks
extends Control
## The small bubbles over whoever has something new to say: three dots, or a teacup for whoever the story is about now. See
## play/beckon.gd.

const MIDDLE := Vector2(0, -24)  ## From where the tail ends to the middle of the bubble.
const SIZE := Vector2(40, 26)
const PAUSE := 3.6  ## Seconds from one ripple of the dots to the next.

var still := false
var dark := 0.0
var _at := []  ## [where on the screen, whether it is a teacup]
var _there := 0.0
var _time := 0.0
var _clear := false
var _rippled := false
var _drawn := []  ## What it looked like when it was last drawn.


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_FULL_RECT)


func show_at(at: Array, dt: float) -> void:
	_time += dt
	if not at.is_empty():
		_at = at
	_there = move_toward(_there, float(not at.is_empty()), dt * 4.0)
	modulate.a = _there
	if _there <= 0.0 and _clear:
		return
	_clear = _there <= 0.0
	var ripples := not still and fposmod(_time, PAUSE) < 0.8  # One dot after another, and then a rest.
	if _clear or ripples or _rippled or [_at, dark, still] != _drawn:
		_rippled = ripples
		_drawn = [_at.duplicate(), dark, still]
		queue_redraw()


func _draw() -> void:
	if _there <= 0.0:
		return
	var paper := Bubble.PAPER.lerp(Bubble.NIGHT_PAPER, dark)
	for each: Array in _at:  # All of them from one picture, so that they cost one drawing however many there are.
		var at: Vector2 = each[0]
		Glyphs.put(self, "beckon:rim", at + MIDDLE)
		Glyphs.put(self, "beckon:paper", at + MIDDLE, 1.0, paper)
		if each[1]:
			Glyphs.put(self, "beckon:cup", at + MIDDLE)
			continue
		for i in 3:
			var t := fposmod(_time, PAUSE) - i * 0.14
			var up := 3.5 * sin(t / 0.42 * PI) if t > 0.0 and t < 0.42 and not still else 0.0
			Glyphs.put(self, "beckon:dot", at + MIDDLE + Vector2((i - 1) * 9.5, -up), 1.0, Bubble.INK)
