class_name Potting
extends Control
## The potter's wheel seen close: a thumb on the clay shapes it, a touch on a pattern glazes it, and one button keeps it. It
## lies over the whole screen while somebody sits at the wheel. What it looks like in the garden is look/models/pottery.gd,
## and the rules are in core/pottery.gd.
##
## It has two trays, laid out like those at the workbench (play/bench_tray.gd). On the first lies a picture of each shape, and
## a touch on one opens the second, for that piece alone. Back there leads to the shapes again. Clay that somebody has begun
## is gone on with, so the second tray opens at once.
##
## On the second, the kinds of pottery this home knows (core/wares.gd) are tabs, plain glazes first. A touch on a kind puts
## it on the clay, and shows its other patterns underneath. Clay that nobody has shaped yet takes that kind's own shape.
##
## With practice more comes to it (core/firing.gd): the fires stand among the kinds, and under one lie the things to burn and
## the things from the shore that a glaze is mixed of. Then there are round buttons for a second glaze, for drawing in the
## clay and for wax, with what the piece costs beside them. What comes next lies where it will be, dark and with a padlock,
## and a touch on it says what opens it.

signal changed  ## The clay is not as it was saved.
signal done
signal book_wanted  ## The glaze book, to look up what came of a mixture.
signal kept
signal asked(material: String, need: int)  ## Something in the price was touched, to hear about it.
signal turned_into  ## The clay is for something else now.
signal felt(speed: float)  ## A finger is moving the clay, for sound and wobble. Metres a second.
signal spun(by: float)  ## While somebody draws, a slide beside the clay turns it. Points on the screen.

const CREAM := Color("fff4dc")
const DYE := Color("1f4a55")
const NIGHT := Color("0d2230")
const NAMES := {"pot": "Pot", "bowl": "Bowl", "plate": "Plate", "nest": "Nest", "vase": "Vase", "cup": "Cup", "jug": "Jug", "jar": "Jar", "teapot": "Teapot", "tiles": "Tiles",
	"great_jar": "Great jar", "fountain": "Fountain"}
const FIRE := "fire:"  ## Before the name of a fire, a kind of its own among the kinds.
const BOOK := "book"  ## The round button that opens the glaze book.
const MIXED := 43.0  ## Room for one thing to mix a glaze of. They slide along when they don't all fit.
const ACROSS := 5  ## Shapes in a row, or one more once there are too many for one row.
const NEXT := 2  ## Shapes that can be seen before they can be made.
const READ := 7.0
const TAB := 44.0  ## How high a tab is.
const GAP := 6.0
const NEXT_POINT := 0.016  ## How far a finger goes before a line gets another point, in metres.
const SLIP := 12.0  ## Points a finger may slide and still be a touch.
const DROP := 54.0  ## Room for one colour.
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
var help := "":  ## Over the tray. What it says about a pattern goes again by itself.
	set(says):
		help = says
		_reading = 0.0
var _reading := 0.0  ## Seconds that are left to read it, or 0 for as long as it holds.
var makes := "pot"  ## What the clay is for, one of Pottery.MAKES.
var shapes := {}  ## The clay as it was left for each of the others, so that a look at a bowl costs nobody their pot.
var could := []  ## What it could be for. With fewer than two there is nothing to choose, and nothing is shown.
var place := Callable()  ## Height on the wheel to a point on the screen.
var scale_to := 0.001  ## Metres of clay in a point of screen, at the wheel.
var closing := false
var before := ""  ## The glaze it had, while a new one runs down it.
var poured := 1.0
var over := ""  ## The second glaze, and its colour if it is a plain one.
var over_glaze := ""
var lines := []  ## What was drawn in the clay, and with wax. See Pottery.strokes.
var wax := []
var second := false  ## What is touched now goes on as the second glaze.
var tool := ""  ## Firing.DRAW or Firing.WAX while a finger draws, or "".
var ways := []  ## Which of the buttons there are.
var steps := []  ## What comes later, from Firing.ahead.
var picking := false  ## The first tray is up, with the shapes.
var lumps := 0
var ash := ""  ## What is being mixed.
var shore := ""
var said := {}  ## The lines in data/home/craft.json.
var has := {}  ## What there is of every material.
var price := Callable()  ## A piece and what it is for to what it takes.
var with_book := false  ## Not at a friend's wheel, where the book isn't at hand.
var knows := Callable()  ## Whether a mixed glaze has come out of a fire here.
var around := Callable()  ## An angle from the side that faces the camera to how far round the clay that is.
var _turning := 1.0  ## How far the clay has come on its way to another shape.
var _was_rings := []
var _to_rings := []
var _down := false
var _on := ""  ## What the finger came down on: clay, colours, away, keep, pick, back, makes.
var _from := Vector2.ZERO
var _slid := 0.0
var _grip := 0.0  ## The ring under the finger.
var _side := 0.0  ## Which side of the pot it is on.
var _slide := 0.0  ## How far the patterns are slid along.
var _along := 0.0  ## And how far the kinds are.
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
	over = clay.get("over", "")
	over_glaze = clay.get("over_glaze", "")
	lines = clay.get("lines", []).duplicate()
	wax = clay.get("wax", []).duplicate()
	_lay_out_mix(ware)
	if kinds[_kind_at(shown)].id != shown:  # Its fire isn't at home any more.
		shown = ""


## Shows the two things a mixed glaze is made of as chosen, and its fire as the kind that is laid out.
func _lay_out_mix(id: String) -> void:
	if Glazes.is_one(id):
		ash = Glazes.all()[id].ash
		shore = Glazes.all()[id].shore
		shown = FIRE + Glazes.all()[id].fire


func _ready() -> void:
	_low = lowness()
	_show_chosen()


func clay() -> Dictionary:
	return Pottery.tidy({"rings": rings if _turning >= 1.0 else _to_rings, "glaze": glaze, "bands": bands, "ware": ware, "over": over, "over_glaze": over_glaze, "lines": lines, "wax": wax})


## How the clay is drawn just now, as PotteryModels.clay() wants it.
func looks() -> Dictionary:
	var out := {"rings": drawn(), "glaze": glaze, "bands": bands}
	if ware != "":
		out.ware = _seen(ware)
		if over != "":
			out.over = _seen(over)
			out.over_glaze = over_glaze
	if not lines.is_empty():
		out.lines = lines
	if not wax.is_empty():
		out.wax = wax
	return out


## A glaze nobody here has fired yet shows as chalk.
func _seen(id: String) -> String:
	return Glazes.RAW if Glazes.is_one(id) and not (knows.is_valid() and knows.call(id)) else id


func needs_fire() -> bool:
	return Glazes.is_one(ware) or Glazes.is_one(over)


## The rings as they stand on the wheel. A plate is lower than it is saved.
func drawn() -> Array:
	return rings if _low == 1.0 else rings.map(func(r: Array) -> Array: return [r[0] * _low, r[1]])


func lowness() -> float:
	return Pottery.FLAT if makes == "plate" else 1.0


## What can go on the clay from the kind that is laid out: colours for a plain one, and otherwise wares.
func choices() -> Array:
	if is_mixing():
		return Glazes.ashes() + Glazes.shores()
	return colours if shown == "" else kinds[_kind_at(shown)].get("wares", []).map(func(w: Dictionary) -> String: return w.id)


func is_chosen(what: String) -> bool:
	if is_mixing():
		return what in [ash, shore]
	if second:
		return over == what if shown != "" else over == Wares.PLAIN and over_glaze == what
	return ware == what if shown != "" else ware in ["", Wares.PLAIN] and glaze == what


## Nobody has done anything to it yet.
func is_bare() -> bool:
	return ware == "" and glaze == "" and Pottery.is_unworked(clay().rings, makes) and lines.is_empty() and wax.is_empty()


func is_mixing() -> bool:
	return shown.begins_with(FIRE)


# --- Where things are ---------------------------------------------------------------------------------------------


func buttons_box() -> Rect2:
	return BenchTray.buttons(size, _safe.y)


func colours_box() -> Rect2:
	return Rect2(0, buttons_box().position.y - 62.0, size.x, 58.0)


## The tabs, and behind them mixing while that is still to come.
func picks_box() -> Rect2:
	return Rect2(0, colours_box().position.y - TAB - 4.0, size.x, TAB)


func _tab_name(i: int) -> String:
	return kinds[i].name if i < kinds.size() else said.get("short_mix", "")


func _tabs() -> int:
	return kinds.size() + int(not mix_step().is_empty())


func _tab_wide(i: int) -> float:
	return maxf(TAB, _font.get_string_size(_tab_name(i), HORIZONTAL_ALIGNMENT_LEFT, -1, Paper.pt(17)).x + 24.0 + (18.0 if i >= kinds.size() else 0.0))


func pick_box(i: int) -> Rect2:
	var x := BenchTray.PAD - _along
	for k in i:
		x += _tab_wide(k) + GAP
	return Rect2(x, picks_box().position.y, _tab_wide(i), TAB)


func pick_middle(i: int) -> Vector2:
	return pick_box(i).get_center()


func back_box() -> Rect2:
	return BenchTray.back_box(buttons_box()) if could.size() > 1 else Rect2(buttons_box().position, Vector2.ZERO)


func keep_box() -> Rect2:
	return BenchTray.go_box(buttons_box()) if could.size() > 1 else buttons_box()


func keep_words() -> String:
	return ("Fire the %s" if needs_fire() else "Keep the %s") % name_of(makes).to_lower()


## What it still takes, such as "1 more copper", or "".
func lacking() -> String:
	var cost: Dictionary = price.call(clay(), makes) if price.is_valid() else {}
	for m: String in cost:
		var short := int(cost[m]) - int(has.get(m, 0))
		if short > 0:
			return BenchTray.more(short, said.get("of_" + m, m))
	return ""


## How wide the price is, left of the buttons beside it.
func _price_wide() -> float:
	return strip_box().size.x - 58.0 * shown_ways().size() - 6.0


## The material in the price that is under a finger, as [what it is, how many it takes], or [].
func price_at(at: Vector2) -> Array:
	var cost: Dictionary = price.call(clay(), makes) if price.is_valid() else {}
	var wide := _price_wide()
	if tool != "" or cost.is_empty() or not strip_box().has_point(at) or at.x > strip_box().position.x + wide:
		return []
	var m := Tray.cost_at(_font, wide, cost, at.x - strip_box().position.x - wide * 0.5)
	return [m, int(cost[m])]


## What it takes, and the buttons for a second glaze and for drawing. It is there as soon as there is any use for it.
func strip_box() -> Rect2:
	var there := price.is_valid() and (not ways.is_empty() or could.size() > 4 or kinds.any(func(k: Dictionary) -> bool: return k.id.begins_with(FIRE)))
	return Rect2(10, picks_box().position.y - (64.0 if there else 0.0), size.x - 20.0, 60.0 if there else 0.0)


## Whether the glaze book is at hand here, for somebody choosing what to mix.
func has_book() -> bool:
	return with_book and kinds.any(func(k: Dictionary) -> bool: return k.id.begins_with(FIRE))


## Whether one of the round buttons is for later.
func _is_shut(i: int) -> bool:
	return shown_ways()[i] not in ways + [BOOK]


## The glaze book, the ways to decorate, and behind them the next one that is still to come, once it is near.
func shown_ways() -> Array:
	return ([BOOK] if has_book() else []) + ways + steps.slice(0, 3).filter(func(s: Dictionary) -> bool: return s.id in [Firing.TWO, Firing.DRAW, Firing.WAX]).map(func(s: Dictionary) -> String: return s.id).slice(0, 1)


func way_middle(i: int) -> Vector2:
	return Vector2(strip_box().end.x - 30.0 - 58.0 * (shown_ways().size() - 1 - i), strip_box().position.y + 21.0)


func undo_box() -> Rect2:
	return Rect2(strip_box().position + Vector2(0, 3), Vector2(minf(96.0, way_middle(0).x - 42.0), 44))


## Mixing glazes, while more clay is all that it waits for.
func mix_step() -> Dictionary:
	for s: Dictionary in steps:
		if s.id == Firing.MIX and int(s.opens) > lumps:
			return s
	return {}


## The shapes on the first tray: all there are, and the next few.
func shapes_shown() -> Array:
	return could + steps.map(func(s: Dictionary) -> String: return s.id).filter(func(id: String) -> bool: return Pottery.MAKES.has(id) and id not in could).slice(0, NEXT)


func _across() -> int:
	return ACROSS + int(shapes_shown().size() > ACROSS)


func make_box(i: int) -> Rect2:
	var across := _across()
	var wide := (size.x - BenchTray.PAD * 2.0 - GAP * (across - 1)) / across
	var rows := ceili(shapes_shown().size() / float(across))
	var bottom := size.y - _safe.y - 6.0
	return Rect2(BenchTray.PAD + (wide + GAP) * (i % across), bottom - (BenchTray.tile_high() + GAP) * (rows - i / across) + GAP, wide, BenchTray.tile_high())


## A pot too narrow at the top to plant in will be a vase, and says so while that can still be changed.
func name_of(what: String) -> String:
	return NAMES.vase if what == "pot" and makes == "pot" and rings[-1][1] < Pottery.PLANTER else NAMES[what]


func tray_top() -> float:
	return make_box(0).position.y - BenchTray.LIP if picking else strip_box().position.y - BenchTray.LIP


## The button that puts the clay down as it is, over the corner as on every tray.
func closer() -> Vector2:
	return Tray.closer_at(size.x, tray_top())


## Turns the clay into something else, which can be seen at once: it is drawn into that shape. What was made of it before
## comes back when that is chosen again. A lump nobody has touched yet takes the shape of whatever is chosen, a pot too.
func make(what: String) -> void:
	if what not in could:
		return
	picking = false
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


## The shapes again. The clay stays as it is.
func pick() -> void:
	picking = could.size() > 1
	second = false
	tool = ""
	help = ""


func _turn_to(what: Array) -> void:
	_was_rings = rings
	_was_low = _low
	_to_rings = what
	_turning = 0.0


func colour_middle(i: int) -> Vector2:
	if is_mixing():  # The things to burn, a gap, and the things from the shore.
		var room := MIXED + 2.0
		return Vector2(maxf(8.0, (size.x - room * choices().size() - 10.0) * 0.5) - _slide + room * (i + 0.5) + (10.0 if i >= Glazes.ashes().size() else 0.0), colours_box().position.y + 31.0)
	return Vector2(12.0 + DROP * (i + 0.5) - _slide, colours_box().position.y + 31.0)


func _widest() -> float:
	if is_mixing():
		return maxf(0.0, choices().size() * (MIXED + 2.0) + 26.0 - size.x)
	return maxf(0.0, choices().size() * DROP + 24.0 - size.x)


func _farthest() -> float:
	return maxf(0.0, pick_box(_tabs() - 1).end.x + _along + BenchTray.PAD - size.x)


## Brings what the clay has on it into sight, in both rows.
func _show_chosen() -> void:
	var on: int = choices().find((over_glaze if second else glaze) if shown == "" else over if second else ware)
	_slide = clampf((on + 0.5) * DROP + 12.0 - size.x * 0.5, 0.0, _widest()) if on >= 0 else 0.0
	bring(_kind_at(shown))


## Slides the tabs along until this one is well in sight.
func bring(i: int) -> void:
	var tab := pick_box(i)
	_along += maxf(0.0, tab.end.x + 34.0 - size.x)
	_along -= maxf(0.0, 34.0 - pick_box(i).position.x)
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
	elif at.y > tray_top():
		_on = _on_tray(at)
		_press = float(_on in ["back", "keep"])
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
		if tool != "":
			_on = "line" if absf(off) < wide and makes != "tiles" else "turn"
			if _on == "line":
				_arrive()
				_drawn = PackedVector2Array([on_clay(at)])
				_pen(true)


func _on_tray(at: Vector2) -> String:
	if picking:
		return "makes"
	if colours_box().has_point(at):
		return "colours"
	if picks_box().has_point(at):
		return "pick"
	if strip_box().has_point(at):
		return "strip"
	if back_box().grow(3).has_point(at):
		return "back"
	return "keep" if keep_box().grow(3).has_point(at) else "tray"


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
		"line": _draw_to(at, by)
		"turn": spun.emit(by.x)
		"colours": _slide = clampf(_slide - by.x, 0.0, _widest())
		"pick": _along = clampf(_along - by.x, 0.0, _farthest())
		"clay", "away":  # A slide that begins beside the clay is still meant for it.
			_on = "clay"
			_shape(by)


func _shape(by: Vector2) -> void:
	picking = false  # Whoever begins with their hands has chosen.
	_arrive()
	if makes == "tiles":
		return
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


var _drawn := PackedVector2Array()  ## The line a finger is drawing.


## How far from above it is seen. A plate is seen from higher up, or the pattern on it wouldn't show.
func tilt() -> float:
	return 0.62 if makes in ["plate", "tiles"] else 0.30


## The point of the clay under a finger: how far round it, and how far up. On a plate, how far out from the middle.
func on_clay(at: Vector2) -> Vector2:
	var foot: Vector2 = place.call(0.0)
	var line := Pottery.outline(drawn(), 24)
	if makes == "plate":
		var on := Vector2(at.x - foot.x, ((at.y - foot.y) + line[-1].y * 0.5 / scale_to * cos(tilt())) / sin(tilt())) * scale_to
		return Vector2(_round(atan2(on.x, on.y)), clampf(on.length() / line[-1].x, 0.0, 0.94))
	var up := (foot.y - at.y) * scale_to / cos(tilt())
	var y := up
	var phi := 0.0
	for again in 4:  # The near side of it stands lower on the screen than its middle.
		var r := Pottery.wide_at(line, clampf(y, 0.0, line[-1].y))
		phi = asin(clampf((at.x - foot.x) * scale_to / r, -0.98, 0.98))
		y = up + r * cos(phi) * tan(tilt())
	return Vector2(_round(phi), clampf(y / line[-1].y, 0.03, 0.97))


func _round(phi: float) -> float:
	return fposmod(around.call(phi) if around.is_valid() else phi / TAU, 1.0)


func _mine() -> Array:
	return lines if tool == Firing.DRAW else wax


## Puts the line as it is now among the others. `anew` for the first point of one.
func _pen(anew: bool) -> void:
	var mine := _mine()
	if not anew and not mine.is_empty():
		mine.pop_back()
	var stroke := ""
	for p in _drawn:
		stroke += Pottery.point_in(p)
	if _drawn.size() == 1:  # A dot.
		stroke += Pottery.point_in(_drawn[0] + Vector2(0.012, 0.0))
	mine.append(stroke)
	changed.emit()


func _draw_to(at: Vector2, by: Vector2) -> void:
	var to := on_clay(at)
	var step := to - _drawn[-1]
	step.x = wrapf(step.x, -0.5, 0.5) * TAU * Pottery.widest(rings)
	step.y *= Pottery.height(rings)
	if step.length() < NEXT_POINT:
		return
	if Pottery.points_on(lines + wax) >= Pottery.POINTS:
		help = said.get("no_more_lines", "")
		return
	_drawn.append(to)
	help = ""
	_pen(false)
	felt.emit(by.length() * scale_to)


## The last line goes again.
func _undo() -> void:
	if not _mine().is_empty():
		_mine().pop_back()
		changed.emit()


## A second glaze, or drawing. Touched again, the finger shapes the clay as before.
func use(way: String) -> void:
	if makes == "tiles" and way != Firing.TWO:
		help = said.get("no_lines_on_tiles", "")
		return
	if way == Firing.TWO:
		tool = ""
		if not second and ware == "" and glaze == "":
			help = said.get("first_a_glaze", "")
			return
		second = not second
		var on := over if second else ware
		if on == "":  # The same row stays, with nothing chosen in it yet.
			ash = ""
			shore = ""
			help = said.get("way_two", "")
			changed.emit()
			return
		shown = Wares.kind_of(on) if not Glazes.is_one(on) else shown
		_lay_out_mix(on)
		if kinds[_kind_at(shown)].id != shown:
			shown = ""
		_show_chosen()
	else:
		second = false
		tool = "" if tool == way else way
	help = said.get("way_" + (way if second or tool != "" else "off"), "")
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
		"strip":
			if tool != "" and undo_box().has_point(at):
				_undo()
			var part := price_at(at)
			if not part.is_empty():
				asked.emit(part[0], part[1])
			for i in shown_ways().size():
				if absf(way_middle(i).x - at.x) < 28.0:
					if shown_ways()[i] == BOOK:
						book_wanted.emit()
					elif _is_shut(i):
						_say_when(shown_ways()[i])
					else:
						use(shown_ways()[i])
		"colours" when is_mixing():
			for i in choices().size():
				if absf(colour_middle(i).x - at.x) < MIXED * 0.5 + 2.0:
					mix(choices()[i])
		"colours":
			var i := floori((at.x + _slide - 12.0) / DROP)
			var all := choices()
			if i >= 0 and i < all.size():
				put_on(all[i] if shown != "" else Wares.PLAIN, all[i] if shown == "" else "")
		"pick":
			for i in _tabs():
				if pick_box(i).grow(GAP * 0.5).has_point(at):
					if i < kinds.size():
						choose(kinds[i].id)
						bring(i)
					else:
						_say_when(Firing.MIX)
					return
		"makes":
			var all := shapes_shown()
			for i in all.size():
				if make_box(i).grow(GAP * 0.5).has_point(at):
					if all[i] in could:
						help = ""
						make(all[i])
					else:
						_say_when(all[i])
					return
		"back": pick()
		"keep": kept.emit()
		"away", "close": done.emit()


## What it is that comes later, and how much clay it still takes.
func _say_when(id: String) -> void:
	for s: Dictionary in steps:
		if s.id == id:
			var n := maxi(1, int(s.opens) - lumps)
			help = ("%s %s" % [said.get("step_" + id, ""), said.get("opens_one" if n == 1 else "opens", "").format({"n": n})]).strip_edges()


## Lays out what one kind of pottery has, and puts on the clay what it had of that kind before, or the first of it.
func choose(kind: String) -> void:
	if kind == shown and Wares.kind_of(ware) == kind and (ware != "" or kind == "" and glaze != ""):
		return
	shown = kind
	if is_mixing():
		if Glazes.is_one(over if second else ware) and Glazes.all()[over if second else ware].fire != kind.trim_prefix(FIRE):
			ash = ""
			shore = ""
		mix("")
		_show_chosen()
		return
	var last: Array = _last.get(kind, [Wares.PLAIN, Pottery.WHITE] if kind == "" else [choices()[0], ""])
	put_on(last[0], last[1])
	_show_chosen()


## One more thing goes into the glaze. With something burnt and something from the shore it goes on the clay.
func mix(what: String) -> void:
	if what in Glazes.ashes():
		ash = what
	elif what in Glazes.shores():
		shore = what
	var fire := shown.trim_prefix(FIRE)
	var id := Glazes.of(ash, shore, fire)
	if not Glazes.is_one(id):
		help = said.get("mix_" + ("start" if ash == "" and shore == "" else "shore" if shore == "" else "ash"), "")
		return
	var other := ware if second else over
	if Glazes.is_one(other) and Glazes.all()[other].fire != fire:
		if second:
			help = said.get("same_fire", "")
			return
		over = ""
	_put(id, Glazes.all()[id].glaze)
	help = "%s." % Glazes.all()[id].name if knows.is_valid() and knows.call(id) else said.get("mix_new" if lacking() == "" else "mix_new_short", "")
	changed.emit()


func _put(what: String, colour: String) -> void:
	if second:
		over = what
		over_glaze = colour if what == Wares.PLAIN else ""
		return
	before = glaze if ware in ["", Wares.PLAIN] else ""
	if ware != what or glaze != colour:
		poured = 0.0
	ware = what
	glaze = colour
	bands = []


## A glaze or a pattern goes on the clay. Stripes from before there were any go with the old glaze.
func put_on(what: String, colour := "") -> void:
	if second:  # Bare clay takes it off again.
		_put("" if what == Wares.PLAIN and colour == "" else what, colour)
		help = "" if what == Wares.PLAIN else Wares.all()[what].name + "."
		changed.emit()
		return
	if what == Wares.PLAIN and colour == "":
		over = ""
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
		_reading = READ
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
	if _reading > 0.0:
		_reading -= dt
		if _reading <= 0.0:
			help = ""
	if _turning < 1.0:
		_turning = minf(1.0, _turning + dt / 0.55)
		var part := smoothstep(0.0, 1.0, _turning)
		rings = _to_rings if _turning >= 1.0 else Pottery.between(_was_rings, _to_rings, part)
		_low = lerpf(_was_low, lowness(), part)
		changed.emit()
	if poured < 1.0:
		poured = minf(1.0, poured + dt / 0.40)
		changed.emit()
	queue_redraw()


# --- Drawing ------------------------------------------------------------------------------------------------------


func _draw() -> void:
	Tray.lay(self, Rect2(0, tray_top(), size.x, size.y - tray_top()))
	Glyphs.closer(self, closer(), "down")
	BenchTray.say(self, help, tray_top())
	if picking:
		_draw_makes()
		return
	if strip_box().size.y > 0.0:
		_draw_strip()
	_draw_kinds()
	var all := choices()
	for i in all.size():
		var at := colour_middle(i)
		if at.x < -DROP or at.x > size.x + DROP:
			continue
		if is_chosen(all[i]):
			var r := 21.5 if is_mixing() else 26.0
			draw_circle(at, r, CREAM, true, -1.0, true)
			draw_circle(at, r - 2.5, NIGHT, true, -1.0, true)
		if is_mixing():
			_draw_stuff(at, all[i])
		elif shown == "":
			_draw_colour(at, all[i])
		else:
			_draw_ware(self, at, all[i], 46.0)
	var row := colours_box()
	Tray.fade(self, tray_top(), row.position.y, row.end.y, size.x, _slide > 2.0, _slide < _widest() - 2.0)
	if back_box().size.x > 0.0:
		BenchTray.back(self, buttons_box(), _press > 0.0 and _on == "back")
	var says := lacking()
	BenchTray.go(self, keep_box(), keep_words() if says == "" else says, says == "", _press > 0.0 and _on == "keep", true)


func _draw_strip() -> void:
	var box := strip_box()
	if tool != "":
		var undo := undo_box()
		Tray.well(self, undo)
		draw_string(_font, Vector2(undo.position.x, undo.get_center().y + 6.0), "Undo", HORIZONTAL_ALIGNMENT_CENTER, undo.size.x, mini(Paper.pt(18), 24), Color(CREAM, 1.0 if not _mine().is_empty() else 0.5))
	else:
		var wide := _price_wide()
		Tray.cost(self, _font, Vector2(box.position.x + wide * 0.5, box.position.y + 27.0), wide, price.call(clay(), makes), flowers, has)
	var there := shown_ways()
	for i in there.size():
		var at := way_middle(i)
		var shut := _is_shut(i)
		var on: bool = not shut and (tool == there[i] or second and there[i] == Firing.TWO)
		draw_circle(at, 21.0, CREAM if on else Color(DYE, 0.75 if not shut else 0.4), true, -1.0, true)
		if on:
			draw_circle(at, 18.8, DYE, true, -1.0, true)
		if there[i] == BOOK and flowers.get("glazes") is Texture2D:
			draw_texture_rect(flowers.glazes, Rect2(at - Vector2(17, 17), Vector2(34, 34)), false)
		draw_way(self, there[i], at, CREAM if not shut else Color(CREAM, 0.35))
		if shut:
			BenchTray.lock(self, at + Vector2(14.0, -14.0))
		draw_string(_font, Vector2(at.x - 29.0, box.position.y + 56.0), {BOOK: "Book", Firing.TWO: "2 glazes", Firing.DRAW: "Draw", Firing.WAX: "Wax"}[there[i]], HORIZONTAL_ALIGNMENT_CENTER, 58, clampi(Paper.pt(13), LEAST, 15), CREAM if not shut else BenchTray.SHUT)


## A small sign for a way of decorating, which a pot can't show in its outline.
static func draw_way(on: CanvasItem, way: String, at: Vector2, color: Color) -> void:
	match way:
		Firing.TWO:
			on.draw_circle(at + Vector2(-3.5, -2.5), 8.0, color, true, -1.0, true)
			on.draw_arc(at + Vector2(4.0, 3.0), 8.0, 0.0, TAU, 24, color, 1.8, true)
		Firing.DRAW, Firing.WAX:
			var path := PackedVector2Array()
			for k in 13:
				path.append(at + Vector2(-11.0 + k * 22.0 / 12.0, 5.0 * sin(k * TAU / 8.0)))
			on.draw_polyline(path, color, 2.0 if way == Firing.DRAW else 5.5, true)


func _draw_makes() -> void:
	var all := shapes_shown()
	var bare := is_bare()
	for i in all.size():
		var box := make_box(i)
		var shut: bool = all[i] not in could
		var pressed := _down and _on == "makes" and _slid < SLIP and box.has_point(_from)
		BenchTray.tile(self, box, flowers.get("shape:" + all[i]), name_of(all[i]), pressed, shut, not bare and all[i] == makes)


func _draw_stuff(at: Vector2, id: String) -> void:
	draw_circle(at, 19.0, Color(DYE, 0.75), true, -1.0, true)
	if flowers.get(id):
		var side := 31.0 * Tray.size_of(id)
		draw_texture_rect(flowers[id], Rect2(at - Vector2.ONE * side * 0.5, Vector2.ONE * side), false)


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
	for i in _tabs():
		var box := pick_box(i)
		if box.end.x < 8.0 or box.position.x > size.x - 8.0:  # Not a sliver of one along the rim.
			continue
		var shut := i >= kinds.size()
		Tray.well(self, box, not shut and kinds[i].id == shown, false, 0.45 if shut else 1.0)
		if shut:
			BenchTray.lock(self, Vector2(box.end.x - 17.0, box.get_center().y))
			box.size.x -= 18.0
		BenchTray.word(self, _tab_name(i), box, 17, CREAM if not shut else BenchTray.SHUT)
	Tray.fade(self, tray_top(), picks_box().position.y, picks_box().end.y, size.x, _along > 2.0, _along < _farthest() - 2.0)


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
