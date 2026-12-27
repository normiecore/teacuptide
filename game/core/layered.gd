class_name Layered
extends RefCounted
## Things made of things somebody made: a lamp whose foot is a pot off the wheel, a table with their own tiles in its top.
## Beside its `cost` such a thing has `parts` in the data, a list of {"of": [ids, any of them], "n": how many}. One with
## "maybe": true comes last and is only taken when the player chose it. Each part goes in whole and is kept as it was in the thing's own `parts`, in that order, so it can be shown there, and taking the thing
## apart gives back exactly what went in. Nothing is made of a part that stands somewhere: only of what is in the satchel.
## Something picked or cooked can be a part too: "gift:ID" or "dish:ID" among the ids, or "flower" for any flower with a colour.
## In `parts` it is just {"id": "gift:pigface"}.


const MOST := 12  ## Parts in one thing.


static func is_one(content: Content, id: String) -> bool:
	return not content.objects.get(id, {}).get("parts", []).is_empty()


## Every single part it takes, as lists of what will do: [[ids], [ids], ...].
static func slots(content: Content, id: String) -> Array:
	var out := []
	for part: Dictionary in content.objects.get(id, {}).get("parts", []):
		for i in int(part.get("n", 1)):
			if not part.get("maybe", false):
				out.append(part.of)
	return out


## What it can have as well, but doesn't need, as lists like those of slots().
static func extras(content: Content, id: String) -> Array:
	return content.objects.get(id, {}).get("parts", []).filter(func(part: Dictionary) -> bool: return part.get("maybe", false)).map(func(part: Dictionary) -> Array: return part.of)


## What it was made of, in the order of its slots. Empty for one that says nothing about it, as in its picture.
static func parts(thing: Dictionary) -> Array:
	return thing.get("parts", []) if thing.get("parts") is Array else []


## The things in the satchel that will do for a slot, the last put in there first. One with somebody or something in it won't.
static func could_be(sim: Sim, slot: Array) -> Array:
	var out: Array = sim.state.bag.stored_items.filter(func(item: Dictionary) -> bool: return item.id in slot and _is_free(item))
	out.reverse()
	return out + _loose(sim, slot)


const PICKED := "gift:"
const COOKED := "dish:"
const FLOWER := "flower"  ## Among the ids of a slot: any flower with a colour.


## What was picked or cooked and will do, one entry for each there is, what there is most of first. The entries stay the same
## things from one call to the next as far as picked() can tell: it asks each slot once, so they are told apart by number.
static func _loose(sim: Sim, slot: Array) -> Array:
	var have := {}
	for of: String in slot:
		if of == FLOWER:
			for dye: String in Wardrobe.dyes():
				have[PICKED + dye] = int(sim.state.bag.gifts.get(dye, 0))
		elif of.begins_with(PICKED):
			have[of] = int(sim.state.bag.gifts.get(of.trim_prefix(PICKED), 0))
		elif of.begins_with(COOKED):
			have[of] = Kitchen.bowls(sim, of.trim_prefix(COOKED))
	var ids := have.keys().filter(func(id: String) -> bool: return have[id] > 0)
	ids.sort_custom(func(a: String, b: String) -> bool: return have[a] > have[b])
	var out := []
	for id: String in ids:
		for i in mini(have[id], MOST):
			out.append({"id": id, "nr": i})
	return out


static func is_loose(part: Dictionary) -> bool:
	var id := str(part.get("id", ""))
	return id.begins_with(PICKED) or id.begins_with(COOKED)


## What it is without the mark in front: "pigface".
static func bare(part: Dictionary) -> String:
	return str(part.get("id", "")).trim_prefix(PICKED).trim_prefix(COOKED)


## Whether two parts are one and the same.
static func _is_that(a: Dictionary, b: Dictionary) -> bool:
	return a.id == b.id and a.nr == b.nr if a.has("nr") and b.has("nr") else is_same(a, b)


static func _is_free(item: Dictionary) -> bool:
	return not is_same(item.get("egg"), true) and ClayThings.lodger(item) == "" and not (item.get("look") is Dictionary and not (item.look.get("stems", []) as Array).is_empty())


## What it would be made of now: one thing for each slot, those in `wanted` first (keys as in Sim.look_key, one for each slot,
## "" for any), or [] if there is one too few.
static func picked(sim: Sim, id: String, wanted := []) -> Array:
	var all := slots(sim.content, id)
	var out := []
	for i in all.size():
		var left := could_be(sim, all[i]).filter(func(item: Dictionary) -> bool: return not out.any(func(o: Dictionary) -> bool: return _is_that(o, item)))
		if left.is_empty():
			return []
		var key: String = wanted[i] if i < wanted.size() else ""
		var exact := left.filter(func(item: Dictionary) -> bool: return Sim.look_key(item) == key)
		out.append(exact[0] if not exact.is_empty() else left[0])
	var more := extras(sim.content, id)
	for i in more.size():
		if all.size() + i < wanted.size() and wanted[all.size() + i] != "":
			out.append_array(could_be(sim, more[i]).filter(func(item: Dictionary) -> bool: return Sim.look_key(item) == wanted[all.size() + i] and not out.any(func(o: Dictionary) -> bool: return _is_that(o, item))).slice(0, 1))
	return out


# --- As part of its price ---------------------------------------------------------------------------------------------

const MARK := "of:"  ## Before the first thing that would do, or what the data calls them all with "as", in a price beside materials: {"planks": 4, "of:clay_tile": 4}.
## What such a part is called, one and several. Whatever isn't here is called by its id.
const CALLED := {"clay_tile": ["tile", "tiles"], "clay_teapot": ["pot", "pots"], "painting": ["painting", "paintings"], "clay_pot": ["pot or bowl", "pots or bowls"],
	"clay_cup": ["cup", "cups"], "own_dish": ["dish", "dishes"], "flower": ["flower", "flowers"], "dried_fruit": ["dried fruit", "dried fruit"], "washed_tin": ["sea find", "sea finds"]}
const FACE := {"flower": "gift:pigface", "dried_fruit": "gift:starfruit", "clay_teapot": "clay_vase", "own_dish": "clay_plate"}  ## The picture of a part, where it isn't its own.
const WAYS := 24  ## At most this many ways to put one together are gone through.


static func named(key: String, n: int) -> String:
	var id := key.trim_prefix(MARK)
	return CALLED[id][0 if n == 1 else 1] if CALLED.has(id) else id.trim_prefix(PICKED).trim_prefix(COOKED).replace("_", " ")


## The key of its picture among those in the satchel.
static func face(key: String) -> String:
	var id := key.trim_prefix(MARK)
	return FACE.get(id, id)


static func _needed(content: Content, id: String) -> Array:
	return content.objects.get(id, {}).get("parts", []).filter(func(part: Dictionary) -> bool: return not part.get("maybe", false))


## Everything it takes besides materials, to be laid beside its price.
static func wants(content: Content, id: String) -> Dictionary:
	var out := {}
	for part: Dictionary in _needed(content, id):
		out[MARK + part.get("as", part.of[0])] = int(part.get("n", 1))
	if Dried.need(id) > 0:
		out[MARK + Dried.HAD] = Dried.need(id)
	return out


## How much of each of those there is.
static func have(sim: Sim, id: String) -> Dictionary:
	var out := {}
	for part: Dictionary in _needed(sim.content, id):
		out[MARK + part.get("as", part.of[0])] = could_be(sim, part.of).size()
	if Dried.need(id) > 0:
		out[MARK + Dried.HAD] = Dried.hanging(sim).size()
	return out


## What is still missing of them, as {"of:clay_tile": 2}.
static func short(sim: Sim, id: String) -> Dictionary:
	var out := {}
	var there := have(sim, id)
	var all := wants(sim.content, id)
	for key: String in all:
		if there[key] < all[key]:
			out[key] = all[key] - there[key]
	return out


## For how many there are parts.
static func most(sim: Sim, id: String) -> int:
	var there := have(sim, id)
	var all := wants(sim.content, id)
	return all.keys().reduce(func(least: int, key: String) -> int: return mini(least, there[key] / all[key]), 99)


# --- Which of them go in ----------------------------------------------------------------------------------------------


## The keys of what would go in now, one for each slot and each extra, "" for an extra that stays out.
static func chosen(sim: Sim, id: String) -> Array:
	var wanted: Array = sim.state.get("wanted_parts", {}).get(id, [])
	var out := picked(sim, id, wanted).slice(0, slots(sim.content, id).size()).map(func(item: Dictionary) -> String: return Sim.look_key(item))
	var more := extras(sim.content, id)
	for i in more.size():
		var key: String = wanted[slots(sim.content, id).size() + i] if wanted.size() > slots(sim.content, id).size() + i else ""
		out.append(key if key != "" and could_be(sim, more[i]).any(func(item: Dictionary) -> bool: return Sim.look_key(item) == key) else "")
	return out


## All the ways it could be put together from what there is, as lists like chosen(). Parts of one kind are taken in turn, each
## time beginning one further on, so four tiles out of six are never a list of fifteen.
static func ways(sim: Sim, id: String) -> Array:
	var out := [[]]
	for part: Dictionary in _needed(sim.content, id):
		var there := could_be(sim, part.of).map(func(item: Dictionary) -> String: return Sim.look_key(item))
		var n := int(part.get("n", 1))
		if there.size() < n:
			return []
		var turns := []
		var had := {}
		for from in there.size():
			var some := range(n).map(func(i: int) -> String: return there[(from + i) % there.size()])
			var sorted := some.duplicate()
			sorted.sort()
			if not had.has(sorted):
				had[sorted] = true
				turns.append(some)
		out = _each_with(out, turns)
	for of: Array in extras(sim.content, id):
		var turns := [[""]]
		for item: Dictionary in could_be(sim, of):
			if [Sim.look_key(item)] not in turns:
				turns.append([Sim.look_key(item)])
		out = _each_with(out, turns)
	return out.slice(0, WAYS)


static func _each_with(ways_so_far: Array, turns: Array) -> Array:
	var out := []
	for way: Array in ways_so_far:
		for turn: Array in turns:
			out.append(way + turn)
	return out.slice(0, WAYS)


## The way after the one chosen now, or [] if there is only one.
static func other_way(sim: Sim, id: String) -> Array:
	var all := ways(sim, id)
	if all.size() < 2:
		return []
	var now := chosen(sim, id)
	now.sort()
	var at := all.find_custom(func(way: Array) -> bool:
		var same := way.duplicate()
		same.sort()
		return same == now)
	return all[(at + 1) % all.size()]


static func choose(sim: Sim, id: String, way: Array) -> void:
	sim.state.get_or_add("wanted_parts", {})[id] = way
	sim.dirty = true


## It as it would come out if it were made now, for its picture.
static func as_made(sim: Sim, id: String) -> Dictionary:
	var out := {"id": id, "other": Either.is_other(sim, id), "woven": Weaving.colours(sim)}
	if is_one(sim.content, id):
		out.parts = picked(sim, id, sim.state.get("wanted_parts", {}).get(id, [])).map(func(part: Dictionary) -> Dictionary: return {"id": part.id} if is_loose(part) else part)
	if Dried.need(id) > 0 and Dried.can(sim, id):
		out.look = {"dried": Dried.picked(sim, id).map(func(p: Array) -> String: return p[2])}
	return out


# --- From somebody else -----------------------------------------------------------------------------------------------

static var _known := {}  ## {id: its parts in the data}, so that what comes from another phone can be checked wherever it is read.


static func learn(objects: Dictionary) -> void:
	for id: String in objects:
		if not objects[id].get("parts", []).is_empty():
			_known[id] = objects[id].parts


## Only parts that belong in it, no more than it takes, and of each only what Friends.story_of() lets through.
static func tidy(thing: Dictionary) -> Array:
	var out := []
	var from := parts(thing).filter(func(part: Variant) -> bool: return part is Dictionary and part.get("id") is String)
	for slot: Dictionary in _known.get(thing.get("id"), []):
		for i in int(slot.get("n", 1)):
			var at := from.find_custom(func(part: Dictionary) -> bool: return part.id in slot.of or FLOWER in slot.of and part.id.begins_with(PICKED) and Wardrobe.dyes().has(bare(part)))
			if at < 0:
				break
			var part: Dictionary = from.pop_at(at)
			var item := {"id": part.id}
			if not is_loose(part):
				item.merge({"from_place": "long_sand", "skin": null})
				item.merge(Friends.story_of(part), true)
			out.append(item)
	return out


## What was chosen for things to be made of, in state.wanted_parts.
static func mend_wanted(state: Dictionary, said: PackedStringArray) -> void:
	if state.has("wanted_parts"):
		Mend._keep(state.wanted_parts, "wanted_parts", said, func(v: Variant) -> bool: return v is Array and v.all(func(key: Variant) -> bool: return key is String))


static func can(sim: Sim, id: String) -> bool:
	return slots(sim.content, id).is_empty() or not picked(sim, id).is_empty()


## Out of the satchel and into the thing. Call it only when can() says so.
static func put_in(sim: Sim, item: Dictionary, wanted := []) -> void:
	if not is_one(sim.content, item.id):
		return
	var stored: Array = sim.state.bag.stored_items
	item.parts = []
	for part: Dictionary in picked(sim, item.id, wanted):
		if is_loose(part):
			if part.id.begins_with(PICKED):
				sim.give_away(bare(part))
			else:
				Kitchen.take_bowl(sim, bare(part))
			item.parts.append({"id": part.id})
			continue
		stored.remove_at(stored.find_custom(func(i: Dictionary) -> bool: return is_same(i, part)))
		part.erase("fresh")
		item.parts.append(part)
	sim.dirty = true


## Whether it can be taken apart.
static func can_part(thing: Dictionary) -> bool:
	return not parts(thing).is_empty() and not thing.has("stage") and not thing.has("built")


## A thing that stands somewhere becomes what it was made of. What was in or on it goes to the satchel, as when it is put away.
static func take_apart(sim: Sim, thing: Dictionary) -> bool:
	if not can_part(thing):
		return false
	var before: int = sim.state.bag.stored_items.size()
	sim.put_away(thing)
	if sim.state.bag.stored_items.size() == before:
		return false
	var it: Dictionary = sim.state.bag.stored_items.pop_back()
	var paid := Either.paid(sim.content, it)
	for m: String in paid:
		sim.state.bag.materials[m] = int(sim.state.bag.materials.get(m, 0)) + int(paid[m])
	give_back(sim, it)
	return true


## All of it back into the satchel, as it was.
static func give_back(sim: Sim, item: Dictionary) -> void:
	for part: Variant in parts(item):
		if part is Dictionary and is_loose(part):
			if part.id.begins_with(PICKED):
				sim.state.bag.gifts[bare(part)] = int(sim.state.bag.gifts.get(bare(part), 0)) + 1
			else:
				Kitchen.give_bowl(sim, bare(part))
		elif part is Dictionary and part.get("id") is String:
			sim.state.bag.stored_items.append(part)
	item.erase("parts")
	sim.dirty = true


## As text, for own_look() in a models file: what the parts look like, and what the player chose about the thing itself.
static func own_look(thing: Dictionary) -> String:
	var look: Variant = thing.get("look")
	var of := parts(thing).map(func(p: Dictionary) -> Dictionary: return {"id": p.get("id", ""), "look": p.get("look", {}) if p.get("look") is Dictionary else {}, "skin": p.get("skin")}.merged({"sewn": p.sewn} if p.get("sewn") is String else {}))  # A patchwork is told apart by what is sewn on it.
	if of.is_empty() and not (look is Dictionary and not look.is_empty()):
		return ""
	return JSON.stringify({"parts": of, "look": look if look is Dictionary else {}})


## A part that can't be read is left out. What it is made of is still a whole thing.
static func mend(item: Dictionary, said: PackedStringArray) -> void:
	if not item.has("parts"):
		return
	if not item.parts is Array:
		said.append("%s.parts" % item.id)
		item.erase("parts")
		return
	Mend._only(item.parts, "%s.parts" % item.id, said, func(each: Variant) -> bool: return each is Dictionary and each.get("id") is String)
	for each: Dictionary in item.parts:
		Mend._thing(each, said)
