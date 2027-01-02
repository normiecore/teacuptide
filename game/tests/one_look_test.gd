extends SceneTree
## Every place's ground runs on under the hill beside it, and nothing painted on it is near black. Draws nothing. Run with:
## godot --headless --path game -s res://tests/one_look_test.gd

const REACH := 1.0  ## Metres the ground runs on under the hill at least (`hem` in tools/make_ground.py).
const UPRIGHT := 0.15  ## Share of what lies past the edge that may stand upright: the ends of steps. A wall there is a cut edge.
const DARKEST := 0.31  ## How light the darkest hundredth of the paint is, beside what is usual in that place.

var failures := 0


func _initialize() -> void:
	for place: String in Shore.LAYOUTS:
		var a := (load("res://look/ground/%s.res" % place) as Mesh).surface_get_arrays(0)
		_look_at_edges(place, a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_INDEX])
		_look_at_colours(place, a[Mesh.ARRAY_COLOR])
	_look_at_leads()
	quit(1 if failures else 0)


## What stands beside the paths out: on dry land, off the board, and not in a tree or stone that is there already.
func _look_at_leads() -> void:
	var things: PackedFloat32Array = Island._stored("things")
	for place: String in Leads.PATHS:
		for on: String in [place, Shore.ASIDE.get(place, "")]:
			for each: Array in Leads.places(on) if on else []:
				var at: Vector3 = Island.landing(on) * each[0]
				_check(Island.ground(at.x, at.z) > 0.3, "%s: %s stands on dry land" % [on, each[1]])
				var near := INF
				for i in range(0, things.size(), 6):
					near = minf(near, Vector2(things[i + 1] - at.x, things[i + 3] - at.z).length() / maxf(things[i + 5], 0.5))
				_check(not each[1].begins_with("driftwood"), "%s: no log sticks out of the hill" % on)
				_check(near > (0.35 if each[3] == Nature.SMALL else 0.7), "%s: %s has %.1f m to itself" % [on, each[1], near])


func _look_at_edges(place: String, points: PackedVector3Array, corners: PackedInt32Array) -> void:
	var hill := Ground.hill(place)
	for side: Array in [["left", hill.x, 0, -1.0], ["back", hill.y, 2, -1.0], ["right", hill.z, 0, 1.0], ["front", hill.w, 2, 1.0]]:
		var joins_a_place: bool = [place, side[0]] in [["dunes", "back"], ["middle", "front"]]
		if absf(side[1]) >= Ground.NEVER or joins_a_place:
			continue
		var most := 0.0
		var upright := 0
		var beyond := 0
		for i in range(0, corners.size(), 3):
			var p := points[corners[i]]
			var q := points[corners[i + 1]]
			var r := points[corners[i + 2]]
			var middle: float = ((p + q + r) / 3.0)[side[2]]
			most = maxf(most, (middle - side[1]) * side[3])
			if (middle - side[1]) * side[3] > -0.001 and maxf(p.y, maxf(q.y, r.y)) > 0.0:
				beyond += 1
				upright += int((q - p).cross(r - p).normalized().abs().y < 0.2)
		_check(most > REACH, "%s, %s: the ground runs %.2f m under the hill" % [place, side[0], most])
		_check(upright < beyond * UPRIGHT, "%s, %s: %d of %d faces past the edge stand upright" % [place, side[0], upright, beyond])


func _look_at_colours(place: String, colours: PackedColorArray) -> void:
	var light := []
	for c in colours:
		light.append(c.get_luminance())
	light.sort()
	var darkest: float = light[light.size() / 100] / light[light.size() / 2]
	_check(darkest > DARKEST, "%s: the darkest paint is %.2f as light as the usual" % [place, darkest])


func _check(good: bool, what: String) -> void:
	if not good:
		failures += 1
	print(("ok      " if good else "FAILED  ") + what)
