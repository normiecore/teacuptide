class_name Chips
extends RefCounted
## A row of names to choose one from, such as the kinds of things in a satchel. It is drawn on whatever it lies on, and
## slides when the names don't fit. Everything is measured from the corner of what it is drawn on.

const HIGH := 34.0  ## Of one as it is seen. The whole height of the row can be touched.
const GAP := 6.0
const PAD := 11.0
const BLOOM := 21.0  ## Room for the flower on one that is something to do.
const DOING := Color("a8446a")

var all := []  ## [{id, name}], dim for one that can't be had yet, and doing for one that is something to do and not a kind of thing.
var on := ""  ## The id of the one that is chosen.
var box := Rect2()  ## Where the row lies.
var slide := 0.0
var held := -1
var _font := Paper.font("Alegreya", 700)


static func high() -> float:
	return maxf(44.0, 20.0 + 24.0 * Paper.text)


func points() -> int:
	return Paper.pt(16)


func _wide(i: int) -> float:
	return maxf(44.0, _font.get_string_size(all[i].name, HORIZONTAL_ALIGNMENT_LEFT, -1, points()).x + PAD * 2.0) + (BLOOM if all[i].get("doing", false) else 0.0)


func box_of(i: int) -> Rect2:
	var x := box.position.x - slide
	for before in i:
		x += _wide(before) + GAP
	var tall := maxf(HIGH, points() + 14.0)
	return Rect2(x, box.get_center().y - tall * 0.5, _wide(i), tall)


func widest() -> float:
	return maxf(0.0, box_of(all.size() - 1).end.x + slide - box.end.x) if not all.is_empty() else 0.0


## The one under a finger, or -1.
func at(p: Vector2) -> int:
	if not box.has_point(p):
		return -1
	for i in all.size():
		var one := box_of(i)
		if p.x >= one.position.x - GAP * 0.5 and p.x < one.end.x + GAP * 0.5:
			return i
	return -1


func by(points_: float) -> void:
	slide = clampf(slide + points_, 0.0, widest())


## Slides so that the chosen one can be seen, with a little of those beside it.
func show() -> void:
	var i := all.find_custom(func(c: Dictionary) -> bool: return c.id == on)
	if i < 0:
		slide = 0.0
		return
	var one := box_of(i)
	if one.position.x < box.position.x + 30.0:
		slide += one.position.x - box.position.x - 30.0
	elif one.end.x > box.end.x - 30.0:
		slide += one.end.x - box.end.x + 30.0
	slide = clampf(slide, 0.0, widest())


static func _bloom(what: CanvasItem, at: Vector2, clear: float) -> void:
	for i in 5:
		what.draw_circle(at + Vector2.from_angle(i * TAU / 5.0 - PI * 0.5) * 5.0, 3.9, Color(Tray.RIM, clear), true, -1.0, true)
	what.draw_circle(at, 3.0, Color(DOING, clear), true, -1.0, true)


## `top` is where the rim of the tray is, for the glaze over the ends of the row. What it is drawn on has to clip.
func draw(what: CanvasItem, top := 0.0) -> void:
	slide = clampf(slide, 0.0, widest())
	for i in all.size():
		var one := box_of(i)
		if one.end.x < box.position.x or one.position.x > box.end.x:
			continue
		var dim: bool = all[i].get("dim", false)
		Tray.well(what, one, all[i].id == on, held == i, 0.45 if dim else 1.0)
		var words := one
		if all[i].get("doing", false):
			what.draw_style_box(Tray._plain(Color(DOING, 0.45 if dim else 1.0), 11), one.grow(-2.0))
			_bloom(what, Vector2(one.position.x + PAD + 6.0, one.get_center().y), 0.6 if dim else 1.0)
			words = one.grow_individual(-BLOOM, 0, 0, 0)
		what.draw_string(_font, Vector2(words.position.x, one.get_center().y + points() * 0.33), all[i].name, HORIZONTAL_ALIGNMENT_CENTER, words.size.x, points(), Color(Tray.RIM, 0.62) if dim else Tray.RIM)
	var a := Tray.at(box.position.y, top)
	var b := Tray.at(box.end.y, top)
	for side: Array in [[slide > 1.0, box.position.x, 24.0], [slide < widest() - 1.0, box.end.x, -24.0]]:
		if side[0]:
			what.draw_polygon([Vector2(side[1], box.position.y), Vector2(side[1] + side[2], box.position.y), Vector2(side[1] + side[2], box.end.y), Vector2(side[1], box.end.y)], [a, Color(a, 0), Color(b, 0), b])
