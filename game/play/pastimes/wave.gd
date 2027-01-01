extends Pastime
## At the lighthouse of an evening, with a lit window far out on the sea and a lamp that goes from side to side. The player's thumb does
## the same, and their light goes out and on again. Or the button does it once. Nothing in it is missed: whoever waits out there goes on.
## When it can be done is in core/gladys_near.gd.

const TIMES := 4  ## How often the light goes out and on before they have surely seen it.
const WIDE := 70.0  ## Points a thumb goes to one side.
const FAR := 78.0  ## Metres off.
const LOOKS := 5.0  ## Seconds it is looked at afterwards.

var _light := {}
var _gladys: Gladys
var _turns := 0
var _from := 0.0
var _side := 0
var _after := -1.0


func words() -> Dictionary:
	return StoryJobs.words().beside_6


func use(thing: Dictionary) -> bool:
	if thing.get("id") != GladysNear.LIGHT or not GladysNear.asks_for_a_wave(game.sim, game.light_now()):
		return false
	go_to()
	return true


## The window on the horizon can be touched too, on any such evening.
func tap_home(at: Vector2, _origin: Vector3, _ray: Vector3) -> bool:
	var far: Node3D = game.story_play.parts.beside_6.far if Story.on else null
	if not is_instance_valid(far) or not far.visible or game.screen_gap(far.global_position, at) > game.REACH or is_hidden(far.global_position):
		return false
	go_to()
	return true


func go_to() -> void:
	_light = GladysNear.lit(game.sim)
	if _light.is_empty():
		return
	game.sound.play("step")
	var tile := Vector2i(int(_light.tile[0]), int(_light.tile[1]))
	game.walker.go([tile] as Array[Vector2i], true, func() -> void:
		if game.mode == game.Mode.HOME and not game.hud.is_open() and GladysNear.is_seen(game.sim, game.light_now()):
			start())


func began() -> void:
	_light = GladysNear.lit(game.sim)
	if _light.is_empty() or not game.home.things.has(int(_light.uid)):
		leave.call_deferred()
		return
	_turns = 0
	_side = 0
	_after = -1.0
	_gladys = Gladys.new()
	game.add_child(_gladys)
	_gladys.build(game.look)
	_gladys.lie(game.crab, FAR)
	var top: Vector3 = game.home.things[int(_light.uid)].global_position + Vector3(0, 2.2, 0)
	var way := Gladys.way(game.crab)
	look_from = {"at": top + Vector3(sin(way), 0, cos(way)) * 7.0, "yaw": wrapf(way + PI - game.crab.yaw(), -PI, PI), "pitch": 0.17, "distance": 18.0, "fov": 46.0, "lift": 0.0}


func ended() -> void:
	look_from = {}
	if is_instance_valid(_gladys):
		_gladys.queue_free()
	_gladys = null
	if not _light.is_empty() and not game.sim.is_on(_light):  # It is left lit, however one goes.
		game.sim.switch(_light)
		game.home.refresh()
	_light = {}


func step(dt: float) -> void:
	if not on or not is_instance_valid(_gladys):
		return
	_gladys.lie(game.crab, FAR)
	_gladys.step(dt, game.view.still)
	if _after >= 0.0:
		_after -= dt
		if _after < 0.0:
			leave.call_deferred()


func touched(event: InputEvent) -> void:
	if event is InputEventScreenDrag:
		var off: float = event.position.x - _from
		if absf(off) > WIDE and (_side == 0 or signf(off) != _side):
			_side = int(signf(off))
			_from = event.position.x
			_flash()
		elif _side != 0 and signf(off) == _side:
			_from = event.position.x  # It counts from where the thumb turned round.
	elif event.pressed:
		_from = event.position.x
		_side = 0


func _flash() -> void:
	if _after >= 0.0 or _light.is_empty():
		return
	var lit: bool = game.sim.switch(_light)
	game.home.refresh()
	game.sound.effect("lamp_on" if lit else "lamp_off", 1.0, 0.8)
	game.buzz(0.15)
	_turns += 1
	if _turns == 1:
		_gladys.still = 99.0
	if _turns >= TIMES and lit:
		_gladys.still = 1.2
		_gladys.fast = 2.0
		_after = LOOKS
		if not game.sim.seen(GladysNear.WAVED):
			game.sim.mark_seen(GladysNear.WAVED)
			game.nipper.later(words().waved)
			game.save()


func next_step() -> Dictionary:
	return {"say": words().waves, "do": _flash} if _after < 0.0 else {}


func trail() -> Dictionary:
	return {"id": "wave_light", "path": across([[0.25, 0.62], [0.75, 0.62]]), "any": true} if _turns == 0 else {}
