class_name Door
extends RefCounted
## The way in and out: everything the visits need from Apple, and nothing else. The rest of the game only knows that
## somebody has come, has gone or has said something. If Game Center turns out to behave otherwise, it changes here.
## Nobody is told of before the gate has let them in. See gate.gd.

## Game Center puts two people together only while both are looking, and a search ends with the first person it finds. So an
## open home keeps looking for as long as there is room, and starts again whenever something may have ended the search.
##
## There are two ways to look. Somebody opens their home or types a code, and is told how it goes. Or it goes on by itself,
## between friends who were let in long ago, and then nobody hears of anything that doesn't work: see `quietly` and meeting.gd.

const LOOK_AGAIN := 15.0  ## Guests with one code can find each other before the host. After this long they look again.
const LOOK_ON := 3.0  ## Seconds after somebody has come before an open home looks for the next.
const MEND := 5.0  ## Seconds Apple gets to mend a broken line by itself, which it only does for two people.
const EMPTY_MATCH := 20.0  ## Seconds before a match that nobody turned up in is given up.
const LOOK_LATER := 60.0  ## The longest wait after a search that failed.
const UNHEARD := 3  ## Searches that fail in a row before the host is told that nobody can find the home.
const INVITE_COMES := 40.0  ## Seconds an invite that was accepted may take to bring us to somebody.
const INVITE_GONE := 10.0  ## And how long we wait once whoever was there has gone. Without a code we can't look for them.
const SAY_BYE := 0.8  ## Seconds the last words get before the line is cut.
const SETTLE := 4.0  ## And when a present has not been answered yet.
const REST := 60.0  ## Seconds before we look by ourselves again for somebody who can't have us now.
const ASK_AGAIN := 30.0  ## Seconds between two times of asking somebody who didn't sign in, as they open pages about friends.
const CALLED_OFF := 2  ## Apple's number for a search that was cancelled.

signal ready_to_host
signal came(id: String, name: String)
signal went(id: String, for_good: bool)  ## `for_good`: the host has sent them home. Otherwise a line has gone, and may come back.
signal heard(from: String, text: String)
signal asked_over  ## An invite was accepted, in the game or from outside it.
signal trouble(what: String)
signal knocked(id: String, name: String)  ## Somebody is waiting to be let in.
signal unanswered(why: String)  ## A call from my radio isn't taken.

var apple: Node
var gate := Gate.new()
var code := ""  ## The one friends type, or "" when somebody was asked over.
var _want := ""
var _signed_in := false
var may_write := false  ## Whether Apple lets whoever is signed in write to others. Not for a child, nor where the phone's owner forbids it.
var _no_sign_in := false  ## Somebody didn't sign in when asked. They are asked again when they look for a friend, or when the phone wakes.
var _asked_again := -INF  ## When, in seconds of this phone, they were last asked because they opened a page about friends.
var _asks_again := false  ## We wait for the answer to that, and what the page said stays until it comes.
var _leave_in := -1.0
var _look_in := -1.0
var _apart := 0.0
var _open := false  ## My home is, and whoever has the code should find it.
var _searching := false  ## Apple is looking for us, as far as we know.
var _search_in := -1.0  ## Host: seconds until the next look.
var _failed := 0  ## Searches in a row that came to nothing.
var _looked := 0.0  ## Seconds this search has lasted.
var _said_unheard := false
var _wait_left := INVITE_COMES
var _me := ""
var _called_back := false  ## Guests who are still together have asked Apple to bring the host back to them.
var _inviting := false  ## Apple's own page is up.
var quiet_for := ""  ## Whom we look for by ourselves, as `quietly` was told, or "".
var _tries := 0  ## Times we have looked for them in vain.


func _init() -> void:
	gate.post = send
	gate.let_in.connect(func(id: String, name: String) -> void: came.emit(id, name))
	gate.knocked.connect(func(id: String, name: String) -> void: knocked.emit(id, name))
	gate.sent_home.connect(func(id: String) -> void: went.emit(id, true))
	gate.refused.connect(_refused)


func attach(to: Node) -> void:
	apple = to
	if apple:
		apple.happened.connect(_on_apple)


func can() -> bool:
	return apple != null


## So that an invite can be accepted at any time. Asked of players who have already used this, because it may show
## Apple's own page.
func listen() -> void:
	if can() and not _signed_in and _want == "":
		_start("")


## Somebody who didn't sign in opens a page about friends. They may have signed in since, or will now, so they needn't put
## the game away first. Not for every page they turn, because Apple may show its own.
func ask_again() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if not can() or not _no_sign_in or _want != "" or _asks_again or now - _asked_again < ASK_AGAIN:
		return
	_asked_again = now
	_no_sign_in = false
	_asks_again = true
	_start(_quiet_want())


func open_home() -> void:
	stop_quietly()
	code = Gate.new_code()
	gate.begin(true, code)
	_start("host")


func visit(their_code: String) -> void:
	stop_quietly()
	code = their_code
	gate.begin(false, code)
	_start("visit")


## Looks for friends who know this secret, for as long as it takes and without a word. `host` is whether it is my home we
## would meet in.
func quietly(host: bool, secret: String) -> void:
	stop_quietly()
	code = secret
	quiet_for = who_for(host, secret)
	_tries = 0
	gate.begin(host, secret)
	if _signed_in or not _no_sign_in:  # Apple's page to sign in comes up once, and not each time somebody goes out or home.
		_start("host" if host else "visit")


## The same for a call to one friend, which shows them that it is one.
func call_quietly(secret: String, my_code: String) -> void:
	quietly(false, secret)
	gate.radio = my_code


static func who_for(host: bool, secret: String) -> String:
	return ("host " if host else "guest ") + secret


func stop_quietly() -> void:
	if quiet_for == "":
		return
	quiet_for = ""
	_want = ""
	_look_in = -1.0
	_stop_searching()
	apple.ask("leave")
	gate.left()


func _quiet_want() -> String:
	return "" if quiet_for == "" else ("host" if quiet_for.begins_with("host") else "visit")


## Whether Apple has said who plays here, and so whether they may write.
func may_know() -> bool:
	return _signed_in


## Somebody opens a line to write in, or turns writing on.
func about_to_write() -> void:
	if can():
		apple.ask("may_write")


## Whether the last words of a visit are still on their way.
func is_leaving() -> bool:
	return _leave_in >= 0.0


func _start(what: String) -> void:
	_cut()
	_want = what
	if _signed_in:
		_go_on()
	elif not can() or not apple.ask("start"):
		_want = ""
		if what != "":
			_complain("no_apple")


func _complain(what: String) -> void:
	if quiet_for == "":
		trouble.emit(what)


func _go_on() -> void:
	var what := _want
	_want = ""
	match what:
		"host":
			if quiet_for == "":
				ready_to_host.emit()
			_open = true
			_failed = 0
			_said_unheard = false
			_look()
		"visit": _look()


func _look() -> void:
	if quiet_for != "" and not _signed_in:
		return
	_searching = true
	_search_in = -1.0
	_looked = 0.0
	apple.ask("code", {"group": Gate.group_of(code), "room": code, "max": Party.MOST})


## Apple does one thing at a time: the search rests while its page is up.
func invite() -> void:
	if _searching:
		apple.ask("stop_looking")
	_searching = false
	_search_in = -1.0
	_inviting = true
	apple.ask("invite", {"max": Party.MOST})


## Opens the share sheet with the code. Whoever types it can knock.
func share() -> void:
	page_gone()
	if _open and not _searching and (_search_in < 0.0 or _failed > 0):  # Otherwise somebody may just be coming, and we look soon.
		_look_on()
	apple.ask("share", {"text": Friends.say("share", {"code": code_text()})})


## The player has touched the game, so Apple's page isn't up, though it may have gone without a word.
func page_gone() -> void:
	if _inviting:
		_inviting = false
		_search_in = 1.0


## Host only. Whether Apple keeps failing us, so that nobody can find the home.
func is_unheard() -> bool:
	return _open and _failed >= UNHEARD


## Why friends who are playing now can't meet me by themselves, as a line of data/friends.json, or "".
func why_apart() -> String:
	if quiet_for == "" or _want != "" and not _asks_again:
		return ""
	if not _signed_in:
		return "no_apple"
	return "no_meeting" if _failed >= UNHEARD else ""


func code_text() -> String:
	return Gate.written(code)


func send(to: String, sure: bool, text: String) -> void:
	apple.ask("send", {"to": to, "sure": sure, "text": text})


## `wait` is longer when somebody may still have something to answer.
func leave(wait := SAY_BYE) -> void:
	quiet_for = ""
	_want = ""
	_look_in = -1.0
	_leave_in = wait
	_stop_searching()


func _stop_searching() -> void:
	_open = false
	_searching = false
	_search_in = -1.0
	_inviting = false


## The phone was put away for a while. Whatever Apple was looking for may have been dropped without a word.
func woke() -> void:
	if _inviting or _want != "":
		return
	_no_sign_in = false
	if quiet_for != "" and not _signed_in:  # They may have been in the phone's own Settings to sign in.
		_start(_quiet_want())
		return
	_searching = false
	if _open:
		_search_in = LOOK_ON
	else:
		_apart = LOOK_AGAIN - LOOK_ON


## Host only. For the first friend, for the next one, or for one whose line has gone.
func _look_on() -> void:
	if _friends_here().size() >= Party.MOST - 1:  # Not whoever has just dropped out: they are who we look for.
		_search_in = LOOK_LATER
		return
	if gate.is_alone():  # A match with nobody left in it can't be joined.
		apple.ask("leave")
		gate.left()
	_look()


func _cut() -> void:
	if _leave_in >= 0.0:
		_leave_in = -1.0
		apple.ask("leave")
		gate.left()


## Another home had the same number at Apple. We leave its place free and look again for ours.
func _refused(why: String) -> void:
	if why == "not_found" and code != "":
		_look_later()
	elif gate.radio != "":
		unanswered.emit(why)
	elif quiet_for != "":
		_look_later()
		_look_in = REST
	else:
		trouble.emit(why)


func _friends_here() -> Array:
	return gate.people.keys().filter(func(id: String) -> bool: return gate.knows(id) and gate.people[id].here)


## Guests whose host has gone stay in one match, and one of them looks for the host. If each went off to look alone, they
## would mostly find each other. When that brings nobody they do go, as they do when they have never met the host.
func _call_back() -> void:
	var here := _friends_here()
	if here.is_empty() or _called_back:
		_look_later()
		return
	_called_back = true
	_apart = 0.0
	if here.all(func(id: String) -> bool: return _me < id):
		_look()


func _look_later() -> void:
	_called_back = false
	_apart = 0.0
	_searching = false
	_look_in = randf_range(1.0, 4.0)  # Not all at the same moment.
	_tries += 1
	apple.ask("leave")
	gate.left()


## `lost` is whether a guest is without a host: not found yet, or out of reach.
func step(dt: float, lost: bool) -> void:
	gate.step(dt)
	if _leave_in >= 0.0:
		_leave_in -= dt
		if _leave_in < 0.0:
			apple.ask("leave")
			gate.left()
	_looked += dt
	if _open and _search_in >= 0.0 and not _inviting:
		_search_in -= dt
		if _search_in < 0.0:
			_look_on()
	if lost and code == "":  # Asked over, and told the code on being let in.
		code = gate.code
	if lost and code == "" and _want == "" and gate.is_alone():
		_wait_left -= dt
		if _wait_left < 0.0:
			_wait_left = INVITE_COMES
			trouble.emit("not_found")
	var idle := _want == "" and _look_in < 0.0 and not (gate.is_alone() and _searching)
	_apart = _apart + dt if lost and code != "" and idle and not gate.is_expected() else 0.0
	if _apart > (LOOK_AGAIN if quiet_for == "" else minf(LOOK_AGAIN * (1 + _tries), REST)):  # By ourselves it may take hours.
		_call_back()
	if _look_in >= 0.0:
		_look_in -= dt
		if _look_in < 0.0:
			_look()


func _on_apple(e: Dictionary) -> void:
	match e.get("e"):
		"signed_in":
			_asks_again = false
			var is_new := not _signed_in
			may_write = Friends.yes(e.get("personal"))
			_signed_in = bool(e.get("allowed", true))  # Where the phone's owner forbids it, we ask again next time.
			if is_new and _signed_in and _want == "" and quiet_for != "":  # Later than we waited for it.
				_want = _quiet_want()
			_me = str(e.get("id", ""))
			if _signed_in or _want == "":
				_go_on()
			else:
				_want = ""
				_complain("no_apple")
		"sign_in_failed":
			_asks_again = false
			_no_sign_in = not Friends.yes(e.get("later"))  # Our own server may not know them yet. That is no answer of theirs, so we ask when we next look.
			if _want != "":
				_want = ""
				_complain("no_apple")
		"accepted":
			quiet_for = ""
			code = ""
			_wait_left = INVITE_COMES
			_stop_searching()
			gate.begin(false, "")
			asked_over.emit()
			_look_in = -1.0
			_leave_in = -1.0  # Apple lets go of the old match when the new one begins. To leave now would be to leave that.
		"match":  # Somebody should be there in a moment.
			_searching = false
			_inviting = false
			_failed = 0
			if _open:
				_search_in = EMPTY_MATCH
		"joined":
			_searching = false
			_failed = 0
			if gate.people.has(str(e.id)) and gate.people[str(e.id)].host:
				_called_back = false
				_tries = 0
			if _open:
				_search_in = LOOK_ON
			gate.met(str(e.id), str(e.name))
		"left":
			var id := str(e.id)
			var known := gate.knows(id)
			var was_host: bool = gate.people.has(id) and gate.people[id].host
			gate.gone(id)
			if _open and (not _searching or gate.is_alone()):  # Looking on behalf of an empty match finds nobody.
				_search_in = MEND
			elif not _open and (was_host or gate.is_alone()):
				_apart = LOOK_AGAIN - MEND
				_wait_left = INVITE_GONE
			if known:
				went.emit(id, false)
		"closed" when _inviting:
			_inviting = false
			_search_in = 1.0
		"heard":
			if gate.is_for_me(str(e.text)) or not gate.knows(str(e.from)) and str(e.from) not in gate.before:
				gate.hear(str(e.from), str(e.text))
			else:
				heard.emit(str(e.from), str(e.text))
		"looking_failed" when e.get("domain", "") == "GKErrorDomain" and int(e.get("code", 0)) == CALLED_OFF:
			_searching = false  # Not by us, or we wouldn't hear of it. A guest looks again in step().
			if _open and _search_in < 0.0:
				_search_in = MEND
		"looking_failed":
			_searching = false
			_inviting = false
			if _open:
				_failed = _failed + 1 if _looked < LOOK_LATER else 1  # One that lasted has only found nobody.
				_search_in = minf(MEND * _failed, LOOK_LATER)
				if quiet_for == "" and is_unheard() and not _said_unheard and _friends_here().is_empty():
					_said_unheard = true
					trouble.emit("unheard")
			elif quiet_for != "":
				_failed += 1
				_look_in = minf(MEND * _failed, REST)
			else:
				trouble.emit("not_found")
		"failed":  # Something couldn't be sent, or the match broke. Whoever matters is asked again, and `left` says who has gone.
			if _open and gate.is_alone() and not _searching and _search_in < 0.0:
				_search_in = MEND
