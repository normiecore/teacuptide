class_name Room
extends Home
## The inside of a house. To everything that lifts, places, walks and lights it is a home like the one outside, with one
## level and nobody living in it. Drawn as a doll's house: the walls between the player and the room are left out.

const DOOR_ROW := {"room_hut": 2, "room_cottage": 3}  ## How far down the right-hand wall the door is, in tiles.

var level := ""
var style := "boards"
var below := "boards"  ## The look of the floor, one of the same.
var middle := Vector3.ZERO  ## Of the floor.
var _walls := {}
var _panes := {}
var _halves := {}  ## The two halves of the curtains at each window (look/models/curtains.gd).
var _wet := {}  ## The rain on the glass of each.
var _glass := ShaderMaterial.new()
var _drawing: Tween
var _spill: MeshInstance3D
var _light := ""
var _grey := false
var _deck := false  ## Upstairs before there are walls: a floor with a rail round it.
var under := false  ## Whether what is over the room is drawn, as whoever is in it sees it from close by (play/inside_view.gd).
var _cover: Variant = null  ## The parts of that (look/models/overhead.gd), once they have been asked for.
var _sill: MeshInstance3D  ## From close by the floor goes on instead.
var _finish: Array[Node] = []  ## The floor and the walls, which change with the room's look.


func build(look: Look, rules: Sim) -> void:
	_look = look
	sim = rules
	level = sim.state.home.terraces[0]
	_batch = Batch.new(look)
	add_child(_batch)
	add_child(_contact)
	var b := _bounds(level)
	wall_gap = 0.085
	middle = Vector3(b.get_center().x, height_of(level), b.get_center().y)
	dress()
	refresh()


## Puts up the floor and the walls in the look the room is saved with, in place of any that stood there.
func dress() -> void:
	for node in _finish:
		node.queue_free()
	_finish.clear()
	_walls.clear()
	_panes.clear()
	_halves.clear()
	_wet.clear()
	_cover = null
	_light = ""
	var b := _bounds(level)
	style = Rooms.STYLES[clampi(int(sim.state.home.get("style", 0)), 0, Rooms.STYLES.size() - 1)]
	below = Rooms.STYLES[Rooms.floor_of(sim.state.home)]
	var stair: Variant = Loft.stair(sim.state.home)
	var upstairs := level == Loft.LEVEL
	_deck = Loft.is_deck(sim.state.home)
	if upstairs and stair != null:
		var head: Vector3 = tile_middle(stair) - middle
		_finish.append(_look.put_mesh(RoomModels.ground(b.size, style, below, Vector2(head.x, head.z)), self, middle))
		_finish.append(_look.put_mesh(RoomModels.stairhead(), self, middle + head))
	else:
		_finish.append(_look.put_mesh(RoomModels.ground(b.size, style, below), self, middle))
	_sill = _look.put_mesh(RoomModels.sill(b.size, style), self, middle)
	_finish.append(_sill)
	if not upstairs:
		_finish.append(_look.put_mesh(RoomModels.mat(), self, tile_middle(door_tile()) + Vector3(0.26, 0, 0), false))
		if stair != null:
			_finish.append(_look.put_mesh(HouseView.sample("stairs"), self, tile_middle(stair)))
	if side_tile() != null:
		_finish.append(_look.put_mesh(RoomModels.mat(), self, tile_middle(side_tile()) - Vector3(0.26, 0, 0), false))
	_spill = _look.put_mesh(null, self, middle, false)
	_finish.append(_spill)
	for side: String in RoomModels.SIDES:
		var turned := Basis(Vector3.UP, RoomModels.SIDES[side])
		var across: bool = side in ["back", "front"]
		var node := Node3D.new()
		node.transform = Transform3D(turned, middle - turned * Vector3(0, 0, (b.size.y if across else b.size.x) * 0.5))
		add_child(node)
		_finish.append(node)
		_walls[side] = node
		var long := _long(side)
		# They throw no shadow, or the room would lie in the dark.
		if _deck:
			_look.put_mesh(RoomModels.rail(long), node, Vector3.ZERO, false)
			continue
		_look.put_mesh(RoomModels.wall(side, long, _door_at(side), style), node, Vector3.ZERO, false)
		if RoomModels.window_of(side, long) != Vector2.ZERO:
			_panes[side] = _look.put_mesh(null, node, Vector3.ZERO, false)
			_dress_window(side, long, node)
	_hang(1.0 if is_drawn() else 0.0)


func _dress_window(side: String, long: float, node: Node3D) -> void:
	var at := RoomModels.window_at(side, long)
	var size := RoomModels.window_of(side, long)
	var far := size.x * 0.5 + Curtains.OVER
	_halves[side] = []
	for left: bool in [true, false]:
		var cloth := Curtains.half(size.y + 0.11, style, left)
		_halves[side].append(_look.put_mesh(cloth, node, Vector3(at.x + (-far if left else far), at.y + size.y * 0.5 + 0.12, Curtains.OUT), false))
	var glass := QuadMesh.new()
	glass.size = size
	_glass.shader = load("res://look/shaders/rain_glass.gdshader")
	_wet[side] = _look.put_mesh(glass, node, at + Vector3(0, 0, -0.055), false)
	_wet[side].material_override = _glass
	_wet[side].visible = false


# --- The windows --------------------------------------------------------------------------------------------------------


func is_drawn() -> bool:
	return sim.state.home.get("curtains", false)


## Draws the curtains at every window, or opens them.
func draw_curtains(on: bool) -> void:
	sim.state.home.curtains = on
	sim.dirty = true
	if _drawing:
		_drawing.kill()
	_drawing = create_tween()
	_drawing.tween_method(_hang, 0.0 if on else 1.0, 1.0 if on else 0.0, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)


## How far they are drawn, 0 to 1.
func _hang(far: float) -> void:
	for side: String in _halves:
		var most := RoomModels.window_of(side, _long(side)).x * 0.5 + Curtains.OVER + 0.02
		for half: MeshInstance3D in _halves[side]:
			half.scale = Vector3(lerpf(Curtains.OPEN, most, far), 1.0, lerpf(1.5, 1.0, far))
	_let_light_in()


func _let_light_in() -> void:
	_spill.visible = not _grey and not is_drawn() and not _deck


## What the weather does to the windows. `rain` is 0 to 1, `cover` how much cloud there is.
func weather(rain: float, cover: float) -> void:
	for side: String in _wet:
		_wet[side].visible = rain > 0.02
	_glass.set_shader_parameter("rain", rain)
	var grey := cover > (0.4 if _grey else 0.55)
	if grey != _grey:
		_grey = grey
		var light := _light
		_light = ""
		light_up(light)
		_let_light_in()


func _long(side: String) -> float:
	var size := _bounds(level).size
	return size.x if side in ["back", "front"] else size.y


## How far along this wall a door is, or INF where there is none.
func _door_at(side: String) -> float:
	var r := Content.rect_of(level)
	if side == "left" and side_tile() != null:  # Drawn from the other end.
		return r.size.y * 0.5 - 0.5 - (side_tile().y - r.position.y)
	return DOOR_ROW[level] + 0.5 - r.size.y * 0.5 if side == "right" and DOOR_ROW.has(level) else INF


## The tile before the door into the room that somebody drew against this house, or null.
func side_tile() -> Variant:
	return House.side_door_here(sim)


func side_points() -> Array[Vector3]:
	var out: Array[Vector3] = []
	if side_tile() == null:
		return out
	var on_mat := tile_middle(side_tile()) + Vector3(-0.26, 0.03, 0)
	out.append(on_mat)
	if _walls.left.visible:
		for y: float in [0.45, 0.9, 1.35]:
			out.append(Vector3(_bounds(level).position.x, on_mat.y + y, on_mat.z))
	return out


## The tile just inside the door of one of these, and upstairs, where there is none, the one above that.
static func door_of(of: String) -> Vector2i:
	var r := Content.rect_of(of)
	return Vector2i(r.end.x - 1, r.position.y + DOOR_ROW.get(of, DOOR_ROW.room_cottage))


## The tile just inside the door, or at the head of the stairs.
func door_tile() -> Vector2i:
	var stair: Variant = Loft.stair(sim.state.home) if level == Loft.LEVEL else null
	return stair if stair != null else door_of(level)


func door_points() -> Array[Vector3]:
	var wall := _bounds(level).end.x
	if level == Loft.LEVEL:
		var head := tile_middle(door_tile())
		return [head + Vector3(0, 0.05, 0), head + Vector3(0, 0.45, 0)]
	var on_mat := tile_middle(door_tile()) + Vector3(0.26, 0.03, 0)
	var out: Array[Vector3] = [on_mat]
	if _walls.right.visible:
		for y: float in [0.45, 0.9, 1.35]:
			out.append(Vector3(wall, on_mat.y + y, on_mat.z))
	return out


## Where the stairs up are touched, from their foot to their top. Empty if there are none.
func stair_points() -> Array[Vector3]:
	var out: Array[Vector3] = []
	var stair: Variant = Loft.stair(sim.state.home) if level != Loft.LEVEL else null
	if stair != null:
		for y: float in [0.3, 0.8, 1.3, 1.8, 2.3]:
			out.append(tile_middle(stair) + Vector3(0, y, 0))
	return out


## How far a touch is from the nearest window that shows, in points.
func window_near(at: Vector2, view: View) -> float:
	var out := INF
	for side: String in _panes:
		if _walls[side].visible:
			out = minf(out, view.unproject_position(_walls[side].global_transform * RoomModels.window_at(side, _long(side))).distance_to(at))
	return out


## The bare wall that a touch falls on, or "".
func wall_under(origin: Vector3, ray: Vector3) -> String:
	return _touched(origin, ray)[0]


## Whether it falls on a window or its curtains.
func is_window_under(origin: Vector3, ray: Vector3) -> bool:
	var there := _touched(origin, ray)
	if not _panes.has(there[0]):
		return false
	var size := RoomModels.window_of(there[0], _long(there[0]))
	var off: Vector3 = there[1] - RoomModels.window_at(there[0], _long(there[0]))
	return absf(off.x) < size.x * 0.5 + 0.18 and absf(off.y) < size.y * 0.5 + 0.18


## Which wall, or "", and where on it.
func _touched(origin: Vector3, ray: Vector3) -> Array:
	for side: String in _walls:
		if _deck or not _walls[side].visible:
			continue
		var back: Transform3D = _walls[side].global_transform.affine_inverse()
		var from := back * origin
		var way := back.basis * ray
		if way.z < -0.001:
			var at := from - way * (from.z / way.z)
			if absf(at.x) < _long(side) * 0.5 and at.y > 0.0 and at.y < RoomModels.TALL:
				return [side, at]
	return ["", Vector3.ZERO]


## New walls go up one after another.
func raise_walls() -> void:
	var after := 0.0
	for side: String in _walls:
		if _walls[side].visible:
			_walls[side].scale.y = 0.02
			_walls[side].create_tween().tween_property(_walls[side], "scale:y", 1.0, 0.45).set_delay(after).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			after += 0.12


## Leaves out the walls that are between the camera and the room.
func look_from(eye: Vector3) -> void:
	for side: String in _walls:
		var node: Node3D = _walls[side]
		var shows: bool = (node.transform.affine_inverse() * to_local(eye)).z > (0.0 if not under else -0.1 if node.visible else 0.1)
		if under:
			Melt.turn(node, shows, _look)
		else:
			node.visible = shows
	_sill.visible = not under
	show_hung()
	if under and _cover == null:
		_look_up()
	for part: Dictionary in _cover if _cover != null else []:
		if under:
			Overhead.near_to(part, to_local(eye), middle)
			Melt.turn(part.node, Overhead.shows(part, to_local(eye) - middle, Vector3.ZERO), _look)
		else:
			part.node.visible = false


# --- Overhead -----------------------------------------------------------------------------------------------------------


## What is over this room: "hut" for its shingles, "tile", "floor" once there is one above, "canvas" until that one has a
## roof, and "" for the sky.
func roofed_with() -> String:
	if _deck:
		return ""
	if level != Loft.LEVEL and level != "room_hut" and Loft.stair(sim.state.home) != null:
		return "floor"
	if level == Loft.LEVEL and int(sim.state.home.get("built", Loft.ROOF)) < Loft.ROOF:
		return "canvas"
	var usual := "hut" if level == "room_hut" else "tile"
	var of: String = Coat.of_room(sim).get("roof", usual)  # What the player had put on it (core/coat.gd).
	return usual if of == "shingle" and level == "room_hut" else of


## The roof of a hut or a cottage is as steep from below as it is from outside (look/models/build_models.gd), and its ridge runs
## the long way too.
func _look_up() -> void:
	_cover = []
	var kind := roofed_with()
	if kind == "":
		return
	var r := Content.rect_of(level)
	var stair: Variant = Loft.stair(sim.state.home) if kind == "floor" else null
	var coat := Coat.of_room(sim) if kind == "tile" else {}
	var tint: Variant = Color(Coat.TINTS.tile[coat.tint]) if coat.get("roof") == "tile" and coat.tint != "terracotta" else null  # Tiles are fired right through, so they are that colour below too.
	var cells := []
	for x in r.size.x:
		for y in r.size.y:
			cells.append({"at": Vector3(x + 0.5 - r.size.x * 0.5, 0, y + 0.5 - r.size.y * 0.5), "tile": Vector2i(x, y), "kind": kind, "tint": tint,
				"wall": RoomModels.GABLE[style], "bands": RoomModels.bands(style), "stairs": stair != null and stair - r.position == Vector2i(x, y)})
	var covers := []
	if kind != "floor":
		var c := Overhead.Lid.new()
		c.size = Vector2(r.size)
		c.half = r.size.y * 0.5 + 0.12
		c.high = c.half * (0.62 if kind == "canvas" else 0.74 if level == "room_hut" else 0.88)
		c.sags = 0.16 if kind == "canvas" else 0.0
		c.tint = tint
		covers.append(c)
	for part: Dictionary in Overhead.make(cells, covers, RoomModels.TALL + (0.07 if kind != "floor" else 0.10), 5) + Overhead.around(cells, RoomModels.TALL + 0.07, [0.0, 0.03, 0.01, 0.045].map(RoomModels.wood_of(below).darkened), 5):
		part.node = _look.put_mesh(part.mesh, self, middle, false)
		_finish.append(part.node)
		_cover.append(part)


func wall_shows(tile: Vector2i, side: int) -> bool:
	if Inner.kind_at(sim, tile, side) != "":
		return _inner_shows(tile, side)
	return _walls[["back", "right", "front", "left"][side]].visible


## What the windows show, and the light on the floor.
func light_up(light: String) -> void:
	if light == _light:
		return
	_light = light
	for side: String in _panes:
		_panes[side].mesh = RoomModels.pane(side, _long(side), light, _grey)
	_spill.mesh = RoomModels.spill(_bounds(level).size, below, light)


## After dark there is always a little warmth in here, even without a lamp.
func lamps() -> Array[Vector4]:
	var out := super()
	var w := global_transform * (middle + Vector3(0, 1.9, 0))
	out.push_front(Vector4(w.x, w.y, w.z, (0.75 if out.is_empty() else 0.40) + (0.18 if is_drawn() else 0.0)))
	return out


# --- Nobody else lives in here ------------------------------------------------------------------------------------------


func show_animals() -> void:
	pass


func show_frost(_on: bool) -> void:
	pass


func open_terrace(_id: String) -> void:
	pass


func call_to_drink(_bowl: Vector2i, _seconds: float) -> void:
	pass


func animate(_time: float, dt: float, _watcher: Vector3, _night: bool, _crab_is_moving: bool) -> void:
	_batch.step(dt, things)
