class_name FishingModels
extends RefCounted
## What goes along to fish with: the rod off its foot, held in two hands, a small float and a small bucket. In metres.

const TIP := Vector3(0, 0.34, 1.95)  ## Of the rod, from where the front hand holds it. It points along +z.
const FAR_TIP := Vector3(0, 0.58, 2.85)  ## The same for the longer one.
const NET := 1.5  ## From the hand to the middle of the net.
const RIM := 0.165  ## How wide the bucket is at its water,
const DEEP := 0.20  ## and how high that stands.
const TALL := 0.27
const PAIL_RIM := 0.215  ## The wooden pail, which is wider and a little higher.
const PAIL_DEEP := 0.235
const PAIL_TALL := 0.31
const TUB := 1.45  ## How much wider than the pail the tub is.

static var _made := {}


static func _keep(id: String, draw: Callable) -> ArrayMesh:
	if not _made.has(id):
		var m := MeshKit.new(hash(id) % 1000)
		draw.call(m)
		_made[id] = m.mesh()
	return _made[id]


## The strong one is the longer one with copper wound round it.
static func rod(far := false, strong := false) -> ArrayMesh:
	return _keep("rod_strong" if strong else "rod_far" if far else "rod", func(m: MeshKit) -> void:
		var line := [Vector3(0, -0.10, -0.42), Vector3(0, 0, 0), Vector3(0, 0.15, 0.75), Vector3(0, 0.29, 1.45), TIP]
		if strong:
			for z: float in [0.42, 0.72, 1.45, 1.75, 2.30]:
				m.tube([Vector3(0, 0.19 * z, z), Vector3(0, 0.19 * z + 0.019, z + 0.10)], [0.033 - 0.006 * z, 0.032 - 0.006 * z], Color("c77f4e"), 9, 2)
		if far or strong:  # Two canes, with a rope wound round where they meet.
			line = [Vector3(0, -0.12, -0.52), Vector3(0, 0, 0), Vector3(0, 0.20, 1.05), Vector3(0, 0.42, 2.10), FAR_TIP]
			m.tube([Vector3(0, 0.17, 0.90), Vector3(0, 0.235, 1.22)], [0.030, 0.027], SeaCupModels.CORD, 8, 4)
			m.ball(FAR_TIP, Vector3.ONE * 0.016, SeaCupModels.BRICK, 7, 5)
		m.tube(line, [0.027, 0.025, 0.019, 0.013, 0.008], func(u: float, v: float, _p: Vector3) -> Color:
			var ring := absf(fposmod(v * 9.0, 1.0) - 0.5)
			return SeaCupModels.BAMBOO.lerp(Color("8f9a55"), 0.35 + 0.35 * sin(v * 9.0 + u * 3.0)).lerp(Color("7a5a35"), smoothstep(0.42, 0.47, ring)), 8, 30)
		m.tube([Vector3(0, -0.075, -0.32), Vector3(0, 0.02, 0.10)], [0.034, 0.032], SeaCupModels.CORD, 8, 3)  # Cord wound round the grip.
		for z: float in [-0.32, 0.10]:
			m.ball(Vector3(0, 0.02 if z > 0.0 else -0.075, z), Vector3(0.037, 0.037, 0.016), SeaCupModels.BRICK, 8, 6)
		if not far and not strong:
			m.ball(TIP, Vector3.ONE * 0.016, SeaCupModels.BRICK, 7, 5))


## A bag of knotted grass on a bent stick. Its handle comes from -z, and the middle of its mouth is at NET.
static func net() -> ArrayMesh:
	return _keep("net", func(m: MeshKit) -> void:
		var wood := Color("a67c4d")
		var grass := Color("d8c68a")
		m.tube([Vector3(0, 0, -0.35), Vector3(0, 0.01, 0.5), Vector3(0, 0, NET - 0.19)], [0.020, 0.018, 0.016], wood, 8, 10)
		m.tube([Vector3(0, 0, NET - 0.32), Vector3(0, 0, NET - 0.17)], [0.024, 0.024], SeaCupModels.CORD, 8, 2)
		var ring := range(17).map(func(i: int) -> Vector3: return Vector3(sin(i * TAU / 16.0) * 0.19, 0, NET - cos(i * TAU / 16.0) * 0.19))
		m.tube(ring, ring.map(func(_p: Vector3) -> float: return 0.012), wood, 6, 32)
		var at := func(a: float, k: float) -> Vector3:  # Down the bag, from the mouth to the bottom.
			var r := 0.185 * cos(k * 1.35)
			return Vector3(sin(a) * r, -0.20 * sin(k * PI * 0.5), NET - cos(a) * r)
		for i in 12:
			var a := TAU * i / 12.0
			for way: float in [-1.0, 1.0]:  # Two rounds of threads that lean across each other are knots enough.
				var thread := range(6).map(func(n: int) -> Vector3: return at.call(a + way * n * 0.16, n / 5.0))
				m.tube(thread, thread.map(func(_p: Vector3) -> float: return 0.0042), grass, 4, 6))


## It sits in the water at 0, half in and half out.
static func float_() -> ArrayMesh:
	return _keep("float", func(m: MeshKit) -> void:
		m.surf(14, 12, func(u: float, v: float) -> Vector3:
			var r := sin(v * PI) * (0.60 + 0.40 * v) * 0.075
			return Vector3(cos(u * TAU) * r, 0.10 - v * 0.17, sin(u * TAU) * r),
			func(_u: float, v: float, _p: Vector3) -> Color: return SeaCupModels.BRICK if v < 0.42 else (SeaCupModels.CREAM if v < 0.60 else SeaCupModels.GLAZE), true)
		m.tube([Vector3(0, 0.09, 0), Vector3(0, 0.19, 0)], [0.010, 0.007], SeaCupModels.CREAM, 6, 1))


## Glazed like the cup, with a cream rim, a clay foot and a rope to carry it by.
static func bucket() -> ArrayMesh:
	return _keep("bucket", func(m: MeshKit) -> void:
		var shape := [Vector2(0.0, 0.012), Vector2(0.125, 0.012), Vector2(0.135, 0.0), Vector2(0.143, 0.03), Vector2(0.168, 0.13), Vector2(0.186, 0.235), Vector2(0.196, 0.262), Vector2(0.188, TALL), Vector2(0.174, 0.258), Vector2(0.168, 0.20),
			Vector2(0.140, 0.05), Vector2(0.0, 0.035)]
		m.surf(30, 33, func(u: float, v: float) -> Vector3:
			var p := SeaCupModels._along(shape, v * 11.0)
			var by_hand := 1.0 + 0.010 * sin(u * TAU * 2.0 + 0.6)
			return Vector3(cos(u * TAU) * p.x * by_hand, p.y, sin(u * TAU) * p.x * by_hand),
			func(_u: float, v: float, p: Vector3) -> Color:
				if v < 0.275:
					return Color("dcc09a")
				return SeaCupModels.CREAM if v > 0.5 or p.y > 0.232 else SeaCupModels.GLAZE.lerp(Color("4f8791"), smoothstep(0.16, 0.03, p.y) * 0.5), true)
		for s: float in [-1.0, 1.0]:
			m.ball(Vector3(s * 0.196, 0.215, 0), Vector3(0.022, 0.026, 0.026), SeaCupModels.BRICK, 9, 7)
		m.tube([Vector3(-0.20, 0.22, 0), Vector3(-0.17, 0.35, 0.03), Vector3(0, 0.43, 0.05), Vector3(0.17, 0.35, 0.03), Vector3(0.20, 0.22, 0)], [0.012, 0.012, 0.012, 0.012, 0.012], SeaCupModels.CORD, 6, 16))


## Staves of the player's own planks with two copper hoops round them. Two staves are longer and hold the rope.
static func pail() -> ArrayMesh:
	return _keep("pail", func(m: MeshKit) -> void: _pail(m, Vector3.ZERO, 1.0))


const STAVES := 14


static func _pail(m: MeshKit, at: Vector3, k: float) -> void:
	var woods := [Color("b98a55"), Color("a97a48"), Color("c49a64"), Color("9f7143")]
	for i in STAVES:
		var ear := i % 7 == 0
		var mid := TAU * i / STAVES
		var half := TAU / STAVES * 0.47
		var high := PAIL_TALL + (0.055 if ear else 0.004 * sin(i * 2.3))
		var wood: Color = woods[(i * 5) % 4]
		var shape := [Vector2(0.168, 0.0), Vector2(0.206, high * 0.55), Vector2(0.232, high), Vector2(0.214, high + 0.002), Vector2(0.190, high * 0.55), Vector2(0.150, 0.02)]
		m.surf(4, 15, func(u: float, v: float) -> Vector3:
			var p := SeaCupModels._along(shape, v * 5.0)
			var a := mid + (0.5 - u) * 2.0 * half
			return at + Vector3(cos(a) * p.x, p.y, sin(a) * p.x) * k,
			func(u: float, _v: float, p: Vector3) -> Color:
				var grain := 0.06 * sin((p.y - at.y) / k * 38.0 + i * 1.7 + u * 5.0)
				return wood.lightened(maxf(0.0, grain)).darkened(maxf(0.0, -grain) + 0.18 * smoothstep(0.32, 0.5, absf(u - 0.5))))
	for hoop: Array in [[0.055, 0.1765], [0.235, 0.2215]]:
		m.surf(28, 4, func(u: float, v: float) -> Vector3:
			var way := v * TAU
			var r: float = hoop[1] + 0.006 * cos(way)
			return at + Vector3(cos(-u * TAU) * r, hoop[0] - 0.014 * sin(way), sin(-u * TAU) * r) * k,
			func(_u: float, _v: float, _p: Vector3) -> Color: return Color("c77f4e"), true)
	m.surf(20, 1, func(u: float, v: float) -> Vector3: return at + Vector3(cos(u * TAU) * v * 0.172, 0.022, sin(u * TAU) * v * 0.172) * k, Color("8f6840"), true, false)
	for s: float in [-1.0, 1.0]:
		m.ball(at + Vector3(s * 0.236, 0.333, 0) * k, Vector3(0.018, 0.020, 0.020) * k, SeaCupModels.CORD, 8, 6)
	m.tube([Vector3(-0.236, 0.333, 0), Vector3(-0.21, 0.44, 0.03), Vector3(0, 0.52, 0.05), Vector3(0.21, 0.44, 0.03), Vector3(0.236, 0.333, 0)].map(func(p: Vector3) -> Vector3: return at + p * k), [0.012 * k, 0.012 * k, 0.012 * k, 0.012 * k, 0.012 * k], SeaCupModels.CORD, 6, 16)


static func water() -> ArrayMesh:
	return _keep("water", func(m: MeshKit) -> void:
		m.surf(24, 4, func(u: float, v: float) -> Vector3: return Vector3(cos(u * TAU) * v * RIM, 0, sin(u * TAU) * v * RIM),
			func(_u: float, v: float, _p: Vector3) -> Color: return Color("2f8f98").lerp(Color("8fd3d0"), smoothstep(0.72, 1.0, v) * 0.7), true, false))


## For the satchel: the rod over the bucket.
static func together(with_pail := false) -> ArrayMesh:
	return _keep("together_pail" if with_pail else "together", func(m: MeshKit) -> void:
		m.tube([Vector3(-0.62, 0.02, 0.10), Vector3(-0.1, 0.55, 0.12), Vector3(0.45, 1.02, 0.10), Vector3(0.72, 1.12, 0.10)], [0.040, 0.034, 0.024, 0.016], SeaCupModels.BAMBOO, 8, 16)
		m.tube([Vector3(-0.62, 0.02, 0.10), Vector3(-0.36, 0.29, 0.11)], [0.052, 0.050], SeaCupModels.CORD, 8, 2)
		m.tube([Vector3(0.72, 1.12, 0.10), Vector3(0.74, 0.62, 0.12)], [0.008, 0.008], SeaCupModels.CORD, 5, 1)
		m.ball(Vector3(0.74, 0.55, 0.12), Vector3(0.075, 0.085, 0.075), SeaCupModels.BRICK, 12, 9)
		if with_pail:
			_pail(m, Vector3(0.18, 0, -0.12), 1.5)
			m.surf(24, 1, func(u: float, v: float) -> Vector3: return Vector3(0.18 + cos(u * TAU) * v * 0.30, 0.36, -0.12 + sin(u * TAU) * v * 0.30), Color("2f8f98"), true, false)
			return
		m.surf(24, 8, func(u: float, v: float) -> Vector3:
			var r := lerpf(0.24, 0.33, v)
			return Vector3(0.18 + cos(u * TAU) * r, v * 0.44, -0.12 + sin(u * TAU) * r),
			func(_u: float, v: float, _p: Vector3) -> Color: return SeaCupModels.CREAM if v > 0.84 else (Color("dcc09a") if v < 0.1 else SeaCupModels.GLAZE), true)
		m.surf(24, 1, func(u: float, v: float) -> Vector3: return Vector3(0.18 + cos(u * TAU) * v * 0.30, 0.38, -0.12 + sin(u * TAU) * v * 0.30), Color("2f8f98"), true, false))


## Wet weed round somebody long, in the measures of look/fish_kit.gd: two loose turns, with ends that hang.
static func weed() -> ArrayMesh:
	return _keep("weed", func(m: MeshKit) -> void:
		for band: Array in [[0.026, 0.0300, 0.0195, 0.3], [-0.004, 0.0290, 0.0180, -0.2], [-0.034, 0.0225, 0.0140, 0.35]]:
			var path := []
			for i in 9:
				var a := TAU * i / 8.0
				path.append(Vector3(sin(a) * float(band[2]), cos(a) * float(band[1]), float(band[0]) + float(band[3]) * 0.02 * cos(a)))
			m.tube(path, path.map(func(p: Vector3) -> float: return 0.0030 + 0.0009 * sin(p.y * 260.0)), Color("4f6b3a") if band[0] > 0.0 else Color("5f7a3c"), 5, 14)
			m.tube([Vector3(band[2] * 0.7, -band[1] * 0.75, band[0]), Vector3(band[2] * 0.95, -band[1] - 0.010, band[0] + 0.004), Vector3(band[2] * 0.8, -band[1] - 0.021, band[0] - 0.002)], [0.0028, 0.0036, 0.0010], Color("6c8442"), 5, 3))


## The bucket with water in it and those who are in it, as a node. fill() puts them in, and stir() moves them.
class Bucket extends Node3D:
	var look: Look
	var folk: Array[Animal] = []
	var size := 0  ## 0 the small bucket, 1 the pail, 2 the tub.
	var _t := 0.0
	var _made_of: Array[Node3D] = []

	func _init(with: Look) -> void:
		look = with
		_build()

	func _build() -> void:
		for each in _made_of:
			each.queue_free()
		_made_of = [look.put_mesh(FishingModels.pail() if size > 0 else FishingModels.bucket(), self), look.put_mesh(FishingModels.water(), self, Vector3(0, deep(), 0), false)]
		if size > 0:
			_made_of[1].scale = Vector3(PAIL_RIM / RIM * 0.96, 1.0, PAIL_RIM / RIM * 0.96) * _wide()
			_made_of[0].scale = _wide()

	func _wide() -> Vector3:
		return Vector3(TUB, 1.0, TUB) if size == 2 else Vector3.ONE

	func deep() -> float:
		return PAIL_DEEP if size > 0 else DEEP

	func tall() -> float:
		return PAIL_TALL if size > 0 else TALL

	func fill(fish: Array, size_ := 0) -> void:
		if size_ != size:
			size = size_
			_build()
		for one in folk:
			one.queue_free()
		folk.clear()
		for f: Dictionary in fish:
			if folk.size() < [Fishing.ROOM, Fishing.PAIL_ROOM, Fishing.TUB_ROOM][size] and Fishing.is_fish(f.id):
				var one := Animal.make(look, f.id)
				one.play("go")
				one.scale = Vector3.ONE * clampf(float(f.cm) * 0.006, 0.13, 0.24) / FishKit.UNIT
				add_child(one)
				folk.append(one)
		stir(0.0)

	## Round and round, with their backs just out of the water, so that they can be seen from above.
	func stir(dt: float) -> void:
		_t += dt
		for i in folk.size():
			var a := _t * (0.55 + 0.08 * i) + i * TAU / folk.size()
			var r: float = [0.088, 0.128, 0.200 if i % 2 == 0 else 0.115][size]
			folk[i].position = Vector3(cos(a) * r, deep() + 0.004 * sin(_t * 1.3 + i), sin(a) * r)
			folk[i].rotation.y = atan2(-sin(a), cos(a))
			folk[i].pace = 0.1
			folk[i].step(dt)
