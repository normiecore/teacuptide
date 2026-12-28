class_name LampLight
extends RefCounted
## Which lamps throw light. The shaders know of eight, and a garden may have forty. Which ones are lit must never depend on
## the side it is seen from, or a lamp goes out as the view turns. So they are chosen by how near they are to what is being
## looked at, two that stand close together share one light, and the furthest fades before it gives up its place.

const MOST := 8  ## As many as `lamps` holds in the shaders.
const WEIGHED := 16  ## The nearest so many are looked at when there are too many.
const SHARE := 2.6  ## Metres between two that can share one light: their pools lie over each other.
const FADE := 1.5  ## Metres over which the last ones fade.


## At most eight of these, the nearest to `about` first: positions in the world with brightness in w.
static func chosen(lamps: Array[Vector4], about: Vector3) -> Array[Vector4]:
	var out := lamps.duplicate()
	var near := func(a: Vector4, b: Vector4) -> bool: return _off(a, about) < _off(b, about)
	out.sort_custom(near)
	if out.size() <= MOST:
		return out
	var rest: Array[Vector4] = out.slice(WEIGHED)
	out = out.slice(0, WEIGHED)
	while out.size() > MOST and _join_two(out):
		pass
	out.sort_custom(near)
	if out.size() <= MOST and rest.is_empty():
		return out
	var end := _off(out[MOST] if out.size() > MOST else rest[0], about)  # The nearest that has no place.
	out = out.slice(0, MOST)
	for i in out.size():
		out[i].w *= smoothstep(0.0, FADE, end - _off(out[i], about))
	return out.filter(func(l: Vector4) -> bool: return l.w > 0.0)


static func _off(lamp: Vector4, about: Vector3) -> float:
	return Vector2(lamp.x - about.x, lamp.z - about.z).length()


## Makes one light of the two that stand closest. False if none are close enough.
static func _join_two(lamps: Array[Vector4]) -> bool:
	var best := SHARE
	var two := []
	for i in lamps.size():
		for j in range(i + 1, lamps.size()):
			var gap := Vector3(lamps[i].x - lamps[j].x, lamps[i].y - lamps[j].y, lamps[i].z - lamps[j].z).length()
			if gap < best:
				best = gap
				two = [i, j]
	if two.is_empty():
		return false
	var a := lamps[two[0]]
	var b := lamps[two[1]]
	var at := (a * a.w + b * b.w) / maxf(a.w + b.w, 0.001)
	at.w = maxf(a.w, b.w) + 0.5 * minf(a.w, b.w)  # A little brighter than one, not a glare.
	lamps[two[0]] = at
	lamps.remove_at(two[1])
	return true
