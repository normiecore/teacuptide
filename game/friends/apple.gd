class_name Apple
extends Node
## Game Center and iCloud, or a polite nothing where there are none (the browser, Linux, tests).
## What can be asked and what can happen is listed at the top of native/apple_link/apple.m.
##
## An Android phone answers in the same words, as far as it can (`AndroidLink`). Where `shellbound/friends_server` in
## project.godot holds the address of our own server, that carries what goes between friends, in the same words again
## (our_link.gd), and Game Center and iCloud do the rest. With "" there, nothing here is different.
##
## With our server nothing between friends goes to iCloud any more. What builds before 31 December 2026 left there is taken
## away: `take_from_icloud`, which is answered with swept {id, done}. Copies of a player's own home are another thing (backup/).

signal happened(event: Dictionary)

## What is always a yes or a no. The iPhone may write it as 1 or 0, and 1 == true is a mistake that closes the finished app.
const YES_OR_NO := ["ok", "found", "done", "chosen", "allowed", "personal", "saving", "charging", "other_sound", "less_motion", "may", "asked", "quiet"]

## With our own server, Game Center only says whether somebody may play and write. An invite to its own kind of visit leads nowhere.
const FROM_GAME_CENTER := ["accepted", "closed", "match", "joined", "left", "heard", "looking_failed", "failed"]

var ours: OurLink  ## Null while the switch is off.
var _link: Object
var _is_apple := false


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
	if what == "sweep":
		return take_from_icloud(str(with.get("id", "")))
	if ours and _is_apple and what == "leave":
		_stay(false)
	if ours and what in OurLink.DOES and not (_is_apple and what == "start"):
		return ours.ask(what, with)
	return _link != null and _link.call("ask", what, JSON.stringify(with))


## The place by a friend's door where this phone starts to look for an empty one. Notes that friends with an older build left
## in iCloud can't be seen from here, so it starts further on, where none of those are.
func first_place() -> int:
	return Visits.SLOTS / 2 if ours else 0


## Whether this phone may have left something in iCloud for friends, from before our server.
func had_icloud() -> bool:
	return ours != null and _is_apple


func take_from_icloud(id: String) -> bool:
	return had_icloud() and _link.call("ask", "unpublish", JSON.stringify({"id": id}))


## What iCloud says to that. It has gone too if it wasn't there, or was never ours.
func _swept(event: Dictionary) -> Dictionary:
	var is_gone: bool = event.e == "unpublished" or int(event.get("code", 0)) in [Letters.NOT_THERE, Letters.NOT_YOURS]
	return {"e": "swept", "id": str(event.get("id", "")), "done": is_gone}


func _hear_ours(event: Dictionary) -> void:
	if _is_apple and event.get("e") == "match":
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
	if had_icloud() and (event.get("e") == "unpublished" or event.get("about") == "unpublish"):
		event = _swept(event)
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
