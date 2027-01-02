class_name TablePlay
extends RefCounted
## One table that people sit round, and whichever game is on it. Every game is begun, played, stopped and taken up again in the
## same way, and none of that is in the games: their rules are in core/tables, what they look like in TableLook. What there
## is and what is kept: core/table_games.gd.
##
## There is no hurry in any of it. Nobody's turn runs out. Whoever writes sees the table and the others over the keyboard, and
## finds their turn where it was. Somebody who gets up is passed over until they sit down again, and has what was theirs. When too few are left
## the game is put by, and is there the next time these people sit down. Whoever sits down in the middle of one joins in, if it takes more.
## Somebody who is alone has company: whoever is in, or whoever works there.
##
## Whoever owns the table (play/pastimes/cafe.gd) gives it:
##   room        the RoomPastime: its `seat` is my chair, `_friends` has {s: chair} for each of the others, `share` sends
##   at          the middle of its top, in the room
##   chairs      [[where, yaw]]
##   mate        func() -> String, who would play with somebody who is alone
##   mate_sits   func(chair), for them to come over to that chair, or -1 to go back
## and calls step, aims, tap, next_step, also, heard, left_by and close.
##
## Said between phones, always with the whole game: {tb: the game}, or {tb: {g: "", n}} once it is put by. With whatever else is
## said about the table goes {tn: n}, so that somebody who has an older one gets the newer. The highest n is right everywhere, and of
## two with the same one the lower lot.

const LOOKS := {"tiles": preload("res://play/table/tiles_look.gd"), "sowing": preload("res://play/table/sowing_look.gd"), "pairs": preload("res://play/table/pairs_look.gd"),
	"dominoes": preload("res://play/table/dominoes_look.gd"), "fish": preload("res://play/table/fish_look.gd")}
const EYE := Vector3(0, 1.86, -0.80)  ## The view, from the middle of the floor under the table, for somebody who faces +z,
const TO := Vector3(0, 0.80, 0.07)
const WIDE := 64.0
const EYE_WRITING := Vector3(0, 2.02, -0.74)  ## and with the keyboard up, when only the top of the screen is left.
const TO_WRITING := Vector3(0, 0.30, -0.08)
const WIDE_WRITING := 74.0
const INTO := 1.3  ## Seconds from the chair's own view to this one.
const FINGER := 46.0
const ALONE := 6.0  ## Seconds until a game whose others have gone is put by.
const THINKS := [1.5, 2.9]
const JOINS := 1.2

var room: Node
var game: Node
var at: Vector3
var chairs: Array
var mate: Callable
var mate_sits: Callable
var words: Dictionary = TableGames.data.words

var s := {}  ## The game that is on the table, or {}.
var look: TableLook
var n := 0  ## The highest heard of.
var _new := false  ## It has only just been put out.
var _names := []  ## Who sits in each place, also once they have gone: "me", an id, or "" for somebody from the island.
var _into := 0.0
var _writes := 0.0
var _since := 0.0  ## Seconds without a move.
var _think := 0.0
var _alone := 0.0
var _join := 0.0
var _sent := 0.0
var _ended := false
var _said := true  ## Whether what the last move did has been told.
var _rng := RandomNumberGenerator.new()


func _init(room_: Node, at_: Vector3, chairs_: Array, mate_: Callable, mate_sits_: Callable) -> void:
	room = room_
	game = room.game
	at = at_
	chairs = chairs_
	mate = mate_
	mate_sits = mate_sits_
	_rng.randomize()


func is_out() -> bool:
	return not s.is_empty()


# --- Who is there -----------------------------------------------------------------------------------------------------------


## Each chair that somebody sits on now, and who.
func here() -> Dictionary:
	var out := {}
	for id: String in room._friends:
		if room._friends[id].s >= 0:
			out[int(room._friends[id].s)] = id
	if room.seat >= 0:
		out[room.seat] = "me"
	if is_out() and TableGames.place_of(s, TableGames.ISLANDER) >= 0:
		out[TableGames.ISLANDER] = ""
	return out


func my_place() -> int:
	return TableGames.place_of(s, room.seat) if is_out() and room.seat >= 0 else -1


func whose() -> int:
	return TableGames.whose(s, here().keys())


func is_my_turn() -> bool:
	var mine := my_place()
	if mine < 0 or TableGames.is_over(s):
		return false
	var patience: float = TableGames.about(s.g).get("patience", INF)
	return whose() == mine or _since > patience and not here().has(TableGames.ISLANDER)


## Which way somebody in that place faces.
func yaw_of(place: int) -> float:
	var chair: int = s.at[place] if is_out() and place >= 0 and place < s.at.size() else maxi(room.seat, 0)
	return chairs[across() if chair == TableGames.ISLANDER else chair][1]


## The chair for somebody from the island: across from whoever plays with them.
func across() -> int:
	var of: int = s.at.filter(func(c: int) -> bool: return c != TableGames.ISLANDER)[0] if is_out() and s.at.size() > 1 else maxi(room.seat, 0)
	return [1, 0, 3, 2][of]


func name_of(place: int, in_middle := false) -> String:
	if place == my_place() and place >= 0:
		return words.you if in_middle else words.You
	var who: String = _names[place] if place >= 0 and place < _names.size() else ""
	if who == "":
		return Folk.name_of(mate.call(), game.here_sim()) if mate.call() != "keith" else "Keith"
	return game.together.called(who)


func _note_names() -> void:
	var there := here()
	_names.resize(s.at.size())
	for i in s.at.size():
		if there.has(int(s.at[i])):
			_names[i] = there[int(s.at[i])]
		elif not _names[i] is String:
			_names[i] = ""


# --- Beginning and ending ------------------------------------------------------------------------------------------------------


## What there is to play with who is here, for the list.
func open() -> void:
	if room.seat < 0 or game.hud.is_open():
		return
	var there := here()
	var with := _friends_of(there)
	var rows := []
	for id: String in TableGames.open_ones(game.sim):
		var one := TableGames.about(id)
		var called: String = one.name
		if not TableGames.put_by_with(game.sim, id, with).is_empty():
			called = words.left.format({"name": one.name})
		rows.append([called, _choose.bind(id)])
	rows.append([words.not_now, game.hud.close])
	game.hud.open_choice(words.ask, rows, Callable(), words.alone.format({"who": Folk.name_of(mate.call(), game.here_sim()) if mate.call() != "keith" else "Keith"}) if with.is_empty() else "")


func _choose(id: String) -> void:
	game.hud.close()
	begin(id)


static func _friends_of(there: Dictionary) -> Array:
	var out := there.values().filter(func(w: String) -> bool: return w not in ["me", ""])
	out.sort()
	return out


func begin(id: String) -> void:
	if room.seat < 0:
		return
	var there := here()
	there.erase(TableGames.ISLANDER)
	var with := _friends_of(there)
	var new := {}
	var by := TableGames.put_by_with(game.sim, id, with)
	if not by.is_empty():
		var sits := {}
		for chair: int in there:
			sits[there[chair]] = chair
		new = TableGames.taken_up(by, sits, n + 1, _rng.randi() % 1000000)
	if new.is_empty():
		var at_: Array = [room.seat]
		var others := there.keys().filter(func(c: int) -> bool: return c != room.seat)
		others.sort()
		at_.append_array(others)
		if with.is_empty():
			at_.append(TableGames.ISLANDER)
		new = TableGames.begin(id, at_.slice(0, int(TableGames.about(id).most)), game.sim, n + 1, _rng)
	room.sound("place", 0.5, 0.9)
	_take(new)
	_send()


## As it lies, for the next time. For everybody: it is one table.
func put_by(why := "") -> void:
	if not is_out():
		return
	_keep()
	n += 1
	room.share({"tb": {"g": "", "n": n}})
	close()
	if why != "":
		room.say(why, 4.5)


## Takes everything off the table. Nothing is said about it.
func close() -> void:
	if is_out() and not _ended:
		_keep()
	if is_instance_valid(look):
		look.queue_free()
	look = null
	s = {}
	_names = []
	_ended = false
	mate_sits.call(-1)


func _keep() -> void:
	if my_place() >= 0 and not _ended:
		TableGames.put_by(game.sim, s, _names.duplicate(), game.clock.now())


# --- Moves ------------------------------------------------------------------------------------------------------------------------


func move(what: Dictionary) -> bool:
	if not is_my_turn() or look.is_busy():
		return false
	return _play(my_place(), what)


func _play(place: int, what: Dictionary) -> bool:
	var then := s.duplicate(true)
	if not TableGames.play(then, place, what, _rng):
		return false
	_take(then)
	_send()
	return true


func _send() -> void:
	_sent = 2.0
	if is_out():
		room.share({"tb": s})


## This is how it stands now, whoever did it.
func _take(new: Dictionary) -> void:
	var was := s
	var is_new: bool = was.is_empty() or was.g != new.g or look == null or TableGames.is_over(was) and not TableGames.is_over(new)
	s = new
	n = int(s.n)
	_since = 0.0
	_alone = 0.0
	_think = _rng.randf_range(THINKS[0], THINKS[1]) * (0.4 if was.get("t", -1) == s.t else 1.0)  # Not for every card of a lucky run.
	if is_new:
		_names = []
		_ended = false
		if is_instance_valid(look):
			look.queue_free()
		look = LOOKS[s.g].new()
		look.table = self
		look.words = TableGames.about(s.g).words
		room._root.add_child(look)
		look.position = at
	_note_names()
	look.s = s
	look.me = my_place()
	look.rotation.y = yaw_of(look.me) + PI
	look.let_go()
	look.shown({} if is_new else was)
	_said = false
	_new = _new or is_new
	mate_sits.call(across() if TableGames.place_of(s, TableGames.ISLANDER) >= 0 else -1)
	_keep()


## How it goes, until they have finished one.
func _how() -> String:
	var done: Variant = Calm.part(game.sim, "table").get("n")
	return TableGames.about(s.g).how if my_place() >= 0 and not (done is Dictionary and done.has(s.g)) else ""


func step(dt: float) -> void:
	var writing: bool = room.seat >= 0 and game.hud.keyboard.call() > 40.0
	_writes = move_toward(_writes, float(writing), dt * 2.0)
	_into = move_toward(_into, float(is_out() and room.seat >= 0), dt / INTO)
	_sent -= dt
	if not is_out() or not is_instance_valid(look):
		return
	look.step(dt)
	look.mine.position = Vector3(0, -0.02, 0.5) * smoothstep(0.0, 1.0, _writes)
	look.mine.visible = _writes < 0.95
	if writing:
		look.let_go()
	if look.me != my_place() or look.me < 0 and room.seat >= 0 and absf(wrapf(look.rotation.y - yaw_of(-1) - PI, -PI, PI)) > 0.1:
		_take(s)  # I have sat down somewhere else, or got up.
	if look.is_busy():
		return
	if not _said:
		_said = true
		var told := look.tells() if not _new else _how()
		if told != "":
			room.say(told, 8.0 if _new else 3.5)
		_new = false
	_since += dt
	if TableGames.is_over(s):
		_end()
		return
	_join_in(dt)
	_wait_for_others(dt)
	if is_out():
		_play_for_islander(dt)


func _end() -> void:
	if _ended:
		return
	_ended = true
	if my_place() < 0:
		return
	_note_names()
	TableGames.finished(game.sim, s, _names.duplicate(), game.clock.now(), range(_names.size()).filter(func(i: int) -> bool: return i != my_place()).map(func(i: int) -> String: return name_of(i)))
	Outings.did(game.sim, room.id, game.clock.now(), _friends_of(here()))
	game.sound.play("found")
	game.buzz(0.2)
	room.say(look.ending(), 6.0)
	game.save()


## Only on the phone of whoever has the first place that is taken. Somebody from the island has nobody else to think for them.
func _play_for_islander(dt: float) -> void:
	var place := whose()
	if place < 0 or int(s.at[place]) != TableGames.ISLANDER or _first() != room.seat:
		return
	_think -= dt
	if _think <= 0.0:
		_play(place, TableGames.RULES[s.g].think(s, place, _rng))


func _first() -> int:
	var there := here()
	for c: int in s.at:
		if c != TableGames.ISLANDER and there.has(c):
			return c
	return -1


## I have sat down, and a game is on.
func _join_in(dt: float) -> void:
	if room.seat < 0 or my_place() >= 0:
		_join = JOINS
		return
	_join -= dt
	if _join > 0.0 or _join < -100.0:
		return
	_join = -1000.0  # Asked once. Whoever can't looks on.
	var then := s.duplicate(true)
	if TableGames.sit_in(then, room.seat, _rng):
		_take(then)
		_send()


func _wait_for_others(dt: float) -> void:
	if my_place() < 0 or s.at.size() < 2:
		return
	var there := here()
	if s.at.any(func(c: int) -> bool: return c != room.seat and there.has(c)):
		_alone = 0.0
		return
	_alone += dt
	if _alone > ALONE:
		put_by(words.gone if s.at.size() == 2 else words.gone_all)


# --- What the player can do -------------------------------------------------------------------------------------------------------


func next_step() -> Dictionary:
	if not is_out():
		return {}
	if TableGames.is_over(s):
		return {} if look.is_busy() else {"say": words.another, "do": open} if room.seat >= 0 else {}
	if look.is_busy() or _writes > 0.0:
		return {}
	if is_my_turn():
		return look.next()
	if my_place() < 0:
		return {"say": words.watch} if room.seat >= 0 else {}
	var place := whose()
	return {"say": words.turn.format({"who": name_of(place)})} if place >= 0 else {}


func also() -> Dictionary:
	if room.seat < 0 or game.hud.is_open():
		return {}
	if not is_out():
		return {"say": words.play, "do": open}
	if TableGames.is_over(s):
		return {"say": words.clear, "do": clear_away}
	return {"say": words.stop, "do": put_by.bind(words.stopped)}


func clear_away() -> void:
	n += 1
	room.share({"tb": {"g": "", "n": n}})
	close()


## Whether a touch on the screen was for the table.
func tap(where: Vector2) -> bool:
	if not is_out() or room.seat < 0:
		return false
	if look.is_busy():
		look.hurry()
		return true
	if not is_my_turn() or _writes > 0.0:
		return false
	var best: Variant = null
	var least := FINGER
	for spot: Array in look.spots():
		var gap: float = game.screen_gap(look.global_transform * (spot[1] as Vector3), where)
		if gap < least:
			least = gap
			best = spot
	if best == null:
		return false
	look.touch(best[0])
	return true


## The view somebody at the table has, mixed with the one from their chair: [eye, to, wide] in the room.
func aims(eye: Vector3, to: Vector3, wide: float) -> Array:
	if _into <= 0.0:
		return [eye, to, wide]
	var k := smoothstep(0.0, 1.0, _into)
	var w := smoothstep(0.0, 1.0, _writes)
	var turn := Basis(Vector3.UP, chairs[maxi(room.seat, 0)][1])
	var foot := Vector3(at.x, 0, at.z)
	return [eye.lerp(foot + turn * EYE.lerp(EYE_WRITING, w), k), to.lerp(foot + turn * TO.lerp(TO_WRITING, w), k), lerpf(wide, lerpf(WIDE, WIDE_WRITING, w), k)]


# --- The others -------------------------------------------------------------------------------------------------------------------


## What goes along with everything that is said about who sits where.
func about() -> Dictionary:
	return {"tn": n}


## Anything may come from another phone.
func heard(with: Dictionary) -> void:
	if with.has("tn"):
		var theirs := Friends.whole(with.tn)
		if theirs < n and _sent <= 0.0 and room.on:
			if is_out():
				_send()
			else:
				_sent = 2.0
				room.share({"tb": {"g": "", "n": n}})
		return
	if not with.get("tb") is Dictionary or not room.on:
		return
	var tb: Dictionary = with.tb
	if tb.get("g") is String and tb.g == "":
		var theirs := Friends.whole(tb.get("n"))
		if theirs > n and theirs < TableGames.MOST_MOVES:
			n = theirs
			if is_out():
				var was_over := TableGames.is_over(s)
				close()
				if not was_over and room.seat >= 0:
					room.say(words.stopped, 4.0)
		return
	var new := TableGames.checked(tb)
	if not new.is_empty() and _beats(new):
		_take(new)


func _beats(new: Dictionary) -> bool:
	if int(new.n) != n or not is_out():
		return int(new.n) > n
	if int(new.r) != int(s.r):
		return int(new.r) < int(s.r)
	return JSON.stringify(new) < JSON.stringify(s)  # Two moved at once. Everybody takes the same one of them.
