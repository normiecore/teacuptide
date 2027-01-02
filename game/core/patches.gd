class_name Patches
extends RefCounted
## Set places ashore that can always be gone back to: a heap of driftwood the sea keeps adding to, a stand of long grass,
## a wild plant in flower, and at most places something to build with that is found nowhere else. Each gives the same thing again and again, and grows back while the player is busy
## elsewhere, so that nobody who is building has to stop and wait. The tiles are in Shore.SPOTS under the same names.
## How much there is and how soon it is back: "gathering" in content.json, with all the other amounts of this kind.
## Saved in state.places[PLACE].picked as {id: when it is back}. Whatever isn't in there is ready, so older homes have
## them all.

static var AT := Places.with("patches", {
	"long_sand": {"patch_wood": "driftwood", "patch_flower": "pigface", "patch_found": "shells", "patch_weed": "seaweed"},
	"river_mouth": {"patch_grass": "fibre", "patch_flower": "moonflower", "patch_found": "reeds"},
	"dunes": {"patch_grass": "fibre", "patch_flower": "beach_glory", "patch_found": "sandstone"},
	"middle": {"patch_grass": "fibre", "patch_flower": "nest_fern", "patch_found": "bark"},
	"green_pool": {"patch_grass": "fibre", "patch_flower": "taro", "patch_found": "clay"},
	"grass_shoulder": {"patch_grass": "fibre", "patch_flower": "coast_rosemary", "patch_found": "wax"},
	"sounding_caves": {"patch_wood": "driftwood", "patch_flower": "paper_daisy", "patch_found": "copper", "patch_rocks": "mussels"},
	"washing_cove": {"patch_wood": "driftwood", "patch_flower": "sea_daisy", "patch_found": "glass"},
})

## The old boat at the far end of Long Sand: each tide leaves something else in it, so there is always something
## there. All of it has a place of its own too, so it is a find and never the only way to anything.
const TIDES := {"long_sand": {"patch_boat": ["glass", "driftwood", "shells", "fibre", "copper"]}}


## What there is at a place: {id: a material or a plant}, less what the player has cleared or dug up, and with what they have set out themselves. The first evening is measured out by hand, and has none.
static func of(sim: Sim, place: String) -> Dictionary:
	var out: Dictionary = AT.get(place, {}) if sim.seen("made") else {}
	var gone := Wild.gone_at(sim, place)
	var own := Wild.own_at(sim, place)
	if gone.is_empty() and own.is_empty():
		return out
	out = out.duplicate()
	for id: String in gone:
		out.erase(id)
	out.merge(own, true)
	return out


## The same, with what the tide has left there now.
static func at_tide(sim: Sim, place: String, now: float) -> Dictionary:
	var out := of(sim, place).duplicate()
	if sim.seen("made"):
		for id: String in TIDES.get(place, {}):
			var kinds: Array = TIDES[place][id]
			out[id] = kinds[posmod(Wildlife.tides_since(now), kinds.size())]
			var lost := Favours.adrift(sim, now) if sim.state.places.get(place, {}).get("picked", {}).has(id) else ""  # Not before the boat has been seen for what it is.
			if lost != "":
				out[id] = lost
	return out.merged(Stages.lying(sim, place), true)


static func is_ready(sim: Sim, place: String, id: String, now: float) -> bool:
	var there := at_tide(sim, place, now)
	return there.has(id) and (there[id] in Materials.SPECIAL or now >= back_at(sim, place, id))


static func back_at(sim: Sim, place: String, id: String) -> float:
	return float(sim.state.places.get(place, {}).get("picked", {}).get(id, 0.0))


## Seconds until one has grown back.
static func back(sim: Sim) -> float:
	return float(sim.content.rules.gathering.patch_back_minutes) * 60.0


## Takes what is there: {kind, n, seed}, or nothing if it is still growing. A plant gives a flower as those at home do,
## and a seed with it for whoever hasn't many.
static func take(sim: Sim, place: String, id: String, now: float) -> Dictionary:
	if not is_ready(sim, place, id, now):
		return {}
	var kind: String = at_tide(sim, place, now)[id]
	var bag: Dictionary = sim.state.bag
	var out := {"kind": kind, "n": 1, "seed": false}
	if Favours.is_lost(kind):
		Favours.find(sim, kind, now)
	elif sim.content.plants.has(kind):
		bag.gifts[kind] = int(bag.gifts.get(kind, 0)) + 1
		out.seed = int(bag.seeds.get(kind, 0)) < sim.content.rules.harvest_seed_only_if_holding_fewer_than
		if out.seed:
			bag.seeds[kind] = int(bag.seeds.get(kind, 0)) + 1
			bag.seed_sources[kind] = place
		Colours.learn(sim, kind)
	elif kind in Materials.SPECIAL:  # What else there is at that spot stays as it was.
		bag.materials[kind] = int(bag.materials.get(kind, 0)) + 1
		bag.material_sources[kind] = place
		sim.dirty = true
		return out
	else:
		out.n = int(sim.content.rules.gathering.patch_gives[kind])
		bag.materials[kind] = int(bag.materials.get(kind, 0)) + int(out.n)
		bag.material_sources[kind] = place
	var here: Dictionary = sim.state.places[place]
	here.get_or_add("picked", {})[id] = Wildlife.next_tide(now) if TIDES.get(place, {}).has(id) else now + back(sim)
	sim.dirty = true
	return out


## The one at a place that gives this, or "".
static func giving(sim: Sim, place: String, kind: String) -> String:
	var here := of(sim, place)
	return here.find_key(kind) if kind in here.values() else ""


## Where the player has been and could pick this from again and again.
static func places_of(sim: Sim, kind: String) -> Array:
	return AT.keys().filter(func(place: String) -> bool: return sim.been_to(place) and giving(sim, place, kind) != "")


static func shift(sim: Sim, by: float) -> void:
	for place: Dictionary in sim.state.places.values():
		for id: String in place.get("picked", {}):
			place.picked[id] += by
	Wild.shift(sim, by)
	Cuttings.shift(sim, by)
	WildFruit.shift(sim, by)
	Brought.shift(sim, by)
