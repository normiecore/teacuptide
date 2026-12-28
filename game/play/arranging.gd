class_name ArrangingPage
extends Control
## Flowers seen close, on the workbench: a finger takes one out of the tray and lets it go where it should stand. A slide beside
## the pot turns it, a stem can be slid somewhere else, and a touch on one has it back in the satchel. It lies over the whole
## screen while somebody is at it. The rules are in core/arranging.gd, and play/flower_bench.gd stands it all on the bench.
##
## On the tray, from the top down: how many stems there are, how long the next will be, and what comes later as a shadow of
## itself. Then all that is picked, or the pots to choose from. Then the two buttons.

signal kept
signal done
signal another  ## They'd like to see the pots again.
signal chosen(i: int)  ## One of `pots`.
signal turned(by: float)  ## Points on the screen.
signal moved  ## What is in the finger isn't where it was.
signal placed(at: Vector3)  ## A stem has gone in.
signal extra(what: String)  ## Paper or a bow, for a bouquet.
signal lifted(id: String)  ## And one has come out.
signal other(job: String)  ## Another job at the same bench.

const CREAM := Potting.CREAM
const NIGHT := Potting.NIGHT
const DYE := Potting.DYE
const LEAST := Potting.LEAST
const SLIP := 11.0
const EACH := 76.0  ## Room for one kind of flower.
const ABOVE := 36.0  ## Points over the finger that a stem out of the tray is held, so that it can be seen.
const NAMES := {"tall": "Long", "short": "Short", "bend": "Bend"}
const DEEP := [0.0, 0.32, -0.32]  ## How far nearer or further than the last the next one stands, so that they don't all lean one way.

var stems := []
var rim := Vector2(0.4, 0.2)  ## See Arranging.mouth.
var pots := []  ## [{picture: Callable, name, stems}], while one is being chosen.
var choosing := false
var ids := []  ## What lies in the tray.
var most := 3
var total := 0
var steps := []  ## What comes later, from Arranging.ahead.
var tools := []  ## "tall", "short" and "bend", or none while there is nothing to choose.
var tool := "tall"
var swaps := true  ## Another pot can be taken.
var extras := []  ## "paper" and "bow" for a bouquet, which has no other pot.
var row: BenchJobs  ## The kinds of jobs at the bench, or nothing for a pot that was brought from the garden.
var said := {}
var help := ""
var counts := Callable()  ## What is picked to how many there are.
var picture := Callable()  ## And to its picture.
var put := Callable()  ## The stems as they should be from now on. Returns whether they are.
var project := Callable()  ## A point of the pot to the screen.
var ray := Callable()  ## A point on the screen to [from, way] in the pot's own space.
var buttons := Callable()  ## Draws the small round one for Undo, as at home.
var held := {}  ## The stem in the finger, standing where it would.
var closing := false
var _taken := -1  ## Which of the stems that is, or -1 for a new one.
var _off := Vector2.ZERO  ## From the finger to its head.
var _depth := 0.0
var _had := []  ## The stems as they were before each change, the last one last.
var _down := false
var _on := ""
var _of := ""
var _from := Vector2.ZERO
var _at := Vector2.ZERO
var _slid := 0.0
var _slide := 0.0
var _shown := 0.0
var _press := ""
var _safe := Vector2.ZERO
var _row := Control.new()
var _font := Paper.font("Alegreya", 700)


func _init(safe: Vector2) -> void:
	_safe = safe
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_row.clip_contents = true
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.draw.connect(_draw_row)
	add_child(_row)


## Another pot is on the bench, or the same one again.
func begin(now: Array, at_rim: Vector2) -> void:
	stems = now.duplicate(true)
	rim = at_rim
	choosing = false
	held = {}
	_had = []
	_slide = 0.0


func can_undo() -> bool:
	return not _had.is_empty() and not choosing


## The stems without the one that is in the finger.
func standing() -> Array:
	if _taken < 0 or held.is_empty():
		return stems
	var out := stems.duplicate()
	out.remove_at(_taken)
	return out


# --- Where things are ---------------------------------------------------------------------------------------------


func buttons_box() -> Rect2:
	return Rect2(12, size.y - _safe.y - 60.0, size.x - 24.0, 50.0)


func keep_box() -> Rect2:
	var all := buttons_box()
	var wide := clampf(_font.get_string_size("Keep it", HORIZONTAL_ALIGNMENT_LEFT, -1, Paper.pt(22)).x + 44.0, 138.0, all.size.x * 0.48)
	return Rect2(all.end.x - wide, all.position.y, wide, all.size.y)


func other_box() -> Rect2:
	return Rect2(buttons_box().position, Vector2(keep_box().position.x - 24.0, 50.0))


## Paper on the left and the bow beside it, where a pot has "Another pot".
func extra_box(i: int) -> Rect2:
	var all := other_box()
	var wide := (all.size.x - 8.0) * 0.5
	return Rect2(all.position + Vector2((wide + 8.0) * i, 0), Vector2(wide, all.size.y))


func row_box() -> Rect2:
	return Rect2(0, buttons_box().position.y - 94.0, size.x, 86.0)


func slot(i: int) -> Rect2:
	return Rect2(12.0 + EACH * i - _slide, row_box().position.y + 1.0, EACH - 6.0, 84.0)


func strip_box() -> Rect2:
	return Rect2(12, row_box().position.y - 52.0, size.x - 24.0, 44.0)


## Over all of that, the kinds.
func jobs_box() -> Rect2:
	var high := row.high() if row else 0.0
	return Rect2(10, strip_box().position.y - high, size.x - 20.0, high)


func ask_box() -> Rect2:
	return Rect2(strip_box().end.x - 44.0, strip_box().position.y, 44, 44)


func tool_box(i: int) -> Rect2:
	return Rect2(ask_box().position.x - 6.0 - _each() * (tools.size() + _steps_shown() - i), strip_box().position.y, _each() - 3.0, 44)


## Room for one of them. A narrow phone has less.
func _each() -> float:
	return minf(58.0, (strip_box().size.x - 50.0 - 56.0) / 4.0) if not tools.is_empty() else 58.0


## What comes later. The nearest says how many more.
func step_box(i: int) -> Rect2:
	return Rect2(ask_box().position.x - 6.0 - _each() * (_steps_shown() - i), strip_box().position.y, _each() - 3.0, 44.0)


func _steps_shown() -> int:
	return mini(steps.size(), 1 if not tools.is_empty() else 2)


func tray_top() -> float:
	return jobs_box().position.y - Tray.LIP - 4.0


func closer() -> Vector2:
	return Tray.closer_at(size.x, tray_top())


func undo_middle() -> Vector2:
	return closer() + Vector2(0, -88.0 - 10.0 * (Paper.text - 0.85))


func many() -> int:
	return pots.size() if choosing else ids.size()


func _farthest() -> float:
	return maxf(0.0, many() * EACH + 18.0 - size.x)


# --- Touch --------------------------------------------------------------------------------------------------------


## Only the mouse that Godot makes out of the first finger: a touch arrives both ways.
func _gui_input(event: InputEvent) -> void:
	if closing:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_begin(event.position)
		elif event.canceled:  # The phone has taken the finger away. Whatever was in it is where it was.
			_let_go()
			_down = false
		elif _down:
			_end(event.position)
	elif event is InputEventMouseMotion and _down:
		_move(event.position, event.relative)


func _begin(at: Vector2) -> void:
	_down = true
	_from = at
	_at = at
	_slid = 0.0
	_of = ""
	_press = ""
	if at.distance_to(closer()) < Tray.CLOSER + 6.0:
		_on = "close"
	elif can_undo() and at.distance_to(undo_middle()) < Arrange.SIZE + 7.0:
		_on = "undo"
	elif at.y < tray_top():
		_taken = stem_at(at) if not choosing else -1
		_on = "stem" if _taken >= 0 else "world"
	elif row and jobs_box().has_point(at):
		_on = "jobs"
	elif row_box().has_point(at):
		_on = "row"
		for i in many():
			if slot(i).has_point(at):
				_of = str(i)
	elif strip_box().grow(3).has_point(at):
		_on = "strip"
	elif not choosing and keep_box().grow(4).has_point(at):
		_on = "keep"
	elif not choosing and not extras.is_empty() and other_box().has_point(at):
		_on = extras[int(extra_box(1).grow(4).has_point(at))]
	elif not choosing and swaps and other_box().grow(4).has_point(at):
		_on = "other"
	else:
		_on = "tray"
	_press = _on


func _move(at: Vector2, by: Vector2) -> void:
	_at = at
	_slid = maxf(_slid, at.distance_to(_from))
	if _slid < SLIP * 0.6:
		return
	if not held.is_empty():
		_carry()
		return
	match _on:
		"row":
			var up := _from - at
			if not choosing and _of != "" and up.y > SLIP and up.y > absf(up.x) * 0.9:
				_take_up(ids[int(_of)])
			elif at.y - _from.y > Tray.PULLED and at.y - _from.y > absf(at.x - _from.x) * 1.2:
				_pull_down()
			else:
				_slide = clampf(_slide - by.x, 0.0, _farthest())
		"stem":
			var s: Dictionary = stems[_taken]
			held = s.duplicate()
			_off = (project.call(Arranging.path(rim, s)[3]) as Vector2) - _from
			_depth = _depth_of(Arranging.path(rim, s)[3])
			_carry()
		"world":
			turned.emit(by.x)
		"jobs" when absf(at.x - _from.x) >= absf(at.y - _from.y):
			row.slide(by.x, jobs_box(), _from)
		"strip", "tray", "keep", "other", "paper", "bow", "jobs":
			if at.y - _from.y > Tray.PULLED and at.y - _from.y > absf(at.x - _from.x) * 1.2:
				_pull_down()


func _pull_down() -> void:
	_down = false
	_press = ""
	done.emit()


## One of the flowers in the tray comes along with the finger.
func _take_up(id: String) -> void:
	if not _has_room(id):
		_on = "tray"
		return
	_taken = -1
	_off = Vector2(0, -ABOVE)
	_depth = 0.0
	held = Arranging.stem(id, 0.0, 0.0, 0.3, Arranging.nod_of(id))
	help = ""
	_carry()


func _has_room(id: String) -> bool:
	if stems.size() >= most:
		help = "%s %s" % [says_full(), said.get("fl_have_back", "")]
		return false
	if counts.call(id) < 1:
		help = said.get("fl_no_more", "")
		return false
	return true


## How many it holds, and when that will be more.
func says_full() -> String:
	var left := Arranging.until_more(total)
	return (said.fl_full if left.is_empty() else said.fl_full_next).format({"n": most, "more": left.get("holds", 0), "left": left.get("left", 0)})


## All that is ahead of them with the numbers, and how far they are.
func says_about() -> String:
	var line: String = said.fl_about_all if most >= 9 else said.fl_about_nine if most >= 5 else said.fl_about_five
	if not Arranging.at_least(total, Arranging.PAPER):
		line += " " + said.fl_about_paper
	if total > 0:
		line += " " + said.fl_so_far
	return line.format({"n": total, "holds": most, "five": Arranging.opens(Arranging.GREEN), "nine": Arranging.opens(Arranging.NINE), "paper": Arranging.opens(Arranging.PAPER)})


## Whether what is in the finger would go back to the satchel if it were let go now.
func over_tray() -> bool:
	return _at.y > tray_top() + 8.0


func _carry() -> void:
	if over_tray():
		moved.emit()
		return
	var head: Variant = point_at(_at + _off, _depth if _taken >= 0 else NAN)
	if head == null:
		return
	if tool == "bend" and _taken >= 0:
		held = Arranging.bent_to(rim, stems[_taken], head)
	else:
		var was: float = held.bend if _taken >= 0 else 0.85 if tool == "bend" else Arranging.nod_of(held.id)
		held = Arranging.to_reach(rim, held.id, head, Arranging.SHORT if tool == "short" else Arranging.TALL, was, held.turn)
	moved.emit()


## How far a point is on this side of the pot's middle, for whoever looks.
func _depth_of(p: Vector3) -> float:
	var way: Vector3 = ray.call(size * 0.5)[1]
	return Vector2(p.x, p.z).dot(-Vector2(way.x, way.z).normalized())


## The point over the pot that a finger is on: straight across from the eye, or level with the rim for a finger lower than that,
## which brings a flower to hang over the front. `depth` is how much nearer than the middle it stands, or NAN for a new one.
func point_at(at: Vector2, depth := NAN) -> Variant:
	var sight: Array = ray.call(at)
	var from: Vector3 = sight[0]
	var way: Vector3 = sight[1]
	var flat := Vector2(way.x, way.z)
	if flat.length() < 0.01:
		return null
	var ahead := flat.normalized()
	var over := func(near: float) -> Vector3: return from + way * ((-near - Vector2(from.x, from.z).dot(ahead)) / flat.length())
	var p: Vector3 = over.call(0.0 if is_nan(depth) else depth)
	if is_nan(depth):
		var aside := absf(Vector2(p.x, p.z).dot(ahead.orthogonal()))
		p = over.call(DEEP[stems.size() % DEEP.size()] * minf(aside, 0.3))
	var level := rim.x + 0.03
	if p.y < level and absf(way.y) > 0.02:
		p = from + way * ((level - from.y) / way.y)
	return p


## Which stem is under a finger, its head first, or -1.
func stem_at(at: Vector2) -> int:
	var best := -1
	var near := 27.0
	for i in stems.size():
		var line := Arranging.path(rim, stems[i]).map(func(p: Vector3) -> Vector2: return project.call(p))
		var gap := at.distance_to(line[3])
		for k: int in [1, 2]:  # The stalk is thin, so a finger has to be nearer to it.
			gap = minf(gap, at.distance_to(Geometry2D.get_closest_point_to_segment(at, line[k], line[k + 1])) + 14.0)
		if gap < near:
			near = gap
			best = i
	return best


func _let_go() -> void:
	held = {}
	_taken = -1
	_press = ""
	moved.emit()


func _end(at: Vector2) -> void:
	_down = false
	_at = at
	_press = ""
	if not held.is_empty():
		var s := held
		var i := _taken
		var away := over_tray()
		_let_go()
		if away:
			if i >= 0:
				lift(i)
		elif i >= 0:
			var now := stems.duplicate(true)
			now[i] = s
			_change(now)
			placed.emit(Arranging.path(rim, s)[3])
		else:
			add(s)
		return
	if _slid >= SLIP:
		_taken = -1
		return
	match _on:
		"close", "world":
			if _on == "close" or not _is_on_pot(at):
				done.emit()
		"undo": undo()
		"jobs":
			var to := row.at(at, jobs_box())
			if to != "":
				other.emit(to)
		"stem": lift(_taken)
		"keep": kept.emit()
		"other": another.emit()
		"paper", "bow": extra.emit(_on)
		"row" when _of != "":
			if choosing:
				chosen.emit(int(_of))
			elif _has_room(ids[int(_of)]):
				add(Arranging.next_place(stems, ids[int(_of)], tool == "short"))
				help = said.get("fl_slide_it", "")
		"strip": _touch_strip(at)
	_taken = -1


func _is_on_pot(at: Vector2) -> bool:
	if choosing:
		return false
	var foot: Vector2 = project.call(Vector3.ZERO)
	var top: Vector2 = project.call(Vector3(0, rim.x, 0))
	return at.distance_to(Geometry2D.get_closest_point_to_segment(at, foot, top)) < 70.0


func _touch_strip(at: Vector2) -> void:
	if ask_box().grow(3).has_point(at):
		help = says_about()
		return
	if choosing:
		return
	for i in tools.size():
		if tool_box(i).grow(2).has_point(at):
			tool = tools[i]
			help = said.get("fl_" + tool, "")
			return
	for i in _steps_shown():
		if step_box(i).grow(2).has_point(at):
			help = (said.get("fl_step_" + steps[i].id, "") as String).format({"n": maxi(1, int(steps[i].opens) - total)})


## Puts one in, just as it is given.
func add(s: Dictionary) -> void:
	if _change(stems + [s]):
		placed.emit(Arranging.path(rim, s)[3])


## One comes out again.
func lift(i: int) -> void:
	if i < 0 or i >= stems.size():
		return
	var id: String = stems[i].id
	var now := stems.duplicate(true)
	now.remove_at(i)
	if _change(now):
		lifted.emit(id)


func undo() -> void:
	if _had.is_empty():
		return
	var was: Array = _had.pop_back()
	if put.call(was):
		stems = was
		moved.emit()


func _change(now: Array) -> bool:
	if not put.call(now):
		return false
	_had.append(stems)
	stems = now
	help = ""
	moved.emit()
	return true


func _process(dt: float) -> void:
	_shown = move_toward(_shown, float(not closing), dt * 4.0)
	modulate.a = _shown
	_slide = clampf(_slide, 0.0, _farthest())
	_row.position = row_box().position
	_row.size = row_box().size
	_row.queue_redraw()
	queue_redraw()


# --- Drawing ------------------------------------------------------------------------------------------------------


func _draw() -> void:
	Tray.lay(self, Rect2(0, tray_top(), size.x, size.y - tray_top()))
	Glyphs.closer(self, closer(), "down", _press == "close")
	if row:
		row.draw(self, jobs_box(), "flowers", tray_top())
	_draw_strip()
	if not choosing:
		for i in extras.size():
			Tray.well(self, extra_box(i), false, _press == extras[i])
			_words({"paper": "Paper", "bow": "Bow"}[extras[i]], extra_box(i), 20)
		if swaps and extras.is_empty():
			Tray.well(self, other_box(), false, _press == "other")
			_words("Another pot", other_box(), 19)
		Tray.well(self, keep_box(), true, _press == "keep")
		_words("Keep it", keep_box(), 22)
	if can_undo() and not closing:
		buttons.call(self, [{"kind": "back", "says": "Undo", "at": undo_middle(), "press": float(_press == "undo")}])
	if help != "":
		var points := Paper.pt(20)
		var wide := size.x - 50.0 - Tray.CLOSER * 2.0
		var high := _font.get_multiline_string_size(help, HORIZONTAL_ALIGNMENT_CENTER, wide, points).y
		var from := Vector2(30.0 + Tray.CLOSER * 2.0 if Tray.left else 20.0, tray_top() - 14.0 - high + _font.get_ascent(points))
		draw_multiline_string_outline(_font, from, help, HORIZONTAL_ALIGNMENT_CENTER, wide, points, -1, 6, Color(NIGHT, 0.7))
		draw_multiline_string(_font, from, help, HORIZONTAL_ALIGNMENT_CENTER, wide, points, -1, CREAM)
	if not held.is_empty() and over_tray():  # It is only a picture until it is over the pot.
		var shown: Texture2D = picture.call(held.id)
		if shown:
			draw_texture_rect(shown, Rect2(_at + Vector2(-32, -32.0 - ABOVE), Vector2.ONE * 64.0), false)


func _draw_strip() -> void:
	var box := strip_box()
	if choosing:
		_words(said.get("fl_which", ""), Rect2(box.position, Vector2(ask_box().position.x - box.position.x - 6.0, 44)), 19, HORIZONTAL_ALIGNMENT_LEFT)
	else:
		var wide := (tool_box(0) if not tools.is_empty() else step_box(0) if _steps_shown() > 0 else ask_box()).position.x - box.position.x - 4.0
		_words(("%d of %d" if not tools.is_empty() else "%d of %d stems") % [stems.size(), maxi(most, stems.size())], Rect2(box.position, Vector2(wide, 44)), 19, HORIZONTAL_ALIGNMENT_LEFT)
		for i in tools.size():
			Tray.well(self, tool_box(i), tools[i] == tool)
			_words(NAMES[tools[i]], tool_box(i), 16)
		for i in _steps_shown():
			var at := Vector2(step_box(i).get_center().x, box.position.y + 16.0)
			draw_step(self, steps[i].id, at, Color(NIGHT, 0.85))
			if i == 0:
				var points := clampi(Paper.pt(13), LEAST, 14)
				draw_string(_font, Vector2(at.x - 27.0, box.end.y - 1.0), "%d more" % maxi(1, int(steps[i].opens) - total), HORIZONTAL_ALIGNMENT_CENTER, 54, points, Color(CREAM, 0.9))
	Tray.well(self, ask_box())
	draw_string(_font, Vector2(ask_box().position.x, ask_box().get_center().y + 8.0), "?", HORIZONTAL_ALIGNMENT_CENTER, 44, 24, CREAM)


func _draw_row() -> void:
	var off := -_row.position
	for i in many():
		var box := Rect2(slot(i).position + off, slot(i).size)
		if box.end.x < 0.0 or box.position.x > size.x:
			continue
		var shown: Texture2D = pots[i].picture.call() if choosing else picture.call(ids[i])
		var n: int = 1 if choosing else counts.call(ids[i]) - int(not held.is_empty() and _taken < 0 and held.id == ids[i])
		var faint := 1.0 if n > 0 else 0.45
		Tray.well(_row, box, _press == "row" and _of == str(i) or not held.is_empty() and not choosing and held.id == ids[i])
		var side := 56.0 if not choosing else 60.0
		if shown:
			_row.draw_texture_rect(shown, Rect2(box.position + Vector2((box.size.x - side) * 0.5, 3), Vector2.ONE * side), false, Color(1, 1, 1, faint))
		var says: String = pots[i].name if choosing else str(n)
		var points := mini(Paper.pt(17), 20)
		while points > LEAST and _font.get_string_size(says, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > box.size.x - 6.0:
			points -= 1
		_row.draw_string(_font, box.position + Vector2(0, 77), says, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, points, Color(CREAM, faint))


func _words(text: String, box: Rect2, large: int, how := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var points := Paper.pt(large)
	while points > LEAST and _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > box.size.x - 6.0:
		points -= 1
	draw_string(_font, Vector2(box.position.x, box.get_center().y + points * 0.32), text, how, box.size.x, points, CREAM)


## The shape of something that comes later.
static func draw_step(on: CanvasItem, id: String, at: Vector2, color: Color) -> void:
	match id:
		Arranging.GREEN:  # A fern.
			on.draw_line(at + Vector2(0, 14), at + Vector2(2, -12), color, 2.0, true)
			for i in 4:
				for s: float in [-1.0, 1.0]:
					var from := at + Vector2(0.4 * i, 9.0 - i * 6.0)
					on.draw_line(from, from + Vector2(s * (12.0 - i * 2.2), -6.0), color, 3.4 - i * 0.4, true)
		Arranging.CUT:  # A pair of scissors.
			for s: float in [-1.0, 1.0]:
				on.draw_line(at + Vector2(s * 6.0, 5.0), at + Vector2(-s * 6.0, -13.0), color, 3.0, true)
				on.draw_arc(at + Vector2(s * 7.0, 9.0), 4.4, 0.0, TAU, 20, color, 2.4, true)
		Arranging.PAPER:  # A bow.
			for s: float in [-1.0, 1.0]:
				on.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -2), at + Vector2(s * 15.0, -11), at + Vector2(s * 15.0, 5)]), color)
				on.draw_line(at, at + Vector2(s * 8.0, 14), color, 3.4, true)
			on.draw_circle(at + Vector2(0, -2), 4.4, color, true, -1.0, true)
		Arranging.NINE:  # A pot full of them.
			on.draw_colored_polygon(PackedVector2Array([at + Vector2(-10, 3), at + Vector2(10, 3), at + Vector2(6, 15), at + Vector2(-6, 15)]), color)
			for spot: Vector2 in [Vector2(-11, -4), Vector2(0, -11), Vector2(11, -4)]:
				on.draw_line(at + Vector2(0, 4), at + spot, color, 2.0, true)
				on.draw_circle(at + spot, 5.0, color, true, -1.0, true)
		_:  # A shell.
			var fan := PackedVector2Array([at + Vector2(0, 13)])
			for i in 13:
				var a := lerpf(-1.15, 1.15, i / 12.0)
				fan.append(at + Vector2(sin(a), -cos(a)) * (23.0 + 1.4 * cos(i * PI)) + Vector2(0, 11))
			on.draw_colored_polygon(fan, color)
