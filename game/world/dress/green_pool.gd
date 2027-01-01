extends RefCounted
## The Green Pool: water coming down between mossy steps of rock, an old fig leaning over it, orchids and vines on
## everything that stands, and toadstools that shine a little after dark. What keeps people off, the water itself and
## the drops in the air are in Shore.

const Kit := preload("res://look/models/pool_models.gd")
const Rope := preload("res://look/models/rope_models.gd")
const ROPE_WAY := Vector3(0.009, 0, -1.0)  ## Over the fall and up the hill, see world/rope_line.gd.
const IN := -16.0  ## Its middle is this far behind the landing's.
## Rock at the back and round the sides, in steps: where, half its width, how high, half its depth, and how many ledges.
const ROCKS := [[-2.75, -6.5, 1.75, 5.15, 1.45, 4], [2.8, -6.5, 1.75, 4.95, 1.45, 4], [0.0, -7.75, 1.9, 5.30, 1.25, 2], [-5.4, -6.7, 1.7, 5.5, 1.8, 5], [5.5, -6.8, 1.9, 5.7, 1.8, 5],
	[-7.7, -7.6, 1.7, 5.0, 1.8, 4], [7.9, -7.6, 1.7, 5.2, 1.8, 4], [-3.4, -9.2, 2.6, 6.7, 1.9, 3], [3.2, -9.4, 2.7, 7.1, 1.9, 3],
	[-2.25, -7.7, 0.62, 6.35, 0.8, 2], [2.05, -7.7, 0.62, 6.3, 0.8, 2], [-2.95, -9.1, 0.65, 7.25, 0.8, 2], [1.9, -9.1, 0.65, 7.3, 0.8, 2], [-3.85, -10.3, 0.7, 8.0, 0.8, 2], [1.35, -10.4, 0.6, 8.05, 0.8, 2]]  ## The last six hold the river in as it comes to the fall.
## Where an animal might like to be: the kind of seat, where its feet go, and the way it looks.
const SEATS := {"green_pool": [["bough", Vector3(-5.15, 3.02, -13.28), 0.5], ["log", Vector3(-4.35, 0.62, -18.15), 0.6], ["log", Vector3(-3.75, 0.59, -17.95), 0.6],
	["bower", Vector3(-5.5, 1.65, -1.5), 0.4], ["rock", Vector3(3.7, 0.55, -20.2), -0.4], ["flowers", Vector3(4.75, 2.35, -14.0), -0.8], ["ledge", Vector3(-2.9, 3.3, -21.3), 0.2],
	["reeds", Vector3(-0.84, 1.20, -8.36), 1.2], ["reeds", Vector3(-0.67, 1.18, -7.63), 0.7]]}  ## The bulrushes stand below the pool: see river_mouth.gd.


static func dress(shore: Shore, n: Nature) -> void:
	for m: MeshKit in [n.kit, n.tall, n.small]:
		m.keep_shape = true  # Drawn as smooth as it needs to be, and there is much of it.
	var fine := Nature.new(shore, 9)  # Leaves, flowers and pads. Without a shadow of their own, they cost half.
	fine.tall.keep_shape = true
	fine.kit.keep_shape = true
	var shade := Nature.new(shore, 9)  # What the trees throw their shadows with: rougher copies, which nobody sees.
	shade.feet = false
	_rocks(n, fine)
	_trees(shore, n, fine, shade)
	_fig(n, fine)
	_on_the_water(shore, n, fine)
	Rope.post(n.kit, _rope_at(shore), ROPE_WAY, false)
	if not Shore.bare:
		_floor(shore, n)
	var thin := fine.finish(shore._look)
	shore.leaves = thin[Nature.SINKS]
	for node: MeshInstance3D in thin:
		if node:
			node.set_meta("no_shadow", true)
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			shore.add_child(node)
	for node: MeshInstance3D in shade.finish(shore._look):
		if node:
			node.set_meta("only_shadow", true)
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			shore.add_child(node)


static func _rope_at(shore: Shore) -> Vector3:
	var p := shore.at(Vector2i(1, 12 - 16)) + Vector3(-0.36, 0, -0.56)
	p.y = shore.floor_at(p.x, p.z)
	shore.extras["rope"] = [p, ROPE_WAY]
	return p


static func _rocks(n: Nature, fine: Nature) -> void:
	n.tall.glow = -1.75
	for r: Array in ROCKS:
		var p := Vector3(r[0], 0.0, r[1] + IN)
		Kit.crag(n.tall, p, Vector3(r[2], r[3], r[4]), r[5])
		n.stands(p)
	for r: Array in [[-4.1, -5.2, 0.62, 0.75, 0.5], [2.35, -5.25, 0.55, 0.62, 0.45], [3.7, -4.3, 0.72, 0.62, 0.55], [-4.6, -3.6, 0.55, 0.75, 0.5], [-1.32, -5.0, 0.36, 0.42, 0.34]]:
		Kit.crag(n.kit, Vector3(r[0], -0.1, r[1] + IN), Vector3(r[2], r[3], r[4]), 2, 10)
	n.tall.glow = 0.0
	# On the ledges: ferns, vines let down on both sides of the water, orchids, and lights for the night.
	for r: Array in [[[-2.75, 0, -6.5], [[-1.55, 5.0, 0.9, 1.9], [-2.3, 5.05, 1.25, 2.6], [-3.4, 4.9, 1.2, 1.7]], [[-2.2, 4.95, 1.0, 1.0], [-3.5, 3.0, 1.45, 0.8]]],
			[[2.8, 0, -6.5], [[1.62, 4.8, 1.0, 2.3], [2.5, 4.9, 1.25, 1.5], [3.5, 4.8, 1.2, 2.4]], [[1.95, 4.85, 0.9, 0.9], [3.2, 2.9, 1.5, 0.9]]],
			[[-5.4, 0, -6.7], [[-4.9, 5.2, 1.3, 2.2], [-5.9, 5.2, 1.4, 1.6]], [[-5.2, 5.4, 0.8, 1.2]]],
			[[5.5, 0, -6.8], [[4.8, 5.4, 1.3, 1.8], [5.9, 5.4, 1.4, 2.5]], [[5.4, 5.6, 0.8, 1.2]]]]:
		var foot := Vector3(r[0][0], 0, r[0][2] + IN)
		for v: Array in r[1]:
			Kit.vine(fine.tall, Vector3(v[0], v[1], foot.z + v[2] + 0.1), v[3], v[3] > 2.0)
		for f: Array in r[2]:
			Kit.fern(fine.tall, Vector3(f[0], f[1], foot.z + f[2]), f[3], 7)
		fine.stands(foot)


## A tree with fine leaves that throws the shadow of a rougher one.
static func _tree(fine: Nature, shade: Nature, id: String, p: Vector3, turn: float, size: float, tint: Color, off: float) -> void:
	fine.put(id, p, turn, size, Nature.SINKS, tint, off)
	shade.put(id, p, turn, size, Nature.SINKS, tint, 0.13)


static func _trees(shore: Shore, n: Nature, fine: Nature, shade: Nature) -> void:
	for t: Array in [[0, 13, 1.35, 3], [0, 10, 1.30, 3], [15, 13, 1.35, 3], [15, 10, 1.30, 3], [0, 4, 1.25, 3], [15, 5, 1.25, 3]]:
		var p := shore.at(Vector2i(t[0], t[1] - 16))
		var trunk := p + Vector3({10: -2.5, 4: -1.7}.get(t[1], 0.0) if t[0] == 0 else 0.0, 0, -0.3 if t[0] == 0 and t[1] == 10 else 0.0)  # Out of the way of the basket on the rope.
		_tree(fine, shade, "broadleaf", trunk, 0.7 * (t[0] + t[1]), 1.32 * t[2] / 1.35, Color(0.72, 0.94, 0.86), 0.026)
		if t[0] == 0 and t[1] == 10:  # It reaches over the rope, and comes down far enough beyond it to see who sits on it.
			n.tall.stuff = "bark"
			n.tall.tube([trunk + Vector3(0.05, 2.4, 0), p + Vector3(-0.9, 3.9, 0.05), p + Vector3(0.65, 4.6, 0.1), p + Vector3(1.75, 3.5, 0.16), p + Vector3(2.0, 2.0, 0.2), p + Vector3(2.45, 1.62, 0.22), p + Vector3(3.15, 1.85, 0.12)], [0.12, 0.11, 0.10, 0.09, 0.08, 0.065, 0.02], Kit.BARK, 6, 18)
			n.tall.stuff = ""
			Kit.vine(fine.tall, p + Vector3(2.8, 1.72, 0.16), 0.7, true)
			Kit.crown(n.tall, p + Vector3(3.10, 1.95, 0.12), Vector3(0.42, 0.22, 0.40), 6, Kit.LEAF, 0.5)
		n.stands(p)
		var in_ := -signf(p.x)
		Kit.orchids(fine.tall, trunk + Vector3(in_ * 0.20, 1.75, 0.12), Vector3(in_, 0, 0.4), 1.15, 2, [Kit.ORCHID, Color("f2a7d0"), Color("f4ecd8")][(t[0] + t[1]) % 3])
		for i in 2:
			Kit.vine(fine.tall, trunk + Vector3(in_ * (0.7 + 0.5 * i), 2.15 * t[2], 0.75 - 1.3 * i), 1.0 + 0.7 * i, i == 1)
		fine.stands(p)
		shore.shade(Transform3D(Basis.IDENTITY, trunk), Vector2.ONE * 1.1, 0.7)
	for t: Array in [[3, 14, 1.0], [1, 6, 0.85], [14, 7, 0.95]]:
		var p := shore.at(Vector2i(t[0], t[1] - 16))
		_tree(fine, shade, "tree_fern", p, t[0] * 1.3, t[2], Color(0.85, 1.0, 0.92), 0.015)
		shore.shade(Transform3D(Basis.IDENTITY, p), Vector2.ONE * 0.7 * t[2], 0.6)
	# The forest behind, which goes on.
	for t: Array in [[-10.2, -4.0, 1.7, 3], [-11.0, 3.0, 1.55, 3], [10.8, -3.0, 1.7, 3], [10.9, 4.0, 1.55, 3], [-11.6, -12.0, 1.75, 4], [6.2, -11.8, 1.9, 4], [3.4, -13.6, 2.1, 4], [-11.0, -9.4, 1.8, 3], [11.4, -9.6, 1.7, 3]]:
		var p := Vector3(t[0], 0.0, t[1] + IN)
		p.y = maxf(0.0, shore.floor_at(p.x, p.z) - 0.1)
		if t[3] > 3:  # Seen over the top of the fall.
			_tree(fine, shade, "broadleaf", p, t[0], t[2] * 0.95, Color(0.66, 0.90, 0.84), 0.075)
			continue
		Kit.giant(n.tall, p, t[2], t[3], 0.1 * sin(t[0]))
		n.stands(p)


static func _fig(n: Nature, fine: Nature) -> void:
	var p := Vector3(6.0, 0.9, -14.6)
	Kit.fig(n.kit, p, Shore.BOUGH)
	Kit.fig_crown(n.tall, p)
	n.stands(p)
	Kit.orchids(fine.kit, p + Vector3(-0.22, 1.55, 0.20), Vector3(-0.8, 0, 0.9), 1.3, 3)
	Kit.orchids(fine.kit, p + Vector3(-0.28, 2.6, 0.12), Vector3(-1.0, 0, 0.5), 1.1, 2, Color("f2a7d0"))
	for x: float in [-1.5, 1.35]:
		Kit.orchids(fine.kit, Shore.BOUGH + Vector3(x, 0.10, 0.0), Vector3(0.2, 0, 1), 1.0, 2)
	for x: float in [-1.9, -0.75, 0.55, 1.7]:
		Kit.vine(fine.kit, Shore.BOUGH + Vector3(x, 0.05, 0.0), 0.9 + 0.35 * sin(x * 3.0), x < 0.0)


static func _on_the_water(shore: Shore, n: Nature, fine: Nature) -> void:
	var sunny := shore._over("water_dragon")
	n.kit.glow = -1.75
	Kit.crag(n.kit, sunny + Vector3(0, -1.75, 0), Vector3(1.05, 1.96, 0.78), 3, 12)
	Kit.crag(n.kit, Vector3(-3.35, -1.4, -17.75), Vector3(0.30, 1.52, 0.28), 2, 9)  # What the end of the log lies on.
	for r: Array in [[-3.85, -21.42, 0.78, 2.3, 0.52], [-1.22, -21.55, 0.66, 2.2, 0.42], [-2.5, -21.75, 0.9, 3.3, 0.5]]:  # Beside and behind the arch.
		Kit.crag(n.kit, Vector3(r[0], -1.4, r[1]), Vector3(r[2], r[3], r[4]), 3, 12)
	for f: Array in FrogModels.PLACES:  # What the stone frogs sit on.
		Kit.crag(n.kit, Vector3(f[0], -1.4, f[1]), Vector3(0.50, 1.80, 0.46), 2, 10)
	n.kit.glow = 0.0
	Kit.log(n.kit, Vector3(-5.35, 0.52, -18.45), Vector3(-3.25, 0.34, -17.75), 0.22)
	Kit.orchids(fine.kit, Vector3(-4.75, 0.72, -18.2), Vector3(0.2, 0, 1), 0.8, 2)
	var works := MeshKit.new(22)  # By itself, because River Mouth draws all of this as well.
	FrogModels.around(works)
	var light := shore._look.put(works, shore)
	(shore.get_parent() as Shore).details.append(light)
	light.set_meta("no_shadow", true)
	light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var afloat := MeshKit.new(21)
	afloat.keep_shape = true
	for p: Array in [[4.3, 0.1, 0.46], [-4.4, -1.5, 0.34], [3.2, 1.2, 0.30], [1.7, 2.55, 0.40], [2.05, 0.75, 0.62], [2.5, -1.2, 0.78], [-3.1, -0.9, 0.32], [2.4, 1.75, 0.24], [1.75, -2.6, 0.44], [3.95, -2.1, 0.62], [-4.1, -3.3, 0.55], [-2.2, -2.7, 0.36]]:  # Clear of where the kayaks come down.
		var at := Vector3(p[0], Shore.POOL_AT + 0.02, p[1] + IN)
		Kit.pad(afloat, at, p[2])
		if p[2] in [0.40, 0.30, 0.44, 0.36]:
			Kit.lily(afloat, at + Vector3(p[2] * 0.75, 0.02, p[2] * 0.6), 0.21, Color("f29ac4") if p[2] > 0.38 else Color("fbeef2"))
	var pads := shore._look.put(afloat, shore.floats)
	pads.set_meta("no_shadow", true)
	pads.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _floor(shore: Shore, n: Nature) -> void:
	for p: Array in [[5, 15], [5, 14], [4, 13], [4, 12], [3, 11], [2, 10], [2, 9], [6, 12]]:
		var at := shore.at(Vector2i(p[0], p[1] - 16))
		for i in 3:
			var a := n.rng.randf() * TAU
			var r := [0.0, 0.40, 0.42][i] as float
			n.small.glow = -1.75
			n.small.ball(at + Vector3(cos(a) * r, 0.0, sin(a) * r), Vector3([0.30, 0.13, 0.10][i], 0.05, [0.25, 0.12, 0.10][i]), n.small.vary(Color("a3ab98"), 0.03), 10, 4)
			n.small.glow = 0.0
	for i in 40:  # Ferns keep to the edges of the tiles, and out of the middle, where people walk.
		var t := Vector2i(n.rng.randi() % 16, n.rng.randi() % 12 + 3)
		var p := shore.at(Vector2i(t.x, t.y - 16))
		if p.y < 0.6 or t == Vector2i(2, 14):
			continue
		var shut := shore.is_blocked(p)
		var a := n.rng.randf() * TAU
		p += Vector3(cos(a), 0, sin(a)) * (0.18 if shut else 0.36)
		Kit.fern(n.small, p, n.rng.randf_range(0.65, 0.95) if shut else n.rng.randf_range(0.34, 0.5), 7 if shut else 5)
	for i in 26:
		var t := Vector2i(n.rng.randi() % 16, n.rng.randi() % 14 + 2)
		var p := shore.at(Vector2i(t.x, t.y - 16))
		if p.y > 0.0 and t.y != 12:  # Not on the stepping stones.
			n.small.tuft(p + Vector3(n.rng.randf_range(-0.42, 0.42), 0, n.rng.randf_range(-0.42, 0.42)), 6, 0.36, Color("4f7f4a"), Color("a9cc72"), 0.04)
	# Toadstools: at the feet of the trees, by the path, and on the ledges beside the water.
	for t: Array in [[-6.9, -2.1, 1.3, 5], [-6.8, -5.0, 1.3, 5], [6.9, -2.2, 1.3, 4], [6.8, -5.1, 1.4, 5], [5.35, -14.05, 1.2, 5], [-5.05, -5.95, 0.8, 3], [-2.95, -2.95, 0.7, 3], [-4.05, -4.05, 0.7, 3], [-6.9, -11.0, 1.2, 4], [3.05, -3.95, 0.7, 3], [4.05, -5.95, 0.8, 4]]:
		shore.tells("toadstools", Vector3(t[0], shore.floor_at(t[0], t[1]), t[1]), 0.2)
		Kit.toadstools(n.small, Vector3(t[0], shore.floor_at(t[0], t[1]) - 0.01, t[1]), t[2], t[3])
	for t: Array in [[-1.75, 3.1, -21.05, 1.0], [-3.4, 1.95, -21.0, 1.1], [1.9, 3.0, -21.1, 1.0], [-4.1, 0.62, -21.15, 0.9], [3.7, 0.5, -20.2, 0.9]]:
		Kit.toadstools(n.small, Vector3(t[0], t[1], t[2]), t[3], 4)
