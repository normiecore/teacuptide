extends Pastime
## Fishing round the island, with the rod in the bag (cup.gd lets it off its foot). Rings go slowly out on the water where
## somebody is, with a shadow going round under them as large as whoever it is. Touch one, or any other water near enough,
## and the float goes out. Somebody nudges it a few times, which a hand can feel, and then they pull. From then on they are
## on the line until it is drawn in, however long that takes: being quick only makes the unusual ones likelier.
## They are held up, looked at, and go in the bucket or back in the water. Who it is, is in core/fishing.gd.

## Where the rings can be: where they stand, a tile, and where the float goes, both counted from the landing. Those with
## `secret` never show a ring. Something stands near them that looks that way. `with` is "far" for what only the longer rod
## reaches, or "net" for a rock pool, whose water is at `up`.
const SPOTS := {
	"long_sand": [{"from": [14, 13], "at": [8.3, 8.7]}, {"from": [18, 13], "at": [11.4, 8.7]}, {"from": [20, 13], "at": [14.4, 8.4]}, {"from": [25, 14], "at": [18.2, 9.8]},
		{"from": [18, 13], "at": [12.4, 12.6], "with": "far"}, {"from": [9, 15], "at": [0.6, 14.6], "with": "far"}, {"from": [27, 14], "at": [21.8, 9.6], "secret": "boat"},
		{"from": [12, 13], "at": [6.45, 7.35], "with": "net", "up": 0.29}, {"from": [2, 13], "at": [-6.5, 6.9], "with": "net", "up": 0.33}, {"from": [6, 14], "at": [-3.6, 7.75], "with": "net", "up": 0.19},
		{"from": [21, 11], "at": [14.2, 5.3], "with": "net", "up": 0.21}, {"from": [19, 11], "at": [11.6, 5.2], "with": "net", "up": 0.17}],
	"river_mouth": [{"from": [11, 10], "at": [1.0, 1.5]}, {"from": [3, 14], "at": [-5.0, 9.3]}, {"from": [13, 11], "at": [3.1, 3.6]}, {"from": [1, 14], "at": [-7.4, 9.5]},
		{"from": [6, 12], "at": [-0.6, 5.35], "secret": "walkway"}],
	"washing_cove": [{"from": [7, 14], "at": [-2.7, 10.0]}, {"from": [8, 15], "at": [3.0, 10.0]}, {"from": [7, 15], "at": [-0.4, 11.2]}, {"from": [3, 12], "at": [-4.6, 8.3]},
		{"from": [8, 15], "at": [5.6, 12.6], "with": "far"}, {"from": [8, 14], "at": [2.3, 8.8], "secret": "jetty"}],
	"grass_shoulder": [{"from": [5, 15], "at": [-2.5, 10.6]}, {"from": [10, 14], "at": [3.6, 9.6]}, {"from": [2, 14], "at": [-6.8, 9.4]}, {"from": [21, 14], "at": [13.6, 9.8]},
		{"from": [5, 15], "at": [-2.0, 14.8], "with": "far"}, {"from": [10, 14], "at": [5.4, 13.4], "with": "far"}],
	"sounding_caves": [{"from": [10, 10], "at": [0.5, 2.5]}, {"from": [5, 14], "at": [-1.2, 9.6]}, {"from": [12, 14], "at": [4.0, 10.0]}, {"from": [2, 14], "at": [-6.6, 9.4]},
		{"from": [12, 14], "at": [6.0, 13.6], "with": "far"}, {"from": [7, 6], "at": [0.0, -4.6], "up": 0.28, "secret": "inner"}],
	"green_pool": [{"from": [7, -4], "at": [-0.6, -14.4]}, {"from": [9, -4], "at": [2.0, -14.7]}, {"from": [4, -6], "at": [-2.2, -16.0]},
		{"from": [4, -6], "at": [-3.9, -17.4], "secret": "steps"}],
}
## Somebody who has been staring at the water for days, one near every hidden spot. `tile` is theirs alone. With `light`
## they only come out then.
const WATCHERS := [
	{"who": "egret", "place": "river_mouth", "at": [-2.18, 5.55], "up": 0.10, "tile": [5, 13], "to": [-0.6, 5.35]},
	{"who": "kingfisher", "place": "river_mouth", "at": [-4.5, -14.5], "tile": [3, -7], "to": [-3.9, -17.4]},
	{"who": "cormorant", "place": "sounding_caves", "at": [-2.4, -2.6], "tile": [5, 5], "to": [0.0, -4.6]},
	{"who": "turnstone", "place": "long_sand", "at": [16.5, 6.5], "tile": [24, 14], "to": [21.8, 9.6]},
	{"who": "water_rat", "place": "washing_cove", "at": [0.75, 5.4], "to": [2.3, 8.8], "light": "night"},
]
const MOST_ASKED := 4  ## How many in the bucket are named when somebody has to go.
const NEAREST := 1.5  ## Metres from the feet to the float,
const FURTHEST := 5.2  ## and the most,
const FAR := 8.0  ## with the longer rod.
const FOUND := 1.7  ## How near a cast has to come to a hidden spot.
const FLIES := 0.85  ## Seconds the float is in the air,
const LANDS := 0.8  ## and a fish on its way to the hands.
const DRAINED := 0.3  ## With the pool that low nobody can be caught in it.
const HANDS_OFF := 45.0  ## After this long untouched it is only seen to be nudged, not felt or heard.
const CRAB_NEAR := 0.45  ## Where the crab waits for somebody ashore, see Ashore.go_down.

enum { READY, CASTING, OUT, LANDING, HELD }

var stage := READY
var spot := {}  ## {place, i, from, at, secret, fish}
var held := {}  ## Who is in their hands: {id, cm, place, light}.
var _t := 0.0
var _clock := 0.0
var _root: Node3D  ## In the space of the beach.
var _rod: MeshInstance3D
var _line: MeshInstance3D
var _float: MeshInstance3D
var _fish: Animal
var _bucket: FishingModels.Bucket
var _watchers := {}  ## Which of WATCHERS, to the animal.
var _net: MeshInstance3D
var _is_far := false  ## Whether the longer rod is drawn.
var _marks: Array[Dictionary] = []  ## The rings that are out: {spot, node, turn, leap}.
var _marked := ""  ## What they were laid out for.
var _leaper: MeshInstance3D
var _leap := {}
var _leap_in := 6.0
var _bite := Bite.new(_nudged)
var _hooked := false
var _again := 0.0
var _splash := 9.0
var _idle := 0.0
var _dir := 0.0
var _up := 0.6  ## How high the rod points, in radians.
var _pose: Array = []
var _from := Vector3.ZERO
var _crab_back := false
var _pressed := Vector2.ZERO
var _slid := 0.0


# --- What is out on the water -----------------------------------------------------------------------------------------


func begin() -> void:
	_marked = ""


func _is_along() -> bool:
	return Fishing.is_along(game.sim) and game.shore != null


## The part of the island they are in, on the player's own beach or a friend's.
func _here() -> String:
	var further: String = game.ashore.walked_in()
	return further if further != "" else game.shore.place


## Whether the beach is laid out. A friend's always is.
func _is_out() -> bool:
	return game.together.away.on() or game.ashore.is_dressed()


static func _tile(of: Dictionary) -> Vector2i:
	return Vector2i(int(of.from[0]), int(of.from[1]))


## Height of the water in a place now, or -INF while there is too little in it.
func _level(place: String) -> float:
	if place != "green_pool":
		return 0.0
	return Shore.pool_at() if Shore.pool_down < DRAINED else -INF


func _point(of: Dictionary) -> Vector3:
	return Vector3(of.at[0], of.get("up", _level(of.place)), of.at[1])


## What this spot asks of who lives there: the name of a hidden one, "far", "net" or nothing.
static func _asks(of: Dictionary) -> String:
	return of.get("secret", of.get("with", ""))


func _plan(of: Dictionary) -> Dictionary:
	return Fishing.plan(game.sim, of.place, of.i, game.light_now(), game.clock.now(), int(Fishing.of(game.sim).n), _asks(of))


## The rings that are out just now, afresh with every tide, every light and every catch.
func _mark() -> void:
	var light: String = game.light_now()
	var now: float = game.clock.now()
	var is_low: bool = Shore.pool_down >= DRAINED
	var key := "%s %s %d %d %s" % [game.shore.place, light, Wildlife.tides_since(now), int(Fishing.of(game.sim).n), is_low]
	if key == _marked:
		return
	_marked = key
	var keep := {}
	for m in _marks:
		keep[_name_of(m.spot)] = m
	_marks.clear()
	for part: Shore in game.shore.parts():
		if not SPOTS.has(part.place) or part.place == "green_pool" and is_low:
			continue
		var list: Array = SPOTS[part.place]
		var out := []
		for gear: String in ["", "far", "net"]:
			var open := range(list.size()).filter(func(i: int) -> bool: return not list[i].has("secret") and list[i].get("with", "") == gear)
			if Fishing.shows(game.sim, gear):
				out.append_array(Fishing.out_now(game.sim, part.place + gear, open.size(), light, now).slice(0, 3 if gear == "" else 1).map(func(n: int) -> int: return open[n]))
		for i: int in out:
			var s := _spot(part.place, i)
			if s.fish.is_empty():
				continue
			var had: Dictionary = keep.get(_name_of(s), {})
			keep.erase(_name_of(s))
			_marks.append({"spot": s, "node": had.node if not had.is_empty() else _ring(), "turn": had.get("turn", randf() * TAU), "seen": had.get("seen", 0.0)})
	for left: Dictionary in keep.values():
		left.node.queue_free()


static func _name_of(s: Dictionary) -> String:
	return "%s %d" % [s.place, s.i]


func _spot(place: String, i: int) -> Dictionary:
	var s: Dictionary = SPOTS[place][i].duplicate()
	s.place = place
	s.i = i
	s.fish = _plan(s)
	return s


func _ring() -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * 3.2
	node.mesh = plane
	var paint := ShaderMaterial.new()
	paint.shader = load("res://look/shaders/cup_rings.gdshader")
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(node)
	return node


func _make() -> void:
	_root = Node3D.new()
	_root.name = "fishing"
	game.add_child(_root)
	_rod = game.look.put_mesh(FishingModels.rod(), _root)
	_net = game.look.put_mesh(FishingModels.net(), _root)
	_line = game.look.put_mesh(SeaCupModels.string(), _root, Vector3.ZERO, false)
	_float = game.look.put_mesh(FishingModels.float_(), _root, Vector3.ZERO, false)
	_leaper = game.look.put(StonesModels.fish(), _root, Vector3.ZERO, false)
	_leaper.visible = false
	_bucket = FishingModels.Bucket.new(game.look)
	_root.add_child(_bucket)
	_show_tackle(false)


func _show_tackle(yes: bool) -> void:
	for each: Node3D in [_rod, _line, _float, _bucket, _net]:
		each.visible = yes
	_net.visible = yes and _netting()
	_rod.visible = yes and not _netting()
	if yes:
		_is_far = Fishing.has(game.sim, "far")
		_rod.mesh = FishingModels.rod(_is_far, Fishing.has(game.sim, "strong"))


func _netting() -> bool:
	return spot.get("with", "") == "net"


## They are there whether or not anybody fishes. That is what makes them honest.
func _watch_water(dt: float) -> void:
	for i in WATCHERS.size():
		var w: Dictionary = WATCHERS[i]
		var here: bool = game.shore != null and game.shore.place == w.place and _is_out() and game.light_now() == w.get("light", game.light_now())
		var is_out: bool = is_instance_valid(_watchers.get(i))
		if here and not is_out:
			var one := Animal.make(game.look, w.who)
			one.position = Vector3(w.at[0], w.get("up", game.shore.floor_at(w.at[0], w.at[1])), w.at[1])
			if w.has("tile"):
				var tile := Vector2i(w.tile[0], w.tile[1])
				one.position.y = w.get("up", game.shore.at(tile).y)
				game.shore.block(tile)
			one.rotation.y = atan2(w.to[0] - w.at[0], w.to[1] - w.at[1])
			game.shore.add_child(one)
			Contact.under(one, Vector2(0.2, 0.2), 0.7)
			_watchers[i] = one
		elif is_out and not here:
			_watchers[i].queue_free()
			_watchers.erase(i)
		elif is_out:
			_watchers[i].step(dt)


# --- Touches on the water ---------------------------------------------------------------------------------------------


func gap_ashore(at: Vector2) -> float:
	var near := _nearest(at)
	return INF if near.is_empty() else near[0]


## [how far, the mark] of the ring nearest to a touch, among those that can be seen.
func _nearest(at: Vector2) -> Array:
	var best := []
	if not _is_along() or _root == null:
		return best
	for m in _marks:
		var p: Vector3 = _root.transform * _point(m.spot)
		if not m.node.visible or game.view.is_position_behind(p):
			continue
		var gap: float = minf(game.screen_gap(p, at), game.screen_gap(p + game.view.global_transform.basis.x * 0.5, at))
		if best.is_empty() or gap < best[0]:
			best = [gap, m]
	return best


## Whether a touch on this pool is for whoever fishes there, and not for a hand in the water. `pool` is its middle.
func has_pool(pool: Vector3) -> bool:
	if not _is_along():
		return false
	var there := func(s: Dictionary) -> bool: return Vector2(s.at[0] - pool.x, s.at[1] - pool.z).length() < FOUND
	return _marks.any(func(m: Dictionary) -> bool: return m.spot.has("up") and there.call(m.spot)) or SPOTS.get(_here(), []).any(func(s: Dictionary) -> bool: return s.has("up") and s.has("secret") and there.call(s))


func tap_ashore(at: Vector2, origin: Vector3, ray: Vector3) -> bool:
	if not _is_along():
		return false
	var near := _nearest(at)
	var s := _any_water(origin, ray)
	var is_nearer: bool = s.has("secret") and not near.is_empty() and game.screen_gap(_root.transform * _point(s), at) < near[0]
	if not near.is_empty() and near[0] <= game.REACH * 1.3 and not is_nearer:
		_go(near[1].spot)
		return true
	if s.is_empty():
		return false
	if game.is_sure():
		_go(s)
	return true


## Where a touch meets water, with the land and the crab in its way, in the space of the beach. INF where it doesn't.
func water_under(origin: Vector3, ray: Vector3) -> Vector3:
	if ray.y > -0.02:
		return Vector3.INF
	var into: Transform3D = game.shore.global_transform.affine_inverse()
	var from := into * origin
	var way := (into.basis * ray).normalized()
	var far := from.y / -way.y
	if game.ashore.crab_along(origin, ray) < far:
		return Vector3.INF
	var t := maxf(0.0, far - 24.0)
	while t < far + 0.13:  # One step more than the way there, or a touch could end just above the water.
		var p := from + way * t
		var place := Shore.part_under(game.shore.place, Shore.tile_under(p.x, p.z)) if game.shore.place == "river_mouth" else ""
		var level := _level("green_pool") if place == "green_pool" else _raised(p)
		var ground: float = game.shore.floor_at(p.x, p.z)
		if p.y <= ground and ground >= level:
			return Vector3.INF
		if p.y <= level:
			return Vector3(p.x, level, p.z)
		t += 0.12
	return Vector3.INF


## How high the water stands here, in a pool that lies above the sea. 0 for the sea itself.
func _raised(p: Vector3) -> float:
	for s: Dictionary in SPOTS.get(_here(), []):
		if s.has("up") and Vector2(s.at[0] - p.x, s.at[1] - p.z).length() < FOUND:
			return s.up
	return 0.0


## A cast of their own at a point on the water, if there is anywhere to stand near enough. Hidden spots are found like this.
func _any_water(origin: Vector3, ray: Vector3) -> Dictionary:
	var p := water_under(origin, ray)
	if not p.is_finite():
		return {}
	var shore: Shore = game.shore
	var place := Shore.part_under(shore.place, Shore.tile_under(p.x, p.z))
	place = Shore.BESIDE.get(place, place)
	if not SPOTS.has(place):
		return {}
	for i: int in SPOTS[place].size():
		var s: Dictionary = SPOTS[place][i]
		if s.has("secret") and Vector2(s.at[0] - p.x, s.at[1] - p.z).length() < FOUND and not game.together.away.on():  # Found on their own island, or not at all.
			return _spot(place, i)
	var here: Vector2i = game.walker.tile
	var stand := Vector2i(-99, -99)
	var least := INF
	var reach := 0.0
	var middle := Shore.tile_under(p.x, p.z)
	for y in range(-6, 7):
		for x in range(-6, 7):
			var t := middle + Vector2i(x, y)
			if not shore.can_walk(t):
				continue
			var foot := shore.at(t)
			var gap := Vector2(foot.x - p.x, foot.z - p.z).length()
			if gap < NEAREST or gap > (FAR if Fishing.has(game.sim, "far") else FURTHEST) or foot.y - p.y > 1.4:
				continue
			var cost := gap + 0.25 * Vector2(t - here).length()
			if cost < least:
				least = cost
				reach = gap
				stand = t
	if stand.x < -90:
		return {}
	var n := 100 + absi(roundi(p.x)) * 40 + absi(roundi(p.z))
	var own := {"place": place, "i": n, "from": [stand.x, stand.y], "at": [p.x, p.z], "quiet": true, "up": p.y}
	if reach > FURTHEST:
		own["with"] = "far"
	own.fish = _plan(own)
	return own


## From the satchel: at whatever ring is nearest to where they stand. Returns whether there was one.
func go_to_nearest() -> bool:
	var near := _marks.filter(func(m: Dictionary) -> bool: return not m.spot.has("with") or Fishing.has(game.sim, m.spot["with"]))
	if not _is_along() or near.is_empty():
		return false
	var here: Vector3 = game.shore.at(game.walker.tile)
	near.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return here.distance_to(_point(a.spot)) < here.distance_to(_point(b.spot)))
	_go(near[0].spot)
	return true


## Whether there is something to catch them with. If not, it says what would do, and from then on it can be made at home.
func _reaches(to: Dictionary) -> bool:
	var gear: String = to.get("with", "")
	if gear == "" or Fishing.has(game.sim, gear):
		return true
	Fishing.of(game.sim).told[Fishing.ASKED_BY[gear]] = true
	game.sim.dirty = true
	game.sound.effect("tap", 0.7, 0.7)
	var said: String = game.words.fishing.too_small if gear == "net" else game.words.fishing.too_far
	if on:
		say(said, 6.0)
	else:
		game.hud.say(said, 6.0)
	return false


func _go(to: Dictionary) -> void:
	if not _reaches(to):
		return
	if on:
		leave()
	var shore: Shore = game.shore
	game.sound.play("step")
	game.walker.go([_tile(to)] as Array[Vector2i], false, func() -> void:
		if may_begin(shore) and _is_along():
			spot = to
			start())


# --- Beginning and ending ---------------------------------------------------------------------------------------------


func began() -> void:
	var shore: Shore = game.shore
	var stand := shore.at(game.walker.tile)
	var to := _point(spot)
	_dir = atan2(to.x - stand.x, to.z - stand.z)
	_pose = []
	_idle = 0.0
	_crab_back = false
	game.ashore.stay_there()
	_bucket.fill(Fishing.bucket(game.sim), Fishing.vessel(game.sim))
	_show_tackle(true)
	var side := Vector3(cos(_dir), 0, -sin(_dir))
	_bucket.position = stand + side * 0.55 - Vector3(sin(_dir), 0, cos(_dir)) * 0.05
	_bucket.position.y = maxf(shore.floor_at(_bucket.position.x, _bucket.position.z), to.y - 0.05)
	if shore.tile_height(shore.place, Shore.tile_under(_bucket.position.x, _bucket.position.z)) < 0.0:
		_bucket.position = stand - side * 0.5
	shore.show_trees(_netting())
	_cast()


func ended() -> void:
	if not held.is_empty():  # Nobody is left lying about.
		Fishing.keep(game.sim, held, game.clock.now())
	_drop_fish()
	_bite.stop()
	stage = READY
	look_from = {}
	_crab_back = true
	_show_tackle(false)
	if game.shore:
		game.shore.show_trees(true)


func _drop_fish() -> void:
	held = {}
	if is_instance_valid(_fish):
		_fish.queue_free()
	_fish = null


func _look_out() -> void:
	var stand: Vector3 = game.shore.at(game.walker.tile)
	var to := _point(spot)
	var at := stand.lerp(to, 0.5) + Vector3(0, 0.75, 0)
	var best := 0.6 if spot.get("with", "") != "far" else 0.22
	var turns := [0.6, -0.6, 0.25, -0.25, 0.95, -0.95] if spot.get("with", "") != "far" else [0.22, -0.22, 0.35, -0.35, 0.1, 0.6]  # A long line is seen along it, or its ends are off the screen.
	for turn: float in turns:
		var eye := at + _way(_dir + PI + turn) * 6.2 + Vector3(0, 2.9, 0)
		var clear := true
		for what: Vector3 in [to + Vector3(0, 0.1, 0), stand + Vector3(0, 0.9, 0)]:
			clear = clear and not game.shore.hides(_root.transform * what, _root.transform * eye)
		if clear:
			best = turn
			break
	look_from = {"at": _root.transform * at, "yaw": _dir + PI + best, "pitch": 0.42, "distance": 4.6 if _netting() else 6.6 + maxf(0.0, Vector2(to.x - stand.x, to.z - stand.z).length() - 4.2) * 0.7, "fov": 50.0, "lift": 0.25}


## Round to the front, to look at who it is.
func _look_at_catch() -> void:
	var stand: Vector3 = game.shore.at(game.walker.tile)
	look_from = {"at": _root.transform * (stand + Vector3(0, 0.88, 0)), "yaw": _dir + 0.45, "pitch": 0.20, "distance": 3.4 if float(held.cm) < 70.0 else 4.2, "fov": 46.0, "lift": 0.16}


static func _way(yaw: float) -> Vector3:
	return Vector3(sin(yaw), 0, cos(yaw))


# --- One cast after another -------------------------------------------------------------------------------------------


func _go_to(which: int) -> void:
	stage = which
	_t = 0.0


func _cast() -> void:
	_drop_fish()
	_hooked = false
	_splash = 9.0
	_idle = 0.0
	_bite.stop()
	_look_out()
	_go_to(CASTING)
	if not Fishing.of(game.sim).told.has("cast"):
		Fishing.of(game.sim).told.cast = true
		say(game.words.fishing.first, 6.0)
	elif _netting() and not Fishing.of(game.sim).told.has("dip"):
		Fishing.of(game.sim).told.dip = true
		say(game.words.fishing.first_net, 6.0)


## Again from the same place. Somebody else is there by now.
func _cast_again() -> void:
	if not spot.get("quiet", false):
		spot = _spot(spot.place, spot.i)
	else:
		spot.fish = _plan(spot)
	_cast()


func _nudged(how_hard: float) -> void:
	_splash = 0.0 if how_hard == 1.0 else 0.55
	if how_hard == 1.0:
		_hooked = true
	if _idle > HANDS_OFF:
		return
	game.buzz(0.3 + 0.7 * how_hard)
	if how_hard == 1.0:
		_again = 0.16
		sound("plop", 0.7, 0.75)
		game.sound.effect("rope", 0.85, 0.5)
	else:
		sound("plop", 0.2, 1.5)


func _pull() -> void:
	_idle = 0.0
	if stage != OUT:
		return
	game.sound.effect("rope", 1.12, 0.45)
	if not _hooked or spot.fish.is_empty():  # Nobody yet, so only the float comes back.
		_go_to(READY)
		_bite.stop()
		return
	var fish: Dictionary = spot.fish
	if _bite.in_time():
		fish = Fishing.quicker(game.sim, fish, spot.place, spot.i, game.light_now(), game.clock.now(), int(Fishing.of(game.sim).n), _asks(spot))
		game.buzz(0.6)
	held = {"id": fish.id, "cm": fish.cm, "place": spot.place, "light": game.light_now()}
	_bite.stop()
	_splash = 0.0
	sound("splash" if game.sound.has("splash") else "plop", 0.7, 0.9)
	_fish = Animal.make(game.look, fish.id)
	_fish.play("run")
	_fish.scale = Vector3.ONE * maxf(float(fish.cm) * 0.01, 0.20) / FishKit.UNIT
	_root.add_child(_fish)
	_from = _float.position
	_go_to(LANDING)
	_look_at_catch()


func _hold_up() -> void:
	_go_to(HELD)
	_fish.play("held")
	var about: Dictionary = Wildlife.all()[held.id]
	var got := Fishing.caught(game.sim, held, game.clock.now())
	var words: Dictionary = game.words.fishing
	var long := words.long.format({"name": Wildlife.short(held.id, 0), "cm": int(held.cm)}) as String
	var met_now: bool = int(Wildlife.of(game.sim).lines.get(held.id, -1)) < 0
	var said := Wildlife.line(game.sim, held.id)
	if got.first:
		game.sound.play("arrive")
	elif got.largest and not met_now:
		said = words.largest
	if Fishing.is_giant(held) and not Fishing.can_carry(game.sim, held):
		said = words.giant_or_lump if SeaFinds.in_arms(game.sim) else words.giant_full
	say("%s %s" % [said, words.cm.format({"cm": int(held.cm)})] if met_now else "%s %s" % [long, said], 7.0)


func _into_bucket() -> void:
	if stage != HELD:
		return
	if not Fishing.keep(game.sim, held, game.clock.now()):
		_ask_who_goes()
		return
	sound("plop", 0.6, 1.1)
	_drop_fish()
	_bucket.fill(Fishing.bucket(game.sim), Fishing.vessel(game.sim))
	_after()


func _back_in() -> void:
	if stage != HELD:
		return
	sound("plop", 0.8, 0.8)
	_drop_fish()
	_splash = 0.0
	_after()


## Too long for any bucket, so both arms are full and the fishing is over for now.
func _in_arms() -> void:
	if stage != HELD or not Fishing.carry(game.sim, held, game.clock.now()):
		return
	var told: Dictionary = Fishing.of(game.sim).told
	var said: String = game.words.fishing.giant_again if told.has("giant") else game.words.fishing.giant_first
	told.giant = true
	game.buzz(0.5)
	_drop_fish()
	leave()
	game.hud.say(said, 7.0)


func _after() -> void:
	_look_out()
	_go_to(READY)
	var full: String = "full_pail" if Fishing.has(game.sim, "pail") else "full"
	if Fishing.filled(game.sim) >= Fishing.room(game.sim) and not Fishing.of(game.sim).told.has(full):
		Fishing.of(game.sim).told[full] = true
		say(game.words.fishing[full], 5.0)
	elif Fishing.is_wanted(game.sim, "strong") and not Fishing.of(game.sim).told.has("heavy_said"):
		Fishing.of(game.sim).told.heavy_said = true
		say(game.words.fishing.heavy, 6.0)


## No room. Somebody goes back, and the player says who.
func _ask_who_goes() -> void:
	var words: Dictionary = game.words.fishing
	var bucket := Fishing.bucket(game.sim)
	var options := []
	var kinds := {}  # Only the smallest of a kind, and the four smallest of those, or the question fills the screen.
	for f: Dictionary in Fishing.known_in_bucket(game.sim):
		if not kinds.has(f.id) or float(f.cm) < float(kinds[f.id].cm):
			kinds[f.id] = f
	var asked := kinds.values()
	asked.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.cm < b.cm)
	asked = asked.slice(0, MOST_ASKED)
	for i in bucket.size():
		if asked.any(func(f: Dictionary) -> bool: return is_same(f, bucket[i])):
			options.append([words.swap.format({"name": Wildlife.short(bucket[i].id, 0), "cm": int(bucket[i].cm)}), _swap.bind(i)])
	options.append([words.swap.format({"name": Wildlife.short(held.id, 0), "cm": int(held.cm)}), func() -> void:
		game.hud.close()
		_back_in()])
	options.append(["Back", game.hud.close])
	game.hud.open_choice(words.who_goes, options, game.hud.close, "", 2 if options.size() > 5 and Paper.text < 1.3 else 1)


func _swap(i: int) -> void:
	game.hud.close()
	Fishing.let_go(game.sim, i)
	sound("plop", 0.7, 0.8)
	_bucket.fill(Fishing.bucket(game.sim), Fishing.vessel(game.sim))
	_into_bucket()


func next_step() -> Dictionary:
	match stage:
		READY:
			return step_of("dip" if _netting() else "cast", _cast_again)
		OUT:
			if _bite.in_time():
				return step_of("scoop" if _netting() else "pull", _pull, {"calls": true})
			if _netting():
				return step_of("lift", _pull)
			return step_of("in", _pull) if _hooked else step_of("reel", _pull)
		HELD:
			if Fishing.can_carry(game.sim, held):
				return {"say": game.words.fishing.giant_carry, "do": _in_arms}
			return step_of("keep", _into_bucket) if Fishing.can_go_in(held) else step_of("free", _back_in)
	return {}


func also() -> Dictionary:
	return step_of("free", _back_in) if stage == HELD and (Fishing.can_go_in(held) or Fishing.can_carry(game.sim, held)) else {}


func touched(event: InputEvent) -> void:
	_idle = 0.0
	if event is InputEventScreenDrag:
		_slid = maxf(_slid, event.position.distance_to(_pressed))
	elif event.pressed:
		_pressed = event.position
		_slid = 0.0
	elif not event.canceled and _slid <= game.TAP_SLIP:
		_tap(event.position)


func _tap(at: Vector2) -> void:
	match stage:
		OUT:
			_pull()
		HELD:
			if is_instance_valid(_fish) and game.screen_gap(_fish.global_position, at) < 70.0:
				_fish.play("held", true)
				sound("tap", 0.4, 1.6)
		READY:
			var near := _nearest(at)
			var to := {}
			if not near.is_empty() and near[0] <= game.REACH * 1.3:
				to = near[1].spot
			else:
				to = _any_water(game.view.project_ray_origin(at), game.view.project_ray_normal(at))
			if to.is_empty():
				return
			if not _reaches(to):
				return
			if _tile(to) == game.walker.tile:
				spot = to
				var stand: Vector3 = game.shore.at(game.walker.tile)
				_dir = atan2(to.at[0] - stand.x, to.at[1] - stand.z)
				_show_tackle(true)
				_cast()
			else:
				_go(to)


# --- Every frame ------------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	_clock += dt
	_bring_crab(dt)
	_watch_water(dt)
	var out: bool = _is_along() and _is_out()
	if not out:
		if _root:
			_root.visible = false
		return
	if _root == null:
		_make()
	_root.visible = true
	_root.transform = game.shore.transform
	if not on or stage == READY:
		_mark()
	_draw_marks(dt)
	_jump(dt)
	if on:
		_t += dt
		_idle += dt
		_fish_on(dt)


func _fish_on(dt: float) -> void:
	var to := _point(spot)
	var up := 0.60
	var quick := 7.0
	match stage:
		CASTING:
			up = 1.75 if _t < 0.32 else 0.32
			quick = 9.0 if _t < 0.32 else 16.0
			var k := clampf((_t - 0.40) / (FLIES - 0.40), 0.0, 1.0)
			if game.view.still:
				k = 1.0 if _t > 0.3 else 0.0
			var tip := _tip()
			_float.position = tip.lerp(to, k) + Vector3(0, (0.9 if spot.get("with", "") != "far" else 1.5) * sin(k * PI) - 0.35 * (1.0 - k), 0)
			if k >= 1.0:
				_splash = 0.0
				sound("plop", 0.6, 1.2)
				_bite.begin(2.2 if not spot.get("quiet", false) else 6.0)
				_go_to(OUT)
		OUT:
			up = 0.50 - 0.22 * _bite.dip
			quick = 5.0 if _bite.dip < 0.05 else 14.0
			if not spot.fish.is_empty() and not (_hooked and _bite.stage in [Bite.LEAVING, Bite.AWAY]):
				_bite.step(dt)
			elif _hooked:  # On the line, and patient about it.
				_bite._since += dt
				_bite.near = 1.0
				_bite.dip = lerpf(_bite.dip, 0.45 + 0.20 * sin(_clock * 2.6), 1.0 - exp(-dt * 6.0))
				_bite.round += dt * 0.8
			if _again > 0.0:  # A pull is felt twice, like a tug.
				_again -= dt
				if _again <= 0.0 and _idle < HANDS_OFF:
					game.buzz(0.8)
			var bob := 0.0 if game.view.still else 0.018 * sin(_clock * 1.7)
			_float.position = to + Vector3(0, bob - 0.16 * _bite.dip, 0)
			_float.rotation = Vector3(0.12 * sin(_clock * 1.3) + 0.5 * _bite.dip, 0, 0.10 * sin(_clock * 1.6))
		LANDING:
			up = 1.35
			quick = 12.0
			var k := clampf(_t / LANDS, 0.0, 1.0) if not game.view.still else 1.0
			_fish.position = _from.lerp(_held_at(), smoothstep(0.0, 1.0, k)) + Vector3(0, 1.5 * sin(k * PI), 0)
			_fish.rotation = Vector3(lerpf(-1.2, 0.0, k), lerp_angle(_dir + PI, _dir + PI * 0.5, k), 0)
			_float.position = _fish.position + Vector3(0, 0.12, 0)
			if k >= 1.0:
				_hold_up()
		HELD:
			_fish.position = _held_at()
			_fish.rotation = Vector3(0, _dir + PI * 0.5, 0.05 * sin(_clock * 1.4))
		READY:
			up = 0.75
			_float.position = _tip() - Vector3(0, 0.55, 0)
	if is_instance_valid(_fish):
		_fish.pace = 1.0
		_fish.step(dt)
	_up = lerpf(_up, up, 1.0 - exp(-dt * quick))
	_person(dt)
	_draw_line()
	_bucket.stir(dt)
	_splash += dt


## In front of the chest, over both hands, side on to whoever looks.
func _held_at() -> Vector3:
	var stand: Vector3 = game.shore.at(game.walker.tile)
	return stand + _way(_dir) * 0.44 + Vector3(0, 0.80, 0)


func _tip() -> Vector3:
	return _rod.transform * (FishingModels.FAR_TIP if _is_far else FishingModels.TIP)


## The rod in their hands, or lying behind them while those are full, and the line from its tip to the float.
func _draw_line() -> void:
	var person: PersonModel = game.person
	var into := _root.global_transform.affine_inverse()
	if stage == HELD or stage == LANDING and _t > LANDS * 0.5:
		var stand: Vector3 = game.shore.at(game.walker.tile)
		var side := Vector3(cos(_dir), 0, -sin(_dir))
		_rod.transform = Transform3D(Basis(Vector3.UP, _dir + PI * 0.94), stand - side * 0.42 + Vector3(0, 0.10, 0))
		_line.visible = false
		_float.visible = false
		_net.transform = _rod.transform
		return
	var hand := into * person.hand(1.0)
	_rod.transform = rod_from(hand, _dir, _up)
	_line.visible = not _netting()
	_float.visible = not _netting()
	if _netting():
		_hold_net(hand)
		return
	stretch(_line, _tip(), _float.position + Vector3(0, 0.17, 0))


## The rod in somebody's right hand, which way they face and how high it points. A friend's is held the same way: see
## friends/rods.gd.
static func rod_from(hand: Vector3, dir: float, up: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, dir) * Basis(Vector3.RIGHT, -up + 0.17), hand + _way(dir) * 0.10 + Vector3(0, 0.02, 0))


static func stretch(line: Node3D, top: Vector3, low: Vector3) -> void:
	var way := top - low
	if way.length() > 0.01:
		line.transform = Transform3D(Basis(Quaternion(Vector3.UP, way.normalized())) * Basis.from_scale(Vector3(0.45, way.length(), 0.45)), low)


static func net_from(hand: Vector3, to: Vector3) -> Transform3D:
	var way := (to - hand).normalized()
	var long := clampf(hand.distance_to(to) / FishingModels.NET, 0.7, 1.5)
	return Transform3D(Basis.looking_at(-way, Vector3.UP) * Basis.from_scale(Vector3(1, 1, long)), to - way * FishingModels.NET * long)


## With its mouth in the pool, and up again when somebody is wanted out of it.
func _hold_net(hand: Vector3) -> void:
	var to := _point(spot) + Vector3(0, 0.05 - 0.10 * _bite.dip, 0)
	if stage != OUT:
		to += Vector3(0, 0.55, 0) * (1.0 - smoothstep(0.3, FLIES, _t) if stage == CASTING else 1.0)
	elif not game.view.still:
		to += Vector3(0.05 * sin(_clock * 0.9), 0, 0.04 * sin(_clock * 0.7))
	_net.transform = net_from(hand, to)


## Hips, chest, right hand, left hand, right foot, left foot. See stones.gd, which has them the same way.
const POSES := {
	"stand": [Vector3(0, -0.01, 0), Vector3(0.04, 0.12, 0), Vector3(0.12, 0.72, 0.34), Vector3(-0.02, 0.62, 0.16), Vector3(0.14, 0.09, -0.06), Vector3(-0.14, 0.09, 0.07)],
	"back": [Vector3(0, 0.0, -0.05), Vector3(-0.14, -0.20, 0), Vector3(0.16, 0.98, 0.10), Vector3(0.02, 0.88, 0.10), Vector3(0.14, 0.09, -0.12), Vector3(-0.14, 0.09, 0.10)],
	"out": [Vector3(0, -0.05, 0.06), Vector3(0.18, 0.15, 0), Vector3(0.12, 0.76, 0.46), Vector3(-0.02, 0.64, 0.28), Vector3(0.14, 0.10, -0.12), Vector3(-0.14, 0.09, 0.12)],
	"pull": [Vector3(0, -0.04, -0.08), Vector3(-0.16, 0.10, 0), Vector3(0.12, 0.86, 0.24), Vector3(-0.02, 0.76, 0.14), Vector3(0.14, 0.09, -0.12), Vector3(-0.14, 0.09, 0.12)],
	"held": [Vector3(0, 0.0, 0), Vector3(-0.03, 0.0, 0), Vector3(0.17, 0.70, 0.40), Vector3(-0.17, 0.70, 0.40), Vector3(0.14, 0.09, 0.0), Vector3(-0.14, 0.09, 0.03)],
}


func _person(dt: float) -> void:
	var person: PersonModel = game.person
	var to := "stand"
	match stage:
		CASTING: to = "back" if _t < 0.32 else "out"
		LANDING: to = "pull" if _t < LANDS * 0.5 else "held"
		HELD: to = "held"
		OUT: to = "pull" if _bite.dip > 0.6 else "stand"
	person.rotation.y = lerp_angle(person.rotation.y, _dir, 1.0 - exp(-dt * 9.0))
	var look: Vector3 = _root.transform * (_float.position if stage != HELD else _held_at())
	person.look_at_point(look, 0.4)
	pose(person, _pose, to, dt)


## Brings somebody from how they stand, which is kept in `now`, towards one of POSES.
static func pose(person: PersonModel, now: Array, to: String, dt: float) -> void:
	if now.is_empty():
		now.append_array(POSES.stand)
	for i in 6:
		now[i] = (now[i] as Vector3).lerp(POSES[to][i], 1.0 - exp(-dt * 10.0))
	person._hips = now[0]
	person._chest = now[1]
	person._nod = -(now[1] as Vector3) * 0.6
	person._hand[1] = now[2]
	person._hand[0] = now[3]
	person._foot[1] = now[4]
	person._foot[0] = now[5]
	person._bend()
	person.rig.show_pose()


## Rings with a shadow going round under them. The one that is being fished shows what its fish is up to instead.
func _draw_marks(dt: float) -> void:
	var still: bool = game.view.still
	var mine: String = _name_of(spot) if on else ""
	var own := false
	for m in _marks:
		var node: MeshInstance3D = m.node
		var is_mine: bool = on and _name_of(m.spot) == mine
		own = own or is_mine
		var cm := float(m.spot.fish.cm)
		m.turn += dt * lerpf(0.55, 0.22, clampf(cm / 120.0, 0.0, 1.0))
		m.seen = move_toward(m.seen, 1.0, dt * 0.6)
		_draw_ring(node, _point(m.spot), cm, m.turn, m.seen, is_mine and stage != READY, still, m.spot.get("with", "") == "net")
	if _own_ring:
		_own_ring.visible = on and not own and stage != READY
	if on and not own and stage != READY:
		if _own_ring == null:
			_own_ring = _ring()
		_draw_ring(_own_ring, _point(spot), float(spot.fish.get("cm", 20.0)), 0.0, 1.0, true, still)


var _own_ring: MeshInstance3D  ## Round the float where there was no ring before.


func _draw_ring(node: MeshInstance3D, at: Vector3, cm: float, turn: float, seen: float, is_mine: bool, still: bool, small := false) -> void:
	var paint: ShaderMaterial = node.material_override
	node.position = at + Vector3(0, 0.035, 0)
	node.scale = Vector3.ONE * lerpf(0.62, 1.55, clampf((cm - 8.0) / 110.0, 0.0, 1.0)) * (0.55 if small else 1.0)
	var afloat := float(is_mine and stage == OUT)
	paint.set_shader_parameter("now", _clock if not still else 0.0)
	paint.set_shader_parameter("splash", _splash if is_mine else 9.0)
	if not is_mine:
		paint.set_shader_parameter("amount", 0.62 * seen)
		paint.set_shader_parameter("afloat", 1.0)
		paint.set_shader_parameter("visitor", Vector4(cos(turn) * 0.55, sin(turn) * 0.55, turn, 0.8 * seen))
		return
	paint.set_shader_parameter("amount", maxf(afloat, clampf(1.3 - _splash, 0.0, 1.0)))
	paint.set_shader_parameter("afloat", afloat)
	var r := lerpf(1.45, 0.42, smoothstep(0.0, 1.0, _bite.near))
	paint.set_shader_parameter("visitor", Vector4(cos(_bite.round) * r, sin(_bite.round) * r, _bite.round, smoothstep(0.05, 0.45, _bite.near) * afloat))


## Now and then a small one jumps over a ring, which is seen from further off than the ring is.
func _jump(dt: float) -> void:
	_leap_in -= dt
	if _leap_in <= 0.0:
		_leap_in = randf_range(7.0, 15.0)
		var free := _marks.filter(func(m: Dictionary) -> bool: return m.spot.get("with", "") != "net" and (not on or _name_of(m.spot) != _name_of(spot)))
		if not free.is_empty() and not game.view.still:
			_leap = {"at": _point(free[randi() % free.size()].spot), "t": 0.0, "yaw": randf() * TAU}
	_leaper.visible = not _leap.is_empty()
	if _leap.is_empty():
		return
	_leap.t += dt / 0.9
	if _leap.t >= 1.0:
		_leap = {}
		_leaper.visible = false
		return
	var ahead := _way(_leap.yaw)
	_leaper.position = _leap.at + ahead * lerpf(-0.45, 0.45, _leap.t) + Vector3(0, 0.75 * sin(_leap.t * PI) - 0.10, 0)
	_leaper.basis = Basis(Vector3.UP, _leap.yaw) * Basis(Vector3.RIGHT, lerpf(-1.0, 1.0, _leap.t))


## The crab looks along the coast meanwhile, out of the way, and then comes back.
func _bring_crab(dt: float) -> void:
	if game.together.away.on():  # A friend's crab doesn't move for a guest.
		_crab_back = false
		return
	if on:
		var rate := 0.16 if game.ashore.near <= CRAB_NEAR else 0.5  # Somebody who has only just come down finds it right over them.
		game.ashore.near = move_toward(game.ashore.near, 0.0, dt * rate)
	elif _crab_back:
		if game.mode != game.Mode.SHORE or game.shore == null or game.ashore.near >= CRAB_NEAR:
			_crab_back = false
		else:
			game.ashore.near = move_toward(game.ashore.near, CRAB_NEAR, dt * 0.16)
