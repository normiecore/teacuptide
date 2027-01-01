class_name OldCrust
extends RefCounted
## The first garden behind the first one. Two terraces lie under old crust on the crab's back. Every new beach it walks to
## loosens that a little, and once one of them is loose, somebody at home touches it and it comes off. How full the garden is
## has no part in it: whoever wants a plain, open home gets as much room as anybody.
##
## Which beaches count is in "terraces" in data/content.json. What comes after these two is new shell (core/ledge.gd).
## Nothing is saved for it but which terraces are open.


## The terrace whose crust goes next, or "" once both are open.
static func next(sim: Sim) -> String:
	if Shell.is_patched(Shell.nth(sim.state)):  # All of its ground is open from the start.
		return ""
	for id: String in sim.content.terraces:
		if id not in Grown.GROUND and not Grown.is_later(id) and id not in Rooms.garden(sim).terraces:
			return id
	return ""


## [have, need] of the beaches it takes.
static func parts(sim: Sim, id: String) -> Array:
	var opens: Variant = sim.content.terraces[id].opens
	return beaches(sim, opens.after if opens else [])


## How many of what is asked for have been seen: [have, need]. For what only asks for places.
static func beaches(sim: Sim, after: Array) -> Array:
	var have := 0
	var need := 0
	for want: Dictionary in after:
		have += Deeds.count(sim, want)
		need += Deeds.need(want)
	return [have, need]


## Whether a touch would take it off now.
static func is_loose(sim: Sim, id: String) -> bool:
	return id != "" and id == next(sim) and Deeds.met(sim, sim.content.terraces[id].opens.after)


static func clear(sim: Sim, id: String, now: float) -> bool:
	if not is_loose(sim, id):
		return false
	Rooms.garden(sim).terraces.append(id)
	sim._event("terrace", id, now)
	sim.happened.emit("terrace", id)
	sim.dirty = true
	return true
