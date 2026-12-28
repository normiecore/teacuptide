class_name Opens
extends RefCounted
## What opens a part of the game that isn't there yet, in one place, for whoever shows it: the shadows under Make, the workbench
## and a thing's own card. Each line is [its key in "opens" in data/words.json, whether it has come], in the order they are said.
## A part is shown before it can be had only if it is here, so one that should come as a surprise is left out of it.

const FLOWERS := Arranging.PART
const TURN := "turn"  ## All of it has come, and it waits for its own turn (core/unfold.gd).
const TOOLS := [Arranging.BENCH] + Refine.NEXT  ## What the shadows under Make are of, in the order they come.
const NEXT := 3  ## As many of the tools still to come as are ever shown.


## What this still waits for. Nothing once it is there, or when there is nothing to tell of it.
static func waits(sim: Sim, id: String) -> Array:
	var out := []
	if id == FLOWERS:
		if Arranging.can(sim):
			return []
		var here: Array = Rooms.items(sim)
		var picked: int = Arranging.FLOWERS.reduce(func(n: int, of: String) -> int: return n + Arranging.have(sim, of), 0)
		var met := sim.seen(Arranging.READY)  # What was met once stays met, though the flowers have gone since.
		out = [["flowers_pot", met or (here + sim.state.bag.stored_items).any(Arranging.is_pot)], ["flowers_picked", met or picked >= 3]]
	elif id in TOOLS and not Patterns.knows(sim, id):
		out = Refine.waits_for(sim, id)
	if not out.is_empty() and out.all(func(w: Array) -> bool: return w[1]):
		out.append([TURN, false])
	return out


## The next few tools for the garden that nobody here knows how to make yet, the nearest first.
static func ahead(sim: Sim) -> Array:
	return TOOLS.filter(func(id: String) -> bool: return not waits(sim, id).is_empty()).slice(0, NEXT)


## All that is still missing, in one line: "Still to come: a storehouse, and a look along its shelves."
static func line(sim: Sim, words: Dictionary, id: String) -> String:
	var said: Dictionary = words.opens
	var left := waits(sim, id).filter(func(w: Array) -> bool: return not w[1]).map(func(w: Array) -> String: return said[w[0]])
	if left.is_empty():
		return ""
	return said.turn_said if left.size() == 1 and left[0] == said[TURN] else (said.first as String).format({"what": Content.listed(left)})
