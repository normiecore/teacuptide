class_name InkPage
extends Control
## A corner of a map, with two small chairs on it in pencil. A finger drawn along the lines goes over them in ink. Nothing can go
## wrong: what lies beside the lines leaves no mark, and the pen may be put down and taken up again. The last little bit inks
## itself. play/story/beside_1.gd opens it.

signal finished
signal put_down

const PAPER := Color("f6ecd6")
const PENCIL := Color("a89f92")
const INK := Color("27324a")
const SEA := Color("9db9b6")
const NEAR := 24.0  ## Points from a line at which the pen still finds it.
const ENOUGH := 0.94
const DRIES := 1.3  ## Seconds it is looked at once it is done.
## One chair from the side: its two crossed legs, the cloth, and its foot. From 0 to 1 across and down.
const CHAIR := [
	[Vector2(0.10, 0.02), Vector2(0.86, 0.98)],
	[Vector2(0.84, 0.50), Vector2(0.20, 0.98)],
	[Vector2(0.10, 0.02), Vector2(0.20, 0.36), Vector2(0.38, 0.60), Vector2(0.60, 0.64), Vector2(0.84, 0.50)],
]

var inked := 0.0  ## How much of it has been gone over, from 0 to 1.
var help := ""
var out := ""  ## What the button says that puts the pen down.
var _lines := []  ## Each a list of points, from 0 to 1 on the sheet.
var _done := []  ## Whether each of those points is in ink.
var _pen := Vector2.INF
var _dry := -1.0
var _safe := Vector2.ZERO
var _font := Paper.font("Alegreya", 700)


func _init(words: String, leaves: String, safe: Vector2) -> void:
	help = words
	out = leaves
	_safe = safe
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	for left: bool in [true, false]:
		var box := Rect2(0.13 if left else 0.53, 0.36, 0.34, 0.34)
		for stroke: Array in CHAIR:
			var points := PackedVector2Array()
			for i in stroke.size() - 1:
				for k in 12:
					var p: Vector2 = (stroke[i] as Vector2).lerp(stroke[i + 1], k / 12.0)
					points.append(box.position + Vector2(p.x if left else 1.0 - p.x, p.y) * box.size)
			var last: Vector2 = stroke[-1]
			points.append(box.position + Vector2(last.x if left else 1.0 - last.x, last.y) * box.size)
			_lines.append(points)
			var none := []
			none.resize(points.size())
			none.fill(false)
			_done.append(none)


func sheet() -> Rect2:
	var wide := minf(size.x - 28.0, 460.0)
	var high := minf(wide * 0.92, size.y * 0.5)
	return Rect2((size.x - wide) * 0.5, size.y - _safe.y - 84.0 * maxf(1.0, Paper.text) - high, wide, high)


func way_out() -> Rect2:
	var high := 48.0 * maxf(1.0, Paper.text)
	var wide := minf(size.x - 28.0, 240.0 * maxf(1.0, Paper.text))
	return Rect2((size.x - wide) * 0.5, size.y - _safe.y - 14.0 - high, wide, high)


## Every point of the drawing on the screen, for a finger that goes along it.
func points() -> Array:
	var s := sheet()
	return _lines.map(func(line: PackedVector2Array) -> Array: return Array(line).map(func(p: Vector2) -> Vector2: return s.position + p * s.size))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and way_out().has_point(event.position) and _dry < 0.0:
			put_down.emit()
		elif event.pressed:
			_goes(event.position, event.position)
		else:
			_pen = Vector2.INF
			queue_redraw()
	elif event is InputEventScreenDrag:
		_goes(_pen if _pen != Vector2.INF else event.position, event.position)
	accept_event()


func _goes(from: Vector2, to: Vector2) -> void:
	_pen = to
	if _dry < 0.0:
		var s := sheet()
		var all := 0
		var dark := 0
		for l in _lines.size():
			for i: int in _lines[l].size():
				var p: Vector2 = s.position + _lines[l][i] * s.size
				if not _done[l][i] and Geometry2D.get_closest_point_to_segment(p, from, to).distance_to(p) < NEAR:
					_done[l][i] = true
				all += 1
				dark += int(_done[l][i])
		inked = float(dark) / all
		if inked >= ENOUGH:
			inked = 1.0
			for line: Array in _done:
				line.fill(true)
			_dry = 0.0
	queue_redraw()


func _process(dt: float) -> void:
	if _dry >= 0.0 and _dry < DRIES:
		_dry += dt
		if _dry >= DRIES:
			finished.emit()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.09, 0.12, 0.16, 0.45))
	var s := sheet()
	draw_rect(Rect2(s.position + Vector2(3, 5), s.size), Color(0, 0, 0, 0.25))
	draw_rect(s, PAPER)
	var coast := PackedVector2Array()
	for i in 25:
		var k := i / 24.0
		coast.append(s.position + Vector2(k, 0.80 + 0.035 * sin(k * 9.0) + 0.02 * sin(k * 23.0)) * s.size)
	draw_polyline(coast, PENCIL, 2.0, true)
	for i in 5:  # Sea.
		var at := s.position + Vector2(0.12 + i * 0.19, 0.90 + 0.02 * (i % 2)) * s.size
		draw_arc(at, 7.0, PI * 1.1, PI * 1.9, 8, SEA, 2.0, true)
	draw_dashed_line(s.position + Vector2(0.0, 0.10) * s.size, s.position + Vector2(0.48, 0.30) * s.size, PENCIL, 1.5, 7.0)
	draw_dashed_line(s.position + Vector2(1.0, 0.14) * s.size, s.position + Vector2(0.52, 0.30) * s.size, PENCIL, 1.5, 7.0)
	for l: int in [2, 5]:  # The cloth, in a little paint, so that they are deck chairs at a glance.
		for i: int in _lines[l].size() - 1:
			var band := PackedVector2Array()
			for p: Vector2 in [_lines[l][i], _lines[l][i + 1], _lines[l][i + 1] + Vector2(0, 0.055), _lines[l][i] + Vector2(0, 0.055)]:
				band.append(s.position + p * s.size)
			draw_colored_polygon(band, Color("d98a6a", 0.75) if i % 8 < 4 else Color("f3dfc0"))
	for l in _lines.size():
		for i: int in _lines[l].size() - 1:
			var a: Vector2 = s.position + _lines[l][i] * s.size
			var b: Vector2 = s.position + _lines[l][i + 1] * s.size
			var dark: bool = _done[l][i] and _done[l][i + 1]
			draw_line(a, b, INK if dark else PENCIL, 5.0 if dark else 2.0, true)
			if dark:
				draw_circle(a, 2.5, INK, true, -1.0, true)
				draw_circle(b, 2.5, INK, true, -1.0, true)
	if _pen != Vector2.INF and s.grow(30.0).has_point(_pen):  # The pen leans away from the finger, so the line can be seen.
		draw_line(_pen + Vector2(9, -17), _pen + Vector2(42, -78), INK, 9.0, true)
		draw_line(_pen + Vector2(9, -17), _pen + Vector2(12, -22), Color("e2bc62"), 10.0, true)
		draw_colored_polygon(PackedVector2Array([_pen, _pen + Vector2(5, -18), _pen + Vector2(13, -14)]), Color("8b8f99"))
	var points_ := Paper.pt(18)
	draw_multiline_string(_font, s.position + Vector2(16, 14 + points_), help, HORIZONTAL_ALIGNMENT_CENTER, s.size.x - 32.0, points_, 2, INK)
	if _dry < 0.0:
		var b := way_out()
		Tray.well(self, b)
		draw_string(_font, Vector2(b.position.x, b.get_center().y + points_ * 0.35), out, HORIZONTAL_ALIGNMENT_CENTER, b.size.x, points_, Tray.RIM)
