class_name Brew
extends RefCounted
## What is in the teapot, along the top of the tray where tea is blended: the colour of the water, what it is called, what
## opens next, and a place for each thing that fits. A touch on one takes it out again. Drawn by Cloth, as the kinds of
## things are (ui/chips.gd). It knows nothing about tea: the kitchen fills it (play/home/kitchen.gd).

const SIDE := 44.0  ## Of the place for one thing.
const GAP := 8.0

var on := false
var called := ""  ## The name of what is in it.
var next := ""  ## What opens next, in a few words.
var holds := []  ## What is in it: [{picture, dry}].
var room := 1
var color := Color("dfeeee"):  ## What the water is turning into.
	set(to):
		if to != color:
			_ring = 1.0
		color = to
var held := -1
var box := Rect2()
var left := false  ## For a left thumb it lies the other way round.
var edge := 0.0  ## What the button that pulls the tray up takes beside the things in it. The words may go over it.
var _seen := Color("dfeeee")
var _ring := 0.0  ## Something has just gone in or come out.
var _bold := Paper.font("Alegreya", 700)
var _small := Paper.font("Nunito", 750)


## A new pot. Its water is there at once.
func begin() -> void:
	color = Color("dfeeee")
	_seen = color
	_ring = 0.0
	held = -1


func high() -> float:
	return _words() + SIDE + 8.0


## Height of the name and the line under it.
func _words() -> float:
	return 6.0 + 38.0 * Paper.text


func step(dt: float, still: bool) -> void:
	_seen = color if still else _seen.lerp(color, 1.0 - exp(-dt * 5.0))
	_ring = 0.0 if still else move_toward(_ring, 0.0, dt * 1.6)


func _cup() -> float:
	return minf(high() - 10.0, 84.0) * 0.5


## Middle of the row of things in it, which is lower than that of the whole.
func row() -> float:
	return _words() + 2.0 + SIDE * 0.5


func box_of(i: int) -> Rect2:
	return Rect2((box.position.x + edge if left else box.position.x + _cup() * 2.0 + 12.0) + i * (SIDE + GAP), box.position.y + _words() + 2.0, SIDE, SIDE)


## Which of the things in it is under a finger, or -1.
func at(p: Vector2) -> int:
	if on:
		for i in holds.size():
			if box_of(i).grow(GAP * 0.5).has_point(p):
				return i
	return -1


func draw(what: CanvasItem) -> void:
	var r := _cup()
	var middle := Vector2(box.end.x - r if left else box.position.x + r, box.position.y + high() * 0.5)
	what.draw_circle(middle + Vector2(0, 2.5), r, Tray.CLAY, true, -1.0, true)
	what.draw_circle(middle, r, Tray.RIM, true, -1.0, true)
	what.draw_circle(middle, r - 4.0, _seen.darkened(0.24), true, -1.0, true)  # The side of the pot, in the shade of its rim.
	what.draw_circle(middle + Vector2(0, 2.0), r - 6.5, _seen, true, -1.0, true)
	if _ring > 0.0:
		what.draw_arc(middle + Vector2(0, 2.0), (r - 8.0) * (1.0 - _ring * 0.8), 0.0, TAU, 32, Color(1, 1, 1, 0.55 * _ring), 2.0, true)
	what.draw_arc(middle + Vector2(0, 2.0), r - 13.0, PI * 1.08, PI * 1.42, 12, Color(1, 1, 1, 0.5), 2.5, true)
	var x := box.position.x if left else middle.x + r + 12.0
	var wide := box.size.x - r * 2.0 - 12.0
	var points := _fit(_bold, called, 20, wide)
	what.draw_string(_bold, Vector2(x, box.position.y + 20.0 * Paper.text), called, HORIZONTAL_ALIGNMENT_LEFT, wide, points, Tray.RIM)
	if next != "":
		what.draw_string(_small, Vector2(x, box.position.y + 37.0 * Paper.text), next, HORIZONTAL_ALIGNMENT_LEFT, wide, _fit(_small, next, 13, wide), Cloth.SOFT)
	for i in room:
		var one := box_of(i)
		if i >= holds.size():  # There is room for one more.
			for k in 10:
				what.draw_arc(one.get_center(), SIDE * 0.5 - 4.0, k * TAU / 10.0, (k + 0.55) * TAU / 10.0, 5, Color(Tray.RIM, 0.55), 2.0, true)
			continue
		Tray.well(what, one, true, held == i)
		picture(what, holds[i].picture, one.grow(-5.0 if holds[i].dry else -3.0), holds[i].dry)
		var corner := one.position + Vector2(SIDE - 4.0, 4.0)  # A touch takes it out.
		what.draw_circle(corner, 8.5, Tray.RIM, true, -1.0, true)
		for way: Vector2 in [Vector2(1, 1), Vector2(1, -1)]:
			what.draw_line(corner - way * 3.0, corner + way * 3.0, Tray.INK, 2.0, true)


## A picked thing. A dried one hangs head down from a line, as it does on the rack, and has gone brown.
static func picture(what: CanvasItem, of: Texture2D, where: Rect2, dry: bool, faint := 1.0) -> void:
	if of == null:
		return
	if not dry:
		what.draw_texture_rect(of, where, false, Color(1, 1, 1, faint))
		return
	what.draw_texture_rect(of, Rect2(where.position, Vector2(where.size.x, -where.size.y)), false, Color(0.80, 0.60, 0.42, faint))
	var y := where.position.y + where.size.y * 0.07
	var ends := [Vector2(where.position.x + where.size.x * 0.12, y), Vector2(where.end.x - where.size.x * 0.12, y)]
	what.draw_line(ends[0], ends[1], Color(Cloth.THREAD, faint), maxf(2.0, where.size.y * 0.04), true)
	for end: Vector2 in ends:
		what.draw_circle(end, maxf(2.2, where.size.y * 0.045), Color(Cloth.THREAD, faint), true, -1.0, true)


static func _fit(font: Font, words: String, wanted: float, wide: float) -> int:
	var points := Paper.pt(wanted)
	while points > 11 and font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > wide:
		points -= 1
	return points
