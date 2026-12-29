class_name Bells
extends Node
## Notifications about friends, while the game is closed: somebody has come over, left a gift, written in the guest book or
## said yes to an invitation, or has called or left a line on the radio (one kind for both). Apple's iCloud sends them, so nothing of ours runs anywhere.
##
## Whoever does one of these at a friend's rings a bell there: a small record under a code that both can work out from the
## key to that home, with no name in it. Whoever lives there has asked iCloud to tell their phone when a bell with one of
## their codes rings, and in which words. When somebody is let go the key changes and with it every code, so they can't
## ring any more. Off until the player turns it on, and asked about once, with the first invitation.
##
## Which are on is in state.options.bells as {kind: true}. What I have rung is with each friend: `bells` {kind: record},
## `rung` the last gift, `rung_page` the last page, `rang_utc` when I last came, `says_yes` while a yes still has to go.

const KINDS := ["visit", "gift", "page", "yes", "radio"]
const SIGNS := {"visit": "home", "gift": "gift", "page": "text", "yes": "friends", "radio": "radio"}
const VISIT_EVERY := 3.0 * 3600.0  ## Somebody who goes over again within this time isn't announced again.
const MOST := Visits.PLACES  ## Friends whose bells are listened for: all of them. Each needs up to four.

var game: Node
var apple: Node
var letters: Letters
var may := false  ## The iPhone lets the game show them.
var asked := false  ## And has put the question.
var trouble := false  ## iCloud didn't take what was last asked of it.
var _can := false
var _heard := false  ## Whether the iPhone has said anything about it yet.
var _set := -1  ## What iCloud was last asked to tell of, as a hash.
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
	var got := await letters.ring(id, code_of(key, kind, "" if kind == "yes" else d.code), int(game.clock.now()))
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


## [{id, to, kind, text}], all that iCloud should tell this player of.
func wanted() -> Array:
	var sim: Sim = game.sim
	var out := []
	if not can() or Visits.of(sim).code == "" or Visits.of(sim).key == "":
		return out
	var key: String = Visits.of(sim).key
	var add := func(kind: String, who: String, name: String) -> void:
		var one := {"to": code_of(key, kind, who), "kind": kind, "text": Sayings.capital(Friends.say("bell_" + kind, {"name": name}))}
		one.id = "bell-" + (one.to + one.text).sha256_text().left(40)  # Somebody with a new name gets new words.
		out.append(one)
	if is_on("yes") and Visits.is_inviting(sim):
		add.call("yes", "", "")
	var last := func(p: Dictionary) -> float: return maxf(float(p.since_utc), float(p.visited_utc) if p.get("visited_utc") != null else 0.0)
	var friends := Visits.friends(sim).duplicate()
	friends.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return last.call(a) > last.call(b))
	for pal: Dictionary in friends.slice(0, MOST):
		for kind: String in ["visit", "gift", "page", "radio"]:
			if is_on(kind) and (kind != "radio" or RadioLines.hears(sim, pal)):
				add.call(kind, pal.code, Visits.called(sim, pal))
	return out


## Somebody who has never turned any on has nothing in iCloud to change.
func tell_apple() -> void:
	if not can() or _chosen().is_empty() or _sending != 0:
		return
	var all := wanted()
	var ids := all.map(func(one: Dictionary) -> String: return one.id)
	ids.sort()
	var says := hash(ids)
	if says == _set:
		return
	_sending = says
	if not apple.ask("bells_set", {"all": all}):
		_sending = 0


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
			trouble = not Friends.yes(event.get("ok"))
			if trouble:
				print("Notifications: iCloud said no, ", event.get("code"), " ", event.get("why", ""))
			else:
				_set = _sending
			_sending = 0
			_show_again()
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
	game.hud.open_note(Friends.say("bells_ask"), [["Yes, tell me", func() -> void:
		game.hud.close()
		for kind: String in KINDS:
			_choose(kind, true)
		_let_me(then)
		tell_apple()], ["Not now", no]])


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
		tell_apple()], ["Not now", func() -> void:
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
	var any := KINDS.any(is_on)
	var note := ""
	if any and asked and not may:
		note = Friends.say("bells_shut")
	elif any and trouble:
		note = Friends.say("bells_later")
	var kinds := KINDS.filter(func(k: String) -> bool: return k != "radio" or game.together.radio.has_one() or RadioLines.is_on(game.sim))
	var rows := kinds.map(func(kind: String) -> Array:
		return [SIGNS[kind], Friends.say("bells_" + kind), "on" if is_on(kind) else "off", is_on(kind), _switch.bind(kind)])
	var under := [[["Back", game.together.neighbours._open_more], ["Close", hud.close]]]
	if any and asked and not may:
		under.push_front([["Open iPhone Settings", func() -> void: OS.shell_open("app-settings:")]])
	hud.open_rows("Notifications", note, rows, under)
	_page = hud._sheet


func _switch(kind: String) -> void:
	_choose(kind, not is_on(kind))
	if is_on(kind):
		_let_me()
	tell_apple()
	game.save()
	open_page()


func _show_again() -> void:
	if is_instance_valid(_page) and _page == game.hud._sheet:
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
