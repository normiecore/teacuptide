class_name WareModels
extends RefCounted
## A pot in one of the pottery traditions: its clay, a glaze that runs and gathers, and what is painted or cut on it.
## What each one is lives in data/wares.json. The patterns are pictures of a stuff (tools/kiln/stuffs/pots.py), so a pot costs no draw
## of its own. Pots without a ware are drawn as they always were, in look/models/pottery.gd.

const FLOOR := 0.036  ## Above the soft shadow under it, which lies on the ground and would show in the bottom of a bowl.
const LIT := -2.05  ## Shining, with the pattern at full strength.

const FINE := 64
const PLATE_FLOOR := 0.030
const PLATE_TIMES := 7.0  ## How often a pattern goes round one.


## What there is to say about how one is drawn: see the note in data/wares.json. A plain one takes its glaze's colour.
static func about(id: String, glaze := "") -> Dictionary:
	if id != Wares.PLAIN:
		return Wares.all()[id]
	var c := Pottery.colour(glaze)
	if glaze == "":  # Bare clay all the way down.
		return {"body": c.to_html(false), "thin": c.to_html(false), "coat": c.to_html(false), "deep": c.darkened(0.12).to_html(false), "stops": [0.0, 0.0], "stuff": "smooth"}
	return {"body": "b98a68", "thin": c.lightened(0.22).to_html(false), "coat": c.to_html(false), "deep": c.darkened(0.24).to_html(false), "stops": [0.09, 0.006], "stuff": "smooth"}


## `how` may say: grows, how much larger than on the wheel. sides. glaze, for a plain one. plate, to draw it as one,
## and flat, how much lower than its rings. open,
## from 0 (a closed lump) to 1. broken, for half of one. poured, how far down from the rim the glaze has run, from 0 to 1.
static func draw(rings: Array, id: String, how := {}) -> ArrayMesh:
	var ware := about(id, how.get("glaze", ""))
	var plate: bool = how.get("plate", false)
	var open: float = how.get("open", 1.0)
	var poured: float = how.get("poured", 1.0)
	var whole: bool = not how.get("broken", false)
	if plate:
		rings = rings.map(func(r: Array) -> Array: return [r[0] * how.get("flat", Pottery.FLAT), r[1]])
	var sides: int = how.get("sides", 32)
	var grows: float = how.get("grows", 1.0)
	var line := Pottery.outline(rings, 48)
	var tall := Pottery.height(rings)
	var wide := Pottery.widest(rings)
	var along := 0.0
	for i in line.size() - 1:
		along += line[i].distance_to(line[i + 1])
	var number := Stuffs.number(ware.get("stuff", "smooth"))
	var plain := Stuffs.number("smooth")
	var painted: Array = ware.get("stuffs", [])  # More than one colour: [low, high] for each picture round the pot, by turns.
	var times: float = 1.0 if ware.get("once", false) else maxf(ware.get("round", 2.0), roundf(TAU * wide * 0.92 / along)) if not plate else PLATE_TIMES
	if not painted.is_empty():  # Each picture ends where a side does, or two of them would share one and lie over each other.
		sides = int(ceilf(sides / times) * times)
	var body := Color(ware.body)
	var thin := Color(ware.thin)
	var coat := Color(ware.coat)
	var deep := Color(ware.deep)
	var bones := {"points": PackedVector3Array(), "normals": PackedVector3Array(), "colors": PackedColorArray(), "on": PackedVector2Array(), "stuff": PackedFloat32Array(), "extras": PackedVector2Array()}
	# The lines where one coat ends, each at its own height all the way round. Rows lie between them, so every edge is crisp.
	var stops := []
	for i in sides + 1:
		var a := float(i % sides) / sides * TAU
		stops.append(clampf(maxf(ware.stops[0], 1.0 - poured) + ware.stops[1] * (sin(a * 2.0 + 1.0) + 0.6 * sin(a * 5.0 + 2.0) + 0.4 * sin(a * 9.0)), 0.0, 0.99))
	var glazed: bool = ware.stops[0] > 0.0 or poured < 1.0
	# A second glaze comes down from the rim and runs into the first, further here than there.
	var second := about(how.over, how.get("over_glaze", "")) if how.has("over") else {}
	var meets := []
	for i in sides + 1:
		var a := float(i % sides) / sides * TAU
		meets.append(0.62 - 0.17 * pow(maxf(0.0, sin(a * 3.0 + 0.7)), 3.0) - 0.10 * pow(maxf(0.0, sin(a * 5.0 + 2.6)), 4.0) + 0.02 * sin(a * 2.0))
	var lip: float = how.get("lip", 0.0)  # How far the rim of a jug is drawn out, in metres.
	# How wide it is, and how it leans, at FINE places from the foot to the rim: looked up below for every corner, many
	# times a frame while a pot is being shaped.
	var wides := PackedFloat32Array()
	var leans := PackedFloat32Array()
	for k in FINE + 2:
		var y := minf(float(k) / FINE, 1.0) * tall
		var up := minf(y + 0.008, tall)
		var down := maxf(y - 0.008, 0.0)
		wides.append(Pottery.wide_at(line, y))
		leans.append((Pottery.wide_at(line, up) - Pottery.wide_at(line, down)) / (up - down))
	var ways := PackedVector2Array()
	var angles := PackedFloat32Array()
	for i in sides + 1:
		angles.append(float(i % sides) / sides * TAU)
		ways.append(Vector2.from_angle(angles[i]))
	var number_at := func(i: int, t: float) -> float:  # The corner that a triangle takes its picture from is its first.
		if painted.is_empty():
			return number
		var pair: Array = painted[int(floorf(float(i % sides) / sides * times + 0.001)) % painted.size()]
		return Stuffs.number(pair[int(t >= 0.5)])
	# Each coat from its lower edge to its upper: "" is bare clay.
	for which: String in (["", "first"] if glazed else ["first"]) + (["second"] if not second.is_empty() else []):
		var on_glaze := which != ""
		var top_coat := which == "second"
		var rows := 2 if not on_glaze else 8 if not second.is_empty() else 13
		if top_coat:
			coat = Color(second.coat)
			deep = Color(second.deep)
			thin = Color(second.thin)
		for k in rows + 1:
			var s := float(k) / rows
			for i in sides + 1:
				var low: float = stops[i] if on_glaze and glazed else 0.0
				var high: float = stops[i] if not on_glaze else meets[i] if not second.is_empty() and not top_coat else 1.0
				if top_coat:
					low = meets[i]
				var t := lerpf(minf(low, high), high, s)
				var a := angles[i]
				var way := ways[i]
				if not whole:
					a = _angle(i, sides, t, false)
					way = Vector2.from_angle(a)
				var fine := t * FINE
				var r := lerpf(wides[int(fine)], wides[int(fine) + 1], fine - int(fine))
				var shade := body
				if on_glaze:
					shade = coat.lerp(deep, 0.75 * pow(1.0 - s, 1.8))
					if top_coat:  # Where it has run into the first, they are neither the one nor the other.
						shade = shade.lerp(Color(ware.coat).lerp(deep, 0.4), 0.75 * exp(-(t - low) * tall / 0.020))
						r += 0.0022 + 0.0042 * exp(-(t - low) * tall / 0.014)
					elif glazed:  # On the very edge of it a glaze gathers in a roll.
						var roll := exp(-(t - low) * tall / 0.012)
						shade = shade.lerp(deep, 0.8 * roll)
						r += 0.0022 + 0.0030 * roll
					if t > 0.93:
						shade = shade.lerp(thin, smoothstep(0.93, 0.995, t))
				if t < 0.16:
					shade.a = lerpf(0.62, 1.0, smoothstep(0.0, 0.16, t))
				r += lip * _lip(a, t)
				bones.points.append(Vector3(way.x * r, t * tall, way.y * r) * grows)
				bones.normals.append(Vector3(way.x, -leans[int(fine)], way.y).normalized())
				bones.colors.append(shade)
				bones.on.append(Vector2(a / TAU * times if not whole else float(i) / sides * times, t))
				bones.stuff.append(float(Stuffs.number(second.get("stuff", "smooth"))) if top_coat else number_at.call(i, t) if on_glaze and not plate else float(plain))
				bones.stuff.append(0.0)
				bones.extras.append(Vector2(0, LIT))
	# Over the rim and down inside: [how wide, how high, which way it faces, how much light gets there, how far up the pattern].
	var rim: float = rings[-1][1]
	var wall := Pottery.WALL
	var floor_at := PLATE_FLOOR if plate else FLOOR
	var inner := []
	for k in 5:
		var a := k * PI / 4.0
		inner.append([rim - wall * 0.5 + cos(a) * wall * 0.5, tall + sin(a) * wall * 0.55, Vector2(cos(a), sin(a)), 1.0, -1.0])
	if plate:
		_well(inner, line, tall, rim, 0.02 if ware.get("empty", false) else -1.0)
	else:
		var goes_on: bool = ware.get("inside", false) and rim > wide * 0.9
		for k in range(0, 7):
			var y := lerpf(tall, floor_at, k / 6.0)
			inner.append([maxf(Pottery.wide_at(line, y) - wall, 0.02), y, Vector2(-0.95, 0.3 + 0.6 * k / 6.0), 1.0 - (0.45 if goes_on else 0.75) * sqrt(k / 6.0), y / tall if goes_on else -1.0])
		inner.append([0.0, floor_at - 0.002, Vector2(0, 1), 0.5 if goes_on else 0.22, -1.0])
	for k in inner.size():
		var row: Array = inner[k]
		var s := (k + 1.0) / inner.size()
		var at := Vector2(rim * (1.0 - s), tall + 0.030 * sin(minf(1.0, s * 1.1) * PI * 0.5)).lerp(Vector2(row[0], row[1]), open)
		var faces := Vector2(0.35 * (1.0 - s), 1.0).lerp(row[2], open).normalized()
		var shade := thin if k < 5 else thin.lerp(coat, minf(1.0, (k - 4) * 0.5)).lerp(deep, 0.0 if plate else 0.6 * smoothstep(5.0, 10.0, float(k)))
		if plate and k > 5:  # It has gathered where the side meets the floor.
			shade = shade.lerp(deep, 0.55 * exp(-absf(row[0] - inner[9][0]) / 0.020))
		shade.a = lerpf(1.0, row[3], open)
		for i in sides + 1:
			var a := _angle(i, sides, clampf(row[1] / tall, 0.0, 1.0), whole)
			var way := Vector2(cos(a), sin(a))
			var wide_here := at.x + lip * _lip(a, at.y / tall) * minf(1.0, at.x / maxf(rim, 0.01))
			bones.points.append(Vector3(way.x * wide_here, at.y, way.y * wide_here) * grows)
			bones.normals.append(Vector3(way.x * faces.x, faces.y, way.y * faces.x))
			bones.colors.append(shade)
			bones.on.append(Vector2(a / TAU * times if not whole else float(i) / sides * times, row[4] if row[4] >= 0.0 else row[1] / tall))
			bones.stuff.append_array([number_at.call(i, row[4]) if row[4] >= 0.0 else float(plain), 0.0])
			bones.extras.append(Vector2(0, LIT))
	return _whole(bones, sides)


## How much of a jug's lip there is, from 0 to 1, at an angle and a height.
static func _lip(angle: float, t: float) -> float:
	return exp(-pow(wrapf(angle, -PI, PI) / 0.30, 2.0)) * smoothstep(0.78, 1.0, t)


## Which way a corner lies. Of a broken one only half is left, with an edge that goes in and out.
static func _angle(i: int, sides: int, t: float, whole: bool) -> float:
	if whole:
		return float(i % sides) / sides * TAU
	return lerpf(_edge(0, t), _edge(1, t), float(i) / sides)


static func _edge(side: int, t: float) -> float:
	return [0.10, 3.20][side] + [0.20, -0.24][side] * (2.0 * absf(fposmod(t * [1.7, 2.3][side] + 0.3 * side, 1.0) * 2.0 - 1.0) - 1.0)


## Half a bowl of a kind, for lying about somewhere.
static func broken(kind: String, lies: Transform3D) -> ArrayMesh:
	var ware: String = Wares.kind(kind).wares[0].id
	var rings := Pottery.form("bowl", kind)
	var clay := draw(rings, ware, {"grows": Pottery.GROWS, "broken": true, "sides": 24})
	var a := clay.surface_get_arrays(0)
	var points: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var colors: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var on: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var extras: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
	var made: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]
	var tris: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	# The two breaks, where the bare clay shows between the outside and the inside.
	var line := Pottery.outline(rings, 48)
	var tall := Pottery.height(rings)
	for side in 2:
		var from := points.size()
		for k in 11:
			var y := lerpf(FLOOR * 0.4, tall, k / 10.0)
			var angle := _edge(side, y / tall)
			var way := Vector3(cos(angle), 0, sin(angle))
			var outer := Pottery.wide_at(line, y) + 0.002
			for r: float in [outer, maxf(outer - Pottery.WALL - 0.004, 0.02) if y > FLOOR else 0.0]:
				points.append((way * r + Vector3(0, y, 0)) * Pottery.GROWS)
				normals.append(Vector3(sin(angle), 0, -cos(angle)) * (1.0 - 2.0 * side))
				colors.append(Color(Wares.all()[ware].body).lightened(0.18))
				on.append(Vector2(r, y) * 3.0)
				extras.append(Vector2(0, LIT))
				made.append_array([float(Stuffs.number("rock")), 0.0])
		for k in 10:
			var c := from + k * 2
			for corner: int in ([0, 1, 2, 2, 1, 3] if side == 0 else [0, 2, 1, 2, 3, 1]):
				tris.append(c + corner)
	var painted: Array = Wares.all()[ware].get("stuffs", [])
	if not painted.is_empty():
		# The breaks go in and out, so its sides don't end where the pictures do. Here each triangle has corners of its own,
		# which all say the picture that its middle lies in.
		var numbers := painted.map(func(pair: Array) -> Array: return pair.map(func(stuff: String) -> float: return Stuffs.number(stuff)))
		var apart := [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedVector2Array(), PackedVector2Array(), PackedFloat32Array()]
		for k in tris.size():
			var c := tris[k]
			apart[0].append(points[c])
			apart[1].append(normals[c])
			apart[2].append(colors[c])
			apart[3].append(on[c])
			apart[4].append(extras[c])
			var first := k - k % 3
			var number: float = made[tris[first] * 2]
			var part := 0 if numbers.any(func(pair: Array) -> bool: return pair[0] == number) else 1
			if numbers.any(func(pair: Array) -> bool: return pair[part] == number):
				number = numbers[posmod(floori((on[tris[first]].x + on[tris[first + 1]].x + on[tris[first + 2]].x) / 3.0), numbers.size())][part]
			apart[5].append_array([number, 0.0])
		points = apart[0]
		normals = apart[1]
		colors = apart[2]
		on = apart[3]
		extras = apart[4]
		made = apart[5]
		tris = PackedInt32Array(range(points.size()))
	for i in points.size():
		points[i] = lies * points[i]
		normals[i] = (lies.basis * normals[i]).normalized()
	a[Mesh.ARRAY_TANGENT] = null  # Nothing here has any use for them.
	a[Mesh.ARRAY_VERTEX] = points
	a[Mesh.ARRAY_NORMAL] = normals
	a[Mesh.ARRAY_COLOR] = colors
	a[Mesh.ARRAY_TEX_UV] = on
	a[Mesh.ARRAY_TEX_UV2] = extras
	a[Mesh.ARRAY_CUSTOM0] = made
	a[Mesh.ARRAY_INDEX] = tris
	return Better.build(a, {})


## The inside of a plate: down the side, and flat to the middle. The pattern runs in from the rim and leaves the middle bare.
static func _well(inner: Array, line: PackedVector2Array, tall: float, rim: float, middle: float) -> void:
	var wall := Pottery.WALL
	var edge := rim - wall
	var flat := Pottery.wide_at(line, PLATE_FLOOR * 0.6) - wall
	var bare := rim * 0.30
	var up := func(r: float) -> float: return clampf((r - bare) / (edge - bare), 0.0, 1.0)
	for k in 5:
		var s := k / 4.0
		var r := lerpf(edge, flat, s)
		inner.append([r, lerpf(tall, PLATE_FLOOR, sin(s * PI * 0.5)), Vector2(-0.6 + 0.4 * s, 1.0).normalized(), 1.0 - 0.5 * s, up.call(r)])
	for k in range(1, 4):
		var r := lerpf(flat, bare, k / 3.0)
		inner.append([r, PLATE_FLOOR, Vector2(-0.2, 1.0).normalized(), 0.5, up.call(r)])
	inner.append([bare, PLATE_FLOOR, Vector2(-0.2, 1.0).normalized(), 0.5, middle])
	inner.append([0.0, PLATE_FLOOR, Vector2(0, 1), 0.5, middle])


static func _whole(bones: Dictionary, sides: int) -> ArrayMesh:
	var tris := PackedInt32Array()
	var count: int = bones.points.size() / (sides + 1)
	for j in count - 1:
		for i in sides:
			var a := j * (sides + 1) + i
			if bones.points[a].is_equal_approx(bones.points[a + sides + 1]) and bones.points[a + 1].is_equal_approx(bones.points[a + sides + 2]):
				continue
			tris.append_array([a, a + sides + 1, a + 1, a + 1, a + sides + 1, a + sides + 2])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = bones.points
	arrays[Mesh.ARRAY_NORMAL] = bones.normals
	arrays[Mesh.ARRAY_COLOR] = bones.colors
	arrays[Mesh.ARRAY_TEX_UV] = bones.on
	arrays[Mesh.ARRAY_TEX_UV2] = bones.extras
	arrays[Mesh.ARRAY_CUSTOM0] = bones.stuff
	arrays[Mesh.ARRAY_INDEX] = tris
	return Better.build(arrays, {})
