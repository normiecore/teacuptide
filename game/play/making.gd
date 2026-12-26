class_name Making
extends Control
## The workbench seen close: what to make, what of, and in which colour. The thing itself stands on the bench, and a
## touch on it tries another pattern. It lies over the whole screen while somebody stands there. The rules are in
## core/workshop.gd.
##
## On the tray, from the bottom up: the colours, then what it is made of beside the button that makes it, then what it does.

signal changed
signal done
signal made
signal unmade
signal turned(by: float)
signal flowers  ## They'd rather arrange some.

const CREAM := Potting.CREAM
const NIGHT := Potting.NIGHT
const LACKS := Tray.LACKS
const NAMES := {"feeder": "A feeder", "channel": "A channel", "shelter": "A shelter", "lamp": "A lamp", "bell": "A bell", "glasshouse": "A glasshouse"}
const EACH := 118.0  ## How wide a job is, when they don't all fit.
const SLIP := 12.0
const DROP := 54.0
const PICK := 64.0

var job := "feeder"
var look := {}  ## {of, paint, mark}
var jobs := []
var offers := {}  ## {job: the materials for it that have been found}
var materials: Array:
	get: return offers[job]
var counts := Callable()  ## A material to how many there are.
var picture := Callable()  ## A material to its picture.
var colours := []
var _all_colours := []
var help := ""
var place := Callable()  ## Where the thing on the bench is on the screen.
var closing := false
var can_undo := false:  ## What was made last can still be put back.
	set(yes):
		can_undo = yes
		_had_undo = _had_undo or yes
var with_flowers := false  ## There is a pot to arrange flowers in, so that lies beside the bench as well.
var _had_undo := false  ## The second of two quick touches there does nothing, and doesn't leave the bench.
var buttons := Callable()  ## Draws the small round button for that, as at home.
var _on := ""
var _down := false
var _from := Vector2.ZERO
var _slid := 0.0
var _slide := 0.0
var _along := 0.0  ## How far the jobs have been pulled along.
var _shown := 0.0
var _press := 0.0
var _safe := Vector2.ZERO
var _font := Paper.font("Alegreya", 700)


func _init(with: Dictionary, of: Dictionary, paints: Array, safe: Vector2) -> void:
	look = with
	offers = of
	jobs = of.keys()
	_all_colours = paints
	colours = paints
	_safe = safe
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	if colours.find(look.paint) * DROP > 300.0:
		_slide = colours.find(look.paint) * DROP - 150.0


# --- Where things are ---------------------------------------------------------------------------------------------


func colours_box() -> Rect2:
	return Rect2(0, size.y - _safe.y - 66.0, size.x, 66.0)


func colour_middle(i: int) -> Vector2:
	return Vector2(12.0 + DROP * (i + 0.5) - _slide, colours_box().position.y + 31.0)


func of_box() -> Rect2:
	return Rect2(8, colours_box().position.y - 78.0, PICK * materials.size(), 74.0)


func of_middle(i: int) -> Vector2:
	return of_box().position + Vector2(PICK * (i + 0.5), 30.0)


func make_box() -> Rect2:
	var wide := maxf(130.0, _font.get_string_size("Make it", HORIZONTAL_ALIGNMENT_LEFT, -1, Paper.pt(22)).x + 44.0)
	wide = minf(wide, maxf(118.0, size.x - of_box().end.x - 24.0))
	return Rect2(size.x - wide - 14.0, of_box().position.y + 6.0, wide, 54.0)


func tray_top() -> float:
	return jobs_box().position.y - Tray.LIP - 6.0


func closer() -> Vector2:
	return Tray.closer_at(size.x, tray_top())


## Beside the thing on the bench, clear of the words over the tray.
func back_middle() -> Vector2:
	var side := 112.0 if not Tray.left else -112.0
	var at: Vector2 = place.call()
	return Vector2(clampf(at.x + side, 48.0, size.x - 48.0), clampf(at.y - 20.0, _safe.x + 60.0, maxf(_safe.x + 60.0, tray_top() - 190.0)))


## On the other side of it, for the flowers.
func flowers_middle() -> Vector2:
	var at := back_middle()
	return Vector2(size.x - at.x, at.y)


func jobs_box() -> Rect2:
	return Rect2(10, of_box().position.y - 52.0, size.x - 20.0, 44.0)


func job_box(i: int) -> Rect2:
	var each := minf(EACH, 270.0 if jobs.size() < 3 else INF)
	return Rect2(jobs_box().position + Vector2(each * i - _along, 0), Vector2(each, 44.0)).grow_individual(-3, 0, -3, 0)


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
		elif _on == "jobs":
			_along = clampf(_along - event.relative.x, 0.0, maxf(0.0, jobs.size() * EACH - jobs_box().size.x))
		elif _on in ["thing", "away"]:
			turned.emit(event.relative.x)


func _begin(at: Vector2) -> void:
	_down = true
	_from = at
	_slid = 0.0
	if at.distance_to(closer()) < Tray.CLOSER + 6.0:
		_on = "away"
	elif _had_undo and at.distance_to(back_middle()) < Arrange.SIZE + 6.0:
		_on = "back"
	elif with_flowers and at.distance_to(flowers_middle()) < Arrange.SIZE + 8.0:
		_on = "flowers"
	elif colours_box().has_point(at):
		_on = "colours"
	elif of_box().has_point(at):
		_on = "of"
	elif jobs_box().has_point(at):
		_on = "jobs"
	elif make_box().grow(6).has_point(at):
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
			var i := floori((at.x + _slide - 12.0) / DROP)
			if i >= 0 and i < colours.size():
				look.paint = colours[i]
				changed.emit()
		"of":
			look.of = materials[clampi(floori((at.x - of_box().position.x) / PICK), 0, materials.size() - 1)]
			changed.emit()
		"jobs":
			for i in jobs.size():
				if job_box(i).has_point(at):
					choose(jobs[i])
					changed.emit()
		"thing":
			if job == "feeder":  # A channel is too narrow for one.
				look.mark = Workshop.MARKS[(Workshop.MARKS.find(look.mark) + 1) % Workshop.MARKS.size()]
				changed.emit()
		"make": made.emit()
		"back":
			if can_undo:
				unmade.emit()
		"flowers": flowers.emit()
		"away": done.emit()


func choose(what: String) -> void:
	job = what
	if look.of not in materials:
		look.of = materials[0]
	colours = _all_colours if job == "feeder" else _all_colours.filter(func(c: String) -> bool: return c != Pottery.WHITE)  # The rest are dyed with flowers, and no flower is white.
	if look.paint not in colours:
		look.paint = ""
	_slide = clampf(_slide, 0.0, maxf(0.0, colours.size() * DROP + 24.0 - size.x)) if size.x > 0.0 else _slide
	var at := jobs.find(job)
	if size.x > 0.0:  # The one after it shows as well, so that it is seen that there are more.
		_along = clampf(_along, minf((at + 1.6) * EACH, jobs.size() * EACH) - jobs_box().size.x, maxf(0.0, (at - 0.6) * EACH)) if jobs.size() * EACH > jobs_box().size.x else 0.0


func _process(dt: float) -> void:
	_shown = move_toward(_shown, float(not closing), dt * 4.0)
	modulate.a = _shown
	queue_redraw()


# --- Drawing ------------------------------------------------------------------------------------------------------


func _draw() -> void:
	Tray.lay(self, Rect2(0, tray_top(), size.x, size.y - tray_top()))
	for i in jobs.size():
		if job_box(i).end.x > 0.0 and job_box(i).position.x < size.x:
			Tray.well(self, job_box(i), jobs[i] == job)
			_middle(NAMES[jobs[i]], job_box(i), 18, Tray.RIM)
	for i in materials.size():
		var at := of_middle(i)
		Tray.well(self, Rect2(at - Vector2(PICK * 0.5 - 2.0, 33), Vector2(PICK - 4.0, 72)), look.of == materials[i])
		var shown: Texture2D = picture.call(materials[i])
		if shown:
			draw_texture_rect(shown, Rect2(at - Vector2(21, 27), Vector2.ONE * 42.0), false)
		var there: int = counts.call(materials[i])
		var words := "%d of %d" % [mini(there, Workshop.COST[job]), Workshop.COST[job]]
		var under := Rect2(at + Vector2(-PICK * 0.5, 15), Vector2(PICK, 20))
		_middle(words, under, 14, CREAM if there >= Workshop.COST[job] else LACKS)
		if there < Workshop.COST[job]:
			draw_line(Vector2(at.x - 17.0, under.end.y - 1.0), Vector2(at.x + 17.0, under.end.y - 1.0), LACKS, 1.6)
	for i in colours.size():
		var at := colour_middle(i)
		if at.x < -DROP or at.x > size.x + DROP:
			continue
		var c: Color = FurnitureModels.SETS.workshop.colour(look.of, colours[i])
		draw_circle(at + Vector2(0, 2), 21.0, Color(0, 0, 0, 0.30), true, -1.0, true)
		if colours[i] == look.paint:
			draw_circle(at, 25.0, CREAM, true, -1.0, true)
			draw_circle(at, 22.0, NIGHT, true, -1.0, true)
		draw_circle(at, 19.0, c.darkened(0.22), true, -1.0, true)
		draw_circle(at - Vector2(0, 1.2), 17.5, c, true, -1.0, true)
		draw_circle(at + Vector2(-5.5, -7.0), 3.6, Color(1, 1, 1, 0.55), true, -1.0, true)
	var enough: bool = counts.call(look.of) >= Workshop.COST[job]
	Tray.well(self, make_box(), enough, _press > 0.0)
	_middle("Make it" if enough else "Needs %d more" % (Workshop.COST[job] - counts.call(look.of)), make_box(), 21, CREAM if enough else LACKS)
	Glyphs.closer(self, closer(), "down")
	if can_undo and not closing:  # Nobody is at the bench to say where it stands any more.
		buttons.call(self, [{"kind": "back", "says": Arrange.SAYS.back, "at": back_middle(), "press": float(_down and _on == "back")}])
	if with_flowers and not closing:
		buttons.call(self, [{"kind": "flowers", "says": Arrange.SAYS.flowers, "at": flowers_middle(), "press": float(_down and _on == "flowers")}])
	if help != "":
		var points := Paper.pt(20)
		var high := _font.get_multiline_string_size(help, HORIZONTAL_ALIGNMENT_CENTER, size.x - 40.0 - Tray.CLOSER * 2.0 - 10.0, points).y
		var from := Vector2(20.0 if not Tray.left else 30.0 + Tray.CLOSER * 2.0, tray_top() - 14.0 - high + _font.get_ascent(points))
		draw_multiline_string_outline(_font, from, help, HORIZONTAL_ALIGNMENT_CENTER, size.x - 40.0 - Tray.CLOSER * 2.0 - 10.0, points, -1, 6, Color(NIGHT, 0.7))
		draw_multiline_string(_font, from, help, HORIZONTAL_ALIGNMENT_CENTER, size.x - 40.0 - Tray.CLOSER * 2.0 - 10.0, points, -1, CREAM)


func _middle(text: String, box: Rect2, large: int, color: Color) -> void:
	var points := Paper.pt(large)
	while points > 10 and _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > box.size.x - 6.0:
		points -= 1
	draw_string(_font, Vector2(box.position.x, box.get_center().y + points * 0.32), text, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, points, color)
