class_name KiteFlight
extends RefCounted
## Where the kite over Grass Shoulder is, in the space of its landing: x along the shore, z out to sea. It is pulled off the hill
## above, goes up in the rising air, and then round and round above the beach, with home below and the island behind. Everything
## is worked out from how long they have been up, so every phone has it in the same place.
## It goes round slowly and never turns back, and whoever looks does so from outside the circle towards its middle. So the view
## turns no faster than the kite goes round, in one direction, and never tips.

const HILL := Vector2(-6.0, -82.0)  ## Where it is pulled off.
const MIDDLE := Vector2(0.5, 5.5)  ## The middle of the circle, and where it comes down: tile (8, 13).
const FAR := 58.0  ## Metres from there to the circle.
const HIGH := 45.0
const WAITS := 1.3  ## Metres that the swing hangs over the grass.
const PULLED := 5.0  ## Seconds until it is off the ground,
const JOINS := 26.0  ## until it is on the circle,
const RISES := 48.0  ## and until it is as high as it goes.
const ROUND := 0.045  ## Radians a second: once round in about two and a half minutes.
const LANDS := 24.0  ## Seconds from there down to the grass.

static var _hill_high := -1.0


static func ground(x: float, z: float) -> float:
	var p := Island.landing("grass_shoulder") * Vector3(x, 0, z)
	return maxf(Island.ground(p.x, p.z), 0.0)


static func hill_high() -> float:
	if _hill_high < 0.0:
		_hill_high = ground(HILL.x, HILL.y)
	return _hill_high


## How far round it is, counted from straight inland, after `t` seconds.
static func angle(t: float) -> float:
	var from := atan2(HILL.x - MIDDLE.x, -(HILL.y - MIDDLE.y))
	var u := maxf(t - PULLED, 0.0)
	var slow := JOINS - PULLED  # The turn begins gently.
	return from + ROUND * (u * u / (2.0 * slow) if u < slow else u - slow * 0.5)


static func outward(a: float) -> Vector3:
	return Vector3(sin(a), 0, -cos(a))


## The swing, after `t` seconds in the air. Before 0 it hangs over the hill.
static func at(t: float) -> Vector3:
	var start := Vector2(HILL.x - MIDDLE.x, HILL.y - MIDDLE.y).length()
	var goes := clampf((t - 1.5) / (JOINS - 1.5), 0.0, 1.0)
	var far := lerpf(start, FAR, goes * goes * (3.0 - 2.0 * goes))
	var p := Vector3(MIDDLE.x, 0, MIDDLE.y) + outward(angle(t)) * far
	var off := smoothstep(1.5, PULLED + 2.0, t)
	var up := smoothstep(PULLED, RISES, t)
	var high := lerpf(hill_high() + WAITS, hill_high() + 3.0, off)
	p.y = lerpf(high, HIGH, up) + 1.4 * sin(t * 0.11) * up
	return p


## On the way down: `k` from 0 to 1, from where it was. It stays high until it is over the grass.
static func down(from: Vector3, k: float) -> Vector3:
	var end := Vector3(MIDDLE.x, ground(MIDDLE.x, MIDDLE.y) + 0.55, MIDDLE.y)
	var flat := smoothstep(0.0, 1.0, minf(k * 1.12, 1.0))
	var p := from.lerp(end, flat)
	var low := smoothstep(0.0, 1.0, k)
	p.y = lerpf(from.y, end.y, pow(low, 1.7))
	return p
