class_name ScarfSide
extends Control
## Beside the knitting: the whole piece, a garment in its own shape (ui/garment_shape.gd) or the scarf in small, from its first row at the bottom up to the length it is to have, with the
## rows still to come pale and in the wool that is on the needles now, small patterns and all. Under it stands how much is
## left. Across from the way out are Undo, a row at a time, and Redo for as long as there is anything to put back.
## play/pastimes/knitting.gd gives it what it shows, and asks it what a touch is on.

const WIDE := 26.0  ## Of the scarf,
const GARMENT := 84.0  ## and of anything else, which is as high as it is wide.
const ROW := 1.9  ## Height of a row, where they all fit at that.
const EDGE := 6.0  ## Glaze round it.
const ROUND := 50.0
const OPEN_END := 14  ## Rows shown to come on a scarf with no end.
const PALE := 0.55

var undo_on := false
var redo_on := false
var pressed := ""
var top := 60.0
var low := Vector2.ZERO  ## The middle of the way out. Undo is across from it.
var number := ""  ## How many rows, what of, and how long that takes.
var says := ""
var time := ""
var tags := []  ## How many rows each ball has left: [where, how many, whether it is in use].
static var _folded := {}  ## Pictures of scarves by their stripes, a few of them.
var _shape := ""  ## The pattern of a garment, or "" for a scarf.
var _yarn: ImageTexture
var _made := 0
var _all := 1
var _bold := Paper.font("Alegreya", 700)
var _small := Paper.font("Nunito", 750)


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_FULL_RECT)
	texture_filter = TEXTURE_FILTER_LINEAR


## What is knitted of it, and what it will be if they go on with this wool.
func show_piece(piece: Dictionary, wool: String) -> void:
	_made = Scarves.rows(piece)
	_shape = piece.get("what", "")
	_all = maxi(_made, Scarves.goal(piece)) if Scarves.goal(piece) > 0 else _made + OPEN_END
	var image := picture(piece.get("runs", []), _made, _all, mini(_all, 512), wool) if _shape == "" else GarmentShape.picture(_shape, piece.get("runs", []), _made, _all, 168, wool)
	if _yarn and Vector2i(_yarn.get_size()) == image.get_size():
		_yarn.update(image)
	else:
		_yarn = ImageTexture.create_from_image(image)
	queue_redraw()


## A scarf laid out flat, a point for each stitch, the youngest row at the top. Rows that aren't there yet are pale.
static func picture(runs: Array, made: int, all: int, tall: int, wool := "") -> Image:
	var image := Image.create_empty(KnittingModels.ACROSS, tall, false, Image.FORMAT_RGBA8)
	var run := 0
	var end := int(runs[0][1]) if not runs.is_empty() else 0
	for y in tall:
		var row := mini(all - 1, y * all / tall)
		while run < runs.size() - 1 and row >= end:
			run += 1
			end += int(runs[run][1])
		var there := row < made
		var of: String = runs[run][0] if there else wool
		for i in KnittingModels.ACROSS:
			var c := KnittingModels.colour(KnittingModels.at_stitch(row, i, of))
			image.set_pixel(i, tall - 1 - y, c.darkened(0.10 if row % 2 else 0.0) if there else Color(c.lerp(Tray.RIM, 0.35), PALE))
	return image


## The same folded up, for the tray: one length beside the other, with threads at both ends.
static func folded(piece: Dictionary) -> ImageTexture:
	var key := str(piece.get("runs", []))
	if not _folded.has(key):
		if _folded.size() >= 30:
			_folded.erase(_folded.keys()[0])
		_folded[key] = _fold(piece)
	return _folded[key]


static func _fold(piece: Dictionary) -> ImageTexture:
	const SIDE := 148
	const FROM := 16
	var made := Scarves.rows(piece)
	var lanes := clampi(ceili(made / 60.0), 1, 4)
	var wide := 2 * KnittingModels.ACROSS + 6
	var out := Image.create_empty(SIDE, SIDE, false, Image.FORMAT_RGBA8)
	var each := ceili(made / float(lanes))
	var long := clampi(each * 2, 12, SIDE - FROM * 2)
	var flat := picture(piece.get("runs", []), made, made, made)
	var left := (SIDE - lanes * wide - (lanes - 1) * 3) / 2
	for lane in lanes:
		var rows_ := mini(each, made - lane * each)
		if rows_ <= 0:
			continue
		var part := flat.get_region(Rect2i(0, made - lane * each - rows_, KnittingModels.ACROSS, rows_))
		part.resize(wide, maxi(4, long * rows_ / each), Image.INTERPOLATE_NEAREST)
		if lane % 2:
			part.flip_y()
		var x := left + lane * (wide + 3)
		var high := part.get_height()
		var y := SIDE - FROM - high if lane % 2 == 0 else FROM + (SIDE - FROM * 2 - long)
		out.blit_rect(part, Rect2i(Vector2i.ZERO, part.get_size()), Vector2i(x, y))
		var ends := [y + high] if lane == 0 else []
		if lane == lanes - 1:
			ends.append(y - 9 if lane % 2 == 0 else y + high)
		for at: int in ends:
			for i in 6:
				out.fill_rect(Rect2i(x + 1 + i * (wide - 4) / 5, at, 2, 9), part.get_pixel(clampi(i * wide / 6, 0, wide - 1), high - 1 if at > y else 0))
	return ImageTexture.create_from_image(out)


# --- Where things are -------------------------------------------------------------------------------------------------


func strip() -> Rect2:
	if _shape != "":
		return Rect2(12.0, top + EDGE, GARMENT, GARMENT)
	var room := low.y - top - 330.0  ## Down to where the basket begins on the smallest phone.
	return Rect2(18.0, top + EDGE, WIDE, clampf(_all * ROW, 40.0, clampf(room, 120.0, 330.0)))


## With the words under it, all of it one thing to touch.
func plate() -> Rect2:
	var s := strip()
	return Rect2(6.0, s.position.y - EDGE, maxf(66.0, s.size.x + 12.0), s.size.y + EDGE * 2.0 + 50.0 * maxf(1.0, Paper.text))


func undo_at() -> Vector2:
	return Vector2(size.x - low.x, low.y)


func redo_at() -> Vector2:
	return undo_at() - Vector2(0, ROUND + 32.0 * maxf(1.0, Paper.text))


## "undo", "redo", "whole" or "".
func at(p: Vector2) -> String:
	if undo_on and undo_at().distance_to(p) < ROUND * 0.5 + 9.0:
		return "undo"
	if redo_on and redo_at().distance_to(p) < ROUND * 0.5 + 9.0:
		return "redo"
	return "whole" if plate().grow(4.0).has_point(p) else ""


# --- Drawing ----------------------------------------------------------------------------------------------------------


func _draw() -> void:
	if _yarn:
		var s := strip()
		var frame := s.grow(EDGE)
		draw_style_box(Tray._plain(Color(0.02, 0.06, 0.10, 0.28), 13), frame.grow_individual(1, -1, 1, 3))
		draw_style_box(Tray._plain(Tray.RIM, 12), frame.grow(1.5))
		draw_style_box(Tray._plain(Glyphs.GLAZE.darkened(0.42) if pressed != "whole" else Glyphs.GLAZE.darkened(0.2), 11), frame)
		draw_texture_rect(_yarn, s, false)
		var done := float(_made) / _all
		if _shape != "":
			var reach: Array = GarmentShape.REACH.get(_shape, GarmentShape.REACH.knit_jumper)
			done = lerpf(reach[0], reach[1], done)
		var y := s.end.y - s.size.y * done  # A needle where they are now.
		if _made < _all:
			draw_line(Vector2(s.position.x - 5.0, y), Vector2(s.end.x + 5.0, y), Color("8a5a3c"), 4.0, true)
			draw_line(Vector2(s.position.x - 5.0, y - 0.5), Vector2(s.end.x + 5.0, y - 0.5), Color("e8c48c"), 2.4, true)
			draw_circle(Vector2(s.end.x + 5.0, y), 3.6, Color("d9694a"), true, -1.0, true)
		var line := frame.end.y + 4.0
		for one: Array in [[_bold, number, 20], [_small, says, 13], [_small, time, 13]]:
			if one[1] == "":
				continue
			var points := Paper.pt(one[2])
			while points > 11 and (one[0] as Font).get_string_size(one[1], HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > maxf(74.0, s.size.x + 10.0):
				points -= 1
			line += points * 0.92
			_word(one[0], one[1], points, Vector2(s.get_center().x, line))
			line += points * 0.22
	for tag: Array in tags:
		_word(_bold, str(tag[1]), Paper.pt(17 if tag[2] else 14), tag[0])
	if undo_on:
		_round("undo", undo_at(), true)
	if redo_on:
		_round("redo", redo_at(), false)


func _word(font: Font, words: String, points: int, middle: Vector2) -> void:
	var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
	var from := Vector2(maxf(5.0, middle.x - wide * 0.5), middle.y)
	draw_string_outline(font, from, words, HORIZONTAL_ALIGNMENT_LEFT, -1, points, 7, Color(Hud.NIGHT, 0.85))
	draw_string(font, from, words, HORIZONTAL_ALIGNMENT_LEFT, -1, points, Tray.RIM)


## Stitches in a row, and the thread drawn out of the last one, so that it doesn't look like the way out.
func _round(what: String, c: Vector2, back: bool) -> void:
	var r := ROUND * 0.5 * (0.93 if pressed == what else 1.0)
	draw_circle(c + Vector2(0, 2), r + 1.0, Color(0.02, 0.06, 0.10, 0.28), true, -1.0, true)
	draw_circle(c, r, Tray.RIM, true, -1.0, true)
	draw_circle(c, r - 2.5, Glyphs.GLAZE.darkened(0.16 if pressed != what else 0.0), true, -1.0, true)
	var way := -1.0 if back else 1.0
	for i in 3:
		var x := c.x + (i - 1) * 10.0
		var ink := Color(Tray.RIM, 0.45 if (i == 2) == back and i != 1 else 1.0)
		draw_polyline([Vector2(x - 4.0, c.y - 10.5), Vector2(x, c.y - 3.0), Vector2(x + 4.0, c.y - 10.5)], ink, 3.2, true)
	draw_line(c + Vector2(-way * 11.0, 8.0), c + Vector2(way * 9.0, 8.0), Tray.RIM, 3.0, true)
	draw_colored_polygon(PackedVector2Array([c + Vector2(way * 14.5, 8.0), c + Vector2(way * 6.5, 2.0), c + Vector2(way * 6.5, 14.0)]), Tray.RIM)
	_word(_bold, words_of(what), Paper.pt(15), Vector2(c.x, c.y + ROUND * 0.5 + Paper.pt(15) * 1.05))


var words := {}


func words_of(what: String) -> String:
	return words.get(what, "")
