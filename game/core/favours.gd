class_name Favours
extends RefCounted
## What people ask for. Somebody says what they would like in their own words, doing it at any time counts, even before it
## was asked, and the next time they are spoken to they notice and hand something over. None can run out, fail or be
## missed, one person asks one thing at a time, and never more than three are open. What was found and what is slow to build
## don't count. It is also remembered here which moments of the story have been told.
## Each of them, with its words, is in data/favours.json. What it waits for is in the language of core/deeds.gd.
## Saved in state.favours as {asked: {id: utc}, done: {id: utc}, told: {id: utc}, visit, owed: [thing]}. `visit` is when the last
## was asked, and `owed` is what was handed over before this version of the game knew it.

const MOST_OPEN := 3
const BETWEEN := 40.0 * 3600.0  ## From one lost thing to the next, in seconds.
const MEANWHILE := 6  ## Or this many things heard since the last was found.

static var _data: Dictionary = _read()
static var _all := {}


static func _read() -> Dictionary:
	var read: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/favours.json"))
	Story.weave(read.favours)
	_all = {}
	return read


static func all() -> Dictionary:
	if _all.is_empty():
		for f: Dictionary in _data.favours:
			_all[f.id] = f
		for f: Dictionary in _data.found:
			_all[f.id] = f.merged({"who": f.to})
		for id: String in SeaFinds.all():
			if SeaFinds.is_owned(id):  # Its `after` is for the sea, not for them.
				_all[id] = {"id": id, "who": SeaFinds.all()[id].to, "washed": true}.merged(SeaFinds.all()[id])
	return _all


static func ensure(sim: Sim) -> void:
	for id: String in of(sim).owed.duplicate():
		if sim.content.objects.has(id):
			sim.state.favours.owed.erase(id)
			hand_over(sim, {"thing": id}, "", 0.0)


static func of(sim: Sim) -> Dictionary:
	if not sim.state.has("favours"):
		sim.state.favours = {}
	var f: Dictionary = sim.state.favours
	if f.size() < 5:
		f.merge({"asked": {}, "done": {}, "told": {}, "visit": 0, "owed": []})
	return f


# --- What is open, for whoever shows it ---------------------------------------------------------------------------------


static func open_ids(sim: Sim) -> Array:
	var f := of(sim)
	return f.asked.keys().filter(func(id: String) -> bool: return all().has(id) and not f.done.has(id))


## At most three of {id, who, place, line, have, need}. `line` is one plain sentence, and `place` where to look for them, or "".
static func open(sim: Sim) -> Array:
	return open_ids(sim).map(func(id: String) -> Dictionary:
		var a: Dictionary = all()[id]
		var want: Dictionary = a.want[0] if a.has("want") and a.want.size() == 1 else {}
		return {"id": id, "who": a.get("to", a.who), "place": Folk.look_for(sim, a.get("to", a.who)), "line": line_of(id),
			"have": Deeds.count(sim, want) if not want.is_empty() else 0, "need": Deeds.need(want) if not want.is_empty() else 0})


## What it is called wherever it is listed: whose trouble it is, if that is known, or what they asked for.
static func line_of(id: String) -> String:
	return all()[id].get("need", all()[id].line)


static func done(sim: Sim) -> Dictionary:
	return of(sim).done


static func is_open(sim: Sim, id: String) -> bool:
	return of(sim).asked.has(id) and not of(sim).done.has(id)


## Something large that is built over many visits. Nobody else, nor whoever asked for it, waits for it with what they want.
static func is_slow(id: String) -> bool:
	return all()[id].get("slow", false)


# --- Asking and finishing -----------------------------------------------------------------------------------------------


## What this person would ask for now, or "". One new thing on each beach, whoever asks, so it never comes to a list of jobs.
static func next_from(sim: Sim, who: String) -> String:
	var open_now := open_ids(sim).filter(takes_a_turn)  # What was lost and what is slow take nobody's turn.
	var is_full := int(of(sim).visit) == int(sim.state.visit.number) or open_now.size() >= MOST_OPEN
	if open_ids(sim).any(func(id: String) -> bool: return not is_lost(id) and not is_slow(id) and all()[id].who == who):
		return ""
	for id: String in all():
		if all()[id].who == who and not is_lost(id) and not Lenses.is_list(id) and not (is_full and not all()[id].get("apart", false)) and not of(sim).asked.has(id) and Deeds.met(sim, all()[id].get("after", [])):
			return id
	return ""


## What was found takes nobody's turn, nor does what a whole place starts with ("apart"): nobody walks all the way up to it and
## is told nothing because of a favour down on the beach.
static func takes_a_turn(id: String) -> bool:
	return not is_lost(id) and not is_slow(id) and not all()[id].get("apart", false)


static func ask(sim: Sim, id: String, now: float) -> void:
	of(sim).asked[id] = now
	if not all()[id].get("apart", false):
		of(sim).visit = int(sim.state.visit.number)
	sim.dirty = true


## The giant crab has come to another beach, where somebody may ask for something.
static func landed(sim: Sim) -> void:
	of(sim).visit = 0


## Something somebody lost, which the sea brings back: into the old boat, or in a lump (core/sea_finds.gd).
static func is_lost(id: String) -> bool:
	return all().get(id, {}).has("find") or is_washed(id)


static func is_washed(id: String) -> bool:
	return all().get(id, {}).has("washed")


## What the tide has left in the old boat for somebody the player knows, or "". Now and then, one at a time, and it lies
## there until it is taken. What was taken goes back to them whenever the player likes.
static func adrift(sim: Sim, now: float) -> String:
	for f: Dictionary in _data.found:
		if is_open(sim, f.id) or absf(now - float(of(sim).asked.get(f.id, -INF))) < BETWEEN and Named.heard_since(sim, float(of(sim).asked[f.id])) < MEANWHILE:
			return ""
	for f: Dictionary in _data.found:
		if not of(sim).asked.has(f.id) and Folk.is_known(sim, f.to) and Deeds.met(sim, f.after):
			return f.id
	return ""


static func find(sim: Sim, id: String, now: float) -> void:
	of(sim).asked[id] = now
	sim.dirty = true


## Whether what it asks for has been done. Something to be carried is done when it is handed over, not before.
static func is_met(sim: Sim, id: String) -> bool:
	return not all()[id].has("to") and Deeds.met(sim, all()[id].want)


## Something this person asked for that is done and that they have not heard about yet, or "".
static func ready_from(sim: Sim, who: String) -> String:
	for id: String in open_ids(sim):
		if all()[id].who == who and is_met(sim, id):
			return id
	return ""


## What the player is carrying for this person, or "".
static func parcel_for(sim: Sim, who: String) -> String:
	for id: String in open_ids(sim):
		if all()[id].get("to", "") == who:
			return id
	return ""


## Everything being carried from one person to another.
static func parcels(sim: Sim) -> Array:
	return open_ids(sim).filter(func(id: String) -> bool: return all()[id].has("to"))


## Settles it and hands over what is given for it. Returns that, as hand_over does.
static func finish(sim: Sim, id: String, now: float) -> Dictionary:
	if of(sim).done.has(id):
		return {}
	if not of(sim).asked.has(id):
		ask(sim, id, now)
	of(sim).done[id] = now
	sim._event("favour", id, now)
	sim.happened.emit("favour", id)
	return hand_over(sim, all()[id].get("gives", {}), all()[id].get("to", all()[id].who), now)


## Something in the story has been told, and what waits for it can go on.
static func tell(sim: Sim, id: String, now: float) -> void:
	if not of(sim).told.has(id):
		of(sim).told[id] = now
		sim.dirty = true


static func is_told(sim: Sim, id: String) -> bool:
	return of(sim).told.has(id)


## Gives the player one thing: {"keepsake"}, {"garment"}, {"thing"} to put out at home, {"seed"}, {"dish"}, {"lens"}, {"cup"} or {"plate"}, which goes onto the postbox by itself (core/post.gd). A {"pattern"} needs
## no giving, because what can be made says itself which favour it waits for. Returns what was really handed over.
static func hand_over(sim: Sim, gives: Dictionary, from: String, now: float) -> Dictionary:
	var out := {}
	for kind: String in gives:
		var id: String = gives[kind]
		match kind:
			"keepsake":
				if Berg.has_keepsake(sim, id):
					continue
				sim.state.bag.keepsakes.append(id)
				sim._event("found", id, now)
			"garment":
				if Wardrobe.has(sim, id):
					continue
				Wardrobe.find(sim, id, now)
			"thing":
				if not sim.content.objects.has(id):
					of(sim).owed.append(id)
					continue
				sim.state.bag.stored_items.append({"id": id, "from_place": sim.here(), "skin": null, "memory": "given", "by": from})
			"seed":
				sim.state.bag.seeds[id] = int(sim.state.bag.seeds.get(id, 0)) + 1
				sim.state.bag.seed_sources[id] = sim.here()
			"dish":
				Kitchen.give_bowl(sim, id)
			"lens":
				if not Lenses.give(sim, id):
					continue
			"cup":  # Straight onto the dresser at home, with a plan of the home as it stands today.
				Then.keep(sim, now)
				if not Cups.give(sim, id, now):
					continue
		out[kind] = id
	sim.dirty = true
	return out


## Cups that somebody gave back before this version of the game had any to give. Once at the start of a visit.
static func new_visit(sim: Sim) -> void:
	for id: String in of(sim).told:
		var cup: String = Folk.moments().get(id, {}).get("gives", {}).get("cup", "")
		if cup != "":
			Cups.give(sim, cup, float(of(sim).told[id]))


## Every day that is written down here, for when the phone's clock was ahead. Nothing waits for them.
static func dates(sim: Sim) -> Array:
	return [of(sim).asked, of(sim).done, of(sim).told]
