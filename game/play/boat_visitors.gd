class_name BoatVisitors
extends Node3D
## Who comes up beside the sailing boat: a whale between it and home, a sea lion, a pelican on the bow, rays that jump, a
## turtle. Data in data/sea_visits.json. Whoever has the helm chooses (play/boat_company.gd), and each phone plays it for
## itself. They ask for nothing and take nothing, and a touch
## on one gets an answer: another breath, a jump, wings shaken out, a turn in the water. Laid out from the boat as it lay when they came: x along it, and z out to sea,
## where the view is from.

static var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/sea_visits.json"))

const DROPS := 90
const SEEN := 0.5  ## The whale's size here, against the one that passes over the garden.

var now := ""  ## Who is here, or "".
var t := 0.0
var _boat: Pastime
var _game: Node
var _next := 0.0
var _last := ""
var _side := 1.0
var _it: Array[Node3D] = []
var _done := {}
var _spray: MultiMeshInstance3D
var _drops: Array = []  ## [where, how fast, size] for each.
var _sight := Vector3.ZERO
var _since := 9.0  ## Seconds since somebody touched them.


func _init(boat: Pastime) -> void:
	_boat = boat
	_game = boat.game
	_next = randf_range(data.first[0], data.first[1])
	var m := MeshKit.new(3)
	m.ball(Vector3.ZERO, Vector3(0.055, 0.075, 0.055), Color("eef7f4"), 6, 4)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = m.mesh()
	many.instance_count = DROPS
	many.visible_instance_count = 0
	_spray = MultiMeshInstance3D.new()
	_spray.multimesh = many
	_spray.material_override = _game.look.paint
	_spray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_spray.custom_aabb = AABB(Vector3(-40, -5, -40), Vector3(80, 30, 80))
	add_child(_spray)


static func could(sim: Sim, off: float, light: String) -> Dictionary:
	var out := {}
	for id: String in data.visits:
		var one: Dictionary = data.visits[id]
		if off >= float(one.off) and one.lights.has(light) and (not one.has("met") or Wildlife.has_met(sim, one.met)):
			out[id] = int(one.lights[light])
	return out


## The helm's phone: now and then somebody comes, never the same twice running if there is anybody else.
func look_out(dt: float, off: float) -> void:
	if now != "":
		return
	_next -= dt
	if _next > 0.0:
		return
	_next = randf_range(data.then[0], data.then[1])
	var who := could(_game.here_sim(), off, _boat.light())
	if who.size() > 1:
		who.erase(_last)
	if _boat.company.aboard().size() > 2:
		who.erase("pelican")  # Somebody sits there.
	var of := 0
	for id: String in who:
		of += who[id]
	if of == 0:
		return
	var pick := randi() % of
	for id: String in who:
		pick -= who[id]
		if pick < 0:
			var side := -1.0 if randi() % 2 == 0 else 1.0
			_boat.share({"v": id, "s": side})
			come(id, side)
			return


func come(id: String, side: float) -> void:
	if now != "" or not data.visits.has(id):
		return
	now = id
	t = 0.0
	_side = side
	_last = id
	_done.clear()
	_since = 9.0
	global_transform = Transform3D(Basis(Vector3.UP, _boat._way()), _boat.here())
	match id:
		"whale":
			var whale: Node3D = CreatureModels.whale(_game.look)
			_add(whale)
			sound("whale", 0.7)
		"manta":
			for i in 3:
				_add(Animal.make(_game.look, "manta"))
		_: _add(Animal.make(_game.look, id))


func _add(node: Node3D) -> void:
	add_child(node)
	node.visible = false
	_it.append(node)


func sound(what: String, loud: float) -> void:
	_boat.sound(what, loud)


func go() -> void:
	now = ""
	for node in _it:
		node.queue_free()
	_it.clear()


## How far the whale lifts the boat.
func swell() -> float:
	return 0.0 if now != "whale" or _game.view.still else 0.26 * smoothstep(4.5, 7.5, t) * (1.0 - smoothstep(10.0, 14.0, t)) * (0.75 + 0.25 * sin(t * 1.3))


## How far the view draws back for somebody large, from 0 to 1. Slowly, and not at all with less movement.
func wide() -> float:
	return 0.0 if now != "whale" or _game.view.still else smoothstep(1.0, 9.0, t) * (1.0 - smoothstep(20.0, 27.0, t))


## Whom everybody aboard looks at, in the world, or INF.
func sight() -> Vector3:
	return to_global(_sight) if now != "" and _sight != Vector3.ZERO else Vector3.INF


func is_touched(at: Vector2) -> bool:
	if now == "" or _sight == Vector3.ZERO:
		return false
	var wide: float = {"whale": 3.0, "pelican": 1.3}.get(now, 1.6)
	return _game.screen_gap(to_global(_sight), at) < _game.REACH * wide


func answer() -> void:
	if now == "" or _sight == Vector3.ZERO or _since < 2.6:
		return
	_since = 0.0
	match now:
		"whale":
			sound("whale", 0.5)
			sound("splash", 0.5)
		"pelican": sound("flap", 0.5)
		_:
			sound("splash", 0.4)
			_throw(_sight * Vector3(1, 0, 1), 16, 1.0)
	_boat.cheer()


## From 0 up to 1 and back, over so many seconds after a touch.
func _bump(over: float) -> float:
	return sin(clampf(_since / over, 0.0, 1.0) * PI)


func step(dt: float) -> void:
	_fall(dt)
	_since += dt
	_sight = Vector3.ZERO
	if now == "":
		return
	t += dt
	match now:
		"whale": _whale(dt)
		"sea_lion": _sea_lion(dt)
		"pelican": _pelican(dt)
		"manta": _rays(dt)
		"sea_turtle": _turtle(dt)
	if t >= float(data.visits[now].lasts):
		go()


func _once(what: String) -> bool:
	if _done.has(what):
		return false
	_done[what] = true
	return true


## Up between the boat and home, a breath, and down again with the tail last.
func _whale(_dt: float) -> void:
	var it := _it[0]
	var up := smoothstep(3.0, 7.5, t)
	var dive := smoothstep(14.5, 20.0, t)
	var gone := smoothstep(19.0, 26.0, t)
	it.visible = t > 2.5
	var x := _side * (-6.5 + 0.55 * (t - 3.0))
	it.transform = Transform3D((Basis(Vector3.UP, _side * (PI * 0.5 - 0.30)) * Basis(Vector3.RIGHT, 0.05 - 0.10 * (1.0 - up) + 0.55 * dive)).scaled(Vector3.ONE * SEEN), Vector3(x, -3.3 + 3.1 * up - 1.7 * dive - 6.5 * gone, -8.5))
	_sight = it.position + Vector3(0, 2.0, 0)
	if up > 0.15 and dive < 0.6 and randf() < 0.35:
		_throw(Vector3(x + randf_range(-4.5, 4.5), 0.0, -6.6), 1, 0.5)
	if t > 8.4 and t < 9.8 or _since < 1.2:
		_throw(it.transform * Vector3(0, 3.4, 9.0), 3, 1.0, 5.0)
		if _once("breath"):
			sound("splash", 0.55)
	if t > 9.0 and _once("oh"):
		_boat.cheer()
	if gone > 0.25 and _once("tail"):
		_throw(Vector3(x - _side * 4.0, 0, -7.5), 30, 1.2)
		sound("splash", 0.7)


func _sea_lion(dt: float) -> void:
	var it: Animal = _it[0]
	var up := smoothstep(1.0, 1.9, t) * (1.0 - smoothstep(8.5, 9.4, t)) + smoothstep(11.0, 11.8, t) * (1.0 - smoothstep(15.5, 16.6, t))
	var second := t > 10.0
	it.visible = up > 0.01
	var leaps := _bump(1.3)
	var at := Vector3(_side * (1.95 if not second else -2.1), -1.30 + 1.05 * up + 1.15 * leaps, 1.7 if not second else 2.3)
	it.transform = Transform3D((Basis(Vector3.UP, atan2(-at.x, -at.z) + TAU * smoothstep(0.1, 1.2, _since)) * Basis(Vector3.RIGHT, -0.50 - 0.10 * sin(t * 1.3))).scaled(Vector3.ONE * 1.3), at)
	it.play("rest")
	it.gaze = _boat.here() + Vector3(0, 1.0, 0)
	it.step(dt)
	_sight = at + Vector3(0, 0.9, 0)
	if _since > 1.2 and _since < 1.2 + dt * 1.5:
		_throw(at * Vector3(1, 0, 1), 20, 1.0)
		sound("splash", 0.45)
	if t > 1.1 and _once("up") or t > 8.6 and _once("down") or t > 11.0 and _once("again") or t > 15.6 and _once("off"):
		_throw(at * Vector3(1, 0, 1), 16, 0.8)
		sound("splash", 0.35)


## In from the side, a rest on the bow, and off again.
func _pelican(dt: float) -> void:
	var it: Animal = _it[0]
	it.visible = true
	var perch := to_local(_boat._boat.to_global(Vector3(1.02, 0.95, 0.0)))
	var far := perch + Vector3(_side * 16.0, 7.0, -6.0)
	var off := perch + Vector3(-_side * 18.0, 9.0, -5.0)
	if t < 4.0:
		var k := smoothstep(0.0, 4.0, t)
		it.position = far.lerp(perch, k)
		it.rotation = Vector3(0, atan2(perch.x - far.x, perch.z - far.z), 0)
		it.play("fly")
		it.step(dt, 5.0 * dt)
	elif t < 24.5:
		it.position = perch
		it.rotation.y = lerp_angle(it.rotation.y, 0.5 * _side if t < 14.0 else -0.4 * _side, 1.0 - exp(-dt * 2.0))
		it.play("fly" if _since < 1.4 else "habit" if t > 9.0 and t < 12.0 else "rest")
		it.position.y += 0.25 * _bump(1.4)
		it.step(dt)
		if _once("sits"):
			sound("creak", 0.3)
	else:
		var k := smoothstep(24.5, 30.0, t)
		it.position = perch.lerp(off, k)
		it.rotation = Vector3(0, atan2(off.x - perch.x, off.z - perch.z), 0)
		it.play("fly")
		it.step(dt, 5.0 * dt)
	_sight = it.position + Vector3(0, 0.6, 0) if t < 20.0 else Vector3.ZERO


## Three jump, one after another, behind the boat.
func _rays(dt: float) -> void:
	for i in _it.size():
		var it: Animal = _it[i]
		var c := clampf((t - 1.0 - i * 1.9) / 1.5, 0.0, 1.0)
		it.visible = c > 0.0 and c < 1.0
		if not it.visible:
			continue
		var at := Vector3(_side * (-4.5 + i * 1.3 + c * 3.4), -0.9 + 2.4 * 4.0 * c * (1.0 - c), -3.5 - i * 1.2)
		it.transform = Transform3D((Basis(Vector3.UP, _side * PI * 0.5) * Basis(Vector3.RIGHT, lerpf(-0.8, 0.9, c))).scaled(Vector3.ONE * [1.3, 1.05, 1.45][i]), at)
		it.play("swim")
		it.step(dt, 3.0 * dt)
		_sight = at
		if c > 0.08 and _once("up%d" % i) or c > 0.9 and _once("down%d" % i):
			_throw(at * Vector3(1, 0, 1), 16, 0.9)
			sound("splash", 0.35)


## Past the boat, with its head up once.
func _turtle(dt: float) -> void:
	var it: Animal = _it[0]
	it.visible = true
	var k := t / 26.0
	var up := smoothstep(5.0, 8.0, t) * (1.0 - smoothstep(18.0, 22.0, t))
	it.transform = Transform3D((Basis(Vector3.UP, _side * PI * 0.5) * Basis(Vector3.RIGHT, -0.16 * up) * Basis(Vector3.BACK, TAU * smoothstep(0.0, 2.2, _since))).scaled(Vector3.ONE * 1.2), Vector3(_side * lerpf(-4.2, 4.2, k), lerpf(-0.75, 0.06, up), 2.0))
	it.play("swim")
	it.step(dt, 0.3 * dt)
	_sight = it.position + Vector3(0, 0.3, 0) if up > 0.1 else Vector3.ZERO


# --- Water thrown up ------------------------------------------------------------------------------------------------------


func _throw(at: Vector3, many: int, strong: float, high := 0.0) -> void:
	for i in many if not _game.view.still else ceili(many * 0.3):
		if _drops.size() >= DROPS:
			_drops.pop_front()
		var a := randf() * TAU
		_drops.append([at + Vector3(cos(a), 0, sin(a)) * 0.35 * strong, Vector3(cos(a) * randf_range(0.3, 1.3), randf_range(1.6, 3.6), sin(a) * randf_range(0.3, 1.3)) * strong + Vector3(0, high, 0), randf_range(0.6, 1.5) * (1.0 if high == 0.0 else 1.8)])


func _fall(dt: float) -> void:
	for d: Array in _drops:
		d[1].y -= 9.0 * dt
		d[0] += d[1] * dt
	_drops = _drops.filter(func(d: Array) -> bool: return d[0].y > -0.1)
	_spray.multimesh.visible_instance_count = _drops.size()
	for i in _drops.size():
		_spray.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * _drops[i][2]), _drops[i][0]))
