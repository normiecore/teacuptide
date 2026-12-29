class_name Links
extends RefCounted
## Two things at home that suit each other keep helping each other, for as long as they stay as they are. Nobody has to
## come back for it and nothing is lost by staying away: it goes on by itself, and at most one thing waits to be taken.
##
## bees  Two different plants side by side that have grown up, both with something for a bee and one of them a flower: each
##       gives one more when it is picked.
## moths  A flower of the night close to a wax lamp that is lit: moths see to it, and it gives one more.
## shade  A grown tree beside something that is still growing, which then needs no watering (core/shade.gd).
## pond  A pond with a plant beside it that likes its feet wet, or grass: a bird stops there and leaves a seed.
##
## Saved in state.links as {found: {link: when it was first there}, seed: {id, tile} or null, seed_utc: when the next one
## comes or null, clouds: made with the kettle since it last rained for them, rain: whether that rain is still to come,
## room: {place: how many sorts of animal were about there last}, shells_utc: when the sea leaves shells for a drawing again, or null}.

const FLOWERS := ["flower", "nectar"]
const FOR_BEES := ["flower", "nectar", "fruit"]
const BY_WATER := ["damp", "grass"]
const NEAR := [Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1)]  ## The sides of a tile, the one towards the eye first.
const SOON := 90.0  ## Seconds until the first seed, so that whoever has just made the place sees what it does.
const BETWEEN := 20.0 * 3600.0  ## And between one taken and the next, so that there is one on most days.
const AT_FIRST := 2  ## Sorts of animal on a beach before anything from there has grown.
const SHELLS := 3  ## For a drawing the sea has taken.
const CLOUDS := 3  ## From the kettle, before they are enough for rain.


static func ensure(sim: Sim) -> void:
	if not sim.state.has("links"):
		sim.state.links = {}
	var l: Dictionary = sim.state.links
	if l.size() < 7:
		l.merge({"found": {}, "seed": null, "seed_utc": null, "clouds": 0, "rain": false, "room": {}, "shells_utc": null})


static func of(sim: Sim) -> Dictionary:
	ensure(sim)
	return sim.state.links


static func has(sim: Sim, link: String) -> bool:
	return of(sim).found.has(link)


static func _any(sim: Sim, plant: Dictionary, tags: Array) -> bool:
	return sim.content.plants.has(plant.id) and (sim.content.plants[plant.id].tags as Array).any(func(t: String) -> bool: return t in tags)


# --- Bees -------------------------------------------------------------------------------------------------------------


## Side by side, or in one garden bed.
static func _touch(a: Dictionary, b: Dictionary) -> bool:
	var off := (Sim.tile_of(a) - Sim.tile_of(b)).abs()
	return maxi(off.x, off.y) <= 1


static func _suit(sim: Sim, a: Dictionary, b: Dictionary) -> bool:
	return a.id != b.id and _touch(a, b) and (_any(sim, a, FLOWERS) or _any(sim, b, FLOWERS))


static func _for_bees(sim: Sim) -> Array:
	return Rooms.garden(sim).plants.filter(func(p: Dictionary) -> bool: return sim.is_grown(p) and _any(sim, p, FOR_BEES))


## The pairs that bees go between, each plant in one pair at most: [[plant, plant], ...].
static func bee_pairs(sim: Sim) -> Array:
	var plants := _for_bees(sim)
	var out := []
	var used := {}
	for i in plants.size():
		for j in range(i + 1, plants.size()):
			if not used.has(i) and not used.has(j) and _suit(sim, plants[i], plants[j]):
				used[i] = true
				used[j] = true
				out.append([plants[i], plants[j]])
	return out


## Whether bees come to this one, so that it gives one more.
static func has_bees(sim: Sim, plant: Dictionary) -> bool:
	var plants := _for_bees(sim)
	return plants.has(plant) and plants.any(func(p: Dictionary) -> bool: return _suit(sim, plant, p))


const BY_LAMP := 2  ## How many squares from a wax lamp the moths go.


## The night flowers that moths come to.
static func by_a_lamp(sim: Sim) -> Array:
	var garden := Rooms.garden(sim)
	var lamps: Array = garden.items.filter(func(i: Dictionary) -> bool: return i.id == "wax_lamp" and sim.is_on(i))
	if lamps.is_empty():
		return []
	return garden.plants.filter(func(p: Dictionary) -> bool:
		return sim.is_grown(p) and _any(sim, p, ["night"]) and lamps.any(func(l: Dictionary) -> bool:
			var off := (Sim.tile_of(l) - Sim.tile_of(p)).abs()
			return maxi(off.x, off.y) <= BY_LAMP))


## There is a grown flower, and no bees yet.
static func wants_a_neighbour(sim: Sim) -> bool:
	return not has(sim, "bees") and Rooms.garden(sim).plants.any(func(p: Dictionary) -> bool: return sim.is_grown(p) and _any(sim, p, FLOWERS))


# --- The pond ---------------------------------------------------------------------------------------------------------


static func pond(sim: Sim) -> Array:
	var water: Array = Groundwork.patches(sim).get("water", [])
	return water if water.size() >= Groundwork.PATCH else []


## The grown plant beside the pond that birds come for, or {}.
static func by_the_pond(sim: Sim) -> Dictionary:
	var likely: Array = Rooms.garden(sim).plants.filter(func(p: Dictionary) -> bool: return sim.is_grown(p) and _any(sim, p, BY_WATER))
	if likely.is_empty():
		return {}
	var water := pond(sim)
	for p: Dictionary in likely:
		if water.any(func(t: Vector2i) -> bool: return Rims.SIDES.has(Sim.tile_of(p) - t)):
			return p
	return {}


## Any seed from where they have been, of those they have fewest of.
static func _choose(sim: Sim) -> String:
	var areas := {}
	for place: String in sim.content.places:
		if sim.been_to(place) or place == sim.state.crab.place:
			for area: String in sim.content.places[place].get("seed_areas", [sim.content.places[place].area]):
				areas[area] = true
	var out := []
	var least := 999999
	for id: String in sim.content.plants:
		var plant: Dictionary = sim.content.plants[id]
		if not Fleece.grows(sim, id) or not areas.has(plant.area) or plant.has("first_at") and not sim.been_to(plant.first_at):
			continue
		var n := int(sim.state.bag.seeds.get(id, 0))
		if n < least:
			least = n
			out = []
		if n == least:
			out.append(id)
	return out[sim.rng.randi() % out.size()] if not out.is_empty() else ""


## A free tile next to the plant or the pond, where nothing lies or stands.
static func _beside(sim: Sim, plant: Dictionary) -> Variant:
	for around: Array in [[Sim.tile_of(plant)], pond(sim)]:
		for t: Vector2i in around:
			for way: Vector2i in NEAR:
				if _is_free(sim, t + way):
					return t + way
	return null


static func _is_free(sim: Sim, tile: Vector2i) -> bool:
	return sim.terrace_of(tile) != "" and not Groundwork.is_wet(sim, tile) and sim.plant_at(tile).is_empty() and sim.item_at(tile).is_empty() \
			and House.at(sim, tile).is_empty()


# --- Both -------------------------------------------------------------------------------------------------------------


## Call about once a second, in the garden or out of it.
static func step(sim: Sim, now: float) -> void:
	if Rooms.is_inside(sim):
		return
	var l := of(sim)
	if not l.found.has("bees") and not bee_pairs(sim).is_empty():
		_find(sim, "bees", now)
	if not l.found.has("moths") and not by_a_lamp(sim).is_empty():
		_find(sim, "moths", now)
	if not l.found.has("shade") and Shade.helps(sim):
		_find(sim, "shade", now)
	if l.seed != null and not _is_free(sim, _tile(l.seed)):  # Something was put there. It is moved over rather than lost.
		var by := by_the_pond(sim)
		var to: Variant = _beside(sim, by) if not by.is_empty() else null
		if to == null:
			take_seed(sim, now)
		else:
			l.seed.tile = [to.x, to.y]
		sim.dirty = true
	if l.seed != null or l.seed_utc != null and now < float(l.seed_utc):
		return
	var plant := by_the_pond(sim)
	if plant.is_empty():
		return
	if l.seed_utc == null:
		_find(sim, "pond", now)
		l.seed_utc = now + SOON
		return
	var tile: Variant = _beside(sim, plant)
	var id := _choose(sim)
	if tile != null and id != "":
		l.seed = {"id": id, "tile": [tile.x, tile.y]}
		sim.dirty = true


static func _find(sim: Sim, link: String, now: float) -> void:
	of(sim).found[link] = now
	sim.dirty = true


static func _tile(seed_: Dictionary) -> Vector2i:
	return Sim.tile_of(seed_)


## The tile of what lies there waiting, or null.
static func seed_tile(sim: Sim) -> Variant:
	var lying: Variant = of(sim).seed
	return _tile(lying) if lying != null else null


## Into the satchel. Returns which plant it is of, or "".
static func take_seed(sim: Sim, now: float) -> String:
	var l := of(sim)
	if l.seed == null:
		return ""
	var id: String = l.seed.id
	l.seed = null
	l.seed_utc = now + BETWEEN
	sim.dirty = true
	if not sim.content.plants.has(id):
		return ""
	sim.state.bag.seeds[id] = int(sim.state.bag.seeds.get(id, 0)) + 1
	return id


# --- Rain from the kettle ---------------------------------------------------------------------------------------------


## Another cloud has been made. Returns whether that was enough, and it will rain at home.
static func cloud(sim: Sim) -> bool:
	var l := of(sim)
	if l.rain:
		return false
	l.clouds = int(l.clouds) + 1
	sim.dirty = true
	if int(l.clouds) < CLOUDS:
		return false
	l.clouds = 0
	l.rain = true
	return true


## It has begun to rain. Returns whether any was owed.
static func rained(sim: Sim) -> bool:
	var l := of(sim)
	var owed: bool = l.rain
	l.rain = false
	sim.dirty = sim.dirty or owed
	return owed


# --- Shells for a drawing ---------------------------------------------------------------------------------------------


## Whether the sea leaves any when it takes a drawing now. As often as other things ashore are back.
static func leaves_shells(sim: Sim, now: float) -> bool:
	var back: Variant = of(sim).shells_utc
	return back == null or now >= float(back)


## Into the satchel, from this beach. Returns how many.
static func take_shells(sim: Sim, place: String, now: float) -> int:
	var bag: Dictionary = sim.state.bag
	bag.materials.shells = int(bag.materials.get("shells", 0)) + SHELLS
	bag.material_sources.shells = place
	of(sim).shells_utc = now + Patches.back(sim)
	sim.dirty = true
	return SHELLS


# --- How full a beach is ----------------------------------------------------------------------------------------------


## How many sorts of animal are about on a beach at once. It is quiet at first, and there is one more for every two
## kinds of plant from there that have ever grown up at home.
static func room(sim: Sim, place: String, most: int) -> int:
	if place in ["home", "iceberg"] or not sim.content.places.has(place):
		return most
	var there: Dictionary = sim.content.places[place]
	var areas: Array = there.get("seed_areas", [there.area])
	var grown := sim.content.plants.keys().filter(func(id: String) -> bool: return sim.content.plants[id].area in areas and Deeds.holds(sim, {"grown": id})).size()
	return mini(AT_FIRST + grown / 2, most)


## Call at a landing. Returns whether there are more than last time because of what has grown.
static func fuller(sim: Sim, place: String, n: int) -> bool:
	var l := of(sim)
	var was := int(l.room.get(place, n))
	if was == n and l.room.has(place):
		return false
	l.room[place] = n
	sim.dirty = true
	return n > was


static func shift(sim: Sim, by: float) -> void:
	var l := of(sim)
	if l.seed_utc != null:
		l.seed_utc += by
	if l.shells_utc != null:
		l.shells_utc += by
	for link: String in l.found:
		l.found[link] = float(l.found[link]) + by
