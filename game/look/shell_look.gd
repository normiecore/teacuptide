class_name ShellLook
extends RefCounted
## How the giant crab's shell is drawn: the pieces of the larger one (tools/kiln/sculpts/shell_two.py), the steps cut into
## it, and the two bands of either in the colours the player has picked. They are stored in the colours of the first shell.

const PLAIN := Vector3(0.925, 0.855, 0.765)  ## What lies between the bands, about.
const STONE := Color("f3e6d0")
const TREAD := Color("dcc9b2")
static var _made := {}  ## Name to [which paint, mesh], the last few.


## A piece of the shell with its bands in these colours (Shell.paint()).
static func painted(id: String, paint: Array) -> Mesh:
	var some: Array = _made.get_or_add(id, [])
	for one: Array in some:
		if one[0] == paint:
			return one[1]
	var mesh := Sculpt.mesh(id)
	some.append([paint.duplicate(), mesh if paint == Shell.CAME_WITH[1] else Better.repainted(mesh, func(colors: PackedColorArray) -> void: recolour(colors, Better.parts_of(mesh)[0][Mesh.ARRAY_CUSTOM0], paint))])
	if some.size() > 3:  # Two homes can be on show at once, and one more is being tried.
		some.pop_front()
	return some[-1][1]


## Whatever is on its way from the plain shell to a band goes as far towards the new colour of that band. How light or dark
## each place is stays. What lies between them goes to the colour of the shell itself, where it has one.
## `made` is what each point is made of, as the kit stores it: the lip and the barnacles are not painted.
static func recolour(colors: PackedColorArray, made: PackedFloat32Array, paint: Array) -> void:
	var shells := [Stuffs.number("spiral_shell"), Stuffs.number("crab_shell")]
	var a := _row(Shell.CAME_WITH[1][0]) - PLAIN
	var b := _row(Shell.CAME_WITH[1][1]) - PLAIN
	var to_a := _row(paint[0]) - PLAIN - a
	var to_b := _row(paint[1]) - PLAIN - b
	var aa := a.dot(a)
	var ab := a.dot(b)
	var bb := b.dot(b)
	var whole := aa * bb - ab * ab
	var all_over := over(paint)
	for i in colors.size():
		if roundi(made[i * 2]) not in shells:
			continue
		var c := colors[i]
		var off := Vector3(c.r, c.g, c.b) - PLAIN
		var pa := off.dot(a)
		var pb := off.dot(b)
		var on_a := smoothstep(0.18, 0.92, (pa * bb - pb * ab) / whole)
		var on_b := smoothstep(0.18, 0.92, (pb * aa - pa * ab) / whole)
		var bare := maxf(0.0, 1.0 - on_a - on_b) if all_over != Vector3.ONE else 0.0
		if on_a + on_b + bare <= 0.0:
			continue
		var now := Vector3(c.r, c.g, c.b) * Vector3.ONE.lerp(all_over, bare) + to_a * on_a + to_b * on_b
		colors[i] = Color(maxf(now.x, 0.0), maxf(now.y, 0.0), maxf(now.z, 0.0), c.a)


static func _row(name: String) -> Vector3:
	var c := Shell.colour(name)
	return Vector3(c.r, c.g, c.b)


## What the plain shell is multiplied by to come out in its own colour.
static func over(paint: Array) -> Vector3:
	if paint.size() <= Shell.ITSELF:
		return Vector3.ONE
	var c := Shell.colour(paint[Shell.ITSELF], true)
	return Vector3(c.r, c.g, c.b) / PLAIN


## Where somebody's foot is on the way from the middle of one square, `from`, up or down to the next, part `k` of it (0 to 1).
## They walk to the wall, climb it, and walk on.
static func climb(from: Vector3, to: Vector3, k: float) -> Vector3:
	var up := smoothstep(0.12, 0.88, k)
	var way := Vector3(to.x - from.x, 0, to.z - from.z)
	var over := lerpf(0.0, 0.30, smoothstep(0.0, 0.16, k)) + 0.34 * up + lerpf(0.0, 0.36, smoothstep(0.84, 1.0, k)) if to.y > from.y \
			else 1.0 - (lerpf(0.0, 0.30, smoothstep(1.0, 0.84, k)) + 0.34 * (1.0 - up) + lerpf(0.0, 0.36, smoothstep(0.16, 0.0, k)))
	return Vector3(from.x, lerpf(from.y, to.y, up), from.z) + way * over


## The steps cut in the wall between two squares, `low` and `high` being their middles, in the colour of the shell.
static func draw_steps(m: MeshKit, low: Vector3, high: Vector3, paint: Array) -> void:
	var by := over(paint)
	var tint := Color(by.x, by.y, by.z)
	var rise := high.y - low.y
	var way := Vector3(high.x - low.x, 0, high.z - low.z).normalized()
	var count := ceili(rise / 0.36)
	m.stuff = "spiral_shell"
	for i in count:
		var y := low.y + rise * (i + 1.0) / (count + 1.0)
		var from := lerpf(0.10, 0.44, float(i) / count)
		var deep := 0.56 - from
		var at := low + way * (from + deep * 0.5)
		m.box(Vector3(at.x, y - rise / (count + 1.0) * 0.5, at.z), Vector3(0.78, rise / (count + 1.0) + 0.02, deep), m.vary(STONE.lerp(TREAD, 0.5 * (i % 2)) * tint, 0.02), Vector3(0, atan2(way.x, way.z), 0), 0.0)
	m.stuff = ""
