class_name HopePage
extends CrabBook
## The list of quests. It opens out of the line that shows the one at hand (ui/guide_note.gd): downwards when that is at the
## top of the screen, and upwards when the player has it at the bottom. The world goes on behind it, under a shade that thins
## out to nothing, and a touch on the world closes it.
##
## One side is the island's: the quests of the place they are at first, then the other places. The other is the home's: whoever
## lives there and would like something, and what the player picked, as steps under one heading. What there is comes from
## core/tasks.gd, whose it is and what stands under it from core/quests.gd, and what the buttons do from play/hopes.gd.
## A touch on one unrolls its steps, and a touch on a step opens the thing it is about, or goes there.

const SIGN := 46.0
const INDENT := 58  ## Where the words begin, beside the face.
const TICK := 22.0
const SHADE := Color("0f313d")
const THICK := 0.90  ## How much of the world the shade takes away where the words begin,
const THIN := 0.80  ## and where they end.
const FADE := 72.0  ## Points in which it thins out from there.
const MOST := 0.80  ## Of the screen, at most.
const QUICK := 0.3
const STORY := "story"
const NOW := "now"  ## The id of what is at hand and is no task, such as something to water.

static var left_on := STORY  ## The side it was left on away from home, for as long as the game is open.

var side := STORY
var _unrolled := ""  ## The id of the one whose steps show.
var _first := {}  ## What the line showed when it was opened, as a task. It comes first.
var _folds := {}  ## What has been unfolded at the end: "places", "done".
var _fresh := []  ## Ids of those that had never been on the page when it was opened.
var _list: VBoxContainer
var _steps_shown: Control  ## The steps of that one.
var _shade: Control
var _by_line := false
var _by_side := ""  ## The side it opened on then. What the line says stands there, whichever side it belongs to.
var _low := false  ## It is at the bottom of the screen.
var _reach := 0.0  ## Where the words end, or begin if it is low.
var _back_to := Callable()
var _back_says := "Back"
var _age := 0.0  ## Seconds since it opened. The second of two quick touches on the line must not land on it.


## `first` is what it opens at, or {}. With `by_line` the line for what is at hand was touched: then it opens on the home's
## side at home, and elsewhere where it was left.
func _init(from: CrabPlay, safe: Vector2, first := {}, back := Callable(), by_line := false) -> void:
	_by_line = by_line
	_low = from.game.hud.note.low
	_first = first
	_back_to = back
	if not first.is_empty():
		_unrolled = Quests.HOME if Quests.is_for_home(first) else str(first.id)
		side = Tasks.HOME if first.place == Tasks.HOME else STORY
	if by_line:
		side = left_on if from.game.sim.ashore else Tasks.HOME
		_by_side = side
	elif first.is_empty() and from.game.mode == from.game.Mode.HOME:
		side = Tasks.HOME
	super(from, "kinds", safe)
	modulate.a = 0.0


func _behind() -> Control:
	_shade = Control.new()
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.draw.connect(func() -> void:
		var wide := _shade.size.x
		var solid := Color(SHADE, THICK)
		var end := Color(SHADE, THIN)
		var away := Color(SHADE, 0.0)
		var from := _shade.size.y if _low else 0.0
		var gone := _reach - FADE if _low else _reach + FADE
		for part: Array in [[from, _reach, solid, end], [_reach, gone, end, away]]:
			_shade.draw_polygon([Vector2(0, part[0]), Vector2(wide, part[0]), Vector2(wide, part[1]), Vector2(0, part[1])], [part[2], part[2], part[3], part[3]]))
	return _shade


## The world behind it goes on, in its own light.
func _enter_tree() -> void:
	pass


func _exit_tree() -> void:
	pass


func _process(dt: float) -> void:
	_age += dt
	if not visible and play.game.hud._sheet == null and not play.game.postcards.is_open():
		visible = true
	_fit()
	modulate.a = 1.0 if play.game.hud.still else move_toward(modulate.a, 1.0, dt * 6.0)


## It is as tall as what is on it, up to a point, and slides beyond that.
func _fit() -> void:
	if not is_instance_valid(_list) or size.y <= 0.0:
		return
	var inner: float = _list.get_combined_minimum_size().y
	var tall := minf(_whole.get_combined_minimum_size().y + inner, size.y * MOST - (_safe.y if _low else _safe.x))
	var over := int(_safe.x) + 8
	var under := int(_safe.y) + 6
	if _low:
		over = int(size.y - under - tall)
	else:
		under = int(size.y - over - tall)
	var reach := float(over) - 10.0 if _low else size.y - under + 4.0
	if reach == _reach:
		return
	_reach = reach
	_edge.add_theme_constant_override("margin_top", over)
	_edge.add_theme_constant_override("margin_bottom", under)
	_shade.queue_redraw()


## A touch on the world, where the shade has thinned out.
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and is_world(event.position) and _age > QUICK:
		play.game.sound.play("tap")
		play.close_book.call_deferred()


func is_world(at: Vector2) -> bool:
	return at.y < _reach if _low else at.y > _reach


func _answer(text: String, action: Callable, size := 21) -> Button:
	return super(text, func() -> void:
		if _age > QUICK:
			action.call(), size)


func _words(text: String, size: int, color := CREAM, middle := true) -> Label:
	var l := super(text, size, color, middle)
	l.add_theme_constant_override("line_spacing", -roundi(0.22 * Paper.pt(size)))  # Lines that belong together stand together.
	return l


func _said() -> Dictionary:
	return play.game.words.mind


# --- The whole of it ----------------------------------------------------------------------------------------------


func show_kinds() -> void:
	_lay(false)


## With what is finished unfolded.
func show_mine() -> void:
	_lay(true)
	_scroll_to.call_deferred(1000000)


func _heading(_here_now_: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var here := _begins()
	var title := _words(_said().home if side == Tasks.HOME else (play.game.content.name_of(here) if here != "" else _said().island), 25, CREAM, false)
	title.add_theme_font_size_override("font_size", mini(Paper.pt(25), 28))  # Beside the two sides, on one line.
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if play.game.travel.can_map():
		row.add_child(_place_button(title))
	else:
		row.add_child(title)
	var both := PanelContainer.new()
	var round := Paper.box(Color(Tray.WELL, 0.9), 24, 1, 3)
	round.border_color = Color(CREAM, 0.4)
	both.add_theme_stylebox_override("panel", round)
	both.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var pair := HBoxContainer.new()
	pair.add_theme_constant_override("separation", 0)
	both.add_child(pair)
	for t: Array in [[STORY, _said().story], [Tasks.HOME, _said().home_side]]:
		var b := _answer(t[1], func() -> void:
			side = t[0]
			if play.game.sim.ashore:
				left_on = side
			_folds.clear()
			_lay(false), 17)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		b.custom_minimum_size = Vector2(66, 44)
		_pill(b, t[0] == side)
		b.set_meta("side", t[0])
		pair.add_child(b)
	var under: bool = Paper.text > 1.1 and play.game.travel.can_map()  # Large words, with the map before them, need the whole line.
	if not under:
		row.add_child(both)
	if not _low:  # Settings is where it always is.
		var cog := _answer("", func() -> void:
			play.close_book()
			play.game.open_settings())
		cog.set_meta("says", "Settings")
		cog.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		cog.custom_minimum_size = Vector2(48, 48)
		cog.draw.connect(func() -> void:
			Glyphs.put(cog, "cog", cog.size * 0.5)
			var picture: Texture2D = play.game.hud.thumbs.get("settings")
			if picture:
				cog.draw_texture_rect(picture, Rect2(cog.size * 0.5 - Vector2.ONE * 21.0, Vector2.ONE * 42.0), false))
		row.add_child(cog)
	_column.add_child(row)
	if under:
		both.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		_column.add_child(both)


## The name of the place opens the map, and a small one stands before it to say so.
func _place_button(title: Label) -> Control:
	var both := MarginContainer.new()
	both.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	both.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var b := _answer("", play.game.travel.open_map)
	b.set_meta("says", play.game.words.steps.map.open)
	b.custom_minimum_size = Vector2(0, 48)
	b.draw.connect(func() -> void:
		var at := Vector2(17, b.size.y * 0.5)
		Glyphs.put(b, "round", at, 17.0 / Tray.CLOSER)
		Glyphs.mark(b, "map", at, 8.0, CREAM, Glyphs.GLAZE))
	both.add_child(b)
	var beside := MarginContainer.new()
	beside.mouse_filter = Control.MOUSE_FILTER_IGNORE
	beside.add_theme_constant_override("margin_left", 41)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	beside.add_child(title)
	both.add_child(beside)
	return both


## Cream with dark words for what is chosen or comes next, so that it differs in more than colour from bare words.
func _pill(b: Button, lit: bool) -> void:
	for state: String in ["normal", "hover", "focus", "disabled", "pressed", "hover_pressed"]:
		var box := Paper.box(CREAM if lit else Color(CREAM, 0.0 if not state.contains("pressed") else 0.18), 21, 0, 0)
		box.content_margin_left = 14
		box.content_margin_right = 14
		if lit and state.contains("pressed"):
			box.bg_color = CREAM.darkened(0.12)
		b.add_theme_stylebox_override(state, box)
	for state: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(state, Tray.WELL if lit else CREAM)


func _lay(done: bool) -> void:
	var from := _scrolled()
	_clear()
	if done:
		_folds.done = true
	var sim: Sim = play.game.sim
	_heading("")
	_list = _scroll()
	_list.add_theme_constant_override("separation", 2)
	var all := Tasks.open(sim, play.game.words) if play.game.hopes.is_ready() else []
	if Tasks.has_been_read(sim):
		for t: Dictionary in all:
			if Tasks.is_new(sim, t) and t.id not in _fresh:
				_fresh.append(t.id)
	Tasks.shown(sim, all)
	var resting := all.filter(func(t: Dictionary) -> bool: return Tasks.rests(t) and (t.place == Tasks.HOME) == (side == Tasks.HOME))
	all = all.filter(func(t: Dictionary) -> bool: return not Tasks.rests(t))
	if side == Tasks.HOME:
		_lay_home(all)
	else:
		_lay_story(all)
	var finished := resting + (Tasks.finished(sim, play.game.words) if play.game.hopes.is_ready() else []).filter(func(t: Dictionary) -> bool: return (t.place == Tasks.HOME) == (side == Tasks.HOME))
	if not finished.is_empty() and _fold(_said().finished.format({"n": finished.size()}), "done"):
		for task: Dictionary in finished:
			_add(task)
	_foot("", _back_to, _back_says)  # It finds its own place again.
	if from > 0:
		_scroll_to.call_deferred(from)


## What is at hand, then the rest of this place, and then the other places, folded away if there is anything here.
func _lay_story(all: Array) -> void:
	var here := _begins()
	var tasks := all.filter(func(t: Dictionary) -> bool: return t.place != Tasks.HOME)
	var question := Story.task(play.game.sim)
	if not question.is_empty():  # What the story is about now stands over everything else.
		_add(question)
		tasks = tasks.filter(func(t: Dictionary) -> bool: return t.id != question.id)
	var first := _at_hand(tasks, all) if _first.get("id", "") != question.get("id", "-") else {}
	var later: bool = _by_line and first.get("id", "") == NOW  # Such as the way back: whoever opens the list wants to see what else there is here.
	if not first.is_empty() and not later:
		_add(first)
	var rest := tasks.filter(func(t: Dictionary) -> bool: return t.id != first.get("id", ""))
	var near := rest.filter(func(t: Dictionary) -> bool: return here in [t.place, Tasks.leads_to(play.game.sim, t).place])  # Also what somebody elsewhere needs from here.
	for task: Dictionary in near:
		_add(task)
	if later:
		_add(first)
	var far := rest.filter(func(t: Dictionary) -> bool: return t not in near)
	if first.is_empty() and near.is_empty():
		if far.is_empty():
			_list.add_child(_words(_said().nothing, 18, Color(CREAM, 0.85), false))
		elif not _folds.has("places"):
			_folds.places = true
	if far.is_empty() or not _fold(_said().places, "places"):
		return
	for place: String in _order(far):
		var there := far.filter(func(t: Dictionary) -> bool: return t.place == place)
		if not there.is_empty():
			_head(_title(place))
			for task: Dictionary in there:
				_add(task)


## Whoever lives there comes first, and what the player picked has one heading.
func _lay_home(all: Array) -> void:
	var tasks := all.filter(func(t: Dictionary) -> bool: return t.place == Tasks.HOME)
	var picked := Quests.home(play.game.words, tasks)
	var rest := tasks.filter(func(t: Dictionary) -> bool: return not Quests.is_for_home(t))
	if not picked.is_empty():
		rest.append(picked)
	var first := _at_hand(rest, all)
	if not first.is_empty():
		_add(first)
	for task: Dictionary in rest:
		if task.id != first.get("id", ""):
			_add(task)
	if Guide.may_hope(play.game.sim) and play.game.hopes.is_ready():
		_offers()
	if _list.get_child_count() == 0:
		_list.add_child(_words(_said().nothing, 18, Color(CREAM, 0.85), false))


## What the line showed, as it is now: one of these, or what is no task, or {}.
func _at_hand(tasks: Array, all: Array) -> Dictionary:
	if _first.is_empty():
		return {}
	var id: String = Quests.HOME if Quests.is_for_home(_first) else str(_first.id)
	for task: Dictionary in tasks + (all if side == _by_side else []):
		if task.id == id:
			return task
	return _first if _first.id == NOW and (side == _by_side or (_first.place == Tasks.HOME) == (side == Tasks.HOME)) else {}


## Opens the steps of one, as after coming back to it.
func unroll(id: String) -> void:
	for task: Dictionary in Tasks.all(play.game.sim, play.game.words):
		if task.id == id:
			side = Tasks.HOME if task.place == Tasks.HOME else STORY
			_unrolled = Quests.HOME if Quests.is_for_home(task) else id
			if task.done or Tasks.rests(task):
				_folds.done = true
			elif task.place not in [Tasks.HOME, _here()]:
				_folds.places = true
	_lay(false)
	_bring_up.call_deferred()


## The place this side begins with: where what is at hand belongs, or else where we are.
func _begins() -> String:
	return _first.place if not _by_line and play.game.content.places.has(_first.get("place", "")) else _here()


## Where we are comes first, then the others in the order they lie along the coast.
func _order(tasks: Array) -> Array:
	var out := [_here()] if _here() != _begins() else []
	for place: String in play.game.content.places.keys() + tasks.map(func(t: Dictionary) -> String: return t.place):
		if place not in out and place != Tasks.FAR:
			out.append(place)
	return out + [Tasks.FAR]


func _here() -> String:
	var sim: Sim = play.game.sim
	return "" if sim.is_walking() else (sim.here() if sim.ashore else str(sim.state.crab.place))


func _title(place: String) -> String:
	match place:
		Tasks.HOME: return _said().home
		Tasks.FAR: return _said().far
		Tasks.ABOUT: return _said().somewhere
	return play.game.content.name_of(place)


func _scrolled() -> int:
	return (_list.get_parent() as ScrollContainer).scroll_vertical if is_instance_valid(_list) and not _list.is_queued_for_deletion() else 0


func _scroll_to(down: int) -> void:
	for i in 2:
		await get_tree().process_frame
	if is_instance_valid(_list):
		(_list.get_parent() as ScrollContainer).scroll_vertical = down


## The steps of the one that was just touched, with the answer under them, or they may be behind the foot of the page.
func _bring_up() -> void:
	for i in 3:  # Once it has been put back to where it was.
		await get_tree().process_frame
	if is_instance_valid(_steps_shown) and is_instance_valid(_list):
		(_list.get_parent() as ScrollContainer).ensure_control_visible(_steps_shown)


func go_to_offers() -> void:
	side = Tasks.HOME
	_lay(false)
	_scroll_to.call_deferred(1000000)


# --- One under another --------------------------------------------------------------------------------------------


func _head(text: String) -> void:
	var l := _words(text, 17, THREAD, false)
	l.custom_minimum_size.y = Paper.pt(17) + 20.0
	l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_list.add_child(l)


func _line() -> void:
	var line := Control.new()
	line.custom_minimum_size.y = 9
	line.mouse_filter = Control.MOUSE_FILTER_PASS
	line.draw.connect(func() -> void: line.draw_rect(Rect2(0, 5, line.size.x, 1.0), Color(CREAM, 0.30)))
	_list.add_child(line)


## A line that unfolds what is under it. Returns whether it has been.
func _fold(text: String, what: String) -> bool:
	var out: bool = _folds.get(what, false)
	_line()
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.custom_minimum_size.y = 44
	var l := _words(text, 18, CREAM, false)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	row.add_child(_arrow("down" if out else "right"))
	var whole := _whole_row(row, text, func() -> void:
		_folds[what] = not out
		_lay(false))
	whole.set_meta("fold", what)
	_list.add_child(whole)
	return out


func _arrow(way: String) -> Control:
	var arrow := Control.new()
	arrow.custom_minimum_size = Vector2(18, 18)
	arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arrow.draw.connect(func() -> void: Glyphs.mark(arrow, way, arrow.size * 0.5, 7.0, THREAD, SHADE))
	return arrow


func _add(task: Dictionary) -> void:
	_list.add_child(_task(task))
	if _unrolled == task.id:
		_steps_shown = _steps(task)
		_list.add_child(_steps_shown)


## The id of the puzzle a task is at just now, or "".
func _puzzle(task: Dictionary) -> String:
	if task.get("question", false):  # What the story is about now keeps its own words, with its steps under it.
		return ""
	var idea: String = task.idea.id if task.has("idea") else Tasks.next_step(task).get("idea", "")
	return idea if not task.done and Quests.is_one(play.game.words, idea) else ""


## The face, the name of it, and in small what comes next. All of it can be touched.
func _task(task: Dictionary) -> Control:
	var game: Node = play.game
	var open: bool = _unrolled == task.id
	var puzzle := _puzzle(task)
	var title: String = game.nipper._fill(game.words.guide[puzzle].goal, _idea_of(task, puzzle)) if puzzle != "" else task.title
	var small := ""
	var next := Tasks.next_step(task)
	var rests := Tasks.rests(task)
	if rests:
		small = "" if open else next.text if next.get("idea", "") == Tasks.RESTS else _said().for_today
	elif task.done:
		small = _said().on.format({"date": _date(task.when)}) if task.when > 0.0 else ""
	elif puzzle != "":
		var story := Tasks.story_of(game.sim, puzzle)
		small = game.words.quest.part.format(story) if int(story.get("of", 1)) > 1 else ""
	elif open:
		pass  # It stands under it.
	elif not next.is_empty() and next.text != title:
		small = _elsewhere(task, next.text)
	var from := Quests.from_whom(game.sim, task) if open and not task.done else ""
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 12)
	row.custom_minimum_size.y = 58
	var sign := Control.new()
	var who := Quests.face(game.sim, task)
	sign.custom_minimum_size = Vector2(SIGN, SIGN)
	sign.size_flags_vertical = Control.SIZE_SHRINK_BEGIN if open else Control.SIZE_SHRINK_CENTER
	sign.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sign.draw.connect(func() -> void:
		Faces.draw(sign, game.hud.thumbs, who, task.kind, sign.size * 0.5, SIGN * 0.5 - 1.0)
		if task.id in _fresh:
			Glyphs.put(sign, "daisy", Vector2(sign.size.x - 5.0, 6.0), 0.8))
	Faces.paint(game, who, sign)
	row.add_child(sign)
	var both := VBoxContainer.new()
	both.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	both.alignment = BoxContainer.ALIGNMENT_CENTER
	both.mouse_filter = Control.MOUSE_FILTER_IGNORE
	both.add_theme_constant_override("separation", -2)
	var called := _words(title, 21 if open else 20, Color(CREAM, 0.72) if task.done or rests else CREAM, false)
	if task.done or rests:
		_cross_out(called)
	both.add_child(called)
	if from != "" and not from in title:
		both.add_child(_words(game.words.quest.from.format({"who": from}), 16, Cloth.SOFT, false))
	if small != "":
		both.add_child(_words(small, 16, Cloth.SOFT, false))
	if not open and not task.done and not rests and puzzle == "" and int(next.get("need", 0)) > 1 and int(next.have) > 0:
		both.add_child(_bar(int(next.have), int(next.need)))
	for l: Control in both.get_children():
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(both)
	row.add_child(_arrow("down" if open else "right"))
	return _whole_row(row, task.title, func() -> void:
		_unrolled = "" if open else str(task.id)
		_lay(false)
		if _unrolled != "":
			_bring_up.call_deferred())


## The next step, with the place in front where that is another than the one it stands under: "At home: make a fire ring".
func _elsewhere(task: Dictionary, step: String) -> String:
	var to := Tasks.leads_to(play.game.sim, task)
	if task.place == Tasks.HOME or to.home == (task.place == Tasks.HOME) and to.place in ["", task.place]:
		return step
	return "%s: %s" % [_said().home if to.home else play.game.content.name_of(to.place), step if _begins_with_a_name(step) else step.left(1).to_lower() + step.substr(1)]


func _begins_with_a_name(line: String) -> bool:
	var first := line.get_slice(" ", 0).trim_suffix("'s")
	return first == "Nipper" or (Folk.people().keys() + Named.all().keys()).any(func(id: String) -> bool: return first == (Folk.name_of(id) if Folk.people().has(id) else str(Named.about(id).get("name", ""))))


## A line that can be touched all over, however tall its words make it.
func _whole_row(row: Control, says: String, action: Callable) -> Control:
	var whole := MarginContainer.new()
	whole.mouse_filter = Control.MOUSE_FILTER_PASS
	var b := _answer("", action)
	b.set_meta("says", says)
	for state: String in ["pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(state, Paper.box(Color(CREAM, 0.12), 13, 0, 0))
	whole.add_child(b)
	whole.add_child(row)
	return whole


func _idea_of(task: Dictionary, id: String) -> Dictionary:
	if task.has("idea"):
		return task.idea
	if id == "hope_lost":
		return Quests.lost(play.game.sim, task.id)
	var now: Dictionary = play.game.nipper.idea_of(play.game.hopes._idea_for(task))
	return now if now.get("id", "") == id else {"id": id, "at": "", "uid": -1, "have": 0, "need": 0, "words": {}, "names": {}}


const LATELY := 2  ## Steps that are done, of a quest that goes on. What came before those is folded away, or what is next lies under two screens of it.


## The steps of a long quest that were done some time ago, unless they have been asked for.
func _earlier(task: Dictionary) -> Array:
	var over: Array = task.steps.filter(func(s: Dictionary) -> bool: return s.done)
	return over.slice(0, -LATELY) if not task.done and over.size() > LATELY + 2 and not _folds.has("earlier " + str(task.id)) else []


## Why it matters, what has been done and what comes next, and what can be done about it from here.
func _steps(task: Dictionary) -> Control:
	var game: Node = play.game
	var out := MarginContainer.new()
	out.mouse_filter = Control.MOUSE_FILTER_PASS
	out.add_theme_constant_override("margin_left", INDENT)
	out.add_theme_constant_override("margin_bottom", 10)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_PASS
	column.add_theme_constant_override("separation", 6)
	out.add_child(column)
	var puzzle := _puzzle(task)
	if task.id == NOW and int(task.idea.need) > 0:
		column.add_child(_bar(int(task.idea.have), int(task.idea.need)))
	if task.id == NOW and task.idea.id in PICKING:
		for row: Control in _lying_here(task.id):
			column.add_child(row)
	if puzzle != "":
		_add_puzzle(column, puzzle, _idea_of(task, puzzle))
	else:
		if task.note != "" and not task.done:
			column.add_child(_why(task.note))
		var earlier := _earlier(task)
		if not earlier.is_empty():
			column.add_child(_go(_said().earlier.format({"n": earlier.size()}), func() -> void:
				_folds["earlier " + str(task.id)] = true
				_lay(false), false))
		for step: Dictionary in task.steps:
			if step in earlier:
				continue
			if step.text != task.title or step.need > 0:
				column.add_child(_step(task, step))
	if task.done:
		return out
	if puzzle == "" and Tasks.rests(task) and Tasks.next_step(task).get("idea", "") != Tasks.RESTS:
		column.add_child(_words(_said().for_today, 17, Cloth.SOFT, false))
	var way := _way(task)
	if way.says != "":
		column.add_child(_words(way.says, 16, Cloth.SOFT, false))
	var next := Tasks.next_step(task)
	if task.get("question", false) and not next.is_empty() and _shown_how == "" and _how(next) != "":  # With one open, a second button under it would read as that step's.
		column.add_child(_go(game.words.quest.how, _show_how.bind(next.idea), false))
	if puzzle != "" and _help(puzzle) < Quests.Help.TOLD:
		column.add_child(_go(game.words.quest.hint if _help(puzzle) == Quests.Help.NONE else game.words.quest.how, _ask.bind(puzzle), false))
	if way.answer != "":
		column.add_child(_go(way.answer, way.go, way.get("main", true)))
	var about := _what_is(task)
	if about != "":
		column.add_child(_go(_said().what.format({"thing": play.game.content.name_of(about)}), _open_card.bind(about, task.id), false))
	var beside: Dictionary = way.get("beside", {})
	if not beside.is_empty():
		column.add_child(_go(beside.answer, beside.go, false))
	return out


const PICKING := ["gather", "gather_in", "one_more", "one_seed"]  ## What is at hand when it is about what lies on this beach.


## What those things are: each kind that still lies here, with its picture, how many, and how many they have. A touch opens its
## page, with what it is for. Never where on the beach, and nothing that grows.
func _lying_here(task: String) -> Array:
	var game: Node = play.game
	var counts := {}
	var looks := {}
	for spot: Dictionary in game.sim.state.places.get(game.ashore.part().place, {}).get("spots", []) if game.mode == game.Mode.SHORE else []:
		if not spot.taken:
			var kind: String = spot.kind.get_slice(":", 0)
			counts[kind] = int(counts.get(kind, 0)) + 1
			looks[kind] = looks.get(kind, spot.kind)
	return counts.keys().map(func(kind: String) -> Control: return _lying(kind, looks[kind], counts[kind], task))


func _lying(kind: String, looks: String, n: int, task: String) -> Control:
	var game: Node = play.game
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.custom_minimum_size.y = 46
	var picture := TextureRect.new()
	picture.texture = game.hud.thumbs.get(looks)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size = Vector2(40, 40)
	picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(picture)
	var both := VBoxContainer.new()
	both.add_theme_constant_override("separation", -2)
	both.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	both.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(both)
	var called: String = _said().seedlings if kind == "seed" else game.words.cards.stuff.get(kind, game.content.name_of(kind))
	var had := int(game.sim.state.bag.materials.get(kind, 0))
	both.add_child(_words(called, 19, CREAM, false))
	both.add_child(_words((_said().lying_had if had > 0 else _said().lying).format({"n": n, "had": had}), 16, Cloth.SOFT, false))
	for c: Control in [row, picture, both] + both.get_children():
		c.mouse_filter = Control.MOUSE_FILTER_PASS
	if kind == "seed" or Names.card(game.sim, game.words, kind, game.where_from).is_empty():
		return row
	for c: Control in [row, picture, both] + both.get_children():
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return _whole_row(row, called, _open_card.bind(kind, task))


## What can be done about it. For what is at hand Nipper knows the way, and the list only what it is a step of.
func _way(task: Dictionary) -> Dictionary:
	var hopes: HopePlay = play.game.hopes
	if not _first.has("idea") or task.id not in [_first.id, Quests.HOME] or task.id == Quests.HOME and not Quests.is_for_home(_first) or Favours.all().has(task.id):
		return hopes.way_to(task) if task.id != Quests.HOME else {"answer": "", "go": Callable(), "says": ""}
	var way := hopes.way_at_hand(_first.idea)
	if _first.pin != "":
		way.beside = hopes._to_top(_first)
	return way


func _go(text: String, action: Callable, lit: bool) -> Button:
	var b := _answer(text, action, 19)
	b.custom_minimum_size.y = 46
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_pill(b, lit)
	if not lit:
		for state: String in ["normal", "hover", "focus"]:
			var box: StyleBoxFlat = b.get_theme_stylebox(state).duplicate()
			box.set_border_width_all(1)
			box.border_color = Color(CREAM, 0.55)
			b.add_theme_stylebox_override(state, box)
	return b


## Why anybody would go. What somebody said stands in quotation marks, and leans.
func _why(text: String) -> Label:
	var l := _words(text, 18, Color(CREAM, 0.92), false)
	if text.begins_with("\""):
		var leaning := Paper.font("Alegreya", 600)
		leaning.variation_transform = Transform2D(Vector2(1, 0), Vector2(0.20, 1), Vector2.ZERO)
		l.add_theme_font_override("font", leaning)
	return l


## A puzzle says why, what has been found out so far, and as much help as has been asked for. Never what the later parts are.
func _add_puzzle(column: Control, id: String, idea: Dictionary) -> void:
	var game: Node = play.game
	var lines := Quests.about(game.words, id)
	var help := _help(id)
	var given := Quests.from_the_start(game.words, id)
	if lines.why != "":
		column.add_child(_why(game.nipper._fill(lines.why, idea)))
	for line: String in Tasks.story_of(game.sim, id).get("did", []):
		column.add_child(_marked(true, _words(line, 17, Color(CREAM, 0.80), false)))
	if given == Quests.Help.TOLD:
		column.add_child(_marked(false, _words(game.nipper._fill(lines.plain, idea), 19, CREAM, false)))
		return
	if given == Quests.Help.HINT:
		column.add_child(_words(game.nipper._fill(lines.stuck, idea), 18, Color(CREAM, 0.92), false))
	elif help >= Quests.Help.HINT:
		_add_help(column, game.words.quest.stuck, lines.stuck, idea)
	if help == Quests.Help.TOLD:
		_add_help(column, "", lines.plain, idea)


## How far somebody has been helped with it, counting what the list says to everybody.
func _help(id: String) -> int:
	return maxi(play.game.nipper.help_with(id), Quests.from_the_start(play.game.words, id))


## Set apart from the rest in a well of its own, so that what has just been asked for is seen at once.
func _add_help(column: Control, title: String, line: String, idea: Dictionary) -> void:
	var box := PanelContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_PASS
	box.add_theme_stylebox_override("panel", Paper.box(Color(Tray.WELL, 0.9), 14, 0, 12))
	var both := VBoxContainer.new()
	both.mouse_filter = Control.MOUSE_FILTER_PASS
	both.add_theme_constant_override("separation", 0)
	if title != "":
		both.add_child(_words(title, 16, THREAD, false))
	both.add_child(_words(play.game.nipper._fill(line, idea), 19, CREAM, false))
	box.add_child(both)
	column.add_child(box)


var _shown_how := ""  ## The step of the story whose "how" is open under it.


## Exactly what to do about a step of the story now, or "" where nothing can be said.
func _how(step: Dictionary) -> String:
	var game: Node = play.game
	var idea: String = step.get("idea", "")
	if idea.begins_with(Story.STEP):
		return Story.how(game.sim, Story.step_of(idea), game.content.name_of)
	return game.words.guide.get(idea, {}).get("plain", "")


## A touch on a step of the story, or "Show me how": what to do stands under it, and a second touch puts it away.
func _show_how(idea: String) -> void:
	_shown_how = "" if _shown_how == idea else idea
	if _shown_how != "":
		play.game.nipper.help(idea, Quests.Help.TOLD)
	_lay(false)


func _ask(id: String) -> void:
	var nipper: Nipper = play.game.nipper
	nipper.help(id, Quests.Help.HINT if _help(id) == Quests.Help.NONE else Quests.Help.TOLD)
	_lay(false)
	_bring_up.call_deferred()


## A line through every line of it, for what is done.
func _cross_out(l: Label) -> void:
	l.draw.connect(func() -> void:
		var points := l.get_theme_font_size("font_size")
		var lines := NameMarks.paragraph(l.text, [], l.get_theme_font("font"), l.get_theme_font("font"), points, l.size.x)
		var y := 0.0
		for i in lines.get_line_count():
			l.draw_rect(Rect2(0, y + lines.get_line_ascent(i) - points * 0.24, lines.get_line_width(i), 1.6), Color(CREAM, 0.72))
			y += lines.get_line_size(i).y + l.get_theme_constant("line_spacing"))


## A ring that is empty until it is done, and what stands beside it.
func _marked(done: bool, words: Control, more: Control = null) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_theme_constant_override("separation", 10)
	row.custom_minimum_size.y = 30
	var mark := Control.new()
	mark.custom_minimum_size = Vector2(TICK, TICK)
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER if words is Label and more == null else Control.SIZE_SHRINK_BEGIN
	mark.mouse_filter = Control.MOUSE_FILTER_PASS
	mark.draw.connect(func() -> void:
		var c := Vector2(TICK * 0.5, mark.size.y * 0.5 + 2.0)
		if done:
			Glyphs.put(mark, "dot", c, 0.48, THREAD)
			Glyphs.mark(mark, "tick", c, 6.0, SHADE, THREAD)
		else:
			mark.draw_arc(c, 8.0, 0.0, TAU, 32, CREAM, 2.0, true))
	row.add_child(mark)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(words)
	return row


## What to do, what it is good for, and how far along it is. One that is about a thing has dots under it, and a touch opens
## that thing. The next one to do goes where the button does.
func _step(task: Dictionary, step: Dictionary) -> Control:
	var game: Node = play.game
	var card: String = step.get("card", "")
	var action := Callable()
	if not step.done and card != "" and not Names.card(game.sim, game.words, card, game.where_from).is_empty():
		action = _open_card.bind(card, task.id)
	elif not step.done and step.has("of"):
		var way: Dictionary = game.hopes.way_to(step.of)
		action = way.go if way.answer != "" and way.get("main", true) else Callable()  # A touch on what to do never takes it out of sight, or keeps it.
	elif not step.done and task.get("question", false) and _how(step) != "":  # In the story a touch says how. The button below walks.
		action = _show_how.bind(step.idea)
	elif not step.done and not step.get("optional", false) and step == Tasks.next_step(task):
		var way := _way(task)
		if way.answer != "" and way.get("main", true):
			action = way.go
	var both := VBoxContainer.new()
	both.mouse_filter = Control.MOUSE_FILTER_PASS
	both.add_theme_constant_override("separation", -2)
	var name := NamedLabel.new()
	name.text = step.text
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name.mouse_filter = Control.MOUSE_FILTER_PASS
	name.add_theme_font_override("font", Paper.font("Alegreya", 700))
	name.add_theme_font_size_override("font_size", Paper.pt(19))
	name.add_theme_color_override("font_color", Color(CREAM, 0.72) if step.done else CREAM)
	if step.done:
		_cross_out(name)
	if action.is_valid():
		name.dotted = true
		name.names = [{"id": card, "from": 0, "to": step.text.length()}]
	both.add_child(name)
	var good: String = step.get("for", "") if not step.done else ""
	if step.get("optional", false) and not step.get("one_of", false) and not step.done:
		good = "%s. %s" % [game.words.quest.if_you_like, good] if good != "" else game.words.quest.if_you_like
	if good != "":
		both.add_child(_words(good, 16, Cloth.SOFT, false))
	if step.need > 0 and step.have > 0 and not step.done:
		both.add_child(_bar(int(step.have), int(step.need)))
	if step.need > 0 and step.have <= 0 and good == "" and not step.done:
		both.add_child(_words(_said().needs.format({"n": int(step.need)}), 16, Cloth.SOFT, false))
	if int(step.get("growing", 0)) > 0 and not step.done:  # Or it would look as if what was planted hadn't counted.
		both.add_child(_words(_said().growing.format({"n": int(step.growing)}), 16, Cloth.SOFT, false))
	if not step.done and task.get("question", false) and step.get("idea", "") != "" and _shown_how == step.idea:
		var gap := Control.new()  # The rows here overlap a little, and the dots under the step would touch the well.
		gap.custom_minimum_size.y = 8
		gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		both.add_child(gap)
		_add_help(both, "", _how(step), {})
	var row := _marked(step.done, both, both)
	if not action.is_valid():
		return row
	for c: Control in [row] + row.get_children() + both.get_children():
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.custom_minimum_size.y = 46
	return _whole_row(row, step.text, action)


## The id of the plant, thing or animal that a task names, if none of its steps leads there already, or "".
func _what_is(task: Dictionary) -> String:
	var game: Node = play.game
	if task.steps.any(func(s: Dictionary) -> bool: return s.get("card", "") != "" and not s.done):
		return ""
	var names: Array = game.nipper._row(_first.idea).names if _first.has("idea") and task.id == _first.id else []
	var id: String = names[0].id if not names.is_empty() else ""
	return id if id != "" and not Names.card(game.sim, game.words, id, game.where_from).is_empty() else ""


func _bar(have: int, need: int) -> Control:
	var bar := Control.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.custom_minimum_size.y = Paper.pt(15) + 6.0
	bar.draw.connect(func() -> void:
		var font := Paper.font("Alegreya", 700)
		var says := "%d of %d" % [have, need]
		var points := Paper.pt(15)
		var room := font.get_string_size(says, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
		var long := minf(170.0, bar.size.x - room - 12.0)
		var y := bar.size.y * 0.5
		bar.draw_style_box(Paper.box(Color(CREAM, 0.7), 4), Rect2(0, y - 4.0, long, 8))
		bar.draw_style_box(Paper.box(Tray.WELL, 3), Rect2(1, y - 3.0, long - 2.0, 6))
		if have > 0:
			bar.draw_style_box(Paper.box(THREAD, 3), Rect2(1, y - 3.0, maxf(6.0, (long - 2.0) * have / need), 6))
		bar.draw_string(font, Vector2(long + 10.0, y + points * 0.33), says, HORIZONTAL_ALIGNMENT_LEFT, -1, points, CREAM))
	return bar


## What a thing is and takes, with a way back to this list, and to make it where that is to be done.
func _open_card(id: String, task: String) -> void:
	var game: Node = play.game
	var first := _first
	var back := _back_to
	var was := side
	var line := _by_line
	play.close_book()
	game.cards.open(id, "", func() -> void:
		game.hopes.open_list(first, back, line)
		game.hopes.page.side = was
		game.hopes.page._unrolled = task
		game.hopes.page._lay(false), true)


# --- To look forward to --------------------------------------------------------------------------------------------


## A crab nobody has met and something large nobody has built. One already begun is among the rest.
func _offers() -> void:
	var sim: Sim = play.game.sim
	var offers := Hopes.offers(sim).filter(func(hope: String) -> bool:
		return Hopes.kind_of(hope) == "crab" or Hopes.kind_of(hope) == "build" and Sites.standing(sim).is_empty())
	if offers.is_empty():
		return
	_line()
	_head(_said().hopes)
	for hope: String in offers:
		_list.add_child(_offer(hope))
		var gap := Control.new()
		gap.custom_minimum_size.y = 10
		gap.mouse_filter = Control.MOUSE_FILTER_PASS
		_list.add_child(gap)


func _offer(hope: String) -> Control:
	var game: Node = play.game
	var said: Dictionary = game.words.hopes
	var id := Hopes.id_of(hope)
	var crab := Hopes.kind_of(hope) == "crab"
	var chosen: bool = game.sim.state.hope == hope
	var line: String = hint(play.rules.kinds[id]) if crab else said.build_line.format({"thing": game.content.name_of(id).to_lower()})
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 12)
	var thumbs: Dictionary = game.hud.thumbs
	var key := "outline:" + id if crab else id
	var p := _picture(thumbs.get(key), SIGN, crab)
	if crab:  # The shape of it, light enough to be seen on the shade.
		p.material = CrabBook.as_outline().duplicate()
		p.material.set_shader_parameter("tint", Color(Cloth.SOFT, 0.75))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if thumbs.get(key) == null:
		_paint_offer(p, key, id, crab)
	row.add_child(p)
	var both := VBoxContainer.new()
	both.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	both.alignment = BoxContainer.ALIGNMENT_CENTER
	both.mouse_filter = Control.MOUSE_FILTER_IGNORE
	both.add_theme_constant_override("separation", 0)
	var need := {} if crab else Quests.made_for(game.sim, id)
	var small: Array = [_words(line, 16, Cloth.SOFT, false)] if need.has("line") else [_words(need.why, 16, Cloth.SOFT, false)] if need.has("why") else []
	for l: Label in [_words(need.get("line", line), 18, CREAM, false)] + small + [_words(said.let_go if chosen else _said().keep if game.ideas_on else _said().keep_quietly, 17, THREAD, false)] + ([_words(said.chosen, 16, Cloth.SOFT, false)] if chosen else []):
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		both.add_child(l)
	row.add_child(both)
	return _whole_row(row, line, game.hopes.let_go if chosen else game.hopes.keep.bind(hope))


func _paint_offer(on: TextureRect, key: String, id: String, crab: bool) -> void:
	var game: Node = play.game
	var job := Thumbs.thing_job(game.content, id) if not crab else [[SmallCrabModels.get_mesh(id, "little", "", 0, "all", play._flower(), [], {})], 1.0, Vector3(0, 0.30, 0)]
	await Thumbs.add(game.hud.thumbs, game.look, game, key, job, null)
	for i in 30:  # The page may have been laid again since, and it is being painted for the one before.
		if game.hud.thumbs.get(key) != null or not is_instance_valid(on):
			break
		await game.get_tree().process_frame
	if is_instance_valid(on):
		on.texture = game.hud.thumbs.get(key)
