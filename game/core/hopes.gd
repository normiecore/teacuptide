class_name Hopes
extends RefCounted
## Something to look forward to, picked by the player from three at most: a favour for somebody, a crab nobody has met
## and something large to build. It becomes the goal at the top of the screen and stays there until it has come true or
## is let go. Nothing runs out, and nothing is lost by picking none.
## Saved as state.hope, "kind:id", or "" for none.

const RARE := ["garden", "moonmilk", "musicbox", "ember", "lantern_keeper", "frost", "stargazer", "little_giant"]  ## In the order they come within reach.
const COUNTED := {"garden": {"garden": 10}, "moonmilk": {"grown": "moonflower", "n": 4}, "lantern_keeper": {"tag": "lamp", "n": 5}}
const FIRST := ["new_beach", "tide_home", "berg"]  ## True only just now, so these are said before it.
const FAVOURS := "res://core/favours.gd"


static func ensure(sim: Sim) -> void:
	sim.state.merge({"hope": ""})


static func kind_of(hope: String) -> String:
	return hope.get_slice(":", 0)


static func id_of(hope: String) -> String:
	return hope.get_slice(":", 1)


# --- What there is to pick ----------------------------------------------------------------------------------------


## One of each kind, as "kind:id". The one already picked is always among them.
static func offers(sim: Sim) -> Array:
	var out := []
	for kind: String in ["favour", "crab", "build"]:
		var id: String = id_of(sim.state.hope) if kind_of(sim.state.hope) == kind else {"favour": _favour, "crab": _crab, "build": _build}[kind].call(sim)
		if id != "":
			out.append(kind + ":" + id)
	return out


static func favour(sim: Sim, id: String) -> Dictionary:
	if ResourceLoader.exists(FAVOURS):
		for f: Dictionary in load(FAVOURS).open(sim):
			if f.id == id or id == "":
				return f
	return {}


static func _favour(sim: Sim) -> String:
	return favour(sim, "").get("id", "")


## A rare one that is sure to come once something has been done.
static func _crab(sim: Sim) -> String:
	for id: String in RARE:
		if sim.crabs.kinds.has(id) and not sim.crabs.data.book.has(id):
			return id
	return ""


## Whatever has been begun, or the smallest large thing there isn't one of, of those somebody needs if there are any.
static func _build(sim: Sim) -> String:
	var site := Sites.standing(sim)
	if not site.is_empty():
		return Sites.of(site.id)
	var large: Array = sim.content.objects.keys().filter(func(id: String) -> bool:
		return sim.content.objects[id].get("big", false) and Patterns.knows(sim, id) and not _has(sim, id))
	var asked := large.filter(func(id: String) -> bool: return Quests.made_for(sim, id).has("line"))
	if not asked.is_empty():  # Somebody would be glad of it, so that comes before anything smaller.
		large = asked
	large.sort_custom(func(a: String, b: String) -> bool: return _size(sim, a) < _size(sim, b))
	return "" if large.is_empty() else large[0]


static func _has(sim: Sim, id: String) -> bool:
	return sim.stored_count(id) > 0 or Rooms.items(sim).any(func(i: Dictionary) -> bool: return i.id == id)


## Whether something made of other things can be kept in mind: until there is one.
static func can_keep(sim: Sim, id: String) -> bool:
	return Patterns.knows(sim, id) and not _has(sim, id) and sim.state.hope != "craft:" + id


## What it still wants, materials and parts.
static func craft_wants(sim: Sim, id: String) -> Dictionary:
	var out := {}
	var cost := Either.price(sim, id)
	for m: String in cost:
		if int(sim.state.bag.materials.get(m, 0)) < int(cost[m]):
			out[m] = int(cost[m]) - int(sim.state.bag.materials.get(m, 0))
	return out.merged(Layered.short(sim, id))


static func _size(sim: Sim, id: String) -> int:
	return sim.content.objects[id].cost.values().reduce(func(a: int, n: Variant) -> int: return a + int(n), 0)


# --- The one that is picked ---------------------------------------------------------------------------------------


static func pick(sim: Sim, hope: String) -> void:
	sim.state.hope = hope
	sim.dirty = true


## False for something from a later version of the game.
static func _known(sim: Sim, hope: String) -> bool:
	return {"crab": sim.crabs.kinds, "build": sim.content.objects, "stage": sim.content.objects, "craft": sim.content.objects, "knit": Wardrobe.garments(), "animal": Guide.MET_AT}.get(kind_of(hope), {id_of(hope): true}).has(id_of(hope))


static func _came_true(sim: Sim, hope: String) -> bool:
	var id := id_of(hope)
	match kind_of(hope):
		"crab": return sim.crabs.data.book.has(id)
		"build": return _has(sim, id) and Sites.of(Sites.standing(sim).get("id", "")) != id  # Or it is a second one, still to be built.
		"craft": return _has(sim, id)
		"stage": return Stages.standing(sim, id).is_empty()
		"favour": return favour(sim, id).is_empty()
		"knit": return Fleece.wish(sim).get("what", "") != id  # Begun, or no longer wished for.
		"animal": return sim.creature_step(id) != "" or sim.needs_met(id)
	return true


## Call about once a second. When it has come true it is let go, and whoever is listening hears of it.
static func step(sim: Sim) -> void:
	var hope: String = sim.state.hope
	if hope != "" and not _known(sim, hope):
		pick(sim, "")
	elif hope != "" and _came_true(sim, hope):
		pick(sim, "")
		sim.happened.emit("hope", hope)


## It as an idea for Nipper, like those in core/guide.gd, or {}.
static func now(sim: Sim) -> Dictionary:
	var hope: String = sim.state.hope
	if hope == "" or not _known(sim, hope) or _came_true(sim, hope):
		return {}
	var id := id_of(hope)
	var out := {"id": "", "at": "player", "uid": -1, "have": 0, "need": 0, "words": {}, "names": {}}
	match kind_of(hope):
		"animal":
			var parts := Guide.creature_parts(sim, id)
			out.merge({"id": id, "have": parts[0], "need": parts[1]}, true)
		"crab":
			var want: Dictionary = COUNTED.get(id, {})
			out.id = "hope_" + id
			if not want.is_empty() and not Deeds.holds(sim, want):
				out.merge({"have": Deeds.count(sim, want), "need": Deeds.need(want)}, true)
		"build":
			var site := Sites.standing(sim)
			if sim.can_make(id) and (site.is_empty() or Sites.of(site.id) != id):
				out.merge({"id": "hope_make", "at": "satchel", "words": {"thing": sim.content.name_of(id).to_lower()}, "show": id, "names": Names.called(sim.content, id)}, true)
			elif site.is_empty():
				var packed: Array = sim.state.bag.stored_items.filter(func(i: Dictionary) -> bool: return Sites.is_site(i.id))
				var mark: String = Sites.MARK + id if packed.is_empty() else packed[0].id
				if packed.is_empty() and not Sites.can_begin(sim, mark):  # The garden is too bare for it yet.
					return {}
				out.merge({"id": "hope_begin", "at": "satchel", "words": {"thing": sim.content.name_of(Sites.of(mark)).to_lower()}, "show": mark, "names": Names.called(sim.content, Sites.of(mark))}, true)
			else:  # One large thing at a time, so one already begun comes first.
				var whole := _size(sim, Sites.of(site.id))
				var left: int = Sites.wants(sim, site).values().reduce(func(a: int, n: int) -> int: return a + n, 0)
				out.merge({"id": "hope_build", "at": "thing", "uid": int(site.uid), "words": {"thing": sim.content.name_of(Sites.of(site.id)).to_lower(), "wants": Satchel.list(Sites.wants(sim, site))}, "have": whole - left, "need": whole,
					"names": Names.called(sim.content, Sites.of(site.id))}, true)
		"craft":  # A thing made of other things, and what is still missing for it.
			var called: String = sim.content.name_of(id).to_lower()
			if sim.can_make(id):
				out.merge({"id": "hope_make", "words": {"thing": called}}, true)
			else:
				out.merge({"id": "hope_craft", "words": {"thing": called, "wants": Satchel.list(craft_wants(sim, id))}}, true)
			out.merge({"at": "satchel", "show": id, "names": Names.called(sim.content, id)}, true)
		"stage":  # The next stage of something that stands already.
			var thing := Stages.standing(sim, id)
			var stage := Stages.next(sim.content, thing)
			var wants := Stages.wants(sim, thing)
			out.merge({"id": "hope_stage", "at": "thing", "uid": int(thing.uid), "words": {"thing": sim.content.name_of(id).to_lower(), "stage": stage.name.to_lower(), "wants": Stages.list(sim.content, wants)},
				"have": Stages.count(stage.cost) - Stages.count(wants), "need": Stages.count(stage.cost), "names": Names.called(sim.content, id)}, true)
		"knit":
			var wish := Fleece.wish(sim)
			out.merge({"id": "hope_knit", "words": {"thing": str(Wardrobe.about(id).name).to_lower()}, "have": wish.have, "need": wish.need}, true)
			var basket := Fleece.basket(sim)
			if wish.have >= wish.need:  # There is enough, so it is time to knit.
				out.merge({"id": "hope_knit_it", "have": 0, "need": 0}, true)
				if not basket.is_empty():
					out.merge({"at": "thing", "uid": int(basket.uid)}, true)
		"favour":
			var f := favour(sim, id)
			if Quests.is_lost(id):
				return Quests.lost(sim, id)
			if Favours.is_met(sim, id):  # Done, and whoever asked hasn't heard.
				out.merge({"id": "hope_tell", "words": {"who": Folk.called(f.who, sim)}}, true)
				return out
			out.merge({"id": "hope_favour", "words": {"line": f.line}, "have": int(f.get("have", 0)), "need": int(f.get("need", 0))}, true)
	return out


## Whether what is kept at the top is for somebody who is on this very beach: what they asked for is done, or carried to them.
static func waits_here(sim: Sim) -> bool:
	var f := favour(sim, id_of(sim.state.hope)) if kind_of(sim.state.hope) == "favour" else {}
	if f.is_empty() or not (Favours.all()[f.id].has("to") or Favours.is_met(sim, f.id)):
		return false
	var at := Folk.look_for(sim, f.who)
	return f.who in Folk.guests_at(sim, sim.state.crab.place) or at != "" and at == Folk.about(f.who).get("at", "") and at in [sim.state.crab.place, sim.here()]


## Puts it before everything the game would have picked by itself, except what is only true just now.
static func into(sim: Sim, ideas: Array) -> void:
	var mine := now(sim)
	if mine.is_empty():
		return
	for i in range(ideas.size() - 1, -1, -1):  # An animal is among them already.
		if ideas[i].id == mine.id:
			ideas.remove_at(i)
	var at := 0
	for i in ideas.size():
		if ideas[i].id in FIRST:
			at = i + 1
	ideas.insert(at, mine)
