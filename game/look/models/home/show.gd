extends RefCounted
## Things that make a home somebody's own: signs, a flag, a statue, a clock, pictures and curious things to look at.
## See FurnitureModels for what these constants mean.

const HEIGHT := {"narrow_cabinet": 1.86, "short_photo_line": 2.36, "long_photo_line": 2.36, "name_sign": 1.42, "welcome_sign": 1.72, "flag": 2.62, "crab_statue": 1.02, "harbour_clock": 2.22, "cabinet": 1.86,
	"picture_frame": 1.22, "large_picture_frame": 1.50, "fish_bowl": 0.74, "rock_pool": 0.42, "shell_mobile": 1.90, "bottle_tree": 1.86, "photo_line": 2.36}
const UNDER := {"narrow_cabinet": [0.52, 0.42, 0.80], "short_photo_line": [[-0.86, 0.0, 0.26, 0.26, 0.75], [0.86, 0.0, 0.26, 0.26, 0.75]], "long_photo_line": [[-1.84, 0.0, 0.26, 0.26, 0.75], [1.84, 0.0, 0.26, 0.26, 0.75]], "name_sign": [0.40, 0.30, 0.72], "welcome_sign": [[-0.36, 0.0, 0.26, 0.26, 0.75]], "flag": [[-0.37, 0.0, 0.28, 0.28, 0.78]],
	"crab_statue": [0.52, 0.52, 0.80], "harbour_clock": [0.44, 0.44, 0.80], "cabinet": [1.02, 0.42, 0.80], "picture_frame": [0.56, 0.36, 0.72], "large_picture_frame": [0.56, 0.38, 0.74],
	"fish_bowl": [0.46, 0.46, 0.80], "rock_pool": [1.0, 0.52, 0.78], "shell_mobile": [[-0.34, 0.0, 0.30, 0.28, 0.78]], "bottle_tree": [0.40, 0.38, 0.76],
	"photo_line": [[-1.34, 0.0, 0.26, 0.26, 0.75], [1.34, 0.0, 0.26, 0.26, 0.75]]}
const TOUCH := {"narrow_cabinet": [Vector3(0, 1.0, 0), Vector3(0, 0.5, 0)], "short_photo_line": [Vector3(-0.61, 1.9, 0), Vector3(-0.20, 1.9, 0), Vector3(0.20, 1.9, 0), Vector3(0.61, 1.9, 0), Vector3(-0.86, 0.9, 0), Vector3(0.86, 0.9, 0)], "long_photo_line": [Vector3(-1.43, 1.9, 0), Vector3(-1.02, 1.9, 0), Vector3(-0.61, 1.9, 0), Vector3(-0.20, 1.9, 0), Vector3(0.20, 1.9, 0), Vector3(0.61, 1.9, 0), Vector3(1.02, 1.9, 0), Vector3(1.43, 1.9, 0), Vector3(-1.84, 0.9, 0), Vector3(1.84, 0.9, 0)], "name_sign": [Vector3(0, 1.04, 0), Vector3(-0.30, 1.04, 0), Vector3(0.30, 1.04, 0), Vector3(0, 0.4, 0)],
	"welcome_sign": [Vector3(0.12, 0.98, 0), Vector3(-0.36, 0.6, 0)], "flag": [Vector3(0.10, 2.22, 0), Vector3(-0.37, 1.2, 0), Vector3(-0.37, 0.3, 0)],
	"harbour_clock": [Vector3(0, 1.66, 0), Vector3(0, 0.6, 0)], "cabinet": [Vector3(-0.42, 0.9, 0), Vector3(0.42, 0.9, 0), Vector3(0, 0.5, 0)],
	"rock_pool": [Vector3(-0.60, 0.2, 0), Vector3(0, 0.15, 0), Vector3(0.60, 0.2, 0)], "shell_mobile": [Vector3(0.06, 1.1, 0), Vector3(-0.34, 0.5, 0)],
	"bottle_tree": [Vector3(0, 1.25, 0), Vector3(0, 0.5, 0)], "large_picture_frame": [Vector3(0, 1.10, 0), Vector3(0, 0.70, 0)],
	"photo_line": [Vector3(-1.02, 1.94, 0), Vector3(-0.61, 1.90, 0), Vector3(-0.20, 1.88, 0), Vector3(0.20, 1.88, 0), Vector3(0.61, 1.90, 0), Vector3(1.02, 1.94, 0), Vector3(-1.34, 0.9, 0), Vector3(1.34, 0.9, 0)]}
const PAINT := {"narrow_cabinet": Color("3f8088"), "name_sign": Color("2f7f8c"), "welcome_sign": Color("4f8a5c"), "flag": Color("35749a"), "cabinet": Color("3f8088"), "picture_frame": Color("d8933c"), "large_picture_frame": Color("d8933c"),
	"harbour_clock": Color("b8493a")}
const MATTER := {"narrow_cabinet": "wood", "short_photo_line": "wood", "long_photo_line": "wood", "name_sign": "wood", "welcome_sign": "wood", "flag": "wood", "crab_statue": "stone", "harbour_clock": "wood", "cabinet": "wood",
	"picture_frame": "wood", "large_picture_frame": "wood", "fish_bowl": "stone", "rock_pool": "stone", "shell_mobile": "wood", "bottle_tree": "wood", "photo_line": "wood"}
## What moves, and whatever dress() puts something else in place of.
const MOVES := {"short_photo_line": {"pictures": Vector3.ZERO}, "long_photo_line": {"pictures": Vector3.ZERO}, "name_sign": {"name": Vector3.ZERO}, "welcome_sign": {"board": Vector3(0.12, 1.42, 0)}, "flag": {"emblem": Vector3.ZERO},
	"crab_statue": {"crab": Vector3(0, 0.44, 0)}, "harbour_clock": {"hour": DIAL, "minute": DIAL}, "picture_frame": {"picture": Vector3.ZERO}, "large_picture_frame": {"picture": Vector3.ZERO},
	"fish_bowl": {"fish": BOWL}, "rock_pool": {"left": ANEMONES[0], "right": ANEMONES[1], "shrimp": Vector3(0.02, 0.17, 0.02)},
	"shell_mobile": {"ring": Vector3(0.12, 1.70, 0)}, "photo_line": {"pictures": Vector3.ZERO}}

const DIAL := Vector3(0, 1.66, 0.185)
const BOWL := Vector3(0, 0.62, 0)
const ANEMONES := [Vector3(-0.44, 0.15, 0.05), Vector3(0.42, 0.15, -0.09)]
const FRAME := Vector2(0.80, 0.60)  ## The picture inside the frame.
const LARGE := Vector2(0.72, 0.86)  ## The same in the large one, which is the shape of a postcard.
const LARGE_AT := 0.89  ## How high its middle is.
const LEAN := 0.13  ## How far the frame leans back.
## Where finds stand in things that hold some, see core/shelf.gd.
const SHELF := {"narrow_cabinet": [Vector3(-0.19, 1.03, 0.02), Vector3(0.19, 1.03, 0.02), Vector3(-0.19, 0.45, 0.02), Vector3(0.19, 0.45, 0.02)], "cabinet": [Vector3(-0.63, 1.03, 0.02), Vector3(-0.21, 1.03, 0.02), Vector3(0.21, 1.03, 0.02), Vector3(0.63, 1.03, 0.02),
	Vector3(-0.63, 0.45, 0.02), Vector3(-0.21, 0.45, 0.02), Vector3(0.21, 0.45, 0.02), Vector3(0.63, 0.45, 0.02)]}
const PEGS := {"short_photo_line": 4, "photo_line": 6, "long_photo_line": 8}  ## On a line for pictures.

static var hour := 10.15  ## What clocks show when they are drawn. play/home/show.gd keeps it right.
static var _made := {}


# --- What is on them ----------------------------------------------------------------------------------------------


static func state(thing: Dictionary, sim: Sim) -> String:
	if thing.id == "name_sign":
		return str(sim.state.crab.name)
	return PhotoModels.state(thing, sim) if thing.id in ["picture_frame", "large_picture_frame"] else ""


## Where peg `i` is on a line with so many.
static func peg(i: int, of := 6) -> Vector3:
	var x := (i - (of - 1) * 0.5) * 0.408
	var end := of * 0.204 + 0.116  # The string is as high at the posts however far apart they are.
	return Vector3(x, 2.255 - 0.153 * (1.0 - x * x / (end * end)), 0.0)


static func pegged(thing: Dictionary) -> Array:
	var on: Variant = HomeSet.own(thing, "pegs", [])
	var out: Array = on.duplicate() if on is Array else []
	out.resize(PEGS.get(thing.id, 0))
	return out.map(func(p: Variant) -> String: return p if p is String else "")


static func dress(node: Node3D, thing: Dictionary, look: Look, sim: Sim) -> void:
	var dye := FurnitureModels.dye_of(thing)
	match thing.id:
		"name_sign":
			var called := str(sim.state.crab.name)
			_instead(node, "name", _once("name:" + called, func(m: MeshKit) -> void: _write_name(m, called)) if CarvedLetters.can_write(called) else null, look)
		"welcome_sign":
			var picture := str(HomeSet.own(thing, "picture", "teacup"))
			var board := node.get_node("board") as Node3D
			if picture in Relief.PICTURES and picture != "teacup":
				for old in board.get_children():
					old.free()
				var mesh := _once("board:" + picture, func(m: MeshKit) -> void: _hanging_board(m, picture))
				look.put_mesh(ObjectModels._dyed(mesh, thing.id, dye), board, -MOVES.welcome_sign.board)
		"flag":
			var picture := str(HomeSet.own(thing, "picture", "crab"))
			_instead(node, "emblem", _once("emblem:" + picture, func(m: MeshKit) -> void: _emblem(m, picture)) if picture in Relief.PICTURES else null, look, thing)
		"crab_statue":
			var kind := str(HomeSet.own(thing, "kind", "teacup"))
			_instead(node, "crab", _once("statue:" + kind, func(m: MeshKit) -> void: _stone_crab(m, kind)) if SmallCrabModels.has(kind) else null, look)
		"harbour_clock":
			set_hands(node)
		"picture_frame", "large_picture_frame":
			var large: bool = thing.id == "large_picture_frame"
			var part := _instead(node, "picture", in_frame(sim, thing, LARGE if large else FRAME), look)
			part.transform = Transform3D(Basis(Vector3.RIGHT, -LEAN), picture_middle(LARGE_AT if large else 0.76))
		"photo_line", "short_photo_line", "long_photo_line":
			_instead(node, "pictures", null, look)
			var on := pegged(thing)
			for i in on.size():
				var what: String = on[i].get_slice(":", 0)
				var id: String = on[i].get_slice(":", 1)
				var turn := Transform3D(Basis(Vector3.BACK, 0.05 * sin(i * 2.4 + 1.0)), peg(i, on.size()))
				if what == "painting":
					look.put_mesh(_card(), node).transform = turn
					look.put_mesh(PaintingModels.mesh(Paintings.by_id(sim, id), 0.33, 0.2475), node).transform = turn * Transform3D(Basis(), Vector3(0, -0.205, 0.012))
				elif what == "flower":
					look.put_mesh(_once("flower:" + id, func(m: MeshKit) -> void: _pressed(m, id)), node).transform = turn


## Puts a mesh where a part that never moves by itself was, straight on the thing, so that it can be drawn along with
## everything else that stands still. With null, the part is left as it was drawn, or goes if it has nothing to show.
static func _instead(node: Node3D, part: String, mesh: Mesh, look: Look, dyed := {}) -> MeshInstance3D:
	var holder := node.get_node(part)
	var usual := holder.get_child(0) as MeshInstance3D
	var out: MeshInstance3D
	if mesh != null:
		out = look.put_mesh(mesh if dyed.is_empty() else ObjectModels._dyed(mesh, dyed.id, FurnitureModels.dye_of(dyed)), node)
	elif usual.mesh != null and usual.mesh.get_surface_count() > 0 and part != "pictures":
		out = look.put_mesh(usual.mesh, node)
	node.remove_child(holder)
	holder.free()
	return out


static func _once(key: String, draw: Callable) -> ArrayMesh:
	if not _made.has(key):
		if _made.size() > 90:
			_made.clear()
		var m := MeshKit.new(hash(key) % 1000)
		draw.call(m)
		_made[key] = m.mesh()
	return _made[key]


## Whatever else can be on them, for tools/improve_meshes.py. Names and paintings are different in every home.
static func make_more() -> void:
	for picture: String in Relief.PICTURES:
		_once("board:" + picture, func(m: MeshKit) -> void: _hanging_board(m, picture))
		_once("emblem:" + picture, func(m: MeshKit) -> void: _emblem(m, picture))
	for id: String in Wardrobe.dyes():
		_once("flower:" + id, func(m: MeshKit) -> void: _pressed(m, id))
	_card()


# --- Signs --------------------------------------------------------------------------------------------------------


## A foot of stones for a post.
static func _stones(m: MeshKit, at: Vector3, count := 5, out := 0.13) -> void:
	for i in count:
		var a := i * TAU / count + 0.4
		m.ball(at + Vector3(cos(a) * out, 0.045, sin(a) * out), Vector3(0.080, 0.075, 0.080), m.vary(HomeKit.STONE, 0.06), 7, 5, 0.06)


## A scallop shell standing up, facing +z.
static func _scallop(m: MeshKit, at: Vector3, size: float, color: Color) -> void:
	for side: float in [1.0, -1.0]:
		m.surf(14, 3, func(u: float, v: float) -> Vector3:
			var a := lerpf(-1.32, 1.32, u)
			var ridge := 0.5 + 0.5 * cos(u * TAU * 7.0)
			var r := v * (1.0 + 0.05 * ridge) * (0.92 + 0.08 * cos(a))
			return at + Vector3(sin(a) * r, cos(a) * r - 0.12, side * (0.20 * sin(v * PI * 0.94 + 0.12) + 0.05 * ridge * v)) * size, func(u: float, v: float, _p: Vector3) -> Color:
				return color.lerp(Color("fbf0dc"), (0.5 + 0.5 * cos(u * TAU * 7.0)) * 0.55 * v + 0.15), false, true)
	for x: float in [-1.0, 1.0]:
		m.ball(at + Vector3(x * 0.20, -0.10, 0) * size, Vector3(0.16, 0.09, 0.12) * size, color.lightened(0.1), 6, 3)


static func _name_sign(m: MeshKit) -> void:
	var painted: Color = PAINT.name_sign
	_stones(m, Vector3(0, 0, -0.09))
	m.part(1, "post")
	m.tube([Vector3(0.01, 0, -0.09), Vector3(-0.01, 0.6, -0.09), Vector3(0, 1.20, -0.09)], [0.075, 0.066, 0.060], HomeKit.WOOD, 9, 5)
	m.part(2, "lay")
	Relief.slab(m, Vector3(0, 1.04, 0), Vector3(1.0, 0.44, 0.085), HomeKit.PALE_WOOD, 5.0, 24)
	m.part(3, "lay")
	Relief.slab(m, Vector3(0, 1.04, 0.030), Vector3(0.915, 0.355, 0.06), painted, 5.0, 24)
	m.part(4, "rope")
	HomeKit.binding(m, Vector3(0, 0.70, -0.09), 0.072, 0.10, 3)
	for x: float in [-1.0, 1.0]:  # Two pegs, and bands on the back.
		m.tube([Vector3(x * 0.38, 0.86, -0.055), Vector3(x * 0.38, 1.22, -0.055)], [0.032, 0.032], HomeKit.DARK_WOOD, 6, 1)
	m.part(5, "hang")
	_scallop(m, Vector3(0, 1.27, -0.02), 0.15, HomeKit.CORAL)


## What is on it until the crab has a name, and for a name these letters can't write.
static func _name_sign__name(m: MeshKit) -> void:
	var place := Relief.flat(1.0)
	Relief.facing(m, Vector3(0, 1.04, 0.060))
	var cream := Color("fdf3dc")
	Relief.stroke(m, range(28).map(func(i: int) -> Vector2: return Vector2.from_angle(i * 0.46) * (0.010 + 0.0044 * i)), range(28).map(func(i: int) -> float: return 0.010 + 0.0006 * i), 0.030, cream, place)
	for s: float in [-1.0, 1.0]:
		Relief.stroke(m, range(13).map(func(i: int) -> Vector2: return Vector2(s * (0.18 + i * 0.018), 0.024 * sin(i * 0.80))), 0.018, 0.026, cream, place)
	m.xf = Transform3D.IDENTITY


static func _write_name(m: MeshKit, called: String) -> void:
	Relief.facing(m, Vector3(0, 1.04, 0.058))
	CarvedLetters.write(m, called, Vector2(0.83, 0.265), 0.036, Color("fdf3dc"), Relief.flat(1.0))
	m.xf = Transform3D.IDENTITY


static func _welcome_sign(m: MeshKit) -> void:
	_stones(m, Vector3(-0.36, 0, 0), 5, 0.06)
	m.part(1, "post")
	m.tube([Vector3(-0.36, 0, 0), Vector3(-0.375, 0.8, 0), Vector3(-0.36, 1.64, 0)], [0.075, 0.066, 0.058], HomeKit.WOOD, 8, 5)
	m.ball(Vector3(-0.36, 1.66, 0), Vector3(0.080, 0.060, 0.080), HomeKit.DARK_WOOD, 8, 5)
	m.part(2, "lay")
	m.tube([Vector3(-0.45, 1.47, 0), Vector3(0.10, 1.50, 0), Vector3(0.48, 1.47, 0)], [0.046, 0.044, 0.038], HomeKit.WOOD, 8, 5)
	m.tube([Vector3(-0.36, 1.16, 0), Vector3(-0.24, 1.34, 0), Vector3(-0.07, 1.48, 0)], [0.030, 0.032, 0.030], HomeKit.DARK_WOOD, 7, 5)
	m.part(3, "rope")
	HomeKit.binding(m, Vector3(-0.36, 1.48, 0), 0.066, 0.13, 3)
	for x: float in [-0.09, 0.33]:
		m.tube(Relief.arc(Vector2(x, 1.48), 0.050, 0, 360, 8).map(func(p: Vector2) -> Vector3: return Vector3(x, p.y, p.x - x)), range(9).map(func(_i: int) -> float: return 0.017), HomeKit.ROPE, 5, 8)


static func _welcome_sign__board(m: MeshKit) -> void:
	_hanging_board(m, "teacup")


static func _hanging_board(m: MeshKit, picture: String) -> void:
	var middle := Vector3(0.12, 0.98, 0)
	for x: float in [-0.09, 0.33]:
		m.tube([Vector3(x, 1.44, 0), Vector3(x, 1.20, 0)], [0.015, 0.015], HomeKit.ROPE, 5, 1)
	Relief.slab(m, middle, Vector3(0.70, 0.62, 0.075), HomeKit.PALE_WOOD, 3.4, 22)
	Relief.slab(m, middle, Vector3(0.62, 0.54, 0.105), PAINT.welcome_sign, 3.4, 22)
	for turn: float in [0.0, PI]:
		Relief.facing(m, middle + Vector3(0, 0, 0.052 * (1.0 if turn == 0.0 else -1.0)), turn)
		Relief.picture(m, picture, 0.095, Relief.flat(0.232))
	m.xf = Transform3D.IDENTITY


# --- The flag ----------------------------------------------------------------------------------------------------

const CLOTH := Rect2(-0.335, 1.86, 0.96, 0.69)  ## From the pole outwards and upwards.


static func _wave(x: float, y: float) -> Vector3:
	var u := (x - CLOTH.position.x) / CLOTH.size.x
	return Vector3(x - 0.05 * u * u, y - 0.07 * u * u, (0.075 * sin(u * 6.6 + 0.4) - 0.03) * minf(u * 2.4, 1.0) + 0.02 * u * sin(y * 5.0))


static func _flap(x: float) -> float:
	return 0.085 * pow(maxf(0.0, (x - CLOTH.position.x) / CLOTH.size.x), 1.4)


static func _flag(m: MeshKit) -> void:
	_stones(m, Vector3(-0.37, 0, 0), 5, 0.06)
	m.part(1, "post")
	m.tube([Vector3(-0.37, 0, 0), Vector3(-0.365, 1.3, 0), Vector3(-0.37, 2.56, 0)], [0.054, 0.045, 0.034], HomeKit.PALE_WOOD, 7, 3)
	m.ball(Vector3(-0.37, 2.57, 0), 0.058, HomeKit.BRASS, 8, 5)
	m.part(3, "rope")
	for y: float in [CLOTH.position.y + 0.06, CLOTH.end.y - 0.06]:
		HomeKit.binding(m, Vector3(-0.368, y, 0), 0.047, 0.04, 1)
	m.tube([Vector3(-0.325, 0.98, 0.025), Vector3(-0.300, 1.4, 0.035), Vector3(-0.335, 1.92, 0.015)], [0.009, 0.009, 0.009], HomeKit.ROPE, 4, 2)
	m.tube([Vector3(-0.37, 0.93, 0.055), Vector3(-0.37, 1.05, 0.055)], [0.022, 0.022], HomeKit.DARK_WOOD, 6, 1)


static func _flag__emblem(m: MeshKit) -> void:
	_emblem(m, "crab")


## The cloth, with a picture sewn on both sides that goes where the cloth goes.
static func _emblem(m: MeshKit, picture: String) -> void:
	var cloth: Color = PAINT.flag
	m.part(1, "drape")
	var us := [0.0, 0.05, 0.05] + range(1, 10).map(func(i: int) -> float: return 0.05 + 0.90 * i / 10.0) + [0.95, 0.95, 1.0]
	var vs := [0.0, 0.08, 0.08, 0.29, 0.50, 0.71, 0.92, 0.92, 1.0]  # Twice where the hem is, so that it is sharp.
	m.surf(us.size() - 1, vs.size() - 1, func(u: float, v: float) -> Vector3:
		return _wave(CLOTH.position.x + float(us[roundi(u * (us.size() - 1))]) * CLOTH.size.x, CLOTH.position.y + float(vs[roundi(v * (vs.size() - 1))]) * CLOTH.size.y),
		func(u: float, v: float, _p: Vector3) -> Color:
			return cloth if roundi(u * (us.size() - 1)) in range(2, us.size() - 2) and roundi(v * (vs.size() - 1)) in range(2, vs.size() - 2) else HomeKit.CANVAS, false, true,
		func(u: float, _v: float) -> float: return _flap(CLOTH.position.x + float(us[roundi(u * (us.size() - 1))]) * CLOTH.size.x))
	var middle := CLOTH.get_center() + Vector2(-0.01, 0)
	for side: float in [1.0, -1.0]:
		m.xf = Transform3D(Basis(Vector3.UP, 0.0 if side > 0.0 else PI) * Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO)
		Relief.picture(m, picture, 0.016, func(x: float, y: float, high: float) -> Vector3:
			var p := _wave(middle.x + side * x * 0.255, middle.y + y * 0.255)
			return Vector3(p.x * side, p.z * side + 0.007 + high, -p.y),
			func(x: float) -> float: return _flap(middle.x + side * x * 0.255))
	m.xf = Transform3D.IDENTITY


# --- The statue --------------------------------------------------------------------------------------------------


static func _crab_statue(m: MeshKit) -> void:
	var stone := Color("a9a59c")
	m.part(1, "set")
	for row: Array in [[1, 0.075, 0.96, 0.15, 0.02], [2, 0.245, 0.78, 0.20, 0.0], [3, 0.395, 0.90, 0.10, 0.0]]:
		m.part(row[0], "set")
		m.xf = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, row[1], 0))
		Relief.slab(m, Vector3.ZERO, Vector3(row[2], row[2] * 0.96, row[3]), m.vary(stone, 0.03), 5.0, 20)
	m.xf = Transform3D.IDENTITY
	for i in 5:  # Moss, where the rain runs down.
		var a := 2.1 + i * 0.32
		m.ball(Vector3(cos(a) * 0.40, 0.155 + 0.01 * sin(i * 3.0), sin(a) * 0.40), Vector3(0.085, 0.030, 0.075), m.vary(Color("7f9a5a"), 0.05), 7, 3, 0.12)
	m.part(4, "hang")
	Relief.facing(m, Vector3(0, 0.245, 0.375))
	Relief.stroke(m, range(18).map(func(i: int) -> Vector2: return Vector2.from_angle(i * 0.52) * (0.008 + 0.0034 * i)), 0.010, 0.018, Color("e0dccf"), Relief.flat(1.0))
	m.xf = Transform3D.IDENTITY


static func _crab_statue__crab(m: MeshKit) -> void:
	_stone_crab(m, "teacup")


## One of the small crabs, as somebody with a chisel saw it.
static func _stone_crab(m: MeshKit, kind: String) -> void:
	var from := SmallCrabModels.get_mesh(kind, "grown", "", 0).surface_get_arrays(0)
	var points: PackedVector3Array = from[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = from[Mesh.ARRAY_NORMAL]
	var colors: PackedColorArray = from[Mesh.ARRAY_COLOR]
	var base := m.points.size()
	var dark := Color("77716b")
	var pale := Color("ece5d4")
	m.keep_shape = true
	for i in points.size():
		var c := colors[i].clamp()
		var tint := dark.lerp(pale, smoothstep(0.08, 0.95, c.get_luminance()))
		tint = tint.lerp(Color("8f9a72"), 0.35 * smoothstep(0.30, 0.0, points[i].y) * smoothstep(0.0, 0.8, absf(normals[i].y)))
		tint.a = colors[i].a
		m.points.append(points[i] * 1.02 + Vector3(0, 0.445, -0.02))
		m.normals.append(normals[i])
		m.colors.append(tint)
		m.extras.append(Vector2.ZERO)
		m.uvs.append(Vector2(points[i].x + points[i].z, points[i].y) / 0.8)
		m.stuffs.append(Stuffs.number("stone"))
	for i: int in from[Mesh.ARRAY_INDEX]:
		m.indices.append(base + i)


# --- The clock ---------------------------------------------------------------------------------------------------


static func _harbour_clock(m: MeshKit) -> void:
	var painted: Color = PAINT.harbour_clock
	m.part(1, "set")
	HomeKit.turned(m, Vector3.ZERO, [[0.0, 0.0], [0.0, 0.34], [0.10, 0.36], [0.15, 0.30], [0.17, 0.24], [0.27, 0.24], [0.31, 0.19], [0.31, 0.0]], func(_u: float, v: float, _p: Vector3) -> Color:
		return m.vary(HomeKit.STONE if v < 0.5 else HomeKit.STONE.lightened(0.10), 0.02), 20)
	m.part(2, "post")
	HomeKit.turned(m, Vector3.ZERO, [[0.30, 0.13], [0.36, 0.13], [0.40, 0.085], [0.80, 0.075], [0.84, 0.105], [0.90, 0.105], [0.94, 0.075], [1.28, 0.070], [1.33, 0.12], [1.38, 0.12]], func(_u: float, v: float, p: Vector3) -> Color:
		return HomeKit.CREAM if p.y > 0.82 and p.y < 0.92 or p.y > 1.31 else painted, 14)
	m.part(3, "lay")  # A drum on its side.
	m.xf = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(DIAL.x, DIAL.y, 0))
	HomeKit.turned(m, Vector3.ZERO, [[-0.17, 0.0], [-0.17, 0.26], [-0.13, 0.35], [-0.05, 0.385], [0.09, 0.385], [0.15, 0.36], [0.155, 0.31], [0.135, 0.30]], painted, 24)
	m.part(4, "set")
	HomeKit.turned(m, Vector3.ZERO, [[0.135, 0.335], [0.175, 0.345], [0.185, 0.325], [0.165, 0.300], [0.135, 0.300]], HomeKit.BRASS, 24)
	HomeKit.turned(m, Vector3.ZERO, [[0.140, 0.305], [0.150, 0.20], [0.152, 0.0]], Color("fbf3df"), 24)
	HomeKit.turned(m, Vector3.ZERO, [[-0.165, 0.10], [-0.20, 0.07], [-0.205, 0.0]], HomeKit.BRASS, 14)
	m.xf = Transform3D.IDENTITY
	m.part(5, "hang")
	Relief.facing(m, Vector3(DIAL.x, DIAL.y, 0.148))
	for i in 12:
		var way := Vector2.from_angle(PI * 0.5 - i * TAU / 12.0)
		var big := i % 3 == 0
		Relief.stroke(m, [way * (0.205 if big else 0.232), way * 0.262], 0.021 if big else 0.012, 0.012, HomeKit.IRON if big else Color("8a7f78"), Relief.flat(1.0))
	m.xf = Transform3D.IDENTITY
	m.part(6, "hang")
	_scallop(m, Vector3(0, 2.05, 0.0), 0.155, HomeKit.GOLD)


static func _hand(m: MeshKit, long: float, wide: float, up: float) -> void:
	Relief.facing(m, Vector3(DIAL.x, DIAL.y, up))
	var place := Relief.flat(1.0)
	Relief.stroke(m, [Vector2(0, -0.045), Vector2(0, long * 0.55), Vector2(0, long)], [wide * 0.8, wide, wide * 0.45], 0.014, Color("332c3a"), place)
	Relief.disc(m, Vector2.ZERO, wide * 1.7, 0.020, HomeKit.BRASS, place, 0.0, null, 10)
	m.xf = Transform3D.IDENTITY


static func _harbour_clock__hour(m: MeshKit) -> void:
	_hand(m, 0.155, 0.030, 0.158)


static func _harbour_clock__minute(m: MeshKit) -> void:
	_hand(m, 0.250, 0.020, 0.174)


static func set_hands(node: Node3D) -> void:
	for part: Array in [["hour", 12.0], ["minute", 1.0]]:
		var hand := node.get_node_or_null(part[0] as String) as Node3D
		if hand:
			hand.rotation.z = -fposmod(floorf(hour * 60.0) / 60.0, part[1]) / float(part[1]) * TAU


# --- For keeping things -------------------------------------------------------------------------------------------


static func _cabinet(m: MeshKit) -> void:
	_case(m, 0.92)


static func _narrow_cabinet(m: MeshKit) -> void:
	_case(m, 0.46)


static func _case(m: MeshKit, half: float) -> void:
	var painted: Color = PAINT.cabinet
	var wood := Color("b98d5e")
	m.part(1, "set")
	for x: float in [0.26 - half, half - 0.26]:
		m.ball(Vector3(x, 0.07, 0), Vector3(0.24 if half > 0.6 else 0.18, 0.10, 0.27), m.vary(HomeKit.STONE), 14 if half > 0.6 else 10, 7 if half > 0.6 else 5, 0.04)
	m.part(2, "lay")
	m.xf = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0.22, 0.0))
	Relief.slab(m, Vector3.ZERO, Vector3(half * 2.0, 0.56, 0.17), wood, 7.0, 32 if half > 0.6 else 24)
	m.xf = Transform3D.IDENTITY
	m.part(3, "post")  # The back, round at the top like a chapel window.
	m.surf(24, 5, func(u: float, v: float) -> Vector3:
		var x := (u - 0.5) * (half * 2.0 - 0.18)
		var top := 1.56 + 0.17 * pow(maxf(0.0, cos((u - 0.5) * PI)), 0.8)
		var row: Array = [[0.0, -0.17], [1.0, -0.17], [1.0, -0.20], [1.0, -0.25], [0.5, -0.25], [0.0, -0.25]][roundi(v * 5)]
		return Vector3(x, lerpf(0.28, top, row[0]), row[1]), func(u: float, v: float, _p: Vector3) -> Color:
			return painted.darkened(0.10 * float(int(u * 24.0) % 4 == 0)) if v < 0.3 else painted.darkened(0.12), false, true)
	m.part(4, "post")
	for x: float in [0.08 - half, half - 0.08]:  # Turned posts.
		HomeKit.turned(m, Vector3(x, 0, 0.17), [[0.28, 0.055], [0.36, 0.062], [0.42, 0.040], [0.66, 0.050], [0.88, 0.040], [0.93, 0.060], [1.02, 0.060], [1.07, 0.040], [1.32, 0.048], [1.52, 0.038], [1.58, 0.058]], wood, 10)
		m.tube([Vector3(x, 0.28, -0.20), Vector3(x, 1.58, -0.20)], [0.055, 0.050], wood, 8, 1)
	for spot: Array in [[5, 0.98, half * 2.0 - 0.08, 0.50], [6, 1.62, half * 2.0 + 0.02, 0.56]]:
		m.part(spot[0], "lay")
		m.xf = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, spot[1], 0.0))
		Relief.slab(m, Vector3.ZERO, Vector3(spot[2], spot[3], 0.075), wood.lightened(0.05), 7.0, 32 if half > 0.6 else 24)
	m.xf = Transform3D.IDENTITY
	m.part(7, "hang")
	_scallop(m, Vector3(0, 1.70, 0.05), 0.19, HomeKit.CORAL)
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(s * (half - 0.08), 1.70, 0.12), 0.062, HomeKit.BRASS, 9, 6)
		if half < 0.6:
			continue
		m.tube([Vector3(s * 0.18, 1.69, 0.10), Vector3(s * 0.40, 1.74, 0.10), Vector3(s * 0.60, 1.67, 0.10), Vector3(s * 0.70, 1.71, 0.10)], [0.030, 0.034, 0.030, 0.018], painted, 7, 9)


## What is in a frame: a picture out of the album, or a painting across it.
static func in_frame(sim: Sim, thing: Dictionary, room: Vector2) -> Mesh:
	var photo := PhotoModels.mesh(sim, thing, room)
	return photo if photo else Paintings.mesh(sim, str(HomeSet.own(thing, "shows", "")), room.x, room.x * 0.75)


static func picture_middle(high := 0.76) -> Vector3:
	return Vector3(0, high, 0.0) + Vector3(0, sin(LEAN), cos(LEAN)) * 0.012


static func _picture_frame(m: MeshKit) -> void:
	var painted: Color = PAINT.picture_frame
	var tilt := Transform3D(Basis(Vector3.RIGHT, -LEAN), Vector3(0, 0.76, 0.0))
	m.part(1, "post")  # It stands on a ledge with two feet, and leans on a leg behind.
	for x: float in [-0.34, 0.34]:
		m.tube([Vector3(x * 1.24, 0.02, 0.25), Vector3(x, 0.39, 0.12)], [0.046, 0.042], HomeKit.DARK_WOOD, 7, 1)
		m.tube([Vector3(x, 0.38, -0.03), Vector3(x * 0.4, 1.02, -0.13)], [0.030, 0.026], HomeKit.DARK_WOOD, 5, 1)
	m.part(2, "post")
	m.tube([Vector3(0, 0.02, -0.40), Vector3(0, 0.55, -0.22), Vector3(0, 1.08, -0.11)], [0.044, 0.038, 0.030], HomeKit.DARK_WOOD, 8, 5)
	m.part(3, "lay")
	m.tube([Vector3(-0.44, 0.385, 0.13), Vector3(0.44, 0.385, 0.13)], [0.048, 0.048], HomeKit.WOOD, 8, 1)
	m.part(4, "lay")
	m.xf = tilt
	Relief.slab(m, Vector3(0, 0, -0.03), Vector3(0.90, 0.70, 0.05), HomeKit.PALE_WOOD, 9.0, 12)
	m.part(5, "lay")  # Four turned sides, thicker where they meet.
	var half := FRAME * 0.5 + Vector2.ONE * 0.022
	for s: float in [-1.0, 1.0]:
		m.tube([Vector3(-half.x, s * half.y, 0.02), Vector3(0, s * half.y, 0.028), Vector3(half.x, s * half.y, 0.02)], [0.052, 0.044, 0.052], painted, 7, 3)
		m.tube([Vector3(s * half.x, -half.y, 0.02), Vector3(s * half.x, 0, 0.028), Vector3(s * half.x, half.y, 0.02)], [0.052, 0.044, 0.052], painted, 7, 3)
	m.part(6, "hang")
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			m.ball(Vector3(x * half.x, y * half.y, 0.03), Vector3(0.070, 0.070, 0.055), painted.lightened(0.12), 8, 5)
	_scallop(m, Vector3(0, half.y + 0.03, 0.05), 0.105, Color("f0c9a8"))
	m.xf = Transform3D.IDENTITY


static func _picture_frame__picture(m: MeshKit) -> void:
	m.xf = Transform3D(Basis(Vector3.RIGHT, -LEAN), picture_middle())
	PaintingModels.draw(m, {"w": Paintings.WIDE, "h": Paintings.HIGH, "dabs": PaintingModels.first_dabs()}, FRAME.x, FRAME.y)
	m.xf = Transform3D.IDENTITY


## The same, taller than it is wide, with a mount behind a painting that doesn't reach the top of it.
static func _large_picture_frame(m: MeshKit) -> void:
	m.part(1, "post")
	for x: float in [-0.32, 0.32]:
		m.tube([Vector3(x * 1.24, 0.02, 0.27), Vector3(x, 0.39, 0.12)], [0.048, 0.044], HomeKit.DARK_WOOD, 7, 1)
		m.tube([Vector3(x, 0.38, -0.03), Vector3(x * 0.4, 1.26, -0.16)], [0.032, 0.028], HomeKit.DARK_WOOD, 5, 1)
	m.part(2, "post")
	m.tube([Vector3(0, 0.02, -0.44), Vector3(0, 0.66, -0.25), Vector3(0, 1.32, -0.14)], [0.046, 0.040, 0.032], HomeKit.DARK_WOOD, 8, 5)
	m.part(3, "lay")
	m.tube([Vector3(-0.42, 0.385, 0.13), Vector3(0.42, 0.385, 0.13)], [0.050, 0.050], HomeKit.WOOD, 8, 1)
	m.part(4, "lay")
	m.xf = Transform3D(Basis(Vector3.RIGHT, -LEAN), Vector3(0, LARGE_AT, 0.0))
	_large_sides(m, PAINT.large_picture_frame)
	m.xf = Transform3D.IDENTITY


static func _large_sides(m: MeshKit, painted: Color) -> void:
	Relief.slab(m, Vector3(0, 0, -0.03), Vector3(LARGE.x + 0.10, LARGE.y + 0.10, 0.05), HomeKit.PALE_WOOD, 9.0, 12)
	m.box(Vector3(0, 0, 0.0), Vector3(LARGE.x, LARGE.y, 0.012), PhotoModels.MOUNT, Vector3.ZERO, 0.002)
	var half := LARGE * 0.5 + Vector2.ONE * 0.022
	for s: float in [-1.0, 1.0]:
		m.tube([Vector3(-half.x, s * half.y, 0.02), Vector3(0, s * half.y, 0.028), Vector3(half.x, s * half.y, 0.02)], [0.054, 0.046, 0.054], painted, 7, 3)
		m.tube([Vector3(s * half.x, -half.y, 0.02), Vector3(s * half.x, 0, 0.028), Vector3(s * half.x, half.y, 0.02)], [0.054, 0.046, 0.054], painted, 7, 3)
		for t: float in [-1.0, 1.0]:
			m.ball(Vector3(s * half.x, t * half.y, 0.03), Vector3(0.072, 0.072, 0.056), painted.lightened(0.12), 8, 5)
	_scallop(m, Vector3(0, half.y + 0.03, 0.05), 0.115, Color("f0c9a8"))


static func _large_picture_frame__picture(m: MeshKit) -> void:
	m.xf = Transform3D(Basis(Vector3.RIGHT, -LEAN), picture_middle(LARGE_AT))
	PaintingModels.draw(m, {"w": Paintings.WIDE, "h": Paintings.HIGH, "dabs": PaintingModels.first_dabs()}, LARGE.x, LARGE.x * 0.75)
	m.xf = Transform3D.IDENTITY


# --- Water -------------------------------------------------------------------------------------------------------


## A round bowl on a stone. Nothing here can be seen through, so what is in the glass is painted on it.
static func _fish_bowl(m: MeshKit) -> void:
	m.part(1, "set")
	HomeKit.turned(m, Vector3.ZERO, [[0.0, 0.33], [0.045, 0.365], [0.10, 0.345], [0.125, 0.265], [0.17, 0.275], [0.215, 0.24], [0.215, 0.0]], HomeKit.STONE.lightened(0.05), 15)
	m.part(2, "shape")
	var sand := Color("ecd3a0")
	var deep := Color("4aa9b4")
	var light := Color("a5dedb")
	var rows := [-1.28, -0.95, -0.62, -0.62, -0.38, -0.12, 0.14, 0.38, 0.62]
	m.surf(24, 13, func(u: float, v: float) -> Vector3:
		var a: float = rows[mini(roundi(v * 13.0), 8)] + (0.05 * sin(u * TAU * 3.0) if roundi(v * 13.0) in [2, 3] else 0.0)
		var r := cos(a) * 0.37
		var y := 0.475 + sin(a) * 0.285
		if roundi(v * 13.0) > 8:  # A lip that turns out, and back in to the water.
			var k := (v * 13.0 - 8.0) / 5.0
			r += 0.030 * sin(k * PI) - 0.030 * k
			y += 0.030 * sin(k * PI * 0.9) - 0.022 * k
		return Vector3(cos(u * TAU) * r, y, sin(u * TAU) * r), func(u: float, v: float, p: Vector3) -> Color:
			var a := u * TAU
			if roundi(v * 13.0) < 3:
				return m.vary(sand, 0.05)
			if roundi(v * 13.0) > 8:
				return Color("e4f6f2")
			var c := deep.lerp(light, smoothstep(0.30, 0.62, p.y))
			return c.lerp(Color("eafaf6"), 0.75 * smoothstep(0.55, 0.95, cos(a - 0.9)) * smoothstep(0.42, 0.52, p.y) * smoothstep(0.62, 0.56, p.y)), true)
	for i in 11:  # Weed, and a few pebbles.
		var a := i * TAU / 11.0 + 0.25 * sin(i * 4.0)
		var on := func(up: float, off: float) -> Vector3: return Vector3(cos(a + off) * cos(up) * 0.366, 0.475 + sin(up) * 0.282, sin(a + off) * cos(up) * 0.366)
		if i % 3 == 2:
			m.ball(on.call(-0.66, 0.0), Vector3(0.045, 0.032, 0.045), m.vary([Color("e8805c"), Color("f6ead2")][i % 2], 0.04), 7, 4)
		else:
			var tall := 0.30 + 0.28 * absf(sin(i * 1.9))
			m.tube([on.call(-0.68, 0.0), on.call(-0.68 + tall * 0.6, 0.10), on.call(-0.68 + tall * 1.2, -0.05), on.call(-0.68 + tall * 1.7, 0.06)], [0.020, 0.024, 0.020, 0.008], m.vary(Color("4f9f52"), 0.06), 4, 4)
	m.part(3, "light")
	HomeKit.turned(m, Vector3.ZERO, [[0.622, 0.290], [0.630, 0.20], [0.632, 0.0]], func(_u: float, v: float, _p: Vector3) -> Color:
		return Color("4fb0ba").lerp(Color("2f8fa2"), v), 14)
	m.part(4, "hang")
	for i in 3:
		m.ball(Vector3(-0.17 + 0.05 * i, 0.632, -0.14 + 0.03 * sin(i * 2.0)), Vector3(0.050, 0.010, 0.046), m.vary(Color("6fb35a"), 0.05), 8, 3)
	m.ball(Vector3(-0.115, 0.650, -0.135), 0.022, Color("f7e3ec"), 7, 5)


## Drawn swimming round the middle of the bowl, its back out of the water.
static func _fish_bowl__fish(m: MeshKit) -> void:
	var orange := Color("f0702f")
	var at := Vector3(0.150, 0.640, 0)
	m.ball(at, Vector3(0.042, 0.040, 0.082), func(_u: float, _v: float, p: Vector3) -> Color:
		return Color("fbf0dc") if absf(p.z - at.z + 0.005) < 0.014 else orange, 9, 8)
	m.tube([at + Vector3(0, 0.022, 0.040), at + Vector3(-0.004, 0.056, 0.0), at + Vector3(-0.012, 0.026, -0.046)], [0.006, 0.013, 0.005], orange.darkened(0.10), 6, 4)
	for s: float in [-1.0, 1.0]:
		m.tube([at + Vector3(0, 0.006, -0.070), at + Vector3(-0.022 + s * 0.022, 0.012, -0.112), at + Vector3(-0.034 + s * 0.050, 0.010, -0.142)], [0.014, 0.018, 0.006], orange.lightened(0.10), 6, 4)
		m.ball(at + Vector3(s * 0.031, 0.022, 0.044), 0.0135, Color("fdf8ec"), 7, 5)
		m.ball(at + Vector3(s * 0.038, 0.025, 0.048), 0.0085, Color("2b2430"), 6, 4)


static func _rock_pool(m: MeshKit) -> void:
	m.part(1, "set")
	m.surf(36, 5, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var k := 1.0 - v
		return Vector3(cos(a) * 0.80 * k, 0.150 + 0.008 * v, sin(a) * 0.38 * k), func(u: float, v: float, p: Vector3) -> Color:
			var c := Color("a9ded0").lerp(Color("2f93a3"), smoothstep(0.05, 0.55, v))
			return c.lerp(Color("d9f3ea"), 0.30 * smoothstep(0.80, 1.0, sin(p.x * 21.0 + 3.0 * sin(p.z * 17.0)))), true)
	var rocks := 15
	for i in rocks:
		m.part(2 + i % 4, "set")
		var a := i * TAU / rocks
		var big := 0.5 + 0.5 * sin(i * 2.7 + 0.6)
		var back := smoothstep(0.2, -0.8, sin(a))  # Higher behind, so that the water shows.
		m.ball(Vector3(cos(a) * 0.775, 0.07 + 0.03 * back, sin(a) * 0.355), Vector3(0.19 + 0.05 * big, 0.115 + 0.05 * big + 0.09 * back, 0.13 + 0.025 * big), m.vary(HomeKit.STONE.lerp(Color("8f8478"), big * 0.7), 0.04), 9, 5, 0.07)
	m.part(6, "hang")
	var star := Color("e8743f")  # A starfish on the front rock, holding on.
	var on := Transform3D(Basis(Vector3.RIGHT, 0.55) * Basis(Vector3.UP, 0.3), Vector3(0.10, 0.225, 0.355))
	for i in 5:
		var way := Vector3(cos(i * TAU / 5.0), 0, sin(i * TAU / 5.0))
		m.tube([on * (way * 0.02), on * (way * 0.075 + Vector3(0, -0.006, 0)), on * (way * 0.140 + Vector3(0, -0.034, 0))], [0.044, 0.034, 0.014], star, 6, 3)
		for j in 2:
			m.ball(on * (way * (0.045 + j * 0.04) + Vector3(0, 0.030 - j * 0.008, 0)), 0.010, Color("fbe3b8"), 5, 3)
	for i in 7:  # Weed and limpets.
		var a := 3.5 + i * 0.36
		m.tube([Vector3(cos(a) * 0.72, 0.22, sin(a) * 0.30), Vector3(cos(a) * 0.68, 0.185, sin(a) * 0.24), Vector3(cos(a) * 0.60, 0.160, sin(a) * 0.19 + 0.02)], [0.030, 0.028, 0.012], m.vary(Color("6f8f3f"), 0.06), 5, 3)
	for p: Vector3 in [Vector3(-0.60, 0.215, 0.27), Vector3(-0.48, 0.205, 0.33), Vector3(0.66, 0.225, 0.23)]:
		HomeKit.turned(m, p, [[0.0, 0.048], [0.026, 0.028], [0.046, 0.0]], m.vary(Color("e9dcc0"), 0.04), 9)


static func _anemone(m: MeshKit, at: Vector3, body: Color, tip: Color) -> void:
	HomeKit.turned(m, at, [[-0.05, 0.085], [0.02, 0.078], [0.055, 0.092], [0.072, 0.060], [0.066, 0.0]], body, 12)
	for ring in 2:
		var count := 9 if ring == 0 else 6
		for i in count:
			var a := (i + ring * 0.5) * TAU / count
			var way := Vector3(cos(a), 0, sin(a))
			var out := 1.0 - ring * 0.45
			m.tube([at + way * 0.058 * out + Vector3(0, 0.055, 0), at + way * 0.145 * out + Vector3(0, 0.112 + ring * 0.055, 0)],
					[0.017, 0.019], func(_u: float, v: float, _p: Vector3) -> Color: return body.lerp(tip, smoothstep(0.45, 0.75, v)), 4, 1)


static func _rock_pool__left(m: MeshKit) -> void:
	_anemone(m, ANEMONES[0], Color("c8416e"), Color("ffc7d6"))


static func _rock_pool__right(m: MeshKit) -> void:
	_anemone(m, ANEMONES[1], Color("5f9a4a"), Color("d9b8f2"))


static func _rock_pool__shrimp(m: MeshKit) -> void:
	for each: Array in [[Vector3(-0.06, 0.172, 0.10), 0.5, Color("f29a7a")], [Vector3(0.13, 0.170, 0.02), 2.2, Color("f4b08a")]]:
		m.xf = Transform3D(Basis(Vector3.UP, each[1]), each[0])
		m.tube([Vector3(0, 0.012, 0.075), Vector3(0, 0.024, 0.02), Vector3(0, 0.010, -0.045), Vector3(0, -0.012, -0.075)], [0.013, 0.026, 0.018, 0.012], func(_u: float, v: float, _p: Vector3) -> Color:
			return (each[2] as Color).lerp(Color("fff0e2"), 0.7 * float(fposmod(v * 5.0, 1.0) > 0.6)), 6, 7)
		for s: float in [-1.0, 1.0]:
			m.tube([Vector3(s * 0.008, 0.020, 0.080), Vector3(s * 0.030, 0.045, 0.125), Vector3(s * 0.060, 0.030, 0.165)], [0.005, 0.004, 0.003], each[2], 4, 3)
			m.ball(Vector3(s * 0.017, 0.024, 0.074), 0.008, Color("2b2430"), 5, 4)
			m.tube([Vector3(0, -0.010, -0.072), Vector3(s * 0.030, -0.006, -0.108)], [0.011, 0.016], each[2], 5, 1)
	m.xf = Transform3D.IDENTITY


# --- Things that turn and ring -----------------------------------------------------------------------------------


static func _shell_mobile(m: MeshKit) -> void:
	_stones(m, Vector3(-0.34, 0, 0), 5, 0.08)
	m.part(1, "post")
	m.tube([Vector3(-0.34, 0, 0), Vector3(-0.40, 0.70, 0.01), Vector3(-0.33, 1.42, 0), Vector3(-0.10, 1.82, 0), Vector3(0.12, 1.78, 0)], [0.060, 0.050, 0.042, 0.032, 0.022], HomeKit.PALE_WOOD, 6, 8)
	m.tube([Vector3(-0.385, 0.98, 0), Vector3(-0.455, 1.12, 0.03), Vector3(-0.48, 1.26, 0.04)], [0.028, 0.022, 0.012], HomeKit.PALE_WOOD, 7, 4)
	m.part(2, "rope")
	HomeKit.binding(m, Vector3(0.10, 1.79, 0), 0.034, 0.05, 2)
	m.tube([Vector3(0.12, 1.78, 0), Vector3(0.12, 1.68, 0)], [0.011, 0.011], HomeKit.ROPE, 5, 1)


static func _shell_mobile__ring(m: MeshKit) -> void:
	var middle := Vector3(0.12, 1.50, 0)
	m.tube(range(17).map(func(i: int) -> Vector3: return middle + Vector3(cos(i * TAU / 16.0) * 0.27, 0.008 * sin(i * 2.4), sin(i * TAU / 16.0) * 0.27)), range(17).map(func(_i: int) -> float: return 0.020), HomeKit.WOOD, 5, 12)
	var colors := [Color("f0a08a"), Color("fbf0d8"), Color("7fc0bc"), Color("f0c45a"), Color("e9d3ee"), Color("e8805c")]
	for i in 6:
		var a := i * TAU / 6.0
		var way := Vector3(cos(a), 0, sin(a))
		if i % 2 == 0:
			m.tube([Vector3(0.12, 1.69, 0), middle + way * 0.27], [0.008, 0.008], HomeKit.ROPE, 4, 1)
		var long := 0.24 + 0.17 * (0.5 + 0.5 * sin(i * 2.1))
		var end := middle + way * 0.27 - Vector3(0, long, 0)
		m.tube([middle + way * 0.27, end], [0.007, 0.007], HomeKit.ROPE, 4, 1)
		m.ball(middle + way * 0.27 - Vector3(0, long * 0.45, 0), 0.028, colors[(i + 2) % 6], 5, 4)
		if i % 2:
			var stood := m.xf
			m.xf = Transform3D(Basis(Vector3.UP, -a + PI * 0.5), end) * Transform3D(Basis(Vector3.BACK, PI), Vector3(0, -0.02, 0))
			_fan(m, 0.105, colors[i])
			m.xf = stood
		else:  # A little top shell, point down.
			m.surf(8, 7, func(u: float, v: float) -> Vector3:
				var r := 0.066 * pow(1.0 - v, 0.8) * (0.90 + 0.16 * absf(sin(v * PI * 3.5))) * minf(v * 9.0, 1.0)
				return end + Vector3(cos(u * TAU) * r, 0.01 - v * 0.145, sin(u * TAU) * r), func(_u: float, v: float, _p: Vector3) -> Color:
					return (colors[i] as Color).lerp(Color("fff6e4"), 0.6 * absf(sin(v * PI * 3.5))), true)
	m.tube([middle + Vector3(0, 0.19, 0), middle - Vector3(0, 0.44, 0)], [0.008, 0.008], HomeKit.ROPE, 4, 1)
	m.ball(middle - Vector3(0, 0.18, 0), 0.036, Color("fbf0d8"), 9, 6)
	m.ball(middle - Vector3(0, 0.49, 0), Vector3(0.072, 0.086, 0.072), Color("5fb0b8"), 9, 5)


## A flat scallop, thin, with ribs.
static func _fan(m: MeshKit, size: float, color: Color) -> void:
	m.surf(10, 4, func(u: float, v: float) -> Vector3:
		var a := lerpf(-1.25, 1.25, u)
		var r := [0.05, 1.0, 1.02, 1.0, 0.05][roundi(v * 4)] as float
		var deep := [0.10, 0.10, 0.0, -0.10, -0.10][roundi(v * 4)] as float
		return Vector3(sin(a) * r, cos(a) * r * 1.05, deep * (1.0 + 0.5 * cos(u * TAU * 5.0))) * size, func(u: float, _v: float, _p: Vector3) -> Color:
			return color.lerp(Color("fff6e6"), 0.45 * float(roundi(u * 10) % 2)), false, true)


const BRANCHES := [[Vector3(0.00, 0.95, 0), Vector3(-0.22, 1.22, 0.06), Vector3(-0.36, 1.34, 0.10)], [Vector3(0.02, 1.02, 0), Vector3(0.22, 1.18, 0.08), Vector3(0.37, 1.24, 0.12)],
	[Vector3(0.00, 1.10, 0), Vector3(-0.10, 1.40, -0.14), Vector3(-0.20, 1.56, -0.22)], [Vector3(0.01, 1.15, 0), Vector3(0.14, 1.42, -0.12), Vector3(0.27, 1.55, -0.20)],
	[Vector3(0.00, 0.72, 0), Vector3(0.17, 0.90, -0.13), Vector3(0.32, 0.97, -0.25)], [Vector3(-0.01, 0.78, 0), Vector3(-0.17, 0.92, -0.07), Vector3(-0.34, 0.96, -0.14)],
	[Vector3(0.00, 1.15, 0), Vector3(0.02, 1.38, 0.08), Vector3(0.04, 1.56, 0.14)], [Vector3(0.0, 0.84, 0), Vector3(0.03, 0.97, 0.20), Vector3(0.07, 1.02, 0.34)]]


## A dead branch, and a bottle over the end of every twig.
static func _bottle_tree(m: MeshKit) -> void:
	var bark := Color("8f7a66")
	_stones(m, Vector3.ZERO, 6, 0.15)
	m.part(1, "post")
	m.tube([Vector3(0, 0, 0), Vector3(-0.05, 0.45, 0.02), Vector3(0.02, 0.86, 0), Vector3(0, 1.20, 0)], [0.105, 0.080, 0.066, 0.045], bark, 8, 6)
	var twigs := BRANCHES.map(func(b: Array) -> Array: return b.map(func(p: Vector3) -> Vector3: return p * Vector3(0.80, 1.0, 0.85)))
	for each: Array in twigs:
		m.tube(each, [0.036, 0.026, 0.020], bark.lightened(0.06), 5, 3)
	var glass := [Color("2f7fc4"), Color("3fa877"), Color("e0923a"), Color("2f7fc4"), Color("d9573f"), Color("8fd0c4"), Color("8a5ab0"), Color("e9b73f")]
	for i in BRANCHES.size():
		m.part(2 + i / 2, "hang")
		var way: Vector3 = (twigs[i][2] - twigs[i][1]).normalized()
		var side := way.cross(Vector3.UP).normalized()
		m.xf = Transform3D(Basis(side, way, side.cross(way)), twigs[i][2] - way * 0.10)
		m.glow = 0.16
		var fat := 0.062 + 0.012 * sin(i * 2.3)
		var color: Color = glass[i]
		HomeKit.turned(m, Vector3.ZERO, [[-0.02, 0.038], [0.015, 0.038], [0.025, 0.028], [0.085, 0.029], [0.135, fat], [0.285, fat * 1.04], [0.305, fat * 0.85], [0.300, 0.0]],
				func(u: float, v: float, _p: Vector3) -> Color: return color.lerp(Color("ffffff"), 0.72 * float(absf(u - 0.30) < 0.06 and v > 0.55 and v < 0.80)).lightened(0.16 * v), 9)
	m.glow = 0.0
	m.xf = Transform3D.IDENTITY


# --- The line ----------------------------------------------------------------------------------------------------


static func _photo_line(m: MeshKit) -> void:
	_line(m, 6)


static func _short_photo_line(m: MeshKit) -> void:
	_line(m, 4)


static func _long_photo_line(m: MeshKit) -> void:
	_line(m, 8)


static func _line(m: MeshKit, pegs: int) -> void:
	var end := pegs * 0.25 - 0.16
	for x: float in [-end, end]:
		var s := signf(x)
		m.part(1 if s < 0.0 else 2, "post")
		_stones(m, Vector3(x, 0, 0), 5, 0.075)
		m.tube([Vector3(x, 0, 0), Vector3(x + s * 0.03, 1.2, 0), Vector3(x + s * 0.01, 2.30, 0)], [0.060, 0.050, 0.040], HomeKit.PALE_WOOD, 8, 7)
		m.ball(Vector3(x + s * 0.01, 2.31, 0), Vector3(0.056, 0.045, 0.056), HomeKit.CORAL, 9, 6)
	m.part(3, "rope")
	var line := [Vector3(-end, 2.255, 0)] + range(pegs).map(peg.bind(pegs)) + [Vector3(end, 2.255, 0)]
	m.tube(line, line.map(func(_p: Vector3) -> float: return 0.013), HomeKit.ROPE, 4, 14)
	for x: float in [-end, end]:
		HomeKit.binding(m, Vector3(x + signf(x) * 0.011, 2.25, 0), 0.050, 0.06, 2)
	m.part(4, "hang")
	for i in pegs:
		for s: float in [-1.0, 1.0]:
			m.tube([peg(i, pegs) + Vector3(s * 0.007, 0.045, 0.012), peg(i, pegs) + Vector3(s * 0.013, -0.050, 0.018)], [0.014, 0.012], [HomeKit.CORAL, HomeKit.GOLD, HomeKit.SEA][i % 3], 5, 1)


## A few things on it, for its picture.
static func _photo_line__pictures(m: MeshKit) -> void:
	_some_pictures(m, 6)


static func _short_photo_line__pictures(m: MeshKit) -> void:
	_some_pictures(m, 4)


static func _long_photo_line__pictures(m: MeshKit) -> void:
	_some_pictures(m, 8)


static func _some_pictures(m: MeshKit, pegs: int) -> void:
	var first := {"w": Paintings.WIDE, "h": Paintings.HIGH, "dabs": PaintingModels.first_dabs()}
	for i: int in [0, 3]:
		m.xf = Transform3D(Basis(), peg(i, pegs))
		_draw_card(m, Vector2(0.38, 0.30))
		m.xf = Transform3D(Basis(), peg(i, pegs) + Vector3(0, -0.205, 0.012))
		PaintingModels.draw(m, first, 0.33, 0.2475)
	for pair: Array in [[1, "pigface"], [2, "sea_daisy"], [4, "taro"], [5, "ginger"]]:
		if pair[0] >= pegs:
			continue
		m.xf = Transform3D(Basis(), peg(pair[0], pegs))
		_pressed(m, pair[1])
	m.xf = Transform3D.IDENTITY


static func _card() -> ArrayMesh:
	return _once("card", func(m: MeshKit) -> void: _draw_card(m, Vector2(0.38, 0.30)))


static func _draw_card(m: MeshKit, size: Vector2) -> void:
	m.glow = -1.75
	m.box(Vector3(0, -0.055 - size.y * 0.5, 0), Vector3(size.x, size.y, 0.014), Color("fbf4e4"), Vector3.ZERO, 0.003)
	m.glow = 0.0


## A flower pressed flat on a card.
static func _pressed(m: MeshKit, id: String) -> void:
	var was := m.xf
	_draw_card(m, Vector2(0.28, 0.34))
	m.xf = was * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, -0.225, 0.008))
	var place := Relief.flat(1.0)
	var color := Color(Wardrobe.dyes().get(id, "d9694a"))
	var green := Color("5f8f4a")
	var kind := absi(hash(id)) % 3
	Relief.stroke(m, [Vector2(0.015, -0.135), Vector2(-0.012, -0.06), Vector2(0, 0.03)], 0.008, 0.006, green, place)
	for s: float in [-1.0, 1.0]:
		Relief.stroke(m, [Vector2(0, -0.085), Vector2(s * 0.040, -0.055), Vector2(s * 0.070, -0.012)], [0.008, 0.019, 0.006], 0.007, green.lightened(0.05), place)
	var count := [5, 8, 6][kind] as int
	for i in count:
		var way := Vector2.from_angle(i * TAU / count + PI * 0.5)
		Relief.stroke(m, [Vector2(0, 0.045) + way * 0.022, Vector2(0, 0.045) + way * 0.050, Vector2(0, 0.045) + way * 0.072], [0.012, [0.028, 0.017, 0.022][kind], [0.022, 0.012, 0.007][kind]], 0.009, m.vary(color, 0.03), place)
	Relief.disc(m, Vector2(0, 0.045), 0.023, 0.016, Color("f2c63d") if color.get_luminance() < 0.8 or kind else Color("c98a3a"), place, 0.0, null, 9)
	m.xf = was
