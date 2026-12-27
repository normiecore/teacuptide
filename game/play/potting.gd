class_name Potting
extends Control
## The potter's wheel seen close: a thumb on the clay shapes it, a touch on a pattern glazes it, and one button keeps it. It
## lies over the whole screen while somebody sits at the wheel. What it looks like in the garden is look/models/pottery.gd,
## and the rules are in core/pottery.gd.
##
## Over the patterns stand the kinds of pottery this home knows (core/wares.gd), plain glazes first. A touch on a kind puts
## it on the clay, and shows its other patterns underneath. Clay that nobody has shaped yet takes that kind's own shape.

signal changed  ## The clay is not as it was saved.
signal done
signal kept
signal turned_into  ## The clay is for something else now.
signal felt(speed: float)  ## A finger is moving the clay, for sound and wobble. Metres a second.

const CREAM := Color("fff4dc")
const DYE := Color("1f4a55")
const NIGHT := Color("0d2230")
const NAMES := {"pot": "A pot", "bowl": "A bowl", "plate": "A plate", "nest": "A nest", "vase": "A vase"}
const SLIP := 12.0  ## Points a finger may slide and still be a touch.
const DROP := 54.0  ## Room for one colour.
const PICK := 51.0  ## Room for one kind. So wide that where there are more, half of one shows.
const LEAST := 11  ## No smaller words than this, in points.

var rings := []
var glaze := ""
var bands := []
var colours := []
var flowers := {}  ## The pictures of what is picked, as in the satchel.
var ware := ""  ## The kind of glaze or pattern it has. See core/wares.gd.
var kinds := []  ## The kinds there are to choose from: plain, and those of core/wares.gd this home knows.
var shown := ""  ## The kind whose patterns are laid out. "" is plain.
var shaped := false  ## A finger has shaped the clay since they sat down.
var help := ""
var makes := "pot"  ## What the clay is for, one of Pottery.MAKES.
var shapes := {}  ## The clay as it was left for each of the others, so that a look at a bowl costs nobody their pot.
var could := []  ## What it could be for. With fewer than two there is nothing to choose, and nothing is shown.
var place := Callable()  ## Height on the wheel to a point on the screen.
var scale_to := 0.001  ## Metres of clay in a point of screen, at the wheel.
var closing := false
var before := ""  ## The glaze it had, while a new one runs down it.
var poured := 1.0
var _turning := 1.0  ## How far the clay has come on its way to another shape.
var _was_rings := []
var _to_rings := []
var _down := false
var _on := ""  ## What the finger came down on: clay, colours, away, keep, pick.
var _from := Vector2.ZERO
var _slid := 0.0
var _grip := 0.0  ## The ring under the finger.
var _side := 0.0  ## Which side of the pot it is on.
var _slide := 0.0  ## How far the patterns are slid along.
var _along := 0.0  ## And how far the kinds are.
var _tabs := Control.new()  ## The kinds, which are cut off where the button begins.
var _last := {}  ## What was on the clay of each kind, to put it on again.
var _low := 1.0  ## How much lower the clay stands than its rings say. Only a plate does.
var _was_low := 1.0
var _shown := 0.0
var _safe := Vector2.ZERO
var _press := 0.0
var _font := Paper.font("Alegreya", 700)


## `known` is what core/wares.gd has for this home, and `first` which of those is laid out for bare clay.
func _init(clay: Dictionary, with: Array, safe: Vector2, known := [], first := "") -> void:
	rings = clay.rings
	glaze = clay.glaze
	bands = clay.bands
	ware = clay.get("ware", "")
	colours = with
	kinds = [{"id": "", "name": "Plain"}] + known
	_safe = safe
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	shown = Wares.kind_of(ware)
	if ware == "" and glaze == "":  # Bare clay is asking for something.
		shown = first
	_tabs.clip_contents = true
	_tabs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tabs.draw.connect(_draw_kinds)
	add_child(_tabs)


func _ready() -> void:
	_low = lowness()
	_show_chosen()


func clay() -> Dictionary:
	return Pottery.tidy({"rings": rings if _turning >= 1.0 else _to_rings, "glaze": glaze, "bands": bands, "ware": ware})


## How the clay is drawn just now, as PotteryModels.clay() wants it.
func looks() -> Dictionary:
	var out := {"rings": drawn(), "glaze": glaze, "bands": bands}
	if ware != "":
		out.ware = ware
	return out


## The rings as they stand on the wheel. A plate is lower than it is saved.
func drawn() -> Array:
	return rings if _low == 1.0 else rings.map(func(r: Array) -> Array: return [r[0] * _low, r[1]])


func lowness() -> float:
	return Pottery.FLAT if makes == "plate" else 1.0


## What can go on the clay from the kind that is laid out: colours for a plain one, and otherwise wares.
func choices() -> Array:
	return colours if shown == "" else kinds[_kind_at(shown)].get("wares", []).map(func(w: Dictionary) -> String: return w.id)


func is_chosen(what: String) -> bool:
	return ware == what if shown != "" else ware in ["", Wares.PLAIN] and glaze == what


# --- Where things are ---------------------------------------------------------------------------------------------


func colours_box() -> Rect2:
	return Rect2(0, size.y - _safe.y - 66.0, size.x, 66.0)


func picks_box() -> Rect2:
	return Rect2(10, colours_box().position.y - 66.0, minf(keep_box().position.x - 18.0, PICK * kinds.size()), 62.0)


func pick_middle(i: int) -> Vector2:
	return picks_box().position + Vector2(PICK * (i + 0.5) - _along, 24.0)


func keep_box() -> Rect2:
	var wide := maxf(130.0, _font.get_string_size("Keep it", HORIZONTAL_ALIGNMENT_LEFT, -1, Paper.pt(22)).x + 44.0)
	return Rect2(size.x - wide - 14.0, colours_box().position.y - 62.0, wide, 54.0)


## What it is for, as a row of words over the pots.
func makes_box() -> Rect2:
	return Rect2(10, picks_box().position.y - 52.0, minf(size.x - 20.0, 106.0 * could.size()), 44.0) if could.size() > 1 else Rect2(picks_box().position, Vector2.ZERO)


func make_box(i: int) -> Rect2:
	var all := makes_box()
	return Rect2(all.position + Vector2(all.size.x / could.size() * i, 0), Vector2(all.size.x / could.size(), all.size.y)).grow_individual(-3, 0, -3, 0)


## A pot too narrow at the top to plant in will be a vase, and says so while that can still be changed.
func name_of(what: String) -> String:
	return NAMES.vase if what == "pot" and makes == "pot" and rings[-1][1] < Pottery.PLANTER else NAMES[what]


func tray_top() -> float:
	return makes_box().position.y - Tray.LIP - 6.0


## The button that puts the clay down as it is, over the corner as on every tray.
func closer() -> Vector2:
	return Tray.closer_at(size.x, tray_top())


## Turns the clay into something else, which can be seen at once: it is drawn into that shape. What was made of it before
## comes back when that is chosen again. A lump nobody has touched yet takes the shape of whatever is chosen, "A pot" too.
func make(what: String) -> void:
	if what not in could:
		return
	var now: Array = clay().rings
	if what == makes and not Pottery.alike(now, Pottery.lump()):
		return
	if not Pottery.is_unworked(now, makes):
		shapes[makes] = now
	makes = what
	_turn_to(shapes.get(what, Pottery.form(what, Wares.kind_of(ware))))
	shapes.erase(what)
	turned_into.emit()
	changed.emit()


func _turn_to(what: Array) -> void:
	_was_rings = rings
	_was_low = _low
	_to_rings = what
	_turning = 0.0


func colour_middle(i: int) -> Vector2:
	return Vector2(12.0 + DROP * (i + 0.5) - _slide, colours_box().position.y + 31.0)


func _widest() -> float:
	return maxf(0.0, choices().size() * DROP + 24.0 - size.x)


func _farthest() -> float:
	return maxf(0.0, kinds.size() * PICK - picks_box().size.x)


## Brings what the clay has on it into sight, in both rows.
func _show_chosen() -> void:
	var on: int = choices().find(glaze if shown == "" else ware)
	_slide = clampf((on + 0.5) * DROP + 12.0 - size.x * 0.5, 0.0, _widest()) if on >= 0 else 0.0
	var at := _kind_at(shown)
	_along = clampf(_along, (at + 1.0) * PICK - picks_box().size.x, at * PICK)
	_along = clampf(_along, 0.0, _farthest())


func _kind_at(id: String) -> int:
	for i in kinds.size():
		if kinds[i].id == id:
			return i
	return 0


# --- Touch --------------------------------------------------------------------------------------------------------


## Only the mouse that Godot makes out of the first finger: a touch arrives both ways.
func _gui_input(event: InputEvent) -> void:
	if closing:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_begin(event.position)
		elif event.canceled:  # The phone has taken the finger away.
			_down = false
			_press = 0.0
		elif _down:
			_end(event.position)
	elif event is InputEventMouseMotion and _down:
		_move(event.position, event.relative)


func _begin(at: Vector2) -> void:
	_down = true
	_from = at
	_slid = 0.0
	_side = 0.0
	if at.distance_to(closer()) < Tray.CLOSER + 6.0:
		_on = "close"
	elif colours_box().has_point(at):
		_on = "colours"
	elif picks_box().has_point(at):
		_on = "pick"
	elif makes_box().has_point(at):
		_on = "makes"
	elif keep_box().grow(6).has_point(at):
		_on = "keep"
		_press = 1.0
	elif at.y > tray_top():
		_on = "tray"
	else:
		var foot: Vector2 = place.call(0.0)
		var now := drawn()
		var tall := Pottery.height(now)
		var y := (foot.y - at.y) * scale_to
		_grip = Pottery.ring_at(now, clampf(y, 0.0, tall))
		var wide := Pottery.wide_at(Pottery.outline(now, 24), clampf(y, 0.0, tall)) / scale_to
		var off := at.x - foot.x
		_side = signf(off) if absf(off) > 16.0 else 0.0
		_on = "clay" if absf(off) < wide + 46.0 and y > -44.0 * scale_to and y < tall + 50.0 * scale_to else "away"


func _move(at: Vector2, by: Vector2) -> void:
	_slid = maxf(_slid, at.distance_to(_from))
	if _slid < SLIP * 0.5:
		return
	if _from.y > tray_top() and at.y - _from.y > Tray.PULLED and at.y - _from.y > absf(at.x - _from.x) * 1.2:
		_down = false
		_press = 0.0
		done.emit()
		return
	match _on:
		"colours": _slide = clampf(_slide - by.x, 0.0, _widest())
		"pick": _along = clampf(_along - by.x, 0.0, _farthest())
		"clay", "away":  # A slide that begins beside the clay is still meant for it.
			_on = "clay"
			_shape(by)


func _shape(by: Vector2) -> void:
	_arrive()
	if _side == 0.0 and absf(by.x) > 0.5:  # From the middle, either way is out.
		_side = signf(by.x)
	# Mostly sideways is meant to be all sideways, and the same for up.
	if absf(by.x) > absf(by.y) * 1.6:
		by.y *= 0.25
	elif absf(by.y) > absf(by.x) * 1.6:
		by.x *= 0.25
	rings = Pottery.fit(Pottery.push(rings, _grip, -by.y * scale_to / _low, by.x * _side * scale_to), makes)
	help = ""
	shaped = true
	felt.emit(by.length() * scale_to)
	changed.emit()


## The clay has the shape it was on its way to.
func _arrive() -> void:
	if _turning < 1.0:
		_turning = 1.0
		rings = _to_rings
		_low = lowness()


func _end(at: Vector2) -> void:
	_down = false
	_press = 0.0
	if _slid >= SLIP:
		return
	match _on:
		"colours":
			var i := floori((at.x + _slide - 12.0) / DROP)
			var all := choices()
			if i >= 0 and i < all.size():
				put_on(all[i] if shown != "" else Wares.PLAIN, all[i] if shown == "" else "")
		"pick": choose(kinds[clampi(floori((at.x - picks_box().position.x + _along) / PICK), 0, kinds.size() - 1)].id)
		"makes": make(could[clampi(floori((at.x - makes_box().position.x) / makes_box().size.x * could.size()), 0, could.size() - 1)])
		"keep": kept.emit()
		"away", "close": done.emit()


## Lays out what one kind of pottery has, and puts on the clay what it had of that kind before, or the first of it.
func choose(kind: String) -> void:
	if kind == shown and Wares.kind_of(ware) == kind and (ware != "" or kind == "" and glaze != ""):
		return
	shown = kind
	var last: Array = _last.get(kind, [Wares.PLAIN, Pottery.WHITE] if kind == "" else [choices()[0], ""])
	put_on(last[0], last[1])
	_show_chosen()


## A glaze or a pattern goes on the clay. Stripes from before there were any go with the old glaze.
func put_on(what: String, colour := "") -> void:
	var was := [ware, glaze, bands.size()]
	before = glaze if ware in ["", Wares.PLAIN] else ""
	if what == Wares.PLAIN:
		ware = what if colour != "" else ""
		glaze = colour
		help = ""
	else:
		ware = what
		glaze = Wares.all()[what].glaze
		help = "%s. %s" % [Wares.all()[what].name, Wares.all()[what].about]
	bands = []
	_last[shown] = [what, colour]
	if was != [ware, glaze, 0]:
		poured = 0.0
	var now: Array = clay().rings
	if shown != "" and Pottery.is_unworked(now, makes):
		var own := Pottery.form(makes, shown)
		if not Pottery.alike(own, now):
			_turn_to(own)
	changed.emit()


func _process(dt: float) -> void:
	_shown = move_toward(_shown, float(not closing), dt * 4.0)
	modulate.a = _shown
	if _turning < 1.0:
		_turning = minf(1.0, _turning + dt / 0.55)
		var part := smoothstep(0.0, 1.0, _turning)
		rings = _to_rings if _turning >= 1.0 else Pottery.between(_was_rings, _to_rings, part)
		_low = lerpf(_was_low, lowness(), part)
		changed.emit()
	if poured < 1.0:
		poured = minf(1.0, poured + dt / 0.40)
		changed.emit()
	_tabs.position = picks_box().position
	_tabs.size = picks_box().size
	_tabs.queue_redraw()
	queue_redraw()


# --- Drawing ------------------------------------------------------------------------------------------------------


func _draw() -> void:
	Tray.lay(self, Rect2(0, tray_top(), size.x, size.y - tray_top()))
	Glyphs.closer(self, closer(), "down")
	for i in could.size() if could.size() > 1 else 0:
		var box := make_box(i)
		var called := name_of(could[i])
		var on: bool = could[i] == makes
		Tray.well(self, box, on)
		var points := Paper.pt(19)
		while points > 11 and _font.get_string_size(called, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > box.size.x - 14.0:
			points -= 1
		draw_string(_font, Vector2(box.position.x, box.get_center().y + points * 0.32), called, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, points, CREAM)
	var all := choices()
	for i in all.size():
		var at := colour_middle(i)
		if at.x < -DROP or at.x > size.x + DROP:
			continue
		if is_chosen(all[i]):
			draw_circle(at, 26.0, CREAM, true, -1.0, true)
			draw_circle(at, 23.5, NIGHT, true, -1.0, true)
		if shown == "":
			_draw_colour(at, all[i])
		else:
			_draw_ware(self, at, all[i], 46.0)
	var keep := keep_box()
	Tray.well(self, keep, true, _press > 0.0)
	var letters := Paper.pt(22)
	draw_string(_font, Vector2(keep.position.x, keep.get_center().y + letters * 0.32), "Keep it", HORIZONTAL_ALIGNMENT_CENTER, keep.size.x, letters, CREAM)
	if help != "":
		var points := Paper.pt(20)
		var wide := size.x - 50.0 - Tray.CLOSER * 2.0
		var high := _font.get_multiline_string_size(help, HORIZONTAL_ALIGNMENT_CENTER, wide, points).y
		var from := Vector2(30.0 + Tray.CLOSER * 2.0 if Tray.left else 20.0, tray_top() - 14.0 - high + _font.get_ascent(points))
		draw_multiline_string_outline(_font, from, help, HORIZONTAL_ALIGNMENT_CENTER, wide, points, -1, 6, Color(NIGHT, 0.7))
		draw_multiline_string(_font, from, help, HORIZONTAL_ALIGNMENT_CENTER, wide, points, -1, CREAM)


func _draw_colour(at: Vector2, id: String) -> void:
	var c := Pottery.colour(id)
	draw_circle(at + Vector2(0, 2), 21.0, Color(0, 0, 0, 0.30), true, -1.0, true)
	draw_circle(at, 19.0, c.darkened(0.22), true, -1.0, true)
	draw_circle(at - Vector2(0, 1.2), 17.5, c, true, -1.0, true)
	draw_circle(at + Vector2(-5.5, -7.0), 3.6, Color(1, 1, 1, 0.55), true, -1.0, true)
	if flowers.get("gift:" + id):  # The flower it comes from: two colours can look the same to somebody.
		draw_circle(at - Vector2(0, 0.8), 12.0, Pottery.behind_flower(id), true, -1.0, true)
		draw_texture_rect(flowers["gift:" + id], Rect2(at - Vector2(13.0, 14.0), Vector2(26, 26)), false)


## A small pot of that ware, painted from the real one. Until that is there, its shape in its colour.
func _draw_ware(on: Control, at: Vector2, id: String, wide: float) -> void:
	if flowers.get("ware:" + id):
		on.draw_texture_rect(flowers["ware:" + id], Rect2(at - Vector2.ONE * wide * 0.5, Vector2.ONE * wide), false)
	else:
		var form := Pottery.form("pot", Wares.kind_of(id))
		on.draw_colored_polygon(_slice(form, at, wide * 0.72), Color(WareModels.about(id, Pottery.WHITE).coat))


func _draw_kinds() -> void:
	for i in kinds.size():
		var at := pick_middle(i) - picks_box().position
		if at.x < -PICK or at.x > _tabs.size.x + PICK:
			continue
		var on: bool = kinds[i].id == shown
		_tabs.draw_circle(at, 22.0, CREAM if on else Color(DYE, 0.75), true, -1.0, true)
		if on:
			_tabs.draw_circle(at, 20.0, DYE, true, -1.0, true)
		_draw_ware(_tabs, at, Wares.PLAIN if kinds[i].id == "" else kinds[i].wares[0].id, 40.0)
		var points := maxi(LEAST, Paper.pt(13))
		while points > LEAST and _font.get_string_size(kinds[i].name, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > PICK - 4.0:
			points -= 1
		_tabs.draw_string(_font, Vector2(at.x - PICK * 0.5, 59.0), kinds[i].name, HORIZONTAL_ALIGNMENT_CENTER, PICK, points, CREAM if on else Color(CREAM, 0.85))


## The outline of a pot, `high` points tall and with its middle at a point.
func _slice(form: Array, middle: Vector2, high: float) -> PackedVector2Array:
	var line := Pottery.outline(form, 20)
	var by := high / maxf(Pottery.height(form), Pottery.widest(form) * 2.0)
	var foot := middle + Vector2(0, Pottery.height(form) * by * 0.5)
	var right := PackedVector2Array()
	var left := PackedVector2Array()
	for p in line:
		right.append(foot + Vector2(p.x, -p.y) * by)
		left.append(foot + Vector2(-p.x, -p.y) * by)
	left.reverse()
	return right + left
