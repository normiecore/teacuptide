extends RefCounted
## Long Sand: a wide, warm beach, open to the sea. Palms lean out at both ends, rock pools lie at the waterline, and the
## last tide has left a long wandering line of weed, shells and coral across the sand.

## Left free for what others put here: a smooth wet patch to draw in, and flat stones for skimming.
const FREE := [Rect2i(3, 12, 3, 2), Rect2i(12, 14, 1, 1), Rect2i(6, 13, 3, 3), Rect2i(8, 12, 2, 2)]

## Where the foot of a thing is said to be when it must never sink out of the way.
const NEVER := Vector3(0, 0, -900)
## Good spots for animals: what it is, where their feet go (for a pool, the middle of the water), and which way they face.
const SEATS := {"long_sand": [["pool", Vector3(6.45, 0.29, 7.35), 0.0], ["pool", Vector3(-6.5, 0.33, 6.9), 0.0], ["pool", Vector3(-3.6, 0.19, 7.75), 0.0],
	["rock", Vector3(-7.5, 0.35, 8.1), 0.4], ["log", Vector3(-1.2, 0.85, 2.52), 0.2], ["wrack", Vector3(1.6, 0.25, 3.6), 0.0], ["wrack", Vector3(5.0, 0.25, 3.7), 0.0], ["wrack", Vector3(-4.6, 0.25, 3.4), 0.0]]}


static func dress(shore: Shore, nature: Nature) -> void:
	_pools(nature)
	await Cover.breath()
	_log(shore, nature)
	_cart(shore)
	for x in range(7, 10):  # The dune with something in it: look/models/hut_models.gd.
		shore.kinds[Vector2i(x, 4)] = "pipe"
	nature.stands(NEVER)  # Drawn together with the palms, but these stay where they are.
	_palms(shore, nature)
	await Cover.breath()
	_dunes(shore, nature)
	await Cover.breath()
	if not Shore.bare:
		_tideline(shore, nature)


## Whether something small may lie here: off everything that can be picked up or met, and off what is left free.
static func _is_clear(shore: Shore, p: Vector3, gap := 0.50) -> bool:
	var tile := Shore.tile_under(p.x, p.z)
	if FREE.any(func(r: Rect2i) -> bool: return r.has_point(tile)):
		return false
	for what: String in Shore.SPOTS.long_sand:
		if what == "pickups":
			for t: Array in Shore.SPOTS.long_sand.pickups:
				if Vector2(p.x - t[0] + 7.5, p.z - t[1] + 7.5).length() < gap:
					return false
		elif Vector2(p.x - shore.spot(what).x + 7.5, p.z - shore.spot(what).y + 7.5).length() < gap + (0.65 if what in ["crablets", "secret"] else 0.15):
			return false
	return true


static func _palms(shore: Shore, nature: Nature) -> void:
	# Foot, where the crown is from there. The first two frame the sea from where you step ashore.
	for p: Array in [[Vector2(6.35, 3.2), Vector3(-0.90, 4.7, 1.7)], [Vector2(7.55, 4.35), Vector3(1.95, 5.1, 1.5)], [Vector2(7.5, 1.4), Vector3(1.5, 3.4, -0.7)],
			[Vector2(-5.75, 2.2), Vector3(0.9, 4.9, 0.8)], [Vector2(-7.5, 0.5), Vector3(-1.3, 5.2, -0.6)],
			[Vector2(-6.5, -3.5), Vector3(-0.9, 5.0, -0.9)], [Vector2(6.5, -2.5), Vector3(0.6, 5.0, -1.0)], [Vector2(5.5, -4.5), Vector3(0.5, 5.9, -0.9)]]:
		var foot := Vector3(p[0].x, shore.floor_at(p[0].x, p[0].y), p[0].y)
		_palm(nature, foot, p[1], shore, [Vector2i(13, 11)] if foot.x == 6.35 else [])
		shore.block(Shore.tile_under(foot.x, foot.z))
		shore.kinds[Shore.tile_under(foot.x, foot.z)] = "palm"
	# Behind the beach and along the coast to the left. What is on the right is in far_sand.gd.
	for p: Array in [[Vector2(-10.6, -1.6), Vector3(-1.6, 5.2, 0.9)], [Vector2(-12.6, 1.4), Vector3(-2.2, 4.6, 1.7)], [Vector2(-10.2, -7.0), Vector3(0.7, 6.0, 0.3)], [Vector2(9.6, -8.9), Vector3(-0.8, 5.6, 0.4)]]:
		var foot := Vector3(p[0].x, shore.floor_at(p[0].x, p[0].y), p[0].y)
		_palm(nature, foot, p[1])
	var corner := Vector3(-7.0, shore.floor_at(-7.0, -7.2), -7.2)
	_pandanus(shore, nature, corner, 1.25, [Vector2i(0, 0)])
	for t: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(13, 11)]:
		shore.block(t)
		shore.kinds[t] = "palm" if t.x == 13 else "pandanus"


## A palm whose crown ends up about at `lean` from its foot. With a `shore` it is one that can be picked from, and a touch on
## `tiles` means it as well as one on its own.
static func _palm(nature: Nature, foot: Vector3, lean: Vector3, shore: Shore = null, tiles: Array = []) -> void:
	var over := Vector2(lean.x, lean.z).length() > 1.45
	var id := "palm_lean" if over else "palm_tall"
	var turn := -atan2(lean.z, lean.x)
	var size := lean.y / (3.7 if over else 4.4)
	var tint := Color.WHITE.lerp(Color("e6d9b8"), nature.rng.randf() * 0.5)
	if shore == null:
		nature.put(id, foot, turn, size, Nature.SINKS, tint)
		return
	nature.put_bearing(id, foot, turn, size, tint)
	shore.bearing(foot, nature.nuts(), tiles)


static func _pandanus(shore: Shore, nature: Nature, foot: Vector3, size: float, tiles: Array = []) -> void:
	BeachModels.pandanus(nature.tall, foot, size)
	nature.stands(foot)
	var fruit := foot + BeachModels.PANDANUS_FRUIT * size
	nature.hangs(fruit, 0.32 * size)
	shore.bearing(foot, fruit, tiles)


## Rock standing in the shallows, with clear water left in the top of it and small lives round the edge.
static func _pools(nature: Nature) -> void:
	var m := nature.tall
	var s := nature.small
	BeachModels.rock_pool(m, Vector3(6.45, 0, 7.35), Vector2(1.3, 0.95), 0.42, 0.3)
	BeachModels.rock_pool(m, Vector3(-6.5, 0, 6.9), Vector2(1.35, 1.05), 0.46, -0.4)
	BeachModels.rock_pool(m, Vector3(-3.6, 0, 7.75), Vector2(0.95, 0.72), 0.32, 0.8)
	for r: Array in [["boulder_a", -8.8, 7.3, 0.8], ["boulder_c", -10.4, 6.2, 0.6], ["rock_mid_a", 5.35, 8.0, 0.55], ["rock_small_b", 5.6, 6.95, 1.0], ["rock_mid_b", -4.95, 8.1, 0.7], ["rock_small_a", -7.6, 5.5, 1.2], ["rock_mid_c", -7.5, 8.1, 0.8], ["rock_small_c", -2.3, 7.5, 1.0]]:
		nature.put(r[0], Vector3(r[1], -0.25, r[2]), nature.rng.randf() * TAU, r[3], Nature.SMALL)
	BeachModels.starfish(s, Vector3(5.92, 0.47, 6.85), 0.24, Color("e8603c"), 0.4, Vector3(-0.35, 1, -0.3))
	BeachModels.starfish(s, Vector3(7.15, 0.30, 7.35), 0.17, Color("f0a03c"), 1.0)
	BeachModels.starfish(s, Vector3(-5.55, 0.50, 6.55), 0.25, Color("d9486a"), 0.2, Vector3(0.35, 1, -0.3))
	BeachModels.starfish(s, Vector3(-6.95, 0.34, 7.1), 0.19, Color("e8703c"), 0.9)
	BeachModels.urchin(s, Vector3(5.80, 0.30, 7.62), 0.15, Color("5a3f78"))
	BeachModels.urchin(s, Vector3(-5.68, 0.33, 7.12), 0.16, Color("5a3f78"))
	BeachModels.urchin(s, Vector3(-3.06, 0.19, 7.80), 0.12, Color("7a3f5a"))
	for a: Array in [[6.3, 0.26, 6.75, "f58f8f"], [7.2, 0.26, 6.85, "f0b7d0"], [-7.1, 0.30, 6.5, "f58f8f"], [-6.2, 0.30, 6.45, "8fd0a0"], [-3.9, 0.16, 7.5, "f0b7d0"]]:
		BeachModels.anemone(s, Vector3(a[0], a[1], a[2]), 0.13, Color(a[3]))
	BeachModels.coral(s, Vector3(7.45, 0.36, 7.5), 0.9, Color("f0907c"))
	BeachModels.coral(s, Vector3(-7.15, 0.40, 7.55), 1.0, Color("ef8f9c"))


## The crab cart, past the left end of the beach, in the colour that play/pastimes/carts.gd last gave it.
static func _cart(shore: Shore) -> void:
	var turn := Basis(Vector3.UP, -2.2)
	var feet := CartModels.WHEELS.map(func(w: Vector3) -> Vector3:
		var p := CartLoop.STANDS + turn * Vector3(w.x, 0, w.z)
		return Vector3(p.x, shore.floor_at(p.x, p.z), p.z))
	var at: Vector3 = (feet[0] + feet[1] + feet[2] + feet[3]) * 0.25
	var along: Vector3 = (feet[2] + feet[3] - feet[0] - feet[1]).normalized()  # It leans with the sand it stands on.
	var side: Vector3 = (feet[1] + feet[3] - feet[0] - feet[2]).normalized()
	var up := along.cross(side).normalized()
	turn = Basis(up.cross(along).normalized(), up, along)
	var tub := shore._look.put_mesh(null, shore, at)
	tub.name = "crab_cart"
	tub.basis = turn
	for w: Vector3 in CartModels.WHEELS:
		shore._look.put_mesh(null, tub, w)
	paint_cart(tub, "")


static func paint_cart(tub: MeshInstance3D, paint: String) -> void:
	var it := CartRun.paint_of(paint)
	tub.mesh = CartModels.tub(it)
	var wheel := CartModels.wheel(Color(it.trim))
	for w: MeshInstance3D in tub.get_children():
		w.mesh = wheel


static func _log(shore: Shore, nature: Nature) -> void:
	for x in range(5, 8):
		shore.block(Vector2i(x, 10))
		shore.kinds[Vector2i(x, 10)] = "log"
	var y := shore.floor_at(-1.5, 2.5)
	BeachModels.great_log(nature.tall, Vector3(-2.55, y + 0.24, 2.45), Vector3(0.16, y + 0.16, 2.62), 0.27)
	for x: float in [-2.2, -1.2, -0.2]:
		shore.shade(Transform3D(Basis.IDENTITY, Vector3(x, y, 2.55)), Vector2(0.75, 0.42), 0.7)


## Grass and beach glory on the dunes. They grow in clumps, big ones with small ones at their feet, and leave the sand
## between them bare. On sand that can be walked on they stay low.
static func _dunes(shore: Shore, nature: Nature) -> void:
	if Shore.bare:
		return
	var m := nature.small
	var rng := nature.rng
	# Middle of a clump, how far it reaches, and how many tufts.
	for c: Array in [[-7.2, 1.6, 0.9, 8], [-5.0, 2.9, 0.7, 6], [6.6, 2.7, 0.8, 7], [7.6, 5.0, 0.6, 5], [7.4, -0.6, 1.0, 9], [-7.4, -1.6, 1.0, 9], [6.2, -3.4, 1.3, 11], [-5.6, -4.4, 1.3, 11], [-3.6, 3.1, 0.35, 4], [0.95, 2.9, 0.3, 3],
			[-3.4, -6.4, 1.5, 13], [3.6, -6.2, 1.5, 13], [0.6, -7.4, 1.4, 9], [-9.6, -0.4, 1.4, 14], [-10.8, 2.6, 1.4, 12], [-11.8, -4.4, 1.9, 14],
			[-8.9, -9.6, 1.0, 9], [8.9, -9.8, 1.0, 9]]:  # What grows further in is in world/dunes.gd.
		for i in int(c[3] * 0.75):
			var off: Vector2 = Vector2.from_angle(rng.randf() * TAU) * float(c[2]) * sqrt(rng.randf())
			var p := Vector3(c[0] + off.x, 0, c[1] + off.y)
			p.y = shore.floor_at(p.x, p.z)
			if p.y < 0.0 or shore.inside(p.x, p.z) and not _is_clear(shore, p, 0.6):
				continue
			if Vector2(p.x - CartLoop.STANDS.x, p.z - CartLoop.STANDS.z).length() < 2.3:  # Not up through the cart.
				continue
			var open := shore.inside(p.x, p.z) and not shore.is_blocked(p)
			var high := (0.30 if open else 0.85) * lerpf(1.2, 0.6, off.length() / c[2])
			BeachModels.dune_grass(m, p, high, 0.7)
	# Each plant sends three runners down over the steps, towards the sea.
	for r: Array in [[-6.6, -4.9, 0.9], [-4.4, -6.7, 1.3], [5.0, -6.4, 1.9], [6.9, -4.2, 2.3], [7.7, 0.2, 2.2], [-7.7, 2.1, 0.7]]:
		for i in 3:
			BeachModels.runner(m, Vector2(r[0], r[1]), r[2] + (i - 1) * 0.55, rng.randf_range(1.5, 2.4), shore.floor_at, 3)


## Where the last high tide turned: a line that wanders across the beach, thick in some places and thin in others. An
## older, fainter one lies further up.
static func _tideline(shore: Shore, nature: Nature) -> void:
	var m := nature.small
	var rng := nature.rng
	var line := func(x: float) -> float: return 3.55 + 0.42 * sin(x * 0.55 + 0.9) + 0.16 * sin(x * 1.9)
	var x := -7.6
	while x < 7.7:
		var much := 0.55 + 0.45 * sin(x * 0.9 + 2.0)
		x += rng.randf_range(0.16, 0.34) / (0.5 + much)
		var p := Vector3(x, 0, line.call(x) + rng.randf_range(-0.17, 0.17) * (0.6 + much))
		p.y = shore.floor_at(p.x, p.z)
		if p.y < 0.0 or shore.is_blocked(p) or not _is_clear(shore, p):
			continue
		if rng.randf() < 0.62:
			var way := atan2(line.call(x + 0.1) - line.call(x), 0.1)
			if rng.randf() < 0.35:
				nature.put("seaweed_a" if rng.randf() < 0.7 else "seaweed_b", p, -way, rng.randf_range(0.6, 0.85), Nature.SMALL)
			else:
				BeachModels.weed(m, p, rng.randf_range(0.75, 1.15), way)
				nature.lies("weed", p)
		else:
			_left_behind(nature, p)
	for i in 30:
		var p := Vector3(rng.randf_range(-7.6, 7.6), 0, 0)
		p.z = line.call(p.x) - 1.75 + rng.randf_range(-0.35, 0.35) if i % 3 else line.call(p.x) + rng.randf_range(0.5, 1.6)
		p.y = shore.floor_at(p.x, p.z)
		if p.y > 0.0 and not shore.is_blocked(p) and _is_clear(shore, p):
			_left_behind(nature, p)
	for b: Array in [[1.2, 5.0, 0.34], [0.1, 6.4, 0.32]]:
		var p := Vector3(b[0], shore.floor_at(b[0], b[1]), b[1])
		if p.y > 0.0:
			BeachModels.bubbler(m, p, b[2], Color("d9bf8c"))


static func _left_behind(nature: Nature, p: Vector3) -> void:
	var rng := nature.rng
	var turn := rng.randf() * TAU
	match rng.randi() % 9:
		0, 1, 2:
			nature.put("shell_fan", p, turn, rng.randf_range(0.8, 1.15), Nature.SMALL)
		3, 4:
			nature.put("shell_spiral" if rng.randf() < 0.6 else "shell_cone", p, turn, rng.randf_range(0.75, 1.05), Nature.SMALL)
		5:
			BeachModels.sand_dollar(nature.small, p, 0.10)
			nature.lies("sand_dollar", p)
		6:
			nature.put("starfish", p, turn, rng.randf_range(0.7, 0.95), Nature.SMALL)
		7:
			nature.put(["coral_a", "coral_b", "coral_c"][rng.randi() % 3], p, turn, 0.5, Nature.SMALL)
		8:  # Glass the sea has worn smooth.
			nature.small.ball(p + Vector3(0, 0.02, 0), Vector3(0.050, 0.026, 0.038), Color("4fb9a8") if rng.randf() < 0.6 else Color("3f7fb8"), 7, 4)
			nature.lies("glass", p)
