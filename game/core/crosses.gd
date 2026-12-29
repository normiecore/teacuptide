class_name Crosses
extends RefCounted
## Two grown flowers that touch at home make a third in a new colour. One of the two then has a single bloom unlike the
## rest, and whoever picks that plant has the new one's seed as well. What comes of which two never changes, and the
## bloom waits as long as it has to. From then on it is a plant like any other, with a colour for glazes, cloth and wool.
##
## Saved in state.crosses as {the new plant: when its next bloom opens}.

## of    the two it comes from, either way round
## like  the one it is drawn as, in its own colour from the dyes in data/clothes.json
const ALL := {
	"coral_daisy": {"of": ["pigface", "sea_daisy"], "like": "pigface"},
	"blue_glory": {"of": ["beach_glory", "coast_rosemary"], "like": "beach_glory"},
	"blush_moonflower": {"of": ["moonflower", "pigface"], "like": "moonflower"},
	"plum_ginger": {"of": ["beach_glory", "ginger"], "like": "ginger"},
	"sky_daisy": {"of": ["coast_rosemary", "paper_daisy"], "like": "paper_daisy"},
	"lagoon_daisy": {"of": ["coast_rosemary", "sea_daisy"], "like": "sea_daisy"},
	"midnight_glory": {"of": ["blue_glory", "plum_ginger"], "like": "beach_glory"},
}
const FIRST := 600.0  ## Seconds until the very first, so that whoever put the two together is still about.
const SOON := 6.0 * 3600.0  ## Until any other opens.
const BETWEEN := 48.0 * 3600.0  ## From one to the next of the same.
const MOST := 3  ## Blooms to be seen at once.


static func ensure(sim: Sim) -> void:
	if not sim.state.has("crosses"):
		sim.state.crosses = {}


static func is_one(id: String) -> bool:
	return ALL.has(id)


## The plant whose shape it has: itself, unless it is a cross.
static func like(id: String) -> String:
	return ALL[id].like if ALL.has(id) else id


## What two plants make between them, or "".
static func of(a: String, b: String) -> String:
	for id: String in ALL:
		if a != b and a in ALL[id].of and b in ALL[id].of:
			return id
	return ""


static func _parents(sim: Sim) -> Dictionary:
	var out := {}
	for p: Dictionary in Rooms.garden(sim).plants:
		if sim.is_grown(p) and ALL.values().any(func(c: Dictionary) -> bool: return p.id in c.of):
			out.get_or_add(Sim.tile_of(p), []).append(p)
	return out


static func _all(by_tile: Dictionary) -> Array:
	return by_tile.values().reduce(func(all: Array, here: Array) -> Array: return all + here, [])


## What this plant makes with those that touch it: [id, ...]. `by_tile` is {tile: [plant, ...]}.
static func _with(plant: Dictionary, by_tile: Dictionary) -> Array:
	var out := []
	for x in [-1, 0, 1]:
		for y in [-1, 0, 1]:
			for other: Dictionary in by_tile.get(Sim.tile_of(plant) + Vector2i(x, y), []):
				var id := of(plant.id, other.id)
				if id != "" and id not in out:
					out.append(id)
	return out


## Call about once a second. Sets the time for two that have just come together.
static func step(sim: Sim, now: float) -> void:
	var by_tile := _parents(sim)
	for plant: Dictionary in _all(by_tile):
		for id: String in _with(plant, by_tile):
			if not sim.state.crosses.has(id):
				sim.state.crosses[id] = now + (FIRST if sim.state.crosses.is_empty() else SOON)
				sim.dirty = true


## The new sort whose bloom is open on this plant, or "".
static func on(sim: Sim, plant: Dictionary, now: float) -> String:
	return _open(sim, plant, _parents(sim), now) if sim.has_gift(plant, now) else ""


static func _open(sim: Sim, plant: Dictionary, by_tile: Dictionary, now: float) -> String:
	for id: String in _with(plant, by_tile) if plant in by_tile.get(Sim.tile_of(plant), []) else []:
		if sim.content.plants.has(id) and float(sim.state.crosses.get(id, INF)) <= now:
			return id
	return ""


## The new sort to try for next, from two that have both been grown here, or "". Nipper and the page In mind mean the same
## one. The one whose parents have been put together comes first, then the one that has been read about, whatever has grown since.
static func next(sim: Sim) -> String:
	var could := ALL.keys().filter(func(id: String) -> bool:
		return not Deeds.holds(sim, {"grown": id}) and ALL[id].of.all(func(p: String) -> bool: return Deeds.holds(sim, {"grown": p})))
	for first: Callable in [func(id: String) -> bool: return sim.state.crosses.has(id), func(id: String) -> bool: return sim.seen(Tasks.HEARD + "cross_" + id)]:
		var these := could.filter(first)
		if not these.is_empty():
			return these[0]
	return "" if could.is_empty() else could[0]


## Whether a new sort is on its way: two of a pair touch, however small they still are, or its flower hasn't been grown yet.
static func under_way(sim: Sim) -> bool:
	if sim.state.crosses.keys().any(func(id: String) -> bool: return ALL.has(id) and not Deeds.holds(sim, {"grown": id})):
		return true
	var by_tile := {}
	for p: Dictionary in Rooms.garden(sim).plants:
		by_tile.get_or_add(Sim.tile_of(p), []).append(p)
	return _all(by_tile).any(func(p: Dictionary) -> bool: return _with(p, by_tile).any(func(id: String) -> bool: return not Deeds.holds(sim, {"grown": id})))


## Every bloom there is to see, one for each new sort: [[plant, id], ...].
static func open(sim: Sim, now: float) -> Array:
	var by_tile := _parents(sim)
	var out := []
	var had := {}
	for plant: Dictionary in _all(by_tile):
		var id := _open(sim, plant, by_tile, now) if sim.has_gift(plant, now) else ""
		if id != "" and not had.has(id) and out.size() < MOST:
			had[id] = true
			out.append([plant, id])
	return out


## The bloom is picked along with the rest: its seed goes into the satchel. Returns which, or "".
static func take(sim: Sim, plant: Dictionary, now: float) -> String:
	var id := on(sim, plant, now)
	if id == "":
		return ""
	var bag: Dictionary = sim.state.bag
	bag.seeds[id] = int(bag.seeds.get(id, 0)) + 1
	bag.seed_sources[id] = plant.from_place
	sim.state.crosses[id] = now + BETWEEN
	sim.dirty = true
	return id


## The phone's clock has been put back.
static func shift(sim: Sim, by: float) -> void:
	for id: String in sim.state.crosses:
		sim.state.crosses[id] = float(sim.state.crosses[id]) + by
