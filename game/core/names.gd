class_name Names
extends RefCounted
## The names of plants, things and animals in what Nipper and the guide say: where they are in a line, and what the card
## that opens from one has to tell. What nobody has come across yet is only hinted at. Words are in data/words.json, "cards".

const LYING := {"driftwood": "driftwood", "stone": "stones", "fibre": "long grass", "seed": "seedling"}  ## What to look for in "nipper.kinds".


## How something is called inside a sentence, for spans(): {"lantern": "lantern"}. Without the little word in front of it,
## unless it has words of its own there, such as "three left boots".
static func called(content: Content, id: String) -> Dictionary:
	if id == "":
		return {}
	var name := content.name_of(id).to_lower()
	var some := content.some_of(id)
	return {name: id} if name in some else {name: id, some: id}


## Where these names are in a line, first to last: [{id, from, to}]. `names` is what is written to an id. Each is found
## once, as a word by itself, and a long one goes before a shorter one inside it.
static func spans(text: String, names: Dictionary) -> Array:
	var out := []
	var written := names.keys()
	written.sort_custom(func(a: String, b: String) -> bool: return a.length() > b.length())
	for name: String in written:
		if out.any(func(s: Dictionary) -> bool: return s.id == names[name]):
			continue
		var at := text.findn(name)
		while at >= 0 and name != "":
			var to := at + name.length()
			if not _letter(text, at - 1) and not _letter(text, to) and not out.any(func(s: Dictionary) -> bool: return at < s.to and to > s.from):
				out.append({"id": names[name], "from": at, "to": to})
				break
			at = text.findn(name, to)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.from < b.from)
	return out


static func _letter(text: String, at: int) -> bool:
	return at >= 0 and at < text.length() and text[at].to_lower() != text[at].to_upper()


## "plant", "object", "animal", "stuff", or "" for what the game doesn't know.
static func kind_of(content: Content, id: String) -> String:
	if content.plants.has(id):
		return "plant"
	if content.objects.has(id):
		return "object"
	if content.creatures.has(id):
		return "animal"
	return "stuff" if id in Materials.ALL else ""


## Whether somebody has come across it. Only plants are ever kept back: once one has been in the satchel, stood in the
## garden or lain where they have walked, it has its name. Read from what is saved anyway, so older homes know theirs.
static func known(sim: Sim, id: String) -> bool:
	if not sim.content.plants.has(id):
		return true
	var bag: Dictionary = sim.state.bag
	if bag.seeds.has(id) or bag.gifts.has(id) or bag.seed_sources.has(id) or not at_home(sim, id).is_empty():
		return true
	if not Patches.places_of(sim, id).is_empty():
		return true
	return sim.state.places.keys().any(func(place: String) -> bool:
		return sim.been_to(place) and sim.state.places[place].get("spots", []).any(func(s: Dictionary) -> bool: return s.kind == "seed:" + id))


## The first of these in the garden, or {}.
static func at_home(sim: Sim, id: String) -> Dictionary:
	for thing: Dictionary in sim.state.home.plants + sim.state.home.items:
		if thing.id == id:
			return thing
	return {}


static func fits(content: Content, id: String, want: Dictionary) -> bool:
	return id == want.get("plant", "") or want.get("tag", "none") in content.plants.get(id, content.objects.get(id, {})).get("tags", [])


## What an animal comes for: [{id, tag, have, need}]. Where anything of a kind will do, `id` is one of them: what is at
## home already, or else something they know, or else the first there is.
static func wants(sim: Sim, animal: String) -> Array:
	var out := []
	var here := {}
	for thing: Dictionary in sim.state.home.plants + sim.state.home.items:
		here[thing.id] = true
	for want: Dictionary in sim.content.creatures[animal].needs:
		var best := ""
		var most := -1
		for id: String in sim.content.that_suit(want):
			var plant: bool = sim.content.plants.has(id)
			var worth := 3 if here.has(id) else (2 if known(sim, id) and (plant or not sim.content.objects[id].cost.is_empty() and Patterns.knows(sim, id)) else int(plant))
			if worth > most:
				most = worth
				best = id
			if most == 3:  # Nothing is worth more.
				break
		out.append({"id": best, "tag": want.get("tag", ""), "have": mini(Guide.how_many(sim, want), int(want.count)), "need": int(want.count)})
	return out


## The first animal they have met that is still waiting for this, and how far along that is: {who, have, need}, or {}.
static func wanted_by(sim: Sim, id: String) -> Dictionary:
	for animal: String in Guide.MET_AT:
		if not sim.content.creatures.has(animal) or not Guide.met(sim, animal) or sim.creature_step(animal) != "" or sim.needs_met(animal):
			continue
		if Guide.short_for(sim, animal) == id:
			return {"who": animal, "have": 0, "need": 0}
		for want: Dictionary in sim.content.creatures[animal].needs:
			var have := Guide.how_many(sim, want)
			if fits(sim.content, id, want) and have < int(want.count):
				return {"who": animal, "have": have, "need": int(want.count)}
	return {}


const MAKES := 6  ## As many as a card shows of what a material goes into.


## All a card says: {id, kind, known, name, have, about, lines, uid, wants, takes, makes, opens}. `uid` is one in the garden that can
## be shown, or -1. `takes` is what goes into a thing, as `wants` is for an animal, `makes` what a material goes into, and
## `opens` what a thing that can't be made yet waits for (core/opens.gd). `have` is how much of a material there is, out of `need`
## if the card was opened from what takes it.
## `where_from` tells where a material is to be had (main.gd).
static func card(sim: Sim, words: Dictionary, id: String, where_from: Callable, need := 0) -> Dictionary:
	var said: Dictionary = words.cards
	var kind := kind_of(sim.content, id)
	var out := {"id": id, "kind": kind, "known": known(sim, id), "name": "?", "about": "", "lines": [], "uid": -1, "wants": [], "takes": [], "makes": [], "opens": [], "have": ""}
	if kind == "":
		return {}
	if not out.known:
		out.about = said.hints[id]
		out.lines.append(said.not_found)
	elif kind == "animal":
		out.name = sim.content.name_of(id)
		out.about = said.animals[id]
		if sim.creature_step(id) == "":
			out.wants = wants(sim, id)
			out.lines.append(said.visit)
		return out
	elif kind == "stuff":
		out.name = said.stuff[id]
		out.have = have(sim, words, id, need)
		out.about = words.home.stuff[id]
		var from: String = where_from.call(id)
		if from != "":
			out.lines.append(from)
		out.makes = goes_into(sim, id)
	else:
		out.name = sim.content.name_of(id)
		out.about = words[kind + "s"][id]
		var here := at_home(sim, id)
		if not here.is_empty():
			out.uid = int(here.uid)
		var line: String = said.home if out.uid >= 0 else (_plant_line(sim, words, id) if kind == "plant" else _object_line(sim, words, id, where_from))
		if line != "":
			out.lines.append(line)
		if kind == "plant":  # Where there is more of it, whatever they have of it already.
			var where := _where_it_grows(sim, words, id)
			if where != "" and where != line:
				out.lines.append(where)
		elif Patterns.knows(sim, id):
			out.takes = _takes(sim, id)
			if not Layered.wants(sim.content, id).is_empty():
				out.lines.append((said.more_parts as String).format({"what": Satchel.list(Layered.wants(sim.content, id))}))
		else:
			out.opens = Opens.waits(sim, id)
	var who := wanted_by(sim, id)
	if not who.is_empty():
		out.lines.append((said.wanted if who.need > 0 else said.wanted_stuff).format({"who": sim.content.name_of(who.who).to_lower(), "have": who.have, "need": who.need}))
	return out


static func _plant_line(sim: Sim, words: Dictionary, id: String) -> String:
	if int(sim.state.bag.seeds.get(id, 0)) > 0:
		return words.cuttings.held if Cuttings.is_one(id) else words.cards.seed
	return _where_it_grows(sim, words, id)


## Where it can be found, read from where things lie and grow (core/patches.gd, core/cuttings.gd and the places in content.json).
static func _where_it_grows(sim: Sim, words: Dictionary, id: String) -> String:
	var cut := Cuttings.places_of(sim, id)
	if not cut.is_empty():
		return (words.cuttings.where as String).format({"places": Content.listed(cut.map(func(p: String) -> String: return sim.content.place_in(p)))})
	var wild := Patches.places_of(sim, id)
	if not wild.is_empty():
		return (words.home.plant_wild as String).format({"places": Content.listed(wild.map(func(p: String) -> String: return sim.content.place_in(p)))})
	var places := sim.plant_places(id)
	if places.is_empty():
		return ""
	return (words.home.plant_where as String).format({"thing": sim.content.name_of(id), "places": Content.listed(places.map(func(p: String) -> String: return sim.content.place_in(p)))})


static func _object_line(sim: Sim, words: Dictionary, id: String, where_from: Callable) -> String:
	if sim.stored_count(id) > 0:
		return words.cards.stored
	if sim.can_make(id):
		return words.cards.make
	if not Patterns.knows(sim, id):
		return ""
	var cost := Either.price(sim, id)
	for kind: String in cost:
		if Carry.at_hand(sim, kind) < int(cost[kind]):  # What each of them is stands under it, in rows of their own.
			return where_from.call(kind)
	return ""


## What goes into a thing, with how much of it there is: [{id, tag, have, need}].
static func _takes(sim: Sim, id: String) -> Array:
	if sim.content.objects[id].get("found", false):
		return []
	var cost := Either.price(sim, id)
	return cost.keys().filter(func(m: String) -> bool: return m in Materials.ALL).map(func(m: String) -> Dictionary:
		return {"id": m, "tag": "", "have": mini(Carry.at_hand(sim, m), int(cost[m])), "need": int(cost[m])})


## What they know how to make that this goes into, whatever isn't at home yet first.
static func goes_into(sim: Sim, material: String) -> Array:
	var objects: Dictionary = sim.content.objects
	var all := objects.keys().filter(func(id: String) -> bool: return not objects[id].get("found", false) and objects[id].get("cost", {}).has(material) and Patterns.knows(sim, id))
	var had := {}
	for thing: Dictionary in Rooms.items(sim) + sim.state.bag.stored_items:
		had[thing.id] = true
	return (all.filter(func(id: String) -> bool: return not had.has(id)) + all.filter(func(id: String) -> bool: return had.has(id))).slice(0, MAKES)


## How much of a material there is, in words. On a beach only what was brought can be used, so what lies at home is said too.
static func have(sim: Sim, words: Dictionary, id: String, need := 0) -> String:
	var said: Dictionary = words.cards.have
	var here := Carry.at_hand(sim, id)
	var at_home := int(sim.state.bag.materials.get(id, 0)) - here
	var out: String = (said.of if need > 0 else said.some if here > 0 else said.none).format({"n": here, "need": need})
	return out + (" " + said.at_home.format({"n": at_home}) if at_home > 0 else "")
