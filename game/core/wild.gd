class_name Wild
extends RefCounted
## A say over what grows ashore by itself (core/patches.gd). A wild plant can be dug up, and is then in the satchel like any
## other, or cleared for a seed. Long grass can be cleared. Whatever is gone can always be let grow again, so nothing is lost
## for good. What is found at one place only, such as reeds and clay, stays: somebody may need it.
## Kept in state.wild as {place: {patch: {"t": since when, "grows_utc": when it is back, or null while the ground is bare}}}.
## Whatever isn't in there grows as it always did, so older homes need nothing.

const GRASS := "fibre"


static func ensure(sim: Sim) -> void:
	if not sim.state.get("wild") is Dictionary:
		sim.state.wild = {}


## Whether it is a plant that somebody may want gone or elsewhere, and what it is: a plant's id, GRASS, or "".
static func kind_of(sim: Sim, place: String, id: String) -> String:
	var kind: String = Patches.AT.get(place, {}).get(id, "")
	return kind if kind == GRASS or sim.content.plants.has(kind) else ""


static func _entry(sim: Sim, place: String, id: String) -> Dictionary:
	return sim.state.get("wild", {}).get(place, {}).get(id, {})


## Bare ground, or something still small.
static func is_gone(sim: Sim, place: String, id: String) -> bool:
	return kind_of(sim, place, id) != "" and not _entry(sim, place, id).is_empty()


static func is_young(sim: Sim, place: String, id: String) -> bool:
	return _entry(sim, place, id).get("grows_utc") != null


## All that isn't as it was at a place.
static func gone_at(sim: Sim, place: String) -> Array:
	return sim.state.get("wild", {}).get(place, {}).keys().filter(func(id: String) -> bool: return is_gone(sim, place, id))


## 0 for a seedling and 1 for one half grown.
static func stage(sim: Sim, place: String, id: String, now: float) -> int:
	var it := _entry(sim, place, id)
	return 1 if it.get("grows_utc") != null and float(it.grows_utc) - now < hours(sim, kind_of(sim, place, id)) * 1800.0 else 0


## As long as at home. Grass is as quick as it is after cutting.
static func hours(sim: Sim, kind: String) -> float:
	return Patches.back(sim) / 3600.0 if kind == GRASS else float(sim.content.plants[kind].grow_hours)


# --- What can be done ---------------------------------------------------------------------------------------------
# Each returns what `undo` needs to set it right again, or {} if it couldn't be done.


## Into the satchel, as it stands.
static func dig_up(sim: Sim, place: String, id: String, now: float) -> Dictionary:
	var kind := kind_of(sim, place, id)
	if kind in ["", GRASS] or is_gone(sim, place, id):
		return {}
	var step := _step(sim, place, id)
	step.potted = {"id": kind, "planted_utc": now, "from_place": place, "stage": int(sim.content.rules.growth_stages), "cared_this_stage": false,
		"stage_ready_utc": null, "gift_ready_utc": roundf(maxf(0.0, Patches.back_at(sim, place, id) - now))}
	sim.state.bag.potted.append(step.potted)
	sim.state.bag.seed_sources[kind] = place  # So that its name stays known.
	_go(sim, place, id, now)
	return step


## Gives a seed and whatever it was bearing. Of one still growing again there is nothing to have.
static func clear(sim: Sim, place: String, id: String, now: float) -> Dictionary:
	var kind := kind_of(sim, place, id)
	if kind == "" or is_gone(sim, place, id) and not is_young(sim, place, id):
		return {}
	var step := _step(sim, place, id)
	step.got = {}
	var bag: Dictionary = sim.state.bag
	if not is_gone(sim, place, id):
		var ripe := Patches.is_ready(sim, place, id, now)
		if kind == GRASS and ripe:
			step.got.materials = int(sim.content.rules.gathering.patch_gives[kind])
			bag.material_sources[kind] = place
		elif kind != GRASS:
			step.got.seeds = 1
			bag.seed_sources[kind] = place
			if ripe:
				step.got.gifts = 1
				Colours.learn(sim, kind)
		for pocket: String in step.got:
			bag[pocket][kind] = int(bag[pocket].get(kind, 0)) + int(step.got[pocket])
	_go(sim, place, id, now)
	return step


static func let_grow(sim: Sim, place: String, id: String, now: float) -> bool:
	if not is_gone(sim, place, id) or is_young(sim, place, id):
		return false
	_put(sim, place, id, {"t": now, "grows_utc": now + hours(sim, kind_of(sim, place, id)) * 3600.0})
	return true


## One of the kind out of the satchel, the most grown first.
static func put_back(sim: Sim, place: String, id: String, now: float) -> bool:
	var kind := kind_of(sim, place, id)
	if not can_put_back(sim, place, id):
		return false
	var plant := MakeSpace.next_potted(sim, kind)
	_take_out(sim, plant)
	if sim.is_grown(plant):
		_forget(sim, place, id)
		sim.state.places[place].get_or_add("picked", {})[id] = now + float(plant.gift_ready_utc if plant.gift_ready_utc != null else 0.0)
	else:
		var half := hours(sim, kind) * 1800.0
		var left := half * maxi(0, 1 - int(plant.stage)) + clampf(float(plant.stage_ready_utc if plant.stage_ready_utc != null else 0.0), 0.0, half)
		_put(sim, place, id, {"t": now, "grows_utc": now + left})
	return true


static func can_put_back(sim: Sim, place: String, id: String) -> bool:
	return is_gone(sim, place, id) and not is_young(sim, place, id) and MakeSpace.potted(sim, kind_of(sim, place, id)) > 0


## As if it had never been done, unless what came of it has been used since.
static func undo(sim: Sim, step: Dictionary) -> bool:
	var bag: Dictionary = sim.state.bag
	var kind := kind_of(sim, step.place, step.id)
	if step.has("potted"):
		if not bag.potted.any(func(p: Dictionary) -> bool: return is_same(p, step.potted)):
			return false
		_take_out(sim, step.potted)
	var got: Dictionary = step.get("got", {})
	if got.keys().any(func(pocket: String) -> bool: return int(bag[pocket].get(kind, 0)) < int(got[pocket])):
		return false
	for pocket: String in got:
		bag[pocket][kind] = int(bag[pocket][kind]) - int(got[pocket])
		if bag[pocket][kind] == 0 and pocket != "materials":
			bag[pocket].erase(kind)
	if step.was.is_empty():
		_forget(sim, step.place, step.id)
	else:
		_put(sim, step.place, step.id, step.was)
	sim.dirty = true
	return true


static func _step(sim: Sim, place: String, id: String) -> Dictionary:
	return {"place": place, "id": id, "was": _entry(sim, place, id).duplicate()}


static func _go(sim: Sim, place: String, id: String, now: float) -> void:
	_put(sim, place, id, {"t": now, "grows_utc": null})


static func _put(sim: Sim, place: String, id: String, it: Dictionary) -> void:
	ensure(sim)
	sim.state.wild.get_or_add(place, {})[id] = it
	sim.dirty = true


static func _forget(sim: Sim, place: String, id: String) -> void:
	var here: Dictionary = sim.state.wild.get(place, {})
	here.erase(id)
	if here.is_empty():
		sim.state.wild.erase(place)
	sim.dirty = true


## This very one. Two may be alike in everything.
static func _take_out(sim: Sim, plant: Dictionary) -> void:
	var bag: Array = sim.state.bag.potted
	bag.remove_at(bag.find_custom(func(p: Dictionary) -> bool: return is_same(p, plant)))


# --- Time and saving ----------------------------------------------------------------------------------------------


## Call now and then. What has grown up is as it was before. Returns the places where something has.
static func look_after(sim: Sim, now: float) -> Array:
	var out := []
	for place: String in sim.state.get("wild", {}).keys():
		for id: String in gone_at(sim, place):
			if is_young(sim, place, id) and now >= float(_entry(sim, place, id).grows_utc):
				_forget(sim, place, id)
				sim.state.places.get(place, {}).get("picked", {}).erase(id)  # Grown up, it bears.
				if place not in out:
					out.append(place)
	return out


## The phone's clock went backwards.
static func shift(sim: Sim, by: float) -> void:
	for place: Dictionary in sim.state.get("wild", {}).values():
		for it: Dictionary in place.values():
			if it.get("grows_utc") != null:
				it.grows_utc += by


## Places and plants from a newer build are kept as they are.
static func mend(state: Dictionary, said: PackedStringArray) -> void:
	if not state.wild is Dictionary:
		said.append("wild")
		state.wild = {}
	Mend._keep(state.wild, "wild", said, func(v: Variant) -> bool: return v is Dictionary)
	for place: String in state.wild:
		Mend._keep(state.wild[place], "wild." + place, said, func(v: Variant) -> bool: return v is Dictionary and Mend.is_number(v.get("t")))
		for id: String in state.wild[place]:
			var it: Dictionary = state.wild[place][id]
			if it.get("grows_utc") != null and not Mend.is_number(it.grows_utc):
				said.append("wild.%s.%s" % [place, id])
				it.grows_utc = null
