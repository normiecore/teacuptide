class_name Materials
extends RefCounted
## What things are made of, as it is counted in state.bag.materials. The plain three lie about on every beach and are
## enough for everything. Each of the others is found at one place only (core/patches.gd), either for how a house looks
## or for the workbench (core/workshop.gd).

const PLAIN := ["driftwood", "stone", "fibre"]
const FOUND := ["shells", "clay", "glass", "copper", "reeds", "wax", "sandstone", "bark"]
const MADE := ["planks", "bricks"]  ## Never found anywhere: a machine makes them of the others (core/refine.gd).
const ALL := PLAIN + FOUND + MADE


## Those the satchel counts: the plain ones, and any other that has been found.
static func shown(sim: Sim) -> Array:
	var bag: Dictionary = sim.state.bag
	return PLAIN + (FOUND + MADE).filter(func(m: String) -> bool: return bag.material_sources.has(m) or int(bag.materials.get(m, 0)) > 0)


## The place where one of the others is found.
static func home_of(kind: String) -> String:
	for place: String in Patches.AT:
		if kind in Patches.AT[place].values():
			return place
	return ""
