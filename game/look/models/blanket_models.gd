class_name BlanketModels
extends RefCounted
## A knitted blanket where it lies: over the quilt of a bed, or pressed into a clay nest and hanging over its rim. Its rows are
## drawn as those of a garment are, see KnittedModels.wool() and paint(). Which one lies where is in core/blankets.gd.

## How it lies on each bed: the middle of the quilt under it (HomeKit's beds, indoors.gd), how long the blanket is, half of how
## wide the quilt is, and how far the blanket falls at the sides, a little less than the quilt, so that its hem still shows.
const ON := {"canopy_bed": [Vector3(0.24, 0.519, 0), 1.02, 0.43, 0.165], "bed": [Vector3(0.24, 0.505, 0), 1.02, 0.43, 0.165], "wide_bed": [Vector3(0.24, 0.505, 0), 1.02, 0.87, 0.165],
	"bed_roll": [Vector3(0.21, 0.115, 0), 0.98, 0.38, 0.070], "wide_bed_roll": [Vector3(0.21, 0.115, 0), 0.98, 0.80, 0.070]}
const OVER := 0.056  ## How high over the middle of the quilt it lies. The quilt is up to 0.042 thick.
const TASSEL := 0.055
const HANGS := 0.15  ## How far over the rim of a nest it comes, half way along its sides. The corners hang lower.
const MOST := 40

static var _made := {}


## `look` is that of the nest, whose shape somebody has made.
static func mesh(id: String, code: String, look := {}) -> Mesh:
	var shape := id if id != Kin.HOUSE.nest else id + JSON.stringify(Pottery.tidy(look).rings)
	var key := shape + "/" + code
	if not _made.has(key):
		if _made.size() >= MOST:
			_made.clear()
		if not _made.has(shape):
			var m := MeshKit.new(3)
			m.usual = "cloth"
			m.stuff = "knit"
			if id == Kin.HOUSE.nest:
				_in_nest(m, look)
			else:
				_on_bed(m, ON[id][0], ON[id][1], ON[id][2], ON[id][3])
			_made[shape] = m.mesh()
		_made[key] = KnittedModels.paint(_made[shape], Blankets.ID, code)
	return _made[key]


static func dress(node: Node3D, thing: Dictionary, look: Look, sim: Sim) -> void:
	var code := Blankets.code_on(sim, int(thing.get("uid", 0))) if sim != null else ""
	if code == "":
		return
	var own: Dictionary = thing.look if thing.get("look") is Dictionary else {}
	if thing.id == Kin.HOUSE.nest:  # The straw that stood up over the rim is pressed down under it.
		(node.get_child(0) as MeshInstance3D).mesh = PotteryModels.made(thing.id, own.merged({"covered": true}, true))
	look.put_mesh(mesh(thing.id, code, own), node, Vector3.ZERO, false).name = "blanket"  # The bed throws the shadow for both.


static func _on_bed(m: MeshKit, at: Vector3, long: float, half: float, drop: float) -> void:
	const FLAT := 0.72  # The part of its width that lies on top.
	var cloth := func(u: float, v: float) -> Vector3:  # u from the foot of the bed up, v across.
		var t := (v - 0.5) * 2.0
		var y := OVER + 0.004 * sin(u * 9.0 + t * 2.0) * sin(t * 5.0 + 1.0)
		var z := t / FLAT * (half - 0.02)
		if absf(t) > FLAT:
			var k := (absf(t) - FLAT) / (1.0 - FLAT)
			y -= drop * (1.0 - pow(1.0 - k, 1.7)) * (0.55 + 0.45 * k)
			z = signf(t) * (half - 0.02 + 0.062 * sqrt(k) + 0.006 * k * sin(u * 21.0))
		return at + Vector3((0.5 - u) * long, y, z)
	var up := func(u: float, _v: float, _p: Vector3) -> Color: return KnittedModels.wool(u)
	m.surf(20, 24, cloth, up)
	# A turned edge all round, so that it is as thick as it is soft.
	for v: float in [0.0, 1.0]:
		m.tube(range(15).map(func(i: int) -> Vector3: return cloth.call(i / 14.0, v)), range(15).map(func(_i: int) -> float: return 0.012), func(_a: float, b: float, _p: Vector3) -> Color: return KnittedModels.wool(b, 0.94), 6, 22)
	for u: float in [0.0, 1.0]:
		m.tube(range(21).map(func(i: int) -> Vector3: return cloth.call(u, i / 20.0) - Vector3(0, 0.006, 0)), range(21).map(func(_i: int) -> float: return 0.013), KnittedModels.wool(u, 0.94), 6, 24)
		var many := roundi(half * 2.0 / 0.075)
		for i in many:
			var from: Vector3 = cloth.call(u, 0.16 + 0.68 * i / (many - 1.0)) - Vector3(0, 0.004, 0)
			var way := Vector3((0.5 - u) * 2.0, 0, 0.12 * sin(i * 2.7))
			m.tube([from, from + way * TASSEL * 0.55 - Vector3(0, 0.002, 0), from + way * TASSEL - Vector3(0, 0.005, 0)], [0.006, 0.011, 0.013], KnittedModels.wool(u, 0.97), 5, 2)


## A square, its middle on the straw. `line` goes from there up the inside, over the rim and down the outside.
static func _in_nest(m: MeshKit, look: Dictionary) -> void:
	var rings: Array = Pottery.tidy(look).rings
	var shell := Pottery.outline(rings, 48)
	var grows := Pottery.NEST_GROWS
	var tall := Pottery.height(rings) * grows
	var straw := PotteryModels.filled_to(Kin.HOUSE.nest, look)
	var wall := Pottery.WALL * grows
	var rim: float = rings[-1][1] * grows
	var inside := (Pottery.wide_at(shell, straw / grows) - Pottery.WALL) * grows
	var line := PackedVector2Array([Vector2(0.0, straw + 0.036), Vector2(inside * 0.45, straw + 0.046), Vector2(inside * 0.80, straw + 0.080), Vector2(minf(inside, rim - wall) - 0.026, maxf(straw + 0.092, tall - 0.040)),
		Vector2(rim - wall - 0.018, tall + 0.010), Vector2(rim - wall * 0.75, tall + 0.032), Vector2(rim - wall * 0.2, tall + 0.034), Vector2(rim + 0.026, tall + 0.012)])
	var to_rim := 0.0
	var rows := PackedFloat32Array([0.0])  # How far from the middle each row of points lies: one at every bend, or the rim would show through.
	for i in line.size() - 1:
		to_rim += line[i].distance_to(line[i + 1])
		if i in [0, 1]:
			rows.append(to_rim - line[i].distance_to(line[i + 1]) * 0.5)
		rows.append(to_rim)
	const FALLS := 9
	var low := tall - 0.03
	while low > 0.03:
		line.append(Vector2(maxf(Pottery.wide_at(shell, low / grows) * grows + 0.028, line[-1].x - 0.010), low))
		low -= 0.03
	var half := to_rim + HANGS
	var reach := 0.0
	for i in line.size() - 1:
		reach += line[i].distance_to(line[i + 1])
	var at_edge := func(u: float) -> float:  # From the middle to the edge of the square, its corners round.
		var a := u * TAU
		return minf(half * pow(pow(absf(cos(a)), 7.0) + pow(absf(sin(a)), 7.0), -1.0 / 7.0), reach)
	var many := rows.size() - 1
	var far := func(u: float, v: float) -> float:
		var at := roundi(v * (many + FALLS))
		return rows[at] if at <= many else lerpf(to_rim, at_edge.call(u), float(at - many) / FALLS)
	var cloth := func(u: float, v: float) -> Vector3:
		var left: float = far.call(u, v)
		var past := maxf(0.0, left - to_rim)
		var p := line[-1]
		for i in line.size() - 1:
			var step := line[i].distance_to(line[i + 1])
			if left <= step:
				p = line[i].lerp(line[i + 1], left / step)
				break
			left -= step
		var r := p.x + minf(past, 0.12) * 0.13 * (1.0 + sin(u * TAU * 9.0 + 0.7))  # Folds, where it hangs free.
		return Vector3(cos(u * TAU) * r, p.y, sin(u * TAU) * r)
	var row := func(u: float, v: float) -> float: return clampf(0.5 - sin(u * TAU) * far.call(u, v) / (half * 2.0), 0.0, 1.0)
	m.surf(48, many + FALLS, cloth, func(u: float, v: float, _p: Vector3) -> Color: return KnittedModels.wool(row.call(u, v), 0.90 + 0.10 * smoothstep(0.2, 0.62, v)), true)
	m.tube(range(49).map(func(i: int) -> Vector3: return cloth.call(i / 48.0, 1.0)), range(49).map(func(_i: int) -> float: return 0.012), func(_a: float, b: float, _p: Vector3) -> Color: return KnittedModels.wool(row.call(b, 1.0), 0.94), 6, 64)
