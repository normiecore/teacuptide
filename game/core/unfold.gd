class_name Unfold
extends RefCounted
## One natural order for whatever opens a new part of the game, so that several finished together are still met one at a
## time. A thing says "turn" in its data file beside "after", the lowest first: {"after": [{"cooked": "any"}], "turn": 30}.
## What isn't a thing to make has its line in PARTS. "after" still says what has to have happened (core/deeds.gd). The turn
## only decides who comes first when several could, and that the next waits for another landing or a while.
##
## Nobody waits for the one before: whatever could come and has the lowest turn does. So nothing slow holds up the rest,
## and a home from before any of this gets them one by one instead of all on its first day.
## Kept in state.unfold as {"walks": how many the crab had made when the last one came, "last_utc", "known": {part: {"t"}}}.

const PARTS := {
	"field": {"after": [{"been": "long_sand"}, {"grown": "any", "n": 2}], "turn": 10},
	"rack": {"after": [{"made": "workbench"}, {"been": "long_sand"}], "turn": 12},
	"knitting": {"after": [{"made": "any", "n": 3}, {"walks": 2}], "turn": 14},  # The basket of wool, for whoever never sits still long enough to have it set down beside them (play/pastimes/knitting.gd).
	"fishing": {"after": [{"seen": "cup_twice"}], "turn": 22},
	"sea_finds": {"after": [{"seen": "used:workbench"}], "turn": 23},
	"own_fruit": {"after": [{"grown": "any", "n": 3}, {"cooked": "any"}], "turn": 35},
	"loft": {"after": [{"seen": "planks_used"}, {"made": "cottage"}, {"been": "grass_shoulder"}], "turn": 65},  # The room upstairs in a cottage (core/loft.gd).
	"glazes": {"after": [{"seen": "clay_8"}], "turn": 41},  # Mixing a glaze and opening the fire (core/firing.gd).
	"flowers": {"after": [{"seen": "flowers_ready"}], "turn": 43},  # Arranging flowers at the workbench (core/arranging.gd).
	"soap": {"after": [{"seen": "washed"}, {"seen": "used:workbench"}, {"grown": "coconut"}], "turn": 59},  # Soap at the workbench (core/soap.gd).
	"creek": {"after": [{"revived": "dunes:2"}], "turn": 45},
}
const LANDED := 5.0 * 60.0  ## Seconds between two, if the crab has walked somewhere since.
const STAYED := 20.0 * 60.0  ## The same if it hasn't.


static func ensure(sim: Sim) -> void:
	if not sim.state.get("unfold") is Dictionary:
		sim.state.unfold = {"walks": 0, "last_utc": null, "known": {}}


## Whether there has been time enough to enjoy the last one.
static func has_room(sim: Sim, now: float) -> bool:
	var it: Dictionary = sim.state.get("unfold", {})
	if it.get("last_utc") == null:
		return true
	var since := absf(now - float(it.last_utc))
	return since >= (LANDED if int(sim.state.crab.walks) != int(it.walks) else STAYED)


static func came(sim: Sim, now: float) -> void:
	ensure(sim)
	sim.state.unfold.walks = int(sim.state.crab.walks)
	sim.state.unfold.last_utc = now
	sim.dirty = true


static func turn_of(sim: Sim, id: String) -> int:
	return int(PARTS.get(id, sim.content.objects.get(id, Wardrobe.garments().get(id, {}))).get("turn", 0))


## Of the things that could be learnt now, those that are: all without a turn, and one of the others. Patterns.step asks.
## A part that comes sooner than any of them goes first.
static func let_through(sim: Sim, ids: Array, now: float) -> Array:
	var out := ids.filter(func(id: String) -> bool: return turn_of(sim, id) == 0)
	if not has_room(sim, now):
		return out
	var could := ids.filter(func(id: String) -> bool: return turn_of(sim, id) > 0)
	could.append_array(PARTS.keys().filter(func(id: String) -> bool: return not knows(sim, id) and Deeds.met(sim, PARTS[id].after)))
	if could.is_empty():
		return out
	could.sort_custom(func(a: String, b: String) -> bool: return turn_of(sim, a) < turn_of(sim, b))
	came(sim, now)
	if PARTS.has(could[0]):
		sim.state.unfold.known[could[0]] = {"t": now}
		sim.happened.emit("part", could[0])
	else:
		out.append(could[0])
	return out


## Whether this part has had its turn, and may be spoken of.
static func knows(sim: Sim, part: String) -> bool:
	return sim.state.get("unfold", {}).get("known", {}).has(part)


## The player came to it alone, which is the best way to meet anything. It needs no turn any more.
static func met_alone(sim: Sim, part: String, now: float) -> void:
	if knows(sim, part):
		return
	ensure(sim)
	sim.state.unfold.known[part] = {"t": now}
	sim.dirty = true


## The phone's clock went backwards.
static func shift(sim: Sim, by: float) -> void:
	var it: Dictionary = sim.state.get("unfold", {})
	if it.get("last_utc") != null:
		it.last_utc = float(it.last_utc) + by
	for one: Dictionary in it.get("known", {}).values():
		one.t = float(one.t) + by


## Broken records go, and names nobody knows stay: they come from a newer build.
static func mend(state: Dictionary, said: PackedStringArray) -> void:
	var it: Dictionary = state.unfold
	if not Mend.is_number(it.get("walks")):
		said.append("unfold.walks")
		it.walks = 0
	if it.get("last_utc") != null and not Mend.is_number(it.last_utc):
		said.append("unfold.last_utc")
	if not Mend.is_number(it.get("last_utc")):
		it.last_utc = null
	if not it.get("known") is Dictionary:
		said.append("unfold.known")
		it.known = {}
	for part: String in it.known.keys():
		if not it.known[part] is Dictionary or not Mend.is_number(it.known[part].get("t")):
			said.append("unfold.known." + part)
			it.known.erase(part)
