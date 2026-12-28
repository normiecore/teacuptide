class_name HopePage
extends CrabBook
## "In mind": everything there is to do that somebody has mentioned, under the place it belongs to, and what has been done.
## A touch on one unrolls its steps, and what can be done about it from here. What there is comes from core/tasks.gd.
## Last come a crab and something large to look forward to, which a touch keeps at the top of the screen.
## Laid out like the crab book, whose pictures and buttons it uses.

const SIGN := 46.0
const INDENT := 58  ## Where the words begin, beside the sign.
const TICK := 22.0

var _unrolled := ""  ## The id of the one whose steps show.
var _fresh := []  ## Ids of those that had never been on the page when it was opened.
var _list: VBoxContainer
var _steps_shown: Control  ## The steps of that one.


func _init(from: CrabPlay, safe: Vector2) -> void:
	super(from, "kinds", safe)


func _said() -> Dictionary:
	return play.game.words.mind


func _heading(here: String) -> void:
	var tabs := HBoxContainer.new()
	for t: Array in [["kinds", _said().open, show_kinds], ["mine", _said().done, show_mine]]:
		var b := _answer(t[1], func() -> void:
			_unrolled = ""
			t[2].call(), 23 if Paper.text < 1.3 else 20)
		if t[0] == here:
			Tray.dress(b, true)
		tabs.add_child(b)
	_column.add_child(tabs)


func show_kinds() -> void:
	_lay(false)


func show_mine() -> void:
	_lay(true)


func _lay(done: bool) -> void:
	var from := _scrolled()
	_clear()
	var sim: Sim = play.game.sim
	_heading("mine" if done else "kinds")
	_list = _scroll()
	_list.add_theme_constant_override("separation", 2)
	var tasks := Tasks.finished(sim, play.game.words) if done else Tasks.open(sim, play.game.words)
	if not done:
		if Tasks.has_been_read(sim):
			_fresh.append_array(tasks.filter(func(t: Dictionary) -> bool: return Tasks.is_new(sim, t)).map(func(t: Dictionary) -> String: return t.id))
		Tasks.shown(sim, tasks)
	var line: String = _said().about if not done else ""
	if tasks.is_empty():
		line = _said().none_done if done else _said().nothing
	if line != "":
		_list.add_child(_words(line, 17, Color(CREAM, 0.8)))
	var kept: Array = tasks.filter(func(t: Dictionary) -> bool: return _is_kept(t))
	if not kept.is_empty():
		_group(_said().kept if play.game.ideas_on else _said().kept_quietly, kept, true)
	for place: String in _order(tasks):
		var here: Array = tasks.filter(func(t: Dictionary) -> bool: return t.place == place and not _is_kept(t))
		if not here.is_empty():
			_group(_title(place), here)
	if not done and Guide.may_hope(sim):
		_offers()
	_foot("")  # It finds its own place again.
	if from > 0:
		_scroll_to.call_deferred(from)


## Opens the steps of one, as after coming back to it.
func unroll(id: String) -> void:
	_unrolled = id
	_lay(false)
	_bring_up.call_deferred()


func _is_kept(task: Dictionary) -> bool:
	return task.pin != "" and play.game.sim.state.hope == task.pin


## Where we are comes first, then home, then the others in the order they lie along the coast.
func _order(tasks: Array) -> Array:
	var here := _here()
	var out := [here, Tasks.HOME]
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
	var called: String = play.game.content.name_of(place)
	return _said().here.format({"place": called}) if place == _here() else called


func _scrolled() -> int:
	return (_list.get_parent() as ScrollContainer).scroll_vertical if is_instance_valid(_list) and not _list.is_queued_for_deletion() else 0


func _scroll_to(down: int) -> void:
	await get_tree().process_frame
	if is_instance_valid(_list):
		(_list.get_parent() as ScrollContainer).scroll_vertical = down


## The steps of the one that was just touched, with the answer under them, or they may be behind the foot of the page.
func _bring_up() -> void:
	for i in 2:  # Once it has been put back to where it was.
		await get_tree().process_frame
	if is_instance_valid(_steps_shown) and is_instance_valid(_list):
		(_list.get_parent() as ScrollContainer).ensure_control_visible(_steps_shown)


func go_to_offers() -> void:
	_scroll_to.call_deferred(1000000)


# --- One under another --------------------------------------------------------------------------------------------


func _gap(high: float) -> void:
	var gap := Control.new()
	gap.custom_minimum_size.y = high
	gap.mouse_filter = Control.MOUSE_FILTER_PASS
	_list.add_child(gap)


func _head(text: String) -> void:
	_gap(12)
	var l := _words(text, 18, THREAD, false)
	_list.add_child(l)
	var line := Control.new()
	line.custom_minimum_size.y = 5
	line.mouse_filter = Control.MOUSE_FILTER_PASS
	line.draw.connect(func() -> void: line.draw_rect(Rect2(0, 1, line.size.x, 1.2), Color(THREAD, 0.45)))
	_list.add_child(line)


func _group(title: String, tasks: Array, with_place := false) -> void:
	_head(title)
	for task: Dictionary in tasks:
		_list.add_child(_task(task, with_place))
		if _unrolled == task.id:
			_steps_shown = _steps(task)
			_list.add_child(_steps_shown)


## The sign, the name, and in small what comes next. All of it can be touched.
func _task(task: Dictionary, with_place: bool) -> Control:
	var next := Tasks.next_step(task)
	var small := ""
	if task.done:
		small = _said().on.format({"date": _date(task.when)}) if task.when > 0.0 else ""
	elif with_place and play.game.content.places.has(task.place):
		small = play.game.content.name_of(task.place)
	elif next.is_empty():
		small = _said().for_today
	elif next.text != task.title:
		small = next.text
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 12)
	row.custom_minimum_size.y = 58
	var sign := Control.new()
	sign.custom_minimum_size = Vector2(SIGN, SIGN)
	sign.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sign.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sign.draw.connect(func() -> void:
		Glyphs.button(sign, task.kind, sign.size * 0.5, SIGN * 0.5 - 1.0)
		if task.id in _fresh:
			Glyphs.put(sign, "daisy", Vector2(sign.size.x - 5.0, 6.0), 0.8))
	row.add_child(sign)
	var both := VBoxContainer.new()
	both.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	both.alignment = BoxContainer.ALIGNMENT_CENTER
	both.mouse_filter = Control.MOUSE_FILTER_IGNORE
	both.add_theme_constant_override("separation", -2)
	both.add_child(_words(task.title, 20, CREAM, false))
	if small != "":
		both.add_child(_words(small, 16, Cloth.SOFT, false))
	for l: Control in both.get_children():
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(both)
	var arrow := Control.new()
	arrow.custom_minimum_size = Vector2(18, 18)
	arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arrow.draw.connect(func() -> void: Glyphs.mark(arrow, "down" if _unrolled == task.id else "right", arrow.size * 0.5, 7.0, THREAD, PAGE))
	row.add_child(arrow)
	return _whole(row, task.title, func() -> void:
		_unrolled = "" if _unrolled == task.id else task.id
		_lay(task.done)
		if _unrolled != "":
			_bring_up.call_deferred())


## A line that can be touched all over, however tall its words make it.
func _whole(row: Control, says: String, action: Callable) -> Control:
	var whole := MarginContainer.new()
	whole.mouse_filter = Control.MOUSE_FILTER_PASS
	var b := _answer("", action)
	b.set_meta("says", says)
	whole.add_child(b)
	whole.add_child(row)
	return whole


## What has been done and what comes next, on one thread, and what can be done about it from here.
func _steps(task: Dictionary) -> Control:
	var out := MarginContainer.new()
	out.mouse_filter = Control.MOUSE_FILTER_PASS
	out.add_theme_constant_override("margin_left", INDENT - 34)
	out.add_theme_constant_override("margin_bottom", 8)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_PASS
	column.add_theme_constant_override("separation", 0)
	out.add_child(column)
	var way: Dictionary = play.game.hopes.way_to(task) if not task.done else {}
	for i in task.steps.size():
		var row := _step(task.steps[i], i > 0, i < task.steps.size() - 1)
		if not task.steps[i].done and way.get("answer", "") != "" and (task.pin == "" or way.has("beside")):  # As the button under them.
			for part: Control in [row] + row.get_children():
				part.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row = _whole(row, task.steps[i].text, way.go)
		column.add_child(row)
	if task.note != "" and not task.done:
		column.add_child(_words(task.note, 16, Cloth.SOFT, false))
	if not task.done:
		if way.says != "":
			column.add_child(_words(way.says, 16, Cloth.SOFT, false))
		if way.answer != "":
			var b := _answer(way.answer, way.go)
			Tray.dress(b, task.pin == "" or way.has("beside"))
			var top: Dictionary = way.get("beside", {})
			column.add_child(b if top.is_empty() else play.game.hud._side_by_side([b, _answer(top.answer, top.go)], 2 if Paper.text < 1.1 else 1))
	return out


func _step(step: Dictionary, above: bool, below: bool) -> Control:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_theme_constant_override("separation", 12)
	row.custom_minimum_size.y = 32
	var mark := Control.new()
	mark.custom_minimum_size = Vector2(TICK, TICK)
	mark.mouse_filter = Control.MOUSE_FILTER_PASS
	mark.draw.connect(func() -> void:
		var c := Vector2(TICK * 0.5, mark.size.y * 0.5)
		if above:
			mark.draw_line(Vector2(c.x, 0), c, Color(THREAD, 0.45), 1.6)
		if below:
			mark.draw_line(c, Vector2(c.x, mark.size.y), Color(THREAD, 0.45), 1.6)
		Glyphs.put(mark, "dot", c, 0.50, THREAD)
		if step.done:
			Glyphs.mark(mark, "tick", c, 6.5, PAGE, THREAD)
		else:
			Glyphs.put(mark, "dot", c, 0.40, PAGE))
	row.add_child(mark)
	var l := _words(step.text, 18, Color(CREAM, 0.72) if step.done else CREAM, false)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	if step.need > 0 and not step.done:
		var count := _words("%d of %d" % [step.have, step.need], 16, THREAD, false)
		count.autowrap_mode = TextServer.AUTOWRAP_OFF
		count.size_flags_horizontal = Control.SIZE_SHRINK_END
		count.size_flags_vertical = Control.SIZE_EXPAND_FILL
		count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(count)
	return row


# --- To look forward to --------------------------------------------------------------------------------------------


## A crab nobody has met and something large nobody has built. One already begun is among the rest.
func _offers() -> void:
	var sim: Sim = play.game.sim
	var offers := Hopes.offers(sim).filter(func(hope: String) -> bool:
		return Hopes.kind_of(hope) == "crab" or Hopes.kind_of(hope) == "build" and Sites.standing(sim).is_empty())
	if offers.is_empty():
		return
	_head(_said().hopes)
	var pictures := _paint(offers.map(_drawn))
	for i in offers.size():
		_list.add_child(_offer(offers[i], pictures[i]))


func _drawn(hope: String) -> Array:
	var id := Hopes.id_of(hope)
	if Hopes.kind_of(hope) == "crab":
		return _job(id, "little", 0, "shell")
	var size: Vector2i = play.game.content.size_of(id, 0)
	return [ObjectModels.get_mesh(id), 0.98 / maxf(maxf(size.x, size.y), ObjectModels.height(id))]


func _offer(hope: String, texture: Texture2D) -> Control:
	var said: Dictionary = play.game.words.hopes
	var id := Hopes.id_of(hope)
	var crab := Hopes.kind_of(hope) == "crab"
	var chosen: bool = play.game.sim.state.hope == hope
	var line: String = hint(play.rules.kinds[id]) if crab else said.build_line.format({"thing": play.game.content.name_of(id).to_lower()})
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 12)
	var p := _picture(texture, 72, crab)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(p)
	var both := VBoxContainer.new()
	both.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	both.alignment = BoxContainer.ALIGNMENT_CENTER
	both.mouse_filter = Control.MOUSE_FILTER_IGNORE
	both.add_theme_constant_override("separation", 0)
	for l: Label in [_words(said.chosen if chosen else said[Hopes.kind_of(hope)], 16, THREAD, false), _words(line, 18, CREAM, false),
			_words(said.let_go if chosen else _said().keep if play.game.ideas_on else _said().keep_quietly, 17, THREAD, false)]:
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		both.add_child(l)
	row.add_child(both)
	return _whole(row, line, play.game.hopes.let_go if chosen else play.game.hopes.keep.bind(hope))
