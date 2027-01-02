class_name Gathering
extends RefCounted
## What lies ashore, how it comes back, and where the nearest of something is. Asked through Sim, which has a short way to each.


## What is lying about at a place right now: a list of {kind, taken}, where kind is a material or "seed:ID".
static func pickups(sim: Sim, place: String, now: float) -> Array:
	var here: Dictionary = sim.state.places.get(place, {})
	var full_by: float = now + sim.content.rules.gathering.beach_back_minutes * 60.0
	if not here.is_empty():
		here.refills_utc = minf(here.refills_utc, full_by)  # The first builds kept a beach bare for half a day.
	if here.is_empty() or now >= here.refills_utc:
		var first := here.is_empty()
		var was: Variant = here.get("find")
		here = {"refills_utc": full_by, "spots": [], "visits": here.get("visits", 0), "picked": here.get("picked", {})}
		sim.state.places[place] = here
		for kind: String in sim.content.places[place].spots:
			for i in int(sim.content.places[place].spots[kind]):
				here.spots.append({"kind": _pick_seed(sim, place) if kind == "seed" else kind, "taken": false})
				if kind != "seed" and not (first and place in ["long_sand", "river_mouth"]):  # The first evening is measured out by hand.
					here.spots[-1].n = int(sim.content.rules.gathering.heap)
		if not first:
			for kind: String in sim.content.places[place].get("later", []):
				here.spots.append({"kind": kind, "taken": false, "n": int(sim.content.rules.gathering.heap)})
		if first and place == "long_sand":
			# The first landing always holds enough for a choice of things to make, plus a second seed.
			for kind: String in ["driftwood", "driftwood", "fibre", _pick_seed(sim, place)]:
				here.spots.append({"kind": kind, "taken": false})
		elif first and place == "river_mouth":
			# With Long Sand's stone, enough for a water bowl. The frog here wants that and some taro.
			var taro: bool = here.spots.any(func(s: Dictionary) -> bool: return s.kind == "seed:taro")
			for kind: String in ["stone", _pick_seed(sim, place) if taro else "seed:taro"]:
				here.spots.append({"kind": kind, "taken": false})
		if not first:  # Somewhere else than the last time, and now and then with something rarer among it. See Washed.
			if sim.seen("made"):
				here.lies = 1 + sim.rng.randi() % 9999
			var find: Variant = Washed.comes(sim, was)
			if find != null:
				here.find = find
		sim.dirty = true
	return here.spots


## Someone who has eaten, or who is warm somewhere cold, finds one more thing each. Once each time a beach refills.
static func _leave_extras(sim: Sim, place: String, now: float) -> void:
	var here: Dictionary = sim.state.places[place]
	var had: Array = here.get("extras", [])
	if Kitchen.is_fed(sim, now) and "fed" not in had:
		had.append("fed")
		var kinds := ["driftwood", "stone", "fibre"]
		var kind: String = kinds[sim.rng.randi() % 3]
		if Kitchen.does(sim, "stew", now):  # Still one, but of what they have least of.
			for other: String in kinds:
				if int(sim.state.bag.materials.get(other, 0)) < int(sim.state.bag.materials.get(kind, 0)):
					kind = other
			here.spots.append({"kind": kind, "taken": false, "stew": true})
		else:
			here.spots.append({"kind": kind, "taken": false})
	if Berg.is_cold(sim, place, sim.by_night) and not Berg.is_at(sim, place) and sim.is_warm(now) and "warm" not in had:
		had.append("warm")
		here.spots.append({"kind": "fibre", "taken": false})
	here.extras = had
	sim.dirty = true


static func _pick_seed(sim: Sim, place: String) -> String:
	return sim.new_seed(sim.content.places[place].get("seed_areas", [sim.content.places[place].area]), place)


## A seed from these parts of the island, one the player has never had if there is one. Some plants are found in one
## place first. Once you have been there, they turn up elsewhere too.
static func new_seed(sim: Sim, areas: Array, place: String) -> String:
	var pool: Array = sim.content.plants.keys().filter(func(id: String) -> bool:
		var first: String = sim.content.plants[id].get("first_at", place)
		return sim.content.plants[id].area in areas and (first == place or sim.been_to(first)) and Fleece.grows(sim, id))
	var lying: Array = sim.state.places.get(place, {}).get("spots", []).map(func(s: Dictionary) -> String: return s.kind)
	if Fleece.is_due(sim) and "seed:" + Fleece.COTTON not in lying:
		return "seed:" + Fleece.COTTON
	var fresh := pool.filter(func(id: String) -> bool:
		return not sim.state.bag.seeds.has(id) and "seed:" + id not in lying \
				and not sim.state.home.plants.any(func(p: Dictionary) -> bool: return p.id == id))
	var own := fresh.filter(func(id: String) -> bool: return sim.content.plants[id].get("first_at", "") == place)
	var wanted := Guide.wanted_plants(sim)
	var one_lies: bool = wanted.any(func(id: String) -> bool: return "seed:" + id in lying)
	wanted = wanted.filter(func(id: String) -> bool: return id in pool)
	if own.is_empty() and not one_lies and not wanted.is_empty():  # What an animal waits for must not be a matter of luck. One at a time, and the rest is a surprise.
		return "seed:" + wanted[sim.rng.randi() % wanted.size()]
	var from: Array = pool if fresh.is_empty() else (fresh if own.is_empty() else own)
	return "seed:" + from[sim.rng.randi() % from.size()]


## Where the seedlings of a plant turn up, of the places the player has been to.
static func plant_places(sim: Sim, id: String) -> Array:
	var plant: Dictionary = sim.content.plants[id]
	return sim.content.places.keys().filter(func(place: String) -> bool:
		return Fleece.grows(sim, id) and sim.been_to(place) and plant.area in sim.content.places[place].get("seed_areas", [sim.content.places[place].area]) \
				and plant.get("first_at", place) == place)


## With `now`, the wait for more begins afresh, so that a beach picked bare is never full again on the way back up.
static func take(sim: Sim, place: String, index: int, now: float) -> String:
	var spot: Dictionary = sim.state.places[place].spots[index]
	if spot.taken:
		return ""
	spot.taken = true
	if now >= 0.0:
		sim.state.places[place].refills_utc = now + sim.content.rules.gathering.beach_back_minutes * 60.0
	sim.dirty = true
	var bag: Dictionary = sim.state.bag
	if spot.kind.begins_with("seed:"):
		var id: String = spot.kind.trim_prefix("seed:")
		bag.seeds[id] = int(bag.seeds.get(id, 0)) + 1
		bag.seed_sources[id] = place
	else:
		bag.materials[spot.kind] = int(bag.materials.get(spot.kind, 0)) + Sim.heap(spot)
		bag.material_sources[spot.kind] = place
	return spot.kind


## Whether some of a material lies at a place now, or will by the time anybody looks.
static func has_lying(sim: Sim, place: String, kind: String, now: float) -> bool:
	if kind in Materials.SPECIAL:
		return kind in Stages.lying(sim, place).values()
	var patch := Patches.giving(sim, place, kind)
	if patch != "" and Patches.is_ready(sim, place, patch, now):
		return true
	var there: Dictionary = sim.state.places.get(place, {})
	if there.is_empty() or now >= there.refills_utc:
		return sim._washes_up(place, kind)
	return there.spots.any(func(s: Dictionary) -> bool: return s.kind == kind and not s.taken)


## Where the nearest wood, stone or grass is: {how, place, when}. `how` is "down_here", "here", "pool", "dunes", "heading", "near" or
## "later", and only "later" has a `when`, in words.
static func where_is(sim: Sim, kind: String, now: float) -> Dictionary:
	if kind in Materials.MADE:
		return Refine.where_is(sim, kind, now)
	if kind == Salt.ID:
		return Salt.where_is(sim, now)
	if kind == Fishing.FOR_POT:
		return {"how": "pot_fish", "place": sim.state.crab.place, "when": ""}
	var at := sim.here()
	if sim.ashore and has_lying(sim, at, kind, now):
		return {"how": "down_here", "place": at, "when": ""}
	var landing: String = sim.state.crab.place
	if sim.is_walking():
		landing = sim.state.crab.next_place
		if has_lying(sim, landing, kind, now):
			return {"how": "heading", "place": landing, "when": ""}
	elif has_lying(sim, landing, kind, now):
		return {"how": "here", "place": landing, "when": ""}
	for inland: String in sim.content.further(landing):
		if not sim.is_walking() and sim.been_to(inland) and has_lying(sim, inland, kind, now):
			return {"how": "pool" if inland == "green_pool" else inland, "place": inland, "when": ""}
	var near := sim.content.neighbours(landing)
	if not sim.is_walking():
		for place: String in near:
			if has_lying(sim, place, kind, now):
				return {"how": "near", "place": place, "when": ""}
	var best := Materials.home_of(kind)  # Which may be anywhere on the island.
	if best != "" and has_lying(sim, best, kind, now):
		return {"how": "far", "place": best, "when": ""}
	for place: String in [landing] + near:
		if (sim._washes_up(place, kind) or Patches.giving(sim, place, kind) != "") and (best == "" or _more_at(sim, place, kind, now) < _more_at(sim, best, kind, now)):
			best = place
	return {"how": "later", "place": best, "when": Guide.in_words((_more_at(sim, best, kind, now) - now) / Sim.HOUR, GameClock.hour_of(now))}


## When there will be more of a material at a place.
static func _more_at(sim: Sim, place: String, kind: String, now: float) -> float:
	var patch := Patches.giving(sim, place, kind)
	var grown := Patches.back_at(sim, place, patch) if patch != "" else INF
	var washed: float = sim.state.places.get(place, {}).get("refills_utc", now) if sim._washes_up(place, kind) else INF
	return maxf(now, minf(grown, washed))
