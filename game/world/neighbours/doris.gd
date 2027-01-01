extends RefCounted
## Doris the wombat. She digs at the foot of Long Sand until somebody has heard what she would like, and from then on she is
## under the hill behind Grass Shoulder: beside whatever is being dug, and otherwise going round her rooms with the time of
## day. Once the way through is open she sits in the Middle in the evening, unless she has something to tell. Where her words are: data/neighbours.json.
## Whoever lives behind the inner door is put there too, from the day they come to it.

const SANDS := Vector2i(14, 7)  ## Not (12, 5), the only spot there with room for something large to come ashore.
## Where she is in the burrows at each time of day, and what she does there: [spot, yaw, acts]. Never where something lies to be picked up, nor behind the wall in front.
const ROOMS := {
	"dawn": [Vector2i(6, 2), 0.4, [["pat", 4.0], ["", 5.0]]],
	"day": [Vector2i(8, 8), 0.3, [["", 6.0], ["pat", 3.0], ["", 4.0], ["dig", 3.4]]],
	"dusk": [Vector2i(8, 11), 0.0, [["sit", 14.0], ["", 5.0]]],
	"night": [Vector2i(2, 8), 0.6, [["rest", 20.0], ["", 4.0]]],
}
const DIGGING := [["dig", 4.0], ["", 2.5], ["dig", 3.0], ["pat", 2.4]]
const BESIDE := [Vector2i(5, 13), Vector2i(3, 9), Vector2i(5, 2)]  ## Next to each of Burrows.DIGS.


static func here(sim: Sim, place: String, light: String) -> Dictionary:
	if not Named.all().has("doris"):
		return {}
	if place != where(sim, light):
		return _behind_the_door(sim, place)
	match place:
		"long_sand":
			return {"doris": {"at": SANDS, "yaw": 0.5, "acts": DIGGING}}
		"middle":
			return {"doris": {"at": _in("middle", Shore.SPOTS.middle.doris), "yaw": -0.4, "acts": ROOMS.dusk[2]}}
	var out := _behind_the_door(sim, place)
	var dug := Named.did(sim, "doris", "dug")
	if dug < BESIDE.size():
		out.doris = {"at": _in("burrows", BESIDE[dug]), "yaw": PI, "acts": DIGGING}
	else:
		var now: Array = ROOMS[light]
		if light == "day" and Story.on and Story.has_begun(sim, 4):  # The wall she can't get to stay up is there (data/story/jobs_4.json), and hers to look at.
			now = [ROOMS.dusk[0], now[1], now[2]]
		out.doris = {"at": _in("burrows", now[0]), "yaw": now[1], "acts": now[2]}
	return out


## The place she is in now. She doesn't go under the hill in a game that has no burrows yet.
static func where(sim: Sim, light: String) -> String:
	if not sim.content.places.has("burrows") or not Named.is_told(sim, "doris", "wants"):
		return "long_sand"
	if light != "dusk" or not Ways.is_open(sim, "hill"):
		return "burrows"
	return "middle" if Named.ready(sim, "doris", float(sim.state.last_seen_utc)).is_empty() else "burrows"  # Where In mind says to look.


static func _behind_the_door(sim: Sim, place: String) -> Dictionary:
	if place != "burrows" or not Hoard.lives_below(sim):
		return {}
	return {"sid": {"at": _in("burrows", Shore.SPOTS.burrows.ninth), "yaw": -PI / 2.0}}


static func _in(place: String, tile: Variant) -> Vector2i:
	return Vector2i(tile[0], tile[1]) + Shore.ORIGIN[place]
