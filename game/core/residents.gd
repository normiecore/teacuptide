class_name Residents
extends RefCounted
## The four ghost crablets who climb up when the pigface flowers, and what is only theirs: they come together, stand in
## a line, and Pim says hello first. Their names, words and stories are in data/neighbours.json, and core/named.gd keeps how
## far each has got. How they stand and march is in world/crablets.gd, and play/residents.gd lets the player talk to them.

const LINE := ["pim", "bo", "dilly", "tuck"]  ## In the order they stand. Pim goes first.
const CRABLETS := "crablets"  ## What the four are called together, in content.json and state.creatures.


## The words for moments, not for one of them.
static func words() -> Dictionary:
	return Named._data.line


## Whether the four live here.
static func are_here(sim: Sim) -> bool:
	return sim.creature_step(CRABLETS) == "settled"


## The middle of the place the player has put their line, or null while they stand where they like. Kept beside when they came, as
## "stands": [x, y].
static func stands(sim: Sim) -> Variant:
	var at: Variant = sim.state.creatures.get(CRABLETS, {}).get("stands")
	return Vector2i(int(at[0]), int(at[1])) if at is Array and at.size() == 2 else null


static func stand_at(sim: Sim, tile: Vector2i) -> void:
	sim.state.creatures[CRABLETS].stands = [tile.x, tile.y]
	sim.dirty = true


## Those who are here and have not said hello, in the order of the line.
static func unmet(sim: Sim) -> Array:
	return LINE.filter(func(id: String) -> bool: return not Named.is_met(sim, id)) if are_here(sim) else []


## When the last of them said hello, or 0 while somebody hasn't.
static func met_utc(sim: Sim) -> float:
	var at := LINE.map(func(id: String) -> float: return Named.of(sim).get(id, Named.NEW).told.get("met", 0.0))
	return 0.0 if 0.0 in at else at.max()


## Which of Pim's first words fit: "new" on a first visit, "late" if they have been here since an earlier one, as in a
## home from before they had names, and otherwise "here".
static func first_words(sim: Sim) -> String:
	if float(sim.state.creatures[CRABLETS].since_utc) < float(sim.state.visit.started_utc) - 1.0:
		return "late"
	return "new" if int(sim.state.visit.number) < 2 else "here"


## The lines of a chapter as this home hears them.
static func lines(sim: Sim, id: String, chapter: Dictionary) -> Array:
	return Locals.back(sim, id) + chapter.get(first_words(sim), Named.lines(sim, chapter)) if not Named.is_met(sim, id) else Named.lines(sim, chapter)
