class_name NorrisWay
extends RefCounted
## Where Norris is while his story goes on (data/story/beside_3.json): by the flag until he leaves it up, beside whoever he has
## something to say to, and by the table that was laid for it. What he does about the flag is in play/story/beside_3.gd, and what his
## days are like otherwise in world/neighbours/norris.gd. Nothing here holds while the story is off.

const CAVES := "sounding_caves"
const BY_TABLE := Vector2i(11, 12)
const DOORS := 3
const LOWERS := 2  ## How often he takes the flag down again.
## Beside each of them, and which way he looks. Hetty stands where whoever is passing does (world/passers.gd).
const BESIDE := {"long_sand": [Vector2i(9, 11), -0.6], "river_mouth": [Vector2i(2, 10), -0.6], "grass_shoulder": [Vector2i(8, 10), -0.6], "sounding_caves": [Vector2i(10, 11), -0.6]}
const AT_HOME := [Vector2i(4, 8), -0.6]  ## Beside Hetty in Washing Cove.
const BY_NELL := {"washing_cove": [Vector2i(9, 10), 0.5], "long_sand": [Vector2i(6, 10), -0.5]}


## From the day the presents are in one pile until he lets it be, or the ice is there anyway.
static func is_at_flag(sim: Sim) -> bool:
	return Story.on and Named.did(sim, "norris", "pile") >= 3 and Named.did(sim, "norris", "flag") == 0 and not Named.is_told(sim, "norris", "ice")


static func goes_round(sim: Sim) -> bool:
	return Story.on and Named.chosen(sim, "norris", "right") == "back" and not Named.is_told(sim, "norris", "told") and Named.did(sim, "norris", "doors") < DOORS


static func has_party(sim: Sim) -> bool:
	return Story.on and Named.chosen(sim, "norris", "right") == "party" and not Named.is_told(sim, "norris", "told") and StoryJobs.is_done(sim, "n3_table")


## [tile, yaw] beside whoever he has come to see here, or [].
static func beside(sim: Sim, place: String) -> Array:
	if not goes_round(sim):
		return []
	if not StoryJobs.is_done(sim, "n3_door_hetty"):
		if "baker" in Folk.guests_at(sim, place):
			return AT_HOME if place == "washing_cove" else BESIDE.get(place, [])
		return []
	return BY_NELL.get(place, []) if StoryJobs.is_done(sim, "n3_door_you") and place == Cove.nell_place(sim) else []


## The first game of cards is whenever the flag is next up, and not only on a Thursday.
static func has_cards_waiting(sim: Sim) -> bool:
	return Story.on and Named.is_told(sim, "norris", "after") and not Named.is_told(sim, "ingrid", "thursday")
