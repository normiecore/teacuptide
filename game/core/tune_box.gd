class_name TuneBox
extends RefCounted
## A small box that plays the tune it was given: a copy of the tune of the home (core/home_tune.gd) from when it was made, in
## its look as "notes". Another tune goes in only when the player says so.

const ID := "tune_box"


## A whole tune, or [] for anything else. Strict, since it may come from another phone.
static func checked(notes: Variant) -> Array:
	if not notes is Array or notes.size() != HomeTune.STEPS:
		return []
	for n: Variant in notes:
		if not (n is int or n is float) or float(n) != floorf(float(n)) or int(n) < HomeTune.QUIET or int(n) >= HomeTune.BARS:
			return []
	var out: Array = notes.map(func(n: Variant) -> int: return int(n))
	return out if HomeTune.count(out) > 0 else []


static func notes(box: Dictionary) -> Array:
	return checked(box.look.get("notes")) if box.get("look") is Dictionary else []


## Whether the home has a tune that isn't the one in here.
static func could_learn(sim: Sim, box: Dictionary) -> bool:
	return HomeTune.has(sim) and HomeTune.notes(sim) != notes(box)


static func learn(sim: Sim, box: Dictionary) -> void:
	if not box.get("look") is Dictionary:
		box.look = {}
	box.look.notes = HomeTune.notes(sim).duplicate()
	sim.dirty = true
