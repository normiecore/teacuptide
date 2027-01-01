class_name Bay
extends RefCounted
## The sandbanks out past Long Sand, where empty shells lie. The only landing that isn't on the island: it lies straight out
## from Long Sand and is turned round to face it, so the giant crab stops between the two with the island behind it. The crab
## goes there only when it is asked to, and nobody can ask before the first part of the story is done.
##
## What it looks like is in data/places/bay.json, and where the ground is drawn and how is in tools/make_ground.py.

const PLACE := "bay"
const FROM := "long_sand"  ## The landing next to it.
const OUT := 397.0  ## From the middle of the island to the middle of the bay.
const DOCK := OUT - (Island.DOCK_AT - Island.SHORE_AT) - 3.0  ## Where the crab stops, a little further from the banks than from any beach.
const WIDE := 46.0  ## How far to one side it swings on the way. It walks half a ring there and the other half back, so it never has to turn on the spot.
const NEAR := (Island.DOCK_AT + DOCK) * 0.5  ## Past here the sea shows the bottom round the banks, and before it the island's. Neither is near enough to be seen change.
const LOOKED := "bay_looked"  ## Among the steps that have been seen: the home was looked at on one of the shells there,
const NEWS := "bay_news"  ## and somebody has said where the crab keeps looking.
const AFTER := [{"heard": "nettle:hand"}]  ## The end of the first part.
## Where a shell lies, as the landing counts: what would be under the crab's middle, and which way its mouth looks. In the order they are met.
const BANKS := [[Vector3(-1.0, 0.1, -14.5), 0.0], [Vector3(18.0, 0.1, -14.5), 0.0], [Vector3(-13.5, 0.1, -1.0), PI * 0.5], [Vector3(29.5, 0.1, 0.0), -PI * 0.5]]
const FANS := [0.4, -0.5, 0.5, -0.9]  ## How far each is turned about its mouth, so that none stands in another or in the crab, however large they all are. The first two lie straight while they are small.
const ALONG := 10.0  ## How far past the landing's middle the crab stops, which is the middle of the four banks. Its own shell trails behind it.
const FANS_OLDER := [0.4, -0.5, 0.25, -0.9]  ## The same for today's larger shell, which may lie on any of them.
const ORDER := [3, 5, 4, 6]  ## Which shell lies on which bank. The one with a wide wing has the bank where that points out to sea.
const LIES := Vector2(6.5, 5.0)  ## Half as wide as one lies, and how far its mouth comes out,
const BEFORE := 7.0  ## and where whoever looks at it stands, both from that middle.
const FIRST_MINUTES := 1.5  ## The first trip is as short as the very first walk.
const SEA_MID := Vector2(-8, 409)  ## The middle of its picture of the sea floor, look/tex/coast_bay.png,
const SEA_HALF := 64.0  ## and half of how wide that is.
const SINKS := -0.30  ## The bottom where the water is ankle deep, as the sea is painted. People stand at Shore.WADE.


## The shells that lie there, by number.
static func lying() -> Array:
	return ORDER.duplicate()


## Where one lies: [middle, which way its mouth looks].
static func bank_of(n: int) -> Array:
	return BANKS[lying().find(n)]


## The same for one of any size (data/shells.json counts from 1), turned about its mouth, so people walk up to the same spot for all.
static func room_for(n: int, size: int, older := false) -> Array:
	var bank := bank_of(n)
	var which := lying().find(n)
	var yaw: float = bank[1] + (FANS_OLDER if older else FANS)[which] * (1.0 if which > 1 else clampf((size - 1) / float(Raising.BY_THEN - 1), 0.0, 1.0))
	var mouth := Vector3(0, 0, LIES.y)
	return [bank[0] + Basis(Vector3.UP, bank[1]) * mouth - Basis(Vector3.UP, yaw) * mouth, yaw]


## The square somebody stands on to look at it.
static func before(n: int) -> Vector2i:
	var bank := bank_of(n)
	var at: Vector3 = bank[0] + Basis(Vector3.UP, bank[1]) * Vector3(0, 0, BEFORE)
	return Shore.tile_under(at.x, at.z)


## The squares that they lie on.
static func under() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for n: int in lying():
		var bank := room_for(n, 1)
		var back := Transform3D(Basis(Vector3.UP, bank[1]), bank[0]).affine_inverse()
		for y in Shore.SIZE:
			for x in Shore.SIZE * 2:
				var p := back * Vector3(x - 7.5, bank[0].y, y - 7.5)
				if absf(p.x) < LIES.x and p.z < LIES.y:
					out.append(Vector2i(x, y))
	return out


## Whether the player can be taken there. Whoever has been can always go back.
static func is_open(sim: Sim) -> bool:
	return sim.content.places.has(PLACE) and (sim.been_to(PLACE) or sim.state.crab.place == PLACE or _has_come(sim) or Moving.is_there(sim) or Shell.has_moved(sim.state))


## Once the first part of the story is over, or as long as the story has no parts, once the crab has shown that it looks out there.
static func _has_come(sim: Sim) -> bool:
	return Story.has_ended(sim, 1) if Story.on else Deeds.met(sim, AFTER)


## Whether the crab of a home is there, or means to go. A build that doesn't know the bay leaves such a home alone.
static func holds(state: Dictionary) -> bool:
	var crab: Variant = state.get("crab")
	return crab is Dictionary and [crab.get("place"), crab.get("next_place"), crab.get("bound_for")].any(func(p: Variant) -> bool: return p is String and p == PLACE)


## Whether the giant crab has somewhere to look out to that nobody has been to yet.
static func calls(sim: Sim) -> bool:
	return is_open(sim) and not sim.been_to(PLACE)


## Whether the walk it is on is the first there ever. It is the same one while it turns back.
static func is_first_trip(sim: Sim) -> bool:
	var crab: Dictionary = sim.state.crab
	return PLACE in [crab.place, crab.next_place] and not crab.last_visit_utc.has(PLACE)


## Where its middle is and which way its sea lies: back towards the island.
static func landing() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, OUT))


## Where the crab is and which way it faces, part of the way there or back.
static func crab_pose(from: String, t: float) -> Array:
	var out := from != PLACE
	var eased := clampf(t, 0.0, 1.0)
	eased = lerpf(eased, smoothstep(0.0, 1.0, eased), 0.6)
	var a := eased * PI
	var half := (DOCK - Island.DOCK_AT) * 0.5
	var side := 1.0 if out else -1.0
	var at := Vector3(sin(a) * WIDE * side - ALONG * (eased if out else 1.0 - eased), 0, NEAR - cos(a) * half * side)
	var way := Vector3(cos(a) * WIDE * side, 0, sin(a) * half * side)
	return [at, atan2(way.x, way.z)]


## Height of the bottom or the banks at a point of the world, for the camera and for the picture of the sea floor.
static func ground(x: float, z: float) -> float:
	var file := Places.of(PLACE)
	var at := landing().affine_inverse() * Vector3(x, 0, z)
	var u := at.x - int(file.corner[0]) - 0.5
	var v := at.z - int(file.corner[1]) - 0.5
	var i := floori(u)
	var j := floori(v)
	return lerpf(lerpf(_level(file.around, i, j), _level(file.around, i + 1, j), u - i), lerpf(_level(file.around, i, j + 1), _level(file.around, i + 1, j + 1), u - i), v - j)


static func _level(rows: Array, i: int, j: int) -> float:
	if j < 0 or j >= rows.size() or i < 0 or i >= rows[0].length():
		return Island.SEA_FLOOR
	var c: String = rows[j][i]
	if c == "~":
		return -1.0 if _beside(rows, i, j) else Island.SEA_FLOOR
	return SINKS if c == "," else 0.25 + 0.35 * (c.to_int() - 1)


static func _beside(rows: Array, i: int, j: int) -> bool:
	for d: Vector2i in [Vector2i(3, 0), Vector2i(-3, 0), Vector2i(0, 3), Vector2i(0, -3)]:
		var y := j + d.y
		var x := i + d.x
		if y >= 0 and y < rows.size() and x >= 0 and x < rows[0].length() and rows[y][x] != "~":
			return true
	return false
