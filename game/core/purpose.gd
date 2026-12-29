class_name Purpose
extends RefCounted
## What a room in a house is for, going by what stands in it. A room is up to its walls and doorways (Inner.part_round), and
## it is only for something if it is for one thing: a bath beside a bed is a hut with everything in it. What comes of it is
## small. Such a room holds the warmth of a bath, a bed or a fire, so it lasts longer on whoever has been in there. Nothing
## says how a room should look, and nothing is lost in a room that is for nothing.

const KINDS := {
	"bathroom": ["bath_tub", "washstand"],
	"bedroom": ["bed", "bed_roll", "canopy_bed", "hammock"],
	"living_room": ["sofa", "armchair", "rocking_chair", "button_couch"],
	"kitchen": ["stove", "bread_oven", "kitchen_counter", "pantry"],
}
const LONGER := 4.0  ## How many times as long the warmth lasts.


static func of(sim: Sim, tile: Vector2i) -> String:
	var tiles := Inner.part_round(sim, tile)
	var found := ""
	for item: Dictionary in sim.state.home.items if not tiles.is_empty() else []:
		if not item.has("tile") or not tiles.has(Sim.tile_of(item)):
			continue
		for kind: String in KINDS:
			if Sizes.kind(item.id) in KINDS[kind] and kind != found:
				if found != "":
					return ""
				found = kind
	return found


static func warmth(sim: Sim, tile: Vector2i) -> float:
	return LONGER if of(sim, tile) != "" else 1.0
