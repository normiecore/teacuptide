class_name UsesOf
extends RefCounted
## What something that has been picked is good for, in a few words, for whoever touches it in the satchel. Only what this
## player has come across is named: what can be cooked once there has been a fire, and the wheel and the feeder once there is one.
## A new use for picked things goes here, with its words in "uses" in data/words.json.


## Which uses they know of for this plant's pickings, in the order they are said.
static func of(sim: Sim, id: String) -> Array:
	var out := []
	var here := Rooms.items(sim)
	var stands := func(what: String) -> bool: return here.any(func(i: Dictionary) -> bool: return i.id == what)
	if Kitchen.is_edible(sim.content, id):
		if sim.seen("fire_lit") or sim.seen("cooked"):
			out.append("cook")
		if stands.call("feeder"):
			out.append("feed")
	if Wardrobe.dyes().has(id):
		if sim.seen("tokens"):
			out.append("colour")
		if stands.call("potters_wheel"):
			out.append("glaze")
	return out


## The line for it, or the one about presents alone while they know of nothing else.
static func line(sim: Sim, words: Dictionary, id: String, crab: String) -> String:
	var uses := of(sim, id)
	if uses.is_empty():
		return words.hints.present % crab
	return (words.uses.all as String).format({"what": Content.listed(uses.map(func(u: String) -> String: return words.uses[u]), "or"), "crab": crab})
