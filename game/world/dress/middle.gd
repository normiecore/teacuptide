extends RefCounted
## The green hollow where every path on the island comes out: a very old fig, flat stones in a ring, a signpost, and a
## round door in the bank. The banks are thick with fern and flowers, and the middle is worn bare by sitting about.

const Kit := preload("res://look/models/middle_models.gd")
const Rope := preload("res://look/models/rope_models.gd")
const ROPE_WAY := Vector3(-0.88, 0, -0.475)  ## Over the hill to the Green Pool.
const Pool := preload("res://look/models/pool_models.gd")
const IN := -39.5  ## Row 0 of this place is this far in, in the landing's space.
const RING := Vector3(-0.5, 1.65, -31.4)
const FIG := Vector3(-2.5, 0, -36.45)
const DOOR := Vector3(6.28, 2.56, -32.66)
const DOOR_OUT := Vector3(-0.72, 0.0, 0.694)  ## Turned a little towards whoever comes over the saddle, so that it is seen for a door.
## The fig's limbs: the way each goes, how far, and how much higher than the fork it ends.
const LIMBS := [[0.35, 2.35, 1.35], [1.25, 2.55, 0.95], [2.35, 2.45, 1.15], [3.45, 2.35, 1.45], [4.6, 2.0, 1.75], [5.6, 2.2, 1.6]]
## For animals: see grass_shoulder.gd.
const SEATS := {"middle": [["bough", Vector3(-1.75, 5.02, -34.55), 0.3], ["rock", Vector3(-2.5, 1.98, -30.5), 0.9], ["rock", Vector3(1.5, 1.98, -30.5), -0.7],
	["flowers", Vector3(-5.4, 2.70, -29.2), 0.5], ["flowers", Vector3(3.4, 2.35, -35.0), -0.3], ["post", Vector3(0.55, 4.36, -33.48), 0.2]]}


static func dress(shore: Shore, n: Nature) -> void:
	for m: MeshKit in [n.kit, n.tall, n.small]:
		m.keep_shape = true  # Drawn as smooth as it needs to be.
	var thin := Nature.new(shore, 31)  # What sinks out of the way and is too small or too fine to throw a shadow.
	thin.tall.keep_shape = true
	_fig(shore, n, thin)
	await Cover.breath()
	_middle(shore, n)
	_burrow(shore, n)
	var at := shore.at(shore.spot("rope")) + Vector3(-0.42, 0, -0.30)
	at.y = shore.floor_at(at.x, at.z) + 0.3  # The ground rises under the basket, so the post stands taller.
	shore.extras["rope"] = [at, ROPE_WAY]
	Rope.post(n.kit, at, ROPE_WAY)
	await Cover.breath()
	_rims(shore, n, thin)
	var low := thin.finish(shore._look)[Nature.SINKS]
	low.set_meta("no_shadow", true)
	low.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shore.add_child(low)
	if not Shore.bare:
		await Cover.breath()
		_green(shore, n)


static func _fig(shore: Shore, n: Nature, thin: Nature) -> void:
	var p := Vector3(FIG.x, shore.floor_at(FIG.x, FIG.z), FIG.z)
	var fork := p + Vector3(0.05, 2.60, 0)
	Kit.fig_trunk(n.tall, p, shore.floor_at)
	Kit.fig_limbs(n.tall, p, LIMBS)
	for i in LIMBS.size():
		var l: Array = LIMBS[i]
		var out := Vector3(cos(l[0]), 0, sin(l[0]))
		var tip: Vector3 = fork + out * l[1] + Vector3(0, l[2] + 0.05, 0)
		Pool.crown(n.tall, tip, Vector3(1.35, 0.62, 1.25), 7, Kit.LEAF, 0.42)
		Pool.crown(n.tall, fork + out.rotated(Vector3.UP, 0.42) * l[1] * 0.72 + Vector3(0, l[2] + 0.55, 0), Vector3(1.25, 0.60, 1.20), 7, Kit.LEAF.lightened(0.04), 0.52)
	for i in 4:
		var a := i * TAU / 4.0 + 0.5
		Pool.crown(n.tall, fork + Vector3(cos(a) * 0.85, 2.55 + 0.12 * sin(i * 2.0), sin(a) * 0.80), Vector3(1.20, 0.62, 1.15), 7, Kit.LEAF.lightened(0.07), 0.62)
	Pool.crown(n.tall, fork + Vector3(0, 3.0, 0), Vector3(1.05, 0.55, 1.0), 7, Kit.LEAF.lightened(0.10), 0.70)
	# Roots let down all round, thickest under the limbs. Over a path they stop well above anybody's hat.
	for i in 38:
		var l: Array = LIMBS[i % LIMBS.size()]
		var a: float = l[0] + n.rng.randf_range(-0.42, 0.42)
		var far: float = n.rng.randf_range(0.42, 1.12) * l[1]
		var top := fork + Vector3(cos(a) * far, l[2] * (0.62 + 0.30 * far / l[1]) - 0.02, sin(a) * far)
		var low := shore.floor_at(top.x, top.z)
		var lands: bool = shore.kinds.get(Shore.tile_under(top.x, top.z), "") == "great_fig" and i % 3 != 0
		Kit.hanging_root(thin.tall, top, top.y - low + 0.08 if lands else minf(top.y - low - 1.55, n.rng.randf_range(0.7, 1.9)), lands)
	n.stands(p)
	thin.stands(p)
	shore.shade(Transform3D(Basis.IDENTITY, p), Vector2(1.7, 1.6), 0.7)


static func _middle(shore: Shore, n: Nature) -> void:
	Kit.worn_round(n.small, RING, 1.55)
	var fire := Vector3(RING.x, shore.floor_at(RING.x, RING.z), RING.z)
	CampfireModels.ring(n.kit, fire)
	shore.shade(Transform3D(Basis.IDENTITY, fire), Vector2(0.85, 0.80), 0.7)
	for t: Array in Middle.STONES:
		var p := shore.at(Vector2i(t[0], t[1]) + shore._origin)
		var turn := atan2(p.x - RING.x, p.z - RING.z)
		Kit.seat(n.kit, p, Vector2(n.rng.randf_range(0.42, 0.47), n.rng.randf_range(0.33, 0.38)), n.rng.randf_range(0.31, 0.37), turn)
		shore.shade(Transform3D(Basis(Vector3.UP, turn), p), Vector2(0.62, 0.52), 0.75)
	var sign_at := shore.at(Vector2i(8, 6) + shore._origin)
	Kit.signpost(n.tall, sign_at, [2.05, 0.10, -2.55, -0.65])
	n.stands(sign_at)
	shore.shade(Transform3D(Basis.IDENTITY, sign_at), Vector2(0.30, 0.30), 0.8)
	# The ways people come. The two at the back give out among the ferns.
	var floor_at := shore.floor_at
	Kit.trodden(n.small, [Vector2(-0.6, -30.2), Vector2(-0.4, -28.6), Vector2(-0.7, -27.0), Vector2(-1.0, -25.4), Vector2(-0.9, -24.2)], 0.85, floor_at, Vector2(0, 0))
	Kit.trodden(n.small, [Vector2(0.7, -31.5), Vector2(2.2, -31.7), Vector2(3.8, -32.2), Vector2(4.95, -32.45)], 0.72, floor_at, Vector2(0, 0))
	Kit.trodden(n.small, [Vector2(-1.4, -32.3), Vector2(-2.5, -33.0), Vector2(-3.5, -33.5)], 0.62, floor_at)
	Kit.trodden(n.small, [Vector2(0.4, -32.2), Vector2(1.5, -33.4), Vector2(2.4, -34.4)], 0.62, floor_at)
	for s: Array in [[-0.75, -29.7, 0.27], [-0.35, -29.0, 0.24], [-0.68, -28.25, 0.27], [-0.4, -27.5, 0.23], [-0.85, -26.75, 0.27], [-0.72, -25.95, 0.24], [-1.12, -25.2, 0.26], [-0.8, -24.5, 0.25],
			[1.45, -31.45, 0.25], [2.2, -31.85, 0.23], [3.0, -31.65, 0.27], [3.75, -32.1, 0.24], [4.55, -31.95, 0.25],
			[-1.75, -32.6, 0.24], [-2.5, -33.25, 0.25], [-3.35, -33.65, 0.22], [-4.1, -34.35, 0.20], [-4.75, -35.2, 0.16],
			[0.95, -32.65, 0.23], [1.55, -33.5, 0.25], [2.2, -34.1, 0.22], [2.7, -34.9, 0.20], [3.25, -35.75, 0.16]]:
		Kit.flagstone(n.small, Vector3(s[0], shore.floor_at(s[0], s[1]), s[1]), s[2])


static func _burrow(shore: Shore, n: Nature) -> void:
	var floor_y := shore.at(shore.spot("burrow")).y
	Kit.burrow(n.kit, DOOR, DOOR_OUT, 0.76, floor_y)
	shore.extras["round:hill"] = [DOOR, 1.0]
	Kit.mat(n.small, Vector3(DOOR.x, floor_y + 0.01, DOOR.z) + DOOR_OUT * 0.80, DOOR_OUT)
	Kit.stovepipe(n.kit, Vector3(7.25, 4.05, -33.35))
	Kit.mound(n.kit, shore.at(Vector2i(12, 6) + shore._origin))
	shore.shade(Transform3D(Basis.IDENTITY, shore.at(Vector2i(12, 6) + shore._origin)), Vector2(0.75, 0.70), 0.7)
	var post := Vector3(5.25, 0, -33.45)
	post.y = shore.floor_at(post.x, post.z)
	var light := Kit.lamp_post(n.kit, post, Vector3(0.45, 0, 0.89))
	shore.extras["lights"] = [Vector4(light.x, light.y, light.z, 0.55), Vector4(DOOR.x - 0.5, DOOR.y + 0.2, DOOR.z + 0.4, 0.35)]
	for h: Array in [[1, 7, Vector3(0.93, 0, 0.36), 0.36, false], [9, 1, Vector3(-0.15, 0, 0.99), 0.38, true], [3, 13, Vector3(0.45, 0, 0.89), 0.34, false]]:
		var p := shore.at(Vector2i(h[0], h[1]) + shore._origin) + (h[2] as Vector3) * 0.22
		Kit.shut_hole(n.kit, Vector3(p.x, shore.floor_at(p.x, p.z) + h[3] * 0.80, p.z), h[2], h[3], h[4])


static func _rims(shore: Shore, n: Nature, thin: Nature) -> void:
	for t: Array in Middle.TREES:
		var p := shore.at(Vector2i(t[0], t[1]) + shore._origin)
		n.put(t[2], p, t[0] * 1.7 + t[1], t[3], Nature.SINKS, Color(0.94, 1.0, 0.86), 0.075 if t[0] < 8 else 0.045)
	for t: Array in Middle.BUSHES:
		var p := shore.at(Vector2i(t[0], t[1]) + shore._origin)
		if (t[2] as String).begins_with("shrub"):
			thin.put(t[2], p, t[0] * 2.1, t[3], Nature.SINKS, Color.WHITE, 0.026)
		else:
			thin.put_wild(t[2], 2, Transform3D(Basis(Vector3.UP, t[0] * 2.1).scaled(Vector3.ONE * t[3]), p), 0.015, false)
	for r: Array in [["rock_mid_a", 3, 7, 0.75]]:
		n.put(r[0], shore.at(Vector2i(r[1], r[2]) + shore._origin), r[1] * 1.3, r[3], Nature.STANDS, Color(1, 1, 0.95), 0.015)


## Everything low: ferns and flowers in drifts along the banks, and a few in the grass below.
static func _green(shore: Shore, n: Nature) -> void:
	var m := n.small
	m.glow = Kit.MATT  # Wet-looking grass glints white.
	var colours := [Color("fbf3e2"), Color("f6c84c"), Color("fbf3e2"), Color("c78bd6"), Color("f2a0a8")]
	for i in 130:  # Ferns, thickest at the back and on the left, where the fig's shade is.
		var p := Vector3(n.rng.randf_range(-7.8, 7.8), 0, IN + n.rng.randf_range(-0.3, 15.0))
		if not _may_grow(shore, p, 0.55) or shore.floor_at(p.x, p.z) < 1.9 or _drift(p) < -0.05:
			continue
		n.put(["fern_a", "fern_b"][i % 2], p, n.rng.randf() * TAU, n.rng.randf_range(0.55, 0.95), Nature.SMALL, Color.WHITE.lerp(Color(0.92, 1.0, 0.80), n.rng.randf()), 0.075)
	for i in 260:  # Long grass over every lip.
		var p := Vector3(n.rng.randf_range(-7.9, 7.9), 0, IN + n.rng.randf_range(-0.4, 15.4))
		p.y = shore.floor_at(p.x, p.z)
		if not _may_grow(shore, p, 0.30) or p.y < 1.9 and n.rng.randf() < 0.72:
			continue
		var tall := n.rng.randf_range(0.20, 0.42) if p.y > 1.9 else n.rng.randf_range(0.12, 0.20)
		m.tuft(p - Vector3(0, 0.02, 0), 6, tall, Color("6f8a48"), m.vary(Color("c3c878"), 0.05), 0.030, 0.75)
	for i in 34:
		var p := Vector3(n.rng.randf_range(-7.6, 7.6), 0, IN + n.rng.randf_range(0.0, 15.0))
		if not _may_grow(shore, p, 0.45) or _drift(p + Vector3(3, 0, 5)) < -0.15:
			continue
		m.glow = 0.0
		Kit.flowers(m, p, n.rng.randi_range(3, 6), colours[(roundi(p.x * 0.35 + p.z * 0.5) % 5 + 5) % 5], shore.floor_at)
	n.scatter(["rock_small_a", "rock_small_b", "rock_small_c"], 15, Rect2(-7.8, IN, 15.6, 15), func(p: Vector3) -> bool: return p.y > 1.9 and _may_grow(shore, p, 0.5), Vector2(0.5, 1.1), Nature.SMALL, true)
	m.glow = Kit.MATT
	for i in 46:  # Where this hollow and the next lie against each other, and along the back, no edge shows.
		var x := n.rng.randf_range(-7.9, 7.9)
		var z := -23.95 if i % 2 else IN - 0.42
		if absf(x + 0.9) > 0.7:
			m.tuft(Vector3(x, shore.floor_at(x, z) - 0.04, z + n.rng.randf_range(-0.15, 0.1)), 7, n.rng.randf_range(0.28, 0.5), Color("6f8a48"), m.vary(Color("c3c878"), 0.05), 0.036, 1.0)
	m.glow = 0.0
	for t: Array in [[-3.95, -35.2, 0.8, 4], [-1.15, -35.55, 0.7, 3], [-6.1, -31.2, 0.8, 4]]:
		Pool.toadstools(m, Vector3(t[0], shore.floor_at(t[0], t[1]) - 0.01, t[1]), t[2], t[3])


## Plants come in drifts: above 0 is where they are thick.
static func _drift(p: Vector3) -> float:
	return sin(p.x * 0.9 + 1.3) * cos(p.z * 0.8) + 0.4 * sin(p.x * 0.4 - p.z * 0.7) + 0.35 * smoothstep(-32.0, -38.0, p.z)


## Whether something low may grow at a point: not on the ways, among the stones, at the door, or where something lies.
static func _may_grow(shore: Shore, p: Vector3, room: float) -> bool:
	var q := Vector2(p.x, p.z)
	if q.distance_to(Vector2(RING.x, RING.z)) < 2.0 + room * 0.5 or q.distance_to(Vector2(DOOR.x, DOOR.z)) < 1.5 + room * 0.3:
		return false
	for way: Array in [[Vector2(-0.6, -30), Vector2(-0.5, -27)], [Vector2(-0.5, -27), Vector2(-1.0, -23.8)], [Vector2(0, -31.5), Vector2(5.6, -32.2)], [Vector2(-1.4, -32.3), Vector2(-4.6, -34.6)], [Vector2(0.4, -32.2), Vector2(3.0, -35.4)]]:
		if Geometry2D.get_closest_point_to_segment(q, way[0], way[1]).distance_to(q) < 0.42 + room * 0.4:
			return false
	for what: String in Shore.SPOTS.middle:
		for t: Array in (Shore.SPOTS.middle.pickups if what == "pickups" else [Shore.SPOTS.middle[what]]):
			if q.distance_to(Vector2(t[0] - 7.5, t[1] + IN)) < 0.35 + room * 0.6:
				return false
	var kind: String = shore.kinds.get(Shore.tile_under(p.x, p.z), "-")
	return kind not in ["mound", "signpost", "stone_seat", "great_fig", "rock"]
