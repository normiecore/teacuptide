class_name Tray
extends RefCounted
## What everything that can be chosen from lies on: one glazed tray that comes up from the bottom of the screen, under a
## thumb. It has the glaze, the cream rim and the clay foot of the round buttons (ui/glyphs.gd). The satchel, the guide's
## ideas, Settings, the Build button's choices, questions and cards all use it, so that they look and close alike:
## a touch on the world above, a pull downwards, or the button over the right corner.
##
## What somebody says is never on a tray. The tray should leave about two thirds of the screen to the world.

const TOP := Color("2b6570")  ## The glaze where it catches the light, along the rim.
const DEEP := Color("1b454f")  ## And where it has run together further down.
const WELL := Color("173b45")  ## A hollow in the glaze, for something that can be touched.
const LIT := Color("32727b")  ## A hollow that is chosen or switched on: the glaze of the round buttons, dark enough for small words (5 to 1).
const RIM := Color("fff4dc")
const CLAY := Color("b98a5c")
const INK := Color("1d3a52")
const LACKS := Color("ffcba0")  ## What there is not enough of. It is underlined as well, or says so in words.
const CORNER := 24
const RUNS := 90.0  ## How far down the glaze goes from TOP to DEEP.
const PAD := 14.0  ## From the sides of the screen to what lies on the tray.
const LIP := 12.0  ## From the rim to the first thing on it.
const CLOSER := 22.0  ## Half as wide as the button that closes it.
const PULLED := 52.0  ## Points a finger goes down before the tray goes with it.

static var left := false  ## The button that closes it is over the left corner, for a left thumb.
static var _boxes := {}


## The colour of the glaze this far down from the rim.
static func glaze(down: float) -> Color:
	return TOP.lerp(DEEP, smoothstep(0.0, RUNS, down))


## The tray from `box.position.y` downwards. Its foot is off the screen. One that has to be answered can't be pulled down,
## and has nothing to pull it by.
static func lay(on: CanvasItem, box: Rect2, pulls := true) -> void:
	for i in 4:
		on.draw_style_box(_plain(Color(0.02, 0.06, 0.10, 0.07), CORNER + 4 + i * 3), box.grow_individual(4, 3.0 + i * 3.0, 4, 20))
	on.draw_style_box(_plain(CLAY, CORNER + 3), box.grow_individual(2, 1.0, 2, 20))
	on.draw_style_box(_plain(RIM, CORNER + 2), box.grow_individual(1, 0, 1, 20))
	on.draw_style_box(_plain(TOP, CORNER), Rect2(box.position + Vector2(2, 3), box.size + Vector2(-4, 20)))
	var from := box.position.y + CORNER + 3.0
	var steps := 6
	for i in steps + 1:  # The same as glaze() gives, in bands.
		var a := from + (RUNS - CORNER) * i / steps
		var b := from + (RUNS - CORNER) * (i + 1) / steps if i < steps else maxf(box.end.y + 20.0, from + RUNS)
		var above := _run(a, from)
		var below := _run(b, from)
		on.draw_polygon([Vector2(box.position.x + 2, a), Vector2(box.end.x - 2, a), Vector2(box.end.x - 2, b), Vector2(box.position.x + 2, b)], [above, above, below, below])
	on.draw_arc(box.position + Vector2(CORNER + 4, CORNER + 5), CORNER - 7.0, PI * 1.10, PI * 1.42, 12, Color(1, 1, 1, 0.34), 2.0, true)  # It has caught the light.
	if pulls:
		on.draw_style_box(_plain(Color(RIM, 0.45), 2), Rect2(box.get_center().x - 17.0, box.position.y + 7.0, 34.0, 3.5))  # Where a finger pulls it down.


static func _run(y: float, from: float) -> Color:
	return TOP.lerp(DEEP, smoothstep(0.0, RUNS - CORNER, y - from))


static func at(y: float, top: float) -> Color:
	return _run(y, top + CORNER + 3.0)


## The glaze again over the ends of a row that goes on past the side of the screen.
static func fade(on: CanvasItem, top: float, from: float, to: float, wide: float, before: bool, after: bool) -> void:
	var a := at(from, top)
	var b := at(to, top)
	if before:
		on.draw_polygon([Vector2(2, from), Vector2(28, from), Vector2(28, to), Vector2(2, to)], [a, Color(a, 0), Color(b, 0), b])
	if after:
		on.draw_polygon([Vector2(wide - 28, from), Vector2(wide - 2, from), Vector2(wide - 2, to), Vector2(wide - 28, to)], [Color(a, 0), a, b, Color(b, 0)])


## A hollow to touch: as it is, chosen (lighter, with a cream edge, so that it differs in more than colour) or pressed.
static func well(on: CanvasItem, box: Rect2, chosen := false, down := false, clear := 1.0) -> void:
	var s := _well(chosen, down)
	if clear < 1.0:
		s = s.duplicate()
		s.bg_color.a *= clear
		s.border_color.a *= clear
	on.draw_style_box(s, box)


## The one button on a tray that does what the tray is for: cream, on a clay foot. No tray has two.
static func main(on: CanvasItem, box: Rect2, down := false) -> void:
	on.draw_style_box(_plain(CLAY, 13), Rect2(box.position + Vector2(0, 3), box.size))
	on.draw_style_box(_plain(RIM.darkened(0.07) if down else RIM, 13), Rect2(box.position + Vector2(0, 1.5 if down else 0.0), box.size))


static func _well(chosen: bool, down: bool) -> StyleBoxFlat:
	var key := "well%d%d" % [int(chosen), int(down)]
	if not _boxes.has(key):
		var color := LIT if chosen else WELL
		_boxes[key] = Paper.box(color.lightened(0.12) if down else color, 13, 2 if chosen else 1)
		_boxes[key].border_color = RIM if chosen else Color(RIM, 0.16)
	return _boxes[key]


static func _plain(color: Color, radius: int) -> StyleBoxFlat:
	var key := "%s%d" % [color.to_html(), radius]
	if not _boxes.has(key):
		_boxes[key] = Paper.box(color, radius)
	return _boxes[key]


## A thin line between two parts of a tray.
## How high the bar is that says how full something is, with its words.
static func gauge_high() -> float:
	return 10.0 + 16.0 * Paper.text


## How full something is, `part` from 0 to 1 and over. Too full, there is a notch where it was meant to end, so that it shows
## without its colour too.
static func gauge(on: CanvasItem, font: Font, at: Vector2, wide: float, part: float, says: String, then := "") -> void:
	var over := part > 1.0
	var ink := LACKS if over else RIM
	on.draw_style_box(_plain(WELL, 4), Rect2(at, Vector2(wide, 6.0)))
	if part > 0.0:
		on.draw_style_box(_plain(LACKS if over else Color("e7c98c"), 4), Rect2(at, Vector2(maxf(8.0, wide * minf(1.0, part)), 6.0)))
	if over:
		on.draw_rect(Rect2(at.x + wide / part, at.y - 2.0, 2.5, 10.0), RIM)
	var points := Paper.pt(14)
	while points > Paper.LEAST and font.get_string_size(says, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > wide:
		points -= 1
	var foot := 7.0 + font.get_ascent(points)
	on.draw_string(font, at + Vector2(0, foot), says, HORIZONTAL_ALIGNMENT_LEFT, -1, points, ink)
	var left := wide - 14.0 - font.get_string_size(says, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x  # What comes next, if there is room for it.
	while points > Paper.LEAST and font.get_string_size(then, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > left:
		points -= 1
	var long := font.get_string_size(then, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
	if then != "" and long <= left:
		on.draw_string(font, at + Vector2(wide - long, foot), then, HORIZONTAL_ALIGNMENT_LEFT, -1, points, Color(RIM, 0.72))


static func line(on: CanvasItem, y: float, wide: float) -> void:
	on.draw_rect(Rect2(PAD, y, wide - PAD * 2.0, 1.0), Color(RIM, 0.20))


## The middle of the button over the corner of a tray whose rim is at `top`.
static func closer_at(wide: float, top: float) -> Vector2:
	return Vector2(PAD + CLOSER if left else wide - PAD - CLOSER, top - 10.0 - CLOSER)


## An answer on a tray, in place of bare words. `lit` for the one that is chosen, or does what comes next.
static func dress(b: Button, lit := false) -> void:
	for state: String in ["normal", "hover", "focus", "disabled"]:
		b.add_theme_stylebox_override(state, _well(lit, false))
	for state: String in ["pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(state, _well(true, true))
	for state: String in ["font_color", "font_hover_color", "font_focus_color", "font_disabled_color"]:
		b.add_theme_color_override(state, RIM)


## The picture of dry grass fills its frame, and those of wood and stone don't.
static func size_of(material: String) -> float:
	return 0.72 if material == "fibre" else 1.0


## What something costs, as small pictures with how many of each: far quicker to read than words in a row. What there is
## not enough of is underlined as well as another colour. `stuff` gives the pictures, `have` what there is.
static func cost(on: CanvasItem, font: Font, middle: Vector2, wide: float, wants: Dictionary, stuff: Dictionary, have: Dictionary, faint := 1.0) -> void:
	var laid := _cost_laid(font, wide, wants)
	var points: int = laid.points
	var side: float = laid.side
	var x: float = middle.x - laid.long * 0.5
	for m: String in wants:
		var n := str(int(wants[m]))
		var tall := side * size_of(m)
		var lacks := int(have.get(m, 0)) < int(wants[m])
		var face := Layered.face(m) if m.begins_with(Layered.MARK) else m
		if stuff.get(face):
			on.draw_texture_rect(stuff[face], Rect2(x + (side - tall) * 0.5, middle.y - tall * 0.5 - 1.0, tall, tall), false, Color(1, 1, 1, faint))
		x += side
		var long := font.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
		if lacks:
			on.draw_line(Vector2(x, middle.y + points * 0.5 + 2.0), Vector2(x + long, middle.y + points * 0.5 + 2.0), LACKS, 1.6)
		on.draw_string(font, Vector2(x, middle.y + points * 0.35), n, HORIZONTAL_ALIGNMENT_LEFT, -1, points, LACKS if lacks else Cloth.SOFT)
		x += long + laid.gap


## Which part of a price is the nearest to a finger that is so far to the right of its middle, or "".
static func cost_at(font: Font, wide: float, wants: Dictionary, off: float) -> String:
	var laid := _cost_laid(font, wide, wants)
	var x: float = -laid.long * 0.5
	var found := ""
	for m: String in wants:
		if found == "" or off >= x - laid.gap * 0.5:
			found = m
		x += laid.side + font.get_string_size(str(int(wants[m])), HORIZONTAL_ALIGNMENT_LEFT, -1, laid.points).x + laid.gap
	return found


## How large a price is drawn: {points, side, gap, long}.
static func _cost_laid(font: Font, wide: float, wants: Dictionary) -> Dictionary:
	var points := Paper.pt(13)
	var side := 25.0 * lerpf(1.0, Paper.text, 0.5)
	var room := 0.0
	for m: String in wants:
		room += side + font.get_string_size(str(int(wants[m])), HORIZONTAL_ALIGNMENT_LEFT, -1, points).x + 7.0
	var fits := minf(1.0, wide / maxf(1.0, room - 7.0))
	points = maxi(11, floori(points * fits))
	side *= fits
	var gap := 7.0 if fits == 1.0 else 4.0
	var numbers := 0.0
	for m: String in wants:
		numbers += font.get_string_size(str(int(wants[m])), HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
	side = minf(side, (wide - numbers - gap * (wants.size() - 1)) / maxi(1, wants.size()))  # Letters stop shrinking at 11, so the pictures give way.
	return {"points": points, "side": side, "gap": gap, "long": numbers + side * wants.size() + gap * (wants.size() - 1)}
