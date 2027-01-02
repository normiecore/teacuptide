extends RefCounted
## River Mouth: green, sheltered and quiet. Old trees hang over both banks, reeds and lilies crowd the slow water, and
## tarred posts still wear the ropes of boats that have gone.

## Left free for what others put here: a smooth wet patch to draw in, and flat stones for skimming.
const FREE := [Rect2i(0, 11, 2, 3), Rect2i(1, 14, 1, 1)]
## Where the foot of a thing is said to be when it must never sink out of the way.
const NEVER := Vector3(0, 0, -900)
## Good spots for animals: what it is, where their feet go, and which way they face.
const SEATS := {"river_mouth": [["post", Vector3(4.9, 3.42, 6.05), -0.6], ["post", Vector3(-2.35, 0.85, 8.3), 0.0], ["post", Vector3(2.35, 1.35, 1.35), 2.0],
	["reeds", Vector3(-0.68, 1.36, -4.16), 1.2], ["reeds", Vector3(1.85, 1.14, -2.38), -1.2], ["mud", Vector3(5.3, 0.1, 4.6), 0.5],
	["flowers", Vector3(-0.75, 0.16, 1.4), 0.4]]}  ## A lily.


static func dress(shore: Shore, nature: Nature) -> void:
	nature.close = 0.0095  # The fullest view on the island: the whole Green Pool stands behind it.
	_posts(shore, nature)
	nature.stands(NEVER)
	BoathouseModels.house(nature.tall)
	nature.stands(BoathouseModels.HOUSE)
	CafeModels.house(nature.tall)
	nature.stands(CafeModels.HOUSE)
	for tile: Vector2i in CafeModels.BLOCKS:
		shore.block(tile)
		shore.kinds[tile] = "cafe"
	shore.shade(Transform3D(Basis.IDENTITY, CafeModels.HOUSE), Vector2(1.2, 1.25), 0.7)
	nature.stands(NEVER)  # Drawn together with the trees, but these stay where they are.
	_trees(shore, nature)
	if not Shore.bare:
		_banks(shore, nature)
		_edge(shore, nature)


static func _is_clear(shore: Shore, p: Vector3, gap := 0.5) -> bool:
	var tile := Shore.tile_under(p.x, p.z)
	if FREE.any(func(r: Rect2i) -> bool: return r.has_point(tile)):
		return false
	for what: String in Shore.SPOTS.river_mouth:
		for t: Array in Shore.SPOTS.river_mouth.pickups if what == "pickups" else [Shore.SPOTS.river_mouth[what]]:
			if Vector2(p.x - t[0] + 7.5, p.z - t[1] + 7.5).length() < gap:
				return false
	return true


static func _trees(shore: Shore, nature: Nature) -> void:
	for p: Array in [[Vector2(-7.5, -1.5), Vector3(0.5, 3.6, 0.3), 1.45], [Vector2(-6.7, -4.5), Vector3(0.3, 4.2, -0.2), 1.35],
			[Vector2(7.95, -2.5), Vector3(-0.7, 3.8, 0.4), 1.2], [Vector2(6.5, -4.5), Vector3(-0.8, 4.0, -0.2), 1.3]]:
		var foot := Vector3(p[0].x, shore.floor_at(p[0].x, p[0].y), p[0].y)
		RiverModels.river_tree(nature.tall, foot, p[1], p[2])
		nature.stands(foot)
		shore.block(Shore.tile_under(foot.x, foot.z))
		shore.kinds[Shore.tile_under(foot.x, foot.z)] = "broadleaf"
		shore.shade(Transform3D(Basis.IDENTITY, foot), Vector2.ONE * 0.9 * p[2], 0.6)
	for p: Array in [[Vector2(8.0, 7.95), 1.0, Vector3.ZERO], [Vector2(6.5, 4.5), 0.78, Vector3.ZERO]]:
		var foot := Vector3(p[0].x, maxf(0.0, shore.floor_at(p[0].x, p[0].y)), p[0].y)
		RiverModels.mangrove(nature.tall, foot, p[1], p[2])
		nature.stands(foot)
		shore.block(Shore.tile_under(foot.x, foot.z))
		shore.kinds[Shore.tile_under(foot.x, foot.z)] = "mangrove"


static func _posts(shore: Shore, nature: Nature) -> void:
	var m := nature.tall
	# What is left of a landing stage, going out into the sea two by two.
	RiverModels.pile(m, Vector3(-1.55, 0, 6.6), 0.75, 0.12)
	RiverModels.pile(m, Vector3(-2.35, 0, 8.3), 0.85, 0.13, true)
	for p: Array in [[Vector3(-1.55, 0, 6.6), 0.75], [Vector3(-2.35, 0, 8.3), 0.85]]:
		shore.tells("mooring", p[0], p[1])
	BoathouseModels.posts(m)
	# The footbridge has a rope to hold on its seaward side, and posts at every corner.
	for x: float in [-1.12, 0.5, 2.35]:
		for z: float in [-1.12, 1.12] if x != 0.5 else [1.12]:
			RiverModels.pile(m, Vector3(x, 0, z), 1.12 if x != 0.5 else 1.0, 0.075, z > 0.0)
	for x: Array in [[-1.12, 0.5], [0.5, 2.35]]:
		RiverModels.rope(m, Vector3(x[0], 0.86, 1.12), Vector3(x[1], 0.78, 1.12), 0.16)
	# An old fish trap: two woven fences that close in on a corner.
	RiverModels.wattle(m, Vector3(5.6, 0, 8.7), Vector3(6.3, 0, 7.2), 0.52)
	RiverModels.wattle(m, Vector3(8.2, 0, 8.6), Vector3(6.7, 0, 7.2), 0.46)
	for p: Vector3 in [Vector3(5.9, 0, 8.0), Vector3(6.5, 0, 7.2), Vector3(7.4, 0, 7.9)]:
		shore.tells("fish_trap", p, 0.5)
	for p: Vector3 in [Vector3(6.75, 0.10, 4.95), Vector3(6.35, 0.10, 4.15)]:
		shore.tells("eel_basket", p, 0.25)
	RiverModels.eel_basket(m, Vector3(6.75, 0.10, 4.95), 0.7, 0.0)
	RiverModels.eel_basket(m, Vector3(6.35, 0.10, 4.15), -0.5, 0.1, 0.9)


static func _banks(shore: Shore, nature: Nature) -> void:
	var m := nature.small
	var rng := nature.rng
	# Reeds stand in the water against the banks, thick here and gone there.
	for r: Array in [[-0.78, -7.4, 1.25, 7], [-0.75, -4.4, 1.35, 8], [1.80, -6.0, 1.3, 7], [1.78, -2.4, 1.2, 7], [-2.8, 7.6, 0.8, 4], [-7.7, 6.9, 0.85, 5]]:
		for i in int(r[3]):
			var p := Vector3(r[0] + rng.randf_range(-0.16, 0.16), 0, r[1] + (i - r[3] * 0.5) * 0.24)
			RiverModels.reeds(m, p, r[2] * rng.randf_range(0.65, 1.05))
	for l: Array in [[0.1, -7.0, 0.32], [0.8, -6.3, 0.40], [0.2, -5.6, 0.26], [1.0, -4.6, 0.30], [0.1, -3.6, 0.40], [0.75, -2.9, 0.28], [0.3, -1.9, 0.34], [-0.75, 1.4, 0.36]]:
		if l[2] > 0.31:
			nature.put("water_lily", Vector3(l[0], 0.03, l[1]), l[0] * 5.0, l[2] * 2.9, Nature.SMALL)
		else:
			RiverModels.lily(m, Vector3(l[0], 0.03, l[1]), l[2], false)
	# Ferns grow under the trees and grass on the open bank.
	for c: Array in [[-6.8, -2.4, 1.3, 8, 1], [-5.4, -5.2, 1.4, 8, 1], [6.6, -3.4, 1.4, 9, 1], [4.6, -5.6, 1.3, 7, 1], [-6.6, 1.6, 1.0, 5, 1], [-3.6, -6.2, 1.2, 5, 1], [6.8, 0.4, 1.0, 5, 1],
			[-2.0, -2.6, 1.1, 5, 0], [-2.2, 1.8, 1.0, 5, 0], [3.4, -0.4, 1.0, 5, 0], [5.0, 2.6, 1.1, 5, 0], [-4.8, 0.6, 1.2, 5, 0], [-9.4, -2.0, 1.4, 6, 1], [9.2, -2.0, 1.4, 6, 1], [9.4, 2.4, 1.2, 5, 0], [-9.2, 3.4, 1.2, 5, 0]]:
		for i in int(c[3]):
			var off: Vector2 = Vector2.from_angle(rng.randf() * TAU) * float(c[2]) * sqrt(rng.randf())
			var p := Vector3(c[0] + off.x, 0, c[1] + off.y)
			p.y = shore.floor_at(p.x, p.z)
			if p.y < 0.0 or shore.inside(p.x, p.z) and not _is_clear(shore, p, 0.6):
				continue
			if c[4]:
				var here := 1.0 if shore.is_blocked(p) or not shore.inside(p.x, p.z) else 0.7
				if i % 4 == 0:  # One fine big one to a clump, with plain small ones round it. It costs five times as much.
					nature.put("fern_a", p, rng.randf() * TAU, rng.randf_range(0.7, 1.0) * here, Nature.SMALL, Color.WHITE, 0.016)
				else:
					Scenery.fern(m, p, rng.randf_range(0.42, 0.75) * here)
			else:
				m.tuft(p, 7, 0.34, Color("5f8a4a"), Color("c2cf7a"), 0.035)
	# Yellow leaves come down all year and lie where they fell.
	for i in 90:
		var p := Vector3(rng.randf_range(-7.8, 7.8), 0, rng.randf_range(-7.8, 4.5))
		p.y = shore.floor_at(p.x, p.z)
		if p.y < 0.0 or absf(p.x) < rng.randf_range(1.0, 6.0):
			continue
		var a := rng.randf() * TAU
		var d := Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.07, 0.11)
		var side := d.cross(Vector3.UP) * 0.45
		var c: Color = [Color("d9962f"), Color("e3b04a"), Color("b9662c")][i % 3]
		m.quad(p + Vector3(0, 0.02, 0) - d, p + Vector3(0, 0.035, 0) + side, p + Vector3(0, 0.02, 0) + d, p + Vector3(0, 0.025, 0) - side, c, p - Vector3.UP)
	# Knees that the mangroves send up through the mud.
	for i in 40:
		var p := Vector3(rng.randf_range(2.4, 7.4), 0, rng.randf_range(3.6, 7.0)) if i % 3 else Vector3(rng.randf_range(-2.9, -1.9), 0, rng.randf_range(4.2, 7.4))
		p.y = maxf(0.0, shore.floor_at(p.x, p.z))
		if _is_clear(shore, p, 0.7) and not (p.y > 0.0 and not shore.is_blocked(p) and Vector2(fposmod(p.x, 1.0) - 0.5, fposmod(p.z, 1.0) - 0.5).length() < 0.33):
			m.tube([p - Vector3(0, 0.1, 0), p + Vector3(rng.randf_range(-0.03, 0.03), rng.randf_range(0.09, 0.2), 0)], [0.026, 0.010], Color("5a4a3e"), 4, 1)
	# Fireflies among the reeds, after dark.
	m.glow = 0.9
	for i in 16:
		var p := Vector3([-0.8, 1.8, 3.4, -1.8][i % 4] + rng.randf_range(-0.4, 0.4), rng.randf_range(0.5, 1.5), rng.randf_range(-7.0, 5.5))
		m.ball(p, 0.022, Color("d9c06a"), 4, 3)
	m.glow = 0.0


## Where the bank meets the water: grass on the lip, and stones the river has rolled against its foot, so that no
## long stretch of it is bare mud. All of it is low and stays off the middle of the tiles.
static func _edge(shore: Shore, nature: Nature) -> void:
	var m := nature.small
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	for x in 16:
		for y in 16:
			var tile := Vector2i(x, y)
			var high := Shore.tile_height(shore.place, tile)
			if high < 0.0 or y == 7 and x in [7, 8, 9] or FREE.any(func(r: Rect2i) -> bool: return r.grow(1).has_point(tile)):
				continue
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var next := Shore.tile_height(shore.place, tile + d)
				if next >= 0.0 or next < -4.0:
					continue
				var out := Vector3(d.x, 0, d.y)
				var along := Vector3(-d.y, 0, d.x)
				var middle := Vector3(x - 7.5, 0, y - 7.5) + out * 0.5
				for i in 4:  # The lip slopes, so each is rooted well below the top of the tile.
					var up := rng.randf()
					var lip := middle + along * rng.randf_range(-0.5, 0.5) - out * lerpf(0.04, 0.34, up) + Vector3(0, lerpf(maxf(high - 0.26, 0.0), high - 0.05, up), 0)
					if _is_clear(shore, lip, 0.5):
						m.tuft(lip, 5, rng.randf_range(0.24, 0.36), Color("4f7f45"), Color("a9bf62"), 0.032)
				if rng.randf() < 0.4 and not (y > 8 and x < 13 and x > 4):  # Nothing in the water where the lamps are to be seen.
					var p := middle + along * rng.randf_range(-0.5, 0.5) + out * rng.randf_range(0.14, 0.34)
					nature.put(["rock_small_a", "rock_small_b", "rock_small_c"][rng.randi() % 3], p + Vector3(0, 0.01, 0), rng.randf() * TAU, rng.randf_range(0.5, 0.95), Nature.SMALL, Color("b9b7a2"))
