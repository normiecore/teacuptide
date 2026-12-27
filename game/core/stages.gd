class_name Stages
extends RefCounted
## Something large that is built in stages, each about as much as one short visit brings home, and each changing something
## that can be seen and used. A thing says so in its data file, the first stage first:
##   "stages": [{"name": "The frame", "about": "What it brings", "cost": {"driftwood": 5, "fibre": 10}, "after": [...]}, ...]
## The first is what the thing costs, and it is begun and filled like anything large (core/sites.gd). With the last piece
## of that it is the thing itself, and does what it is for. The others are put into it where it stands, whenever anybody
## likes: nothing about it waits for them, and there may be a hut half built beside it.
##
## `built` on a thing is how many of its stages are done, and `given` what has gone into the next. Without `built` it is the
## first alone, so something that could be made before can be given stages later. Both stay with it in the satchel.
## `after` on a stage is in the language of core/deeds.gd. Until then nobody hears of it. {"built": "ID", "n": 2} there, or in
## any other data file, holds from the day the second stage was done.
##
## A stage may cost one of a kind (Materials.SPECIAL), which lies at its place while it is wanted. Let `after` say that
## somebody has been there: {"been": "PLACE"}.
##
## A stage may also cost something the player made, by its id, such as {"clay_tile": 8}. It goes in out of the satchel, whole,
## and stays on the thing as one of its `parts`, so that its colours can be shown. What is said of where such a thing comes from
## is in `stages.things` in words.json. The first stage can't, because a site takes only materials.
##
## A model file draws a stage with `static func _ID_up(m: MeshKit, n: int, of: int)`: only what stage `n` adds, on a thing
## that has `of` of them (look/models/part_built.gd). play/stages.gd is what the player sees and does.


## What the rest of the game asks of anything it can make, taken from the first stage.
static func prepare(objects: Dictionary) -> void:
	SailBoat.prepare(objects)
	for id: String in objects:
		var about: Dictionary = objects[id]
		if about.has("stages"):
			about.cost = about.stages[0].cost
			about.big = true
			PartBuilt.many[id] = about.stages.size()


static func of(content: Content, id: String) -> Array:
	return content.objects.get(id, {}).get("stages", [])


static func has(content: Content, id: String) -> bool:
	return not of(content, id).is_empty()


## How many are done: none while it is only marked out.
static func built(thing: Dictionary) -> int:
	if Sites.is_site(thing.get("id", "")):
		return 0
	return maxi(1, int(thing.built)) if Mend.is_number(thing.get("built")) else 1


static func is_whole(content: Content, thing: Dictionary) -> bool:
	return built(thing) >= of(content, Sites.of(thing.get("id", ""))).size()


## The stage that comes next, as it stands in the data, or nothing.
static func next(content: Content, thing: Dictionary) -> Dictionary:
	return {} if is_whole(content, thing) else of(content, Sites.of(thing.id))[built(thing)]


## Whether the player can be told of the next one. One that has been begun is never taken back.
static func is_open(sim: Sim, thing: Dictionary) -> bool:
	var stage := next(sim.content, thing)
	return not stage.is_empty() and not Sites.is_site(thing.id) and (not thing.get("given", {}).is_empty() or Deeds.met(sim, stage.get("after", [])))


static func given(thing: Dictionary, material: String) -> int:
	return int(thing.get("given", {}).get(material, 0))


## What the next one still wants, as {material: how many}.
static func wants(sim: Sim, thing: Dictionary) -> Dictionary:
	var cost: Dictionary = next(sim.content, thing).get("cost", {})
	var out := {}
	for m: String in cost:
		if given(thing, m) < int(cost[m]):
			out[m] = int(cost[m]) - given(thing, m)
	return out


static func count(of_each: Dictionary) -> int:
	return of_each.values().reduce(func(sum: int, n: Variant) -> int: return sum + int(n), 0)


## How much of the next one has gone in, from 0 to 1.
static func share(content: Content, thing: Dictionary) -> float:
	var cost: Dictionary = next(content, thing).get("cost", {})
	var got := 0
	for m: String in cost:
		got += mini(given(thing, m), int(cost[m]))
	return got / maxf(1.0, count(cost))


## Why the next one can't be finished just now, as a line in `stages` in words.json, or "".
static func stops(sim: Sim, thing: Dictionary) -> String:
	return Loft.stops(sim, thing)


## What would go in now, out of the satchel.
static func could_give(sim: Sim, thing: Dictionary) -> Dictionary:
	var out := {}
	var still := wants(sim, thing)
	for m: String in still:
		var n := mini(int(still[m]), at_hand(sim, m))
		if n > 0:
			out[m] = n
	return out


## Whether a stage asks for a thing the player made, not for a material.
static func is_part(kind: String) -> bool:
	return kind not in Materials.ALL


static func at_hand(sim: Sim, kind: String) -> int:
	return sim.stored_count(kind) if is_part(kind) else Carry.at_hand(sim, kind)


## What is wanted, in words. Things go by their own names.
static func list(content: Content, wanted: Dictionary) -> String:
	var said := PackedStringArray()
	for m: String in wanted:
		said.append("%d %s" % [int(wanted[m]), content.name_of(m).to_lower()] if is_part(m) else Satchel.list({m: wanted[m]}))
	return ", ".join(said)


## The things that went into it whole, of one kind, in the order they went in.
static func parts(thing: Dictionary, id: String) -> Array:
	return thing.get("parts", []).filter(func(p: Dictionary) -> bool: return p.get("id") == id)


## Puts in whatever there is that it still wants. Returns what went in. With the last of it that stage is done, and `built`
## is heard as "ID:2". Nothing goes in while something stops it from being finished with this.
static func put_in(sim: Sim, thing: Dictionary, now: float) -> Dictionary:
	if Sites.is_site(thing.id):
		return Sites.put_in(sim, thing, now)
	if not is_open(sim, thing):
		return {}
	var went := could_give(sim, thing)
	var last := count(went) == count(wants(sim, thing))
	if last and stops(sim, thing) != "":
		return {}
	for m: String in went:
		if is_part(m):
			for i in int(went[m]):
				thing.get_or_add("parts", []).append(sim._take_stored(m))
		else:
			sim.state.bag.materials[m] = int(sim.state.bag.materials[m]) - int(went[m])
		thing.get_or_add("given", {})[m] = given(thing, m) + int(went[m])
	if not went.is_empty():
		sim.dirty = true
	if last:
		thing.erase("given")
		thing.built = built(thing) + 1
		var done := "%s:%d" % [thing.id, thing.built]
		Loft.raise(sim, thing)
		BathHouse.lay(sim, thing)
		sim.mark_seen("built:" + done)
		sim.dirty = true
		sim.happened.emit("built", done)
	return went


## The most stages any of these has ever had, for Deeds.
static func most(sim: Sim, id: String) -> int:
	for n in range(of(sim.content, id).size(), 1, -1):
		if sim.seen("built:%s:%d" % [id, n]):
			return n
	return int(Deeds.holds(sim, {"made": id}))


## The first at home that isn't whole and whose next stage can be spoken of, or nothing.
static func standing(sim: Sim, id := "") -> Dictionary:
	for item: Dictionary in Rooms.items(sim):
		if (id == "" or item.id == id) and has(sim.content, item.id) and is_open(sim, item):
			return item
	return {}


## One-of-a-kind pieces that wait to be found at a place now, as {where it lies: which}.
static func lying(sim: Sim, place: String) -> Dictionary:
	var out := {}
	for m: String in Materials.SPECIAL:
		if Materials.SPECIAL[m][0] == place and is_wanted(sim, m):
			out[Materials.SPECIAL[m][1]] = m
	return out


static func is_wanted(sim: Sim, special: String) -> bool:
	var more := -int(sim.state.bag.materials.get(special, 0))
	for item: Dictionary in Rooms.items(sim):
		if has(sim.content, Sites.of(item.id)) and (Sites.is_site(item.id) or is_open(sim, item)):
			more += int(wants(sim, item).get(special, 0))
	return more > 0


# --- What comes from elsewhere ----------------------------------------------------------------------------------------


## What a friend's phone says of it, no more than there can be.
static func tidy(content: Content, id: String, from: Dictionary) -> Dictionary:
	var out := {}
	if not has(content, id):
		return out
	if Friends.is_number(from.get("built")):
		out.built = clampi(Friends.whole(from.built), 1, of(content, id).size())
	var cost: Dictionary = next(content, out.merged({"id": id})).get("cost", {})
	for m: String in cost:
		if from.get("given") is Dictionary and Friends.is_number(from.given.get(m)) and Friends.whole(from.given[m]) > 0:
			out.get_or_add("given", {})[m] = mini(Friends.whole(from.given[m]), int(cost[m]))
	return out


## Leaves out what can't be read. More stages than this build knows are kept: they come from a newer one.
static func mend(item: Dictionary, said: PackedStringArray) -> void:
	if item.has("built") and not (Mend.is_number(item.built) and int(item.built) >= 1):
		said.append("%s.built" % item.id)
		item.erase("built")
	if item.has("parts"):
		if not item.parts is Array:
			said.append("%s.parts" % item.id)
			item.erase("parts")
		elif item.parts.any(func(p: Variant) -> bool: return not (p is Dictionary and p.get("id") is String)):
			said.append("%s.parts" % item.id)
			item.parts = item.parts.filter(func(p: Variant) -> bool: return p is Dictionary and p.get("id") is String)
	if item.get("given") is Dictionary:
		for m: Variant in item.given.keys():
			if not (Mend.is_number(item.given[m]) and int(item.given[m]) >= 0):
				said.append("%s.given.%s" % [item.id, m])
				item.given.erase(m)
