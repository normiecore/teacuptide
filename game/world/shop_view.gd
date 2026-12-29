class_name ShopView
extends Node3D
## Doris's shop in the hall of the burrows, as it is seen, and its sign at Grass Shoulder. The rules are in core/shop.gd, and a
## touch goes through play/shop.gd. It hangs in the rooms, so nobody outside the hill draws any of it.

const Dress := preload("res://world/dress/burrows.gd")
const SIGN := Vector3(-3.0, 0, -6.3)  ## In that landing's space.
const SIGN_TILE := Vector2i(4, 1)
const FLOOR := 1.65
const PLACES := [[Vector3(1.75, FLOOR, -12.15), -0.45], [Vector3(2.4, FLOOR, -13.55), -0.95], [Vector3(1.95, FLOOR, -15.12), -0.2]]  ## [foot, yaw] of each piece.
const STONES := Vector3(0.95, FLOOR, -15.25)
const PATTERNS := Vector3(1.9, FLOOR, -11.3)
const TILES := [[Vector2i(9, 11)], [Vector2i(10, 10)], [Vector2i(9, 8)]]  ## What each covers, in the burrows' own rows. The way to the inner door goes between the last two.
const GAP := 0.24  ## Metres between two of them.

var pieces: Array = [null, null, null]  ## MeshInstance3D or null.
var stones: MeshInstance3D
var _patterns: MeshInstance3D
var _pressed: MeshInstance3D
var _shore: Shore
var _shown := ["", "", ""]
var _walls := ""
var _open := {}  ## Those tiles that somebody could stand on before anything of hers stood there.

static var _spots := []


static func of(shore: Shore) -> ShopView:
	return shore.extras.get("shop") as ShopView if shore and is_instance_valid(shore.extras.get("shop")) else null


static func on(shore: Shore) -> ShopView:
	var v := ShopView.new()
	v.name = "shop"
	v._shore = shore
	for t: Vector2i in TILES.reduce(func(all: Array, some: Array) -> Array: return all + some, []):
		v._open[t + shore._origin] = not shore._blocked.has(t + shore._origin)
	shore.extras.rooms.add_child(v)
	shore.extras.shop = v
	return v


## Beside the round door of Grass Shoulder, from the day she opens.
static func put_sign(shore: Shore) -> void:
	if shore.extras.has("shop_sign"):
		return
	var node := shore._look.put_mesh(ShopModels.sign_(), shore, Vector3(SIGN.x, shore.floor_at(SIGN.x, SIGN.z), SIGN.z))
	shore.extras.shop_sign = node
	shore.block(SIGN_TILE)


func show_all(sim: Sim) -> void:
	var open := Shop.is_open(sim)
	var stand := Shop.standing(sim) if open else ["", "", ""]
	for i in pieces.size():
		if stand[i] != _shown[i]:
			_shown[i] = stand[i]
			if is_instance_valid(pieces[i]):
				pieces[i].queue_free()
			pieces[i] = null
			if stand[i] != "":
				pieces[i] = _shore._look.put_mesh(FurnitureModels.whole(stand[i]), self, PLACES[i][0])
				pieces[i].rotation.y = PLACES[i][1]
		for t: Vector2i in TILES[i]:
			if not _open[t + _shore._origin]:
				continue
			if stand[i] != "":
				_shore.block(t + _shore._origin)
			else:
				_shore._blocked.erase(t + _shore._origin)
	if open and stones == null:
		stones = _shore._look.put_mesh(ShopModels.stones(), self, STONES)
		_patterns = _shore._look.put_mesh(ShopModels.patterns(), self, PATTERNS)
	_show_walls(sim)


## Takes a piece out of here without putting anything in its place, for its way into the satchel.
func let_go(i: int) -> MeshInstance3D:
	var node: MeshInstance3D = pieces[i]
	pieces[i] = null
	_shown[i] = ""
	return node


func _show_walls(sim: Sim) -> void:
	var given: Array = Shop.of(sim).walls
	var key := JSON.stringify(given)
	if key == _walls:
		return
	_walls = key
	if is_instance_valid(_pressed):
		_pressed.queue_free()
		_pressed = null
	var where := spots()
	var what := []
	for run: Array in given:
		for k in int(run[1]):
			if what.size() < mini(where.size(), Shop.MOST):
				what.append(run[0])
	if what.is_empty():
		return
	_pressed = _shore._look.put_mesh(ShopModels.pressed(what, where), self, Vector3.ZERO, false)


## Along the walls of the hall and the way in that can be seen, beginning at the stove: [point, the way into the earth].
static func spots() -> Array:
	if not _spots.is_empty():
		return _spots
	var line := Dress.outline()
	for i in range(2, line.size() - 2):
		var way := (line[i + 1] - line[i - 1]).normalized()
		var out := Vector2(way.y, -way.x)
		if Ground.height("burrows", line[i].x + out.x * 0.3, line[i].y + out.y * 0.3) < 2.9:
			out = -out
		var p := line[i]
		if out.y > 0.25 or p.y < -16.6 or p.y > -9.2 or p.x < -5.6 or p.x > 3.8 or p.distance_to(Vector2(Burrows.FRAME.x, Burrows.FRAME.z)) < 1.25 or absf(p.x - Dress.STOVE.x) < 0.55 and p.y < -15.0:
			continue
		for row in 6:
			_spots.append([Vector3(p.x - out.x * 0.05, 2.25 + row * GAP + (0.12 if i % 2 else 0.0), p.y - out.y * 0.05), Vector3(out.x, 0, out.y)])
	_spots.sort_custom(func(a: Array, b: Array) -> bool: return a[0].distance_squared_to(Dress.STOVE + Vector3(0, 1.3, 0)) < b[0].distance_squared_to(Dress.STOVE + Vector3(0, 1.3, 0)))
	return _spots
