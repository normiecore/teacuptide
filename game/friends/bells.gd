class_name Bells
extends Node
## Notifications about friends, while the game is closed: somebody has come over, left a gift, written in the guest book or
## said yes to an invitation, or has called or left a line on the radio (one kind for both).
##
## Whoever does one of these at a friend's rings a bell there: a small record under a code that both can work out from the
## key to that home, with no name in it. Whoever lives there has asked to be told when a bell with one of their codes rings,
## and in which words. When somebody is let go the key changes and with it every code, so they can't ring any more. Off until
## the player turns it on, and asked about once, with the first invitation.
##
## Our own server tells phones whose player has said Okay to that (state.friends.pushes). An iPhone rings there and in iCloud,
## and builds from before 31 December 2026 hear only iCloud. So that nobody hears of one thing twice, each friend is listened
## for in one place: at our server if their notes come there too (`at_ours`), otherwise in iCloud, which tells everybody else
## of everything. A yes to an invitation is listened for only at our server, because nobody knows yet who it will be.
##
## All of that waits for `shellbound/server_notifications` in project.godot. While it is off iCloud tells everybody of everything,
## nobody is asked anything about our server, and a bell has rung once iCloud has it. Our server only keeps a copy of what rang.
## Switch it on only when https://friends.teacuptide.com/v1/about says "tells": true, and the public privacy page with it.
##
## Which are on is in state.options.bells as {kind: true}. What I have rung is with each friend: `bells` {kind: record},
## `rung` the last gift, `rung_page` the last page, `rang_utc` when I last came, `says_yes` while a yes still has to go.

const KINDS := ["visit", "gift", "page", "yes", "radio"]
const SIGNS := {"visit": "home", "gift": "gift", "page": "text", "yes": "friends", "radio": "radio"}
const VISIT_EVERY := 3.0 * 3600.0  ## Somebody who goes over again within this time isn't announced again.
const SOON := 10.0  ## Seconds before a try that failed is made again while the page is open. Twice as long after each, up to LATER.
const LATER := 120.0  ## And while it isn't.
const MOST := Visits.PLACES  ## Friends whose bells are listened for: all of them. Each needs up to four.

var game: Node
var apple: Node
var letters: Letters
var may := false  ## The iPhone lets the game show them.
var asked := false  ## And has put the question.
var trouble := false  ## What was last asked for wasn't taken, and somebody can't be heard of because of it.
var _why := ""  ## What the page says about that.
var _owes := false  ## Something wasn't taken, whether or not it matters to anybody.
var _again := 0.0  ## Seconds to the next try, while there is trouble.
var _wait := SOON
var _can := false
var _heard := false  ## Whether the iPhone has said anything about it yet.
var _set := -1  ## What was last asked for, as a hash.
var _set_ours := -1  ## And the half of it that is our server's.
var _half := -1  ## The same, while it is on its way. What is wanted may change before the answer comes.
var _code := ""  ## What Apple calls this phone.
var _tries := {}  ## Bell to the number it was first rung with, while it hasn't gone everywhere. The same number rings nowhere twice.
var _sending := 0
var _touched := ""  ## The kind of notification that the player has touched, until the game is free to go there.
var _page: Control
var _then := Callable()  ## What waits for the player's answer to the iPhone's own question.


func _init(main: Node, carries: Letters) -> void:
	game = main
	letters = carries


func attach(to: Node) -> void:
	apple = to
	if apple:
		apple.happened.connect(_on_apple)
		_can = apple.ask("bells_look")


# --- What I do at a friend's ---------------------------------------------------------------------------------------------


## What both can work out and nobody else: whoever lives there, and I who have the key. `who` is my code, or "" for a yes,
## because they don't know yet who I am.
static func code_of(key: String, kind: String, who := "") -> String:
	return " ".join(["bell", kind, key, who]).sha256_text().left(40)


## Each has one record for each kind, so that there are never more, and ringing again takes the place of the last time.
static func record_of(key: String, kind: String, who: String) -> String:
	return "bell-" + " ".join(["mine", kind, key, who]).sha256_text().left(40)


## I have gone over while they may be out.
func came(pal: Dictionary) -> void:
	var now: float = game.clock.now()
	if absf(now - float(pal.get("rang_utc", -INF))) < VISIT_EVERY or pal.has("says_yes"):  # A yes says it already.
		return
	if await _ring(pal, "visit"):
		pal.rang_utc = now
		game.sim.dirty = true


## Rings for whatever is surely at a friend's door and hasn't been rung for. A gift isn't told of before it is there.
func ring_waiting() -> void:
	for pal: Dictionary in Visits.friends(game.sim).duplicate():
		if letters.silent or not Visits.knows(game.sim, pal) or int(pal.sent) != int(pal.n):
			continue
		if pal.has("says_yes") and await _ring(pal, "yes"):
			pal.erase("says_yes")
			pal.rang_utc = game.clock.now()
		for act: Dictionary in pal.acts.duplicate():
			if act.do == "gift" and int(act.n) > int(pal.get("rung", 0)) and await _ring(pal, "gift"):
				pal.rung = int(act.n)
			elif act.do == "page" and str(act.get("s", "")) + str(act.get("l", "")) != "" and int(act.k) != int(pal.get("rung_page", 0)) and await _ring(pal, "page"):
				pal.rung_page = int(act.k)
		var left: int = (pal.get("lines", []) + GivenCards.waiting(pal)).reduce(func(most: int, l: Dictionary) -> int: return maxi(most, int(l.n)), 0)
		if left > int(pal.get("rung_line", 0)):
			await aired(pal)
			pal.rung_line = left


## I call a friend, or have left them a line. A call and what is left after it are told of once.
func aired(pal: Dictionary) -> void:
	var now: float = game.clock.now()
	if absf(now - float(pal.get("aired_utc", -INF))) >= RadioLines.RING_EVERY and await _ring(pal, "radio"):
		pal.aired_utc = now
		game.sim.dirty = true


## Whether it went.
func _ring(pal: Dictionary, kind: String) -> bool:
	var sim: Sim = game.sim
	var d := Visits.of(sim)
	var key: String = pal.get("key", "")
	if key == "" or d.code == "":
		return false
	var id := record_of(key, kind, d.code)
	var mine: Dictionary = pal.get_or_add("bells", {})
	if mine.get(kind, id) != id:
		Visits.forget(sim, [mine[kind]])
	mine[kind] = id
	d.gone.erase(id)
	sim.dirty = true
	var now := int(game.clock.now())
	if absi(now - int(_tries.get(id, now))) >= VISIT_EVERY:
		_tries.erase(id)
	var got := await letters.ring(id, code_of(key, kind, "" if kind == "yes" else d.code), _tries.get_or_add(id, now))
	if got.has("done"):
		_tries.erase(id)
	if game.sim != sim or pal.get("bells", {}).get(kind) != id:  # Visits were stopped, or they were let go, while it was on its way.
		Visits.forget(game.sim, [id])
		return false
	return got.has("done")


# --- What I want to hear of -----------------------------------------------------------------------------------------------


func can() -> bool:
	return _can and Visits.on()


func is_on(kind: String) -> bool:
	return bool(_chosen().get(kind, false))


func _chosen() -> Dictionary:
	var all: Variant = game.option("bells", {})
	return all if all is Dictionary else {}


func _choose(kind: String, wants: bool) -> void:
	var all := _chosen().duplicate()
	all[kind] = wants
	game._keep_option("bells", all)


## Whether our server could tell this phone, once the player has said yes to it.
func _may_be_ours() -> bool:
	return OurLink.tells() and Friends.is_served(game.sim)


## Whether our server tells this phone.
func by_ours() -> bool:
	return _may_be_ours() and is_same(game.sim.state.friends.get("pushes"), true)


## [{id, to, kind, text}], all that this player should be told of by our server, or by iCloud.
func wanted(at_ours := false) -> Array:
	var sim: Sim = game.sim
	var out := []
	if not can() or Visits.of(sim).code == "" or Visits.of(sim).key == "":
		return out
	var key: String = Visits.of(sim).key
	var add := func(kind: String, who: String, name: String) -> void:
		var one := {"to": code_of(key, kind, who), "kind": kind, "text": Sayings.capital(Friends.say("bell_" + kind, {"name": name}))}
		one.id = "bell-" + (one.to + one.text).sha256_text().left(40)  # Somebody with a new name gets new words.
		out.append(one)
	if is_on("yes") and Visits.is_inviting(sim) and by_ours() == at_ours:
		add.call("yes", "", "")
	var last := func(p: Dictionary) -> float: return maxf(float(p.since_utc), float(p.visited_utc) if p.get("visited_utc") != null else 0.0)
	var friends := Visits.friends(sim).duplicate()
	friends.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return last.call(a) > last.call(b))
	for pal: Dictionary in friends.slice(0, MOST):
		if (by_ours() and Friends.yes(pal.get("at_ours"))) != at_ours:
			continue
		for kind: String in ["visit", "gift", "page", "radio"]:
			if is_on(kind) and (kind != "radio" or RadioLines.hears(sim, pal)):
				add.call(kind, pal.code, Visits.called(sim, pal))
	return out


## Somebody who has never turned any on has nothing anywhere to change.
func tell() -> void:
	if not can() or _chosen().is_empty() or _sending != 0 or by_ours() and _code == "":
		return
	var says := hash([_ids(wanted(true)), _ids(wanted()), _code if by_ours() else ""])
	if says == _set:
		return
	_sending = says
	_half = hash([_ids(wanted(true)), _code])
	if not by_ours() or _half == _set_ours:
		_tell_apple()
	elif not apple.ask("bells_here", {"phone": "apple", "code": _code, "all": wanted(true).map(_for_ours)}):
		_sending = 0


## Only once our server has taken its half, so that nobody goes unheard in between.
func _tell_apple() -> void:
	if not apple.ask("bells_set", {"all": wanted()}):
		_sending = 0


func _ids(all: Array) -> Array:
	var ids := all.map(func(one: Dictionary) -> String: return one.id)
	ids.sort()
	return ids


func _for_ours(one: Dictionary) -> Dictionary:
	return {"to": one.to, "kind": one.kind, "text": one.text}


## What wasn't taken is sent again without waiting for the next round.
func try_again(dt: float) -> void:
	_again -= dt
	if _owes and _again <= 0.0 and _sending == 0:
		_again = LATER
		tell()


## `why` is what to say on the page, or "" when all went well. `matters` is false when nobody goes unheard because of it.
func _taken(why: String, matters := true) -> void:
	var before := [trouble, _why]
	_owes = why != ""
	trouble = _owes and matters
	_why = why if trouble else ""
	if _owes:
		_again = _wait if _is_showing() else LATER
		_wait = minf(_wait * 2.0, LATER)
		_set = -1  # Some of it may have been taken, so going back to how it was has to be sent too.
	else:
		_set = _sending
		_wait = SOON
	_sending = 0
	if before != [trouble, _why]:
		_show_again()
	if not _owes:
		tell()  # It may have changed while this was on its way.


func woke() -> void:
	_sending = 0  # Whatever was on its way when the phone was put away may never be answered.
	if _can:
		apple.ask("bells_look")


func _on_apple(event: Dictionary) -> void:
	match event.get("e"):
		"bells_may":
			_heard = true
			may = Friends.yes(event.get("may"))
			asked = Friends.yes(event.get("asked"))
			_show_again()
			if _then.is_valid() and asked:
				var next := _then
				_then = Callable()
				next.call()
		"bells_set":
			var code := int(event.get("code", 0))
			if Friends.yes(event.get("ok")):
				_taken("")
			else:
				print("Notifications: iCloud said no, ", code, " ", event.get("why", ""))
				var why := "bells_signed_out" if code == Letters.SIGNED_OUT else "bells_later"
				_taken("bells_older" if by_ours() else why, not by_ours() or not wanted().is_empty())
		"bells_here":
			if _sending == 0:
				return
			if Friends.yes(event.get("ok")):
				_set_ours = _half
				_tell_apple()
			else:
				_set_ours = -1
				print("Notifications: our server said no, ", event.get("why", ""))
				_taken("bells_ours_later")
		"bells_code":
			var code: String = event.get("code", "")
			if code == "" and _code == "" and by_ours():
				print("Notifications: Apple gave no code, ", event.get("why", ""))
				_taken("bells_no_code")
			elif code != "":
				_code = code
				tell()
		"bell_touched":
			_touched = str(event.get("kind", ""))


# --- Asking, and the page -------------------------------------------------------------------------------------------------


## Once, with the first invitation. `then` goes on with whatever the player was doing.
func ask_first(then: Callable) -> void:
	if not can() or not _heard or not _chosen().is_empty() or asked and not may:
		then.call()
		return
	var no := func() -> void:
		_choose("visit", false)  # So that it isn't asked again.
		game.hud.close()
		then.call()
	var ours := _may_be_ours()
	game.hud.open_note(Friends.say("bells_ask", {"ours": "\n\n" + Friends.say("bells_ours") if ours else ""}), [["Yes, tell me", func() -> void:
		game.hud.close()
		if ours:
			game.sim.state.friends.pushes = true
		for kind: String in KINDS:
			_choose(kind, true)
		_let_me(then)
		tell()], ["Not now", no]])


## Somebody whom iCloud tells already. Nothing of this goes to our server before they have said yes to it, also not for those
## who said yes to visits through it.
func is_to_be_asked() -> bool:
	return can() and _heard and may and _may_be_ours() and not game.sim.state.friends.has("pushes") and KINDS.any(is_on)


func ask_move(then: Callable) -> void:
	game.hud.open_note(Friends.say("bells_move"), [["Okay", func() -> void:
		_answer_move(true)
		then.call()], ["Not now", func() -> void:
		_answer_move(false)
		then.call()]])


func _answer_move(yes: bool) -> void:
	game.sim.state.friends.pushes = yes
	game.sim.dirty = true
	tell()
	game.save()


## Somebody who hears of other things has just turned the radio on.
func ask_radio(then: Callable) -> void:
	if can() and _heard and _chosen().is_empty() and not (asked and not may):
		ask_first(then)
		return
	if not can() or not may or _chosen().has("radio") or not KINDS.any(is_on):
		then.call()
		return
	game.hud.open_note(Friends.say("bells_ask_radio"), [["Yes, tell me", func() -> void:
		game.hud.close()
		_choose("radio", true)
		then.call()
		tell()], ["Not now", func() -> void:
		game.hud.close()
		_choose("radio", false)
		then.call()]])


## The iPhone's own question comes first if it hasn't been put yet, and nothing else opens over it.
func _let_me(then := Callable()) -> void:
	if may or asked:
		if then.is_valid():
			then.call()
		return
	_then = then
	apple.ask("bells_ask")


func open_page() -> void:
	var hud: Hud = game.hud
	if is_to_be_asked():
		ask_move(open_page)
		return
	var any := KINDS.any(is_on)
	var note := ""
	if any and asked and not may:
		note = Friends.say("bells_shut")
	elif any and trouble:
		note = Friends.say(_why)
	if _owes and not _is_showing():  # Whoever has just come to look shouldn't have to wait.
		_wait = SOON
		_again = 0.0
	var kinds := KINDS.filter(func(k: String) -> bool: return k != "radio" or game.together.radio.has_one() or RadioLines.is_on(game.sim))
	var rows := kinds.map(func(kind: String) -> Array:
		return [SIGNS[kind], Friends.say("bells_" + kind), "on" if is_on(kind) else "off", is_on(kind), _switch.bind(kind)])
	var under := [[["Back", game.together.neighbours._open_more], ["Close", hud.close]]]
	if any and asked and not may:
		under.push_front([["Open iPhone Settings", func() -> void: OS.shell_open("app-settings:")]])
	if any and not (asked and not may) and _may_be_ours() and not by_ours():
		under.push_front([["Use our server", ask_move.bind(open_page)]])
	hud.open_rows("Notifications", note, rows, under)
	_page = hud._sheet


func _switch(kind: String) -> void:
	if not is_on(kind) and _may_be_ours() and not game.sim.state.friends.has("pushes"):
		game.hud.open_note(Friends.say("bells_ours"), [["Okay", func() -> void:
			game.sim.state.friends.pushes = true
			_switch(kind)], ["Not now", open_page]])
		return
	_choose(kind, not is_on(kind))
	if is_on(kind):
		_let_me()
	tell()
	game.save()
	open_page()


func _is_showing() -> bool:
	return is_instance_valid(_page) and _page == game.hud._sheet


func _show_again() -> void:
	if _is_showing():
		open_page()


# --- A touch on one -------------------------------------------------------------------------------------------------------


## The player wants to be at home, where whoever it is about is or has been. It waits for a story, a walk or a visit to end.
func step() -> void:
	if _touched == "" or not game.together.neighbours.is_free():
		return
	var what := _touched
	_touched = ""
	game.together.neighbours.look_soon()
	if what == "radio":
		game.together.radio.pages.open()
		return
	if game.mode == game.Mode.SHORE:
		game.hud.close()
		game.ashore.walk_home()
