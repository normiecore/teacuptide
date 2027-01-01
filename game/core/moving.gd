class_name Moving
extends RefCounted
## The one time that the giant crab changes its shell. Once its people have been through enough together, a larger one lies
## empty in the shallows at Long Sand. The player can look at their home on it as often as they like, and says when, or never:
## nothing runs out and nobody asks. Then everything stands on the new shell as it stood on the old one, square for square,
## and all of its ground is open, but for the top while the story goes on (core/growths.gd). The old shell stays on the beach in its own colours.
##
## The move is over in one step here. What is seen of it afterwards, with everybody carrying (play/moving_day.gd), changes
## nothing in the home, so it can be broken off at any moment.
##
## Saved among the steps as "shell_found", "shell_looked" and "shell_moved", and in state.shell (core/shell.gd): `old` is what
## the first one looked like when it was left, {"paint": [...], "terraces": [...]}.

const PLACE := "long_sand"
const FOUND := "shell_found"
const LOOKED := "shell_looked"
const MOVED := "shell_moved"
const IN_TIME := "shell_in_time"  ## In the state of a home begun with a build that already had the second shell. It comes to it by its story, whatever the date.

static var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/moving.json"))


## Whether the shell may turn up: enough of everybody's story has been heard, and it has turned in enough places.
static func is_time(sim: Sim) -> bool:
	if not data.open or Shell.is_second(sim.state):
		return false
	if Story.on:  # It is brought in by hand, in the fourth part.
		return sim.seen("story:towed") or Story.has_ended(sim, 4)
	if not sim.state.has(IN_TIME) and float(sim.state.created_utc) < Time.get_unix_time_from_datetime_string(data.early.begun_before) and Deeds.met(sim, data.early.after):
		return true
	if Growths.on():
		return Growths.is_ready(sim, Growths.SHELL)
	return Named.heard_all(sim) >= int(data.heard) and Deeds.met(sim, data.after)


## Called now and then. True the once that it turns up.
static func look_out(sim: Sim) -> bool:
	if sim.seen(FOUND) or not is_time(sim):
		return false
	sim.mark_seen(FOUND)
	return true


## Whether the empty shell lies off the beach.
static func is_there(sim: Sim) -> bool:
	return sim.seen(FOUND) and not Shell.is_second(sim.state)


## A copy of the rules with everything on the new shell, to look at. Nothing done to it comes back to the home.
static func preview(sim: Sim) -> Sim:
	var out := Sim.new(sim.content, 1)
	out.state = sim.state.duplicate(true)
	Rooms.step_out(out)
	_across(out, float(sim.state.last_seen_utc))
	return out


## It moves in. False if there is nothing to move into.
static func move(sim: Sim, now: float) -> bool:
	if not is_there(sim):
		return false
	Then.keep(sim, now)  # As it stood on the old one, for the pictures of earlier days.
	_across(sim, now)
	sim.mark_seen(MOVED)
	sim.dirty = true
	return true


static func _across(sim: Sim, now: float) -> void:
	var home := Rooms.garden(sim)
	if Ledge.at(sim.state) != "":  # What was laid on a ledge that isn't finished goes back into the satchel.
		for m: String in sim.state.ledge.given:
			sim.state.bag.materials[m] = int(sim.state.bag.materials.get(m, 0)) + int(sim.state.ledge.given[m])
	sim.state.ledge = Ledge.fresh(int(sim.state.crab.walks))
	sim.state.shell = Shell.fresh().merged({"nth": 2, "moved_utc": now, "old": Shell.tidy_old({"paint": Shell.paint(sim.state), "terraces": home.terraces})}, true)
	for id: String in Shell.SECOND:
		if id not in home.terraces and not (id == Growths.SUMMIT and Growths.on() and not Growths.is_ready(sim, Growths.TOP)):
			home.terraces.append(id)
