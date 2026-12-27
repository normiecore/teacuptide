class_name StillPatch
extends RefCounted
## Things standing still near one another, drawn as one mesh in which every part is as fine as its own distance asks.
##
## Godot picks one level of detail for a whole mesh, by its nearest edge. So a thing at the back of a large mesh was drawn
## as finely as one at the front, and smaller meshes would have been too many to draw. Here the points of everything are
## kept together, and what is drawn of each part is put together again whenever the eye has moved far enough for it to
## matter: finer when it comes near, and only roughly while it is out of the picture. All of that is worked out beside the
## game, by pick(), and world/batch.gd shows it.

const FULL := 8000  ## Triangles, above which what is finer than a few millimetres is left out.
const LEAST := 0.005  ## That much, in metres. Any more, and thin stems go missing from close to.
const EASY := 0.55  ## How finely so full a patch is drawn from FAR on. 1 is to the nearest pixel of a small screen.
const NEAR := 8.0  ## Up to here, in metres, it is 1: thin stems are missed from close to.
const FAR := 11.0
const SHADE_OFF := 0.075  ## How far the shape of a shadow may be from its thing, in metres.
const LATE := 1.2  ## How much rougher than that a part may get before it is put together again.
const SPARE := 0.9  ## While the eye moves, a patch is only made simpler when no more than this part of it would be left.
const DEEPEST := -1.0  ## How high the lowest ground is that a shadow from home can fall on, in the world.


## How somebody looks at home: all in the home's own space.
class Sight:
	var eye := Vector3.ZERO
	var ahead := Vector3.FORWARD
	var seen := Transform3D.IDENTITY  ## From the home's space to the eye's.
	var slant := 0.0  ## How much of its distance straight ahead something in the very corner of the picture still is.
	var angle := 0.0  ## Of view, from the top of the picture to the bottom.
	var sides: Array[Plane] = []  ## The edges of the picture, facing out. None if there is no edge to leave things out at.
	var dot := 0.0  ## How large one dot of the picture is a metre away. 0 is no picture: everything is drawn in full.
	var room := 0.0  ## How far past the edge of the picture everything is still drawn as finely as inside it, in metres.
	var closely := true  ## Whether the eye rests.
	var ahead_by := 0.0  ## While it moves, everything is made as fine as if it were so much nearer, so that it lasts longer.
	var sun := Vector3.DOWN  ## The way the light falls.
	var up := Vector3.UP
	var high := 0.0  ## How high the home's own middle is.

	## How far, at most, anything in this box has moved before the eye since `was`, in metres.
	func since(was: Sight, box: AABB) -> float:
		if sides.size() != was.sides.size():
			return INF
		var most := 0.0
		for i in 8:  # The most is always at a corner.
			var p := box.get_endpoint(i)
			most = maxf(most, (seen * p).distance_squared_to(was.seen * p))
		most = sqrt(most)
		if angle != was.angle:
			most += absf(angle - was.angle) * (seen * box.get_center()).length()
		return most


var arrays := []  ## Every point, without the corners.
var middles := PackedVector3Array()  ## Of each part: the middle of its box,
var halves := PackedVector3Array()  ## and half its size.
var offs: Array[PackedFloat32Array] = []  ## How far off each of its copies is, the finest first.
var copies: Array[Array] = []  ## The corners of each.
var full := 0  ## Triangles when nothing is left out.
var shade: ArrayMesh  ## What throws its shadow,
var shade_arrays := []  ## and what that is made of, to be joined to the shadows beside it,
var far_shade := {}  ## with a rougher one for far away.
var box := AABB()


## Joins parts: each [what Better.parts_of gives, where it stands, whether it throws a shadow, its box,
## how far off its shadow may be].
func _init(parts: Array) -> void:
	for each: Array in parts:
		full += each[0][0][Mesh.ARRAY_INDEX].size() / 3
	var all := Join.new()
	var dark := Join.new()
	var least := LEAST if full > FULL else 0.0
	for each: Array in parts:
		var at: Transform3D = each[1]
		var here: AABB = at * (each[3] as AABB)
		middles.append(here.get_center())
		halves.append(here.size * 0.5)
		box = here if middles.size() == 1 else box.merge(here)
		var levels := all.add_loose(each[0], at, least)
		offs.append(levels[0])
		copies.append(levels[1])
		if each[2]:
			dark.add_shade(each[0], at, each[4], here.size.y < Join.LOW)
	arrays = all.arrays()
	if not dark.is_empty():
		shade_arrays = dark.shade_arrays()
		far_shade = dark.far_shade()
		shade = Better.build(shade_arrays, far_shade)


## What to draw of it for somebody who looks at it so: {levels, mesh, slack, dark}. `was` is the levels it is drawn with
## now: when that will do there is no mesh. `slack` is how far things may move before the eye until it has to be asked
## again, and `dark` whether its shadow can be seen. `closely` fits it exactly, or else it is left as it is for as long as
## that will do. `soft` also gives what has to melt away. `by_parts` changes no more at once than can, and `part` says that
## there is more to come.
func pick(sight: Sight, was: PackedByteArray, closely := true, soft := false, by_parts := false) -> Dictionary:
	var best := PackedByteArray()
	best.resize(offs.size())
	var out := {"levels": best, "slack": INF, "dark": true, "mesh": null, "left": null, "left_many": 0, "part": false}
	if sight.dot > 0.0:
		var dot := sight.dot
		var late := dot * LATE
		var ahead := sight.ahead
		var wide := ahead.abs()
		var from := ahead.dot(sight.eye)
		var anew := was.size() != best.size()
		var slack := INF
		var slack_was := INF
		var many := 0
		var many_was := 0
		for i in offs.size():
			var far := -INF
			for side in sight.sides:
				far = maxf(far, side.normal.dot(middles[i]) - side.d - side.normal.abs().dot(halves[i]))
			# Beside the eye that would be nothing at all. But once it comes into the picture it is at least so far ahead.
			var beside := ((middles[i] - sight.eye).abs() - halves[i]).max(Vector3.ZERO).length() * sight.slant
			var near := maxf(ahead.dot(middles[i]) - from - wide.dot(halves[i]), beside)
			var some := offs[i]
			var at := 0
			if far > sight.room:  # Out of the picture.
				at = some.size() - 1
			else:
				var soon := near - sight.ahead_by
				var may := soon * dot / _ease(soon)  # How far off a shape may be.
				while at + 1 < some.size() and some[at + 1] <= may:
					at += 1
			best[i] = at
			many += copies[i][at].size()
			if at > 0:
				slack = minf(slack, maxf(far, near - _from(some[at] / late)))
			if anew:
				continue
			var now := was[i]
			many_was += copies[i][now].size()
			if now > at:
				var left := maxf(far, near - _from(some[now] / late))
				slack_was = minf(slack_was, left)
				anew = left < minf(sight.room, near * (1.0 - 1.0 / LATE) + sight.ahead_by) * 0.5
			elif now > 0:
				slack_was = minf(slack_was, maxf(far, near - _from(some[now] / late)))
		if anew or (closely and best != was) or many < many_was * SPARE:
			out.slack = slack
		else:
			out.levels = was
			out.slack = slack_was
		if shade:
			var gone := _shadow_is_out(sight)
			if gone > sight.room:
				out.dark = false
				out.slack = minf(out.slack, gone)
	if by_parts and was.size() == offs.size():
		_hold_back(out, sight, was)
	if out.levels != was:
		var corners := PackedInt32Array()
		for i in offs.size():
			corners.append_array(copies[i][out.levels[i]])
		var now := arrays.duplicate()
		now[Mesh.ARRAY_INDEX] = corners
		out.mesh = Better.build(now, {})
		if soft and was.size() == offs.size():
			_leave(out, sight, was)
	return out


## Too much to melt at one time: some of it stays as it was for now.
func _hold_back(out: Dictionary, sight: Sight, was: PackedByteArray) -> void:
	var levels: PackedByteArray = out.levels.duplicate()
	var corners := 0
	for i in offs.size():
		if was[i] == levels[i] or _is_out(i, sight):
			continue
		var more: int = copies[i][was[i]].size()
		if corners > 0 and corners + more > Melt.ALONE * 3:
			levels[i] = was[i]
			out.part = true
		else:
			corners += more
	out.levels = levels


## Whether nothing of a part is in the picture.
func _is_out(i: int, sight: Sight) -> bool:
	for side in sight.sides:
		if side.normal.dot(middles[i]) - side.d - side.normal.abs().dot(halves[i]) > 0.0:
			return true
	return false


## What of it is drawn otherwise from now on, as it was until now, to melt away over that. Not what is out of the picture.
func _leave(out: Dictionary, sight: Sight, was: PackedByteArray) -> void:
	var corners := PackedInt32Array()
	for i in offs.size():
		if was[i] != out.levels[i] and not _is_out(i, sight):
			corners.append_array(copies[i][was[i]])
	if corners.is_empty() or corners.size() > Melt.ALONE * 3:
		return
	out.left = MeshKit._only(arrays, corners)
	out.left_many = corners.size() / 3


## How finely it is drawn so many metres away.
func _ease(away: float) -> float:
	return 1.0 if full <= FULL else clampf(remap(away, NEAR, FAR, 1.0, EASY), EASY, 1.0)


## The other way about: from how many metres on something will do that would from `away` if it were drawn to the nearest dot.
func _from(away: float) -> float:
	if full <= FULL or away <= NEAR:
		return away
	var slope := (1.0 - EASY) / (FAR - NEAR)
	return maxf(away * EASY, minf(away * (1.0 + NEAR * slope) / (1.0 + away * slope), FAR))


## How far out of the picture everything lies that its shadow can fall on, down to the lowest ground. Below 0 it is in it.
func _shadow_is_out(sight: Sight) -> float:
	var falls := -sight.sun.dot(sight.up)
	if falls < 0.05:
		return -INF
	var best := -INF
	for side in sight.sides:
		var least := INF
		for i in 8:
			var p := box.get_endpoint(i)
			var here := side.distance_to(p)
			var drop := maxf(0.0, (sight.up.dot(p) + sight.high - DEEPEST) / falls)
			least = minf(least, minf(here, here + side.normal.dot(sight.sun) * drop))
		best = maxf(best, least)
	return best
