class_name SceneGiant
extends Node3D
## The giant crab in a scene that takes the view, with a figure of its own: as it was in the past, or between two shells. Its feet
## stand where it is put, 4 m under its middle when it is full size. "wears" in the cast is one of SHELLS.

const SHELLS := ["first", "two", "bare", "house", "washing"]
const FEET := 4.0  ## Metres under the middle of it.

var crab := CrabModel.new()
var mood := ""
var gaze := Vector3.INF
var _under := Node3D.new()
var _does := "rest"
var _for := 0.0
var _walked := 0.0
var _side := 1


func _init(look: Look, how: Dictionary) -> void:
	add_child(_under)
	_under.position.y = FEET
	_under.add_child(crab)
	crab.build(look)
	_side = int(how.get("claw", 1))
	var wears: String = how.get("wears", "first")
	if wears == "two":
		crab.grow(3.0)
	if wears in ["bare", "house"]:
		crab._shell.visible = false
	if wears not in ["first", "two"]:
		var m := MeshKit.new(641)
		var soft := MeshKit.new(642)
		Callable(SceneGiant, "_" + wears).call(m, soft)
		look.put(m, crab._body)
		if wears == "house":
			look.put(soft, crab._body, Vector3.ZERO, false)
	crab.jump_to(Vector3.ZERO, 0.0)


func play(what: String) -> void:
	if what != _does:
		_for = 0.0
	_does = what


func step(dt: float, gone: float) -> void:
	_for += dt
	_walked += gone
	crab.tuck_for = 0.0
	crab.sit = float(_does in ["sit", "sleep"])
	crab.asleep = float(_does == "sleep")
	crab.rise = float(_does == "stand")
	crab.settling = 0.9
	crab.heel = 0.07 * sin(_for * 5.0) * smoothstep(0.0, 0.4, _for) if _does == "wriggle" else 0.0
	crab.tap_side = _side
	crab.tap_claw = smoothstep(0.0, 1.3, _for) if _does == "wave" else 0.0
	crab.waving = smoothstep(1.0, 1.6, _for) if _does == "wave" else 0.0
	crab.happy = 0.4 if mood == "glad" else 0.0
	crab.feeling = SceneView.CRAB_FEELS.get(mood, "content")
	crab.stare = 1.0 if gaze != Vector3.INF else 0.0
	if gaze != Vector3.INF:
		crab.look_at_point(Vector3(0, 0, _walked) + _under.to_local(gaze) - _under.to_local(_under.global_position), 0.3)
	_under.position.z = -_walked
	crab.step(dt, Vector3(0, 0, _walked), 0.0)


## Soft and pale behind, curled to one side, and a great deal smaller than anybody thought.
static func _bare(m: MeshKit, _soft: MeshKit) -> void:
	m.stuff = "skin"
	var path := []
	var wide := []
	for i in 15:
		var k := i / 14.0
		var a := k * 3.6
		path.append(Vector3(0.1 + 1.5 * (1.0 - cos(a)) * k, 2.55 - 0.5 * sin(k * PI) + 0.5 * k, 3.0 - 3.6 * sin(a * 0.62) * (1.0 - 0.15 * k)))
		wide.append(1.75 * pow(1.0 - k, 0.62) * (1.0 + 0.045 * (i % 2)) + 0.28)
	m.tube(path, wide, func(u: float, v: float, _p: Vector3) -> Color:
		return Color("f3cdb8").lerp(Color("f9e6d6"), 0.5 + 0.5 * sin(u * TAU)).lerp(Color("e79c8c"), 0.30 * (0.5 + 0.5 * sin(v * 60.0))), 20, 70)
	m.ball(Vector3(0, 2.5, 3.1), Vector3(1.9, 1.65, 1.0), Color("efb9a4"), 20, 12)
	m.stuff = ""


## A shell like a house: the one that lies in the hill today, when it was new, with a door in its side and a window.
static func _house(m: MeshKit, soft: MeshKit) -> void:
	var turn := Basis(Vector3.UP, -atan2(OldShell.MOUTH.x, OldShell.MOUTH.z))
	var on := Transform3D(turn.scaled(Vector3.ONE * 1.02), Vector3(0, 0.1, -0.6))
	m.xf = on
	soft.xf = on
	OldShell.draw(m, soft, Vector3.ZERO, "clear")
	m.xf = Transform3D(Basis(Vector3.UP, 1.05).scaled(Vector3.ONE * 1.15), Vector3(0, 0.1, -0.6) + Vector3(sin(1.05), 0, cos(1.05)) * 3.95)
	m.keep_shape = false
	BurrowModels.ring(m, Vector3(0, 1.08, 0), Vector3.RIGHT, Vector2.ONE * 1.0, 0.12)
	m.xf = m.xf * Transform3D(Basis.IDENTITY, Vector3(-OldHouseModels.R, 1.08, 0.02))
	OldHouseModels.door(m)
	m.xf = Transform3D.IDENTITY


## With a line across the top of it, and nobody at home.
static func _washing(m: MeshKit, _soft: MeshKit) -> void:
	var a := Vector3(-3.0, 7.0, 0.6)
	var b := Vector3(3.0, 7.0, 0.2)
	m.keep_shape = true
	for p: Vector3 in [a, b]:
		CoveModels.pole(m, p - Vector3(0, 3.0, 0), 3.05, CoveModels.BRICK)
	CoveModels.rope(m, a, b, 0.35)
	for i in 5:
		CoveModels.hang(m, a, b, 0.35, 0.14 + i * 0.18, ["sheet", 0.85, [1.25, 1.0, 1.35, 0.9, 1.2][i], [CoveModels.LINEN, CoveModels.BRICK, CoveModels.LINEN, CoveModels.SEA, CoveModels.MUSTARD][i]])
	m.keep_shape = false
