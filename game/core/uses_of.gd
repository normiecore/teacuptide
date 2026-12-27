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
	if id == Refine.MACHINES.rope_walk["or"].from and stands.call("rope_walk"):
		out.append("rope")
	if id == Fleece.COTTON:
		out.append("knit")
	if id in Holds.STEMS and stands.call(Bunches.ID):
		out.append("hang")
	if Dried.is_fruit(id) and stands.call(Dried.RACK):
		out.append("dry")
	if stands.call(Heap.ID):
		out.append("soil")
	if id in Twist.FROM and sim.seen("made"):
		out.append("grass")
	if Wardrobe.dyes().has(id):
		if sim.seen("tokens"):
			out.append("colour")
		if stands.call("potters_wheel"):
			out.append("glaze")
	if id in Arranging.offered(sim) and Arranging.can(sim):
		out.append("arrange")
	return out


## Whether it has been picked here, or has at least grown up, so that what it gives has been seen.
static func has_had(sim: Sim, id: String) -> bool:
	return Colours.known(sim).has(id) or sim.state.bag.gifts.has(id) or Deeds.holds(sim, {"grown": id})


## What a plant has turned out to be good for here, for its card (play/name_card.gd): [[use, whose picture], ...]. A use is there
## once they have come across it, so a card fills up as they go. The words are "signs" in data/words.json.
static func signs(sim: Sim, id: String) -> Array:
	var out := []
	if has_had(sim, id):
		for use: String in of(sim, id):
			out.append([use, {"cook": "sign:cook", "feed": "feeder", "soil": Heap.ID, "hang": Bunches.ID, "dry": Dried.RACK, "colour": "gift:" + id, "glaze": Kin.WHEEL, "grass": "fibre", "arrange": "clay_vase", "knit": "knitting_basket", "rope": "rope"}[use]])
		if Cuttings.GIVES.get(id, {}).has("fibre"):
			out.append(["grass", "fibre"])
	var tags: Array = sim.content.plants[id].tags
	if Links.has(sim, "shade") and Shade.gives(sim, id):
		out.append(["shade", "seed:taro"])
	if Links.has(sim, "bees") and tags.any(func(t: String) -> bool: return t in Links.FOR_BEES):
		out.append(["bees", "bee"])
	if Links.has(sim, "moths") and "night" in tags:
		out.append(["moths", "hawk_moths"])
	for c: Dictionary in Kin.mine(sim):
		if c.knows and c.favourite == id and c.lives == "home":
			out.append([Kin.called(c), c.creature if c.from in ["settled", "born"] else "animals"])
	return out


## The line for it, or the one about presents alone while they know of nothing else.
static func line(sim: Sim, words: Dictionary, id: String, crab: String) -> String:
	var uses := of(sim, id)
	if uses.is_empty():
		return words.hints.present % crab
	return (words.uses.all as String).format({"what": Content.listed(uses.map(func(u: String) -> String: return words.uses[u]), "or"), "crab": crab})
