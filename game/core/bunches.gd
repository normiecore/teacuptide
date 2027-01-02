class_name Bunches
extends RefCounted
## Three stems on a hook on a wall make a bunch, and a room is a little different for as long as it hangs there. It goes by
## what there is most of in it. Three of different kinds are only pretty. The stems are kept as on a drying rack (core/holds.gd)
## and can always be taken down again, so nothing here is saved.

const ID := "bunch_hook"
const STEMS := 3

## herbs: whoever has been in the room goes out warm. day: butterflies come in while it is light. night: moths come in after
## dark. soft: the animals would rather sleep in there. Everything with a stem is in one of them (tests/bunches_test.gd).
const KINDS := {
	"herbs": ["coast_rosemary", "ginger", "plum_ginger", "tea_tree", "sea_spinach"],
	"day": ["sea_daisy", "fan_flower", "coral_daisy", "sky_daisy", "lagoon_daisy", "paper_daisy", "pigface", "beach_glory", "blue_glory", "midnight_glory", "boronia", "white_boronia", "beach_hibiscus"],
	"night": ["moonflower", "blush_moonflower"],
	"soft": ["silver_grass", "nest_fern", "tree_fern", "banksia", "grass_tree"],
}


static func sort_of(id: String) -> String:
	for kind: String in KINDS:
		if id in KINDS[kind]:
			return kind
	return ""


static func is_whole(hook: Dictionary) -> bool:
	return hook.id == ID and Holds.count(hook) == STEMS


## What a bunch does, or "" if it isn't whole yet or is only pretty.
static func does(hook: Dictionary) -> String:
	if not is_whole(hook):
		return ""
	var many := {}
	for each: Dictionary in Holds.on(hook):
		var kind := sort_of(each.id)
		many[kind] = int(many.get(kind, 0)) + 1
		if many[kind] * 2 > STEMS:
			return kind
	return ""


## Whether a bunch that does this hangs in the part of a house that a tile is in.
static func has(sim: Sim, tile: Vector2i, kind: String) -> bool:
	return has_in(sim, Inner.part_round(sim, tile), kind)


## The same for tiles that are known already, {tile: true}.
static func has_in(sim: Sim, tiles: Dictionary, kind: String) -> bool:
	return not tiles.is_empty() and sim.state.home.items.any(func(i: Dictionary) -> bool: return i.id == ID and i.has("tile") and tiles.has(Sim.tile_of(i)) and does(i) == kind)
