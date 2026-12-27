class_name Blankets
extends RefCounted
## Knitted blankets that are finished. They are made as any garment is (core/knitted.gd), but nobody wears one: it lies on a bed or
## in an animal's nest, in the stripes it was knitted in, until it is taken off again. They are not among the clothes, because
## whatever asks for clothes would want to put one on. Kept in state.quiet.knitting:
##   blankets: [{uid, id: "knit_blanket", runs, on: the uid of what it lies on, or 0 in the basket, was: what it lay on when that was put away}]
## A blanket is never lost. What it lay on goes into the satchel without it, and it comes back to the basket.

const ID := "knit_blanket"
const MOST := 20  ## They are saved, so there is an end to them.
const BEDS := ["bed", "canopy_bed", "wide_bed", "bed_roll", "wide_bed_roll", "clay_nest"]  ## What one can lie on. How is in look/models/blanket_models.gd.
const LIKED := 2  ## How much rather an animal lies down where there is one. See Cosy.liking().


static func items(sim: Sim) -> Array:
	return Knitted.kept(sim).get("blankets", [])


static func by_uid(sim: Sim, uid: int) -> Dictionary:
	for b: Dictionary in items(sim):
		if int(b.uid) == uid:
			return b
	return {}


## The one that lies on this thing, or {}.
static func on(sim: Sim, thing: int) -> Dictionary:
	for b: Dictionary in items(sim):
		if int(b.get("on", 0)) == thing and thing > 0:
			return b
	return {}


static func is_laid(b: Dictionary) -> bool:
	return int(b.get("on", 0)) > 0


static func in_basket(sim: Sim) -> Array:
	return items(sim).filter(func(b: Dictionary) -> bool: return not is_laid(b))


static func is_bed(thing: Dictionary) -> bool:
	return thing.get("id", "") in BEDS


## Every bed and nest there is, in the garden and in the houses. Those around the player come first.
static func beds(sim: Sim) -> Array:
	var here: Array = sim.state.home.items.filter(is_bed)
	return here + Rooms.items(sim).filter(func(i: Dictionary) -> bool: return is_bed(i) and not here.any(func(h: Dictionary) -> bool: return int(h.uid) == int(i.uid)))


static func add(k: Dictionary, runs: Array) -> Dictionary:
	var all: Array = k.get_or_add("blankets", [])
	var b := {"uid": 1 + all.reduce(func(most: int, other: Dictionary) -> int: return maxi(most, int(other.uid)), 0), "id": ID, "runs": runs.duplicate(true), "on": 0, "was": 0}
	all.append(b)
	return b


## Lays it on a bed or in a nest. One that lies there goes into the basket. Returns how it was before, for put_back(), or {}.
static func lay(sim: Sim, uid: int, thing: int) -> Dictionary:
	var b := by_uid(sim, uid)
	if b.is_empty() or int(b.get("on", 0)) == thing or not beds(sim).any(func(i: Dictionary) -> bool: return int(i.uid) == thing):
		return {}
	var other := on(sim, thing)
	var before := {"uid": uid, "from": int(b.get("on", 0)), "to": thing, "other": int(other.get("uid", 0))}
	_move(other, 0)
	_move(b, thing)
	sim.mark_seen("blanket_laid")
	sim.dirty = true
	return before


## Into the basket. Returns the same.
static func take_off(sim: Sim, uid: int) -> Dictionary:
	var b := by_uid(sim, uid)
	if b.is_empty() or not is_laid(b):
		return {}
	var before := {"uid": uid, "from": int(b.on), "to": 0, "other": 0}
	_move(b, 0)
	sim.dirty = true
	return before


## Undo for both. Returns whether it could be done: everything has to be as it was left.
static func put_back(sim: Sim, before: Dictionary) -> bool:
	var b := by_uid(sim, before.uid)
	var other := by_uid(sim, before.other)
	if b.is_empty() or int(b.get("on", 0)) != before.to or before.other > 0 and (other.is_empty() or is_laid(other)):
		return false
	if before.from > 0 and (not on(sim, before.from).is_empty() or not beds(sim).any(func(i: Dictionary) -> bool: return int(i.uid) == before.from)):
		return false
	_move(b, before.from)
	_move(other, before.to)
	sim.dirty = true
	return true


static func _move(b: Dictionary, to: int) -> void:
	if not b.is_empty():
		b.merge({"on": to, "was": 0}, true)


## A bed on its way into the satchel leaves its blanket in the basket.
static func thing_put_away(sim: Sim, thing: int) -> void:
	var b := on(sim, thing)
	if not b.is_empty():
		b.merge({"on": 0, "was": thing}, true)


## The same bed stands there again, under its old number, because that was undone.
static func thing_back(sim: Sim, thing: int) -> void:
	for b: Dictionary in in_basket(sim):
		if int(b.get("was", 0)) == thing and on(sim, thing).is_empty():
			_move(b, thing)


## Whatever is said to lie on something that isn't there, or that another lies on already, is in the basket after all.
static func gather(sim: Sim) -> void:
	if items(sim).is_empty():
		return
	var there := beds(sim).map(func(i: Dictionary) -> int: return int(i.uid))
	for b: Dictionary in items(sim):
		if is_laid(b) and int(b.on) not in there:
			_move(b, 0)
		there.erase(int(b.get("on", 0)))


## Back to wool, as long as it lies in the basket. Its rows stay counted.
static func unravel(sim: Sim, k: Dictionary, uid: int) -> bool:
	var b := by_uid(sim, uid)
	if b.is_empty() or is_laid(b):
		return false
	for run: Array in b.get("runs", []):
		Knitted.wind(k, run[0], int(run[1]))
	items(sim).erase(b)
	sim.dirty = true
	return true


## What lies on a thing, as text that changes with it. See FurnitureModels.state().
static func code_on(sim: Sim, thing: int) -> String:
	var b := on(sim, thing)
	return "" if b.is_empty() else Knitted.code(b)


# --- A damaged home ---------------------------------------------------------------------------------------------------


static func mend(k: Dictionary, said: PackedStringArray) -> void:
	if not k.has("blankets"):
		return
	if not k.blankets is Array:
		said.append("quiet.knitting.blankets")
		k.erase("blankets")
		return
	var whole: Array = k.blankets.filter(func(b: Variant) -> bool: return b is Dictionary)
	if whole.size() < k.blankets.size():
		said.append("quiet.knitting.blankets")
		k.blankets = whole
	var used := [0]
	var beds_used := []
	var next: int = 1 + whole.reduce(func(most: int, b: Dictionary) -> int: return maxi(most, int(b.uid)) if Mend.is_number(b.get("uid")) else most, 0)
	for b: Dictionary in whole:
		if not Mend.is_number(b.get("uid")) or int(b.uid) in used or int(b.uid) < 1:  # Neither is lost for having one number.
			said.append("quiet.knitting.blankets.uid")
			b.uid = next
			next += 1
		used.append(int(b.uid))
		var called := "quiet.knitting.blankets.%d" % int(b.uid)
		if not b.get("id") is String:
			said.append(called + ".id")
			b.id = ID
		for part: String in ["on", "was"]:
			if not Mend.is_number(b.get(part)):
				said.append("%s.%s" % [called, part])
				b[part] = 0
		if int(b.on) > 0 and int(b.on) in beds_used:
			said.append(called + ".on")
			b.on = 0
		beds_used.append(int(b.on))
		if not b.has("runs"):
			said.append(called + ".runs")
			b.runs = []
		Scarves.mend_runs(b, called, said)
