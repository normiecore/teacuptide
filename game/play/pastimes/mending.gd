extends Pastime
## Mending plates. The pieces of one broken plate lie round its place on a low table, already the right way round. Slide
## one near where it belongs and it settles in, and gold runs along the join. Whatever is left lying stays there for good.
##
## It is mended with a small tray stood on the workbench (play/home/craft.gd). The mending tray in the garden shows the same
## plate as it was left, and a touch there leads to the bench.
##
## Which plates there are to mend is in core/plates.gd: they are found out on the island. With none left the place on the tray
## is empty. The mended ones stand in the rack behind, and can be taken along, to stand wherever they like.
##
## Kept: {plates: [ids of the mended ones, oldest first], open, at: [[x, z] or null for a piece in its place], order, told},
## and what core/plates.gd keeps beside it. How many are mended says how the next one broke.

const TRAY := "mending_tray"
const ABOVE := 54.0  ## Points above the finger, so that a thumb doesn't hide the piece.
const HELD := 0.050  ## How high a piece is carried.
const NEAR := 0.34  ## Of a piece's size: as close as this to its place, and it goes there.
const NEAR_LET_GO := 0.5
const REACH := 26.0  ## Points round a piece that still count as touching it.
const LEFT := 0.300  ## The board that shows, either side of the middle.
const FAR := -0.325
const CLOSE := 0.436
const AT_BENCH := 0.70  ## How large the tray is on the workbench, where the boat leaves so much room.
const RUN := 0.17  ## Metres of gold in a second.

enum Now { MENDING, WHOLE, COMING, COVERED, OPENING, EMPTY }

var now := Now.MENDING
var _base: Node3D  ## Everything here that is not part of the table itself. A child of the tray in the garden.
var _bench := {}  ## The workbench it is mended at: {uid, at, turn}. Nothing at the tray in the garden.
var _on_bench: Node3D  ## The tray there.
var _still: MeshInstance3D  ## The pieces as they were left, drawn as one while nobody is mending.
var _under_them: MeshInstance3D  ## The dark along the edges of the loose ones.
var _view := {}  ## The view asked for, turned with the table as the crab sways.
var _plate: Node3D  ## The plate being mended: its pieces, and the gold.
var _pieces: Array[MeshInstance3D] = []
var _gold: MeshInstance3D
var _runs := []  ## Gold on its way: {node, t, long, seams}.
var _cloth: MeshInstance3D
var _rack: Array[MeshInstance3D] = [null, null, null, null]
var _stand := PackedInt32Array([-1, -1, -1, -1])  ## Which plate each of those is.
var _to := 0  ## Where in the rack the one just mended goes.
var _going: MeshInstance3D  ## The oldest in the rack, making room.
var _break := {}
var _number := -1  ## Which plate `_break` and the pieces belong to.
var _at := PackedVector3Array()
var _goal := PackedVector3Array()
var _home: Array[bool] = []
var _landing := {}  ## Pieces on their way into place, which will clink.
var _order := []  ## Loose pieces, the lowest first.
var _held := -1
var _grab := Vector2.ZERO
var _from := Vector2.ZERO
var _finger := Vector2.ZERO
var _lift := 0.0
var _t := 0.0
var _lamps := PackedVector4Array()
var _notes := []


# --- The tray in the garden -------------------------------------------------------------------------------------------


func begin() -> void:
	_off_the_bench()
	_check()
	_number = -1
	if is_instance_valid(_base):  # Laid out again from what was kept.
		_base.queue_free()


## Whatever was kept, made whole again if any of it is missing or odd.
func _check() -> void:
	var k := kept()
	Plates.taken(game.sim)  # What it keeps there is made whole, too.
	k.plates = k.plates.filter(func(p: Variant) -> bool: return p is String and p in PlateModels.IDS)
	if not k.get("open") is bool:
		k.open = false
	if k.on == "":
		k.open = false
	var n := _count(k.plates.size())
	var fits: bool = k.get("at") is Array and k.at.size() == n and k.get("order") is Array
	if fits:
		fits = k.at.all(func(p: Variant) -> bool: return p == null or p is Array and p.size() == 2 and p.all(func(v: Variant) -> bool: return v is float or v is int))
	if fits:
		k.order = k.order.filter(func(i: Variant) -> bool: return (i is float or i is int) and int(i) >= 0 and int(i) < n).map(func(i: Variant) -> int: return int(i))
	if not fits or not k.at.any(func(p: Variant) -> bool: return p == null) and k.order.is_empty():
		k.at = []
		k.order = []


## Six the first time, and between seven and twelve after that.
static func _count(number: int) -> int:
	return Plates.pieces(number)


func _id() -> String:
	return kept().on


func _thing() -> Dictionary:
	for item: Dictionary in game.sim.state.home.items:
		if item.id == TRAY:
			return item
	return {}


func _tray() -> Node3D:
	if game.home == null or game.together.away.on():
		return null
	if not _bench.is_empty():
		return _tray_on_bench()
	var item := _thing()
	if item.is_empty() or not game.home.things.has(int(item.uid)):
		return null
	return game.home.things[int(item.uid)]


## Begins at a workbench. `at` is where on it the tray stands, and `turn` which way its front looks there.
func start_at(uid: int, at: Vector3, turn: float) -> void:
	_bench = {"uid": uid, "at": at, "turn": turn}
	start()


func _tray_on_bench() -> Node3D:
	var bench: Node3D = game.home.things.get(_bench.uid)
	if bench == null:
		return null
	if not is_instance_valid(_on_bench) or _on_bench.is_queued_for_deletion() or _on_bench.get_parent() != bench:
		_on_bench = Node3D.new()
		bench.add_child(_on_bench)
		_on_bench.transform = Transform3D(Basis(Vector3.UP, _bench.turn).scaled(Vector3.ONE * AT_BENCH), _bench.at)
		game.look.put_mesh(ObjectModels.whole(TRAY), _on_bench)
	return _on_bench


## What lay on the bench goes, and the tray in the garden, if there is one, is laid out with it again.
func _off_the_bench() -> void:
	if _bench.is_empty():
		return
	_bench = {}
	if is_instance_valid(_on_bench):
		_on_bench.queue_free()
		if is_instance_valid(_base):
			_base.queue_free()
	_on_bench = null


func brings() -> String:
	return TRAY


func idea() -> Dictionary:
	var node := _tray()
	if node == null or not Plates.any_to_mend(game.sim):
		return {}
	return {"say": "Somebody's broken plates, and a pot of gold. They've waited years. They can wait for tea.", "at": node.global_position}


## Plates are mended at a workbench, and the tray is where the mended ones stand. A touch leads to the bench. With some on it, it
## asks first, so that they can be had too.
func use(thing: Dictionary) -> bool:
	if thing.get("id") != TRAY:
		return false
	var can := [["mend", to_the_bench]] if Plates.any_to_mend(game.sim) else []
	if can.is_empty():
		say(game.plate_finds.none_left(), 6.0, "Nipper")
	if not Plates.at_tray(game.sim).is_empty():
		can.append(["take", func() -> void: game.walker.go([Sim.tile_of(thing)] as Array[Vector2i], true, _take_all)])
		game.arrange.ask(thing, can)
	elif not can.is_empty():
		to_the_bench()
	return true


## With no bench at home it says so, and opens the satchel where one is, or where one is made.
func to_the_bench() -> void:
	if game.together.in_company():
		game.together.say("company_waits", {}, 5.0)
		return
	var bench: Dictionary = game.furniture.sets.craft.flowers.bench()
	if not bench.is_empty():
		game.furniture.sets.craft.go_and_make(int(bench.uid), "plate", "")
		return
	var has: bool = game.sim.stored_count(Arranging.BENCH) > 0
	if has or Patterns.knows(game.sim, Arranging.BENCH):
		game.satchel.open("" if has else "making", Arranging.BENCH)
	say(game.plate_finds.no_bench(), 7.0, "Nipper")


## Every mended one into the satchel, to stand on a shelf or a table.
func _take_all() -> void:
	var node := _tray()
	if node == null:
		return
	for id: String in Plates.at_tray(game.sim):
		_take_along(id, node.global_transform * MendingModels.slot(maxi(0, _stand.find(int(id.get_slice(":", 2))))))
	game.save()


func _take_along(id: String, from: Transform3D) -> void:
	if not Plates.take(game.sim, id):
		return
	gone(id)
	var node := Node3D.new()
	game.add_child(node)
	game.look.put_mesh(FoodModels.plate(id), node)
	node.global_transform = from
	game.into_satchel(node, node.queue_free)
	sound("pick", 0.5, 1.2)
	if not game.sim.seen("plate_out"):
		game.sim.mark_seen("plate_out")
		say(game.furniture.sets.dining.line("plate"), 6.0, "Nipper")


func step(dt: float) -> void:
	var node := _tray()
	if node == null:
		if on:
			leave()
		return
	if game.shore != null:
		return
	if not _is_laid_out(node) or not on and kept().on == "" and Plates.any_to_mend(game.sim):  # One was brought home.
		_lay_out(node)
		if on:
			_held = -1
			_set_to_work()
	if _lamps != game.look._lamps_sent:
		_lamps = game.look._lamps_sent
		PlateModels.light_up(_lamps)
	if on:
		_work(dt)


func _is_laid_out(node: Node3D) -> bool:
	return is_instance_valid(_base) and not _base.is_queued_for_deletion() and _base.get_parent() == node


## Puts everything on the tray as it was kept.
func _lay_out(node: Node3D) -> void:
	if is_instance_valid(_base):
		_base.queue_free()
	_base = Node3D.new()  # Not a mesh itself, or the garden would join it to the rest without its picture.
	node.add_child(_base)
	_still = MeshInstance3D.new()
	_plate = Node3D.new()
	_cloth = MeshInstance3D.new()
	_gold = MeshInstance3D.new()
	_pieces.clear()
	_runs.clear()
	_number = -1
	var wood := MeshInstance3D.new()
	wood.mesh = MendingModels.board()
	wood.material_override = PlateModels.wood()
	_under_them = MeshInstance3D.new()
	_under_them.position = MendingModels.PLACE
	_under_them.material_override = _shade_paint()
	for each: Node in [wood, _under_them, _still, _plate, _cloth]:
		_base.add_child(each)
	_plate.add_child(_gold)
	_cloth.mesh = MendingModels.cloth()
	_cloth.material_override = game.look.paint
	_still.position = MendingModels.PLACE
	for part: GeometryInstance3D in [_still, _gold, wood, _under_them]:
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rack = [null, null, null, null]
	_stand.fill(-1)
	_going = null
	_fill_rack()
	_rest()


## The newest that are still at the tray, as many as there is room for. The others lie behind them until there is. One from
## above comes down where there is room below, because that is where somebody at the tray sees and reaches them.
func _fill_rack() -> void:
	for low in 2:
		if _stand[low] < 0 and _stand[low + 2] >= 0:
			_put_in_rack(low, _stand[low + 2])
			_rack[low + 2].queue_free()
			_rack[low + 2] = null
			_stand[low + 2] = -1
	for id: String in Plates.at_tray(game.sim):
		var i := int(id.get_slice(":", 2))
		if -1 not in _stand:
			break
		if i not in _stand:
			_put_in_rack(i % 4 if _stand[i % 4] < 0 else _stand.find(-1), i)


func _put_in_rack(place: int, i: int) -> void:
	if is_instance_valid(_rack[place]):
		_rack[place].queue_free()
	_rack[place] = _stood_up(i, place)
	_stand[place] = i


## A mended plate has gone to be eaten off, or to stand somewhere better. One from behind the others comes forward.
func gone(id: String) -> void:
	var place := _stand.find(int(id.get_slice(":", 2)))
	if not is_instance_valid(_base) or place < 0 or _rack[place] == _going:
		return
	_rack[place].queue_free()
	_rack[place] = null
	_stand[place] = -1
	_fill_rack()


## One mended plate for the rack.
func _stood_up(i: int, place: int) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = PlateModels.whole(i, _count(i))
	node.material_override = PlateModels.paint(kept().plates[i])
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.transform = MendingModels.slot(place)
	_base.add_child(node)
	return node


## The pieces, cut and in their places. Does nothing if they are there already.
func _make_ready() -> void:
	var k := kept()
	var number: int = k.plates.size()
	if number == _number:
		return
	_number = number
	_break = PlateModels.broken(number, _count(number))
	for each in _pieces:
		each.queue_free()
	_pieces.clear()
	for run: Dictionary in _runs:
		run.node.queue_free()
	_runs.clear()
	var n: int = _break.shapes.size()
	if k.at.size() != n:
		k.at = _scatter(number)
		k.order = range(n)
	_at.resize(n)
	_goal.resize(n)
	_home.resize(n)
	_landing.clear()
	_order = k.order.filter(func(i: int) -> bool: return k.at[i] != null)
	for i in n:
		_home[i] = k.at[i] == null
		if not _home[i] and i not in _order:
			_order.append(i)
		var piece := MeshInstance3D.new()
		var sheet := PlateModels.Sheet.new()
		PlateModels.add_piece(sheet, _break.shapes[i], _break.middles[i])
		piece.mesh = sheet.mesh()
		piece.material_override = PlateModels.paint(_id())
		_pieces.append(piece)
		_plate.add_child(piece)
		if not _home[i]:
			_goal[i] = Vector3(k.at[i][0], 0, k.at[i][1])
	_plate.transform = Transform3D(Basis(), MendingModels.PLACE)
	_stack()
	for i in n:
		_at[i] = _goal[i]
		_pieces[i].position = _at[i]
		_shade(i)
	_draw_gold()


## Round the outline of the plate, well apart, clear of the gold and of the saucer. Measured from the plate's middle.
func _scatter(number: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = number * 31 + 5
	var out := []
	out.resize(_break.shapes.size())
	var there := []  # [where, how far it reaches]
	for s: float in [-1.0, 1.0]:
		there.append([Vector2(0.262 * s, -0.265) - Vector2(MendingModels.PLACE.x, MendingModels.PLACE.z), 0.055])
	var first := range(out.size())
	first.sort_custom(func(a: int, b: int) -> bool: return _break.sizes[a] > _break.sizes[b])
	for i: int in first:
		var wide: float = _break.sizes[i] * 0.54
		var best := Vector2.ZERO
		var most := -INF
		for tries in 260:
			var p := Vector2(rng.randf_range(-LEFT, LEFT), rng.randf_range(FAR, CLOSE)) - Vector2(0, MendingModels.PLACE.z)
			p = _on_board(i, p)
			var room := p.length() - PlateModels.R - 0.012 - wide
			for other: Array in there:
				room = minf(room, (p.distance_to(other[0]) - wide - other[1]) * 1.1)
			room = minf(room, 0.03) + rng.randf() * 0.006
			if room > most:
				most = room
				best = p
		there.append([best, wide])
		out[i] = [snappedf(best.x, 0.0001), snappedf(best.y, 0.0001)]
	return out


## Kept on the part of the board that shows. The middle of the plate is zero.
func _on_board(i: int, p: Vector2) -> Vector2:
	var box := Rect2(_break.middles[i], Vector2.ZERO)
	for q: Vector2 in _break.shapes[i]:
		box = box.expand(q)
	box.position -= _break.middles[i]
	var z := MendingModels.PLACE.z
	return Vector2(clampf(p.x, -LEFT - box.position.x, LEFT - box.end.x), clampf(p.y, FAR - z - box.position.y, CLOSE - z - box.end.y))


## How high each loose piece lies: on the board, or on whatever it was left lying across.
func _stack() -> void:
	var under := []
	for i in _pieces.size():
		if _home[i]:
			_goal[i] = Vector3(_break.middles[i].x, 0, _break.middles[i].y)
			under.append([_break.shapes[i], 0.022])
	for i: int in _order:
		if i == _held:
			continue
		var here := _shape_at(i, Vector2(_goal[i].x, _goal[i].z))
		var middle := Vector2(_goal[i].x, _goal[i].z)
		var y := 0.0085 if middle.length() < PlateModels.R + 0.035 + _break.sizes[i] * 0.5 else 0.0
		for other: Array in under:
			if other[1] + 0.001 > y and not Geometry2D.intersect_polygons(_mm(here), _mm(other[0])).is_empty():
				y = other[1] + 0.001
		_goal[i].y = y - PlateModels.drop(_break.shapes[i])
		under.append([here, y + PlateModels.THICK + 0.004])
	_draw_under(under)


## Darkens the wood along the edge of each piece that lies loose.
func _draw_under(lying: Array) -> void:
	var p := PackedVector3Array()
	var c := PackedColorArray()
	var i := PackedInt32Array()
	for each: Array in lying.slice(_home.count(true)):
		PlateModels.add_under(p, c, i, each[0], each[1] - PlateModels.THICK - 0.0032)
	var mesh := ArrayMesh.new()
	if not p.is_empty():
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = p
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_INDEX] = i
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	_under_them.mesh = mesh


static func _shade_paint() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://look/shaders/under_piece.gdshader")
	return m


func _shape_at(i: int, middle: Vector2) -> PackedVector2Array:
	return Transform2D(0.0, middle - _break.middles[i]) * (_break.shapes[i] as PackedVector2Array)


static func _mm(shape: PackedVector2Array) -> PackedVector2Array:
	return Transform2D.IDENTITY.scaled(Vector2.ONE * 1000.0) * shape


## Only what is not in its place throws a shadow. The rest lies flat on the wood.
func _shade(i: int) -> void:
	_pieces[i].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if _home[i] and not _landing.has(i) else GeometryInstance3D.SHADOW_CASTING_SETTING_ON


## All the gold that has set.
func _draw_gold() -> void:
	var sheet := PlateModels.Sheet.new()
	for s in _break.seams.size():
		var seam: Dictionary = _break.seams[s]
		if _home[seam.sides[0]] and _home[seam.sides[1]] and not _runs.any(func(r: Dictionary) -> bool: return s in r.seams):
			PlateModels.add_gold(sheet, seam.points, 0.0, 1.0, s)
	_gold.mesh = sheet.mesh()
	_gold.material_override = PlateModels.paint(_id())


## Back to being a thing in the garden: what lies on it is joined into one.
func _rest() -> void:
	Plates.lay_next(game.sim)
	var k := kept()
	now = _now_kept()
	_cloth.visible = now == Now.COVERED
	_cloth.transform = Transform3D(Basis(), MendingModels.PLACE)
	_plate.visible = false
	_still.visible = k.open
	_under_them.visible = k.open
	if not k.open:
		return
	_make_ready()
	var sheet := PlateModels.Sheet.new()
	for i in _pieces.size():
		PlateModels.add_piece(sheet, _break.shapes[i], _break.middles[i], _goal[i])
	for s in _break.seams.size():
		var seam: Dictionary = _break.seams[s]
		if _home[seam.sides[0]] and _home[seam.sides[1]]:
			PlateModels.add_gold(sheet, seam.points, 0.0, 1.0, s, 2)
	_still.mesh = sheet.mesh()
	_still.material_override = PlateModels.paint(_id())


func _now_kept() -> Now:
	return Now.EMPTY if kept().on == "" else Now.MENDING if kept().open else Now.COVERED


# --- Mending ----------------------------------------------------------------------------------------------------------


func began() -> void:
	_check()
	var node := _tray()
	if node == null:
		leave.call_deferred()
		return
	if not _is_laid_out(node):
		_lay_out(node)
	_held = -1
	_set_to_work()
	look_from = {"at": func() -> Vector3:
		var tray := _tray()
		return tray.global_transform * Vector3(0, MendingModels.HIGH, 0.078) if tray else game.person.global_position,
		"yaw": _yaw(), "pitch": 1.4, "distance": 1.8 * (1.0 if _bench.is_empty() else AT_BENCH), "fov": 41.0, "lift": 0.0}
	if now == Now.MENDING and not kept().get("told", false):
		kept().told = true
		say("Slide one about. It knows its own place when it gets there.", 5.0, "Nipper")
	elif now == Now.EMPTY:
		say(game.plate_finds.none_left(), 6.0, "Nipper")


## Which way the table faces, as the crab sees it.
func _yaw() -> float:
	return wrapf(_tray().global_basis.get_euler().y - game.crab.yaw(), -PI, PI)


## Single pieces in place of the joined ones.
func _set_to_work() -> void:
	Plates.lay_next(game.sim)
	now = _now_kept()
	if now != Now.EMPTY:
		_make_ready()
	_still.visible = false
	_plate.visible = now == Now.MENDING
	_under_them.visible = now == Now.MENDING
	_cloth.visible = now == Now.COVERED


func ended() -> void:
	_put_down()
	_off_the_bench()


func _put_down() -> void:
	if _held >= 0 and is_instance_valid(_pieces[_held]):
		_let_go()
	if not is_instance_valid(_base) or _base.is_queued_for_deletion():
		_held = -1
		_notes.clear()
		return
	for run: Dictionary in _runs:
		run.node.queue_free()
	_runs.clear()
	if now == Now.MENDING:  # Finished to the last piece, but gone before the gold had run.
		_finish_if_whole()
	if now == Now.WHOLE:
		_put_in_rack(_to, kept().plates.size() - 1)
	if is_instance_valid(_going):
		_going.queue_free()
	_going = null
	_rest()
	_notes.clear()  # Last, because a plate finished just now has added its own.


func _work(dt: float) -> void:
	_t += dt
	if game.view.shot == "framed":  # The table stays square to the picture however the crab stands.
		_view = look_from.duplicate()
		_view.yaw = _yaw()
		game.view.framed = _view
	for note: Array in _notes.duplicate():
		note[0] -= dt
		if note[0] <= 0.0:
			_notes.erase(note)
			sound("note", note[2], pow(2.0, note[1] / 12.0))
	for run: Dictionary in _runs.duplicate():
		run.t += dt * RUN / maxf(run.long, 0.10) * (1.0 if not game.view.still else 3.0)
		run.node.set_instance_shader_parameter("run", smoothstep(-0.15, 1.05, run.t) * 1.0)
		if run.t >= 1.05:
			_runs.erase(run)
			run.node.queue_free()
			_draw_gold()
	match now:
		Now.MENDING:
			_move_pieces(dt)
			if _landing.is_empty() and _runs.is_empty():
				_finish_if_whole()
		Now.WHOLE: _show_whole()
		Now.COMING: _bring_next()
		Now.OPENING: _open_up(dt)


func _move_pieces(dt: float) -> void:
	if _held >= 0:
		_lift = move_toward(_lift, clampf(_finger.distance_to(_from) / 36.0, 0.0, 1.0) if _lift < 1.0 else 1.0, dt * 4.5)
		var middle := _under(_finger - Vector2(0, ABOVE * smoothstep(0.0, 1.0, _lift))) + _grab * (1.0 - _lift)
		middle = _on_board(_held, middle)
		_goal[_held] = Vector3(middle.x, HELD - PlateModels.drop(_break.shapes[_held]) * 0.5, middle.y)
		if _lift > 0.3 and _gap(_held) < _break.sizes[_held] * NEAR:
			_settle(_held)
	for i in _pieces.size():
		var to := _goal[i]
		var flat := 22.0 if i == _held else 13.0
		var high := 13.0
		if _landing.has(i):  # Over its place first, and then down into it.
			var off := Vector2(_at[i].x - to.x, _at[i].z - to.z).length()
			to.y = 0.016 + off * 0.5 if off > 0.0035 else 0.0
			if off <= 0.0035 and _at[i].y < 0.0012:
				_landing.erase(i)
				_clink(i)
		if _at[i].is_equal_approx(to):
			continue
		var k := 1.0 - exp(-dt * flat)
		_at[i] = Vector3(lerpf(_at[i].x, to.x, k), lerpf(_at[i].y, to.y, 1.0 - exp(-dt * high)), lerpf(_at[i].z, to.z, k))
		if _at[i].distance_to(to) < 0.0002:
			_at[i] = to
		_pieces[i].position = _at[i]


## Metres from its own place.
func _gap(i: int) -> float:
	return Vector2(_goal[i].x, _goal[i].z).distance_to(_break.middles[i])


func _settle(i: int) -> void:
	_held = -1 if i == _held else _held
	_home[i] = true
	_order.erase(i)
	_landing[i] = true
	_pieces[i].set_instance_shader_parameter("shine", 0.0)
	_stack()
	_keep()


## It is in, and gold runs along whatever it now touches.
func _clink(i: int) -> void:
	_at[i] = _goal[i]
	_pieces[i].position = _at[i]
	_shade(i)
	if game.sound.has("clink"):
		sound("clink", 0.55, randf_range(0.96, 1.05))
	else:
		sound("tap", 0.55, 1.75)
		sound("clay", 0.16, 1.9)
	var mine := []
	var long := 0.0
	for s in _break.seams.size():
		var seam: Dictionary = _break.seams[s]
		if i in seam.sides and _home[seam.sides[0]] and _home[seam.sides[1]] and not _runs.any(func(r: Dictionary) -> bool: return s in r.seams):
			mine.append(s)
			for p in seam.points.size() - 1:
				long += seam.points[p].distance_to(seam.points[p + 1])
	if mine.is_empty():
		return
	var sheet := PlateModels.Sheet.new()
	var gone := 0.0
	for s: int in mine:
		var points: PackedVector2Array = _break.seams[s].points
		PlateModels.add_gold(sheet, points, gone, long, s)
		for p in points.size() - 1:
			gone += points[p].distance_to(points[p + 1])
	var node := MeshInstance3D.new()
	node.mesh = sheet.mesh()
	node.material_override = PlateModels.paint(_id())
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.set_instance_shader_parameter("run", 0.0)
	_plate.add_child(node)
	_runs.append({"node": node, "t": 0.0, "long": long, "seams": mine})
	_notes.append([0.25, 12 + [0, 2, 4, 7, 9][randi() % 5], 0.16])


## Where every piece is now, for good.
func _keep() -> void:
	var k := kept()
	k.at = range(_pieces.size()).map(func(i: int) -> Variant: return null if _home[i] else [snappedf(_goal[i].x, 0.0001), snappedf(_goal[i].z, 0.0001)])
	k.order = _order.duplicate()
	game.sim.dirty = true


# --- Finished ---------------------------------------------------------------------------------------------------------


func _finish_if_whole() -> void:
	if _home.is_empty() or _home.has(false) or now != Now.MENDING:
		return
	var k := kept()
	var last: int = k.plates.size()
	_to = last % 4 if _stand[last % 4] < 0 else _stand.find(-1) if -1 in _stand else _oldest()
	k.plates.append(_id())
	k.on = ""
	k.open = false
	k.at = []
	k.order = []
	game.sim.dirty = true
	now = Now.WHOLE
	_t = 0.0
	for i in 4:
		_notes.append([0.5 + i * 0.34, 12 + [0, 4, 7, 12][i], 0.26])


func _oldest() -> int:
	var sorted := _stand.duplicate()
	sorted.sort()
	return _stand.find(sorted[0])


## Up into the light, once round, and into the rack.
func _show_whole() -> void:
	var place := Transform3D(Basis(), MendingModels.PLACE)
	var last: int = kept().plates.size() - 1
	var slot := MendingModels.slot(_to)
	const UP := 0.4
	const ROUND := 4.0
	const AWAY := 2.0
	if game.view.still:  # It is simply there.
		if _t > UP + 1.5:
			_into_rack(last)
		return
	var up := smoothstep(0.0, 1.0, (_t - UP) / 1.5)
	var turn := smoothstep(0.0, 1.0, (_t - UP) / ROUND)
	var away := smoothstep(0.0, 1.0, (_t - UP - ROUND) / AWAY)
	var tip := sin(turn * PI) * 0.34
	var held := Transform3D(Basis(Vector3.RIGHT, tip) * Basis(Vector3.UP, -turn * TAU), place.origin + Vector3(0, 0.20 * up, 0.0))
	_plate.transform = held
	for each in _plate.get_children():
		if each is MeshInstance3D:
			each.set_instance_shader_parameter("shine", up * (1.0 - away))
	if away <= 0.0:
		return
	if _rack[_to] and _going == null:
		_going = _rack[_to]
	if _going:  # The oldest goes down behind the others.
		_going.position = slot.origin + Vector3(0, -0.45 * smoothstep(0.25, 0.8, away), -0.12 * smoothstep(0.0, 0.3, away))
	var between := held.interpolate_with(slot, away)
	between.origin += Vector3(0, 0.16, 0.05) * sin(away * PI)
	_plate.transform = between
	if away >= 1.0:
		_into_rack(last)


func _into_rack(last: int) -> void:
	_going = null
	_put_in_rack(_to, last)
	_plate.visible = false
	sound("clink" if game.sound.has("clink") else "tap", 0.35, 0.9)
	now = Now.COMING
	_t = 0.0


## The next one, under its cloth. It waits there until it is touched. With none left it says where there may be more.
func _bring_next() -> void:
	Plates.lay_next(game.sim)
	if kept().on == "":
		now = Now.EMPTY
		say(game.plate_finds.none_left(), 6.0, "Nipper")
		return
	if _number != kept().plates.size():
		_make_ready()
		_plate.visible = false
		_under_them.visible = false
	var come := smoothstep(0.0, 1.0, (_t - 0.3) / 1.3) if not game.view.still else 1.0
	_cloth.visible = come > 0.0
	_cloth.transform = Transform3D(Basis(Vector3.UP, (1.0 - come) * 0.5), MendingModels.PLACE + Vector3((1.0 - come) * 0.72, 0.09 * sin(come * PI), 0.05 * (1.0 - come)))
	if come >= 1.0:
		now = Now.COVERED
		sound("cloth", 0.35, 1.1)


func _open() -> void:
	_make_ready()
	var k := kept()
	k.open = true
	_keep()
	now = Now.OPENING
	_t = 0.0
	_plate.visible = true
	sound("cloth", 0.6, 1.0)
	for i in _pieces.size():  # In a heap, the way they were found.
		var lie: Vector2 = _break.middles[i] * 0.42
		_at[i] = Vector3(lie.x, 0.004 + 0.0045 * i, lie.y)
		_pieces[i].position = _at[i]


## The cloth is drawn off to one side, and the pieces slide out from under it.
func _open_up(dt: float) -> void:
	var off := smoothstep(0.0, 1.0, _t / 1.25) if not game.view.still else 1.0
	_cloth.transform = Transform3D(Basis(Vector3.UP, off * 0.5).scaled(Vector3(1.0 - 0.25 * off, 1.0, 1.0)), MendingModels.PLACE + Vector3(-0.78 * off, 0.10 * smoothstep(0.0, 0.35, off), 0.06 * off))
	_cloth.visible = off < 1.0
	var all := true
	for i in _pieces.size():
		var k := smoothstep(0.0, 1.0, (_t - 0.45 - 0.07 * i) / 0.9) if not game.view.still else 1.0
		if k <= 0.0:
			all = false
			continue
		all = all and k >= 1.0
		var from: Vector2 = _break.middles[i] * 0.42
		var a := Vector3(from.x, 0.004 + 0.0045 * i, from.y)
		_at[i] = a.lerp(_goal[i], k) + Vector3(0, 0.022 * sin(k * PI), 0)
		_pieces[i].position = _at[i]
	if all and off >= 1.0:
		now = Now.MENDING
		_under_them.visible = true


# --- The thumb --------------------------------------------------------------------------------------------------------


## Where a point on the screen is on the board, measured from the middle of the plate.
func _under(at: Vector2, high := 0.012) -> Vector2:
	var tray := _tray()
	if tray == null:
		return Vector2.ZERO
	var back := (tray.global_transform * Transform3D(Basis(), MendingModels.PLACE)).affine_inverse()
	var from: Vector3 = back * game.view.project_ray_origin(at)
	var way: Vector3 = back.basis * game.view.project_ray_normal(at)
	if absf(way.y) < 0.01:
		return Vector2.ZERO
	var p := from + way * ((high - from.y) / way.y)
	return Vector2(p.x, p.z)


## One loose piece, part of the way to its place. The rest of the way is the pleasure of it.
func trail() -> Dictionary:
	if now != Now.MENDING or _order.is_empty():
		return {}
	var tray := _tray()
	if tray == null:
		return {}
	var i: int = _order[-1]
	var board := tray.global_transform * Transform3D(Basis(), MendingModels.PLACE)
	var from: Vector2 = game.view.unproject_position(board * _at[i])
	var to: Vector2 = game.view.unproject_position(board * Vector3(_break.middles[i].x, 0.012, _break.middles[i].y))
	return {"id": "mending", "path": PackedVector2Array([from, from.lerp(to, 0.85)]), "any": true} if from.distance_to(to) > 30.0 else {}


func next_step() -> Dictionary:
	if now == Now.COVERED:
		return step_of("open", _open)
	return step_of("slide", Callable(), {"id": "mending"}) if now == Now.MENDING else {}


func touched(event: InputEvent) -> void:
	if event is InputEventScreenTouch and not event.pressed:
		if _held >= 0:
			_let_go()
		return
	if event is InputEventScreenTouch:
		_finger = event.position
		_from = event.position
		if now == Now.COVERED and _under(event.position).length() < 0.27:
			_open()
		elif now == Now.MENDING:
			_take(event.position)
		elif now in [Now.COVERED, Now.EMPTY]:
			_take_whole(event.position)
	elif _held >= 0:
		_finger = event.position


## The piece under the finger, the uppermost first, or else the nearest one.
func _take(at: Vector2) -> void:
	var p := _under(at)
	var point := _under(at + Vector2(1, 0)).distance_to(p)  # How big a point is down there.
	var best := -1
	var near := REACH * point
	for k in range(_order.size() - 1, -1, -1):
		var i: int = _order[k]
		var here := _shape_at(i, Vector2(_at[i].x, _at[i].z))
		if Geometry2D.is_point_in_polygon(p, here):
			best = i
			break
		var gap := PlateModels._gap(p, here)
		if gap < near:
			near = gap
			best = i
	if best < 0:
		_take_whole(at)
		return
	_held = best
	_lift = 0.0
	_grab = Vector2(_goal[best].x, _goal[best].z) - p
	_order.erase(best)
	_order.append(best)
	_stack()
	_pieces[best].set_instance_shader_parameter("shine", 1.0)
	sound("pick", 0.22, 1.5)


## A mended one out of the rack and into the satchel, to stand on a shelf or lie on a table like any other find.
func _take_whole(at: Vector2) -> void:
	var best := -1
	var near := INF
	for place in 4:
		if _stand[place] >= 0 and is_instance_valid(_rack[place]):
			var middle: Vector3 = _rack[place].global_position
			var gap: float = game.screen_gap(middle, at)
			if gap < near and gap < game.screen_gap(middle + _rack[place].global_basis.x * PlateModels.R, game.view.unproject_position(middle)):
				near = gap
				best = place
	if best < 0:
		return
	_take_along("plate:%s:%d" % [kept().plates[_stand[best]], _stand[best]], _rack[best].global_transform)


func _let_go() -> void:
	var i := _held
	_held = -1
	_pieces[i].set_instance_shader_parameter("shine", 0.0)
	if _lift > 0.0 and _gap(i) < _break.sizes[i] * NEAR_LET_GO:
		_settle(i)
		return
	_stack()
	_keep()
	sound("tap", 0.20, 1.35)
