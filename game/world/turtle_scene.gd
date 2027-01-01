class_name TurtleScene
extends StrandNight
## The same night, for the scene that takes the view (far_enough, data/views/beside_late.json). play/story/beside_4.gd puts it on the scene's own
## stage, so it goes with that, and says which shot is on. Lamps right along the sand that are turned down one after another, what comes up
## out of it, and the gulls on the water, which all turn to look at one of their own.

const Things := preload("res://look/models/story/things_beside_4.gd")
const SCENE := "far_enough"
const FURTHER := [[-6.3, 2.6], [-4.0, 3.3], [7.4, 2.9], [5.15, 3.05]]  ## Lamps of people too far off to tell who, and the player's own.
const CAST := ["agnes", "doris", "sid"]
const LOW := 0.22
const HATCHING := 1  ## The shot in which the sand moves,
const WATER := 3  ## the one with the gulls,
const OUT := 6  ## and the one in which they get to the sea.

var at := 0
var _clock := 0.0
var _heaps := MultiMeshInstance3D.new()  ## The sand over each of them, which lifts first.
var _others: Array[Animal] = []  ## Whoever is known, and isn't in the cast.
var _lamps := []  ## [as it was carried, turned down] for each.
var _shore: Shore
var _laid: Array[Node3D] = []  ## What the sea had left about. Nobody walks through it.
var _were: Array[Vector4] = []  ## What shone there before, and does again.


static func put_on(stage: Node3D, shore: Shore, sim: Sim) -> TurtleScene:
	var it := TurtleScene.new()
	stage.add_child(it)
	it._set_out(shore, sim)
	return it


func _set_out(s: Shore, sim: Sim) -> void:
	_shore = s
	_were = s.own_lamps.duplicate()
	_floor = s.floor_at
	var row := FURTHER.duplicate()
	for id: String in STANDS:
		var by: Vector3 = STANDS[id][0]
		if id not in CAST:
			row.append([by.x + 0.34 * signf(by.x - NEST.x), by.z - 0.22])
		if id in CAST or not comes(sim, id):
			continue
		var one := Regulars.make(s._look, NeighbourSpots.model(id))
		add_child(one)
		one.position = Vector3(by.x, s.floor_at(by.x, by.z), by.z)
		one.rotation.y = STANDS[id][1]
		one.play("rest")
		_others.append(one)
	row.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for at_: Array in row:
		_lamps.append([1.0, LOW].map(func(glow: float) -> Node3D:
			var m := MeshKit.new(6)
			Things.lamp(m, Vector3.ZERO, glow)
			var lamp: Node3D = s._look.put(m, self, Vector3(at_[0], s.floor_at(at_[0], at_[1]), at_[1]), false)
			lamp.scale = Vector3.ONE * 1.35
			return lamp))
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	for i in SMALL:
		_ways.append([pow(rng.randf(), 0.8) * 11.0, NEST + Vector3(rng.randf_range(-0.5, 0.5), 0, rng.randf_range(-0.4, 0.4)), rng.randf_range(-1.0, 1.0), rng.randf_range(0.42, 0.62)])
	_fill(_small, _hatchling(), SMALL, s._look)
	_fill(_gulls, _gull(), GULLS, s._look)
	var heap := MeshKit.new(3)
	heap.stuff = "sand"
	heap.ball(Vector3.ZERO, Vector3(0.11, 0.05, 0.10), StoryThings.SAND, 10, 5, 0.1)
	_fill(_heaps, heap, SMALL, s._look)
	_near = 1.0
	_laid = s.pickup_nodes.filter(func(n: Node3D) -> bool: return is_instance_valid(n) and n.visible)
	for n: Node3D in _laid:
		n.hide()
	_process(0.0)


## `is_still` shows all of it as it is at the end of the shot.
func shot(number: int, is_still := false) -> void:
	at = number
	_clock = 99.0 if is_still else 0.0
	stage = 1 if at >= WATER else 0 if at >= HATCHING else -1
	_t = {HATCHING: 2.5, 2: 6.0, WATER: 9.0, 4: 10.0, 5: 13.0, OUT: 12.0}.get(at, 0.0) + (6.0 if is_still else 0.0)
	_process(0.0)


## How low a lamp is by now, 0 for as it was carried here and 1 for turned down.
func _down(i: int) -> float:
	return 1.0 if at > 0 else smoothstep(0.0, 0.8, _clock - 1.0 - 0.55 * i)


func _process(dt: float) -> void:
	_clock += dt
	super(dt * (1.8 if at == HATCHING else 1.0))
	for i in SMALL:
		var w: Array = _ways[i]
		var up := smoothstep(-2.4, -0.2, _t - w[0]) * (1.0 - smoothstep(0.3, 2.6, _t - w[0])) if stage >= 0 else 0.0
		var by: Vector3 = w[1]
		var shakes := Vector3(0.008 * sin(_t * 17.0 + i), 0, 0.008 * cos(_t * 13.0 + i * 2.0)) * up
		_heaps.multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(1.0, maxf(up, 0.001), 1.0) * maxf(up, 0.3)), Vector3(by.x, _floor.call(by.x, by.z) - 0.012, by.z) + shakes))
	for one in _others:
		one.step(dt, 0.0)
	for i in _lamps.size():
		_lamps[i][0].visible = _down(i) < 0.5
		_lamps[i][1].visible = _down(i) >= 0.5
	if is_instance_valid(_shore):
		_shore.own_lamps = lights()
	for i in GULLS:
		var was: Transform3D = _gulls.multimesh.get_instance_transform(i)
		var turned := 1.0 if at > WATER else smoothstep(0.0, 1.2, _clock - 1.0 - 0.28 * ((i * 5) % GULLS))
		was.basis = was.basis.rotated(Vector3.UP, (1.0 - turned) * (1.9 if i % 2 == 0 else -2.3))
		_gulls.multimesh.set_instance_transform(i, was if at >= WATER else Transform3D(Basis().scaled(Vector3.ONE * 0.001), was.origin))


## What they shed on the sand, in the place's own space.
func lights() -> Array[Vector4]:
	var out: Array[Vector4] = []
	for i in _lamps.size():
		var by: Vector3 = _lamps[i][0].position
		out.append(Vector4(by.x, by.y + 0.35, by.z, lerpf(0.85, LOW, _down(i))))
	return out


func _exit_tree() -> void:
	if is_instance_valid(_shore):
		_shore.own_lamps = _were
	for n: Variant in _laid:
		if is_instance_valid(n):
			n.show()
