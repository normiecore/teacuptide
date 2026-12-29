class_name SharedStart
extends VisitPart
## How friends begin something together, whatever it is: everybody walks to the same thing, touches it and says they're in,
## and then it begins on every phone. The thing may be a person, an animal, a stone or a boat. What happens then belongs to
## whoever offered it: this only gets people there, keeps count of who is in it, and puts them down again afterwards.
##
## On every phone, once, for each thing that can be done:
##   visit.start.offer({
##     id       a name of its own, the same on every phone
##     place    where it is: "home" for the garden, or the id of a beach or of a place further in
##     at       func() -> Vector3, a point on the thing in the world, or INF while it isn't there
##     name     "the kayak", for lines that say who is waiting where
##     says     the verb on the button: "Climb in"
##     least, most   how many it takes, 2 to 4
##     begin    func(who: Array, seed: int, state: Dictionary)
##   and may have
##     tiles    func() -> Array[Vector2i]: where to stand. Otherwise as near as there is room
##     touched  func(at: Vector2) -> bool: whether a touch on the screen was on it
##     talk     true for somebody to talk to, or anything else that a touch already does something with. The touch then goes
##              on doing that, and this begins only with the button
##     open     func() -> bool: whether it can be done just now
##     seats    [{id, says: "the front seat", at: func() -> Vector3}]
##     left     func(id): somebody has got out or gone for good. The others go on
##     away, back   func(id): their line is lost, and is there again. Their place is kept meanwhile
##     heard    func(id, what: String, with: Dictionary): somebody called tell()
##     streamed func(id, values: Array): somebody called stream()
##     again    func(state): I had lost the line myself, and this is how it stands
##     ended    func(why): it is over for me. Take everything down here, and only here. `why` is "done", "left" (I got out),
##              "few" (too few are left), "moved" (the place has gone from under us) or "gone" (the visit is over)
##     keeps    how many must be left for it to go on. 1 unless it says otherwise
##   })
## While a friend is in the same home, the button also comes up by itself for whoever stops beside the thing. That is how
## people find out that it can be done together, so nothing else has to say so.
##
## `who` holds the same people in the same order everywhere, with "me" for whoever holds the phone. who[0] leads: that phone
## alone calls keep() and finish(). With seats, state.seats says who has which.
##
## The host's phone decides who is in and when it begins. Between phones, with each person called "you" to themselves, "host"
## or by their id: st_in {i, s} and st_out from whoever wants in or out, st_go {i} from whoever says to start with fewer;
## from the host st_who {l: [[who, i, s]], r: [what is going on]}, st_begin {i, n, who, seats, seed, state, again}, st_left {n, who} and
## st_over {n, why, at}; from the lead st_keep {n, state} and st_done {n, at}; from anybody in it st_tell {n, w, with} and,
## unsure, st_s {n, c, v}.

const REACH := 34.0  ## Points from the finger.
const NEAR := 3.3  ## Metres from the thing at which there is somewhere to stand.
const BESIDE := 2.2  ## And at which the button comes up by itself.
const STEPS := 2  ## Tiles somebody may move and still be there. Further than this they have walked off.
const SETTLE := 0.7  ## Seconds between the last one getting in and the start, so that they see that they are.
const A_SECOND := 10.0  ## Streamed messages.
const MOST_VALUES := 24
const LONGEST := 4000  ## Letters of state.
const GARDEN := "home"
const TICK := 11.0
const LOOKS := 0.3  ## Seconds between looks round for something to begin.

var _offers := {}  ## Id to what was offered.
var _in := {}  ## Everybody who has said they're in, as the host has it: {who: {id, seat}}.
var _runs := {}  ## Host: what is going on: {id: {n, who, seats, seed, state}}.
var _run := {}  ## What I am in: {id, n, who, seats, out}.
var _busy := []  ## What is going on, as the host has it.
var _look := 0.0
var _by := ""  ## What I have walked up to.
var _tile := Vector2i(-99, 0)  ## Where I stood then.
var _to := ""  ## What I am on the way to, perhaps by way of another place.
var _settled := 0.0
var _go := {}  ## Host: things somebody has said to start with fewer.
var _count := 0
var _said := {}  ## Whom the player has heard to be waiting where.
var _quiet := {}  ## Whose line was lost when I last looked.
var _sent := 0  ## Streamed messages, so that an old one never undoes a newer one.
var _got := {}
var _stream := []
var _stream_wait := 0.0
var _button := Control.new()  ## What to press, low on the screen.
var _other := Control.new()  ## And the way out, quieter, over it.
var _marks := Control.new()  ## Over heads and free seats.
var _step := {}
var _way_out := {}


func build() -> void:
	for on: Control in [_marks, _button, _other]:
		on.mouse_filter = Control.MOUSE_FILTER_IGNORE
		on.visible = false
		game.hud.add_over(on)
	_marks.set_anchors_preset(Control.PRESET_FULL_RECT)
	_marks.draw.connect(_draw_marks)
	_button.draw.connect(_draw_bar.bind(_button))
	_other.draw.connect(_draw_bar.bind(_other))


# --- For whoever has something to begin -----------------------------------------------------------------------------


func offer(entry: Dictionary) -> void:
	assert(entry.has_all(["id", "place", "at", "name", "says", "least", "most", "begin"]))
	_offers[entry.id] = entry


func withdraw(id: String) -> void:
	if visit.hosting():
		_end_run(id, "few")
	elif _run.get("id", "") == id:
		leave()
	if _by == id:
		_by = ""
	if _to == id:
		_to = ""
	if _in.get("me", {}).get("id", "") == id:
		_ask_out()
	var waited := _those_in(id)
	for w: String in waited:
		_in.erase(w)
	_go.erase(id)
	_offers.erase(id)
	if visit.hosting() and not waited.is_empty():
		_tell_who()


## Whether the player is in something with others now.
func is_on() -> bool:
	return not _run.is_empty()


## Who is in it, in the same order on every phone.
func who() -> Array:
	return _run.get("who", [])


func leads() -> bool:
	return not _run.is_empty() and _run.who[0] == "me"


## To everybody else who is in it, and sure to arrive.
func tell(what: String, with := {}) -> void:
	if is_on() and visit.party:
		for id: String in _run.who:
			if id != "me":
				visit.party.tell("st_tell", {"n": _run.n, "w": what, "with": with}, id)


## Numbers that are soon out of date, such as where a boat is. Some never arrive, and only the newest counts.
func stream(values: Array) -> void:
	_stream = values.slice(0, MOST_VALUES)


## The lead's phone says how things stand, for somebody who comes back.
func keep(state: Dictionary) -> void:
	if not leads() or JSON.stringify(state).length() > LONGEST:
		return
	if visit.hosting():
		_runs[_run.id].state = state
	elif visit.party:
		visit.party.tell("st_keep", {"n": _run.n, "state": state}, visit.party.host)


## The lead's phone says that it is over. Everybody is put down round `at`, a tile in the place where it began, or where
## they began if that is left out.
func finish(at: Variant = null) -> void:
	if not leads():
		return
	if visit.hosting():
		_end_run(_run.id, "done", at)
	elif visit.party:
		visit.party.tell("st_done", {"n": _run.n, "at": [at.x, at.y] if at is Vector2i else null}, visit.party.host)


## I get out, and the others go on.
func leave() -> void:
	if not is_on():
		return
	var id: String = _run.id
	if visit.hosting():
		_stop("left")
		_take_out("me", id)
	else:
		if visit.party:
			visit.party.tell("st_out", {}, visit.party.host)
		_stop("left")


## What places are measured from: the home or the beach everybody is on. The two stand elsewhere in the world on another
## phone, so whatever is told about a place is told in here.
func ground() -> Node3D:
	return visit.ground()


# --- Where things are -----------------------------------------------------------------------------------------------


func _is_here(entry: Dictionary) -> bool:
	if game.shore:
		return game.shore.grounds().any(func(part: Shore) -> bool: return part.place == entry.place)
	return entry.place == GARDEN and visit.my_place() == 0


func _place_number(entry: Dictionary) -> int:
	return 0 if entry.place == GARDEN else Together.BEACH


func _is_open(entry: Dictionary) -> bool:
	return not entry.has("open") or entry.open.call()


func _point(entry: Dictionary) -> Vector3:
	return entry.at.call() if _is_here(entry) else Vector3.INF


func _tiles(entry: Dictionary) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if entry.has("tiles"):
		out.assign(entry.tiles.call())
	else:
		out.assign(_round(_point(entry)))
	var taken := visit.company.tiles()
	var free := out.filter(func(t: Vector2i) -> bool: return visit.company.can_stand(t) and not taken.has(t))
	if not free.is_empty():
		out.assign(free)
	return out


## Tiles as near as anybody can stand to a point, nearest first.
func _round(point: Vector3) -> Array:
	var ground := visit.ground()
	if not point.is_finite() or not is_instance_valid(ground):
		return []
	var here := ground.to_local(point)
	var middle: Variant = Shore.tile_under(here.x, here.z) if ground is Shore else (ground as Home).tile_under(point + Vector3(0, 6, 0), Vector3.DOWN)
	if middle == null:
		return []
	var out := []
	for x in range(-3, 4):
		for y in range(-3, 4):
			var t: Vector2i = middle + Vector2i(x, y)
			if visit.company.can_stand(t):
				var gap := visit.company.middle(t).distance_to(here)
				if gap < NEAR:
					out.append([gap, t])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return out.slice(0, 8).map(func(o: Array) -> Vector2i: return o[1])


# --- Coming and going -----------------------------------------------------------------------------------------------


func began() -> void:
	_forget()


func ended() -> void:
	_stop("gone")
	_forget()


func _forget() -> void:
	_in.clear()
	_runs.clear()
	_busy.clear()
	_go.clear()
	_said.clear()
	_quiet.clear()
	_by = ""
	_to = ""
	_settled = 0.0


func went(id: String) -> void:
	_quiet.erase(id)
	_said.erase(id)
	if visit.hosting():
		_in.erase(id)
		for run: String in _runs.keys():
			_take_out(id, run)
		_tell_who()


func moved_place() -> void:
	_by = ""
	if is_on():
		if visit.hosting():
			var id: String = _run.id
			_stop("moved")
			_take_out("me", id)
		else:
			visit.party.tell("st_out", {}, visit.party.host)
			_stop("moved")
	elif _in.has("me"):
		_ask_out()


## Host: for somebody who has just come, or whose line has been away.
func tell_to(id: String) -> void:
	_tell_who([id])
	for run: String in _runs:
		if id in _runs[run].who:
			_tell_begin(run, id, true)


# --- In and out -----------------------------------------------------------------------------------------------------


func _ask_in(id: String, seat := "") -> void:
	if visit.hosting():
		_let_in("me", id, seat)
	else:
		visit.party.tell("st_in", {"i": id, "s": seat}, visit.party.host)


func _ask_out() -> void:
	if visit.hosting():
		_in.erase("me")
		_tell_who()
	elif visit.party:
		_in.erase("me")
		visit.party.tell("st_out", {}, visit.party.host)


func _ask_go(id: String) -> void:
	if visit.hosting():
		_go[id] = true
	else:
		visit.party.tell("st_go", {"i": id}, visit.party.host)


## Host only.
func _let_in(who_: String, id: String, seat: String) -> void:
	if not _offers.has(id) or _runs.has(id) or _runs.values().any(func(r: Dictionary) -> bool: return who_ in r.who):
		return
	var entry: Dictionary = _offers[id]
	var there := _those_in(id).filter(func(w: String) -> bool: return w != who_)
	if there.size() >= int(entry.most) or not _is_open(entry):
		return
	var seats: Array = entry.get("seats", []).map(func(s: Dictionary) -> String: return s.id)
	var taken := there.map(func(w: String) -> String: return _in[w].seat)
	if seat not in seats or seat in taken:
		seat = _in[who_].seat if _in.has(who_) and _in[who_].id == id else ""
	if seat == "":
		for s: String in seats:
			if s not in taken:
				seat = s
				break
	if _in.has(who_) and _in[who_].id == id:
		_in[who_].seat = seat
	else:
		_in.erase(who_)  # Whoever comes later stands later in the row.
		_in[who_] = {"id": id, "seat": seat}
		_settled = 0.0
	_tell_who()


func _those_in(id: String) -> Array:
	return _in.keys().filter(func(w: String) -> bool: return _in[w].id == id)


## Host only: whether it is time.
func _look_whether_to_begin(dt: float) -> void:
	var due := ""
	for entry: Dictionary in _offers.values():
		var there := _those_in(entry.id)
		if there.is_empty():
			_go.erase(entry.id)
			continue
		if there.size() < int(entry.least) or there.any(func(w: String) -> bool: return w != "me" and visit.party.is_quiet(w)):
			continue
		var free := (["me"] + visit.others()).filter(func(w: String) -> bool: return not _runs.values().any(func(r: Dictionary) -> bool: return w in r.who))
		if there.size() >= mini(int(entry.most), free.size()) or _go.has(entry.id):
			due = entry.id
			break
	_settled = _settled + dt if due != "" else 0.0
	if _settled >= SETTLE:
		_settled = 0.0
		_begin(due)


func _begin(id: String) -> void:
	_count += 1
	var who_ := _those_in(id)
	var seats := {}
	for w: String in who_:
		seats[w] = _in[w].seat
		_in.erase(w)
	_go.erase(id)
	_runs[id] = {"n": _count, "who": who_, "seats": seats, "seed": randi() % 1000000, "state": {}}
	_tell_who()
	for w: String in who_:
		if w != "me":
			_tell_begin(id, w, false)
	if "me" in who_:
		var run: Dictionary = _runs[id]
		_start(id, run.n, who_.duplicate(), seats.duplicate(), run.seed, {}, false)


## Host only: somebody is out of it, and the rest may be too few.
func _take_out(who_: String, id: String) -> void:
	if not _runs.has(id) or who_ not in _runs[id].who:
		return
	var run: Dictionary = _runs[id]
	run.who.erase(who_)
	for w: String in run.who:
		if w != "me":
			visit.party.tell("st_left", {"n": run.n, "who": _as_said_to(w, who_)}, w)
	if "me" in run.who:
		_somebody_left(who_)
	if run.who.size() < int(_offers[id].get("keeps", 1)):
		_end_run(id, "few")


## Host only.
func _end_run(id: String, why: String, at: Variant = null) -> void:
	if not _runs.has(id):
		return
	var run: Dictionary = _runs[id]
	_runs.erase(id)
	_tell_who()
	for w: String in run.who:
		if w != "me":
			visit.party.tell("st_over", {"n": run.n, "why": why, "at": [at.x, at.y] if at is Vector2i else null}, w)
	if "me" in run.who:
		_stop(why, at)


# --- While it goes on -----------------------------------------------------------------------------------------------


func _start(id: String, n: int, who_: Array, seats: Dictionary, seed_: int, state: Dictionary, again: bool) -> void:
	if not _offers.has(id) or "me" not in who_:
		return
	if is_on():
		if _run.n == n:
			if again and _offers[id].has("again"):
				_run.who = who_
				_offers[id].again.call(state)
			return
		_stop("moved")
	_run = {"id": id, "n": n, "who": who_, "seats": seats, "out": game.walker.tile}
	_by = ""
	_to = ""
	_quiet.clear()
	_got.clear()
	_stream = []
	game.hud.close()
	game.hud.hush()
	visit._let_go()
	_offers[id].begin.call(who_.duplicate(), seed_, state.merged({"seats": seats.duplicate()}, true))


func _somebody_left(id: String) -> void:
	if not is_on() or id not in _run.who:
		return
	_run.who.erase(id)
	if _offers[_run.id].has("left"):
		_offers[_run.id].left.call(id)


## It is over for me.
func _stop(why: String, at: Variant = null) -> void:
	if not is_on():
		return
	var run := _run
	_run = {}
	_stream = []
	var entry: Dictionary = _offers[run.id]
	if entry.has("ended"):
		entry.ended.call(why)
	if why in ["done", "left", "few"]:
		_put_down(at if at is Vector2i else run.out, maxi(run.who.find("me"), 0))


## On a free tile of my own. Everybody has another place in the row, so that nobody is put down on anybody.
func _put_down(at: Vector2i, n: int) -> void:
	var company := visit.company
	if visit.my_place() not in [0, Together.BEACH] or not is_instance_valid(company._ground):
		return
	var free: Array[Vector2i] = []
	for r in 6:
		for x in range(-r, r + 1):
			for y in range(-r, r + 1):
				if maxi(absi(x), absi(y)) == r and company.can_stand(at + Vector2i(x, y)):
					free.append(at + Vector2i(x, y))
		if free.size() > 4:
			break
	if free.is_empty() or free[mini(n, free.size() - 1)] == game.walker.tile and game.person.get_parent() == company._ground:
		return
	if game.person.get_parent() != company._ground:
		game.person.reparent(company._ground, false)
	game.walker.enter(free[mini(n, free.size() - 1)], company._tiles()[0], company._tiles()[1])


# --- What other phones say ------------------------------------------------------------------------------------------


func _as_said_to(to: String, id: String) -> String:
	return "you" if id == to else "host" if id == "me" else id


## The other way round, or "" for somebody nobody here knows.
func _who_is(said: Variant) -> String:
	if not said is String or not visit.party:
		return ""
	var id: String = "me" if said == "you" else visit.party.host if said == "host" else said
	return id if id == "me" or id in visit.others() or id in who() else ""  # Whoever has gone for good may be told of last.


func _tell_who(to := visit.others()) -> void:
	if not visit.party:
		return
	for id: String in to:
		visit.party.tell("st_who", {"l": _in.keys().map(func(w: String) -> Array: return [_as_said_to(id, w), _in[w].id, _in[w].seat]), "r": _runs.keys()}, id)
	_look_who_waits()


func _tell_begin(id: String, to: String, again: bool) -> void:
	var run: Dictionary = _runs[id]
	visit.party.tell("st_begin", {"i": id, "n": run.n, "who": run.who.map(func(w: String) -> String: return _as_said_to(to, w)),
		"seats": run.who.map(func(w: String) -> String: return run.seats.get(w, "")), "seed": run.seed, "state": run.state, "again": again}, to)


func told(id: String, what: String, with: Dictionary) -> bool:
	if not what.begins_with("st_"):
		return false
	if not visit.party or not visit.is_together():
		return true
	match what:
		"st_tell":
			if is_on() and id in _run.who and Friends.whole(with.get("n")) == _run.n and with.get("w") is String and with.get("with") is Dictionary and _offers[_run.id].has("heard"):
				_offers[_run.id].heard.call(id, with.w, with.with)
		"st_s":
			_hear_stream(id, with)
		_:
			if visit.hosting():
				_asked(id, what, with)
			elif id == visit.party.host:
				_said_by_host(what, with)
	return true


func _hear_stream(id: String, with: Dictionary) -> void:
	var c := Friends.whole(with.get("c"))
	if not is_on() or id not in _run.who or Friends.whole(with.get("n")) != _run.n or c <= int(_got.get(id, 0)) and c > int(_got.get(id, 0)) - 200 or not with.get("v") is Array or with.v.size() > MOST_VALUES or not with.v.all(Friends.is_number):
		return
	_got[id] = c
	if _offers[_run.id].has("streamed"):
		_offers[_run.id].streamed.call(id, with.v)


func _asked(id: String, what: String, with: Dictionary) -> void:
	if not visit.party.may(id, "start", 12.0, 3.0) and what != "st_out":
		return
	var run_id := ""
	for r: String in _runs:
		if id in _runs[r].who:
			run_id = r
	match what:
		"st_in":
			if with.get("i") is String and _offers.has(with.i) and visit.place_of(id) == _place_number(_offers[with.i]):
				_let_in(id, with.i, with.s if with.get("s") is String else "")
		"st_out":
			_in.erase(id)
			_take_out(id, run_id)
			_tell_who()
		"st_go":
			if with.get("i") is String and _in.has(id) and _in[id].id == with.i:
				_go[with.i] = true
		"st_keep":
			if run_id != "" and _runs[run_id].who[0] == id and _runs[run_id].n == Friends.whole(with.get("n")) and with.get("state") is Dictionary and JSON.stringify(with.state).length() <= LONGEST:
				_runs[run_id].state = with.state
		"st_done":
			if run_id != "" and _runs[run_id].who[0] == id and _runs[run_id].n == Friends.whole(with.get("n")):
				_end_run(run_id, "done", Friends.tile(with.at) if with.get("at") is Array else null)


func _said_by_host(what: String, with: Dictionary) -> void:
	match what:
		"st_who":
			var was := _in.has("me")
			_in.clear()
			_busy = Friends._list(with.get("r")).slice(0, Party.MOST).filter(func(i: Variant) -> bool: return i is String and _offers.has(i))
			for row: Variant in Friends._list(with.get("l")).slice(0, Party.MOST):
				if row is Array and row.size() == 3 and _who_is(row[0]) != "" and row[1] is String and _offers.has(row[1]) and row[2] is String:
					_in[_who_is(row[0])] = {"id": row[1], "seat": row[2]}
			if not was and _in.has("me") and _by != _in.me.id and not _is_by(_offers[_in.me.id]):
				_ask_out()  # I had walked off before the answer came.
			_look_who_waits()
		"st_begin":
			var said: Array = Friends._list(with.get("who")).slice(0, Party.MOST)
			var who_ := said.map(_who_is)
			var seats := {}
			var told_seats := Friends._list(with.get("seats"))
			for i in who_.size():
				seats[who_[i]] = told_seats[i] if i < told_seats.size() and told_seats[i] is String else ""
			seats.erase("")
			who_ = who_.filter(func(w: String) -> bool: return w != "")
			if with.get("i") is String:
				_start(with.i, Friends.whole(with.get("n")), who_, seats, Friends.whole(with.get("seed")), Friends._group(with.get("state")), Friends.yes(with.get("again")))
		"st_left":
			if is_on() and Friends.whole(with.get("n")) == _run.n:
				_somebody_left(_who_is(with.get("who")))
		"st_over":
			if is_on() and Friends.whole(with.get("n")) == _run.n:
				_stop(with.why if with.get("why") in ["done", "few"] else "done", Friends.tile(with.at) if with.get("at") is Array else null)


## Somebody is waiting for the rest of us: one line, and one touch that goes there.
func _look_who_waits() -> void:
	for id: String in _said.keys():
		if not _in.has(id) or _in[id].id != _said[id]:
			_said.erase(id)
	if is_on() or _in.has("me"):
		return
	for id: String in _in:
		if id == "me" or _said.get(id, "") == _in[id].id:
			continue
		_said[id] = _in[id].id
		var entry: Dictionary = _offers[_in[id].id]
		if _those_in(entry.id).size() >= int(entry.most):
			continue
		if _by != entry.id:
			var there := _place_number(entry)
			game.hud.say(Friends.say_in("start", "ready" if there == visit.my_place() else "ready_beach" if there == Together.BEACH else "ready_home", {"name": visit.called(id), "thing": entry.name}), 5.0)
		var thing: String = entry.id
		visit.answers.offer(id, Friends.say_in("start", "join", {"name": visit.called(id)}), func() -> void: _head_for(thing), 40.0, true,
			func() -> bool: return _in.has(id) and _in[id].id == thing and not _in.has("me") and _by != thing and _to != thing, true)


# --- Getting there --------------------------------------------------------------------------------------------------


## Walks to it, first going to the place where it is.
func _head_for(id: String) -> void:
	if not _offers.has(id):
		return
	_to = id
	var entry: Dictionary = _offers[id]
	if _is_here(entry):
		_walk_to(id)
	else:
		for w: String in _those_in(id):
			if visit.place_of(w) != visit.my_place():
				visit.pair.joining = w
				return


func _walk_to(id: String) -> void:
	_to = ""
	var tiles := _tiles(_offers[id])
	if tiles.is_empty():
		return
	if game.walker.tile in tiles and not game.walker.is_walking() and not game.walker.is_seated():
		_there(id)
		return
	game.walker.go(tiles, false, _there.bind(id))


func _there(id: String) -> void:
	if not _offers.has(id) or not visit.is_together() or visit.others().is_empty() or not _is_here(_offers[id]):
		return
	_by = id
	_tile = game.walker.tile
	var point := _point(_offers[id])
	if point.is_finite():
		game.walker._turn_to(visit.ground().to_local(point), 1.0)


func _is_by(entry: Dictionary) -> bool:
	return _is_here(entry) and maxi(absi(game.walker.tile.x - _tile.x), absi(game.walker.tile.y - _tile.y)) <= STEPS


# --- Every frame ----------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	if visit.hosting():
		_look_whether_to_begin(dt)
	if is_on():
		_watch_lines()
		_send_stream(dt)
	if _to != "" and _is_here(_offers[_to]) and game.mode in [game.Mode.HOME, game.Mode.SHORE, game.Mode.VISITING]:
		_walk_to(_to)
	elif _to != "" and not _is_here(_offers[_to]) and visit.pair.joining == "":
		_to = ""  # They have come away from there.
	if _by != "" and (not _is_by(_offers[_by]) or not _is_open(_offers[_by])):
		_by = ""
	if _in.has("me") and _by != _in.me.id:
		_ask_out()
	_look_round(dt)
	_show(dt)


## Whoever stops beside something that can be done together sees the button without having to touch it.
func _look_round(dt: float) -> void:
	_look -= dt
	if _look > 0.0:
		return
	_look = LOOKS
	if _by != "" or _to != "" or is_on() or _in.has("me") or visit.others().is_empty() or not visit.is_together() or game.pastimes.is_on() or game.walker.is_walking() or game.walker.is_seated() or game.mode not in [game.Mode.HOME, game.Mode.SHORE, game.Mode.VISITING]:
		return
	for entry: Dictionary in _offers.values():
		if _is_here(entry) and _is_open(entry) and _is_beside(entry):
			_by = entry.id
			_tile = game.walker.tile
			return


func _is_beside(entry: Dictionary) -> bool:
	if entry.has("tiles"):
		return entry.tiles.call().has(game.walker.tile)
	var point := _point(entry)
	return point.is_finite() and is_instance_valid(visit.ground()) and visit.ground().to_local(point).distance_to(visit.company.middle(game.walker.tile)) < BESIDE


func _watch_lines() -> void:
	for id: String in _run.who.duplicate():
		if id == "me" or not visit.party or not visit.party.people.has(id):
			continue
		var quiet := visit.party.is_quiet(id)
		if quiet != _quiet.get(id, false):
			_quiet[id] = quiet
			var entry: Dictionary = _offers[_run.id]
			if entry.has("away" if quiet else "back"):
				entry["away" if quiet else "back"].call(id)
			if not is_on():
				return


func _send_stream(dt: float) -> void:
	_stream_wait = maxf(0.0, _stream_wait - dt)
	if _stream.is_empty() or _stream_wait > 0.0 or not visit.party:
		return
	_stream_wait = 1.0 / A_SECOND
	_sent += 1
	for id: String in _run.who:
		if id != "me":
			visit.party.tell("st_s", {"n": _run.n, "c": _sent, "v": _stream}, id, false)
	_stream = []


# --- On the screen --------------------------------------------------------------------------------------------------


func _plan() -> void:
	_step = {}
	_way_out = {}
	if is_on() or _by == "" or game.hud.is_open() or game.hud.cloth.open or game.hud.framing or visit.others().is_empty():
		return
	var entry: Dictionary = _offers[_by]
	if not _in.has("me"):
		if _runs.has(_by) or _by in _busy:
			_step = {"say": Friends.say_in("start", "begun")}
			return
		if _those_in(_by).size() >= int(entry.most):
			_step = {"say": Friends.say_in("start", "full")}
			return
		_step = {"say": entry.says, "do": _ask_in.bind(_by, _nearest_seat(entry))}
		return
	var there := _those_in(_by)
	_way_out = {"say": Friends.say_in("start", "not_now"), "do": func() -> void: _by = ""}
	if there.size() >= int(entry.least) and there.size() < mini(int(entry.most), visit.others().size() + 1):
		_step = {"say": Friends.say_in("start", "go"), "do": _ask_go.bind(_by)}
	else:
		var missing := visit.others().filter(func(w: String) -> bool: return w not in there).map(visit.called)
		if not missing.is_empty() and there.size() < int(entry.most):
			_step = {"say": Friends.say_in("start", "waiting", {"names": Friends.listed(missing) if there.size() + missing.size() <= int(entry.least) or missing.size() == 1 else Friends.say_in("start", "somebody")})}


func _nearest_seat(entry: Dictionary) -> String:
	var taken := _those_in(entry.id).map(func(w: String) -> String: return _in[w].seat)
	var best := ""
	var least := INF
	for s: Dictionary in entry.get("seats", []):
		var gap: float = (s.at.call() as Vector3).distance_to(game.person.global_position)
		if s.id not in taken and gap < least:
			least = gap
			best = s.id
	return best


func _show(dt: float) -> void:
	_plan()
	var middle := _middle() if _button.visible or not _step.is_empty() or not _way_out.is_empty() else Vector2.ZERO
	for pair: Array in [[_button, _step], [_other, _way_out]]:
		var bar: Control = pair[0]
		var what: Dictionary = pair[1]
		var quiet: bool = bar == _other
		if not what.is_empty():
			bar.set_meta("step", what)
			bar.size = Vector2(_wide(bar, what.say), 44.0 if quiet else Pastimes.NEXT)
			bar.position = Vector2(middle.x - bar.size.x * 0.5, middle.y - Pastimes.NEXT * 0.5 - (bar.size.y + 10.0 if quiet else 0.0))
			bar.position.x = _on_screen(bar)
			bar.queue_redraw()
		bar.modulate.a = move_toward(bar.modulate.a if bar.visible else 0.0, float(not what.is_empty()), dt * 5.0)
		bar.visible = bar.modulate.a > 0.0
	_marks.visible = not _in.is_empty() and not is_on() and not game.hud.is_open()
	if _marks.visible:
		_marks.queue_redraw()


func _wide(bar: Control, words: String) -> float:
	return maxf(game.pastimes._bold.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, _letters(bar, words)).x + 44.0, 128.0)


func _middle() -> Vector2:
	var middle: Vector2 = game.pastimes._middle() - Vector2(0, game.hud.satchel.size.y * 0.5 + Pastimes.NEXT * 0.5 + 6.0)  # The satchel stays where it is.
	middle.y = game.hud.note.clear_of(middle.y - Pastimes.NEXT * 0.5, Pastimes.NEXT) + Pastimes.NEXT * 0.5  # And so does the quest, for whoever has it low.
	return middle


## The satchel is in the corner, and long words are not to go off the side.
func _on_screen(bar: Control) -> float:
	return minf(bar.position.x, bar.get_viewport_rect().size.x - bar.size.x - 12.0)


## A button of somebody else's in the same place, for when neither of the two is there (alongside.gd).
func lay(bar: Control, words: String) -> void:
	bar.size = Vector2(_wide(bar, words), Pastimes.NEXT)
	bar.position = _middle() - bar.size * 0.5
	bar.position.x = _on_screen(bar)
	bar.queue_redraw()


## How large the words on one of the two are. Long ones are made smaller, so that they stay on the screen.
func _letters(bar: Control, words: String) -> int:
	var points := Paper.pt(17 if bar == _other else 20)
	var room := bar.get_viewport_rect().size.x - 80.0
	var wide: float = game.pastimes._bold.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
	return points if wide <= room else maxi(13, floori(points * room / wide))


func _draw_bar(bar: Control) -> void:
	var what: Dictionary = bar.get_meta("step", {})
	if what.is_empty():
		return
	var points := _letters(bar, what.say)
	var bold: Font = game.pastimes._bold
	var wide := bold.get_string_size(what.say, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
	var at := Vector2((bar.size.x - wide) * 0.5, bar.size.y * 0.5 + points * 0.31)
	if what.has("do"):
		game.pastimes._glaze(bar, 0.42 if bar == _other else 0.16)
	else:
		bar.draw_string_outline(bold, at, what.say, HORIZONTAL_ALIGNMENT_LEFT, -1, points, 8, Color(Hud.NIGHT, 0.75))
	bar.draw_string(bold, at, what.say, HORIZONTAL_ALIGNMENT_LEFT, -1, points, Hud.CREAM)


## A tick over whoever is in, and a small ring where somebody can still sit.
func _draw_marks() -> void:
	for who_: String in _in:
		var entry: Dictionary = _offers[_in[who_].id]
		if not _is_here(entry) or who_ != "me" and (not visit.company.people.has(who_) or visit.company.people[who_].down):
			continue
		var top := visit.company.body(who_).global_position + Vector3(0, 2.05, 0)
		if game.view.is_position_behind(top):
			continue
		var at: Vector2 = game.view.unproject_position(top) - Vector2(0, TICK)
		_marks.draw_circle(at + Vector2(0, 1.5), TICK + 1.0, Color(0.02, 0.06, 0.10, 0.28), true, -1.0, true)
		_marks.draw_circle(at, TICK, Hud.CREAM, true, -1.0, true)
		_marks.draw_circle(at, TICK - 2.0, Glyphs.GLAZE, true, -1.0, true)
		_marks.draw_polyline(PackedVector2Array([at + Vector2(-4.5, 0.5), at + Vector2(-1.3, 3.8), at + Vector2(5.0, -3.8)]), Hud.CREAM, 2.4, true)
	if not _in.has("me"):
		return
	var mine: Dictionary = _offers[_in.me.id]
	var taken := _those_in(mine.id).map(func(w: String) -> String: return _in[w].seat)
	for s: Dictionary in mine.get("seats", []):
		var point: Vector3 = s.at.call()
		if s.id not in taken and not game.view.is_position_behind(point):
			_marks.draw_arc(game.view.unproject_position(point), 12.0, 0.0, TAU, 28, Color(Hud.NIGHT, 0.5), 5.0, true)
			_marks.draw_arc(game.view.unproject_position(point), 12.0, 0.0, TAU, 28, Hud.CREAM, 2.5, true)


func tap(at: Vector2) -> bool:
	if is_on() or visit.others().is_empty():
		return false
	for pair: Array in [[_button, _step], [_other, _way_out]]:
		if pair[0].modulate.a > 0.4 and pair[1].has("do") and Rect2(pair[0].position, pair[0].size).grow(6).has_point(at):
			game.sound.effect("tap", 1.0, 0.5)
			game.buzz(0.2)
			pair[1].do.call()
			return true
	if _in.has("me"):
		var mine: Dictionary = _offers[_in.me.id]
		var taken := _those_in(mine.id).map(func(w: String) -> String: return _in[w].seat)
		for s: Dictionary in mine.get("seats", []):
			if s.id not in taken and game.screen_gap(s.at.call(), at) < 24.0:
				game.sound.play("tap")
				_ask_in(mine.id, s.id)
				return true
	var best := ""
	var near := REACH
	for entry: Dictionary in _offers.values():
		if not _is_here(entry) or not _is_open(entry) or entry.get("talk", false):
			continue
		var point := _point(entry)
		if not point.is_finite() or game.view.is_position_behind(point):
			continue
		var gap: float = game.screen_gap(point, at)
		if entry.has("touched") and entry.touched.call(at):
			gap = 0.0
		if gap < near:
			near = gap
			best = entry.id
	if best == "":
		return false
	game.sound.play("tap")
	if _by != best:
		_walk_to(best)
	return true
