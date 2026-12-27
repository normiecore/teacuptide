extends Pastime
## Fishing the open sea, from beside the cup, while the crab walks. It takes the strong rod, which stands on the cup's foot
## for as long. The float comes along on the water next to the crab. Whoever pulls is drawn in to the crab's side and keeps
## up with it there, jumping now and then, for as long as anybody likes to look. Those who would go in a bucket can come
## home, down the barnacle; the great ones only swim along a while. Who it is, is in core/fishing.gd, in the place "sea".
## When the crab gets to a shore it is over after whoever is on the line, and nobody is lost by it.

const FOOT := Vector3(-3.60, 10.0, 2.2)  ## Where the rod is held on the garden's edge.
const FLOATS := Vector2(-11.4, 0.0)  ## Where the float goes along: how far out, and how far ahead.
const BESIDE := Vector2(-13.6, -0.6)  ## And who has been caught.
const FLIES := 1.3  ## Seconds the float is in the air,
const COMES := 1.0  ## until somebody caught is out of the water for the first time,
const RISES := 1.3  ## and on the way up to the barnacle.
const HANDS_OFF := 45.0
const LEAPS := {"flying_fish": [0.75, 2.6, 3.4], "sailfish": [2.0, 1.5, 6.0]}  ## How high in metres, for how many seconds, and how often.
const LEAP := [1.1, 1.0, 5.0]

enum { READY, CASTING, OUT, WITH_US, RISING }

var stage := READY
var held := {}  ## Who swims beside them: {id, cm, place, light}.
var _who := {}  ## Who is at the other end: {id, cm}.
var _t := 0.0
var _clock := 0.0
var _root: Node3D  ## In the space of the home.
var _rod: MeshInstance3D
var _line: MeshInstance3D
var _float: MeshInstance3D
var _rings: MeshInstance3D
var _fish: Animal
var _bite := Bite.new(_nudged)
var _hooked := false
var _again := 0.0
var _splash := 9.0
var _idle := 0.0
var _bend := 0.0
var _look := Vector3.ZERO  ## What the view looks at, in the home,
var _wants := Vector3.INF  ## and what it is on its way to. INF for whoever has been caught.
var _from := Vector3.ZERO
var _was_up := false
var _shown_up := false
var _pressed := Vector2.ZERO
var _slid := 0.0


## Whether it can be begun now.
func is_open() -> bool:
	return Fishing.has(game.sim, "strong") and Guide.cup_is_out(game.sim) and game.shore == null and game.mode in [game.Mode.HOME, game.Mode.PASTIME] and game.crab_is_moving() and not game.together.in_company()


func _make() -> void:
	_root = Node3D.new()
	_root.name = "open_sea"
	game.home.add_child(_root)
	_rod = game.look.put_mesh(FishingModels.rod(true, true), _root)
	_line = game.look.put_mesh(SeaCupModels.string(), _root, Vector3.ZERO, false)
	_float = game.look.put_mesh(FishingModels.float_(), _root)
	_rings = MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * 3.2
	_rings.mesh = plane
	var paint := ShaderMaterial.new()
	paint.shader = load("res://look/shaders/cup_rings.gdshader")
	_rings.material_override = paint
	_rings.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(_rings)


func began() -> void:
	if not is_instance_valid(_root):
		_make()
	_root.visible = true
	_idle = 0.0
	_look = game.home.to_local(game.view._focus)
	game.pastimes.named("cup")._sit()
	_cast()


func ended() -> void:
	if not held.is_empty():  # Whoever is on the line has been caught, seen out of the water or not.
		if not _shown_up:
			Fishing.caught(game.sim, held, game.clock.now())
		if Fishing.can_go_in(held):
			_let_in()
	_drop_fish()
	_bite.stop()
	stage = READY
	look_from = {}
	if is_instance_valid(_root):
		_root.queue_free()
		_root = null
	if not Fishing.is_along(game.sim):
		game.pastimes.named("cup").on_foot()
	if game.walker.is_walking() or game.walker.is_seated():
		game.walker.stop()


func _drop_fish() -> void:
	held = {}
	if is_instance_valid(_fish):
		_fish.queue_free()
	_fish = null


# --- One cast after another -------------------------------------------------------------------------------------------


func _go_to(which: int) -> void:
	stage = which
	_t = 0.0


func _cast() -> void:
	_drop_fish()
	_who = Fishing.plan(game.sim, Fishing.SEA, 0, game.light_now(), game.clock.now(), int(Fishing.of(game.sim).n))
	_hooked = false
	_splash = 9.0
	_bite.stop()
	_go_to(CASTING)
	_look_out()
	game.sound.effect("rope", 0.9, 0.5)
	if not Fishing.of(game.sim).told.has("sea_cast"):
		Fishing.of(game.sim).told.sea_cast = true
		say((game.words.fishing.sea_first as String).format({"crab": game.crab_name()}), 6.0)


func _nudged(how_hard: float) -> void:
	_splash = 0.0 if how_hard == 1.0 else 0.55
	if how_hard == 1.0:
		_hooked = true
	if _idle > HANDS_OFF:
		return
	game.buzz(0.3 + 0.7 * how_hard)
	if how_hard == 1.0:
		_again = 0.16
		sound("plop", 0.7, 0.7)
		game.sound.effect("rope", 0.8, 0.5)
	else:
		sound("plop", 0.2, 1.4)


func _pull() -> void:
	_idle = 0.0
	if stage != OUT:
		return
	game.sound.effect("rope", 1.12, 0.45)
	if not _hooked or _who.is_empty():
		_bite.stop()
		_go_to(READY)
		return
	if _bite.in_time():
		_who = Fishing.quicker(game.sim, _who, Fishing.SEA, 0, game.light_now(), game.clock.now(), int(Fishing.of(game.sim).n))
		game.buzz(0.6)
	held = {"id": _who.id, "cm": _who.cm, "place": Fishing.SEA, "light": game.light_now()}
	_bite.stop()
	_splash = 0.0
	_was_up = false
	_shown_up = false
	_fish = Animal.make(game.look, held.id)
	_fish.play("run")
	_fish.scale = Vector3.ONE * maxf(float(held.cm) * 0.01, 0.34) / FishKit.UNIT  # The small ones a little larger, or nobody would see them down there.
	_root.add_child(_fish)
	_go_to(WITH_US)
	_look_at_catch()


## The first jump. That is what counts for the book.
func _show() -> void:
	_shown_up = true
	var got := Fishing.caught(game.sim, held, game.clock.now())
	var words: Dictionary = game.words.fishing
	var met_now: bool = int(Wildlife.of(game.sim).lines.get(held.id, -1)) < 0
	var said := Wildlife.line(game.sim, held.id)
	if got.first:
		game.sound.play("arrive")
	elif got.largest and not met_now:
		said = words.largest
	var long := words.long.format({"name": Wildlife.all()[held.id].name, "cm": int(held.cm)}) as String
	say("%s %s" % [said, words.cm.format({"cm": int(held.cm)})] if met_now else "%s %s" % [long, said], 7.0)


func _bring() -> void:
	if stage != WITH_US or not _shown_up:
		return
	_from = _fish.position
	sound("splash" if game.sound.has("splash") else "plop", 0.7, 0.9)
	say(game.words.fishing.sea_in, 4.0)
	_let_in()  # At once, or somebody who puts the phone away now would lose it.
	_go_to(RISING)
	_look_out()


func _let_in() -> void:
	game.pastimes.named("sea_room").let_in(held.id, held.place, held.light)
	held = {}


func _free() -> void:
	if stage != WITH_US or not _shown_up:
		return
	sound("plop", 0.8, 0.8)
	_drop_fish()
	_splash = 0.0
	_after()


func _after() -> void:
	_go_to(READY)
	_look_out()


func next_step() -> Dictionary:
	match stage:
		READY:
			return step_of("cast", _cast)
		OUT:
			if _bite.in_time():
				return step_of("pull", _pull, {"calls": true})
			return step_of("in", _pull) if _hooked else step_of("reel", _pull)
		WITH_US:
			if _shown_up:
				return {"say": game.words.fishing.sea_bring, "do": _bring} if Fishing.can_go_in(held) else step_of("free", _free)
	return {}


func also() -> Dictionary:
	if stage == WITH_US and _shown_up and Fishing.can_go_in(held):
		return step_of("free", _free)
	if stage == READY or stage == OUT and not _hooked:  # So that it can be got ready for the shore on the way there.
		return {"say": game.words.fishing.along, "do": _take_along}
	return {}


func _take_along() -> void:
	leave()
	game.pastimes.named("cup")._take_along()


func touched(event: InputEvent) -> void:
	_idle = 0.0
	if event is InputEventScreenDrag:
		_slid = maxf(_slid, event.position.distance_to(_pressed))
	elif event.pressed:
		_pressed = event.position
		_slid = 0.0
	elif not event.canceled and _slid <= game.TAP_SLIP and stage == OUT:
		_pull()


# --- Where the view is ------------------------------------------------------------------------------------------------


## From out over the sea, a little behind: the garden's edge, the rod and all of the line down to the water.
func _look_out() -> void:
	_wants = Vector3(-8.8, 3.3, 1.0)
	look_from = {"at": _look_point, "yaw": -2.45, "pitch": 0.30, "distance": 16.0, "fov": 54.0, "lift": 0.0}


## Down beside the crab, just over the water.
func _look_at_catch() -> void:
	_wants = Vector3.INF
	look_from = {"at": _look_point, "yaw": -2.15, "pitch": 0.17, "distance": clampf(2.6 + float(held.cm) * 0.022, 3.0, 8.0), "fov": 50.0, "lift": 0.0}


## It moves with the home, or the crab would walk out of the picture.
func _look_point() -> Vector3:
	var at: Vector3 = game.home.to_global(_look)
	game.view._focus = at
	return at


## A point that goes along with the crab, this high over the sea, in the world.
func _on_sea(at: Vector2, up: float) -> Vector3:
	var p: Vector3 = game.home.to_global(Vector3(at.x, 0, at.y))
	p.y = up
	return p


# --- Every frame ------------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	if not on:
		_tell_of_it()
		return
	if not is_instance_valid(_root):
		return
	_clock += dt
	_t += dt
	_idle += dt
	_splash += dt
	if not game.crab_is_moving() and (stage == READY or stage == OUT and not _hooked):
		say_after()
		return
	match stage:
		CASTING: _fly()
		OUT: _wait(dt)
		WITH_US: _swim_along(dt)
		RISING: _rise(dt)
	if on:
		_look = _look.lerp(_wants if _wants.is_finite() else _into(_on_sea(BESIDE, 0.45 + 0.002 * float(held.get("cm", 60.0)))), 1.0 - exp(-dt * 3.0))
		_draw(dt)


func say_after() -> void:
	leave.call_deferred()
	game.hud.say.call_deferred(game.words.fishing.sea_over, 5.0)


## Said by Nipper the first time the crab sets off with that rod about.
func _tell_of_it() -> void:
	if not Fishing.has(game.sim, "strong") or Fishing.of(game.sim).told.has("sea") or not is_open():
		return
	Fishing.of(game.sim).told.sea = true
	game.sim.dirty = true
	game.nipper.later(game.words.fishing.sea_open)


func _into(p: Vector3) -> Vector3:
	return game.home.to_local(p)


func _tip() -> Vector3:
	return _rod.transform * FishingModels.FAR_TIP


func _fly() -> void:
	var k := clampf((_t - 0.35) / (FLIES - 0.35), 0.0, 1.0) if not game.view.still else 1.0
	_float.position = _tip().lerp(_into(_on_sea(FLOATS, 0.0)), k * k) + Vector3(0, 1.0 * sin(k * PI) - 0.35 * (1.0 - k), 0)
	if k >= 1.0:
		_splash = 0.0
		sound("plop", 0.6, 1.1)
		_bite.begin(2.2)
		_go_to(OUT)


func _wait(dt: float) -> void:
	if not _who.is_empty() and not (_hooked and _bite.stage in [Bite.LEAVING, Bite.AWAY]):
		_bite.step(dt)
	elif _hooked:  # On the line, and patient about it.
		_bite._since += dt
		_bite.near = 1.0
		_bite.dip = lerpf(_bite.dip, 0.45 + 0.20 * sin(_clock * 2.6), 1.0 - exp(-dt * 6.0))
		_bite.round += dt * 0.8
	if _again > 0.0:
		_again -= dt
		if _again <= 0.0 and _idle < HANDS_OFF:
			game.buzz(0.8)
	var bob := 0.0 if game.view.still else 0.03 * sin(_clock * 1.7)
	_float.position = _into(_on_sea(FLOATS, bob - 0.16 * _bite.dip))


## Just under the water, and out of it in long jumps the way the crab goes. The first comes at once.
func _swim_along(dt: float) -> void:
	var how: Array = LEAPS.get(held.id, LEAP)
	var since := fmod(maxf(0.0, _t - COMES), how[2])
	var k: float = since / how[1] if _t > COMES else 2.0
	var long := float(held.cm) * 0.01
	var up := -0.05 - 0.10 * long
	var lean := 0.0
	var ahead := 0.35 * sin(_clock * 0.6)
	if game.view.still:
		up = 0.05 * long
	elif k < 1.0:
		var high: float = how[0]
		var arc := 4.0 * k * (1.0 - k) if held.id != "flying_fish" else smoothstep(0.0, 0.25, k) * smoothstep(1.0, 0.75, k)  # That one glides.
		up += (high - up) * arc
		lean = (0.9 if held.id != "flying_fish" else 0.35) * (0.5 - k) * 2.0
		ahead += lerpf(-0.6, 0.6, k)
	var is_up := k < 1.0
	if is_up != _was_up:
		_was_up = is_up
		_splash = 0.0
		if _idle < HANDS_OFF:
			sound("splash" if game.sound.has("splash") else "plop", clampf(0.25 + long * 0.25, 0.3, 0.8), 1.2 - 0.12 * long)
	if not _shown_up and _t > COMES + float(how[1]) * 0.45:
		_show()
	var at := _on_sea(BESIDE + Vector2(0, ahead), up)
	_fish.position = _into(at)
	_fish.rotation = Vector3(-lean, 0, 0)
	_fish.play("go" if is_up else "run")
	_fish.pace = 1.0
	_fish.step(dt)
	_float.position = _fish.position + Vector3(0, 0.05, 0.30 * long)


## Up the crab's side on the line, over the edge of the barnacle, and in.
func _rise(dt: float) -> void:
	var k := clampf(_t / RISES, 0.0, 1.0) if not game.view.still else 1.0
	var mouth: Vector3 = game.pastimes.named("sea_room").mouth()
	var over := mouth + Vector3(-0.5, 1.2, 0)
	_fish.position = _from.lerp(over, smoothstep(0.0, 0.8, k)).lerp(mouth, smoothstep(0.8, 1.0, k))
	_fish.rotation = Vector3(lerpf(-1.3, 1.3, smoothstep(0.7, 0.95, k)), 0, 0)
	_fish.scale = Vector3.ONE * minf(_fish.scale.x, lerpf(_fish.scale.x, 0.30 / FishKit.UNIT, smoothstep(0.7, 1.0, k)))
	_fish.step(dt)
	_float.position = _fish.position
	if k >= 1.0:
		sound("plop", 0.6, 1.1)
		_drop_fish()
		_after()


func _draw(dt: float) -> void:
	var pulls := 0.10
	match stage:
		OUT: pulls = 0.05 + 0.30 * _bite.dip
		WITH_US: pulls = 0.30 + 0.05 * sin(_clock * 2.0)
		RISING: pulls = 0.35
		CASTING: pulls = -0.45 if _t < 0.35 else 0.15
	_bend = lerpf(_bend, pulls, 1.0 - exp(-dt * 8.0))
	_rod.transform = Transform3D(Basis(Vector3.UP, -PI * 0.5) * Basis(Vector3.RIGHT, -0.45 + _bend), FOOT)
	if stage == READY:
		_float.position = _tip() - Vector3(0, 0.7, 0)
	var top := _tip()
	var line := top - _float.position - Vector3(0, 0.17, 0)
	_line.transform = Transform3D(Basis(Quaternion(Vector3.UP, line.normalized())) * Basis.from_scale(Vector3(0.6, line.length(), 0.6)), _float.position + Vector3(0, 0.17, 0))
	_float.visible = stage in [READY, CASTING, OUT]
	var afloat := float(stage == OUT)
	_rings.visible = stage == OUT or _splash < 1.3
	if _rings.visible:
		var at := _on_sea(FLOATS, 0.035)
		if stage == WITH_US:
			at = game.home.to_global(_fish.position)
			at.y = 0.035
		_rings.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * (1.6 if stage == OUT else clampf(float(held.get("cm", 60.0)) * 0.006, 0.25, 1.4))), at)
		var paint: ShaderMaterial = _rings.material_override
		paint.set_shader_parameter("now", _clock if not game.view.still else 0.0)
		paint.set_shader_parameter("splash", _splash)
		paint.set_shader_parameter("amount", maxf(afloat, clampf(1.3 - _splash, 0.0, 1.0)))
		paint.set_shader_parameter("afloat", afloat)
		var r := lerpf(1.45, 0.42, smoothstep(0.0, 1.0, _bite.near))
		paint.set_shader_parameter("visitor", Vector4(cos(_bite.round) * r, sin(_bite.round) * r, _bite.round, smoothstep(0.05, 0.45, _bite.near) * afloat))
	if game.walker.is_seated():
		game.person.look_at_point(game.home.to_global(_float.position if stage != WITH_US else _fish.position), 0.5)
