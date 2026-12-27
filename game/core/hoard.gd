class_name Hoard
extends RefCounted
## What the old gull keeps in a row at River Mouth, and how the row grows. Now and then, once he is known, he comes to the
## washing line and leaves with a peg. The line always has pegs enough, so nobody goes without anything because of him.
## The row gets shorter as his story does: see LESS. Saved in state.hoard as {pegs, visit}: how many he has, and the visit on
## which he last took one.

const WHO := "sid"
const EVERY := 3  ## Visits from one peg to the next, at least.
const MOST := 5
## What he had before anybody came. Drawn by look/models/hoard_models.gd, in this order from the left.
const FIRST := ["door_knob", "jar_lid", "thimble", "glasses", "domino", "bell", "cork"]
## The chapter on which he starts giving things back, and the one by which everything has gone.
const STOPS := "stops"
const GONE := "back"


static func ensure(sim: Sim) -> void:
	if not sim.state.get("hoard") is Dictionary:
		sim.state.hoard = {}
	var h: Dictionary = sim.state.hoard
	for part: String in ["pegs", "visit"]:
		if not (h.get(part) is int or h.get(part) is float):
			h[part] = 0
	h.pegs = clampi(int(h.pegs), 0, MOST)


static func of(sim: Sim) -> Dictionary:
	ensure(sim)
	return sim.state.hoard


## How much of the row is left, from 1 down to 0.
static func left(sim: Sim) -> float:
	if Named.is_told(sim, WHO, GONE):
		return 0.0
	return 0.5 if Named.is_told(sim, WHO, STOPS) or is_stopping(sim) else 1.0


## Whether he sits on the baker's step at Washing Cove with some of it, and would talk about it.
static func is_stopping(sim: Sim) -> bool:
	return Named.ready(sim, WHO, float(sim.state.last_seen_utc)).get("id", "") == STOPS


## Everything in the row now, from the left.
static func row(sim: Sim) -> Array[String]:
	var all: Array[String] = []
	all.assign(FIRST)
	for i in int(of(sim).pegs):
		all.append("peg")
	if has_leaf(sim) and not Named.is_told(sim, "button", "leaf"):
		all.insert(3, "leaf")
	return all.slice(0, ceili(all.size() * left(sim)))


## Whether he has been at the bowerbird's kept seat: it is gone from there, and in his row, before he owns up to it.
static func has_leaf(sim: Sim) -> bool:
	return Named.is_told(sim, WHO, "leaf") or PoolDays.next(sim, WHO) == "leaf"


## The washing line at home, or {}.
static func line(sim: Sim) -> Dictionary:
	for item: Dictionary in sim.state.home.items:
		if Sizes.kind(item.id) == "washing_line":
			return item
	return {}


## Whether he is after a peg just now, with the player at home. Never before he has been met, or it would be a gull like any other.
static func is_due(sim: Sim) -> bool:
	var h := of(sim)
	return not sim.ashore and Named.is_met(sim, WHO) and left(sim) == 1.0 and int(h.pegs) < MOST and int(sim.state.visit.number) - int(h.visit) >= EVERY and not line(sim).is_empty() \
			and Named.ready(sim, WHO, float(sim.state.last_seen_utc)).is_empty()  # Or he stays where he can be heard out.


static func take(sim: Sim) -> bool:
	if not is_due(sim):
		return false
	var h := of(sim)
	h.pegs = int(h.pegs) + 1
	h.visit = int(sim.state.visit.number)
	sim.dirty = true
	return true


## Whether he has a room under the hill that he knows of (world/neighbours/doris.gd puts him there).
static func lives_below(sim: Sim) -> bool:
	return Named.is_met(sim, WHO) and Deeds.met(sim, [{"heard": "sid:burrow"}]) and Named.is_told(sim, "doris", "ninth")


## Whether he isn't on his post at home just now: he is down at the beach, or on the line with an eye on the pegs.
static func is_out(sim: Sim, night: bool) -> bool:
	if not Named.all().has(WHO) or sim.is_walking():
		return is_due(sim) and not night
	return sim.state.crab.place == "washing_cove" or sim.state.crab.place == "river_mouth" and sim.ashore or sim.state.crab.place == "grass_shoulder" and sim.ashore and lives_below(sim) or is_due(sim) and not night
