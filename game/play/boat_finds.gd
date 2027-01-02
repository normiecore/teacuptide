class_name BoatFinds
extends Node3D
## What floats past the sailing boat (play/pastimes/sailing.gd): wood, a glass float, grass and shells, one or two at a time. A touch
## scoops one up when it is in reach, and otherwise the boat goes over and takes it there. Now and then it is a whole tangle of
## old net, which takes two: one holds on, and somebody else pulls. What is in the boat belongs to everybody aboard, and each
## takes all of it home. Nothing has to be taken: it drifts off again, and more comes.
##
## Whoever has the helm says what comes and where. The others are told:
##   {j: [number, which kind, round, off]}    this floats past now
##   {u: number} taken   {o: number} held   {p: number} pulled

const KINDS := ["driftwood", "glass", "fibre", "shells", "net"]
const IN_NET := ["fibre", "glass", "shells", "driftwood"]
const FIRST := 9.0  ## Seconds after setting off,
const EVERY := [8.0, 15.0]  ## and between one and the next.
const NET_EVERY := 5  ## Every so many it is a net.
const ABOUT := 3  ## As many as float there at once.
const STAYS := 70.0
const REACH := 4.3  ## Metres from the boat.
const FLIES := 0.8
const LIES := [Vector3(-0.38, 0.68, 0.06), Vector3(0.52, 0.72, -0.05), Vector3(-0.24, 0.70, -0.14), Vector3(0.44, 0.72, 0.16), Vector3(-0.44, 0.76, -0.10)]  ## Between the seats, high enough to be seen over the side.
const LARGE := 1.35
const MOST := 14  ## That lie in the boat.
const HOLDS := 12.0  ## Until a net that somebody holds comes up by itself.

var got := []  ## Ids of materials, in the order they came in.
var _there := {}  ## Number to {kind, a, r, t, node, by, held}.
var _flying: Array = []  ## {node, from, to, t}.
var _lying: Array[Node3D] = []
var _next := FIRST
var _last := 0
var _boat: Pastime
var _clock := 0.0
static var _kept := {}


func _init(boat: Pastime) -> void:
	_boat = boat


## The helm's phone: something new, to one side of the boat or behind it. Nearer to the view it would lie under the buttons.
func look_out(dt: float) -> void:
	_next -= dt
	if _next > 0.0 or is_full():
		return
	_next = randf_range(EVERY[0], EVERY[1])
	if _there.size() >= ABOUT:
		return
	var n := _last + 1
	var kind := 4 if n % NET_EVERY == 3 else randi() % 4
	var side := -1.0 if randf() < 0.5 else 1.0
	var a: float = clampf(_boat._a + side * randf_range(2.2, 4.4) / _boat._r, -_boat.ROUND, _boat.ROUND)
	var r: float = maxf(_boat._r + randf_range(-4.5, 1.0), _boat._nearest() - 1.0)
	_boat.share({"j": [n, kind, snappedf(a, 0.0005), snappedf(r, 0.01)]})
	comes(n, kind, a, r)


func comes(n: int, kind: int, a: float, r: float) -> void:
	if _there.has(n) or kind < 0 or kind >= KINDS.size() or _there.size() > ABOUT + 2:
		return
	_last = maxi(_last, n)
	var node: Node3D = _boat.game.look.put_mesh(model(KINDS[kind]), self, Vector3.ZERO, false)
	_there[n] = {"kind": KINDS[kind], "a": a, "r": r, "t": 0.0, "node": node, "by": "", "held": 0.0}
	_lay(n)


func is_full() -> bool:
	return got.size() >= MOST


func is_net(n: int) -> bool:
	return _there.has(n) and _there[n].kind == "net"


func holder(n: int) -> String:
	return _there[n].by if _there.has(n) else ""


func all() -> Array:
	return _there.keys()


func in_reach(n: int) -> bool:
	return _there.has(n) and (_there[n].node.position - _boat.here()).length() < REACH


func place(n: int) -> Vector2:
	return Vector2(_there[n].a, _there[n].r)


func do(what: String, n: int, by: String) -> bool:
	if not _there.has(n):
		return false
	var it: Dictionary = _there[n]
	match what:
		"o":
			if it.kind != "net" or it.by != "":
				return false
			it.by = by
			it.held = 0.0
		"p":
			if it.kind != "net" or it.by == "":
				return false
			for i in 3:
				_bring(IN_NET[(n + i) % IN_NET.size()], it.node.position, i)
			_bring("net", it.node.position, 3)
			_lose(n)
		"u":
			if it.kind == "net":
				return false
			_bring(it.kind, it.node.position, 0)
			_lose(n)
	return true


func _lose(n: int) -> void:
	_there[n].node.queue_free()
	_there.erase(n)


## Into the boat in a bow, and from then on it lies there. The net itself is nobody's: it goes under the seat.
func _bring(kind: String, from: Vector3, which: int) -> void:
	if kind != "net":
		if is_full():
			return
		got.append(kind)
	var node: Node3D = _boat.game.look.put_mesh(model(kind), self, from, false)
	node.scale = Vector3.ONE * (0.75 if kind != "net" else 0.55)
	var k := _lying.size() + _flying.size()
	_flying.append({"node": node, "from": from, "to": LIES[k % LIES.size()] + Vector3(0, 0.07 * floorf(k / float(LIES.size())), 0), "t": -0.14 * which, "turn": k * 1.7})


func _lay(n: int) -> void:
	var it: Dictionary = _there[n]
	var way: float = _boat._way() - _boat._a + it.a
	var middle: Vector3 = _boat.here() - _boat._towards(_boat._way()) * _boat._r
	var calm := 0.3 if _boat.game.view.still else 1.0
	var at: Vector3 = middle + _boat._towards(way) * it.r + Vector3(0, 0.02 + 0.045 * sin(_clock * 1.3 + n) * calm, 0)
	if it.by != "":  # Somebody has hold of it, and it lies alongside.
		at = at.lerp(_boat.here() + _boat._towards(_boat._way()) * 0.9 + _boat._towards(_boat._way() + PI * 0.5) * 2.0 + Vector3(0, 0.05, 0), smoothstep(0.0, 1.2, it.held))
	var size := smoothstep(0.0, 1.5, it.t) * (1.0 - smoothstep(STAYS - 2.0, STAYS, it.t))
	it.node.transform = Transform3D(Basis.from_euler(Vector3(0.10 * sin(_clock * 1.1 + n) * calm, n * 1.3 + 0.12 * sin(_clock * 0.4 + n) * calm, 0.09 * sin(_clock * 0.9 + n * 2.0) * calm)).scaled(Vector3.ONE * maxf(size * LARGE, 0.01)), at)


## Returns the nets that have come up by themselves, for whoever holds them to tell.
func step(dt: float) -> Array:
	_clock += dt
	var tired := []
	for n: int in _there.keys():
		var it: Dictionary = _there[n]
		if it.by == "":
			it.t += dt
			it.a += 0.06 * dt / it.r * (1.0 if n % 2 else -1.0)
		else:
			it.held += dt
			if it.held > HOLDS:
				tired.append(n)
		_lay(n)
		if it.t > STAYS or (it.node.position - _boat.here()).length() > 16.0:
			_lose(n)
	for f: Dictionary in _flying.duplicate():
		f.t += dt
		var k := clampf(f.t / FLIES, 0.0, 1.0)
		var to: Vector3 = _boat._boat.transform * f.to
		f.node.position = (f.from as Vector3).lerp(to, k) + Vector3(0, 1.3 * sin(k * PI), 0)
		f.node.rotation.y = f.turn
		if k >= 1.0:
			_flying.erase(f)
			f.node.reparent(_boat._boat, false)
			f.node.position = f.to
			_lying.append(f.node)
	return tired


## The one nearest to a touch, at most so far off on the screen.
func nearest(at: Vector2, reach: float) -> int:
	var view: Camera3D = _boat.game.view
	var best := -1
	for n: int in _there:
		var there: Vector3 = _there[n].node.global_position + Vector3(0, 0.1, 0)
		if view.is_position_behind(there):
			continue
		var gap: float = _boat.game.screen_gap(there, at)
		if gap < reach:
			reach = gap
			best = n
	return best


static func model(kind: String) -> Mesh:
	if not _kept.has(kind):
		var m := MeshKit.new(11)
		match kind:
			"driftwood":
				m.stuff = "wood"
				m.tube([Vector3(-0.55, 0.0, 0.0), Vector3(-0.15, 0.05, 0.05), Vector3(0.25, 0.02, -0.03), Vector3(0.58, 0.06, 0.05)], [0.055, 0.10, 0.09, 0.045], Color("c9a887"), 7, 6)
				m.stick(Vector3(0.10, 0.06, 0.0), Vector3(0.24, 0.30, 0.14), 0.035, Color("b8916c"), 5)
			"glass":
				m.stuff = "smooth"
				m.ball(Vector3(0, 0.10, 0), 0.24, Color("3fb89a"), 12, 8)
				m.stuff = "cloth"
				for i in 3:
					var ring := []
					for k in 13:
						var a := TAU * k / 12.0
						ring.append(Basis(Vector3.UP, i * PI / 3.0) * Vector3(cos(a) * 0.25, 0.10 + sin(a) * 0.25, 0))
					var thin := []
					thin.resize(13)
					thin.fill(0.014)
					m.tube(ring, thin, Color("f2e3b8"), 4, 12)
				m.ball(Vector3(0, 0.36, 0), 0.04, Color("f2e3b8"), 6, 4)
			"fibre":
				m.stuff = "cloth"
				for i in 9:
					var a := i * 2.4
					var out := Vector3(cos(a), 0, sin(a))
					m.tube([out * 0.06 + Vector3(0, 0.05, 0), out * 0.28 + Vector3(0, 0.12, 0), out * 0.52 + Vector3(0, 0.0, 0)], [0.05, 0.045, 0.012], [Color("8fae4e"), Color("c3b75c"), Color("6f9648")][i % 3], 5, 4)
			"shells":  # On a piece of bark, or they would sink.
				m.stuff = "wood"
				m.box(Vector3(0, 0.02, 0), Vector3(0.62, 0.07, 0.36), Color("a5764f"), Vector3(0, 0.2, 0.03))
				m.stuff = "smooth"
				for i in 4:
					m.ball(Vector3(-0.19 + 0.13 * i, 0.10, 0.08 * (-1.0 if i % 2 else 1.0)), Vector3(0.085, 0.06, 0.07), [Color("f7b7a3"), Color("fff0dc"), Color("e88f86"), Color("f8d9b0")][i], 8, 5)
			"net":
				m.stuff = "cloth"
				for i in 10:
					var a := i * 1.9
					var b := a + 2.2
					m.tube([Vector3(cos(a) * 0.55, 0.02, sin(a) * 0.42), Vector3(cos(a) * 0.16, 0.26 + 0.05 * (i % 3), sin(b) * 0.16), Vector3(cos(b) * 0.58, 0.02, sin(b) * 0.45)], [0.030, 0.034, 0.030], [Color("2f8f9a"), Color("3aa5a5"), Color("e0c48a")][i % 3], 5, 6)
				m.stuff = "smooth"
				for i in 4:
					var a := i * 1.6 + 0.4
					m.ball(Vector3(cos(a) * 0.50, 0.08, sin(a) * 0.40), 0.10, [Color("f0703c"), Color("fff2d8")][i % 2], 8, 6)
		_kept[kind] = m.mesh()
	return _kept[kind]
