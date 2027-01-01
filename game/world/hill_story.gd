class_name HillStory
extends RefCounted
## Where the people of the town on the hill, and the donkey, are while their side story goes on (data/story/beside_5.json). What is
## done there is in play/story/beside_5.gd. Nothing here holds while the story is off.

const TABLE := [10.0, 12.3]  ## Its middle, on the grid of the town.
const BEHIND := Vector2i(10, 11)  ## Where its owner stands.
const AT_END := {"at": [12.05, 12.3], "yaw": -PI * 0.5}  ## The donkey, at the right end, with his nose over it.
const HEAP := [7.8, 7.3]  ## The slates at the gate, on the grid of the path,
const ROOFER := Vector2i(3, 7)  ## and who is waiting beside them.
const STACK := [4.75, 14.35]  ## Where they go: by his own step, in the town.
const LANE := [[7.0, 9.5], [3.6, 9.6], [14.5, 9.2]]  ## Where the donkey stands to listen, one place after another.
const MORNING := [5, 12]

static var ear := 0  ## At which of them he is now.


static func _is_open(sim: Sim, id: String) -> bool:
	return StoryJobs.is_open(sim, StoryJobs.by_id(id))


## Whether the table has somebody at it: before the player has met anybody up here, and every morning once there is a place for all.
static func is_breakfast(sim: Sim, now: float) -> bool:
	if not StoryJobs.is_done(sim, "hill_breakfast"):
		return not Folk.is_known(sim, Hill.KEEPS)
	return _is_early(now)


static func _is_early(now: float) -> bool:
	var hour := fposmod(now + GameClock.zone(), 86400.0) / 3600.0
	return hour >= MORNING[0] and hour < MORNING[1]


static func is_early(sim: Sim) -> bool:
	return _is_early(float(sim.state.last_seen_utc))


## As Hill.stand, or [] where the story has nothing to say about it.
static func stand(sim: Sim, who: String, now: float) -> Array:
	if not Story.on:
		return []
	if who == Hill.KEEPS and is_breakfast(sim, now):
		return [BEHIND + Shore.ORIGIN[Hill.TOWN], 0.0]
	if who == "roofer" and not StoryJobs.is_done(sim, "hill_slates"):
		return [ROOFER + Shore.ORIGIN[Hill.PATH], 0.3]
	return CoveStory.stand(sim, who, Hill.TOWN)


static func donkey(sim: Sim) -> Dictionary:
	if not Story.on:
		return {}
	if is_breakfast(sim, float(sim.state.last_seen_utc)):
		return AT_END
	return {"at": LANE[ear], "yaw": PI * 0.5} if _is_open(sim, "hill_listen") else {}


## Houses that are nobody's today and stand open all the same.
static func ajar(sim: Sim) -> Array:
	return [[3, "hill_cup"], [4, "hill_bed"]].filter(func(d: Array) -> bool: return _is_open(sim, d[1])).map(func(d: Array) -> int: return d[0])
