class_name BenchJobs
extends Control
## The workbench as somebody comes to it: the bench with nothing on it, and on the tray a picture of each thing that can be
## done here, under the kind it is of. A touch on one opens the tray for that one thing, and Back there leads here again.
## Most of them open play/making.gd (core/workshop.gd has the rules). Three have a page of their own: "find"
## (play/cleaning.gd), "flowers" (play/flower_bench.gd) and "plate" (play/pastimes/mending.gd).
##
## Another thing to do at the bench: give it a name and a kind here, put it in the list in play/home/craft.gd, give it a
## picture there, and open it there.

signal done
signal picked(job: String)

const NAMES := {"feeder": "Feeder", "channel": "Channel", "shelter": "Shelter", "lamp": "Lamp", "bell": "Bell", "glasshouse": "Glasshouse", "soap": "Soap",
	"find": "Lump", "plate": "Plate", "flowers": "Arrange"}
const LONG := {"flowers": "Arrange flowers"}  ## Where it stands in a sentence, without its kind over it.
const KINDS := {"garden": ["feeder", "channel", "shelter", "glasshouse"], "flowers": ["flowers"], "house": ["lamp", "bell", "soap"], "mending": ["find", "plate"]}
const CALLED := {"garden": "Garden", "house": "House", "flowers": "Flowers", "mending": "Mending"}
const ACROSS := 5  ## So many in a row. A kind is never cut in two, and no kind has more than that.
const GAP := 6.0
const APART := 14.0  ## Between two kinds.
const SLIP := 12.0
const PICTURE := 46.0

var ids := []
var shadow := ""  ## One that can't be done yet. It lies there as a shadow, and a touch says what opens it.
var names := {}  ## What to call one of them just now, such as the find by its own name.
var picture := Callable()  ## A job to its picture.
var help := ""
var closing := false
var rows := []  ## The kinds that lie in each row.
var _along := 0.0  ## How far they have been pulled along, where words are too large for all to fit.
var _on := ""
var _down := false
var _from := Vector2.ZERO
var _slid := 0.0
var _shown := 0.0
var _safe := Vector2.ZERO


func _init(of: Array, safe: Vector2, still_shut := "") -> void:
	ids = of
	shadow = still_shut
	_safe = safe
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	for kind: String in KINDS:
		if _in(kind).is_empty():
			continue
		if rows.is_empty() or _count(rows[-1]) + _in(kind).size() > ACROSS:
			rows.append([])
		rows[-1].append(kind)


func _in(kind: String) -> Array:
	return KINDS[kind].filter(func(job: String) -> bool: return job in ids)


func _count(row: Array) -> int:
	return row.reduce(func(n: int, kind: String) -> int: return n + _in(kind).size(), 0)


func name_of(job: String) -> String:
	return names.get(job, NAMES[job])


# --- Where things are ---------------------------------------------------------------------------------------------


func _wide() -> float:
	return (size.x - BenchTray.PAD * 2.0 - GAP * (ACROSS - 2) - APART) / ACROSS * maxf(1.0, Paper.text)


func _heading() -> float:
	return Paper.pt(15) + 7.0


func _high() -> float:
	return PICTURE + Paper.pt(15) + 10.0


## Where one of them lies, or nothing if it isn't here.
func box(job: String) -> Rect2:
	for r in rows.size():
		var x := BenchTray.PAD - _along
		for kind: String in rows[r]:
			for each: String in _in(kind):
				if each == job:
					return Rect2(x, _bottom() - (_high() + _heading()) * (rows.size() - r) + _heading() - GAP * (rows.size() - 1 - r), _wide(), _high())
				x += _wide() + GAP
			x += APART - GAP
	return Rect2()


func _bottom() -> float:
	return size.y - _safe.y - 6.0


func _farthest() -> float:
	var end := 0.0
	for job: String in ids:
		end = maxf(end, box(job).end.x + _along)
	return maxf(0.0, end + BenchTray.PAD - size.x)


func tray_top() -> float:
	return _bottom() - (_high() + _heading()) * rows.size() - GAP * (rows.size() - 1) - BenchTray.LIP


func closer() -> Vector2:
	return Tray.closer_at(size.x, tray_top())


## Slides along until this one can be seen.
func bring(job: String) -> void:
	var there := box(job)
	if there.end.x > size.x - 4.0:
		_along += there.end.x - size.x + BenchTray.PAD
	elif there.position.x < 4.0:
		_along += there.position.x - BenchTray.PAD
	_along = clampf(_along, 0.0, _farthest())


# --- Touch --------------------------------------------------------------------------------------------------------


## Only the mouse that Godot makes out of the first finger: a touch arrives both ways.
func _gui_input(event: InputEvent) -> void:
	if closing:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_down = true
			_from = event.position
			_slid = 0.0
			_on = _what_is_at(event.position)
		elif event.canceled:
			_down = false
		elif _down:
			_end()
	elif event is InputEventMouseMotion and _down:
		_slid = maxf(_slid, event.position.distance_to(_from))
		if _slid < SLIP * 0.5 or _from.y <= tray_top():
			return
		var by: Vector2 = event.position - _from
		if by.y > Tray.PULLED and by.y > absf(by.x):
			_down = false
			done.emit()
		else:
			_along = clampf(_along - event.relative.x, 0.0, _farthest())


func _what_is_at(at: Vector2) -> String:
	if at.y < tray_top():
		return "away"
	for job: String in ids:
		if box(job).grow(GAP * 0.5).has_point(at):
			return job
	return ""


func _end() -> void:
	_down = false
	if _slid >= SLIP:
		return
	if _on == "away":
		done.emit()
	elif _on != "":
		picked.emit(_on)


func _process(dt: float) -> void:
	_shown = move_toward(_shown, float(not closing), dt * 4.0)
	modulate.a = _shown
	queue_redraw()


# --- Drawing ------------------------------------------------------------------------------------------------------


func _draw() -> void:
	Tray.lay(self, Rect2(0, tray_top(), size.x, size.y - tray_top()))
	for row: Array in rows:
		for kind: String in row:
			var first := box(_in(kind)[0])
			var last := box(_in(kind)[-1])
			BenchTray.word(self, CALLED[kind], Rect2(first.position.x + 3.0, first.position.y - _heading(), last.end.x - first.position.x, _heading()), 15, BenchTray.FAINT, HORIZONTAL_ALIGNMENT_LEFT)
			for job: String in _in(kind):
				_draw_one(job)
	if _farthest() > 0.0:
		Tray.fade(self, tray_top(), tray_top() + Tray.CORNER, _bottom(), size.x, _along > 2.0, _along < _farthest() - 2.0)
	Glyphs.closer(self, closer(), "down", _down and _on == "away")
	BenchTray.say(self, help, tray_top())


func _draw_one(job: String) -> void:
	var there := box(job)
	if there.end.x < 0.0 or there.position.x > size.x:
		return
	var shut := job == shadow
	Tray.well(self, there, false, _down and _on == job and _slid < SLIP, 0.45 if shut else 1.0)
	var shown: Texture2D = picture.call(job)
	if shown:
		draw_texture_rect(shown, Rect2(there.get_center().x - PICTURE * 0.5, there.position.y + 3.0, PICTURE, PICTURE), false, Color(0.02, 0.09, 0.12, 0.75) if shut else Color.WHITE)
	BenchTray.word(self, name_of(job), Rect2(there.position.x, there.position.y + PICTURE + 3.0, there.size.x, there.size.y - PICTURE - 5.0), 15, Color(Tray.RIM, 0.62) if shut else Tray.RIM)
