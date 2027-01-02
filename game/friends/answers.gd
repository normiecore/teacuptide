class_name Answers
extends VisitPart
## Answering somebody with one touch: what they did or said has a natural answer, and it waits a while at the bottom of
## the screen, on a strip of cloth between the speech button and the satchel. It goes by itself, without a sound, and
## nobody is told that it was left alone. There is only ever one.
## Two people who answer each other also turn to face each other, and dance in step. Every phone works that out for
## itself from the `with` of a gesture ("you" is whoever hears it), so no clocks have to agree.

const FOR := 12.0  ## Seconds it waits. They stand still while a page or the satchel covers it.
const COVERED := 18.0  ## But only this much longer, because then it is about a moment that has passed.
const LATELY := 8.0  ## Seconds after a gesture of mine in which the same one coming back is their answer to me.
const FOR_DANCE := 20.0  ## Seconds after somebody's dance in which a joiner gets them going again.
const BEAT := TAU / 5.6  ## Seconds of one sway in PersonModel's dance.
const SAME := ["clap", "cheer", "laugh", "bow", "dance"]  ## Gestures answered with themselves, in their own words.
const WORKS := ["hammer", "pat", "tie", "dig"]
const COME_FOR := 20.0  ## Seconds in which somebody can still be followed with one touch.
const HIGH := 50.0  ## At least, for thumbs.
const SIDE := 17.0  ## Cloth to each side of the words.

var _pill := {}  ## {id, words, do, left, until, invite, still, through_walls}, or {}.
var _cloth := Control.new()
var _font: Font
var _lines := PackedStringArray()
var _letters := 19
var _laid_at := 0.0  ## How large words were when it was last laid out.
var _laid_left := false  ## And whether the satchel was at the left.
var _shown := 0.0
var _pressed := {}  ## The pill a finger went down on. The one that is there when it lifts may be another.
var _did := {}  ## What people have done lately: "who what" to when.
var _soon := []  ## A gesture to make as soon as I stand still, because nobody can while walking: [what, to whom].
var _late := {}  ## Others' gestures that wait for them to stand still here: who to [what, to whom, until when].
var _joined := {}  ## Who has begun to dance here with somebody whose own dance is still waiting like that.
var _facing := {}  ## People turning: who to [towards whom, seconds left].
var _site := ""  ## The building site that has been told of.
var _blankets := {}  ## Unfinished blankets that have been told of.
var _look_in := 0.0
var _now := 0.0


func build() -> void:
	_font = Paper.font("Alegreya", 700)
	_cloth.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cloth.visible = false
	_cloth.draw.connect(_draw_cloth)
	game.hud.add_over(_cloth)
	_cloth.get_viewport().size_changed.connect(_lay)


# --- What waits for an answer -------------------------------------------------------------------------------------


## Puts words by the satchel for a while. A touch on them calls `do`. An invitation is never pushed out by a greeting.
## `id` is who it is about: when they go, so does this. "" if it is about nobody. `still`, if given, says whether it
## still makes sense, and is asked now and then. `through_walls` is for what works from one room to another as well.
func offer(id: String, words: String, do: Callable, seconds := FOR, invite := false, still := Callable(), through_walls := false) -> void:
	if words == "" or not do.is_valid() or not _is_about(id, through_walls) or not invite and _pill.get("invite", false):
		return
	var fresh: bool = _pill.get("words", "") != words
	_pill = {"id": id, "words": words, "do": do, "left": seconds, "until": _now + seconds + COVERED, "invite": invite, "still": still, "through_walls": through_walls}
	if fresh:
		_shown = 0.0
	_lay()


## What is offered now, or "".
func words() -> String:
	return _pill.get("words", "")


## Whether it can still be about them.
func _is_about(id: String, through_walls := false) -> bool:
	if id in ["", "me"]:
		return true
	return visit.company.people.has(id) and not (visit.company.people[id].between if through_walls else visit.company.people[id].down)


## They have gone down to the beach or back up, and one touch goes after them.
func come_along(id: String, place: int) -> void:
	if visit.pair.joining != "":
		return
	offer(id, _say("down_too" if place == Together.BEACH else "up_too", id), func() -> void: visit.pair.joining = id, COME_FOR, true,
		func() -> bool: return visit.place_of(id) == place and visit.my_place() != place and visit.pair.joining == "", true)


func _greet(id: String, key: String, what := "wave") -> void:
	offer(id, _say(key, id), _gesture.bind(what, id))


func _invite(id: String, key: String, do: Callable, still: Callable) -> void:
	if still.call():
		offer(id, _say(key, id), do, FOR, true, still)


func _say(key: String, id: String) -> String:
	return Friends.say_in("answers", key, {"name": visit.called(id) if id != "" else ""})


# --- What has a natural answer ------------------------------------------------------------------------------------


func began() -> void:
	_forget()
	for item in _unfinished():
		_blankets[int(item.uid)] = true
	if visit.away.on() and visit.party:
		came(visit.party.host)


func ended() -> void:
	_forget()


func _forget() -> void:
	_pill = {}
	_pressed = {}
	_did.clear()
	_facing.clear()
	_late.clear()
	_joined.clear()
	_soon = []
	_blankets.clear()
	_site = ""
	_shown = 0.0
	_cloth.visible = false


func came(id: String) -> void:
	if _is_about(id):
		_greet(id, "wave_to")


## Whoever was turning to me, or I to them, may be on the other side of a door.
func moved_place() -> void:
	_facing.clear()
	_late.clear()
	_joined.clear()
	_soon = []
	if not _pill.is_empty() and not _makes_sense():
		_pill = {}


func went(id: String) -> void:
	if _pill.get("id", "") == id:
		_pill = {}
	for key: String in _did.keys():
		if key.begins_with(id + " "):
			_did.erase(key)
	_facing.erase(id)


## A hand held out. together.gd does the rest, so this only listens.
func told(id: String, what: String, with: Dictionary) -> bool:
	if what == "hand" and Friends._is(with.get("do"), "offer") and _may(id):
		var still := func() -> bool: return visit.company.partner("me") != id
		_invite(id, "hand", _take_hand.bind(id), still)
	return false


func spoke(id: String, what: String) -> void:
	if id == "me":
		_answered()
		return
	if not _may(id):
		return
	match what:
		"hello":
			if not _have_i_done("wave"):
				_greet(id, "wave")
		"go_soon", "goodnight": _greet(id, "goodbye")
		"help": offer(id, _say("yes", id), visit._speak.bind("yes"))
		"thanks": offer(id, _say("welcome", id), visit._speak.bind("welcome"))
		"this_way": _invite(id, "go_with", _take_hand.bind(id), func() -> bool: return visit.company.partner("me") != id)
		"sit": _invite(id, "sit", _sit_with.bind(id), func() -> bool: return game.person.action not in Company.SITS)
		"look_at", "crab": _invite(id, "see", visit.showing.go.bind(id), visit.showing.has.bind(id))
		"build": _invite(id, "build", visit._choose_build, func() -> bool: return visit.hosting() and visit.site.is_empty() and visit.my_place() == 0)
		"cook": _invite(id, "fire", _to_the_fire, func() -> bool: return not _fire().is_empty())


func moved(id: String, what: String, with: String) -> void:
	var whom := "me" if with == "you" else with
	if id != "me" and visit.company.people.has(id) and not _is_still(id):
		_late[id] = [what, whom, _now + 4.0]
	else:
		_together(id, whom, what)
	_did[id + " " + what] = _now
	if id == "me":
		_answered()
	elif whom in ["", "me"] and (what == "wave" or what in SAME) and not _have_i_done(what) and _may(id):
		_greet(id, what, what)


## I have just done or said something, so a greeting needs no more answer.
func _answered() -> void:
	if not _pill.get("invite", true):
		_pill = {}


func _have_i_done(what: String) -> bool:
	return _now - _did.get("me " + what, -99.0) < LATELY


## Whether this is somebody I can see, who isn't being a nuisance.
func _may(id: String) -> bool:
	return _is_about(id) and visit.party != null and visit.party.may(id, "answers", 4.0, 0.5)


# --- What the answers do ------------------------------------------------------------------------------------------


func _gesture(what: String, id: String) -> void:
	_soon = [what, id]
	_gesture_now()


func _gesture_now() -> void:
	if not _is_still("me"):
		return
	var what: String = _soon[0]
	var id: String = _soon[1]
	_soon = []
	visit._do(what, id if visit.company.people.has(id) else "")


## Held out or not: "This way" is as good as a hand.
func _take_hand(id: String) -> void:
	visit._offers[id] = visit._time + Together.OFFER_FOR
	visit._touch(id)


## On a seat by them if there is one. Otherwise, or if they are still on their feet, on the ground beside them.
func _sit_with(id: String) -> void:
	visit.settle.beside(id)
	if game.walker.is_walking() or not game.walker._hop.is_empty() or game.person.action != "":
		return
	var company := visit.company
	var taken := company.tiles()
	var near: Array[Vector2i] = []
	for x in range(-1, 2):
		for y in range(-1, 2):
			var tile := company.tile_of(id) + Vector2i(x, y)
			if (x or y) and company.is_open(tile) and not taken.has(tile):
				near.append(tile)
	if near.is_empty():
		near = [company.free_near(company.tile_of(id))]
	var turn := company.body(id).rotation.y
	game.walker.go(near, false, func() -> void:
		var seat: Array = ObjectModels.SEATS["rug:sit"]
		var at: Vector3 = company.middle(game.walker.tile) + seat[0]
		game.walker.take_seat(Transform3D(Basis(Vector3.UP, turn), at), seat[2]))


## A fire I can do something at. A guest needs it lit, and the host there to mind the pot.
func _fire() -> Dictionary:
	if game.shore or not visit.hosting() and (not visit.party or not _is_about(visit.party.host)):
		return {}
	for item: Dictionary in game.here_sim().state.home.items:
		if item.id == "fire_ring" and (visit.hosting() or game.here_sim().is_on(item)):
			return item
	return {}


func _to_the_fire() -> void:
	var fire := _fire()
	if visit.hosting():
		game.cooking.touch_fire(fire)
	else:
		visit.open_pot(fire)


func _unfinished() -> Array:
	return game.here_sim().state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "patchwork" and str(i.get("sewn", "")).length() < 50)


## Something set out for everybody to work on asks for hands, once.
func _look_round() -> void:
	var site := str([visit.site.id, visit.site.tile]) if not visit.site.is_empty() else ""
	if site != _site and visit.my_place() == 0:  # In a room it can wait until they come out.
		_site = site
		_invite("", "build_with", visit._lend_a_hand, func() -> bool: return not visit.site.is_empty() and visit.my_place() == 0 and game.person.action not in WORKS)
	for item in _unfinished() if visit.my_place() == 0 else []:
		if not _blankets.has(int(item.uid)):
			_blankets[int(item.uid)] = true
			_invite("", "sew", visit.sewing.join, func() -> bool: return not _unfinished().is_empty() and game.person.action not in Company.SITS)


# --- Two people at once -------------------------------------------------------------------------------------------


## `id` does what `whom` did. They turn to each other, and a dance is danced in step.
func _together(id: String, whom: String, what: String) -> void:
	if whom in ["", id] or whom != "me" and not visit.company.people.has(whom) or id != "me" and not visit.company.people.has(id):
		return
	if [id, whom].any(func(who: String) -> bool: return who != "me" and visit.company.people[who].down):
		return  # Only one of them can be seen from here, or neither.
	if whom != "me" or visit.party and visit.party.may(id, "face", 3.0, 0.5):  # Nobody can keep turning me about.
		_facing[id] = [whom, 0.7]
		_facing[whom] = [id, 0.7]
	if what == "dance" and _now - _did.get(whom + " dance", -99.0) < FOR_DANCE:
		if _late.has(whom) and _late[whom][0] == "dance":
			_joined[whom] = id  # They aren't dancing here yet. See _catch_up.
		_in_step(visit.company.body(id), visit.company.body(whom), _is_still(whom))


## Somebody's gesture can be here before their last few steps are, and walking would have ended it.
func _catch_up() -> void:
	for id: String in _late.keys():
		var late: Array = _late[id]
		if _now > late[2] or not visit.company.people.has(id):
			_late.erase(id)
			_joined.erase(id)
		elif _is_still(id):
			_late.erase(id)
			visit.company.gesture(id, late[0])
			_together(id, late[1], late[0])
			var second: String = _joined.get(id, "")
			if late[0] == "dance" and (second == "me" or visit.company.people.has(second)) and visit.company.body(second).gesture == "dance":
				_in_step(visit.company.body(second), visit.company.body(id), true)
			_joined.erase(id)


## The first dancer goes on for another round, and the second comes in on the next sway.
func _in_step(second: PersonModel, first: PersonModel, still: bool) -> void:
	if first.gesture != "dance":
		if still:
			first.play("dance")
		return
	var t: Variant = first.get("_gesture_t")
	if not t is float:
		return
	var sway := fposmod(t, BEAT)
	first.set("_gesture_t", sway + (BEAT if sway < 0.25 else 0.0))
	second.set("_gesture_t", sway - (BEAT if sway > 0.1 else 0.0))


func _walker(id: String) -> Walker:
	return game.walker if id == "me" else visit.company.people[id].walker


func _is_still(id: String) -> bool:
	var walker := _walker(id)
	return not walker.is_walking() and walker._hop.is_empty()


func _turn(dt: float) -> void:
	for id: String in _facing.keys():
		var to: Array = _facing[id]
		to[1] -= dt
		var there: bool = (id == "me" or visit.company.people.has(id)) and (to[0] == "me" or visit.company.people.has(to[0]))
		if to[1] <= 0.0 or not there or not _is_still(id) or visit.company.body(id).action != "":
			_facing.erase(id)
			continue
		var person := visit.company.body(id)
		var way: Vector3 = person.get_parent().to_local(visit.company.body(to[0]).global_position) - person.position
		if person.gesture != "twirl" and Vector2(way.x, way.z).length() > 0.05:
			person.rotation.y = lerp_angle(person.rotation.y, atan2(way.x, way.z), 1.0 - exp(-dt * 9.0))


# --- Every frame, and touch ---------------------------------------------------------------------------------------


func step(dt: float) -> void:
	_now += dt
	if not _facing.is_empty():
		_turn(dt)
	if not _late.is_empty():
		_catch_up()
	if not _soon.is_empty() and not game.hud.is_open():
		_gesture_now()
	_look_in -= dt
	if _look_in <= 0.0:
		_look_in = 0.5
		_look_round()
		if not _pill.is_empty() and not _makes_sense():
			_pill = {}
	var clear: bool = visit._button.modulate.a > 0.5  # Nothing lies over the bottom of the screen.
	if not _pill.is_empty():
		_pill.left -= dt if clear else 0.0
		if _pill.left <= 0.0 or _now > _pill.until:
			_pill = {}
	_show(dt)


func _makes_sense() -> bool:
	return _is_about(_pill.id, _pill.through_walls) and (not _pill.still.is_valid() or _pill.still.call())


## Whether there is something to answer with a touch, beside the satchel.
func is_up() -> bool:
	return visit.party != null and not _pill.is_empty() and _has_place()


## While somebody is at something, what they can do there lies in this place.
func _has_place() -> bool:
	return visit._button.visible and not game.pastimes.is_on()


func _show(dt: float) -> void:
	_shown = move_toward(_shown, float(not _pill.is_empty()), dt * (3.5 if not _pill.is_empty() else 2.0))
	_cloth.visible = _shown > 0.0 and _has_place()
	if _cloth.visible:
		if _laid_at != Paper.text or _laid_left != game.hud.left_hand:
			_lay()
		_cloth.modulate.a = minf(_shown, visit._button.modulate.a)
		_cloth.position.y = _middle() - _cloth.size.y * 0.5 + (0.0 if game.less_motion() or _pill.is_empty() else 7.0 * (1.0 - smoothstep(0.0, 1.0, _shown)))


## Whether a finger that goes down here is on it. What it lands on is what it means, and that waits for it to lift.
func press(at: Vector2) -> bool:
	_pressed = _pill if _has(at) else {}
	if not _pressed.is_empty():
		_pill.left = maxf(_pill.left, 1.0)
	return not _pressed.is_empty()


func _has(at: Vector2) -> bool:
	return not _pill.is_empty() and _cloth.visible and _cloth.modulate.a > 0.4 and Rect2(_cloth.position, _cloth.size).grow_individual(4, 8, 4, 8).has_point(at)


func tap(at: Vector2) -> bool:
	if not _has(at):
		return false
	var meant := is_same(_pressed, _pill)
	_pressed = {}
	if meant:
		var do: Callable = _pill.do
		var good := _makes_sense() and do.is_valid()
		_pill = {}
		game.sound.effect("tap", 1.0, 0.5)
		if good:
			do.call()
	return true


# --- The cloth ----------------------------------------------------------------------------------------------------


func _middle() -> float:
	return game.hud.note.clear_of(_cloth.get_viewport_rect().size.y - game.hud._safe.y - 84.0, Together.BUTTON) + Together.BUTTON * 0.5 + (4.0 if _lines.size() > 1 else 0.0)  # Clear of the message above.


## Finds the size of the letters and of the cloth. The words go on one line, or on two of much the same length, and are
## only made smaller when even that is too wide.
func _lay() -> void:
	if _pill.is_empty():
		return
	var bag := Rect2(game.hud.satchel.position, game.hud.satchel.size)
	var beside := 18.0 + Together.BUTTON + 14.0  # The speech button.
	_laid_left = game.hud.left_hand
	var left := bag.end.x + 12.0 if _laid_left else beside
	var room: float = (_cloth.get_viewport_rect().size.x - beside if _laid_left else bag.position.x - 12.0) - left
	_laid_at = Paper.text
	_letters = Paper.pt(19)
	while true:
		_lines = [_pill.words]
		if _wide() > room - SIDE * 2.0:
			_lines = _halves(_pill.words)
		if _wide() <= room - SIDE * 2.0 or _letters <= 11:
			break
		_letters -= 1
	_cloth.size = Vector2(minf(room, maxf(96.0, _wide() + SIDE * 2.0)), maxf(HIGH, _lines.size() * _letters * 1.1 + 18.0)).round()
	_cloth.position = Vector2(roundf(left + (room - _cloth.size.x) * 0.5), _middle() - _cloth.size.y * 0.5)
	_cloth.queue_redraw()


func _wide() -> float:
	var out := 0.0
	for line in _lines:
		out = maxf(out, _long(line))
	return out


func _long(text: String) -> float:
	return _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, _letters).x


func _halves(text: String) -> PackedStringArray:
	var best := PackedStringArray([text])
	var least := INF
	var all := text.split(" ")
	for i in range(1, all.size()):
		var two := PackedStringArray([" ".join(all.slice(0, i)), " ".join(all.slice(i))])
		var wide := maxf(_long(two[0]), _long(two[1]))
		if wide < least:
			least = wide
			best = two
	return best


## A strip cut from the same cloth as the satchel's, hemmed, with the threads left loose at both ends. Drawn once.
func _draw_cloth() -> void:
	var w := _cloth.size.x
	var h := _cloth.size.y
	var top := PackedVector2Array()
	var foot := PackedVector2Array()
	for i in 13:
		var x := 5.0 + (w - 10.0) * i / 12.0
		top.append(Vector2(x, 1.5 + 0.9 * sin(i * 1.1)))
		foot.append(Vector2(x, h - 1.5 + 0.9 * sin(i * 0.8 + 1.0)))
	var body := top.duplicate()
	for i in 13:
		body.append(foot[12 - i])
	for i in 3:  # A soft shadow, as under the cog.
		_cloth.draw_colored_polygon(Transform2D(0.0, Vector2(0, 1.0 + i * 1.5)) * body, Color(0.02, 0.06, 0.10, 0.12))
	for i in int(h / 4.0) - 1:  # Loose threads.
		var y := 4.0 + i * 4.0
		var out := 4.0 + 1.6 * sin(i * 2.3)
		_cloth.draw_line(Vector2(6, y), Vector2(5.0 - out, y + sin(i * 1.7)), Cloth.THREAD, 1.3, true)
		_cloth.draw_line(Vector2(w - 6, y), Vector2(w - 5.0 + out, y + sin(i * 2.9)), Cloth.THREAD, 1.3, true)
	_cloth.draw_colored_polygon(body, Cloth.DYE)
	for i in int((h - 10.0) / 3.0):  # Weave.
		_cloth.draw_line(Vector2(5, 6.0 + i * 3.0), Vector2(w - 5, 6.0 + i * 3.0), Color(Cloth.DYE_DARK, 0.42 if i % 2 else 0.18), 1.0)
	_cloth.draw_polyline(top, Cloth.THREAD, 2.0, true)
	_cloth.draw_polyline(foot, Cloth.THREAD, 2.0, true)
	for x: float in [5.0, w - 5.0]:
		_cloth.draw_line(Vector2(x, 2), Vector2(x, h - 2), Cloth.THREAD, 1.6, true)
	for y: float in [6.0, h - 6.0]:  # The hems, in running stitch.
		_cloth.draw_dashed_line(Vector2(11, y), Vector2(w - 11, y), Color(Cloth.THREAD, 0.7), 1.2, 4.5, true, true)
	var gap := _letters * 1.1
	var y := h * 0.5 - gap * _lines.size() * 0.5 + gap * 0.5 + _letters * 0.31
	for line in _lines:
		_cloth.draw_string(_font, Vector2((w - _long(line)) * 0.5, y), line, HORIZONTAL_ALIGNMENT_LEFT, -1, _letters, Cloth.CREAM)
		y += gap
