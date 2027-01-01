class_name OldCrust
extends RefCounted
## The first garden behind the first one. Two terraces lie under old crust on the crab's back. Every new beach it walks to
## loosens that a little, and once one of them is loose, somebody at home touches it and it comes off. How full the garden is
## has no part in it: whoever wants a plain, open home gets as much room as anybody.
##
## Which beaches count is in "terraces" in data/content.json. What comes after these two is new shell (core/ledge.gd).
## Nothing is saved for it but which terraces are open.
##
## With the story on (core/growths.gd) the first hour loosens both at once and one touch takes both off, and the highest ground
## of the second shell lies under crust as well, until the last part is over.

const FIRST: Array[String] = ["terrace_2", "terrace_3"]


## The terrace whose crust goes next, or "" once both are open.
static func next(sim: Sim) -> String:
	if Shell.is_patched(Shell.nth(sim.state)):  # All of its ground is open from the start.
		return ""
	if Growths.on() and Shell.is_second(sim.state) and FIRST.all(func(id: String) -> bool: return id in Rooms.garden(sim).terraces):
		return "" if Growths.SUMMIT in Rooms.garden(sim).terraces else Growths.SUMMIT
	for id: String in sim.content.terraces:
		if id not in Grown.GROUND and not Grown.is_later(id) and id not in Rooms.garden(sim).terraces:
			return id
	return ""


## [have, need] of the beaches it takes.
static func parts(sim: Sim, id: String) -> Array:
	if Growths.on():
		return [int(Growths.is_ready(sim, _part_of(id))), 1]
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
	return id != "" and id == next(sim) and (Growths.is_ready(sim, _part_of(id)) if Growths.on() else Deeds.met(sim, sim.content.terraces[id].opens.after))


static func _part_of(id: String) -> int:
	return Growths.TOP if id == Growths.SUMMIT else Growths.CRUST


static func clear(sim: Sim, id: String, now: float) -> bool:
	if not is_loose(sim, id):
		return false
	for one: String in FIRST if Growths.on() and id in FIRST else [id] as Array[String]:
		if one not in Rooms.garden(sim).terraces:
			Rooms.garden(sim).terraces.append(one)
			sim._event("terrace", one, now)
			sim.happened.emit("terrace", one)
	sim.dirty = true
	return true
