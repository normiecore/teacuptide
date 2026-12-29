class_name Postcard
extends Control
## A card, drawn in its own units. What lies on it is a design of the player's (core/card_design.gd): the paper, words,
## stickers and what a finger drew. Nothing else is on it, not even the game's name.

const CARD := CardDesign.SIZE
const WINDOW := Rect2(22, 22, 316, 380)  ## Where the picture goes on a card with an edge. The camera's frame has its shape.
const RING := 14.0  ## How wide the pattern round the edge is.
const GAP := 6.0  ## Between then and now.
const STRIP := 0.36  ## Where the strip begins that each of them shows, down the picture.
const THEN_NOW := ["Then", "Now"]
const TILTED := Rect2(48, 40, 264, 317)  ## On brown paper, before it is turned.
const TILT := -0.045
const LETTER := 27.0  ## Points of the player's words at size 1.
const ACROSS := 326.0  ## How wide they get before they take another line.
const SIDE := {"sticker": 92.0, "shape": 62.0}
## Card, pattern and second pattern colours round the edge, then the paper inside it and the ink on that.
const BORDERS := {
	"plain": ["f3e6c8", "c9a86a", "c9a86a", "fdf6e6", "1d3a52"],
	"waves": ["33549a", "f4ead2", "8fb0d8", "fdf6e6", "25407a"],
	"rope": ["2f6f78", "e7c98c", "b98f52", "fdf6e6", "1f4a55"],
	"shells": ["f2b8a0", "fdf6e6", "d9694a", "fdf6e6", "7a3b30"],
	"stars": ["16244a", "ffd98a", "8fa3d8", "1d2d57", "fff4dc"],
	"ferns": ["2c5b3c", "9cc46a", "5f9d4c", "f8f5e2", "234a31"],
	"ice": ["bfe0e8", "ffffff", "7fb4c8", "f7fbfb", "2f5f78"],
}

static var _fonts := {}

var design := CardDesign.fresh("plain", ""):
	set(to):
		design = to
		queue_redraw()
var picture: Texture2D:
	set(to):
		picture = to
		queue_redraw()
var before: Texture2D:  ## The same view as it was long ago, for a design that shows both, then over now.
	set(to):
		before = to
		queue_redraw()
var backdrop := false  ## Paints a calm shore behind a picture that is see-through round its edges.
var stickers: Stickers  ## Who has their pictures.
var _bold := Paper.font("Alegreya", 700)
var _on := Transform2D()  ## What is being drawn now is turned like this.
var _middle := Vector2.ZERO  ## Of that, in its own measure.


func _init() -> void:
	size = CARD
	custom_minimum_size = CARD
	mouse_filter = MOUSE_FILTER_IGNORE


func _draw() -> void:
	var border: String = design.paper
	match border:
		"instant":
			draw_rect(Rect2(Vector2.ZERO, CARD), Color("fbf9f2"))
			_photo(WINDOW)
			draw_rect(WINDOW.grow(0.5), Color(0.24, 0.20, 0.16, 0.16), false, 1.0)
		"full":
			_photo(Rect2(Vector2.ZERO, CARD))
			for i in 8:  # A little darker along the foot, so that pale words can be read there.
				draw_rect(Rect2(0, CARD.y - 12.0 * (i + 1), CARD.x, 12.0 * (i + 1)), Color(0.04, 0.10, 0.15, 0.045))
		"kraft":
			_kraft()
		_:
			var c: Array = BORDERS[border].map(func(hex: String) -> Color: return Color(hex))
			_photo(WINDOW)
			# Card, then paper, each as four strips round the window.
			_frame(Rect2(Vector2.ZERO, CARD), WINDOW, c[0])
			_frame(Rect2(Vector2.ONE * RING, CARD - Vector2.ONE * RING * 2.0), WINDOW, c[3])
			_pattern(border, c)
			draw_rect(Rect2(Vector2.ONE * RING, CARD - Vector2.ONE * RING * 2.0), Color(c[2], 0.7), false, 1.0)
			draw_rect(WINDOW.grow(0.5), Color(c[4], 0.55), false, 1.0)
	for item: Dictionary in design.items:
		_item(item)
	draw_set_transform_matrix(Transform2D())


# --- The picture --------------------------------------------------------------------------------------------------


## The picture, or then and now, filling `hole`. What doesn't fit is cut off on both sides alike.
func _photo(hole: Rect2) -> void:
	if backdrop:
		_shore(hole)
	if picture == null:
		return
	if before and design.then:
		_two(hole)
		return
	draw_texture_rect_region(picture, hole, _cut(picture.get_size(), hole.size))


static func _cut(whole: Vector2, to: Vector2) -> Rect2:
	var seen := to * minf(whole.x / to.x, whole.y / to.y)
	return Rect2((whole - seen) * 0.5, seen)


## Both cut to the same broad strip, a little below the middle, where the ground is.
func _two(hole: Rect2) -> void:
	var high := (hole.size.y - GAP) * 0.5
	var tops := [hole.position.y, hole.position.y + high + GAP]
	var paper := Color("fdf6e6")
	for i in 2:
		var from: Texture2D = [before, picture][i]
		var whole := from.get_size()
		var at := Rect2(hole.position.x, tops[i], hole.size.x, high)
		var tall := minf(whole.x * high / hole.size.x, whole.y * (1.0 - STRIP))
		draw_texture_rect_region(from, at, Rect2(0, whole.y * STRIP, whole.x, tall))
		var said: String = THEN_NOW[i]
		var wide := _bold.get_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 18.0
		draw_rect(Rect2(at.position.x, at.position.y, wide, 22.0), paper)
		draw_string(_bold, Vector2(at.position.x + 9.0, at.position.y + 15.5), said, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("1d3a52"))
	draw_rect(Rect2(hole.position.x, hole.position.y + high, hole.size.x, GAP), paper)


func _frame(outer: Rect2, hole: Rect2, color: Color) -> void:
	draw_rect(Rect2(outer.position, Vector2(outer.size.x, hole.position.y - outer.position.y)), color)
	draw_rect(Rect2(outer.position.x, hole.end.y, outer.size.x, outer.end.y - hole.end.y), color)
	draw_rect(Rect2(outer.position.x, hole.position.y, hole.position.x - outer.position.x, hole.size.y), color)
	draw_rect(Rect2(hole.end.x, hole.position.y, outer.end.x - hole.end.x, hole.size.y), color)


## Brown wrapping paper with its fibres, and the picture stuck on a little crooked with two bits of tape.
func _kraft() -> void:
	draw_rect(Rect2(Vector2.ZERO, CARD), Color("c69c6d"))
	for i in 260:  # Always in the same places.
		var at := Vector2(_some(i, 12.99), _some(i, 78.23)) * CARD
		var way := Vector2.from_angle(_some(i, 39.4) * TAU) * (2.0 + 5.0 * _some(i, 4.7))
		draw_line(at, at + way, Color("8f6238", 0.20) if i % 3 else Color("eacda3", 0.34), 0.7, true)
	var middle := TILTED.get_center()
	_turn(Transform2D(TILT, middle) * Transform2D(0.0, -middle))
	for i in 4:
		draw_rect(TILTED.grow(9.0 + i).grow_side(SIDE_BOTTOM, 1.5), Color(0.22, 0.13, 0.06, 0.07))
	draw_rect(TILTED.grow(8.0), Color("fffaf0"))
	_photo(TILTED)
	_turn(Transform2D())
	for corner: Array in [[Vector2(62, 45), -0.72], [Vector2(290, 30), 0.62]]:
		_turn(Transform2D(corner[1], corner[0]))
		_tape(Color("e4b04f"), 74.0)
	_turn(Transform2D())


static func _some(i: int, by: float) -> float:
	return fposmod(sin(i * by) * 437.5, 1.0)


func _turn(to: Transform2D) -> void:
	_on = to
	draw_set_transform_matrix(to)


## Sky, a strip of sea and sand, with a soft shadow where somebody stands.
func _shore(w: Rect2) -> void:
	var sea := w.position.y + w.size.y * 0.42
	var sand := w.position.y + w.size.y * 0.56
	_blend(Rect2(w.position, Vector2(w.size.x, sea - w.position.y)), Color("a9c4cf"), Color("f3e3c8"))
	_blend(Rect2(w.position.x, sea, w.size.x, sand - sea), Color("4a70ae"), Color("7fa9c4"))
	_blend(Rect2(w.position.x, sand, w.size.x, w.end.y - sand), Color("efdcb2"), Color("dcbf8a"))
	for line: Array in [[0.445, 0.10, 0.30], [0.462, 0.52, 0.86], [0.492, 0.28, 0.58], [0.512, 0.04, 0.22], [0.522, 0.66, 0.97]]:
		var from := w.position + w.size * Vector2(line[1], line[0])
		draw_line(from, Vector2(w.position.x + w.size.x * line[2], from.y), Color("f4ead2", 0.55), 1.6, true)
	var foam := PackedVector2Array()
	for i in 33:
		foam.append(Vector2(w.position.x + w.size.x * i / 32.0, sand + 2.6 * sin(i * 0.62) + 1.2 * sin(i * 1.7)))
	draw_polyline(foam, Color("fdf6e6"), 4.0, true)
	for i in 46:  # Specks in the glaze, always in the same places.
		var at := Vector2(fposmod(sin(i * 12.99) * 437.5, 1.0), 0.60 + 0.38 * fposmod(sin(i * 78.23) * 437.5, 1.0))
		draw_circle(w.position + w.size * at, 0.8 + 0.5 * fposmod(i * 0.77, 1.0), Color(0.45, 0.30, 0.18, 0.38), true, -1.0, true)
	for i in 6:
		draw_set_transform_matrix(_on * Transform2D(0.0, Vector2(1.0, 0.27), 0.0, Vector2(w.get_center().x, w.position.y + w.size.y * 0.765)))
		draw_circle(Vector2.ZERO, 112.0 - i * 13.0, Color(0.30, 0.20, 0.14, 0.055), true, -1.0, true)
	draw_set_transform_matrix(_on)


func _blend(at: Rect2, top: Color, bottom: Color) -> void:
	draw_polygon([at.position, Vector2(at.end.x, at.position.y), at.end, Vector2(at.position.x, at.end.y)], [top, top, bottom, bottom])


# --- What lies on it ----------------------------------------------------------------------------------------------


func _item(item: Dictionary) -> void:
	if item.k == "line":
		draw_set_transform_matrix(Transform2D())
		draw_stroke(self, CardDesign.points_of(item), float(item.wide), Color(str(item.ink)))
		return
	if not CardDesign.is_thing(item):
		return
	var s := float(item.size)
	_turn(Transform2D(float(item.turn), CardDesign.at_of(item)))
	match item.k:
		"words":
			var room := box_of(item)
			var font := hand(item.hand)
			var points := maxi(6, roundi(LETTER * s))
			var from := Vector2(-room.x * 0.5, -room.y * 0.5 + font.get_ascent(points))
			var color := Color(str(item.ink))
			if not item.has("auto"):  # A faint edge, so that they can be read on a picture.
				draw_multiline_string_outline(font, from, item.text, HORIZONTAL_ALIGNMENT_CENTER, room.x, points, -1, ceili(points * 0.14), Color("10263a", 0.30) if color.get_luminance() > 0.55 else Color("fffaf0", 0.42))
			draw_multiline_string(font, from, item.text, HORIZONTAL_ALIGNMENT_CENTER, room.x, points, -1, color)
		"sticker":
			var on: Texture2D = stickers.large(item.id) if stickers else null
			if on:
				var box := Rect2(-Vector2.ONE * SIDE.sticker * 0.5 * s, Vector2.ONE * SIDE.sticker * s)
				draw_texture_rect(on, Rect2(box.position + Vector2(0.8, 2.0) * s, box.size), false, Color(0.08, 0.06, 0.04, 0.24))
				draw_texture_rect(on, box, false)
		"shape":
			draw_set_transform_matrix(_on * Transform2D(0.0, Vector2.ONE * s, 0.0, Vector2.ZERO))
			draw_shape(self, item.id, Color(str(item.ink)))
	_turn(Transform2D())


## How much room something takes, before it is turned.
static func box_of(item: Dictionary) -> Vector2:
	var s := float(item.size)
	match item.k:
		"words":
			var font := hand(item.hand)
			var points := maxi(6, roundi(LETTER * s))
			var wide := minf(font.get_multiline_string_size(item.text, HORIZONTAL_ALIGNMENT_CENTER, -1, points).x + 2.0, ACROSS * maxf(1.0, s))
			return Vector2(wide, font.get_multiline_string_size(item.text, HORIZONTAL_ALIGNMENT_CENTER, wide, points).y)
		"shape":
			return Vector2(86, 26) * s if item.id == "tape" else Vector2.ONE * SIDE.shape * s
	return Vector2.ONE * SIDE.sticker * s


static func hand(id: String) -> Font:
	if not _fonts.has(id):
		_fonts[id] = Paper.font(CardDesign.HANDS.get(id, "Caveat"), 700)
	return _fonts[id]


## What a finger drew, with round ends and corners.
static func draw_stroke(on: CanvasItem, points: PackedVector2Array, wide: float, color: Color) -> void:
	if points.is_empty():
		return
	on.draw_circle(points[0], wide * 0.5, color, true, -1.0, true)
	if points.size() < 2:
		return
	var soft := _softened(points)
	on.draw_polyline(soft, color, wide, true)
	on.draw_circle(points[-1], wide * 0.5, color, true, -1.0, true)
	if wide > 3.0:
		for i in range(1, points.size() - 1):
			if absf((points[i] - points[i - 1]).angle_to(points[i + 1] - points[i])) > 0.5:
				on.draw_circle(points[i], wide * 0.5, color)


## A curve through the points that were kept, and straight where the corner is sharp.
static func _softened(points: PackedVector2Array) -> PackedVector2Array:
	if points.size() < 3:
		return points
	var out := PackedVector2Array([points[0]])
	for i in points.size() - 1:
		var a := points[maxi(0, i - 1)]
		var b := points[i]
		var c := points[i + 1]
		var d := points[mini(points.size() - 1, i + 2)]
		var many := clampi(ceili(b.distance_to(c) / 5.0), 1, 8)
		var from := Vector2.ZERO if absf((b - a).angle_to(c - b)) > 1.3 else (c - a) * 0.5
		var to := Vector2.ZERO if absf((c - b).angle_to(d - c)) > 1.3 else (d - b) * 0.5
		var most := b.distance_to(c)
		from = from.limit_length(most)
		to = to.limit_length(most)
		for n in many:
			var t := (n + 1.0) / many
			out.append(b.bezier_interpolate(b + from / 3.0, c - to / 3.0, c, t))
	return out


## Cut out of paper, about its middle, at size 1. The tray draws the same ones.
static func draw_shape(on: CanvasItem, id: String, color: Color) -> void:
	if id == "tape":
		_draw_tape(on, color, 86.0)
		return
	var all := _outlines(id)
	for under: bool in [true, false]:
		for each: PackedVector2Array in all:
			var points := PackedVector2Array()
			for p in each:
				points.append(p + (Vector2(0.6, 1.6) if under else Vector2.ZERO))
			on.draw_colored_polygon(points, Color(0.08, 0.06, 0.04, 0.22) if under else color)
			if not under:
				points.append(points[0])
				on.draw_polyline(points, color.lightened(0.16), 1.0, true)
	if id == "shell":
		for a: float in [-0.55, -0.18, 0.18, 0.55]:
			on.draw_line(Vector2(0, 17), Vector2(sin(a) * 25.0, 4.0 - cos(a) * 21.0), Color(color.darkened(0.22), 0.8), 1.6, true)
	elif id == "leaf":
		on.draw_line(Vector2(-19, 19), Vector2(17, -17), Color(color.darkened(0.22), 0.8), 1.6, true)


static func _outlines(id: String) -> Array:
	var p := PackedVector2Array()
	match id:
		"heart":
			for i in 36:
				var a := i * TAU / 36.0
				p.append(Vector2(16.0 * pow(sin(a), 3.0), -(13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a))) * 1.62)
		"star":
			for i in 10:
				p.append(Vector2.from_angle(-PI * 0.5 + i * PI / 5.0) * (28.0 if i % 2 == 0 else 13.0))
		"sun":
			for i in 24:
				p.append(Vector2.from_angle(i * TAU / 24.0) * (28.0 if i % 2 == 0 else 20.0))
		"moon":
			for i in 21:
				p.append(Vector2.from_angle(lerpf(0.75, TAU - 0.75, i / 20.0)) * 26.0)
			var tip := Vector2.from_angle(0.75) * 26.0
			var middle := Vector2(17.0, 0)
			var from := (Vector2(tip.x, -tip.y) - middle).angle()
			for i in range(1, 14):
				p.append(middle + Vector2.from_angle(from - i / 14.0 * (TAU - 2.0 * absf(from))) .normalized() * middle.distance_to(tip))
		"shell":
			p.append(Vector2(-6, 24))
			for i in 19:
				var a := lerpf(-PI * 0.98, -PI * 0.02, i / 18.0)
				p.append(Vector2(cos(a), sin(a)) * (27.0 if i % 2 == 0 else 24.5) + Vector2(0, 4))
			p.append(Vector2(6, 24))
		"leaf":
			for i in 13:
				p.append(Vector2(lerpf(-25, 25, i / 12.0), -14.0 * sin(i / 12.0 * PI)).rotated(-PI * 0.25))
			for i in range(1, 12):
				p.append(Vector2(lerpf(25, -25, i / 12.0), 14.0 * sin(i / 12.0 * PI)).rotated(-PI * 0.25))
		"wave":
			var out := []
			for y: float in [-9.0, 9.0]:
				var one := PackedVector2Array()
				for i in 25:
					one.append(Vector2(lerpf(-29, 29, i / 24.0), y - 3.5 + 4.5 * sin(i / 24.0 * TAU * 2.0)))
				for i in 25:
					one.append(Vector2(lerpf(29, -29, i / 24.0), y + 3.5 + 4.5 * sin((24 - i) / 24.0 * TAU * 2.0)))
				out.append(one)
			return out
	return [p]


func _tape(color: Color, long: float) -> void:
	_draw_tape(self, color, long)


## A strip of paper tape with paler stripes across it, torn at both ends.
static func _draw_tape(on: CanvasItem, color: Color, long: float) -> void:
	var half := Vector2(long * 0.5, 12.0)
	var edge := PackedVector2Array()
	for i in 7:
		edge.append(Vector2(half.x - (2.4 if i % 2 else 0.0), lerpf(-half.y, half.y, i / 6.0)))
	for i in 7:
		edge.append(Vector2(-half.x + (2.4 if i % 2 else 0.0), lerpf(half.y, -half.y, i / 6.0)))
	on.draw_colored_polygon(edge, Color(color, 0.92))
	var x := -half.x + 7.0
	while x < half.x - 12.0:
		on.draw_colored_polygon([Vector2(x + 4.0, -half.y), Vector2(x + 9.0, -half.y), Vector2(x + 5.0, half.y), Vector2(x, half.y)], Color(1, 0.98, 0.92, 0.34))
		x += 13.0


# --- Patterns ---------------------------------------------------------------------------------------------------------


## Goes round the edge with even steps, turning so that "up" is always outwards, with something in each corner.
func _pattern(border: String, c: Array) -> void:
	if border == "plain":
		draw_rect(Rect2(Vector2.ONE * 6.0, CARD - Vector2.ONE * 12.0), c[1], false, 1.6)
		return
	var step: float = {"waves": 14.0, "rope": 11.0, "shells": 19.0, "stars": 22.0, "ferns": 13.0, "ice": 13.0}[border]
	var mid := RING * 0.5
	var corners := [Vector2(mid, mid), Vector2(CARD.x - mid, mid), CARD - Vector2(mid, mid), Vector2(mid, CARD.y - mid)]
	for side in 4:
		var from: Vector2 = corners[side]
		var to: Vector2 = corners[(side + 1) % 4]
		var long := from.distance_to(to)
		var count := roundi(long / step)
		for i in range(0 if border in ["waves", "rope"] else 1, count):
			var k := (i + (0.5 if border in ["waves", "rope"] else 0.0)) / count
			draw_set_transform(from.lerp(to, k), side * PI * 0.5)
			_motif(border, i, long / count, c)
		draw_set_transform(from, side * PI * 0.5 - PI * 0.25)
		_corner(border, c)
	draw_set_transform(Vector2.ZERO)


func _motif(border: String, i: int, wide: float, c: Array) -> void:
	match border:
		"waves":
			for ring: Array in [[wide * 0.5, c[1], 1.3], [wide * 0.29, c[2], 1.3]]:
				draw_arc(Vector2(0, 5.0), ring[0], PI, TAU, 14, ring[1], ring[2], true)
		"rope":
			draw_line(Vector2(-wide * 0.5, 3.0), Vector2(wide * 0.5, -3.0), c[2], 6.5, true)
			draw_line(Vector2(-wide * 0.42, 2.0), Vector2(wide * 0.42, -3.4), c[1], 4.0, true)
		"shells":
			if i % 2:
				draw_circle(Vector2.ZERO, 1.7, c[1], true, -1.0, true)
			else:
				_shell(c[1], c[2], 5.2)
		"stars":
			if i % 3 == 1:
				_star(3.9, c[1])
			else:
				draw_circle(Vector2(0, 2.2 if i % 2 else -2.2), 1.1, c[2], true, -1.0, true)
		"ferns":
			draw_line(Vector2(-wide * 0.5, 0), Vector2(wide * 0.5, 0), c[2], 1.2, true)
			for s: float in [-1.0, 1.0]:
				_leaf(Vector2(-3.0, 0), Vector2(4.0, s * 5.2), c[1] if i % 2 else c[2])
		"ice":
			var up := -1.0 if i % 2 else 1.0
			draw_colored_polygon([Vector2(-wide * 0.46, 5.0 * up), Vector2(0, -5.2 * up), Vector2(0, 5.0 * up)], Color(c[1], 0.95))
			draw_colored_polygon([Vector2(0, 5.0 * up), Vector2(0, -5.2 * up), Vector2(wide * 0.46, 5.0 * up)], Color(c[2], 0.75))


func _corner(border: String, c: Array) -> void:
	match border:
		"waves", "rope", "ice":
			draw_circle(Vector2.ZERO, 6.6, c[0], true, -1.0, true)
			draw_circle(Vector2.ZERO, 4.6, c[1], true, -1.0, true)
			draw_circle(Vector2.ZERO, 2.3, c[2], true, -1.0, true)
		"shells":
			_shell(c[1], c[2], 6.4)
		"stars":  # A new moon.
			draw_circle(Vector2.ZERO, 5.4, c[1], true, -1.0, true)
			draw_circle(Vector2(2.6, -1.4), 4.6, c[0], true, -1.0, true)
		"ferns":
			for a: float in [-0.9, 0.0, 0.9]:
				_leaf(Vector2.ZERO, Vector2(0, -7.0).rotated(a), c[1])
			draw_circle(Vector2.ZERO, 1.8, c[2], true, -1.0, true)


func _shell(body: Color, line: Color, r: float) -> void:
	var fan := PackedVector2Array([Vector2(0, r * 0.8)])
	for i in 9:
		var a := lerpf(-PI * 0.95, -PI * 0.05, i / 8.0)
		fan.append(Vector2(cos(a), sin(a)) * r * (1.0 if i % 2 == 0 else 0.92))
	draw_colored_polygon(fan, body)
	for i: float in [-0.55, 0.0, 0.55]:
		draw_line(Vector2(0, r * 0.6), Vector2(sin(i), -cos(i)) * r * 0.8, Color(line, 0.8), 0.8, true)


func _star(r: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 10:
		points.append(Vector2.from_angle(-PI * 0.5 + i * PI / 5.0) * (r if i % 2 == 0 else r * 0.45))
	draw_colored_polygon(points, color)


func _leaf(from: Vector2, to: Vector2, color: Color) -> void:
	var across := (to - from).orthogonal() * 0.24
	draw_colored_polygon([from, from.lerp(to, 0.35) + across, from.lerp(to, 0.7) + across * 0.8, to, from.lerp(to, 0.7) - across * 0.8, from.lerp(to, 0.35) - across], color)
