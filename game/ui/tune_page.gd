class_name TunePage
extends Control
## Where the tune of a home is picked out: eight steps from left to right, and in each the eight bars of the marimba, the low
## ones at the bottom. A touch puts a note there, a finger drawn across writes a whole line of them, and a touch on a note
## takes it out. A step left empty lets the note before it ring on, which is drawn as its tail. It lies on the tray with the
## marimba in view above it. The rules are in core/home_tune.gd, and play/tune_play.gd opens it.

signal struck(bar: int)  ## A note was put there, so it is heard.
signal changed
signal hear
signal done
signal put_by(was: Array)  ## Another was asked for, and this is the one that was there.

const CREAM := Tray.RIM
const Models := preload("res://look/models/home/play.gd")
const SLIP := 12.0
const ROW := 19.0  ## Points from one bar to the next.
const BEAD := 10.0
const BUTTONS := ["hear", "undo", "clear", "other"]
const KEPT := 30  ## Steps back that can be taken.

var notes := []
var past := []  ## How it was before each change.
var others := []  ## Tunes kept by the fire (core/fire_band.gd). With any of them there is a fourth button, which brings the next.
var said := {}  ## The lines in words.json.
var help := ""
var step := -1  ## The one being heard, or -1.
var closing := false
var _down := false
var _on := ""
var _from := Vector2.ZERO
var _slid := 0.0
var _last := Vector2i(-1, -1)  ## The step and bar the finger was at.
var _was := []  ## The tune as the finger came down.
var _took := false  ## It came down on a note that was there already.
var _swell := []  ## How large each bead is just now.
var _shown := 0.0
var _safe := Vector2.ZERO
var _font := Paper.font("Alegreya", 700)


func _init(tune: Array, words: Dictionary, safe: Vector2) -> void:
	notes = tune
	said = words
	_safe = safe
	_swell.resize(HomeTune.STEPS)
	_swell.fill(0.0)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP


# --- Where things are ---------------------------------------------------------------------------------------------


## The lowest: Hear it, Undo, Clear, and Another if there is one.
func button_box(i: int) -> Rect2:
	var high := 48.0 * maxf(1.0, Paper.text)
	var wide := (size.x - Tray.PAD * 2.0 - 16.0) / 4.0
	var top := size.y - _safe.y - 12.0 - high
	if not others.is_empty():
		return Rect2(Tray.PAD + (wide + 16.0 / 3.0) * i, top, wide, high)
	return Rect2(Tray.PAD, top, wide * 2.0, high) if i == 0 else Rect2(Tray.PAD + wide * (i + 1) + 8.0 * i, top, wide, high)


func board() -> Rect2:
	var high := ROW * HomeTune.BARS + 8.0
	return Rect2(Tray.PAD, button_box(0).position.y - 10.0 - high, size.x - Tray.PAD * 2.0, high)


func column(i: int) -> Rect2:
	var wide := board().size.x / HomeTune.STEPS
	return Rect2(board().position + Vector2(wide * i, 0), Vector2(wide, board().size.y))


## The middle of a note.
func place(i: int, bar: int) -> Vector2:
	return Vector2(column(i).get_center().x, board().end.y - 4.0 - ROW * (bar + 0.5))


func tray_top() -> float:
	return board().position.y - Tray.LIP - 6.0


func closer() -> Vector2:
	return Tray.closer_at(size.x, tray_top())


## The step and the bar under a finger, or the nearest ones.
func under(at: Vector2) -> Vector2i:
	return Vector2i(clampi(floori((at.x - board().position.x) / column(0).size.x), 0, HomeTune.STEPS - 1), clampi(floori((board().end.y - 4.0 - at.y) / ROW), 0, HomeTune.BARS - 1))


# --- Touch --------------------------------------------------------------------------------------------------------


## Only the mouse that Godot makes out of the first finger: a touch arrives both ways.
func _gui_input(event: InputEvent) -> void:
	if closing:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press(event.position)
		elif _down:
			_down = false
			_lift(event.canceled)
	elif event is InputEventMouseMotion and _down:
		_slid = maxf(_slid, event.position.distance_to(_from))
		if _on == "board":
			_draw_to(event.position)
		elif _from.y > tray_top() and event.position.y - _from.y > Tray.PULLED:
			_down = false
			done.emit()


func _press(at: Vector2) -> void:
	_down = true
	_from = at
	_slid = 0.0
	_on = _at(at)
	if _on != "board":
		return
	help = ""
	_was = notes.duplicate()
	_last = under(at)
	_took = notes[_last.x] == _last.y
	if not _took:
		_put(_last)


func _at(at: Vector2) -> String:
	if at.distance_to(closer()) < Tray.CLOSER + 6.0 or at.y < tray_top():
		return "away"
	if board().grow(5).has_point(at):
		return "board"
	for i in BUTTONS.size() - int(others.is_empty()):
		if button_box(i).grow(4).has_point(at):
			return BUTTONS[i]
	return ""


func _put(to: Vector2i) -> void:
	notes[to.x] = to.y
	_swell[to.x] = 1.0
	struck.emit(to.y)


## A quick finger leaves no step out: those between get the bars between.
func _draw_to(at: Vector2) -> void:
	var to := under(at)
	if to == _last or _took and _slid < SLIP:
		return
	var from := _last
	_took = false
	var far := absi(to.x - from.x)
	for i in range(1, far):
		notes[from.x + signi(to.x - from.x) * i] = roundi(lerpf(from.y, to.y, i / float(far)))
	_last = to
	if notes[to.x] != to.y:
		_put(to)


func _lift(lost: bool) -> void:
	if _on == "board":
		if lost:
			notes.assign(_was)
			return
		if _took:
			notes[_last.x] = HomeTune.QUIET
		_changed_from(_was)
	elif _slid < SLIP and not lost:
		press(_on)


## One of the buttons.
func press(what: String) -> void:
	match what:
		"away": done.emit()
		"hear":
			if HomeTune.count(notes) > 0:
				hear.emit()
			else:
				help = said.empty
		"undo":
			if not past.is_empty():
				notes.assign(past.pop_back())
				help = ""
				changed.emit()
		"clear":
			if HomeTune.count(notes) > 0:
				var was := notes.duplicate()
				notes.fill(HomeTune.QUIET)
				help = said.cleared
				_changed_from(was)
		"other": _bring_next()


## The one after this among those that were kept. What was there goes in with them, so that none is lost by looking.
func _bring_next() -> void:
	var was := notes.duplicate()
	var at := others.find(was)
	if at < 0 and HomeTune.count(was) > 0:
		others.append(was)
		at = others.size() - 1
		put_by.emit(was)
	notes.assign(others[posmod(at + 1, others.size())])
	help = ""
	_changed_from(was)
	hear.emit()


func _changed_from(was: Array) -> void:
	if was == notes:
		return
	past.append(was.duplicate())
	if past.size() > KEPT:
		past.pop_front()
	changed.emit()


func _process(dt: float) -> void:
	_shown = move_toward(_shown, float(not closing), dt * 4.0)
	modulate.a = _shown
	for i in _swell.size():
		_swell[i] = 1.0 if i == step and notes[i] != HomeTune.QUIET else move_toward(_swell[i], 0.0, dt * 3.0)
	queue_redraw()


# --- Drawing ------------------------------------------------------------------------------------------------------


func _draw() -> void:
	Tray.lay(self, Rect2(0, tray_top(), size.x, size.y - tray_top()))
	_draw_board()
	var some := HomeTune.count(notes) > 0
	_button(0, said.hear, some, some)
	_button(1, said.undo, false, not past.is_empty())
	_button(2, said.clear, false, some)
	if not others.is_empty():
		_button(3, said.other, false, true)
	Glyphs.closer(self, closer(), "tick" if some else "down", _down and _on == "away" and _from.y > tray_top() - 60.0)
	if help != "":
		var points := Paper.pt(20)
		var wide := size.x - 40.0 - Tray.CLOSER * 2.0 - 10.0
		var high := _font.get_multiline_string_size(help, HORIZONTAL_ALIGNMENT_CENTER, wide, points).y
		var from := Vector2(20.0 if not Tray.left else 30.0 + Tray.CLOSER * 2.0, tray_top() - 14.0 - high + _font.get_ascent(points))
		draw_multiline_string_outline(_font, from, help, HORIZONTAL_ALIGNMENT_CENTER, wide, points, -1, 7, Color(Potting.NIGHT, 0.8))
		draw_multiline_string(_font, from, help, HORIZONTAL_ALIGNMENT_CENTER, wide, points, -1, CREAM)


## The bars lie across, each in its own colour and the high ones shorter, as on the marimba. So a note is told by its height
## and by its colour both.
func _draw_board() -> void:
	Tray.well(self, board())
	if step >= 0:
		draw_style_box(Paper.box(Color(CREAM, 0.13), 9), column(step).grow_individual(-1, -3, -1, -3))
	for bar in HomeTune.BARS:
		var y := place(0, bar).y
		var in_by := 9.0 + bar * 1.5
		draw_line(Vector2(board().position.x + in_by, y), Vector2(board().end.x - in_by, y), Color(_paint(bar), 0.34), 3.0, true)
	var wide := column(0).size.x
	for i in HomeTune.STEPS:
		if notes[i] == HomeTune.QUIET:
			continue
		var at := place(i, notes[i])
		var ink := _paint(notes[i])
		var long := 1
		while i + long < HomeTune.STEPS and notes[i + long] == HomeTune.QUIET:
			long += 1
		if long > 1:
			draw_line(at, at + Vector2(wide * (long - 1) + BEAD, 0), Color(ink, 0.75), 7.0, true)
			draw_circle(at + Vector2(wide * (long - 1) + BEAD, 0), 3.5, Color(ink, 0.75), true, -1.0, true)
		var r: float = BEAD + 3.0 * _swell[i]
		draw_circle(at, r, CREAM, true, -1.0, true)
		draw_circle(at, r - 2.4, ink, true, -1.0, true)


static func _paint(bar: int) -> Color:
	return Color(Models.BAR_COLORS[bar]).lightened(0.12)


func _button(i: int, text: String, lit: bool, can: bool) -> void:
	var box := button_box(i)
	Tray.well(self, box, lit, can and _down and _on == BUTTONS[i], 1.0 if can else 0.45)
	var points := Paper.pt(20 if i == 0 else 18)
	while points > Paper.LEAST and _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > box.size.x - 10.0:
		points -= 1
	draw_string(_font, Vector2(box.position.x, box.get_center().y + points * 0.32), text, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, points, Color(CREAM, 1.0 if can else 0.45))
