class_name Carry
extends RefCounted
## How much of what things are built of the player has along, and what is at home. Only wood, stone, grass and the others in
## core/materials.gd weigh anything. Seeds, flowers, food, clothes, presents and whatever is found once weigh nothing.
##
## Everything owned is in state.bag.materials, as it always was, so an older build loses nothing. state.pack says how much
## of that is in the satchel, {material: n}. The rest is at home, in the storehouse or on a pile beside it. At home all of it
## can be used, and what is at home goes first. Ashore there is only what is in the satchel.
##
## Nothing is ever refused. Over what the satchel holds the player walks slower, by as much as it is over, down to a floor.
## Whoever makes a backpack, and then a framed pack, can carry more: state.packs has those they have, {id: true}. The largest
## is the one on their back. The storehouse holds more with each of its stages (core/stages.gd).
## A storehouse has room for so much, and what doesn't fit lies on the pile, where it is just as good.
## How much: "gathering" in content.json.

const PILE := "loose_pile"
const STORE := "storehouse"
const SATCHEL := "satchel"
const PACKS := ["backpack", "framed_pack", "side_pack", "tall_pack"]  ## In the order they are made.
const PILE_FROM := 12  ## So many pieces there are before they are worth a pile.
const WEIGHT := {"fibre": 1, "cloth": 1, "reeds": 1, "shells": 1, "wax": 1, "salt": 1, "bark": 1, "glass": 1, "mussels": 1, "seaweed": 1, "pot_fish": 1, "stone": 3, "sandstone": 3, "bricks": 3}  ## Anything else is 2.
const SLOWEST := 0.55  ## It never gets slower than this part of a walk.
const WITH_GIANT := 0.6


static func ensure(sim: Sim) -> void:
	sim.state.get_or_add("pack", {})  # Older homes have everything at home,
	sim.state.get_or_add("packs", {})  # and only the satchel.
	sim.state.get_or_add("along", {})
	sim.state.get_or_add("packed", {})  # {chosen: true} while what is in the satchel was chosen at home, for the next time ashore.


## Drops what can't be. Kinds from a newer build stay.
static func mend(state: Dictionary, said: PackedStringArray) -> void:
	var along: Dictionary = state.get("along", {})
	if not along.is_empty() and not (along.get("what") is String and along.get("cost") is Dictionary and along.cost.values().all(func(n: Variant) -> bool: return (n is int or n is float) and is_finite(n) and n > 0)):
		said.append("along")
		state.along = {}
	if not state.get("packed", {}) is Dictionary:
		said.append("packed")
		state.packed = {}
	for id: Variant in state.get("packs", {}).keys():
		if not state.packs[id] is bool:
			said.append("packs.%s" % id)
			state.packs.erase(id)
	for kind: Variant in state.get("pack", {}).keys():
		var n: Variant = state.pack[kind]
		if not (n is int or n is float) or not is_finite(n) or n < 0:
			said.append("pack.%s" % kind)
			state.pack.erase(kind)


## Whether something weighs anything. One of a kind doesn't.
static func counts(kind: String) -> bool:
	return kind in Materials.ALL and not Materials.SPECIAL.has(kind)


## What is in the satchel, brought up to date. Ashore whatever was gained or used since is gained or used there. At home it is
## what lies there that is used first, and what is gained stays there.
static func pack(sim: Sim) -> Dictionary:
	var own: Dictionary = sim.state.bag.materials
	var in_it: Dictionary = sim.state.pack
	if sim.ashore:
		for kind: String in own:
			var more := int(own[kind]) - int(sim.had.get(kind, 0))
			if more != 0 and counts(kind):
				in_it[kind] = int(in_it.get(kind, 0)) + more
		sim.had = own.duplicate()
	for kind: String in in_it.keys():
		in_it[kind] = clampi(int(in_it[kind]), 0, int(own.get(kind, 0)))
		if in_it[kind] == 0:
			in_it.erase(kind)
	return in_it


## From here on what is gained goes into the satchel.
static func go_ashore(sim: Sim) -> void:
	if place(sim).is_empty():  # With nowhere to pack it from, they have thought of it themselves.
		pack_wanted(sim)
	if not wants(sim):
		sim.state.along = {}
	for job: Dictionary in StoryJobs.open(sim):  # And whatever the story takes at this landing comes along by itself.
		if job.place != "home" and sim.content.landing_of(job.place) == sim.state.crab.place:
			for kind: String in job.get("takes", {}):
				if counts(kind):
					var wanted := int(job.takes[kind]) * (StoryJobs.need(job) - StoryJobs.count(sim, job.id))
					sim.state.pack[kind] = maxi(int(sim.state.pack.get(kind, 0)), mini(wanted, int(sim.state.bag.materials.get(kind, 0))))
	pack(sim)
	sim.had = sim.state.bag.materials.duplicate()


## So much of a material can be used where the player is.
static func at_hand(sim: Sim, kind: String) -> int:
	return int(pack(sim).get(kind, 0)) if sim.ashore and counts(kind) else int(sim.state.bag.materials.get(kind, 0))


static func all_at_hand(sim: Sim) -> Dictionary:
	var out := {}
	for kind: String in sim.state.bag.materials:
		out[kind] = at_hand(sim, kind)
	return out


static func weight(amounts: Dictionary) -> int:
	var sum := 0
	for kind: String in amounts:
		if counts(kind):
			sum += int(amounts[kind]) * int(WEIGHT.get(kind, 2))
	return sum


## How full the satchel is. 1 is all it holds, and there may be more in it than that.
static func part(sim: Sim) -> float:
	return weight(pack(sim)) / float(pack_room(sim))


## What the pack they have holds, and the storehouse as far as it is built.
static func pack_room(sim: Sim) -> int:
	return holds(sim, on_back(sim))


static func store_room(sim: Sim) -> int:
	var store := where(sim, STORE)
	var each: Array = sim.content.rules.gathering.store_holds
	return int(each[clampi(Stages.built(store), 1, each.size()) - 1]) if not store.is_empty() else 0


## How full it looks: 0 with room in it, 1 from half, 2 once there is too much in it.
static func looks(sim: Sim) -> int:
	var full := part(sim)
	return 2 if full > 1.0 else 1 if full >= 0.5 else 0


static func is_heavy(sim: Sim) -> bool:
	return part(sim) > 1.0


## What is left of the usual walk: a twentieth over is a twentieth slower, and a giant fish or a large lump in their arms slows anybody.
static func pace(sim: Sim) -> float:
	var free: float = 1.0 if sim.state.get("fishing", {}).get("giant", {}).is_empty() and not SeaFinds.in_arms(sim) else WITH_GIANT
	return clampf(2.0 - part(sim), SLOWEST, free)


# --- Packing for something ashore ---------------------------------------------------------------------------------


## They were ashore and hadn't brought enough for something, though there is enough at home. state.along keeps what it was, as
## {cost: {material: n}, what: id}, so that one touch at home packs it.
static func want(sim: Sim, cost: Dictionary, what: String) -> void:
	var weighs := {}
	for kind: String in cost:
		if counts(kind):
			weighs[kind] = int(cost[kind])
	if sim.ashore and weighs.keys().all(func(m: String) -> bool: return int(sim.state.bag.materials.get(m, 0)) >= weighs[m]) and weighs.keys().any(func(m: String) -> bool: return at_hand(sim, m) < weighs[m]):
		sim.state.along = {"cost": weighs, "what": what}
		sim.dirty = true


## Whether something is still to be packed, and there is enough of it.
static func wants(sim: Sim) -> bool:
	var cost: Dictionary = sim.state.along.get("cost", {})
	var in_it := pack(sim)
	return cost.keys().any(func(m: String) -> bool: return int(in_it.get(m, 0)) < int(cost[m])) and cost.keys().all(func(m: String) -> bool: return int(sim.state.bag.materials.get(m, 0)) >= int(cost[m]))


## Puts it into the satchel, and returns what went in.
static func pack_wanted(sim: Sim) -> Dictionary:
	var out := {}
	if not wants(sim):
		return out
	var in_it := pack(sim)
	for m: String in sim.state.along.cost:
		var more := int(sim.state.along.cost[m]) - int(in_it.get(m, 0))
		if more > 0:
			out[m] = more
			in_it[m] = int(in_it.get(m, 0)) + more
	sim.state.packed = {"chosen": true}
	sim.dirty = true
	return out


## So much of a material is to come along, as chosen at the shelves, and the rest stays at home. Nothing is refused: what is
## too heavy only slows them down. It stays chosen until they have been ashore.
static func choose(sim: Sim, kind: String, n: int) -> void:
	if sim.ashore or not counts(kind):
		return
	var in_it := pack(sim)
	in_it[kind] = clampi(n, 0, int(sim.state.bag.materials.get(kind, 0)))
	if in_it[kind] == 0:
		in_it.erase(kind)
	sim.state.packed = {} if in_it.is_empty() else {"chosen": true}
	sim.dirty = true


## Whether what is in the satchel was put there on purpose, so that a touch on the storehouse doesn't take it out again.
static func is_chosen(sim: Sim) -> bool:
	return is_same(sim.state.packed.get("chosen"), true) and not pack(sim).is_empty()


## Who ashore still wants some of a material, and how much: {who, n}, or {}.
static func asked(sim: Sim, kind: String) -> Dictionary:
	for job: Dictionary in StoryJobs.open(sim):
		if job.place != "home" and job.get("who") is String and job.get("takes", {}).has(kind) and StoryJobs.of(sim, job.id).get("asked", false):
			var n := int(job.takes[kind]) * (StoryJobs.need(job) - StoryJobs.count(sim, job.id))
			if n > 0:
				return {"who": job.who, "n": n}
	return {}


# --- Something larger to carry it in ------------------------------------------------------------------------------


static func has(sim: Sim, id: String) -> bool:
	return is_same(sim.state.packs.get(id), true)


## The pack they wear, or "" for the satchel alone.
static func on_back(sim: Sim) -> String:
	for i in range(PACKS.size() - 1, -1, -1):
		if has(sim, PACKS[i]):
			return PACKS[i]
	return ""


## The same as part of what somebody wears, for PersonModel.dress.
static func worn(sim: Sim) -> Dictionary:
	var id := on_back(sim)
	return {} if id == "" else {"back": {"id": id, "dye": ""}}


static func holds(sim: Sim, id: String) -> int:
	var rules: Dictionary = sim.content.rules.gathering
	return int(rules.packs[id].holds if id != "" else rules.pack_holds)


## The next size, or "" for whoever has the largest. The shelves and the bar in the satchel name it from the start.
static func next(sim: Sim) -> String:
	var i := PACKS.find(on_back(sim)) + 1
	return PACKS[i] if i < PACKS.size() else ""


## The same once there is a reason to speak of it unasked, or "". What they have has been too heavy, or there is a place to fill.
static func offer(sim: Sim) -> String:
	var id := next(sim)
	return id if id != "" and Deeds.met(sim, sim.content.rules.gathering.packs[id].after) else ""


## What it still needs: {material: how many more}. Empty once it can be made.
static func needs(sim: Sim, id: String) -> Dictionary:
	var cost: Dictionary = sim.content.rules.gathering.packs[id].cost
	var out := {}
	for m: String in cost:
		if int(cost[m]) > at_hand(sim, m):
			out[m] = int(cost[m]) - at_hand(sim, m)
	return out


## Makes it, and it is on their back at once with all they had in the last one.
static func make(sim: Sim, id: String) -> bool:
	if id == "" or next(sim) != id or not needs(sim, id).is_empty():
		return false
	var cost: Dictionary = sim.content.rules.gathering.packs[id].cost
	for m: String in cost:
		sim.state.bag.materials[m] = int(sim.state.bag.materials[m]) - int(cost[m])
	sim.state.packs[id] = true
	sim.dirty = true
	return true


## They come home. If it was too much for what they have, that is a reason to make something larger.
static func come_home(sim: Sim) -> void:
	pack(sim)
	if is_heavy(sim):
		sim.mark_seen("heavy:" + (on_back(sim) if on_back(sim) != "" else SATCHEL))
	sim.state.packed = {}


# --- At home ------------------------------------------------------------------------------------------------------


static func stands(sim: Sim, id: String) -> bool:
	return not where(sim, id).is_empty()


## The storehouse or the pile in the garden, or {}.
static func where(sim: Sim, id: String) -> Dictionary:
	for item: Dictionary in Rooms.garden(sim).items:
		if item.id == id:
			return item
	return {}


## Where the satchel is emptied: the storehouse, or else the pile, or {}.
static func place(sim: Sim) -> Dictionary:
	var store := where(sim, STORE)
	return store if not store.is_empty() else where(sim, PILE)


## Whether the storehouse has room for all that isn't in the satchel.
static func fits(sim: Sim) -> bool:
	return stands(sim, STORE) and weight(sim.state.bag.materials) - weight(pack(sim)) <= store_room(sim)


## Takes everything out at home, and returns what it was.
static func unload(sim: Sim) -> Dictionary:
	var out := pack(sim)
	sim.state.pack = {}
	sim.state.packed = {}
	sim.dirty = sim.dirty or not out.is_empty()
	return out


## Whether a pile is called for. Where it may not lie takes long to work out, so this is asked first.
static func wants_pile(sim: Sim) -> bool:
	if Rooms.is_inside(sim) or not sim.seen("made") or sim.is_first_visit() or stands(sim, PILE) or owned(sim) < PILE_FROM:
		return false
	var store := stands(sim, STORE)
	return not (store and fits(sim) or sim.stored_count(PILE) > 0 and (store or not is_heavy(sim)))


## A pile, where one is wanted and there is none: with enough to put on it and no storehouse, or more than that holds. One
## that was put away stays away until it is needed to empty the satchel. Returns the new one, or {}.
static func begin_pile(sim: Sim, now: float, near: Vector2i, avoid := {}) -> Dictionary:
	if not wants_pile(sim):
		return {}
	var tile: Variant = Friends.room_for(sim, PILE, near, avoid)
	if tile == null:  # The garden is full.
		return {}
	_forget_stored(sim)
	var item := {"id": PILE, "from_place": sim.state.crab.place, "skin": null, "uid": sim._uid(), "tile": [tile.x, tile.y], "turn": 0,
		"placed_utc": now, "placed_at": sim.state.crab.place, "memory": null}
	sim.state.home.items.append(item)
	sim.dirty = true
	return item


## With room for everything in a storehouse there is no need of a pile any more. Returns the one that has gone, or {}.
static func end_pile(sim: Sim) -> Dictionary:
	if Rooms.is_inside(sim) or not fits(sim):
		return {}
	_forget_stored(sim)
	var pile := where(sim, PILE)
	if not pile.is_empty():
		sim.state.home.items.erase(pile)
		sim.dirty = true
	return pile


static func _forget_stored(sim: Sim) -> void:
	sim.state.bag.stored_items = sim.state.bag.stored_items.filter(func(i: Dictionary) -> bool: return i.id != PILE)


## Everything there is to build with, of all kinds.
static func owned(sim: Sim) -> int:
	return sim.state.bag.materials.values().reduce(func(sum: int, n: Variant) -> int: return sum + int(n), 0)
