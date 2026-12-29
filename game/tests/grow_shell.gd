extends SceneTree
## Makes the grown shells of the giant crab out of the one it starts with, look/better/crab_shell_1 and _2: the same points,
## moved, so they are no more to draw. scripts/improve-meshes.sh runs it. A shell that is as it should be is left alone.

## By stage: how much wider to the left and to the right behind, how much longer, and how much higher at the very back.
const SHELL := {1: [1.50, 1.25, 1.12, 1.16], 2: [1.62, 1.95, 1.20, 1.18]}
const UNDER := 0.8  ## Metres that it stays under a piece of ground,
const BESIDE := 0.8  ## that much past its edge,
const ROUND := 3.5  ## Metres from there over which it hardly rises, or a rim would stand up along the side of the shell,
const GENTLY := 0.08
const RISES := 0.9  ## and how steeply it may after that.
const GIVES := 4.0  ## Metres of shell below that which are pressed together to make room, so that nothing folds over.
const FORM := 9  ## One more whenever something else here changes.


func _initialize() -> void:
	var from := load(Better.FOLDER + "/crab_shell.res") as Resource
	for stage: int in SHELL:
		var file := "crab_shell_%d" % stage
		var sign := PackedFloat32Array([float(from.get_meta("size")), FORM])
		sign.append_array(PackedFloat32Array(SHELL[stage]))
		for r: Array in _ground(stage):
			sign.append_array(PackedFloat32Array([r[0].position.x, r[0].position.y, r[0].size.x, r[0].size.y, r[1]]))
		var path := "%s/%s.res" % [Better.FOLDER, file]
		if ResourceLoader.exists(path) and (load(path) as Resource).get_meta("sign") == sign:
			continue
		var parts := Better.read(from, false)
		_grow(parts[0], stage)
		var simpler := {}
		for off: float in parts[1]:
			simpler[off * 1.4] = parts[1][off]
		Better.keep(file, parts[0], simpler, sign)
		print("%s stored" % file)
	quit()


## Every piece of ground there is by then: [where, how high the shell may come there], in metres.
static func _ground(stage: int) -> Array:
	var open := ["terrace_1", "terrace_2", "terrace_3"] + (["terrace_4", "terrace_5"] if stage == 1 else Grown.GROUND)
	var out := []
	for id: String in open:
		for r: Rect2i in [Content.TERRACE_RECTS[id]] + Content.LAND_RECTS.get(id, []):
			out.append([Rect2(r.position.x - 3.3, r.position.y - 6.0 + Home.FRONT, r.size.x, r.size.y).grow(BESIDE), Shell.FIRST[id] - UNDER])
	return out


static func moved(p: Vector3, stage: int) -> Vector3:
	var by: Array = SHELL[stage]
	var right := smoothstep(-2.0, 2.0, p.x)
	var k := lerpf(smoothstep(2.0, -5.0, p.z), smoothstep(4.2, -2.0, p.z), right)  # The left holds off longer, for the barnacle grows there.
	var back := maxf(4.2 - p.z, 0.0)
	return Vector3(p.x * lerpf(1.0, lerpf(by[0], by[1], right), k), p.y * lerpf(1.0, by[3], smoothstep(-6.0, -14.0, p.z)), p.z - back * (by[2] - 1.0) * smoothstep(0.0, 6.0, back))


## The same, and then pressed down to lie under the ground there is by then.
static func _under(p: Vector3, stage: int, ground: Array) -> Vector3:
	p = moved(p, stage)
	var most := INF
	for each: Array in ground:
		var r: Rect2 = each[0]
		var off := Vector2(maxf(maxf(r.position.x - p.x, p.x - r.end.x), 0.0), maxf(maxf(r.position.y - p.z, p.z - r.end.y), 0.0)).length()
		most = minf(most, each[1] + off * GENTLY + maxf(off - ROUND, 0.0) * RISES)
	var over := p.y - (most - GIVES)
	if over > 0.0:
		p.y += (GIVES * (1.0 - exp(-over / GIVES)) - over) * smoothstep(2.0, 6.0, p.y)  # What is low down holds still.
	return p


## Whether this was pressed down by a good deal.
static func over_there(p: Vector3, stage: int, ground: Array) -> bool:
	return moved(p, stage).y - _under(p, stage, ground).y > 1.0


static func _grow(arrays: Array, stage: int) -> void:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var ground := _ground(stage)
	var e := 0.06
	for i in points.size():
		var p := points[i] * CrabModel.SIZE
		var b := Basis(_under(p + Vector3(e, 0, 0), stage, ground) - _under(p - Vector3(e, 0, 0), stage, ground), _under(p + Vector3(0, e, 0), stage, ground) - _under(p - Vector3(0, e, 0), stage, ground),
				_under(p + Vector3(0, 0, e), stage, ground) - _under(p - Vector3(0, 0, e), stage, ground))
		if absf(b.determinant()) > 1e-9:
			var to := (b.inverse().transposed() * normals[i]).normalized() * signf(b.determinant())
			var up := smoothstep(-0.2, 0.35, to.y) if over_there(p, stage, ground) else 1.0  # Pressed flat it faces up, whatever a few points say.
			normals[i] = Vector3.UP.slerp(to, up).normalized() if to.y > -0.9 else to
		points[i] = _under(p, stage, ground) / CrabModel.SIZE
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
