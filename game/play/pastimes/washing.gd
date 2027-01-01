extends Pastime
## The low washing line in Washing Cove. Once the rest of the island has been heard out, Nell puts an old picture beside it,
## and the washing can be moved along: with a finger, or a touch, which sends one thing on to the next place. Whatever
## hangs where the picture has it catches the wind. With all five in it the crab sees it, and the far end of the line,
## which is tied to the cupboard under Nell's stairs, lets go of the latch. Nothing can go wrong here, and nothing shuts again.
## Kept with the home: `order`, what hangs at each place, and `open`, once the cupboard is.

const THINGS := [["stripes", 0.60, 0.85, CoveModels.LINEN, CoveModels.SEA], ["shirt", 0.60, 0.62, CoveModels.BRICK, CoveModels.MUSTARD], ["quilt", 0.64, 0.84, CoveModels.MUSTARD, Color("7fa35a")],
	["trousers", 0.50, 0.74, CoveModels.SEA], ["sheet", 0.52, 0.50, CoveModels.MUSTARD]]
const BEGINS := [4, 3, 2, 1, 0]  ## From left to right, as it is seen from the land.
const WANTED := Guide.WASHING  ## The same, as in the picture.
const PLACES := [0.90, 0.70, 0.50, 0.30, 0.10]  ## Where on the line each is.
const SAG := 0.2
const STAND := Vector2i(8, 7)
const BY_DOOR := Vector2i(11, 5)
const NOTES := [0, 4, 7, 12, 16]
const WAVES := [[0.0, 0.0], [0.8, 1.0], [3.4, 1.0], [4.4, 0.0]]
const SHOT := {"yaw": PI, "pitch": 0.24, "distance": 13.4, "fov": 48.0, "lift": 0.0, "clear": true}

var words: Dictionary
var cove: Shore
var _a := Vector3.ZERO
var _b := Vector3.ZERO
var _hung: Array[Node3D] = []
var _where := [0.0, 0.0, 0.0, 0.0, 0.0]  ## Where on the line each thing is now.
var _wind := [0.0, 0.0, 0.0, 0.0, 0.0]
var _right := [false, false, false, false, false]
var _order := BEGINS.duplicate()
var _picture: Node3D
var _door: Node3D
var _tied: Node3D
var _swung := 0.0
var _near := 0.0  ## How far the picture has been taken up to look at.
var _held := -1
var _pressed := Vector2.INF
var _slid := 0.0
var _busy := false
var _wave := 99.0
var _run := 0
var _time := 0.0
var _said := {}


func build() -> void:
	words = game.words.washing
	cove = game.ashore.shores.get("washing_cove")
	if cove == null:
		return
	_a = cove.at(Vector2i(4, 8)) + Vector3(0, 1.8, 0)
	_b = cove.at(Vector2i(8, 8)) + Vector3(0, 2.0, 0)
	for i in THINGS.size():
		var m := MeshKit.new(181 + i)
		CoveModels.hang(m, Vector3.ZERO, Vector3(_a.distance_to(_b), 0, 0), 0.0, 0.0, THINGS[i])
		var node := Node3D.new()
		cove.add_child(node)
		game.look.put(m, node, Vector3(-THINGS[i][1] * 0.5, 0, 0))
		_hung.append(node)
	var hut := CupboardModels.hut_xf(cove)
	_door = Node3D.new()
	cove.add_child(_door)
	for open: float in [0.0, 1.0]:  # It gets out of the way with the hut, whose middle lies elsewhere from a door that stands open.
		var d := MeshKit.new(187)
		CupboardModels.door(d)
		d.hangs_on(_door_xf(open).affine_inverse() * Vector3.ZERO)
		game.look.put(d, _door).material_override = game.look.tall
	var r := MeshKit.new(188)
	r.keep_shape = true
	var end := hut * CupboardModels.LATCH
	CoveModels.rope(r, _b, end, 0.05)
	r.tube([end, hut * (CupboardModels.LATCH + Vector3(-0.03, -0.55, 0.0))], [0.013, 0.013], Color("e6dcc4"), 3, 2)
	r.hangs_on(hut.origin)
	_tied = game.look.put(r, cove, Vector3.ZERO, false)
	_tied.material_override = game.look.tall
	_picture = Node3D.new()
	cove.add_child(_picture)
	var f := MeshKit.new(189)
	CupboardModels.frame(f)
	game.look.put(f, _picture, Vector3.ZERO, false)
	var sheet := MeshInstance3D.new()
	var card := QuadMesh.new()
	card.size = Vector2(1.6, 1.0)
	sheet.mesh = card
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_texture = load("res://look/tex/cove/line.png")
	paint.disable_fog = true
	sheet.material_override = paint
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sheet.position.z = 0.012
	_picture.add_child(sheet)


## As it was left, without any of it being shown happening.
func begin() -> void:
	if cove == null:
		return
	_run += 1
	_busy = false
	_said = {}
	_held = -1
	_near = 0.0
	_wave = 99.0
	var kept_order: Array = kept().get("order", []).map(func(i: Variant) -> int: return int(i))
	var sorted := kept_order.duplicate()
	sorted.sort()
	_order = kept_order if sorted == [0, 1, 2, 3, 4] else BEGINS.duplicate()
	if is_open():
		_order = WANTED.duplicate()
	for place in 5:
		_where[_order[place]] = PLACES[place]
	for i in 5:
		_right[i] = _can_move() and WANTED[_place_of(i)] == i or is_open()
		_wind[i] = float(_right[i])
	_swung = float(is_open())
	_show()


func is_open() -> bool:
	return bool(kept().get("open", false))


## Whether the picture is out and the washing may be moved.
func _can_move() -> bool:
	return not is_open() and Cove.is_waiting(game.sim)


func _place_of(thing: int) -> int:
	return _order.find(thing)


func _count() -> int:
	return _right.count(true)


# --- Every frame ----------------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	if cove == null or game.shore != cove:
		return
	_time += dt
	for i in 5:
		if i != _held:
			var to: float = PLACES[_place_of(i)]
			_where[i] = lerpf(_where[i], to, 1.0 - exp(-dt * 9.0))
			var right: bool = is_open() or _can_move() and WANTED[_place_of(i)] == i and absf(_where[i] - to) < 0.02
			if right != _right[i]:
				_right[i] = right
				if right and on and not _busy:
					_settles()
		elif _right[i]:
			_right[i] = false
		_wind[i] = move_toward(_wind[i], float(_right[i]), dt / 0.8)
	if is_open() and _swung < 1.0 and not _busy:  # They left before it had swung.
		_swung = 1.0
	_near = move_toward(_near, float(on and not _busy), dt / (0.25 if game.view.still else 0.9))
	if on and _busy:
		_wave += dt
	_show()


## Where the door is in the hut's own space.
static func _door_xf(open: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, 1.95 * open), CupboardModels.DOOR)


func _show() -> void:
	var along := (_b - _a).normalized()
	var turned := Basis(along, Vector3.UP, along.cross(Vector3.UP).normalized())
	for i in 5:
		var t: float = _where[i]
		var lifted := 0.16 if i == _held else 0.0
		var blows: float = _wind[i] * (0.42 + (0.0 if game.view.still else 0.13 * sin(_time * 2.1 + t * 5.0)))
		_hung[i].transform = Transform3D(turned * Basis(Vector3.RIGHT, -blows), CoveModels.along(_a, _b, SAG, t) + Vector3(0, lifted, 0))
	_door.transform = CupboardModels.hut_xf(cove) * _door_xf(_swung)
	for i in 2:
		(_door.get_child(i) as Node3D).visible = (_swung >= 0.5) == (i == 1)
	_tied.visible = _swung < 0.5
	var out: bool = _can_move() or on
	_picture.visible = out
	if not out:
		return
	# Leant on the basket, or held up in front of whoever is looking.
	var foot := cove.at(CupboardModels.BASKET)
	var stands := Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -0.30) * Basis.from_scale(Vector3.ONE * 0.62), foot + Vector3(0.05, 0.36, -0.52))
	var held: Transform3D = cove.global_transform.affine_inverse() * game.view.global_transform * Transform3D(Basis.from_scale(Vector3.ONE * 0.74), Vector3(0, -0.44, -4.2))
	_picture.transform = stands.interpolate_with(held, smoothstep(0.0, 1.0, _near))


func _settles() -> void:
	sound("cloth", 0.7, 1.15)
	game.sound.effect("note", pow(2.0, (NOTES[clampi(_count() - 1, 0, 4)] - 5) / 12.0), 0.34)
	game.buzz(0.28)
	if _count() == 5:
		_opens()
	elif not _said.has("right"):
		_said.right = true
		say(words.right, 5.0)


# --- Touches ----------------------------------------------------------------------------------------------------------------


func _hangs_at(i: int) -> Vector3:
	return cove.global_transform * (CoveModels.along(_a, _b, SAG, _where[i]) - Vector3(0, THINGS[i][2] * 0.5, 0))


func _door_at() -> Vector3:
	return cove.global_transform * CupboardModels.hut_xf(cove) * (CupboardModels.DOOR + Vector3(-0.05, 0.55, -0.3))


func _points() -> Array:
	var out := []
	if cove == null or game.shore != cove:
		return out
	out.append(["door", _door_at()])
	if _can_move():
		out.append(["line", cove.global_transform * (cove.at(CupboardModels.BASKET) + Vector3(0, 0.4, -0.4))])
	if _can_move() or is_open():
		for i in 5:
			out.append(["line", _hangs_at(i)])
	return out


func gap_ashore(at: Vector2) -> float:
	return _points().reduce(func(least: float, p: Array) -> float: return minf(least, game.screen_gap(p[1], at)), INF)


func tap_ashore(at: Vector2, _origin: Vector3, _ray: Vector3) -> bool:
	var best: float = game.REACH * 1.2
	var found := ""
	for p: Array in _points():
		var gap: float = game.screen_gap(p[1], at)
		if gap < best:
			best = gap
			found = p[0]
	if found == "":
		return false
	game.sound.play("step")
	if found == "door":
		_walk(BY_DOOR, _touch_door)
	elif is_open():
		_walk(STAND, func() -> void:
			sound("cloth", 0.6, 1.0)
			say(words.after, 5.0))
	else:
		_walk(STAND, func() -> void:
			if may_begin(cove):
				start())
	return true


func _walk(tile: Vector2i, then: Callable) -> void:
	game.walker.go([tile] as Array[Vector2i], false, func() -> void:
		if game.shore == cove and game.walker.tile == tile:
			then.call())


func _touch_door() -> void:
	var to := cove.to_local(_door_at()) - (game.person.position as Vector3)
	game.person.rotation.y = atan2(to.x, to.z)
	if not is_open():
		sound("knock", 0.6, 1.2)
		game.buzz(0.12)
		say(words.tied if _can_move() else words.shut, 5.5)
	elif game.together.party:
		game.stories.say("company", 4.0)
	else:
		game.pastimes.named("cupboard").enter(cove)


# --- Moving the washing about ---------------------------------------------------------------------------------------------------


func began() -> void:
	_pressed = Vector2.INF
	_held = -1
	_busy = false
	_wave = 99.0
	look_from = SHOT.duplicate()
	look_from.at = func() -> Vector3: return cove.global_transform * Vector3((_a.x + _b.x) * 0.5, 1.30, _a.z)
	game.person.rotation.y = -0.5
	say(words.first if not _said.has("first") else words.again, 5.5)
	_said.first = true
	if _count() == 5:  # The last one was put there as they were called away.
		_opens()


func ended() -> void:
	_run += 1
	_busy = false
	_held = -1
	_pressed = Vector2.INF
	_wave = 99.0
	game.crab.tap_claw = 0.0
	game.crab.clack[1] = 0.0


## What the finger is on: one of the five, or -1.
func _under(at: Vector2) -> int:
	var found := -1
	var best: float = game.REACH * 1.25
	for i in 5:
		var top: Vector2 = game.view.unproject_position(cove.global_transform * CoveModels.along(_a, _b, SAG, _where[i]))
		var foot: Vector2 = game.view.unproject_position(_hangs_at(i) * 2.0 - cove.global_transform * CoveModels.along(_a, _b, SAG, _where[i]))
		var gap := Geometry2D.get_closest_point_to_segment(at, top, foot).distance_to(at)
		if gap < best:
			best = gap
			found = i
	return found


## Where along the line a point on the screen is.
func _along_at(x: float) -> float:
	var from: float = game.view.unproject_position(cove.global_transform * _a).x
	var to: float = game.view.unproject_position(cove.global_transform * _b).x
	return clampf((x - from) / (to - from), 0.04, 0.96)


func next_step() -> Dictionary:
	return step_of("slide", Callable(), {"after": 1.0}) if not _busy and _count() < 5 else {}


func touched(event: InputEvent) -> void:
	if _busy:
		return
	if event is InputEventScreenDrag:
		_slid = maxf(_slid, event.position.distance_to(_pressed))
		if _held >= 0 and _slid > game.TAP_SLIP:
			_where[_held] = _along_at(event.position.x)
			_make_room()
		return
	if event.pressed:
		_pressed = event.position
		_slid = 0.0
		_held = _under(event.position)
		if _held >= 0:
			sound("peg", 0.5, 1.1)
			game.buzz(0.1)
		return
	var was := _held
	_held = -1
	if was < 0:
		return
	sound("peg", 0.6, 0.9)
	if _slid <= game.TAP_SLIP and not event.canceled:
		_on_by_one(was)
	_keep()


## The others move up for the one that is held.
func _make_room() -> void:
	var from := _place_of(_held)
	var to := from
	for place in 5:
		if absf(PLACES[place] - _where[_held]) < absf(PLACES[to] - _where[_held]) - 0.02:
			to = place
	if to != from:
		_order.remove_at(from)
		_order.insert(to, _held)
		sound("cloth", 0.4, 1.2)
		game.buzz(0.08)


## A touch sends it one place to the right, and from the last place back to the first.
func _on_by_one(thing: int) -> void:
	var to := (_place_of(thing) + 1) % 5
	_order.erase(thing)
	_order.insert(to, thing)


func _keep() -> void:
	kept().order = _order.duplicate()
	game.sim.dirty = true


# --- It sees it -----------------------------------------------------------------------------------------------------------------


func _wait(seconds: float) -> bool:
	var run := _run
	await get_tree().create_timer(seconds).timeout
	return run == _run


func _opens() -> void:
	_busy = true
	_held = -1
	_keep()
	kept().open = true  # Whatever calls them away now, it will be open when they are back.
	game.sim.mark_seen("cupboard_open")
	game.save()
	game.hud.hush()
	if not await _wait(0.9):
		return
	for i in 5:
		game.sound.effect("note", pow(2.0, (NOTES[i] - 5) / 12.0), 0.24)
		if not await _wait(0.16):
			return
	look_from = {"at": func() -> Vector3: return cove.global_transform * Vector3(-0.9, 3.4, 4.0), "yaw": 3.02, "pitch": 0.10, "distance": 15.5, "fov": 52.0, "lift": 1.6, "clear": true}
	if not await _wait(1.3):
		return
	_wave = 0.0
	game.crab.happy = 3.0
	game.sound.play("crab")
	game.buzz(0.5)
	say(words.sees % game.sentence_name(), 5.5)
	if not await _wait(4.6):
		return
	# And the other end of the line.
	look_from = {"at": _door_at, "yaw": 3.72, "pitch": 0.30, "distance": 7.5, "fov": 46.0, "lift": 0.0, "clear": true}
	sound("rope", 0.8, 0.8)
	if not await _wait(1.5):
		return
	sound("knock", 0.8, 0.9)
	game.buzz(0.4)
	sound("creak", 0.8, 0.9)
	var t := create_tween()
	t.tween_property(self, "_swung", 1.0, 0.4 if game.view.still else 1.5).set_trans(Tween.TRANS_SINE)
	if not await _wait(1.8):
		return
	game.sound.play("found")
	say(words.open, 6.0)
	if not await _wait(3.6):
		return
	leave()
	say(words.open, 3.0)
	game.nipper.later(game.words.nipper.cupboard_open)


## Called by main.gd just before the crab moves.
func pose_crab(crab: CrabModel) -> void:
	crab.lean = 0.0
	crab.stare = 1.0
	crab.wander = -1
	crab.tap_side = 1
	crab.tap_claw = 0.0
	for i in WAVES.size() - 1:
		if _wave >= WAVES[i][0] and _wave <= WAVES[i + 1][0]:
			crab.tap_claw = lerpf(WAVES[i][1], WAVES[i + 1][1], smoothstep(WAVES[i][0], WAVES[i + 1][0], _wave)) * (1.0 - 0.05 * (1.0 + sin(_wave * 7.0)))
	crab.clack[1] = crab.tap_claw * maxf(0.0, sin(_wave * 7.0))
	crab.look_at_point(_hangs_at(_held if _held >= 0 else 2), 0.3)
