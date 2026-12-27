class_name KnittedModels
extends RefCounted
## What is knitted by hand, in the rows it was knitted in. A garment is drawn once with, in place of a colour, how far up it
## each point was reached (wool()). paint() then cuts its triangles where one wool ends and the next begins, so a stripe is
## sharp and costs only the few triangles along its edges. For somebody with a coat of their own a jumper has no shape: it is
## their own body, a little thicker, between two heights (wrapped()).

const COLD := 0.0  ## No blue at all says that a point is wool. Nothing else is drawn in such a colour.
const HEM := 0.07  ## This much of a jumper on an animal, at each end, lies closer, so that no edge stands off.

## Where a jumper goes on each kind of animal: [1 up or 2 along, from, to, how thick], from and to as parts of its body.
const BODY := {
	"quokka": [1, 0.18, 0.93, 0.008],
	"wombat": [2, 0.22, 0.86, 0.008],
	"little_penguin": [1, 0.18, 0.80, 0.006],
	"gull": [2, 0.40, 1.0, 0.004],
	"tree_frog": [2, 0.10, 0.52, 0.003],
	"bowerbird": [1, 0.18, 1.0, 0.003],
	"honeyeater": [1, 0.10, 0.80, 0.002],
	"norris": [1, 0.18, 0.80, 0.006],
	"pearl": [1, 0.18, 0.80, 0.006],
	"doris": [2, 0.22, 0.86, 0.008],
	"walter": [1, 0.18, 0.85, 0.008],
	"button": [1, 0.18, 0.85, 0.005],
	"ingrid": [1, 0.18, 0.80, 0.006],
	"sid": [2, 0.40, 1.0, 0.004],
	"marram": [1, 0.18, 0.93, 0.008],
	"nettle": [1, 0.18, 0.93, 0.008],
}


## A point that is reached when this much of the piece is done, 0 to 1. `shade` darkens it.
static func wool(done: float, shade := 1.0) -> Color:
	return Color(clampf(done, 0.0, 1.0), 0.5 * shade, COLD)


static func paint(mesh: Mesh, id: String, code: String) -> Mesh:
	var parts := Better.parts_of(mesh)
	var from: PackedColorArray = parts[0][Mesh.ARRAY_COLOR]
	var done := PackedFloat32Array()
	done.resize(from.size())
	var any := false
	for i in from.size():
		var is_wool := from[i].b < 0.001 and from[i].g > 0.2 and from[i].g < 0.55
		done[i] = from[i].r if is_wool else -1.0
		any = any or is_wool
	if not any:
		return mesh
	var made := cut(parts, done, id, Knitted.read(code), false)
	var out := Better.build(made[0], made[1])
	out.set_meta("simpler", made[1])
	return out


# --- Cutting ----------------------------------------------------------------------------------------------------------


## The triangles of `parts` in the wool of `runs`. `done` says for each point how far up it is, or -1 for no wool: those stay
## as they are, or with `only` are left out, with whatever lies outside 0 to 1.
## With `shades`, how light each point is, it is woven and not knitted: a run then says a Color in place of a ball.
static func cut(parts: Array, done: PackedFloat32Array, id: String, runs: Array, only: bool, shades := PackedFloat32Array()) -> Array:
	var ends := PackedFloat32Array([0.0])  # Where each wool ends.
	var all := 0.0
	for run: Array in runs:
		all += int(run[1])
	var up := 0.0
	var paints := []
	var stuffs := PackedInt32Array()
	for run: Array in runs:
		up += int(run[1])
		ends.append(up / all)
		paints.append(KnittingModels.colour(run[0]) if shades.is_empty() else run[0])
		stuffs.append(Stuffs.number(Knitted.stuff(id, run[0]) if shades.is_empty() else "cloth"))
	if not only:
		ends[0] = -INF
		ends[-1] = INF
	var last := runs.size() - 1
	var a := PackedInt32Array()  # Each new point lies between two old ones, this far along, in this wool.
	var b := PackedInt32Array()
	var along := PackedFloat32Array()
	var bands := PackedInt32Array()
	var kept := {}
	var lists: Array = [parts[0][Mesh.ARRAY_INDEX]] + parts[1].values()
	var out := []
	for list: PackedInt32Array in lists:
		var corners := PackedInt32Array()
		for t in range(0, list.size(), 3):
			var p := [list[t], list[t + 1], list[t + 2]]
			var low := minf(done[p[0]], minf(done[p[1]], done[p[2]]))
			var high := maxf(done[p[0]], maxf(done[p[1]], done[p[2]]))
			if done[p[0]] == -1.0 or done[p[1]] == -1.0 or done[p[2]] == -1.0:
				if not only:
					for v: int in p:
						corners.append(_point(kept, a, b, along, bands, v, v, 0.0, -1, 0))
				continue
			for band in runs.size():
				var from := ends[band]
				var to := ends[band + 1]
				if high < from or low >= to and not (low == to and band == last):
					continue
				if low == high and high == from and band > 0:
					pass
				elif high <= from:
					continue
				var shape := PackedInt32Array()
				for e in 3:
					var v: int = p[e]
					var w: int = p[(e + 1) % 3]
					if done[v] >= from and done[v] <= to:
						shape.append(_point(kept, a, b, along, bands, v, v, 0.0, band, 0))
					var crossed := []
					for side in 2:
						var at := to if side else from
						if (done[v] - at) * (done[w] - at) < 0.0:
							crossed.append([(at - done[v]) / (done[w] - done[v]), band + side])
					if crossed.size() == 2 and crossed[0][0] > crossed[1][0]:
						crossed.reverse()
					for c: Array in crossed:
						var lies: bool = v < w  # The same point from either side of an edge.
						shape.append(_point(kept, a, b, along, bands, v if lies else w, w if lies else v, c[0] if lies else 1.0 - c[0], band, int(c[1]) + 1))
				for i in range(1, shape.size() - 1):
					corners.append(shape[0])
					corners.append(shape[i])
					corners.append(shape[i + 1])
		out.append(corners)
	var arrays := _between(parts[0], a, b, along)
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var made: PackedFloat32Array = arrays[Mesh.ARRAY_CUSTOM0]
	for i in bands.size():
		if bands[i] >= 0:
			var c: Color = paints[bands[i]]
			var shade := 1.0 if only else colors[i].g * 2.0 if shades.is_empty() else lerpf(shades[a[i]], shades[b[i]], along[i])
			colors[i] = Color(c.r * shade, c.g * shade, c.b * shade, colors[i].a)
			made[i * 2] = stuffs[bands[i]]
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_CUSTOM0] = made
	arrays[Mesh.ARRAY_INDEX] = out[0]
	var simpler := {}
	var i := 1
	for off: float in parts[1]:
		simpler[off] = out[i]
		i += 1
	return [arrays, simpler]


static func _point(kept: Dictionary, a: PackedInt32Array, b: PackedInt32Array, along: PackedFloat32Array, bands: PackedInt32Array, v: int, w: int, t: float, band: int, cut_at: int) -> int:
	var key := Vector4i(v, w, band, cut_at)
	if not kept.has(key):
		kept[key] = a.size()
		a.append(v)
		b.append(w)
		along.append(t)
		bands.append(band)
	return kept[key]


## Points between others, with everything they have. Whoever they belong to more says which bones they hang on.
static func _between(from: Array, a: PackedInt32Array, b: PackedInt32Array, along: PackedFloat32Array) -> Array:
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	var many: int = from[Mesh.ARRAY_VERTEX].size()
	for slot in Mesh.ARRAY_INDEX:
		if from[slot] == null:
			continue
		var was: Variant = from[slot]
		var each: int = was.size() / many
		var now: Variant = was.duplicate()
		now.resize(a.size() * each)
		var whole := slot in [Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]
		for i in a.size():
			var t := along[i]
			for k in each:
				var x: Variant = was[a[i] * each + k]
				now[i * each + k] = x if t == 0.0 else (x if t < 0.5 else was[b[i] * each + k]) if whole else x + (was[b[i] * each + k] - x) * t
		if slot == Mesh.ARRAY_NORMAL:
			for i in a.size():
				now[i] = now[i].normalized()
		out[slot] = now
	return out


# --- On somebody with a coat of their own -----------------------------------------------------------------------------


## A jumper for this animal, as parts for Join.add_parts, and [arrays, simpler] of the animal without what is hidden under it.
static func wrapped(own: Array, body: int, how: Array, id: String, code: String) -> Array:
	var from: Array = own[0]
	var points: PackedVector3Array = from[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = from[Mesh.ARRAY_BONES]
	var axis: int = how[0]
	var low := INF
	var high := -INF
	for i in points.size():
		if bones[i * 4] == body:
			low = minf(low, points[i][axis])
			high = maxf(high, points[i][axis])
	var done := PackedFloat32Array()
	done.resize(points.size())
	for i in points.size():
		done[i] = -1.0
		if bones[i * 4] == body:
			var at := ((points[i][axis] - low) / (high - low) - float(how[1])) / (float(how[2]) - float(how[1]))
			done[i] = at if at != -1.0 else -1.001
	var made := cut(own, done, id, Knitted.read(code), true)
	var arrays: Array = made[0]
	var out: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	for i in out.size():
		var at := ((out[i][axis] - low) / (high - low) - float(how[1])) / (float(how[2]) - float(how[1]))
		out[i] += normals[i] * float(how[3]) * lerpf(0.4, 1.0, smoothstep(0.0, HEM, minf(at, 1.0 - at)))
	arrays[Mesh.ARRAY_VERTEX] = out
	var seen := func(list: PackedInt32Array) -> PackedInt32Array:
		var left := PackedInt32Array()
		for t in range(0, list.size(), 3):
			var hidden := true
			for k in 3:
				var at := done[list[t + k]]
				hidden = hidden and at > HEM and at < 1.0 - HEM
			if not hidden:
				left.append_array([list[t], list[t + 1], list[t + 2]])
		return left
	var rest := from.duplicate()
	rest[Mesh.ARRAY_INDEX] = seen.call(from[Mesh.ARRAY_INDEX])
	var simpler := {}
	for off: float in own[1]:
		simpler[off] = seen.call(own[1][off])
	return [made, [rest, simpler]]


# --- The garments, as wool --------------------------------------------------------------------------------------------


static func _by_row(low: float, high: float) -> Callable:
	return func(_u: float, _v: float, p: Vector3) -> Color: return wool((p.y - low) / (high - low))


static func hat(m: MeshKit, id: String) -> void:
	if id in TaughtModels.IDS:
		TaughtModels.cap(m)
		return
	m.stuff = "knit"
	var tall := 0.25 if id != "knit_long_cap" else 0.235
	var end := 1.0 if id != "knit_long_cap" else 0.55
	m.surf(24, 10, func(u: float, v: float) -> Vector3:
		var a := v * PI * 0.5
		var r := pow(sin(a), 0.78)
		return Vector3(cos(u * TAU) * 0.378 * r, 0.03 + tall * cos(a), -0.03 + sin(u * TAU) * 0.352 * r),
		func(_u: float, v: float, _p: Vector3) -> Color: return wool(lerpf(end, 0.20, v)), true)
	m.surf(24, 8, func(u: float, v: float) -> Vector3:  # Turned up, two stitches one way and two the other.
		var a := v * TAU
		var rib := 0.006 * cos(u * TAU * 12.0)
		return Vector3(cos(u * TAU) * (0.356 + rib + 0.038 * cos(a)), 0.02 + 0.070 * sin(a), -0.03 + sin(u * TAU) * (0.330 + rib + 0.038 * cos(a))),
		func(_u: float, v: float, _p: Vector3) -> Color: return wool(0.10 + 0.10 * sin(v * TAU), 0.95), true)
	match id:
		"knit_bobble":
			m.ball(Vector3(0, 0.300, -0.04), 0.092, wool(1.0), 12, 9, 0.10)
		"knit_ears":
			for s: float in [-1.0, 1.0]:
				m.ball(Vector3(s * 0.228, 0.215, -0.04), Vector3(0.100, 0.100, 0.060), wool(0.92), 12, 8)
				m.ball(Vector3(s * 0.228, 0.212, 0.002), Vector3(0.062, 0.063, 0.034), wool(0.05), 10, 6)
		"knit_long_cap":
			m.tube([Vector3(0.02, 0.17, -0.05), Vector3(0.16, 0.225, -0.10), Vector3(0.31, 0.155, -0.15), Vector3(0.42, 0.01, -0.17)], [0.17, 0.125, 0.085, 0.045],
				func(_u: float, v: float, _p: Vector3) -> Color: return wool(lerpf(0.52, 0.97, v)), 12, 12)
			m.ball(Vector3(0.435, -0.05, -0.175), 0.072, wool(1.0), 10, 7, 0.10)
	m.stuff = ""


static func neck(m: MeshKit, id: String) -> void:
	m.stuff = "knit"
	match id:
		"knit_collar": TaughtModels.collar(m)
		"knit_pockets": TaughtModels.pockets(m)
		"knit_cowl":
			m.surf(22, 10, func(u: float, v: float) -> Vector3:
				var a := v * TAU
				var fold := 0.010 * sin(u * TAU * 3.0 + 0.6)
				return Vector3(cos(u * TAU) * (0.200 + (0.082 + fold) * cos(a)), 0.960 - 0.032 * maxf(0.0, sin(u * TAU)) + 0.092 * sin(a) + fold, 0.03 + sin(u * TAU) * (0.182 + (0.084 + fold) * cos(a))),
				func(_u: float, v: float, _p: Vector3) -> Color: return wool(0.5 + 0.5 * sin(v * TAU)), true)
		_:
			var lace := id == "knit_lace"
			var low := 0.52 if lace else 0.68
			var wide := 0.375 if lace else 0.340
			m.surf(30, 11, func(u: float, v: float) -> Vector3:
				var back := maxf(0.0, -sin(u * TAU))
				var r := lerpf(0.185, wide, pow(v, 0.62)) * (1.0 + (0.02 * cos(u * TAU * 12.0) * v if lace else 0.0))
				return Vector3(cos(u * TAU) * r, lerpf(1.0, low - 0.05 * back * back + (0.012 * cos(u * TAU * 12.0) if lace else 0.0), v), 0.005 + sin(u * TAU) * r * (0.88 if u < 0.5 else 0.80)),
				func(_u: float, v: float, _p: Vector3) -> Color: return wool(0.94 * (1.0 - v)), true)
			m.surf(20, 7, func(u: float, v: float) -> Vector3:
				var a := v * TAU
				return Vector3(cos(u * TAU) * (0.185 + 0.042 * cos(a)), 0.99 + 0.040 * sin(a), 0.01 + sin(u * TAU) * (0.165 + 0.042 * cos(a))), wool(0.98), true)
			m.stuff = "wood"
			m.ball(Vector3(0, 0.90, 0.236), Vector3(0.036, 0.036, 0.020), Color("a9744a"), 9, 6)
	m.stuff = ""


const LOW := 0.455  ## The hem of a jumper on a person, and its collar.
const HIGH := 1.03


static func torso(m: MeshKit, id: String) -> void:
	if id in TaughtModels.IDS:
		TaughtModels.robe(m)
		return
	if id == "knit_poncho":
		ClothesModels._cone(m, 0.98, 0.50, 0.17, 0.275, ClothesModels.CREAM)
		ClothesModels._hips(m, ClothesModels.DENIM)
		m.stuff = "knit"
		m.surf(30, 11, func(u: float, v: float) -> Vector3:
			var r := lerpf(0.17, 0.385, pow(v, 0.60))
			var corner := pow(absf(sin(u * TAU)), 3.0)  # A square of cloth: longer before and behind.
			return Vector3(cos(u * TAU) * r, lerpf(1.0, 0.62 - 0.10 * corner, v), sin(u * TAU) * r * 0.84), func(_u: float, v: float, _p: Vector3) -> Color: return wool(0.92 * (1.0 - v)), true)
	else:
		ClothesModels._hips(m, ClothesModels.DENIM)
		m.stuff = "knit"
		ClothesModels._cone(m, 0.99, 0.47, 0.185, 0.305, _by_row(LOW, HIGH), 26, 14, 0.004)
		m.surf(24, 6, func(u: float, v: float) -> Vector3:
			var a := v * TAU
			return Vector3(cos(u * TAU) * (0.292 + 0.026 * cos(a)), 0.480 + 0.042 * sin(a), sin(u * TAU) * (0.248 + 0.026 * cos(a))), _by_row(LOW, HIGH), true)
	m.surf(20, 7, func(u: float, v: float) -> Vector3:
		var a := v * TAU
		return Vector3(cos(u * TAU) * (0.180 + 0.045 * cos(a)), 0.985 + 0.052 * sin(a), 0.015 + sin(u * TAU) * (0.160 + 0.045 * cos(a))), wool(0.97), true)
	m.stuff = ""


## A sleeve, its rows level with those beside it.
static func sleeve(m: MeshKit, s: float) -> void:
	var skin := ClothesModels.SKIN
	m.stuff = "knit"
	m.tube([Vector3(0, 0.08, 0), Vector3(0, 0.068, 0), Vector3(0, 0.04, 0), Vector3(0, 0.0, 0), Vector3(s * 0.05, -0.10, 0.0), Vector3(s * 0.1, -0.2, 0.0), Vector3(s * 0.108, -0.28, 0.015), Vector3(s * 0.11, -0.36, 0.03)],
		[0.004, 0.050, 0.076, 0.085, 0.085, 0.083, 0.083, 0.088], _by_row(LOW - 0.90, HIGH - 0.90), 10, 14)
	m.stuff = ""
	m.ball(Vector3(s * 0.11, -0.41, 0.03), Vector3(0.058, 0.068, 0.062), skin, 9, 6)
	m.ball(Vector3(s * 0.075, -0.405, 0.070), Vector3(0.024, 0.034, 0.024), skin, 7, 5)


## Round a neck that reaches 1 from its middle. See Outfit.band.
static func band(m: MeshKit, id: String) -> void:
	if id in TaughtModels.IDS:
		TaughtModels.band(m, id)
		return
	m.stuff = "knit"
	if id == "knit_cowl":
		m.surf(18, 8, func(u: float, v: float) -> Vector3:
			var a := v * TAU
			var r := 1.02 + 0.27 * cos(a)
			return Vector3(cos(u * TAU) * r, 0.46 * sin(a) + 0.04 * sin(u * TAU * 3.0), sin(u * TAU) * r), func(_u: float, v: float, _p: Vector3) -> Color: return wool(0.5 + 0.5 * sin(v * TAU)), true)
	else:
		var lace := id == "knit_lace"
		m.surf(22, 8, func(u: float, v: float) -> Vector3:
			var r := lerpf(0.92, 1.80 if lace else 1.62, pow(v, 0.7))
			var hem := (-1.0 if lace else -0.68) - 0.10 * absf(sin(u * TAU * 5.0))
			return Vector3(cos(u * TAU) * r, lerpf(0.12, hem, v), sin(u * TAU) * r), func(_u: float, v: float, _p: Vector3) -> Color: return wool(0.94 * (1.0 - v)), true)
		m.surf(16, 5, func(u: float, v: float) -> Vector3:
			var a := v * TAU
			var r := 1.0 + 0.16 * cos(a)
			return Vector3(cos(u * TAU) * r, 0.08 + 0.16 * sin(a), sin(u * TAU) * r), wool(0.98), true)
	m.stuff = ""


## Pegged on a line, facing +z.
static func hung(m: MeshKit, id: String) -> void:
	if id in TaughtModels.IDS:
		TaughtModels.hung(m, id)
		return
	var up := func(_u: float, v: float, _p: Vector3) -> Color: return wool(1.0 - v)
	m.stuff = "knit"
	match id:
		"knit_cowl":
			ClothesModels._sheet(m, 6, 8, func(u: float, v: float) -> Vector3: return Vector3((u - 0.5) * 0.44, 0.0 - 0.27 * v - 0.03 * sin(u * PI), 0.0), up)
			ClothesModels._sheet(m, 6, 8, func(u: float, v: float) -> Vector3: return Vector3((u - 0.5) * 0.43, -0.03 - 0.27 * v - 0.05 * sin(u * PI), -0.035), up)
		"knit_shawl", "knit_lace":
			var long := 0.72 if id == "knit_lace" else 0.56
			ClothesModels._sheet(m, 10, 10, func(u: float, v: float) -> Vector3: return Vector3((u - 0.5) * 0.66 * (1.0 - 0.86 * v), 0.0 - long * v - 0.05 * sin(u * PI), 0), up)
		"knit_poncho":
			ClothesModels._sheet(m, 10, 10, func(u: float, v: float) -> Vector3: return Vector3((u - 0.5) * (0.24 + 0.46 * v), 0.0 - 0.36 * v - 0.12 * (1.0 - absf(u - 0.5) * 2.0) * v, 0), up)
		_:
			ClothesModels._sheet(m, 8, 12, func(u: float, v: float) -> Vector3: return Vector3((u - 0.5) * (0.38 + 0.03 * v), -0.02 - 0.54 * v - 0.03 * sin(u * PI) * (1.0 - v), 0), up)
			for s: float in [-1.0, 1.0]:
				ClothesModels._sheet(m, 3, 5, func(u: float, v: float) -> Vector3: return Vector3(s * (0.17 + v * 0.10 + (u - 0.5) * 0.13), -0.04 - v * 0.36 + (u - 0.5) * -0.03 * s, -0.012),
					func(_u: float, v: float, _p: Vector3) -> Color: return wool(1.0 - (0.04 + v * 0.36) / 0.56))
			m.tube([Vector3(-0.10, -0.035, 0.012), Vector3(0, -0.07, 0.02), Vector3(0.10, -0.035, 0.012)], [0.040, 0.044, 0.040], wool(0.97), 7, 6)
	m.stuff = ""
	for s: float in [-1.0, 1.0]:
		m.box(Vector3(s * (0.13 if id in ["knit_cowl", "knit_poncho"] else 0.14), 0.01, 0), Vector3(0.03, 0.09, 0.05), Color("e2cfa4"))
