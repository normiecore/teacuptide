class_name LumpModels
extends RefCounted
## What the sea has made round a find (core/sea_finds.gd): a lump of sand, barnacles and weed. ashore() lies at the water's
## edge and small() is its picture. A Crust lies over one find of any shape at the workbench and goes where it is rubbed.
##
##   var crust := LumpModels.Crust.over(find_mesh, it, game.look)   # `it` is SeaFinds.lump(sim)
##   beside_the_find.add_child(crust)                               # same place, turn and size as the find's own mesh
##   crust.show_rubbed(it.rubbed, true)                             # as it was left; without `true` the sand sinks away
##   crust.cell_on(from, way)                                       # the square a finger is on, or -1
##   crust.bit(i)                                                   # a barnacle or weed of SeaFinds.bits(it), or null
##   crust.drop_all()                                               # the rest falls off, back and all
##
## The side with the squares looks along +z and a little up (LEAN), the way the bench is looked at. A square is as wide as
## the lump is at that height, so all of them lie on it and none beside it.

const LEAN := 0.34  ## How far down the bench is looked at, in radians. See _to_bench in play/home/craft.gd.
const SAND := Color("b89a72")
const MUD := Color("7c6a55")
const WEED := Color("6f7f4b")
const NU := 56
const NV := 36
const LEVELS := 24  ## At so many heights it is known how wide the lump is.

static var _made := {}
static var _shader: Shader


## A lump half a metre across, with a corner of whatever is in it showing.
static func ashore() -> ArrayMesh:
	if not _made.has("ashore"):
		_made.ashore = _lump(Vector3(0.235, 0.190, 0.200), 40, 26, 16, 6)
	return _made.ashore


## The same, rounder and with less to draw, for the hand and the satchel.
static func small() -> ArrayMesh:
	if not _made.has("small"):
		_made.small = _lump(Vector3(0.200, 0.185, 0.185), 30, 18, 12, 4)
	return _made.small


## The large one, for both arms: 0.8 across, with the end of something long standing out of it.
static func big() -> ArrayMesh:
	if not _made.has("big"):
		_made.big = _lump(Vector3(0.360, 0.255, 0.300), 40, 26, 14, 7, 1.45)
	return _made.big


static func _lump(half: Vector3, nu: int, nv: int, families: int, weeds: int, coarse := 1.0) -> ArrayMesh:
	var m := MeshKit.new(9)
	m.keep_shape = true
	var where := func(d: Vector3) -> Vector3:
		var p := Vector3(0, half.y * 0.86, 0) + d * half * (1.0 + 0.055 * _n(d) * (1.0 - 0.7 * smoothstep(0.5, 1.0, d.y)) + 0.07 * sin(d.x * 2.3 + 0.7))
		var low := smoothstep(half.y * 0.8, 0.0, p.y)
		p.x *= 1.0 + 0.22 * low
		p.z *= 1.0 + 0.22 * low
		p.y = maxf(p.y, -0.02)
		return p
	m.stuff = "soil"
	m.surf(nu, nv, func(u: float, v: float) -> Vector3: return where.call(_way(u, v)),
			func(u: float, v: float, _p: Vector3) -> Color: return _sandy(_way(u, v)), true)
	_fine(m)
	var r := RandomNumberGenerator.new()
	r.seed = 41
	m.stuff = "stone"
	for g in families:
		var y := lerpf(-0.35, 0.92, fposmod(g * 0.618 + 0.3, 1.0))
		var a := g * 2.4 + r.randf() * 0.6
		var middle := Vector3(cos(a) * sqrt(1 - y * y), y, sin(a) * sqrt(1 - y * y))
		if middle.dot(CORNER) > 0.80:
			continue
		for i in r.randi_range(3, 5 if coarse == 1.0 else 4):
			var d := (middle + Vector3(r.randf_range(-1, 1), r.randf_range(-1, 1), r.randf_range(-1, 1)) * 0.20).normalized()
			_barnacle(m, where.call(d) - d * 0.004, (d + Vector3(0, 0.1, 0)).normalized(), r.randf_range(0.015, 0.028) * coarse, r)
	if coarse > 1.0:
		_end(m, where)
	else:
		_corner(m, where)
	m.stuff = "water_weed"
	for i in weeds:
		var a := 0.5 + i * TAU / weeds + r.randf() * 0.5
		var d := Vector3(cos(a) * 0.7, r.randf_range(0.2, 0.7), sin(a) * 0.7).normalized()
		if d.dot(CORNER.normalized()) > 0.7:
			continue
		_strands(m, where.call(d), Vector3(d.x, 0, d.z).normalized(), r.randf_range(0.10, 0.17) * coarse, 3, r)
	return m.mesh()


## The end of a stout beam with a brass cap, slanting up out of the sand, with a ring of barnacles where it goes in. It may be
## the bar of an anchor or the arm of somebody: nobody can tell yet.
static func _end(m: MeshKit, where: Callable) -> void:
	var out := CORNER.normalized()
	var at: Vector3 = where.call(out)
	var way := Vector3(0.62, 0.66, 0.42).normalized()
	m.stuff = "wood"
	m.tube([at - way * 0.12, at + way * 0.07, at + way * 0.20], [0.066, 0.060, 0.055], func(u: float, _v: float, p: Vector3) -> Color: return Color("9a6a48").darkened(0.10 + 0.12 * sin(u * 44.0 + 2.0 * sin(p.y * 20.0))), 14, 6)
	m.stuff = "smooth"
	m.tube([at + way * 0.170, at + way * 0.180, at + way * 0.250, at + way * 0.262], [0.060, 0.068, 0.066, 0.050], Color("e8a63c"), 16, 6)
	m.tube([at + way * 0.090, at + way * 0.112], [0.068, 0.068], Color("e8a63c"), 16, 1)
	m.stuff = "stone"
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var side := way.cross(Vector3.UP).normalized()
	for i in 5:
		var a := 0.5 + i * 1.18
		var o := side * cos(a) + side.cross(way) * sin(a)
		_barnacle(m, at + way * (0.022 + 0.012 * (i % 2)) + o * 0.060, (o + way * 0.35).normalized(), r.randf_range(0.022, 0.034), r)


## A round window with a brass rim, mostly still in the sand.
static func _corner(m: MeshKit, where: Callable) -> void:
	var out := CORNER.normalized()
	var n := (out + Vector3(-0.12, 0.42, 0.10)).normalized()  # Its lower edge is in deeper than the upper.
	var at: Vector3 = where.call(out) - out * 0.012
	var side := n.cross(Vector3.UP).normalized()
	var up := side.cross(n)
	m.stuff = "brass"
	m.surf(8, 26, func(u: float, v: float) -> Vector3:
		return at + (side * cos(v * TAU) + up * sin(v * TAU)) * (0.060 + 0.0135 * cos(u * TAU)) + n * 0.0135 * sin(u * TAU), Color("e8a63c"), true)
	for i in 6:
		m.ball(at + (side * cos(i * TAU / 6) + up * sin(i * TAU / 6)) * 0.060 + n * 0.0125, 0.0062, Color("ffd680"), 6, 4)
	m.stuff = "eye"
	m.surf(18, 3, func(u: float, v: float) -> Vector3:
		return at + (side * cos(u * TAU) + up * sin(u * TAU)) * 0.056 * v + n * (0.016 * (1.0 - v * v) - 0.003), Color("3fa9b0"), true)


const CORNER := Vector3(0.52, 0.52, 0.68)  ## Which way the bit of it looks that shows.


# --- Over a find ------------------------------------------------------------------------------------------------------


class Crust extends Node3D:
	var _it := {}
	var _body := {}
	var _paint: ShaderMaterial
	var _look: Look
	var _bits: Array[Node3D] = []
	var _image := Image.create_empty(SeaFinds.ACROSS, SeaFinds.DOWN, false, Image.FORMAT_R8)
	var _mask := ImageTexture.create_from_image(_image)
	var _now := PackedFloat32Array()
	var _to := PackedFloat32Array()
	var _moving := false
	var _lamps := PackedVector4Array()

	## Covers all of `find_mesh`. Put it where that is drawn. It takes some hundredths of a second, so make it once.
	static func over(find_mesh: ArrayMesh, it: Dictionary, look: Look) -> Crust:
		var out := Crust.new()
		out.name = "crust"
		out._it = it
		out._look = look
		out._now.resize(SeaFinds.ACROSS * SeaFinds.DOWN)
		out._to.resize(SeaFinds.ACROSS * SeaFinds.DOWN)
		out._body = LumpModels._shape(find_mesh)
		out._paint = LumpModels._paint(look)
		out._paint.set_shader_parameter("rubbed", out._mask)
		out._paint.set_shader_parameter("crust_mid", out._body.mid)
		out._paint.set_shader_parameter("crust_face", LumpModels.face())
		var node := look.put_mesh(LumpModels._sand(out._body, it), out)
		node.name = "sand"
		node.material_override = out._paint
		out._add_bits()
		return out

	## Shows which squares are rubbed, a text of 0 and 1. The sand there sinks away, or is gone at once with `now`, and then
	## so is what sat on it. Otherwise the barnacles stay for whoever pops them off.
	func show_rubbed(rubbed: String, now := false) -> void:
		for i in mini(rubbed.length(), _to.size()):
			_to[i] = float(rubbed[i] == "1")
		_moving = true
		if now:
			_now = _to.duplicate()
			_draw_mask()
			var all := SeaFinds.bits(_it)
			for i in all.size():
				if _to[all[i].cell] == 1.0 and bit(i) != null:
					_bits[i].queue_free()
			visible = "0" in rubbed

	## What sits on the lump as number `i` of SeaFinds.bits(it), or null when it is gone. It may be moved and freed.
	func bit(i: int) -> Node3D:
		return _bits[i] if i >= 0 and i < _bits.size() and is_instance_valid(_bits[i]) and not _bits[i].is_queued_for_deletion() else null

	## The square in front of or on a point of the lump, in the crust's own space, or -1 beside it.
	func cell_at(at: Vector3) -> int:
		var uv := LumpModels._uv(_body, at)
		if uv.x < 0.0 or uv.x > 1.0 or uv.y < 0.0 or uv.y > 1.0:
			return -1
		return mini(int(uv.y * SeaFinds.DOWN), SeaFinds.DOWN - 1) * SeaFinds.ACROSS + mini(int(uv.x * SeaFinds.ACROSS), SeaFinds.ACROSS - 1)

	## Where a ray in the world meets the lump as it was before any rubbing, in the crust's own space, or Vector3.INF.
	func meets(from: Vector3, way: Vector3) -> Vector3:
		var a := to_local(from)
		var d := (to_local(from + way) - a).normalized()
		var near: float = (_body.mid - a).dot(d)
		var last: float = near - _body.reach * 1.6
		for i in 25:
			var t: float = near + _body.reach * (-1.6 + i * 0.128)
			if LumpModels._inside(_body, a + d * t):
				for k in 5:
					var half: float = (last + t) * 0.5
					if LumpModels._inside(_body, a + d * half):
						t = half
					else:
						last = half
				return a + d * t
			last = t
		return Vector3.INF

	## The square a ray in the world meets, or -1. From the camera: project_ray_origin and project_ray_normal.
	func cell_on(from: Vector3, way: Vector3) -> int:
		var at := meets(from, way)
		return -1 if at == Vector3.INF else cell_at(at)

	## Where the middle of a square is on the lump, in the crust's own space. For grains of sand and the like.
	func middle_of(cell: int) -> Vector3:
		return _body.points[LumpModels._nearest(_body, cell)]

	## What is left falls off, and then the crust hides itself.
	func drop_all() -> void:
		for i in _bits.size():
			var node := bit(i)
			if node != null:
				var t := node.create_tween().set_parallel()
				var out := Vector3(node.position.x, 0, node.position.z).normalized() * 0.10
				t.tween_property(node, "position", Vector3(node.position.x, 0.0, node.position.z) + out, 0.40).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				t.tween_property(node, "scale", Vector3.ONE * 0.01, 0.20).set_delay(0.40)
		var fall := create_tween()
		fall.tween_method(func(x: float) -> void: _paint.set_shader_parameter("gone", x), 0.0, 1.0, 0.65)
		fall.tween_callback(hide)

	func _process(dt: float) -> void:
		if _look != null and _lamps != _look._lamps_sent:
			_lamps = _look._lamps_sent
			_paint.set_shader_parameter("lamps", _lamps)
		if not _moving:
			return
		_moving = false
		for i in _now.size():
			if _now[i] != _to[i]:
				_now[i] = move_toward(_now[i], _to[i], dt * 6.0)
				_moving = true
		_draw_mask()

	func _draw_mask() -> void:
		for i in _now.size():
			_image.set_pixel(i % SeaFinds.ACROSS, i / SeaFinds.ACROSS, Color(_now[i], 0, 0))
		_mask.update(_image)

	func _add_bits() -> void:
		var all := SeaFinds.bits(_it)
		var r := RandomNumberGenerator.new()
		r.seed = 12
		for i in all.size():
			var at := LumpModels._nearest(_body, all[i].cell)
			var out: Vector3 = _body.normals[at]
			var m := MeshKit.new(3 + i)
			m.keep_shape = true
			if all[i].weed:
				m.stuff = "water_weed"
				LumpModels._strands(m, Vector3.ZERO, Vector3(out.x, 0, out.z).normalized(), lerpf(0.07, 0.12, all[i].big) * _body.large, 3, r, -_body.points[at].y)
			else:
				m.stuff = "stone"
				LumpModels._family(m, lerpf(0.017, 0.029, all[i].big) * _body.large, out, _body.reach, r)
			var node := Node3D.new()
			node.name = "bit%d" % i
			node.position = _body.points[at]
			_look.put(m, node, Vector3.ZERO, false)
			add_child(node)
			_bits.append(node)


## Which way the side with the squares looks.
static func face() -> Vector3:
	return Vector3(0, sin(LEAN), cos(LEAN))


## The shape of a lump round a find: what can lie round it without a hollow, softened, and wider at its foot.
static func _shape(find: ArrayMesh) -> Dictionary:
	var few := {}
	for p: Vector3 in Better.parts_of(find)[0][Mesh.ARRAY_VERTEX]:
		few[Vector3i((p * 60.0).round())] = p
	var box := AABB(few.values()[0], Vector3.ZERO)
	for p: Vector3 in few.values():
		box = box.expand(p)
	var body := {"mid": box.get_center(), "ways": [], "far": PackedFloat32Array(), "tight": 1.0, "reach": box.size.length() * 0.5, "low": box.position.y, "tall": box.size.y}
	for i in 60:
		var y := 1.0 - (i + 0.5) / 30.0
		body.ways.append(Vector3(cos(i * 2.39996) * sqrt(1 - y * y), y, sin(i * 2.39996) * sqrt(1 - y * y)))
	for way: Vector3 in body.ways:
		var far := 0.0
		for p: Vector3 in few.values():
			far = maxf(far, way.dot(p - body.mid))
		body.far.append(far + 0.012)
	var tight := 0.0
	for p: Vector3 in few.values():
		tight = maxf(tight, _gauge(body, p - body.mid))
	body.tight = tight
	body.reach = body.reach * 1.15 + 0.03
	var points := PackedVector3Array()
	for j in NV + 1:
		for i in NU + 1:
			points.append(_outside(body, _way(float(i % NU) / NU, float(j) / NV)))
	body.points = points
	body.large = maxf(1.0, body.reach / 0.45)  # It is seen from as far off as it is large, and so are its barnacles.
	_measure(body)
	return body


## 1 on the surface of it, less within. `at` is from the middle.
static func _gauge(body: Dictionary, at: Vector3) -> float:
	var sum := 0.0
	for i in body.ways.size():
		var k: float = at.dot(body.ways[i]) / body.far[i]
		if k > 0.0:
			k *= k
			k *= k
			sum += k * k
	return pow(sum, 0.125) / body.tight


static func _spread(body: Dictionary, y: float) -> float:
	return 1.0 + 0.16 * smoothstep(body.low + body.tall * 0.42, body.low, y)


static func _outside(body: Dictionary, d: Vector3) -> Vector3:
	var p: Vector3 = body.mid + d * (1.0 / _gauge(body, d) * (1.03 + 0.022 * _n(d)) + 0.008)
	var wide := _spread(body, p.y)
	return Vector3(body.mid.x + (p.x - body.mid.x) * wide, maxf(p.y, body.low - 0.004), body.mid.z + (p.z - body.mid.z) * wide)


static func _inside(body: Dictionary, p: Vector3) -> bool:
	if p.y < body.low - 0.004:
		return false
	var wide := _spread(body, p.y)
	return _gauge(body, Vector3((p.x - body.mid.x) / wide, p.y - body.mid.y, (p.z - body.mid.z) / wide)) < 1.05


## How wide it is seen from the front, height for height, and which way each point of it looks.
static func _measure(body: Dictionary) -> void:
	var up := face().cross(Vector3.RIGHT)
	var p: PackedVector3Array = body.points
	var row := NU + 1
	var high := PackedFloat32Array()
	for each in p:
		high.append(each.dot(up))
	var top: float = Array(high).max()
	var bottom: float = Array(high).min()
	var left := PackedFloat32Array()
	var right := PackedFloat32Array()
	left.resize(LEVELS + 1)
	right.resize(LEVELS + 1)
	left.fill(INF)
	right.fill(-INF)
	for k in p.size():
		for other: int in [k + 1, k + row]:
			if other >= p.size() or other == k + 1 and k % row == NU:
				continue
			var a := (top - high[k]) / (top - bottom) * LEVELS
			var b := (top - high[other]) / (top - bottom) * LEVELS
			for level in range(maxi(1, ceili(minf(a, b))), mini(LEVELS - 1, floori(maxf(a, b))) + 1):
				var x := lerpf(p[k].x, p[other].x, 0.0 if a == b else (level - a) / (b - a))
				left[level] = minf(left[level], x)
				right[level] = maxf(right[level], x)
	for end: Array in [[0, 1], [LEVELS, LEVELS - 1]]:  # A point at the very top and bottom, but nobody can rub a point.
		var middle := (left[end[1]] + right[end[1]]) * 0.5
		left[end[0]] = lerpf(left[end[1]], middle, 0.5)
		right[end[0]] = lerpf(right[end[1]], middle, 0.5)
	body.merge({"up": up, "top": top, "bottom": bottom, "left": left, "right": right})
	var n := PackedVector3Array()
	var uvs := PackedVector2Array()
	for k in p.size():
		var i := k % row
		var j := k / row
		var across := p[j * row + (i + 1) % NU] - p[j * row + (i + NU - 1) % NU]
		var down := p[mini(j + 1, NV) * row + i] - p[maxi(j - 1, 0) * row + i]
		var out := across.cross(down).normalized()
		n.append(out if out.dot(p[k] - body.mid) > 0.0 else -out)
		uvs.append(_uv(body, p[k]))
	body.normals = n
	body.uvs = uvs


## Where on the side with the squares a point is: 0 to 1 across, and 0 to 1 from the top down.
static func _uv(body: Dictionary, p: Vector3) -> Vector2:
	var v: float = (body.top - p.dot(body.up)) / (body.top - body.bottom)
	var level := clampf(v, 0.0, 1.0) * LEVELS
	var k := mini(int(level), LEVELS - 1)
	var left := lerpf(body.left[k], body.left[k + 1], level - k)
	var right := lerpf(body.right[k], body.right[k + 1], level - k)
	return Vector2((p.x - left) / maxf(right - left, 0.001), v)


## The point of the sand nearest the middle of a square.
static func _nearest(body: Dictionary, cell: int) -> int:
	var to := Vector2((cell % SeaFinds.ACROSS + 0.5) / SeaFinds.ACROSS, (cell / SeaFinds.ACROSS + 0.5) / SeaFinds.DOWN)
	var best := 0
	var off := INF
	for i in body.points.size():
		var here: Vector2 = ((body.uvs[i] - to) * Vector2(1.0, 0.8)).abs()
		if here.length_squared() < off and body.normals[i].dot(face()) > 0.05:
			off = here.length_squared()
			best = i
	return best


## The sand, and the small barnacles that go with it. The second set of numbers on each point says which square it is on:
## 10 more for a barnacle, which goes as one, and 20 for one at the back, which only goes with the last.
static func _sand(body: Dictionary, it: Dictionary) -> ArrayMesh:
	var m := MeshKit.new(9)
	m.keep_shape = true
	m.stuff = "soil"
	m.surf(NU, NV, func(u: float, v: float) -> Vector3: return body.points[roundi(v * NV) * (NU + 1) + roundi(u * NU)],
			func(u: float, v: float, _p: Vector3) -> Color: return _sandy(_way(u, v)), true)
	_fine(m)
	m.anchors.append_array(body.uvs)
	m.stuff = "stone"
	var r := RandomNumberGenerator.new()
	r.seed = hash(it.id)
	var taken := SeaFinds.bits(it).map(func(b: Dictionary) -> Vector3: return body.points[_nearest(body, b.cell)])
	for g in 30:
		var k := int(r.randf_range(0.14, 0.80) * NV) * (NU + 1) + r.randi() % NU
		var at: Vector3 = body.points[k]
		if at.y < body.low + 0.01 or taken.any(func(t: Vector3) -> bool: return t.distance_to(at) < 0.055 * body.large):
			continue
		taken.append(at)
		var out: Vector3 = body.normals[k]
		var was := m.xf
		m.xf = Transform3D(Basis(), at)
		_family(m, r.randf_range(0.010, 0.017) * body.large, out, body.reach, r)
		m.xf = was
		var which: Vector2 = body.uvs[k] + Vector2(10, 0) if out.dot(face()) > 0.05 else Vector2(20, 0)
		while m.anchors.size() < m.points.size():
			m.anchors.append(which)
	return m.mesh()


## The paint of everything, that also lets the sand sink and crumble where it is rubbed.
static func _paint(look: Look) -> ShaderMaterial:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = look.paint.shader.code.replace("void vertex() {", RUBBED).replace("void fragment() {\n\tbase = paint_.rgb;", CRUMBLE)
	var out := ShaderMaterial.new()
	out.shader = _shader
	Stuffs.give(out)
	out.set_shader_parameter("lamps", look._lamps_sent)
	return out


const RUBBED := "
uniform sampler2D rubbed : repeat_disable, filter_linear;
uniform vec3 crust_mid;
uniform vec3 crust_face;
uniform float gone = 0.0;  // From 0 to 1 while the rest of it falls off.
varying vec3 crust_at;  // Which square, and whether it is on the side with the squares.
varying vec3 crust_p;

float bare(vec3 at) {
	return at.x > 15.0 ? 0.0 : textureLod(rubbed, vec2(at.x > 5.0 ? at.x - 10.0 : at.x, at.y), 0.0).r * at.z;
}

void vertex() {
	crust_at = vec3(CUSTOM1.xy, CUSTOM1.x > 5.0 ? 1.0 : smoothstep(-0.12, 0.06, dot(NORMAL, crust_face)));
	crust_p = VERTEX;
	VERTEX = mix(VERTEX, crust_mid, 0.34 * smoothstep(0.1, 0.9, bare(crust_at)));
	VERTEX.y -= gone * gone * 0.12;
	VERTEX.xz += (VERTEX.xz - crust_mid.xz) * gone * 0.25;
"
const CRUMBLE := "void fragment() {
	base = paint_.rgb;
	float bare_ = bare(crust_at);
	float grain = sin(crust_p.x * 97.0 + 3.0 * sin(crust_p.y * 61.0)) * sin(crust_p.y * 113.0 + 2.0 * sin(crust_p.z * 71.0)) + 0.5 * sin(crust_p.x * 263.0 + crust_p.z * 190.0) * sin(crust_p.y * 241.0);
	float whole_ = crust_at.x > 5.0 ? 0.0 : grain * 0.55 * bare_ * (1.0 - bare_);
	if (max(bare_ + whole_, gone * 1.35 - 0.2 + grain * 0.14) > 0.48) discard;
	if (crust_at.x < 5.0) base = mix(base, vec3(0.62, 0.44, 0.24), 0.6 * smoothstep(0.08, 0.42, bare_));
"


# --- What grows on it -------------------------------------------------------------------------------------------------


## The grain of the ground is drawn for ground. On something this small it has to be finer.
static func _fine(m: MeshKit) -> void:
	for k in m.uvs.size():
		m.uvs[k] *= 3.0


static func _way(u: float, v: float) -> Vector3:
	return Vector3(sin(v * PI) * cos(u * TAU), cos(v * PI), sin(v * PI) * sin(u * TAU))


static func _n(d: Vector3) -> float:
	return sin(d.x * 7.0 + 1.0) * sin(d.y * 6.0 + 2.0) + 0.6 * sin(d.z * 9.0 + d.x * 5.0) + 0.35 * sin(d.y * 17.0 + d.x * 13.0) * sin(d.z * 15.0)


static func _sandy(d: Vector3) -> Color:
	return SAND.lerp(MUD, clampf(0.5 - _n(d) * 0.5, 0, 1)).lerp(WEED, 0.6 * smoothstep(0.55, 1.0, sin(d.x * 4.0 + 1.3) * sin(d.y * 3.0 + d.z * 4.0))).lerp(Color("d8bd8c"), 0.35 * smoothstep(-0.2, 0.9, d.y))


## One large barnacle and some smaller ones round it, on a lump about `round` in size.
static func _family(m: MeshKit, size: float, out: Vector3, round: float, r: RandomNumberGenerator) -> void:
	var side := out.cross(Vector3.UP if absf(out.y) < 0.9 else Vector3.RIGHT).normalized()
	var other := side.cross(out)
	_barnacle(m, -out * 0.003, out, size, r)
	var many := r.randi_range(2, 4)
	var from := r.randf() * TAU
	for i in many:
		var a := from + i * TAU / 5.0 + r.randf() * 0.3
		var small := size * r.randf_range(0.45, 0.72)
		var off := (size + small) * r.randf_range(0.86, 0.98)
		var o := side * cos(a) + other * sin(a)
		_barnacle(m, o * off - out * (0.003 + off * off / round * 0.6), (out + o * off / round).normalized(), small, r)


static func _barnacle(m: MeshKit, at: Vector3, n: Vector3, size: float, r: RandomNumberGenerator) -> void:
	var side := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
	var other := side.cross(n)
	var c := Color("efe6d6").lerp(Color("d9b8b0"), r.randf() * 0.7)
	var from := r.randf()
	var ribs := 6 if size > 0.019 else 4
	m.surf(ribs * 2, 4, func(u: float, v: float) -> Vector3:
		var row := roundi(v * 4)
		var k: float = [1.0, 0.76, 0.52, 0.41, 0.30][row] * (1.0 + 0.13 * cos(u * TAU * ribs) * (1.0 - v))
		return at + (side * cos((u + from) * TAU) + other * sin((u + from) * TAU)) * size * k + n * size * [-0.1, 0.60, 1.16, 1.15, 0.70][row],
		func(u: float, v: float, _p: Vector3) -> Color: return c.darkened(0.14 * (0.5 - 0.5 * cos(u * TAU * ribs)) + (0.25 if v > 0.9 else 0.0)), true)
	m.surf(6, 1, func(u: float, v: float) -> Vector3: return at + (side * cos(u * TAU) + other * sin(u * TAU)) * size * 0.40 * v + n * size * 0.74, Color("4a3b44"), true)


## Some ribbons of weed from one place, hanging down, and lying on the ground from `floor_y` on.
static func _strands(m: MeshKit, at: Vector3, out: Vector3, long: float, many: int, r: RandomNumberGenerator, floor_y := 0.0) -> void:
	var side := out.cross(Vector3.UP)
	for i in many:
		var c := Color("4f7a3a").lerp(Color("93803a"), r.randf())
		var wide := r.randf_range(0.013, 0.020)
		var length := long * r.randf_range(0.65, 1.0)
		var turn := (i - (many - 1) * 0.5) * 0.35
		var wave := r.randf() * TAU
		m.surf(2, 9, func(u: float, v: float) -> Vector3:
			var p := at + out * (0.004 + 0.010 * sin(v * PI) + 0.030 * v) + (Vector3.DOWN + side * turn) * length * v + side * sin(v * 8.0 + wave) * 0.010
			p.y = maxf(p.y, floor_y + 0.006)
			return p + side * (u - 0.5) * 2.0 * wide * (1.0 - v * 0.7) + out * 0.004 * (1.0 - absf(u * 2.0 - 1.0)), c, false, true)
