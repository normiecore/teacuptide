class_name Cleaning
extends Control
## The workbench with something from the sea on it: a finger rubs the sand and the barnacles off, then the player chooses what
## each missing part is made of, and it is mended. It lies over the whole screen while somebody stands there, like Making.
## The thing itself and all that falls off it are in play/cleaning_stage.gd, the rules in core/sea_finds.gd.
##
## On the tray, while it is dirty: Back, how many finds are whole and which comes next. Once it is clean it is laid out as
## play/bench_tray.gd says, for one missing part at a time. The large button goes on to the next part, and Back to the last.

signal done
signal back  ## To everything that can be done here.
signal set_out  ## The mended find is wanted out of the satchel at once.

enum Now { RUB, REVEAL, MEND, SETTLE, WHOLE }

const CREAM := Potting.CREAM
const NIGHT := Potting.NIGHT
const SLIP := 12.0
const NEAR := 34.0  ## Points round the thing where a touch doesn't step back from the bench.
const TURN := 0.010  ## Of a turn for each point a finger goes.
const ROW := 46.0  ## Height of the row that polishes it too.
const TOLD := "rubbed"  ## Somebody who has seen this has cleaned a find before.
const IDLE := 3.0  ## Seconds before the light shows how, the first time.
const POLISH := "polish"

var now := Now.RUB
var help := ""
var who := ""  ## Who says it, if anybody does.
var stage: CleaningStage
var closing := false
var part := ""  ## The part that is being chosen for.
var made := {}  ## What it was mended into.
var looked_in := false  ## What was locked in something has been taken out.
var next_picture := ""  ## The key of the picture of the next special find.
var _parts := []  ## All that are missing.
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


func _init(main: Node, on: CleaningStage, safe: Vector2) -> void:
	_game = main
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
	next_picture = SeaFinds.next_special(_game.sim)
	if next_picture != "":
		_paint_next(next_picture)


func _paint_next(id: String) -> void:
	await CleaningStage.paint(_game, id)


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


func _is_choosing() -> bool:
	return now in [Now.MEND, Now.SETTLE] and not _is_locked()


## The lowest row. Back is always at its left.
func low_box() -> Rect2:
	return BenchTray.buttons(size, _safe.y)


func back_box() -> Rect2:
	return BenchTray.back_box(low_box())


func _polishes() -> bool:
	return _is_choosing() and SeaFinds.can_polish(_game.sim) and part == _parts[-1]


func polish_box() -> Rect2:
	var high := ROW if _polishes() else 0.0
	return Rect2(BenchTray.PAD, low_box().position.y - BenchTray.GAP - high, size.x - BenchTray.PAD * 2.0, high)


func of_box() -> Rect2:
	return Rect2(BenchTray.PAD, polish_box().position.y - (6.0 if _polishes() else 0.0) - BenchTray.cells_high(), size.x - BenchTray.PAD * 2.0, BenchTray.cells_high())


func heading_box() -> Rect2:
	return Rect2(BenchTray.PAD + 2.0, of_box().position.y - BenchTray.heading_high(), size.x - BenchTray.PAD * 2.0 - 4.0, BenchTray.heading_high())


func tray_top() -> float:
	return heading_box().position.y - BenchTray.LIP if _is_choosing() else low_box().position.y - Tray.LIP - 6.0


func closer() -> Vector2:
	return Tray.closer_at(size.x, tray_top())


func _choices() -> Array:
	return SeaFinds.choices(_game.sim, _about(part)) if part != "" else []


func of_middle(i: int) -> Vector2:
	return BenchTray.cell(i, _choices().size(), of_box()).get_center()


func mend_box() -> Rect2:
	return BenchTray.go_box(low_box())


func set_out_box() -> Rect2:
	var all := mend_box()
	return Rect2(all.end.x - 136.0, all.position.y, 136.0, all.size.y)


func ask_middle() -> Vector2:
	return Vector2(size.x - 38.0, low_box().get_center().y)


# --- Choosing -----------------------------------------------------------------------------------------------------


func _about(which: String) -> Dictionary:
	for p: Dictionary in SeaFinds.parts(stage.it.id):
		if p.part == which:
			return p
	return {}


func _to_mending() -> void:
	now = Now.MEND
	_parts = SeaFinds.parts(stage.it.id).map(func(p: Dictionary) -> String: return p.part)
	help = SeaFinds.all()[stage.it.id].clean
	who = "Nipper"
	if not _parts.is_empty():
		_show(_open_part() if _open_part() != "" else _parts[-1])


func _show(which: String) -> void:
	part = which
	if stage.is_inside_tree():
		stage.show_part(part)


func _part_name(which: String) -> String:
	return _about(which).name


## The one after this, or "" on the last.
func _next_part() -> String:
	var i := _parts.find(part) + 1
	return _parts[i] if i > 0 and i < _parts.size() else ""


## How many of a material are left for this part, when the others have had theirs.
func _left_for(material: String, what := part) -> int:
	var others: Dictionary = stage.it.look.duplicate()
	others.erase(what)
	return maxi(0, int(_game.sim.state.bag.materials.get(material, 0)) - int(SeaFinds.cost(stage.it.id, others).get(material, 0)))


func _needs(material: String) -> int:
	return int(_about(part).of[material])


func _has_chosen(material: String) -> bool:
	return stage.it.look.get(part) == material


## The part nothing has been chosen for yet, or "".
func _open_part() -> String:
	for p: String in _parts:
		if not stage.it.look.has(p):
			return p
	return ""


func choose(material: String) -> void:
	SeaFinds.choose(_game.sim, part, material)
	stage.show_part(part, true)
	_game.sound.effect("place", 1.15 + randf() * 0.1, 0.5)
	who = ""
	help = ""
	if _left_for(material) < _needs(material):
		help = _where_from(material, _needs(material) - _left_for(material))


## Beeswax on the whole of it as well, or not after all.
func polish() -> void:
	SeaFinds.polish(_game.sim, not stage.it.look.has(POLISH))
	stage.show_part(POLISH, true)
	_game.sound.effect("place", 1.15 + randf() * 0.1, 0.5)
	who = ""
	help = ""
	var wax: String = SeaFinds.POLISH.keys()[0]
	var short: int = SeaFinds.POLISH[wax] - _left_for(wax, POLISH)
	if stage.it.look.has(POLISH) and short > 0:
		help = _where_from(wax, short)


func _where_from(material: String, n: int) -> String:
	var from := Materials.home_of(material)
	var what: String = _game.words.home.stuff_where.what[material]
	return _said.where.format({"n": n, "what": what, "where": _game.where_from(material)}) if from == "" or _game.sim.been_to(from) else _said.needs.format({"n": n, "what": _game.words.cards.stuff[material]})


## The one button: it goes to the next part, says what is missing, or mends.
func _button() -> Dictionary:
	if _is_locked():
		return {"says": _said.look_in if _still_to_look() else _said.open if SeaFinds.can_mend(_game.sim) or now == Now.SETTLE else _said.wants_key, "lit": now != Now.MEND or SeaFinds.can_mend(_game.sim)}
	if not stage.it.look.has(part):
		return {"says": _said.mend if _next_part() == "" else _said.next_part, "lit": false}
	if _next_part() != "":
		return {"says": _said.next_part, "lit": true, "to": _next_part()}
	var lacks := SeaFinds.lacks(_game.sim, stage.it.id, stage.it.look)
	if not lacks.is_empty():
		var of: String = lacks.keys()[0]
		return {"says": BenchTray.more(lacks[of], _game.words.cards.stuff[of]), "lit": false, "lacks": of, "n": lacks[of]}
	if _open_part() != "":  # An older build could choose for the last part first.
		return {"says": _part_name(_open_part()), "lit": true, "to": _open_part()}
	return {"says": _said.mend, "lit": true}


## To the part before this one, or to everything that can be done here.
func go_back() -> void:
	if now in [Now.REVEAL, Now.SETTLE]:
		return
	var i := _parts.find(part)
	if now == Now.MEND and i > 0:
		_show(_parts[i - 1])
		help = ""
		who = ""
	else:
		back.emit()


func press() -> void:
	if _still_to_look():
		_look_in()
		return
	var b := _button()
	if b.has("to"):
		_show(b.to)
		help = ""
		who = ""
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
	if _on in ["back", "mend", "set_out", "ask"]:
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
	if back_box().grow(3).has_point(at):
		return "back"
	if now == Now.MEND:
		if mend_box().grow(3).has_point(at):
			return "mend"
		if _is_choosing() and of_box().has_point(at):
			return "of"
		if _polishes() and polish_box().has_point(at):
			return "polish"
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
		if at.y - _from.y > Tray.PULLED and at.y - _from.y > absf(at.x - _from.x):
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
		"back": go_back()
		"polish": polish()
		"of":
			var all := _choices()
			for i in all.size():
				if BenchTray.cell(i, all.size(), of_box()).grow(4).has_point(at):
					choose(all[i])
					break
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
	BenchTray.back(self, low_box(), _press > 0.0 and _on == "back")
	match now:
		Now.MEND, Now.SETTLE: _draw_choices()
		Now.WHOLE when _still_to_look():
			_draw_button()
		Now.WHOLE:
			_draw_count()
			if _can_set_out():
				BenchTray.go(self, set_out_box(), _game.words.satchel.place, true, _press > 0.0 and _on == "set_out")
		_:
			if _has_count():
				_draw_count()
				var at := ask_middle()
				draw_circle(at, 21.0, Tray.RIM, true, -1.0, true)
				draw_circle(at, 19.0, Tray.LIT if _press == 0.0 else Tray.WELL, true, -1.0, true)
				BenchTray.word(self, "?", Rect2(at - Vector2(22, 22), Vector2(44, 44)), 22, CREAM)
	Glyphs.closer(self, closer(), "down")
	_draw_gained()
	BenchTray.say(self, help, tray_top(), who)
	if now == Now.RUB and _idle > IDLE and not _game.sim.seen(TOLD):
		_draw_how()


func _draw_choices() -> void:
	if not _is_locked():
		BenchTray.heading(self, _said.make_part % _part_name(part).to_lower(), heading_box(), _said.part_of % [_parts.find(part) + 1, _parts.size()] if _parts.size() > 1 else "")
		BenchTray.cells(self, of_box(), _choices().map(func(m: String) -> Dictionary: return {"picture": _game.hud.thumbs.get(m), "name": _game.words.cards.stuff[m], "there": _left_for(m), "needs": _needs(m), "on": _has_chosen(m)}))
		if _polishes():
			_draw_polish()
	if now == Now.MEND or _is_locked():
		_draw_button()


func _draw_polish() -> void:
	var box := polish_box()
	var yes: bool = stage.it.look.has(POLISH)
	Tray.well(self, box, yes, _down and _on == "polish")
	var wax: String = SeaFinds.POLISH.keys()[0]
	var picture: Texture2D = _game.hud.thumbs.get(wax)
	if picture:
		draw_texture_rect(picture, Rect2(box.position + Vector2(8, 6), Vector2.ONE * 34.0), false)
	var at := Vector2(box.end.x - 24.0, box.get_center().y)
	draw_circle(at, 12.0, Tray.RIM, true, -1.0, true)
	draw_circle(at, 10.0, Tray.WELL, true, -1.0, true)
	if yes:
		draw_polyline(PackedVector2Array([at + Vector2(-5, 0), at + Vector2(-1.5, 4), at + Vector2(5.5, -4.5)]), Tray.RIM, 2.6, true)
	var middle := box.position.x + 48.0 + (box.size.x - 90.0) * 0.5
	BenchTray.word(self, _said.polish, Rect2(box.position.x + 48.0, box.position.y, middle - box.position.x - 48.0, box.size.y), 17, Tray.RIM, HORIZONTAL_ALIGNMENT_LEFT)
	var needs: int = SeaFinds.POLISH[wax]
	var there := mini(_left_for(wax, POLISH), needs)
	var under := Rect2(middle, box.position.y, box.end.x - 42.0 - middle, box.size.y)
	var says := "%d of %d %s" % [there, needs, _game.words.home.stuff_where.what[wax]]
	if there < needs:
		BenchTray.lack(self, says, under, 15)
	else:
		BenchTray.word(self, says, under, 15, Tray.RIM)


func _draw_button() -> void:
	var b := _button()
	BenchTray.go(self, mend_box(), b.says, b.lit, _press > 0.0 and _on == "mend", b.has("lacks"))


## How many have been mended, and the next special one as a shadow of itself, which hasn't washed up yet.
func _draw_count() -> void:
	var y := low_box().position.y
	var x := back_box().end.x + 6.0
	BenchTray.word(self, _said.whole % SeaFinds.whole(_game.sim), Rect2(x, y, 74, BenchTray.HIGH), 17, BenchTray.FAINT)
	if next_picture == "" or _can_set_out():  # Then its button needs the room.
		return
	var at := Vector2(x + 104.0, y + BenchTray.HIGH * 0.5)
	draw_circle(at, 23.0, Color("7fa9a4"), true, -1.0, true)
	var picture: Texture2D = _game.hud.thumbs.get("find:" + next_picture)
	if picture:
		draw_texture_rect(picture, Rect2(at - Vector2(19, 20), Vector2.ONE * 38.0), false, Color(0.02, 0.09, 0.12))
	BenchTray.word(self, _said.next, Rect2(at.x + 27.0, y, size.x - 64.0 - at.x - 27.0, BenchTray.HIGH), 17, BenchTray.FAINT)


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
