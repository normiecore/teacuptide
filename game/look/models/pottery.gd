class_name PotteryModels
extends RefCounted
## Pots made on the wheel, drawn from what is saved about them (core/pottery.gd). Not made with MeshKit: while a pot is
## being shaped it is drawn anew on every frame, so this has to be quick.

const ROWS := 18  ## From the foot to the rim.
const FOOT_LINE := 0.085  ## How far up the glaze stops, as it does on a real pot.
const BAND := 0.075  ## How tall a band is, as a part of the whole.
const WET := -2.55  ## (At exactly -2.5 the paint cannot decide, dot by dot.) Glazed and shining, without the dark specks other things have: on something this small they look like dirt.
const DRY := -2.75

const TEA := Color("b9793a")

static var _made := {}


## A finished pot as it stands in the garden, with the flower it holds, if any.
static func pot(look: Dictionary) -> ArrayMesh:
	var key := JSON.stringify(look)
	if not _made.has(key):
		var tidy := Pottery.tidy(look)
		var out: Mesh = shell_of("clay_pot", look)
		if look.get("flower") is String and FLOWERS.has(Crosses.like(look.flower)):
			var m := MeshKit.new(5)
			_stem(m, look.flower, (Pottery.height(tidy.rings) - 0.01) * Pottery.GROWS, (tidy.rings[-1][1] - Pottery.WALL) * Pottery.GROWS)
			out = ClothesModels.joined([out, m.mesh()])
		var stems := ArrangementModels.standing("clay_pot", look)
		if stems != null:
			out = ArrangementModels.together([out, stems])
		if _made.size() > 200:
			_made.clear()
		_made[key] = out
	return _made[key]


## The same for a thing as it is saved, whatever is written on it.
static func of(thing: Dictionary) -> ArrayMesh:
	if thing.id in Shelf.FINDS + Shelf.LATER:  # From the sea, or made, and not from the wheel.
	if thing.id in Shelf.FINDS + Boxes.OURS:  # From the sea, not from the wheel.
		return FurnitureModels.whole(thing.id, FurnitureModels.dye_of(thing))
	var look: Variant = thing.get("look")
	return made(thing.id, look if look is Dictionary else {})


## Whatever came off the wheel, by what it is.
static func made(id: String, look: Dictionary) -> ArrayMesh:
	if id == Bouquets.ID:
		return BouquetModels.mesh(look)
	if id in ["clay_pot", "clay_vase"]:
		return pot(look)
	var key := id + JSON.stringify(look)
	if not _made.has(key):
		var parts := [shell_of(id, look)] if id != "clay_tile" else [ClayParts.tile(Pottery.tidy(look))]
		var m := MeshKit.new(6)
		var line := Pottery.outline(Pottery.tidy(look).rings, 24)
		if id == "clay_nest":
			_bedding(m, line, not look.get("covered", false))
			parts.append(m.mesh())
		elif id == "clay_fountain":
			parts.append(ClayParts.fountain(Pottery.tidy(look), grows_of(id), false))
		elif look.get(Salt.KEY) is Dictionary and id == Salt.BOWL:
			_brine(m, line, int(look[Salt.KEY].get("s", Salt.WATER)))
			parts.append(m.mesh())
		elif look.get("full", false) and id == "clay_bowl":
			_water(m, line)
			parts.append(m.mesh())
		if look.has("stems") and id in Arranging.INTO:
			var stems := ArrangementModels.standing(id, look)
			parts += [stems] if stems != null else []
		elif look.get("full", false) and id == "clay_cup":
			_water(m, line, grows_of(id), TEA)
			parts.append(m.mesh())
		if _made.size() > 200:
			_made.clear()
		_made[key] = parts[0] if parts.size() == 1 else ArrangementModels.together(parts) if look.has("stems") else ClothesModels.joined(parts)
	return _made[key]


## A jar without its lid, for while somebody looks in.
static func opened(id: String, look: Dictionary) -> ArrayMesh:
	var tidy := Pottery.tidy(look)
	var shell := clay(tidy, {"grows": grows_of(id)})
	var more := ClayParts.on("", tidy, grows_of(id))
	return shell if more == null else ClothesModels.joined([shell, more])


static func lid(id: String, look: Dictionary) -> ArrayMesh:
	return ClayParts.lid(Pottery.tidy(look), grows_of(id))


## Where tea or water leaves a teapot or a jug, and the point it turns about when it is tipped, in the garden. The front of
## one is along x.
static func spout(id: String, look: Dictionary) -> Vector3:
	return ClayParts.spout(Pottery.made_as(id), Pottery.tidy(look), grows_of(id))


static func turning(id: String, look: Dictionary) -> Vector3:
	return ClayParts.turning(Pottery.made_as(id), Pottery.tidy(look), grows_of(id))


static var _falls := {}


## The water that moves in a fountain. Kept, because a home is drawn again whenever anything in it changes.
static func falling(look: Dictionary) -> ArrayMesh:
	var tidy := Pottery.tidy(look)
	var key := JSON.stringify(tidy.rings)
	if not _falls.has(key):
		_falls[key] = ClayParts.falling(tidy, grows_of("clay_fountain"))
	return _falls[key]


## Only the clay of it.
static func shell_of(id: String, look: Dictionary) -> ArrayMesh:
	var tidy := Pottery.tidy(look)
	var makes := Pottery.made_as(id)
	var grows := grows_of(id)
	var shell := clay(tidy, {"grows": grows, "plate": id == "clay_plate", "lip": ClayParts.LIP if makes == "jug" else 0.0, "lidded": makes in ["jar", "teapot"]})
	var more := ClayParts.on(makes, tidy, grows, Pottery.FLAT)
	return shell if more == null else ClothesModels.joined([shell, more])


## How much larger than on the wheel something stands in the garden.
static func grows_of(id: String) -> float:
	return {"clay_nest": Pottery.NEST_GROWS, "clay_cup": 0.80, "clay_teapot": 1.15, "clay_jug": 1.20, "clay_great_jar": 2.30, "clay_fountain": 2.60}.get(id, Pottery.GROWS)


## The clay as it is, finished or still on the wheel. `how` is as in draw() and WareModels.draw(). A plate nobody has
## glazed is drawn as bare clay by WareModels, which knows how to draw one.
static func clay(look: Dictionary, how := {}) -> ArrayMesh:
	if look.has("over"):
		how = how.merged({"over": look.over, "over_glaze": look.get("over_glaze", "")})
	if look.has("ware"):
		return WareModels.draw(look.rings, look.ware, how.merged({"glaze": look.glaze}))
	if how.get("plate", false) or look.has("over") or look.has("lines") or look.has("wax") or how.get("lip", 0.0) > 0.0:
		return WareModels.draw(look.rings, Wares.PLAIN, how.merged({"glaze": look.glaze}))
	return draw(look.rings, look.glaze, look.bands, {"sides": 22, "glow": DRY if look.glaze == "" and look.bands.is_empty() else WET}.merged(how, true))


## Half as wide and as high as one stands in the garden, for whatever is put on it or in it: x and y.
static func size_of(id: String, look: Dictionary) -> Vector2:
	var rings: Array = Pottery.tidy(look).rings
	return Vector2(Pottery.widest(rings), Pottery.height(rings) * (Pottery.FLAT if id == "clay_plate" else 1.0)) * grows_of(id)


## How high the floor of a plate is in the garden. It is flat over more than half its width.
static func well_of() -> float:
	return WareModels.PLATE_FLOOR * Pottery.GROWS


## How high the water stands in a bowl, or the grass in a nest, in the garden.
static func filled_to(id: String, look: Dictionary) -> float:
	var tall := Pottery.height(Pottery.tidy(look).rings)
	return tall * 0.60 * Pottery.NEST_GROWS if id == "clay_nest" else tall * 0.74 * Pottery.GROWS


static func _water(m: MeshKit, line: PackedVector2Array, grows := Pottery.GROWS, color := Color("6fb3c4"), part := 0.74) -> void:
	var y := line[-1].y * part
	var r := (Pottery.wide_at(line, y) - Pottery.WALL * 0.6) * grows
	m.surf(18, 3, func(u: float, v: float) -> Vector3: return Vector3(cos(u * TAU) * r * (1.0 - v), y * grows, sin(u * TAU) * r * (1.0 - v)),
		func(_u: float, v: float, _p: Vector3) -> Color: return color.lerp(color.lightened(0.38), v), true)


## Sea water in a bowl, then less of it with a white rim, then only salt. See core/salt.gd.
static func _brine(m: MeshKit, line: PackedVector2Array, stage: int) -> void:
	var grows := Pottery.GROWS
	var at := func(part: float) -> Vector2:  # How far out the wall is so far up, and how high that is.
		return Vector2(Pottery.wide_at(line, line[-1].y * part) - Pottery.WALL * 0.6, line[-1].y * part) * grows
	if stage < Salt.DRY:
		_water(m, line, grows, Color("2f8f9d") if stage == Salt.WATER else Color("8fc7c6"), 0.74 if stage == Salt.WATER else 0.50)
	if stage == Salt.WATER:
		return
	var white := Color("fffaf0")
	var low: Vector2 = at.call(0.46 if stage == Salt.RIM else 0.30)
	var high: Vector2 = at.call(0.76)
	m.stuff = "sand"
	m.surf(26, 3, func(u: float, v: float) -> Vector3:  # Left on the wall where the water was, thickest at its foot.
		var up := lerpf(low.y, high.y + 0.014 * sin(u * TAU * 5.0) + 0.009 * sin(u * TAU * 11.0 + 1.0), v)
		var out := lerpf(low.x, high.x, v) - 0.016 * (1.0 - v) - 0.004
		return Vector3(cos(u * TAU) * out, up, sin(u * TAU) * out),
		func(u: float, v: float, _p: Vector3) -> Color: return white.darkened(0.07 * float(roundi(u * 26.0) % 3 == 0) + 0.05 * v), true)
	if stage == Salt.RIM:
		return
	m.surf(20, 5, func(u: float, v: float) -> Vector3:  # A drift of it, higher to one side.
		var out := low.x * (1.0 - v)
		return Vector3(cos(u * TAU) * out, low.y + (0.050 + 0.018 * sin(u * TAU + 0.8)) * sin(v * PI * 0.5) + 0.006 * sin(u * 31.0 + v * 9.0), sin(u * TAU) * out),
		func(u: float, v: float, _p: Vector3) -> Color: return white.darkened(0.09 * (1.0 - v) + 0.05 * float((roundi(u * 20.0) + roundi(v * 5.0)) % 2)), true)
	for i in 11:  # Larger grains, square as they grow.
		var a := i * 2.4
		var r := low.x * 0.80 * sqrt((i + 0.5) / 11.0)
		var big := 0.020 + 0.006 * (i % 3)
		m.box(Vector3(cos(a) * r, low.y + 0.060 - 0.034 * r / low.x + 0.006 * (i % 2), sin(a) * r), Vector3.ONE * big, [white, Color("e8f0ee"), Color("ffffff")][i % 3], Vector3(0.5 * i, 0.9 * i, 0.3 * i), 0.002)
	m.stuff = ""


## Long grass, turned round and round by somebody, with the ends sticking out over the rim, unless a blanket lies on it.
static func _bedding(m: MeshKit, line: PackedVector2Array, ends := true) -> void:
	var grows := Pottery.NEST_GROWS
	var y := line[-1].y * 0.60
	var r := (Pottery.wide_at(line, y) - Pottery.WALL) * grows
	y *= grows
	var straw := Color("d8bd72")
	m.surf(16, 5, func(u: float, v: float) -> Vector3: return Vector3(cos(u * TAU) * r * (1.0 - v), y - 0.05 * sin(v * PI * 0.5) , sin(u * TAU) * r * (1.0 - v)),
		func(u: float, v: float, _p: Vector3) -> Color: return straw.darkened(0.14 + 0.12 * v + 0.05 * sin(u * 60.0)), true)
	for i in 5:
		var out := r * (0.94 - 0.13 * (i % 3))
		var path := []
		for k in 13:
			var a := k * TAU / 12.0 + i * 1.3
			path.append(Vector3(cos(a) * out * (1.0 + 0.04 * sin(a * 3.0 + i)), y + 0.018 + 0.022 * (i % 2) + 0.012 * sin(a * 2.0 + i * 2.0), sin(a) * out))
		m.tube(path, path.map(func(_p: Vector3) -> float: return 0.024), m.vary(straw.darkened(0.05 * (i % 3)), 0.05), 5, 14)
	var rim := (line[-1].x - Pottery.WALL * 0.5) * grows
	for i in 11 if ends else 0:
		var a := i * TAU / 11.0 + 0.4 * sin(i * 5.0)
		var way := Vector3(cos(a), 0, sin(a))
		m.blade(way * r * 0.75 + Vector3(0, y, 0), way * (rim - r * 0.45) + Vector3(0, line[-1].y * grows - y + 0.05 + 0.02 * (i % 3), 0), 0.030, straw, Color("efdca0"), 0.4, 0.0)


## `how` may say: grows, how much larger than on the wheel. sides. glow, see MeshKit. open, from 0 (a closed lump) to 1.
## before and poured: the glaze it had, and how far down from the rim the new one has run, from 0 to 1.
static func draw(rings: Array, glaze: String, bands: Array, how := {}) -> ArrayMesh:
	var sides: int = how.get("sides", 30)
	var grows: float = how.get("grows", 1.0)
	var open: float = how.get("open", 1.0)
	var line := Pottery.outline(rings, 48)
	var tall := Pottery.height(rings)
	# Colours from the foot up: [from how far up, colour].
	var coats := [[0.0, Pottery.CLAY]]
	var poured: float = how.get("poured", 1.0)
	if poured < 1.0:
		if how.get("before", "") != "" and 1.0 - poured > FOOT_LINE:
			coats.append([FOOT_LINE, Pottery.colour(how.before)])
		coats.append([maxf(FOOT_LINE, 1.0 - poured), Pottery.colour(glaze)])
	elif glaze != "":
		coats.append([FOOT_LINE, Pottery.colour(glaze)])
	for band: Array in bands:
		coats = _over(coats, band[0] - BAND * 0.5, band[0] + BAND * 0.5, Pottery.colour(band[1]))
	# Every row: [how far up, colour, how much its edge wanders]. Two rows at each change of colour keep it crisp.
	var rows := []
	for k in ROWS + 1:
		var t := float(k) / ROWS
		if coats.slice(1).all(func(c: Array) -> bool: return absf(c[0] - t) > 0.022) or k in [0, ROWS]:
			rows.append([t, _coat(coats, t), 0.0])
	for i in range(1, coats.size()):
		rows.append([coats[i][0] - 0.001, coats[i - 1][1], 1.0])
		rows.append([coats[i][0] + 0.001, coats[i][1], 1.0])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var extras := PackedVector2Array()
	var glow := Vector2(0, how.get("glow", WET))
	var around := PackedVector2Array()
	for i in sides + 1:
		around.append(Vector2(cos(i * TAU / sides), sin(i * TAU / sides)))
	for row: Array in rows:
		var t: float = row[0]
		var shade: Color = row[1]
		var on_clay := shade == Pottery.CLAY
		# The turning leaves faint rings in bare clay. Glaze is thin on the rim and gathers lower down.
		shade = shade.darkened(0.05 + 0.05 * sin(t * 61.0)) if on_clay else shade.darkened(0.10 * pow(1.0 - t, 2.0)).lightened(0.10 * smoothstep(0.90, 1.0, t))
		shade.a = lerpf(0.62, 1.0, smoothstep(0.0, 0.16, t))
		var r := Pottery.wide_at(line, t * tall)
		var slope := (Pottery.wide_at(line, minf(t * tall + 0.008, tall)) - Pottery.wide_at(line, maxf(t * tall - 0.008, 0.0))) / (minf(t * tall + 0.008, tall) - maxf(t * tall - 0.008, 0.0))
		for i in sides + 1:
			var y := t * tall
			var wide := r
			if row[2] > 0.0:  # A brush held by hand against a turning pot.
				y += 0.0032 * sin(i * TAU / sides * 2.0 + t * 9.0) + 0.0016 * sin(i * TAU / sides * 5.0 + t * 20.0)
				wide = r + slope * (y - t * tall)
			points.append(Vector3(around[i].x * wide, y, around[i].y * wide) * grows)
			normals.append(Vector3(around[i].x, -slope, around[i].y).normalized())
			colors.append(shade)
			extras.append(glow)
	# Over the rim and down inside. A lump that isn't opened yet has a round top there.
	var rim: float = rings[-1][1]
	var wall := Pottery.WALL
	var top: Color = _coat(coats, 1.0)
	var inner := []
	for k in 4:
		var a := (k + 1) * PI / 4.0
		inner.append([rim - wall * 0.5 + cos(a) * wall * 0.5, tall + sin(a) * wall * 0.55, Vector2(cos(a), sin(a)), 1.0])
	for k in range(1, 7) if not how.get("lidded", false) else [1]:  # Nobody sees down inside under a lid.
		var y := lerpf(tall, 0.022, k / 6.0)
		inner.append([maxf(Pottery.wide_at(line, y) - wall, 0.02), y, Vector2(-0.95, 0.3), 1.0 - 0.75 * sqrt(k / 6.0)])
	inner.append([0.0, 0.020, Vector2(0, 1), 0.22])
	for k in inner.size():
		var s := (k + 1.0) / inner.size()
		var shut := Vector2(rim * (1.0 - s), tall + 0.030 * sin(minf(1.0, s * 1.1) * PI * 0.5))
		var at := shut.lerp(Vector2(inner[k][0], inner[k][1]), open)
		var way := Vector2(0.35 * (1.0 - s), 1.0).lerp(inner[k][2], open).normalized()
		var shade := top.darkened(0.12 * open * float(k >= 4))
		shade.a = lerpf(1.0, inner[k][3], open)
		for i in sides + 1:
			points.append(Vector3(around[i].x * at.x, at.y, around[i].y * at.x) * grows)
			normals.append(Vector3(around[i].x * way.x, way.y, around[i].y * way.x))
			colors.append(shade)
			extras.append(glow)
	var tris := PackedInt32Array()
	var count := points.size() / (sides + 1)
	tris.resize((count - 1) * sides * 6)
	var n := 0
	for j in count - 1:
		for i in sides:
			var a := j * (sides + 1) + i
			for corner: int in [a, a + sides + 1, a + 1, a + 1, a + sides + 1, a + sides + 2]:
				tris[n] = corner
				n += 1
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV2] = extras
	arrays[Mesh.ARRAY_INDEX] = tris
	# The rings left by the fingers, on clay and under glaze alike. They go round with the pot.
	var on := PackedVector2Array()
	var made := PackedFloat32Array()
	on.resize(points.size())
	made.resize(points.size() * 2)
	var stuff := Stuffs.number("thrown")
	var tile := float(Stuffs.at(stuff).tile)
	var about_wide := 0.5  # The same all the way up, or the rings would lean.
	for k in points.size():
		on[k] = Vector2(float(k % (sides + 1)) / sides * roundf(about_wide * TAU * 0.5 / tile), points[k].y / grows / tile)
		made[k * 2] = stuff
	arrays[Mesh.ARRAY_TEX_UV] = on
	arrays[Mesh.ARRAY_CUSTOM0] = made
	return Better.build(arrays, {})


static func _coat(coats: Array, t: float) -> Color:
	var out: Color = coats[0][1]
	for c: Array in coats:
		if c[0] <= t:
			out = c[1]
	return out


## The coats with one more painted over them between two heights.
static func _over(coats: Array, low: float, high: float, color: Color) -> Array:
	var after := _coat(coats, high)
	return coats.filter(func(c: Array) -> bool: return c[0] < low) + [[low, color], [high, after]] + coats.filter(func(c: Array) -> bool: return c[0] > high)


# --- One flower -------------------------------------------------------------------------------------------------------

## What stands well in a vase, and how it is drawn.
const FLOWERS := {"pigface": "daisy", "sea_daisy": "daisy", "paper_daisy": "daisy", "beach_glory": "trumpet", "moonflower": "trumpet", "ginger": "torch",
	"banksia": "torch", "coast_rosemary": "sprig", "lilly_pilly": "sprig", "silver_grass": "plume", "grass_tree": "plume"}


static func _stem(m: MeshKit, id: String, rim: float, wide: float) -> void:
	var color := Color(Wardrobe.dyes()[id])
	var green := Color("5f8a45")
	var kind: String = FLOWERS[Crosses.like(id)]
	var up := 0.40 if kind in ["plume", "torch"] else 0.33
	var lean := minf(wide * 0.9, 0.10)
	var top := Vector3(lean + 0.05, rim + up, 0.03)
	m.tube([Vector3(-lean * 0.5, rim * 0.45, 0), Vector3(lean * 0.6, rim, 0.0), Vector3(lean + 0.02, rim + up * 0.5, 0.01), top], [0.011, 0.012, 0.011, 0.010], green, 6, 8)
	for i in 2:  # Leaves that lean on the rim.
		var s := 1.0 - i * 2.0
		m.blade(Vector3(lean * 0.7 * s, rim - 0.02, 0.02), Vector3(0.13 * s, 0.17 - 0.04 * i, 0.05), 0.045, green, Color("a9c46a"), 0.35, 0.0)
	match kind:
		"daisy":
			var face := Basis.from_euler(Vector3(0.75, 0.25, -0.1))
			m.xf = Transform3D(face, top)
			for row in 2:
				for i in 11:
					var a := (i + 0.5 * row) * TAU / 11.0
					var out := Vector3(cos(a), 0, sin(a))
					m.ball(out * (0.078 - 0.018 * row) + Vector3(0, 0.012 + 0.012 * row, 0), Vector3(0.030, 0.010, 0.030) + out.abs() * 0.024, m.vary(color.lightened(0.10 * row), 0.03), 7, 4)
			m.ball(Vector3(0, 0.024, 0), Vector3(0.040, 0.024, 0.040), Color("e9b44c") if id != "sea_daisy" else Color("b9722f"), 10, 6)
			m.xf = Transform3D.IDENTITY
		"trumpet":
			m.xf = Transform3D(Basis.from_euler(Vector3(0.70, 0.3, -0.15)), top - Vector3(0, 0.02, 0))
			m.surf(20, 7, func(u: float, v: float) -> Vector3:
				var r := 0.014 + 0.115 * pow(v, 2.2) * (1.0 + 0.06 * cos(u * TAU * 5.0))
				return Vector3(cos(u * TAU) * r, 0.10 * sin(v * PI * 0.62), sin(u * TAU) * r), func(_u: float, v: float, _p: Vector3) -> Color:
					return Color("fbf3d8").lerp(color, smoothstep(0.25, 0.6, v)), true)
			m.ball(Vector3(0, 0.05, 0), 0.018, Color("f0d27a"), 7, 5)
			m.xf = Transform3D.IDENTITY
		"torch":
			for row in 6:
				for i in 7:
					var a := (i + 0.5 * (row % 2)) * TAU / 7.0
					var r := 0.052 * sin((row + 1.4) / 7.2 * PI) + 0.008
					m.ball(top + Vector3(cos(a) * r, row * 0.030 - 0.03, sin(a) * r), Vector3(0.024, 0.027, 0.024), m.vary(color.lightened(0.06 * row - 0.06), 0.03), 6, 4)
			m.ball(top + Vector3(0, 0.150, 0), Vector3(0.020, 0.030, 0.020), color.lightened(0.3), 6, 4)
		"sprig":
			for i in 11:
				var a := i * 2.4
				var y := -0.16 + i * 0.022
				var out := Vector3(cos(a), 0.45, sin(a)) * (0.075 - i * 0.003)
				if i % 2:
					m.blade(top + Vector3(-0.03 * (0.1 - y), y, 0), out * 1.2, 0.024, green, Color("9fbd6a"), 0.1, 0.0)
				m.ball(top + Vector3(-0.03 * (0.1 - y), y, 0) + out * 0.8, 0.021, m.vary(color, 0.04), 7, 5)
		"plume":
			for i in 24:
				var a := i * 2.4
				var y := -0.12 + i * 0.013
				m.ball(top + Vector3(cos(a) * 0.020, y, sin(a) * 0.020), Vector3(0.018, 0.028, 0.018) * (1.0 - 0.45 * i / 24.0), m.vary(color.lightened(0.08), 0.05), 5, 4)
