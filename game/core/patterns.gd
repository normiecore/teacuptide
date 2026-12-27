class_name Patterns
extends RefCounted
## Things to make or sew that a home learns later, once something has happened. A thing says so itself with "after" in
## its data file, in the language of core/deeds.gd: "after": [{"favour": "nells_kettle"}]. Without one, everybody knows
## it from the first day, and nothing that could once be made is ever given an "after".
## Saved in state.patterns_utc as {id: when it was learnt} and state.patterns_new, those the player has not been shown.
## Once learnt it stays learnt, whatever becomes of the reason.
##
## Two more things a data file may say. "day" is the first day played on which it can come. Those come at most TWO a
## day, the earliest first, so that there is something new each time and never a heap of it, and nothing is lost by
## staying away: only days played are counted, in state.patterns_days, and one after a long while away counts for three. "from": "reward" waits to be handed over with learn().

const TWO := 2
const LONG_AWAY := 5.0 * 86400.0  ## Seconds between two days played, after which the second counts for THREE.
const THREE := 3
const HANDFUL := 6  ## What a home begun before any of this gets on its first day.
const NEW_DAY := 16.0 * 3600.0  ## Seconds after the last day played began. An evening and the next lunchtime are two days.
const AT_ONCE := 3  ## How many of those with a day are looked into each second.


static func ensure(sim: Sim) -> void:
	sim.state.merge({"patterns_utc": {}, "patterns_new": []})
	if not sim.state.has("patterns_days"):
		var been := maxi(1, mini(int(sim.state.visit.number), ceili((float(sim.state.last_seen_utc) - float(sim.state.created_utc)) / 86400.0)))
		sim.state.patterns_days = {"n": been, "began_utc": float(sim.state.last_seen_utc) if been > 1 else float(sim.state.created_utc), "left": HANDFUL if been > 1 else TWO}


static func _count_days(sim: Sim, now: float) -> bool:
	var days: Dictionary = sim.state.patterns_days
	days.began_utc = minf(float(days.began_utc), now)  # A home from an earlier build may still have a day to come here.
	if now - float(days.began_utc) < NEW_DAY:
		return false
	var counts := THREE if now - float(days.began_utc) >= LONG_AWAY else 1  # Or somebody who comes once a week waits most of a year.
	days.n = int(days.n) + counts
	days.began_utc = now
	days.left = maxi(int(days.left), maxi(TWO, counts))  # The handful an older home is owed comes even if the first of them has to wait.
	sim.dirty = true
	return true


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
static func step(sim: Sim, now: float, all_of_them := false) -> Array:
	var waiting := all(sim)
	var learnt := waiting.keys().filter(func(id: String) -> bool: return not sim.state.patterns_utc.has(id) and Deeds.met(sim, waiting[id]))
	learnt = Unfold.let_through(sim, learnt, now)
	for id: String in learnt:
		learn(sim, id, now)
	if _count_days(sim, now):
		all_of_them = true
	return learnt + _todays(sim, now, all_of_them)


static var _next := 0


static func _todays(sim: Sim, now: float, all_of_them: bool) -> Array:
	var days: Dictionary = sim.state.patterns_days
	var out := []
	if int(days.left) < 1:
		return out
	var dated := sim.content.by_day()
	for i in dated.size() if all_of_them else mini(AT_ONCE, dated.size()):
		if not all_of_them:
			_next = (_next + 1) % dated.size()
		var id: String = dated[i if all_of_them else _next]
		var about: Dictionary = sim.content.objects[id]
		if int(about.day) > int(days.n) or sim.state.patterns_utc.has(id) or not Deeds.met(sim, about.get("after", [])):
			continue
		learn(sim, id, now)
		out.append(id)
		days.left = int(days.left) - 1
		if int(days.left) < 1:
			break
	return out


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
