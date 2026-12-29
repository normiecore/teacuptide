class_name Sewing
extends VisitPart
## The patchwork blanket: sit on it, and it grows by a patch now and then, in the colours of whoever sits there.
## It is a thing in the home from the start, so it can wait half made for weeks, and the host can go on with it alone.
## The home's own phone adds every patch, and the others see it change as they see anything else change. They tell each
## other only: dye {c, p} (a guest: I'd like this colour. The host: this is yours, and so is this mark), and sewn {u}
## (it is finished). What a blanket keeps is in core/friends.gd, and what it looks like in look/models/sewing_models.gd.

const SEWS := "floor"  ## How somebody sits at it. PersonModel is getting "mend", with moving hands, and then this is that.
const SITS := ["floor", "mend"]
const PACE := 20.0  ## Seconds of sitting for a patch.
const HEAD_START := 12.0  ## Of the first one, so that it is soon clear what sitting here does.
const LOOK := 0.5  ## Seconds between looks at who sits where.
const TALL := 48.0

var _dyes := Control.new()  ## The eight colours, low on the screen.
var _shown := 0.0
var _lift := 0.0  ## How far they have moved up out of the way of words.
var _color := -1  ## Mine, or -1 until it is settled.
var _mark := -1  ## Mine, once I have sewn a patch here.
var _chosen := false  ## By a touch, so the host's first idea no longer counts.
var _on := {}  ## The unfinished blanket I'm sitting on, or {}.
var _next_look := 0.0
var _sat := {}  ## Whoever decides: seconds each has sat since their last patch. "me" is the player.
var _dye := {}  ## And the colour each sews with,
var _places := {}  ## and whose name on which blanket is theirs: "id uid" to a place in `by`.
var _known := {}  ## Blankets that have been seen here, so that a new one can be told of.
var _cheered := {}  ## Finished ones that have been cheered for.
var _told_of := 0


func build() -> void:
	_dyes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dyes.modulate.a = 0.0
	_dyes.visible = false
	_dyes.draw.connect(_draw_dyes)
	game.hud.add_over(_dyes)


func began() -> void:
	_forget()
	for item: Dictionary in _blankets():
		_known[int(item.uid)] = true


func ended() -> void:
	_forget()


func _forget() -> void:
	_sat.clear()
	_dye.clear()
	_places.clear()
	_known.clear()
	_cheered.clear()
	_color = -1
	_mark = -1
	_chosen = false


## What lies in there is no news.
func moved_place() -> void:
	for item: Dictionary in _blankets():
		_known[int(item.uid)] = true


func went(id: String) -> void:
	_sat.erase(id)
	_dye.erase(id)


## Runs whether or not there is company, because a blanket goes on growing without it.
func _process(dt: float) -> void:
	_next_look -= dt
	if _next_look <= 0.0:
		_next_look = LOOK
		_look_round()
	_show_dyes(dt)


func _look_round() -> void:
	if game.sim == null or not is_instance_valid(game.home) or not game.sim.state.has("home"):
		return
	_on = sits_on("me")
	if _on.is_empty() and game.person.action == "mend" and _is_mine_done():
		game.person.action = "floor"
	if not visit.away.on():
		_sew("me", LOOK)
		for id: String in visit.others():  # Each where they are, which need not be where I am.
			visit.in_place(visit.place_of(id), _sew.bind(id, LOOK))
	elif not visit._turning:
		_look_for_new()


func _is_mine_done() -> bool:
	var at: Vector2i = game.walker.tile
	return _blankets().any(func(i: Dictionary) -> bool: return at in _cells(i) and Friends.is_sewn(i.get("sewn")))


func _blankets() -> Array:
	return game.here_sim().state.home.items.filter(func(i: Dictionary) -> bool: return i.id == Friends.BLANKET)


func _unfinished() -> Array:
	return _blankets().filter(func(i: Dictionary) -> bool: return not Friends.is_sewn(i.get("sewn")))


func _cells(item: Dictionary) -> Array[Vector2i]:
	return game.here_sim().cells(item.id, Sim.tile_of(item), int(item.turn))


## The unfinished blanket somebody is sitting on, or {}.
func sits_on(id: String) -> Dictionary:
	var at := Vector2i(-99, -99)
	if id == "me":
		if game.shore == null and game.walker._seated and game.person.action in SITS:
			at = game.walker.tile
	elif visit.company.people.has(id):
		var g: Company.Guest = visit.company.people[id]
		if g.place != Together.BEACH and not g.between and (g.seated or g.down) and g.stance.get("a", "") in SITS:
			at = g.goal if g.down else g.walker.tile
	if at.x > -99:
		for item: Dictionary in _unfinished():
			if at in _cells(item):
				return item
	return {}


# --- Setting it out -----------------------------------------------------------------------------------------------


## The host has chosen it. One that is waiting to be finished comes first, wherever it is.
func set_out() -> void:
	game.hud.close()
	if not visit.hosting() or visit.my_place() != 0:
		return
	if not _unfinished().is_empty():
		_say("out_already")
		return
	var tile: Variant = _room()
	if tile == null:
		visit.say("build_no_room", {"wide": 2, "deep": 2}, 5.0)
		return
	var sim: Sim = game.sim
	var now: float = game.clock.now()
	var item := _waiting()
	if item.is_empty():
		item = {"id": Friends.BLANKET, "from_place": sim.state.crab.place, "skin": null, "by": [], "built_utc": now, "sewn": ""}
		sim.state.bag.stored_items.append(item)
	item = sim.place_stored(Friends.BLANKET, tile, 0, now)
	if item.is_empty():
		return
	_known[int(item.uid)] = true
	game.home.refresh()
	game.home.pop(int(item.uid), 0.06)
	game.hands.thud(item.id, 0.9)
	_say("out")


## The unfinished one in the satchel, put where the next one is taken from, or {}.
func _waiting() -> Dictionary:
	var kept: Array = game.sim.state.bag.stored_items
	for item: Dictionary in kept:
		if item.id == Friends.BLANKET and not Friends.is_sewn(item.get("sewn")):
			kept.erase(item)
			kept.append(item)
			return item
	return {}


## Clear ground, with nothing standing on it, since every corner is for somebody.
func _room() -> Variant:
	var full := {}
	for item: Dictionary in game.sim.state.home.items:
		if not game.content.is_ground(item.id):
			for cell in _cells(item):
				full[cell] = true
	var people: Dictionary = visit.company.tiles().merged({visit.company.tile_of("me"): "me"})
	var tile: Variant = Friends.room_for(game.sim, Friends.BLANKET, game.walker.tile, full.merged(people))
	return tile if tile != null else Friends.room_for(game.sim, Friends.BLANKET, game.walker.tile, full)


## A guest is told when the host puts one out.
func _look_for_new() -> void:
	for item: Dictionary in _unfinished():
		if not _known.has(int(item.uid)):
			_known[int(item.uid)] = true
			_say("out")


# --- Sitting down -------------------------------------------------------------------------------------------------


## Sits me down on the blanket that isn't finished yet.
func join() -> void:
	var from: Vector2i = game.walker.tile
	var all := _unfinished()
	all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (Sim.tile_of(a) - from).length_squared() < (Sim.tile_of(b) - from).length_squared())
	if not all.is_empty() and sits_on("me").is_empty():
		_sit(all[0])


func use(thing: Dictionary) -> bool:
	match thing.id:
		Friends.BLANKET:
			game.sound.play("tap")
			if game.walker._seated and game.walker.tile in _cells(thing):
				_tell_of(thing)
			else:
				_sit(thing)
		Friends.CUSHION: _tell_of(thing)
		_: return false
	return true


## On the nearest corner nobody has, facing the middle.
func _sit(item: Dictionary) -> void:
	var taken := visit.company.tiles()
	var from: Vector2i = game.walker.tile
	var free: Array = _cells(item).filter(func(t: Vector2i) -> bool: return game.open_at_home(t) and not taken.has(t))
	if free.is_empty():
		_say("full")
		return
	free.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return (a - from).length_squared() < (b - from).length_squared())
	var tile: Vector2i = free[0]
	var uid := int(item.uid)
	game.walker.go([tile] as Array[Vector2i], false, func() -> void: _sit_down(uid, tile))


func _sit_down(uid: int, tile: Vector2i) -> void:
	var item: Dictionary = game.here_sim().by_uid(uid)
	if item.get("id") != Friends.BLANKET or tile not in _cells(item):  # It has been lifted since.
		return
	if visit.company.tiles().has(tile):  # Somebody was quicker.
		_sit(item)
		return
	var home: Home = game.here_home()
	var middle := home.thing_middle(item.id, Sim.tile_of(item), int(item.turn), false)
	var corner := home.tile_middle(tile) - middle
	var seat: Vector3 = ObjectModels.SEATS.patchwork[0] * Vector3(signf(corner.x), 1.0, signf(corner.z))
	game.walker.take_seat(Transform3D(Basis(Vector3.UP, atan2(-corner.x, -corner.z)), middle + seat), "floor" if Friends.is_sewn(item.get("sewn")) else SEWS)
	game.hands.thud(item.id, 0.5)
	_tell_of(item)
	_next_look = 0.0


# --- Growing ------------------------------------------------------------------------------------------------------


## Somebody has sat for this much longer. Only where the home is kept.
func _sew(id: String, seconds: float) -> void:
	var item := sits_on(id)
	if item.is_empty():
		return
	if not _dye.has(id):
		_dye[id] = _unused_dye()
		_tell_dye(id, item)
	_sat[id] = float(_sat.get(id, HEAD_START)) + seconds
	if _sat[id] >= PACE:
		_sat[id] = 0.0
		_add_patch(item, id)


## Nobody has to choose a colour, so everybody starts with another one.
func _unused_dye() -> int:
	for c in SewingModels.GLAZES.size():
		if c not in _dye.values():
			return c
	return 0


func _add_patch(item: Dictionary, id: String) -> void:
	var sewn := Friends.tidy_sewn(item.get("sewn"))
	if sewn.length() >= Friends.PATCHES * 2:
		return
	var fresh := not _places.has(_place_key(item, id))
	visit.guests.did(id, "sew")
	item.sewn = sewn + "abcdefgh"[int(_dye[id])] + str(_place_of(item, id))
	game.sim.dirty = true
	if fresh:
		_tell_dye(id, item)
	if game.home:  # Nobody may have that room up on this phone.
		game.home.refresh()
	if game.shore == null and _is_with_me(id):
		game.hands.thud(item.id, 0.35)
	if Friends.is_sewn(item.sewn):
		_finish(item, _is_with_me(id))


## Whether somebody is in the garden or the room I am in.
func _is_with_me(id: String) -> bool:
	return id == "me" or visit.place_of(id) == visit.my_place()


func _place_key(item: Dictionary, id: String) -> String:
	return "%s %d" % [id, int(item.uid)]


## Which of the names on a blanket is this person's. Whoever comes back finds the mark they had. Two people with the same
## name each have one. Once it holds as many names as it can, somebody new is nobody in particular.
func _place_of(item: Dictionary, id: String) -> int:
	var key := _place_key(item, id)
	if _places.has(key):
		return _places[key]
	var name := _name_of(id)
	var by := Friends.tidy_sewers(item.get("by"))
	var taken := []
	for other: String in ["me"] + visit.others():
		if other != id:
			taken.append(_places.get(_place_key(item, other), -1))
	var at := Friends.MOST_SEWERS
	if name != "":
		at = by.size()
		for i in by.size():
			if by[i] == name and i not in taken:
				at = i
				break
		if at == by.size() and at < Friends.MOST_SEWERS:
			by.append(name)
	item.by = by
	_places[key] = at
	return at


func _name_of(id: String) -> String:
	return Friends.shown(game.sim) if id == "me" else str(visit._card(id).name)


## Which colour somebody has here, and which mark once they have one.
func _tell_dye(id: String, item: Dictionary) -> void:
	var place: int = _places.get(_place_key(item, id), -1)
	if id == "me":
		_mark = place
		_color = _dye[id]
		_dyes.queue_redraw()
	else:
		visit.party.tell("dye", {"c": _dye[id], "p": place}, id)


## The last patch is on. Everybody here gets a cushion, whether or not they sewed.
func _finish(item: Dictionary, here := true) -> void:
	var now: float = game.clock.now()
	item.built_utc = now
	game.sim._event("built_together", item.id, now)
	var cushion := {"kind": "stored", "id": Friends.CUSHION, "by": item.by, "built_utc": now, "sewn": item.sewn}
	Friends.receive(game.sim, cushion)
	game.hud.bump()
	if visit.hosting():
		visit._tell_changes()  # The last patch first, and then the news.
		visit.party.tell("sewn", {"u": int(item.uid)})
		for id: String in visit.others():
			visit._give(id, cushion.duplicate(true), {"why": "sewn"}, false)
	_celebrate(item, here)


## `here` is whether it lies where I am. If not, I only hear of it.
func _celebrate(item: Dictionary, here := true) -> void:
	_cheered[int(item.uid)] = true
	_next_look = 0.0
	game.crabs.tune([0, 4, 7, 12, 16, 19], 0.11, 0.5)
	game.buzz(0.6)
	_say("done", {"names": Friends.listed(sewers(item))}, 6.0)
	if game.shore != null or not here:
		return
	for id: String in ["me"] + visit.company.people.keys():
		visit.company.body(id).play("cheer")
	var home: Home = game.here_home()
	if home.things.has(int(item.uid)):
		game.crabs.sparkle(home.things[int(item.uid)].global_position + Vector3(0, 0.6, 0))


func told(id: String, what: String, with: Dictionary) -> bool:
	if what == "hi":
		_tell_again(id)
	if what not in ["dye", "sewn"]:
		return false
	var c := Friends.whole(with.get("c"), -1)
	if visit.hosting():
		if what == "dye" and c >= 0 and c < SewingModels.GLAZES.size():
			_dye[id] = c
	elif id == visit.party.host and visit.away.on():
		if what == "dye":
			_mark = clampi(Friends.whole(with.get("p"), -1), -1, SewingModels.MARKS.size() - 1)
			if not _chosen:
				_color = clampi(c, -1, SewingModels.GLAZES.size() - 1)
			_dyes.queue_redraw()
		else:
			var item: Dictionary = game.here_sim().by_uid(Friends.whole(with.get("u"), -1))
			if item.get("id") == Friends.BLANKET and Friends.is_sewn(item.get("sewn")) and not _cheered.has(int(item.uid)):
				_celebrate(item)
	return true


## After a moment out of reach both have the same colour and mark again.
func _tell_again(id: String) -> void:
	if visit.away.on():
		if id == visit.party.host and _chosen:
			visit.ask_host("dye", {"c": _color})
	elif _dye.has(id) and not sits_on(id).is_empty():
		_tell_dye(id, sits_on(id))


# --- Words --------------------------------------------------------------------------------------------------------


func _say(what: String, fill := {}, seconds := 5.0) -> void:
	game.hud.say(visit._start_name(Friends.say_in("sewing", what, fill)), seconds)


## What everybody whose patches are on it is called. A second person with the same name is "the other Fern".
func sewers(item: Dictionary) -> Array:
	var out := []
	for id: String in Friends.tidy_sewers(item.get("by")):
		var name := Friends.name_of(id)
		if name in out:
			name = Friends.say("the_other", {"name": name})
		if name not in out:
			out.append(name)
	return out


## Who has sewn it. On a finished one, each touch also says whose one of the marks is.
func _tell_of(item: Dictionary) -> void:
	var names := sewers(item)
	var by := Friends.tidy_sewers(item.get("by"))
	if names.is_empty():
		_say("begun" if not Friends.is_sewn(item.get("sewn")) else "by", {"names": "somebody"})
	elif not Friends.is_sewn(item.get("sewn")):
		if by == [Friends.shown(game.sim)]:
			_say("sewing_alone")
		else:
			_say("sewing_one" if names.size() == 1 else "sewing", {"names": Friends.listed(names), "name": names[0]})
	elif names.size() < by.size():  # Too many of one name to tell whose is whose.
		_say("by", {"names": Friends.listed(names)})
	else:
		var i := _told_of % names.size()
		_told_of += 1
		_say("by_marks", {"names": Friends.listed(names), "mark": Friends.mark_name(i), "name": names[i]}, 6.0)


# --- The colours --------------------------------------------------------------------------------------------------


func dyes_have(at: Vector2) -> bool:
	return _shown > 0.4 and Rect2(_dyes.position, _dyes.size).has_point(at)


## Whether a touch was on one of the colours. My next patches are that colour.
func pick_dye(at: Vector2) -> bool:
	if not dyes_have(at):
		return false
	var c := clampi(int((at.x - _dyes.position.x) / _dyes.size.x * SewingModels.GLAZES.size()), 0, SewingModels.GLAZES.size() - 1)
	game.sound.effect("tap", 1.0 + 0.05 * c, 0.6)
	game.buzz(0.15)
	_color = c
	_chosen = true
	if visit.away.on():
		visit.ask_host("dye", {"c": c})
	else:
		_dye["me"] = c
	_dyes.queue_redraw()
	return true


## They lie above the satchel while I sew, and make way for words, which come up in the same place.
func _show_dyes(dt: float) -> void:
	var hud: Hud = game.hud
	var on: bool = not _on.is_empty() and game.walker._seated and not hud.is_open() and not hud.cloth.open and not hud.framing and game.mode in [game.Mode.HOME, game.Mode.VISITING]
	if not on and _shown <= 0.0:
		return
	_shown = move_toward(_shown, float(on), dt * 4.0)
	var words := hud.toast_text() != ""
	var up: float = hud._said.get_line_count() * hud._said.get_line_height() + (Paper.pt(25) if hud._who.text != "" else 0) + 10.0 if words else 0.0
	_lift = up if game.less_motion() else lerpf(_lift, up, 1.0 - exp(-dt * 10.0))
	var screen: Vector2 = hud._root.get_viewport_rect().size
	_dyes.visible = _shown > 0.0
	_dyes.modulate.a = _shown
	var wide := minf(screen.x - 16.0, 440.0)
	if _dyes.size.x != wide:
		_dyes.size = Vector2(wide, TALL)
		_dyes.queue_redraw()
	_dyes.position = Vector2((screen.x - wide) * 0.5, roundf(screen.y - hud._safe.y - 104.0 - TALL - _lift))


## Eight little glazed dishes. Mine stands out by its size and its rim, and all of them have my mark, so that it is known
## again on the blanket.
func _draw_dyes() -> void:
	var step := _dyes.size.x / SewingModels.GLAZES.size()
	for i in SewingModels.GLAZES.size():
		var at := Vector2(step * (i + 0.5), TALL * 0.5)
		var mine := i == _color
		var r := 20.5 if mine else 16.5
		var glaze: Color = SewingModels.GLAZES[i][0]
		_dyes.draw_circle(at + Vector2(0, 2.0), r + 1.0, Color(0.02, 0.06, 0.10, 0.35), true, -1.0, true)
		_dyes.draw_circle(at, r, Hud.CREAM if mine else glaze.darkened(0.35), true, -1.0, true)
		_dyes.draw_circle(at, r - (3.5 if mine else 1.5), glaze, true, -1.0, true)
		if _mark > 0:
			_draw_mark(at, r * 0.62, SewingModels.GLAZES[i][1])
		_dyes.draw_arc(at, r - 6.0, PI * 1.08, PI * 1.42, 8, Color(1, 1, 1, 0.55), 2.2, true)


## The same marks as SewingModels sews. `r` is how far they reach.
func _draw_mark(at: Vector2, r: float, color: Color) -> void:
	var round_of := func(points: int, reach: Callable) -> void:
		var line := PackedVector2Array()
		for k in points:
			var a := k * TAU / points
			line.append(at + Vector2(cos(a), sin(a)) * r * reach.call(a))
		_dyes.draw_colored_polygon(line, color)
	match SewingModels.MARKS[_mark]:
		"spot": _dyes.draw_circle(at, r * 0.72, color, true, -1.0, true)
		"ring": _dyes.draw_arc(at, r * 0.62, 0.0, TAU, 28, color, r * 0.36, true)
		"diamond": round_of.call(4, func(_a: float) -> float: return 0.95)
		"star": round_of.call(20, func(a: float) -> float: return 0.42 + 0.55 * pow(0.5 + 0.5 * cos(a * 5.0 + PI * 0.5), 1.6))
		"stripe":
			for i in 3:
				_dyes.draw_rect(Rect2(at + Vector2(-r * 0.8, (i - 1) * r * 0.55 - r * 0.13), Vector2(r * 1.6, r * 0.26)), color)
		"cross":
			_dyes.draw_rect(Rect2(at - Vector2(r * 0.85, r * 0.2), Vector2(r * 1.7, r * 0.4)), color)
			_dyes.draw_rect(Rect2(at - Vector2(r * 0.2, r * 0.85), Vector2(r * 0.4, r * 1.7)), color)
		"check":
			_dyes.draw_rect(Rect2(at - Vector2.ONE * r * 0.7, Vector2.ONE * r * 0.7), color)
			_dyes.draw_rect(Rect2(at, Vector2.ONE * r * 0.7), color)
		"half": _dyes.draw_colored_polygon(PackedVector2Array([at + Vector2(-r, r) * 0.65, at + Vector2(r, -r) * 0.65, at + Vector2(r, r) * 0.65]), color)
