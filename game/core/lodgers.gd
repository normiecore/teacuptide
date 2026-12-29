class_name Lodgers
extends RefCounted
## Who has moved into the giant crab's old shell at Long Sand (core/moving.gd). They come one at a time, each on a day that the
## player lands there, and only somebody the player has met. They still go where they always went: whoever is out on a beach
## isn't in. Kept in state.shell.old.in (core/shell.gd), so that friends
## see it too, and in state.quiet.lodging.stay: the stay on which the last one came.

const WHO := ["mapmaker", "holiday"]  ## In the order they come. Neither has a door of their own anywhere else.
const PLACE := "long_sand"


static func of(sim: Sim) -> Dictionary:
	return Calm.part(sim, "lodging")


## Whoever has moved in, whether or not they are at home now.
static func all(sim: Sim) -> Array:
	return Shell.old(sim.state)["in"] if Shell.is_second(sim.state) else []


## Whoever is there to be talked to.
static func at_home(sim: Sim) -> Array:
	return all(sim).filter(func(who: String) -> bool: return who not in Folk.guests_at(sim, PLACE) and not Folk.is_aboard(sim, who) and who != Folk.caller(sim))


## Called when the crab rests at Long Sand. Who has moved in since the last time, or "".
static func look_out(sim: Sim) -> String:
	var stay := Calm.stay(sim)
	if not Shell.is_second(sim.state) or sim.state.crab.place != PLACE or of(sim).get("stay") == stay:
		return ""
	var first := not of(sim).has("stay")
	of(sim).stay = stay
	sim.dirty = true
	if first:  # On the day of the move it is only empty.
		return ""
	for who: String in WHO:
		if who not in all(sim) and Folk.is_known(sim, who):
			var old := Shell.old(sim.state)
			old["in"].append(who)
			sim.state.shell.old = Shell.tidy_old(old)
			return who
	return ""
