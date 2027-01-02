class_name Washed
extends RefCounted
## Now and then something rarer lies among what the sea leaves on a beach, in the rarities the small crabs have: a single
## piece of sea glass or the like, a shell for the shelf, or something hardly ever seen. It never takes the place of the wood,
## stones and grass, and never comes as more of them. Each is certain after so many refills without one, and whatever is left
## lying is there again the next time. What comes first is what the home doesn't have yet.
## The one on a beach is kept beside its pickups, as state.places[place].find = {id, rarity, taken}, where an older build
## doesn't look. How long it has been is in state.washed = {rarity: refills}.

const RARE := ["k_cowrie", "k_sand_dollar", "k_urchin", "k_stopper"]
const ONCE := ["k_argonaut", "k_golden_cowrie"]
const ORDER := ["once_in_a_tide", "rare", "uncommon"]  ## The rarest first.
const CHANCE := {"uncommon": 0.20, "rare": 0.07, "once_in_a_tide": 0.012}  ## Each time a beach fills up again.
const AT_LAST := {"uncommon": 5, "rare": 14, "once_in_a_tide": 60}  ## The refill that has one for certain.
const BITS := ["glass", "shells", "copper", "sandstone"]  ## What the sea can carry from one beach to the next.


static func ensure(sim: Sim) -> void:
	if not sim.state.get("washed") is Dictionary:
		sim.state.washed = {}
	for rarity: String in ORDER:
		var n: Variant = sim.state.washed.get(rarity)
		if not (n is int or n is float) or n < 0:
			sim.state.washed[rarity] = 0


## A beach has just filled up again: what lies on it besides. `was` is what lay there until now.
static func comes(sim: Sim, was: Variant) -> Variant:
	if is_find(was) and not was.taken:
		return was
	if not sim.seen("made"):  # The first evening is measured out by hand.
		return null
	ensure(sim)
	var since: Dictionary = sim.state.washed
	var got := ""
	for rarity: String in ORDER:
		since[rarity] = int(since[rarity]) + 1
		if got == "" and not _could(sim, rarity).is_empty() and (since[rarity] >= AT_LAST[rarity] or sim.rng.randf() < CHANCE[rarity]):
			got = rarity
	if got == "":
		return null
	since[got] = 0
	var from := _could(sim, got)
	return {"id": from[sim.rng.randi() % from.size()], "rarity": got, "taken": false}


## What may come of a rarity now, the new ones only for as long as there are any.
static func _could(sim: Sim, rarity: String) -> Array:
	if rarity == "uncommon":  # Only what they know: where each is found is there to be found out.
		return BITS.filter(func(kind: String) -> bool: return sim.state.bag.material_sources.has(kind))
	var all: Array = ONCE if rarity == "once_in_a_tide" else RARE
	var lying: Array = sim.state.places.values().map(func(p: Dictionary) -> String: return str(p.find.id) if is_find(p.get("find")) and not p.find.taken else "")
	var free := all.filter(func(id: String) -> bool: return id not in lying)
	var fresh := free.filter(func(id: String) -> bool: return not Berg.has_keepsake(sim, id))
	return free if fresh.is_empty() else fresh


static func is_find(it: Variant) -> bool:
	return it is Dictionary and it.get("id") is String and (it.id in BITS + RARE + ONCE) and it.get("rarity") in ORDER and it.get("taken") is bool


## What lies there to be picked up now, or {}.
static func lying(sim: Sim, place: String) -> Dictionary:
	var it: Variant = sim.state.places.get(place, {}).get("find")
	return it if is_find(it) and not it.taken else {}


## Picks it up. Returns what it was, or {}.
static func take(sim: Sim, place: String, now: float) -> Dictionary:
	var it := lying(sim, place)
	if it.is_empty():
		return {}
	it.taken = true
	if it.id in BITS:
		sim.state.bag.materials[it.id] = int(sim.state.bag.materials.get(it.id, 0)) + 1
	else:
		sim.state.bag.keepsakes.append(it.id)
		sim._event("found", it.id, now)
	sim.dirty = true
	return it
