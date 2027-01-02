class_name Fishing
extends RefCounted
## The rod with the teacup comes off its foot and goes along in the bag, with a small bucket. Ashore it can be cast
## wherever there is water, and who bites depends on the place, the light, the time of year and a little luck. Who lives
## where is under "caught" in data/wildlife.json. Everybody can be met by anybody who goes on looking: after a few in a row
## that were known already, the next one is new wherever somebody new is left. Nobody caught is ever eaten, sold or lost.
## They go back in the water or home in the bucket, to live in the crab's shell (play/pastimes/sea_life.gd).
## Saved in state.fishing as {"along": whether the rod is in the bag, "bucket": [{id, cm, place, light, t}], "best": {id:
## the largest so far}, "first": {id: where and when}, "dry": how many in a row were known, "n": how many ever, "told", and
## "giant" who is in their arms, {} for nobody, "hauled" {id: the longest that was carried home}, and "pail", "tub", "net", "far" (the longer rod) and "strong" (the one with copper on it): whether they were made}.

const PART := "fishing"  ## Its turn in core/unfold.gd.
const ROOM := 3  ## What the small bucket holds,
const PAIL_ROOM := 6  ## the wooden pail, which is made once the bucket has been full,
const TUB_ROOM := 10  ## and the tub, once the pail has been.
## What can be made to go fishing with, once the bucket was too small, somebody was seen in a rock pool, or a ring lay further
## out than the rod reaches. `far` and `net` are also what a spot and a fish ask for ("with" in data/wildlife.json).
const GEAR := {"pail": {"planks": 3}, "net": {"driftwood": 2, "fibre": 6}, "far": {"planks": 2, "rope": 1}, "tub": {"planks": 4, "copper": 2}, "strong": {"planks": 2, "rope": 1, "copper": 3}}
const ASKED_BY := {"pail": "full", "net": "small", "far": "far", "tub": "full_pail", "strong": "heavy"}  ## What of `told` makes them worth making,
const AFTER := {"tub": "pail", "strong": "far"}  ## and what has to be made before.
const SMALL_AFTER := 3  ## Catches until somebody stirs in the rock pools,
const FAR_AFTER := 8  ## until rings show further out,
const HEAVY_AFTER := 16  ## and until somebody heavy is thought of, if none has been on the line before.
const SEA := "sea"  ## Where the strong rod is cast: off the crab's back, while it walks.
const DEEP := "deep"  ## Out in the boat, once it has a sail (core/sail_boat.gd).
const STRONGER := 0.4  ## How much of the way to their longest the strong rod brings those who grow to a metre and more,
const HEAVIER := 0.5  ## and how often. The others are as they always were, so that there are still some who go in a bucket.
const LARGE := 60.0  ## From this length on, in centimetres, one takes two places,
const TOO_LARGE := 100.0  ## and from this one it doesn't go in at all, unless it curls up.
const DRY := 4
const LUCKY := 0.45  ## How often being quick at a pull brings somebody more unusual.
const TAIL := 0.35  ## Most are of a middling size.
const OUT_AT_ONCE := 3  ## Rings on the water of one place.


static func ensure(sim: Sim) -> void:
	if not sim.state.get("fishing") is Dictionary:
		sim.state.fishing = {}
	sim.state.fishing.merge({"along": false, "bucket": [], "best": {}, "first": {}, "dry": 0, "n": 0, "told": {}, "pail": false, "net": false, "far": false, "tub": false, "strong": false, "giant": {}, "hauled": {}})


static func of(sim: Sim) -> Dictionary:
	if not sim.state.has("fishing"):
		ensure(sim)
	return sim.state.fishing


## Whether the player knows that the rod comes off.
static func is_open(sim: Sim) -> bool:
	return Unfold.knows(sim, PART)


static func is_along(sim: Sim) -> bool:
	return bool(of(sim).along)


static func take_along(sim: Sim, along := true) -> void:
	of(sim).along = along
	sim.dirty = true


# --- Who can be caught ------------------------------------------------------------------------------------------------


static func is_fish(id: String) -> bool:
	return Wildlife.all().get(id, {}).has("caught")


static func all() -> Array:
	return Wildlife.all().keys().filter(is_fish)


## `secret` is the name of a hidden spot, or "far" or "net". Whoever lives in a place can also be met further out, but a net
## in a rock pool only finds those who live there.
static func fits(id: String, place: String, light: String, secret := "") -> bool:
	var c: Dictionary = Wildlife.all()[id].caught
	if c.has("secret"):
		return c.secret == secret and light in c.get("light", [light])
	if c.has("with") or secret == "net":
		if c.get("with", "") != secret:
			return false
	return c.where.any(func(w: Dictionary) -> bool: return Wildlife.fits(w, place, light))


## Who is at the other end: {id, cm}, or nothing where nobody lives. `n` tells one cast from the next, so that whoever goes
## away and comes back finds the same shadow under the same ring. `least` asks for somebody at least that long.
static func plan(sim: Sim, place: String, spot: int, light: String, now: float, n: int, secret := "", least := 0.0) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = hash("fish %s %s %d %d %s %d %d" % [sim.state.save_id, place, spot, Wildlife.tides_since(now), light, n, int(least)])
	var can := all().filter(func(id: String) -> bool: return fits(id, place, light, secret) and longest(id) >= least)
	if secret != "" and r.randf() < 0.75:
		var own := can.filter(func(id: String) -> bool: return Wildlife.all()[id].caught.has("secret") or Wildlife.all()[id].caught.has("with"))
		can = own if not own.is_empty() else can
	if can.is_empty():
		return {}
	var fresh := can.filter(func(id: String) -> bool: return not Wildlife.has_met(sim, id))
	if int(of(sim).dry) >= DRY and not fresh.is_empty():
		can = fresh
	var weight := func(id: String) -> float: return Wildlife.OFTEN[Wildlife.all()[id].often] * Season.favours(now, Wildlife.all()[id])
	if least > 0.0:  # Somebody quick was asked for, so whoever is everywhere stands back.
		weight = func(id: String) -> float: return sqrt(Wildlife.OFTEN[Wildlife.all()[id].often])
	var at: float = r.randf() * can.map(weight).reduce(func(a: float, b: float) -> float: return a + b, 0.0)
	var who: String = can[-1]
	for id: String in can:
		at -= weight.call(id)
		if at <= 0.0:
			who = id
			break
	return {"id": who, "cm": maxf(size(who, r, STRONGER if has(sim, "strong") and longest(who) >= TOO_LARGE and r.randf() < HEAVIER else 0.0), least)}


## In whole centimetres. Middling ones are likeliest, and a very long one is something to tell.
static func size(id: String, r: RandomNumberGenerator, more := 0.0) -> float:
	var cm: Array = Wildlife.all()[id].caught.cm
	var k := lerpf(r.randf(), (r.randf() + r.randf() + r.randf()) / 3.0, 1.0 - TAIL)
	return roundf(lerpf(float(cm[0]), float(cm[1]), lerpf(k, 1.0, more)))


static func longest(id: String) -> float:
	return float(Wildlife.all()[id].caught.cm[1])


## The line was drawn in just as somebody pulled. Now and then it is somebody more unusual than the shadow looked, never smaller.
static func quicker(sim: Sim, was: Dictionary, place: String, spot: int, light: String, now: float, n: int, secret := "") -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = hash("quick %s %d %d" % [sim.state.save_id, spot, n])
	if was.is_empty() or Wildlife.all()[was.id].often == "rare" or r.randf() >= LUCKY:
		return was
	var other := plan(sim, place, spot, light, now, n, secret, float(was.cm))
	return was if other.is_empty() else other


# --- Caught -----------------------------------------------------------------------------------------------------------


## It has been held up. That is what counts for the book, wherever it goes next. Returns {first, largest}.
static func caught(sim: Sim, fish: Dictionary, now: float) -> Dictionary:
	var it := of(sim)
	var id: String = fish.id
	var met := Wildlife.meet(sim, id, 0, now)
	var here := {"cm": fish.cm, "place": fish.place, "light": fish.light, "t": now}
	var out := {"first": not it.first.has(id), "largest": it.best.has(id) and float(fish.cm) > float(it.best[id].cm)}
	if out.first:
		it.first[id] = {"place": fish.place, "light": fish.light, "t": now}
	if out.first or out.largest:
		it.best[id] = here
	it.dry = 0 if met.first else int(it.dry) + 1
	it.n = int(it.n) + 1
	if float(fish.cm) >= TOO_LARGE and not can_go_in(fish) or int(it.n) >= HEAVY_AFTER:
		it.told.heavy = true
	sim.dirty = true
	return out


static func takes(fish: Dictionary) -> int:
	return 2 if float(fish.cm) >= LARGE else 1


## Whether it would go in an empty one.
static func can_go_in(fish: Dictionary) -> bool:
	return float(fish.cm) < TOO_LARGE or Wildlife.all().get(fish.id, {}).get("caught", {}).get("curls", false)


static func bucket(sim: Sim) -> Array:
	return of(sim).bucket


static func filled(sim: Sim) -> int:
	return bucket(sim).reduce(func(sum: int, f: Dictionary) -> int: return sum + takes(f), 0)


static func has(sim: Sim, gear: String) -> bool:
	return bool(of(sim)[gear])


static func room(sim: Sim) -> int:
	return TUB_ROOM if has(sim, "tub") else PAIL_ROOM if has(sim, "pail") else ROOM


## Which of the three it is carried in: 0 the small bucket, 1 the pail, 2 the tub.
static func vessel(sim: Sim) -> int:
	return 2 if has(sim, "tub") else int(has(sim, "pail"))


static func is_wanted(sim: Sim, gear: String) -> bool:
	return not has(sim, gear) and of(sim).told.has(ASKED_BY[gear]) and (not AFTER.has(gear) or has(sim, AFTER[gear]))


## What to offer next: something there is enough for, before something there isn't. "" for nothing.
static func offer(sim: Sim) -> String:
	var wanted := GEAR.keys().filter(func(g: String) -> bool: return is_wanted(sim, g))
	for g: String in wanted:
		if needs(sim, g).is_empty():
			return g
	return wanted[0] if not wanted.is_empty() else ""


## What it still needs: {material: how many more}. Empty once it can be made.
static func needs(sim: Sim, gear: String) -> Dictionary:
	var out := {}
	for m: String in GEAR[gear]:
		var short := int(GEAR[gear][m]) - Carry.at_hand(sim, m)
		if short > 0:
			out[m] = short
	return out


## Whoever is in the bucket is in the pail afterwards.
static func make(sim: Sim, gear: String) -> bool:
	if not is_wanted(sim, gear) or not needs(sim, gear).is_empty():
		return false
	for m: String in GEAR[gear]:
		sim.state.bag.materials[m] = int(sim.state.bag.materials[m]) - int(GEAR[gear][m])
	of(sim)[gear] = true
	sim.dirty = true
	return true


const FOR_POT := "pot_fish"  ## In state.bag.materials, whichever kind it was.
const EATEN := ["sand_whiting", "yellowfin_bream", "sea_mullet", "luderick", "yellowtail_scad"]  ## Everyday kinds, all common. None is anybody in the stories.


## Those in the bucket that could go in the pot, the largest of each kind. Nothing ever says so but the bucket itself, to
## somebody who has cooked before.
static func for_pot(sim: Sim) -> Array:
	var out := {}
	for fish: Dictionary in known_in_bucket(sim):
		if fish.id in EATEN and (not out.has(fish.id) or float(fish.cm) > float(out[fish.id].cm)):
			out[fish.id] = fish
	return out.values() if sim.seen("cooked") else []


static func put_by(sim: Sim, fish: Dictionary) -> bool:
	var i := bucket(sim).find_custom(func(f: Variant) -> bool: return is_same(f, fish))
	if i < 0 or fish.id not in EATEN:
		return false
	let_go(sim, i)
	var bag: Dictionary = sim.state.bag
	bag.materials[FOR_POT] = int(bag.materials.get(FOR_POT, 0)) + 1
	bag.material_sources[FOR_POT] = sim.here()
	sim.dirty = true
	return true


static func has_room(sim: Sim, fish: Dictionary) -> bool:
	return filled(sim) + takes(fish) <= room(sim)


static func keep(sim: Sim, fish: Dictionary, now: float) -> bool:
	if not can_go_in(fish) or not has_room(sim, fish):
		return false
	bucket(sim).append({"id": fish.id, "cm": fish.cm, "place": fish.place, "light": fish.light, "t": now})
	sim.dirty = true
	return true


## One goes out of the bucket again, and is returned.
static func let_go(sim: Sim, i: int) -> Dictionary:
	sim.dirty = true
	return bucket(sim).pop_at(i) if i >= 0 and i < bucket(sim).size() else {}


# --- Too long for any bucket ------------------------------------------------------------------------------------------


## Who is in the player's arms: {id, cm, place, light, t}, or nothing. Somebody only a newer build knows waits unseen.
static func giant(sim: Sim) -> Dictionary:
	var one: Dictionary = of(sim).giant
	return one if is_fish(one.get("id", "")) else {}


## Whether this one could be carried home, if nobody else is in their arms.
static func is_giant(fish: Dictionary) -> bool:
	return not can_go_in(fish) and fish.get("place", "") not in [SEA, DEEP]


static func can_carry(sim: Sim, fish: Dictionary) -> bool:
	return is_giant(fish) and of(sim).giant.is_empty() and not SeaFinds.in_arms(sim)


static func carry(sim: Sim, fish: Dictionary, now: float) -> bool:
	if not can_carry(sim, fish):
		return false
	of(sim).giant = {"id": fish.id, "cm": fish.cm, "place": fish.place, "light": fish.light, "t": now}
	sim.dirty = true
	return true


static func put_giant_back(sim: Sim) -> void:
	of(sim).giant = {}
	sim.dirty = true


## They are home. Returns who it was, or nothing.
static func giant_home(sim: Sim) -> Dictionary:
	var one := giant(sim)
	if one.is_empty():
		return {}
	of(sim).hauled[one.id] = maxf(float(of(sim).hauled.get(one.id, 0.0)), float(one.cm))
	put_giant_back(sim)
	return one


## Those a build knows. A newer one may have put somebody in who isn't drawn here yet, and they wait in it.
static func known_in_bucket(sim: Sim) -> Array:
	return bucket(sim).filter(func(f: Dictionary) -> bool: return is_fish(f.id))


## Whether anything stirs in the rock pools, or further out than the rod reaches. Not before a few have been caught.
static func shows(sim: Sim, gear: String) -> bool:
	return gear == "" or has(sim, gear) or int(of(sim).n) >= (SMALL_AFTER if gear == "net" else FAR_AFTER)


## Which rings are out on the water: numbers of its places, other ones with every tide and light.
static func out_now(sim: Sim, place: String, how_many: int, light: String, now: float) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = hash("rings %s %s %d %s" % [sim.state.save_id, place, Wildlife.tides_since(now), light])
	var all_ := range(how_many)
	var out := []
	while out.size() < OUT_AT_ONCE and not all_.is_empty():
		out.append(all_.pop_at(r.randi_range(0, all_.size() - 1)))
	return out


# --- Opening a saved home ---------------------------------------------------------------------------------------------


## Whoever a build doesn't know stays: they come from a newer one.
static func mend(state: Dictionary, said: PackedStringArray) -> void:
	var it: Dictionary = state.fishing
	var usual := {"along": false, "bucket": [], "best": {}, "first": {}, "told": {}, "dry": 0, "n": 0, "pail": false, "net": false, "far": false, "tub": false, "strong": false, "giant": {}, "hauled": {}}
	for key: String in usual:
		var good: bool = Mend.is_number(it.get(key)) if usual[key] is int else typeof(it.get(key)) == typeof(usual[key])
		if not good:
			if it.has(key):
				said.append("fishing." + key)
			it[key] = usual[key]
	for i in range(it.bucket.size() - 1, -1, -1):
		if not _is_fish_record(it.bucket[i], true) or not it.bucket[i].get("id") is String:
			said.append("fishing.bucket[%d]" % i)
			it.bucket.remove_at(i)
	if not it.giant.is_empty() and (not _is_fish_record(it.giant, true) or not it.giant.get("id") is String):
		said.append("fishing.giant")
		it.giant = {}
	for id: String in it.hauled.keys():
		if not Mend.is_number(it.hauled[id]):
			said.append("fishing.hauled." + id)
			it.hauled.erase(id)
	for key: String in ["best", "first"]:
		for id: String in it[key].keys():
			if not _is_fish_record(it[key][id], key == "best"):
				said.append("fishing.%s.%s" % [key, id])
				it[key].erase(id)


static func _is_fish_record(v: Variant, long: bool) -> bool:
	return v is Dictionary and v.get("place") is String and v.get("light") is String and Mend.is_number(v.get("t")) and (not long or Mend.is_number(v.get("cm")))
