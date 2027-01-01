class_name Ladders
extends RefCounted
## A ladder against a ledge that is too high to step up. It lies on the line between two squares like edging (core/rims.gd)
## and takes no ground. It is kept on the lower square, with `turn` towards the higher one. People always could climb
## anywhere at home. With a ladder that counts as far less of a way, and they climb it rung by rung (world/walker.gd).
##   Ladders.fits(sim, tile, turn)                 whether one could stand there
##   Ladders.stand(sim, tile, turn, now)           puts one there that came with the ground, for nothing

const ID := "ledge_ladder"
const LOW := 0.55  ## Metres. Anything lower is a step,
const HIGH := 6.0  ## and nobody makes one longer than this.


## How much higher the next square on that side is, or 0 if there is no ground.
static func rise(sim: Sim, tile: Vector2i, turn: int) -> float:
	var from := sim.terrace_of(tile)
	var to := sim.terrace_of(tile + Rims.SIDES[posmod(turn, 4)])
	if from == "" or to == "" or House.is_up(tile):
		return 0.0
	return Shell.top(sim.state, to) - Shell.top(sim.state, from)


static func is_rise(high: float) -> bool:
	return high >= LOW and high <= HIGH


static func fits(sim: Sim, tile: Vector2i, turn: int, ignore_uid := -1, known := []) -> bool:
	return is_rise(rise(sim, tile, turn)) and Rims.fits(sim, tile, turn, ignore_uid, known) and House.can_cross(sim, tile, Rims.SIDES[posmod(turn, 4)])


## Every one that leads somewhere: {line: thing}.
static func all(sim: Sim) -> Dictionary:
	var out := {}
	for item: Dictionary in sim.state.home.items:
		if item.id == ID and is_rise(rise(sim, Sim.tile_of(item), int(item.turn))):
			out[Rims.line(Sim.tile_of(item), int(item.turn))] = item
	return out


## Which line a step from one square to the one beside it goes over.
static func between(a: Vector2i, b: Vector2i) -> Vector3i:
	return Rims.line(a, Rims.SIDES.find(b - a))


## The squares at its foot and at its top.
static func ends(ladder: Dictionary) -> Array[Vector2i]:
	var foot := Sim.tile_of(ladder)
	return [foot, foot + Rims.SIDES[posmod(int(ladder.turn), 4)]]


static func stand(sim: Sim, tile: Vector2i, turn: int, now: float) -> Dictionary:
	if not fits(sim, tile, turn):
		return {}
	var item := RopePosts.given(sim, ID, tile, now)
	item.turn = posmod(turn, 4)
	item.look = {"came": 1}
	return item


## Where somebody's feet are on the way from the middle of one square to the next, part `k` of it. They stay as far from the
## rungs as their hands reach, and step over at the top.
static func climb(from: Vector3, to: Vector3, k: float) -> Vector3:
	var up := to.y > from.y
	var low := from if up else to
	var way := (to - from) * Vector3(1, 0, 1) * (1.0 if up else -1.0)
	if not up:
		k = 1.0 - k
	var high := smoothstep(0.06, 0.84, k)
	var over := lerpf(-0.06, 0.19, high) * smoothstep(0.0, 0.06, k) + 0.81 * smoothstep(0.82, 1.0, k)
	return Vector3(low.x, lerpf(low.y, maxf(from.y, to.y), high), low.z) + way * over
