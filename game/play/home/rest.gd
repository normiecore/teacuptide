extends HomeSet
## Sitting and lying down on things. Some of them move with whoever is on them: they swing on a pivot, and the person goes
## through just the same turn. Another touch while on one sends it further. Only what is moving is looked at each frame.

## part: what moves (FurnitureModels.MOVES). idle, push, most: how far it goes by itself, for each touch and at the very
## most, in radians. pace: how quickly. fades: how soon it comes to rest once it is left. rolls: the radius of its runners.
## twist: how much of it is turning rather than tipping. lean: only leans whoever is in it back. pose: how they sit once they have settled.
const SWAYS := {
	"rope_swing": {"part": "swing", "idle": 0.15, "push": 0.18, "most": 0.62, "pace": 2.4, "fades": 0.55, "pose": "swing"},
	"swing_bench": {"part": "swing", "idle": 0.11, "push": 0.12, "most": 0.40, "pace": 2.3, "fades": 0.6, "pose": "swing"},
	"arbour": {"part": "swing", "idle": 0.10, "push": 0.10, "most": 0.34, "pace": 2.3, "fades": 0.6, "pose": "swing"},
	"rocking_chair": {"part": "chair", "idle": 0.075, "push": 0.05, "most": 0.17, "pace": 2.7, "fades": 0.35, "rolls": 1.07},
	"hanging_chair": {"part": "egg", "idle": 0.030, "push": 0.015, "most": 0.045, "pace": 1.6, "fades": 0.5, "twist": 7.0},
	"deck_chair": {"lean": -0.24, "pose": "recline"},
}
const STILL := 0.004
const PUFFS := 5

var _moving := {}  ## uid: {id, amp, goal, phase}
var _on := -1  ## The thing sat on now, out of SWAYS or the bath.
var _errand := -1
var _lean := 0.0  ## How far the person was tipped, so that they straighten up gently.
var _bath := -1
var _puffs: Array[MeshInstance3D] = []
var _time := 0.0
var _warm_in := 0.0
var _soaked := 0  ## Seconds in the bath this time.


func touch(thing: Dictionary, _at: Vector2) -> bool:
	match thing.id:
		"log_stool", "floor_cushion", "parasol":
			sit(thing)
		"deck_chair", "rocking_chair", "rope_swing", "hanging_chair", "swing_bench":
			ride(thing)
		"bath_tub":
			_bathe(thing)
		_:
			return false
	return true


## Gets on something that moves, or pushes off again. Also called for the arbour, which is older than this file.
func ride(thing: Dictionary) -> void:
	if riding(thing):
		_push(int(thing.uid), SWAYS[thing.id])
		return
	sit(thing, func() -> void:
		_take(thing)
		var uid := int(thing.uid)
		if not _moving.has(uid):
			_moving[uid] = {"id": thing.id, "amp": 0.0, "goal": 0.0, "phase": 0.0}
		if thing.id in ["rope_swing", "arbour", "rocking_chair", "swing_bench"]:
			_tell("rock" if thing.id == "rocking_chair" else "higher"))


func _take(thing: Dictionary) -> void:
	_on = int(thing.uid)
	_errand = game.walker.errand


## Whether the player is on this thing and has not been sent anywhere since.
func riding(thing: Dictionary) -> bool:
	return _on == int(thing.uid) and _seated()


func _seated() -> bool:
	return _on >= 0 and game.walker._seated and game.walker.errand == _errand


func _push(uid: int, how: Dictionary) -> void:
	if how.has("lean") or not _moving.has(uid):
		return
	var it: Dictionary = _moving[uid]
	it.goal = minf(how.most, maxf(it.goal, it.amp) + how.push)
	_hear("creak", "rope" if how.part == "swing" else "knock", 0.8 + it.goal, 0.5)


## Plays a sound if the game has it yet, or else one that is nearly it.
func _hear(wanted: String, instead: String, pitch: float, loud: float) -> void:
	var there: bool = game.sound.call("has", wanted)
	game.sound.effect(wanted if there else instead, pitch, loud)


## Said the first time only.
func _tell(key: String) -> void:
	if not game.sim.seen("told:" + key):
		game.sim.mark_seen("told:" + key)
		say(key, 4.5)


func step(dt: float) -> void:
	_time += dt
	if not _moving.is_empty():
		for uid: int in _moving.keys():
			_sway(uid, _moving[uid], dt)
	if _lean != 0.0 and not _seated():
		_lean = move_toward(_lean, 0.0, dt * 2.6)
		if game.person.action != "lie":
			game.person.rotation.x = _lean
	if _bath >= 0:
		_steam(dt)


func _sway(uid: int, it: Dictionary, dt: float) -> void:
	var how: Dictionary = SWAYS[it.id]
	var node: Node3D = game.home.things.get(uid)
	var sat := _on == uid and _seated()
	var settled: bool = sat and game.walker._hop.is_empty()
	if node == null or not sat and how.has("lean"):
		_moving.erase(uid)
		return
	var seat: Array = ObjectModels.seat(it.id)
	var turn := Basis.IDENTITY
	var pivot: Vector3 = seat[0] + Vector3(0, 0.42, 0)
	var shift := Vector3.ZERO
	if how.has("lean"):
		it.amp = move_toward(it.amp, how.lean if settled and not how.has("pose") else 0.0, dt * 0.9)
		turn = Basis(Vector3.RIGHT, it.amp)
	else:
		var part: Node3D = game.home.part_of(uid, how.part)
		if part == null:
			_moving.erase(uid)
			return
		pivot = FurnitureModels.moves(it.id)[how.part]
		if settled:
			it.goal = lerpf(it.goal, how.idle, 1.0 - exp(-dt * 0.16))
			it.amp = lerpf(it.amp, it.goal, 1.0 - exp(-dt * 1.6))
		elif sat:  # It is held still while somebody gets on.
			it.goal = how.idle
			it.amp = move_toward(it.amp, 0.0, dt * 1.8)
		else:
			it.goal = 0.0
			it.amp *= exp(-dt * how.fades)
		it.phase = fposmod(it.phase + dt * how.pace, TAU)
		var a: float = it.amp * sin(it.phase)
		if not sat and it.amp < STILL:
			part.transform = Transform3D(Basis.IDENTITY, pivot)
			_moving.erase(uid)
			return
		turn = Basis(Vector3.UP, it.amp * how.get("twist", 0.0) * sin(it.phase * 1.0 + 0.9)) * Basis(Vector3.RIGHT, a)
		shift.z = float(how.get("rolls", 0.0)) * a
		part.transform = Transform3D(turn, pivot + shift)
	if not settled:
		return
	var stands := Transform3D(node.basis.orthonormalized(), node.position)
	var at := stands * Transform3D(turn, pivot + shift) * Transform3D(Basis(Vector3.UP, seat[1]), (seat[0] as Vector3) - pivot)
	var person: PersonModel = game.person
	person.position = at.origin
	person.rotation = at.basis.get_euler()
	person.rotation.z = 0.0
	_lean = person.rotation.x
	if how.has("pose") and person.action == seat[2]:
		person.action = how.pose
	person.sway = sin(it.phase) * clampf(it.amp / 0.3, 0.0, 1.0) if how.has("part") else 0.0


# --- The bath ---------------------------------------------------------------------------------------------------------


func _bathe(bath: Dictionary) -> void:
	if riding(bath):
		_splash(bath, 4)
		return
	go_to(bath, func() -> void:
		var node := node_of(bath)
		var on := FurnitureModels.script_for("bath_tub").IN_BATH as Array
		var stands := node.basis.orthonormalized()
		game.walker.take_seat(Transform3D(stands * Basis(Vector3.UP, on[1]), node.position + stands * (on[0] as Vector3)), on[2])
		_take(bath)
		_bath = int(bath.uid)
		_warm_in = 0.6
		game.wash_day.enjoy(bath)
		game.wash_day.bathing(bath)
		_soaked = 0
		await get_tree().create_timer(0.3).timeout
		if riding(bath) and node_of(bath):
			_splash(bath, 7))


## Some of the foam goes up, and comes down where it was.
func _splash(bath: Dictionary, count: int) -> void:
	var node := node_of(bath)
	_hear("splash", "water", 1.15, 0.8)
	game.home.pop(int(bath.uid), 0.05, false)
	for i in count:
		var bit := _blob()
		var a := i * TAU / count + _time
		var from := node.position + node.basis.orthonormalized() * Vector3(-0.05 + 0.12 * cos(a), 0.72, 0.10 * sin(a))
		var to := node.position + node.basis.orthonormalized() * Vector3(-0.12 + 0.46 * cos(a), 0.66, 0.24 * sin(a))
		var high := 0.34 + 0.09 * (i % 3)
		var t := bit.create_tween()
		t.tween_method(func(k: float) -> void:
			bit.position = from.lerp(to, k) + Vector3(0, high * 4.0 * k * (1.0 - k), 0)
			bit.scale = Vector3.ONE * (0.6 + 0.3 * sin(k * PI)), 0.0, 1.0, 0.5 + 0.04 * (i % 4))
		t.tween_callback(bit.queue_free)


func _blob() -> MeshInstance3D:
	var m := MeshKit.new(4)
	m.glow = -2.85
	m.ball(Vector3.ZERO, 0.11, Color("ffffff"), 7, 5)
	return game.look.put(m, game.home, Vector3.ZERO, false)


## While somebody is in it: steam, and once a second the same warmth a fire gives.
func _steam(dt: float) -> void:
	var node: Node3D = game.home.things.get(_bath)
	var there: bool = node != null and _on == _bath and _seated()
	if not _puffs.is_empty() and not is_instance_valid(_puffs[0]):  # They went with the last home.
		_puffs.clear()
	if there and _puffs.is_empty():
		for i in PUFFS:
			_puffs.append(_blob())
	for i in _puffs.size():
		var t := fposmod(_time * 0.28 + i * 0.618, 1.0)
		_puffs[i].visible = there
		if there:
			_puffs[i].position = node.position + node.basis.orthonormalized() * Vector3(-0.30 + 0.34 * sin(i * 2.4), 0.78 + 1.0 * t, 0.22 * cos(i * 2.4)) + Vector3(0.07 * sin(t * 5.0 + i), 0, 0)
			_puffs[i].scale = Vector3.ONE * maxf(0.01, sin(t * PI) * (0.45 + 0.35 * t))
	if not there:
		game.wash_day.out_of_bath(_bath)
		_bath = -1
		return
	_warm_in -= dt
	if _warm_in <= 0.0:
		_warm_in = 1.0
		Kitchen.warm_up(game.sim, game.clock.now(), Purpose.warmth(game.sim, game.walker.tile))
		_tell("bath")
		_soaked += 1
		if _soaked == 7:  # What was said first has been read by then.
			game.furniture.sets.parlour.tell_room()
