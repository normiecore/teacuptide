class_name Revive
extends RefCounted
## How far a place has come back to life, and what somebody planted there. world/dunes.gd draws it, and asks nothing else.
## Kept in state.revive as {place: {"step": 0 to 3, "since_utc": when it got there, "planted": {spot: {"id": plant, "t": when}}}}.

const LAST := 3
const NAMES := ["bare", "first shoots", "growing", "thriving"]


## A save from before there was such a place gets an empty one, and stays as it was otherwise.
static func ensure(sim: Sim, place: String) -> Dictionary:
	if not sim.state.get("revive") is Dictionary:
		sim.state.revive = {}
	var all: Dictionary = sim.state.revive
	if not all.has(place):
		all[place] = {"step": 0, "since_utc": null, "planted": {}}
	return all[place]


static func step(sim: Sim, place: String) -> int:
	return clampi(int(sim.state.get("revive", {}).get(place, {}).get("step", 0)), 0, LAST)


## It never goes back: a place that was looked after stays as it was left.
static func set_step(sim: Sim, place: String, to: int, now: float) -> void:
	var it := ensure(sim, place)
	if to <= int(it.step):
		return
	it.step = mini(to, LAST)
	it.since_utc = now
	sim.dirty = true


## What stands in the beds: {spot: {"id", "t"}}.
static func planted(sim: Sim, place: String) -> Dictionary:
	return sim.state.get("revive", {}).get(place, {}).get("planted", {})


static func plant(sim: Sim, place: String, spot: String, id: String, now: float) -> void:
	ensure(sim, place).planted[spot] = {"id": id, "t": now}
	sim.dirty = true


## How big one of them is: 0 seedling, 1 young, 2 grown.
static func stage(sim: Sim, plant_: Dictionary, now: float) -> int:
	if plant_.has("stage"):
		return clampi(int(plant_.stage), 0, 2)
	var hours: float = sim.content.plants.get(plant_.id, {}).get("grow_hours", 24.0)
	var k := (now - float(plant_.t)) / 3600.0 / hours * Fields.pace(sim, Swamp.PLACE, plant_.id)
	return 2 if k >= 1.0 else (1 if k >= 0.5 else 0)


# --- What brings it back ----------------------------------------------------------------------------------------------
## The first three steps come from what stands in the beds, all of it grown: how many, how many kinds, and for the last
## something for the bees and something tall enough to give shade. The step is kept, so anything can be dug up again.

const NEEDS := [
	{"grown": 2},
	{"grown": 4, "kinds": 3},
	{"grown": 6, "kinds": 4, "flower": 1, "shade": 1},
]
const TAGS := {"flower": ["flower", "nectar"], "shade": ["tall", "tree"]}
const HARDY := ["beach", "headland"]  ## Where plants come from that stand the wind. The others wait until there is shelter,
const SHELTER := 2  ## which is from this step on.
const WATERED := 0.25  ## Of what is left of a stage, as at home.


static func suits(sim: Sim, place: String, id: String) -> bool:
	return sim.content.plants.has(id) and id not in Cuttings.IN_WATER and (sim.content.plants[id].area in HARDY or step(sim, place) >= SHELTER)


static func grown(sim: Sim, place: String, now: float) -> Array:
	return Fields.grown(sim, place, now) + planted(sim, place).values().filter(func(p: Dictionary) -> bool: return sim.content.plants.has(p.id) and stage(sim, p, now) == 2)


## What the next step waits for: [{what, have, need}], or nothing once it thrives.
static func wants(sim: Sim, place: String, now: float) -> Array:
	var at := step(sim, place)
	if at >= LAST:
		return []
	var up := grown(sim, place, now)
	var kinds := {}
	for p: Dictionary in up:
		kinds[p.id] = true
	var out := []
	for what: String in NEEDS[at]:
		var have := up.size() if what == "grown" else kinds.size()
		if TAGS.has(what):
			have = up.filter(func(p: Dictionary) -> bool: return (sim.content.plants[p.id].tags as Array).any(func(t: String) -> bool: return t in TAGS[what])).size()
		out.append({"what": what, "have": mini(have, int(NEEDS[at][what])), "need": int(NEEDS[at][what])})
	return out


## What has grown up out there for the first time is written down, as it is at home. Under a name of its own, because
## somebody may ask for one at home (core/deeds.gd).
static func _note_grown(sim: Sim, place: String, now: float) -> void:
	var up := {}
	for p: Dictionary in grown(sim, place, now):
		up[p.id] = true
	if up.is_empty():
		return
	for e: Dictionary in sim.state.events:
		if e.type in ["grown", "grown_out"]:
			up.erase(e.id)
	for id: String in up:
		sim._event("grown_out", id, now)


## Call about once a second. Returns the places that have got further.
static func look_after(sim: Sim, now: float) -> Array:
	var out := []
	for place: String in sim.state.get("revive", {}):
		_note_grown(sim, place, now)
		while step(sim, place) < LAST and wants(sim, place, now).all(func(w: Dictionary) -> bool: return w.have >= w.need):
			set_step(sim, place, step(sim, place) + 1, now)
			sim._event("revived", "%s:%d" % [place, step(sim, place)], now)
			if place == "dunes" and step(sim, place) == LAST:
				Named.do(sim, "marram", "way", now)  # There is shelter now for whoever used to live there.
			if place not in out:
				out.append(place)
	return out


# --- The beds ---------------------------------------------------------------------------------------------------------


## Puts in a seed, or a plant that was dug up and is in the satchel.
static func put_in(sim: Sim, place: String, spot: String, kind: String, id: String, now: float) -> bool:
	if planted(sim, place).has(spot) or not suits(sim, place, id):
		return false
	var bag: Dictionary = sim.state.bag
	if kind == "seed":
		if int(bag.seeds.get(id, 0)) < 1:
			return false
		bag.seeds[id] = int(bag.seeds[id]) - 1
		if bag.seeds[id] == 0:
			bag.seeds.erase(id)
		plant(sim, place, spot, id, now)
		planted(sim, place)[spot].from = bag.seed_sources.get(id, sim.state.crab.place)
		return true
	var was := MakeSpace.next_potted(sim, id)
	if was.is_empty():
		return false
	bag.potted.remove_at(bag.potted.find_custom(func(p: Dictionary) -> bool: return is_same(p, was)))
	var half := _half(sim, place, id)
	var left := half if was.stage_ready_utc == null else clampf(float(was.stage_ready_utc) / Fields.pace(sim, place, id), 0.0, half)
	plant(sim, place, spot, id, now - half * mini(int(was.stage), 2) - (half - left if int(was.stage) < 2 else 0.0))
	var here: Dictionary = planted(sim, place)[spot]
	here.from = was.get("from_place", place)
	if was.get("cared_this_stage", false):
		here.cared = stage(sim, here, now)
	if was.get("gift_ready_utc") != null:
		here.gift_utc = now + float(was.gift_ready_utc) / Fields.pace(sim, place, id)
	return true


## Whether something stands there that this build knows. A newer one may have put in more, and that is left alone.
static func _known(sim: Sim, p: Dictionary) -> bool:
	return sim.content.plants.has(p.get("id", ""))


## Seconds in each of its two stages. These beds keep the pace of the others in the circle (core/fields.gd).
static func _half(sim: Sim, place: String, id: String) -> float:
	return float(sim.content.plants[id].grow_hours) * 1800.0 / Fields.pace(sim, place, id)


static func can_water(sim: Sim, place: String, spot: String, now: float) -> bool:
	var p: Dictionary = planted(sim, place).get(spot, {})
	return _known(sim, p) and stage(sim, p, now) < 2 and int(p.get("cared", -1)) < stage(sim, p, now)


## Seconds until what stands there is bigger, or bears again.
static func waits(sim: Sim, place: String, spot: String, now: float) -> float:
	var p: Dictionary = planted(sim, place)[spot]
	var at := stage(sim, p, now)
	return float(p.get("gift_utc", now)) - now if at == 2 else _half(sim, place, p.id) * (at + 1) - (now - float(p.t))


## Works once in each stage.
static func water(sim: Sim, place: String, spot: String, now: float) -> bool:
	if not can_water(sim, place, spot, now):
		return false
	var p: Dictionary = planted(sim, place)[spot]
	var at := stage(sim, p, now)
	p.t = float(p.t) - WATERED * maxf(0.0, _half(sim, place, p.id) * (at + 1) - (now - float(p.t)))
	p.cared = at
	sim.dirty = true
	return true


static func has_gift(sim: Sim, place: String, spot: String, now: float) -> bool:
	var p: Dictionary = planted(sim, place).get(spot, {})
	return _known(sim, p) and stage(sim, p, now) == 2 and now >= float(p.get("gift_utc", 0.0))


## How many a grown one gives there at a time, in every bed of the place.
static func yields(sim: Sim, place: String) -> int:
	return 2 if step(sim, place) >= LAST else 1


## Picks what a grown one offers, and one more once the whole place thrives. Returns {gift, seed, n} or nothing.
static func pick(sim: Sim, place: String, spot: String, now: float) -> Dictionary:
	if not has_gift(sim, place, spot, now):
		return {}
	var p: Dictionary = planted(sim, place)[spot]
	var bag: Dictionary = sim.state.bag
	var n := yields(sim, place)
	bag.gifts[p.id] = int(bag.gifts.get(p.id, 0)) + n
	var with_seed: bool = int(bag.seeds.get(p.id, 0)) < sim.content.rules.harvest_seed_only_if_holding_fewer_than
	if with_seed:
		bag.seeds[p.id] = int(bag.seeds.get(p.id, 0)) + 1
		bag.seed_sources[p.id] = place
	Colours.learn(sim, p.id)
	p.gift_utc = now + float(sim.content.plants[p.id].bear_hours) * 3600.0 / Fields.pace(sim, place, p.id)
	sim.dirty = true
	return {"gift": p.id, "seed": with_seed, "n": n}


## These beds are worked together, as a row of a field is: the same seed goes into the one that was meant and then every
## other empty one, as far as they last. Returns the beds it went into.
static func sow_all(sim: Sim, place: String, spots: Array, first: String, id: String, now: float) -> Array:
	return ([first] + spots.filter(func(s: String) -> bool: return s != first)).filter(func(s: String) -> bool: return put_in(sim, place, s, "seed", id, now))


## Everything ripe. Returns {spot: what `pick` gave}.
static func pick_all(sim: Sim, place: String, now: float) -> Dictionary:
	var out := {}
	for spot: String in planted(sim, place):
		var got := pick(sim, place, spot, now)
		if not got.is_empty():
			out[spot] = got
	return out


## Back into the satchel as it is. The place stays as far as it has come.
static func dig_up(sim: Sim, place: String, spot: String, now: float) -> String:
	var p: Dictionary = planted(sim, place).get(spot, {})
	if not _known(sim, p):
		return ""
	var at := stage(sim, p, now)
	var up := at >= 2
	var slower := Fields.pace(sim, place, p.id)
	sim.state.bag.potted.append({"id": p.id, "planted_utc": float(p.t), "from_place": p.get("from", place), "stage": at, "cared_this_stage": int(p.get("cared", -1)) >= at,
		"stage_ready_utc": null if up else roundf(maxf(0.0, _half(sim, place, p.id) * (at + 1) - (now - float(p.t))) * slower),
		"gift_ready_utc": roundf(maxf(0.0, float(p.get("gift_utc", 0.0)) - now) * slower) if up else null})
	planted(sim, place).erase(spot)
	sim.dirty = true
	return p.id


## The phone's clock went backwards.
static func shift(sim: Sim, by: float) -> void:
	for it: Dictionary in sim.state.get("revive", {}).values():
		if it.since_utc != null:
			it.since_utc += by
		for p: Dictionary in it.planted.values():
			p.t += by
			if p.has("gift_utc"):
				p.gift_utc += by
