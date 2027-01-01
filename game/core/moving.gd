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
## As the story has it (core/story.gd), no shell turns up by itself. The one that was raised at the bay (core/raising.gd) is brought to the
## same spot once its day has come, and the home moves onto that, with what was planted there.
##
## Saved among the steps as "shell_found", "shell_looked" and "shell_moved", and in state.shell (core/shell.gd): `old` is what
## the first one looked like when it was left, {"paint": [...], "terraces": [...]}.

const PLACE := "long_sand"
const FOUND := "shell_found"
const LOOKED := "shell_looked"
const MOVED := "shell_moved"
const DAY := "moving_day"  ## The story has come to where the home may move. Whoever tells it marks this.
const IN_TIME := "shell_in_time"  ## In the state of a home begun with a build that already had the second shell. It comes to it by its story, whatever the date.

static var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/moving.json"))


## Whether the shell may turn up: enough of everybody's story has been heard, and it has turned in enough places.
static func is_time(sim: Sim) -> bool:
	if not data.open or Story.on or Shell.has_moved(sim.state):
		return false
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
	return Raising.is_towed(sim) or sim.seen(FOUND) and not Shell.has_moved(sim.state)


## Which one that is, as [its number, its size or 0 for whole].
static func which(sim: Sim) -> Array:
	return [Raising.mine(sim), Raising.size(sim)] if Raising.is_towed(sim) else [2, 0]


## A copy of the rules with everything on the new shell, to look at. Nothing done to it comes back to the home.
static func preview(sim: Sim, n := 2, size := 0) -> Sim:
	var out := Sim.new(sim.content, 1)
	out.state = sim.state.duplicate(true)
	Rooms.step_out(out)
	_across(out, float(sim.state.last_seen_utc), n, size)
	return out


## It moves in. False if there is nothing to move into.
static func move(sim: Sim, now: float) -> bool:
	if not is_there(sim):
		return false
	Then.keep(sim, now)  # As it stood on the old one, for the pictures of earlier days.
	var to := which(sim)
	Raising.park(sim, now)
	_across(sim, now, to[0], to[1])
	Raising.moved_onto(sim, to[0])
	sim.mark_seen(MOVED)
	sim.dirty = true
	return true


## `n` is the shell it moves into. On one of those in data/shells.json the gardens run on into each other, so grass
## grows wherever no boards had been laid.
static func _across(sim: Sim, now: float, n := 2, size := 0) -> void:
	if Shell.is_patched(n):
		Rooms.step_out(sim)
	var home := Rooms.garden(sim)
	if Ledge.at(sim.state) != "":  # What was laid on a ledge that isn't finished goes back into the satchel.
		for m: String in sim.state.ledge.given:
			sim.state.bag.materials[m] = int(sim.state.bag.materials.get(m, 0)) + int(sim.state.ledge.given[m])
	sim.state.ledge = Ledge.fresh(int(sim.state.crab.walks))
	var was: Array = home.terraces.duplicate()
	ShellWays.leave(sim)
	if Shell.is_patched(n):
		SharingOut.carry_out(sim, SharingOut.plan(sim, n, size), now)
	var first: Variant = sim.state.shell.get("old") if Shell.has_moved(sim.state) else null  # The one that lies at Long Sand is the first, however often it moves.
	sim.state.shell = Shell.fresh().merged({"nth": n, "moved_utc": now, "old": first if first is Dictionary else Shell.tidy_old({"paint": Shell.paint(sim.state), "terraces": was})}, true)
	if size > 0 and size < Shell.SIZES.size():
		sim.state.shell.size = size
	_open(sim, now)
	ShellWays.put_up(sim, [], now)
	if Shell.NEWER.has(n):
		Raising.bring_plants(sim, n, now)


## One of those in data/shells.json has grown to this size. Everything on it stays where it is.
static func grow_to(sim: Sim, size: int, now: float) -> void:
	if not Shell.is_newer(sim.state) or size <= Shell.size(sim.state):
		return
	var before: Array = Rooms.garden(sim).terraces.duplicate()
	sim.state.shell.size = size
	if size >= Shell.SIZES.size():
		sim.state.shell.erase("size")
	_open(sim, now)
	ShellWays.put_up(sim, before, now)
	sim.dirty = true


## All the ground that the shell has now.
static func _open(sim: Sim, now: float) -> void:
	var home := Rooms.garden(sim)
	for id: String in Shell.heights(sim.state):
		if id not in home.terraces and not (id == Growths.SUMMIT and Growths.on() and not Growths.is_ready(sim, Growths.TOP)):
			home.terraces.append(id)
	if not Shell.is_newer(sim.state) or Shell.is_patched(Shell.nth(sim.state)):  # There the player lays what they like beside it.
		return
	var laid := {}
	for item: Dictionary in home.items:
		if item.id in [Land.BOARDS, Land.LAWN] and item.has("tile"):
			laid[Sim.tile_of(item)] = true
	for level: String in Content.LAND_RECTS.keys() + Content.PATCH_LAND.keys():
		if level not in home.terraces:
			continue
		for tile in Content.land_tiles(level, home.terraces):
			if not laid.has(tile):
				home.items.append({"id": Land.LAWN, "from_place": PLACE, "skin": null, "uid": sim._uid(), "tile": [tile.x, tile.y], "turn": 0, "placed_utc": now - Land.ROOTED, "placed_at": PLACE, "back": {}})
	Land.forget()
