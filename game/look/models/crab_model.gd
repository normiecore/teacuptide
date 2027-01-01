class_name CrabModel
extends Node3D
## The crab. Feet are planted in the world and the legs are solved to reach them, so each step is a real footfall.
## It works in its own small units and is scaled up by SIZE. The home sits on `back`, in metres.
## The shell is one drawing. The head with everything on it is a second and the limbs are a third, each on joints
## (look/rig.gd). What the parts look like is in crab_parts.gd, and what it feels like doing is in play/crab_moods.gd.

const SIZE := 1.5
const FLOOR := -4.0 / SIZE  ## Sea floor under the crab.
const THIGH := 4.3
const SHIN := 3.55
const TOE := 2.1
const UPPER := 2.5
const FORE := 1.9
const CLAWS := [1.0, 1.32]  ## How big each claw is. The player rides on the smaller one.
const HOMES := [Vector3(6.0, 0, 8.0), Vector3(-6.0, 0, 8.0), Vector3(7.9, 0, 5.3), Vector3(-7.9, 0, 5.3), Vector3(7.6, 0, 2.3), Vector3(-7.6, 0, 2.3)]
const HIPS := [Vector3(1.8, 2.2, 4.4), Vector3(-1.8, 2.2, 4.4), Vector3(2.2, 1.8, 4.3), Vector3(-2.2, 1.8, 4.3), Vector3(2.5, 1.5, 4.3), Vector3(-2.5, 1.5, 4.3)]  ## Inside the opening of the shell. Its lip reaches 4.2 to the side and 3.75 forward.
const AHEAD := [0.2, 0.5, 0.9]  ## How far forward the knees of each pair bend, to come round the lip and not through it.
const PHASES := [0.0, 0.5, 0.67, 0.17, 0.33, 0.83]
const EYE_REST := Vector3(0.88, 3.1, 1.12)  ## Where an eye was drawn, from the middle of the head.
const HEAD_AT := Vector3(0, 2.7, 3.7)
const ASIDE_BY := 0.36  ## How much of raising a claw has gone by when the feeler on that side is out of the way.
const ROOM := Vector2(1.5, 0.6)  ## How far a feeler swings in, and down, for a raised claw.
const SHUT := -0.42  ## Where the two lids meet, as an angle below the middle of the eye.

## What each feeling does to the face. How high the edges of the upper and the lower lid are, as angles from the middle of
## the eye; how far the outer corners of the eyes droop; brows up and brows aslant; the smile; how open the mouth is; how
## wide the pupils are; and how much the feelers perk up.
enum { TOP, LOW, DROOP, BROW, SLANT, SMILE, OPEN, WIDE, PERK }
const FEELINGS := {
	"content": [0.80, -1.02, 0.06, 0.0, 0.05, 0.17, 0.0, 1.0, 0.0],
	"curious": [1.06, -1.18, 0.0, 0.26, 0.02, 0.10, 0.10, 1.05, 0.6],
	"sleepy": [0.24, -0.82, 0.12, -0.12, 0.14, 0.10, 0.0, 0.95, -0.6],
	"delighted": [0.86, -0.42, 0.05, 0.26, 0.12, 0.22, 0.44, 1.20, 0.5],
	"wincing": [0.02, -0.34, -0.20, -0.16, -0.24, -0.10, 0.0, 0.86, -0.3],
	"blissful": [0.16, -0.50, 0.12, 0.06, 0.12, 0.24, 0.06, 1.10, 0.2],
	"sad": [0.62, -0.95, 0.14, 0.05, -0.26, -0.13, 0.0, 1.05, -0.7],
	"startled": [1.16, -1.30, 0.0, 0.36, 0.10, 0.02, 0.34, 0.86, 1.0],
}

# The joints of the head. Those that come in pairs have the one at x below 0 first.
enum { HEAD, NECK, EYE = 3, GAZE = 5, PUPIL = 7, LID = 9, LOW_LID = 11, RIDGE = 13, LIP = 15, JAW, CORNER, GAPE = 19, GAPE_SIDE = 20,
	PALP = 22, PALP_TIP = 24, NIB = 26, FLICKER = 28, FEELER = 30, BUBBLE = 42 }
const BUBBLES := 5
# What can get out of the way: six legs, two arms, two feelers.
const LEGS_ASIDE := 0
const ARMS_ASIDE := 6
const FEELERS_ASIDE := 8
# The joints of the limbs: three for each leg, then four for each arm.
const STEPS := 300.0  ## From one size of shell to the next, each too small to see.
const ARM := 18
const LIMB_PIECES := [[0, 1, 2, 6, 7, 8, 12, 13, 14], [3, 4, 5, 9, 10, 11, 15, 16, 17], [18, 19, 20, 21], [22, 23, 24, 25]]  ## The limbs are drawn as these: the legs of each side, and each arm.

var back := Node3D.new()
var grown := 0.0  ## How far its shell has grown, see grow().
var _paint: Array = Shell.CAME_WITH[1]  ## The colours its bands have now.
var _wears := ""  ## Which body, from 3 on.
var _growing := {}  ## The next step of that, while it is being made: {task, amount, parts, shade}.
var _sizes := {}  ## What the shells it is between are made of.
var _shell: MeshInstance3D
var tuck_for := 0.0  ## Seconds left hiding in the shell.
var peek := 0.0  ## 0 is eyes at rest, 1 is eyes raised over the edge of the home.
var lean := 0.0  ## Turns the body towards where it would like to go.
var sit := 0.0  ## 1 is settled low, asleep.
var drowsy := false
var settling := 0.7  ## How fast it sinks or gets up.
var slow_blink := 0.0  ## Seconds left of one long, friendly blink.
var duck: Array[float] = [0.0, 0.0]  ## Lowers an eye that would be in the way of the view.
var happy := 0.0
var stare := 0.0  ## 1 turns the whole eye, so it can look anywhere, even behind.
var rise := 0.0  ## Lifts the body, as when it has made up its mind.
var tap_claw := 0.0  ## Raises one claw and brings it down.
var tap_side := 0
var heel := 0.0  ## Leans its body over to one side, and the home with it, in radians.
var waving := 0.0  ## Swings the raised claw from side to side.
var offer := 0.0  ## Lays the big claw flat beside the shore, as a step.
var offer_at := Vector3.ZERO
var lift := 0.0  ## Raises that claw level above the garden, as far as the arm reaches.
var wander := -1  ## The eye that watches something else, or -1.
var wander_at := Vector3.ZERO
var feeling := "content"  ## One of FEELINGS. What it feels when nothing stronger is going on.
var asleep := 0.0  ## 1 is eyes closed and slow, deep breaths.
var peeping := -1  ## The eye that opens a little while it sleeps, or -1.
var wink: Array[float] = [0.0, 0.0]  ## Shuts one eye.
var yawn := 0.0
var chew := 0.0
var night := 0.0  ## Widens the pupils.
var love := 0.0  ## So does seeing something it loves.
var tilt := 0.0  ## Head on one side.
var near := 0.0  ## Leans its face towards whoever strokes it.
var wipe := 0.0  ## Folds one eye down and rubs it with the back of a claw.
var wipe_side := 0
var stretch := 0.0  ## Reaches out to the side with one claw.
var stretch_side := 1
var bump := 0.0  ## Holds one claw out towards `bump_at`, for a gentle touch.
var bump_side := 0
var bump_at := Vector3.ZERO
var give := 0.0  ## Takes the smaller claw where `give_wrist` and `give_tip` say, in the space of its body: down to fetch, up to hand over.
var give_wrist := Vector3.ZERO
var give_tip := Vector3.ZERO
var clack: Array[float] = [0.0, 0.0]  ## Opens the finger of a claw.
var sway := 0.0  ## Rocks its head and feelers from side to side, as when it hums.
var bubbling := 0.0  ## Blows bubbles while above 0.
var _look: Look
var _stare := 0.0
var _duck: Array[float] = [0.0, 0.0]
var _gazes := [Vector3(0, 4, 30), Vector3(0, 4, 30)]
var _eye_yaw := [0.0, 0.0]
var _body := Node3D.new()
var _face := Rig.new()
var _limbs := Rig.new()
var _drawn_at := PackedVector3Array()  ## Where the hinge of each part of a limb was drawn.
var _boxes: Array[AABB] = []
var _head_box := AABB()  ## Round the head and what doesn't stick out of it far: mouth, nibs and all.
var _head := Transform3D.IDENTITY
var neck := Node3D.new()  ## Goes wherever the head goes, for what it wears there.
var _eye_at: Array[Vector3] = [EYE_REST * Vector3(-1, 1, 1), EYE_REST]
var _feet: Array[Dictionary] = []
var _feel := PackedFloat32Array(FEELINGS.content)
var _trail := PackedFloat32Array([0, 0, 0, 0, 0, 0])  ## How far each joint of the feelers is behind.
var _beat := 9.0  ## Seconds since the last beat of the music.
var _beat_hard := 0.0
var _rising: Array[float] = [-1.0, -1.0, -1.0, -1.0, -1.0]  ## How old each bubble is, or below 0.
var _next_bubble := 0.0
var _clear := false
var _clear_eye := Vector3.ZERO
var _clear_way := Vector3.FORWARD
var _clear_person := Vector3.ZERO
var _aside := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0, 0, 0])  ## How far out of the way each limb is.
var _aside_for := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0, 0, 0])  ## Seconds it still stays there.
var _aside_next := 0
var _bends: Array[PackedVector3Array] = []  ## Hip, knee, ankle and foot of each leg, as if it were not aside.
var _at := Vector3.ZERO
var _yaw := 0.0
var _speed := 0.0
var _turning := 0.0
var _clock := 0.0
var _tuck := 0.0
var _peek := 0.0
var _lean := 0.0
var _sit := 0.0
var _blink := 2.0
var _gaze := Vector3(0, 4, 30)
var _look_at := Vector3.ZERO
var _look_for := 0.0
var _time := 0.0


func build(look: Look) -> void:
	_look = look
	scale = Vector3.ONE * SIZE
	add_child(_body)
	_build_shell()
	_build_face()
	_build_limbs()
	_body.add_child(back)
	_body.add_child(neck)
	neck.position = HEAD_AT
	back.scale = Vector3.ONE / SIZE


## Its shell as far as it has grown (Grown.amount()), asked on every frame. Between two sizes it is put together out of both,
## beside the game, a little further each time: the points are the same ones, moved.
## `paint` is what colours its bands are, and from 3 on it is a shell it moves into, the second and then those in data/shells.json, as `body` (Shell.body).
func grow(amount: float, paint: Array = Shell.CAME_WITH[1], body := "") -> void:
	if not _growing.is_empty():
		if not WorkerThreadPool.is_task_completed(_growing.task):
			return
		WorkerThreadPool.wait_for_task_completion(_growing.task)
		_wear(Better.build(_growing.made[0][0], _growing.made[0][1]), Better.build(_growing.made[1], {}), _growing.amount, _growing.paint)
		_growing = {}
	amount = roundf(amount * STEPS) / STEPS
	if amount == grown and paint == _paint and (body == _wears or amount < 3.0) or _shell == null:
		return
	if amount == floorf(amount):
		_wears = body
		var made := ShellLook.painted("crab_shell" if amount == 0.0 else (body if body != "" else Shell.body_at(int(amount) - 1, Shell.SIZES.size())) if amount >= 3.0 else "crab_shell_%d" % int(amount), paint)
		_wear(made, Look.shade_mesh(made), amount, paint)
		_sizes = {}
		return
	var made := [null, null]  # The other thread writes here and in the sizes, which nobody else reads while it runs.
	var job := {"amount": amount, "made": made, "paint": paint.duplicate()}
	paint = job.paint
	var sizes := _sizes
	var kept := {}  # Asked for here: reading files is not for the other thread.
	for size: int in [floori(amount), ceili(amount)]:
		kept[size] = Sculpt.mesh("crab_shell" if size == 0 else "crab_shell_%d" % size).get_meta("from")
	job.task = WorkerThreadPool.add_task(func() -> void:
		for size: int in kept:
			if not sizes.has(size):
				sizes[size] = Better.read(kept[size])
		var parts := _between(sizes[floori(amount)], sizes[ceili(amount)], amount - floorf(amount))
		if paint != Shell.CAME_WITH[1]:
			var colors: PackedColorArray = parts[0][Mesh.ARRAY_COLOR].duplicate()
			ShellLook.recolour(colors, parts[0][Mesh.ARRAY_CUSTOM0], paint)
			parts[0][Mesh.ARRAY_COLOR] = colors
		made[0] = parts
		made[1] = Better.rough_arrays(parts[0], Better.shade_of(parts)))
	_growing = job


func _wear(made: Mesh, shade: Mesh, amount: float, paint: Array) -> void:
	grown = amount
	_paint = paint.duplicate()
	_shell.mesh = made
	Look.shade_of(_shell).mesh = shade


static func _between(from: Array, to: Array, part: float) -> Array:
	var out: Array = to.duplicate()
	out[0] = to[0].duplicate()
	for slot: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL]:
		var a: PackedVector3Array = from[0][slot]
		var b: PackedVector3Array = to[0][slot].duplicate()
		for i in b.size():
			b[i] = a[i].lerp(b[i], part)
		out[0][slot] = b
	return out


func _exit_tree() -> void:
	if not _growing.is_empty():
		WorkerThreadPool.wait_for_task_completion(_growing.task)
		_growing = {}


func _build_shell() -> void:
	var made := Sculpt.mesh("crab_shell")
	if made:
		_shell = _look.put_mesh(made, _body)
		Look.lighten_shadow(_shell)
		return
	var axis := Vector3(0.74, 0.34, -0.58).normalized()
	var e1 := axis.cross(Vector3.UP).normalized()
	var e2 := e1.cross(axis)
	var turns := 5.0
	var growth := log(1.72) / TAU
	var apex := Vector3(-0.9, 3.5, -0.15) + axis * 9.2
	var m := MeshKit.new(2)
	m.stuff = "crab_shell"
	m.surf(20, 170, func(u: float, v: float) -> Vector3:
		var th := -turns * TAU * (1.0 - v)
		var k := exp(growth * th)
		var ph := u * TAU
		var rib := 1.0 + 0.035 * sin(th * 9.0) * k + 0.05 * maxf(0.0, cos(ph - 0.6)) * sin(th * 4.5)
		var out := e1 * cos(th) + e2 * sin(th)
		var p := apex - axis * 9.2 * k + out * 2.35 * k + (out * cos(ph) * 2.75 + axis * sin(ph) * 2.95) * k * rib * (1.0 - 0.60 * smoothstep(0.955, 1.0, v))  # Draws in behind the lip.
		p.y = minf(p.y, 5.6 + (p.y - 5.6) * 0.15)
		return p,
		func(u: float, v: float, p: Vector3) -> Color:
			var th := v * turns * TAU
			var ph := u * TAU
			var out := cos(ph)  # 1 on the widest part of each whorl.
			var c := Color("f3dfc0").lerp(Color("e6b58c"), 0.5 + 0.5 * sin(th * 4.5 + 0.7 * sin(ph)))
			c = c.lerp(Color("b4513f"), smoothstep(0.10, 0.22, 0.30 - absf(out - 0.45)) * (0.80 + 0.2 * sin(th * 9.0)))  # A russet band along the spiral.
			c = c.lerp(Color("4f8d8c"), smoothstep(0.06, 0.12, 0.17 - absf(out + 0.35)) * 0.85)  # And a sea green one beneath it.
			c = c.lerp(Color("5d3b46"), smoothstep(-0.80, -0.99, out) * 0.6)
			return c.lerp(Color("5f7f6c"), smoothstep(1.8, 0.4, p.y) * 0.75), true)
	# The lip is a full ring, and a dome joins it to the spiral, so the sea never shows through from any side.
	var ring := []
	var radii := []
	for i in 33:
		var t := (i - 16) / 16.0 * PI
		ring.append(Vector3(sin(t) * 3.35, 3.1 + cos(t) * 2.25, 3.05 - 0.3 * cos(t)))
		radii.append(lerpf(0.72, 0.5, smoothstep(1.9, 2.9, absf(t))))
	m.tube(ring, radii, func(u: float, _v: float, _p: Vector3) -> Color:
		return Color("fbe6d4").lerp(Color("e58f78"), smoothstep(0.1, 0.9, 0.5 + 0.5 * sin(u * TAU))), 9, 56)
	m.surf(32, 14, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var k := v * PI * 0.5
		var r := pow(cos(k), 0.75)
		return Vector3(sin(a) * 3.55 * r + 0.35 * v, 3.1 + cos(a) * 2.4 * r + 0.2 * v, 2.95 - 0.3 * cos(a) * r - 5.2 * sin(k)),
		func(_u: float, v: float, p: Vector3) -> Color:
			var c := Color("f3dfc0").lerp(Color("e6b58c"), 0.5 + 0.5 * sin(v * 15.0))
			return c.lerp(Color("b4513f"), smoothstep(0.55, 0.25, absf(p.y - 3.9)) * 0.75).lerp(Color("5f7f6c"), smoothstep(1.8, 0.4, p.y) * 0.75), true)
	m.stuff = "smooth"
	m.ball(Vector3(0, 3.0, 2.3), Vector3(3.2, 2.1, 0.9), Color("5b3440"), 16, 8)
	for i in 34:
		var a := m.rng.randf() * TAU
		var at := Vector3(sin(a) * 4.0, m.rng.randf_range(0.9, 2.8), -0.8 + cos(a) * 3.6)
		m.ball(at, m.rng.randf_range(0.14, 0.34), m.vary(Color("dcd6c4")), 7, 5, 0.1)
	_look.put(m, _body)


func _build_face() -> void:
	_face.material_override = _look.joined
	_body.add_child(_face)
	var parts := [[CrabParts.head(), "head"]]
	_head_box = (parts[0][0] as Mesh).get_aabb().grow(1.2)
	var pair := func(called: String, at: Vector3, from: String) -> void:
		for i in 2:
			_face.joint(called + str(i), at * Vector3(-1.0 if i == 0 else 1.0, 1, 1), from + str(i) if from != "head" else from)
	_face.joint("head")
	pair.call("neck", EYE_REST, "head")
	pair.call("eye", EYE_REST, "neck")
	pair.call("gaze", EYE_REST, "eye")
	pair.call("pupil", EYE_REST + Vector3(0, 0, 0.30), "gaze")
	pair.call("lid", EYE_REST, "eye")
	pair.call("low", EYE_REST, "eye")
	pair.call("brow", EYE_REST, "eye")
	var lips := Vector3(0, CrabParts.MOUTH.y, CrabParts.front(0, CrabParts.MOUTH.y))
	for each: String in ["lip", "jaw", "corner0", "corner1", "gape", "gape0", "gape1"]:
		_face.joint(each, lips, "head")
	pair.call("palp", Vector3(0.66, -0.88, 1.30), "head")
	pair.call("palp_tip", Vector3(0.70, -1.58, 1.86), "palp")
	pair.call("nib", Vector3(0.25, -1.02, 1.36), "head")
	pair.call("flicker", Vector3(0.26, 0.62, 1.52), "head")
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		for k in 6:
			_face.joint("feeler%d_%d" % [i, k], CrabParts.FEELER[k] * Vector3(s, 1, 1), "feeler%d_%d" % [i, k - 1] if k > 0 else "head")
		var eye := Transform3D(Basis.IDENTITY, EYE_REST * Vector3(s, 1, 1))
		parts.append([CrabParts.stalk(s, eye.origin), "head", "neck%d" % i, func(p: Vector3) -> float: return smoothstep(1.0, EYE_REST.y - 0.4, p.y)])
		for each: Array in [[CrabParts.white(), "eye"], [CrabParts.iris(), "gaze"], [CrabParts.pupil(), "pupil"], [CrabParts.lid(1.0), "lid"], [CrabParts.lid(-1.0), "low"], [CrabParts.brow(s), "brow"]]:
			parts.append([each[0], each[1] + str(i), eye])
		var out := func(p: Vector3) -> float: return pow(absf(p.x) / CrabParts.MOUTH.x, CrabParts.MOUTH_FORM)
		parts.append([CrabParts.gape(s), "gape", "gape%d" % i, out])
		parts.append([CrabParts.lip(s, true), "jaw", "corner%d" % i, out])
		parts.append([CrabParts.lip(s, false), "lip", "corner%d" % i, out])
		parts.append([CrabParts.palp(s), "palp%d" % i])
		parts.append([CrabParts.palp_tip(s), "palp_tip%d" % i])
		parts.append([CrabParts.nib(s), "nib%d" % i])
		parts.append([CrabParts.flicker(s), "flicker%d" % i])
		for k in 5:
			parts.append([CrabParts.feeler(s, k), "feeler%d_%d" % [i, k], "feeler%d_%d" % [i, k + 1], func(p: Vector3) -> float: return CrabParts.along_feeler(p) - k - 0.5])
	parts.append([CrabParts.tongue(), "gape"])
	for i in BUBBLES:
		_face.joint("bubble%d" % i)
		parts.append([CrabParts.bubble(), "bubble%d" % i])
		_face.stretch(BUBBLE + i, Vector3.ZERO)
	_face.lighten_shadow()
	_face.wear(parts)


func _build_limbs() -> void:
	_limbs.material_override = _look.joined
	add_child(_limbs)
	var parts := []
	var add := func(mesh: Mesh, size := 1.0) -> void:
		# Side by side at rest, so that no two have the same marks in the glaze.
		var at := Vector3((_drawn_at.size() % 6) * 3.1, 0, (_drawn_at.size() / 6) * 5.3)
		_limbs.joint("limb%d" % _drawn_at.size())
		parts.append([mesh, "limb%d" % _drawn_at.size(), Transform3D(Basis.from_scale(Vector3.ONE * size), at)])
		_drawn_at.append(at)
		_boxes.append(mesh.get_aabb())
	var thigh := CrabParts.thigh(THIGH, 0.60, 2)
	var shin := CrabParts.shin(SHIN, 0.46, 0.35)
	var toe := CrabParts.toe(TOE, 0.35)
	for i in 6:
		for each: Mesh in [thigh, shin, toe]:
			add.call(each)
		_bends.append(PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]))
		_feet.append({"foot": Vector3.ZERO, "from": Vector3.ZERO, "lifted": false, "age": 9.0})
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		add.call(CrabParts.thigh(UPPER, 0.60, 2))
		add.call(CrabParts.shin(FORE, 0.48, 0.42))
		add.call(CrabParts.palm(s), CLAWS[i])
		add.call(CrabParts.finger(s), CLAWS[i])
	_limbs.lighten_shadow()
	_limbs.wear_apart(LIMB_PIECES.map(func(piece: Array) -> Array: return piece.map(func(i: int) -> Array: return parts[i])))


## Puts a part of a limb with its hinge here, in the crab's own space.
func _put(i: int, to: Transform3D) -> void:
	_limbs.place(i, Transform3D(to.basis, to.origin - to.basis * _drawn_at[i]))


## Put it somewhere at once, standing square.
func jump_to(at: Vector3, yaw: float) -> void:
	_at = at / SIZE
	_yaw = yaw
	_lean = lean
	_sit = sit
	_peek = peek
	_place_root()
	for i in 6:
		_feet[i].foot = transform_here() * HOMES[i]
		_feet[i].foot.y = FLOOR
		_feet[i].lifted = false


func transform_here() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, _yaw), _at)


func _place_root() -> void:
	transform = Transform3D(Basis(Vector3.UP, _yaw).scaled(Vector3.ONE * SIZE), _at * SIZE)


func look_at_point(world: Vector3, seconds := 4.0) -> void:
	_look_at = world / SIZE
	_look_for = seconds


func eyes_position() -> Vector3:
	return (eye(0) + eye(1)) * 0.5


## The middle of its face.
func face() -> Vector3:
	return _face.spot(HEAD, Vector3(0, -0.2, 1.9))


## Where one eye is, 0 or 1.
func eye(i: int) -> Vector3:
	return _face.spot(EYE + i, EYE_REST * Vector3(-1.0 if i == 0 else 1.0, 1, 1))


## Everything that hangs out over the ground, arms, claws and legs: a list of [Transform3D, AABB], the box in the space of
## the transform.
func limbs() -> Array:
	var out := []
	for i in _boxes.size():
		var to := _limbs.of(i)
		var size: float = CLAWS[(i - ARM) / 4] if i >= ARM and (i - ARM) % 4 >= 2 else 1.0
		out.append([_limbs.global_transform * Transform3D(to.basis.scaled_local(Vector3.ONE * size), to * _drawn_at[i]), _boxes[i]])
	return out


## The same for its head.
func head() -> Array:
	return [_face.global_transform * _face.of(HEAD), _head_box]


## Its face is one drawing and its limbs are four, and the graphics chip takes on each of them whole however little of it is
## in the picture. So whichever has nothing in the picture is left out. Its shadow stays.
func leave_out_unseen(camera: Camera3D) -> void:
	var sides := camera.get_frustum()
	var seen := func(at: Vector3, wide: float) -> bool:
		return sides.all(func(side: Plane) -> bool: return side.distance_to(at) < wide * SIZE)
	var face_in: bool = not OutOfFrame.is_beside(_head_box, _face.global_transform * _face.of(HEAD), sides) or seen.call(eye(0), 1.6) or seen.call(eye(1), 1.6)
	for i in 2:
		for k: int in range(1, 7):
			face_in = face_in or seen.call(_face.spot(_face.names["feeler%d_%d" % [i, mini(k, 5)]], CrabParts.FEELER[k] * Vector3(i * 2.0 - 1.0, 1, 1)), 1.6)
	_face.layers = int(face_in)
	var parts := limbs()
	var some := 0
	for k in _limbs.pieces.size():
		_limbs.pieces[k].layers = int(LIMB_PIECES[k].any(func(i: int) -> bool: return not OutOfFrame.is_beside(parts[i][1], parts[i][0], sides, 0.1)))
		some += _limbs.pieces[k].layers
	_limbs.layers = int(some == _limbs.pieces.size())  # Then one drawing of it all does.
	if _limbs.layers:
		for piece in _limbs.pieces:
			piece.layers = 0


## All of it, for a picture taken from somewhere else.
func leave_nothing_out() -> void:
	_face.layers = 1
	_limbs.layers = 1
	for piece in _limbs.pieces:
		piece.layers = 0


## What a ray meets first: {"what": eye, face, claw, leg or shell, "side": 0 or 1, "along": how far}, or nothing.
## The shell is asked for its true shape. What moves is asked for as balls and boxes that sit close round it.
func touched(origin: Vector3, ray: Vector3) -> Dictionary:
	var hit := {}
	var meet := func(what: String, side: int, along: float) -> void:
		if along < hit.get("along", INF):
			hit.merge({"what": what, "side": side, "along": along}, true)
	for i in 2:
		meet.call("eye", i, _ball_along(Transform3D(Basis.from_scale(Vector3.ONE * CrabParts.LID * SIZE * 1.12), eye(i)), origin, ray))
	meet.call("face", 0, _ball_along(_face.global_transform * _face.of(HEAD) * Transform3D(Basis.from_scale(CrabParts.HEAD), Vector3.ZERO), origin, ray))
	var parts := limbs()
	for i in parts.size():
		var to: Transform3D = parts[i][0]
		if to.basis.determinant() < 0.01:  # Drawn in, out of the way.
			continue
		var inv := to.affine_inverse()
		var at: Variant = (parts[i][1] as AABB).intersects_ray(inv * origin, inv.basis * ray)
		if at != null:
			meet.call("leg" if i < ARM else "claw", (i / 3) % 2 if i < ARM else (i - ARM) / 4, origin.distance_to(to * (at as Vector3)))
	for part: Node in _body.get_children():
		if part is MeshInstance3D and part != _face and part.visible:
			var inv: Transform3D = part.global_transform.affine_inverse()
			var way := inv.basis * ray
			if part.get_aabb().intersects_ray(inv * origin, way) != null:
				var at: Dictionary = part.mesh.generate_triangle_mesh().intersect_ray(inv * origin, way.normalized())
				if not at.is_empty():
					meet.call("shell", 0, origin.distance_to(part.global_transform * at.position))
	return hit


## How far along a ray a ball is that has been put here and stretched, or INF.
static func _ball_along(ball: Transform3D, origin: Vector3, ray: Vector3) -> float:
	var inv := ball.affine_inverse()
	var from := inv * origin
	var way := inv.basis * ray
	var a := way.length_squared()
	var b := from.dot(way)
	var under := b * b - a * (from.length_squared() - 1.0)
	return (-b - sqrt(under)) / a if under >= 0.0 and b < 0.0 else INF


## A point on the smaller claw, in its own space. The player rides down on it.
func on_claw(at: Vector3) -> Vector3:
	return _limbs.spot(ARM + 2, _drawn_at[ARM + 2] + at * CLAWS[0])


## A beat of music it can hear, from 0 to 1. It taps along with a claw.
func beat(strength: float) -> void:
	_beat = 0.0
	_beat_hard = strength


## Somebody ashore is being looked at from here. Whatever comes between, or fills the view, gets out of the way: a claw is
## tucked under the shell, and a leg or a feeler is drawn in.
func keep_clear(eye_: Vector3, ahead: Vector3, person: Vector3, on: bool) -> void:
	_clear = on
	_clear_eye = eye_ / SIZE
	_clear_way = ahead
	_clear_person = person / SIZE


func yaw() -> float:
	return _yaw


## Feet for the water rings: x, z, seconds since each last touched, and whether it is in the water.
func feet() -> PackedVector4Array:
	var out := PackedVector4Array()
	for leg in _feet:
		out.append(Vector4(leg.foot.x * SIZE, leg.foot.z * SIZE, leg.age, float(leg.foot.y < 0.0)))
	return out


func step(dt: float, to: Vector3, yaw_to: float) -> void:
	_time += dt
	var target_at := to / SIZE
	var moved := target_at - _at
	var turn := wrapf(yaw_to - _yaw, -PI, PI)
	_at = target_at
	_yaw = yaw_to
	_place_root()
	var here := transform_here()
	var ease_to := func(rate: float) -> float: return 1.0 - exp(-dt * rate)
	var forward := Vector3(sin(_yaw), 0, cos(_yaw))
	_speed = lerpf(_speed, moved.dot(forward) / maxf(dt, 0.001), ease_to.call(4.0))
	_turning = lerpf(_turning, turn / maxf(dt, 0.001), ease_to.call(3.0))
	tuck_for = maxf(0.0, tuck_for - dt)
	happy = maxf(0.0, happy - dt)
	slow_blink = maxf(0.0, slow_blink - dt)
	for i in 2:
		_duck[i] = lerpf(_duck[i], duck[i], ease_to.call(3.0))
	_look_for = maxf(0.0, _look_for - dt)
	var hiding := tuck_for > 1.0
	_tuck = lerpf(_tuck, float(hiding), ease_to.call(9.0 if hiding else 2.2))
	_peek = lerpf(_peek, peek * (1.0 - _tuck), ease_to.call(2.4))
	_lean = lerpf(_lean, lean, ease_to.call(0.8))
	_sit = lerpf(_sit, sit, ease_to.call(settling))
	_move_legs(dt, here, forward)
	_make_way(dt, here)
	_feel_like(dt)
	_pose_body(ease_to)
	_pose_eyes(dt, here, ease_to)
	_pose_mouth()
	_pose_feelers(dt)
	_blow(dt)
	_pose_limbs(here)
	_face.show_pose()
	_limbs.show_pose()


var _lift := 0.0
var _roll := 0.0
var _pitch := 0.0


func _move_legs(dt: float, here: Transform3D, forward: Vector3) -> void:
	var stride := 3.4
	var pace := absf(_speed) + absf(_turning) * 5.0
	_clock = fposmod(_clock + dt * pace / stride * 0.72, 1.0)
	_lift = 0.0
	_roll = 0.0
	_pitch = 0.0
	for i in 6:
		var leg := _feet[i]
		var phase := fposmod(_clock + PHASES[i], 1.0)
		leg.age += dt
		var target: Vector3 = here * HOMES[i] + forward * stride * 0.5 * clampf(_speed, -1.2, 1.2)
		target.y = FLOOR
		if phase < 0.28 and pace > 0.05:
			if not leg.lifted:
				leg.lifted = true
				leg.from = leg.foot
				leg.age = 0.0
			var t := smoothstep(0.0, 1.0, phase / 0.28)
			var height := sin(PI * pow(t, 0.8)) * 2.6
			leg.foot = leg.from.lerp(target, t)
			leg.foot.y = FLOOR + height
			_lift += height
			_roll += signf(HOMES[i].x) * height
			_pitch += signf(HOMES[i].z - 1.0) * height
		elif leg.lifted:
			leg.lifted = false
			leg.foot.y = FLOOR
			leg.age = 0.0
		if leg.foot.distance_to(target) > 7.0:
			leg.foot = target


## Looks at two limbs each frame, where they would be if they were not aside.
func _make_way(dt: float, here: Transform3D) -> void:
	if _clear:
		var to_local := here.affine_inverse()
		for n in 2:
			var i := _aside_next
			_aside_next = (i + 1) % _aside.size()
			if _in_the_way(i, to_local * _clear_eye, to_local.basis * _clear_way, to_local * _clear_person):
				_aside_for[i] = 1.4
	for i in _aside.size():
		if _aside_for[i] <= 0.0 and _aside[i] <= 0.0:
			continue
		_aside_for[i] = maxf(0.0, _aside_for[i] - dt) if _clear else 0.0
		_aside[i] = clampf(_aside[i] + dt * (3.6 if _aside_for[i] > 0.0 else -1.4), 0.0, 1.0)


func _in_the_way(i: int, eye_: Vector3, ahead: Vector3, person: Vector3) -> bool:
	var line: PackedVector3Array
	var thick := 0.65
	var close := 2.2
	if i < ARMS_ASIDE:
		line = _bends[i]
	elif i < FEELERS_ASIDE:
		var side := Vector3(-1.0 if i == ARMS_ASIDE else 1.0, 1, 1)
		thick = 0.85 * CLAWS[i - ARMS_ASIDE]
		close = 3.4
		line = [Vector3(1.75, 2.45, 4.1) * side, Vector3(3.6, 2.6, 5.1) * side, Vector3(2.8, 1.85, 6.7) * side, Vector3(2.0, 1.6, 6.7 + 3.4 * CLAWS[i - ARMS_ASIDE]) * side]
	else:
		var side := Vector3(-1.0 if i == FEELERS_ASIDE else 1.0, 1, 1)
		thick = 0.5
		close = 3.4
		for k in [0, 2, 4, 6]:
			line.append(HEAD_AT + CrabParts.FEELER[k] * side)
	for k in line.size() - 1:
		var both := Geometry3D.get_closest_points_between_segments(line[k], line[k + 1], eye_, person)
		if both[0].distance_to(both[1]) < thick + 0.35:
			return true
		var there := Geometry3D.get_closest_point_to_segment(eye_, line[k], line[k + 1]) - eye_
		if there.length() < thick + close and there.dot(ahead) > -0.8:
			return true
		# A feeler is a thin thing far off and a bar across the picture near by. None of it may come before the player.
		if i >= FEELERS_ASIDE:
			for at: Vector3 in [line[k], line[k].lerp(line[k + 1], 0.5), line[k + 1]]:
				var deep := (at - eye_).dot(ahead)
				if deep > 0.0 and deep < (person - eye_).dot(ahead) and (at - eye_ - ahead * deep).length() < deep * 0.75 + 0.6:
					return true
	return false


## Moves the whole face a little nearer to what it feels now.
func _feel_like(dt: float) -> void:
	var now := feeling
	if _tuck > 0.4:
		now = "wincing"
	elif drowsy or asleep > 0.3:
		now = "sleepy"
	elif happy > 0.0:
		now = "delighted"
	var to: Array = FEELINGS[now]
	var k := 1.0 - exp(-dt * (9.0 if now in ["startled", "wincing"] else 3.2))
	for i in _feel.size():
		_feel[i] = lerpf(_feel[i], to[i], k)
	_beat += dt


func _pose_body(ease_to: Callable) -> void:
	var breath := sin(_time * (0.6 if drowsy else 0.9)) * 0.06
	_body.position = _body.position.lerp(Vector3(sin(_clock * TAU * 2.0) * 0.07 * _speed,
			breath + 0.035 * _lift - 0.7 * _tuck - 1.6 * _sit + 0.55 * rise, 0), ease_to.call(4.0))
	_body.rotation = _body.rotation.lerp(Vector3(-_pitch * 0.004 + 0.006 * sin(_time * 0.7), _lean, _roll * 0.005 - _turning * 0.08 + heel), ease_to.call(3.0))
	# The home doesn't feel anything the head does by itself.
	var nod := _beat_hard * 0.05 * sin(minf(_beat * 7.0, PI))
	var deep := asleep * sin(_time * 0.85)
	_head = Transform3D(Basis.from_euler(Vector3(nod - 0.16 * yawn + 0.10 * asleep + 0.03 * deep + 0.10 * near, 0.05 * sin(_time * 1.6) * sway, tilt * 0.13 + 0.07 * sin(_time * 1.6 + 0.6) * sway)),
			HEAD_AT + Vector3(0, -_tuck * 0.6 + sin(_time * 1.1) * 0.04 * (1.0 - asleep) - 0.22 * asleep + 0.07 * deep, -_tuck * 2.0 + 0.35 * near - 0.1 * yawn))
	_face.aim(HEAD, _head.basis)
	_face.shift(HEAD, _head.origin)
	neck.transform = _head


func _pose_eyes(dt: float, here: Transform3D, ease_to: Callable) -> void:
	var idle := here * Vector3(sin(_time * 0.31) * 9.0, 4.0 + sin(_time * 0.23) * 2.0, 22)
	_gaze = _gaze.lerp(_look_at if _look_for > 0.0 else idle, ease_to.call(3.0 + 4.0 * stare))
	_stare = lerpf(_stare, stare, ease_to.call(4.0))
	_blink -= dt
	if _blink < -0.20:
		_blink = randf_range(1.6, 5.5)
	var head := (here * _body.transform * _head).affine_inverse()
	var wide := clampf(_feel[WIDE] + 0.12 * night + 0.22 * love, 0.75, 1.24)
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var rubbed := wipe if wipe_side == i else 0.0
		var height := lerpf(1.35, 3.9, _peek) * (1.0 - 0.75 * _tuck) - _duck[i] - 0.45 * asleep * _peek + 0.08 * sin(_time * 0.9 + i * 1.7)
		var at := Vector3(s * (0.75 + 0.35 * _peek), 0.6 + height, 1.05 + 0.2 * _peek).lerp(Vector3(s * 1.05, 2.75, 1.45), rubbed)
		_eye_at[i] = at
		var from := EYE_REST * Vector3(s, 1, 1)
		_face.shift(NECK + i, at - from)
		_gazes[i] = _gazes[i].lerp(wander_at / SIZE if wander == i else _gaze, ease_to.call(7.0))
		var q: Vector3 = (head * _gazes[i] - at).normalized()
		_eye_yaw[i] = wrapf(lerp_angle(_eye_yaw[i], atan2(q.x, q.z), ease_to.call(6.0 - i)), -PI, PI)
		var turned: float = _eye_yaw[i] * _stare
		_face.turn(EYE + i, Vector3(0, turned, 0))
		q = Basis(Vector3.UP, -turned) * q
		var pitch := asin(clampf(q.y, -0.62, 0.62))
		_face.turn(GAZE + i, Vector3(-pitch, asin(clampf(q.x / maxf(sqrt(1.0 - q.y * q.y), 0.01), -0.76, 0.76)) if q.z > 0.0 else 0.86 * signf(q.x), 0))
		_face.stretch(PUPIL + i, Vector3(wide, wide, 1.0))
		_pose_lids(i, s, pitch, maxf(rubbed, 0.0))


func _pose_lids(i: int, s: float, pitch: float, rubbed: float) -> void:
	var shut := maxf(wink[i], maxf(sin(clampf(-_blink / 0.20, 0.0, 1.0) * PI) * 1.25, maxf(0.85 * yawn, rubbed)))
	shut = maxf(shut, asleep * (0.52 if peeping == i else 1.0))
	if _tuck > 0.5:
		shut = 1.0
	if slow_blink > 0.0:
		shut = maxf(shut, smoothstep(0.0, 0.45, slow_blink) * smoothstep(1.5, 1.05, slow_blink))
	shut = clampf(shut, 0.0, 1.0)
	var top := _feel[TOP] + 0.30 * pitch
	var low := _feel[LOW] + 0.25 * maxf(pitch, 0.0)
	if drowsy and i == wander:  # One eye stays with you.
		top = maxf(top, 0.62)
	top = lerpf(top, SHUT, shut)
	low = minf(lerpf(low, SHUT, shut), top)
	var roll := -s * _feel[DROOP] * (1.0 - shut * 0.5)
	_face.turn(LID + i, Vector3(-top, 0, roll))
	_face.turn(LOW_LID + i, Vector3(-low, 0, roll))
	var up := minf(maxf(1.0, top + 0.25) + _feel[BROW] * 0.8 + 0.15 * yawn, 1.75)
	_face.turn(RIDGE + i, Vector3(-up, 0, 0))
	_face.aim(RIDGE + i, Basis(Vector3.BACK, -s * _feel[SLANT]) * Basis(Vector3.RIGHT, -up))


## The lips are drawn flat and closed. The corners, the middle and the jaw each go their own way.
func _pose_mouth() -> void:
	var y := CrabParts.MOUTH.y
	var bite := chew * (0.5 + 0.5 * sin(_time * 7.0))
	var open := clampf(maxf(_feel[OPEN], maxf(yawn, 0.30 * bite)) + 0.10 * asleep * (0.5 + 0.5 * sin(_time * 0.85)), 0.0, 1.0)
	var smile := _feel[SMILE] * (1.0 - yawn) - 0.06 * bite
	var narrow := 0.24 * yawn + 0.10 * chew
	var middle := -smile * 0.45 * (1.0 - 0.7 * open) + 0.05 * open
	var deep := CrabParts.front(0, y)
	var fall := CrabParts.front(0, y + middle - CrabParts.MOUTH_DROP * open) - deep
	_face.shift(LIP, Vector3(0, middle, CrabParts.front(0, y + middle) - deep + 0.01))
	_face.shift(JAW, Vector3(0, middle - CrabParts.MOUTH_DROP * open, fall + 0.01))
	var wide := 1.0 - narrow / CrabParts.MOUTH.x
	var out := CrabParts.front(CrabParts.MOUTH.x - narrow, y + smile) - CrabParts.front(CrabParts.MOUTH.x, y) + 0.01
	for i in 2:
		_face.shift(CORNER + i, Vector3(narrow if i == 0 else -narrow, smile, out))
		_face.shift(GAPE_SIDE + i, Vector3(0, smile, out))
	_face.shift(GAPE, Vector3(0, middle, 0.03 + 0.05 * sin(open * PI)))
	var inside := Vector3(wide, open, fall / (CrabParts.front(0, y - CrabParts.MOUTH_DROP) - deep)) if open > 0.04 else Vector3.ZERO
	for i in 3:
		_face.stretch(GAPE + i, inside)
	# The mouth parts work while it eats, hang while it rests, and make room for a yawn.
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var idle := 0.05 * sin(_time * 1.3 + i * 2.0)
		var work := chew * sin(_time * 7.0 + i * PI)
		_face.turn(PALP + i, Vector3(idle + 0.22 * work + 0.14 * open, 0, s * (0.05 + 0.30 * open + 0.10 * work)))
		_face.turn(PALP_TIP + i, Vector3(0.10 * work, -s * (0.25 * chew + 0.10 * idle), s * 0.25 * work))
		_face.turn(NIB + i, Vector3(-0.18 * work - 0.05 * idle + 0.25 * open, 0, s * 0.18 * open))


## A feeler is a line of joints. A slow wave runs out along it, and each joint does what the one before it did a moment ago,
## so the ends trail behind when the crab walks or turns.
func _pose_feelers(dt: float) -> void:
	var behind := clampf(_speed * 0.055, -0.16, 0.16)
	var before := behind
	for k in 6:
		_trail[k] = lerpf(_trail[k], before, 1.0 - exp(-dt * (6.0 - 0.6 * k)))
		before = _trail[k]
	var perk := _feel[PERK]
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		# A claw on its way up has the room beside the face to itself: the feeler swings in and forward first.
		var raised := maxf(maxf(wipe if wipe_side == i else 0.0, bump if bump_side == i else 0.0), maxf(tap_claw if tap_side == i else 0.0, stretch if stretch_side == i else 0.0))
		raised = maxf(raised, maxf(self.lift, give) if i == 0 else 0.0)
		var room := smoothstep(0.0, ASIDE_BY, raised)
		for k in 6:
			var wave := sin(_time * 0.95 - k * 0.65 + i * 1.9)
			var drift := sin(_time * 0.61 - k * 0.5 + i * 2.7)
			var free := 0.022 + 0.014 * k
			var lift := free * wave * (1.0 - 0.5 * asleep) + (0.13 if k < 2 else 0.035) * perk - 0.05 * asleep
			var back_ := s * (_trail[k] * (0.6 + 0.12 * k) + free * drift - 0.05 * near) - clampf(_turning, -0.8, 0.8) * 0.10 * (0.4 + 0.12 * k)
			if k == 0:
				back_ -= s * ROOM.x * room
				lift -= ROOM.y * room
			_face.turn(FEELER + i * 6 + k, Vector3(0, back_, s * lift))
		_face.stretch(FEELER + i * 6, Vector3.ONE * (1.0 - smoothstep(0.0, 1.0, _aside[FEELERS_ASIDE + i])))
		var flick := maxf(0.0, sin(_time * 0.7 + i * 0.4)) * sin(_time * 9.0 + i) * 0.10 * (1.0 - asleep)
		_face.turn(FLICKER + i, Vector3(0.05 * sin(_time * 1.1 + i) + flick - 0.25 * perk + 0.2 * asleep, s * 0.08 * sin(_time * 0.8 + i), 0))


## Bubbles swell at the corner of its mouth, let go, rise with a wobble and are gone.
func _blow(dt: float) -> void:
	_next_bubble -= dt
	var lips := _head * Vector3(0.30, CrabParts.MOUTH.y - 0.05, CrabParts.front(0.3, CrabParts.MOUTH.y) + 0.12)
	for i in BUBBLES:
		if _rising[i] < 0.0:
			if bubbling > 0.0 and _next_bubble <= 0.0:
				_rising[i] = 0.0
				_next_bubble = 0.75
			else:
				continue
		_rising[i] += dt
		var age := _rising[i]
		var up := maxf(0.0, age - 0.7)
		var size := (0.45 + 0.13 * (i * 2 % 5)) * smoothstep(0.0, 0.7, age) * smoothstep(4.4, 4.2, age)
		if age > 4.4:
			_rising[i] = -1.0
			size = 0.0
		_face.stretch(BUBBLE + i, Vector3.ONE * size)
		_face.shift(BUBBLE + i, lips + Vector3(0.35 * (i % 3) - 0.2 + 0.22 * sin(up * 2.3 + i), 0.85 * up, 0.55 * up) if size > 0.0 else Vector3.ZERO)


func _pose_limbs(here: Transform3D) -> void:
	var body := here * _body.transform
	var to_local := here.affine_inverse()
	var side := body.basis.x
	for i in 6:
		var s := signf(HOMES[i].x)
		var hip: Vector3 = body * (HIPS[i] + Vector3(0, 0, -1.2 * _tuck))
		_pose_leg(i, to_local, side * s, hip, _feet[i].foot, body.basis.z * AHEAD[i / 2])
	for i in 2:
		_pose_arm(i, to_local, body, side)


## The toe stands nearly upright on its point, and the rest bends to reach the top of it.
func _pose_leg(i: int, to_local: Transform3D, out: Vector3, hip: Vector3, foot: Vector3, ahead: Vector3) -> void:
	var ankle := foot + (Vector3.UP - out * 0.16).normalized() * TOE
	var knee := _knee(hip, ankle, THIGH, SHIN, (out * 0.55 + Vector3.UP + ahead).normalized())
	ankle = knee + (ankle - knee).normalized() * SHIN
	var parts: Array[Transform3D] = [_along(hip, knee, Vector3.UP + out * 0.01), _along(knee, ankle, out + Vector3.UP * 0.2), _along(ankle, foot, out + Vector3.UP * 0.2)]
	_bends[i] = PackedVector3Array([to_local * hip, to_local * knee, to_local * ankle, to_local * foot])
	var left := 1.0 - smoothstep(0.0, 1.0, _aside[LEGS_ASIDE + i])
	for k in 3:
		if left < 1.0:  # Drawn in towards the hip.
			parts[k] = Transform3D(parts[k].basis * maxf(left, 0.001), hip.lerp(parts[k].origin, left))
		_put(i * 3 + k, to_local * parts[k])


func _pose_arm(i: int, to_local: Transform3D, body: Transform3D, side: Vector3) -> void:
	var s := -1.0 if i == 0 else 1.0
	var swing := sin(_clock * TAU + i * PI) * 0.35 * _speed
	var calm := 1.0 - 0.5 * asleep
	var shoulder := body * Vector3(s * 1.75, 2.45, 4.1 - _tuck * 1.4)
	var wrist := body * Vector3(s * (2.8 - 1.5 * _tuck), 1.7 + 0.3 * i + sin(_time * 0.8 + i * 1.7) * 0.16 * calm - 0.25 * asleep, 6.7 + swing - _tuck * 1.6)
	var tip := body * Vector3(s * (1.7 - _tuck), 1.5 + 0.2 * sin(_time * 0.8 + i) * calm - 0.5 * asleep, 10.0)
	var up := Vector3.UP
	# Each of these waits until the feeler is out of the way.
	var tapping := _after_feeler(tap_claw if tap_side == i else 0.0)
	var wiping := _after_feeler(wipe if wipe_side == i else 0.0)
	var stretching := _after_feeler(stretch if stretch_side == i else 0.0)
	var bumping := _after_feeler(bump if bump_side == i else 0.0)
	if tapping > 0.0:
		wrist += Vector3(0, 5.6, -1.4) * tapping
		tip += Vector3(0, 10.2, -3.4) * tapping + body.basis * Vector3(s * 0.35, 0, 0.1) * tapping
		if waving > 0.0:
			tip += body.basis * Vector3(sin(_time * 2.6) * 1.9 * waving * tapping, 0, 0)
	if i == 0 and offer > 0.0:
		wrist = wrist.lerp(offer_at + (shoulder - offer_at).normalized() * 3.6 + Vector3(0, 0.9, 0), offer)
		tip = tip.lerp(offer_at, offer)
		var rising := _after_feeler(lift)
		wrist = wrist.lerp(body * Vector3(-3.7, 6.2, 4.4), rising)
		tip = tip.lerp(body * Vector3(-4.5, 6.35, 7.9), rising)
	elif i == 0:  # Up between the beats and down on them.
		tip += Vector3(0, _beat_hard * 1.1 * (1.0 - exp(-_beat * 5.0)) * exp(-_beat * 1.6), 0)
	if wiping > 0.0:  # The back of the finger goes over the closed eye.
		var rub := sin(_time * 5.0)
		var eye_ := body * _head * _eye_at[i]
		var touch := eye_ + body.basis * Vector3(-s * 0.25, 0.28 * rub, 1.21 + 0.11 * i)  # The larger claw is thicker.
		wrist = wrist.lerp(touch + body.basis * Vector3(s * 2.35, -2.05 + 0.1 * rub, 1.05) * CLAWS[i], wiping)
		tip = tip.lerp(touch, wiping)
	if stretching > 0.0:
		var shiver := 0.05 * sin(_time * 17.0) * smoothstep(0.7, 1.0, stretching)
		wrist = wrist.lerp(body * Vector3(s * 3.9, 2.9 + shiver, 7.6), stretching)
		tip = tip.lerp(body * Vector3(s * 5.6, 3.7 + shiver, 10.8), stretching)
	if bumping > 0.0:
		var way := (bump_at / SIZE - shoulder).normalized()
		wrist = wrist.lerp(shoulder + way * 3.7 + Vector3(0, -0.4, 0), bumping)
		tip = tip.lerp(shoulder + way * 7.0, bumping)
	if i == 0 and give > 0.0:
		wrist = wrist.lerp(body * give_wrist, give)
		tip = tip.lerp(body * give_tip, give)
	var bent := (side * s + Vector3.UP * 0.35).normalized()
	var away := smoothstep(0.0, 1.0, _aside[ARMS_ASIDE + i])
	if away > 0.0:  # Down and round, never through itself, to lie under the shell.
		var way := (tip - wrist).normalized() * (1.0 - away) * (1.0 - away) + body.basis * (Vector3(s * 0.4, -0.8, 0.2) * 2.0 * away * (1.0 - away) + Vector3(-s * 0.1, -0.16, -1.0) * away * away)
		wrist = wrist.lerp(body * Vector3(s * 3.3, -0.65, 3.5), away)
		tip = wrist + way.normalized() * 3.4
		bent = bent.slerp((body.basis * Vector3(s, 0.1, 0.8)).normalized(), away)
	var elbow := _knee(shoulder, wrist, UPPER, FORE, bent)
	wrist = elbow + (wrist - elbow).limit_length(FORE + 0.25)
	_put(ARM + i * 4, to_local * _along(shoulder, elbow, Vector3.UP))
	_put(ARM + i * 4 + 1, to_local * _along(elbow, wrist, Vector3.UP))
	var claw := to_local * _along(wrist, tip, up)
	_put(ARM + i * 4 + 2, claw)
	var open := 0.14 + 0.16 * maxf(0.0, sin(_time * 1.1 + i * 2.4)) * calm - 0.3 * _tuck + 0.45 * maxf(stretching, clack[i]) - 0.12 * wiping
	_put(ARM + i * 4 + 3, claw * Transform3D(Basis(Vector3.UP, s * open), Vector3(s * 0.42, 0.05, 1.7) * CLAWS[i]))


static func _after_feeler(raised: float) -> float:
	return clampf((raised - ASIDE_BY) / (1.0 - ASIDE_BY), 0.0, 1.0)


## From a to b along z, with y as near `up` as it goes.
static func _along(a: Vector3, b: Vector3, up: Vector3) -> Transform3D:
	var z := (b - a).normalized()
	var x := up.cross(z).normalized()
	return Transform3D(Basis(x, z.cross(x), z), a)


static func _knee(a: Vector3, b: Vector3, l1: float, l2: float, pole: Vector3) -> Vector3:
	var d := b - a
	var length := clampf(d.length(), 0.5, (l1 + l2) * 0.995)
	var u := d.normalized()
	var c := clampf((l1 * l1 + length * length - l2 * l2) / (2.0 * l1 * length), -1, 1)
	return a + u * l1 * c + (pole - u * pole.dot(u)).normalized() * l1 * sqrt(1.0 - c * c)
