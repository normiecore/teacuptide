extends RefCounted
## Norris, the little penguin at the Sounding Caves, and what his day is like. He is the penguin who has always been there, in
## the crack in the rock. He commutes: down to the water at dawn, where it turns out that he has forgotten something, about the
## caves by day, back out of the sea at dusk, and over to Ines at night to tell her about it. Whatever the hour, he is never
## away for long, so that nobody has to play at a certain time to meet him. With a burrow box he spends his nights at home.
## At dusk in Washing Cove he sees Wren to the door. He calls that commuting too.

const BURROW := Vector2i(2, 11)
const POST := Vector2i(4, 13)  ## Where he waits, beside the water.
const BY_INES := Vector2i(11, 10)
const YAW := {BURROW: 0.9, POST: 0.25, BY_INES: 2.36, NorrisWay.BY_TABLE: -1.2}
const OUT := [Vector3(-3.0, 0, 7.4), Vector3(-1.8, 0, 9.2), Vector3(-1.5, 0, 12.0), Vector3(-1.5, -0.5, 13.6)]  ## Straight out, clear of the ice at the left.
const SEA := Vector2i(4, 99)  ## Not a tile, only a stop in his day.
const AWAY := 22.0  ## Seconds that he is out.
## Where he goes at each time of day, and for how many seconds.
const ROUND := {
	"dawn": [[POST, 9.0], [SEA, AWAY], [POST, 14.0], [BURROW, 12.0]],
	"day": [[POST, 34.0], [BY_INES, 40.0], [BURROW, 45.0]],
	"dusk": [[SEA, 4.0], [POST, 7.0], [BURROW, 40.0], [POST, 16.0]],
	"night": [[BURROW, 18.0], [BY_INES, 50.0], [POST, 20.0]],
}
## What he does there. An act that his drawing doesn't have is only standing about.
const ACTS := {
	POST: [["", 4.0], ["check", 3.4], ["", 5.0], ["sigh", 2.6], ["", 3.0], ["complain", 3.4]],
	BY_INES: [["complain", 5.0], ["", 5.0], ["complain", 3.4], ["", 4.0], ["sigh", 2.6]],
	BURROW: [["", 7.0], ["complain", 3.4], ["", 6.0], ["habit", 4.6]],
	NorrisWay.BY_TABLE: [["", 5.0], ["check", 3.4], ["", 4.0], ["sigh", 2.6]],
}
## The same with something under his flipper, and on days when he would rather not be asked.
const CARRIES := [["carry", 9.0], ["check", 3.4], ["carry", 6.0], ["check", 3.4]]
const BESIDE := [["carry", 9.0], ["sigh", 2.6], ["carry", 6.0], ["check", 3.4]]  ## Come along to say something.
const QUIET := [["stand", 11.0], ["sigh", 2.6], ["stand", 8.0], ["sigh", 2.6]]
const QUIET_ROUND := [[POST, 60.0], [BURROW, 40.0]]
const FLAG_ROUND := [[POST, 600.0]]
const PARTY_ROUND := [[NorrisWay.BY_TABLE, 600.0]]
const ASKS_INES := [[BY_INES, 60.0]]  ## One of the things he has to say, Ines has a word to say about too.
const BESIDE_WREN := Vector2i(5, 11)
const DOOR := Vector2i(12, 8)  ## As far as Wren goes, and how far Norris does.
const NEARLY := Vector2i(11, 9)
const SETS_OFF := 7.0  ## Seconds that they are there before they go.


static func here(sim: Sim, place: String, light: String) -> Dictionary:
	if not Named.all().has("norris"):
		return {}
	var beside := NorrisWay.beside(sim, place)
	if not beside.is_empty():
		return {"norris": {"at": beside[0], "yaw": beside[1], "acts": BESIDE}}
	if place == "sounding_caves" and not (sleeps_at_home(sim) and light in ["dusk", "night"] and state(sim) not in ["flag", "party"]):
		return {"norris": {"at": BURROW, "yaw": YAW[BURROW], "as": "penguin", "live": _go_about.bind(light, state(sim)), "with_them": GivenBack.queue.bind(SeaFinds.has_company(sim))}}
	if walks_wren(sim, place, light):
		return {"norris": {"at": BESIDE_WREN, "yaw": 0.6, "acts": ACTS[POST], "live": _see_home}}
	return {}


## Whether he goes home to the garden in the evening. With his box packed away he is at the caves again, or nobody who only
## plays at night would ever find him.
static func sleeps_at_home(sim: Sim) -> bool:
	return sim.creature_step("penguin") == "settled" and Rooms.garden(sim).items.any(func(i: Dictionary) -> bool: return i.id == "burrow_box")


## Where to send somebody who looks for him now.
static func place_now(sim: Sim) -> String:
	if sim.by_dusk and not sim.is_walking() and walks_wren(sim, sim.state.crab.place, "dusk"):
		return sim.state.crab.place
	if NorrisWay.is_at_flag(sim) or NorrisWay.has_party(sim):
		return NorrisWay.CAVES
	return "home" if sleeps_at_home(sim) and (sim.by_dusk or sim.by_night) else Named.place_of(sim, "norris")


## "" on most days, "ines" while his next news is for telling beside her, "carries" while he has something to deliver, and
## "quiet" for the days after that until he has said why. With the story on also "flag" while he sees to that, and "party" beside
## the table that was laid for him.
static func state(sim: Sim) -> String:
	if NorrisWay.is_at_flag(sim):
		return "flag"
	if NorrisWay.has_party(sim):
		return "party"
	if Named.is_told(sim, "norris", "ice"):
		return "" if Named.is_told(sim, "norris", "told") else "quiet"
	if Named.is_told(sim, "norris", "presents"):
		return "carries"
	return "ines" if Named.is_met(sim, "norris") and not Named.is_told(sim, "norris", "wants") else ""


## Whether he is in Washing Cove, being on his way anyway.
static func walks_wren(sim: Sim, place: String, light: String) -> bool:
	return place == "washing_cove" and light == "dusk" and Named.is_met(sim, "norris") and state(sim) not in ["quiet", "flag", "party"] and "boat_child" in Folk.guests_at(sim, place)


static func _go_about(spots: NeighbourSpots, one: NeighbourSpots.One, dt: float, person: Vector3, light: String, state_: String) -> void:
	var m := one.minds
	var quiet := state_ == "quiet"
	var asks := state_ == "ines" and one.manner == "news"
	var stops: Array = FLAG_ROUND if state_ == "flag" else PARTY_ROUND if state_ == "party" else QUIET_ROUND if quiet else ASKS_INES if asks else ROUND[light]
	one.mood = "sad" if quiet else ""
	m.does = QUIET if quiet else CARRIES if state_ == "carries" else []
	if m.get("light", "") != light or m.get("stops", stops) != stops:
		var fresh := not m.has("light")
		m.stops = stops
		m.light = light
		m.stop = 0
		m.left = 0.0
		if fresh and light == "dusk" and not quiet and not asks:  # Seen coming home.
			one.node.visible = false
			m.out = true
			m.left = 4.0
		elif fresh:
			_arrive(spots, one, stops[0], true)
			return
		else:
			_set_off(spots, one, stops[0])
			return
	if one.is_busy():
		return
	if one.tile == BY_INES:
		_be_heard(spots, one)
	var near := person.distance_to(one.node.position) < NeighbourSpots.SEES and one.node.visible
	if near and one.manner == "news":  # He doesn't walk off with something to say.
		return
	m.left = float(m.left) - dt * (0.4 if near else 1.0)
	if m.get("out", false) and one.manner == "news":
		m.left = minf(m.left, 5.0)
	if m.left <= 0.0:
		m.stop = (int(m.stop) + 1) % stops.size()
		_set_off(spots, one, stops[m.stop])


## Ines looks up when he complains, and writes it down.
static func _be_heard(spots: NeighbourSpots, one: NeighbourSpots.One) -> void:
	var beach := spots.get_parent() as Shore
	var ines: PersonModel = beach.people.get("ines") if beach else null
	if is_instance_valid(ines) and one.node.doing == "complain" and ines.talking <= 0.0:
		ines.look_at_point(spots.middle_of(one.id), 0.6)


static func _set_off(spots: NeighbourSpots, one: NeighbourSpots.One, stop: Array) -> void:
	one.act = ""
	one.acts = []
	one.came = false
	if stop[0] == SEA:
		if one.tile != POST:
			if spots.go(one.id, POST, _swim_out.bind(spots, one, stop)):
				return
		_swim_out(spots, one, stop)
	elif one.minds.get("out", false):
		one.minds.out = false
		one.node.visible = true
		one.node.position = OUT[-1]
		var back := OUT.duplicate()
		back.reverse()
		spots.along(one.id, back.slice(1), "swim", POST, func() -> void: spots.along(one.id, [spots._middle.call(POST)], "go", POST, _arrive.bind(spots, one, stop)), 2.2)
	elif not spots.go(one.id, stop[0], _arrive.bind(spots, one, stop)):
		one.minds.left = 8.0


static func _swim_out(spots: NeighbourSpots, one: NeighbourSpots.One, stop: Array) -> void:
	spots.along(one.id, [OUT[0]], "go", POST, func() -> void:
		spots.along(one.id, OUT.slice(1), "swim", POST, func() -> void:
			one.node.visible = false
			one.minds.out = true
			one.minds.left = stop[1], 2.2))


static func _arrive(spots: NeighbourSpots, one: NeighbourSpots.One, stop: Array, at_once := false) -> void:
	if at_once and stop[0] != BURROW:
		var minds := one.minds
		var live := one.live
		spots.put(one.id, stop[0], YAW[stop[0]], null if one.mine else one.node)
		one.minds = minds
		one.live = live
	one.minds.left = stop[1]
	one.yaw = YAW[stop[0]]
	one.left = stop[0]
	var acts: Array = one.minds.does if not one.minds.does.is_empty() else ACTS[stop[0]]
	if one.minds.light == "day" and stop[0] == BURROW and one.manner != "news":
		one.act = "sleep"
	else:
		one.acts = acts


# --- Washing Cove, at dusk ----------------------------------------------------------------------------------------


## Wren goes up to the door and he goes along, a little behind. Then he goes back to the water, as if that had been the way.
## Whoever talks to one of them doesn't miss it: they wait.
static func _see_home(spots: NeighbourSpots, one: NeighbourSpots.One, dt: float, _person: Vector3) -> void:
	var beach := spots.get_parent() as Shore
	var m := one.minds
	var wren: PersonModel = beach.people.get("boat_child")
	if not is_instance_valid(wren):
		return
	m.for = float(m.get("for", 0.0)) + dt
	if m.has("walk"):
		var walk: Walker = m.walk
		if walk.person == wren and wren.talking <= 0.0:
			walk.step(dt)
	elif m.for > SETS_OFF and wren.talking <= 0.0:
		var from := beach.spot("boat_child")
		var walk := Walker.new(wren)
		walk.enter(from, beach.at, func(t: Vector2i) -> bool: return beach.can_walk(t) or t == from)
		walk.go([DOOR] as Array[Vector2i], false, func() -> void: wren.play("wave"))
		m.walk = walk
		if walk.is_walking():
			beach.stands.boat_child = DOOR - beach._origin
		spots.go(one.id, NEARLY, func() -> void:
			one.yaw = atan2(1.0, -1.0)
			m.back = 9.0)
	if m.has("back") and not one.is_busy():
		m.back = float(m.back) - dt
		if m.back <= 0.0:
			m.erase("back")
			spots.go(one.id, BESIDE_WREN, func() -> void: one.yaw = 0.2)
