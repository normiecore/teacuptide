class_name WalterOut
extends RefCounted
## Where two of the neighbours are while the third part of the main story takes one of them out of the bath and up to the caves
## (data/story/jobs_3.json). core/pool_days.gd asks here first. null is that the story has nothing to say about it, and {} that they
## aren't in that place.
## The two benches are where the player put them, so the way there is worked out from that.

const BACK := "story:walked_back"  ## Seen once the player has left the two of them at the caves after the wall has spoken.
const SLOPE := "story:slope"  ## The crab has a slope at home, and somebody has come to see it.
const SEAT := "story:slope_seat"
const FLAT := "story:no_slope"
const FROM := Vector2i(12, 13)  ## Where he begins, at the foot of the path.
const TOP := Vector2i(12, 5)  ## Before the steps, where she waits.
const AT_WALL := Vector2i(3, 6)
const START := 13  ## The rows the way goes over, from the beach to the steps.
const END := 4
const FAR := 5  ## Rows somebody of his age goes without a seat.
const ENDS := 0.62  ## Metres from the middle of a bench to either seat.
const HIGH := 0.50


static func _is_told(sim: Sim, which: String) -> bool:
	return Named.is_told(sim, "walter", which)


## Whether he got out with the player's help. In older homes he did that long ago.
static func is_out(sim: Sim) -> bool:
	return Story.on and int(StoryJobs.of(sim, "walter_out").get("n", 0)) > 0


static func where(sim: Sim, id: String, place: String) -> Variant:
	if not Story.on or not Story.has_begun(sim, 3):
		return null
	if _is_told(sim, "after"):
		return _on_the_slope(sim, place) if id == "walter" and sim.seen(SLOPE) and not sim.seen(SEAT) else null
	if _is_told(sim, "voice"):
		if is_out(sim) and not sim.seen(BACK):
			return _by_the_wall(sim, id, place)
		if place != PoolDays.POOL:
			return {}
		return {"at": PoolDays.OTHER_EDGE, "yaw": 0.9, "acts": [["sit", 12.0], ["listen", 4.0]], "high": 0.30} if id == "walter" \
				else {"at": PoolDays.ON_EDGE, "yaw": -0.5, "acts": [["sit", 9.0], ["listen", 5.0]], "high": 0.40}
	if not is_out(sim):
		return null
	if id == "walter":
		return {} if place != PoolDays.CAVES else _on_his_way(sim)
	if StoryJobs.is_done(sim, "walter_walk"):  # Down in the chamber until the player has been there, and then at the top of its steps.
		return {} if place != PoolDays.CAVES or not sim.seen("told:below") else {"at": TOP, "yaw": 0.0, "acts": [["sit", 6.0], ["listen", 5.0]]}
	return null


static func _on_his_way(sim: Sim) -> Dictionary:
	var gone := StoryJobs.count(sim, "walter_walk")
	if gone == 0:
		return {"at": FROM, "yaw": 0.3, "acts": [["listen", 5.0], ["", 6.0]]}
	return {"at": seat(sim, gone - 1, 1.0), "yaw": 0.0, "acts": [["sit", 12.0], ["listen", 4.0]], "high": 0.25, "now": true}


static func _by_the_wall(sim: Sim, id: String, place: String) -> Dictionary:
	if place != PoolDays.CAVES:
		return {}
	return {"at": AT_WALL, "yaw": 2.6, "acts": [["listen", 9.0], ["sit", 7.0]], "now": true} if id == "walter" \
			else {"at": seat(sim, 1, -1.0), "yaw": 0.0, "act": "sit", "high": 0.25, "now": true}


## Beside the new ground, or wherever he would be at home.
static func _on_the_slope(sim: Sim, place: String) -> Variant:
	if place != PoolDays.HOME:
		return {}
	var near: Variant = slope_tile(sim)
	return PoolDays._at_home(sim, 0, [["listen", 6.0], ["sit", 9.0]]) if near == null else {"at": near, "yaw": 0.3, "acts": [["listen", 6.0], ["sit", 9.0]]}


# --- The benches ----------------------------------------------------------------------------------------------------------


## The spots that have a bench, the one he comes to first in front.
static func benches(sim: Sim) -> Array:
	var job := StoryJobs.by_id("benches")
	var out := StoryJobs.chosen(sim, job).map(func(i: int) -> Array: return job.spots[i])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	return out


## Where somebody sits on the first or second bench, at its right (1) or left (-1) end, in the place's own space.
static func seat(sim: Sim, which: int, side: float) -> Vector3:
	var all := benches(sim)
	var spot: Array = all[mini(which, all.size() - 1)] if not all.is_empty() else [FROM.x, FROM.y]
	var on := Vector2i(roundi(spot[0]), roundi(spot[1]))
	return Vector3(float(spot[0]) - 7.5 + side * ENDS, Shore.tile_height(PoolDays.CAVES, on) + HIGH, float(spot[1]) - 7.5 + 0.06)


## Whether he can get from the beach to the steps with a bench in each of these rows.
static func is_near_enough(rows: Array) -> bool:
	var way := [START] + rows + [END]
	way.sort()
	return range(1, way.size()).all(func(i: int) -> bool: return way[i] - way[i - 1] <= FAR)


# --- The slope ------------------------------------------------------------------------------------------------------------


## The code of the crab's growths, or null in a game without it.
static func _growths() -> Variant:
	return load("res://core/growths.gd") if ResourceLoader.exists("res://core/growths.gd") else null


static func has_slope(sim: Sim) -> bool:
	var g: Variant = _growths()
	return g == null or g.ground_of(sim, g.SLOPE) != ""


static func is_on_slope(sim: Sim, tile: Vector2i) -> bool:
	var g: Variant = _growths()
	return g == null or g.lies_on(sim, tile, g.SLOPE)


## Something to sit on that stands there, or {}.
static func slope_seat(sim: Sim) -> Dictionary:
	for item: Dictionary in sim.state.home.items:
		if "seat" in sim.content.objects.get(item.id, {}).get("tags", []) and is_on_slope(sim, Sim.tile_of(item)):
			return item
	return {}


## Free ground on the slope for him to stand on, beside the seat once there is one.
static func slope_tile(sim: Sim) -> Variant:
	var by := slope_seat(sim)
	var near := Sim.tile_of(by) if not by.is_empty() else Vector2i(-99, 0)
	var best: Variant = null
	for x in range(-16, 17):
		for y in range(-16, 17):
			var tile := Vector2i(x, y)
			if PoolDays._is_free(sim, tile) and is_on_slope(sim, tile) and (best == null or near.x > -99 and tile.distance_squared_to(near) < (best as Vector2i).distance_squared_to(near)):
				best = tile
				if near.x == -99:
					return best
	return best
