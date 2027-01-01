class_name SmallCrabFigure
extends Rig
## A small crab that moves: one drawing on joints. `pose` says what it is doing and `play` adds a small thing on top for a
## moment. From that this works out where every part should be, eases it there, and puts the feet on the ground so that they
## stay where they were set down. Where the crab stands and which way it goes is somebody else's work (world/small_crabs.gd).
## "A" is the side at x below 0 and "B" the other, with the bigger claw.

enum { BODY, HEAD, SHELL, EYE_A, EYE_B, PUPIL_A, PUPIL_B, LID_A, LID_B, FEELER_A, FEELER_B, ARM_A, ARM_B, CLAW_A, CLAW_B, THUMB_A, THUMB_B, LEG }
## What is eased from one moment to the next. For a claw: how far out from the middle and how far up, first the arm and then
## the claw on it, and how far it is open. The second claw has the same five after the first.
enum { UP, BACK, PITCH, TWIST, ROLL, NOD, TILT, STALK, SPREAD, LOW, LIDS, WORRY, FEEL, WIDE, LEAN, TUCK, SPAN, OUT_A, LIFT_A, AIM_A, WRIST_A, OPEN_A, OUT_B, LIFT_B, AIM_B, WRIST_B, OPEN_B, MOVES }

const ARM := OUT_A
const PER_ARM := 5
const LASTS := {"wipe": 1.7, "snip": 0.9, "stretch": 2.0, "yawn": 2.4, "shrug": 1.0, "tap": 1.2, "listen": 1.8, "look_out": 2.2, "wave": 1.6, "nod": 0.9, "sniff": 1.5, "drum": 1.6,
	"startle": 1.5, "shake": 0.8, "bow": 1.4, "polish": 1.8, "wiggle": 1.3}
const SIPS := 1.6  ## A drink at a table, which is no habit and only done with a cup.
const STRIDE := 0.105  ## How far a foot goes ahead of and behind its own place, before SIZE.
const SHUT := deg_to_rad(SmallCrabModels.LID_OPEN + 33.0)  ## How far a lid turns to close.
const FLAT := -SmallCrabModels.LEAN

## What a mood adds to whatever it is doing, for the same moods that animals have (Face.MOODS). Its smile is painted on, so
## the eyes, lids, feelers and claws do the work.
const MOODS := {
	"glad": {UP: 0.014, LIDS: 0.30, FEEL: 0.25, TILT: 0.10},
	"curious": {UP: 0.018, LOW: -0.35, STALK: 0.08, TILT: 0.20, FEEL: 0.25, PITCH: 0.05},
	"wary": {BACK: -0.02, LOW: 0.25, LIDS: 0.30, FEEL: -0.15, TUCK: 0.06},
	"sad": {UP: -0.014, LOW: 0.40, LIDS: 0.42, WORRY: 0.34, FEEL: -0.35, NOD: 0.16},
	"cross": {LIDS: 0.40, WORRY: -0.34, PITCH: 0.05, FEEL: -0.20, LIFT_A: 0.16, LIFT_B: 0.16},
	"shy": {BACK: -0.025, LOW: 0.35, LIDS: 0.30, WORRY: 0.22, TILT: -0.14, TUCK: 0.08, OUT_A: -0.25, OUT_B: -0.25, LIFT_A: 0.16, LIFT_B: 0.16},
	"tired": {UP: -0.016, LOW: 0.45, LIDS: 0.62, FEEL: -0.25, NOD: 0.08},
	"surprised": {UP: 0.026, LOW: -0.60, FEEL: 0.45, BACK: -0.02, OUT_A: 0.30, OUT_B: 0.30, LIFT_A: 0.35, LIFT_B: 0.35, OPEN_A: 0.4, OPEN_B: 0.4},
	"proud": {UP: 0.028, PITCH: -0.09, LOW: -0.10, LIDS: 0.42, OUT_A: 0.35, OUT_B: 0.35},
}

var pose := ""
var mood := ""  ## One of MOODS, or "" for its usual self. It may be left on.
var talking := 0.0  ## Seconds it will go on saying something.
var since := 0.0  ## Seconds in this pose.
var joy := 0.0  ## Seconds left of hopping about.
var squash := 0.0  ## 1 at a landing or a touch, and down from there.
var walking := false
var airborne := false  ## In a hop or in somebody's hand.
var snug := false  ## On top of something small, with its feet together.
var sleepy := 0.0  ## How far its lids hang when nothing is going on, 0 to 1.
var perky := 0.0  ## How high it carries its eyes and itself.
var bouncy := 1.0
var calm := false  ## Less movement was asked for.
var mimic := 0  ## For the one that does as the big crab does: 1 it is walking, 2 it is drowsy.
var beat := 0.0  ## Counts the beats of whatever music it hears.
var tucked := -1.0  ## 0 is out of its shell and 1 is inside, or -1 to leave that to the pose.
var gaze := Vector3.INF  ## What it looks at, in the space it walks about in.
var scale_by := 1.0
var stand := 0.0  ## How far above its place it stands, as on a flat stone.
var dome := 0.0  ## How round the thing it stands on is: its feet go down this much a metre out, by the square.
var bare := false  ## Its shell has been left somewhere.

var look_paint: Material  ## What things of its own are drawn with.
var at_table := false  ## With a cup in its smaller claw. See sit_at_table().
var _set: Node3D  ## The cup, and the cushions it sits on.
var _now := PackedFloat32Array()
var _to := PackedFloat32Array()
var _quick := 9.0
var _side_yaw := 0.0
var _gaze := Vector2.ZERO  ## Where the head has got to: across and up.
var _eye := Vector2.ZERO
var _glance := Vector2.ZERO
var _glance_in := 1.0
var _blink := 2.0
var _doing := ""
var _did := 0.0
var _feet := PackedVector3Array()  ## In the space it walks about in.
var _from := PackedVector3Array()
var _step := PackedFloat32Array()  ## 0 to 1 through a step, and 1 for a foot that is down.
var _group := 0
var _was := Vector3.INF
var _was_yaw := 0.0
var _going := Vector3.ZERO
var _speed := 0.0
var _sway := Vector2.ZERO  ## How far the shell lags behind: forward and to the side.
var _sway_v := Vector2.ZERO
var _proud := false  ## Grand, with a claw to match.
var _room: Array[Vector3] = [Vector3.ONE, Vector3.ONE]  ## For each claw: how much of a move inwards and downwards it has room for, and how far out it goes to get past the eyes.
var _eyes: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _thumb_axis: Array[Vector3] = [Vector3.UP, Vector3.UP]  ## What each thumb opens round.
var _shell_seat := SmallCrabModels.SEAT
var _top := Transform3D.IDENTITY
static var _worn := {}
static var _tops := {}


func _init() -> void:
	super()
	_now.resize(MOVES)
	_to.resize(MOVES)
	_feet.resize(6)
	_from.resize(6)
	_step.resize(6)
	_step.fill(1.0)
	_blink = randf_range(0.5, 4.0)
	least = Outfit.FINE


## Gives it the body and shell of its kind and age. `borrowed` is another crab of the same age, whose shell it has on. `clothes` is what
## Wardrobe.on() gives.
func dress(look: Look, kind: String, age: String, shell: String, glaze: int, flower: Color, keeps := [], borrowed := {}, clothes := {}) -> void:
	material_override = look.joined
	look_paint = look.paint
	if not _shade:
		lighten_shadow()
	scale_by = SmallCrabModels.size_of(age)
	scale = Vector3.ONE * scale_by
	if names.is_empty():
		_make_joints()
	_hinge[HEAD] = SmallCrabModels.NECK
	_hinge[SHELL] = _shell_seat
	for i in 2:
		var s := i * 2.0 - 1.0
		_eyes[i] = SmallCrabModels.eye_at(kind, age, s)
		_hinge[EYE_A + i] = SmallCrabModels.stalk_at(age, s)
		_hinge[PUPIL_A + i] = _eyes[i]
		_hinge[LID_A + i] = _eyes[i]
		_hinge[FEELER_A + i] = SmallCrabModels.HEAD + Vector3(s * 0.12, 0.05, 0.09)
		_hinge[ARM_A + i] = SmallCrabModels.shoulder(s)
		_hinge[CLAW_A + i] = SmallCrabModels.wrist(age, s)
		var on := SmallCrabModels.claw_on(age, s)
		_hinge[THUMB_A + i] = on * Vector3(-s * 0.034, 0, 0.10)
		_proud = age == "grand"
		_room[i] = {"little": Vector3(0.60, 1.0, 0.88), "grown": Vector3(0.36, 0.8, 0.66), "grand": Vector3(0.0, 0.25, 0.50) if i == 1 else Vector3(0.36, 0.8, 0.50)}.get(age, Vector3.ONE)
		_thumb_axis[i] = on.basis.y.normalized()
	if not borrowed.is_empty():
		shell = borrowed.shell
		glaze = int(borrowed.glaze)
		keeps = borrowed.get("keeps", [])
	var shell_kind: String = borrowed.get("kind", kind)
	var key := "%s %s %s %s %d %s %s %s" % [kind, shell_kind, age, shell if age == "grand" else "", glaze, flower.to_html() if shell_kind == "garden" else "", keeps, clothes]
	if not _worn.has(key):
		if _worn.size() > 40:
			_worn.clear()
			_tops.clear()
		var on := SmallCrabModels.shell_mesh(shell_kind, age, shell, glaze, flower, keeps)
		wear([[on, "shell"]] + SmallCrabModels.parts(kind, age, shell, glaze, flower, keeps).slice(1) + Outfit.parts(SmallCrabModels.seats(kind, age), clothes))
		_worn[key] = mesh
		_tops[key] = _top_of(on)
	else:
		mesh = _worn[key]
		_shade.mesh = Look.shade_mesh(mesh)
		RenderingServer.skeleton_allocate_data(_bones, _parent.size())
		if is_inside_tree():
			RenderingServer.instance_attach_skeleton(get_instance(), _bones)
	_top = _tops[key]
	_stirred = true
	show_pose()


## The top of a shell on its own axis, at rest, for whatever is put on it.
static func _top_of(shell: Mesh) -> Transform3D:
	var seat := Transform3D(Basis(Vector3.RIGHT, SmallCrabModels.LEAN), SmallCrabModels.SEAT)
	var back := seat.affine_inverse()
	var points: PackedVector3Array = shell.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var high := 0.0
	for p in points:
		var at := back * p
		if Vector2(at.x, at.z).length() < 0.13:
			high = maxf(high, at.y)
	return seat * Transform3D(Basis.IDENTITY, Vector3(0, high, 0))


func _make_joints() -> void:
	joint("body", Vector3(0, 0.10, 0))
	joint("head", SmallCrabModels.NECK, "body")
	joint("shell", _shell_seat, "body")
	for part: Array in [["eye", "head"], ["pupil", "eye"], ["lid", "eye"], ["feeler", "head"], ["arm", "body"], ["claw", "arm"], ["thumb", "claw"]]:
		for side: String in ["_a", "_b"]:
			joint(part[0] + side, Vector3.ZERO, part[1] + (side if names.has(part[1] + side) else ""))
	for side: String in ["_a", "_b"]:
		for i in 3:
			joint("leg%d%s" % [i, side])


## Adds one of LASTS on top of what it is doing.
func play(what: String) -> void:
	if LASTS.has(what) or what == "sip":
		_doing = what
		_did = 0.0


func playing() -> String:
	return _doing


## All the way in, at once.
func shut() -> void:
	_now[TUCK] = 1.0


## Shuts its eyes for a moment.
func blink() -> void:
	_blink = 0.0


## A knock, as from landing: forwards and to the side.
func knock(by: Vector2) -> void:
	_sway_v += by


## Everything straight to where it should be, for a crab that has just been put here.
func settle(at: Vector3, yaw: float) -> void:
	_was = at
	_was_yaw = yaw
	var turned := Basis(Vector3.UP, yaw)
	for i in 6:
		_feet[i] = at + turned * _foot_rest(i)
		_step[i] = 1.0
	_aim_for(0.0)
	for i in MOVES:
		_now[i] = _to[i]


## Where one foot belongs, from the crab's own middle, at its real size.
func _foot_rest(i: int) -> Vector3:
	var at: Vector3 = SmallCrabModels.FEET[i % 3]
	var span := 1.0 + _now[SPAN]
	return Vector3((at.x if i >= 3 else -at.x) * span, 0.0, at.z * (0.6 + 0.4 * span)) * scale_by


# --- Every frame --------------------------------------------------------------------------------------------------


## `at` and `yaw` are where it stands and which way it faces, in the space it walks about in.
func step(dt: float, time: float, at: Vector3, yaw: float) -> void:
	since += dt
	talking = maxf(0.0, talking - dt)
	squash = move_toward(squash, 0.0, dt * 2.6)
	joy = move_toward(joy, 0.0, dt)
	if _was == Vector3.INF or at.distance_squared_to(_was) > 4.0:
		settle(at, yaw)
	_pace(dt, at, yaw)
	_aim_for(time)
	if _doing != "":
		_did += dt
		if _did >= LASTS.get(_doing, SIPS):
			_doing = ""
		else:
			_add(_doing, _did, sin(PI * _did / LASTS.get(_doing, SIPS)))
	var k := 1.0 - exp(-dt * _quick)
	for i in MOVES:
		_now[i] += (_to[i] - _now[i]) * k
	_lag(dt)
	_look_about(dt, at, yaw)
	_place(dt, at, yaw)
	show_pose()
	if at_table:
		_carry_cup()


## The same while nobody can see it: only the clocks go on.
func rest(dt: float, at: Vector3) -> void:
	since += dt
	squash = move_toward(squash, 0.0, dt * 2.6)
	joy = move_toward(joy, 0.0, dt)
	if _was != Vector3.INF and at.distance_squared_to(_was) > 0.01:
		_was = Vector3.INF


## How a shell lies when the crab is all the way in, for one of this size: from where it was drawn to the ground.
static func shut_shell(age: String) -> Transform3D:
	var on := Basis(Vector3.RIGHT, FLAT)
	return Transform3D(Basis.from_scale(Vector3.ONE * SmallCrabModels.size_of(age)), Vector3.ZERO) \
			* Transform3D(on, SmallCrabModels.SEAT + Vector3(0, -0.157, 0.03) - on * SmallCrabModels.SEAT)


func _pace(dt: float, at: Vector3, yaw: float) -> void:
	var gone := at - _was
	gone.y = 0.0
	var fast := gone / maxf(dt, 0.001)
	var turned := wrapf(yaw - _was_yaw, -PI, PI) / maxf(dt, 0.001)
	var ahead := Basis(Vector3.UP, yaw).z
	var was_going := _speed
	_going = _going.lerp(fast, 1.0 - exp(-dt * 14.0))
	_speed = _going.dot(ahead)
	_sway_v += Vector2(-(_speed - was_going) * 1.5, clampf(turned, -9.0, 9.0) * dt * 2.2)
	_was = at
	_was_yaw = yaw


## The shell sits loosely: it stays behind when the crab sets off, swings on when it stops, and settles.
func _lag(dt: float) -> void:
	var left := dt
	while left > 0.0:
		var bit := minf(left, 0.02)
		left -= bit
		_sway_v += (_sway * -210.0 - _sway_v * 9.0) * bit
		_sway += _sway_v * bit
	_sway = _sway.clamp(Vector2(-0.07, -0.09), Vector2(0.09, 0.09))


# --- What it is doing ---------------------------------------------------------------------------------------------


func _claw(i: int, out: float, lift: float, aim_out := 0.0, wrist := 0.0, open := 0.25) -> void:
	var c := ARM + i * PER_ARM
	_to[c] = out
	_to[c + 1] = lift
	_to[c + 2] = aim_out
	_to[c + 3] = wrist
	_to[c + 4] = open


func _claws(out: float, lift: float, aim_out := 0.0, wrist := 0.0, open := 0.25) -> void:
	_claw(0, out, lift, aim_out, wrist, open)
	_claw(1, out, lift, aim_out, wrist, open)


## A claw opening and closing, `n` to the second.
static func _snap(t: float, n: float) -> float:
	return maxf(0.0, sin(t * TAU * n))


## Where everything should be for this pose at this moment.
func _aim_for(t: float) -> void:
	var q := since
	var breath := sin(t * 1.9)
	_quick = 9.0
	_to.fill(0.0)
	_to[UP] = 0.003 * breath + 0.012 * perky
	_to[STALK] = 0.02 * breath
	_to[LOW] = 0.22 - 0.22 * perky + 0.2 * sleepy
	_to[LIDS] = 0.42 * sleepy
	_to[FEEL] = 0.10 * sin(t * 1.3)
	_to[WIDE] = 0.10 * sin(t * 0.9 + 1.0)
	_claws(0.0, 0.02 * breath)
	if walking:
		_walk(t)
	elif airborne and pose != "held":
		_to[SPAN] = -0.10
		_to[PITCH] = -0.08
		_to[FEEL] = 0.35
		_claws(0.35, 0.45, 0.2, 0.2, 0.7)
	elif at_table:
		_claw(0, 0.10, 0.20 + 0.01 * breath, -0.10, 0.10, 0.10)
		_claw(1, -0.20, 0.02 * breath, -0.1, 0.0, 0.10)
	else:
		_hold(t, q)
	if snug or at_table:
		_to[SPAN] -= 0.24
	if joy > 0.0:
		_to[LIDS] = maxf(_to[LIDS], 0.62) if fmod(joy, 1.3) > 0.45 else 0.0
		_to[LOW] = 0.0
		_to[ROLL] += 0.10 * sin(joy * 8.5)
		_to[FEEL] = 0.4
		_claw(0, 0.75, 0.70 + 0.2 * sin(joy * 17.0), 0.2, 0.35, _snap(joy, 2.7))
		_claw(1, 0.75, 0.70 - 0.2 * sin(joy * 17.0), 0.2, 0.35, _snap(joy + 0.2, 2.7))
	if pose not in ["nap", "heap", "hide"]:
		var felt: Dictionary = MOODS.get(mood, {})
		for part: int in felt:
			_to[part] += felt[part]
		if talking > 0.0:  # It talks with its claws, one and then the other, and nods along.
			var word := maxf(0.0, sin(t * 9.0)) * (0.6 + 0.4 * sin(t * 2.3))
			_to[NOD] += 0.09 * word
			_to[UP] += 0.008 * word
			_to[FEEL] += 0.16 * sin(t * 6.0)
			var side := ARM + PER_ARM * (int(t * 0.8) % 2)
			_to[side + 1] += 0.22 + 0.20 * word
			_to[side + 4] += 0.45 * word
	if tucked >= 0.0:
		_to[TUCK] = tucked
		_quick = maxf(_quick, 16.0)


func _walk(t: float) -> void:
	_to[ROLL] = 0.055 * bouncy * sin(t * 13.0)
	_to[UP] = (0.014 + 0.012 * absf(sin(t * 13.0))) * bouncy
	_to[PITCH] = 0.05
	_to[FEEL] = 0.12 + 0.14 * sin(t * 6.5)
	_to[STALK] = 0.07 * sin(t * 13.0 + 0.8) * bouncy
	_claws(0.06, 0.16 + 0.05 * sin(t * 13.0), 0.0, 0.1, 0.2)


func _hold(t: float, q: float) -> void:
	match pose:
		"nap", "heap":
			_doze(t)
			_to[TILT] = 0.14 if pose == "heap" else 0.06
		"hide":
			_to[TUCK] = 1.0
		"peep":  # Out as far as the eyes, looking to one side and then the other.
			_to[TUCK] = 0.28 + 0.02 * sin(t * 1.4)
			_side_yaw = 0.5 * signf(sin(q * 1.7))
			_to[WORRY] = 0.18
		"shy":
			_to[BACK] = -0.035
			_to[TUCK] = 0.16
			_to[PITCH] = -0.06
			_to[LOW] = 0.55
			_to[WORRY] = 0.26
			_claws(-0.32, 0.30, -0.15, 0.35, 0.0)
		"dig":  # Both claws in turn, throwing it out behind.
			_quick = 16.0
			var a := sin(t * 9.0)
			_to[PITCH] = 0.17
			_to[ROLL] = 0.06 * a
			_to[NOD] = 0.20
			_to[UP] = 0.018
			_claw(0, 0.10 + 0.25 * maxf(0.0, a), -0.22 + 0.42 * a, 0.0, -0.10, 0.0)
			_claw(1, 0.10 + 0.25 * maxf(0.0, -a), -0.16 - 0.36 * a, 0.0, -0.05, 0.0)
		"saw":  # To and fro with the whole of itself, and both claws on the wood.
			_quick = 14.0
			var a := sin(t * 5.2)
			_to[LEAN] = 0.05 * a
			_to[PITCH] = 0.06 + 0.07 * a
			_to[NOD] = 0.10
			_to[LOW] = 0.15
			_claws(-0.10 + 0.05 * a, 0.40, 0.18 * a, 0.10, 0.6)
		"lean":  # Into a wind that only it can feel.
			_to[ROLL] = 0.11 + 0.035 * sin(t * 1.3) + 0.015 * sin(t * 4.1)
			_to[SPREAD] = -0.16 + 0.05 * sin(t * 3.1)
			_to[LIDS] = 0.55
			_to[TILT] = 0.12
			_to[WIDE] = 0.3 * sin(t * 5.0)
			_claws(0.15, 0.25, 0.0, 0.1)
		"tip":  # As one lifts a hat: a bow, and the claw goes up to the rim.
			var k := sin(clampf(q / 1.9, 0.0, 1.0) * PI)
			_to[PITCH] = 0.24 * k
			_to[LEAN] = 0.05 * k
			_to[NOD] = 0.04 * k
			_to[LIDS] = 0.75 * k
			_claw(1, 0.95 * k, 0.55 * k, 0.0, 0.35 * k, 0.2)
			_claw(0, -0.1 * k, 0.1 * k)
		"sway":
			var a := sin(t * 2.6)
			_to[ROLL] = 0.13 * a
			_to[SPREAD] = -0.12 * a
			_to[LIDS] = 0.5
			_to[TILT] = -0.10 * a
			_to[UP] = 0.025 + 0.012 * absf(a)
			_claw(0, 0.25, 0.42 + 0.30 * a, 0.1, 0.2, 0.3)
			_claw(1, 0.25, 0.42 - 0.30 * a, 0.1, 0.2, 0.3)
		"peer":  # Up on its toes with its eyes out, to see what you have.
			var k := 0.5 + 0.5 * sin(t * 1.4)
			_to[UP] = 0.022 + 0.016 * k
			_to[PITCH] = 0.10 * k
			_to[LOW] = -0.42
			_to[STALK] = 0.12 * k
			_to[TILT] = 0.16 * signf(sin(t * 0.7))
			_to[FEEL] = 0.28
			_claws(-0.05, 0.22 + 0.10 * k, 0.0, 0.2, 0.15)
		"point":  # The big claw goes up to the star it means.
			_to[PITCH] = -0.17
			_to[NOD] = -0.14
			_to[LOW] = -0.3
			_side_yaw = -0.12
			_claw(1, 0.18 + 0.05 * sin(t * 1.5), 1.02 + 0.05 * sin(t * 1.5), 0.32, 0.30, 0.55 + 0.35 * _snap(q, 0.4))
			_claw(0, 0.05, 0.05)
		"proud":  # Tall, with the claws on its hips.
			_to[UP] = 0.034
			_to[PITCH] = -0.09
			_to[LOW] = -0.12
			_to[LIDS] = 0.45 + 0.35 * maxf(0.0, sin(t * 0.8))
			_to[SPREAD] = 0.06
			_claws(0.62, 0.14, -0.50, -0.1, 0.1)
		"count":  # A touch for each, from one end of the row to the other.
			var n := fposmod(q * 0.9, 5.0)
			var touch := sin(fposmod(n, 1.0) * PI) if n < 4.0 else 0.0
			var across := lerpf(0.42, -0.42, clampf(floorf(n) / 3.0, 0.0, 1.0))
			_to[NOD] = 0.16
			_to[PITCH] = 0.05
			_side_yaw = across if n < 4.0 else 0.0
			_claw(1, across * 0.55 + 0.05, 0.30 - 0.44 * touch, across * 0.5, -0.05, 0.0)
			_claw(0, 0.10, 0.12)
		"try":  # A wriggle to see how it sits, then a look up at it.
			var wriggle := float(fmod(q, 3.0) < 1.4)
			_to[ROLL] = 0.09 * sin(q * 9.0) * wriggle
			_to[TWIST] = 0.07 * sin(q * 7.0) * wriggle
			_to[NOD] = -0.04 - 0.05 * (1.0 - wriggle)
			_to[UP] = 0.02
			_to[LOW] = 0.1
			_claws(0.45, 0.55 * (1.0 - wriggle) + 0.2, 0.1, 0.3, 0.2)
		"copy":  # Whatever the big one does, a moment later.
			if mimic == 1:
				var a := sin((t - 1.0) * 5.0)
				_to[UP] = 0.028 * maxf(0.0, a) + 0.01
				_to[ROLL] = 0.07 * a
				_claws(0.2, 0.25 + 0.2 * a, 0.0, 0.1, 0.3)
			elif mimic == 2:
				_doze(t)
			else:  # Slow and important, as it thinks giants are.
				_to[UP] = 0.02 + 0.012 * sin(t * 0.8)
				_to[NOD] = 0.07 * sin(t * 0.8)
				_to[LIDS] = 0.35
				_claws(0.30, 0.18 + 0.08 * sin(t * 0.8), -0.1, 0.0, 0.3 + 0.3 * sin(t * 0.5))
		"play":  # Both claws drum the tune.
			_quick = 18.0
			var a := sin(q * TAU / 0.96)
			_to[ROLL] = 0.06 * a
			_to[LIDS] = 0.5
			_to[TILT] = 0.10 * a
			_to[UP] = 0.02
			_claw(0, 0.12, 0.20 + 0.32 * sin(q * TAU / 0.48), 0.0, 0.0, 0.0)
			_claw(1, 0.12, 0.20 - 0.26 * sin(q * TAU / 0.48), 0.0, 0.0, 0.0)
		"dance":
			_quick = 14.0
			var a := sin(beat * PI)
			_to[UP] = 0.012 + 0.034 * absf(a)
			_to[ROLL] = 0.12 * a
			_to[TWIST] = 0.16 * sin(beat * PI * 0.5)
			_to[SPREAD] = -0.10 * a
			_to[LIDS] = 0.55 if fmod(beat, 8.0) > 4.0 else 0.0
			_claw(0, 0.85, 0.58 + 0.30 * a, 0.2, 0.3, _snap(beat, 0.5))
			_claw(1, 0.85, 0.58 - 0.30 * a, 0.2, 0.3, _snap(beat + 1.0, 0.5))
		"held":  # Feet looking for the ground.
			_quick = 13.0
			_to[ROLL] = 0.09 * sin(t * 5.0)
			_to[SPAN] = -0.12
			_to[LOW] = -0.2
			_to[FEEL] = 0.3
			_claws(0.45, 0.55 + 0.12 * sin(t * 8.0), 0.2, 0.2, 0.4)
		"wait":  # Settled, with one claw tapping.
			_to[UP] = -0.022
			_to[LOW] = 0.3
			_to[NOD] = -0.05
			_to[LIDS] = 0.25
			_claw(0, -0.22, 0.02, -0.2, 0.0, 0.0)
			_claw(1, -0.05, 0.16 * _snap(q, 1.1) * float(fmod(q, 5.0) < 2.0), 0.0, -0.05, 0.1)
		"glint":  # Turns its shell a little this way and that, until the light is on it.
			_to[TWIST] = 0.30 * sin(q * 0.9)
			_to[ROLL] = 0.09 * sin(q * 0.9 + 0.8)
			_to[UP] = 0.024
			_to[LIDS] = 0.4
			_claws(0.35, 0.10, -0.3, 0.0, 0.1)
		"back":  # Going backwards into somebody it is fond of.
			_to[PITCH] = 0.07
			_to[ROLL] = 0.10 * sin(t * 6.0) * float(fmod(q, 3.2) < 1.3)
			_to[LIDS] = 0.7
			_to[LOW] = 0.4
			_claws(-0.25, 0.10, -0.2, 0.1, 0.0)
		"eat":  # One claw and then the other to the mouth.
			var a := sin(t * 5.0)
			_to[NOD] = 0.10 + 0.04 * a
			_to[LIDS] = 0.55 if fmod(q, 1.6) < 0.8 else 0.15
			_claw(0, -0.30 + 0.10 * maxf(0.0, a), 0.20 + 0.12 * a, -0.25, 0.25, 0.45 * maxf(0.0, -a))
			_claw(1, -0.24 + 0.10 * maxf(0.0, -a), 0.18 - 0.12 * a, -0.15, 0.20, 0.45 * maxf(0.0, a))
		"greet":  # Nose to nose, and the feelers do the talking.
			_to[PITCH] = 0.05
			_to[BACK] = 0.018 + 0.012 * sin(t * 3.0)
			_to[LOW] = 0.1
			_to[TILT] = 0.12 * sin(t * 1.7)
			_to[FEEL] = -0.32 + 0.30 * sin(t * 11.0)
			_to[WIDE] = -0.30 + 0.25 * sin(t * 7.0)
			_claws(0.42, 0.06, 0.15, 0.0, 0.1)
		"finger":  # Up against the hand that pats it.
			_to[UP] = 0.026
			_to[PITCH] = -0.13
			_to[ROLL] = 0.10 * sin(t * 2.4)
			_to[TILT] = 0.22 * sin(t * 2.4 - 0.5)
			_to[LIDS] = 1.0
			_to[LOW] = 0.55
			_claws(-0.10, 0.22, -0.1, 0.2, 0.1)
		"foot":  # Its claws up on the toe of your shoe, looking up at you.
			_to[PITCH] = -0.16
			_to[NOD] = -0.08
			_to[UP] = 0.018
			_to[LOW] = -0.2
			_to[LIDS] = 0.55 + 0.45 * float(fmod(q, 4.0) > 2.6)
			_to[TILT] = 0.10 * sin(t * 1.1)
			_claws(-0.05, 0.20, -0.1, 0.0, 0.1)
		"offer", "pour":  # Holds something out to you, or a watering can over a plant.
			_to[UP] = 0.02
			_to[PITCH] = -0.05
			_to[LOW] = -0.25
			_claws(-0.22, 0.42 + 0.04 * sin(t * 3.0), 0.15, 0.15, 0.6)
		"admire":  # Looks itself over, first one side and then the other.
			var a := signf(sin(q * 1.9)) if q < 5.0 else 0.0
			_side_yaw = 1.15 * a
			_to[TWIST] = -0.12 * a
			_to[UP] = 0.026
			_to[LOW] = -0.35
			_to[TILT] = -0.12 * a
			_claw(0, 0.45, 0.30 + 0.35 * float(a < 0.0), 0.1, 0.2, 0.5)
			_claw(1, 0.45, 0.30 + 0.35 * float(a > 0.0), 0.1, 0.2, 0.5)
		"grow":  # Shut in, and the shell rocks from what is going on inside.
			_to[TUCK] = 1.0
			var k := smoothstep(0.4, 2.4, q)
			_quick = 20.0
			_to[ROLL] = 0.17 * k * sin(q * (9.0 + 4.0 * k))
			_to[PITCH] = 0.07 * k * sin(q * 13.0)
		"climb":
			_to[PITCH] = -0.12
			_to[UP] = 0.02
			_to[SPAN] = -0.12
			_to[LOW] = -0.3
			_claws(0.15, 0.10, 0.0, -0.1, 0.4)
		"slide":  # Leaning back with everything up.
			_to[PITCH] = -0.12
			_to[SPAN] = -0.16
			_to[LOW] = -0.3
			_to[FEEL] = 0.45
			_claws(0.5, 0.85, 0.2, 0.3, 0.8)


func _doze(t: float) -> void:
	_quick = 5.0
	_to[UP] = -0.033 + 0.006 * sin(t * 1.1)
	_to[PITCH] = 0.03 + 0.02 * sin(t * 1.1)
	_to[NOD] = 0.17
	_to[LOW] = 0.92
	_to[STALK] = 0.12
	_to[LIDS] = 1.0
	_to[FEEL] = -0.42
	_to[SPAN] = -0.10
	_claws(-0.28, -0.02, -0.22, 0.0, 0.0)


## At a table with a cup, or up again. Whoever brings it there puts it on the chair: AtTable.seat_height(crab). Only a little
## one fits on a chair with its shell. The others have cushions beside the table: AtTable.on_chair(crab).
func sit_at_table(on: bool) -> void:
	if on == at_table:
		return
	at_table = on
	if on:
		_set = AtTable.set_for_crab(self)
		add_child(_set)
	else:
		_set.queue_free()
		_set = null


## A drink from its cup. It ends as it began, and nothing moves with less movement on.
func sip() -> void:
	if at_table and _doing != "sip" and not calm:
		play("sip")


func _carry_cup() -> void:
	var at := of(CLAW_A) * (_hinge[CLAW_A] + Vector3(0.055, 0.03, 0.17))
	var k := smoothstep(0.7, 1.0, sin(PI * _did / SIPS)) if _doing == "sip" else 0.0
	var cup: Node3D = _set.get_child(0)
	cup.transform = Transform3D(Basis(Vector3.RIGHT, -0.5 * k).scaled(cup.scale), at)


## A small habit on top of the rest: `k` rises to 1 and falls again.
func _add(what: String, q: float, k: float) -> void:
	_quick = maxf(_quick, 13.0)
	match what:
		"wipe":  # Over one eye, which it shuts.
			_claw(0, 0.0, 1.04 * k, -0.06 * k + 0.08 * sin(q * 12.0), 0.35 * k, 0.0)
			_to[TILT] += -0.16 * k
			_to[LOW] = maxf(_to[LOW], 0.55 * k)
			_to[LIDS] = maxf(_to[LIDS], minf(1.0, k * 1.6))
		"sip":  # Up to its mouth, eyes half shut.
			var up := smoothstep(0.0, 0.75, k)
			_claw(0, lerpf(0.10, 0.0, up), lerpf(0.20, 0.45, up), lerpf(-0.10, -0.4, up), lerpf(0.10, 0.3, up), 0.10)
			_to[LIDS] = maxf(_to[LIDS], 0.55 * up)
			_to[TILT] += 0.10 * up
		"snip": _claw(1, 0.10 * k, 0.45 * k, 0.0, 0.2 * k, _snap(q, 2.4))
		"stretch":
			_to[UP] += 0.055 * k
			_to[SPAN] += 0.07 * k
			_to[PITCH] += -0.09 * k
			_to[LOW] = lerpf(_to[LOW], -0.5, k)
			_to[LIDS] = maxf(_to[LIDS], 0.8 * k)
			_claws(0.75 * k, 0.55 * k, 0.2 * k, 0.2 * k, k)
		"yawn":
			_to[PITCH] += -0.13 * k
			_to[LIDS] = maxf(_to[LIDS], minf(1.0, 1.5 * k))
			_to[LOW] = lerpf(_to[LOW], 0.1, k)
			_claws(0.45 * k, 0.80 * k, 0.1, 0.3 * k, k)
			_to[ROLL] += 0.05 * sin(q * 5.0) * k
		"shrug":
			_to[ROLL] += 0.09 * sin(q * 22.0) * k
			_sway_v.y += 0.10 * sin(q * 22.0) * k
		"tap": _claw(1, 0.0, 0.16 * absf(sin(q * 9.0)) * k, 0.0, 0.0, 0.0)
		"listen":
			_to[TILT] += 0.22 * k
			_to[SPREAD] += 0.12 * k
			_to[FEEL] = 0.42 * k
			_to[LOW] = lerpf(_to[LOW], -0.3, k)
		"look_out":
			_to[LOW] = lerpf(_to[LOW], -0.75, k)
			_to[UP] += 0.03 * k
			_side_yaw = 0.75 * signf(sin(q * 3.0))
		"wave": _claw(1, 0.85 * k + 0.12 * sin(q * 9.0) * k, 0.76 * k, 0.15, 0.3 * k, 0.5)
		"nod": _to[NOD] += 0.16 * sin(q * 14.0) * k
		"sniff":
			_to[PITCH] += 0.08 * k
			_to[NOD] += 0.10 * k
			_to[FEEL] = (-0.45 + 0.22 * sin(q * 15.0)) * k
			_to[WIDE] = 0.2 * sin(q * 9.0) * k
		"drum":
			_claw(0, 0.0, 0.17 * absf(sin(q * 8.0)) * k, 0.0, 0.0, 0.0)
			_claw(1, 0.0, 0.17 * absf(cos(q * 8.0)) * k, 0.0, 0.0, 0.0)
		"startle":
			_to[TUCK] = maxf(_to[TUCK], 0.75 * smoothstep(0.0, 0.12, q) * smoothstep(1.5, 0.7, q))
		"shake":
			_to[TWIST] += 0.10 * sin(q * 24.0) * k
			_to[LIDS] = maxf(_to[LIDS], 0.9 * k)
		"bow":
			_to[PITCH] += 0.17 * k
			_to[LIDS] = maxf(_to[LIDS], 0.8 * k)
			_claw(1, -0.30 * k, 0.12 * k, -0.25 * k, 0.1, 0.0)
			_claw(0, 0.62 * k, 0.15 * k, 0.1, 0.0, 0.2)
		"polish":  # A claw back over its own shell, and a look to see if it helped.
			_claw(1, 1.15 * k, 0.60 * k + 0.10 * sin(q * 14.0) * k, 0.75 * k, 0.2 * k, 0.0)
			_side_yaw = 0.95 * k
			_to[TWIST] += -0.10 * k
		"wiggle":
			_to[ROLL] += 0.08 * sin(q * 15.0) * k
			_to[TWIST] += 0.09 * sin(q * 15.0 + 1.0) * k


# --- Eyes ---------------------------------------------------------------------------------------------------------


## The eyes go first, and the head comes after them.
func _look_about(dt: float, at: Vector3, yaw: float) -> void:
	_blink -= dt
	if _blink < -0.22:
		_blink = randf_range(2.2, 6.5) if randf() < 0.85 else 0.12
	_glance_in -= dt
	if _glance_in <= 0.0:
		_glance_in = randf_range(0.8, 3.4)
		_glance = Vector2(randf_range(-0.55, 0.55), randf_range(-0.22, 0.25)) if randf() < 0.6 else Vector2.ZERO
	var to := _glance
	if gaze != Vector3.INF and not walking:
		var d := gaze - at
		var flat := Vector2(d.x, d.z).length()
		if flat > 0.02:
			to = Vector2(wrapf(atan2(d.x, d.z) - yaw, -PI, PI), atan2(d.y - 0.42 * scale_by, flat))
			if absf(to.x) > 1.9:  # Behind it. No neck goes that far.
				to = _glance
			else:
				to += _glance * 0.12
	if _side_yaw != 0.0:
		to = Vector2(_side_yaw, -0.05)
		_side_yaw = 0.0
	to = to.clamp(Vector2(-1.15, -0.7), Vector2(1.15, 0.8))
	_gaze = _gaze.lerp(Vector2(clampf(to.x * 0.62, -0.60, 0.60), clampf(to.y * 0.45, -0.18, 0.20)), 1.0 - exp(-dt * 6.0))
	_eye = _eye.lerp((to - _gaze).clamp(Vector2(-0.50, -0.40), Vector2(0.50, 0.40)), 1.0 - exp(-dt * 20.0))


# --- Where everything goes ----------------------------------------------------------------------------------------


func _place(dt: float, at: Vector3, yaw: float) -> void:
	var tuck := clampf(_now[TUCK], 0.0, 1.0)
	# Claws are the last to go in and the first to come out, and the shell comes down over the rest.
	var claws_in := smoothstep(0.55, 0.98, tuck)
	var head_in := smoothstep(0.08, 0.62, tuck)
	var legs_in := smoothstep(0.0, 0.55, tuck)
	var down := smoothstep(0.42, 1.0, tuck)
	var out := 1.0 - tuck * 0.8
	var hop := 0.0
	if joy > 0.0 and not calm:
		hop = absf(sin(joy * 8.5)) * 0.15 * bouncy
	position.y = hop + stand
	var squeeze := 0.16 * sin(squash * PI) * squash
	turn(BODY, Vector3(_now[PITCH], _now[TWIST], _now[ROLL]))
	shift(BODY, Vector3(0, _now[UP] - 0.035 * legs_in - 0.05 * squeeze, _now[BACK]))
	stretch(BODY, Vector3(1.0 + squeeze * 0.4, 1.0 - squeeze, 1.0 + squeeze * 0.4))
	# The shell.
	aim(SHELL, Basis.from_euler(Vector3(FLAT * down + _now[LEAN] + _sway.x * out, 0.0, _sway.y * out)))
	shift(SHELL, Vector3(0, -0.118 * down - 0.004 * tuck, 0.03 * down))
	stretch(SHELL, Vector3.ZERO if bare else Vector3.ONE)
	# The head and what is on it.
	var small := 1.0 - 0.42 * head_in
	turn(HEAD, Vector3(_now[NOD] - _gaze.y, _gaze.x * (1.0 - head_in * 0.5), _now[TILT]))
	shift(HEAD, Vector3(0, -0.050, -0.17) * head_in)
	stretch(HEAD, Vector3.ONE * small if tuck < 0.985 else Vector3.ZERO)
	var shut := clampf(_now[LIDS], 0.0, 1.0)
	if _blink < 0.0:
		shut = maxf(shut, sin(clampf(-_blink / 0.22, 0.0, 1.0) * PI) * 1.3)
	shut = clampf(maxf(shut, smoothstep(0.52, 0.7, tuck)), 0.0, 1.0)
	for i in 2:
		var s := i * 2.0 - 1.0
		var low := _now[LOW]
		turn(EYE_A + i, Vector3(_now[STALK] + 0.17 * maxf(low, 0.0), 0.0, -s * 0.05 * low + _now[SPREAD]))
		shift(EYE_A + i, Vector3(0, -0.055 * low - 0.075 * head_in, 0.012 * maxf(low, 0.0) + 0.05 * head_in))
		turn(PUPIL_A + i, Vector3(-_eye.y, _eye.x, 0.0))
		stretch(PUPIL_A + i, Vector3.ONE * (1.0 - 0.10 * smoothstep(0.55, 0.85, shut)))  # Under the lid, which is not perfectly round.
		turn(LID_A + i, Vector3(SHUT * shut, 0.0, s * _now[WORRY]))
		turn(FEELER_A + i, Vector3(-_now[FEEL], s * _now[WIDE] * 0.6, s * _now[WIDE] * 0.5))
		_place_claw(i, s, claws_in, head_in)
	_place_legs(dt, at, yaw, legs_in, hop)


func _place_claw(i: int, s: float, claws_in: float, head_in: float) -> void:
	var c := ARM + i * PER_ARM
	var here := 1.0 - claws_in
	var room := _room[i]
	var lift := _now[c + 1]
	if lift < 0.0:
		lift = maxf(lift * room.y, -0.16)
	elif _proud and i == 1:  # So big that it would knock on its own shell.
		lift = minf(lift, 0.54)
	# A claw going up goes round the eyes, and a big one cannot come as far in.
	var out := maxf(_now[c] if _now[c] > 0.0 else _now[c] * room.x, room.z * smoothstep(0.15, 0.6, lift))
	if _proud:
		out = minf(out, 0.47)
	var aim_out := _now[c + 2] if _now[c + 2] > 0.0 else _now[c + 2] * maxf(room.x, 0.55 * smoothstep(0.1, 0.6, _now[c]))
	turn(ARM_A + i, Vector3(-lift * here, s * out * here - s * 0.25 * claws_in, 0.0))
	shift(ARM_A + i, Vector3(-s * 0.05, -0.02, -0.075) * head_in + Vector3(-s * 0.02, -0.01, -0.13) * claws_in
			+ (Vector3(0, 0, 0.06 * maxf(lift, 0.0)) if _proud else Vector3.ZERO))
	stretch(ARM_A + i, Vector3.ONE * (1.0 - 0.45 * claws_in) if claws_in < 0.98 else Vector3.ZERO)
	turn(CLAW_A + i, Vector3(-_now[c + 3] * here, s * aim_out * here, 0.0))
	# The thumb turns in the claw's own plane.
	aim(THUMB_A + i, Basis(_thumb_axis[i], s * 0.62 * clampf(_now[c + 4], 0.0, 1.0)))


## Feet on the ground stay where they are while the crab moves on, and come after it three at a time.
func _place_legs(dt: float, at: Vector3, yaw: float, legs_in: float, hop: float) -> void:
	var turned := Basis(Vector3.UP, yaw)
	var back := turned.transposed()
	var body := bent(BODY)
	var gone := _going.length()
	var reach := STRIDE * scale_by
	var up := airborne or hop > 0.012 or legs_in > 0.4
	var ahead := _going.normalized() * reach * minf(1.0, gone * 1.6) if gone > 0.05 else Vector3.ZERO
	var pace := dt * (gone / (reach * 1.7) + 4.5)
	if not up:
		var busy := false
		for i in 6:
			if _step[i] < 1.0:
				busy = true
		if not busy:
			var worst := 0.0
			for g in 2:
				for i in 6:
					if _set_of(i) == g:
						var off := (at + turned * _foot_rest(i) - _feet[i]).length_squared()
						if off > worst:
							worst = off
							_group = g
			if worst > (reach * reach * 0.72 if gone > 0.05 else 0.0006 * scale_by):
				for i in 6:
					if _set_of(i) == _group:
						_step[i] = 0.0
						_from[i] = _feet[i]
	for i in 6:
		var rest := _foot_rest(i)
		var foot: Vector3
		if up:
			var kick := 0.035 * sin(_did * 20.0 + since * 9.0 + i * 2.1) if pose == "held" else 0.0
			foot = rest / scale_by * (1.0 - 0.5 * legs_in) + Vector3(0, -minf(0.03, hop / scale_by) + kick, 0) * (1.0 - legs_in)
			_feet[i] = at + turned * rest
			_step[i] = 1.0
		else:
			var lift := 0.0
			if _step[i] < 1.0:
				_step[i] = minf(1.0, _step[i] + pace)
				_feet[i] = _from[i].lerp(at + turned * rest + ahead, _step[i])
				lift = sin(_step[i] * PI) * (0.055 if gone > 0.05 else 0.03)
			foot = back * (_feet[i] - at) / scale_by
			foot.y = lift - dome * scale_by * (foot.x * foot.x + foot.z * foot.z)
		_place_leg(i, body, foot, legs_in)


## The feet that step together: two on one side and one on the other.
static func _set_of(i: int) -> int:
	return (i % 3 + i / 3) % 2


## Leans a leg from its hip to its foot. What is further out goes along more, so the knee comes up with the foot.
func _place_leg(i: int, body: Transform3D, foot: Vector3, legs_in: float) -> void:
	var side := -1.0 if i < 3 else 1.0
	var hip: Vector3 = SmallCrabModels.HIPS[i % 3] * Vector3(side, 1, 1)
	var rest: Vector3 = SmallCrabModels.FEET[i % 3] * Vector3(side, 1, 1) - hip
	var here := body * hip
	var by := (foot - here).limit_length(0.44) - rest
	var along := Vector2(rest.x, rest.z)
	along /= along.length_squared()
	var fit := Basis(Vector3.RIGHT + by * along.x, Vector3.UP, Vector3.BACK + by * along.y)
	if legs_in > 0.0:
		fit = fit.scaled(Vector3.ONE * (1.0 - legs_in * 0.96)) if legs_in < 0.98 else Basis.from_scale(Vector3.ZERO)
	place(LEG + i, Transform3D(fit, here - fit * hip))


# --- For everybody else -------------------------------------------------------------------------------------------


## How far off the ground it is, as in a hop of joy.
func lifted() -> float:
	return position.y - stand


## Where its shell is now, in its own space. For leaving it behind.
func shell_place() -> Transform3D:
	return of(SHELL)


## The top of its shell now, in the space it walks about in.
func top() -> Transform3D:
	return transform * of(SHELL) * _top


## Between its eyes, in the world.
func face() -> Vector3:
	return spot(HEAD, SmallCrabModels.HEAD + Vector3(0, 0.1, 0.1))


## Where the big claw is, in the world.
func claw() -> Vector3:
	return spot(CLAW_B, _hinge[CLAW_B] + Vector3(0, 0, 0.1))
