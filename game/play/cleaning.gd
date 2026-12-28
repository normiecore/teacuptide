class_name Cleaning
extends Control
## The workbench with something from the sea on it: a finger rubs the sand and the barnacles off, then the player chooses what
## each missing part is made of, and it is mended. It lies over the whole screen while somebody stands there, like Making.
## The thing itself and all that falls off it are in play/cleaning_stage.gd, the rules in core/sea_finds.gd.
##
## On the tray, from the bottom up: while it is dirty, how many finds are whole and which comes next; once it is clean, the
## materials for one part beside the button, and the parts over those. Then the jobs, as on every page at the bench.

signal done
signal other(job: String)  ## Another job at the same bench.
signal set_out  ## The mended find is wanted out of the satchel at once.

enum Now { RUB, REVEAL, MEND, SETTLE, WHOLE }

const CREAM := Potting.CREAM
const NIGHT := Potting.NIGHT
const LACKS := Tray.LACKS
const SLIP := 12.0
const NEAR := 34.0  ## Points round the thing where a touch doesn't step back from the bench.
const TURN := 0.010  ## Of a turn for each point a finger goes.
const PICK := 64.0
const TOLD := "rubbed"  ## Somebody who has seen this has cleaned a find before.
const IDLE := 3.0  ## Seconds before the light shows how, the first time.
const POLISH := "polish"

var now := Now.RUB
var row: BenchJobs
var help := ""
var who := ""  ## Who says it, if anybody does.
var stage: CleaningStage
var closing := false
var part := ""  ## The part that is being chosen for, or POLISH.
var made := {}  ## What it was mended into.
var looked_in := false  ## What was locked in something has been taken out.
var next_picture := ""  ## The key of the picture of the next special find.
var _tabs := []
var _game: Node
var _said: Dictionary
var _gained := {}
var _gained_for := 0.0
var _on := ""
var _down := false
var _from := Vector2.ZERO
var _was := Vector2.ZERO
var _slid := 0.0
var _press := 0.0
var _shown := 0.0
var _idle := 0.0
var _safe := Vector2.ZERO
var _font := Paper.font("Alegreya", 700)


func _init(main: Node, jobs: BenchJobs, on: CleaningStage, safe: Vector2) -> void:
	_game = main
	row = jobs
	row.open("find")
	stage = on
	_safe = safe
	_said = main.content.said.workshop
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	if SeaFinds.is_clean(stage.it):
		_to_mending()
	elif not main.sim.seen(TOLD):
		help = _said.rub_it


func _ready() -> void:
	row.bring("find", jobs_box())
	next_picture = SeaFinds.next_special(_game.sim)
	if next_picture != "":
		_paint_next(next_picture)


func _paint_next(id: String) -> void:
	var mesh: ArrayMesh = CleaningStage._mesh(id, FurnitureModels.SETS.finds.USUAL.get(id, {})).mesh()
	var box := mesh.get_aabb()
	await Thumbs.add(_game.hud.thumbs, _game.look, _game, "find:" + id, [[mesh], maxf(box.size.x, box.size.y) * 1.25, box.size.y], null)


# --- Where things are ---------------------------------------------------------------------------------------------


## Something with a lock has nothing to choose: it is opened with a keepsake, and what was in it is taken out.
func _is_locked() -> bool:
	return SeaFinds.all()[stage.it.id].has("opens")


func _can_set_out() -> bool:
	return now == Now.WHOLE and not SeaFinds.is_owned(made.id) and not _is_locked()


func _still_to_look() -> bool:
	return now == Now.WHOLE and _is_locked() and not looked_in


func _has_count() -> bool:
	return SeaFinds.whole(_game.sim) > 0 and now != Now.MEND and now != Now.SETTLE and not _still_to_look()


## The lowest row: the materials and the button, or the count.
func low_box() -> Rect2:
	var high := 62.0 if _is_locked() and now >= Now.MEND else 78.0 if now in [Now.MEND, Now.SETTLE] else 62.0 if _has_count() or now == Now.WHOLE else 0.0
	return Rect2(0, size.y - _safe.y - high, size.x, high)


func parts_box() -> Rect2:
	var high := 50.0 if now in [Now.MEND, Now.SETTLE] and not _is_locked() else 0.0
	return Rect2(10, low_box().position.y - high, size.x - 20.0, high)


func part_box(i: int) -> Rect2:
	var each := minf(170.0, parts_box().size.x / _tabs.size())
	return Rect2(parts_box().position + Vector2(each * i, 0), Vector2(each, 44.0)).grow_individual(-3, 0, -3, 0)


func jobs_box() -> Rect2:
	return Rect2(10, parts_box().position.y - 8.0 - row.high(), size.x - 20.0, row.high())


func tray_top() -> float:
	return jobs_box().position.y - Tray.LIP - 6.0


func closer() -> Vector2:
	return Tray.closer_at(size.x, tray_top())


func _choices() -> Array:
	if part == POLISH:
		return SeaFinds.POLISH.keys()
	return SeaFinds.choices(_game.sim, _about(part)) if part != "" else []


func pick_wide() -> float:
	return minf(PICK, (size.x - 8.0 - 118.0 - 24.0) / 4.0)


func of_middle(i: int) -> Vector2:
	return low_box().position + Vector2(8.0 + pick_wide() * (i + 0.5), 32.0)


func mend_box() -> Rect2:
	if _is_locked():
		return Rect2(size.x * 0.5 - 135.0, low_box().position.y + 4.0, 270.0, 50.0)
	var wide := 118.0 if size.x < 385.0 else 126.0
	return Rect2(size.x - wide - 14.0, low_box().position.y + 6.0, wide, 54.0)


func set_out_box() -> Rect2:
	return Rect2(size.x - 144.0, low_box().position.y + 4.0, 130.0, 50.0)


func ask_middle() -> Vector2:
	return Vector2(size.x - 38.0, low_box().position.y + 28.0)


# --- Choosing -----------------------------------------------------------------------------------------------------


func _about(which: String) -> Dictionary:
	for p: Dictionary in SeaFinds.parts(stage.it.id):
		if p.part == which:
			return p
	return {}


func _to_mending() -> void:
	now = Now.MEND
	row.clean = true
	_tabs = SeaFinds.parts(stage.it.id).map(func(p: Dictionary) -> String: return p.part)
	if SeaFinds.can_polish(_game.sim):
		_tabs.append(POLISH)
	if _tabs.is_empty():
		help = SeaFinds.all()[stage.it.id].clean
		who = "Nipper"
		return
	var open := _tabs.filter(func(p: String) -> bool: return p != POLISH and not stage.it.look.has(p))
	help = SeaFinds.all()[stage.it.id].clean
	who = "Nipper"
	_show(open[0] if open.size() else _tabs[0])


func _show(which: String) -> void:
	part = which
	if stage.is_inside_tree():
		stage.show_part(part)


func _part_name(which: String) -> String:
	return _said.polish if which == POLISH else _about(which).name


## How many of a material are left for this part, when the others have had theirs.
func _left_for(material: String) -> int:
	var others: Dictionary = stage.it.look.duplicate()
	others.erase(part)
	return maxi(0, int(_game.sim.state.bag.materials.get(material, 0)) - int(SeaFinds.cost(stage.it.id, others).get(material, 0)))


func _needs(material: String) -> int:
	return int(SeaFinds.POLISH[material]) if part == POLISH else int(_about(part).of[material])


func _has_chosen(material: String) -> bool:
	return stage.it.look.get(part) == material


## The part nothing has been chosen for yet, or "".
func _open_part() -> String:
	for p: String in _tabs:
		if p != POLISH and not stage.it.look.has(p):
			return p
	return ""


func choose(material: String) -> void:
	if part == POLISH:
		SeaFinds.polish(_game.sim, not stage.it.look.has(POLISH))
	else:
		SeaFinds.choose(_game.sim, part, material)
	stage.show_part(part, true)
	_game.sound.effect("place", 1.15 + randf() * 0.1, 0.5)
	who = ""
	help = _game.words.cards.stuff[material]
	if part == POLISH and not stage.it.look.has(POLISH):
		help = ""
	elif _left_for(material) < _needs(material):
		help = _where_from(material, _needs(material) - _left_for(material))


func _where_from(material: String, n: int) -> String:
	var from := Materials.home_of(material)
	var what: String = _game.words.home.stuff_where.what[material]
	return _said.where.format({"n": n, "what": what, "where": _game.where_from(material)}) if from == "" or _game.sim.been_to(from) else _said.needs.format({"n": n, "what": _game.words.cards.stuff[material]})


## The one button: it goes to the next part, says what is missing, or mends.
func _button() -> Dictionary:
	if _is_locked():
		return {"says": _said.look_in if _still_to_look() else _said.open if SeaFinds.can_mend(_game.sim) or now == Now.SETTLE else _said.wants_key, "lit": now != Now.MEND or SeaFinds.can_mend(_game.sim)}
	var open := _open_part()
	if open != "" and open != part:
		return {"says": _part_name(open), "lit": true, "to": open}
	if open != "":
		return {"says": _said.mend, "lit": false}
	var lacks := SeaFinds.lacks(_game.sim, stage.it.id, stage.it.look)
	if not lacks.is_empty():
		return {"says": _said.more % lacks.values()[0], "lit": false, "lacks": lacks.keys()[0], "n": lacks.values()[0]}
	return {"says": _said.mend, "lit": true}


func press() -> void:
	if _still_to_look():
		_look_in()
		return
	var b := _button()
	if b.has("to"):
		_show(b.to)
		help = ""
		return
	who = ""
	if b.has("lacks"):
		help = _where_from(b.lacks, b.n)
		_game.sound.effect("tap", 0.8, 0.5)
		return
	if not b.lit and _is_locked():
		help = SeaFinds.all()[stage.it.id].locked
		who = "Nipper"
		_game.sound.effect("tap", 0.8, 0.5)
		return
	if not b.lit:
		help = _said.choose_first % _part_name(part).to_lower()
		_game.sound.effect("tap", 0.8, 0.5)
		return
	made = SeaFinds.mend_it(_game.sim, _game.clock.now())
	if made.is_empty():
		return
	now = Now.SETTLE
	help = ""
	if _is_locked():
		_tell(0)
	_game.save()
	_game.sound.effect("make", 1.0, 0.8)
	stage.settle(_is_whole)


## One of the lines for something that is opened: "~ " is told, and "nipper: " is said by him.
func _tell(i: int) -> void:
	var line: String = SeaFinds.all()[stage.it.id].open[i]
	who = "Nipper" if line.begins_with("nipper: ") else ""
	help = line.trim_prefix("nipper: ").trim_prefix("~ ")


func _look_in() -> void:
	looked_in = true
	_tell(1)
	_game.sound.play("chirp")
	stage.hand_over_what_was_in(made.got.keepsake)


func _is_whole() -> void:
	now = Now.WHOLE
	if _is_locked():
		next_picture = SeaFinds.next_special(_game.sim)
		if next_picture != "" and is_inside_tree():
			_paint_next(next_picture)
		return
	stage.hand_over()
	if SeaFinds.is_owned(made.id):
		help = _said.somebodys
		who = "Nipper"
	else:
		help = _said.mended
	next_picture = SeaFinds.next_special(_game.sim)
	if next_picture != "" and is_inside_tree():
		_paint_next(next_picture)


# --- Touch --------------------------------------------------------------------------------------------------------


## The mouse that Godot makes out of the first finger. A second finger only says that this is about turning it.
func _gui_input(event: InputEvent) -> void:
	if closing:
		return
	if event is InputEventScreenTouch:
		if event.index == 1 and event.pressed and _down and _on in ["rub", "beside"]:
			_on = "turn"
			_slid = SLIP
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_begin(event.position)
		elif event.canceled:
			_down = false
			_press = 0.0
		elif _down:
			_end(event.position)
	elif event is InputEventMouseMotion and _down:
		_move(event.position, event.relative)


func _begin(at: Vector2) -> void:
	_down = true
	_from = at
	_was = at
	_slid = 0.0
	_on = _what_is_at(at)
	if _on in ["mend", "set_out", "ask"]:
		_press = 1.0


func _what_is_at(at: Vector2) -> String:
	if at.distance_to(closer()) < Tray.CLOSER + 6.0:
		return "away"
	if at.y < tray_top():
		if now == Now.WHOLE:
			return "away"
		if now == Now.RUB and stage.on_screen().grow(12.0).has_point(at):  # A stroke may begin a little beside it.
			return "rub"
		return "beside" if stage.on_screen().grow(NEAR).has_point(at) else "away"
	if jobs_box().has_point(at):
		return "jobs"
	if now == Now.MEND:
		if parts_box().has_point(at) and not _is_locked():
			return "parts"
		if mend_box().grow(6).has_point(at):
			return "mend"
		if low_box().has_point(at) and not _is_locked():
			return "of"
	if _still_to_look() and mend_box().grow(6).has_point(at):
		return "mend"
	if _can_set_out():
		if set_out_box().grow(4).has_point(at):
			return "set_out"
	elif _has_count() and at.distance_to(ask_middle()) < 30.0:
		return "ask"
	return "tray"


func _move(at: Vector2, by: Vector2) -> void:
	_slid = maxf(_slid, at.distance_to(_from))
	if _slid < SLIP * 0.5:
		return
	if _from.y > tray_top():
		if _on == "jobs" and absf(at.x - _from.x) >= absf(at.y - _from.y):
			row.slide(by.x, jobs_box(), _from)
		elif at.y - _from.y > Tray.PULLED and at.y - _from.y > absf(at.x - _from.x):
			_down = false
			_press = 0.0
			done.emit()
	elif _on == "rub":
		if now == Now.RUB:
			_rub(_was, at, CleaningStage.BRUSH)
	else:
		stage.turn_by(by.x * TURN)
	_was = at


func _end(at: Vector2) -> void:
	_down = false
	_press = 0.0
	if _slid >= SLIP:
		return
	match _on:
		"rub":
			if now == Now.RUB:
				_rub(at, at, CleaningStage.DAB)
		"jobs":
			var to := row.at(at, jobs_box())
			if to not in ["", "find"] and now not in [Now.REVEAL, Now.SETTLE]:
				other.emit(to)
		"parts":
			for i in _tabs.size():
				if part_box(i).has_point(at) and part != _tabs[i]:
					_show(_tabs[i])
					help = ""
		"of":
			var all := _choices()
			var i := floori((at.x - 8.0) / pick_wide())
			if i >= 0 and i < all.size():
				choose(all[i])
		"mend": press()
		"set_out": set_out.emit()
		"ask":
			help = _said.how_it_goes
			who = "Nipper"
		"away":
			if now != Now.SETTLE:
				done.emit()


func _rub(from: Vector2, to: Vector2, reach: float) -> void:
	_idle = 0.0
	var got := stage.rub(stage.cells(from, to, reach), to)
	if not got.clean:
		return
	now = Now.REVEAL
	help = ""
	_gained = got.gives
	_game.sim.mark_seen(TOLD)
	_game.save()
	stage.come_clean(func() -> void:
		_gained_for = 4.0
		_to_mending()
		_game.nipper.life.speak(1.5)
		_game.sound.play("chirp"))


func _process(dt: float) -> void:
	_shown = move_toward(_shown, float(not closing), dt * 4.0)
	modulate.a = _shown
	if closing:  # What lay on the bench is gone already.
		return
	_idle += dt
	_gained_for = maxf(0.0, _gained_for - dt)
	queue_redraw()


# --- Drawing ------------------------------------------------------------------------------------------------------


func _draw() -> void:
	Tray.lay(self, Rect2(0, tray_top(), size.x, size.y - tray_top()))
	row.draw(self, jobs_box(), "find", tray_top())
	match now:
		Now.MEND, Now.SETTLE: _draw_choices()
		Now.WHOLE when _still_to_look():
			_draw_button()
		Now.WHOLE:
			_draw_count()
			if _can_set_out():
				Tray.well(self, set_out_box(), true, _press > 0.0)
				BenchJobs.word(self, _game.words.satchel.place, set_out_box(), 20, CREAM)
		_:
			if _has_count():
				_draw_count()
				var at := ask_middle()
				draw_circle(at, 21.0, Tray.RIM, true, -1.0, true)
				draw_circle(at, 19.0, Tray.LIT if _press == 0.0 else Tray.WELL, true, -1.0, true)
				BenchJobs.word(self, "?", Rect2(at - Vector2(22, 22), Vector2(44, 44)), 22, CREAM)
	Glyphs.closer(self, closer(), "down")
	_draw_gained()
	_draw_help()
	if now == Now.RUB and _idle > IDLE and not _game.sim.seen(TOLD):
		_draw_how()


func _draw_choices() -> void:
	for i in _tabs.size():
		var box := part_box(i)
		Tray.well(self, box, _tabs[i] == part)
		var made_of: Variant = stage.it.look.get(_tabs[i])
		var picture: Texture2D = _game.hud.thumbs.get(made_of) if made_of != null else null
		if picture:  # What it will be made of, so that one still to be chosen looks different.
			draw_texture_rect(picture, Rect2(box.position + Vector2(5, 9), Vector2.ONE * 26.0), false)
			box = box.grow_individual(-28, 0, 0, 0)
		BenchJobs.word(self, _part_name(_tabs[i]), box, 18, Tray.RIM)
	var all := [] if _is_locked() else _choices()
	var wide := pick_wide()
	for i in all.size():
		var at := of_middle(i)
		Tray.well(self, Rect2(at - Vector2(wide * 0.5 - 2.0, 31), Vector2(wide - 4.0, 70)), _has_chosen(all[i]))
		var picture: Texture2D = _game.hud.thumbs.get(all[i])
		if picture:
			draw_texture_rect(picture, Rect2(at - Vector2(21, 27), Vector2.ONE * 42.0), false)
		var needs := _needs(all[i])
		var there := mini(_left_for(all[i]), needs)
		var under := Rect2(at + Vector2(-wide * 0.5, 15), Vector2(wide, 20))
		BenchJobs.word(self, "%d of %d" % [there, needs], under, 14, CREAM if there >= needs else LACKS)
		if there < needs:
			draw_line(Vector2(at.x - 17.0, under.end.y - 1.0), Vector2(at.x + 17.0, under.end.y - 1.0), LACKS, 1.6)
	if now == Now.MEND or _is_locked():
		_draw_button()


func _draw_button() -> void:
	var b := _button()
	Tray.well(self, mend_box(), b.lit, _press > 0.0)
	BenchJobs.word(self, b.says, mend_box(), 21, LACKS if b.has("lacks") else CREAM if b.lit else Color(CREAM, 0.7))


## How many have been mended, and the next special one as a shadow of itself, which hasn't washed up yet.
func _draw_count() -> void:
	var y := low_box().position.y
	BenchJobs.word(self, _said.whole % SeaFinds.whole(_game.sim), Rect2(14, y + 6, 88, 44), 17, Color(CREAM, 0.85))
	if next_picture == "":
		return
	var at := Vector2(130, y + 28)
	draw_circle(at, 25.0, Color("7fa9a4"), true, -1.0, true)
	var picture: Texture2D = _game.hud.thumbs.get("find:" + next_picture)
	if picture:
		draw_texture_rect(picture, Rect2(at - Vector2(20, 21), Vector2.ONE * 40.0), false, Color(0.02, 0.09, 0.12))
	BenchJobs.word(self, _said.next, Rect2(at.x + 28.0, y + 6, 96, 44), 17, Color(CREAM, 0.85))


## What the barnacles and the weed left behind, on its way to the satchel.
func _draw_gained() -> void:
	if _gained_for <= 0.0:
		return
	var clear := smoothstep(0.0, 0.6, _gained_for) * smoothstep(4.0, 3.7, _gained_for)
	var at := Vector2(size.x * 0.5 - (_gained.size() - 1) * 46.0, maxf(_safe.x + 70.0, stage.on_screen().position.y - 46.0))
	for m: String in _gained:
		var picture: Texture2D = _game.hud.thumbs.get(m)
		if picture:
			draw_texture_rect(picture, Rect2(at - Vector2(40, 20), Vector2.ONE * 40.0), false, Color(1, 1, 1, clear))
		var points := Paper.pt(20)
		var from := at + Vector2(3, points * 0.34)
		draw_string_outline(_font, from, "+%d" % int(_gained[m]), HORIZONTAL_ALIGNMENT_LEFT, -1, points, 6, Color(NIGHT, 0.7 * clear))
		draw_string(_font, from, "+%d" % int(_gained[m]), HORIZONTAL_ALIGNMENT_LEFT, -1, points, Color(CREAM, clear))
		at.x += 92.0


func _draw_help() -> void:
	if help == "":
		return
	var points := Paper.pt(20)
	var wide := size.x - 40.0 - Tray.CLOSER * 2.0 - 10.0
	var high := _font.get_multiline_string_size(help, HORIZONTAL_ALIGNMENT_CENTER, wide, points).y
	var from := Vector2(20.0 if not Tray.left else 30.0 + Tray.CLOSER * 2.0, tray_top() - 14.0 - high + _font.get_ascent(points))
	draw_multiline_string_outline(_font, from, help, HORIZONTAL_ALIGNMENT_CENTER, wide, points, -1, 6, Color(NIGHT, 0.7))
	draw_multiline_string(_font, from, help, HORIZONTAL_ALIGNMENT_CENTER, wide, points, -1, CREAM)
	if who != "":
		var small := Paper.pt(15)
		var over := from - Vector2(0, _font.get_ascent(points) + small * 0.35)
		draw_string_outline(_font, over, who, HORIZONTAL_ALIGNMENT_CENTER, wide, small, 6, Color(NIGHT, 0.7))
		draw_string(_font, over, who, HORIZONTAL_ALIGNMENT_CENTER, wide, small, Color("f3d078"))


## A light that slides over it as a finger would, for somebody who hasn't touched it yet.
func _draw_how() -> void:
	var box := stage.on_screen()
	var k := fposmod(_idle - IDLE, 2.6) / 1.7
	if k > 1.0:
		return
	var at := box.position + box.size * Vector2(0.25 + 0.5 * k, 0.42 + 0.12 * sin(k * TAU))
	var clear := sin(k * PI)
	for i in 3:
		draw_circle(at, 26.0 - i * 7.0, Color(1.0, 0.95, 0.78, 0.20 * clear), true, -1.0, true)
