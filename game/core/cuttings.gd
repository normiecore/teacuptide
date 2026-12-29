class_name Cuttings
extends RefCounted
## Trees and bushes ashore that are too big to dig up. Once a place's own story is done, a cutting can be had from what
## grows there, and grows at home as a seed does. The wild one stays, and has another to spare after a while.
## A cutting lies in the satchel with the seeds (`bag.seeds`), and only its name is different.
## Kept in state.cuttings as {place: {plant: {"back_utc": when there is another}}}. Whatever isn't in there has one to spare, so older
## homes need nothing.

## What each place has: {what stands on the tile (Shore.kinds) or what is looked at (Shore.sights): the plant it is at home}.
const AT := {
	"river_mouth": {"broadleaf": "beach_hibiscus", "mangrove": "mangrove"},
	"green_pool": {"broadleaf": "beach_hibiscus", "tree_fern": "tree_fern"},
	"grass_shoulder": {"wind_tree": "tea_tree"},
	"middle": {"broadleaf": "beach_hibiscus", "tree_fern": "tree_fern", "shrub_pink": "boronia", "shrub_white": "white_boronia"},
	"hill_terraces": {"old_quince": "quince"},
}
## When a place lets go of one, in the language of core/deeds.gd.
const AFTER := {
	"river_mouth": [{"seen": "told:boathouse"}],
	"green_pool": [{"seen": "told:bath"}],
	"grass_shoulder": [{"seen": "told:shell"}],
	"middle": [{"did": "doris:dug", "n": 3}],
	"hill_terraces": [{"seen": "hill_post"}],
}
## The trees that can be cleared away once their place lets go of a cutting (core/wild.gd), by the tile they stand on, as in
## Shore.SPOTS, and what each is in AT. The rest stay: one at the Green Pool holds up the bough that somebody sits on, and
## others stand where nobody comes near.
const TREES := {
	"river_mouth": {"tree_0_6": "broadleaf", "tree_1_3": "broadleaf", "tree_15_5": "broadleaf", "tree_14_3": "broadleaf", "tree_14_12": "mangrove"},
	"green_pool": {"tree_0_13": "broadleaf", "tree_15_13": "broadleaf", "tree_15_10": "broadleaf", "tree_0_4": "broadleaf", "tree_15_5": "broadleaf",
		"tree_3_14": "tree_fern", "tree_1_6": "tree_fern", "tree_14_7": "tree_fern"},
	"grass_shoulder": {"tree_1_8": "wind_tree", "tree_6_2": "wind_tree", "tree_7_1": "wind_tree", "tree_15_6": "wind_tree"},
	"middle": {"tree_1_2": "broadleaf", "tree_14_1": "broadleaf", "tree_0_6": "tree_fern", "tree_11_1": "tree_fern", "tree_15_4": "tree_fern",
		"tree_2_5": "shrub_white", "tree_1_9": "shrub_pink", "tree_3_11": "shrub_pink", "tree_11_11": "shrub_white", "tree_14_11": "shrub_white",
		"tree_10_2": "shrub_pink", "tree_12_4": "shrub_white", "tree_2_14": "shrub_white", "tree_12_14": "shrub_pink"},
}
const ALL := ["beach_hibiscus", "tree_fern", "tea_tree", "boronia", "white_boronia", "mangrove", "quince"]
const IN_WATER := ["mangrove"]  ## These stand in a pond and nowhere else.
const GIVES := {"beach_hibiscus": {"fibre": 2}}  ## Materials that come with what is picked.
const SHADE := 0.5  ## How long a plant of the forest takes beside a grown tree fern, of what it takes elsewhere.


static func ensure(sim: Sim) -> void:
	if not sim.state.get("cuttings") is Dictionary:
		sim.state.cuttings = {}


## Whether this grows from a cutting and not from a seed.
static func is_one(id: String) -> bool:
	return id in ALL


## What it is called while it lies in the satchel.
static func seed_word(id: String, many := 1) -> String:
	return ("cutting" if is_one(id) else "seed") + ("" if many == 1 else "s")


## The plant that stands there as `what`, or "".
static func at(place: String, what: String) -> String:
	return AT.get(place, {}).get(what, "")


## The plant that a tree in TREES is, or "".
static func tree(place: String, id: String) -> String:
	return at(place, TREES.get(place, {}).get(id, ""))


## Its name in TREES by its tile, counted in its own place, or "" if it stays.
static func tree_on(place: String, tile: Vector2i) -> String:
	var id := "tree_%d_%d" % [tile.x, tile.y]
	return id if TREES.get(place, {}).has(id) else ""


static func tile_of(id: String) -> Vector2i:
	return Vector2i(int(id.get_slice("_", 1)), int(id.get_slice("_", 2)))


static func is_open(sim: Sim, place: String) -> bool:
	return AFTER.has(place) and not sim.is_first_visit() and Deeds.met(sim, AFTER[place])


static func back_at(sim: Sim, place: String, id: String) -> float:
	return float(sim.state.get("cuttings", {}).get(place, {}).get(id, {}).get("back_utc", 0.0))


static func is_ready(sim: Sim, place: String, id: String, now: float) -> bool:
	return id in AT.get(place, {}).values() and is_open(sim, place) and now >= back_at(sim, place, id)


## One goes into the satchel. Returns what `undo` needs, or {}.
static func take(sim: Sim, place: String, id: String, now: float) -> Dictionary:
	if not is_ready(sim, place, id, now):
		return {}
	var bag: Dictionary = sim.state.bag
	var step := {"place": place, "id": id, "was": back_at(sim, place, id), "source": bag.seed_sources.get(id)}
	bag.seeds[id] = int(bag.seeds.get(id, 0)) + 1
	bag.seed_sources[id] = place
	ensure(sim)
	sim.state.cuttings.get_or_add(place, {})[id] = {"back_utc": now + Patches.back(sim)}
	sim.dirty = true
	return step


## As if it had never been cut, unless it has been planted since.
static func undo(sim: Sim, step: Dictionary) -> bool:
	var bag: Dictionary = sim.state.bag
	if int(bag.seeds.get(step.id, 0)) < 1:
		return false
	bag.seeds[step.id] = int(bag.seeds[step.id]) - 1
	if bag.seeds[step.id] == 0:
		bag.seeds.erase(step.id)
	if step.source != null:
		bag.seed_sources[step.id] = step.source
	elif not bag.seeds.has(step.id):
		bag.seed_sources.erase(step.id)
	var here: Dictionary = sim.state.cuttings.get(step.place, {})
	if step.was > 0.0:
		here[step.id] = {"back_utc": step.was}
	else:
		here.erase(step.id)
		if here.is_empty():
			sim.state.cuttings.erase(step.place)
	sim.dirty = true
	return true


## Where the player has been and could cut one now or a little later.
static func places_of(sim: Sim, id: String) -> Array:
	return AT.keys().filter(func(place: String) -> bool: return id in AT[place].values() and sim.been_to(place) and is_open(sim, place))


## Whether `id` on this square stands beside a grown tree fern and likes that. All eight squares round a fern count.
static func is_shaded(sim: Sim, plants: Array, tile: Vector2i, id: String) -> bool:
	var about: Dictionary = sim.content.plants.get(id, {})
	return (about.get("area") == "forest" or "damp" in about.get("tags", [])) and plants.any(func(p: Dictionary) -> bool:
		if p.id != "tree_fern" or not sim.is_grown(p):
			return false
		var gap := (Sim.tile_of(p) - tile).abs()
		return maxi(gap.x, gap.y) == 1 and sim.terrace_of(Sim.tile_of(p)) == sim.terrace_of(tile))


## The phone's clock went backwards.
static func shift(sim: Sim, by: float) -> void:
	for place: Dictionary in sim.state.get("cuttings", {}).values():
		for it: Dictionary in place.values():
			it.back_utc += by


## Places and plants from a newer build are kept as they are.
static func mend(state: Dictionary, said: PackedStringArray) -> void:
	if not state.cuttings is Dictionary:
		said.append("cuttings")
		state.cuttings = {}
	Mend._keep(state.cuttings, "cuttings", said, func(v: Variant) -> bool: return v is Dictionary)
	for place: String in state.cuttings:
		Mend._keep(state.cuttings[place], "cuttings." + place, said, func(v: Variant) -> bool: return v is Dictionary and Mend.is_number(v.get("back_utc")))
