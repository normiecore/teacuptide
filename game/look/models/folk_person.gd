class_name FolkPerson
extends PersonModel
## Somebody met ashore, who carries something and has a habit of their own. A thing sits at one place on them for each pose,
## and the hand that holds it goes where the thing is, so the two never come apart. Hands never go into a coat, however wide.

const CLEAR := 0.085  ## From their clothes to the middle of a hand.

## What they are busy with while nothing else is going on: see _busy(). world/folk_habits.gd decides when.
var habit := "":
	set(to):
		if to != habit:
			habit = to
			habit_t = 0.0
var habit_t := 0.0  ## Seconds since it began.
var at_table := false  ## With a cup, and what they carry put away. See sit_at_table().
var calm := false  ## Sways less, for a player who asked for less movement.
var minds := {}  ## What world/folk_habits.gd remembers about them from one frame to the next.
## Things they carry: {thing: joint name, at: {pose: place}, a: where that hand holds it, b: the same for the other,
## free: {pose: [which hands let go of it, 0 or 1]}, stir: func(person) -> Transform3D for what it does by itself}.
## A place is a Transform3D on the chest at rest, or [where, Transform3D] on "head", "hand_a", "hand_b", "hands" (half way
## between them) or "ground", or null for put away.
var keeps := []
var outline := []  ## Of the clothes, see FolkClothes, and how deep they are for their width.
var deep := 0.86
var forward := 0.0  ## How far from the back of a seat they sit, for a broad back or something across it.
var stoop := 0.0  ## How far they lean over by themselves.

var _dt := 0.0
var _place: Array[Transform3D] = []
var _on: Array[String] = []
var _shown: Array[float] = []  ## How far each thing has come out, or been put away again.
var _held := Vector2.ONE  ## How firmly each hand keeps to the thing it holds.
var _step := 0.0  ## How far they have moved over to one side.
var _step_to := 0.0
var _faced := 0.0  ## Which way they faced in the last frame, to see them turn.
var _turning := 0.0
var _puff := 0.0


## On a chair at a table with a cup, or up again. Whoever brings them puts them on the chair: AtTable.seat_height("nell").
func sit_at_table(on: bool) -> void:
	at_table = on
	cup = on
	_sip = -4.0  # Not before they have sat down.
	action = "sit" if on else ""


## A drink from the cup now, instead of when they feel like it.
func sip() -> void:
	if at_table and _sip < 0.0 and not calm:
		_sip = 0.0


## What they are doing, as a word for where their things go.
func pose_word() -> String:
	if eating > 0.0:
		return "eat"
	if _seated != "":
		return _seated
	if action != "":
		return action
	return habit if gesture == "" else ""


func _do(dt: float) -> void:
	super(dt)
	_dt = dt
	habit_t += dt
	_puff = move_toward(_puff, 0.0, dt * 3.0)
	_chest_to.x += stoop
	if action == "":
		_busy()
		if calm:
			_hips_to *= 0.35
			_lean_to *= 0.35
			_chest_to *= 0.35
		_step = move_toward(_step, _step_to, dt * 0.35)
		_hips_to.x += _step
		for i in 2:
			_foot_to[i].x += _step
		var turn := absf(angle_difference(_faced, rotation.y)) / maxf(dt, 0.001) if gesture != "twirl" else 0.0
		_turning = lerpf(_turning, minf(turn, 3.0), 1.0 - exp(-dt * 8.0))
		_faced = rotation.y
		var going := maxf(absf(_step_to - _step), _turning - 0.35)
		if going > 0.001:  # First one foot, then the other.
			_foot_to[0 if fmod(_time, 0.5) < 0.25 else 1].y += 0.05


func _sit_down() -> void:
	super()
	if _seated in ["sit", "floor"] and not outline.is_empty():
		_legs_out()


## The small things everybody does, as far as somebody can who is busy or has something under an arm.
func _pass_time(dt: float, walking: bool) -> void:
	super(dt, walking or habit != "")


func do_habit(what: String, t: float, k: float) -> void:
	super("sky" if what in ["cheek", "sleeve"] or what in ["behind", "hands"] and (_carries(0) or _broad > 1.1) else what, t, k)
	if what == "hands":
		_pole_to = [Vector3(-1, -0.1, 0.1), Vector3(1, -0.1, 0.1)]  # Elbows out, past a wide coat.


## Sitting, long and short people alike rest the hem of what they wear on the seat, and hold their legs nearly straight,
## so that no knee comes through a coat.
func _legs_out() -> void:
	var leg := (HIP.y - ANKLE.y) * _tall
	_hips_to.y = 0.365 - outline[-1][0] * _tall
	_hips_to.z += forward
	var hip := HIP.y * _tall + _hips_to.y
	for i in 2:
		var sway := clampf((_foot_to[i].z - 0.27) * 3.0, -0.2, 0.2)
		if _seated == "floor":
			_foot_to[i].z = sqrt(maxf(0.01, pow(leg * 1.11, 2.0) - pow(hip - _foot_to[i].y, 2.0))) + _hips_to.z
		else:
			var a := minf(0.56, asin(clampf((hip - 0.27) / leg, 0.0, 1.0))) - sway * 0.6
			_foot_to[i].y = hip - sin(a) * leg
			_foot_to[i].z = cos(a) * leg + _hips_to.z


## The poses of their habits. Hands are measured on somebody of the usual size, as in _do().
func _busy() -> void:
	var t := habit_t
	match habit:
		"dust":  # Flour off the apron, in short strokes.
			var k := fposmod(t * 1.9, 1.0)
			_hand_to[1] = Vector3(lerpf(0.04, 0.17, k), lerpf(0.76, 0.58, k), 0.40 + 0.05 * sin(k * PI))
			_pole_to[1] = Vector3(0.9, -0.2, -0.3)
			_nod_to.x = 0.20
			_chest_to.x = 0.04
		"measure":  # An arm out, a thumb up, and one eye on it.
			_hand_to[1] = Vector3(0.24, 0.96 + 0.025 * sin(t * 1.6), 0.50)
			_pole_to[1] = Vector3(0.7, -0.6, 0.0)
			_nod_to.z = 0.13
			_chest_to = Vector3(-0.03, 0.08, 0)
		"note", "sketch":
			var busy := smoothstep(0.0, 0.3, sin(t * 0.9 + 0.6))
			_hand_to[1] = Vector3(0.07 + 0.045 * sin(t * 7.0) * busy, 0.835, 0.385 + 0.02 * sin(t * 3.1) * busy)
			_pole_to[1] = Vector3(0.9, -0.3, -0.2)
			_nod_to.x = 0.24
		"ear":  # Up to whatever is kept behind it.
			_hand_to[1] = Vector3(0.44, 1.10, 0.10)
			_pole_to[1] = Vector3(0.9, -0.5, 0.0)
		"hum":  # From one foot to the other, hands on the tummy.
			var beat := sin(_time * TAU / 4.4)
			_hands(Vector3(-0.32, 0.70, 0.34), Vector3(0.18, 0.70, 0.40))
			_pole_to = [Vector3(-1, -0.1, -0.1), Vector3(1, -0.1, -0.1)]
			_hips_to.x = 0.050 * beat
			_lean_to.z = -0.070 * beat
			_chest_to.z = -0.045 * beat
			_nod_to = Vector3(0.05, 0, -0.08 * beat)
		"trill":  # Quick, and up on the toes for the high ones.
			var beat := sin(_time * TAU / 1.1)
			var up := maxf(0.0, sin(_time * TAU / 4.4))
			_hands(Vector3(-0.045, 0.80, 0.37), Vector3(0.045, 0.82, 0.38))
			_pole_to = [Vector3(-1, -0.3, 0), Vector3(1, -0.3, 0)]
			_hips_to.y = 0.030 * up
			_chest_to.z = 0.035 * beat
			_nod_to = Vector3(-0.10 * up, 0, 0.055 * beat)
			for i in 2:
				_foot_to[i].y += 0.030 * up
				_toe_to[i] = 0.30 * up
		"count":  # One after another, from the front of the bundle to the back.
			var k := fposmod(t * (1.6 + 0.10 * t), 1.0)
			_hand_to[0] = Vector3(-0.10, 0.76, 0.38)
			_hand_to[1] = Vector3(0.06 + 0.09 * sin(k * PI), 0.80 + 0.05 * sin(k * PI), 0.42 - 0.04 * k)
			_pole_to[1] = Vector3(0.9, -0.3, -0.2)
			_nod_to = Vector3(0.20 + 0.035 * sin(k * TAU), 0, 0)
		"lost":  # The hand stops in the air.
			_hand_to[0] = Vector3(-0.10, 0.74, 0.38)
			_hand_to[1] = Vector3(0.27, 0.92, 0.36)
			_pole_to[1] = Vector3(0.7, -0.6, -0.1)
			_nod_to = Vector3(-0.10, 0, 0.16)
		"turn", "show":  # What was under the arm, out in front.
			_nod_to = Vector3(0.12, 0, 0.06 * sin(t * 1.4))
			_chest_to.x = -0.03
		"blow":  # A deep breath, and out.
			var k := fposmod(t, 2.4)
			var out := smoothstep(0.9, 1.1, k) * (1.0 - smoothstep(1.8, 2.1, k))
			_chest_to.x = lerpf(-0.10 * smoothstep(0.0, 0.8, k), 0.06, out)
			_nod_to.x = lerpf(-0.10, 0.06, out)
			_puff = maxf(_puff, out)
		"lift":  # As high as it goes.
			_chest_to.x = -0.06
			_nod_to.x = -0.08
			_hips_to.y = 0.015
		"sun":  # The flat of the hand between it and their eyes.
			_hand_to[1] = Vector3(0.35, 1.16, 0.34)
			_pole_to[1] = Vector3(0.9, -0.4, 0.0)
			_chest_to.x = -0.05
			_nod_to = Vector3(-0.08, 0, -0.05)
		"sip":
			_nod_to.x = -0.06
		"watch":
			_hand_to[1] = Vector3(0.33, 1.24, 0.26)
			_pole_to[1] = Vector3(0.9, -0.4, 0.0)
			_chest_to.x = 0.05
			_hips_to.z = 0.02
		"lantern":
			_chest_to = Vector3(-0.03, 0.10, 0)
			_nod_to.x = -0.04
		"fold": _fold(t)


## Washing: open it out, bring the ends together, fold it over, and pat it. How far apart the hands are, from 0 to 1.
func open_wide() -> float:
	var k := fposmod(habit_t, 6.0)
	return smoothstep(0.0, 0.8, k) * (1.0 - smoothstep(1.9, 2.9, k))


func _fold(t: float) -> void:
	var k := fposmod(t, 6.0)
	var wide := open_wide()
	var pat := smoothstep(4.2, 4.5, k) * absf(sin(k * 5.0)) * (1.0 - smoothstep(5.5, 5.9, k))
	_hands(Vector3(lerpf(-0.15, -0.33, wide), lerpf(0.72, 0.92, wide), 0.40), Vector3(lerpf(0.15, 0.33, wide), lerpf(0.72, 0.92, wide) + 0.07 * pat, 0.40))
	_pole_to = [Vector3(-0.9, -0.5, -0.1), Vector3(0.9, -0.5, -0.1)]
	_nod_to.x = lerpf(0.16, 0.02, wide)


## Half a step to one side, and the next time back again.
func shuffle() -> void:
	_step_to = 0.13 if _step_to <= 0.0 else -0.13


## With their hands full they greet with the one that is free.
func _gesture(dt: float, walking: bool) -> void:
	super(dt, walking)
	if gesture in ["clap", "laugh"] and _carries(0):
		_hand_to[1] = Vector3(0.17, _hand_to[1].y, _hand_to[1].z)
	elif gesture == "clap" and _broad > 1.1:  # Over the tummy.
		for i in 2:
			_hand_to[i] += Vector3(0, 0.09, 0.03)
	elif gesture == "laugh" and _broad > 1.1:
		_hands(Vector3(-0.32, 0.68, 0.32), Vector3(0.32, 0.68, 0.32))


func _carries(i: int) -> bool:
	return keeps.any(func(k: Dictionary) -> bool: return k.has("ab"[i]) and _place_for(k) is Transform3D)


func _place_for(keep: Dictionary) -> Variant:
	if at_table:  # Both hands are for the cup. Only what is on the head stays.
		var usual: Variant = keep.at.get("")
		return usual if usual is Array and usual[0] == "head" else null
	var word := pose_word()
	return keep.at[word] if keep.at.has(word) else keep.at.get("", null)


func _go_along() -> void:
	super()
	var size := Vector3(_broad, _tall, 1.0)
	var soft := 1.0 - exp(-_dt * 7.0)
	if _place.is_empty():
		for keep: Dictionary in keeps:
			_place.append(Transform3D.IDENTITY)
			_on.append("?")
			_shown.append(float(_place_for(keep) != null))
	for i in 2:
		_hand[i] = _clear(_hand[i])
		if _broad > 1.1:  # Short arms don't meet in front of a round tummy. They rest on the side of it.
			var shoulder := _side(SHOULDER, i) * size
			for k in 5:
				if (_hand[i] * size).distance_to(shoulder) < 0.57 * _tall:
					break
				_hand[i] = _clear(_hand[i] + Vector3(0.045 * (i * 2 - 1), 0, 0))
	if eating > 0.0:
		_hand[0].z += 0.045
	for n in keeps.size():
		var keep: Dictionary = keeps[n]
		var to: Variant = _place_for(keep)
		_shown[n] = move_toward(_shown[n], float(to != null), _dt * 4.0)
		var where := _on[n] if to == null else "chest"
		if to is Array:
			where = to[0]
			to = to[1]
		if to is Transform3D:
			_place[n] = to if where != _on[n] else _place[n].interpolate_with(to, soft)
		_on[n] = where
		for i in 2:
			var grip: Variant = keep.get("ab"[i])
			if grip == null:
				continue
			var holds: bool = to != null and where == "chest" and not (i == 1 and (gesture != "" or action in ["wave", "point"])) and not (i in keep.get("free", {}).get(pose_word(), []))
			_held[i] = move_toward(_held[i], float(holds), _dt * 4.0)
			var at: Vector3 = _place[n] * (grip as Vector3)
			_hand[i] = _hand[i].lerp(at / size, smoothstep(0.0, 1.0, _held[i]))
			if _held[i] > 0.5 and keep.has("pole_" + "ab"[i]):
				_pole[i] = keep["pole_" + "ab"[i]]


## The nearest point to this one where a hand is outside the clothes.
func _clear(at: Vector3) -> Vector3:
	if outline.is_empty() or at.y > 0.90:
		return at
	var r := FolkClothes.girth(outline, at.y) + CLEAR
	var wide := Vector2(r, (r - CLEAR) * deep * _broad + CLEAR)
	var off := (Vector2(at.x, at.z) / wide).length()
	if off >= 1.0 or off < 0.01:
		return at
	return Vector3(at.x / off, at.y, at.z / off)


func _face(dt: float) -> void:
	super(dt)
	if _puff > 0.05:  # Lips pushed out.
		rig.stretch(MOUTH, Vector3(0.55, 0.7, 1.5) * minf(_puff * 2.0, 1.0))
		rig.stretch(SMILE, Vector3.ZERO)


## Things go where the body has gone, in the same frame.
func _bend() -> void:
	super()
	var chest := rig.bent(HIPS) * rig.bent(CHEST)
	var size := Vector3(_broad, _tall, 1.0)
	for n in keeps.size():
		var i: int = rig.names[keeps[n].thing]
		var to := _place[n]
		if keeps[n].has("stir"):
			to = to * (keeps[n].stir.call(self) as Transform3D)
		match _on[n]:
			"chest": to = chest * to
			"head": to = chest * rig.bent(HEAD) * to
			"hand_a": to = chest * rig.bent(FORE_A) * Transform3D(Basis.IDENTITY, _side(WRIST, 0) * size) * to
			"hand_b": to = chest * rig.bent(FORE_B) * Transform3D(Basis.IDENTITY, WRIST * size) * to
			"hands": to = chest * Transform3D(Basis.IDENTITY, (_hand[0] + _hand[1]) * 0.5 * size) * to
		rig.place(i, to.scaled_local(Vector3.ONE * maxf(smoothstep(0.0, 1.0, _shown[n]), 0.0001)))
