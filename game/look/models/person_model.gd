class_name PersonModel
extends Node3D
## A small person: the player, a friend, or somebody met ashore. One drawing on a few joints (look/rig.gd): a head that
## turns, eyes that look and blink, elbows and knees. `action` says what they are doing. From that this works out where the
## hands, the feet, the hips and the head should be, eases them there, and bends the arms and legs to reach.
## "A" is the side at x below 0 and "B" the other, the hand they work with.

signal footfall(left: bool)  ## A foot comes down while they walk.

enum { HIPS, CHEST, HEAD, HAT, TOP, TAIL, EYES, SHUT, BROWS, SMILE, MOUTH, ARM_A, FORE_A, ARM_B, FORE_B, LEG_A, SHIN_A, FOOT_A, LEG_B, SHIN_B, FOOT_B, BACK }

const HAT_ON := Vector3(0, 1.46, -0.02)
const HAT_OFF := Vector3(0, 0.66, 0.34)  ## On the tummy, for lying down.
const LYING := -1.36  ## Not quite flat, because the head is deeper than the heels.
const SHOULDER := Vector3(0.20, 0.90, 0.0)
const ELBOW := Vector3(0.30, 0.70, 0.0)
const WRIST := Vector3(0.31, 0.49, 0.03)
const HIP := Vector3(0.12, 0.42, 0.0)
const KNEE := Vector3(0.12, 0.255, 0.0)
const ANKLE := Vector3(0.12, 0.09, 0.0)
const HANGS := Vector3(0.7, -0.45, -0.6)  ## Which way an elbow points when nothing else is said: out, down and back.
const GESTURE_FOR := {"wave": 2.2, "bow": 1.7, "clap": 2.0, "cheer": 2.0, "dance": 4.4, "twirl": 1.5, "point": 2.0, "laugh": 2.0, "stretch": 2.4, "shrug": 1.5}
const SEATS := ["sit", "floor", "recline", "swing", "lie", "point"]
const SITS := ["sit", "floor", "swing", "recline"]  ## The ones for sitting up.
## What they do when nothing is asked of them, and for how long. The last three also suit somebody sitting down.
const HABITS := {"lean": 5.0, "heels": 3.2, "behind": 7.0, "toe": 3.6, "sleeve": 2.4, "sky": 4.2, "cheek": 2.6, "hands": 3.0}
const SIP := 2.6  ## Seconds a sip takes.

## What they are doing: a word from _work() or _seat(), or both as in "sit:pat", which sits like the first and works like the
## second. Nothing is standing or walking.
var action := ""
var strike := 0.0  ## Set to 1 at the moment a hammer or a hand comes down. In "throw" it is set here when the stone leaves the hand.
var eating := 0.0  ## Set above 0 while eating, whatever else they are doing.
var gesture := ""  ## One of the ten in data/friends.json, on top of whatever else they are doing. See play().
var laden := false  ## Both arms are under something long and heavy.
var holding: Variant = null  ## The shoulder of whoever they hold hands with, in world space, or null.
var at_rest := 0.0  ## 1 when they have sat still for a while and nobody is touching the screen.
var cup := false  ## Holds a small cup and sips from it now and then.
var burden := 0.0  ## How much they have to carry, up to 1. They lean into it.
var pack := ""  ## What they carry on their back (PackModels), or "". dress() puts it on. It comes off while they sit or lie.
var sipping := false  ## Drinks from whatever hold_bowl() put in the hand, every few seconds.
var rungs_from := 0.0  ## How high the foot of the ladder is that they are on. Its rungs are counted from there.
var sway := 0.0  ## Where a swing or a rocking chair is, from -1 at the back to 1 at the front.
var grip: Array[Vector3] = []  ## Where both hands are on the paddle in "paddle", or on what they play in "sit", in the person's own space: left, then right.
var low_roof := false  ## Sits under something. The head and the back keep still enough for any hat to clear it.
var talking := 0.0  ## Seconds left of saying something.
var looks := {}  ## Skin, hair and face, see HeadModels.
var rig := Rig.new()

var _look: Look
var _tall := 1.0  ## How long the body and legs are, how broad, and how big the head, for people who aren't the player.
var _broad := 1.0
var _head := 1.0
var _own := {}  ## What somebody who isn't dressed from the wardrobe is made of: torso, hat, arm (by side), leg, shoe and more.
var _time := 0.0
var _walk := 0.0
var _stride := 0.0
var _speed := 0.0
var _was := Vector3.INF
var _gesture_t := 0.0
var _spun := 0.0
var _contact: Contact
var _can: Node3D
var _mallet: Node3D
var _bowl: Node3D
var _cup: Node3D
var _sip := 0.0  ## Seconds into a sip, or below 0 until the next.
var _seated := ""  ## The two halves of `action`, and how long it has been the same.
var _work := ""
var _doing := ""
var _doing_for := 0.0
var _habit := ""  ## A small thing done for no reason, see HABITS.
var _habit_t := 0.0
var _habit_next := 11.0
var _hat_shown := true
var _packed := 1.0  ## How far the pack is on, from 0 to 1.
# Where things are now, and where they should be. Hands are measured in the chest's own space, feet in the person's.
var _hips := Vector3.ZERO
var _hips_to := Vector3.ZERO
var _lean := Vector3.ZERO
var _lean_to := Vector3.ZERO
var _chest := Vector3.ZERO
var _chest_to := Vector3.ZERO
var _nod := Vector3.ZERO
var _nod_to := Vector3.ZERO
var _hand: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _hand_to: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _pole: Array[Vector3] = [HANGS, HANGS]
var _pole_to: Array[Vector3] = [HANGS, HANGS]
var _foot: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _foot_to: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _toe: Array[float] = [0.0, 0.0]
var _toe_to: Array[float] = [0.0, 0.0]
var _low := [false, false]  ## This hand is given in the person's own space, as for something on the ground.
var _lie := 0.0
var _hat_off := 0.0
# The face.
var _look_at := Vector3.INF
var _look_for := 0.0
var gaze := Vector3.INF  ## A point in the world that they look at whatever else they were asked, while they talk to whoever holds the phone.
var _gaze := Vector2.ZERO  ## Yaw and pitch of the head.
var _eye := Vector2.ZERO  ## The eyes go first.
var _glance := Vector2.ZERO
var _glance_t := 1.0
var _blink := 2.0
var _joy := 0.0  ## Seconds left of smiling with the eyes.
var _awe := 0.0  ## Seconds left of surprise.
var _doze := 0.0  ## 1 is eyes closed.
var _swing := 0.0  ## How far the loose hair and the hat lag behind.
var _swing_v := 0.0
var _hangs := false  ## Their loose hair stays down their back when they turn their head.


# --- What they are made of ----------------------------------------------------------------------------------------


## The player, in what they start with. `dress` changes it.
func build(look: Look) -> void:
	_start(look)
	dress({"body": {"id": "yellow_coat", "dye": ""}, "head": {"id": "rain_hat", "dye": ""}})


## Somebody with clothes of their own: {torso, hat, arm: func(side), leg, shoe, looks, tall, broad, head, more: [[mesh, joint]]}.
func build_own(look: Look, own: Dictionary) -> void:
	_own = own
	looks = own.get("looks", {})
	_tall = own.get("tall", 1.0)
	_broad = own.get("broad", 1.0)
	_head = own.get("head", 1.0)
	_start(look)
	_put_on(own.torso, own.get("hat"), own.get("neck"), own.arm, own.leg, own.shoe, own.get("over"), own.get("more", []), false)


func _start(look: Look) -> void:
	_look = look
	rig.material_override = look.folk
	rig.lighten_shadow()
	add_child(rig)
	var up := Vector3(_broad, _tall, 1.0)
	var top := Vector3(0, 0.97 * _tall, 0)
	rig.joint("hips", HIP * Vector3(0, _tall, 0))
	rig.joint("chest", Vector3(0, 0.52 * _tall, 0), "hips")
	rig.joint("head", top, "chest")
	rig.joint("hat", top + (HAT_ON - Vector3(0, 0.97, 0)) * _head, "head")
	rig.joint("top", top + Vector3(0, 0.45, 0) * _head, "head")
	rig.joint("tail", top + Vector3(0, 0.33, -0.26) * _head, "head")
	for part: String in ["eyes", "shut"]:
		rig.joint(part, top + Vector3(0, 0.28, 0.27) * _head, "head")
	rig.joint("brows", top + Vector3(0, 0.37, 0.27) * _head, "head")
	rig.joint("smile", top + Vector3(0, 0.18, 0.28) * _head, "head")
	rig.joint("mouth", top + Vector3(0, 0.185, 0.27) * _head, "head")
	for side: Array in [["_a", -1.0], ["_b", 1.0]]:
		var s := Vector3(side[1], 1, 1)
		rig.joint("arm" + side[0], SHOULDER * up * s, "chest")
		rig.joint("fore" + side[0], ELBOW * up * s, "chest")
	for side: Array in [["_a", -1.0], ["_b", 1.0]]:
		var s := Vector3(side[1], 1, 1)
		rig.joint("leg" + side[0], HIP * up * s)
		rig.joint("shin" + side[0], KNEE * up * s)
		rig.joint("foot" + side[0], ANKLE * up * s)
	rig.joint("back", PackModels.AT * up, "chest")
	for i in 2:
		_hand[i] = _side(WRIST, i)
		_foot[i] = _side(ANKLE, i)
	rig.stretch(SHUT, Vector3.ZERO)
	rig.stretch(MOUTH, Vector3.ZERO)
	_contact = Contact.under(self, Vector2(0.44, 0.44), 0.62)
	var can := MeshKit.new(2)
	can.tube([Vector3(0.12, -0.66, 0.05), Vector3(0.12, -0.44, 0.05)], [0.12, 0.1], Color("6fa0a8"), 9, 1)
	can.tube([Vector3(0.12, -0.6, 0.12), Vector3(0.12, -0.44, 0.36)], [0.035, 0.03], Color("6fa0a8"), 5, 1)
	_can = look.put(can, self)
	_can.visible = false
	var mallet := MeshKit.new(2)
	mallet.stick(Vector3(0.11, -0.41, -0.06), Vector3(0.11, -0.41, 0.36), 0.026, Color("a98a66"), 6)
	mallet.tube([Vector3(0.11, -0.56, 0.36), Vector3(0.11, -0.26, 0.36)], [0.085, 0.085], Color("7f624c"), 9, 1)
	_mallet = look.put(mallet, self)
	_mallet.visible = false
	var small := MeshKit.new(2)
	small.tube([Vector3(0, -0.045, 0), Vector3(0, 0.045, 0)], [0.036, 0.050], Color("f3ead8"), 10, 1)
	small.ball(Vector3(0, 0.044, 0), Vector3(0.042, 0.006, 0.042), Color("7a4a30"), 10, 3)
	_cup = look.put(small, self)
	_cup.visible = false


static func _side(at: Vector3, i: int) -> Vector3:
	return at if i == 1 else Vector3(-at.x, at.y, at.z)


func _put_on(torso: Mesh, hat: Mesh, neck: Mesh, arm: Callable, leg: Mesh, shoe: Mesh, over: Mesh, more: Array, rosy: bool) -> void:
	_hat_shown = hat != null
	var body := Transform3D(Basis.from_scale(Vector3(_broad, _tall, _broad)), Vector3.ZERO)
	var crown := Transform3D(Basis.from_scale(Vector3.ONE * _head), Vector3(0, 0.97 * _tall - 0.97 * _head, 0))
	var parts := [[torso, "hips", "chest", func(p: Vector3) -> float: return smoothstep(0.46 * _tall, 0.74 * _tall, p.y), body]]
	if neck:
		parts.append([neck, "chest", body])
	for part: Array in HeadModels.parts(looks, rosy):
		if part[1] != "top" or hat == null:
			parts.append([part[0], part[1], crown])
	if hat:
		parts.append([hat, "hat", crown * Transform3D(Basis.IDENTITY, HAT_ON)])
	for side: Array in [["_a", -1.0], ["_b", 1.0]]:
		var s := Vector3(side[1], 1, 1)
		var up := Vector3(_broad, _tall, 1.0)
		var elbow: float = ELBOW.y * _tall
		parts.append([arm.call(side[1]), "arm" + side[0], "fore" + side[0], func(p: Vector3) -> float: return smoothstep(elbow + 0.055, elbow - 0.055, p.y),
				Transform3D(Basis.from_scale(Vector3(1, _tall, 1)), SHOULDER * up * s)])
		var knee: float = KNEE.y * _tall
		parts.append([leg, "leg" + side[0], "shin" + side[0], func(p: Vector3) -> float: return smoothstep(knee + 0.05, knee - 0.05, p.y),
				Transform3D(Basis.from_scale(Vector3(1, _tall, 1)), HIP * up * s)])
		var down := Transform3D(Basis.IDENTITY, Vector3(HIP.x * _broad * side[1], 0.42, 0))  # Feet stay on the ground however tall.
		parts.append([shoe, "foot" + side[0], down])
		if over:
			parts.append([over, "shin" + side[0], "foot" + side[0], func(p: Vector3) -> float: return smoothstep(0.20, 0.08, p.y), down])
	for part: Array in more:
		parts.append([part[0], part[1], crown if part[1] in ["head", "hat", "tail"] else body])
	rig.wear(parts)
	_hangs = looks.get("hair", "") in HeadModels.HANGS


## Puts on what is worn: slot to {id, dye}. With `rosy` cheeks after a meal.
func dress(worn: Dictionary, rosy := false) -> void:
	var body: Dictionary = worn.get("body", {"id": "", "dye": ""})
	pack = worn.get("back", {}).get("id", "")
	var skin := HeadModels.skin(looks)
	var foot := ClothesModels.on_foot(worn.get("feet"), skin)
	var carried := [[PackModels.worn(pack), "back"]] if pack != "" else []
	if worn.has("side"):
		carried.append([ClothesModels.as_it_is(ClothesModels.side(worn.side.id, worn.side.dye, body.id), worn.side), "chest"])
	if worn.has("lent"):
		_put_on(LentCoat.torso(), ClothesModels.as_it_is(ClothesModels.hat(worn.head.id, worn.head.dye), worn.head) if worn.has("head") else null, null, LentCoat.arm,
			ClothesModels.on_skin(ClothesModels.leg(body.id, body.dye), skin), foot[0], foot[1], [], rosy)
		return
	var cut := ClothesModels.limbs(body.id)  # Bare arms and legs are neither wet nor marked.
	_put_on(ClothesModels.as_it_is(ClothesModels.on_skin(ClothesModels.torso(body.id, body.dye), skin), body),
		ClothesModels.as_it_is(ClothesModels.hat(worn.head.id, worn.head.dye), worn.head) if worn.has("head") else null,
		ClothesModels.as_it_is(ClothesModels.neck(worn.neck.id, worn.neck.dye), worn.neck) if worn.has("neck") else null,
		func(s: float) -> Mesh: return ClothesModels.as_it_is(ClothesModels.on_skin(ClothesModels.arm(body.id, body.dye, s), skin), body if cut[0] != ClothesModels.SKIN else {}, false),
		ClothesModels.as_it_is(ClothesModels.on_skin(ClothesModels.leg(body.id, body.dye), skin), body if cut[1] != ClothesModels.SKIN else {}),
		foot[0], foot[1], carried, rosy)


## A moment of brightness, as a thing has when touched.
func flash() -> void:
	rig.set_instance_shader_parameter("flash", 0.8)
	create_tween().tween_method(func(v: float) -> void: rig.set_instance_shader_parameter("flash", v), 0.8, 0.0, 0.6)


## Rubs them for a moment, in front of something warm.
func warm_hands() -> void:
	_habit = "hands"
	_habit_t = 0.0
	_doing_for = 4.0


## A bowl to eat from, held in front with one hand.
func hold_bowl(look: Look, dish: Mesh) -> void:
	if _bowl:
		_bowl.queue_free()
		_bowl = null
	eating = 0.0
	if dish == null:
		return
	_bowl = Node3D.new()
	add_child(_bowl)
	look.put_mesh(dish, _bowl, Vector3.ZERO, false)


# --- For everybody else -------------------------------------------------------------------------------------------


## Turns the head, and the eyes before it, towards a point in the world.
func look_at_point(world: Vector3, seconds := 2.0) -> void:
	_look_at = world
	_look_for = seconds


## Smiles with the eyes for a while.
func be_glad(seconds := 1.5) -> void:
	_joy = maxf(_joy, seconds)


## Eyes wide and brows up for a moment.
func be_amazed(seconds := 1.0) -> void:
	_awe = maxf(_awe, seconds)


## Where a hand is in the world: -1 is the side at x below 0, 1 the other.
func hand(side: float) -> Vector3:
	var i := 0 if side < 0.0 else 1
	return rig.spot(FORE_A if i == 0 else FORE_B, _side(WRIST * Vector3(_broad, _tall, 1.0), i))


## The middle of the face, in the world.
func face() -> Vector3:
	return rig.spot(HEAD, Vector3(0, 0.97 * _tall + 0.27 * _head, 0.27 * _head))


## Starts a gesture. It ends by itself, or when they walk off.
func play(what: String) -> void:
	_stop_gesture()
	gesture = what if GESTURE_FOR.has(what) else ""


func _stop_gesture() -> void:
	rotation.y -= _spun  # Never left facing half way round.
	_spun = 0.0
	gesture = ""
	_gesture_t = 0.0


# --- Every frame --------------------------------------------------------------------------------------------------


func step(dt: float, walking: bool) -> void:
	_time += dt
	strike = move_toward(strike, 0.0, dt * 3.4)
	_pace(dt, walking)
	_stand()
	if action != _doing:
		_doing = action
		_doing_for = 0.0
	_doing_for += dt
	var both := action.split(":")
	_seated = both[0] if both[0] in SEATS else ""
	_work = both[both.size() - 1] if both[both.size() - 1] not in SEATS else ""
	if _seated == "" and _work in ["mend", "knit"]:
		_seated = "floor"
	_sit_down()
	if _seated == "":
		_do(dt)
	else:  # Only the arms and the head work.
		var hips := _hips_to
		var lean := _lean_to
		var feet := _foot_to.duplicate()
		var toes := _toe_to.duplicate()
		_do(dt)
		_hips_to = hips
		_lean_to = lean
		_foot_to = feet
		_toe_to = toes
	_pass_time(dt, walking)
	if gesture != "":
		_gesture(dt, walking)
	if eating > 0.0:
		_eat()
	if laden and _seated == "" and _work == "" and eating <= 0.0:
		_hands(Vector3(-0.21, 0.60, 0.31), Vector3(0.21, 0.60, 0.31))
		_lean_to.x -= 0.07
	elif holding != null and is_inside_tree() and eating <= 0.0 and _seated != "lie":
		_reach()
	if _seated == "" and _work == "" or _seated in ["sit", "floor", "recline"]:
		_drink(dt)
	if low_roof and _seated != "":
		_hips_to = Vector3(_hips_to.x * 0.3, minf(_hips_to.y, 0.0), _hips_to.z)
		_lean_to = Vector3.ZERO
		_chest_to *= Vector3(0.0, 1.0, 0.0)
		_nod_to *= Vector3(0.0, 1.0, 0.0)
	if _seated == "" and burden > 0.0:
		_lean_to.x += 0.16 * burden
		_nod_to.x -= 0.10 * burden
	_ease(dt)
	_go_along()
	_face(dt)
	_bend()
	if pack != "":
		_packed = move_toward(_packed, float(_seated == ""), dt * 5.0)
		rig.stretch(BACK, Vector3.ONE * smoothstep(0.0, 1.0, _packed))
	_carry()
	rig.show_pose()


## How fast they are really going, so that a planted foot stays where it is.
func _pace(dt: float, walking: bool) -> void:
	_walk = move_toward(_walk, float(walking), dt * 7.0)
	var here := global_position if is_inside_tree() else position
	var gone := Vector2(here.x - _was.x, here.z - _was.z).length() if _was != Vector3.INF else 0.0
	_was = here
	var now := gone / maxf(dt, 0.001)
	if now > 12.0:  # Moved by somebody else.
		now = _speed
	_speed = lerpf(_speed, maxf(now, 1.6) if walking else 0.0, 1.0 - exp(-dt * 10.0))
	if walking:
		var before := _stride
		_stride = fposmod(_stride + dt * _speed / 1.18, 1.0)
		if _stride < before:
			footfall.emit(true)
		elif before < 0.5 and _stride >= 0.5:
			footfall.emit(false)


## Standing at ease: the start of every pose.
func _stand() -> void:
	_hips_to = Vector3.ZERO
	_lean_to = Vector3.ZERO
	_chest_to = Vector3.ZERO
	_nod_to = Vector3.ZERO
	for i in 2:
		_low[i] = false
		_hand_to[i] = _side(WRIST, i)
		_pole_to[i] = _side(HANGS, i)
		_foot_to[i] = _side(ANKLE, i)
		_toe_to[i] = 0.0


func _hands(a: Vector3, b: Vector3) -> void:
	_hand_to[0] = a
	_hand_to[1] = b


## Knees bent and hands near the ground, `down` from 0 to 1.
func _crouch(down := 1.0) -> void:
	_hips_to = Vector3(0, -0.14, -0.17) * down
	_lean_to.x = 0.06 * down
	_chest_to.x = 0.15 * down
	_nod_to.x = 0.14 * down
	_foot_to[0] = Vector3(-0.15, 0.09, 0.03)
	_foot_to[1] = Vector3(0.15, 0.09, -0.03)


## Where the hips and legs are when they are not standing, with the hands in the lap.
func _sit_down() -> void:
	var t := _time
	match _seated:
		"sit":
			_sit(1.0)
			if grip.size() == 2:
				_hands(grip[0], grip[1])
				_pole_to = [Vector3(-1, -0.35, -0.3), Vector3(1, -0.35, -0.3)]
		"point": _sit(0.6)
		"swing":
			_sit(0.0)
			for i in 2:
				_foot_to[i] += Vector3(0, 0.05 * absf(sway), 0.17 * sway)
				_toe_to[i] = -0.25 - 0.45 * sway
			_lean_to.x = -0.13 * sway
			_nod_to.x = 0.10 * sway
			_hands(Vector3(-0.45, 0.96, 0.10), Vector3(0.45, 0.96, 0.10))
			_pole_to = [Vector3(-1, -0.5, -0.4), Vector3(1, -0.5, -0.4)]
		"recline":
			_lean_to.x = -0.34
			_chest_to.x = -0.27
			_nod_to.x = 0.30
			_foot_to[0] = Vector3(-0.13, 0.37, 0.36)
			_foot_to[1] = Vector3(0.11, 0.40, 0.35)
			_toe_to = [-0.95, -1.05 - 0.10 * maxf(0.0, sin(t * 1.1))]
			_hands(Vector3(-0.17, 0.62, 0.27), Vector3(0.17, 0.62, 0.27))
		"floor":
			var toes := 0.12 * sin(t * 0.9)
			_foot_to[0] = Vector3(-0.15, 0.41, 0.33)
			_foot_to[1] = Vector3(0.15, 0.41, 0.33)
			_toe_to = [-1.25 - toes, -1.25 + toes]
			_hands(Vector3(-0.27, 0.52, 0.17), Vector3(0.27, 0.52, 0.17))
			_chest_to.x = -0.02
		"lie":
			_hands(Vector3(-0.22, 0.66, 0.30), Vector3(0.22, 0.66, 0.30))
			_foot_to[0] = Vector3(-0.13, 0.085, 0.0)
			_foot_to[1] = Vector3(0.13, 0.085, 0.0)


func _do(_dt: float) -> void:
	var t := _time
	var hit := smoothstep(0.1, 0.8, strike)
	match _work if _seated != "point" else "point":
		"water":
			_hands(Vector3(-0.27, 0.60, 0.16), Vector3(0.25, 0.74 + 0.012 * sin(t * 3.0), 0.33))
			_pole_to[1] = Vector3(0.9, 0.1, -0.3)
			_chest_to = Vector3(0.05, -0.10, -0.04)
			_nod_to.x = 0.20
		"pick":
			_crouch()
			_hands(Vector3(-0.13, 0.42, 0.33 + 0.02 * sin(t * 9.0)), Vector3(0.12, 0.40 + 0.05 * sin(t * 9.0), 0.36))
		"dig":
			_crouch()
			_hands(Vector3(-0.13, 0.40 + 0.06 * sin(t * 9.0), 0.36 - 0.05 * cos(t * 9.0)), Vector3(0.13, 0.40 - 0.06 * sin(t * 9.0), 0.36 + 0.05 * cos(t * 9.0)))
		"pat":
			_crouch()
			_hands(Vector3(-0.24, 0.50, 0.20), Vector3(0.10, lerpf(0.68, 0.44, hit), 0.38))
		"splash":
			var up := maxf(0.0, sin(t * 6.0))
			_crouch()
			_hands(Vector3(-0.12, 0.42 + 0.34 * up, 0.38), Vector3(0.12, 0.42 + 0.34 * up, 0.38))
		"hammer":
			_hands(Vector3(-0.16, 0.66, 0.34), Vector3(lerpf(0.52, 0.24, hit), lerpf(1.10, 0.66, hit), lerpf(0.06, 0.36, hit)))
			_pole_to[1] = Vector3(0.9, 0.1, -0.4)
			_hips_to = Vector3(0, -0.05 * hit, -0.03)
			_chest_to = Vector3(0.03 + 0.10 * hit, lerpf(-0.18, 0.12, hit), 0)
			_nod_to.x = 0.16
		"tie":
			_hands(Vector3(-0.07 + 0.03 * sin(t * 13.0), 0.80, 0.33 + 0.02 * cos(t * 13.0)), Vector3(0.07 - 0.03 * sin(t * 13.0), 0.81, 0.33 - 0.02 * cos(t * 13.0)))
			_nod_to.x = 0.18
		"stir":
			_hands(Vector3(-0.30, 0.62, 0.12), Vector3(0.12 + 0.07 * cos(t * 5.0), 0.70, 0.34 + 0.06 * sin(t * 5.0)))
			_pole_to[0] = Vector3(-1.0, 0.0, -0.5)
			_chest_to = Vector3(0.05, 0.05 * cos(t * 5.0), 0)
			_nod_to.x = 0.18
		"hug":
			_hands(Vector3(-0.08, 0.80, 0.34), Vector3(0.08, 0.76, 0.35))
			_pole_to = [Vector3(-1, 0, 0.1), Vector3(1, 0, 0.1)]
			_chest_to = Vector3(0.10, 0.10 * sin(t * 4.0), 0)
			_nod_to = Vector3(0.10, 0, 0.12)
			_joy = maxf(_joy, 0.2)
		"draw":  # On something held in the other hand.
			var busy := smoothstep(0.0, 0.3, sin(t * 0.6))
			_hands(Vector3(-0.11, 0.72, 0.33), Vector3(0.10 + 0.03 * sin(t * 7.0) * busy, 0.80, 0.36 + 0.02 * sin(t * 3.1) * busy))
			_nod_to.x = 0.20 * float(_look_for <= 0.0)
		"wave": _wave(1.0)
		"point":
			_hands(Vector3(-0.27, 0.55, 0.20), Vector3(0.23, 0.96, 0.42))
			_pole_to[1] = Vector3(0.6, -0.6, -0.2)
			_nod_to.x = -0.06
		"paint":  # A dab, a look, another dab somewhere else.
			var dab := smoothstep(0.35, 0.9, sin(t * 4.2)) * smoothstep(-0.4, 0.0, sin(t * 0.7))
			_hands(Vector3(-0.23, 0.70, 0.27), Vector3(0.17 + 0.07 * sin(t * 0.53), 0.93 + 0.08 * sin(t * 0.81), 0.35 + 0.07 * dab))
			_pole_to[1] = Vector3(0.9, -0.5, -0.2)
			_nod_to.z = 0.10 * sin(t * 0.35)
		"mend":  # The needle hand comes up and away with the thread.
			var pull := smoothstep(-0.2, 0.9, sin(t * 2.6))
			_hands(Vector3(-0.08, 0.62, 0.33), Vector3(0.06 + 0.13 * pull, 0.64 + 0.12 * pull, 0.35 - 0.02 * pull))
			_chest_to.x = 0.07
			_nod_to.x = 0.22
		"knit":
			_hands(Vector3(-0.075 - 0.015 * sin(t * 7.0), 0.64 + 0.012 * sin(t * 7.0), 0.33), Vector3(0.075 + 0.015 * sin(t * 7.0 + 1.6), 0.64 + 0.018 * cos(t * 7.0), 0.33))
			_nod_to.x = 0.12
		"haul":  # Hand over hand on a rope that comes from in front.
			var q := sin(t * 3.2)
			_hands(Vector3(-0.06, 0.78, 0.31 + 0.10 * q), Vector3(0.06, 0.78, 0.31 - 0.10 * q))
			_hips_to = Vector3(0, -0.05, -0.07)
			_lean_to.x = -0.10
			_chest_to = Vector3(0.02, 0.16 * q, 0)
			_foot_to[0].z = 0.10
			_foot_to[1].z = -0.10
		"climb":  # On the ladder at home. Each hand and foot stays on its rung while the body goes by, and then takes the next but one.
			for i in 2:
				var at := fposmod((position.y - rungs_from) / (2.0 * Climbing.RUNG) + 0.5 * i, 1.0)
				var gone := at if at < 0.6 else 0.6 * (1.0 - smoothstep(0.6, 1.0, at))
				var step_ := fposmod(at + 0.5, 1.0)  # The foot on the other side.
				var fell := step_ if step_ < 0.6 else 0.6 * (1.0 - smoothstep(0.6, 1.0, step_))
				var off := sin(clampf((at - 0.6) / 0.4, 0.0, 1.0) * PI)
				var lift := sin(clampf((step_ - 0.6) / 0.4, 0.0, 1.0) * PI)
				_hand_to[i] = _side(Vector3(0.17, 1.07 - gone * 2.0 * Climbing.RUNG, 0.34 - 0.07 * off), i)
				_pole_to[i] = _side(Vector3(0.9, -0.4, -0.3), i)
				_foot_to[i] = _side(Vector3(0.11, 0.62 - fell * 2.0 * Climbing.RUNG, 0.24 - 0.08 * lift), i)
				_toe_to[i] = -0.15
			_hips_to = Vector3(0.03 * sin((position.y - rungs_from) / Climbing.RUNG * PI), 0.0, -0.05)
			_nod_to.x = -0.12
		"hold": _hands(Vector3(-0.13, 0.68, 0.33), Vector3(0.13, 0.68, 0.33))
		"throw":
			var back := smoothstep(0.0, 0.30, _doing_for) * (1.0 - smoothstep(0.34, 0.48, _doing_for))
			var on := smoothstep(0.34, 0.48, _doing_for) * (1.0 - smoothstep(0.75, 1.3, _doing_for))
			_hand_to[1] = WRIST.lerp(Vector3(0.50, 0.80, -0.16), back).lerp(Vector3(0.24, 0.92, 0.44), on)
			_pole_to[1] = Vector3(1.0, -0.2, -0.4)
			_chest_to.y = -0.42 * back + 0.30 * on
			_hips_to = Vector3(0, -0.04 * back, -0.05 * back + 0.05 * on)
			_foot_to[0].z = 0.12 * maxf(back, on)
			if _doing_for >= 0.44 and _doing_for - _dt < 0.44:
				strike = 1.0
		"offer":  # Up over the head, for somebody a good deal taller.
			var k := smoothstep(0.0, 1.0, _doing_for)
			_hands(Vector3(-0.13, lerpf(0.68, 1.26, k), 0.34), Vector3(0.13, lerpf(0.68, 1.26, k), 0.34))
			_nod_to.x = -0.30 * k
			_lean_to.x = -0.05 * k
		"give":
			var k := smoothstep(0.0, 0.5, _doing_for)
			_hands(Vector3(-0.12, 0.72 + 0.06 * k, 0.33 + 0.09 * k), Vector3(0.12, 0.72 + 0.06 * k, 0.33 + 0.09 * k))
			_chest_to.x = 0.10 * k
		"paddle":
			if grip.size() == 2:
				_hands(grip[0], grip[1])
				_pole_to = [Vector3(-1, -0.35, -0.3), Vector3(1, -0.35, -0.3)]
		"take":
			var k := smoothstep(0.0, 0.5, _doing_for) * (1.0 - smoothstep(0.9, 1.5, _doing_for))
			_hands(Vector3(-0.12, 0.70 + 0.08 * k, 0.33 + 0.09 * k), Vector3(0.12, 0.70 + 0.08 * k, 0.33 + 0.09 * k))
			_chest_to.x = 0.10 * k
			_joy = maxf(_joy, 0.1 * float(_doing_for > 0.9 and _doing_for < 2.4))


## On something, with the legs over its edge. `loose` is how much they swing.
func _sit(loose: float) -> void:
	var sway := 0.05 * sin(_time * 1.7) * loose * (0.4 + 0.6 * at_rest)
	_foot_to[0] = Vector3(-0.13, 0.27, 0.27 + sway)
	_foot_to[1] = Vector3(0.13, 0.27, 0.27 - sway)
	_toe_to[0] = -0.25 - sway * 3.0
	_toe_to[1] = -0.25 + sway * 3.0
	_hands(Vector3(-0.24, 0.52, 0.19), Vector3(0.24, 0.52, 0.19))
	_hips_to = Vector3(0, 0.025, 0.02)


## The elbow out at shoulder height, the hand beside the face and under the brim of any hat.
func _wave(k: float) -> void:
	var to := Vector3(0.56 + 0.065 * sin(_time * 9.0), 1.10 - 0.02 * absf(sin(_time * 9.0)), 0.10)
	_hand_to[1] = _hand_to[1].lerp(to, k)
	_pole_to[1] = Vector3(0.9, -0.5, 0.0)
	_chest_to.z += -0.05 * k
	_nod_to.z += 0.06 * k  # Away from the arm, so that hair stays clear of it.


func _eat() -> void:
	var bite := smoothstep(0.15, 0.75, sin(_time * 3.4))
	_hand_to[1] = Vector3(0.10, 0.76, 0.33)
	_pole_to[1] = Vector3(0.9, -0.4, -0.2)
	_hand_to[0] = Vector3(-0.04, 0.80, 0.34).lerp(Vector3(-0.05, 1.05, 0.33), bite)
	_pole_to[0] = Vector3(-1.0, -0.2, 0.0)
	_low = [false, false]
	_nod_to.x += 0.14 - 0.10 * bite


## The arm nearest somebody else's hand reaches for it.
func _reach() -> void:
	var to: Vector3 = global_transform.affine_inverse() * (holding as Vector3)
	var i := 0 if to.x < 0.0 else 1
	var from := _side(SHOULDER, i)
	var d := to - from
	var flat := maxf(0.05, Vector2(d.x, d.z).length() * 0.5)
	var arm := 0.42
	var dir := Vector3(d.x, 0, d.z).normalized() * minf(flat, arm * 0.96)
	dir.y = -sqrt(maxf(0.01, arm * arm - flat * flat)) if flat < arm else -0.12
	_hand_to[i] = from + dir.normalized() * arm
	_low[i] = true


## A sip now and then. The cup is in the hand they work with.
func _drink(dt: float) -> void:
	if not cup and not (sipping and _bowl):
		_sip = -2.0
		return
	_sip += dt
	if _sip > SIP:
		_sip = -randf_range(14.0, 28.0) if cup else -randf_range(3.0, 6.0)
	var up := smoothstep(0.0, 0.8, _sip) * (1.0 - smoothstep(SIP - 0.7, SIP, _sip))
	_hand_to[1] = Vector3(0.15, 0.70, 0.31).lerp(Vector3(0.05, 1.03, 0.36), up)
	_pole_to[1] = Vector3(1.0, -0.4, -0.1)
	_low[1] = false
	_nod_to.x -= 0.08 * smoothstep(0.5, 1.0, up)
	_doze = maxf(_doze, 0.9 * smoothstep(0.8, 1.0, up))


## Standing or sitting with nothing to do, people shift about, look at the sky, or nod off.
func _pass_time(dt: float, walking: bool) -> void:
	var free := not walking and _work == "" and _seated in ["", "sit", "floor", "recline"] and gesture == "" and eating <= 0.0 and holding == null
	if not free or _doing_for < 4.0:
		_habit = ""
		_habit_next = maxf(_habit_next, 6.0)
		return
	_habit_next -= dt
	if _habit == "" and _habit_next <= 0.0:
		_habit_next = randf_range(9.0, 20.0)
		_habit_t = 0.0
		_habit = "nod" if _seated != "" and at_rest > 0.7 and randf() < 0.5 else HABITS.keys()[randi() % HABITS.size() if _seated == "" else HABITS.size() - 1 - randi() % 3]
		if _habit == "behind" and pack != "":  # There is no room for hands behind it.
			_habit = "lean"
	if _habit == "":
		return
	_habit_t += dt
	var last: float = HABITS.get(_habit, 7.0)
	if _habit_t >= last:
		_habit = ""
		return
	do_habit(_habit, _habit_t, smoothstep(0.0, 0.6, _habit_t) * (1.0 - smoothstep(last - 0.6, last, _habit_t)))


## One moment of a habit, `t` seconds in and `k` of the way into it.
func do_habit(what: String, t: float, k: float) -> void:
	var hands := not cup and not sipping
	match what:
		"lean":  # On one leg, then the other.
			var s := 1.0 if sin(t * 1.3) > 0.0 else -1.0
			_hips_to += Vector3(0.035 * s, -0.006, 0) * k
			_lean_to.z -= 0.035 * s * k
			_chest_to.z += 0.05 * s * k
			_nod_to.z += 0.06 * s * k
		"heels":
			var up := maxf(0.0, sin(t * 3.6)) * k
			_hips_to += Vector3(0, 0.035, 0.015) * up
			for i in 2:
				_foot_to[i].y += 0.035 * up
				_toe_to[i] += 0.45 * up
		"behind":
			if hands:
				_hands(_hand_to[0].lerp(Vector3(-0.09, 0.58, -0.335), k), _hand_to[1].lerp(Vector3(0.09, 0.58, -0.335), k))
				_pole_to = [Vector3(-1, 0, -0.3), Vector3(1, 0, -0.3)]
			_chest_to.x -= 0.05 * k
		"toe":
			_toe_to[1] -= 0.40 * maxf(0.0, sin(t * 8.0)) * k
			_foot_to[1].z += 0.05 * k
		"sleeve":
			if hands:
				_hands(_hand_to[0].lerp(Vector3(-0.14, 0.70, 0.30), k), _hand_to[1].lerp(Vector3(-0.05 + 0.06 * absf(sin(t * 5.0)), 0.74, 0.33), k))
			_nod_to += Vector3(0.18, -0.20, 0) * k
		"sky":
			_nod_to.x -= 0.20 * k
			_eye.y = lerpf(_eye.y, -0.4, k)
		"cheek":
			if hands:
				_hand_to[0] = _hand_to[0].lerp(Vector3(-0.23, 1.02 + 0.012 * sin(t * 13.0), 0.27), k)
				_pole_to[0] = Vector3(-0.9, -0.6, 0.1)
			_nod_to.z += 0.12 * k
		"hands":
			if hands:
				var rub := 0.03 * sin(t * 11.0)
				_hands(_hand_to[0].lerp(Vector3(-0.045, 0.72 + rub, 0.33), k), _hand_to[1].lerp(Vector3(0.045, 0.72 - rub, 0.33), k))
		"nod":  # The head sinks, and comes up with a start.
			var asleep := smoothstep(0.5, 5.2, t) * (1.0 - smoothstep(5.5, 5.75, t))
			_nod_to.x += 0.38 * asleep
			_doze = maxf(_doze, minf(1.0, asleep * 1.6))
			if t > 5.6 and t < 5.8:
				be_amazed(0.7)


# --- Gestures -----------------------------------------------------------------------------------------------------


## The arms and the body for a gesture, over what they are doing. Sitting down, only the top half joins in.
func _gesture(dt: float, walking: bool) -> void:
	if walking or _seated == "lie" or _gesture_t >= GESTURE_FOR[gesture]:
		_stop_gesture()
		return
	_gesture_t += dt
	var t := _gesture_t
	var last: float = GESTURE_FOR[gesture]
	var k := smoothstep(0.0, 0.2, t) * (1.0 - smoothstep(last - 0.25, last, t))
	var stands := _seated == ""
	var a := _hand_to[0]
	var b := _hand_to[1]
	var bob := 0.0
	_low = [false, false]
	match gesture:
		"wave":
			_wave(k)
			return
		"bow":
			_lean_to.x += (0.30 if stands else 0.0) * k
			_chest_to.x += 0.34 * k
			_nod_to.x += 0.20 * k
			_hips_to.z -= (0.12 if stands else 0.0) * k
			a = Vector3(-0.16, 0.62, 0.30)
			b = Vector3(0.16, 0.62, 0.30)
		"clap":
			var apart := 0.045 + 0.13 * absf(sin(t * 8.0))
			a = Vector3(-apart, 0.86, 0.36)
			b = Vector3(apart, 0.86, 0.36)
			_joy = maxf(_joy, 0.2)
		"cheer":
			var pump := absf(sin(t * 6.5))
			a = Vector3(-0.57, 1.02 + 0.08 * pump, 0.12)
			b = Vector3(0.57, 1.02 + 0.08 * pump, 0.12)
			bob = pump * 0.13
			_joy = maxf(_joy, 0.2)
			_nod_to.x -= 0.10 * k
		"dance":
			var beat := sin(t * 5.6)
			a = Vector3(-0.38, 0.78 + 0.18 * beat, 0.22)
			b = Vector3(0.38, 0.78 - 0.18 * beat, 0.22)
			_lean_to.z += 0.10 * beat * k
			_hips_to.x += 0.055 * beat * k
			_chest_to.z -= 0.08 * beat * k
			_nod_to.z += 0.14 * beat * k
			bob = absf(beat) * 0.05
			if stands:
				_foot_to[0].y += 0.09 * maxf(0.0, beat) * k
				_foot_to[1].y += 0.09 * maxf(0.0, -beat) * k
			_joy = maxf(_joy, 0.2)
		"twirl":
			a = Vector3(-0.60, 0.82, 0.0)
			b = Vector3(0.60, 0.82, 0.0)
			bob = 0.04 * sin(clampf(t / last, 0.0, 1.0) * PI)
			if stands:
				var to := TAU * smoothstep(0.1, last - 0.2, t)
				rotation.y += to - _spun
				_spun = to
		"point":
			b = Vector3(0.22, 0.95, 0.42)
			_pole_to[1] = Vector3(0.6, -0.6, -0.2)
		"laugh":
			a = Vector3(-0.12, 0.66, 0.29)
			b = Vector3(0.12, 0.66, 0.29)
			bob = 0.022 * absf(sin(t * 13.0))
			_chest_to.x -= 0.10 * k
			_nod_to.x -= (0.16 - 0.06 * absf(sin(t * 13.0))) * k
			_joy = maxf(_joy, 0.2)
		"stretch":
			var up := smoothstep(0.1, 0.9, t)
			a = Vector3(-0.58, 0.78 + 0.30 * up, 0.05)
			b = Vector3(0.58, 0.78 + 0.30 * up, 0.05)
			_chest_to.x -= 0.14 * k
			_nod_to.x -= 0.16 * k
			bob = 0.03 * up
			_doze = maxf(_doze, k * smoothstep(0.3, 0.6, t))
		"shrug":
			a = Vector3(-0.42, 0.76, 0.20)
			b = Vector3(0.42, 0.76, 0.20)
			_nod_to.z += 0.18 * k
			bob = 0.02
	if eating <= 0.0:
		_hand_to[0] = _hand_to[0].lerp(a, k)
		_hand_to[1] = _hand_to[1].lerp(b, k)
	_hips_to.y += (bob if stands else minf(bob, 0.03)) * k


# --- Putting it together ------------------------------------------------------------------------------------------


func _ease(dt: float) -> void:
	var soft := 1.0 - exp(-dt * 10.0)
	var quick := 1.0 - exp(-dt * (26.0 if _work in ["hammer", "pat", "tie", "throw"] or gesture != "" else 14.0))
	_hips = _hips.lerp(_hips_to, soft)
	_lean = _lean.lerp(_lean_to, soft)
	_chest = _chest.lerp(_chest_to, soft)
	_nod = _nod.lerp(_nod_to, soft)
	var from_ground := Transform3D.IDENTITY
	if _low[0] or _low[1]:
		from_ground = rig.of(CHEST).affine_inverse()
	for i in 2:
		_hand[i] = _hand[i].lerp(from_ground * _hand_to[i] if _low[i] else _hand_to[i], quick)
		_pole[i] = _pole[i].lerp(_pole_to[i], soft)
		_foot[i] = _foot[i].lerp(_foot_to[i], quick)
		_toe[i] = lerpf(_toe[i], _toe_to[i], quick)
	_lie = lerpf(_lie, float(_seated == "lie"), soft)
	rotation.x = LYING * _lie if _lie > 0.002 else 0.0
	_hat_off = lerpf(_hat_off, float(_seated == "lie"), soft)


## Feet that step, hips that roll and arms that swing, over whatever else is going on.
func _go_along() -> void:
	if _walk < 0.004:
		return
	var w := _walk
	var fast := clampf(_speed / 2.9, 0.5, 1.5)
	var p := _stride * TAU
	var half := 0.21 * minf(fast, 1.2)
	for i in 2:
		var q := fposmod(_stride + 0.5 * i, 1.0)
		var z: float
		var y := 0.0
		var toe: float
		if q < 0.40:  # Down, and carried back under the body as fast as the ground goes by.
			z = lerpf(half, -half, q / 0.40)
			toe = lerpf(-0.25, 0.30, smoothstep(0.0, 1.0, q / 0.40))
		else:
			var k := (q - 0.40) / 0.60
			z = lerpf(-half, half, smoothstep(0.0, 1.0, k))
			y = 0.115 * sin(k * PI) * fast
			toe = lerpf(0.75, -0.35, smoothstep(0.1, 0.9, k))
		_foot[i] = _foot[i].lerp(_side(ANKLE, i) * Vector3(0.75, 1, 1) + Vector3(0, y, z), w)
		_toe[i] = lerpf(_toe[i], toe, w)
		var back := cos(q * TAU - 0.9)  # The arm goes against the leg on its side.
		if eating <= 0.0 and gesture == "" and (holding == null or action == ""):
			_hand[i] = _hand[i].lerp(_side(Vector3(0.315, 0.64 - 0.06 * back * -1.0, 0.09 - 0.19 * back), i), w * 0.95)
	_hips.y += (0.035 * absf(sin(p + 0.55)) - 0.012) * w * fast
	_hips.x = lerpf(_hips.x, 0.018 * sin(p), w)
	_lean = _lean.lerp(Vector3(0.07 * fast, 0.10 * cos(p), -0.035 * sin(p)), w)
	_chest = _chest.lerp(Vector3(0.05 * fast, -0.20 * cos(p), 0.035 * sin(p)), w)
	_nod = _nod.lerp(Vector3(-0.09 * fast + 0.025 * sin(p * 2.0), 0.10 * cos(p), 0.0), w)


func _face(dt: float) -> void:
	_joy = maxf(0.0, _joy - dt)
	_awe = maxf(0.0, _awe - dt)
	talking = maxf(0.0, talking - dt)
	_look_for = maxf(0.0, _look_for - dt)
	# Where to: a point somebody asked for, or a glance about now and then.
	var to := _glance
	if gaze != Vector3.INF:
		look_at_point(gaze, 0.3)
	if _look_for > 0.0 and is_inside_tree():
		var here := (rig.global_transform * rig.of(CHEST)).affine_inverse() * _look_at - Vector3(0, 1.22 * _tall, 0)
		to = Vector2(atan2(here.x, here.z), -atan2(here.y, Vector2(here.x, here.z).length()))
		if absf(to.x) > 2.2:  # Behind them. They give up rather than crane.
			to = Vector2.ZERO
	else:
		_glance_t -= dt
		if _glance_t <= 0.0:
			_glance_t = randf_range(1.6, 5.0)
			_glance = Vector2.ZERO if randf() < 0.45 else Vector2(randf_range(-0.7, 0.7), randf_range(-0.10, 0.08))
	if (_seated == "lie" or _work not in ["", "wave", "hold", "give", "take"]) and _look_for <= 0.0:
		to = Vector2.ZERO
	to = Vector2(clampf(to.x, -1.05, 1.05), clampf(to.y, -0.45, 0.42))
	_eye = _eye.lerp(to, 1.0 - exp(-dt * 16.0))
	_gaze = _gaze.lerp(to * (0.82 if gesture not in ["bow", "laugh", "stretch", "cheer", "dance"] else 0.2), 1.0 - exp(-dt * 6.5))
	var ahead := (_eye - Vector2(_gaze.x, clampf(_gaze.y, -0.12, 0.20))).limit_length(0.5)
	# Blinks, now and then two at once.
	_blink -= dt
	if _blink < -0.13:
		_blink = 0.16 if randf() < 0.15 else randf_range(2.2, 5.5)
	var asleep := _seated == "lie" and _look_for <= 0.0
	_doze = move_toward(_doze, float(asleep), dt * (1.2 if asleep else 5.0))
	var glad := _joy > 0.0 or gesture in ["laugh", "cheer"]
	var open := 1.0 - _doze
	if _blink < 0.0:
		open = 0.12
	if _awe > 0.0:
		open *= 1.14
	var shows_shut := glad or _doze > 0.92
	rig.shift(EYES, Vector3(ahead.x * 0.030 + _gaze.x * 0.008, -ahead.y * 0.026, -0.004 * absf(ahead.x)))
	rig.stretch(EYES, Vector3.ZERO if shows_shut else Vector3(1.0, maxf(open, 0.10), 1.0))
	rig.stretch(SHUT, Vector3.ZERO if not shows_shut else Vector3(1.0, 1.0 if glad else -0.8, 1.0))
	rig.shift(BROWS, Vector3(0, 0.016 * smoothstep(0.0, 0.2, _awe) + (0.010 if glad else 0.0) - 0.006 * _doze, 0))
	var mouth := 0.0
	if gesture == "laugh" or gesture == "cheer":
		mouth = 0.85 + 0.25 * absf(sin(_time * 11.0))
	elif eating > 0.0:
		mouth = maxf(0.0, sin(_time * 3.4)) * 0.8
	elif talking > 0.0:
		mouth = 0.25 + 0.6 * absf(sin(_time * 11.0) * sin(_time * 4.3))
	elif _awe > 0.0:
		mouth = 0.55
	elif gesture == "stretch":
		mouth = _doze
	rig.stretch(MOUTH, Vector3(0.75 + 0.25 * mouth, mouth, 1.0) if mouth > 0.12 else Vector3.ZERO)
	rig.stretch(SMILE, Vector3.ONE if mouth <= 0.12 else Vector3.ZERO)
	# Loose hair and the hat come after the head.
	_swing_v += ((_hips.y - _swing) * 160.0 - _swing_v * 9.0) * dt
	_swing += _swing_v * dt


## Turns all of that into joints.
func _bend() -> void:
	var breath := sin(_time * 1.9)
	var broad := Vector3(_broad, _tall, 1.0)
	rig.shift(HIPS, _hips)
	rig.turn(HIPS, _lean)
	rig.turn(CHEST, _chest + Vector3(0.006 * breath, 0, 0))
	rig.stretch(CHEST, Vector3(1.0 + 0.004 * breath, 1.0 + 0.005 * breath, 1.0 + 0.012 * breath))
	var tip := 0.0 if low_roof and _seated != "" else clampf(_gaze.y, -0.12, 0.20)  # No more than this, for the sake of hats under low roofs. The eyes do the rest.
	rig.turn(HEAD, Vector3(_nod.x + tip, _nod.y + _gaze.x, _nod.z))
	var lag := clampf((_hips.y - _swing) * 1.6, -0.12, 0.12)
	if _hat_off > 0.002:  # On the tummy, held with both hands.
		var on := rig._hinge[HAT]
		var head := Basis.from_euler(_nod + Vector3(tip, _gaze.x, 0))
		var neck := rig._hinge[HEAD]
		var off := head.inverse() * (HAT_OFF * broad - neck) + neck
		rig.shift(HAT, (off - on) * _hat_off)
		rig.turn(HAT, Vector3(PI * 0.5 * _hat_off, 0, 0))
	else:
		rig.shift(HAT, Vector3(0, maxf(0.0, -lag * 0.10), 0))
		rig.turn(HAT, Vector3(lag * 0.35, 0, 0))
	_loose_hair(Vector3(clampf(-lag * 2.2, -0.05, 0.15) + 0.08 * _walk, 0, 0.05 * sin(_time * 1.3)), tip)
	var hips := rig.bent(HIPS)
	for i in 2:
		var shoulder := _side(SHOULDER, i) * broad
		_limb(ARM_A if i == 0 else ARM_B, FORE_A if i == 0 else FORE_B, shoulder, shoulder, _side(ELBOW, i) * broad, _side(WRIST, i) * broad, _hand[i] * broad, _pole[i], 1.25)
		var hip := _side(HIP, i) * broad
		var ankle := _foot[i] * Vector3(_broad, 1.0, 1.0)
		var end := _limb(LEG_A if i == 0 else LEG_B, SHIN_A if i == 0 else SHIN_B, hip, hips * hip, _side(KNEE, i) * broad, _side(ANKLE, i) * broad, ankle, Vector3(0.25 * (i * 2 - 1), 0.35, 1.0), 1.12)
		var foot := FOOT_A if i == 0 else FOOT_B
		rig.turn(foot, Vector3(_toe[i], 0.10 * (i * 2 - 1), 0))
		rig.shift(foot, end - _side(ANKLE, i) * broad)


## The tail of hair, a bun or the end of a scarf: it swings a little, and is flat under the head of somebody lying down.
func _loose_hair(sway: Vector3, tip: float) -> void:
	var up: float = lerpf(1.0, PackModels.HAIR_UP.get(looks.get("hair", ""), 1.0), _packed) if pack != "" else 1.0
	rig.stretch(TAIL, Vector3(1, up, 1.0 - 0.94 * _lie))
	if not _hangs:
		rig.turn(TAIL, sway)
		return
	# Down the back, whichever way the head is turned. The turning is taken away again about the neck, where the head turns.
	var upright := Basis.from_euler(Vector3(_nod.x + tip, _nod.y + _gaze.x, _nod.z)).transposed() * Basis(Vector3.UP, (_nod.y + _gaze.x) * 0.15)
	var from: Vector3 = rig._hinge[TAIL] - rig._hinge[HEAD]
	rig.shift(TAIL, upright * from - from)
	rig.aim(TAIL, upright * Basis.from_euler(sway))


## Bends a limb of two parts so that its end is at `to`, with the middle joint pointing the way of `pole`. It gives a little
## when that is too far. Returns where the end came to.
func _limb(upper: int, lower: int, hinge: Vector3, from: Vector3, mid_rest: Vector3, end_rest: Vector3, to: Vector3, pole: Vector3, give: float) -> Vector3:
	var u := mid_rest - hinge
	var l := end_rest - mid_rest
	var a := u.length()
	var b := l.length()
	var d := to - from
	var far := maxf(d.length(), 0.02)
	var dir := d / far
	var longer := clampf(far / ((a + b) * 0.995), 1.0, give)
	a *= longer
	b *= longer
	far = clampf(far, absf(a - b) + 0.01, (a + b) * 0.998)
	var along := (a * a + far * far - b * b) / (2.0 * far)
	var out := (pole - dir * pole.dot(dir)).normalized()
	var mid := from + dir * along + out * sqrt(maxf(0.0, a * a - along * along))
	var end := from + dir * far
	# The flat the limb bends in keeps it from twisting.
	var side := dir.cross(out)
	var rest_dir := (end_rest - hinge).normalized()
	var rest_side := rest_dir.cross((pole - rest_dir * pole.dot(rest_dir)).normalized())
	rig.aim(upper, _across((mid - from) / a, side) * _across(u.normalized(), rest_side).transposed() * longer)
	rig.shift(upper, from - hinge)
	rig.aim(lower, _across((end - mid) / b, side) * _across(l.normalized(), rest_side).transposed() * longer)
	rig.shift(lower, mid - mid_rest)
	return end


static func _across(dir: Vector3, side: Vector3) -> Basis:
	var x := (side - dir * side.dot(dir)).normalized()
	return Basis(x, dir, x.cross(dir))


## Beside the hand they work with, tipped towards the mouth in the middle of a sip.
func _in_hand(off: Vector3) -> Transform3D:
	var up := smoothstep(0.8, 1.3, _sip) * (1.0 - smoothstep(SIP - 1.0, SIP - 0.6, _sip))
	return Transform3D(Basis(Vector3.RIGHT, -0.75 * up), rig.of(CHEST) * (_hand[1] * Vector3(_broad, _tall, 1.0)) + off)


## What they hold goes where the hand goes.
func _carry() -> void:
	_can.visible = _work == "water"
	_mallet.visible = _work == "hammer"
	_cup.visible = cup and _work == "" and _seated != "lie"
	if _can.visible or _mallet.visible:
		var tool := _can if _can.visible else _mallet
		var arm := Transform3D(Basis.IDENTITY, SHOULDER * Vector3(_broad, _tall, 1.0))  # They are drawn hanging from a straight arm.
		tool.transform = rig.of(FORE_B) * arm
	if _cup.visible:
		_cup.transform = _in_hand(Vector3(-0.055, 0.035, 0.045))
	if _bowl and sipping:
		_bowl.transform = _in_hand(Vector3(-0.055, 0.02, 0.045))
	elif _bowl:
		var at := rig.of(CHEST) * (_hand[1] * Vector3(_broad, _tall, 1.0))
		_bowl.transform = Transform3D(Basis(Vector3.UP, 0.0), at + Vector3(-0.07, 0.055, 0.05))
	_contact.visible = rotation.x > -0.4  # It would stand on edge when the person lies down.
