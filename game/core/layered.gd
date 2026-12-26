class_name Layered
extends RefCounted
## Things made of things somebody made: a lamp whose foot is a pot off the wheel, a table with their own tiles in its top.
## Beside its `cost` such a thing has `parts` in the data, a list of {"of": [ids, any of them], "n": how many}. One with
## "maybe": true comes last and is only taken when the player chose it. Each part goes in whole and is kept as it was in the thing's own `parts`, in that order, so it can be shown there, and taking the thing
## apart gives back exactly what went in. Nothing is made of a part that stands somewhere: only of what is in the satchel.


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
	return out


static func _is_free(item: Dictionary) -> bool:
	return not is_same(item.get("egg"), true) and ClayThings.lodger(item) == "" and not (item.get("look") is Dictionary and not (item.look.get("stems", []) as Array).is_empty())


## What it would be made of now: one thing for each slot, those in `wanted` first (keys as in Sim.look_key, one for each slot,
## "" for any), or [] if there is one too few.
static func picked(sim: Sim, id: String, wanted := []) -> Array:
	var all := slots(sim.content, id)
	var out := []
	for i in all.size():
		var left := could_be(sim, all[i]).filter(func(item: Dictionary) -> bool: return not out.any(func(o: Dictionary) -> bool: return is_same(o, item)))
		if left.is_empty():
			return []
		var key: String = wanted[i] if i < wanted.size() else ""
		var exact := left.filter(func(item: Dictionary) -> bool: return Sim.look_key(item) == key)
		out.append(exact[0] if not exact.is_empty() else left[0])
	var more := extras(sim.content, id)
	for i in more.size():
		if all.size() + i < wanted.size() and wanted[all.size() + i] != "":
			out.append_array(could_be(sim, more[i]).filter(func(item: Dictionary) -> bool: return Sim.look_key(item) == wanted[all.size() + i] and not out.any(func(o: Dictionary) -> bool: return is_same(o, item))).slice(0, 1))
	return out


static func can(sim: Sim, id: String) -> bool:
	return slots(sim.content, id).is_empty() or not picked(sim, id).is_empty()


## Out of the satchel and into the thing. Call it only when can() says so.
static func put_in(sim: Sim, item: Dictionary, wanted := []) -> void:
	if not is_one(sim.content, item.id):
		return
	var stored: Array = sim.state.bag.stored_items
	item.parts = []
	for part: Dictionary in picked(sim, item.id, wanted):
		stored.remove_at(stored.find_custom(func(i: Dictionary) -> bool: return is_same(i, part)))
		part.erase("fresh")
		item.parts.append(part)
	sim.dirty = true


## All of it back into the satchel, as it was.
static func give_back(sim: Sim, item: Dictionary) -> void:
	for part: Variant in parts(item):
		if part is Dictionary and part.get("id") is String:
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
