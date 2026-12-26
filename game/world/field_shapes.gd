class_name FieldShapes
extends RefCounted
## What a field is drawn from, for look/crowd.gd: each thing as it is, with simpler copies for further off that still have
## its colour.

const BEDS := 4  ## Ways a dug bed may lie.
const PLANT := 1.3  ## How much larger the leaves left in a simpler copy may be drawn,
const GIFT := 1.8  ## and the petals and fruit. They are what a row is seen by from afar.


## A plant without the mound of soil it was set in, since it stands in dug earth, and what it bears with it as one thing.
static func plant(id: String, stage: int, ripe: bool) -> Array:
	var j := Join.new()
	j.shaded = true
	j.add_parts(full(PlantModels.without_soil(Better.parts_of(PlantModels.body(id, stage))), PLANT))
	if ripe:
		j.add_parts(full(Better.parts_of(PlantModels.gift(id)), GIFT))
	return [j.arrays(), j.copies(), j.shade]


## The simpler copies of a flower have fewer petals, and a whole row of them seen from afar loses its colour. So in each copy
## the petals that are left are made larger, by up to `most`, until there is as much to see as before. It costs no triangles.
static func full(parts: Array, most: float) -> Array:
	var from: Array = parts[0]
	var points: PackedVector3Array = from[Mesh.ARRAY_VERTEX]
	var whole := _area(points, from[Mesh.ARRAY_INDEX])
	var arrays := from.duplicate()
	var many := points.size()
	var copies := {}
	var picked := PackedInt32Array()  # Which point each new one is made from.
	var moved := PackedVector3Array()
	for off: float in parts[1]:
		var corners: PackedInt32Array = parts[1][off]
		var grow := minf(sqrt(whole / maxf(_area(points, corners), 0.0001)), most)
		if grow < 1.05 or corners.is_empty():
			copies[off] = corners
			continue
		var now := PackedInt32Array()
		for i in range(0, corners.size(), 3):
			var mid := (points[corners[i]] + points[corners[i + 1]] + points[corners[i + 2]]) / 3.0
			for k in 3:
				now.append(many + picked.size())
				picked.append(corners[i + k])
				moved.append(mid + (points[corners[i + k]] - mid) * grow)
		copies[off] = now
	for slot: int in [Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_CUSTOM0]:
		if from[slot] == null:
			continue
		var each: int = from[slot].size() / many
		var all: Variant = from[slot].duplicate()
		for p in picked:
			for k in each:
				all.append(from[slot][p * each + k])
		arrays[slot] = all
	var spots := points.duplicate()
	spots.append_array(moved)
	arrays[Mesh.ARRAY_VERTEX] = spots
	return [arrays, copies, Better.shade_of(parts)]


static func _area(points: PackedVector3Array, corners: PackedInt32Array) -> float:
	var out := 0.0
	for i in range(0, corners.size(), 3):
		out += (points[corners[i + 1]] - points[corners[i]]).cross(points[corners[i + 2]] - points[corners[i]]).length()
	return out


## A bed as it is dug, and two simpler ones for further off, drawn by hand into the same points.
static func bed(which: int, on_earth: bool) -> Array:
	var m := MeshKit.new(20 + which)
	DuneModels.bed(m, Vector3.ZERO, on_earth)
	var j := Join.new()
	j.add(m.mesh())
	var out := [j.arrays(), {}, PackedInt32Array()]
	for copy: Array in [[0.02, 12, 5], [0.05, 9, 3]]:
		var rough := MeshKit.new(20 + which)
		_plain_bed(rough, copy[1], copy[2], on_earth)
		var before: int = j.corners.size()
		j.add(rough.mesh())
		out[1][copy[0]] = j.corners.slice(before)
		out[2] = out[1][copy[0]]
		j.corners.resize(before)
	out[0] = j.arrays()
	return out


static func _plain_bed(m: MeshKit, sides: int, ribs: int, on_earth: bool) -> void:
	var rim := DuneModels.EARTH.lightened(0.16) if on_earth else DuneModels.SAND
	m.stuff_at = func(_u: float, v: float, _q: Vector3) -> String: return "sand" if v < 0.5 and not on_earth else "soil"
	m.keep_shape = true
	m.surf(sides, 2, func(u: float, v: float) -> Vector3:
		var i := roundi(v * 2.0)
		return Vector3(cos(u * TAU) * [0.55, 0.47, 0.0][i], [-0.02, 0.055, 0.030][i], sin(u * TAU) * [0.55, 0.47, 0.0][i] * 0.92),
		func(_u: float, v: float, _q: Vector3) -> Color: return rim.lerp(DuneModels.EARTH, smoothstep(0.1, 0.5, v)), true)
	m.stuff_at = Callable()
	m.stuff = "soil"
	for row in 3:  # The furrows, as three ridges.
		var z := (row - 1) * 0.235
		var half := sqrt(0.42 * 0.42 - z * z)
		m.surf(ribs - 1, 2, func(u: float, v: float) -> Vector3: return Vector3(lerpf(-half, half, u), 0.03 + (0.085 if v > 0.4 and v < 0.6 and u > 0.01 and u < 0.99 else 0.0), z + (v - 0.5) * 0.19), DuneModels.EARTH, false, false)
	m.stuff = ""
