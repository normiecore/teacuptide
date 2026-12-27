class_name Apple
extends Node
## Game Center and iCloud, or a polite nothing where there are none (the browser, Linux, tests).
## What can be asked and what can happen is listed at the top of native/apple_link/apple.m.

signal happened(event: Dictionary)

## What is always a yes or a no. The iPhone may write it as 1 or 0, and 1 == true is a mistake that closes the finished app.
const YES_OR_NO := ["ok", "found", "done", "chosen", "allowed", "personal", "saving", "charging", "other_sound", "less_motion", "may", "asked"]

var _link: Object


func _init() -> void:
	if OS.get_name() == "iOS" and ClassDB.class_exists("AppleLink"):
		_link = ClassDB.instantiate("AppleLink")


## Ask one of these, never a static function here. In the exported iPhone app (Godot 4.8), a static one-liner that
## read OS.get_name() was false when another script called it by class name and true any other way, so for a day no
## iPhone had iCloud or Game Center. scripts/try-in-simulator.sh now runs the finished app to check.
func works() -> bool:
	return _link != null


## False when this build or this device cannot do it.
func ask(what: String, with := {}) -> bool:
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
	happened.emit(event)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_link):
		_link.call("ask", "leave", "{}")
		_link.free()
