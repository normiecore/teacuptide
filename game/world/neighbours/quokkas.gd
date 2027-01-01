extends RefCounted
## Marram, Nettle and small Burr, the quokkas who used to live in the dunes and come back once there is shelter there. By day
## Marram stands where she can see everybody and counts them, and Nettle finds something to fall off. Towards night they come
## in under the big banksia. Burr has no words, so he is only drawn: he keeps near his mother. Their words: data/neighbours.json.

const PLACE := "dunes"
## Each has a place for every time of day, in the dunes' own rows: [tile, yaw, acts].
const DAYS := {
	"marram": {
		"dawn": [Vector2i(7, 6), 0.3, [["count", 9.0], ["habit", 7.0], ["", 6.0]]],
		"day": [Vector2i(7, 8), 0.2, [["count", 9.0], ["", 7.0], ["habit", 8.0], ["", 5.0]]],
		"dusk": [Vector2i(7, 6), 0.1, [["count", 13.0], ["", 6.0]]],
		"night": [Vector2i(9, 6), -0.3, [["sleep", 30.0], ["count", 4.4]]],
	},
	"nettle": {
		"dawn": [Vector2i(9, 7), -0.5, [["habit", 9.0], ["", 5.0]]],
		"day": [Vector2i(10, 12), -0.4, [["", 5.0], ["tumble", 5.2], ["", 7.0], ["habit", 6.0], ["tumble", 5.2]]],
		"dusk": [Vector2i(5, 8), 0.6, [["tumble", 5.2], ["", 8.0], ["habit", 6.0]]],
		"night": [Vector2i(7, 5), 0.4, [["sleep", 40.0]]],
	},
}
const OUTSIDE := Vector2i(10, 7)  ## Of the buried hut on Long Sand.
const ON_THE_BANK := Vector2i(7, 6)  ## For whoever would stand where the swamp is.
const SMALL := 0.62  ## Burr, beside a grown quokka.
const BESIDE := Vector3(0.62, 0, 0.18)  ## Where he likes to be, from his mother.
const OTHER_SIDE := Vector3(-0.70, 0, 0.25)  ## And the little one from home.
const FOLLOWS := 0.75  ## Metres she can go before he comes too.
const PACE := 0.9
const FIRE := 1.0  ## As near as anybody small comes to the middle of it.


static func here(sim: Sim, place: String, light: String) -> Dictionary:
	if is_at_the_hut(sim) and place == "long_sand":
		return {"marram": {"at": OUTSIDE, "yaw": -2.4, "acts": [["count", 9.0], ["", 6.0]], "with_them": _small_ones.bind(true, false)}}
	if place != PLACE or not are_back(sim):
		return {}
	var out := {}
	for id: String in DAYS:
		if Named.all().has(id) and not (id == "marram" and is_at_the_hut(sim)):
			var now: Array = DAYS[id][light]
			var at: Vector2i = ON_THE_BANK if Swamp.is_up(sim) and [now[0].x, now[0].y] in SwampView.TILES else now[0]
			out[id] = {"at": at + Shore.ORIGIN[PLACE], "yaw": now[1], "acts": now[2]}
	var beside := with_little_one(sim)
	for id: String in out:
		out[id].with_them = _small_ones.bind(id == beside, light == "night")
	return out


## With the main story on she comes to look for the player, who went down a hole and was nowhere to be counted.
static func is_at_the_hut(sim: Sim) -> bool:
	return Story.on and Named.did(sim, "marram", "saw") > 0 and Named.ready(sim, "marram", float(sim.state.last_seen_utc)).get("id", "") == "ears"


static func are_back(sim: Sim) -> bool:
	return Named.did(sim, "marram", "way") > 0 or Named.is_met(sim, "marram")


## Who the little one from home has come down to see, as what they are about to tell says it has, or "".
static func with_little_one(sim: Sim) -> String:
	var now := float(sim.state.last_seen_utc)
	if Named.ready(sim, "marram", now).get("id", "") == "room":
		return "marram"
	return "nettle" if Named.ready(sim, "nettle", now).get("id", "") in ["joke", "hand"] else ""


## Burr is always with his mother. The little one from home comes to whoever has something to tell with it, and stays with
## them for the rest of the visit.
static func _small_ones(spots: NeighbourSpots, one: NeighbourSpots.One, dt: float, person: Vector3, comes: bool, night: bool) -> void:
	if one.id == "marram":
		_beside(spots, one, _small(spots, one, "burr", SMALL, 1.0, BESIDE), BESIDE, dt, person, night)
	var pocket := spots.get_node_or_null("pocket") as Animal
	if comes:
		pocket = _small(spots, one, "pocket", 0.80, 0.5, OTHER_SIDE)
		pocket.set_meta("with", one.id)
	if pocket and pocket.get_meta("with", "") == one.id:
		_beside(spots, one, pocket, OTHER_SIDE, dt, person, night)


static func _small(spots: NeighbourSpots, one: NeighbourSpots.One, called: String, size: float, young: float, at: Vector3) -> Animal:
	var there := spots.get_node_or_null(called) as Animal
	if there and not there.is_queued_for_deletion():
		return there
	var a := Regulars.make(spots._look, "quokka", 0)
	a.scale *= size
	a.young = young
	spots.add_child(a)
	a.name = called
	a.position = _on_ground(spots, one.node.position + Basis(Vector3.UP, one.node.rotation.y) * at)
	a.rotation.y = one.node.rotation.y + (1.1 if at == OTHER_SIDE else 0.0)
	one.node.tree_exiting.connect(a.queue_free)
	return a


## Hops after whoever it is with when they have gone on, and otherwise eats, looks about, or licks whoever is near. While they
## are being talked to it stays where it is.
static func _beside(spots: NeighbourSpots, one: NeighbourSpots.One, a: Animal, at: Vector3, dt: float, person: Vector3, night: bool) -> void:
	var to := _on_ground(spots, one.node.position + Basis(Vector3.UP, one.node.rotation.y) * at)
	var off := Vector2(to.x - a.position.x, to.z - a.position.z)
	var follows: bool = not one.held and off.length() > (0.08 if a.get_meta("follows", false) else FOLLOWS)
	a.set_meta("follows", follows)
	if follows:
		var by := off.limit_length(PACE * dt)
		a.position = _on_ground(spots, a.position + Vector3(by.x, 0, by.y))
		a.rotation.y = lerp_angle(a.rotation.y, atan2(off.x, off.y), 1.0 - exp(-dt * 8.0))
		a.play("go")
		a.near = Vector3.INF
		a.step(dt, by.length() / a.scale.x)
		return
	Regulars.live(a, dt, person, not night or one.held)


static func _on_ground(spots: NeighbourSpots, at: Vector3) -> Vector3:
	var shore := spots.get_parent() as Shore
	var spot: Array = StoryJobs.by_id("supper_fire").spots[0]
	if shore and shore.place == PLACE and shore.in_story.has(Vector2i(roundi(spot[0]), roundi(spot[1])) + shore._origin):  # Nobody sits in the fire.
		var fire := Vector2(float(spot[0]) + shore._origin.x - 7.5, float(spot[1]) + shore._origin.y - 7.5)
		var off := Vector2(at.x, at.z) - fire
		if off.length() < FIRE:
			off = fire + (off.normalized() if off.length() > 0.01 else Vector2.LEFT) * FIRE
			at = Vector3(off.x, at.y, off.y)
	return Vector3(at.x, shore.floor_at(at.x, at.z) if shore else at.y, at.z)
