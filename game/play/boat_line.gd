class_name BoatLine
extends Node3D
## The rod, line, float and fish of a friend in the boat (play/boat_company.gd). It only shows what their phone has said they
## are doing: nothing here bites or is counted. Everything is in the space of the sea, like the boat.

const SIDE := 0.06  ## How far round the float lies from straight out, in radians. Somebody alone casts further aside.
const OUT := 2.2  ## And how many metres out.

var fish := {}  ## Who is in their hands: {id, cm}.
var _look: Look
var _rod: MeshInstance3D
var _string: MeshInstance3D
var _float: MeshInstance3D
var _animal: Animal
var _t := 0.0
var _stage := 0


func _init(look: Look) -> void:
	_look = look
	_rod = look.put_mesh(FishingModels.rod(false, false), self, Vector3.ZERO, false)
	_string = look.put_mesh(SeaCupModels.string(), self, Vector3.ZERO, false)
	_float = look.put_mesh(FishingModels.float_(), self, Vector3.ZERO, false)
	rest()


func rest() -> void:
	for node in [_rod, _string, _float]:
		node.visible = false
	drop()


func drop() -> void:
	fish = {}
	if is_instance_valid(_animal):
		_animal.queue_free()
	_animal = null


func catch_one(what: Dictionary) -> void:
	if what == fish:
		return
	drop()
	if what.is_empty():
		return
	fish = what
	_animal = Animal.make(_look, fish.id)
	_animal.scale = Vector3.ONE * maxf(float(fish.cm) * 0.01, 0.20) / FishKit.UNIT
	add_child(_animal)


func is_great() -> bool:
	return not fish.is_empty() and not Fishing.can_go_in(fish)


## Where they look: at the float, or at what they have caught.
func sight() -> Vector3:
	return _animal.position if is_instance_valid(_animal) else _float.position


## `stage` is one of the sailing boat's, `hand` where their front hand is, `over` where the float lies, `lap` where a fish is
## held, and `way` which way out is.
func draw(dt: float, stage: int, hand: Vector3, over: Vector3, lap: Vector3, way: float, clock: float, still: bool) -> void:
	if stage != _stage:
		_stage = stage
		_t = 0.0
	_t += dt
	var fishing := stage in [1, 2]
	for node in [_rod, _string, _float]:
		node.visible = fishing
	if fishing:
		var bob := 0.0 if still else 0.02 * sin(clock * 1.5 + 1.0)
		_rod.transform = Transform3D(Basis(Vector3.UP, way + SIDE) * Basis(Vector3.RIGHT, (-0.33 if stage == 2 else -0.8) + bob), hand)
		var tip := _rod.transform * FishingModels.TIP
		var k := 1.0 if stage == 2 or still else clampf((_t - 0.3) / 0.7, 0.0, 1.0)
		_float.position = tip.lerp(over + Vector3(0, bob, 0), k) + Vector3(0, 0.8 * sin(k * PI), 0)
		var low := _float.position + Vector3(0, 0.17, 0)
		var string := tip - low
		if string.length() > 0.01:
			_string.transform = Transform3D(Basis(Quaternion(Vector3.UP, string.normalized())) * Basis.from_scale(Vector3(0.45, string.length(), 0.45)), low)
	if is_instance_valid(_animal):
		var up := smoothstep(0.0, 0.9, _t) if stage == 3 and not still else 1.0
		_animal.play("held" if not is_great() else "go")
		_animal.position = over.lerp(lap, up)
		_animal.rotation = Vector3(0, way + PI * 0.5, 0.0 if still else 0.05 * sin(clock * 1.4))
		_animal.step(dt)
