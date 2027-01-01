class_name Party
extends RefCounted
## Who is at whose home, and what they tell each other. The host's phone holds the home and decides what happens to it;
## guests say what they would like and show what the host answers. It knows nothing of Apple: `post` sends, `hear` receives.
## Messages are small dictionaries. `k` says which kind, and `c` counts the sure ones each person has been sent, so that a
## missing one is noticed and everything told afresh:
##   hello {v, host, look, s, key, me, new} everyone, on meeting. `s` is new each time someone sets out. `key` is the host's
##                               only: it opens the copy of their home that friends can visit while they are away. `me` is
##                               who they are to others, which this file passes on without looking at it. `new` says "I know
##                               nothing of you yet"
##   me {me}                     everyone, when that changes
##   home {n, of, id, data}      host to one guest: the whole home, packed and cut into pieces. Each sending has its own id
##   away {}                     everyone, as my phone is put away. Whatever I say next means I am back
##   again {}                    something you sent never came, so tell me everything afresh
##   full                        host to a guest who is one too many
##   here {tile, t}              everyone, once a second, may be lost
##   back {t}                    the answer when there is a `t`, which times the trip
##   walk {tile}, do {what}, say {line}
##   gift {id, tile, n}          guest to host, and again until the host answers
##   thing {thing, from, n}      host to everyone: this now stands in the home. To the giver, it is also the receipt
##   present {n, gift, with}     one to one, and again until the answer comes, so that no gift is lost or doubled
##   got {n, ok}                 the answer. When `ok` is false the giver keeps it
##   x {x, w}                    anything else the game tells: `x` says what, `w` holds the rest. See together.gd
##   bye {out}                   `out` is there when the host sends somebody home, and the home isn't just closed

const VERSION := 11  ## 5: plants that grow from cuttings. 6: a cottage with a room upstairs. 7: the ground of a grown crab. 8: the beach, and starting things together. 9: calls with the radio. 10: by way of our own server. 11: the shells in data/shells.json.
const MOST := 4
const LONGEST := 90000  ## Letters in one message. Apple carries no more, and only a host has reason to say this much.
const LONG := 8000  ## Letters in what anybody else has to say. A greeting tells every stripe of what they have knitted.
const MOST_PIECES := 400
const MOST_UNPACKED := 1000000  ## Letters in a friend's home once unpacked. A garden with something on every tile has a third of that.
const MOST_KEPT := 4000  ## Things in the plain copy of a home.
const MOST_PRESENTS := 200  ## From one person in one visit.
const PIECE := 12000  ## Letters in each piece of a home. Apple takes about 87,000 at most, and small pieces travel better.
const QUIET := 4.0  ## Seconds without a word before someone looks far away.
const GONE := 25.0  ## And before they count as having left.
const HOLD := 35.0  ## Seconds a place is kept for somebody whose line has gone, while both phones look for each other again.
const AWAY := 300.0  ## And for a guest who said that they were putting the phone away. The host's own place isn't kept: without them nobody looks after the home.
const LATE := 12.0  ## Seconds after which a sure message that hasn't come never will.
const NAP := 22.0  ## Seconds a phone may sleep and still count on the others having waited.
const SOONER := 15.0  ## A guest who has told them can sleep for AWAY less this, so that nobody has let go of somebody who still counts on it.

static var away_for := AWAY  ## A test has less.

signal home_came(state: Dictionary)
signal home_goes  ## A copy is about to be sent. What the others have yet to hear of has to go first.
signal person_came(id: String)
signal person_went(id: String, why: String)
signal person_slipped(id: String)  ## Their line has gone. They may be back in a moment.
signal person_found(id: String)  ## And they are.
signal person_back(id: String, after: float)  ## They had put their phone away.
signal person_moved(id: String, tile: Vector2i, jump: bool)
signal person_did(id: String, what: String)
signal person_said(id: String, line: int)
signal thing_came(thing: Dictionary, from: String)
signal gift_kept(n: int)
signal person_changed(id: String)
signal person_differs(id: String)  ## Host only. Their game is newer or older than ours, so we can't be together.
signal told(id: String, what: String, with: Dictionary)
signal present_answered(n: int, ok: bool)
signal arrived_after_all(to: String, gift: Dictionary, with: Dictionary)  ## Given up, and now they say they have it.
signal met_again(id: String)  ## They had lost me from sight while I still saw them. They know nothing of me now.
signal over(why: String)

var radio := false  ## A call between homes. Nobody goes anywhere, so no home and no key is sent.
var hosting := false
var host := ""  ## The host's ID, or "" on the host's own phone or before anyone has said.
var key := ""  ## Opens the copy of the host's home kept online.
var people := {}  ## ID to {name, look, tile, heard, quiet, slipped, trip, greeted}
var post: Callable  ## func(to: String, sure: bool, text: String). An empty `to` means everyone.
var place: Callable  ## Host only. func(id, tile) -> the thing as it now stands in the home, or {}.
var take: Callable  ## func(from: String, gift: Dictionary, with: Dictionary) -> bool: whether there is somewhere to put it.
var me := {}  ## Who I am to the others.
var home := {}  ## The home as it is now. The host's own, or the guest's copy.
var my_look := 0
var my_trip := randi() % 1000000  ## Tells a friend who has come back apart from one who never left.
var my_tile := Vector2i.ZERO
var sent := 0  ## Letters sent, for the test page.
var got := 0
var _pieces := {}
var _gifts := {}  ## Guest: gifts the host has not answered yet.
var _taken := {}  ## Host: gifts already placed, so one sent twice stands there once.
var _presents := {}  ## Given and not yet answered: n to {to, message}.
var _given_up := {}  ## Presents the giver thinks never arrived. The answer may still be on its way.
var _lost_sight := {}  ## ID to name of those who went without a goodbye. If they speak, they never left.
var _answers := {}  ## Presents already answered, so that one sent twice is taken once.
var _told := {}  ## How many sure messages each has been sent.
var _homes := 0  ## Homes sent, so that pieces of two are never mixed.
var _home_id := 0  ## The last one that came. Only a later one takes its place.
var _gift_n := my_trip * 1000  ## Never the numbers of the visit before, whose last answer may still be on its way.
var _heres := 0
var _next_here := 0.0
var _next_gifts := 0.0
var _clock := 0.0
var _finished := false
var _said_away := false
var _paces := {}  ## How much more each person may say just now: "who what" to [how many, since when]. See may().
var _had := {}  ## How many presents each person has given.


func _tell(to: String, message: Dictionary, sure := true) -> void:
	for id: String in people.keys() if to == "" else [to]:
		if sure:
			_told[id] = int(_told.get(id, 0)) + 1
		message.c = int(_told.get(id, 0))
		var text := JSON.stringify(message)
		sent += text.length()
		post.call(id, sure, text)


# --- Coming and going -------------------------------------------------------------------------------------------


func open_home(state: Dictionary) -> void:
	hosting = true
	home = state


## The line to someone is open.
func met(id: String, name: String) -> void:
	if _finished:
		return
	if people.has(id):
		people[id].name = name
		people[id].heard = _clock
		var is_found: bool = people[id].slipped >= 0.0
		people[id].slipped = -1.0
		if is_found:
			people[id].quiet = false
			person_found.emit(id)
		if people[id].early:
			people[id].early = false
		else:  # A line that opens a second time has been broken, and may have let things fall.
			_tell_afresh(id)
		return
	_get_to_know(id, name, false)


func _get_to_know(id: String, name: String, early: bool) -> void:
	people[id] = {"name": name, "look": 0, "tile": Vector2i(99, 99), "heard": _clock, "quiet": false, "slipped": -1.0, "away": -1.0, "away_c": 0, "trip": -1.0, "woken": 0, "greeted": false, "differs": false, "s": 0, "me": {}, "early": early,
		"sure": 0, "awaited": 0, "since": 0.0, "owed": false, "asked": -LATE}
	_lost_sight.erase(id)
	_say_hello(id, true)


func _say_hello(id: String, new: bool) -> void:
	_tell(id, {"k": "hello", "v": VERSION, "host": hosting, "look": my_look, "me": me, "s": my_trip, "key": key if hosting and not radio else "", "new": new})


## Everything there is to know, for somebody whose line has let something fall.
func _tell_afresh(id: String) -> void:
	_say_hello(id, false)
	if not people[id].greeted:
		return
	if hosting:
		_send_home(id)
	_tell(id, {"k": "walk", "tile": [my_tile.x, my_tile.y]})
	told.emit(id, "hi", {})


## Apple says that the line to somebody has gone, and nobody said goodbye. A phone that locks for a moment does that. Their
## place is kept for a while.
func slip(id: String) -> void:
	if not people.has(id):
		return
	if not people[id].greeted:
		lost(id)
	elif people[id].slipped < 0.0:
		people[id].slipped = _clock
		people[id].quiet = true
		person_slipped.emit(id)


## My phone is being put away, perhaps to answer a message. This is the last thing it can say.
func go_away() -> void:
	if not _finished and not people.is_empty():
		_said_away = true
		_tell("", {"k": "away"})


func is_away(id: String) -> bool:
	return people.has(id) and people[id].away >= 0.0


func has_slipped(id: String) -> bool:
	return people.has(id) and people[id].slipped >= 0.0


func lost(id: String, why := "dropped") -> void:
	if not people.has(id):
		return
	if id == host and not hosting:  # That is the end of the visit, and is said once.
		_end(why)
		return
	var greeted: bool = people[id].greeted
	var who: String = people[id].name
	people.erase(id)
	_pieces.erase(id)
	if why != "left":
		_lost_sight[id] = who
	for n: int in _presents.keys():
		if _presents.has(n) and _presents[n].to == id:
			_give_up(n)
	if greeted:
		person_went.emit(id, why)
	for other: String in people.keys():  # There may be room now for one who was too many.
		if not hosting and people.has(other) and not people[other].greeted and people[other].has("hello"):
			_greet(other, people[other].hello)


## Host only. To them it is a goodnight.
func send_home(id: String) -> void:
	if hosting and people.has(id):
		_tell(id, {"k": "bye", "out": true})
		lost(id, "left")


func leave() -> void:
	if not _finished:
		_tell("", {"k": "bye"})
		_finished = true
		_drop_presents()


## Nobody will answer now, so whatever was on its way stays with the giver.
func _drop_presents() -> void:
	for n: int in _presents.keys():
		_give_up(n)


func _give_up(n: int) -> void:
	_given_up[n] = _presents[n]
	_presents.erase(n)
	present_answered.emit(n, false)


## Whether an answer may still come once the visit is over. See `hear`.
func is_unsettled() -> bool:
	return not _given_up.is_empty()


## They say they have something I thought had never arrived. Then it is theirs, or there would be two of it.
func _settle(from: String, n: int, ok: bool) -> void:
	if _given_up.has(n) and _given_up[n].to == from:
		var message: Dictionary = _given_up[n].message
		_given_up.erase(n)
		if ok:
			arrived_after_all.emit(from, message.gift, message.with)


func _end(why: String) -> void:
	if _finished:
		return
	_finished = true
	_drop_presents()
	for id: String in people.keys():
		var greeted: bool = people[id].greeted
		people.erase(id)
		if greeted:
			person_went.emit(id, why)
	over.emit(why)


func is_over() -> bool:
	return _finished


func is_quiet(id: String) -> bool:
	return people.has(id) and people[id].quiet


# --- What the player does ---------------------------------------------------------------------------------------


func walk(tile: Vector2i) -> void:
	my_tile = tile
	_tell("", {"k": "walk", "tile": [tile.x, tile.y]})


func act(what: String) -> void:
	_tell("", {"k": "do", "what": what})


func say(line: int) -> void:
	_tell("", {"k": "say", "line": line})


## Leaves something in the home. A guest asks, and asks again until the host has it. Returns its number.
func give(id: String, tile: Vector2i) -> int:
	_gift_n += 1
	if hosting:
		_put(id, tile, "", _gift_n)
	else:
		_gifts[_gift_n] = {"k": "gift", "id": id, "tile": [tile.x, tile.y], "n": _gift_n}
		_tell(host, _gifts[_gift_n])
	return _gift_n


## Tells the others I look different now.
func change_me(to: Dictionary) -> void:
	if to == me:
		return
	me = to
	_tell("", {"k": "me", "me": me})


## Anything the game wants to pass on. An empty `to` means everyone.
func tell(what: String, with := {}, to := "", sure := true) -> void:
	if not _finished and not people.is_empty():
		_tell(to, {"k": "x", "x": what, "w": with}, sure)


## Hands somebody a present. `present_answered` says later, with the same number, whether they have it.
func present(to: String, gift: Dictionary, with := {}) -> int:
	_gift_n += 1
	_presents[_gift_n] = {"to": to, "message": {"k": "present", "n": _gift_n, "gift": gift, "with": with}}
	_tell(to, _presents[_gift_n].message)
	return _gift_n


func gifts_waiting() -> int:
	return _gifts.size()


func _receipt(from: String, n: int) -> String:
	return "%s %d %d" % [from, people[from].s, n]


func _put(id: String, tile: Vector2i, from: String, n: int) -> void:
	var thing: Dictionary = place.call(id, tile)
	if from != "":
		_taken[_receipt(from, n)] = thing
	if not thing.is_empty():
		thing_came.emit(thing, from)
	for other: String in people:
		if other == from or not thing.is_empty():
			_tell(other, {"k": "thing", "thing": thing, "from": from, "n": n if other == from else 0})
	if from == "":
		gift_kept.emit(n)


# --- What comes in -----------------------------------------------------------------------------------------------


## Whether somebody has said few enough things of one kind to be heard. `at_once` is how many may come together, as
## they do after a slow moment, and `a_second` how many go on for ever. Far more than anybody playing sends. The rest
## is passed over without a word, so that a changed game can't keep this phone busy.
func may(who: String, what: String, at_once: float, a_second: float) -> bool:
	var pace: Array = _paces.get_or_add(who + " " + what, [at_once, _clock])
	pace[0] = minf(at_once, pace[0] + (_clock - pace[1]) * a_second)
	pace[1] = _clock
	if pace[0] < 1.0:
		return false
	pace[0] -= 1.0
	return true


func hear(from: String, text: String) -> void:
	got += text.length()
	if _finished and _given_up.is_empty() or text.length() > LONGEST or not people.has(from) and people.size() >= MOST * 2 or not may(from, "words", 600.0, 60.0):
		return
	var json := JSON.new()
	if json.parse(text) != OK or not json.data is Dictionary:
		return
	var m: Dictionary = json.data
	if text.length() > LONG and (from != host or hosting):
		return
	if not m.get("k") is String:
		return
	if m.k == "got":
		_settle(from, Friends.whole(m.get("n")), Friends.yes(m.get("ok")))
	if _finished:
		return
	if not people.has(from):
		if m.k == "hello":  # Their first words can arrive before Apple says they are here.
			_get_to_know(from, "A friend", true)
		elif m.k == "bye":
			_lost_sight.erase(from)
			return
		elif _lost_sight.has(from):  # They were asleep, or the line was. Both start again from hello, which only somebody who is there answers.
			_get_to_know(from, _lost_sight[from], false)
			return
		else:
			return
	var who: Dictionary = people[from]
	who.heard = _clock
	who.quiet = who.slipped >= 0.0  # A last word that was on its way doesn't bring the line back.
	if m.has("c") and m.get("k") is String and m.k not in ["here", "back"]:
		_count(from, Friends.whole(m.c), m.k == "hello")
	if who.away >= 0.0 and m.k not in ["away", "back"] and (m.k != "here" or Friends.whole(m.get("c")) >= who.away_c):  # An older word may come late.
		var after: float = _clock - who.away
		who.away = -1.0
		if who.slipped >= 0.0:  # A line that went while they were away has only now begun to be missed.
			who.slipped = _clock
		if who.greeted:
			person_back.emit(from, after)
	match m.get("k"):
		"me":
			if m.get("me") is Dictionary and may(from, "me", 10.0, 1.0):
				who.me = m.me
				if who.greeted:
					person_changed.emit(from)
		"x":
			if who.greeted and m.get("w") is Dictionary:
				told.emit(from, str(m.get("x", "")), m.w)
		"present":
			if who.greeted and m.get("gift") is Dictionary and who.woken == 0:  # Otherwise it may be from before I slept, and the giver has it back. If not, it comes again.
				var n := Friends.whole(m.get("n"))
				var known := _receipt(from, n)
				if not _answers.has(known) and not _is_too_much(from):
					if not may(from, "present", 12.0, 0.5):
						return  # They ask again until there is an answer.
					_had[from] = int(_had.get(from, 0)) + 1
					_answers[known] = take.is_valid() and take.call(from, m.gift, m.with if m.get("with") is Dictionary else {}) == true
				_tell(from, {"k": "got", "n": n, "ok": _answers.get(known, false)})
		"got":
			var n := Friends.whole(m.get("n"))
			if _presents.has(n) and _presents[n].to == from:
				_presents.erase(n)
				present_answered.emit(n, Friends.yes(m.get("ok")))
		"hello":
			_greet(from, m)
		"home":
			if from == host and not hosting:
				_piece(from, m)
		"full":
			if from == host:
				_end("full")
		"here":
			if m.has("t"):
				_tell(from, {"k": "back", "t": Friends.number(m.t)}, false)
			var c := Friends.whole(m.get("c"), who.sure)
			_look_for_missing(from, c)
			if c == who.sure and who.greeted and _tile(m) != who.tile and may(from, "walk", 30.0, 6.0):  # Otherwise it is older than what they have said, or newer.
				who.tile = _tile(m)
				person_moved.emit(from, who.tile, false)
		"back":
			who.trip = Time.get_ticks_msec() - Friends.number(m.get("t"))
			if Friends.number(m.get("t")) >= who.woken:
				who.woken = 0
		"walk":
			if not may(from, "walk", 30.0, 6.0):
				return  # What they say every second puts them right.
			who.tile = _tile(m)
			if who.greeted:
				person_moved.emit(from, who.tile, false)
		"do":
			if who.greeted:
				person_did.emit(from, str(m.get("what", "")))
		"say":
			if who.greeted:
				person_said.emit(from, Friends.whole(m.get("line")))
		"gift":
			if hosting and who.greeted and place.is_valid():
				var n := Friends.whole(m.get("n"))
				var known := _receipt(from, n)
				if _taken.has(known) or _is_too_much(from):
					_tell(from, {"k": "thing", "thing": _taken.get(known, {}), "from": from, "n": n})
				elif may(from, "present", 12.0, 0.5):
					_had[from] = int(_had.get(from, 0)) + 1
					_put(str(m.get("id", "")), _tile(m), from, n)
		"thing":
			if from == host and not hosting:
				_thing(m)
		"away":
			who.away = _clock
			who.away_c = Friends.whole(m.get("c"))
			who.quiet = true
		"again":
			if may(from, "again", 3.0, 0.1):
				_tell_afresh(from)
		"bye":
			lost(from, "sent" if from == host and Friends.yes(m.get("out")) else "left")


## Sure messages come in order, so a number left out is a message lost. Nothing counts before the hello.
func _count(from: String, c: int, hello: bool) -> void:
	var who: Dictionary = people[from]
	if hello:
		who.owed = false
	elif who.sure == 0:
		return
	elif c > who.sure + 1:
		who.owed = true
		_ask_again(from)
	who.sure = c


## `c` is how many sure messages they have sent. The last of them may be late, or lost with nothing after it to show it.
func _look_for_missing(from: String, c: int) -> void:
	var who: Dictionary = people[from]
	if c <= who.sure:
		who.awaited = 0
	elif who.awaited == 0 or who.sure >= who.awaited:
		who.awaited = c
		who.since = _clock
	elif _clock - who.since > LATE:
		who.owed = true
	if who.owed:
		_ask_again(from)


func _ask_again(from: String) -> void:
	if _clock - people[from].asked >= LATE:
		people[from].asked = _clock
		_tell(from, {"k": "again"})


func _is_too_much(from: String) -> bool:
	return int(_had.get(from, 0)) >= MOST_PRESENTS


static func _tile(m: Dictionary) -> Vector2i:
	return Friends.tile(m.get("tile"))


func _greet(from: String, m: Dictionary) -> void:
	var who: Dictionary = people[from]
	var their_home := Friends.yes(m.get("host"))
	if Friends.whole(m.get("v")) != VERSION:
		if their_home and not hosting and host in ["", from]:
			_end("version")
		elif hosting and not their_home and not who.differs:
			who.differs = true
			person_differs.emit(from)
		return
	var trip := Friends.whole(m.get("s"))
	var is_new := Friends.yes(m.get("new"))
	if (not who.greeted or who.s != trip or is_new) and not may(from, "greet", 8.0, 0.2):
		return
	if who.greeted and who.s != trip:  # They left and came back before anyone noticed.
		var name: String = who.name
		lost(from, "again" if who.away >= 0.0 else "dropped")
		if _finished:
			return
		_get_to_know(from, name, false)
		who = people[from]
		who.sure = Friends.whole(m.get("c"), 1)
	elif who.greeted and is_new and may(from, "again", 3.0, 0.1):  # We never lost them, but they lost us.
		met_again.emit(from)
		_tell_afresh(from)
	who.s = trip
	if their_home and (hosting or host not in ["", from]):
		return  # Two hosts: each stays at home. And whoever says so later doesn't take over a visit.
	if not hosting and not who.greeted and _greeted() >= MOST - 1:
		who.hello = m
		return
	who.look = Friends.whole(m.get("look"))
	var known: Dictionary = who.me
	who.me = m.me if m.get("me") is Dictionary else {}
	if their_home:
		host = from
		key = str(m.get("key", "")).left(200)
	if hosting and not who.greeted:
		if _greeted() >= MOST - 1:
			_tell(from, {"k": "full"})
			return
		_send_home(from)
	_tell(from, {"k": "walk", "tile": [my_tile.x, my_tile.y]})
	if not who.greeted:
		who.greeted = true
		person_came.emit(from)
	elif who.me != known:
		person_changed.emit(from)


func _greeted() -> int:
	return people.values().filter(func(p: Dictionary) -> bool: return p.greeted).size()


func _send_home(to: String) -> void:
	if radio:
		return
	home_goes.emit()
	var data := pack(for_friends(home))
	var of := ceili(data.length() / float(PIECE))
	_homes += 1
	for n in of:
		_tell(to, {"k": "home", "n": n, "of": of, "id": _homes, "data": data.substr(n * PIECE, PIECE)})


func _piece(from: String, m: Dictionary) -> void:
	var n := Friends.whole(m.get("n"), -1)
	var of := Friends.whole(m.get("of"))
	var id := Friends.whole(m.get("id"))
	if not home.is_empty() and id <= _home_id or n < 0 or n >= of or of > MOST_PIECES or not m.get("data") is String or m.data.length() > PIECE:
		return
	var have: Dictionary = _pieces.get_or_add(from, {})
	if have.get("id") != id:
		have = {"id": id, "parts": {}}
		_pieces[from] = have
	have.parts[n] = m.data
	if have.parts.size() < of:
		return
	var data := ""
	for i in of:
		data += have.parts.get(i, "")
	_pieces.erase(from)
	if not home.is_empty() and not may(from, "home", 3.0, 0.1):
		return
	var state := unpack(data, MOST_UNPACKED)
	if state.is_empty() or not state.home.get("items") is Array or not state.home.get("plants") is Array:
		if home.is_empty():
			_end("unreadable")
		return
	for part: String in ["items", "plants"]:
		state.home[part] = state.home[part].filter(_is_thing)
	home = state
	_home_id = id
	home_came.emit(state)


func _thing(m: Dictionary) -> void:
	var n := Friends.whole(m.get("n"))
	if _gifts.erase(n):
		gift_kept.emit(n)
	if home.is_empty() or not Friends.is_shallow(m) or not _is_thing(m.get("thing")) or home.home.items.size() >= MOST_KEPT:
		return
	var thing := SaveFile.tidy(m.thing)
	for item: Dictionary in home.home.items:
		if int(item.uid) == int(thing.uid):
			return
	home.home.items.append(thing)
	thing_came.emit(thing, str(m.get("from", "")))


# --- Every frame -------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	_clock += dt
	if _finished:
		return
	if _clock >= _next_here and not people.is_empty() and not _said_away:  # The last frames before the phone sleeps would say that I am back.
		_next_here = _clock + 1.0
		_heres += 1
		for id: String in people:
			if is_away(id):  # It would only pile up.
				continue
			var here := {"k": "here", "tile": [my_tile.x, my_tile.y]}
			if _heres % 5 == 0 or people[id].trip < 0.0:
				here.t = Time.get_ticks_msec()
			_tell(id, here, false)
	if _clock >= _next_gifts and not _said_away:
		_next_gifts = _clock + 3.0
		for gift: Dictionary in _gifts.values():
			_tell(host, gift)
		for p: Dictionary in _presents.values():
			if not is_away(p.to):
				_tell(p.to, p.message)
	for id: String in people.keys():
		if not people.has(id):
			continue
		var slipped: float = people[id].slipped
		var silent: float = _clock - people[id].heard
		var away: float = people[id].away
		people[id].quiet = slipped >= 0.0 or away >= 0.0 or silent > QUIET
		var is_up := _clock - slipped > HOLD if slipped >= 0.0 else silent > GONE
		if away >= 0.0 and id != host:
			is_up = _clock - away > away_for
		if is_up and (id == host or hosting or not people.has(host) or not people[host].quiet):  # If the host goes too, that is all there is to say.
			lost(id)


## A phone that was asleep must not blame the others for the silence. After a long sleep it is the others who have let go,
## and what they said since then is no longer true: a present still waiting here has stayed with the giver.
func woke(slept := 0.0) -> void:
	_paces.clear()  # Everything said meanwhile comes at once.
	for who: Dictionary in people.values():
		who.heard = _clock
	var told := _said_away and not hosting
	_said_away = false
	if slept > (away_for - SOONER if told else NAP):
		lost(host)
		for id: String in people.keys():
			lost(id)
	elif slept > NAP:  # They may have let go all the same, if they never heard that I was away.
		for who: Dictionary in people.values():
			who.woken = Time.get_ticks_msec()
			who.trip = -1.0  # So that they are asked at once.


# --- A home as text ----------------------------------------------------------------------------------------------


## What friends may see. Words the player has typed stay on their own phone.
static func for_friends(state: Dictionary) -> Dictionary:
	return Friends.for_friends(state)


static func pack(state: Dictionary) -> String:
	var bytes := SaveFile.encode(state).to_utf8_buffer()
	return "%d:%s" % [bytes.size(), Marshalls.raw_to_base64(bytes.compress(FileAccess.COMPRESSION_GZIP))]


static func unpack(data: String, most := 4000000) -> Dictionary:
	var size := data.get_slice(":", 0).to_int()
	if size <= 0 or size > most:
		return {}
	var bytes := Marshalls.base64_to_raw(data.get_slice(":", 1)).decompress(size, FileAccess.COMPRESSION_GZIP)
	var json := JSON.new()
	if json.parse(bytes.get_string_from_utf8()) != OK or not json.data is Dictionary or not Friends.is_shallow(json.data):
		return {}
	var state: Dictionary = json.data
	if Friends.whole(state.get("save_version")) < 1 or not state.get("home") is Dictionary or not state.get("crab") is Dictionary:
		return {}
	return SaveFile.tidy(state)


## Enough of one for a home to hold it. Whether it can be shown is for the game to say.
static func _is_thing(t: Variant) -> bool:
	return t is Dictionary and Friends.is_number(t.get("uid")) and t.get("id") is String and Friends.tile(t.get("tile")) != Friends.tile(null)
