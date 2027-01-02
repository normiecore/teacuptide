class_name Ways
extends RefCounted
## Doors that lead from one place on foot to another that isn't the next one along: a burrow through a hill, a line
## across a valley, a stair. Whoever comes out behind another landing finds that the crab has walked round to meet them.
## A new way is one entry here, a spot of its own in Shore.SPOTS at both ends, and something drawn there to touch.
##   ends   [[place, spot], [place, spot]]
##   after  what must have happened first (core/deeds.gd). With nothing there it is always open
##   shut   the lines for whoever tries it before that (ways in words.json)
##   sound  what is heard on the way
##   led    there is no door to touch: somebody takes the player there, once

const ALL := {
	"hill": {"ends": [["middle", "burrow"], ["burrows", "far_door"]], "after": [{"chapter": "doris:hers"}], "shut": "hill", "sound": "dig"},
	"gull": {"ends": [["river_mouth", "path"], ["grass_shoulder", "round_door"]], "after": [], "shut": "", "sound": "step", "led": true},
	"coast": {"ends": [["long_sand", "coast"], ["river_mouth", "coast"]], "after": [], "shut": "", "sound": "step", "led": true},
	"rope": {"ends": [["green_pool", "rope"], ["middle", "rope"]], "after": [{"chapter": "monty:opening"}, {"heard": "doris:hers"}], "shut": "rope", "sound": "creak"},
}
const PULLS := 3  ## On the rope at the Green Pool, before the basket has come over for the first time.
## For tests and pictures: ways that are open whatever has happened.
static var early := []


static func is_open(sim: Sim, id: String) -> bool:
	return id in early or can_be(sim, id) and Deeds.met(sim, ALL[id].after)


## How many of the pulls that bring the basket over have been done.
static func pulled(sim: Sim) -> int:
	return mini(Named.did(sim, "monty", "rope"), PULLS)


## Whether somebody who touches the door goes through.
static func can_go(sim: Sim, id: String) -> bool:
	return is_open(sim, id) and (id != "rope" or pulled(sim) >= PULLS)


## Whether both ends are places in this build.
static func can_be(sim: Sim, id: String) -> bool:
	return ALL[id].ends.all(func(e: Array) -> bool: return sim.content.landing_of(e[0]) != "")


## The doors at a place: {way: spot}.
static func at(place: String) -> Dictionary:
	var out := {}
	for id: String in ALL:
		if ALL[id].get("led", false):
			continue
		for e: Array in ALL[id].ends:
			if e[0] == place:
				out[id] = e[1]
	return out


## Where somebody comes out who goes in at `place`: [place, spot].
static func other_end(id: String, place: String) -> Array:
	var ends: Array = ALL[id].ends
	return ends[1] if ends[0][0] == place else ends[0]
