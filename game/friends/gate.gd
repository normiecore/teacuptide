class_name Gate
extends RefCounted
## Who may come in. Game Center puts together everybody who asks for the same number, and that number can clash or be
## guessed. So before anything of a home or a person is sent, a guest shows the host that they know the code, without
## saying the code itself. Then the host is asked, as a code can be passed on, and only once they say yes does the host's
## phone show that it knows the code too. Somebody who comes by Apple's own invite has no code and is asked about in the
## same way. Whoever is let in gets the key, a secret of this evening, and by that the guests know each other. Its messages
## start with "@", and the visit never sees them:
##   who {v, g, n, host, asked}  on meeting, and again until there is trust. `n` is a number used once. `asked`: I have no
##                             code, I came by invite. `g` is Party.VERSION, and builds before 27 December don't say it
##   pass {p, to, n, host}     the answer: `p` can only be worked out from the secret and both numbers, and says who made
##                             it and for whom: a host or a guest. The secret is the code, or the key between two guests
##                             With `r` it is a call from their radio, and nobody comes in: see friends/radio.gd
##   wait                      host to somebody who knocked: I have asked
##   in {code, key}            host to somebody who was let in. The key comes again when it changes
##   out {id}                  host to guests: this one has been sent home
##   full, no                  host to somebody who can't come in

const VERSION := 3
const LONG := 8  ## Letters in a code. The last is worked out from the others, so a slip of the thumb is noticed.
const LONGEST := 300
const MOST_PEOPLE := 8
const AGAIN := 2.0  ## Seconds before asking again. It grows each time, up to SLOWEST.
const SLOWEST := 8.0
const ANSWERS := 20.0  ## To one person, and how many more each second.
const PER_SECOND := 2.0
const EXPECTED := 20.0  ## Seconds a guest goes on believing that the host has been asked. The host says so again and again.

signal let_in(id: String, name: String)
signal knocked(id: String, name: String)  ## Host only. Somebody who was asked over is waiting to be let in.
signal sent_home(id: String)  ## Guest only. The host has sent another guest home, or, with the host's own ID, us.
signal refused(why: String)  ## "full", "no", "version" or "not_found".

var hosting := false
var code := ""  ## "" for somebody who came by invite, until they are let in.
var post: Callable  ## func(to: String, sure: bool, text: String).
var is_full: Callable  ## Host only.
var people := {}  ## ID to {name, mine, theirs, in, host, here, gap, wait, knocks, words, old, game, radio}
var radio := ""  ## My friend code, when it is a call I am here for and not a visit.
var before := []  ## Who was in last time. Something they still have to answer may be on its way.
var _by_invite := false
var _key := ""  ## Guest: "" until the host has let them in.
var _barred := {}  ## Host: IDs of those sent home. They stay out until the home is opened another time.
var _expected := 0.0


# --- Codes --------------------------------------------------------------------------------------------------------


static func new_code() -> String:
	return Visits.new_code(LONG)


static func read_code(typed: String) -> String:
	return Visits.read_code(typed, LONG)


## In fours, which is how people read them out.
static func written(of_code: String) -> String:
	return of_code.left(4) + " " + of_code.substr(4)


## What Game Center is asked to match. It says nothing about the rest of the code. Small numbers are left alone, because
## a request without a code uses 0.
static func group_of(of_code: String) -> int:
	return 100000 + ("group " + of_code).sha256_text().left(8).hex_to_int() % 2000000000


# --- At the door --------------------------------------------------------------------------------------------------


func begin(host: bool, with_code: String) -> void:
	hosting = host
	code = with_code
	_by_invite = with_code == ""
	radio = ""
	_key = _new_number() if host else ""
	_barred.clear()
	_expected = 0.0
	before = people.keys().filter(knows)
	people.clear()


func knows(id: String) -> bool:
	return people.has(id) and people[id].in


## Whether anybody else is connected, known or not.
func is_alone() -> bool:
	return not people.values().any(func(p: Dictionary) -> bool: return p.here)


## The line to somebody is open.
func met(id: String, name: String) -> void:
	if not _meet(id, name):
		return
	people[id].here = true
	if people[id].in:
		let_in.emit(id, name)
	else:
		_ask(id)


func _meet(id: String, name: String) -> bool:
	if people.has(id):
		people[id].name = name
		return true
	if people.size() >= MOST_PEOPLE:
		for other: String in people.keys():
			if not people[other].in and not people[other].here:
				people.erase(other)
		if people.size() >= MOST_PEOPLE:
			return false
	people[id] = {"name": name, "mine": _new_number(), "theirs": "", "in": false, "host": false, "here": true, "gap": AGAIN, "wait": AGAIN,
		"knocks": "", "words": ANSWERS, "old": false, "game": 0, "radio": ""}
	return true


## We left, and Apple doesn't say who else was there.
func left() -> void:
	for id: String in people.keys():
		gone(id)


## Whoever was let in stays so: a line can drop without anybody having left.
func gone(id: String) -> void:
	if not people.has(id):
		return
	people[id].here = false
	if not people[id].in:
		people.erase(id)
	if not hosting and is_alone():
		_expected = 0.0


func step(dt: float) -> void:
	_expected = maxf(_expected - dt, 0.0)
	for id: String in people.keys():
		if not people.has(id):  # Whoever hears of the one before may have closed the gate.
			return
		var who: Dictionary = people[id]
		who.words = minf(who.words + dt * PER_SECOND, ANSWERS)
		if not who.here or who.in and not (who.host and _key == ""):
			continue
		who.wait -= dt
		if who.wait <= 0.0:
			who.gap = minf(who.gap + 1.0, SLOWEST)
			who.wait = who.gap
			_ask(id)


## Host only. Lets in somebody who knocked.
func open(id: String) -> void:
	if hosting and people.has(id) and people[id].knocks == "waiting":
		_trust(id)


## Host only. Not this time. If they come again they may knock again.
func turn_away(id: String) -> void:
	if people.has(id) and not people[id].in:
		people[id].knocks = "no"
		_say(id, "no")


## Host only. Somebody who is here has to go. With `bar` they can't come back while the home is open.
func send_home(id: String, bar := true) -> void:
	if not hosting or not knows(id):
		return
	if bar:
		_barred[id] = true
	people[id].in = false
	people[id].knocks = "no"
	_key = _new_number()
	for other: String in people:
		if people[other].in:
			_say(other, "out", {"id": id})
			_say_in(other)


## Guest only. Whether the host has been asked about us and hasn't answered yet.
func is_expected() -> bool:
	return _expected > 0.0


func is_waiting(id: String) -> bool:
	return people.has(id) and not people[id].in and people[id].here and people[id].knocks == "waiting"


func _ask(id: String) -> void:
	_say(id, "who", {"v": VERSION, "g": Party.VERSION, "n": people[id].mine, "host": hosting, "asked": _by_invite})


func _say(id: String, what: String, with := {}) -> void:
	post.call(id, true, "@" + JSON.stringify(with.merged({"k": what})))


func _trust(id: String) -> void:
	if hosting:
		_say_pass(id, code)
		_say_in(id)
	else:
		_expected = 0.0
	if not people[id].in:
		people[id].in = true
		let_in.emit(id, people[id].name)


## Host only. Everything somebody needs who has been let in. If any of it is lost, they ask again.
func _say_in(id: String) -> void:
	_say(id, "in", {"code": code, "key": _key})


func _say_pass(id: String, secret: String, for_host := false) -> void:
	var who: Dictionary = people[id]
	if secret != "" and who.theirs != "":
		var pass_ := {"p": _proof(secret, who.mine, hosting, who.theirs, for_host), "to": who.theirs, "n": who.mine, "host": hosting}
		if radio != "" and for_host:
			pass_.r = RadioLines.call_mark(secret, radio, who.theirs)
		_say(id, "pass", pass_)


## Host only. They know the code or were asked over. Now it is for the player to say.
func _knock(id: String) -> void:
	var who: Dictionary = people[id]
	if who.knocks == "no" or _barred.has(id):
		_say(id, "no")
	elif is_full.is_valid() and is_full.call():
		who.knocks = ""  # There may be room later.
		_say(id, "full")
	else:
		_say(id, "wait")
		if who.knocks == "":
			who.knocks = "waiting"
			knocked.emit(id, who.name)


static func _new_number() -> String:
	return Crypto.new().generate_random_bytes(16).hex_encode()


## Worked out by the one who says it from their own number and the other's, in that order. It says who made it and for whom.
static func _proof(secret: String, first: String, by_host: bool, second: String, for_host: bool) -> String:
	return ("%s %s %s %s %s" % [secret, "host" if by_host else "guest", first, "host" if for_host else "guest", second]).sha256_text()


## Whether I have given this number to anybody. Theirs is always another.
func _is_mine(n: String) -> bool:
	return people.values().any(func(p: Dictionary) -> bool: return p.mine == n)


static func is_for_me(text: String) -> bool:
	return text.begins_with("@")


## Anything from somebody who hasn't been let in.
func hear(from: String, text: String) -> void:
	if not is_for_me(text):
		_from_before(from, text)
		return
	if text.length() > LONGEST:
		return
	var json := JSON.new()
	if json.parse(text.substr(1)) != OK or not json.data is Dictionary or not json.data.get("k") is String:
		return
	var m: Dictionary = json.data
	if not people.has(from):  # Their first words can arrive before Apple says they are here.
		if m.k != "who" or not _meet(from, "A friend"):
			return
		_ask(from)
	var who: Dictionary = people[from]
	if who.words < 1.0:
		return
	who.words -= 1.0
	match m.k:
		"who": _who(from, m)
		"pass":
			# A pass worked out from another number of mine is an old one, and says nothing.
			if who.in or not is_same(m.get("to"), who.mine) or not _is_number(m.get("n")) or _is_mine(m.n):
				return
			var by_host := is_same(m.get("host"), true)
			var secret := code if hosting or by_host else _key
			if secret == "" or hosting and by_host:  # A home has one host.
				return
			if not is_same(m.get("p"), _proof(secret, m.n, by_host, who.mine, hosting)):
				if hosting:
					_say(from, "no", {"code": true})
				return
			who.theirs = m.n
			if hosting:
				who.radio = m.r if _is_number(m.get("r")) else ""
				_knock(from)
				return
			who.host = by_host
			if not by_host:
				_say_pass(from, _key)  # So that they needn't ask again.
			_trust(from)
		"wait":
			if not hosting and not who.in:
				_expected = EXPECTED
		"in":
			if hosting or not _is_number(m.get("key")):
				return
			if _by_invite and not _knows_somebody() and m.get("code") is String and read_code(m.code) == m.code:
				code = m.code
				who.host = true
			if not who.host:
				return
			_key = m.key
			_trust(from)
			for id: String in people.keys():
				if people.has(id) and not people[id].in and people[id].here:
					_ask(id)
		"out":
			var id := str(m.get("id"))
			if not hosting and who.host and knows(id) and id != from:
				people[id].in = false
				sent_home.emit(id)
		"full":
			if not hosting and not _knows_somebody():
				refused.emit("full")
		"no":
			if not hosting and who.in and who.host and not m.get("code"):  # We were sent home while our line was down.
				who.in = false
				sent_home.emit(from)
			elif not hosting and not _knows_somebody():
				refused.emit("not_found" if m.get("code") is bool and m.code else "no")


## Builds from before there was a gate say hello at once. They are told that the versions differ, in their own way, and
## nothing else.
func _from_before(from: String, text: String) -> void:
	if not people.has(from) or people[from].old or text.length() > 4000:
		return
	var json := JSON.new()
	if json.parse(text) != OK or not json.data is Dictionary or not is_same(json.data.get("k"), "hello") or not json.data.get("v") is float or int(json.data.v) == Party.VERSION:
		return
	people[from].old = true
	if hosting:
		post.call(from, true, JSON.stringify({"k": "hello", "v": Party.VERSION, "host": true}))
	elif is_same(json.data.get("host"), true) and not _knows_somebody():
		refused.emit("version")


func _who(from: String, m: Dictionary) -> void:
	var who: Dictionary = people[from]
	if not m.get("v") is float or int(m.v) != VERSION:
		if not hosting and m.get("host") is bool and m.host and not _knows_somebody():
			refused.emit("version")
		return
	if not _is_number(m.get("n")) or _is_mine(m.n):
		return
	who.game = Friends.whole(m.get("g"))
	var is_back: bool = who.in and who.theirs != m.n
	who.theirs = m.n
	var is_host := is_same(m.get("host"), true)
	if hosting:
		if who.in:  # They never heard that they may come in, or have been and gone since.
			_say_pass(from, code)
			_say_in(from)
		elif is_same(m.get("asked"), true):
			_knock(from)
	elif radio != "" and is_host and who.game != Party.VERSION:  # They would take a call for a visit, or the other way round.
		refused.emit("version")
		return
	elif is_host or who.in or _key != "":
		_say_pass(from, code if is_host else _key, is_host)
	if is_back:  # They have been away and know nothing of us. What we said before our pass has passed them by.
		let_in.emit(from, who.name)


func _knows_somebody() -> bool:
	return people.values().any(func(p: Dictionary) -> bool: return p.in)


static func _is_number(n: Variant) -> bool:
	return n is String and n.length() == 32 and n.is_valid_hex_number()
