class_name BenchTray
extends RefCounted
## What the pages at the workbench have in common, so that a feeder, an old tin and a pot of flowers are laid out alike. The
## tray for one thing has, from the top down: what is being made, what it can be made from with "or" between, whatever else
## there is to choose, and at the bottom Back beside one large button that does it.

const PAD := 12.0
const GAP := 8.0
const LIP := Tray.LIP + 5.0  ## From the rim to the heading, clear of where the glaze has caught the light.
const HIGH := 50.0  ## Of the two buttons.
const WIDEST := 172.0  ## Of one material.
const TEXT := 11  ## No letter is smaller.
const FAINT := Color(Tray.RIM, 0.85)
const SHUT := Color(Tray.RIM, 0.72)  ## The name of what can't be done yet.
const PICTURE := 46.0  ## Of one thing to choose.

static var _bold: Font


static func font() -> Font:
	if _bold == null:
		_bold = Paper.font("Alegreya", 700)
	return _bold


# --- Where things are ---------------------------------------------------------------------------------------------


## The lowest row, for a screen of this size with `under` points at the bottom that belong to the phone.
static func buttons(size: Vector2, under: float) -> Rect2:
	return Rect2(PAD, size.y - under - HIGH - 6.0, size.x - PAD * 2.0, HIGH)


static func back_box(row: Rect2) -> Rect2:
	return Rect2(row.position, Vector2(clampf(font().get_string_size("Back", HORIZONTAL_ALIGNMENT_LEFT, -1, Paper.pt(20)).x + 40.0, 80.0, row.size.x * 0.27), row.size.y))


static func go_box(row: Rect2) -> Rect2:
	var x := back_box(row).end.x + GAP
	return Rect2(x, row.position.y, row.end.x - x, row.size.y)


static func heading_high() -> float:
	return Paper.pt(19) + 9.0


## The pictures give way where words are large, so that the bench stays in view.
static func _picture() -> float:
	return 38.0 if Paper.text < 1.1 else 30.0


static func cells_high() -> float:
	return _picture() + Paper.pt(15) + Paper.pt(14) + 13.0


static func _or_wide() -> float:
	return font().get_string_size("and", HORIZONTAL_ALIGNMENT_LEFT, -1, Paper.pt(15)).x + 4.0


## The `i`th of `n` materials.
static func cell(i: int, n: int, row: Rect2) -> Rect2:
	var wide := minf(WIDEST, (row.size.x - _or_wide() * (n - 1)) / maxi(1, n))
	return Rect2(row.position.x + (wide + _or_wide()) * i, row.position.y, wide, row.size.y)


## What is still to be found, such as "2 more reeds". `name` as it stands on the material itself.
static func more(n: int, name: String) -> String:
	var called := name.to_lower()
	return "%d more %s" % [n, called.trim_suffix("s") if n == 1 and called in ["shells", "reeds", "planks"] else called]


# --- Drawing ------------------------------------------------------------------------------------------------------


## Words in the middle of a box, a little smaller where they would run over its sides.
static func word(on: CanvasItem, text: String, box: Rect2, large: float, color: Color, how := HORIZONTAL_ALIGNMENT_CENTER) -> float:
	var points := Paper.pt(large)
	while points > TEXT and font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > box.size.x - 4.0:
		points -= 1
	on.draw_string(font(), Vector2(box.position.x, box.get_center().y + points * 0.32), text, how, box.size.x, points, color)
	return font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x


## The same, underlined, for what there is not enough of.
static func lack(on: CanvasItem, text: String, box: Rect2, large: float) -> void:
	var half := word(on, text, box, large, Tray.LACKS) * 0.5
	var y := box.get_center().y + Paper.pt(large) * 0.32 + 3.0
	on.draw_line(Vector2(box.get_center().x - half, y), Vector2(box.get_center().x + half, y), Tray.LACKS, 1.6)


## What is being made, and on the right which part of it, if it has more than one.
static func heading(on: CanvasItem, text: String, row: Rect2, right := "") -> void:
	var taken := 0.0
	if right != "":
		var points := Paper.pt(15)
		taken = font().get_string_size(right, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x + 10.0
		word(on, right, Rect2(row.end.x - taken, row.position.y, taken, row.size.y), 15, FAINT, HORIZONTAL_ALIGNMENT_RIGHT)
	word(on, text, Rect2(row.position, Vector2(row.size.x - taken, row.size.y)), 19, Tray.RIM, HORIZONTAL_ALIGNMENT_LEFT)


## Materials side by side: [{picture, name, there, needs, on}]. `between` says that one of them will do ("or"), or that it takes
## them all ("and").
static func cells(on: CanvasItem, row: Rect2, all: Array, between := "or") -> void:
	for i in all.size():
		var one: Dictionary = all[i]
		var box := cell(i, all.size(), row)
		if i > 0:
			word(on, between, Rect2(box.position.x - _or_wide(), box.position.y, _or_wide(), box.size.y), 15, FAINT)
		Tray.well(on, box, one.on)
		var side := _picture()
		if one.picture:  # There is air round what is in it.
			on.draw_texture_rect(one.picture, Rect2(box.get_center().x - side * 0.5, box.position.y + 5.0, side, side).grow(4.0), false)
		var name_ := Rect2(box.position.x, box.position.y + side + 3.0, box.size.x, Paper.pt(15) + 2.0)
		word(on, one.name, name_, 15, Tray.RIM)
		var count := Rect2(box.position.x, name_.end.y, box.size.x, Paper.pt(14) + 2.0)
		var says := "%d of %d" % [mini(one.there, one.needs), one.needs]
		if one.there >= one.needs:
			word(on, says, count, 14, Tray.RIM)
		else:
			lack(on, says, count, 14)


static func tile_high() -> float:
	return PICTURE + Paper.pt(15) + 10.0


## One thing to choose, as a picture over its name. `shut` is one that can't be done yet: it is dark, with a padlock, and a
## touch on it says what opens it.
static func tile(on: CanvasItem, box: Rect2, picture: Texture2D, called: String, down := false, shut := false, chosen := false) -> void:
	Tray.well(on, box, chosen, down, 0.45 if shut else 1.0)
	if picture:
		on.draw_texture_rect(picture, Rect2(box.get_center().x - PICTURE * 0.5, box.position.y + 3.0, PICTURE, PICTURE), false, Color(0.46, 0.52, 0.56, 0.75) if shut else Color.WHITE)
	word(on, called, Rect2(box.position.x, box.position.y + PICTURE + 3.0, box.size.x, box.size.y - PICTURE - 5.0), 15, SHUT if shut else Tray.RIM)
	if shut:
		lock(on, Vector2(box.end.x - 12.0, box.position.y + 13.0))


## A small padlock.
static func lock(on: CanvasItem, middle: Vector2) -> void:
	on.draw_arc(middle + Vector2(0, -2.0), 3.6, PI, TAU, 12, Tray.RIM, 1.8, true)
	on.draw_style_box(_body(), Rect2(middle + Vector2(-5.5, -2.0), Vector2(11, 8.5)))


static var _lock: StyleBoxFlat


static func _body() -> StyleBoxFlat:
	if _lock == null:
		_lock = Paper.box(Tray.RIM, 2)
	return _lock


static func back(on: CanvasItem, row: Rect2, down: bool) -> void:
	Tray.well(on, back_box(row), false, down)
	word(on, "Back", back_box(row), 20, Tray.RIM)


## The one button that does it. It is cream when it can, and a dark hollow with what is missing when it can't.
static func go(on: CanvasItem, box: Rect2, text: String, ready: bool, down: bool, short := false) -> void:
	if ready:
		Tray.main(on, box, down)
		word(on, text, Rect2(box.position + Vector2(0, 1.5 if down else 0.0), box.size), 22, Tray.INK)
		return
	Tray.well(on, box, false, down)
	if short:
		lack(on, text, box, 20)
	else:
		word(on, text, box, 20, Color(Tray.RIM, 0.7))


## A line over the tray, clear of the button that closes it. `who` says it, if anybody does.
static func say(on: Control, help: String, top: float, who := "") -> void:
	if help == "":
		return
	var points := Paper.pt(20)
	var wide := on.size.x - 50.0 - Tray.CLOSER * 2.0
	var high := font().get_multiline_string_size(help, HORIZONTAL_ALIGNMENT_CENTER, wide, points).y
	var from := Vector2(20.0 if not Tray.left else 30.0 + Tray.CLOSER * 2.0, top - 14.0 - high + font().get_ascent(points))
	on.draw_multiline_string_outline(font(), from, help, HORIZONTAL_ALIGNMENT_CENTER, wide, points, -1, 6, Color(Potting.NIGHT, 0.7))
	on.draw_multiline_string(font(), from, help, HORIZONTAL_ALIGNMENT_CENTER, wide, points, -1, Tray.RIM)
	if who != "":
		var small := Paper.pt(15)
		var over := from - Vector2(0, font().get_ascent(points) + small * 0.35)
		on.draw_string_outline(font(), over, who, HORIZONTAL_ALIGNMENT_CENTER, wide, small, 6, Color(Potting.NIGHT, 0.7))
		on.draw_string(font(), over, who, HORIZONTAL_ALIGNMENT_CENTER, wide, small, Color("f3d078"))
