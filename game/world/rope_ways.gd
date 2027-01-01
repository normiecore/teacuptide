class_name RopeWays
extends Node3D
## The ropes between posts, what hangs on them, and whoever rides in it. Which ropes there are is up to core/rope_posts.gd.
## A walker that has been given these (Walker.ropes) takes one where it is quicker than going on foot, and the player also by
## touching a post (play/home/ropes.gd). All of it is in the home's own space.
## A ride: into the seat or the basket, which is drawn up to the rope, along it, let down at the other end, and out.

const Models := preload("res://look/models/home/ropes.gd")
const QUICK := {RopePosts.ZIP: 3.6, RopePosts.BASKET: 2.2}  ## Metres a second, at most.
const GETS_GOING := {RopePosts.ZIP: 2.2, RopePosts.BASKET: 1.4}  ## Seconds until it is that quick, and the same to stop.
const HOPS := 0.55  ## Seconds to get in, and out.
const LIFTS := 1.1  ## Seconds to be drawn up, and to be let down.
const FETCHES := 2.0  ## How much quicker it comes over when it is at the other end.
const SAT := {RopePosts.ZIP: 0.28, RopePosts.BASKET: 0.02}  ## How far under the plank, or over the floor, the feet of somebody sitting there count as.
const POSE := {RopePosts.ZIP: "swing", RopePosts.BASKET: "floor"}
const LEAP := 0.42

var calm := false  ## With less movement nothing swings.
var ways: Array = []  ## As RopePosts.ways() gives them, with {from, to: where the rope ends, flat: how long}.
var _home: Home
var _look: Look
var _given := 0
var _drawn := ""
var _ropes: MeshInstance3D
var _try: MeshInstance3D
var _reach: MeshInstance3D
var _cars := {}  ## By the number of the way: {node, hangs, line, at: 0 to 1 along it, low: 0 to 1 let down, rider: the ride or null, wants: where it is to go}.
var _time := 0.0


## One person on their way.
class Ride:
	var n := 0
	var who: PersonModel
	var back := false  ## From b to a.
	var rest := []  ## The ropes they go on by, without getting off: [[n, back], ...].
	var stage := 0  ## 0 it comes, 1 in, 2 up, 3 along, 4 down, 5 out.
	var t := 0.0
	var from := Vector3.ZERO
	var to := Vector3.ZERO
	var cut := false  ## The rest of it is left out.


func _init(home: Home) -> void:
	_home = home


func build(look: Look) -> void:
	_look = look


## Looks at the home afresh. `held` are things in the hand, which no rope goes to or from.
func read(sim: Sim, held: Dictionary) -> void:
	var any: bool = sim.state.home.items.any(func(i: Dictionary) -> bool: return i.id in RopePosts.IDS)
	if not any and _cars.is_empty() and _ropes == null:
		ways = []
		return
	var all := hash([sim.state.home.items.map(func(i: Dictionary) -> Array: return [i.uid, i.id, i.tile, i.turn, i.get("built", 0), RopePosts.numbers(i)]), sim.state.home.plants.map(func(p: Dictionary) -> Array: return [p.id, p.tile]), sim.state.home.terraces, sim.state.get("shell"), held.keys(), Rooms.is_inside(sim)])
	if all == _given:
		return
	_given = all
	ways = RopePosts.ways(sim, held)
	var going := {}
	for way: Dictionary in ways:
		var a := Sim.tile_of(way.a)
		var b := Sim.tile_of(way.b)
		way.from = _home.tile_middle(a) + Vector3(0, RopePosts.TOP[way.id], 0)
		way.to = _home.tile_middle(b) + Vector3(0, RopePosts.TOP[way.id], 0)
		if way.wrong.is_empty():
			going[way.n] = way
	for n: int in _cars.keys():
		if not going.has(n) or _cars[n].id != going[n].id:
			_cars[n].node.queue_free()
			_cars.erase(n)
	for n: int in going:
		if not _cars.has(n):
			_cars[n] = _new_car(going[n].id)
	_draw_ropes(going.values())
	_place_cars()


func way(n: int) -> Dictionary:
	for one: Dictionary in ways:
		if one.n == n and one.wrong.is_empty():
			return one
	return {}


## The ways a post is an end of, those that go nowhere too.
func of(post: Dictionary) -> Array:
	return ways.filter(func(w: Dictionary) -> bool: return int(w.a.uid) == int(post.uid) or int(w.b.uid) == int(post.uid))


func _draw_ropes(going: Array) -> void:
	var now := str(going.map(func(w: Dictionary) -> Array: return [w.from, w.to]))
	if now == _drawn:
		return
	_drawn = now
	if _ropes:
		_ropes.queue_free()
		_ropes = null
	if going.is_empty():
		return
	var m := MeshKit.new(5)
	m.stuff = "rope"
	for w: Dictionary in going:
		draw_rope(m, w.from, w.to)
	_ropes = _look.put(m, self)


## A pale rope while the second post is in the hand, from where the first stands to where that would go. With nothing, none.
func show_try(id := "", from := Vector2i.ZERO, to := Vector2i.ZERO) -> void:
	if _try:
		_try.queue_free()
		_try = null
	if id == "":
		return
	var up := Vector3(0, RopePosts.TOP[id], 0)
	var m := MeshKit.new(5)
	m.stuff = "rope"
	draw_rope(m, _home.tile_middle(from) + up, _home.tile_middle(to) + up)
	_try = _look.put(m, self, Vector3.ZERO, false)
	_try.set_instance_shader_parameter("ghost", 1.0)


## One string round all the squares where the second post could go, while it is in the hand.
func show_reach(tiles: Dictionary) -> void:
	if _reach:
		_reach.queue_free()
		_reach = null
	if tiles.is_empty():
		return
	var m := MeshKit.new(6)
	var posts := {}
	for tile: Vector2i in tiles:
		for side in 4:
			var beyond := tile + Rims.SIDES[side]
			if tiles.has(beyond) and _home.sim.terrace_of(beyond) == _home.sim.terrace_of(tile):
				continue
			var out := Vector3(Rims.SIDES[side].x, 0, Rims.SIDES[side].y)
			var along := out.cross(Vector3.UP)
			var ends := [-1.0, 1.0].map(func(s: float) -> Vector3: return _home.tile_middle(tile) + out * 0.44 + along * s * 0.5)
			for p: Vector3 in ends:
				posts[p.snappedf(0.13)] = p
			m.tube([ends[0] + Vector3(0, 0.20, 0), (ends[0] + ends[1]) * 0.5 + Vector3(0, 0.15, 0), ends[1] + Vector3(0, 0.20, 0)], [0.017, 0.017, 0.017], Color("f4ede0"), 4, 4)
	for p: Vector3 in posts.values():
		m.stick(p - Vector3(0, 0.10, 0), p + Vector3(0, 0.25, 0), 0.030, Color("d8cbb0"), 6)
	_reach = _look.put(m, self, Vector3.ZERO, false)


static func draw_rope(m: MeshKit, from: Vector3, to: Vector3) -> void:
	m.tube(range(13).map(func(k: int) -> Vector3: return RopePosts.hangs(from, to, k / 12.0)), range(13).map(func(_k: int) -> float: return 0.020), HomeKit.ROPE, 5, 24)


func _new_car(id: String) -> Dictionary:
	var node := Node3D.new()
	add_child(node)
	_look.put_mesh(Models.runner(), node, Vector3.ZERO, false)
	var line := MeshKit.new(2)
	line.stuff = "rope"
	line.stick(Vector3.ZERO, Vector3(0, -1, 0), 0.016, HomeKit.ROPE, 5)
	var hangs := Node3D.new()
	node.add_child(hangs)
	_look.put_mesh(Models.ride(id), hangs)
	return {"id": id, "node": node, "line": _look.put(line, node, Vector3.ZERO, false), "hangs": hangs, "at": 0.0, "low": 1.0, "rider": null, "wanted": null, "swerve": 0.0, "speed": 0.0}


## How far it is let down at a post until it is where somebody can get in.
static func lets_down(id: String) -> float:
	return RopePosts.TOP[id] - (Models.SEAT + Models.SEAT_RESTS if id == RopePosts.ZIP else Models.BASKET + 0.03)


func _place_cars() -> void:
	for n: int in _cars:
		var w := way(n)
		var car: Dictionary = _cars[n]
		var at := RopePosts.hangs(w.from, w.to, car.at)
		car.node.position = at
		car.node.rotation.y = _faces(w, car.rider != null and car.rider.back) + car.swerve
		var low: float = maxf(0.02, car.low * lets_down(car.id))
		car.line.scale = Vector3(1, low, 1)
		car.hangs.position.y = -low
		var still := calm or car.rider == null
		car.node.rotation.x = 0.0 if still else 0.05 * sin(_time * 1.9) * minf(1.0, car.speed)
		car.node.rotation.z = 0.0 if still else 0.035 * sin(_time * 1.3 + 1.0) * minf(1.0, car.speed)


static func _faces(w: Dictionary, back: bool) -> float:
	var d: Vector3 = (w.from - w.to) if back else (w.to - w.from)
	return atan2(d.x, d.z)


# --- Getting on and off -----------------------------------------------------------------------------------------------


## The squares beside a post where somebody can get on or off, nearest first to `towards`.
func _beside(post: Dictionary, open: Callable, towards: Vector2i) -> Array:
	var at := Sim.tile_of(post)
	var out := []
	for x in [-1, 0, 1]:
		for y in [-1, 0, 1]:
			var t := at + Vector2i(x, y)
			if t != at and open.call(t) and _home.sim.terrace_of(t) == _home.sim.terrace_of(at) and _home.can_cross(t, -Vector2i(x, y)):
				out.append(t)
	out.sort_custom(func(p: Vector2i, q: Vector2i) -> bool: return (p - towards).length_squared() < (q - towards).length_squared())
	return out


## How long the whole of it takes, in seconds.
static func lasts(w: Dictionary) -> float:
	var far: float = w.from.distance_to(w.to)
	return HOPS * 2.0 + LIFTS * 2.0 + _glides(w.id, far)


static func _glides(id: String, far: float) -> float:
	var ramp: float = QUICK[id] * GETS_GOING[id]  # As far as it gets while it starts and stops, both together.
	return GETS_GOING[id] * 2.0 * sqrt(far / ramp) if far < ramp else GETS_GOING[id] + far / QUICK[id]


## How much of the way is behind it after `t` seconds. It starts and stops gently.
static func _along(id: String, far: float, t: float) -> float:
	var all := _glides(id, far)
	var up := minf(GETS_GOING[id], all * 0.5)
	var top := far / (all - up)
	t = clampf(t, 0.0, all)
	if t < up:
		return top * t * t / (2.0 * up) / far
	if t > all - up:
		return 1.0 - top * (all - t) * (all - t) / (2.0 * up) / far
	return (top * (t - up * 0.5)) / far


## Where the ropes lead on foot: {square: [[square, how many steps that counts as], ...]}.
func links(open: Callable) -> Dictionary:
	var out := {}
	for w: Dictionary in ways:
		if not w.wrong.is_empty():
			continue
		for back: bool in [false] if w.id == RopePosts.ZIP else [false, true]:
			var on := _beside(w.b if back else w.a, open, Sim.tile_of(w.a if back else w.b))
			var off := _beside(w.a if back else w.b, open, Sim.tile_of(w.a if back else w.b) * 2 - Sim.tile_of(w.b if back else w.a))
			if off.is_empty():
				continue
			for t: Vector2i in on:
				out.get_or_add(t, []).append([off[0], ceili(lasts(w) * Walker.SPEED)])
	return out


## Which squares somebody can get on at for this way, and where they come off, as {on, off}, each [] if there is none.
func ends(w: Dictionary, back: bool, open: Callable) -> Dictionary:
	return {"on": _beside(w.b if back else w.a, open, Sim.tile_of(w.a if back else w.b)), "off": _beside(w.a if back else w.b, open, Sim.tile_of(w.a if back else w.b) * 2 - Sim.tile_of(w.b if back else w.a))}


## Somebody on one square sets off for another by rope. Null if there is none between them any more.
func set_off(who: PersonModel, from: Vector2i, to: Vector2i) -> Ride:
	for w: Dictionary in ways:
		if not w.wrong.is_empty():
			continue
		for back: bool in [false] if w.id == RopePosts.ZIP else [false, true]:
			var a := Sim.tile_of(w.b if back else w.a)
			var b := Sim.tile_of(w.a if back else w.b)
			if (from - a).length_squared() <= 2 and (to - b).length_squared() <= 2:
				return board(who, [[w.n, back]])
	return null


## Somebody sets off by these ropes, one after the other: [[n, back], ...].
func board(who: PersonModel, legs: Array) -> Ride:
	var ride := Ride.new()
	ride.who = who
	ride.rest = legs.duplicate()
	_go_on(ride)
	ride.from = who.position
	return ride


static func _go_on(ride: Ride) -> void:
	var leg: Array = ride.rest.pop_front()
	ride.n = leg[0]
	ride.back = leg[1]


## All the posts that hang together with this one, in order, and the ropes between them: {posts, ways}.
func row(post: Dictionary) -> Dictionary:
	var posts := [post]
	var between := []
	for ahead: bool in [true, false]:
		while true:
			var last: Dictionary = posts[-1] if ahead else posts[0]
			var on: Array = of(last).filter(func(w: Dictionary) -> bool: return w.wrong.is_empty() and w not in between)
			if on.is_empty() or not ahead and posts.size() > 1 and int(posts[0].uid) == int(posts[-1].uid):
				break
			var w: Dictionary = on[0]
			var other: Dictionary = w.b if int(w.a.uid) == int(last.uid) else w.a
			if ahead:
				posts.append(other)
				between.append(w)
			else:
				posts.push_front(other)
				between.push_front(w)
	return {"posts": posts, "ways": between}


## The ropes from one post of a row to another, as board() takes them.
static func legs(line: Dictionary, from: int, to: int) -> Array:
	var out := []
	var ahead := 1 if to > from else -1
	for i in range(from, to, ahead):
		var w: Dictionary = line.ways[i if ahead > 0 else i - 1]
		out.append([w.n, int(w.a.uid) != int(line.posts[i].uid)])
	return out


## The rest of somebody's ride is left out. They are there at the next step.
func cut_short(who: PersonModel) -> bool:
	for car: Dictionary in _cars.values():
		if car.rider != null and car.rider.who == who:
			car.rider.cut = true
			return true
	return false


func is_riding(who: PersonModel) -> bool:
	return _cars.values().any(func(car: Dictionary) -> bool: return car.rider != null and car.rider.who == who and car.rider.stage > 0)


## They get off without getting anywhere, because they are somewhere else altogether now.
func leave(ride: Ride) -> void:
	if _cars.has(ride.n) and _cars[ride.n].rider == ride:
		_cars[ride.n].rider = null
		_cars[ride.n].low = 1.0
		_cars[ride.n].at = roundf(_cars[ride.n].at)


## Takes somebody on. `to` is where they stand afterwards. Returns whether they are there.
func carry(ride: Ride, to: Vector3, dt: float) -> bool:
	var w := way(ride.n)
	var who := ride.who
	if w.is_empty() or not _cars.has(ride.n):  # Somebody has taken it down. Nobody falls.
		who.action = ""
		who.position = to
		return true
	var car: Dictionary = _cars[ride.n]
	if car.rider != null and car.rider != ride:  # One at a time.
		if is_instance_valid(car.rider.who) and not ride.cut:
			return false
		car.rider = null
	car.rider = ride
	var far: float = w.from.distance_to(w.to)
	var start := 1.0 if ride.back else 0.0
	ride.t += dt
	if ride.cut:
		car.at = 1.0 - start
		car.low = 1.0
		_done(car, w)
		who.position = to
		return true
	if not ride.rest.is_empty() and _cars.has(ride.rest[0][0]):
		_cars[ride.rest[0][0]].wanted = 1.0 if ride.rest[0][1] else 0.0
	match ride.stage:
		0:
			car.speed = 0.0
			var d: Vector3 = (w.to if ride.back else w.from) - who.position
			who.rotation.y = lerp_angle(who.rotation.y, atan2(d.x, d.z), 1.0 - exp(-dt * 8.0))
			if absf(car.at - start) > 0.001:
				car.low = move_toward(car.low, 0.0, dt / LIFTS)
				if car.low <= 0.0:
					car.at = move_toward(car.at, start, dt * QUICK[w.id] * FETCHES / far)
			else:
				car.low = move_toward(car.low, 1.0, dt / LIFTS)
				if car.low >= 1.0:
					_next(ride)
		1:
			var k := minf(1.0, ride.t / HOPS)
			who.position = ride.from.lerp(_sits(car, w), smoothstep(0.0, 1.0, k)) + Vector3(0, sin(k * PI) * LEAP, 0)
			who.rotation.y = lerp_angle(who.rotation.y, _faces(w, ride.back), k)
			who.action = POSE[w.id] if k > 0.5 else ""
			if k >= 1.0:
				_next(ride)
		2, 4:
			car.low = 1.0 - smoothstep(0.0, 1.0, ride.t / LIFTS) if ride.stage == 2 else smoothstep(0.0, 1.0, ride.t / LIFTS)
			if ride.t >= LIFTS:
				_next(ride)
		3:
			var k := _along(w.id, far, ride.t)
			car.speed = (k - absf(car.at - start)) * far / maxf(dt, 0.001)
			car.at = absf(start - k)
			if ride.t >= _glides(w.id, far):
				car.at = 1.0 - start
				car.speed = 0.0
				if ride.rest.is_empty():
					_next(ride)
				else:
					_change_ropes(ride)
					w = way(ride.n)
		5:
			var k := minf(1.0, ride.t / HOPS)
			if k > 0.25:
				who.action = ""
			who.position = ride.from.lerp(to, smoothstep(0.0, 1.0, k)) + Vector3(0, sin(k * PI) * LEAP, 0)
			if k >= 1.0:
				_done(car, w)
				return true
	if ride.stage in [2, 3, 4]:
		_place_cars()
		who.position = _sits(car, w)
		who.rotation.y = _faces(w, ride.back) + car.swerve
		who.sway = 0.0 if calm else 0.35 * sin(_time * 1.9)
		ride.from = who.position
		who.action = POSE[w.id]
	return false


## At a post halfway what they sit in goes over onto the next rope, and the one that hung there takes its place. They wait for
## it at the top. Two who meet there change places.
func _change_ropes(ride: Ride) -> void:
	var n: int = ride.rest[0][0]
	if way(n).is_empty() or not _cars.has(n):
		ride.cut = true
		return
	var other: Dictionary = _cars[n]
	var meets: Ride = other.rider
	if meets != null and not is_instance_valid(meets.who):
		other.rider = null
		meets = null
	var near := 1.0 if ride.rest[0][1] else 0.0
	if absf(other.at - near) > 0.001 or meets != null and (meets.stage != 3 or meets.rest.is_empty() or meets.rest[0][0] != ride.n):
		return
	var car: Dictionary = _cars[ride.n]
	var here := ride.n
	other.at = car.at
	car.at = near
	_cars[here] = other
	_cars[n] = car
	for one: Dictionary in [car, other]:
		if one.rider != null:
			var turned: float = one.node.rotation.y
			_go_on(one.rider)
			one.rider.t = 0.0
			one.swerve = wrapf(turned - _faces(way(one.rider.n), one.rider.back), -PI, PI)


func _next(ride: Ride) -> void:
	ride.stage += 1
	ride.t = 0.0


func _done(car: Dictionary, _w: Dictionary) -> void:
	car.rider.who.action = ""
	car.rider.who.sway = 0.0
	car.rider = null
	car.speed = 0.0


## Where somebody in it is.
func _sits(car: Dictionary, w: Dictionary) -> Vector3:
	var down := Vector3(0, -maxf(0.02, car.low * lets_down(car.id)) - (Models.SEAT + SAT[car.id] if car.id == RopePosts.ZIP else Models.BASKET - SAT[car.id]), 0)
	var turn := Basis.from_euler(car.node.rotation)
	return RopePosts.hangs(w.from, w.to, car.at) + turn * (down + (Vector3(0, 0, 0.09) if car.id == RopePosts.ZIP else Vector3(0, 0, -0.04)))


func step(dt: float) -> void:
	if _cars.is_empty():
		return
	_time += dt
	for n: int in _cars:
		var car: Dictionary = _cars[n]
		car.swerve *= exp(-dt * 3.0)
		if car.rider == null and car.wanted != null and absf(car.at - car.wanted) > 0.001:  # Somebody is on their way to it.
			car.low = move_toward(car.low, 0.0, dt / LIFTS)
			if car.low <= 0.0:
				car.at = move_toward(car.at, car.wanted, dt * QUICK[car.id] * FETCHES / way(n).from.distance_to(way(n).to))
		elif car.rider == null and car.id == RopePosts.ZIP and car.at > 0.0:  # The seat goes back up by itself.
			car.low = move_toward(car.low, 0.0, dt / LIFTS)
			if car.low <= 0.0:
				car.at = move_toward(car.at, 0.0, dt * 1.6 / way(n).from.distance_to(way(n).to))
		elif car.rider == null:
			car.low = move_toward(car.low, 1.0, dt / LIFTS)
		car.wanted = null
	_place_cars()
