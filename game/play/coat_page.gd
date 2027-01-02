class_name CoatPage
extends YardPage
## Choosing how a hut or a cottage looks (core/coat.gd): what its roof is of, and the colours of the roof, the walls and the
## door. The house itself stands over the tray and wears whatever is touched, and nothing has changed until it is kept.
## It is laid out and touched like the tray for building on. play/house_look.gd opens it.

signal tried  ## Something else was touched, so the house has to be dressed again.
signal kept

var coat := {}
var was := {}  ## As the house is now.
var walls := false  ## Which of the two halves is open.
var finished := false  ## Seen with every stage built.
var grows := false  ## It has stages still to come, so that there is a finished one to see.
var later := false  ## It isn't made yet, and is paid for when it is.
var can_roof := true
var lacks_for := Callable()  ## A look to what there is too little of for it.
var asks_for := Callable()  ## And to what it takes, [asked, back].
var list := Callable()


func _init(for_id: String, words: Dictionary, safe: Vector2) -> void:
	super(for_id, words, safe)


func is_machine() -> bool:
	return false


func is_changed() -> bool:
	return coat.hash() != was.hash()


# --- Where things are ---------------------------------------------------------------------------------------------


func _tab() -> float:
	return maxf(44.0, 30.0 + 14.0 * _grown())


func button_box() -> Rect2:
	var high := 50.0 * _grown()
	var box := Rect2(Tray.PAD, size.y - _safe.y - 12.0 - high, size.x - Tray.PAD * 2.0, high)
	return box.grow_side(SIDE_LEFT, -box.size.x * 0.42 - 8.0) if grows else box


## The button that shows it finished, or as it is.
func ahead_box() -> Rect2:
	var box := button_box()
	return Rect2(Tray.PAD, box.position.y, box.position.x - Tray.PAD - 8.0, box.size.y) if grows else Rect2()


func _line(n: int) -> Rect2:
	var high := 36.0 + 18.0 * _grown()
	return Rect2(Tray.PAD, button_box().position.y - 8.0 - (high + 6.0) * (n + 1) + 6.0, size.x - Tray.PAD * 2.0, high)


func tab_box(i: int) -> Rect2:
	var wide := (size.x - Tray.PAD * 2.0 - 6.0) * 0.5
	return Rect2(Tray.PAD + i * (wide + 6.0), _line(1).position.y - 8.0 - _tab(), wide, _tab())


func tray_top() -> float:
	return tab_box(0).position.y - Tray.LIP - 2.0


## What lies in the upper row and in the lower: [part, what can be chosen].
func rows() -> Array:
	return [["wall", Coat.WALLS[Sites.of(id)].keys()], ["door", Coat.DOORS.keys()]] if walls else [["roof", Coat.ROOFS], ["tint", Coat.TINTS[coat.roof].keys()]]


func choice_box(row: int, i: int) -> Rect2:
	var line := _line(1 - row)
	var wide: float = line.size.x / rows()[row][1].size()
	return Rect2(line.position.x + wide * i, line.position.y, wide, line.size.y).grow_individual(-2, 0, -2, 0)


# --- Touch --------------------------------------------------------------------------------------------------------


func _at(at: Vector2) -> String:
	if at.distance_to(closer()) < Tray.CLOSER + 6.0 or at.y < tray_top():
		return "away"
	if button_box().grow(4).has_point(at):
		return "button"
	if ahead_box().has_point(at):
		return "ahead"
	for i in 2:
		if tab_box(i).has_point(at):
			return "tab:%d" % i
	for row in 2:
		for i: int in rows()[row][1].size():
			if choice_box(row, i).grow(2).has_point(at):
				return "%s:%s" % [rows()[row][0], rows()[row][1][i]]
	return ""


func _do(what: String) -> void:
	match what:
		"": pass
		"away": done.emit()
		"ahead":
			finished = not finished
			tried.emit()
		"button":
			if not is_changed():
				return
			var short: Dictionary = {} if later else lacks_for.call(coat)
			if short.is_empty():
				kept.emit()
			else:
				help = about.call(short.keys()[0])
		_:
			var on := what.get_slice(":", 1)
			if what.begins_with("tab:"):
				walls = on == "1"
				help = ""
				tried.emit()
				return
			_choose(what.get_slice(":", 0), on)


func _choose(part: String, on: String) -> void:
	help = ""
	if part == "roof" and on != coat.roof:
		if not can_roof and on != was.roof:
			help = said.site
			return
		coat.tint = was.tint if on == was.roof else Coat.usual_tint(id, on)
	coat[part] = on
	if part == "roof" and coat.roof != was.roof:
		var back: Dictionary = asks_for.call(coat)[1]
		help = said.back.format({"back": list.call(back)})
	tried.emit()


# --- Drawing ------------------------------------------------------------------------------------------------------


func _draw_shelves() -> void:
	for i in 2:
		var box := tab_box(i)
		Tray.well(self, box, walls == (i == 1), _down and _on == "tab:%d" % i)
		_middle(said.walls if i == 1 else said.roof, box, 18, CREAM)
	for row in 2:
		var part: String = rows()[row][0]
		for i: int in rows()[row][1].size():
			var what: String = rows()[row][1][i]
			var box := choice_box(row, i)
			Tray.well(self, box, coat[part] == what, _down and _on == part + ":" + what, 0.55 if part == "roof" and not can_roof and what != was.roof else 1.0)
			var name_high := 17.0 * _grown()
			var at := Vector2(box.get_center().x, box.position.y + (box.size.y - name_high) * 0.5 + 1.0)
			if part == "roof":
				_roof(at, minf(box.size.y - name_high - 6.0, box.size.x * 0.6) * 0.5, what)
			else:
				_drop(at, minf(13.0 * lerpf(1.0, _grown(), 0.5), box.size.x * 0.4), Color(Coat.colours(id, part, coat.roof)[what]))
			_middle(said.names[what], Rect2(box.position.x - 1.0, box.end.y - name_high - 3.0, box.size.x + 2.0, name_high), 13, CREAM)
	if grows:
		Tray.well(self, ahead_box(), false, _down and _on == "ahead")
		_middle(said.now if finished else said.finished, ahead_box(), 17, CREAM)
	var short: Dictionary = {} if later else lacks_for.call(coat)
	var asked: Dictionary = {} if later else asks_for.call(coat)[0]
	var changed := is_changed()
	var words: String = said.keep if not changed else said.lacks.format({"wants": list.call(short)}) if not short.is_empty() else said.keep if asked.is_empty() else said.keep_for.format({"cost": list.call(asked)})
	Tray.well(self, button_box(), changed and short.is_empty(), changed and _down and _on == "button", 1.0 if changed else 0.5)
	_middle(words, button_box(), 20, LACKS if not short.is_empty() else CREAM if changed else Color(CREAM, 0.7))


## A small roof of that kind, seen from its end: what it is laid with shows along the slope.
func _roof(at: Vector2, r: float, kind: String) -> void:
	var tone := Color(Coat.TINTS[kind].values()[0])
	var thick: float = {"thatch": 0.42, "turf": 0.34, "copper": 0.12}.get(kind, 0.22) * r
	var ridge := at + Vector2(0, -r * 0.8)
	for s: float in [-1.0, 1.0]:
		var eave := at + Vector2(s * r * 1.25, r * 0.55)
		var down := Vector2(0, thick)
		draw_colored_polygon([ridge, eave, eave + down, ridge + down], tone.darkened(0.12 if s < 0.0 else 0.0))
		var n: int = {"tile": 4, "shingle": 3, "copper": 0}.get(kind, 0)
		for i in n:  # Each course stands a little proud of the one below.
			var on := ridge.lerp(eave, (i + 0.5) / n)
			if kind == "tile":
				Glyphs.dot(self, on + down * 0.1, thick * 0.62, tone.lightened(0.12))
			else:
				draw_line(on, on + down, tone.darkened(0.3), 1.5, true)
		if kind in ["thatch", "turf"]:
			for i in 5:
				var on := ridge.lerp(eave, (i + 0.6) / 5.0)
				var tip := Vector2(s * 1.5, -r * 0.22) if kind == "turf" else down * 1.15 + Vector2(s * 1.0, 0)
				draw_line(on + (Vector2.ZERO if kind == "turf" else down * 0.5), on + tip, tone.lightened(0.18) if kind == "turf" else tone.darkened(0.25), 1.5, true)
		draw_line(ridge, eave, tone.lightened(0.2), 1.5, true)
	draw_colored_polygon([ridge + Vector2(0, thick), at + Vector2(-r * 0.95, r * 0.55 + thick * 0.8), at + Vector2(r * 0.95, r * 0.55 + thick * 0.8)], Color(CREAM, 0.16))
	Glyphs.dot(self, ridge + Vector2(0, thick * 0.3), maxf(2.0, thick * 0.5), tone.darkened(0.2))


## A drop of glaze with the light on it.
func _drop(at: Vector2, r: float, color: Color) -> void:
	Glyphs.dot(self, at + Vector2(0, 1.5), r + 0.8, color.darkened(0.38))
	Glyphs.dot(self, at, r, color)
	Glyphs.dot(self, at - Vector2(r, r) * 0.34, r * 0.2, Color(1, 1, 1, 0.6))
