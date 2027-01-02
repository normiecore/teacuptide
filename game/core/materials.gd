class_name Materials
extends RefCounted
## What things are made of, as it is counted in state.bag.materials. The plain three lie about on every beach and are
## enough for everything. Each of the others is found at one place only (core/patches.gd), either for how a house looks
## or for the workbench (core/workshop.gd).

const PLAIN := ["driftwood", "stone", "fibre"]
const FOUND := ["shells", "clay", "glass", "copper", "reeds", "wax", "sandstone", "bark"]
const MADE := ["planks", "bricks", "rope", "cloth"]  ## Never found anywhere: a machine makes them of the others (core/refine.gd), and cloth is woven (core/weaving.gd).
const DRIED := ["salt"]  ## Left behind by sea water in a bowl (core/salt.gd).
const SEA := ["mussels", "seaweed", "pot_fish"]  ## Only for the pot (core/kitchen.gd). The first two are gathered off the rocks. The last is a fish the player picked out of the bucket for it, wrapped in a leaf (core/fishing.gd).
const ALL := PLAIN + FOUND + MADE + DRIED + SEA + ["ship_wheel", "ship_window", "copper_crab"]

## One-of-a-kind pieces for something built in stages (core/stages.gd), each at one spot of one place (core/patches.gd). One
## lies there for as long as the next stage of something at home wants it and there is none in the satchel. Before and after
## that nobody sees it. So it can't be missed or used up, and there is never one too many. It can't be given to a friend, who
## would have no use for it.
const SPECIAL := {"ship_wheel": ["sounding_caves", "patch_wood"], "ship_window": ["long_sand", "patch_boat"], "copper_crab": ["grass_shoulder", "patch_grass"]}


## Those the satchel counts: the plain ones, and any other that has been found.
static func shown(sim: Sim) -> Array:
	var bag: Dictionary = sim.state.bag
	return PLAIN + (FOUND + MADE + DRIED + SEA + SPECIAL.keys()).filter(func(m: String) -> bool: return bag.material_sources.has(m) or int(bag.materials.get(m, 0)) > 0)


static func can_give(kind: String) -> bool:
	return kind in ALL and not SPECIAL.has(kind) and kind not in SEA  # A build that doesn't know those would have no name for them.


## The place where one of the others is found.
static func home_of(kind: String) -> String:
	if SPECIAL.has(kind):
		return SPECIAL[kind][0]
	for place: String in Patches.AT:
		if kind in Patches.AT[place].values():
			return place
	return ""
