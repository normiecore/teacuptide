class_name Wild
extends RefCounted
## A say over what grows ashore by itself (core/patches.gd). A wild plant can be dug up, and is then in the satchel like any
## other, or cleared for a seed. Long grass can be cleared. Whatever is gone can always be let grow again, so nothing is lost
## for good. What is found at one place only, such as reeds and clay, stays: somebody may need it.
## Where a big tree of the island stood, it is the same once its place has a cutting to spare (Cuttings.TREES): cleared, never dug up.
## On bare ground the player may also set out a plant of their own. It grows there as at home, and from then on it is there to be
## picked from like a wild one.
## Kept in state.wild as {place: {patch: {"t": since when, "grows_utc": when it is back, or null while the ground is bare}}}.
## A plant of the player's own has "own": its id with that, and "grown": true once it is.
## Something of the player's own that stands there is its "thing" (core/outdoors.gd). A plant may grow in that, if it is a pot.
## Whatever isn't in there grows as it always did, so older homes need nothing.

const GRASS := "fibre"


static func ensure(sim: Sim) -> void:
	if not sim.state.get("wild") is Dictionary:
		sim.state.wild = {}


## Whether it is a plant that somebody may want gone or elsewhere, and what it is: a plant's id, GRASS, or "".
static func kind_of(sim: Sim, place: String, id: String) -> String:
	var kind: String = _entry(sim, place, id).get("own", first(place, id))
	return kind if kind == GRASS or sim.content.plants.has(kind) else ""


## What grew there before anybody did anything.
static func first(place: String, id: String) -> String:
	return Patches.AT.get(place, {}).get(id, Cuttings.tree(place, id))


static func is_tree(place: String, id: String) -> bool:
	return Cuttings.tree(place, id) != ""


## Whether the player set out what grows there.
static func is_own(sim: Sim, place: String, id: String) -> bool:
	return _entry(sim, place, id).has("own")


static func _entry(sim: Sim, place: String, id: String) -> Dictionary:
	return sim.state.get("wild", {}).get(place, {}).get(id, {})


## Bare ground, or something still small.
static func is_gone(sim: Sim, place: String, id: String) -> bool:
	if _entry(sim, place, id).has("thing") and not is_own(sim, place, id):
		return false
	return kind_of(sim, place, id) != "" and not _entry(sim, place, id).is_empty() and not _entry(sim, place, id).get("grown", false)


static func is_young(sim: Sim, place: String, id: String) -> bool:
	return _entry(sim, place, id).get("grows_utc") != null


## When it will have grown up, or 0 if nothing is on its way.
static func up_at(sim: Sim, place: String, id: String) -> float:
	return float(_entry(sim, place, id).get("grows_utc", 0.0)) if is_young(sim, place, id) else 0.0


## All that isn't as it was at a place.
static func gone_at(sim: Sim, place: String) -> Array:
	return sim.state.get("wild", {}).get(place, {}).keys().filter(func(id: String) -> bool: return is_gone(sim, place, id) or not Outdoors.thing(sim, place, id).is_empty() and not is_own(sim, place, id))


## What the player has set out and has grown up: {id: the plant}.
static func own_at(sim: Sim, place: String) -> Dictionary:
	var out := {}
	var here: Dictionary = sim.state.get("wild", {}).get(place, {})
	for id: String in here:
		if here[id].get("grown", false) and kind_of(sim, place, id) != "":
			out[id] = here[id].own
	return out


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
	var own := is_own(sim, place, id)
	if kind in ["", GRASS] or not own and (not Outdoors.thing(sim, place, id).is_empty() or is_gone(sim, place, id) or is_tree(place, id)):
		return {}
	var step := _step(sim, place, id)
	step.potted = {"id": kind, "planted_utc": now, "from_place": place, "stage": int(sim.content.rules.growth_stages), "cared_this_stage": false,
		"stage_ready_utc": null, "gift_ready_utc": roundf(maxf(0.0, Patches.back_at(sim, place, id) - now))}
	if is_young(sim, place, id):
		var half := hours(sim, kind) * 1800.0
		var left := maxf(0.0, float(_entry(sim, place, id).grows_utc) - now)
		step.potted.stage = stage(sim, place, id, now)
		step.potted.stage_ready_utc = roundf(left if step.potted.stage == 1 else left - half)
		step.potted.gift_ready_utc = null
	sim.state.bag.potted.append(step.potted)
	sim.state.bag.seed_sources[kind] = place  # So that its name stays known.
	_go(sim, place, id, now)
	return step


## Gives a seed and whatever it was bearing. Of one still growing again there is nothing to have.
static func clear(sim: Sim, place: String, id: String, now: float) -> Dictionary:
	var kind := kind_of(sim, place, id)
	if kind == "" or is_own(sim, place, id) or not Outdoors.thing(sim, place, id).is_empty() or is_gone(sim, place, id) and not is_young(sim, place, id) or is_tree(place, id) and not Cuttings.is_open(sim, place):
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
	if not is_bare(sim, place, id):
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
		_put(sim, place, id, {"t": now, "grows_utc": now + _left(sim, plant)})
	return true


static func is_bare(sim: Sim, place: String, id: String) -> bool:
	return is_gone(sim, place, id) and not is_young(sim, place, id)


## What of the satchel could go into bare ground, or a pot that stands there: [["seed" or "potted", id]]. What grew there anyway comes back by itself.
static func could_plant(sim: Sim, place: String, id: String) -> Array:
	var out := []
	for plant: String in sim.content.plants:
		if plant in Cuttings.IN_WATER or plant == first(place, id) or first(place, id) in Cuttings.IN_WATER:
			continue
		if int(sim.state.bag.seeds.get(plant, 0)) > 0:
			out.append(["seed", plant])
		if MakeSpace.potted(sim, plant) > 0:
			out.append(["potted", plant])
	return out


## One of the player's own goes into bare ground, as far grown as it is.
static func plant(sim: Sim, place: String, id: String, how: String, what: String, now: float) -> Dictionary:
	if not is_bare(sim, place, id) and not Outdoors.is_empty_pot(sim, place, id) or [how, what] not in could_plant(sim, place, id):
		return {}
	var step := _step(sim, place, id)
	step.set_out = how
	var grows := now + float(sim.content.plants[what].grow_hours) * 3600.0
	var it := {"t": now, "own": what, "grows_utc": grows}
	var bag: Dictionary = sim.state.bag
	if how == "seed":
		bag.seeds[what] = int(bag.seeds[what]) - 1
		if bag.seeds[what] == 0:
			bag.seeds.erase(what)
	else:
		step.from = MakeSpace.next_potted(sim, what)
		_take_out(sim, step.from)
		if sim.is_grown(step.from):
			it.merge({"grows_utc": null, "grown": true}, true)
			sim.state.places[place].get_or_add("picked", {})[id] = now + float(step.from.gift_ready_utc if step.from.gift_ready_utc != null else 0.0)
		else:
			it.grows_utc = now + _left(sim, step.from)
	step.what = what
	if step.was.has("thing"):
		it.thing = step.was.thing
	_put(sim, place, id, it)
	return step


## Seconds a plant from the satchel still has to grow.
static func _left(sim: Sim, plant: Dictionary) -> float:
	var half := float(sim.content.plants[plant.id].grow_hours) * 1800.0
	return half * maxi(0, 1 - int(plant.stage)) + clampf(float(plant.stage_ready_utc if plant.stage_ready_utc != null else 0.0), 0.0, half)


static func can_put_back(sim: Sim, place: String, id: String) -> bool:
	return is_bare(sim, place, id) and MakeSpace.potted(sim, kind_of(sim, place, id)) > 0


## As if it had never been done, unless what came of it has been used since.
static func undo(sim: Sim, step: Dictionary) -> bool:
	var bag: Dictionary = sim.state.bag
	var kind := kind_of(sim, step.place, step.id)
	if not Outdoors.undo(sim, step):
		return false
	if step.has("set_out"):
		if _entry(sim, step.place, step.id).get("own", "") != step.what:
			return false
		if step.set_out == "seed":
			bag.seeds[step.what] = int(bag.seeds.get(step.what, 0)) + 1
		else:
			bag.potted.append(step.from)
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


## Bare from now on, but for the pot it grew in.
static func _go(sim: Sim, place: String, id: String, now: float, in_pot := true) -> void:
	var pot := Outdoors.thing(sim, place, id)
	_put(sim, place, id, {"t": now, "grows_utc": null}.merged({"thing": pot} if in_pot and not pot.is_empty() else {}))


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
				if is_own(sim, place, id):
					_entry(sim, place, id).merge({"grows_utc": null, "grown": true}, true)
					sim.dirty = true
				else:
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
		if state.wild[place] is Dictionary:
			for it: Variant in state.wild[place].values():
				if it is Dictionary and it.has("thing") and not Mend.is_number(it.get("t")):  # What stands there is worth more than when it was put there.
					said.append("wild.%s.t" % place)
					it.t = 0.0
		Mend._keep(state.wild[place], "wild." + place, said, func(v: Variant) -> bool: return v is Dictionary and Mend.is_number(v.get("t")))
		for id: String in state.wild[place]:
			var it: Dictionary = state.wild[place][id]
			if it.get("grows_utc") != null and not Mend.is_number(it.grows_utc):
				said.append("wild.%s.%s" % [place, id])
				it.grows_utc = null
			if it.has("own") and not (it.own is String and it.get("grown", true) is bool and (it.get("grown", false) or it.get("grows_utc") != null)):
				said.append("wild.%s.%s.own" % [place, id])
				it.erase("own")
				it.erase("grown")
				it.grows_utc = null
			Outdoors.mend(it, "wild.%s.%s" % [place, id], said)
