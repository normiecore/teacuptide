class_name Apple
extends Node
## Game Center and iCloud, or a polite nothing where there are none (the browser, Linux, tests).
## What can be asked and what can happen is listed at the top of native/apple_link/apple.m.
##
## An Android phone answers in the same words, as far as it can (`AndroidLink`). Where `shellbound/friends_server` in
## project.godot holds the address of our own server, that carries what goes between friends, in the same words again
## (our_link.gd), and Game Center and iCloud do the rest. With "" there, nothing here is different.
##
## An iPhone that uses our server keeps its notes in iCloud as well, so that friends with an older build still find them and
## are found. What was left in either place is read, and a note counts as kept only when it lies in both. A `visited` that both
## places answered says with `ours` whether whoever keeps that note keeps it at our server, and so rings there as well.

signal happened(event: Dictionary)

## What is always a yes or a no. The iPhone may write it as 1 or 0, and 1 == true is a mistake that closes the finished app.
const YES_OR_NO := ["ok", "found", "done", "chosen", "allowed", "personal", "saving", "charging", "other_sound", "less_motion", "may", "asked"]

## With our own server, Game Center only says whether somebody may play and write. An invite to its own kind of visit leads nowhere.
const FROM_GAME_CENTER := ["accepted", "closed", "match", "joined", "left", "heard", "looking_failed", "failed"]

## Notes that an iPhone keeps in both places, and what a "yes" to each is called.
const IN_BOTH := {"publish": "published", "visit": "visited", "unpublish": "unpublished", "ring": "published"}

const SAME_TIME := 3600.0  ## Seconds by which the two may differ and still come from one save.

var ours: OurLink  ## Null while the switch is off.
var _link: Object
var _is_apple := false
var _both := {}  ## "publish home-CODE" to {ours, apple}: what each of the two has said so far.
var _rung := {}  ## Bell to {n, ours, apple}: where a bell has rung while the other place still has to take it, so that it rings nowhere twice.


func _init() -> void:
	if OS.get_name() == "iOS" and ClassDB.class_exists("AppleLink"):
		_link = ClassDB.instantiate("AppleLink")
		_is_apple = true
	elif Engine.has_singleton("AndroidLink"):
		_link = Engine.get_singleton("AndroidLink")
	if _link:
		OurLink.on_phone = true
	var address: String = ProjectSettings.get_setting("shellbound/friends_server", "")  # In steps on purpose, as below.
	if OurLink.is_on():
		ours = OurLink.new(address)
		ours.who = func() -> Dictionary: return _who() if _is_served() else {}
		ours.happened.connect(_hear_ours)
		add_child(ours)


func _sim() -> Sim:
	var game: Variant = get_parent().get("game") if get_parent() else null
	return game.get("sim") as Sim if game is Object else null


func _is_served() -> bool:
	var sim := _sim()
	return sim != null and Friends.is_served(sim)


## Whose home is open here, for our own server.
func _who() -> Dictionary:
	var sim := _sim()
	if sim == null or not sim.state.has("friends"):
		return {}
	PlayerId.ensure(sim)
	return {"key": sim.state[PlayerId.PART].key, "name": Friends.outside(sim)}


## Ask one of these, never a static function here. In the exported iPhone app (Godot 4.8), a static one-liner that
## read OS.get_name() was false when another script called it by class name and true any other way, so for a day no
## iPhone had iCloud or Game Center. scripts/try-in-simulator.sh now runs the finished app to check.
func works() -> bool:
	return _link != null or ours != null


## False when this build or this device cannot do it.
func ask(what: String, with := {}) -> bool:
	if ours and what == "invite":
		return false
	if ours and _is_apple:
		if IN_BOTH.has(what) and not _is_served():  # As before there was a server, until they have been told of it.
			return _link.call("ask", what, JSON.stringify(with))
		if what == "ring" and not OurLink.tells():  # Apple tells the friend. Ours only keeps it, and what it says to that doesn't count.
			ours.ask(what, with)
			return _link.call("ask", what, JSON.stringify(with))
		if IN_BOTH.has(what):
			return _ask_both(what, with)
		if what == "leave":
			_stay(false)
	if ours and what in OurLink.DOES and not (_is_apple and what == "start"):
		return ours.ask(what, with)
	return _link != null and _link.call("ask", what, JSON.stringify(with))


## The place by a friend's door where this phone starts to look for an empty one. A phone that isn't an iPhone can't see what
## lies in iCloud, so it starts further on, where no iPhone has left anything.
func first_place() -> int:
	return Visits.SLOTS / 2 if ours and not _is_apple else 0


func _ask_both(what: String, with: Dictionary) -> bool:
	var key := what + " " + str(with.get("id", ""))
	_both.erase(key)
	var has: Dictionary = _rung.get(with.id, {}) if what == "ring" and _rung.get(with.id, {}).get("n") == with.get("n") else {}
	if has.has("ours"):
		_both[key] = {"ours": has.ours}
		return _link.call("ask", what, JSON.stringify(with))
	if has.has("apple"):
		_both[key] = {"apple": has.apple}
	elif _link.call("ask", what, JSON.stringify(with)):
		_both[key] = {}
	if what == "ring":
		_rung[with.id] = {"n": with.get("n")}.merged(has)
	return ours.ask(what, with)


## Whether this is half of an answer. Once both halves are there, one answer goes on.
func _is_half(event: Dictionary, from: String) -> bool:
	var what: Variant = event.get("about") if event.get("e") == "cloud_failed" else IN_BOTH.find_key(event.get("e"))
	if what == "publish" and str(event.get("id", "")).begins_with("bell-"):
		what = "ring"
	var key := "%s %s" % [what, event.get("id", "")]
	if not _both.has(key):
		return false
	_both[key][from] = event
	if what == "ring" and event.e == IN_BOTH.ring and _rung.has(event.id):
		_rung[event.id][from] = event
	if _both[key].size() == 2:
		var said: Dictionary = _both[key]
		_both.erase(key)
		happened.emit(together(what, said.apple, said.ours))
	return true


## What the two answers come to.
static func together(what: String, apple: Dictionary, server: Dictionary) -> Dictionary:
	var good := [server, apple].filter(func(e: Dictionary) -> bool: return e.e == IN_BOTH[what])
	var bad := [apple, server].filter(func(e: Dictionary) -> bool: return e.e != IN_BOTH[what])
	var code_is := func(codes: Array) -> Callable: return func(e: Dictionary) -> bool: return int(e.get("code", 0)) in codes
	match what:
		"visit":  # The newer of two. "Nothing there" counts only when both say so.
			var there := good.filter(func(e: Dictionary) -> bool: return Friends.yes(e.get("found")))
			if there.size() == 2:
				# Somebody whose notes stopped coming to our server has gone back to an older build, and rings only in iCloud.
				var is_ours := float(there[0].get("saved", 0.0)) > float(there[1].get("saved", 0.0)) - SAME_TIME
				return (there[1] if float(there[1].get("saved", 0.0)) > float(there[0].get("saved", 0.0)) else there[0]).merged({"ours": is_ours})
			if there.size() == 1 and bad.is_empty():
				return there[0].merged({"ours": there[0] == server})
			if there == [server] and code_is.call([Letters.SIGNED_OUT]).call(bad[0]):  # Nothing in iCloud can reach this phone.
				return server.merged({"ours": true})
			return there[0] if not there.is_empty() else (bad[0] if not bad.is_empty() else good[0])
		"publish", "ring":  # A name that is somebody else's in one place is no use in the other.
			var taken := bad.filter(code_is.call([Letters.NOT_YOURS]))
			return taken[0] if not taken.is_empty() else (bad[0] if not bad.is_empty() else good[0])
	# Whatever isn't there, or isn't ours, needs no taking away.
	var in_the_way := bad.filter(func(e: Dictionary) -> bool: return not code_is.call([Letters.NOT_YOURS, Letters.NOT_THERE]).call(e))
	return in_the_way[0] if not in_the_way.is_empty() else (good[0] if not good.is_empty() else bad[0])


func _hear_ours(event: Dictionary) -> void:
	if _is_apple:
		if not OurLink.tells() and (event.get("about") == "ring" or event.get("e") == "published" and str(event.get("id", "")).begins_with("bell-")):
			return
		if _is_half(event, "ours"):
			return
		if event.get("e") == "match":
			_stay(true)
	happened.emit(event)


## Whether iOS is asked to let the game run on for half a minute when somebody looks at another app.
func _stay(on: bool) -> void:
	_link.call("ask", "stay", JSON.stringify({"on": on}))


func _process(_dt: float) -> void:
	while _link != null:
		var next: String = _link.call("take")
		if next == "":
			return
		hear(next)


## What the iPhone says, as it says it.
func hear(text: String) -> void:
	var event: Variant = JSON.parse_string(text)
	if not event is Dictionary:
		return
	for key: String in YES_OR_NO:
		if event.get(key) is float:
			event[key] = event[key] != 0.0
	if ours and _is_half(event, "apple"):
		return
	if ours and event.get("e") in FROM_GAME_CENTER:
		if event.e == "accepted" and _link:
			_link.call("ask", "leave", "{}")
		return
	if ours and event.get("e") == "signed_in":
		var me := _who()
		if not me.is_empty():
			event.merge({"id": OurLink.seen(me.key), "name": me.name}, true)
	happened.emit(event)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_link):
		_link.call("ask", "leave", "{}")
		if _is_apple:  # The other isn't ours to let go of.
			_link.free()
