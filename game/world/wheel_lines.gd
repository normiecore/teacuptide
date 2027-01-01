class_name WheelLines
extends Node3D
## The ropes of the water wheel: buckets that go up full and come down empty, a post where each rope ends, and the belt to
## the saw. Where they go is up to core/wheel.gd. A rope that would run into higher ground, or through a house, has another post
## on the way. All ropes and posts are one drawing, and all the buckets another.

const Yard := preload("res://look/models/home/yard.gd")
const POST := 1.66  ## How high the rope ends.
const CORNER := Vector3(0.40, 0, 0.40)  ## Where the post stands on its square, out of the way of what grows there.
const APART := 0.15  ## Between the rope up and the rope down.
const EVERY := 1.45  ## Metres from one bucket to the next, or more if there is so much rope that they would run out.
const MOST := 48  ## Buckets.
const CLEAR := 0.5  ## So far above the ground a rope stays, with a bucket on it.
const BETWEEN := 4  ## Posts on the way, at most.
const SLOW := 0.16  ## Metres a second while the crab rests.
const FAST := 0.42
const PUSHED := 1.6  ## Seconds a push lasts.

var _home: Home
var _look: Look
var _was := ""
var _given := 0  ## All that the ways depend on.
var _every := EVERY
var _ropes: MeshInstance3D
var _buckets := MultiMeshInstance3D.new()
var _lines := []  ## {points, asides, to: how far along each point is} for each, in the home's own space.
var _uids := []  ## Every water wheel.
var _along := 0.0
var _push := 0.0
var _speed := 0.0


func _init(home: Home) -> void:
	_home = home


func build(look: Look) -> void:
	_look = look
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = _bucket()
	many.instance_count = MOST
	many.visible_instance_count = 0
	_buckets.multimesh = many
	_buckets.material_override = look.paint
	_buckets.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_buckets.custom_aabb = AABB(Vector3(-20, 0, -20), Vector3(40, 40, 40))
	add_child(_buckets)


## Light, as there are many: together no more than one large plant.
static func _bucket() -> Mesh:
	var m := MeshKit.new(3)
	m.stuff = "wood"
	m.tube([Vector3(0, -0.300, 0), Vector3(0, -0.295, 0), Vector3(0, -0.17, 0), Vector3(0, -0.165, 0)], [0.01, 0.058, 0.080, 0.066], Color("d9694a"), 7, 3)
	m.stuff = "smooth"
	m.ball(Vector3(0, -0.170, 0), Vector3(0.066, 0.008, 0.066), Color("7fd0d2"), 7, 3)
	m.stuff = "rope"
	m.tube([Vector3(-0.075, -0.17, 0), Vector3(-0.045, -0.06, 0), Vector3(0, 0, 0), Vector3(0.045, -0.06, 0), Vector3(0.075, -0.17, 0)], [0.009, 0.009, 0.013, 0.009, 0.009], HomeKit.ROPE, 3, 4)
	return m.mesh()


## Looks at the home afresh. `held` are things in the hand, which no rope goes to or from.
func read(sim: Sim, held: Dictionary) -> void:
	_uids = sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == Wheel.ID).map(func(i: Dictionary) -> int: return int(i.uid))
	var wheel := Wheel.standing(sim)
	var now := ""
	var goes := []
	var saw := {}
	if not wheel.is_empty() and not held.has(int(wheel.uid)):
		goes = Wheel.landings(sim)
		saw = Wheel.saw(sim)
		if held.has(int(saw.get("uid", -1))):
			saw = {}
		now = "%s %s %s %s" % [wheel.tile, wheel.turn, goes, [] if saw.is_empty() else [saw.tile, saw.turn]]
	var high := {} if goes.is_empty() else Wheel.walls(sim)
	var taken := {} if goes.is_empty() else _taken(sim)
	var all := hash([now, sim.state.home.terraces, high, taken])
	if all == _given:
		return
	_given = all
	var ways := []
	for goal: Dictionary in goes:
		var start := _home.rest_of(wheel) * ((Yard.MAST if goal.to == "channel" else Yard.LONG) + Vector3(0, 0, 0.085))
		ways.append(_way(sim, start, _home.tile_middle(goal.tile) + CORNER + Vector3(0, POST, 0), high if not House.is_up(goal.tile) else {}, taken))
	if not ways.is_empty():
		now += str(ways)
	if now == _was:
		return
	_was = now
	_lines.clear()
	if _ropes:
		_ropes.queue_free()
		_ropes = null
	if goes.is_empty() and saw.is_empty():
		_buckets.multimesh.visible_instance_count = 0
		return
	var at := _home.rest_of(wheel)
	var m := MeshKit.new(11)
	for i in goes.size():
		_line(m, ways[i])
		for k in range(1, ways[i].size()):
			_post(m, ways[i][k] - Vector3(0, POST, 0), ways[i][k - 1], goes[i].to if k == ways[i].size() - 1 else "")
	var rope := _lines.reduce(func(sum: float, one: Dictionary) -> float: return sum + one.to[-1] * 2.0, 0.0) as float
	_every = maxf(EVERY, rope / (MOST - _lines.size()))
	if not saw.is_empty():
		_belt(m, at * Yard.TURNS, _home.rest_of(saw))
	_ropes = _look.put(m, self)


## Squares that something stands or grows on.
static func _taken(sim: Sim) -> Dictionary:
	var out := {}
	for item: Dictionary in sim.state.home.items:
		for cell: Vector2i in sim.cells(item.id, Sim.tile_of(item), int(item.turn)):
			out[House.down(cell)] = true
	for plant: Dictionary in sim.state.home.plants:
		out[House.down(Sim.tile_of(plant))] = true
	return out


func _tile_at(p: Vector3) -> Vector2:
	var none := _home.tile_middle(Vector2i.ZERO)
	return Vector2(p.x - none.x, p.z - none.z)


## The points a rope hangs from, beginning at the wheel. First round whatever is too high to go over, then up over the ground.
func _way(sim: Sim, from: Vector3, to: Vector3, high: Dictionary, taken: Dictionary) -> Array[Vector3]:
	var out: Array[Vector3] = [from, to]
	if Wheel.is_in_the_way(high, _tile_at(from), _tile_at(to)):
		var round_: Variant = _post_near(sim, from, to, from.lerp(to, 0.5), "", high, taken)
		if round_ != null:
			out.insert(1, round_)
	for _again in BETWEEN:
		var worst := 0.0
		var after := 0
		var deep := Vector3.ZERO
		for i in out.size() - 1:
			var steps := ceili(out[i].distance_to(out[i + 1]) * 4.0)
			for k in range(1, steps):
				var p := hangs(out[i], out[i + 1], k / float(steps))
				var tile := Vector2i(_tile_at(p).round())
				if sim.terrace_of(tile) != "" and _home.tile_middle(tile).y + CLEAR - p.y > worst:
					worst = _home.tile_middle(tile).y + CLEAR - p.y
					after = i
					deep = p
		if worst <= 0.0:
			break
		var post: Variant = _post_near(sim, out[after], out[after + 1], deep, sim.terrace_of(Vector2i(_tile_at(deep).round())), high, taken)
		if post == null:
			break
		out.insert(after + 1, post)
	return out


## Where a post could stand between two others, on a free square and with nothing high on either side of it, or null. On one
## terrace it is the nearest to `by`, otherwise the one that makes the shortest way.
func _post_near(sim: Sim, from: Vector3, to: Vector3, by: Vector3, level: String, high: Dictionary, taken: Dictionary) -> Variant:
	var best: Variant = null
	var least := INF
	for id: String in sim.state.home.terraces if level == "" else [level]:
		for rect: Rect2i in Content.parts_of(id):
			for i in rect.get_area():
				var tile := rect.position + Vector2i(i / rect.size.y, i % rect.size.y)
				if taken.has(tile) or high.has(tile):
					continue
				var top := _home.tile_middle(tile) + CORNER + Vector3(0, POST, 0)
				var far := from.distance_to(top) + top.distance_to(to) if level == "" else Vector2(top.x - by.x, top.z - by.z).length()
				if far < least and minf(from.distance_to(top), top.distance_to(to)) > 0.8 and not Wheel.is_in_the_way(high, _tile_at(from), _tile_at(top)) and not Wheel.is_in_the_way(high, _tile_at(top), _tile_at(to)):
					least = far
					best = top
	return best


## Every point of a rope that hangs between two others, a little deeper in the middle.
static func hangs(from: Vector3, to: Vector3, k: float) -> Vector3:
	return from.lerp(to, k) - Vector3(0, 0.035 * from.distance_to(to) * 4.0 * k * (1.0 - k), 0)


static func _across(from: Vector3, to: Vector3) -> Vector3:
	return (to - from).cross(Vector3.UP).normalized() * APART * 0.5


func _line(m: MeshKit, way: Array[Vector3]) -> void:
	var asides: Array[Vector3] = []
	var to: Array[float] = [0.0]
	for i in way.size():
		asides.append(_across(way[maxi(0, i - 1)], way[mini(way.size() - 1, i + 1)]))
		if i > 0:
			to.append(to[-1] + way[i - 1].distance_to(way[i]))
	_lines.append({"points": way, "asides": asides, "to": to})
	m.stuff = "rope"
	for i in way.size() - 1:
		for s: float in [-1.0, 1.0]:
			m.tube(range(9).map(func(k: int) -> Vector3: return hangs(way[i], way[i + 1], k / 8.0) + asides[i].lerp(asides[i + 1], k / 8.0) * s), range(9).map(func(_k: int) -> float: return 0.012), HomeKit.ROPE, 4, 8)
	m.stuff = ""


## A pole with an arm for the rope, and a lip under it that sends the water down, if the rope ends there (`to`).
static func _post(m: MeshKit, foot: Vector3, from: Vector3, to: String) -> void:
	m.stuff = "wood"
	m.stick(foot, foot + Vector3(0, POST + 0.12, 0), 0.030, Color("7f624c"), 7)
	var aside := _across(from, foot) * 1.7
	m.stick(foot + Vector3(0, POST + 0.02, 0) - aside, foot + Vector3(0, POST + 0.02, 0) + aside, 0.022, Color("a98a66"), 6)
	if to == "":
		m.stuff = "smooth"
		m.ball(foot + Vector3(0, POST + 0.14, 0), 0.042, Color("dcb765"), 8, 5)
		m.stuff = ""
		return
	var lip := foot + Vector3(0, POST - 0.52, 0)
	var low := foot - CORNER * 0.62 + Vector3(0, POST - 0.80, 0)
	m.tube([lip, lip.lerp(low, 0.5), low], [0.052, 0.046, 0.040], Color("dcb765"), 7, 3)  # A piece of bamboo.
	m.stuff = "smooth"
	m.ball(foot + Vector3(0, POST + 0.14, 0), 0.042, Color("d9694a") if to == "channel" else Color("6fa0a8"), 8, 5)
	m.stuff = ""


func _belt(m: MeshKit, from: Vector3, saw: Transform3D) -> void:
	var ends := [saw * Vector3(-0.40, 1.72, 0), saw * Vector3(0.40, 1.72, 0)]
	var to: Vector3 = ends[0] if from.distance_to(ends[0]) < from.distance_to(ends[1]) else ends[1]
	var aside := (to - from).cross(Vector3.UP).cross(to - from).normalized() * 0.06
	m.stuff = "rope"
	for s: float in [-1.0, 1.0]:
		m.tube(range(7).map(func(k: int) -> Vector3: return hangs(from, to, k / 6.0) + aside * s), range(7).map(func(_k: int) -> float: return 0.015), HomeKit.ROPE, 4, 6)
	m.stuff = ""


## Somebody gave the wheel a push.
func push() -> void:
	_push = PUSHED


func step(dt: float, crab_is_moving: bool) -> void:
	if _uids.is_empty():
		return
	_push = maxf(0.0, _push - dt)
	_speed = lerpf(_speed, (FAST if crab_is_moving else SLOW) + 1.5 * _push / PUSHED, minf(1.0, dt * 3.0))
	for uid: int in _uids:
		var wheel := _home.part_of(uid, "wheel")
		if wheel:
			wheel.rotation.z = fposmod(wheel.rotation.z - dt * _speed / 0.76 * 1.6, TAU)
	if _lines.is_empty():
		return
	_along = fposmod(_along + dt * _speed, 1000.0 * _every)
	var n := 0
	for one: Dictionary in _lines:
		var points: Array[Vector3] = one.points
		var long: float = one.to[-1]
		var round_ := maxf(_every, roundf(long * 2.0 / _every) * _every)  # So that they stay as far apart where the rope turns back.
		for i in roundi(round_ / _every):
			if n >= MOST:
				break
			var k := fposmod(_along + i * _every, round_) / round_ * 2.0
			var is_up := k < 1.0
			var far := (k if is_up else 2.0 - k) * long
			var a := 0
			while a < points.size() - 2 and far > one.to[a + 1]:
				a += 1
			var part := clampf((far - one.to[a]) / (one.to[a + 1] - one.to[a]), 0.0, 1.0)
			var asides: Array[Vector3] = one.asides
			var at := hangs(points[a], points[a + 1], part) + asides[a].lerp(asides[a + 1], part) * (1.0 if is_up else -1.0)
			var turn := Basis(Vector3.UP, atan2(points[a + 1].x - points[a].x, points[a + 1].z - points[a].z))
			var tips := smoothstep(0.93, 1.0, k) * (1.0 - smoothstep(1.0, 1.07, k))  # Over the lip, and upright again.
			_buckets.multimesh.set_instance_transform(n, Transform3D(turn * Basis(Vector3.RIGHT, tips * 1.7), at))
			n += 1
	_buckets.multimesh.visible_instance_count = n
