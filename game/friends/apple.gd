class_name Apple
extends Node
## Game Center and iCloud, or a polite nothing where there are none (the browser, Linux, tests).
## What can be asked and what can happen is listed at the top of native/apple_link/apple.m.
##
## An Android phone answers in the same words, as far as it can (`AndroidLink`). Where `shellbound/friends_server` in
## project.godot holds the address of our own server, that carries what goes between friends, in the same words again
## (our_link.gd), and Game Center and iCloud do the rest. It is "" for players, and then nothing here is different.

signal happened(event: Dictionary)

## What is always a yes or a no. The iPhone may write it as 1 or 0, and 1 == true is a mistake that closes the finished app.
const YES_OR_NO := ["ok", "found", "done", "chosen", "allowed", "personal", "saving", "charging", "other_sound", "less_motion", "may", "asked"]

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
	var address: String = ProjectSettings.get_setting("shellbound/friends_server", "")  # In steps on purpose, as below.
	if OurLink.is_address(address):
		ours = OurLink.new(address)
		ours.who = _who
		ours.happened.connect(func(event: Dictionary) -> void: happened.emit(event))
		add_child(ours)


## Whose home is open here, for our own server.
func _who() -> Dictionary:
	var game: Variant = get_parent().get("game") if get_parent() else null
	var sim: Variant = game.get("sim") if game is Object else null
	if not sim is Sim or not sim.state.has("friends"):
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
	if ours and what in OurLink.DOES and not (_is_apple and what == "start"):
		return ours.ask(what, with)
	return _link != null and _link.call("ask", what, JSON.stringify(with))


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
