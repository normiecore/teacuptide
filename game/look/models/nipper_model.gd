class_name NipperModel
extends Node3D
## Nipper: a small blue crab who wears a chipped teacup for a hat. Bigger and brighter than the crablets, so nobody mixes
## them up, and blue so nobody takes him for the giant crab either. One drawing on joints (look/rig.gd) and his shadow.
## Whoever has him moves and turns this node, and says what he is up to with the few words below. From that step() works
## out the rest: feet that stay where they were put down until it is their turn, eyes that go first, a hat that comes last.
## "A" is the side at x below 0 and "B" the other, the claw he waves with.

enum { BODY, SMILE, MOUTH, HAT, STALK_A, EYE_A, LID_A, STALK_B, EYE_B, LID_B, FEELER_A, FEELER_B, ARM_A, CLAW_A, FINGER_A, ARM_B, CLAW_B, FINGER_B, BUBBLE, LEGS }

const BLUE := Color("3f8fb5")
const PALE := Color("f3e6cf")
const DARK := Color("2b2430")
const CORAL := Color("ea8c74")
const MIDDLE := Vector3(0, 0.25, 0)
const EYE := Vector3(0.125, 0.580, 0.205)
const EYE_SIZE := 0.092
const HAT_AT := Vector3(0, 0.405, -0.045)
const HAT_TIP := Vector3(-0.16, 0.3, 0.14)  ## Always a little crooked.
const SHOULDER := Vector3(0.250, 0.235, 0.130)
const REACH := 0.150  ## From the shoulder to the wrist.
const AHEAD := Vector3(0.80, -0.02, 0.60)  ## Which way an arm goes from the shoulder as it is drawn.
const HIPS := [Vector3(0.245, 0.215, 0.050), Vector3(0.265, 0.215, -0.040), Vector3(0.235, 0.215, -0.130)]
const KNEES := [Vector3(0.385, 0.290, 0.105), Vector3(0.410, 0.290, -0.055), Vector3(0.375, 0.290, -0.205)]
const FEET := [Vector3(0.455, 0.022, 0.150), Vector3(0.490, 0.022, -0.065), Vector3(0.440, 0.022, -0.270)]
const LID_SHUT := 1.55  ## How far a lid turns from wide open to shut.
const STRAY := 0.075  ## A foot this far from where it belongs is due for a step.
const CLAWS := Vector3(-0.26, 0.10, 1.0)  ## Which way the claws point when he has nothing to do with them,
const CLAWS_UP := Vector3(-0.45, 1.0, 0.0)  ## and which way they open. Both, like every arm here, as for the side at x above 0.
const FALL := 9.0

var pose := ""  ## What he is doing: see _hold(). Nothing is standing about.
var mood := ""  ## "curious", "pleased", "proud", "sleepy", "unsure", or nothing in particular.
var asleep := false  ## Folds his legs, shuts his eyes and tips his hat forward, and gets up again when it is over.
var talking := 0.0  ## Seconds left of saying something.
var flying := false  ## Whoever has him is carrying him through the air, so his feet hang.
var still := false  ## For players who asked for less movement.
var rig := Rig.new()
var ground: Contact

var _time := 0.0
var _was := Vector3.INF
var _yaw_was := 0.0
var _speed := Vector3.ZERO  ## In his own space.
var _parent_was: Node
# How he holds himself, and how he is about to.
var _drop := 0.0
var _lean := Vector3.ZERO  ## Forward, round and sideways.
var _tall := 0.0  ## How far the eyes are up on their stalks.
var _shut := 0.12
var _fold := 0.0  ## Legs drawn in, 0 to 1.
var _brim := 0.0  ## The hat forward over the eyes.
var _perk := 0.0  ## Feelers up.
var _grin := Vector2.ONE
var _mouth_open := 0.0
var _arm: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _claw: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _up: Array[Vector3] = [CLAWS_UP, CLAWS_UP]
var _open: Array[float] = [0.12, 0.12]
var _to := {}  ## Where all of these should be. The same few entries every time.
# Things that swing and spring.
var _hop_in := -1.0  ## Seconds until a hop he is crouching for.
var _hop_high := 0.0
var _high := 0.0
var _high_v := 0.0
var _squash := 0.0
var _squash_v := 0.0
var _hat := Vector2.ZERO  ## How far the hat lags: forward, sideways.
var _hat_v := Vector2.ZERO
var _hat_up := 0.0
var _hat_up_v := 0.0
var _rise_was := 0.0
# Feet, in the space he walks in.
var _foot := PackedVector2Array()
var _foot_from := PackedVector2Array()
var _swing := PackedFloat32Array()  ## 0 to 1 on its way, 1 when it is down.
var _swing_for := 0.1
var _bone: Array[Vector3] = []  ## The two halves of each leg at rest, as directions.
var _long := PackedFloat32Array()
# The face.
var _look_at := Vector3.INF
var _look_for := 0.0
var _eyes := Vector2.ZERO  ## Round and up.
var _glance := Vector2.ZERO
var _glance_in := 1.0
var _blink := 2.0
var _wink := 0.0
# What was asked of him for a moment.
var _wave := 0.0
var _tap := 0.0  ## Seconds left of tapping his hat.
var _point := Vector3.INF
var _point_for := 0.0
var _fright := 0.0
var _giggle := 0.0
var _fond := 0.0  ## Being stroked, 0 to 1.
var _doze := 0.0
var _dream := 3.0  ## Seconds until the next bubble, and below 0 while there is one.


# --- What he is made of -------------------------------------------------------------------------------------------


static func make(look: Look) -> NipperModel:
	var n := NipperModel.new()
	n.build(look)
	return n


## For the step that rounds the meshes.
static func make_all(look: Look) -> void:
	make(look).free()


func build(look: Look) -> void:
	rig.name = "body"
	rig.material_override = look.folk
	rig.lighten_shadow()
	add_child(rig)
	rig.joint("body", MIDDLE)
	rig.joint("smile", Vector3(0, 0.235, 0.25), "body")
	rig.joint("mouth", Vector3(0, 0.228, 0.235), "body")
	rig.joint("hat", HAT_AT, "body")
	for side: Array in [["_a", -1.0], ["_b", 1.0]]:
		var s := Vector3(side[1], 1, 1)
		rig.joint("stalk" + side[0], Vector3(0.105, 0.36, 0.165) * s, "body")
		rig.joint("eye" + side[0], EYE * s, "stalk" + side[0])
		rig.joint("lid" + side[0], EYE * s, "stalk" + side[0])
	for side: Array in [["_a", -1.0], ["_b", 1.0]]:
		rig.joint("feeler" + side[0], Vector3(0.195 * side[1], 0.350, 0.150), "body")
	for side: Array in [["_a", -1.0], ["_b", 1.0]]:
		var s := Vector3(side[1], 1, 1)
		rig.joint("arm" + side[0], SHOULDER * s, "body")
		rig.joint("claw" + side[0], _wrist() * s, "body")
		rig.joint("finger" + side[0], (_wrist() + Vector3(0, 0.030, 0.145)) * s, "claw" + side[0])
	rig.joint("bubble", Vector3(0.03, 0.235, 0.255), "body")
	for i in 6:
		var s := Vector3(-1.0 if i < 3 else 1.0, 1, 1)
		rig.joint("leg%d" % i, HIPS[i % 3] * s)
		rig.joint("shin%d" % i, KNEES[i % 3] * s)
	rig.wear(_parts())
	ground = Contact.under(self, Vector2(0.54, 0.44), 0.62)
	ground.name = "ground"
	for i in 6:
		var side := Vector3(-1.0 if i < 3 else 1.0, 1, 1)
		for ends: Array in [[HIPS, KNEES], [KNEES, FEET]]:
			var along: Vector3 = (ends[1][i % 3] - ends[0][i % 3]) * side
			_bone.append(along.normalized())
			_long.append(along.length())
	_foot.resize(6)
	_foot_from.resize(6)
	_swing.resize(6)
	_swing.fill(1.0)
	for i in 2:
		_arm[i] = AHEAD
		_claw[i] = CLAWS
	settle()


static func _wrist() -> Vector3:
	return SHOULDER + AHEAD.normalized() * REACH


static func _parts() -> Array:
	var parts := [[_draw_body(), "body"], [_draw_smile(), "smile"], [_draw_mouth(), "mouth"], [_draw_hat(), "hat", Transform3D(Basis.from_euler(HAT_TIP), HAT_AT)], [_draw_bubble(), "bubble"]]
	for side: Array in [["_a", -1.0], ["_b", 1.0]]:
		var s: float = side[1]
		parts.append([_draw_stalk(s), "stalk" + side[0]])
		parts.append([_draw_eye(s), "eye" + side[0]])
		parts.append([_draw_lid(s), "lid" + side[0]])
		parts.append([_draw_feeler(s), "feeler" + side[0]])
		parts.append([_draw_arm(s), "arm" + side[0]])
		parts.append([_draw_claw(s), "claw" + side[0]])
		parts.append([_draw_finger(s), "finger" + side[0]])
	for i in 6:
		parts.append([_draw_leg(i), "leg%d" % i, "shin%d" % i, func(p: Vector3) -> float: return smoothstep(-0.05, 0.05, (p - KNEES[i % 3] * Vector3(-1.0 if i < 3 else 1.0, 1, 1)).dot(Vector3(0.3 * (-1.0 if i < 3 else 1.0), -0.95, 0)))])
	return parts


static func _draw_body() -> Mesh:
	var m := MeshKit.new(3)
	m.stuff = "skin"
	m.surf(18, 10, func(u: float, v: float) -> Vector3:
		var up := cos(v * PI)
		var out := sin(v * PI)
		var full := 1.0 + 0.05 * out * out * maxf(0.0, -up)  # A little rounder below, like a pebble that sits well.
		return MIDDLE + Vector3(cos(u * TAU) * out * 0.32 * full, up * 0.19, sin(u * TAU) * out * 0.25 * full),
		func(_u: float, _v: float, p: Vector3) -> Color: return BLUE.lerp(PALE, smoothstep(0.20, 0.13, p.y)), true)
	for s: float in [-1.0, 1.0]:
		m.glow = -2.62  # Keeps the face out of deep shade, as on people.
		var out := Basis(Vector3.UP, s * 0.62) * Basis(Vector3.RIGHT, -0.05)
		m.surf(9, 2, func(u: float, v: float) -> Vector3:  # Cheeks, like two buttons.
			return Vector3(s * 0.170, 0.238, 0.200) + out * Vector3(cos(u * TAU) * sin(v * PI * 0.5) * 0.047, sin(u * TAU) * sin(v * PI * 0.5) * 0.031, cos(v * PI * 0.5) * 0.020), CORAL, true)
	return m.mesh()


static func _draw_smile() -> Mesh:
	var m := MeshKit.new(3)
	m.stuff = "smooth"
	m.glow = -2.62
	m.tube([Vector3(-0.064, 0.256, 0.243), Vector3(-0.036, 0.232, 0.251), Vector3(0, 0.223, 0.254), Vector3(0.036, 0.232, 0.251), Vector3(0.064, 0.256, 0.243)], [0.010, 0.013, 0.014, 0.013, 0.010], Color("25465e"), 5, 6)
	return m.mesh()


static func _draw_mouth() -> Mesh:
	var m := MeshKit.new(3)
	m.stuff = "smooth"
	m.glow = -2.62
	m.ball(Vector3(0, 0.228, 0.243), Vector3(0.046, 0.034, 0.016), func(_u: float, _v: float, p: Vector3) -> Color:
		return Color("d9705f") if p.y < 0.212 else Color("3a2436"), 8, 4)
	return m.mesh()


## The cup, upside down and a little crooked, with a foot, a band, a handle and a chip out of its rim.
static func _draw_hat() -> Mesh:
	var cream := Color("fbf3e2")
	var band := Color("4f93a3")
	var rows := [[0.0, 0.196, cream], [0.066, 0.196, cream], [0.074, 0.212, cream], [0.090, 0.208, cream], [0.098, 0.188, cream], [0.128, 0.146, cream],
		[0.1395, 0.124, cream], [0.1400, 0.123, band], [0.1615, 0.074, band], [0.1620, 0.073, cream], [0.184, 0.006, cream], [0.176, 0.000, cream]]
	var m := MeshKit.new(5)
	m.stuff = "thrown"
	m.surf(15, rows.size() - 1, func(u: float, v: float) -> Vector3:
		var row: Array = rows[roundi(v * (rows.size() - 1))]
		var a := u * TAU
		var chip := 0.042 * smoothstep(0.86, 1.0, cos(a - 0.9)) * float(row[1] < 0.02)
		return Vector3(cos(a) * row[0], row[1] + chip, sin(a) * row[0]),
		func(_u: float, v: float, _p: Vector3) -> Color: return rows[roundi(v * (rows.size() - 1))][2], true)
	m.tube([Vector3(-0.115, 0.152, 0), Vector3(-0.25, 0.150, 0), Vector3(-0.255, 0.055, 0), Vector3(-0.160, 0.042, 0)], [0.019, 0.022, 0.022, 0.019], cream, 5, 6)
	return m.mesh()


## A short stalk that opens into a cup, which holds the eye from below and behind.
static func _draw_stalk(s: float) -> Mesh:
	var m := MeshKit.new(3)
	m.stuff = "skin"
	m.glow = -2.62
	var side := Vector3(s, 1, 1)
	m.tube([Vector3(0.105, 0.35, 0.165) * side, EYE * side - Vector3(0, 0.075, 0.01)], [0.040, 0.034], BLUE, 6, 1)
	_dome(m, EYE * side, EYE_SIZE * 1.06, 255.0, 68.0, BLUE, BLUE, 13, 3)
	return m.mesh()


## White in front and blue behind, with a big dark pupil and two glints. It turns in its cup to look about.
static func _draw_eye(s: float) -> Mesh:
	var m := MeshKit.new(3)
	m.stuff = "eye"
	m.glow = -2.62
	var at := EYE * Vector3(s, 1, 1)
	_dome(m, at, EYE_SIZE, 0.0, 96.0, Color("fdf8ec"), Color("fdf8ec"), 13, 4)
	var in_ := Basis(Vector3.UP, -0.10 * s)
	_spot(m, at, in_, Vector2(0.60, 0.72), 1.018, DARK, 16, 2)
	_spot(m, at, in_ * Basis(Vector3.UP, -0.20) * Basis(Vector3.RIGHT, -0.32), Vector2(0.17, 0.17), 1.045, Color(1.3, 1.3, 1.25), 7, 1)
	_spot(m, at, in_ * Basis(Vector3.UP, 0.24) * Basis(Vector3.RIGHT, 0.34), Vector2(0.08, 0.08), 1.040, Color(1.15, 1.15, 1.1), 5, 1)
	return m.mesh()


static func _draw_lid(s: float) -> Mesh:
	var m := MeshKit.new(3)
	m.stuff = "skin"
	m.glow = -2.62
	_dome(m, EYE * Vector3(s, 1, 1), EYE_SIZE * 1.10, 164.0, 110.0, BLUE, Color("25465e"), 13, 5)
	return m.mesh()


## Part of a ball, with an edge in another colour if it is a lid: `toward` is where its middle points, in degrees from straight ahead over the top, and `wide` how far it reaches from there.
static func _dome(m: MeshKit, at: Vector3, size: float, toward: float, wide: float, color: Color, rim: Color, nu: int, nv: int) -> void:
	var turn := Basis(Vector3.RIGHT, -deg_to_rad(toward - 90.0))
	m.surf(nu, nv, func(u: float, v: float) -> Vector3:
		var a: float = deg_to_rad(wide) * (v if rim == color else [0.0, 0.32, 0.64, 0.945, 0.950, 1.0][roundi(v * nv)])
		return at + turn * Vector3(sin(a) * cos(u * TAU), cos(a), sin(a) * sin(u * TAU)) * size,
		func(_u: float, v: float, _p: Vector3) -> Color: return rim if v > 0.75 else color, true)


## A round mark that lies on the eye. `half` is how wide and high it is, in radians.
static func _spot(m: MeshKit, at: Vector3, turn: Basis, half: Vector2, lift: float, color: Color, nu: int, nv: int) -> void:
	m.surf(nu, nv + 1, func(u: float, v: float) -> Vector3:
		var row := roundi(v * (nv + 1))
		var k := minf(1.0, float(row) / nv)
		var way := Vector2(cos(u * TAU) * half.x, sin(u * TAU) * half.y) * k
		var a := way.length()
		var d := Vector3(0, 0, 1) if a < 0.0001 else Vector3(way.x / a * sin(a), way.y / a * sin(a), cos(a))
		return at + turn * d * EYE_SIZE * (lift if row <= nv else 0.97), color, true)


static func _draw_feeler(s: float) -> Mesh:
	var m := MeshKit.new(3)
	m.stuff = "skin"
	m.tube([Vector3(s * 0.190, 0.345, 0.150), Vector3(s * 0.250, 0.425, 0.215), Vector3(s * 0.318, 0.462, 0.245), Vector3(s * 0.342, 0.468, 0.255)], [0.020, 0.015, 0.025, 0.014],
			func(_u: float, v: float, _p: Vector3) -> Color: return BLUE.darkened(0.12) if v < 0.6 else CORAL, 5, 5)
	return m.mesh()


static func _draw_arm(s: float) -> Mesh:
	var m := MeshKit.new(4)
	m.stuff = "skin"
	var side := Vector3(s, 1, 1)
	m.tube([(SHOULDER - AHEAD.normalized() * 0.03) * side, (SHOULDER + AHEAD.normalized() * 0.07) * side, _wrist() * side], [0.050, 0.044, 0.050], BLUE.darkened(0.08), 6, 2)
	return m.mesh()


## The palm and the finger that stays, drawn pointing ahead.
static func _draw_claw(s: float) -> Mesh:
	var m := MeshKit.new(4)
	m.stuff = "skin"
	var at := _wrist() * Vector3(s, 1, 1)
	m.xf = Transform3D(Basis.IDENTITY, at)
	m.tube([Vector3(0, 0, -0.025), Vector3(0, 0, 0.040), Vector3(0, -0.002, 0.105), Vector3(0, -0.020, 0.170), Vector3(0, -0.036, 0.230), Vector3(0, -0.012, 0.292)],
			[0.042, 0.074, 0.086, 0.070, 0.044, 0.014], _tipped(), 9, 7)
	return m.mesh()


static func _draw_finger(s: float) -> Mesh:
	var m := MeshKit.new(4)
	m.stuff = "skin"
	m.xf = Transform3D(Basis.IDENTITY, _wrist() * Vector3(s, 1, 1))
	m.tube([Vector3(0, 0.012, 0.090), Vector3(0, 0.074, 0.185), Vector3(0, 0.020, 0.286)], [0.058, 0.046, 0.013], _tipped(), 8, 4)
	return m.mesh()


## Cream, with a coral tip.
static func _tipped() -> Callable:
	return func(_u: float, v: float, _p: Vector3) -> Color: return PALE if v < 0.72 else CORAL.lerp(PALE, 0.2)


static func _draw_bubble() -> Mesh:
	var m := MeshKit.new(4)
	m.stuff = "smooth"
	m.glow = -2.3
	m.ball(Vector3(0.03, 0.235, 0.315), 0.060, Color("d3eef2"), 8, 5)
	return m.mesh()


static func _draw_leg(i: int) -> Mesh:
	var m := MeshKit.new(3)
	m.stuff = "skin"
	var s := Vector3(-1.0 if i < 3 else 1.0, 1, 1)
	var hip: Vector3 = HIPS[i % 3]
	var knee: Vector3 = KNEES[i % 3]
	var foot: Vector3 = FEET[i % 3]
	m.tube([hip * s, knee * s, foot * s], [0.050, 0.047, 0.018], func(_u: float, v: float, _p: Vector3) -> Color:
		return BLUE.darkened(0.12) if v < 0.80 else Color("25465e"), 6, 4)
	return m.mesh()


# --- What can be asked of him -------------------------------------------------------------------------------------


## Looks at a point in the world for a while. The eyes go at once, and he leans after them.
func look_at_point(world: Vector3, seconds := 1.0) -> void:
	_look_at = world
	_look_for = seconds


## Points a claw at something, with the nearer claw.
func point_at(world: Vector3, seconds := 1.6) -> void:
	_point = world
	_point_for = seconds


func wave(seconds := 1.4) -> void:
	_wave = maxf(_wave, seconds)


## A claw to the brim, for hello.
func tap_hat() -> void:
	_tap = 1.5


## Straight up and down again, this high.
func hop(high := 0.22) -> void:
	if _hop_in < 0.0 and _high <= 0.0 and not flying and not asleep:
		_hop_in = 0.09
		_hop_high = high * (0.35 if still else 1.0)
		_squash_v -= 1.6


## The end of a longer jump that somebody else moved him through.
func land() -> void:
	flying = false
	_squash_v -= 2.6
	_plant()


## Something loud. Up he goes, and then he hides behind his claws for a moment.
func startle() -> void:
	asleep = false
	hop(0.26)
	_fright = 2.4


## A finger moving gently over him. Call it as it moves.
func stroke(much: float) -> void:
	_fond = minf(1.0, _fond + much)


func tickle(seconds := 1.2) -> void:
	_giggle = maxf(_giggle, seconds)


func is_giggling() -> bool:
	return _giggle > 0.0


## Whether he is busy with something short, so that a habit can wait.
func is_occupied() -> bool:
	return _wave > 0.0 or _tap > 0.0 or _fright > 0.0 or _giggle > 0.0 or _point_for > 0.0 or talking > 0.0 or _fond > 0.05


## Straight to how he holds himself, without getting there.
func settle() -> void:
	_plant()
	_hold(0.0)
	_ease(1.0, 1.0)
	_show(0.0)


# --- Every frame --------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	if dt <= 0.0:
		return
	_time += dt
	_measure(dt)
	_count_down(dt)
	_hold(dt)
	_ease(1.0 - exp(-dt * 11.0), 1.0 - exp(-dt * (2.6 if _doze > 0.02 else 8.0)))
	_spring(dt)
	_show(dt)


## How fast he is going, from where he really is. Put somewhere else altogether, he starts afresh.
func _measure(dt: float) -> void:
	var moved := position - _was
	if get_parent() != _parent_was or _was == Vector3.INF or moved.length() > 0.9:
		_parent_was = get_parent()
		moved = Vector3.ZERO
		_yaw_was = rotation.y
		_plant()
	var speed := (moved / dt).rotated(Vector3.UP, -rotation.y)
	_hat_v += Vector2(-(speed.z - _speed.z), speed.x - _speed.x).limit_length(3.0) * 0.55 * (0.4 if still else 1.0)
	_speed = speed
	_was = position
	var rise := speed.y if flying else 0.0
	_hat_up_v = maxf(_hat_up_v, _hat_up_v - (rise - _rise_was) * 0.5) if rise < _rise_was else _hat_up_v
	_rise_was = rise


func _count_down(dt: float) -> void:
	talking = maxf(0.0, talking - dt)
	_look_for -= dt
	_wave = maxf(0.0, _wave - dt)
	_tap = maxf(0.0, _tap - dt)
	_point_for = maxf(0.0, _point_for - dt)
	_fright = maxf(0.0, _fright - dt)
	_giggle = maxf(0.0, _giggle - dt)
	_fond = maxf(0.0, _fond - dt * 0.55)
	_doze = move_toward(_doze, float(asleep), dt * (0.45 if asleep else 1.6))
	_glance_in -= dt
	if _glance_in <= 0.0:
		_glance_in = randf_range(1.2, 4.0)
		_glance = Vector2(randf_range(-0.40, 0.40), randf_range(-0.12, 0.14)) if randf() < 0.65 else Vector2.ZERO
	_blink -= dt
	if _blink <= 0.0:
		_blink = randf_range(2.4, 5.5) if randf() > 0.18 else 0.22  # Now and then twice.
	_wink = 1.0 - absf(_blink - 0.08) / 0.08 if _blink < 0.16 else 0.0


## Where every part should be, for what he is doing.
func _hold(dt: float) -> void:
	var t := _time
	_to.drop = 0.004 * sin(t * 2.2)
	_to.lean = Vector3.ZERO
	_to.tall = 0.0
	_to.shut = 0.06
	_to.fold = 0.0
	_to.brim = 0.0
	_to.perk = 0.10 * sin(t * 1.1)
	_to.grin = Vector2.ONE
	_to.mouth = 0.0
	for i in 2:
		_reach(i, AHEAD + Vector3(0, 0.10 * sin(t * 1.3 + i * 1.8), 0), CLAWS, CLAWS_UP, 0.14 + 0.5 * maxf(0.0, sin(t * 0.9 + i * 2.4) - 0.93) * 8.0)
	_feel()
	match pose:
		"polish": _polish()
		"sit":  # Down on his tummy, swaying a little to whatever the sea is doing.
			_to.drop = -0.050 + 0.004 * sin(t * 1.5)
			_to.lean.z = 0.035 * sin(t * 0.75)
			_to.fold = 0.45
			for i in 2:
				_reach(i, Vector3(0.75, -0.30, 0.60), Vector3(-0.35, -0.12, 1.0), CLAWS_UP, 0.1)
		"ride":  # Holding on.
			_to.drop = -0.050
			_to.fold = 0.75
			for i in 2:
				_reach(i, Vector3(0.70, -0.25, 0.65), Vector3(-0.30, -0.30, 1.0), CLAWS_UP, 0.05)
		"peer":
			_to.lean.x = 0.16
			_to.tall = 0.025
			_to.shut = 0.0
			_to.perk = 0.5
		"cheer":
			_to.lean.x = -0.10
			_to.shut = 0.30
			for i in 2:
				_reach(i, Vector3(0.80, 0.60, 0.05), Vector3(0.18 + 0.16 * sin(t * 9.0 + i), 1.0, 0.10), Vector3(0, 0, -1), 0.45 + 0.35 * sin(t * 9.0))
	if talking > 0.0:
		_say()
	if _point_for > 0.0:
		_aim_claw()
	if _wave > 0.0:
		var in_out := smoothstep(0.0, 0.25, _wave)
		_reach(1, AHEAD.lerp(Vector3(0.80, 0.62, 0.02), in_out), CLAWS.lerp(Vector3(0.26 + 0.34 * sin(t * 10.0), 1.0, 0.12), in_out), Vector3(0, 0, -1), 0.45 + 0.4 * sin(t * 10.0))
	if _tap > 0.0:
		var on := smoothstep(1.5, 1.2, _tap) * smoothstep(0.0, 0.3, _tap)
		_reach(1, AHEAD.lerp(Vector3(0.86, 0.60, -0.42), on), CLAWS.lerp(Vector3(-0.45, 0.85, -0.42), on), Vector3(0.6, 0.2, 0.7), 0.1)
		_to.lean.x += 0.13 * on
		_to.shut = maxf(_to.shut, 0.35 * on)
		_to.grin = Vector2(1.2, 1.3)
	if _fond > 0.0:
		var how := smoothstep(0.0, 0.35, _fond)
		_to.shut = lerpf(_to.shut, 0.96, how)
		_to.lean.z += 0.10 * how * sin(t * 2.4)
		_to.drop -= 0.02 * how
		_to.grin = Vector2(1.25, 1.4)
		_to.perk = 0.6 * how
	if _giggle > 0.0:
		_curl(1.0)
		_to.shut = 0.96
		_to.mouth = 0.55 + 0.35 * sin(t * 21.0)
		_to.lean.z = (0.05 if still else 0.10) * sin(t * 26.0)
	elif _fright > 0.0 and _hop_in < 0.0 and _high <= 0.0:
		var peep := smoothstep(1.3, 0.7, _fright)  # First nothing but claws, then two eyes over them.
		_curl(1.0 - 0.75 * peep)
		_to.tall = lerpf(-0.10, 0.02, peep)
		_to.shut = lerpf(0.9, 0.0, peep)
		_to.grin = Vector2(0.6, 0.35)
	elif _fright > 0.0:
		_to.shut = -0.06
		_to.mouth = 0.8
		_to.tall = 0.03
	if _high > 0.0 or flying:
		_to.fold = 0.55
		for i in 2:
			_to.arm[i] = _to.arm[i] + Vector3(0, 0.45, 0)
	if _doze > 0.0:
		_sleep(dt)


## How he feels, in the way he stands.
func _feel() -> void:
	var t := _time
	match mood:
		"curious":
			_to.tall = 0.022
			_to.shut = 0.0
			_to.lean.z = 0.09
			_to.perk = 0.55 + 0.15 * sin(t * 3.0)
		"pleased":
			_to.shut = 0.26
			_to.lean.z = 0.045 * sin(t * 2.6)
			_to.grin = Vector2(1.2, 1.35)
			_to.perk = 0.35
		"proud":  # Chest out and claws on his hips.
			_to.lean.x = -0.13
			_to.tall = 0.015
			_to.shut = 0.20
			_to.grin = Vector2(1.15, 1.2)
			_to.perk = 0.45
			for i in 2:
				_reach(i, Vector3(1.0, -0.05, 0.10), Vector3(-0.25, -0.55, 0.80), Vector3(0.9, 0.5, 0.1), 0.05)
		"sleepy":
			_to.shut = 0.52
			_to.drop = -0.018 + 0.006 * sin(t * 1.2)
			_to.perk = -0.4
			_to.grin = Vector2(0.85, 0.8)
		"unsure":  # Tapping the tips of his claws together.
			_to.lean.z = -0.05
			_to.tall = -0.02
			_to.shut = 0.16
			_to.grin = Vector2(0.55, 0.3)
			_to.perk = -0.35
			for i in 2:
				_reach(i, Vector3(0.42, 0.02, 0.90), Vector3(-0.66 - 0.07 * sin(t * 6.0), 0.12, 0.75), CLAWS_UP, 0.05)


## One arm, as for the side at x above 0: which way it goes, which way its claw points, which way that opens, and how far.
func _reach(i: int, arm: Vector3, claw: Vector3, up: Vector3, open: float) -> void:
	if not _to.has("arm"):
		_to.arm = [AHEAD, AHEAD]
		_to.claw = [CLAWS, CLAWS]
		_to.up = [CLAWS_UP, CLAWS_UP]
		_to.open = [0.0, 0.0]
	_to.arm[i] = arm
	_to.claw[i] = claw
	_to.up[i] = up
	_to.open[i] = open


## One claw held up to the light, and the other rubbing along it. Then the other way round.
func _polish() -> void:
	var other := int(fmod(_time, 7.0) > 3.5)
	var rub := sin(_time * 8.0)
	_reach(other, Vector3(0.62, 0.05, 0.80), Vector3(-0.72, 0.30, 0.62), Vector3(-0.2, 0.6, -0.7), 0.0)
	_reach(1 - other, Vector3(0.55, 0.42, 0.80), Vector3(-0.62 - 0.10 * rub, 0.46 + 0.05 * rub, 0.62), Vector3(-0.3, 1.0, 0.2), 0.25)
	_to.lean = Vector3(0.05, 0.10 * (1.0 if other == 1 else -1.0), 0.03 * rub)
	_to.shut = 0.22
	_glance = Vector2(0.22 * (1.0 if other == 1 else -1.0), -0.46)
	_glance_in = maxf(_glance_in, 0.3)


## His mouth goes, he nods along, and a claw helps with the longer words.
func _say() -> void:
	var t := _time
	var loud := absf(sin(t * 9.2) * sin(t * 5.3 + 1.0))
	_to.mouth = 0.25 + 0.75 * loud
	_to.lean.x += 0.05 * sin(t * 4.6) - 0.02
	_to.drop += 0.012 * loud
	var one := int(sin(t * 1.9) > 0.0)
	var much := smoothstep(0.0, 0.5, absf(sin(t * 1.9)))
	_reach(one, AHEAD.lerp(Vector3(0.85, 0.40, 0.45), much), CLAWS.lerp(Vector3(-0.02, 0.62, 0.75), much), CLAWS_UP, 0.2 + 0.55 * maxf(0.0, sin(t * 9.2)))


func _aim_claw() -> void:
	var to := (_point - global_position).rotated(Vector3.UP, -global_rotation.y) - Vector3(0, 0.25, 0)
	var i := int(to.x > 0.0)
	var way := to.normalized()
	way.x = absf(way.x)
	way = Vector3(way.x, clampf(way.y, -0.1, 0.8) + 0.30, maxf(way.z, 0.15)).normalized()  # A little up, which reads from above and keeps out of whatever it is.
	var on := smoothstep(0.0, 0.25, _point_for)
	_reach(i, AHEAD.lerp(Vector3(way.x + 0.35, way.y + 0.1, way.z), on), CLAWS.lerp(way, on), Vector3(-0.2, 1.0, 0.0), 0.05)


## Rolled up: legs in, claws in front of his face.
func _curl(much: float) -> void:
	_to.drop = -0.045 * much
	_to.fold = maxf(_to.fold, 0.9 * much)
	_to.lean.x += 0.08 * much
	for i in 2:
		_reach(i, AHEAD.lerp(Vector3(0.60, 0.34, 0.80), much), CLAWS.lerp(Vector3(-0.62, 0.62, 0.52), much), CLAWS_UP, 0.05)


func _sleep(dt: float) -> void:
	var k := smoothstep(0.0, 1.0, _doze)
	var breath := sin(_time * 1.25)
	_to.drop = lerpf(_to.drop, -0.052 + 0.006 * breath, k)
	_to.lean = (_to.lean as Vector3).lerp(Vector3(0.05, 0, 0.05), k)
	_to.tall = lerpf(_to.tall, -0.118, k)
	_to.shut = lerpf(_to.shut, 1.0, smoothstep(0.1, 0.7, _doze))
	_to.fold = lerpf(_to.fold, 1.0, k)
	_to.brim = smoothstep(0.5, 1.0, _doze)
	_to.perk = lerpf(_to.perk, -0.9 + 0.08 * breath, k)
	_to.mouth = 0.0
	_to.grin = Vector2(0.75, 0.9)
	for i in 2:
		_reach(i, (_to.arm[i] as Vector3).lerp(Vector3(0.62, -0.42, 0.80), k), (_to.claw[i] as Vector3).lerp(Vector3(-0.75, -0.05, 0.72), k), CLAWS_UP, 0.02)
	var carry := sin(_to.brim * PI)  # He sees to the hat himself.
	if carry > 0.01:
		var on := minf(1.0, carry * 1.6)
		_reach(1, (_to.arm[1] as Vector3).lerp(Vector3(0.80, 0.62, 0.10), on), (_to.claw[1] as Vector3).lerp(Vector3(-0.55, 0.78, 0.10), on), Vector3(0.6, 0.3, 0.6), 0.3)
	_dream -= dt
	if _dream < -2.6 or _doze < 0.9 and _dream < 0.0:
		_dream = randf_range(6.0, 13.0)


## `quick` for claws and eyes, `slow` for the rest of him.
func _ease(quick: float, slow: float) -> void:
	_drop = lerpf(_drop, _to.drop, slow)
	var gaze := _gaze()
	_eyes = _eyes.lerp(gaze.clamp(Vector2(-0.62, -0.50), Vector2(0.62, 0.46)), minf(1.0, quick * 1.5))
	var follow := Vector3(clampf(-gaze.y * 0.32, -0.20, 0.13), clampf(gaze.x * 0.30, -0.20, 0.20), 0) * (1.0 - _doze)
	_lean = _lean.lerp(_to.lean + follow, slow if _giggle <= 0.0 else 0.6)
	_tall = lerpf(_tall, _to.tall, slow)
	_shut = lerpf(_shut, _to.shut, slow if _fright <= 0.0 else quick)
	_fold = lerpf(_fold, _to.fold, slow)
	_brim = _to.brim
	_perk = lerpf(_perk, _to.perk, slow)
	_grin = _grin.lerp(_to.grin, slow)
	_mouth_open = lerpf(_mouth_open, _to.mouth, minf(1.0, quick * 2.0))
	for i in 2:
		_arm[i] = _arm[i].lerp((_to.arm[i] as Vector3).normalized(), quick)
		_claw[i] = _claw[i].lerp((_to.claw[i] as Vector3).normalized(), quick)
		_up[i] = _up[i].lerp(_to.up[i], quick)
		_open[i] = lerpf(_open[i], _to.open[i], quick)


## Where he looks, round and up from straight ahead.
func _gaze() -> Vector2:
	if _doze > 0.3:
		return Vector2.ZERO
	if _look_for <= 0.0 or not is_inside_tree():
		return _glance
	var to := (_look_at - global_position).rotated(Vector3.UP, -global_rotation.y) - Vector3(0, 0.55, 0.15)
	return Vector2(atan2(to.x, maxf(to.z, 0.05)), atan2(to.y, Vector2(to.x, to.z).length()))


## Hops, the squash that goes with them, and the hat, which always arrives a little later than he does.
func _spring(dt: float) -> void:
	if _hop_in >= 0.0:
		_hop_in -= dt
		if _hop_in < 0.0:
			_high_v = sqrt(2.0 * FALL * _hop_high)
			_squash_v += 3.0
	if _high_v != 0.0 or _high > 0.0:
		var before := _high_v
		_high_v -= FALL * dt
		_high += (before + _high_v) * 0.5 * dt
		if _high <= 0.0:
			_squash_v += _high_v * 1.4
			_hat_up_v = maxf(_hat_up_v, -_high_v * 0.55)
			_high = 0.0
			_high_v = 0.0
			_plant()
	var part := dt / ceilf(dt / 0.017)
	for i in roundi(dt / part):  # In small parts, so that a slow phone does not make it wilder.
		_squash_v += (-240.0 * _squash - 15.0 * _squash_v) * part
		_squash += _squash_v * part
		_hat_v += (-130.0 * _hat - 8.0 * _hat_v) * part
		_hat += _hat_v * part
		if _hat_up > 0.0 or _hat_up_v > 0.0:
			_hat_up_v -= 7.0 * part
			_hat_up += _hat_up_v * part
			if _hat_up <= 0.0:
				_hat_up = 0.0
				_hat_up_v = -_hat_up_v * 0.3 if _hat_up_v < -0.35 else 0.0
	_squash = clampf(_squash, -0.20, 0.16)
	_hat = Vector2(clampf(_hat.x, -0.30, 0.06), clampf(_hat.y, -0.22, 0.22))
	_hat_up = minf(_hat_up, 0.14)


# --- Putting him there --------------------------------------------------------------------------------------------


func _show(dt: float) -> void:
	var wide := 1.0 - _squash * 0.5
	var trot := 0.0  ## Up on each step, and a little to the side that is down.
	var side := 0.0
	if _swing[0] < 1.0 or _swing[1] < 1.0:
		trot = sin(minf(_swing[0], _swing[1]) * PI)
		side = trot if _swing[0] < 1.0 else -trot
	rig.turn(BODY, _lean + Vector3(0, 0, side * (0.03 if still else 0.06)))
	rig.stretch(BODY, Vector3(wide, 1.0 + _squash, wide))
	rig.shift(BODY, Vector3(0, _drop + _high + 0.016 * trot + 0.10 * minf(0.0, _squash), 0))
	rig.turn(HAT, Vector3(0.50 * _brim + _hat.x, 0.0, _hat.y))
	rig.shift(HAT, Vector3(0, _hat_up + 0.058 * _brim + 0.13 * sin(_brim * PI), 0.225 * _brim))
	_show_face(dt)
	for i in 2:
		_show_arm(i)
	var body := rig.bent(BODY)
	_step_feet(dt)
	for i in 6:
		_show_leg(i, body)
	rig.show_pose()


func _show_face(_dt: float) -> void:
	var shut := clampf(maxf(_shut, _wink), -0.08, 1.0)
	var snug := smoothstep(0.0, 0.5, _doze)  # Small enough to go under the hat.
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		rig.shift(STALK_A + 3 * i, Vector3(-s * 0.024 * snug, _tall, 0))
		rig.stretch(STALK_A + 3 * i, Vector3.ONE * (1.0 - 0.15 * snug))
		rig.turn(EYE_A + 3 * i, Vector3(-_eyes.y, _eyes.x, 0))
		rig.turn(LID_A + 3 * i, Vector3(shut * LID_SHUT, 0, 0))
		rig.turn(FEELER_A + i, Vector3(-0.30 * _perk - 0.6 * _hat.x + 0.05 * sin(_time * 1.7 + i * 2.0), 0, s * (0.26 * _perk + 0.04 * sin(_time * 2.3 + i))))
	var talk := smoothstep(0.10, 0.30, _mouth_open)
	rig.stretch(MOUTH, Vector3(0.62 + 0.38 * talk, 0.25 + 0.75 * _mouth_open, 1.0) if talk > 0.0 else Vector3.ZERO)
	rig.stretch(SMILE, Vector3(_grin.x, _grin.y, 1.0) if talk <= 0.0 else Vector3.ZERO)
	var grown := 0.0
	if _dream < 0.0 and _doze > 0.9:  # A bubble grows, wobbles, and is gone.
		grown = smoothstep(0.0, 2.2, -_dream)
	rig.stretch(BUBBLE, Vector3.ONE * grown + Vector3(1, -1, 1) * 0.05 * grown * sin(_time * 5.0) if grown > 0.02 else Vector3.ZERO)


func _show_arm(i: int) -> void:
	var s := Vector3(-1.0 if i == 0 else 1.0, 1, 1)
	var rest := AHEAD.normalized() * s
	var arm := _arm[i].normalized() * s
	rig.aim(ARM_A + 3 * i, Basis(Quaternion(rest, arm)))
	rig.shift(CLAW_A + 3 * i, (arm - rest) * REACH)
	var ahead := (_claw[i] * s).normalized()
	var side := (_up[i] * s).cross(ahead).normalized()
	rig.aim(CLAW_A + 3 * i, Basis(side, ahead.cross(side), ahead))
	rig.turn(FINGER_A + 3 * i, Vector3(-0.62 * _open[i], 0, 0))


## All feet down where they belong.
func _plant() -> void:
	for i in _foot.size():
		_foot[i] = _home_of(i)
		_swing[i] = 1.0


## Where a foot belongs, in the space he walks in.
func _home_of(i: int) -> Vector2:
	var at: Vector3 = FEET[i % 3]
	var near := 1.0 - 0.32 * _fold
	var here := transform * Vector3(at.x * near * (-1.0 if i < 3 else 1.0), 0, at.z * near)
	return Vector2(here.x, here.z)


## A foot stays where it is until it is too far from where it belongs. Then it and the two that move with it, one on the
## same side and one on the other, are lifted, and the other three wait for them to come down.
func _step_feet(dt: float) -> void:
	if flying or _high > 0.0:
		_plant()
		return
	var fast := Vector2(_speed.x, _speed.z).length()
	var going := Vector2(position.x, position.z)
	var ahead := Vector3(_speed.x, 0, _speed.z).rotated(Vector3.UP, rotation.y)
	var lead := Vector2(ahead.x, ahead.z)
	var moving := false
	var worst := [0.0, 0.0]
	for i in 6:
		if _swing[i] < 1.0:
			_swing[i] = minf(1.0, _swing[i] + dt / _swing_for)
			moving = moving or _swing[i] < 1.0
			var to := _home_of(i) + lead * _swing_for * (1.5 - _swing[i])
			_foot[i] = _foot_from[i].lerp(to, smoothstep(0.0, 1.0, _swing[i]))
		var trio := (i + i / 3) % 2
		worst[trio] = maxf(worst[trio], _foot[i].distance_to(_home_of(i)))
	if moving or going == Vector2.INF:
		return
	var next := int(worst[1] > worst[0])
	if worst[next] < (STRAY if fast > 0.3 else 0.022):
		return
	_swing_for = clampf(0.20 / maxf(fast, 0.01), 0.055, 0.15)
	for i in 6:
		if (i + i / 3) % 2 == next:
			_foot_from[i] = _foot[i]
			_swing[i] = 0.0


## Bends one leg from where it hangs on the body to where its foot is.
func _show_leg(i: int, body: Transform3D) -> void:
	var s := Vector3(-1.0 if i < 3 else 1.0, 1, 1)
	var rest: Vector3 = KNEES[i % 3] * s
	var hip: Vector3 = body * ((HIPS[i % 3] as Vector3) * s)
	var down := Vector3(_foot[i].x - position.x, 0, _foot[i].y - position.z).rotated(Vector3.UP, -rotation.y)
	down.y = 0.022 + 0.065 * sin(_swing[i] * PI) * float(_swing[i] < 1.0) + _high + 0.05 * float(flying or _high > 0.0)
	var a := _long[i * 2]
	var b := _long[i * 2 + 1]
	var to := down - hip
	var far := clampf(to.length(), b - a + 0.02, (a + b) * 0.985)
	var way := to.normalized()
	var along := (a * a - b * b + far * far) / (2.0 * far)
	var out := Vector3(s.x * 0.55, 1.0, 0.0)
	out = (out - way * out.dot(way)).normalized()
	var knee := hip + way * along + out * sqrt(maxf(0.0, a * a - along * along))
	var foot := hip + way * far
	rig.aim(LEGS + i * 2, Basis(Quaternion(_bone[i * 2], (knee - hip).normalized())))
	rig.shift(LEGS + i * 2, hip - (HIPS[i % 3] as Vector3) * s)
	rig.aim(LEGS + i * 2 + 1, Basis(Quaternion(_bone[i * 2 + 1], (foot - knee).normalized())))
	rig.shift(LEGS + i * 2 + 1, knee - rest)
