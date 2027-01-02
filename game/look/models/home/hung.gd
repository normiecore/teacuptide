extends RefCounted
## A garden in a jar, and a frame with three of the player's own pots hanging in it. See FurnitureModels for what the
## constants here mean, core/glass_garden.gd for the jar, core/layered.gd for the pots and core/under_glass.gd for what hangs.

const HEIGHT := {"glass_garden": 0.60, "hanging_garden": 2.44}
const MATTER := {"glass_garden": "stone", "hanging_garden": "wood"}
const UNDER := {"glass_garden": [0.31, 0.30, 0.82],
	"hanging_garden": [[-1.42, 0.45, 0.12, 0.12, 0.8], [-1.42, -0.45, 0.12, 0.12, 0.8], [1.42, 0.45, 0.12, 0.12, 0.8], [1.42, -0.45, 0.12, 0.12, 0.8], [-1.0, 0, 0.34, 0.34, 0.32], [0, 0, 0.34, 0.34, 0.32], [1.0, 0, 0.34, 0.34, 0.32]]}
const TOUCH := {"glass_garden": [Vector3(0, 0.28, 0)],
	"hanging_garden": [Vector3(-1, 2.0, 0), Vector3(0, 2.0, 0), Vector3(1, 2.0, 0), Vector3(-1.42, 1.2, 0.45), Vector3(1.42, 1.2, 0.45), Vector3(-1.42, 1.2, -0.45), Vector3(1.42, 1.2, -0.45)]}
const SOIL := {"hanging_garden": 2.20}

const WOOD := Color("9b7a58")
const PALE := Color("c3ab88")
const ROPE := Color("dcc391")
const EARTH := Color("4c3427")
const MOSS := Color("6f9c3c")
const STONE := Color("9a968c")
const PIECES := [Color("2f9fa0"), Color("e0a23c"), Color("7cc6a4"), Color("2a7fa6"), Color("d3e6b4"), Color("48b3b6"), Color("c9654a"), Color("8fd0c4")]  ## Of sea glass.
const LEAD := Color("e9efd9")
const SHINE := Color("f4fffb")


# --- What each one is made of ------------------------------------------------------------------------------------------


static func own_look(thing: Dictionary) -> String:
	if thing.get("id") == GlassGarden.ID:
		var look := GlassGarden.tidy(thing.look) if thing.get("look") is Dictionary else {}
		return "" if look.is_empty() else JSON.stringify(look)
	return Layered.own_look({"parts": Layered.parts(thing)}) if _pots(thing).size() == 3 else ""


static func own_mesh(id: String, own: String) -> ArrayMesh:
	var of: Variant = JSON.parse_string(own) if own != "" else null
	var m := MeshKit.new(11)
	if id == GlassGarden.ID:
		_jar(m, of if of is Dictionary else {})
		return Better.thinned(m.mesh())
	var pots := _pots(of) if of is Dictionary else []
	if pots.size() < 3:
		return ObjectModels.get_mesh(id)
	_frame(m)
	for i in 3:
		_ropes(m, i - 1.0, _outline_of(pots[i]))
		_earth(m, i - 1.0, _outline_of(pots[i]))
	var all := [m.mesh()]
	for i in 3:
		all.append(_hung_up(pots[i], i - 1.0))
	return Better.thinned(ClothesModels.joined(all) as ArrayMesh)


## Those of its three that are pots or bowls. Fewer than three mean that something is wrong with it, and it is drawn as in its picture.
static func _pots(thing: Dictionary) -> Array:
	return Layered.parts(thing).filter(func(p: Variant) -> bool: return p is Dictionary and p.get("id") in ["clay_pot", "clay_bowl"]).slice(0, 3)


# --- The hanging garden -------------------------------------------------------------------------------------------------

const END := 1.42  ## From the middle to the posts.
const SIDE := 0.45  ## And to either side, so that somebody can walk through between them.
const RAIL := Vector2(0.36, 2.32)  ## Where the two rails run: how far to the side, and how high.
const LOW := 1.85  ## The foot of every pot, clear of anybody's hat.
const TALL := 0.42  ## The most a pot is there, from foot to rim, and half as wide as it may be.
const WIDE := 0.31
const USUAL := [{"glaze": "", "bands": [[0.72, "white"]]}, {"glaze": "beach_glory", "bands": []}, {"glaze": "white", "bands": [[0.6, "banksia"]]}]


## Half as wide as a pot is at each height as it hangs there, from the foot up.
static func _outline_of(pot: Dictionary) -> PackedVector2Array:
	var rings: Array = Pottery.tidy(pot.get("look")).rings if pot.get("look") is Dictionary and pot.look.has("rings") else Pottery.form(Pottery.made_as(pot.get("id", "clay_pot")))
	var big := minf(PotteryModels.grows_of(pot.id), minf(TALL / Pottery.height(rings), WIDE / Pottery.widest(rings)))
	var out := PackedVector2Array()
	for p in Pottery.outline(rings, 14):
		out.append(p * big)
	return out


static func _look_of(pot: Dictionary) -> Dictionary:
	var look: Dictionary = (pot.look as Dictionary).duplicate() if pot.get("look") is Dictionary else {"glaze": "white"}
	if not look.has("rings"):
		look.rings = Pottery.form(Pottery.made_as(pot.id))
	return look


## The player's own, without what nobody sees: its inside under the earth.
static func _hung_up(pot: Dictionary, x: float) -> ArrayMesh:
	var line := _outline_of(pot)
	var look := _look_of(pot)
	var clay := PotteryModels.shell_of(pot.id, look)
	var arrays := Better.parts_of(clay)[0] as Array
	var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var big := line[-1].y / maxf(0.01, Pottery.height(Pottery.tidy(look).rings))
	var deep := (line[-1].y - 0.05) * PotteryModels.grows_of(pot.id) / big
	var tris: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var kept := PackedInt32Array()
	for t in range(0, tris.size(), 3):
		if not range(3).all(func(k: int) -> bool:
			var p := at[tris[t + k]]
			return p.y < deep and normals[tris[t + k]].dot(Vector3(p.x, 0, p.z)) < -0.0001):
			kept.append_array([tris[t], tris[t + 1], tris[t + 2]])
	arrays[Mesh.ARRAY_INDEX] = kept
	var light := lighter(arrays, 430)
	var points: PackedVector3Array = light[Mesh.ARRAY_VERTEX]
	var scale := big / PotteryModels.grows_of(pot.id)
	for i in points.size():
		points[i] = points[i] * scale + Vector3(x, LOW, 0)
	light[Mesh.ARRAY_VERTEX] = points
	return Better.build(light, {})


## The same with at most so many triangles, or as near to that as it goes.
static func lighter(arrays: Array, most: int) -> Array:
	var many := (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	if many <= most:
		return arrays
	var simpler: Dictionary = Better.thinned(Better.build(arrays, {})).get_meta("simpler", {})
	var sizes := simpler.keys()
	sizes.sort()
	for each: float in sizes:
		arrays[Mesh.ARRAY_INDEX] = simpler[each]
		if simpler[each].size() / 3 <= most:
			break
	return arrays


## Where the earth is in each, and how large a plant is in it.
static func rooms(thing: Dictionary) -> Array:
	if thing.get("id") != UnderGlass.HANGING:
		return []
	var pots := _pots(thing)
	if pots.size() < 3:
		pots = range(3).map(func(_i: int) -> Dictionary: return {"id": "clay_pot"})
	return pots.map(func(pot: Dictionary) -> Vector2:
		var line := _outline_of(pot)
		return Vector2(LOW + line[-1].y - 0.030, clampf((line[-1].x - 0.024) / 0.375, 0.4, 0.75)))


static func room(_thing: Dictionary) -> Vector2:
	return Vector2(SOIL.hanging_garden, 0.5)


static func _hanging_garden(m: MeshKit) -> void:
	_frame(m)
	for i in 3:
		var pot := {"id": "clay_pot", "look": (USUAL[i] as Dictionary).merged({"rings": Pottery.form("pot")})}
		var line := _outline_of(pot)
		m.part(4, "hang")
		m.stuff = "smooth"
		var top := line[-1]
		var shape := range(0, line.size(), 2).map(func(k: int) -> Array: return [LOW + line[k].y, line[k].x]) + [[LOW + top.y, top.x - 0.022], [LOW + top.y - 0.05, top.x - 0.026]]
		HomeKit.turned(m, Vector3(i - 1.0, 0, 0), [[LOW, 0.0]] + shape, func(_u: float, _v: float, p: Vector3) -> Color:
			var up := (p.y - LOW) / top.y
			var color := Pottery.CLAY if up < 0.10 or USUAL[i].glaze == "" else Pottery.colour(USUAL[i].glaze)
			for band: Array in USUAL[i].bands:
				if absf(up - band[0]) < 0.08:
					color = Pottery.colour(band[1])
			return color, 16)
		_ropes(m, i - 1.0, line)
		_earth(m, i - 1.0, line)


static func _earth(m: MeshKit, x: float, line: PackedVector2Array) -> void:
	m.part(6, "set")
	m.stuff = "soil"
	var r := minf(line[-1].x - 0.020, Pottery.wide_at(line, line[-1].y - 0.040) - 0.030)  # A bowl is narrower down there.
	m.surf(12, 2, func(u: float, v: float) -> Vector3: return Vector3(x + cos(u * TAU) * r * (1.0 - v), LOW + line[-1].y - 0.040 + 0.016 * v, sin(u * TAU) * r * (1.0 - v)), EARTH, true)
	m.stuff = ""


## Four ropes from the rails, down round the belly of the pot, into one knot under it.
static func _ropes(m: MeshKit, x: float, line: PackedVector2Array) -> void:
	m.part(5, "rope")
	m.stuff = "rope"
	var tall := line[-1].y
	var belly := 0
	for k in line.size():
		if line[k].x > line[belly].x:
			belly = k
	for i in 4:
		var a := (i + 0.5) * TAU / 4.0
		var way := Vector3(cos(a), 0, sin(a))
		var hook := Vector3(x + signf(way.x) * 0.17, RAIL.y, signf(way.z) * RAIL.x)
		var path := [hook + Vector3(0, 0.030, 0), hook.lerp(Vector3(x, LOW + tall, 0) + way * (line[-1].x + 0.012), 0.55) + Vector3(0, -0.012, 0)]
		for up: float in [1.0, 0.62, 0.28]:
			var y := maxf(up * tall, line[belly].y if up == 0.62 else 0.0)
			path.append(Vector3(x, LOW + y, 0) + way * (Pottery.wide_at(line, y) + 0.017))
		path.append(Vector3(x, LOW - 0.006, 0) + way * ((line[0].x + 0.006)))
		path.append(Vector3(x, LOW - 0.026, 0))
		m.tube(path, path.map(func(_p: Vector3) -> float: return 0.0125), m.vary(ROPE, 0.03), 3, 7)
		var round_it := range(6).map(func(k: int) -> Vector3: return hook + Vector3(0, sin(k * TAU / 5.0) * 0.052, cos(k * TAU / 5.0) * 0.052))  # Once round the rail.
		m.tube(round_it, round_it.map(func(_p: Vector3) -> float: return 0.0125), ROPE.darkened(0.08), 3, 4)
	m.ball(Vector3(x, LOW - 0.026, 0), Vector3(0.030, 0.024, 0.030), ROPE.darkened(0.10), 6, 4)
	m.stuff = ""


## Posts that came out of the sea, a yoke across each pair, two long rails, and a brace in each corner.
static func _frame(m: MeshKit) -> void:
	m.stuff = "wood"
	m.usual = "wood"
	var n := 0
	for end: float in [-1.0, 1.0]:
		m.part(1, "post")
		for side: float in [-1.0, 1.0]:
			n += 1
			var foot := Vector3(end * END, 0, side * SIDE)
			var bend := 0.018 * sin(n * 2.3)
			m.tube([foot - Vector3(0, 0.02, 0), foot + Vector3(end * 0.012, 0.62, bend), foot + Vector3(-end * 0.010, 1.45, -bend), Vector3(end * (END - 0.01), 2.24, side * (RAIL.x + 0.04)), Vector3(end * (END - 0.01), 2.41, side * (RAIL.x + 0.03))],
				[0.060, 0.050, 0.044, 0.041, 0.032], _grain(m.vary(PALE, 0.03), n), 6, 6)
		m.part(2, "lay")
		m.tube([Vector3(end * (END - 0.075), 2.235, -0.47), Vector3(end * (END - 0.080), 2.262, 0), Vector3(end * (END - 0.075), 2.240, 0.47)], [0.034, 0.042, 0.034], _grain(WOOD, n + 7), 6, 4)
	m.part(3, "lay")
	for side: float in [-1.0, 1.0]:
		n += 1
		var z := side * RAIL.x
		m.tube([Vector3(-1.475, RAIL.y + 0.012, z), Vector3(-0.6, RAIL.y - 0.012, z + 0.010 * side), Vector3(0.5, RAIL.y + 0.004, z - 0.008 * side), Vector3(1.475, RAIL.y + 0.016, z)], [0.036, 0.043, 0.041, 0.033], _grain(WOOD.lightened(0.05), n + 7), 6, 6)
		for end: float in [-1.0, 1.0]:
			m.tube([Vector3(end * (END - 0.01), 1.92, side * 0.43), Vector3(end * (END - 0.20), 2.10, side * 0.395), Vector3(end * (END - 0.33), RAIL.y - 0.02, z)], [0.026, 0.030, 0.026], _grain(PALE, n), 5, 3)
			m.part(3, "rope")
			m.stuff = "rope"  # Lashed where they cross, over one way and over the other.
			var at := Vector3(end * (END - 0.075), 2.29, z)
			for d: float in [-1.0, 1.0]:
				var ring := range(7).map(func(k: int) -> Vector3: return at + Vector3(cos(k * TAU / 6.0) * 0.060, sin(k * TAU / 6.0) * 0.092, d * cos(k * TAU / 6.0) * 0.062))
				m.tube(ring, ring.map(func(_p: Vector3) -> float: return 0.014), ROPE.darkened(0.05 if d > 0.0 else 0.16), 3, 5)
			m.stuff = "wood"
			m.ball(Vector3(end * (END + 0.035), 1.92, side * 0.435), Vector3(0.012, 0.017, 0.017), WOOD.darkened(0.22), 5, 3)  # The end of a peg.
	m.stuff = ""


## Bleached where the sun gets to it, darker in its cracks and at the foot.
static func _grain(color: Color, n: int) -> Callable:
	return func(u: float, v: float, p: Vector3) -> Color:
		var streak := sin(u * TAU * 2.0 + n) * sin(v * 9.0 + n * 1.7)
		return color.lerp(Color("e6d9bd"), 0.22 * maxf(0.0, streak)).darkened(0.14 * maxf(0.0, -streak) + 0.22 * smoothstep(0.22, 0.0, p.y))


# --- What hangs down over the rims -------------------------------------------------------------------------------------


const TRAILS := {"beach_glory": [Color("4f9a46"), Color("8a4fc4")], "blue_glory": [Color("4a9450"), Color("3f74d0")], "midnight_glory": [Color("3f7f4c"), Color("3a2f7a")], "moonflower": [Color("3f8a50"), Color("fdf8e6")],
	"blush_moonflower": [Color("4a8f52"), Color("f6c3c8")], "pigface": [Color("5aa066"), Color("e2509a")]}  ## Leaves and flowers.
static var _strands := {}


## How each of the three trails now: "beach_glory 2 1" for one in flower, or "".
static func _trailing(thing: Dictionary, sim: Sim) -> Array:
	return sim.own_cells(thing.id, Sim.tile_of(thing), int(thing.turn)).map(func(t: Vector2i) -> String:
		var plant := sim.plant_at(t)
		return "%s %d %d" % [plant.id, int(plant.stage), int(sim.has_gift(plant, sim.state.last_seen_utc))] if TRAILS.has(plant.get("id")) and int(plant.stage) > 0 else "")


static func state(thing: Dictionary, sim: Sim) -> String:
	return ",".join(_trailing(thing, sim)) if thing.id == UnderGlass.HANGING and thing.has("tile") else ""


static func dress(node: Node3D, thing: Dictionary, look: Look, sim: Sim) -> void:
	if thing.id != UnderGlass.HANGING or not thing.has("tile"):
		return
	var all := _trailing(thing, sim)
	var pots := _pots(thing)
	for i in 3:
		if all[i] != "":
			var line := _outline_of(pots[i] if pots.size() == 3 else {"id": "clay_pot"})
			look.put_mesh(strands(all[i], line), node, Vector3(i - 1.0, LOW, 0), false)


## A few long shoots out over the rim, longer once it has grown up.
static func strands(how: String, line: PackedVector2Array) -> ArrayMesh:
	var wide := 0.0
	for p in line:
		wide = maxf(wide, p.x)
	var key := "%s %.2f %.2f" % [how, wide, line[-1].y]
	if not _strands.has(key):
		var of := how.split(" ")
		var m := MeshKit.new(hash(of[0]) % 1000)
		m.keep_shape = true
		var colors: Array = TRAILS[of[0]]
		var grown := of[1] == "2"
		var fat := of[0] == "pigface"
		for i in 5 if grown else 3:
			var a := 0.35 + i * TAU / (5.0 if grown else 3.0) + 0.25 * sin(i * 3.0)
			var out := Vector3(cos(a), 0, sin(a))
			var side := Vector3(-out.z, 0, out.x)
			var long: float = ([0.42, 0.27, 0.36, 0.22, 0.31][i] if grown else 0.17) * (0.75 if fat else 1.0)
			var rim := Vector3(0, line[-1].y, 0)
			var path := [rim + out * (line[-1].x - 0.05) - Vector3(0, 0.02, 0), rim + out * (line[-1].x + 0.012) + Vector3(0, 0.026, 0), rim + out * (wide + 0.030) - Vector3(0, long * 0.35, 0), rim + out * (wide + 0.040) + side * 0.03 - Vector3(0, long * 0.72, 0), rim + out * (wide + 0.028) + side * 0.015 - Vector3(0, long, 0)]
			m.stuff = "leaf"
			m.tube(path, [0.008, 0.008, 0.0065, 0.0055, 0.003], (colors[0] as Color).darkened(0.12), 3, 7)
			var many := roundi(long / 0.055)
			for k in many:
				var t := (k + 0.8) / many * 3.0 + 1.0
				var j := mini(int(t), 3)
				var at: Vector3 = (path[j] as Vector3).lerp(path[j + 1], minf(t - j, 1.0))
				var leans := side * (1.0 if k % 2 == 0 else -1.0)
				var leaf := m.vary(colors[0], 0.05)
				if fat:  # Three-sided fingers.
					m.stick(at, at + (leans * 0.8 + out * 0.5 - Vector3(0, 0.5, 0)).normalized() * 0.050, 0.010, leaf, 4)
				else:
					_heart(m, at, (leans * 0.75 + out * 0.45 - Vector3(0, 0.55, 0)).normalized(), out + Vector3(0, 0.6, 0), 0.052 - 0.006 * (k % 3), leaf)
				if of[2] == "1" and k % 3 == i % 3:
					_open_flower(m, at + out * 0.022, (out + Vector3(0, 0.35, 0)).normalized(), 0.030, colors[1], fat)
		_strands[key] = m.mesh()
	return _strands[key]


## A leaf like a heart, folded a little along its middle. `way` is where it points and `face` where it looks.
static func _heart(m: MeshKit, at: Vector3, way: Vector3, face: Vector3, long: float, color: Color) -> void:
	m.stuff = "leaf"
	var side := way.cross(face).normalized()
	var up := side.cross(way).normalized()
	var tip := at + way * long
	for s: float in [-1.0, 1.0]:
		var low := at + side * s * long * 0.34 - way * long * 0.10 + up * long * 0.10
		var wide := at + side * s * long * 0.44 + way * long * 0.30 + up * long * 0.12
		m.quad(at, low, wide, tip, color if s > 0.0 else color.lightened(0.09), at - up)


## Round and open, with a pale throat, or many narrow petals.
static func _open_flower(m: MeshKit, at: Vector3, face: Vector3, r: float, color: Color, rays := false) -> void:
	m.stuff = "petal"
	var side := face.cross(Vector3.UP if absf(face.y) < 0.9 else Vector3.BACK).normalized()
	var up := side.cross(face)
	if rays:
		for i in 9:
			var a := i * TAU / 9.0
			var b := a + 0.24
			var c := a - 0.24
			var tip := at + (side * cos(a) + up * sin(a)) * r + face * r * 0.25
			m.quad(at, at + (side * cos(c) + up * sin(c)) * r * 0.7 + face * r * 0.18, tip, at + (side * cos(b) + up * sin(b)) * r * 0.7 + face * r * 0.18, color.lightened(0.10 * (i % 2)), at - face)
	else:
		m.surf(9, 2, func(u: float, v: float) -> Vector3: return at + (side * cos(u * TAU) + up * sin(u * TAU)) * r * (1.0 - v) * (1.0 - 0.10 * float(roundi(u * 9) % 2)) + face * r * 0.35 * (1.0 - v),
			func(_u: float, v: float, _p: Vector3) -> Color: return color.lerp(Color("fff3c8"), smoothstep(0.45, 1.0, v)), true, false)
	m.stuff = "smooth"
	m.ball(at + face * r * 0.10, r * 0.20, Color("f0b83c"), 5, 3)


# --- The glass garden --------------------------------------------------------------------------------------------------

const GROUND := 0.215  ## How high the earth is in the jar.
const GLASS := [[0.195, 0.222], [0.250, 0.240], [0.320, 0.240], [0.390, 0.216], [0.445, 0.166], [0.480, 0.112], [0.505, 0.092]]  ## Its outline over the earth: [how high, how wide].


static func _glass_garden(m: MeshKit) -> void:
	_jar(m, {"plant": "sea_daisy", "rich": true})


static func _on_glass(y: float, a: float, off := 0.0) -> Vector3:
	var r: float = GLASS[-1][1]
	for i in GLASS.size() - 1:
		if y <= GLASS[i + 1][0]:
			r = lerpf(GLASS[i][1], GLASS[i + 1][1], clampf((y - GLASS[i][0]) / (GLASS[i + 1][0] - GLASS[i][0]), 0.0, 1.0))
			break
	return Vector3(sin(a) * (r + off), y, cos(a) * (r + off))


static func _jar(m: MeshKit, of: Dictionary) -> void:
	m.keep_shape = true
	m.part(1, "set")
	m.stuff = "stone"
	m.ball(Vector3(0, 0.026, 0), Vector3(0.246, 0.040, 0.238), STONE, 16, 4, 0.03)
	m.part(2, "shape")
	_foot(m)
	m.part(3, "set")
	_ground(m, of.get("rich", false))
	if of.get("plant") is String:
		m.xf = Transform3D(Basis.from_scale(Vector3(1.25, 1.05, 1.25)), Vector3(0, GROUND + 0.012, 0))
		plant(m, of.plant)
		m.xf = Transform3D.IDENTITY
	m.part(4, "light")
	_dome(m)
	m.stuff = ""
	m.glow = 0.0


## The jar below the earth: bits of sea glass set side by side, no two of the same colour next to each other.
static func _foot(m: MeshKit) -> void:
	m.stuff = "smooth"
	HomeKit.turned(m, Vector3.ZERO, [[0.040, 0.150], [0.052, 0.176], [0.120, 0.212], [0.196, 0.221]], LEAD, 18)
	m.stuff = "eye"
	m.glow = 0.12
	for row in 2:
		var many := 9
		for i in many:
			var a := (i + 0.5 * row) * TAU / many
			var b := (i + 1 + 0.5 * row) * TAU / many
			var low := 0.058 if row == 0 else 0.127
			var high := 0.121 if row == 0 else 0.190
			var color: Color = PIECES[(i * 3 + row * 5) % 8 if i < 8 else 4]
			m.surf(3, 1, func(u: float, v: float) -> Vector3:
				var y := lerpf(low, high, v)
				var r := lerpf(0.181, 0.212, (y - 0.058) / 0.063) if y < 0.121 else lerpf(0.213, 0.2215, (y - 0.121) / 0.07)
				var w := lerpf(a + 0.035, b - 0.035, u)
				return Vector3(sin(w) * (r + 0.007), y, cos(w) * (r + 0.007)), func(u: float, v: float, _p: Vector3) -> Color: return color.darkened(0.16 * (1.0 - v)).lightened(0.16 * v * (1.0 - u)), false, true)
	m.glow = 0.0
	m.stuff = "smooth"
	var ring := range(17).map(func(k: int) -> Vector3: return _on_glass(0.198, PI + k * TAU / 16.0, 0.004))
	m.tube(ring, ring.map(func(_p: Vector3) -> float: return 0.0095), LEAD, 4, 16)


static func _ground(m: MeshKit, rich: bool) -> void:
	m.stuff = "soil"
	m.surf(16, 3, func(u: float, v: float) -> Vector3:
		var r := 0.219 * (1.0 - v)
		return Vector3(cos(u * TAU) * r, 0.200 + 0.026 * sin(v * PI * 0.5) + 0.004 * sin(u * TAU * 3.0) * v * (1.0 - v) * 4.0, sin(u * TAU) * r), EARTH, true)
	m.stuff = "moss"
	for i in 5 if rich else 2:
		var a := 1.0 + i * 2.4
		var r := 0.135 + 0.02 * (i % 2)
		m.ball(Vector3(sin(a) * r, 0.216, cos(a) * r), Vector3(0.050 - 0.005 * (i % 3), 0.024 - 0.003 * (i % 3), 0.042), m.vary(MOSS, 0.05), 6, 3, 0.06)
	m.stuff = "stone"
	m.ball(Vector3(0.105, 0.222, 0.098), Vector3(0.034, 0.022, 0.028), Color("c9c1ae"), 7, 4, 0.05)
	m.ball(Vector3(0.140, 0.218, 0.060), Vector3(0.018, 0.013, 0.017), Color("a9a292"), 6, 3, 0.05)
	if rich:  # Tiny flowers that nobody sowed.
		m.stuff = "petal"
		for i in 4:
			var a := 0.5 + i * 1.75
			var at := Vector3(sin(a) * 0.145, 0.240, cos(a) * 0.140)
			m.stick(at - Vector3(0, 0.018, 0), at, 0.0022, MOSS.darkened(0.1), 3)
			m.ball(at + Vector3(0, 0.004, 0), Vector3(0.011, 0.007, 0.011), [Color("fff6e0"), Color("f7b6c2")][i % 2], 6, 3)


## Things in the game are solid or not there. So the far side is a pale sky, and of the near side there is only what one sees of
## clear glass: its edges, the light that lies on it, and what holds it together.
static func _dome(m: MeshKit) -> void:
	m.stuff = "eye"
	m.surf(14, 6, func(u: float, v: float) -> Vector3: return _on_glass(lerpf(0.200, 0.503, v), lerpf(PI * 0.56, PI * 1.44, u)),
		func(u: float, v: float, _p: Vector3) -> Color: return Color("cfeee2").lerp(Color("5fb4c6"), smoothstep(0.05, 0.95, v)).lightened(0.10 * sin(u * PI)), false, false)
	m.stuff = "smooth"
	for a: float in [PI * 0.56, PI * 1.44, PI * 0.18, -PI * 0.18]:  # Where the panes meet.
		var near := absf(a) < 1.0
		var line := range(9).map(func(k: int) -> Vector3: return _on_glass(lerpf(0.200, 0.503, k / 8.0), a))
		m.tube(line, line.map(func(_p: Vector3) -> float: return 0.0052 if near else 0.0068), LEAD if not near else Color("bfe2d8"), 3, 6)
	var neck := range(17).map(func(k: int) -> Vector3: return _on_glass(0.503, PI + k * TAU / 16.0, 0.003))
	m.tube(neck, neck.map(func(_p: Vector3) -> float: return 0.0085), LEAD, 4, 11)
	m.glow = -3.0
	var on := func(x: float, y: float, high: float) -> Vector3: return _on_glass(y, x, high)
	m.glow = -3.0
	Relief.stroke(m, range(6).map(func(k: int) -> Vector2: return Vector2(-0.98 + 0.05 * sin(k / 5.0 * PI), lerpf(0.262, 0.418, k / 5.0))), [0.004, 0.012, 0.017, 0.017, 0.012, 0.004], 0.0012, SHINE, on)
	m.glow = 0.0
	m.stuff = "bark"  # The cork, and a bit of rope to lift it by.
	HomeKit.turned(m, Vector3.ZERO, [[0.478, 0.0], [0.480, 0.078], [0.508, 0.088], [0.514, 0.100], [0.546, 0.103], [0.560, 0.094], [0.563, 0.0]], Color("c29361"), 13)
	m.stuff = "rope"
	m.tube([Vector3(-0.032, 0.556, 0), Vector3(-0.026, 0.592, 0), Vector3(0.026, 0.592, 0), Vector3(0.032, 0.556, 0)], [0.009, 0.009, 0.009, 0.009], ROPE, 4, 5)


# --- What grows in it --------------------------------------------------------------------------------------------------


const GROWS := {
	"sea_daisy": ["daisy", Color("f4c22f"), Color("a8622a")], "fan_flower": ["daisy", Color("9a7be0"), Color("f2c94a")], "paper_daisy": ["daisy", Color("fff3d2"), Color("e3a32c")], "coral_daisy": ["daisy", Color("ee6a4c"), Color("f6cf6a")], "sky_daisy": ["daisy", Color("8cc4ee"), Color("f2c94a")],
	"lagoon_daisy": ["daisy", Color("4fc4b0"), Color("f7e3a0")], "pigface": ["pigface", Color("e2509a"), Color("f7d558")], "sea_spinach": ["spinach", Color("5f9e4a"), Color("a9cf6a")], "silver_grass": ["grass", Color("86a878"), Color("f1ead4")],
	"nest_fern": ["nest", Color("4fa544"), Color("a4d05a")], "tree_fern": ["fern", Color("3f8f46"), Color("8a5f3c")], "taro": ["taro", Color("3d9060"), Color("a8d49a")],
	"beach_glory": ["climber", Color("8a4fc4"), Color("4f9a46")], "blue_glory": ["climber", Color("3f74d0"), Color("4a9450")], "midnight_glory": ["climber", Color("3a2f7a"), Color("3f7f4c")], "moonflower": ["climber", Color("fdf8e6"), Color("3f8a50")],
	"blush_moonflower": ["climber", Color("f6c3c8"), Color("4a8f52")], "boronia": ["bells", Color("e36aa0"), Color("4f8a4a")], "white_boronia": ["bells", Color("fff6ee"), Color("4f8a4a")]}


## A small one of its kind, standing at 0 and no higher than 0.24.
static func plant(m: MeshKit, id: String) -> void:
	var of: Array = GROWS.get(id, GROWS.nest_fern)
	match of[0]:
		"daisy": _daisies(m, of[1], of[2])
		"pigface": _pigface(m, of[1], of[2])
		"spinach": _spinach(m, of[1], of[2])
		"grass": _silver(m, of[1], of[2])
		"nest": _nest(m, of[1], of[2])
		"fern": _fern(m, of[1], of[2])
		"taro": _taro(m, of[1], of[2])
		"climber": _climber(m, of[1], of[2])
		"bells": _bells(m, of[1], of[2])


## A leaf with a fold along its middle that bends over, `n` pieces long.
static func _leaf(m: MeshKit, from: Vector3, way: Vector3, long: float, wide: float, color: Color, tip: Color, droop := 0.4, n := 3) -> void:
	m.stuff = "leaf"
	var side := way.cross(Vector3.UP).normalized() if absf(way.normalized().y) < 0.98 else Vector3.RIGHT
	m.surf(2, n, func(u: float, v: float) -> Vector3:
		var k := (u - 0.5) * 2.0
		return from + way * long * v - Vector3(0, droop * long * v * v, 0) + side * k * wide * pow(sin(clampf(v * 0.88 + 0.10, 0.0, 1.0) * PI), 0.7) + Vector3(0, absf(k) * wide * 0.35, 0),
		func(_u: float, v: float, _p: Vector3) -> Color: return color.lerp(tip, v * v), false, false)


static func _daisies(m: MeshKit, petal: Color, middle: Color) -> void:
	for i in 7:
		var a := i * TAU / 7.0
		_leaf(m, Vector3.ZERO, Vector3(cos(a), 0.55, sin(a)).normalized(), 0.10 + 0.012 * (i % 3), 0.016, Color("4f8f45"), Color("8fbf58"), 0.35)
	for i in 4:
		var a := 0.6 + i * 1.75
		var top := Vector3(sin(a) * [0.055, 0.075, 0.03, 0.07][i], [0.180, 0.130, 0.200, 0.100][i], cos(a) * [0.055, 0.075, 0.03, 0.07][i])
		m.stuff = "leaf"
		m.tube([Vector3(0, 0.01, 0), top * Vector3(0.7, 0.6, 0.7), top], [0.004, 0.0035, 0.003], Color("5d9a4c"), 3, 3)
		var face := (top * Vector3(2.0, 0, 2.0) + Vector3(0, 0.42, 0.14)).normalized()
		var r := 0.036 if i != 3 else 0.028
		m.stuff = "petal"
		var side := face.cross(Vector3.BACK).normalized()
		var up := side.cross(face)
		for k in 8:
			var b := k * TAU / 8.0
			var out := side * cos(b) + up * sin(b)
			var across := face.cross(out)
			m.quad(top + face * 0.003, top + out * r * 0.62 + across * r * 0.27, top + out * r + face * 0.004, top + out * r * 0.62 - across * r * 0.27, petal.lightened(0.08 * (k % 2)), top - face)
		m.stuff = "smooth"
		m.ball(top + face * 0.004, Vector3(0.012, 0.010, 0.012), middle, 6, 4)


static func _pigface(m: MeshKit, petal: Color, middle: Color) -> void:
	for i in 11:
		var a := i * 2.4
		var r := 0.02 + 0.085 * sqrt(i / 13.0)
		var at := Vector3(cos(a) * r, 0.0, sin(a) * r)
		m.stuff = "leaf"
		var way := Vector3(cos(a) * 0.5, 1.0, sin(a) * 0.5).normalized()
		m.tube([at, at + way * 0.035, at + way * (0.062 + 0.012 * (i % 3))], [0.009, 0.011, 0.003], func(_u: float, v: float, _p: Vector3) -> Color: return Color("4f9a68").lerp(Color("d8705a"), 0.6 * smoothstep(0.6, 1.0, v)), 3, 2)
	for i in 3:
		var a := 0.3 + i * 2.1
		_open_flower(m, Vector3(sin(a) * 0.055, 0.088 + 0.012 * i, cos(a) * 0.055), Vector3(sin(a) * 0.4, 1.0, cos(a) * 0.4 + 0.2).normalized(), 0.043, petal, true)
	m.ball(Vector3(0, 0.03, 0), 0.01, middle, 4, 3)


static func _spinach(m: MeshKit, low: Color, tip: Color) -> void:
	for i in 14:
		var a := i * 2.4
		var up := i / 13.0
		_leaf(m, Vector3(cos(a), 0, sin(a)) * 0.012 + Vector3(0, 0.02 + 0.09 * up, 0), Vector3(cos(a), 0.45 + 0.9 * up, sin(a)).normalized(), 0.105 - 0.045 * up, 0.030 - 0.010 * up, m.vary(low, 0.05), tip, 0.30)
	m.stuff = "leaf"
	m.stick(Vector3.ZERO, Vector3(0, 0.12, 0), 0.007, low.darkened(0.15), 4)


static func _silver(m: MeshKit, low: Color, plume: Color) -> void:
	m.stuff = "grass"
	for i in 26:
		var a := i * 2.4
		var out := Vector3(cos(a), 0, sin(a))
		m.blade(out * 0.022 * float(i % 3), (Vector3.UP + out * (0.15 + 0.35 * float(i % 4) / 3.0)) * (0.13 + 0.022 * (i % 4)), 0.0055, low.darkened(0.12), low.lightened(0.28), 0.5, 0.0)
	for i in 4:
		var a := 0.4 + i * 1.6
		var top := Vector3(cos(a) * 0.042, 0.205 - 0.018 * i, sin(a) * 0.042)
		m.stuff = "grass"
		m.stick(Vector3.ZERO, top, 0.0028, low, 3)
		m.stuff = "smooth"
		m.tube([top - Vector3(0, 0.045, 0) * 0.9, top, top + Vector3(cos(a) * 0.012, 0.022, sin(a) * 0.012)], [0.003, 0.0105, 0.002], plume, 5, 4)


static func _nest(m: MeshKit, low: Color, tip: Color) -> void:
	for i in 11:
		var a := i * TAU / 11.0 * 3.0
		var inner := i > 6
		_leaf(m, Vector3(cos(a), 0, sin(a)) * 0.010, Vector3(cos(a), 1.7 if inner else 0.85, sin(a)).normalized(), 0.175 if inner else 0.155, 0.021, m.vary(low, 0.04), tip, 0.18 if inner else 0.55, 5)


## A trunk no longer than a thumb, with fronds of many small leaves.
static func _fern(m: MeshKit, green: Color, trunk: Color) -> void:
	m.stuff = "bark"
	m.tube([Vector3.ZERO, Vector3(0.004, 0.05, 0), Vector3(0, 0.092, 0)], [0.018, 0.013, 0.015], trunk, 7, 3)
	for i in 8:
		var a := i * TAU / 8.0 + 0.2
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-out.z, 0, out.x)
		var on := func(t: float) -> Vector3: return Vector3(0, 0.090, 0) + out * 0.150 * t + Vector3(0, 0.115 * t - 0.150 * t * t, 0)
		m.stuff = "leaf"
		for k in 6:
			var t := 0.18 + 0.82 * k / 6.0
			var at: Vector3 = on.call(t)
			var on_to: Vector3 = on.call(minf(1.0, t + 0.14))
			var wide := 0.036 * sin(PI * (0.25 + 0.68 * t))
			for s: float in [-1.0, 1.0]:
				m.quad(at, at + side * s * wide - Vector3(0, 0.006, 0), on_to + side * s * wide * 0.55 - Vector3(0, 0.005, 0), on_to, green.lightened(0.14 * t + (0.05 if s > 0.0 else 0.0)), at - Vector3(0, 1, 0))
	for i in 2:  # Two that haven't uncurled.
		var a := 0.9 + i * 2.6
		var at := Vector3(cos(a) * 0.012, 0.095, sin(a) * 0.012)
		m.tube([at, at + Vector3(0, 0.035, 0), at + Vector3(cos(a) * 0.012, 0.050, sin(a) * 0.012), at + Vector3(cos(a) * 0.020, 0.040, sin(a) * 0.020)], [0.004, 0.004, 0.005, 0.004], Color("a7c25a"), 4, 6)


static func _taro(m: MeshKit, green: Color, vein: Color) -> void:
	for i in 6:
		var a := 0.4 + i * 2.4
		var out := Vector3(cos(a), 0, sin(a))
		var top := out * (0.05 + 0.010 * (i % 3)) + Vector3(0, 0.085 + 0.022 * i, 0)
		m.stuff = "leaf"
		m.tube([Vector3.ZERO, top * Vector3(0.5, 0.7, 0.5), top], [0.006, 0.005, 0.0035], vein.lerp(green, 0.4), 4, 3)
		_heart(m, top, (out - Vector3(0, 0.45, 0)).normalized(), out * 0.6 + Vector3.UP, 0.088 - 0.006 * i, m.vary(green, 0.04))
		m.stick(top + Vector3(0, 0.002, 0), top + (out - Vector3(0, 0.45, 0)).normalized() * 0.055 + Vector3(0, 0.004, 0), 0.0022, vein, 3)


## Up a stick somebody put in for it, and round.
static func _climber(m: MeshKit, petal: Color, green: Color) -> void:
	m.stuff = "wood"
	m.stick(Vector3(0, -0.01, 0), Vector3(0.006, 0.215, 0.0), 0.0055, HomeKit.PALE_WOOD, 5)
	var on := func(t: float) -> Vector3: return Vector3(cos(t * TAU * 2.1) * 0.022, 0.005 + 0.200 * t, sin(t * TAU * 2.1) * 0.022)
	m.stuff = "leaf"
	var path := range(12).map(func(k: int) -> Vector3: return on.call(k / 11.0))
	m.tube(path, path.map(func(_p: Vector3) -> float: return 0.0034), green.darkened(0.10), 3, 14)
	for i in 13:
		var t := 0.04 + 0.92 * i / 12.0
		var at: Vector3 = on.call(t)
		var out := Vector3(cos(i * 2.2), 0, sin(i * 2.2))
		_heart(m, at, (out + Vector3(0, -0.25, 0)).normalized(), out * 0.4 + Vector3.UP, 0.062 - 0.022 * t, m.vary(green, 0.06))
	for i in 4:
		var out := Vector3(sin(0.5 + i * 1.7), 0, cos(0.5 + i * 1.7))
		_open_flower(m, on.call(0.30 + 0.22 * i) + out * 0.040, (out + Vector3(0, 0.45, 0)).normalized(), 0.033, petal)


static func _bells(m: MeshKit, petal: Color, green: Color) -> void:
	for i in 5:
		var a := 0.3 + i * TAU / 5.0
		var out := Vector3(cos(a), 0, sin(a))
		var top := out * (0.075 - 0.030 * (i % 2)) + Vector3(0, 0.155 + 0.030 * (i % 2), 0)
		m.stuff = "wood"
		m.tube([Vector3.ZERO, top * Vector3(0.4, 0.55, 0.4), top], [0.005, 0.004, 0.0025], Color("7d6a4a"), 3, 2)
		for k in 3:
			var at := Vector3.ZERO.lerp(top, 0.35 + 0.2 * k)
			var way := Vector3(cos(a + k * 2.2), 0.7, sin(a + k * 2.2)).normalized()
			_leaf(m, at, way, 0.036, 0.0055, green, green.lightened(0.20), 0.2, 1)
		for k in 2 + i % 2:
			var at := top * (1.0 - 0.17 * k) + Vector3(sin(a + k * 2.5), 0, cos(a + k * 2.5)) * 0.016
			m.stuff = "petal"
			m.tube([at, at - Vector3(0, 0.012, 0), at - Vector3(0, 0.022, 0)], [0.004, 0.0100, 0.0115], petal.lightened(0.08 * (k % 2)), 3, 1)


# --- What is only there for a moment -----------------------------------------------------------------------------------


static var _small := {}


static func _once(key: String, draw: Callable) -> ArrayMesh:
	if not _small.has(key):
		var m := MeshKit.new(4)
		m.keep_shape = true
		draw.call(m)
		_small[key] = m.mesh()
	return _small[key]


## Mist on the front of the glass, in small beads. The front is +z.
static func mist() -> ArrayMesh:
	return _once("mist", func(m: MeshKit) -> void:
		m.stuff = "eye"
		m.glow = -3.0
		for i in 34:
			var a := lerpf(-0.95, 0.95, fposmod(i * 0.618, 1.0))
			var y := lerpf(0.235, 0.455, fposmod(i * 0.382 + 0.13 * (i % 3), 1.0))
			m.ball(_on_glass(y, a, 0.002), Vector3(0.0040, 0.0044, 0.0040) * (0.7 + 0.35 * (i % 3)), Color("eafcff"), 5, 3))


static func drop() -> ArrayMesh:
	return _once("drop", func(m: MeshKit) -> void:
		m.stuff = "eye"
		m.glow = -3.0
		m.ball(Vector3.ZERO, Vector3(0.0085, 0.0105, 0.0070), Color("f4ffff"), 8, 6)
		m.tube([Vector3(0, 0.006, 0), Vector3(0, 0.024, 0)], [0.0062, 0.001], Color("d5f5fb"), 6, 2))


## Where the drop is, from 0 near the top to 1 where the earth begins.
static func way_down(k: float) -> Vector3:
	return _on_glass(lerpf(0.448, 0.216, k), 0.30 + 0.045 * sin(k * 9.0), 0.004)


## Somebody no larger than a thumbnail. It looks along +z.
static func somebody(who: String) -> ArrayMesh:
	return _once(who, func(m: MeshKit) -> void:
		var crab := who == "crab"
		var body := Color("e8774f") if crab else Color("2f8f6a")
		m.stuff = "smooth"
		m.ball(Vector3(0, 0.014, 0), Vector3(0.021, 0.013, 0.015) if crab else Vector3(0.014, 0.013, 0.020), body, 9, 6)
		if crab:
			m.ball(Vector3(0.004, 0.028, -0.008), Vector3(0.017, 0.017, 0.016), Color("f6e3bd"), 8, 6)
			m.ball(Vector3(0.007, 0.043, -0.011), 0.007, Color("c9785a"), 6, 4)
			for s: float in [-1.0, 1.0]:
				m.ball(Vector3(s * 0.024, 0.012, 0.012), Vector3(0.009, 0.007, 0.008), body.lightened(0.10), 6, 4)
		else:
			m.stick(Vector3(0, 0.0275, -0.012), Vector3(0, 0.0265, 0.008), 0.0012, Color("16382f"), 3)
			m.ball(Vector3(0, 0.013, 0.020), Vector3(0.009, 0.008, 0.007), Color("23463c"), 7, 4)
			for s: float in [-1.0, 1.0]:
				m.stick(Vector3(s * 0.004, 0.018, 0.024), Vector3(s * 0.013, 0.030, 0.034), 0.0012, Color("23463c"), 3)
		for s: float in [-1.0, 1.0]:
			if crab:
				m.stick(Vector3(s * 0.008, 0.020, 0.010), Vector3(s * 0.009, 0.033, 0.013), 0.0020, body, 4)
			m.ball(Vector3(s * 0.009, 0.036, 0.013) if crab else Vector3(s * 0.0065, 0.017, 0.0245), 0.0048 if crab else 0.0034, Color("20222c"), 6, 4)
			m.ball(Vector3(s * 0.009 + 0.0015, 0.0378, 0.0170) if crab else Vector3(s * 0.0065 + 0.001, 0.0185, 0.0272), 0.0015, Color("ffffff"), 4, 3))
