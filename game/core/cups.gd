class_name Cups
extends RefCounted
## Days that mattered, each painted on a cup. data/cups.json says which days can be. Nobody is told that one could come,
## and nothing says how many there are. A cup is painted while the player is away and stands on the tea dresser when they
## come back, one a day at the most, with the day it happened written on it.
## Saved in state.cups_utc as {id: the day it is about}, state.cups_due_utc for days still to be painted, and
## state.cups_new for those nobody has picked up yet.

const DAY := 86400.0
const GAP := 16.0 * 3600.0  ## Between two painted cups: one a day, also for somebody who plays a little earlier the next day.
const AT_ONCE := 4  ## How many a home from before there were cups finds on the shelf the first time.
const CHANGED := 9  ## Things that must stand differently now for looking back to be worth it.
const DRESSER := "tea_dresser"

static var _all := {}


static func all() -> Dictionary:
	if _all.is_empty():
		for c: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://data/cups.json")).cups:
			_all[c.id] = c
	return _all


static func ensure(sim: Sim) -> void:
	sim.state.merge({"cups_utc": {}, "cups_due_utc": {}, "cups_new": [], "cup_painted_utc": null})
	Then.ensure_first(sim)


# --- Which there are ----------------------------------------------------------------------------------------------


static func has(sim: Sim, id: String) -> bool:
	return sim.state.get("cups_utc", {}).has(id)


## The cups of this home, in the order of the days they are about.
static func of(sim: Sim) -> Array:
	var out: Array = sim.state.cups_utc.keys().filter(func(id: String) -> bool: return all().has(id))
	out.sort_custom(func(a: String, b: String) -> bool: return sim.state.cups_utc[a] < sim.state.cups_utc[b])
	return out


## Which cups stand in somebody else's home, from what their phone says. Only which: the days are their own business.
static func tidy(given: Variant) -> Dictionary:
	var out := {}
	for id: String in all():
		if given is Dictionary and given.has(id):
			out[id] = 0.0
	return out


## [glaze, pattern] for each cup on the dresser, for drawing it.
static func on_shelf(sim: Sim) -> Array:
	if sim.state.get("cups_utc", {}).is_empty():
		return []
	var ids := all().keys()
	return of(sim).map(func(id: String) -> Array: return [all()[id].get("glaze", ""), ids.find(id) % 6])


static func is_new(sim: Sim, id: String) -> bool:
	return id in sim.state.cups_new


static func picked_up(sim: Sim, id: String) -> void:
	if is_new(sim, id):
		sim.state.cups_new.erase(id)
		sim.dirty = true


## Puts a cup on the dresser. The dresser itself comes with the first one, in the satchel. Somebody handing over their
## own cup calls this, and then it is there at once.
static func give(sim: Sim, id: String, about: float) -> bool:
	if has(sim, id) or not all().has(id):
		return false
	sim.state.cups_utc[id] = about
	sim.state.cups_due_utc.erase(id)
	sim.state.cups_new.append(id)
	if sim.stored_count(DRESSER) == 0 and not Rooms.items(sim).any(func(i: Dictionary) -> bool: return i.id == DRESSER):
		sim.state.bag.stored_items.append({"id": DRESSER, "from_place": sim.state.crab.place, "skin": null})
	sim.dirty = true
	sim.happened.emit("cup", id)
	return true


# --- How they come ------------------------------------------------------------------------------------------------


## Call about once a second. One day is looked for at a time, so that it costs nothing. When one has come, a plan of
## the home is kept with it, so that it can be seen again exactly as it stood.
static func step(sim: Sim, now: float) -> void:
	var ids := all().keys()
	var id: String = ids[int(now) % ids.size()]
	if _is_a_day(sim, id):
		_remember(sim, id, now)


## Whether this has happened, has no cup yet, and isn't somebody's own cup to give.
static func _is_a_day(sim: Sim, id: String) -> bool:
	return not all()[id].has("from") and not has(sim, id) and not sim.state.cups_due_utc.has(id) and Deeds.met(sim, all()[id].after)


static func _remember(sim: Sim, id: String, now: float) -> void:
	var at := Deeds.when(sim, all()[id].after)
	sim.state.cups_due_utc[id] = at if at > 0.0 else now
	Then.keep(sim, now)


## Once at the start of a visit. Returns the cups that have turned up.
static func new_visit(sim: Sim, now: float) -> Array:
	if sim.state.cup_painted_utc == null and sim.state.cups_utc.is_empty() and sim.state.cups_due_utc.is_empty() and now - float(sim.state.created_utc) > 4.0 * DAY:
		return _look_back(sim, now)
	for id: String in all():
		if _is_a_day(sim, id):
			_remember(sim, id, now)
	var painted: Variant = sim.state.cup_painted_utc
	if sim.state.cups_due_utc.is_empty() or painted != null and now - float(painted) < GAP:
		return []
	var due: Dictionary = sim.state.cups_due_utc
	var next: String = due.keys().reduce(func(a: String, b: String) -> String: return a if due[a] <= due[b] else b)
	sim.state.cup_painted_utc = now
	give(sim, next, float(due[next]))
	return [next]


## A home from before there were cups. Every day it is sure of is remembered, a few come at once, as far apart in time
## as they can be, and the rest turn up in the days after with their true dates.
static func _look_back(sim: Sim, now: float) -> Array:
	var known := {}
	for id: String in all():
		var at := Deeds.when(sim, all()[id].after) if _is_a_day(sim, id) else 0.0
		if at > 0.0:
			known[id] = at
	var order := known.keys()
	order.sort_custom(func(a: String, b: String) -> bool: return known[a] < known[b])
	var out := []
	for i in mini(AT_ONCE, order.size()):
		out.append(order[roundi(i * (order.size() - 1) / maxf(1.0, mini(AT_ONCE, order.size()) - 1))])
	for id: String in order:
		if id in out:
			give(sim, id, known[id])
		else:
			sim.state.cups_due_utc[id] = known[id]
	sim.state.cup_painted_utc = now
	sim.dirty = true
	return out


## Whether a cup is about a day further back than yesterday, by the calendar where the player is. Then its date needs a word, or
## it looks as if the cup had been held up. One that somebody handed over is from the day they did.
static func is_late(sim: Sim, id: String, now: float) -> bool:
	return not all()[id].has("from") and _date_of(now) - _date_of(float(sim.state.cups_utc.get(id, now))) >= 2


static func _date_of(at: float) -> int:
	return floori((at + GameClock.zone()) / DAY)


# --- Looking back -------------------------------------------------------------------------------------------------


## The day a cup shows the home on. Usually the day it is about.
static func day_shown(sim: Sim, id: String) -> float:
	var other: String = all()[id].get("shows", id)
	return float(sim.state.created_utc) if other == "moved_in" else float(sim.state.cups_utc.get(id, 0.0))


## Whether the home as it stood then is known, and is different enough from today to be worth seeing.
static func can_look_back(sim: Sim, id: String) -> bool:
	var plan := Then.plan_near(sim, day_shown(sim, id))
	return not plan.is_empty() and absf(float(plan.t) - day_shown(sim, id)) < 2.0 * DAY and Then.difference(sim, plan) >= CHANGED


## The clock has gone backwards. Days already painted keep their dates.
static func shift(sim: Sim, by: float) -> void:
	if sim.state.get("cup_painted_utc") != null:
		sim.state.cup_painted_utc += by
