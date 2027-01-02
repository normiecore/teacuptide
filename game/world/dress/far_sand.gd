extends RefCounted
## The far end of Long Sand. Emptier than the rest: flats, pools, a line of posts and one old boat. What people do there is
## in world/far_sand.gd.

const Near := preload("res://world/dress/long_sand.gd")
const FREE := [Rect2i(18, 6, 8, 2)]  ## In front of the boat.
const SIGN := Vector3(23.35, 0, 0.35)
const SEATS := {"far_sand": [["pool", Vector3(14.2, 0.24, 5.3), 0.0], ["pool", Vector3(11.6, 0.22, 5.2), 0.0], ["post", Vector3(20.6, 1.15, 2.9), 0.4], ["post", Vector3(21.5, 0.95, 4.2), 0.2]]}


static func dress(shore: Shore, nature: Nature) -> void:
	_boat(shore, nature)
	await Cover.breath()
	_rocks(shore, nature)
	PathSide.sign_post(nature.kit, SIGN, 0.35)  # Where the coast path begins (play/pastimes/coast_path.gd).
	_solid(shore, Shore.tile_under(SIGN.x, SIGN.z), "coast_sign")
	_palms(shore, nature)
	await Cover.breath()
	if not Shore.bare:
		_grass(shore, nature)
		await Cover.breath()
		_tideline(shore, nature)
	shore.extras.flats = FarSand.water(shore._look)
	shore.add_child(shore.extras.flats)
	FarSand.show_tide(shore, Wildlife.tide(Time.get_unix_time_from_system()))


static func _solid(shore: Shore, tile: Vector2i, what: String) -> void:
	shore.block(tile)
	shore.kinds[tile] = what


static func _boat(shore: Shore, nature: Nature) -> void:
	var was := nature.kit.xf
	for tile: Vector2i in FarSand.BOAT_TILES:
		_solid(shore, tile, "old_boat")
	var node := shore._look.put(WreckModels.boat(), shore)
	node.transform = FarSand.boat_at()
	node.name = "old_boat"
	Look.lighten_shadow(node)
	var rag := shore._look.put(WreckModels.rag(), shore)
	rag.transform = FarSand.boat_at()
	nature.kit.xf = was
	for x: float in [-2.2, -1.1, 0.0, 1.1, 2.2]:
		shore.shade(Transform3D(Basis(Vector3.UP, FarSand.BOAT_YAW), Vector3(FarSand.BOAT.x + x, 0.25, FarSand.BOAT.z - 0.2 - x * 0.2)), Vector2(1.0, 0.95), 0.75)
	# Sand the wind has banked against it.
	var m := nature.kit
	var sand := Color("f3cd95")
	m.ball(Vector3(17.6, 0.18, 1.55), Vector3(1.5, 0.34, 0.75), sand, 16, 6, 0.03)
	m.ball(Vector3(13.2, 0.18, 2.95), Vector3(1.6, 0.30, 0.6), sand, 16, 6, 0.03)
	m.ball(Vector3(15.3, 0.12, 0.95), Vector3(2.3, 0.26, 0.55), sand, 18, 6, 0.03)
	# Posts, for a jetty that went before the boat did.
	m.stuff = "wood"
	for p: Array in [[20.6, 2.9, 1.15], [21.5, 4.2, 0.95], [22.3, 5.6, 0.72], [21.9, 2.5, 0.8], [22.8, 3.9, 1.25]]:
		m.tube([Vector3(p[0], -0.3, p[1]), Vector3(p[0] + 0.03, p[2] * 0.6, p[1]), Vector3(p[0] + 0.05, p[2], p[1] + 0.03)], [0.13, 0.115, 0.10], m.vary(Color("7a6552"), 0.05), 8, 5)
		m.ball(Vector3(p[0], 0.12, p[1]), Vector3(0.16, 0.10, 0.16), Color("4c5a4a"), 8, 5, 0.1)
		_solid(shore, Shore.tile_under(p[0], p[1]), "post")
	m.stuff = ""


static func _rocks(shore: Shore, nature: Nature) -> void:
	var m := nature.tall
	var s := nature.small
	BeachModels.rock_pool(m, Vector3(14.2, 0, 5.3), Vector2(1.0, 0.8), 0.34, 0.5)
	BeachModels.rock_pool(m, Vector3(11.6, 0, 5.2), Vector2(0.9, 0.7), 0.30, -0.6)
	nature.stands(Near.NEVER)
	for t: Vector2i in [Vector2i(21, 12), Vector2i(22, 12), Vector2i(21, 13), Vector2i(22, 13), Vector2i(19, 12), Vector2i(19, 13)]:
		_solid(shore, t, "rock")
	BeachModels.starfish(s, Vector3(13.5, 0.34, 4.9), 0.22, Color("e8603c"), 0.4, Vector3(-0.35, 1, -0.3))
	BeachModels.starfish(s, Vector3(12.2, 0.30, 4.85), 0.19, Color("d9486a"), 0.9)
	BeachModels.urchin(s, Vector3(14.75, 0.22, 5.55), 0.14, Color("5a3f78"))
	for a: Array in [[14.0, 0.20, 4.85, "f58f8f"], [11.3, 0.17, 4.9, "8fd0a0"], [14.5, 0.20, 5.0, "f0b7d0"]]:
		BeachModels.anemone(s, Vector3(a[0], a[1], a[2]), 0.12, Color(a[3]))
	# Round the last of the sand, where it ends in the sea.
	for r: Array in [["boulder_a", 20.6, 7.5, 0.85], ["boulder_c", 16.0, 7.7, 0.70], ["rock_mid_a", 19.2, 8.6, 0.8], ["rock_mid_b", 17.1, 8.8, 0.75], ["rock_small_a", 21.6, 6.9, 1.2], ["rock_mid_c", 14.7, 7.2, 0.6]]:
		nature.put(r[0], Vector3(r[1], -0.25, r[2]), nature.rng.randf() * TAU, r[3], Nature.STANDS)
	for r: Array in [["boulder_b", 22.3, -2.4, 0.8], ["rock_mid_a", 23.0, 2.9, 0.7], ["rock_small_c", 21.7, 1.1, 1.1]]:
		nature.put(r[0], Vector3(r[1], 0, r[2]), nature.rng.randf() * TAU, r[3], Nature.STANDS)
		_solid(shore, Shore.tile_under(r[1], r[2]), "rock")
	_solid(shore, Vector2i(30, 7), "rock")


static func _palms(shore: Shore, nature: Nature) -> void:
	for t: Vector2i in [Vector2i(16, 9), Vector2i(16, 12), Vector2i(16, 13)]:  # Under the two that lean over from the rest of the beach.
		_solid(shore, t, "palm")
	shore.bears_on[Vector2i(16, 9)] = "tree_15_9"
	for p: Array in [[Vector2(10.5, -1.5), Vector3(1.5, 5.0, 1.2)], [Vector2(12.5, -4.5), Vector3(0.6, 6.0, -0.5)], [Vector2(21.5, -3.5), Vector3(-1.6, 4.9, 1.0)], [Vector2(22.5, -4.5), Vector3(0.7, 5.6, -0.4)]]:
		var foot := Vector3(p[0].x, shore.floor_at(p[0].x, p[0].y), p[0].y)
		Near._palm(nature, foot, p[1], shore)
		_solid(shore, Shore.tile_under(foot.x, foot.z), "palm")
	for c: Vector2 in [Vector2(9.5, -5.5), Vector2(17.5, -5.5)]:
		var foot := Vector3(c.x, shore.floor_at(c.x, c.y), c.y)
		Near._pandanus(shore, nature, foot, 1.1)
		_solid(shore, Shore.tile_under(foot.x, foot.z), "pandanus")


static func _clear(shore: Shore, p: Vector3, gap: float) -> bool:
	var tile := Shore.tile_under(p.x, p.z)
	return not Fields.is_near("long_sand", Vector2(p.x, p.z) + Vector2(7.5, 7.5)) and not FREE.any(func(r: Rect2i) -> bool: return r.has_point(tile)) and not Shore.SPOTS.long_sand.pickups.any(func(t: Array) -> bool: return Vector2(p.x - t[0] + 7.5, p.z - t[1] + 7.5).length() < gap)


static func _grass(shore: Shore, nature: Nature) -> void:
	var rng := nature.rng
	for c: Array in [[9.6, -1.4, 1.1, 9], [11.2, -3.4, 1.4, 11], [14.6, -5.2, 1.5, 12], [17.6, -4.6, 1.3, 10], [20.4, -4.2, 1.2, 9], [22.8, -2.2, 1.2, 10], [19.2, -6.6, 1.5, 11], [12.4, -7.0, 1.5, 10], [23.4, 1.2, 0.6, 5], [18.0, 1.6, 0.5, 4],
			[25.6, -1.6, 1.5, 12], [26.4, 2.0, 1.2, 9], [25.4, -6.0, 1.6, 11]]:
		for i in int(c[3] * 0.75):
			var off: Vector2 = Vector2.from_angle(rng.randf() * TAU) * float(c[2]) * sqrt(rng.randf())
			var p := Vector3(c[0] + off.x, 0, c[1] + off.y)
			p.y = shore.landing().floor_at(p.x, p.z)
			if p.y < 0.0 or not _clear(shore, p, 0.6):
				continue
			var open := shore.inside(p.x, p.z) and not shore.is_blocked(p)
			BeachModels.dune_grass(nature.small, p, (0.30 if open else 0.85) * lerpf(1.2, 0.6, off.length() / c[2]), 0.7)
	# Along the line where the beach ends and the hill begins, so that nobody sees one.
	var z := 1.6
	while z > -8.0:
		_tuft(shore, nature, Vector2(24.0 + rng.randf_range(-0.25, 0.3), z))
		z -= rng.randf_range(0.25, 0.75)
	var x := 23.9
	while x > 8.6:
		_tuft(shore, nature, Vector2(x, -8.0 + rng.randf_range(-0.3, 0.25)))
		x -= rng.randf_range(0.25, 0.85)
	for r: Array in [[13.6, -6.6, 1.0], [19.4, -6.7, 1.2], [9.6, -5.8, 0.9]]:
		for i in 3:
			BeachModels.runner(nature.small, Vector2(r[0], r[1]), r[2] + (i - 1) * 0.55, rng.randf_range(1.3, 1.9), shore.floor_at, 3)


static func _tuft(shore: Shore, nature: Nature, at: Vector2) -> void:
	var p := Vector3(at.x, shore.floor_at(at.x, at.y), at.y)
	if p.y > 0.0 and _clear(shore, p, 0.6):
		BeachModels.dune_grass(nature.small, p, nature.rng.randf_range(0.35, 0.65), 0.7)


## The line the last high tide left goes on, up round the boat.
static func _tideline(shore: Shore, nature: Nature) -> void:
	var rng := nature.rng
	var line := func(x: float) -> float: return 3.55 + 0.42 * sin(x * 0.55 + 0.9) + 0.16 * sin(x * 1.9) - 0.25 * smoothstep(17.0, 23.0, x)
	var x := 8.0
	while x < 23.6:
		var much := 0.55 + 0.45 * sin(x * 0.9 + 2.0)
		x += rng.randf_range(0.18, 0.38) / (0.5 + much)
		var p := Vector3(x, 0, line.call(x) + rng.randf_range(-0.17, 0.17) * (0.6 + much))
		p.y = shore.floor_at(p.x, p.z)
		if p.y < 0.0 or shore.is_blocked(p) or not _clear(shore, p, 0.5):
			continue
		if rng.randf() < 0.62:
			BeachModels.weed(nature.small, p, rng.randf_range(0.75, 1.15), atan2(line.call(x + 0.1) - line.call(x), 0.1))
			nature.lies("weed", p)
		else:
			Near._left_behind(nature, p)
	for i in 34:  # On the flat lie more shells than anywhere else.
		var p := Vector3(rng.randf_range(9.0, 23.0), 0, rng.randf_range(4.2, 6.2))
		p.y = shore.floor_at(p.x, p.z)
		if p.y > 0.0 and not shore.is_blocked(p) and _clear(shore, p, 0.5):
			Near._left_behind(nature, p)
	for b: Array in [[13.6, 5.2, 0.32], [17.4, 5.6, 0.34]]:
		BeachModels.bubbler(nature.small, Vector3(b[0], shore.floor_at(b[0], b[1]), b[1]), b[2], Color("d9bf8c"))
