class_name PoolDays
extends RefCounted
## Where the neighbours of the Green Pool are, and what they do there: by the light, and by how far their stories have come.
## Asked by play/whereabouts.gd. They keep hours of their own, but whoever wants to talk is always to be found at any time.
## Places are in the landing's own space, as the pool shares River Mouth's.

const ROOM := 12  ## Tiles from the water at home that they look for a place.
const POOL := "green_pool"
const CAVES := "sounding_caves"
const HOME := "home"
const SPRING := Vector2i(11, -3)  ## The tile of the warm spring, beside the towels.
const BED := Vector2i(12, -2)  ## The bed of towels.
const IN_WATER := Vector3(3.52, 1.09, -10.54)
const ON_EDGE := Vector3(4.16, 1.25, -10.62)  ## On the stones round it.
const OTHER_EDGE := Vector3(2.86, 1.25, -10.68)
const IN_BED := Vector3(4.44, 1.37, -9.56)
const RAIL := Vector3(5.42, 2.215, -11.24)  ## Upside down from the towel rail.
const SWIMS := [Vector3(2.15, 0, -13.0), Vector3(1.55, 0, -13.9), Vector3(2.45, 0, -14.1), Vector3(2.55, 0, -13.2)]
const IN_FIG := Shore.BOUGH + Vector3(1.0, 0.10, 0.0)
const LESSON := Vector3(2.15, 1.02, -12.6)  ## In the water, within reach of somebody on the bank.
const UNDER_FIG := Vector2i(11, -5)
const BY_STAGE := Vector2i(6, -1)  ## At the end of the front row.
const FROM_THERE := Vector2i(11, -4)  ## Where he shows that he can walk again.

## What each does, by the light: [act, seconds], one after another. An act a drawing doesn't have is only standing about.
const SOAKS := [["soak", 16.0], ["listen", 4.0], ["soak", 11.0], ["wave_off", 4.4]]
const SINGS := {"dawn": [["sit", 9.0], ["sing", 7.0], ["sit", 6.0]], "day": [["sit", 14.0], ["listen", 5.0], ["sit", 8.0], ["sing", 5.0]],
	"dusk": [["sing", 9.0], ["listen", 5.0], ["sit", 5.0]], "night": [["sing", 13.0], ["sit", 4.0], ["sing", 10.0], ["listen", 5.0]]}
const DIRECTS := {"dawn": [["arrange", 5.0], ["admire", 4.0]], "day": [["arrange", 5.0], ["admire", 5.0], ["", 5.0], ["bow", 3.0]],
	"dusk": [["perform", 9.0], ["bow", 3.0], ["admire", 4.0], ["perform", 7.0], ["bow", 3.0]], "night": [["", 1.0], ["sleep", 60.0]]}


static func here(sim: Sim, place: String, light: String) -> Dictionary:
	var out := {}
	for id: String in ["walter", "pearl", "button", "monty"]:
		if not Named.all().has(id) or place == HOME and not sim.is_walking() and StrandNight.here(sim, sim.state.crab.place, light).has(id):  # Down on the sand.
			continue
		var told_by: Variant = WalterOut.where(sim, id, place) if id in ["walter", "pearl"] else null
		var where: Dictionary = told_by if told_by != null else {"walter": _walter, "pearl": _pearl, "button": _button, "monty": _monty}[id].call(sim, place, light)
		if not where.is_empty():
			if id == "button":
				where.get_or_add("live", _upright)
			out[id] = where
	return out


static func told(sim: Sim, which: String) -> bool:
	return Named.is_told(sim, which.get_slice(":", 0), which.get_slice(":", 1))


## The chapter somebody would tell now, or "".
static func next(sim: Sim, id: String) -> String:
	return Named.ready(sim, id, float(sim.state.last_seen_utc)).get("id", "")


## Where somebody is to be found: where the story has put them, or already where the chapter they have for the player is told.
static func _where(sim: Sim, id: String) -> String:
	var at: Variant = Named.ready(sim, id, float(sim.state.last_seen_utc)).get("at")
	return at if at is String else Named.place_of(sim, id)


# --- Walter and Pearl -------------------------------------------------------------------------------------------------


static func _walter(sim: Sim, place: String, light: String) -> Dictionary:
	if place != _where(sim, "walter"):
		return {}
	match place:
		CAVES:
			return {"at": PearlPlace.STAND + Vector2i(-1, 0), "yaw": 0.9, "acts": [["listen", 9.0], ["sit", 7.0]], "mood": "" if told(sim, "walter:voice") else "sad"}
		HOME:
			return _at_home(sim, 0, [["sit", 12.0], ["listen", 4.0], ["wave_off", 4.4]])
	if is_low(sim):
		return {"at": IN_WATER, "yaw": 0.25, "act": "soak", "mood": "sad", "high": 0.40}
	var sleeps := light == "night" and next(sim, "walter") == ""
	return {"at": IN_WATER, "yaw": 0.25, "acts": SOAKS if not sleeps else [["soak", 9.0], ["sleep", 40.0]], "high": 0.40}


## The quiet days, when there is nothing to be done about it but sit there too.
static func is_low(sim: Sim) -> bool:
	return told(sim, "walter:quiet") and not told(sim, "walter:voice") and _where(sim, "walter") == POOL and not (Story.on and StoryJobs.is_done(sim, "button_swim"))


static func _pearl(sim: Sim, place: String, light: String) -> Dictionary:
	var at := _where(sim, "pearl")
	if at != CAVES and light == "night" and next(sim, "pearl") == "":  # She still sings there at night.
		at = CAVES
	if place != at:
		return {}
	match place:
		CAVES:
			return {"at": PearlPlace.SEAT, "yaw": PearlPlace.YAW, "acts": SINGS.get(light, SINGS.day), "high": 0.40}
		HOME:
			return _at_home(sim, 1, SINGS.get(light, SINGS.day))
	return {"at": ON_EDGE, "yaw": -0.5, "acts": SINGS.get(light, SINGS.day), "high": 0.40}


## Beside water if there is any in the garden, and otherwise at the front, where there is a view.
static func _at_home(sim: Sim, which: int, acts: Array) -> Dictionary:
	var near := Vector2i(1, 4)
	for item: Dictionary in sim.state.home.items:
		if item.id in ["tin_bath", "rock_pool", "fish_bowl", "water_bowl"]:
			near = Sim.tile_of(item)
			break
	var free := []
	for r in ROOM + 1:  # A full garden may have none any nearer.
		var ring := []
		for x in range(-r, r + 1):
			for y in range(-r, r + 1):
				if maxi(absi(x), absi(y)) == r and _is_free(sim, near + Vector2i(x, y)):
					ring.append([Vector2(x, y).length() + 0.01 * (x + 3), near + Vector2i(x, y)])
		ring.sort()
		free.append_array(ring)
		if free.size() > which:
			return {"at": free[which][1], "yaw": 0.3 - 0.6 * which, "acts": acts}
	free = free.map(func(f: Array) -> Vector2i: return f[1])
	free.append_array(_among_plants(sim, near))  # Not one tile is free, and In mind says they are here.
	return {} if free.size() <= which else {"at": free[which], "yaw": 0.3 - 0.6 * which, "acts": acts}


## Where something is growing: the smallest first, then the nearest.
static func _among_plants(sim: Sim, near: Vector2i) -> Array:
	var beds := []
	for plant: Dictionary in sim.state.home.plants:
		var tile := Sim.tile_of(plant)
		if not House.is_up(tile) and sim.item_at(tile).is_empty():
			beds.append([int(plant.stage), tile.distance_squared_to(near), tile])
	beds.sort()
	return beds.map(func(b: Array) -> Vector2i: return b[2])


static func _is_free(sim: Sim, tile: Vector2i) -> bool:
	if sim.terrace_of(tile) == "" or Groundwork.is_wet(sim, tile) or House.is_stair(sim, tile) or not sim.plant_at(tile).is_empty():
		return false
	var item := sim.item_at(tile)
	return item.is_empty() or sim.goes_under(item, tile)


## The three small ones, wherever those two have their home: "asleep" on the day they are first seen, "about" after that, and
## "" before and once they have gone.
static func young(sim: Sim, place: String) -> String:
	if place != Named.place_of(sim, "walter") or not told(sim, "walter:after"):
		return ""
	if not told(sim, "walter:little"):
		return "asleep" if next(sim, "walter") == "little" else ""
	return "" if told(sim, "walter:gone") or next(sim, "walter") == "gone" else "about"  # They have gone before he says so.


## What one of them has made. It stays.
static func has_shelf(sim: Sim, place: String) -> bool:
	return (told(sim, "walter:len") or next(sim, "walter") == "len") and place == Named.place_of(sim, "walter")


## Beside those two, in the garden: a tile, or null if there is no room. They stay at `last` for as long as it is free, since
## looking for another takes a while and this is asked often.
static func young_tile(sim: Sim, last: Variant = null) -> Variant:
	return last if last != null and _is_free(sim, last) else _at_home(sim, 2, []).get("at")


# --- Button -------------------------------------------------------------------------------------------------------------


## In bed from the fall until he has had his nights. He is up again however long nobody looked in.
static func is_in_bed(sim: Sim) -> bool:
	return told(sim, "button:fall") and is_carried(sim) and not told(sim, "button:up") and next(sim, "button") != "up"


## Whether he has got as far as the towels: with the main story on, the player carries him there.
static func is_carried(sim: Sim) -> bool:
	return not Story.on or StoryJobs.is_done(sim, "carry")


## Out with the player, one beach further than he has ever been (play/story/part_2.gd).
static func is_out(sim: Sim) -> bool:
	return Story.on and int(StoryJobs.of(sim, "one_further").get("n", 0)) > 0 and not sim.seen("story:one_further") and not told(sim, "button:fall")


static func _button(sim: Sim, place: String, light: String) -> Dictionary:
	if place != POOL or is_out(sim):
		return {}
	var tells := next(sim, "button")
	if Story.on and goes_to != Vector2i.ZERO:
		return {"at": goes_to, "yaw": PoolStage.YAW + PI}
	if Story.on and Named.did(sim, "button", "walked_up") > 0 and not told(sim, "button:leaf"):  # He's over there now, for as long as it's about his mum.
		return {"at": BY_STAGE, "yaw": PoolStage.YAW + PI, "acts": [["sit", 9.0], ["ask", 3.0]]}
	if tells == "fall" and Story.on:  # As high as he has ever been.
		return {"at": IN_FIG, "yaw": -1.2, "acts": [["ask", 3.0], ["", 5.0]], "mood": "glad", "now": true}
	if tells == "fall" or told(sim, "button:fall") and not is_carried(sim):
		return {"at": UNDER_FIG, "yaw": 0.4, "act": "lie", "mood": "sad", "high": 0.25, "now": true}
	if is_in_bed(sim):
		var cared := Named.did(sim, "button", "splint") > 0
		return {"at": IN_BED, "yaw": 0.35, "act": "sleep" if light == "night" and tells == "" else "lie", "mood": "" if cared else "sad", "high": 0.25, "now": true}
	if tells in ["up", "asks", "leaf"]:
		return {"at": FROM_THERE, "yaw": 0.3, "act": "ask" if tells == "asks" else "", "mood": "glad" if tells == "up" else ""}
	if not told(sim, "button:met"):
		return {"at": RAIL, "yaw": 0.3, "acts": [["", 6.0], ["ask", 3.0]], "live": _hang}
	if Story.on and StoryJobs.is_open(sim, StoryJobs.by_id("button_swim")):  # His lesson. It is whatever time of day it is.
		return {"at": LESSON, "yaw": 1.2, "act": "swim", "high": 0.15}
	match light:
		"day":
			if told(sim, "button:up") and tells == "" and (not Story.on or Story.has_begun(sim, 3)):
				return {"at": SWIMS[0], "yaw": 0.0, "act": "swim", "live": _swim, "high": 0.15}
			return {"at": RAIL, "yaw": 0.3, "acts": [["", 9.0], ["sleep", 24.0]] if tells == "" else [["", 6.0]], "live": _hang}
		"dusk":  # The show is over there. He never misses one.
			var end := PoolStage.FRONT + Vector2i(0, 1)
			return {"at": end, "yaw": 2.6, "acts": [["sit", 9.0], ["ask", 3.0]]}
	return {"at": OTHER_EDGE, "yaw": 0.9, "acts": [["sit", 8.0], ["ask", 4.0], ["sit", 5.0], ["habit", 5.0]], "high": 0.25}


static var goes_to := Vector2i.ZERO  ## Where he is on the way to, while the player walks over to the stage with him. Zero if he isn't.


## By his tail and all four feet.
static func _hang(_spots: NeighbourSpots, one: NeighbourSpots.One, _dt: float, _person: Vector3) -> void:
	one.node.rotation.z = PI


## The right way up again, wherever else he is.
static func _upright(_spots: NeighbourSpots, one: NeighbourSpots.One, _dt: float, _person: Vector3) -> void:
	one.node.rotation.z = 0.0


## Round and round beside Walter, who isn't watching. Four strokes and a rest.
static func _swim(spots: NeighbourSpots, one: NeighbourSpots.One, _dt: float, _person: Vector3) -> void:
	one.node.rotation.z = 0.0
	var high := Shore.pool_at() - 0.07 * one.node.scale.y
	if one.is_busy():
		return
	if not one.minds.has("afloat"):
		one.minds.afloat = true
		one.node.position.y = high
	var on: int = (int(one.minds.get("leg", 0)) + 1) % SWIMS.size()
	one.minds.leg = on
	var to: Vector3 = SWIMS[on]
	spots.along(one.id, [Vector3(to.x, high, to.z)], "swim", NeighbourSpots.NOWHERE, Callable(), 0.7)


# --- Monty --------------------------------------------------------------------------------------------------------------


static func _monty(sim: Sim, place: String, light: String) -> Dictionary:
	if place != POOL:
		return {}
	var on: Vector3 = Transform3D(Basis(Vector3.UP, PoolStage.YAW), Vector3(PoolStage.TILE.x - 7.5, Shore.tile_height("river_mouth", PoolStage.TILE), PoolStage.TILE.y - 7.5)) * Vector3(0, 0.065, 0.02)
	var out := {"at": on, "yaw": PoolStage.YAW, "acts": DIRECTS.get(light, DIRECTS.day), "high": 0.28}
	if PoolStage.state(sim) == "down" or next(sim, "monty") == "stage_down":  # He has nothing to show anybody.
		out.acts = [["sit", 8.0], ["", 5.0]]
		out.mood = "sad"
	elif next(sim, "monty") != "" and light == "night":
		out.acts = DIRECTS.day
	return out


## Whether somebody sings at the other end of the pipe.
static func sings(sim: Sim, light: String) -> bool:
	return not _pearl(sim, CAVES, light).is_empty() and light in ["dawn", "dusk", "night"] or told(sim, "walter:bath")
