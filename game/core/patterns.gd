class_name Patterns
extends RefCounted
## Things to make or sew that a home learns later, once something has happened. A thing says so itself with "after" in
## its data file, in the language of core/deeds.gd: "after": [{"favour": "nells_kettle"}]. Without one, everybody knows
## it from the first day, and nothing that could once be made is ever given an "after".
## Saved in state.patterns_utc as {id: when it was learnt} and state.patterns_new, those the player has not been shown.
## Once learnt it stays learnt, whatever becomes of the reason.
##
## Two more things a data file may say. "day" is a place in a row: those come one at a time, the lowest first, one for every
## EACH kinds of thing the player has made, sewn or cooked and parts of anybody's story they have heard, and never two close
## together (core/unfold.gd). So there is something new now and then and never a heap of it, however long or short a day is.
## "from": "reward" waits to be handed over with learn().
##
## Days played are counted too, in state.patterns_days, for whatever else goes by them, and one after a long while away
## counts for three. Its "left" is read by older builds only, and "ahead" is how much more than it had done a home
## from one of those had been given, so that the next still comes after EACH.

const EACH := 3
const LONG_AWAY := 5.0 * 86400.0  ## Seconds between two days played, after which the second counts for THREE.
const THREE := 3
const NEW_DAY := 16.0 * 3600.0  ## Seconds after the last day played began. An evening and the next lunchtime are two days.


static func ensure(sim: Sim) -> void:
	sim.state.merge({"patterns_utc": {}, "patterns_new": []})
	if not sim.state.has("patterns_days"):
		var been := maxi(1, mini(int(sim.state.visit.number), ceili((float(sim.state.last_seen_utc) - float(sim.state.created_utc)) / 86400.0)))
		sim.state.patterns_days = {"n": been, "began_utc": float(sim.state.last_seen_utc) if been > 1 else float(sim.state.created_utc), "left": 2}


static func _count_days(sim: Sim, now: float) -> void:
	var days: Dictionary = sim.state.patterns_days
	days.began_utc = minf(float(days.began_utc), now)  # A home from an earlier build may still have a day to come here.
	if now - float(days.began_utc) < NEW_DAY:
		return
	var counts := THREE if now - float(days.began_utc) >= LONG_AWAY else 1  # Or somebody who comes once a week waits most of a year.
	days.n = int(days.n) + counts
	days.began_utc = now
	sim.dirty = true


## The phone's clock went backwards, and the next day comes no later for it.
static func shift(sim: Sim, by: float) -> void:
	sim.state.patterns_days.began_utc = float(sim.state.patterns_days.began_utc) + by


## How many days somebody has come and played.
static func days_played(sim: Sim) -> int:
	return int(sim.state.patterns_days.n)


## Everything that has to be learnt, with what it waits for.
static func all(sim: Sim) -> Dictionary:
	var out := {}
	for group: Dictionary in [sim.content.objects, Wardrobe.garments()]:
		for id: String in group:
			if group[id].has("after") and not group[id].has("day") and group[id].get("from") != "reward":
				out[id] = group[id].after
	return out


## Whether something is learnt later, going by its data file.
static func waits(about: Dictionary) -> bool:
	return about.has("after") or about.has("day") or about.get("from") == "reward"


static func knows(sim: Sim, id: String) -> bool:
	return sim.state.patterns_utc.has(id) or not (waits(sim.content.objects.get(id, {})) or waits(Wardrobe.garments().get(id, {})))


## Call about once a second while the game is open, and once on coming back. Returns whatever has just been learnt.
static func step(sim: Sim, now: float) -> Array:
	var waiting := all(sim)
	var learnt := waiting.keys().filter(func(id: String) -> bool: return not sim.state.patterns_utc.has(id) and Deeds.met(sim, waiting[id]))
	learnt = Unfold.let_through(sim, learnt, now)
	for id: String in learnt:
		learn(sim, id, now)
	_count_days(sim, now)
	return learnt + _next_in_row(sim, now)


## The next of those with a "day", if there has been enough else since the last.
static func _next_in_row(sim: Sim, now: float) -> Array:
	if not Unfold.has_room(sim, now):
		return []
	var row := sim.content.by_day()
	var left := row.filter(func(id: String) -> bool: return not sim.state.patterns_utc.has(id))
	if left.is_empty():
		return []
	var had := EACH * (row.size() - left.size())
	if not Mend.is_number(sim.state.patterns_days.get("ahead")):
		sim.state.patterns_days.ahead = maxi(0, had - done(sim))
	if done(sim) + int(sim.state.patterns_days.ahead) < had + EACH:
		return []
	for id: String in left:
		if Deeds.met(sim, sim.content.objects[id].get("after", [])):
			learn(sim, id, now)
			Unfold.came(sim, now)
			return [id]
	return []


## How many kinds of thing have been made, sewn or cooked, and how much has been heard.
static func done(sim: Sim) -> int:
	return ["made", "sewed", "cooked"].reduce(func(sum: int, kind: String) -> int: return sum + Deeds._dates(sim, kind).size(), Named.heard_all(sim))


## Learnt here and now, whatever it was waiting for. Returns whether it is news.
static func learn(sim: Sim, id: String, now: float) -> bool:
	if knows(sim, id):
		return false
	sim.state.patterns_utc[id] = now
	sim.state.patterns_new.append(id)
	sim.dirty = true
	sim.happened.emit("pattern", id)
	return true


## Learnt, and not yet shown to the player.
static func fresh(sim: Sim) -> Array:
	return sim.state.patterns_new.filter(func(id: String) -> bool: return sim.content.objects.has(id) and not sim.content.objects[id].get("found", false) or Wardrobe.garments().has(id))


static func shown(sim: Sim, id: String) -> void:
	if id in sim.state.patterns_new:
		sim.state.patterns_new.erase(id)
		sim.dirty = true
