class_name Scenes
extends RefCounted
## Small things that happen between people and animals while the player is there and free to walk about: which there are, what
## sets each off, and whether it has been seen. All of them are in data/scenes.json. play/scenes.gd acts them out.
##
##   {"id": "rm_queue", "place": "river_mouth", "on": "ashore", "after": [...], "with": ["bartle", "queue_2"], "steps": [...]}
##
## `on` is what sets it off:
##   "ashore"                     stepping onto that beach, or into a place further in, or home if `place` is "home"
##   "made", "terrace", "part"…   any kind that Sim.happened tells of, with `what` for which one: a building that is finished, an
##                                area that opens. It then waits until the player is at `place`, also over days and restarts.
## `after` is in the language of core/deeds.gd, and `with` is who has to be there. Nobody is sent for: a scene waits until its
## people happen to be together.
##
## A scene adds nothing to the list of quests. It ends beside somebody who needs something, and the quest begins when the
## player touches them (Favours.ask), or whatever else calls that.
##
## `things` is what it leaves lying about: {"id", "what", "at", "yaw", "about", "after"}, there for as long as `after` holds. play/scenes.gd
## draws them, and a step can put one out sooner. A scene's `finds` are those that lie there from the landing on, in place of what lay there.
##
## Nothing new is saved for it. A scene that has been seen is "scene:ID" among the steps, so other words can wait for it with
## {"seen": "scene:ID"}, and one that was set off and not yet seen is "due:ID".

static var data: Dictionary = _read()


static func _read() -> Dictionary:
	var read: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/scenes.json"))
	Story.weave(read.scenes)
	return read


static func all() -> Array:
	return data.scenes


static func is_seen(sim: Sim, id: String) -> bool:
	return sim.seen("scene:" + id)


static func saw(sim: Sim, id: String) -> void:
	sim.mark_seen("scene:" + id)


## Called with everything Sim.happened tells of.
static func happened(sim: Sim, kind: String, id: String) -> void:
	for s: Dictionary in all():
		if s.on == kind and s.get("what", id) == id and not is_seen(sim, s.id):
			sim.mark_seen("due:" + s.id)


## The first scene that could play in a place, or {}. `is_there` says whether somebody is.
static func next(sim: Sim, place: String, is_there: Callable) -> Dictionary:
	for s: Dictionary in all():
		if s.place == place and not is_seen(sim, s.id) and (s.on == "ashore" or sim.seen("due:" + s.id)) \
				and Deeds.met(sim, s.get("after", [])) and s.with.all(is_there):
			return s
	return {}


## The people who are only passing and could be together in a scene the player hasn't seen, out of those who can be here today.
static func brings(sim: Sim, place: String, can: Array) -> Array:
	for s: Dictionary in all():
		if s.place != place or is_seen(sim, s.id) or not Deeds.met(sim, s.get("after", [])):
			continue
		var who: Array = s.with.filter(func(id: String) -> bool: return Folk.people().has(id) and Folk.usual_place(sim, id) != place)
		if not who.is_empty() and who.all(func(id: String) -> bool: return id in can):
			return who
	return []


## Word of somebody ashore for a player who has been busy at home, or {}. It is told once, and never says they were missed.
static func news(sim: Sim) -> Dictionary:
	for n: Dictionary in data.news:
		if not is_seen(sim, n.id) and Deeds.met(sim, n.after):
			return n
	return {}


## What lies about there, left by scenes.
static func things(sim: Sim, place: String) -> Array:
	return data.things.get(place, []).filter(func(t: Dictionary) -> bool: return Deeds.met(sim, t.after))


## What the player finds changed on coming back, before the scene about it has begun: its `finds`.
static func finds(sim: Sim, place: String) -> Array:
	for s: Dictionary in all():
		if s.has("finds") and s.place == place and not is_seen(sim, s.id) and Deeds.met(sim, s.get("after", [])):
			return s.finds
	return []


## Those who are only there to be looked at, such as a queue of penguins: [{id, model, kind, at, yaw, has, about}]. Each
## stands in the first of its `places` whose `after` holds, and isn't there if none does. `at` is "step" for one who goes from
## door to door in the town on the hill.
static func extras(sim: Sim, place: String) -> Array:
	var out := []
	for e: Dictionary in data.extras.get(place, []):
		for spot: Dictionary in e.places:
			if Deeds.met(sim, spot.get("after", [])):
				out.append(e.merged(spot, true).merged(Hill.donkey(sim) if spot.at is String else {}, true))
				break
	return out


static func by_id(id: String) -> Dictionary:
	for s: Dictionary in all():
		if s.id == id:
			return s
	return {}


## One of those who only stand about, or {}.
static func extra(place: String, id: String) -> Dictionary:
	for e: Dictionary in data.extras.get(place, []):
		if e.id == id:
			return e
	return {}


## Whether a friend who sees it at somebody else's may hear what is said: not when it speaks of what hasn't come up at their own
## home. What it asks not to have happened yet doesn't matter, since that only says it is an early one.
static func tells_nothing(sim: Sim, s: Dictionary) -> bool:
	return Deeds.met(sim, s.get("after", []).filter(func(want: Dictionary) -> bool: return not want.has("not")))


## One of the things a scene leaves lying about, or {}.
static func thing(place: String, id: String) -> Dictionary:
	for t: Dictionary in data.things.get(place, []):
		if t.id == id:
			return t
	return {}
