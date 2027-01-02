class_name Lenses
extends RefCounted
## Which lenses the player has for the camera (play/glass.gd), and how the others are earned: Mr Dace, on Long Sand, has four in his
## bag and a list of animals for each. The player picks a list, photographs four of its five at home, and the lens is theirs.
## A list is a favour (data/favours.json, those with "lens"), so it stands in the quests like any other. One is open at a time, and it can
## be changed for another with nothing lost: who has been photographed is kept whether or not anybody has asked. While a list is open
## he stays where he is, and animals on it that the home has something for come as soon as the light is right (Wildlife.about).
## Saved in state.lenses as {have: [lens], shot_utc: {animal: when}, on: the lens the camera was last used with,
## at: {lens: how long it was then, or how large the macro showed somebody}}. Nothing of it leaves the phone but in the player's own copies.

const FROM := "holiday"  ## Who has them.
const PLACE := "long_sand"  ## Where he waits while a list is open.
const SMALLEST := 0.03  ## Of the height of the picture: anybody smaller than this in it can't be told from a leaf.


static func ensure(sim: Sim) -> void:
	of(sim)


static func of(sim: Sim) -> Dictionary:
	if not sim.state.has("lenses"):
		sim.state.lenses = {}
	var l: Dictionary = sim.state.lenses
	if l.size() < 4:
		l.merge({"have": [], "shot_utc": {}, "on": "kit", "at": {}})
	return l


## The one everybody has, and then the others in the order they came.
static func owned(sim: Sim) -> Array:
	return ["kit"] + (of(sim).have as Array).filter(func(id: Variant) -> bool: return id is String and id != "kit" and Glass.LENSES.has(id))


## The lens that was on last. One that isn't the player's any more, or never was, makes it the first.
static func last_on(sim: Sim) -> String:
	return of(sim).on if of(sim).on in owned(sim) else "kit"


static func give(sim: Sim, lens: String) -> bool:
	if lens in owned(sim) or not Glass.LENSES.has(lens):
		return false
	of(sim).have.append(lens)
	sim.dirty = true
	return true


# --- His lists ------------------------------------------------------------------------------------------------------


static func is_list(favour: String) -> bool:
	return Favours.all().get(favour, {}).has("lens")


static func lists() -> Array:
	return Favours.all().keys().filter(is_list)


## The list the player is at, or "".
static func open_list(sim: Sim) -> String:
	for id: String in Favours.open_ids(sim):
		if is_list(id):
			return id
	return ""


## Those that can be picked now: whatever isn't done, but for the one that is open.
static func to_pick(sim: Sim) -> Array:
	return lists().filter(func(id: String) -> bool: return not Favours.of(sim).done.has(id) and not Favours.is_open(sim, id))


static func pick(sim: Sim, id: String, now: float) -> void:
	var before := open_list(sim)
	if before == id:
		return
	if before != "":
		Favours.of(sim).asked.erase(before)
	Favours.of(sim).asked[id] = now  # Not by Favours.ask: it takes nobody's turn to ask for something today.
	sim.dirty = true


static func animals(id: String) -> Array:
	return Favours.all()[id].want[0].shot


## Who on the open list hasn't been photographed yet.
static func wanted(sim: Sim) -> Array:
	var id := open_list(sim)
	if id == "" or Favours.is_met(sim, id):
		return []
	return animals(id).filter(func(a: String) -> bool: return not of(sim).shot_utc.has(a))


## Whether somebody is on any of his lists. Nobody else is written down.
static func is_listed(animal: String) -> bool:
	return lists().any(func(id: String) -> bool: return animal in animals(id))


## These were in a picture taken at home. Returns whoever of them is new on the open list.
static func shot(sim: Sim, ids: Array, now: float) -> Array:
	var new := wanted(sim).filter(func(a: String) -> bool: return a in ids)
	for a: String in ids:
		if is_listed(a) and not of(sim).shot_utc.has(a):
			of(sim).shot_utc[a] = now
			sim.dirty = true
	return new


## Whether he stays put, so that he can be found when the list is done.
static func keeps(sim: Sim, who: String) -> bool:
	return who == FROM and open_list(sim) != ""
