class_name Nature
extends RefCounted
## What grows, lies and stands about in a place, by name. A name is a model sculpted in Blender (look/sculpt.gd) or,
## until there is one, a plain stand-in drawn here. Everything put down in one place is joined into three meshes: what
## stands and throws a shadow, what also sinks away when it hides the player, and small things without a shadow.

enum { STANDS, SINKS, SMALL }

const SCULPT := "res://look/sculpt.gd"
## Half the width of the dark patch under a thing, in metres at size 1. The rest have none.
const FOOT := {"rock_small": 0.26, "rock_mid": 0.72, "boulder": 1.35, "palm": 0.34, "broadleaf": 0.40, "mangrove": 0.0, "banksia": 0.36, "tree_fern": 0.36,
	"driftwood": 0.55, "shrub": 0.42, "coral": 0.26, "fern": 0.34}

## What a small thing is called in the words, by the first part of its name.
const BITS := {"shell": "shell", "seaweed": "weed", "starfish": "starfish", "coral": "coral"}

## The same for what stands, with how high it is at size 1. Anything new that stands about belongs here too.
const STANDING := {"rock_mid": ["rock", 0.5], "boulder": ["rock", 1.1], "lichen_stone": ["rock", 0.6], "wind_tree": ["wind_tree", 2.2], "banksia": ["banksia", 2.2],
	"driftwood": ["driftwood", 0.2]}

const FRUIT_FOOT := Vector3(0.02, 0, 0)  ## What can be picked off a tree knows a foot of its own, this far beside the tree's, so that it can be left out alone: see Shore.show_fruit().
const NUTS := "smooth"  ## What the coconuts on a palm are made of, and nothing else on it.
const NUTS_SIZE := 1.4  ## They hang this much fuller and lower than on a palm that is only scenery, so that they are seen under the leaves from every side.
const NUTS_LOWER := 0.24

static var _halves := {}  ## The same models in two, by name: [the tree, what it bears].
static var _models := {}  ## Finished arrays by name, shared by every place.

var rng := RandomNumberGenerator.new()
var kit: MeshKit  ## For drawing something of this place's own that stands and throws a shadow.
var tall: MeshKit  ## The same, for something that sinks out of the way. Call stands() after each separate thing.
var small: MeshKit  ## The same, for small things without a shadow.
var feet := true  ## Whether things get a dark patch where they stand.
var close := 0.0055  ## How far what is drawn for this place alone may be from its full shape, in metres.
var apart := false  ## Set to true where so much grows that it is drawn in pieces while somebody stands among it: see CutUp.
var _shore: Shore
var _groups := [[], [], []]
var _bears := []  ## What hangs on the trees in `tall`: [its middle, how far it reaches, how much more red than green it is].


func _init(shore: Shore, from_seed := 1) -> void:
	_shore = shore
	rng.seed = from_seed
	kit = MeshKit.new(from_seed)
	tall = MeshKit.new(from_seed + 1)
	small = MeshKit.new(from_seed + 2)


## Puts one down. `at` is in the landing's own space; leave y at 0 to stand it on whatever ground is there. `size` is a
## number or a Vector3. `tint` multiplies its colours, for small differences between neighbours. `off` is how far it may
## be from the full shape, in metres at size 1: more than 0 for what is far off, or is only there for its shadow.
func put(id: String, at: Vector3, turn := 0.0, size: Variant = 1.0, how := STANDS, tint := Color.WHITE, off := 0.0) -> void:
	if Shore.bare and how == SMALL:
		return
	if at.y == 0.0:
		at.y = _shore.floor_at(at.x, at.z)
	var by: Vector3 = size if size is Vector3 else Vector3.ONE * float(size)
	_groups[how].append([_model(id, off), Transform3D(Basis(Vector3.UP, turn).scaled_local(by), at), tint])
	if how == SMALL and BITS.has(id.get_slice("_", 0)):
		lies(BITS[id.get_slice("_", 0)], at)
	for each: String in STANDING:
		if id.begins_with(each):
			_shore.tells(STANDING[each][0], at, STANDING[each][1] * by.y)
	var foot := _foot(id) * maxf(by.x, by.z)
	if feet and how != SMALL and foot > 0.0 and _shore.inside(at.x, at.z):
		_shore.shade(Transform3D(Basis(Vector3.UP, turn), at), Vector2(foot, foot), 0.6)


## A palm like put() does, with its coconuts apart, for Shore.bears().
func put_bearing(id: String, at: Vector3, turn: float, size: float, tint: Color) -> void:
	put(id, at, turn, size, SINKS, tint)
	if not _halves.has(id):
		var smooth := float(Stuffs.number(NUTS))
		_halves[id] = _in_two(_model(id), func(a: Array, i: int) -> bool: return is_equal_approx(a[Mesh.ARRAY_CUSTOM0][i * 2], smooth))
		var hung: PackedVector3Array = _halves[id][1][0][Mesh.ARRAY_VERTEX]
		var box := AABB(hung[0], Vector3.ZERO)
		for p in hung:
			box = box.expand(p)
		for i in hung.size():
			hung[i] = box.get_center() + (hung[i] - box.get_center()) * NUTS_SIZE - Vector3(0, NUTS_LOWER, 0)
		_halves[id][1][0][Mesh.ARRAY_VERTEX] = hung
	var whole: Array = _groups[SINKS].pop_back()
	_groups[SINKS].append([_halves[id][0], whole[1], whole[2]])
	_groups[SINKS].append([_halves[id][1], (whole[1] as Transform3D).translated(FRUIT_FOOT), whole[2]])


## The middle of the coconuts of a palm that put_bearing() has just put down.
func nuts() -> Vector3:
	var last: Array = _groups[SINKS].back()
	var box := AABB(last[0][0][Mesh.ARRAY_VERTEX][0], Vector3.ZERO)
	for p: Vector3 in last[0][0][Mesh.ARRAY_VERTEX]:
		box = box.expand(p)
	return (last[1] as Transform3D) * box.get_center()


## A fruit in `tall`, which is found again by where it hangs and by being redder than any leaf or bark, or for a yellow one
## than any leaf.
func hangs(middle: Vector3, wide: float, redder := 1.35) -> void:
	_bears.append([middle, wide, redder])


## The corners of a mesh, given as Better.parts_of does, that `is_fruit` says are fruit, and the rest: [rest, fruit].
static func _in_two(parts: Array, is_fruit: Callable) -> Array:
	var fruit := PackedByteArray()
	fruit.resize(parts[0][Mesh.ARRAY_VERTEX].size())
	for i in fruit.size():
		fruit[i] = int(is_fruit.call(parts[0], i))
	var lists := [[parts[0][Mesh.ARRAY_INDEX]], []]
	if parts.size() > 2:
		lists[0].append(parts[2])
	lists[0].append_array(parts[1].values())
	var rest := []
	for list: PackedInt32Array in lists[0]:
		var tree := PackedInt32Array()
		var hung := PackedInt32Array()
		for t in range(0, list.size(), 3):
			(hung if fruit[list[t]] else tree).append_array(list.slice(t, t + 3))
		rest.append(tree)
		lists[1].append(hung)
	var out := []
	for half: Array in [rest, lists[1]]:
		var arrays: Array = parts[0].duplicate()
		arrays[Mesh.ARRAY_INDEX] = half[0]
		var simpler := {}
		var from: int = half.size() - parts[1].size()
		for k in parts[1].size():
			simpler[parts[1].keys()[k]] = half[from + k]
		out.append([arrays, simpler] + ([half[1]] if parts.size() > 2 else []))
	var small := CutUp._only(out[1][0], out[1][0][Mesh.ARRAY_INDEX], out[1][1])
	out[1] = [small[0], small[1]]
	return out


## Fruit that was drawn along with the trees in `tall` gets a foot of its own.
func _hung(parts: Array) -> Array:
	var at: PackedVector3Array = parts[0][Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = parts[0][Mesh.ARRAY_COLOR]
	var halves := _in_two(parts, func(_a: Array, i: int) -> bool:
		return colors[i].r > colors[i].g and _bears.any(func(b: Array) -> bool: return colors[i].r > colors[i].g * b[2] and at[i].distance_to(b[0]) < b[1]))
	var feet: PackedFloat32Array = halves[1][0][Mesh.ARRAY_CUSTOM1]
	for i in range(0, feet.size(), 2):
		feet[i] += FRUIT_FOOT.x
		feet[i + 1] += FRUIT_FOOT.z
	halves[1][0][Mesh.ARRAY_CUSTOM1] = feet
	return halves


## A plant from the garden growing wild: without the mound of soil it was set in. `gift` is what it bears.
func put_wild(id: String, stage: int, there: Transform3D, off := 0.0, gift := false) -> void:
	var key := "wild %s %d %s %.3f" % [id, stage, gift, off]
	if not _models.has(key):
		var parts := Better.parts_of(simpler(PlantModels.gift(id) if gift else PlantModels.body(id, stage), off)).slice(0, 2)
		if not gift:
			parts = PlantModels.without_soil(parts)
		_models[key] = parts
	_groups[SINKS].append([_models[key], there, Color.WHITE])


## Remembers a small thing that somebody may touch, thinking it can be taken. The words are in steps.bits.
func lies(what: String, at: Vector3) -> void:
	if _shore.inside(at.x, at.z):
		_shore.bits.append([what, at])


## Puts down `count` of them, chosen from `ids`, wherever `allowed` (a point in, true or false out) says yes. Blocked
## tiles and water are left out unless `anywhere`. Sizes lie between the two numbers.
func scatter(ids: Array, count: int, area: Rect2, allowed := Callable(), sizes := Vector2(0.8, 1.2), how := SMALL, anywhere := false) -> void:
	for i in count:
		var id: String = ids[rng.randi() % ids.size()]
		var turn := rng.randf() * TAU
		var size := rng.randf_range(sizes.x, sizes.y)
		for go in 12:
			var x := rng.randf_range(area.position.x, area.end.x)
			var z := rng.randf_range(area.position.y, area.end.y)
			var at := Vector3(x, _shore.floor_at(x, z), z)
			if not anywhere and (at.y < 0.0 or _shore.is_blocked(at)) or allowed.is_valid() and not allowed.call(at):
				continue
			put(id, at, turn, size, how)
			break


## Everything drawn into `tall` since the last call stands here, and sinks as one.
func stands(at: Vector3) -> void:
	var from := tall.anchors.size()
	tall.anchors.resize(tall.points.size())
	for i in range(from, tall.points.size()):
		tall.anchors[i] = Vector2(at.x, at.z)


func shore() -> Shore:
	return _shore


## The three finished nodes, or null for a group with nothing in it.
func finish(look: Look) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for how: int in [STANDS, SINKS, SMALL]:
		var own: MeshKit = [kit, tall, small][how]
		if not own.points.is_empty():
			var drawn := _fine_enough(Better.parts_of(own.mesh()), close)
			for half: Array in _hung(drawn) if how == SINKS and not _bears.is_empty() else [drawn]:
				_groups[how].append([half, Transform3D.IDENTITY, Color.WHITE])
		if _groups[how].is_empty():
			out.append(null)
			continue
		var node := MeshInstance3D.new()
		node.name = "nature_%d" % how
		var cuts: bool = apart and _groups[how].reduce(func(so_far: int, thing: Array) -> int: return so_far + CutUp.weight(thing[0]), 0) > CutUp.WORTH
		if cuts:
			_cut(node, _groups[how], how == SINKS)
		if not cuts or how != SMALL:  # Small things are never seen from far off, so only their pieces are.
			node.mesh = _join(_groups[how], how == SINKS, how != SMALL)
		node.material_override = look.tall if how == SINKS else look.paint
		if how == SMALL:
			node.set_meta("no_shadow", true)
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		out.append(node)
	return out


## The same for one large drawing that throws its shadow by a twin.
static func cut_up(node: MeshInstance3D) -> void:
	if node.mesh and node.mesh.get_surface_count() > 0 and (node.mesh as ArrayMesh).surface_get_array_index_len(0) / 3 > CutUp.WORTH and node.mesh.has_meta("from"):
		_cut(node, [[Better.parts_of(node.mesh).slice(0, 2), Transform3D.IDENTITY, Color.WHITE]], false)


## Beside the game. The pieces are there a moment later, and until then the whole is drawn.
static func _cut(node: MeshInstance3D, things: Array, sinks: bool) -> void:
	var id := node.get_instance_id()
	var task := [0]
	task[0] = WorkerThreadPool.add_task(func() -> void:
		var joins := CutUp.share(things).map(func(piece: Array) -> Join:
			var j := _joined(piece, sinks)
			j.copies()
			return j)
		_hang.call_deferred(id, joins, task))


static func _hang(id: int, joins: Array, task: Array) -> void:
	WorkerThreadPool.wait_for_task_completion(task[0])
	var node := instance_from_id(id) as MeshInstance3D
	if node == null:
		return
	for j: Join in joins:
		var piece := MeshInstance3D.new()
		piece.mesh = j.mesh()
		piece.material_override = node.material_override
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piece.set_meta("no_shadow", true)
		piece.set_meta("piece", true)
		if Shore._is_wide(node.mesh):
			piece.lod_bias = Shore.UP_CLOSE  # As the whole has it for somebody who stands on it.
		node.add_child(piece)
	node.set_meta("pieces", true)
	if node.get_parent() is Shore:
		(node.get_parent() as Shore).pieces_came(node)
	show_pieces(node, node.layers == 2)


## Whether something that was cut is drawn whole, as part of the distance, or in its pieces.
static func show_pieces(node: MeshInstance3D, far: bool) -> void:
	node.layers = 2 if far else 1 if node.mesh == null else 0
	for piece in node.get_children():
		if piece.has_meta("piece"):
			piece.visible = not far


static func _join(things: Array, sinks: bool, shaded := false) -> ArrayMesh:
	return _joined(things, sinks, shaded).mesh()


static func _joined(things: Array, sinks: bool, shaded := false) -> Join:
	var j := Join.new()
	j.sinks = sinks
	j.shaded = shaded
	for thing: Array in things:
		j.add_parts(thing[0], thing[1], -1, thing[2])
	return j


static func _foot(id: String) -> float:
	for kind: String in FOOT:
		if id.begins_with(kind):
			return FOOT[kind]
	return 0.0


## The sculpted model, or the stand-in.
static func mesh(id: String) -> Mesh:
	if ResourceLoader.exists(SCULPT):
		var sculpted: Mesh = load(SCULPT).mesh(id)
		if sculpted:
			return sculpted
	return _plain(id).mesh()


static func _model(id: String, off := 0.0) -> Array:
	var key := id if off == 0.0 else "%s %.3f" % [id, off]
	if not _models.has(key):
		_models[key] = Better.parts_of(simpler(mesh(id), off))
	return _models[key]


## What was drawn for one place only, without the triangles that change its shape by less than `off`.
static func _fine_enough(parts: Array, off: float) -> Array:
	var best := 0.0
	for each: float in parts[1]:
		if each <= off:
			best = maxf(best, each)
	if best > 0.0:
		parts[0][Mesh.ARRAY_INDEX] = parts[1][best]
	return parts


## The lightest copy of a mesh that is at most `off` metres from its true shape. One joined mesh is drawn in full as
## soon as the camera is among the things in it, so what needn't be so fine has to go in lighter.
static func simpler(whole: Mesh, off: float) -> Mesh:
	var parts := Better.parts_of(whole)
	var best := 0.0
	for each: float in parts[1]:
		if each <= off + 0.0005:
			best = maxf(best, each)
	return MeshKit._only(parts[0], parts[1][best]) if best > 0.0 else whole


# --- Stand-ins ---------------------------------------------------------------------------------------------------
# Each stands on its foot at the middle, faces +z and is its natural size in metres, as the sculpted ones do.


static func _plain(id: String) -> MeshKit:
	var m := MeshKit.new(hash(id) % 1000)
	var which := id.unicode_at(id.length() - 1) - 97 if id[-2] == "_" else 0  # The letter at the end: a is 0.
	var kind := id.substr(0, id.length() - 2) if id[-2] == "_" else id
	match kind:
		"rock_small", "rock_mid", "boulder":
			var s: float = {"rock_small": 0.30, "rock_mid": 0.85, "boulder": 1.7}[kind]
			var wide := Vector3([1.0, 0.8, 1.15][which % 3], [0.62, 0.85, 0.5][which % 3], [0.85, 0.75, 0.95][which % 3]) * s
			m.ball(Vector3(0, wide.y * 0.45, 0), wide, m.vary(Color("b0a48f")), 10, 7, 0.10)
			if kind == "boulder":
				m.ball(Vector3(s * 0.75, s * 0.18, s * 0.35), wide * 0.42, m.vary(Color("a89c88")), 8, 6, 0.10)
		"palm_tall", "palm_lean":
			Scenery.palm(m, Vector3.ZERO, 1.25 if id == "palm_tall" else 1.05)
		"broadleaf":
			Scenery.broadleaf(m, Vector3.ZERO, 1.4)
		"mangrove":
			Scenery.mangrove(m, Vector3.ZERO, 1.2)
		"banksia":
			Scenery.banksia(m, Vector3.ZERO, 1.2)
		"tree_fern":
			Scenery.tree_fern(m, Vector3.ZERO, 1.0)
		"driftwood":
			var long: float = [0.9, 0.6, 1.3][which % 3]
			m.tube([Vector3(-long, 0.09, 0.05), Vector3(0, 0.13, -0.05), Vector3(long, 0.10, 0.10)], [0.08, 0.12, 0.05], Color("cdbd9f"), 8, 8)
			m.tube([Vector3(long * 0.2, 0.16, 0), Vector3(long * 0.45, 0.42, -0.2)], [0.06, 0.02], Color("c2b193"), 6, 3)
		"shell_fan":
			m.surf(10, 5, func(u: float, v: float) -> Vector3:
				var a := lerpf(-1.25, 1.25, u)
				return Vector3(sin(a) * 0.11 * v, 0.012 + 0.05 * sin(v * PI * 0.85) + 0.006 * cos(u * PI * 10.0) * v, cos(a) * 0.12 * v - 0.04),
				func(_u: float, v: float, _p: Vector3) -> Color: return Color("e79a86").lerp(Color("fbeadb"), v), false, false)
		"shell_spiral", "shell_cone":
			var fat := 0.055 if id == "shell_spiral" else 0.035
			m.tube([Vector3(-0.09, 0.03, 0), Vector3(-0.02, 0.05, 0.01), Vector3(0.05, 0.045, 0), Vector3(0.12, 0.03, -0.01)], [fat * 0.6, fat, fat * 0.55, 0.006], func(_u: float, v: float, _p: Vector3) -> Color:
				return Color("f6e6cf").lerp(Color("b9744f"), 0.5 + 0.5 * sin(v * 30.0)), 9, 12)
		"starfish":
			for i in 5:
				var a := i * TAU / 5.0
				m.tube([Vector3(0, 0.03, 0), Vector3(cos(a) * 0.08, 0.035, sin(a) * 0.08), Vector3(cos(a) * 0.16, 0.015, sin(a) * 0.16)], [0.045, 0.035, 0.010], Color("d9694a"), 6, 4)
		"urchin":
			m.ball(Vector3(0, 0.07, 0), Vector3(0.10, 0.075, 0.10), Color("6a4a72"), 10, 6)
			for i in 22:
				var d := Vector3(cos(i * 2.4) * 0.8, 0.25 + 0.75 * fposmod(i * 0.37, 1.0), sin(i * 2.4) * 0.8).normalized()
				m.stick(Vector3(0, 0.07, 0) + d * 0.07, Vector3(0, 0.07, 0) + d * 0.15, 0.006, Color("4b2f55"), 4)
		"coral":
			var c: Color = [Color("e2866a"), Color("e9b27a"), Color("c96f86")][which % 3]
			for i in 6:
				var a := i * TAU / 6.0 + which
				m.tube([Vector3.ZERO, Vector3(cos(a) * 0.08, 0.13, sin(a) * 0.08), Vector3(cos(a) * 0.20, 0.26 + 0.05 * sin(i * 2.0), sin(a) * 0.20)], [0.05, 0.04, 0.03], m.vary(c), 6, 5)
		"seaweed":
			for i in 5:
				var a := i * 1.3 + which
				var long := 0.35 + 0.1 * sin(i * 2.0)
				m.surf(1, 6, func(u: float, v: float) -> Vector3:
					return Vector3(cos(a) * long * (v - 0.4) + 0.05 * sin(v * 9.0) * sin(a), 0.02 + 0.015 * sin(v * 12.0 + i), sin(a) * long * (v - 0.4) + (u - 0.5) * 0.06),
					m.vary(Color("5b6b35") if which == 0 else Color("7a4a3a")), false, false)
		"reeds":
			for i in 9:
				var a := i * 2.4
				var at := Vector3(cos(a), 0, sin(a)) * 0.05 * sqrt(i)
				m.blade(at, Vector3(cos(a) * 0.12, 1.25 + 0.2 * sin(i * 1.7), sin(a) * 0.12), 0.030, Color("5f8a4a"), Color("c2cf7a"), 0.2, 0.10)
			for i in 3:
				var at := Vector3(0.07 * i - 0.07, 1.15 + 0.12 * i, 0.03)
				m.stick(Vector3(at.x, 0, at.z), at, 0.010, Color("7a8a4a"), 5)
				m.ball(at, Vector3(0.032, 0.11, 0.032), Color("7a4a32"), 7, 6)
		"fern":
			Scenery.fern(m, Vector3.ZERO, 0.9 if which == 0 else 0.65)
		"shrub_pink", "shrub_white":
			for i in 5:
				var a := i * 2.4
				m.ball(Vector3(cos(a) * 0.2, 0.26 + 0.05 * sin(i * 2.0), sin(a) * 0.2), Vector3(0.30, 0.24, 0.28), m.vary(Color("4f8a50")), 8, 6, 0.12)
			for i in 14:
				var a := i * 2.4
				var r := 0.10 * sqrt(i)
				m.ball(Vector3(cos(a) * r, 0.50 - 0.35 * r, sin(a) * r), 0.045, Color("ef7fa6") if id == "shrub_pink" else Color("fbf4e6"), 6, 4)
		"water_lily":
			m.ball(Vector3(0, 0.02, 0), Vector3(0.34, 0.022, 0.34), m.vary(Color("5d9a4c")), 14, 4)
			m.daisy(Vector3(0.05, 0.09, 0), 0.16, Color("f7dbe6"), Color("f6d36b"), 9)
		"stack":
			var high := 7.5 if which == 0 else 5.5
			m.tube([Vector3(0, -1.5, 0), Vector3(0.2, high * 0.4, 0), Vector3(-0.1, high * 0.8, 0.1), Vector3(0, high, 0)], [2.0, 1.5, 1.25, 0.7], Color("a08a72"), 9, 8)
		_:
			push_error("No natural thing called " + id)
			m.ball(Vector3(0, 0.1, 0), 0.1, Color("ff00ff"))
	return m
