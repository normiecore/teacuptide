extends RefCounted
## Washing Cove: patched huts on green steps, washing strung over everything, and a way of white stones down to the
## jetty, with a painted pebble here and there. Nobody is ever seen putting the washing out.

const Kit := preload("res://look/models/cove_models.gd")
const HUTS := [[2, 5, 0.35, "efe3cb", "a2452f", "33687c"], [13, 6, -0.45, "8fb0b4", "a5512f", "cf962f"], [14, 2, -0.30, "e3b27a", "55707c", "a83f30"], [1, 1, 0.30, "cfd6cc", "9a7a3c", "a83f30"]]
## The way up from the jetty, as points on the ground.
const WAY := [Vector2(-0.45, 4.3), Vector2(-0.6, 3.2), Vector2(-0.9, 2.0), Vector2(-0.7, 0.9), Vector2(0.0, -0.1), Vector2(0.45, -1.2), Vector2(0.3, -2.4), Vector2(-0.3, -3.5), Vector2(-0.6, -4.7), Vector2(-0.2, -6.0), Vector2(0.0, -7.6)]
## Where an animal might like to be: the kind of seat, where its feet go, and the way it looks.
const SEATS := {"washing_cove": [["post", Vector3(6.3, 2.12, 5.95), 0.4], ["post", Vector3(-7.0, 2.02, 5.35), -0.4], ["pool", Vector3(-4.97, 0.16, 6.62), 0.0],
	["rock", Vector3(8.7, 0.42, 6.0), 0.3], ["ledge", Vector3(-5.9, 3.05, -1.2), 0.35], ["flowers", Vector3(-4.6, 1.5, -1.0), 0.35]]}
const SPIRAL := Vector2(1.05, 3.0)


static func dress(shore: Shore, n: Nature) -> void:
	for m: MeshKit in [n.kit, n.tall, n.small]:
		m.keep_shape = true  # Boards and tiles are crisp here, and there are many.
	var fine := Nature.new(shore, 5)  # Boards, tiles, flowers and nets: many small parts, whose shadows are thrown by what is inside.
	fine.tall.keep_shape = true
	for h: Array in HUTS:
		var at := shore.at(Vector2i(h[0], h[1]))
		Kit.inside(n.tall, at, h[2], Color(h[3]), Color(h[4]))
		if Vector2i(h[0], h[1]) == CupboardModels.HUT:
			CupboardModels.stairs(n.tall, CupboardModels.hut_xf(shore))
		n.stands(at)
		Kit.hut(fine.tall, at, h[2], Color(h[3]), Color(h[4]), Color(h[5]))
		var b := Basis(Vector3.UP, h[2])
		for p: Array in [[-0.12, 1.34, 0.95], [-1.12 if h[2] < -0.4 else 0.96, 1.28, 1.1]]:
			var q := at + b * Vector3(p[0], 0, p[1])
			q.y = shore.floor_at(q.x, q.z)
			Kit.pot(fine.tall, q, p[2], [Kit.CLAY, Kit.SEA, Kit.MUSTARD][n.rng.randi() % 3], Kit.RED if p[2] > 1.0 else Kit.PINK)
		if h[0] in [1, 14]:
			_net(fine.tall, at + b * Vector3(-1.36, 1.0, 0.0), b)
			shore.tells("net", at + b * Vector3(-1.40, 0.7, 0.0), 0.6)
		fine.stands(at)
		shore.shade(Transform3D(b, at), Vector2(1.75, 1.5), 0.75)
		await Cover.breath()
	var node: MeshInstance3D = fine.finish(shore._look)[Nature.SINKS]
	node.set_meta("no_shadow", true)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shore.add_child(node)
	_washing(shore, n)
	CupboardModels.basket(n.kit, shore.at(CupboardModels.BASKET))
	if not Shore.bare:
		_way(shore, n)
	_shore_line(shore, n)
	_green(shore, n)


## A net hung out to dry on a wall, with its floats.
static func _net(m: MeshKit, p: Vector3, b: Basis) -> void:
	var before := m.xf
	m.xf = before * Transform3D(b, p)
	var c := Color("7d6a4a")
	for i in 6:
		var z := -0.75 + 0.30 * i
		m.tube([Vector3(0, 0.62, z), Vector3(-0.05, 0.1, z + 0.12), Vector3(0, -0.45 - 0.12 * sin(i * 1.1), z + 0.05)], [0.012, 0.012, 0.012], c, 4, 4)
	for j in 4:
		var y := 0.62 - 0.30 * j
		m.tube([Vector3(0, y, -0.8), Vector3(-0.05, y - 0.13, 0.0), Vector3(0, y, 0.85)], [0.012, 0.012, 0.012], c, 4, 5)
	for i in 4:
		Kit.glass_float(m, Vector3(-0.10, 0.48 - 0.24 * (i % 3) , -0.55 + 0.38 * i), 0.10 + 0.015 * (i % 2), i)
	m.xf = before


static func _washing(shore: Shore, n: Nature) -> void:
	# The low line on the sand, which never moves aside. What hangs on it is in play/pastimes/washing.gd, and the socks in Cove.
	var a := shore.at(Vector2i(4, 8)) + Vector3(0, 1.8, 0)
	var b := shore.at(Vector2i(8, 8)) + Vector3(0, 2.0, 0)
	Kit.pole(n.kit, Vector3(a.x, a.y - 1.85, a.z), 1.92, Kit.BRICK)
	Kit.pole(n.kit, Vector3(b.x, b.y - 2.10, b.z), 2.18, Kit.SEA, true)
	Kit.rope(n.kit, a, b, 0.2)
	# From roof to roof, high enough to walk under. Each thing sinks by itself when it is in front of the player.
	var things := [["sheet", 0.95, 0.85, Kit.LINEN], ["shirt", 0.70, 0.75, Kit.SEA, Kit.LINEN], ["quilt", 1.05, 1.0, Kit.BRICK, Color("e8a08a")], ["trousers", 0.52, 0.85, Color("7d5a56")], ["stripes", 0.80, 0.95, Kit.LINEN, Kit.BRICK], ["shirt", 0.66, 0.70, Kit.MUSTARD, Kit.BRICK], ["sheet", 0.72, 0.62, Color("8fb0b4")]]
	_overhead(n, Vector3(-4.1, 4.15, -3.0), Vector3(4.1, 3.85, -2.15), 0.50, things)
	var flags := []
	for i in 17:
		flags.append(["flag", 0.46, 0.50, [Kit.BRICK, Kit.LINEN, Kit.SEA, Kit.MUSTARD][i % 4]])
	_overhead(n, Vector3(-5.1, 5.45, -6.9), Vector3(5.15, 5.05, -5.9), 0.75, flags)
	# Over the water on both sides of the jetty.
	for s: Array in [[Vector3(2.35, 0, 5.35), Vector3(6.3, 0, 5.95), [["sheet", 0.62, 0.62, Kit.LINEN], ["shirt", 0.56, 0.60, Kit.MUSTARD, Kit.SEA], ["stripes", 0.62, 0.72, Kit.BRICK, Kit.LINEN], ["sheet", 0.60, 0.50, Kit.SEA]]],
			[Vector3(-2.65, 0, 5.45), Vector3(-7.0, 0, 5.35), [["quilt", 0.80, 0.80, Kit.SEA, Kit.LINEN], ["trousers", 0.44, 0.70, Kit.BRICK], ["sheet", 0.75, 0.60, Kit.LINEN]]]]:
		Kit.pole(n.kit, s[0] + Vector3(0, -1.2, 0), 3.35, Kit.MUSTARD, true)
		Kit.pole(n.kit, s[1] + Vector3(0, -1.2, 0), 3.15, Kit.SEA)
		var from: Vector3 = s[0] + Vector3(0, 2.05, 0)
		var to: Vector3 = s[1] + Vector3(0, 1.85, 0)
		Kit.rope(n.kit, from, to, 0.16)
		var t := 0.07
		for each: Array in s[2]:
			Kit.hang(n.kit, from, to, 0.16, t, each)
			shore.tells("washing_overhead", from.lerp(to, t + each[1] * 0.5 / from.distance_to(to)) - Vector3(0, 0.75, 0), 0.6)
			t += (each[1] + 0.16) / from.distance_to(to)


static func _overhead(n: Nature, a: Vector3, b: Vector3, sag: float, things: Array) -> void:
	var long := a.distance_to(b)
	var room := long
	for each: Array in things:
		room -= each[1]
	var gap := room / (things.size() + 1)
	var x := gap
	var from := 0.0
	for each: Array in things:
		var to: float = 1.0 if each == things[-1] and x + each[1] + gap > long - 0.01 else (x + each[1] + gap * 0.5) / long
		Kit.hang(n.tall, a, b, sag, x / long, each)
		Kit.rope(n.tall, a, b, sag, from, to)
		n.stands(a.lerp(b, (x + each[1] * 0.5) / long))
		if each[0] != "flag":
			n._shore.tells("washing_overhead", a.lerp(b, (x + each[1] * 0.5) / long) - Vector3(0, sag + 0.7, 0), 0.6)
		from = to
		x += each[1] + gap


static func _way(shore: Shore, n: Nature) -> void:
	var white := Color("e6dfcf")
	for i in WAY.size() - 1:
		var from: Vector2 = WAY[i]
		var to: Vector2 = WAY[i + 1]
		var side := (to - from).normalized().orthogonal()
		var k := maxi(2, roundi(from.distance_to(to) / 0.42))
		for j in k:
			var mid := from.lerp(to, (j + 0.5) / k)
			for s: float in [-0.24, 0.24]:
				var q := mid + side * (s + n.rng.randf_range(-0.05, 0.05)) + (to - from).normalized() * (0.10 * signf(s))
				_lay(shore, n, q, n.rng.randf_range(0.17, 0.225), white)
			for s: float in [-0.56, 0.56]:  # Smaller ones keep the edges.
				for e in 2:
					var q := mid + side * (s + n.rng.randf_range(-0.09, 0.09)) + (to - from).normalized() * (0.2 * e - 0.1)
					_small(shore, n, q, n.rng.randf_range(0.045, 0.085))
	# The spiral in the sand.
	for i in 46:
		var a := 0.9 + i * 0.36 - 0.0026 * i * i
		var r := 0.12 + 0.0195 * i
		var q := SPIRAL + Vector2(cos(a), sin(a)) * r
		_small(shore, n, q, 0.050 + 0.0011 * i, i)
	var paints := [[Kit.LINEN, Kit.BRICK], [Kit.SEA, Kit.LINEN], [Kit.MUSTARD, Kit.SEA], [Kit.BRICK, Kit.LINEN], [Color("e8ded0"), Kit.SEA], [Color("7fa35a"), Kit.LINEN]]
	var spots := [SPIRAL, Vector2(-1.55, 3.45), Vector2(0.35, 3.75), Vector2(-1.75, 1.75), Vector2(0.18, 0.95), Vector2(-0.95, -0.35), Vector2(1.28, -1.5), Vector2(-0.55, -2.55), Vector2(0.62, -3.7), Vector2(-1.45, -4.95), Vector2(0.62, -5.9), Vector2(-1.72, 3.72)]
	for i in spots.size():
		var q: Vector2 = spots[i]
		var pair: Array = paints[i % paints.size()]
		n.lies("painted_pebble", Vector3(q.x, shore.floor_at(q.x, q.y) + 0.05, q.y))
		Kit.pebble(n.small, Vector3(q.x, shore.floor_at(q.x, q.y) + 0.01, q.y), 0.17 + 0.03 * float(i % 3 == 0), 1 + i % 5, pair[0], pair[1])


## A flat paving stone, if it lies wholly on one level.
static func _lay(shore: Shore, n: Nature, q: Vector2, r: float, c: Color) -> void:
	var y := shore.floor_at(q.x, q.y)
	for d: Vector2 in [Vector2(r, 0), Vector2(-r, 0), Vector2(0, r), Vector2(0, -r)]:
		if absf(shore.floor_at(q.x + d.x * 0.9, q.y + d.y * 0.9) - y) > 0.05:
			return
	n.small.xf = Transform3D(Basis(Vector3.UP, n.rng.randf() * TAU), Vector3(q.x, y + 0.012, q.y))
	n.small.glow = -1.75  # Worn dull, so that the painted ones shine.
	n.small.ball(Vector3.ZERO, Vector3(r, 0.040, r * n.rng.randf_range(0.78, 0.98)), n.small.vary(c, 0.05), 8, 3, 0.06)
	n.small.glow = 0.0
	n.small.xf = Transform3D()


static func _small(shore: Shore, n: Nature, q: Vector2, r: float, i := -1) -> void:
	var y := shore.floor_at(q.x, q.y)
	if y < 0.0:
		return
	var c: Color = [Color("f1ebdd"), Color("dcd6c8"), Color("c9cbc4"), Color("e9d9c2")][n.rng.randi() % 4]
	if i >= 0 and i % 6 == 5:
		c = [Kit.BRICK, Kit.SEA, Kit.MUSTARD][(i / 6) % 3]
	n.small.glow = -1.75
	Kit.pebble(n.small, Vector3(q.x, y, q.y), r, 0, n.small.vary(c, 0.03), c)
	n.small.glow = 0.0


## What stands where the sand meets the sea.
static func _shore_line(shore: Shore, n: Nature) -> void:
	for t: Array in [[4, 11, 0.62, "a"], [15, 11, 0.9, "b"], [1, 11, 0.75, "c"]]:
		var at := shore.at(Vector2i(t[0], t[1]))
		n.put("rock_mid_" + t[3], at, n.rng.randf() * TAU, t[2])
		shore.block(Vector2i(t[0], t[1]))
	n.put("rock_mid_a", Vector3(-7.6, -0.25, 5.6), 0.8, 1.3)
	n.put("rock_small_b", Vector3(-6.7, -0.15, 5.0), 2.0, 1.2)
	n.put("rock_mid_c", Vector3(8.7, -0.25, 6.0), 0.8, 1.2)
	_rock_pool(n, Vector3(-5.35, 0.16, 6.45))
	# Strings of glass floats along the jetty's sides.
	for x: float in [-1.02, 1.02]:
		var a := Vector3(x, 0.42, 4.7)
		var b := Vector3(x, 0.42, 7.75)
		Kit.rope(n.small, a, b, 0.22, 0.0, 1.0, 0.018)
		for i in 5:
			Kit.glass_float(n.small, Kit.along(a, b, 0.22, 0.12 + 0.19 * i) - Vector3(0, 0.12, 0), 0.11 + 0.02 * (i % 2), i)
			shore.tells("glass_float", Kit.along(a, b, 0.22, 0.12 + 0.19 * i) - Vector3(0, 0.12, 0), 0.0, 9.0)
	n.scatter(["shell_fan", "shell_spiral", "shell_cone"], 8, Rect2(-7, 3.4, 14, 1.4), func(p: Vector3) -> bool: return absf(p.x) > 1.8, Vector2(0.8, 1.2))


## A ring of stones that the tide leaves full. Its water stands at `p`.
static func _rock_pool(n: Nature, p: Vector3) -> void:
	n.kit.ball(p + Vector3(0, -0.75, 0), Vector3(1.05, 0.62, 0.95), Color("8f8672"), 12, 6, 0.04)
	n.kit.ball(p + Vector3(0, -0.20, 0), Vector3(0.82, 0.05, 0.74), func(_u: float, v: float, q: Vector3) -> Color:
		return Color("3f9d93").lerp(Color("12404a"), smoothstep(0.75, 0.2, Vector2(q.x - p.x, q.z - p.z).length() / 0.8)), 16, 6)
	for i in 9:
		var a := i * TAU / 9.0
		var s := 0.27 + 0.09 * sin(i * 2.3)
		n.kit.ball(p + Vector3(cos(a) * 0.95, -0.08 + 0.05 * sin(i * 1.7), sin(a) * 0.87), Vector3(s, s * 0.72, s * 0.9), n.kit.vary(Color("a89c86"), 0.05), 8, 5, 0.09)
	n.put("urchin", p + Vector3(0.62, -0.02, 0.38), 0.0, 0.9, Nature.SMALL)
	n.put("starfish", p + Vector3(-0.80, 0.16, -0.50), 1.0, 1.1, Nature.SMALL)


## Grass, daisies and geraniums, thick at the back and at the foot of the huts, thin towards the sand.
static func _green(shore: Shore, n: Nature) -> void:
	for p: Array in [["shrub_white", -7.4, -4.3, 1.1], ["shrub_pink", 7.4, -3.4, 1.0]]:
		var t := Shore.tile_under(p[1], p[2])
		if shore.is_blocked(Vector3(p[1], 0, p[2])) or not shore.inside(p[1], p[2]) or t.x in [0, 15] or t.y == 0:
			shore.block(t)
			n.put(p[0], Vector3(p[1], 0, p[2]), n.rng.randf() * TAU, p[3], Nature.SMALL)
	n.put("palm_lean", Vector3(9.4, 0, -4.2), 0.5, 1.35, Nature.SINKS)
	n.put("palm_tall", Vector3(-9.6, 0, -2.6), 2.2, 1.3, Nature.SINKS)
	if Shore.bare:
		return
	for i in 64:
		var x := n.rng.randf_range(-7.8, 7.8)
		var z := n.rng.randf_range(-7.8, 1.0)
		var near_wall := clampf((absf(x) - 1.6) / 4.0 - z * 0.06, 0.0, 1.0)
		var y := shore.floor_at(x, z)
		if n.rng.randf() > near_wall or y < 0.7 or _on_way(Vector2(x, z), 0.8):
			continue
		for k in 1 + n.rng.randi() % 3:  # In small families.
			var q := Vector3(x + 0.22 * k, 0, z + 0.12 * k * (k - 1))
			q.y = shore.floor_at(q.x, q.z)
			var high := 0.42 if shore.is_blocked(q) else 0.24
			n.small.tuft(q, 6, high * n.rng.randf_range(0.8, 1.1), Color("5f8f45"), Color("c6db86"), 0.036, 0.6)
			if n.rng.randf() < 0.35:
				n.small.daisy(q + Vector3(0.08, high * 0.8, 0.05), 0.085, Color("f8f3e4"), Color("f0b93a"), 6)
	for i in 14:  # Geraniums that got out of their pots.
		var h: Array = HUTS[i % 4]
		var a := n.rng.randf() * TAU
		var q := Vector3(h[0] - 7.5 + cos(a) * n.rng.randf_range(1.6, 2.4), 0, h[1] - 7.5 + sin(a) * n.rng.randf_range(1.5, 2.3))
		if shore.inside(q.x, q.z) and not _on_way(Vector2(q.x, q.z), 0.8):
			q.y = shore.floor_at(q.x, q.z)
			Kit.geranium(n.small, q, n.rng.randf_range(0.8, 1.05), [Kit.RED, Kit.PINK, Kit.RED][i % 3])


static func _on_way(q: Vector2, wide: float) -> bool:
	for i in WAY.size() - 1:
		if Geometry2D.get_closest_point_to_segment(q, WAY[i], WAY[i + 1]).distance_to(q) < wide:
			return true
	return false
