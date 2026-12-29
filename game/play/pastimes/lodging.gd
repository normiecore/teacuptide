extends RoomPastime
## Inside the giant crab's old shell at Long Sand (core/moving.gd). At first there is only the hollow where it sat, and
## the roots of what the player planted on top. Then Fitch moves in, and after him Mr Dace (core/lodgers.gd), each with
## what they have. Whoever isn't out on the beach is in, and can be talked to. Nothing in here is to be done or finished.
## Kept with the home: what core/lodgers.gd keeps.

const UP := 420.0  ## It stands this far over the beach, where nothing else is.
const VIEW := {"yaw": 0.0, "pitch": 0.07, "distance": 8.6, "fov": 50.0, "lift": 0.0}
const NEAR := {"yaw": 0.0, "pitch": 0.05, "distance": 4.6, "fov": 46.0, "lift": 0.0}  ## While somebody talks.
const Boathouse := preload("res://play/pastimes/boathouse.gd")
const EVENING := [Color("1b2349"), Color("6a5a86"), Color("e2906a")]
const DAY := [Color("5fa9cf"), Color("a9d6df"), Color("f3ecd2")]

var _walls := ShaderMaterial.new()
var _people := {}
var _day := 1.0
var _t := 0.0
var _pressed := Vector2.INF
var _with := ""  ## Whoever is talking.


func build() -> void:
	seen_as = "lodging"
	words_for = 6.0


## Whoever sits in here, for play/islanders.gd, or null.
func somebody(who: String) -> Node3D:
	return _people.get(who) if on and is_instance_valid(_people.get(who)) else null


# --- Making it --------------------------------------------------------------------------------------------------------


func _make() -> void:
	_root = Node3D.new()
	_root.name = "lodging"
	game.add_child(_root)
	var look: Look = game.look
	var mouth := LodgingModels.MOUTH
	_walls.shader = load("res://look/shaders/old_house.gdshader")
	_walls.set_shader_parameter("door", Vector4(mouth.x, mouth.y, mouth.z, LodgingModels.R))
	_walls.set_shader_parameter("open", 1.0)
	_walls.set_shader_parameter("evening", Vector3(1.55, 1.42, 1.20) if _day > 0.5 else Vector3(0.52, 0.50, 0.72))
	var lives: Array = Lodgers.all(game.sim)
	_walls.set_shader_parameter("lamp", Vector4(LodgingModels.LAMP.x, LodgingModels.LAMP.y - 0.35, LodgingModels.LAMP.z + 0.1, 1.5 if "mapmaker" in lives else 0.0))
	bare_mesh(LodgingModels.room(), _walls, _root)
	var m := MeshKit.new(231)
	LodgingModels.things(m)
	if "mapmaker" in lives:
		LodgingModels.of_mapmaker(m)
	if "holiday" in lives:
		LodgingModels.of_holiday(m)
	look.put(m, _root, Vector3.ZERO, false)
	var o := MeshKit.new(232)
	LodgingModels.outside(o)
	var sunny := StandardMaterial3D.new()  # The sun is out there, and the lamps of the room are not.
	sunny.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sunny.vertex_color_use_as_albedo = true
	sunny.vertex_color_is_srgb = true
	sunny.cull_mode = BaseMaterial3D.CULL_DISABLED
	sunny.disable_fog = true
	sunny.albedo_color = Color.WHITE if _day > 0.5 else Color("5b6592")
	bare_mesh(o.mesh(), sunny, _root)
	var sky := QuadMesh.new()
	sky.size = Vector2(34.0, 15.0)
	bare_mesh(sky, OldHouseModels.sky(DAY if _day > 0.5 else EVENING), _root).position = Vector3(1.0, 5.2, -19.0)
	if "mapmaker" in lives:
		var halo := QuadMesh.new()
		halo.size = Vector2.ONE * 1.7
		bare_mesh(halo, Boathouse._glow(), _root).position = LodgingModels.LAMP + Vector3(0, -0.36, 0.05)
	for who: String in Lodgers.at_home(game.sim):
		var p := FolkModels.today(FolkModels.make(look, who), who, game.sim)
		_root.add_child(p)
		p.position = LodgingModels.STANDS[who][0]
		p.rotation.y = LodgingModels.STANDS[who][1]
		if who == "holiday":
			p.action = "sit"
			p.keeps[0].at = {}  # The chair is put up, under him.
		_people[who] = p


# --- In and out ---------------------------------------------------------------------------------------------------------


func began() -> void:
	words = game.words.lodging.duplicate()
	var in_: Array = Lodgers.all(game.sim)
	for which: String in ["first", "again", "after"]:
		var said: Dictionary = words[which]
		words[which] = game.nipper._fill(said.empty if in_.is_empty() else said.one if in_.size() == 1 else said.both, {})
	_day = 0.0 if game.light_now() in ["dusk", "night"] else 1.0
	_t = 0.0
	_with = ""
	_pressed = Vector2.INF
	_make()
	_root.global_transform = game.shore.global_transform.translated(Vector3(0, UP, 0))
	game.look.show_outside(false)
	game.weather.visible = false
	game.view.environment.background_color = Color("050403")
	game.person.reparent(_root, false)
	game.person.visible = true
	game.walker.enter(LodgingModels.ENTRY, LodgingModels.at, LodgingModels.can_walk)
	game.person.rotation.y = 0.0
	_busy = false
	look_from = VIEW.duplicate()
	look_from.at = func() -> Vector3: return _root.global_transform * Vector3(0.05, 1.95, -1.0)
	game.view.cut()


func _came_in(_first: bool) -> void:
	game.walker.go([Vector2i(0, 0)] as Array[Vector2i], false)
	for who: String in _people:
		_people[who].look_at_point(game.person.face(), 5.0)
		_people[who].play("wave")


func _step_out(_shore: Shore) -> void:
	game.new_shell.out_of_the_mouth()


func _forget() -> void:
	_people.clear()
	_with = ""


## They have been in before, and what is said then depends on who lives here.
func _told() -> int:
	return 3 if Lodgers.all(game.sim).size() == 2 else 0


func hour() -> float:
	return 0.5


func lamps() -> Array[Vector4]:
	var out: Array[Vector4] = []
	if is_instance_valid(_root):
		var to := _root.global_transform
		var lit: bool = "mapmaker" in Lodgers.all(game.sim)
		for l: Array in [[Vector3(0.95, 1.7, -2.2), 1.5 if _day > 0.5 else 0.6], [LodgingModels.LAMP + Vector3(0.15, -0.3, 0.6), 1.2 if lit else 0.9 * _day], [Vector3(0.2, 2.8, 2.8), 1.5], [Vector3(0.9, 1.8, -5.6), 1.2 if _day > 0.5 else 0.4]]:
			var at: Vector3 = to * (l[0] as Vector3)
			out.append(Vector4(at.x, at.y, at.z, l[1]))
	return out


func step(dt: float) -> void:
	if not on or not is_instance_valid(_root):
		return
	_t += dt
	for who: String in _people:
		_people[who].step(dt, false)
	if _with != "" and not game.hud.is_open():
		_with = ""
		look_from.merge(VIEW, true)
		look_from.at = func() -> Vector3: return _root.global_transform * Vector3(0.05, 1.95, -1.0)


# --- Touches ----------------------------------------------------------------------------------------------------------


func touched(event: InputEvent) -> void:
	if event is InputEventScreenDrag:
		return
	if event.pressed:
		_pressed = event.position
		return
	var was := _pressed
	_pressed = Vector2.INF
	if not event.canceled and was.is_finite() and was.distance_to(event.position) < 24.0 and not _busy:
		_tap_at(event.position)


func _tap_at(at: Vector2) -> void:
	for who: String in _people:
		if gap_in(_root, _people[who].position + Vector3(0, 0.8, 0), at) < game.REACH * 1.2:
			_go_and_talk(who)
			return
	if gap_in(_root, game.person.position + Vector3(0, 0.7, 0), at) < 26.0:
		game.sound.play("tap")
		game.person.play("wave")
		return
	var lives: Array = Lodgers.all(game.sim)
	var near := [["hollow", LodgingModels.HOLLOW], ["roots", LodgingModels.ROOTS]]
	if "mapmaker" in lives:
		near.append(["map", LodgingModels.TABLE + Vector3(0, 0.75, 0)])
	if "holiday" in lives:
		near.append(["kettle", LodgingModels.KETTLE + Vector3(0, 0.35, 0)])
	for one: Array in near:
		if gap_in(_root, one[1], at) < game.REACH:
			sound("knock", 0.35, 1.2)
			say(game.nipper._fill(words[one[0]], {}), 5.5)
			return
	if gap_in(_root, LodgingModels.MOUTH, at) < 80.0:
		game.walker.go([LodgingModels.ENTRY] as Array[Vector2i], false, back)
		return
	var inv := _root.global_transform.affine_inverse()
	var from: Vector3 = inv * game.view.project_ray_origin(at)
	var ray: Vector3 = inv.basis * game.view.project_ray_normal(at)
	if ray.y > -0.005:
		return
	var hit := from + ray * (-from.y / ray.y)
	var best := Vector2i(99, 0)
	var least := 1.4
	for x in range(-3, 4):
		for y in range(-2, 3):
			var t := Vector2i(x, y)
			if LodgingModels.can_walk(t) and hit.distance_to(LodgingModels.at(t)) < least:
				least = hit.distance_to(LodgingModels.at(t))
				best = t
	if best.x < 99:
		game.sound.play("step")
		game.walker.go([best] as Array[Vector2i], false)


func _go_and_talk(who: String) -> void:
	game.sound.play("step")
	var run := _run
	game.walker.go([LodgingModels.BESIDE[who]] as Array[Vector2i], false, func() -> void:
		if run != _run or not on or somebody(who) == null:
			return
		var p := somebody(who)
		var way: Vector3 = p.position - game.person.position
		game.person.rotation.y = atan2(way.x, way.z)
		_with = who
		look_from.merge(NEAR, true)
		look_from.at = func() -> Vector3: return _root.global_transform * ((p.position + game.person.position) * 0.5 + Vector3(0, 1.25, 0)) if is_instance_valid(p) and is_instance_valid(_root) else game.view.middle()
		p.look_at_point(game.person.face(), 12.0)
		game.islanders.talk(who, "shell"))
