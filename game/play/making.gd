class_name Making
extends Control
## One thing being made at the workbench: what of, and in which colour. The thing itself stands on the bench, and a touch on
## it tries another pattern. It lies over the whole screen while somebody stands there. What to make is chosen before that, on
## play/bench_jobs.gd, and Back leads there. The rules are in core/workshop.gd, and how the tray is laid out in
## play/bench_tray.gd.

signal changed
signal done
signal made
signal asked(material: String, need: int)  ## The material that is chosen was touched again, to hear about it.
signal unmade
signal turned(by: float)
signal back  ## To everything that can be done here.

const CREAM := Potting.CREAM
const NIGHT := Potting.NIGHT
const SLIP := 12.0
const DROP := 54.0
const DOTS := 52.0  ## The row of colours.
const CALLED := {"feeder": "a feeder", "channel": "a channel", "shelter": "a shelter", "lamp": "a lamp", "bell": "a bell", "glasshouse": "a glasshouse", "soap": "soap"}

var job := "feeder"
var look := {}  ## {of, paint, mark}
var offers := {}  ## {job: the materials for it that have been found}
var materials: Array:
	get: return offers[job]
var counts := Callable()  ## A material to how many there are.
var picture := Callable()  ## A material to its picture.
var stuff := {}  ## And to its name.
var colours := []
var _all_colours := []
var also := Callable()  ## For the soap: [the picture of a coconut, how many there are].
var flowers_held := []  ## What it could smell of.
var help := ""
var place := Callable()  ## Where the thing on the bench is on the screen.
var closing := false
var can_undo := false:  ## What was made last can still be put back.
	set(yes):
		can_undo = yes
		_had_undo = _had_undo or yes
var _had_undo := false  ## The second of two quick touches there does nothing, and doesn't leave the bench.
var buttons := Callable()  ## Draws the small round button for that, as at home.
var _on := ""
var _down := false
var _from := Vector2.ZERO
var _slid := 0.0
var _slide := 0.0
var _shown := 0.0
var _press := 0.0
var _safe := Vector2.ZERO


func _init(with: Dictionary, of: Dictionary, paints: Array, safe: Vector2) -> void:
	look = with
	offers = of
	_all_colours = paints
	colours = paints
	_safe = safe
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	if colours.find(look.paint) * DROP > 300.0:
		_slide = colours.find(look.paint) * DROP - 150.0


# --- Where things are ---------------------------------------------------------------------------------------------


func buttons_box() -> Rect2:
	return BenchTray.buttons(size, _safe.y)


func back_box() -> Rect2:
	return BenchTray.back_box(buttons_box())


func make_box() -> Rect2:
	return BenchTray.go_box(buttons_box())


## With one there is nothing to choose.
func colours_box() -> Rect2:
	var high := DOTS if colours.size() > 1 else 0.0
	return Rect2(0, buttons_box().position.y - BenchTray.GAP - high, size.x, high)


func colour_middle(i: int) -> Vector2:
	return Vector2(BenchTray.PAD + DROP * (i + 0.5) - _slide, colours_box().get_center().y)


func of_box() -> Rect2:
	return Rect2(BenchTray.PAD, colours_box().position.y - 6.0 - BenchTray.cells_high(), size.x - BenchTray.PAD * 2.0, BenchTray.cells_high())


func of_middle(i: int) -> Vector2:
	return BenchTray.cell(i, _cells(), of_box()).get_center()


## Soap takes a coconut besides.
func _cells() -> int:
	return materials.size() + int(job == Soap.ID)


func heading_box() -> Rect2:
	return Rect2(BenchTray.PAD + 2.0, of_box().position.y - BenchTray.heading_high(), size.x - BenchTray.PAD * 2.0 - 4.0, BenchTray.heading_high())


func tray_top() -> float:
	return heading_box().position.y - BenchTray.LIP


func closer() -> Vector2:
	return Tray.closer_at(size.x, tray_top())


## Beside the thing on the bench, clear of the words over the tray.
func back_middle() -> Vector2:
	var side := 112.0 if not Tray.left else -112.0
	var at: Vector2 = place.call()
	return Vector2(clampf(at.x + side, 48.0, size.x - 48.0), clampf(at.y - 20.0, _safe.x + 60.0, maxf(_safe.x + 60.0, tray_top() - 190.0)))


# --- Touch --------------------------------------------------------------------------------------------------------


## Only the mouse that Godot makes out of the first finger: a touch arrives both ways.
func _gui_input(event: InputEvent) -> void:
	if closing:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_begin(event.position)
		elif event.canceled:
			_down = false
			_press = 0.0
		elif _down:
			_end(event.position)
	elif event is InputEventMouseMotion and _down:
		_slid = maxf(_slid, event.position.distance_to(_from))
		if _slid < SLIP * 0.5:
			return
		if _from.y > tray_top() and event.position.y - _from.y > Tray.PULLED and event.position.y - _from.y > absf(event.position.x - _from.x):
			_down = false
			_press = 0.0
			done.emit()
		elif _on == "colours":
			_slide = clampf(_slide - event.relative.x, 0.0, maxf(0.0, colours.size() * DROP + 24.0 - size.x))
		elif _on in ["thing", "away"]:
			turned.emit(event.relative.x)


func _begin(at: Vector2) -> void:
	_down = true
	_from = at
	_slid = 0.0
	if at.distance_to(closer()) < Tray.CLOSER + 6.0:
		_on = "away"
	elif _had_undo and at.distance_to(back_middle()) < Arrange.SIZE + 6.0:
		_on = "undo"
	elif colours_box().has_point(at):
		_on = "colours"
	elif of_box().has_point(at):
		_on = "of"
	elif back_box().grow(3).has_point(at):
		_on = "back"
		_press = 1.0
	elif make_box().grow(3).has_point(at):
		_on = "make"
		_press = 1.0
	else:
		_on = "tray" if at.y > tray_top() else ("thing" if at.distance_to(place.call()) < 105.0 else "away")


func _end(at: Vector2) -> void:
	_down = false
	_press = 0.0
	if _slid >= SLIP:
		return
	match _on:
		"colours":
			var i := floori((at.x + _slide - BenchTray.PAD) / DROP)
			if i >= 0 and i < colours.size():
				look.paint = colours[i]
				changed.emit()
		"of":
			for i in materials.size():
				if BenchTray.cell(i, _cells(), of_box()).grow(4).has_point(at):
					if look.of == materials[i]:  # It is chosen already, so they want to know about it.
						asked.emit(look.of, Workshop.COST[job])
						break
					look.of = materials[i]
					changed.emit()
					break
		"thing":
			if job == "feeder":  # A channel is too narrow for one.
				look.mark = Workshop.MARKS[(Workshop.MARKS.find(look.mark) + 1) % Workshop.MARKS.size()]
				changed.emit()
		"make": made.emit()
		"back": back.emit()
		"undo":
			if can_undo:
				unmade.emit()
		"away": done.emit()


func choose(what: String) -> void:
	job = what
	if look.of not in materials:
		look.of = materials[0]
	colours = _all_colours if job == "feeder" else _all_colours.filter(func(c: String) -> bool: return c != Pottery.WHITE)  # The rest are dyed with flowers, and no flower is white.
	if job == Soap.ID:
		colours = [""] + flowers_held
	if look.paint not in colours:
		look.paint = ""
	_slide = clampf(_slide, 0.0, maxf(0.0, colours.size() * DROP + 24.0 - size.x)) if size.x > 0.0 else _slide


func _process(dt: float) -> void:
	_shown = move_toward(_shown, float(not closing), dt * 4.0)
	modulate.a = _shown
	queue_redraw()


# --- Drawing ------------------------------------------------------------------------------------------------------


func _draw() -> void:
	Tray.lay(self, Rect2(0, tray_top(), size.x, size.y - tray_top()))
	BenchTray.heading(self, "Make %s from" % CALLED[job], heading_box())
	var cost: int = Workshop.COST[job]
	var cells := materials.map(func(m: String) -> Dictionary: return {"picture": picture.call(m), "name": stuff.get(m, ""), "there": counts.call(m), "needs": cost, "on": look.of == m})
	if job == Soap.ID:
		cells.append({"picture": also.call()[0], "name": "Coconut", "there": also.call()[1], "needs": 1, "on": true})
	BenchTray.cells(self, of_box(), cells, "and" if job == Soap.ID else "or")
	for i in colours.size() if colours.size() > 1 else 0:
		var at := colour_middle(i)
		if at.x < -DROP or at.x > size.x + DROP:
			continue
		var c: Color = FurnitureModels.SETS.workshop.colour(look.of, colours[i]) if job != Soap.ID else FurnitureModels.SETS.boxes.soap_color(colours[i])
		Glyphs.dot(self, at + Vector2(0, 2), 21.0, Color(0, 0, 0, 0.30))
		if colours[i] == look.paint:
			Glyphs.dot(self, at, 25.0, CREAM)
			Glyphs.dot(self, at, 22.0, NIGHT)
		Glyphs.dot(self, at, 19.0, c.darkened(0.22))
		Glyphs.dot(self, at - Vector2(0, 1.2), 17.5, c)
		Glyphs.dot(self, at + Vector2(-5.5, -7.0), 3.6, Color(1, 1, 1, 0.55))
	var says := lacking()
	BenchTray.back(self, buttons_box(), _press > 0.0 and _on == "back")
	BenchTray.go(self, make_box(), "Make it" if says == "" else says, says == "", _press > 0.0 and _on == "make", true)
	Glyphs.closer(self, closer(), "down")
	if can_undo and not closing:  # Nobody is at the bench to say where it stands any more.
		buttons.call(self, [{"kind": "back", "says": Arrange.SAYS.back, "at": back_middle(), "press": float(_down and _on == "undo")}])
	BenchTray.say(self, help, tray_top())


## What is still to be found for it, such as "1 more driftwood", or "".
func lacking() -> String:
	var short: int = Workshop.COST[job] - int(counts.call(look.of))
	if short > 0:
		return BenchTray.more(short, stuff.get(look.of, ""))
	return "1 more coconut" if job == Soap.ID and int(also.call()[1]) < 1 else ""
