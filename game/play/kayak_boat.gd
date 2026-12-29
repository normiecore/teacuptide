class_name KayakBoat
extends RefCounted
## One kayak on the river (world/river.gd), with whoever sits in it. The river carries it. A thumb only leans it to one side
## and paddles harder, so it can't tip over or stick: banks are soft and stones push it aside.
## A friend's kayak is driven by their own phone, and follows what that says (told()).

const Models := preload("res://look/models/kayak_models.gd")
const STILL := 0.9  ## Metres a second where the river hardly moves,
const RUNS := 5.5  ## and so much more where it all but falls.
const HARDER := 0.7  ## What paddling adds,
const HIGHER := 0.7  ## and high water after rain.
const ACROSS := 2.5  ## Metres a second to the side, with a thumb far over.
const BANK := 0.55  ## Kept clear of the edge of the water.
const ROUND := 0.42  ## How big a kayak is to a stone.
const HEAVY := 7.5  ## How fast it falls, in metres a second, each second.
const EVERY := 0.8  ## Seconds between strokes.

var node := Node3D.new()  ## In the river's space.
var which := 0
var s := 0.0
var u := 0.0
var speed := 0.0
var aside := 0.0  ## Metres a second to the right.
var lean := 0.0  ## Where the thumb is, -1 to 1.
var push := 0.0
var bumped := ""  ## What it has just met: "stone" or "bank".
var falling := -1.0  ## Seconds since it went over the fall, or -1.
var landed := false
var calm := false  ## Less movement was asked for.
var _paddle: MeshInstance3D
var _stroke := 0.0
var _tilt := Vector3.ZERO
var _yaw := 0.0
var _from := Vector3.ZERO
var _going := Vector3.ZERO
var _over := 0.0  ## How long the fall takes.
var _bob := 0.0
var _met := 0.0
var _to := {}  ## What a friend's phone said last.


func _init(look: Look, on: Node3D, which_: int) -> void:
	which = which_
	node.name = "kayak"
	on.add_child(node)
	look.put_mesh(Models.kayak(which), node)
	_paddle = look.put_mesh(Models.paddle(which), node, Vector3(0, 0.42, 0.5), false)


func free_it() -> void:
	if is_instance_valid(node):
		node.queue_free()


func put(s_: float, u_: float) -> void:
	s = s_
	u = u_
	speed = 0.0
	aside = 0.0
	falling = -1.0
	landed = false
	_tilt = Vector3.ZERO
	_yaw = _heading()
	_lie(1.0)


func _heading() -> float:
	var way := River.ahead(s) * maxf(speed, 1.6) + River.across(s) * aside * 0.8
	return atan2(way.x, way.z)


# --- Down the river ---------------------------------------------------------------------------------------------------


## `pull` is where the thumb is, -1 to 1, or INF for no thumb: then it finds its own way past the stones.
func go(dt: float, pull: float, high := 0.0) -> void:
	bumped = ""
	_met = maxf(0.0, _met - dt)
	var mine := is_finite(pull)
	lean = lerpf(lean, pull if mine else 0.0, 1.0 - exp(-dt * 7.0))
	push = move_toward(push, float(mine), dt * 2.5)
	var fast := River.fast(s)
	var to := STILL + RUNS * fast * fast + HARDER * push + HIGHER * high
	speed = lerpf(speed, to, 1.0 - exp(-dt * (1.5 if to > speed else 0.9)))
	var want := lean * lerpf(1.7, ACROSS, fast) if mine else clampf((River.clear(s + speed * 0.9) - u) * 1.1, -1.3, 1.3)
	aside = lerpf(aside, want, 1.0 - exp(-dt * 3.2))
	# On the inside of a bend there is less way to go.
	var step := River.at(s + 0.4) + River.across(s + 0.4) * u - River.at(s - 0.4) - River.across(s - 0.4) * u
	s += speed * dt * clampf(0.8 / maxf(step.length(), 0.2), 0.5, 1.8)
	u += aside * dt
	for r: Array in River.STONES:
		var by := Vector2(u - r[1], s - r[0])
		var near: float = r[2] + ROUND
		if by.length() >= near:
			continue
		var side := signf(by.x) if absf(by.x) > 0.05 else (-1.0 if r[1] > 0.0 else 1.0)
		u = move_toward(u, r[1] + side * sqrt(maxf(near * near - by.y * by.y, 0.0)), dt * 5.0)
		aside = maxf(absf(aside), 0.9) * side
		if by.y < 0.0:
			speed = minf(speed, maxf(1.0, speed * exp(-dt * 3.0)))
		_meets("stone")
	var room := maxf(River.wide(s) - BANK, 0.2)
	if absf(u) > room:
		u = move_toward(u, signf(u) * room, dt * 4.0) if absf(u) > room + 0.3 else signf(u) * room
		if aside * u > 0.0:
			if absf(aside) > 1.2:
				_meets("bank")
			aside *= -0.25
	_stroke += dt * (1.0 if push > 0.4 else 0.35) / EVERY


func _meets(what: String) -> void:
	if _met <= 0.0:
		bumped = what
	_met = 0.7


## Whether a stroke has just gone in, for its sound.
func strokes(dt: float) -> bool:
	return push > 0.4 and int(_stroke) != int(_stroke - dt / EVERY)


# --- Over the fall and in the pool --------------------------------------------------------------------------------------


func fall() -> void:
	falling = 0.0
	landed = false
	_from = node.position
	var drop := _from.y - River.LANDS.y
	var up := 0.7
	_over = (up + sqrt(up * up + 2.0 * HEAVY * drop)) / HEAVY
	_going = Vector3((River.LANDS.x - _from.x) / _over, up, (River.LANDS.z - _from.z) / _over)


## Returns true at the moment it comes down in the pool.
func drop(dt: float) -> bool:
	falling += dt
	if not landed:
		node.position = _from + _going * falling - Vector3(0, 0.5 * HEAVY * falling * falling, 0)
		var dive := smoothstep(0.0, 0.75, falling / _over) * (1.0 - smoothstep(0.88, 1.0, falling / _over))
		_tilt = _tilt.lerp(Vector3((0.25 if calm else 0.85) * dive, 0, 0), 1.0 - exp(-dt * 9.0))
		_yaw = lerp_angle(_yaw, atan2(_going.x, _going.z), 1.0 - exp(-dt * 4.0))
		_turn_it()
		if falling >= _over:
			landed = true
			_bob = 0.0
			return true
	return false


## Across the pool to where it is pulled up, `k` of the way.
func drift(dt: float, k: float, to: Vector3) -> void:
	_bob += dt
	var way := to - River.LANDS
	var on := River.LANDS + Vector3(0, 0, 1.6 * smoothstep(0.0, 0.35, k)) * (1.0 - smoothstep(0.3, 1.0, k)) + way * smoothstep(0.12, 1.0, k)
	var gone := on - node.position
	node.position = on + Vector3(0, -0.45 * exp(-_bob * 2.6) * cos(_bob * 5.5) + 0.02 * sin(_bob * 1.6), 0)
	if Vector2(gone.x, gone.z).length() > 0.002 and k < 0.97:
		_yaw = lerp_angle(_yaw, atan2(gone.x, gone.z), 1.0 - exp(-dt * 2.0))
	_tilt = _tilt.lerp(Vector3(-0.30 * exp(-_bob * 2.2) * cos(_bob * 5.0), 0, 0.03 * sin(_bob * 1.1)), 1.0 - exp(-dt * 8.0))
	_stroke += dt * 0.7 * float(k < 0.95) / EVERY
	push = 1.0 if k < 0.95 else 0.0
	_turn_it()


# --- How it lies --------------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	_lie(1.0 - exp(-dt * 9.0))


func _lie(k: float) -> void:
	var here := River.top(s, u)
	var fore := River.top(s + 0.9, u)
	var aft := River.top(s - 0.9, u)
	node.position = here.lerp((fore + aft) * 0.5, 0.5) + Vector3(0, 0.02, 0)
	var rocks := 0.25 if calm else 1.0
	var pitch := atan2(aft.y - fore.y, 1.8)
	var roll := -0.16 * lean * push * rocks + 0.05 * sin(s * 1.9) * River.fast(s) * rocks
	_tilt = _tilt.lerp(Vector3(pitch, 0, roll), k)
	_yaw = lerp_angle(_yaw, _heading(), k * 0.6 if k < 1.0 else 1.0)
	_turn_it()


func _turn_it() -> void:
	node.basis = Basis(Vector3.UP, _yaw) * Basis(Vector3.RIGHT, _tilt.x) * Basis(Vector3.BACK, _tilt.z)


## Whoever is in it, with both hands on the paddle. The blades go in on both sides, and more on the outer one in a turn.
func seat(person: PersonModel) -> void:
	person.global_transform = Transform3D((node.global_basis * Basis.from_scale(person.scale)), node.global_transform * Models.SEAT)
	person.action = "floor:paddle"
	var works := maxf(push, 0.25)
	var a := sin(_stroke * PI)
	var dip := (a * 0.55 - lean * 0.30) * works
	var middle := Vector3(0.05 * a, 0.60 + 0.03 * works, 0.36 + 0.07 * cos(_stroke * PI) * works)
	var way := Vector3(cos(dip), sin(dip), 0.34 * cos(_stroke * PI) * works).normalized()
	person.grip = [middle - way * Models.HELD, middle + way * Models.HELD] as Array[Vector3]
	_paddle.position = Models.SEAT + middle * person.scale.x
	_paddle.basis = _along(way)


static func _along(way: Vector3) -> Basis:
	var back := way.cross(Vector3.UP).normalized()
	return Basis(way, back.cross(way), back)


func empty() -> void:
	_paddle.position = Vector3(0, 0.36, 0.45)
	_paddle.basis = Basis(Vector3.UP, 1.35)


# --- A friend's ---------------------------------------------------------------------------------------------------------


## Where a friend's phone says theirs is. Anything may have been sent.
func told(s_: float, u_: float, speed_: float, lean_: float, push_: float) -> void:
	_to = {"s": clampf(s_, 0.0, River.long()), "u": clampf(u_, -5.0, 5.0), "v": clampf(speed_, 0.0, 14.0), "l": clampf(lean_, -1.0, 1.0), "p": clampf(push_, 0.0, 1.0)}
	if absf(_to.s - s) > 9.0:
		put(_to.s, _to.u)


func follow(dt: float) -> void:
	if _to.is_empty():
		return
	speed = _to.v
	_to.s = minf(_to.s + speed * dt, River.long())
	s = lerpf(s + speed * dt, _to.s, 1.0 - exp(-dt * 4.0))
	var was := u
	u = lerpf(u, _to.u, 1.0 - exp(-dt * 5.0))
	aside = lerpf(aside, (u - was) / maxf(dt, 0.001), 1.0 - exp(-dt * 5.0))
	lean = lerpf(lean, _to.l, 1.0 - exp(-dt * 7.0))
	push = lerpf(push, _to.p, 1.0 - exp(-dt * 4.0))
	_stroke += dt * (1.0 if push > 0.4 else 0.35) / EVERY
