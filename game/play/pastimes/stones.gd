extends Pastime
## Skimming stones. A heap of flat ones lies at the water on three beaches. A flick sends the one in the hand skipping
## away over the sea, a slow one or a touch just lets it fall in. There is no best and no last one: the sea has room.
## Now and then somebody out there takes an interest. Nobody ever says why.
## Friends throw beside each other. What one phone says to the others is one throw: skim {k, a, p, f, s} the stone, which
## way, how hard, how flat and a number that all its hops come from, or {k, at} for one that is let fall in; `w` is who
## takes an interest in it, and `m` where a fish jumps when two stones run side by side.

## Which way is out, and where things stand, by beach. Tiles are [across, towards the sea]. `out` is the angle of the
## view from straight out to sea, `side` which side of the picture the person stands on (-1 is left), `lane` how far a
## throw may stray to the left and right before it would meet the crab or a boat, `near` how close in the crab waits.
const PLACES := {
	"long_sand": {"heap": [12, 14], "stand": [11, 15], "beside": [[13, 13], [14, 12], [9, 15]], "out": 0.82, "side": -1.0, "lane": [0.34, 0.12], "near": 0.0, "claw": [12.0, 23.6]},
	"river_mouth": {"heap": [0, 13], "stand": [1, 14], "beside": [[3, 14], [4, 14], [2, 12]], "out": -0.36, "side": -1.0, "lane": [0.06, 0.32], "near": 0.0},
}
const NEAR := 0.45  ## Where the crab waits for somebody ashore, see Ashore.go_down.
const FIRST := "These are for skimming, not for keeping. Flat ones like to be sent out low. Round ones would rather just go plop."
const IDEA := "Somebody has left a heap of flat stones down at the water. I think they're for not keeping."
const NOTES := [0, 2, 4, 7, 9, 12, 14, 16, 19, 21, 24, 26]  ## In tune with the music, a step up for each skip.
const SLOW := 330.0  ## Points a second. Anything gentler is let fall in instead.
const FAST := 2100.0
const FALL := 11.0  ## How heavy a skipping stone is, in metres a second, each second.
const RINGS := 44
const DROPS := 60
const HAPPENINGS := ["fish", "crab", "back", "gull"]
const TOGETHER := 1.3  ## Seconds between two throws that still run out side by side.
const LEAP := 1.5

var _water: Node3D  ## Everything out on the water, in the space of the beach it is on.
var _place := ""
var _rings: MultiMeshInstance3D
var _drops: MultiMeshInstance3D
var _paint: Array[ShaderMaterial] = []
var _ring: Array[Dictionary] = []
var _drop: Array[Dictionary] = []
var _flying: Array[Dictionary] = []
var _meshes: Array[Mesh] = []
var _hand: MeshInstance3D
var _kind := 0
var _next: Array[int] = []
var _clock := 0.0
var _busy := false  ## Whether anything of this is still to be seen.
var _spot := Vector2i.ZERO  ## Where the player stands to throw.
var _friends := {}  ## Who throws beside them: id to {doing, t, asked, kind, hand, turn, pose}.

# The thumb.
var _down := false
var _trail: Array = []  ## Where it was lately: [seconds, point].
var _pull := 0.0  ## How far it has drawn back.
var _asked := {}  ## A throw that has been asked for and not yet made.

# The person.
var _doing := "ready"  ## ready, wind, throw or fetch.
var _t := 0.0
var _wound := 0.0
var _pose := {}
var _turn := 0.0
var _aim := 0.0
var _aim_lob := false
var _toss := 6.0

# The view, and the crab.
var _drift := 0.0
var _crab_back := false  ## The crab is on its way back to where it waits.
var _watch := Vector3.INF  ## What the crab and the person look at, in the space of the beach.
var _watch_for := 0.0

# Whoever takes an interest.
var _since := 3
var _fish: MeshInstance3D
var _fish_t := -1.0
var _fish_size := 1.0
var _leap_t := -1.0
var _leap_at := Vector3.ZERO
var _claw_t := -1.0
var _claw_hit := false
var _gull: Node3D
var _gull_t := -1.0
var _gull_from := Vector3.ZERO
var _gull_to := Vector3.ZERO
var _gull_after: Dictionary
var _later: Array = []  ## Things due in a moment: [seconds, what to do].


func build() -> void:
	for place: String in PLACES:
		var shore: Shore = game.ashore.shores.get(place)
		if shore == null:
			continue
		var tile := _tile(place, "heap")
		var heap: MeshInstance3D = game.look.put(StonesModels.heap(), shore, shore.at(tile))
		heap.name = "stones_heap"
		heap.rotation.y = 0.5
		Contact.under(heap, Vector2(0.52, 0.50), 0.8)
		Look.lighten_shadow(heap)
		shore.block(tile)
		shore.set_far(true)


static func _tile(place: String, what: String) -> Vector2i:
	return Vector2i(PLACES[place][what][0], PLACES[place][what][1])


func heap_at(place: String) -> Vector3:
	var shore: Shore = game.ashore.shores[place]
	return shore.transform * (shore.at(_tile(place, "heap")) + Vector3(0, 0.25, 0))


func idea() -> Dictionary:
	var place: String = game.sim.state.crab.place
	if not PLACES.has(place) or game.sim.is_walking() or not game.ashore.shores.has(place):
		return {}
	return {"say": IDEA, "at": heap_at(place)}


func to_see() -> Vector3:
	return heap_at(game.shore.place) if PLACES.has(game.shore.place) and game.sim.walked_in == "" else Vector3.INF


func gap_ashore(at: Vector2) -> float:
	return game.screen_gap(heap_at(game.shore.place), at) if PLACES.has(game.shore.place) and game.sim.walked_in == "" else INF


func tap_ashore(at: Vector2, _origin: Vector3, _ray: Vector3) -> bool:
	var shore: Shore = game.shore
	if gap_ashore(at) > game.REACH * 1.3:
		return false
	go_to()
	return true


## The heap, or a place beside whoever is there already.
func go_to() -> void:
	var shore: Shore = game.shore
	game.sound.play("step")
	_spot = _free_spot(shore.place)
	game.walker.go([_spot] as Array[Vector2i], false, func() -> void:
		if may_begin(shore):
			start())


func _free_spot(place: String) -> Vector2i:
	var company: Company = game.together.company
	var taken := company.tiles()
	for t: Array in [PLACES[place].stand] + PLACES[place].beside:
		if not taken.has(Vector2i(t[0], t[1])):
			return Vector2i(t[0], t[1])
	return company.free_near(_tile(place, "stand"))


# --- Beginning and ending ---------------------------------------------------------------------------------------------


func began() -> void:
	var shore: Shore = game.shore
	if game.walker.tile != _spot:
		_spot = _tile(shore.place, "stand")
	_open(shore)
	_down = false
	_asked = {}
	_doing = "ready"
	_wound = 0.0
	_turn = game.person.rotation.y
	_aim = 0.0
	_drift = 0.0
	_pose = {}
	_toss = 5.0
	_crab_back = false
	_kind = int(kept().get("stone", 0)) % StonesModels.KINDS
	_show_stone()
	var out: float = PLACES[_place].out
	look_from = {"at": _middle, "yaw": out + PI, "pitch": 0.25, "distance": 7.4, "fov": 56.0, "lift": 0.30}
	shore.show_trees(false)  # The view is among their branches, and looks away from them.
	if not kept().get("told", false):
		kept().told = true
		say(FIRST, 5.5, "Nipper")


func ended() -> void:
	look_from = {}
	_down = false
	_asked = {}
	_trail.clear()
	_doing = "ready"
	_crab_back = true
	if game.shore and game.shore.place == _place:
		game.shore.show_trees(true)
	if _hand:
		_hand.visible = false
	if _claw_t >= 0.0:
		_claw_t = -1.0
		_claw_rests()


## The water off this beach, with what is still under way on it if it is the same.
func _open(shore: Shore) -> void:
	_make()
	if _place != shore.place or not _busy or _friends.is_empty():
		_clear()
	_place = shore.place
	_water.transform = shore.transform
	_busy = true


## What the view circles: a little out from the person and to the free side, drifting after a stone and back.
func _middle() -> Vector3:
	var shore: Shore = game.shore
	if not is_instance_valid(shore) or not PLACES.has(_place):
		return game.person.global_position
	var here: Dictionary = PLACES[_place]
	var ahead := _way(here.out)
	var right := Vector3(-ahead.z, 0, ahead.x)
	var stand := _stand()
	var off := -right * 0.62 * float(here.side)
	var nearest := _nearest()
	if nearest != Vector3.INF:  # Between the two of them, so that each sees the other throw.
		off = right * clampf((nearest - stand).dot(right), -3.6, 3.6) * 0.5
	return shore.transform * (stand + ahead * (2.6 + _drift) + off + Vector3(0, 1.0, 0))


## The friend who stands closest to the player and throws too.
func _nearest() -> Vector3:
	var best := Vector3.INF
	for one: Dictionary in _friends.values():
		if one.here:
			var at: Vector3 = (game.shore as Shore).at(one.tile)
			if best == Vector3.INF or at.distance_to(_stand()) < best.distance_to(_stand()):
				best = at
	return best


static func _way(yaw: float) -> Vector3:
	return Vector3(sin(yaw), 0, cos(yaw))


## Made the first time they are needed.
func _make() -> void:
	if _water:
		return
	_water = Node3D.new()
	game.add_child(_water)
	for kind in StonesModels.KINDS:
		_meshes.append(StonesModels.stone(kind).mesh())
	_hand = game.look.put_mesh(_meshes[0], _water, Vector3.ZERO, false)
	_rings = _many(_ring_mesh(), RINGS, 1.0)
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 8
	ball.rings = 5
	_drops = _many(ball, DROPS, 0.0)
	_fish = game.look.put(StonesModels.fish(), _water, Vector3.ZERO, false)
	_gull = Node3D.new()
	_water.add_child(_gull)
	for part in 3:
		game.look.put(StonesModels.gull(part), _gull, [Vector3.ZERO, Vector3(-0.10, 0.06, 0.05), Vector3(0.10, 0.06, 0.05)][part], false)


func _many(mesh: Mesh, count: int, ring: float) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = mesh
	many.instance_count = count
	many.visible_instance_count = 0
	var paint := ShaderMaterial.new()
	paint.shader = load("res://look/shaders/skim.gdshader")
	paint.set_shader_parameter("ring", ring)
	_paint.append(paint)
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-200, -2, -60), Vector3(400, 20, 300))
	_water.add_child(node)
	return node


## Two bands, one inside the other. The shader puts them where they belong.
static func _ring_mesh() -> ArrayMesh:
	var points := PackedVector3Array()
	var uvs := PackedVector2Array()
	var tris := PackedInt32Array()
	for band in 2:
		var from := points.size()
		for i in 45:
			for j in 5:
				var a := (i % 44) * TAU / 44.0
				points.append(Vector3(cos(a), 0, sin(a)))
				uvs.append(Vector2(j / 4.0, band))
		for i in 44:
			for j in 4:
				var a := from + i * 5 + j
				tris.append_array([a, a + 1, a + 5, a + 1, a + 6, a + 5])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = tris
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _clear() -> void:
	for each in _flying:
		each.node.queue_free()
	_flying.clear()
	_ring.clear()
	_drop.clear()
	_later.clear()
	_fish.visible = false
	_fish_t = -1.0
	_leap_t = -1.0
	_gull.visible = false
	_gull_t = -1.0
	if _claw_t >= 0.0:
		_claw_t = -1.0
		_claw_rests()
	_watch = Vector3.INF
	_watch_for = 0.0
	_hand.visible = false
	_draw_water(0.0)


# --- The thumb --------------------------------------------------------------------------------------------------------


## Out to sea, and quick.
func trail() -> Dictionary:
	return {"id": "stones", "path": across([[0.5, 0.74], [0.5, 0.42]]), "fast": 2.6} if _doing == "ready" and _asked.is_empty() and _flying.is_empty() else {}


func next_step() -> Dictionary:
	return step_of("throw", Callable(), {"id": "stones"}) if _doing == "ready" and _asked.is_empty() else {}


func touched(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		_down = true
		_pull = 0.0
		_trail = [[_clock, event.position]]
	elif event is InputEventScreenDrag and _down:
		_trail.append([_clock, event.position])
		_pull = maxf(_pull, event.position.y - (_trail[0][1] as Vector2).y)
		if _trail.size() > 40:
			_trail.pop_at(1)
	elif event is InputEventScreenTouch and _down:
		_down = false
		_trail.append([_clock, event.position])
		if not event.canceled:
			_asked = _read_thumb()


## What the last tenth of a second of the thumb asks for. Anything slow, short, sideways or downward is a fine way to
## drop a stone in, so there is no wrong one.
func _read_thumb() -> Dictionary:
	var last: Array = _trail[-1]
	var from := last
	for i in range(_trail.size() - 1, -1, -1):
		from = _trail[i]
		if last[0] - from[0] >= 0.10:
			break
	var by: Vector2 = last[1] - from[1]
	var speed := by.length() / maxf(last[0] - from[0], 0.03)
	if -by.y < 16.0 or speed < SLOW:
		return {"lob": true, "at": _water_under(last[1])}
	var side := atan2(by.x, -by.y)
	var power := pow(clampf(inverse_lerp(SLOW, FAST, speed), 0.0, 1.0), 0.75)
	return {"lob": false, "power": power, "flat": clampf(1.15 - absf(side) * 0.5, 0.5, 1.0) * lerpf(0.72, 1.0, power), "side": side}


## The water under a touch, near enough to lob a stone at.
func _water_under(at: Vector2) -> Vector3:
	var origin: Vector3 = game.view.project_ray_origin(at)
	var ray: Vector3 = game.view.project_ray_normal(at)
	var from := _stand()
	var p := from + _way(PLACES[_place].out) * 9.0
	if ray.y < -0.02:
		p = _water.transform.affine_inverse() * (origin - ray * origin.y / ray.y)
	var d := p - from
	var yaw := _in_lane(-wrapf(atan2(d.x, d.z) - PLACES[_place].out, -PI, PI))
	return from * Vector3(1, 0, 1) + _way(yaw) * clampf(Vector2(d.x, d.z).length(), 5.5, 13.0)


## An angle to the right of the view, kept to where the water is open. Returns it as the beach measures angles.
func _in_lane(right: float) -> float:
	var lane: Array = PLACES[_place].lane
	return PLACES[_place].out - clampf(right, -float(lane[0]), float(lane[1]))


func _stand() -> Vector3:
	return (game.ashore.shores[_place] as Shore).at(_spot)


# --- Every frame ------------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	_bring_crab(dt)
	if not _busy and (_water == null or not _water.visible):
		return
	if game.shore == null or game.shore.place != _place:
		_forget_friends()
		_clear()
		_busy = false
		_water.visible = false
		return
	if not _busy:  # Only a stone that came back, lying on the sand.
		return
	_clock += dt
	_water.visible = true
	if on:
		_person(dt)
		var far := 8.8 if _nearest() != Vector3.INF else 7.4
		if look_from.get("distance", far) != far:
			look_from = look_from.merged({"distance": far}, true)
	for each: Array in _later.duplicate():
		each[0] -= dt
		if each[0] <= 0.0:
			_later.erase(each)
			(each[1] as Callable).call()
	for each: Dictionary in _flying.duplicate():
		_fly(each, dt)
	_interest(dt)
	_draw_water(dt)
	_watch_for -= dt
	var leading := 0.0
	for each in _flying:
		if each.get("mine", false) and each.phase != "rest":
			leading = maxf(leading, (each.node.position - _stand()).length())
	var to := minf(leading * 0.05, 1.0) if not game.view.still else 0.0
	_drift = lerpf(_drift, to, 1.0 - exp(-dt * (1.6 if to > _drift else 0.7)))
	if not on and _friends.is_empty() and _ring.is_empty() and _drop.is_empty() and _fish_t < 0.0 and _leap_t < 0.0 and _gull_t < 0.0 and _later.is_empty() \
			and _flying.all(func(s: Dictionary) -> bool: return s.phase == "rest"):
		_busy = false
		_water.visible = not _flying.is_empty()


## While stones are being thrown it turns to look along the coast, out of the way of them. Then it comes back.
func _bring_crab(dt: float) -> void:
	if game.together.away.on():  # A friend's rests where it always does.
		return
	if on:
		game.ashore.near = move_toward(game.ashore.near, PLACES[_place].near, dt * 0.16)
	elif _crab_back:
		if game.mode != game.Mode.SHORE or game.shore == null or game.shore.place != _place or game.ashore.near >= NEAR:
			_crab_back = false
		else:
			game.ashore.near = move_toward(game.ashore.near, NEAR, dt * 0.16)


## Called by main.gd just before the crab moves: what it does with its eyes and its claw.
func pose_crab(crab: CrabModel) -> void:
	crab.lean = 0.0
	crab.stare = 1.0
	crab.wander = -1
	var at: Vector3 = game.person.global_position + Vector3(0, 1, 0)
	if _watch_for > 0.0 and _watch != Vector3.INF:
		at = _water.transform * _watch
	elif fmod(_clock, 17.0) > 9.0:
		at = _water.transform * (_stand() + _way(PLACES[_place].out) * 60.0)
	crab.look_at_point(at, 0.3)


# --- The person -------------------------------------------------------------------------------------------------------


## Six ways to stand, mirrored for the other hand: how the hips shift, how the chest bends and twists, where the hand with
## the stone is, the other hand, and the feet. Drawn as if the stone were in the hand at x below 0.
const POSES := {
	"ready": [Vector3(0, -0.01, 0), Vector3(0.03, -0.10, 0.02), Vector3(-0.36, 0.66, 0.20), Vector3(0.30, 0.50, 0.05), Vector3(-0.14, 0.09, -0.03), Vector3(0.13, 0.09, 0.05)],
	"wind": [Vector3(-0.03, -0.11, -0.09), Vector3(0.16, -0.72, 0.24), Vector3(-0.56, 0.72, -0.16), Vector3(0.34, 0.78, 0.30), Vector3(-0.17, 0.09, -0.17), Vector3(0.15, 0.09, 0.19)],
	"let": [Vector3(0.01, -0.13, 0.08), Vector3(0.20, 0.30, 0.22), Vector3(-0.48, 0.66, 0.36), Vector3(0.42, 0.66, -0.06), Vector3(-0.17, 0.10, -0.17), Vector3(0.15, 0.09, 0.19)],
	"past": [Vector3(0.03, -0.07, 0.10), Vector3(0.16, 0.86, 0.10), Vector3(-0.06, 0.96, 0.42), Vector3(0.44, 0.62, -0.18), Vector3(-0.15, 0.12, -0.18), Vector3(0.15, 0.09, 0.17)],
	"low": [Vector3(0, -0.06, -0.08), Vector3(0.10, -0.25, 0.06), Vector3(-0.36, 0.50, -0.26), Vector3(0.30, 0.62, 0.16), Vector3(-0.14, 0.09, -0.08), Vector3(0.14, 0.09, 0.10)],
	"lob": [Vector3(0, 0.0, 0.05), Vector3(-0.06, 0.20, 0.0), Vector3(-0.26, 1.04, 0.42), Vector3(0.33, 0.55, -0.05), Vector3(-0.14, 0.10, -0.08), Vector3(0.14, 0.09, 0.10)],
	"fetch": [Vector3(0, -0.05, -0.04), Vector3(0.12, 0.12, 0.05), Vector3(-0.25, 0.50, 0.02), Vector3(0.30, 0.50, 0.05), Vector3(-0.14, 0.09, -0.03), Vector3(0.13, 0.09, 0.05)],
}


func _person(dt: float) -> void:
	var person: PersonModel = game.person
	_t += dt
	var still: bool = game.view.still
	var to := "ready"
	var quick := 8.0
	match _doing:
		"ready":
			_wound = move_toward(_wound, 0.0, dt * 2.0)
			_toss -= dt
			if _down or not _asked.is_empty():
				_doing = "wind"
				_t = 0.0
		"wind":
			var lob: bool = _asked.get("lob", _pull < 14.0 and _trail.size() < 3)
			to = "low" if lob else "wind"
			quick = 11.0
			_wound = move_toward(_wound, 1.0, dt * 4.5)
			if not _asked.is_empty() and _wound > 0.75:
				_doing = "throw"
				_t = 0.0
				_aim = _asked_yaw()
			elif _asked.is_empty() and not _down:
				_doing = "ready"
		"throw":
			var lob: bool = _asked.get("lob", _aim_lob) if _hand.visible else _aim_lob
			to = "lob" if lob else ("let" if _t < 0.11 else "past")
			quick = 24.0 if _t < 0.2 else 9.0
			if _hand.visible and not _asked.is_empty() and _t >= 0.10:  # Asked again with nothing in the hand, it is for the next stone.
				_aim_lob = lob
				_let_go(_asked)
				_asked = {}
			if _t > 0.62:
				_doing = "fetch"
				_t = 0.0
		"fetch":
			to = "fetch"
			_wound = 0.0
			if _t > 0.34 and not _hand.visible:
				_new_stone()
			if _t > 0.42:
				_doing = "ready"
				_t = 0.0
				_toss = randf_range(6.0, 13.0)
	var facing: float = _aim if _doing == "throw" else PLACES[_place].out
	if still:
		to = "ready"
	_turn = lerp_angle(_turn, facing, 1.0 - exp(-dt * 7.0))
	person.rotation.y = _turn
	if _watch_for > 0.0 and _watch != Vector3.INF:
		person.look_at_point(_water.transform * _watch, 0.3)
	_hold(person, to, 1.0 - exp(-dt * quick), _pose, _turn)
	if _hand.visible:
		_carry_stone(person, still)


func _asked_yaw() -> float:
	if _asked.lob:
		var d: Vector3 = _asked.at - _stand()
		return atan2(d.x, d.z)
	return _in_lane(_asked.side * 0.42)


## Puts the body into the pose, over whatever the figure would do by itself. If its joints are ever called something
## else, the whole figure dips and turns instead.
func _hold(person: PersonModel, to: String, k: float, pose: Dictionary, turn: float) -> void:
	var want: Array = POSES[to]
	if pose.is_empty():
		pose.at = POSES.ready.duplicate()
	for i in want.size():
		pose.at[i] = (pose.at[i] as Vector3).lerp(want[i], k)
	if person.get("_hand") == null or not person.has_method("_bend"):
		person.rotation.y = turn + pose.at[1].y
		person.rotation.x = pose.at[1].x
		return
	var s: float = -PLACES[_place].side  # 1 is the hand the poses were drawn for.
	var flip := func(v: Vector3) -> Vector3: return Vector3(v.x * s, v.y, v.z)
	var twist := func(v: Vector3) -> Vector3: return Vector3(v.x, v.y * s, v.z * s)
	var main := 0 if s > 0.0 else 1
	person._hips = flip.call(pose.at[0])
	person._chest = twist.call(pose.at[1])
	person._nod = Vector3(-pose.at[1].x * 0.6, -pose.at[1].y * s * 0.75, -pose.at[1].z * s * 0.6)
	person._hand[main] = flip.call(pose.at[2])
	person._hand[1 - main] = flip.call(pose.at[3])
	person._foot[main] = flip.call(pose.at[4])
	person._foot[1 - main] = flip.call(pose.at[5])
	person._bend()
	person.rig.show_pose()


func _palm(person: PersonModel) -> Vector3:
	var side: float = PLACES[_place].side
	var at: Vector3 = person.hand(side) if person.has_method("hand") else person.global_transform * Vector3(0.36 * side, 0.7, 0.2)
	return _water.transform.affine_inverse() * (at + person.global_basis * Vector3(0.03 * side, 0.02, 0.10))


## The stone in the hand. Left alone for a while, the hand weighs it with a small toss.
func _carry_stone(person: PersonModel, still: bool) -> void:
	var up := 0.0
	var spin := 0.0
	if _doing == "ready" and _toss < 0.0 and not still:
		var t := -_toss / 0.55
		if t >= 1.0:
			_toss = randf_range(5.0, 12.0)
		else:
			up = 4.0 * t * (1.0 - t) * 0.26
			spin = t * TAU
	_hand.position = _palm(person) + Vector3(0, up, 0)
	var flat := 0.0 if _doing != "wind" and _doing != "throw" else 0.35
	_hand.basis = Basis(Vector3.UP, _turn + 0.4) * Basis(Vector3.RIGHT, spin + (0.0 if flat > 0.0 else -0.75))
	_hand.scale = Vector3.ONE * minf(1.2, _hand.scale.x + 0.12)


func _show_stone() -> void:
	_hand.mesh = _meshes[_kind]
	_hand.visible = true
	_hand.scale = Vector3.ONE * 0.05


## Another one, never like the last. Plate and glass are only found now and then.
func _new_stone() -> void:
	if _next.is_empty():
		_next = [0, 1, 2, 3, 4, 0, 1, 2, 3]
		_next.append([StonesModels.PLATE, StonesModels.GLASS][randi() % 2])
		_next.shuffle()
	var i := 0
	while i < _next.size() - 1 and _next[i] == _kind:
		i += 1
	if _next[i] == _kind:
		_next[i] = (_kind + 1) % 5
	_kind = _next.pop_at(i)
	kept().stone = _kind
	_show_stone()


# --- A stone on its way -----------------------------------------------------------------------------------------------


func _let_go(how: Dictionary) -> void:
	_hand.visible = false
	how = how.duplicate()
	how.merge({"aim": _aim, "seed": randi() % 1000000, "what": _choose(how)})
	var beside := _beside_mine() if not how.lob and how.what == "" and not _is_happening() else {}
	var stone := _throw(_palm(game.person), _kind, how, "me")
	if not beside.is_empty():
		how.leap = _between(stone, beside)
		_leaps(how.leap)
	share(_as_told(how))


func _throw(from: Vector3, kind: int, how: Dictionary, by: String) -> Dictionary:
	_flying = _flying.filter(func(s: Dictionary) -> bool: return is_instance_valid(s.node))
	sound("cloth", 0.25, 1.7)
	var stone := _stone_at(from, kind)
	stone.merge({"mine": by == "me", "by": by, "what": how.what, "since": _clock, "turn": how.aim, "lob": how.lob}, true)
	if how.lob:
		stone.hops = [_hop(from, how.at, 1.5, 0.95 + from.distance_to(how.at) * 0.018)]
		return stone
	stone.hops = _skim(from, how.aim, how.power, how.flat, how.what == "beyond", how.seed)
	stone.skips = stone.hops.size() - 1
	if how.what == "gull":
		_send_gull(stone)
	return stone


func _stone_at(from: Vector3, kind: int) -> Dictionary:
	var node: MeshInstance3D = game.look.put_mesh(_meshes[kind], _water, from, false)
	var stone := {"node": node, "kind": kind, "i": 0, "t": 0.0, "phase": "fly", "hops": [], "skips": 0, "spin": randf() * TAU, "lob": false, "what": "", "tilt": randf_range(-0.16, 0.16)}
	_flying.append(stone)
	return stone


static func _hop(from: Vector3, to: Vector3, high: float, seconds: float) -> Dictionary:
	return {"from": from, "to": to, "high": high, "seconds": seconds}


## The whole way of a skimming stone: down from the hand, then lower and shorter each time as it loses its speed. It
## bends a little to one side at the end, as they do.
func _skim(from: Vector3, yaw: float, power: float, flat: float, beyond: bool, number := 0) -> Array:
	var chance := RandomNumberGenerator.new()  # The same hops on every phone.
	chance.seed = number
	var count := clampi(roundi(lerpf(1.6, 10.8, power * flat) + chance.randf_range(-0.9, 1.5)), 2, 12)
	var hops := []
	var speed := lerpf(10.5, 18.0, power)
	var first := lerpf(0.50, 0.62, power)
	var at := Vector3(from.x, 0, from.z)
	var next := at + _way(yaw) * speed * first
	hops.append(_hop(from, next, lerpf(0.34, 0.06, flat), first))
	at = next
	var seconds := lerpf(0.42, 0.52, power) * lerpf(1.1, 0.94, flat)
	var curl := chance.randf_range(0.006, 0.016) * (1.0 if chance.randf() < 0.5 else -1.0)
	for i in count - 1:
		var uneven := chance.randf_range(0.90, 1.10)
		var t := maxf(seconds * uneven, 0.10)
		yaw = _kept_in(yaw + curl * i)
		next = at + _way(yaw) * speed * t
		hops.append(_hop(at, next, FALL * t * t / 8.0, t))
		at = next
		speed *= 0.93
		seconds *= 0.865
	if beyond:
		hops = hops.slice(0, 7)
		at = hops[-1].to
		speed = 21.0
		var lane: Array = PLACES[_place].lane
		var clear: float = PLACES[_place].out + (0.09 if lane[0] > lane[1] else -0.09)
		for i in 17:
			var t := chance.randf_range(0.36, 0.46)
			yaw = lerpf(yaw, clear, 0.25)
			next = at + _way(yaw) * speed * t
			hops.append(_hop(at, next, FALL * t * t / 8.0, t))
			at = next
	return hops


func _kept_in(yaw: float) -> float:
	return _in_lane(PLACES[_place].out - yaw)


## How much larger things far out are drawn, so that they can still be made out on a phone.
func _larger(at: Vector3) -> float:
	return 1.0 + maxf(0.0, at.distance_to(_stand()) - 6.0) * 0.042


func _fly(stone: Dictionary, dt: float) -> void:
	var node: MeshInstance3D = stone.node
	stone.t += dt
	if stone.phase == "rest":
		return
	var still: bool = game.view.still
	if stone.phase == "fly":
		var hop: Dictionary = stone.hops[stone.i]
		while stone.t >= hop.seconds:
			stone.t -= hop.seconds
			stone.i += 1
			if _lands(stone, hop.to):
				return
			hop = stone.hops[stone.i]
		var k: float = stone.t / hop.seconds
		var p: Vector3 = hop.from.lerp(hop.to, k)
		if stone.i == 0 and not stone.get("back", false):
			p.y = lerpf(hop.from.y, 0.03, k * k if not stone.lob else k)
		p.y += 4.0 * k * (1.0 - k) * hop.high + 0.03
		node.position = p
		stone.spin += dt * (17.0 if not stone.lob else 7.0)
	elif stone.phase == "glide":
		var k := minf(stone.t / stone.glide, 1.0)
		node.position = (stone.from as Vector3).lerp(stone.to, 1.0 - (1.0 - k) * (1.0 - k)) + Vector3(0, 0.03 - 0.05 * k, 0)
		stone.spin += dt * 17.0 * (1.0 - 0.8 * k)
		stone.trail -= dt
		if stone.trail <= 0.0 and k < 0.8:
			stone.trail = 0.13
			_add_ring(node.position, 0.55, 1.1, 0.7)
		if k >= 1.0:
			stone.phase = "sink"
			stone.t = 0.0
			_plop(stone, node.position, 0.72)
	elif stone.phase == "sink":
		node.position.y -= dt * 1.3
		if stone.t > 0.5:
			_gone(stone)
			return
	elif stone.phase == "roll":
		_roll(stone)
		return
	var tilt := Basis(Vector3.RIGHT, -0.16) * Basis(Vector3.BACK, stone.tilt)
	if stone.lob:
		tilt = Basis(Vector3.RIGHT, stone.spin)
		node.basis = Basis(Vector3.UP, stone.get("turn", _turn)) * tilt
	else:
		node.basis = Basis(Vector3.UP, stone.get("turn", _turn)) * tilt * Basis(Vector3.UP, stone.spin)
	node.scale = Vector3.ONE * _larger(node.position) * 1.15
	node.visible = not still
	if stone.get("mine", false):
		_look(node.position, 1.6)


## It has come down on the water. Returns whether that was the last time.
func _lands(stone: Dictionary, at: Vector3) -> bool:
	var i: int = stone.i - 1
	var last: bool = stone.i >= stone.hops.size()
	at.y = 0.0
	if stone.get("back", false) and last:
		stone.phase = "roll"
		stone.t = 0.0
		return true
	if not last:
		_touch(stone, at, i)
		return false
	if stone.lob:
		stone.phase = "sink"
		stone.t = 0.0
		_plop(stone, at, 1.0)
		return true
	if stone.what == "beyond":
		_far_splash(at)
		_gone(stone)
		return true
	_touch(stone, at, i)
	var hop: Dictionary = stone.hops[-1]
	var way: Vector3 = (hop.to - hop.from) * Vector3(1, 0, 1)
	stone.phase = "glide"
	stone.t = 0.0
	stone.from = at
	stone.glide = 0.85
	stone.to = at + way.normalized() * clampf(way.length() * 1.1, 1.4, 3.2)
	stone.trail = 0.10
	return true


## One skip: a ring, a few drops thrown on ahead, and a note a little higher and softer than the one before.
func _touch(stone: Dictionary, at: Vector3, i: int) -> void:
	var soft := pow(0.86, i)
	var big := _larger(at)
	_add_ring(at, (1.25 + 0.5 * soft) * sqrt(big), 2.8 if i < 9 else 1.6, big)
	var hop: Dictionary = stone.hops[mini(i, stone.hops.size() - 1)]
	var way: Vector3 = ((hop.to - hop.from) * Vector3(1, 0, 1)).normalized()
	if not game.view.still:
		for d in 5 if i < 7 else 3:
			var out := way * randf_range(1.2, 3.2) + Vector3(way.z, 0, -way.x) * randf_range(-1.3, 1.3)
			_add_drop(at, out * sqrt(big) + Vector3(0, randf_range(1.5, 2.9) * sqrt(big), 0), randf_range(0.045, 0.085) * (0.55 + 0.45 * soft) * big)
	if stone.get("back", false):
		i = maxi(0, 7 - i)
		soft = pow(0.86, i)
	if stone.what == "beyond" and i > 9:
		soft *= 0.5
	if stone.get("by", "me") != "me":  # A third over the player's own, so that two together are in tune.
		i += 2
	var pitch := pow(2.0, (12.0 + NOTES[mini(i, NOTES.size() - 1)]) / 12.0)
	if game.sound.has("skip"):
		sound("skip", 0.65 * soft, 0.95 + 0.05 * i)
	else:
		sound("water", 0.42 * soft, 1.9 + 0.10 * i)
	sound("note", 0.34 * soft, pitch)


## In it goes: a wide ring, a crown of drops and one that jumps straight up after it.
func _plop(stone: Dictionary, at: Vector3, size: float) -> void:
	at.y = 0.0
	var big := _larger(at)
	_add_ring(at, 2.6 * size * sqrt(big), 3.6, 1.35 * big)
	_later.append([0.28, func() -> void: _add_ring(at, 1.7 * size * sqrt(big), 3.0, big)])
	if not game.view.still:
		for i in 9:
			var a := i * TAU / 9.0 + randf_range(-0.2, 0.2)
			_add_drop(at, (Vector3(cos(a), 0, sin(a)) * randf_range(0.9, 1.5) + Vector3(0, randf_range(2.2, 3.2), 0)) * size * sqrt(big), randf_range(0.05, 0.09) * size * big)
		_later.append([0.12, func() -> void:
			for i in 3:
				_add_drop(at, Vector3(0, (4.3 - i * 0.7) * size * sqrt(big), 0), (0.075 + 0.028 * i) * size * big)])
	if game.sound.has("plop"):
		sound("plop", 0.85 * size, 1.15 - 0.2 * size)
	else:
		sound("water", 0.75 * size, 0.62)
		sound("tap", 0.35 * size, 0.55)
	_look(at, 2.4)
	match stone.what:
		"fish":
			_later.append([1.5, _send_fish.bind(at)])
		"crab":
			_later.append([1.1, _send_claw])
		"back":
			_later.append([2.0, _send_back.bind(at, stone.get("by", "me"))])


func _gone(stone: Dictionary) -> void:
	stone.node.queue_free()
	_flying.erase(stone)


# --- Rings and drops --------------------------------------------------------------------------------------------------


func _add_ring(at: Vector3, wide: float, seconds: float, thick: float) -> void:
	if _ring.size() >= RINGS:
		_ring.pop_front()
	_ring.append({"at": Vector3(at.x, 0.0, at.z), "t": 0.0, "seconds": seconds, "wide": wide, "thick": thick, "own": randf()})


func _add_drop(at: Vector3, v: Vector3, size: float) -> void:
	if _drop.size() >= DROPS:
		_drop.pop_front()
	_drop.append({"at": Vector3(at.x, 0.03, at.z), "v": v, "size": size})


func _draw_water(dt: float) -> void:
	var look: Look = game.look
	for paint in _paint:
		paint.set_shader_parameter("dark", smoothstep(0.35, 0.9, look.night))
		paint.set_shader_parameter("gold", look._dusk)
	var still: bool = game.view.still
	var rings := _rings.multimesh
	for each in _ring:
		each.t += dt
	_ring = _ring.filter(func(r: Dictionary) -> bool: return r.t < r.seconds)
	rings.visible_instance_count = _ring.size()
	for i in _ring.size():
		var r := _ring[i]
		var age: float = r.t / r.seconds
		var wide: float = r.wide
		var thick: float = r.thick
		if still:  # They do not spread. They come and go where they are.
			thick *= sin(age * PI)
			age = 0.45
		rings.set_instance_transform(i, Transform3D(Basis(), r.at))
		rings.set_instance_custom_data(i, Color(age, r.own, wide, thick))
	var drops := _drops.multimesh
	for each in _drop:
		each.v.y -= 9.8 * dt
		each.at += each.v * dt
	_drop = _drop.filter(func(d: Dictionary) -> bool: return d.at.y > -d.size)
	drops.visible_instance_count = _drop.size()
	for i in _drop.size():
		var d := _drop[i]
		var tall := 1.0 + minf(absf(d.v.y) * 0.12, 0.7)
		drops.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(1, tall, 1) * d.size), d.at))


# --- Now and then -----------------------------------------------------------------------------------------------------


func _look(at: Vector3, seconds: float) -> void:
	_watch = at
	_watch_for = seconds


## Whether anybody takes an interest in this one. About one throw in nine, and never the same twice running.
func _choose(how: Dictionary) -> String:
	_since += 1
	if _since < 4 or randf() > 0.17 or _is_happening():
		return ""
	var open := HAPPENINGS.duplicate()
	if how.lob:
		open.erase("gull")
	elif how.power > 0.8 and how.flat > 0.85:
		open.append("beyond")
	if PLACES[_place].get("claw") == null or game.together.away.on():
		open.erase("crab")
	if game.look.night > 0.5:
		open.erase("gull")
	open.erase(kept().get("last", ""))
	var what: String = open[randi() % open.size()]
	_since = 0
	kept().last = what
	return what


func _is_happening() -> bool:
	return _fish_t >= 0.0 or _leap_t >= 0.0 or _claw_t >= 0.0 or _gull_t >= 0.0 or not _later.is_empty() \
			or _flying.any(func(s: Dictionary) -> bool: return s.what != "" and s.phase != "rest")


func _interest(dt: float) -> void:
	if _fish_t >= 0.0:
		_fish_looks(dt)
	if _leap_t >= 0.0:
		_fish_leaps(dt)
	if _claw_t >= 0.0:
		_claw_taps(dt)
	if _gull_t >= 0.0:
		_gull_chases(dt)


## A fish comes up where the stone went down, looks after it, looks at you, and goes to see.
func _send_fish(at: Vector3) -> void:
	_fish_t = 0.0
	_fish.position = at
	_fish_size = 1.5 * _larger(at)
	_add_ring(at, 1.5 * _fish_size, 3.0, _fish_size)


func _fish_looks(dt: float) -> void:
	var was := _fish_t
	_fish_t += dt
	var t := _fish_t
	var to_us := atan2(_stand().x - _fish.position.x, _stand().z - _fish.position.z)
	var up := smoothstep(0.0, 0.7, t) * (1.0 - smoothstep(5.2, 5.9, t))
	var turn := to_us + 0.95 * (smoothstep(1.0, 1.4, t) - 2.0 * smoothstep(2.0, 2.5, t) + smoothstep(3.2, 3.6, t))
	var nod := 0.55 * smoothstep(0.6, 1.0, t) * (1.0 - smoothstep(3.1, 3.5, t))
	_fish.visible = t < 6.1
	_fish.basis = Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, nod) * Basis.from_scale(Vector3.ONE * _fish_size)
	if game.view.still:
		_fish.scale *= maxf(0.001, up)
		up = 1.0
	_fish.position.y = lerpf(-0.75, 0.06 + 0.03 * sin(t * 2.3), up) * _fish_size
	_look(_fish.position + Vector3(0, 0.3, 0), 1.0)
	if was < 0.35 and t >= 0.35:
		sound("bubble", 0.5, 1.0)
		sound("water", 0.3, 1.2)
	if was < 5.5 and t >= 5.5:
		_add_ring(_fish.position, 1.8 * _fish_size, 3.2, _fish_size)
		sound("water", 0.35, 0.9)
	if t >= 6.1:
		_fish_t = -1.0


## The crab has been watching. It lifts a claw, thinks, and touches the water with the very tip.
func _send_claw() -> void:
	if on:
		_claw_t = 0.0
		_claw_hit = false


## The one on this side goes up, and then the whole crab bends down with it until it is wet.
func _claw_taps(dt: float) -> void:
	_claw_t += dt
	var t := _claw_t
	var crab: CrabModel = game.crab
	crab.tap_side = 1
	crab.tap_claw = 0.34 * smoothstep(0.0, 1.3, t) * (1.0 - smoothstep(1.9, 2.5, t))
	crab.settling = 5.0 if t < 3.2 else 1.6
	crab.sit = 0.98 if t > 1.9 and t < 3.0 else 0.0
	var tip: Array = PLACES[_place].claw
	var at := Vector3(tip[0], 0, tip[1])
	_look(at + Vector3(0, 6.0 * crab.tap_claw, 0), 0.8)
	if t >= 2.55 and not _claw_hit:
		_claw_hit = true
		_plop({"what": ""}, at, 1.0)
	if t >= 5.0:
		_claw_t = -1.0
		_claw_rests()


func _claw_rests() -> void:
	game.crab.tap_claw = 0.0
	game.crab.sit = 0.0
	game.crab.settling = 0.7


## A stone comes skimming in from out there, runs up the sand and lies down at your feet.
func _send_back(at: Vector3, by := "me") -> void:
	if by != "me" and not _friends.has(by):
		return
	for each: Dictionary in _flying.duplicate():
		if each.phase == "rest":
			_gone(each)
	var stand := _stand() if by == "me" else (game.shore as Shore).at(_friends[by].tile)
	var here: Dictionary = PLACES[_place]
	var ahead := _way(here.out)
	var right := Vector3(-ahead.z, 0, ahead.x)
	var to: Vector3 = stand + right * -float(here.side) * 0.75 + ahead * 0.05
	var far := _way(_kept_in(atan2(at.x - stand.x, at.z - stand.z))) * 46.0 + stand * Vector3(1, 0, 1)
	var edge := to + (far - to).normalized() * 1.1
	var stone := _stone_at(far, (_kind + 2 + randi() % 2) % 5)
	stone.back = true
	stone.mine = false
	stone.by = by
	stone.end = to
	stone.edge = edge
	var spots := [0.0, 0.21, 0.40, 0.565, 0.70, 0.81, 0.90, 1.0]
	for i in spots.size() - 1:
		var a := far.lerp(edge * Vector3(1, 0, 1), spots[i])
		var b := far.lerp(edge * Vector3(1, 0, 1), spots[i + 1])
		var t := a.distance_to(b) / lerpf(16.0, 10.0, spots[i])
		stone.hops.append(_hop(a, b, FALL * t * t / 8.0, t))
	_body(by).be_amazed(2.5)


## Up the sand on its edge, a wobble, and down flat.
func _roll(stone: Dictionary) -> void:
	var node: MeshInstance3D = stone.node
	var k := clampf(stone.t / 1.05, 0.0, 1.0)
	var ease_out := 1.0 - (1.0 - k) * (1.0 - k)
	var p: Vector3 = (stone.edge as Vector3).lerp(stone.end, ease_out)
	var ground: float = stone.end.y
	var fall := smoothstep(0.62, 1.0, k)
	p.y = ground * smoothstep(0.0, 0.25, k) + lerpf(0.14, 0.045, fall)
	var way: Vector3 = stone.end - stone.edge
	node.position = p
	node.basis = Basis(Vector3.UP, atan2(way.x, way.z)) * Basis(Vector3.BACK, (PI * 0.5 + 0.12 * sin(k * 19.0) * k) * (1.0 - fall)) * Basis(Vector3.UP, -ease_out * way.length() / 0.14)
	node.scale = Vector3.ONE * 1.1
	node.visible = true
	_look(p, 1.4)
	if stone.t >= 1.05:
		stone.phase = "rest"
		sound("tap", 0.4, 1.3)
		_body(stone.by).be_glad(2.0)


## It takes the stone for something better, and follows it low over the water as long as there is hope.
func _send_gull(stone: Dictionary) -> void:
	_gull_t = 0.0
	_gull_after = stone
	var here: Dictionary = PLACES[_place]
	var ahead := _way(here.out)
	var right := Vector3(-ahead.z, 0, ahead.x)
	_gull_from = _stand() + right * -float(here.side) * 5.5 - ahead * 1.0 + Vector3(0, 4.6, 0)
	_gull.position = _gull_from
	_gull.visible = true
	_gull_to = stone.hops[-1].to


func _gull_chases(dt: float) -> void:
	_gull_t += dt
	var was := _gull.position
	var there: Vector3 = _gull_to
	if is_instance_valid(_gull_after.get("node")) and _gull_after.phase in ["fly", "glide"]:
		there = _gull_after.node.position
	var chase := 3.0
	var big := _larger(was)
	if _gull_t < chase:
		var goal := there + (was - there).normalized() * 1.6 + Vector3(0, 0.9 * big, 0)
		_gull.position = was.lerp(goal, 1.0 - exp(-dt * lerpf(0.9, 3.2, smoothstep(0.0, 1.4, _gull_t))))
	else:  # Not food. Up and away, as if that had been the idea.
		var here: Dictionary = PLACES[_place]
		var way := _way(here.out + 0.55 * float(here.side))
		var k := smoothstep(0.0, 1.6, _gull_t - chase)
		_gull.position = was + (way * lerpf(3.0, 11.0, k) + Vector3(0, 5.2 * k, 0)) * dt
	var v := (_gull.position - was) / maxf(dt, 0.001)
	if Vector2(v.x, v.z).length() > 0.3:
		_gull.rotation.y = lerp_angle(_gull.rotation.y, atan2(v.x, v.z), 1.0 - exp(-dt * 6.0))
	_gull.rotation.x = lerpf(_gull.rotation.x, 0.22 + clampf(-v.y * 0.05, -0.4, 0.4), 1.0 - exp(-dt * 5.0))
	_gull.scale = Vector3.ONE * big * 1.3
	var flap := sin(_gull_t * 11.0) * (0.62 if fmod(_gull_t, 2.3) < 1.5 else 0.12)
	_gull.get_child(1).rotation.z = -flap - 0.08
	_gull.get_child(2).rotation.z = flap + 0.08
	if _gull_t > 9.0:
		_gull.visible = false
		_gull_t = -1.0


## So good a one that it leaves. Much later, something very small and very far away.
func _far_splash(at: Vector3) -> void:
	_look(at, 4.0)
	_later.append([1.3, func() -> void:  # Seen before it is heard, as things that far off are.
		var big := _larger(at)
		_add_ring(at, 6.0, 4.0, 1.6 * big)
		for i in 4:
			_add_drop(at, Vector3(randf_range(-0.6, 0.6), 9.0 - i * 1.4, 0), (0.10 + 0.03 * i) * big)
		sound("water", 0.10, 1.4)
		sound("note", 0.16, 4.0)])


# --- Friends beside each other ----------------------------------------------------------------------------------------


func _body(by: String) -> PersonModel:
	return game.together.company.body(by) if by == "me" or game.together.company.people.has(by) else game.person


func _as_told(how: Dictionary) -> Dictionary:
	var out := {"k": _kind, "h": how.what}
	if how.lob:
		out.at = [snappedf(how.at.x, 0.01), snappedf(how.at.z, 0.01)]
	else:
		out.merge({"a": snappedf(how.aim, 0.001), "p": snappedf(how.power, 0.001), "f": snappedf(how.flat, 0.001), "s": how.seed})
	if how.has("leap"):
		out.m = [snappedf(how.leap.x, 0.01), snappedf(how.leap.z, 0.01)]
	return out


func heard(id: String, with: Dictionary) -> void:
	if not _friends.has(id):
		return
	var how := {"kind": clampi(Friends.whole(with.get("k")), 0, StonesModels.KINDS - 1), "what": with.h if with.get("h") is String and with.h in HAPPENINGS + ["beyond"] else ""}
	if with.has("at"):
		if not Friends.is_point(with.at, 2):
			return
		var far := Vector3(with.at[0], 0, with.at[1]) - _stand()
		how.merge({"lob": true, "at": _stand() + far.limit_length(18.0) * Vector3(1, 0, 1) - Vector3(0, _stand().y, 0)})
		how.aim = atan2(far.x, far.z)
	else:
		how.merge({"lob": false, "aim": _kept_in(clampf(Friends.number(with.get("a")), -TAU, TAU)), "power": clampf(Friends.number(with.get("p")), 0.0, 1.0), "flat": clampf(Friends.number(with.get("f"), 1.0), 0.5, 1.0), "seed": Friends.whole(with.get("s"))})
	if Friends.is_point(with.get("m"), 2):
		how.leap = Vector3(clampf(with.m[0], -90.0, 90.0), 0, clampf(with.m[1], -90.0, 90.0))
	_friends[id].asked = how


func joined(id: String) -> void:
	if game.shore == null or not PLACES.has(game.shore.place) or _friends.has(id):
		return
	_open(game.shore)
	if not on:
		_spot = _tile(_place, "stand")
	_friends[id] = {"doing": "ready", "t": 0.0, "asked": {}, "turn": PLACES[_place].out, "pose": {}, "here": false, "tile": Vector2i.ZERO, "hand": game.look.put_mesh(_meshes[0], _water, Vector3.ZERO, false)}


func left_by(id: String) -> void:
	if _friends.has(id):
		if is_instance_valid(_friends[id].hand):
			_friends[id].hand.queue_free()
		_friends.erase(id)


func _forget_friends() -> void:
	for id: String in _friends.keys():
		left_by(id)


## How a friend stands and throws, over what their figure would do by itself. Told after it has moved this frame.
func beside(id: String, guest: Company.Guest, dt: float) -> void:
	if not _friends.has(id) or game.shore == null or game.shore.place != _place:
		return
	var one: Dictionary = _friends[id]
	var seen: bool = guest.person.visible and not guest.down and not guest.walker.is_walking()
	one.hand.visible = seen and one.doing != "thrown"
	one.here = seen
	if not seen:
		return
	one.tile = guest.walker.tile
	one.t += dt
	var to := "ready"
	var quick := 8.0
	match one.doing:
		"ready":
			if not one.asked.is_empty():
				one.doing = "wind"
				one.t = 0.0
		"wind":
			to = "low" if one.asked.lob else "wind"
			quick = 13.0
			if one.t > 0.20:
				one.hand.visible = false
				one.lob = one.asked.lob
				_throw(_palm(guest.person), one.asked.kind, one.asked, id)
				if one.asked.has("leap") and not _is_happening():
					_leaps(one.asked.leap)
				one.aim = one.asked.aim
				one.asked = {}
				one.doing = "thrown"
				one.t = 0.0
		"thrown":
			to = "lob" if one.lob else ("let" if one.t < 0.11 else "past")
			quick = 24.0 if one.t < 0.2 else 9.0
			if one.t > 0.75:
				one.doing = "ready"
				one.hand.mesh = _meshes[randi() % 5]
	if game.view.still:
		to = "ready"
	one.turn = lerp_angle(one.turn, one.aim if one.doing == "thrown" else PLACES[_place].out, 1.0 - exp(-dt * 7.0))
	guest.person.rotation.y = one.turn
	_hold(guest.person, to, 1.0 - exp(-dt * quick), one.pose, one.turn)
	one.hand.position = _palm(guest.person)
	one.hand.basis = Basis(Vector3.UP, one.turn + 0.4) * Basis(Vector3.RIGHT, -0.75)


## A friend's stone that went out just before the player's own.
func _beside_mine() -> Dictionary:
	for s in _flying:
		if s.get("by", "me") != "me" and not s.lob and s.phase == "fly" and s.what == "" and _clock - float(s.get("since", -9.0)) < TOGETHER:
			return s
	return {}


## Between the two of them, a little further out than either has come down yet.
func _between(a: Dictionary, b: Dictionary) -> Vector3:
	var i := mini(mini(a.hops.size(), b.hops.size()) - 1, 3)
	return ((a.hops[i].to + b.hops[i].to) * 0.5) * Vector3(1, 0, 1)


## Two stones side by side, and a fish goes over between them.
func _leaps(at: Vector3) -> void:
	_leap_t = 0.0
	_leap_at = at
	_fish_size = 1.5 * _larger(at)


func _fish_leaps(dt: float) -> void:
	var was := _leap_t
	_leap_t += dt
	var t := _leap_t - 0.8  # The stones get there first.
	if t < 0.0:
		return
	var way := _way(PLACES[_place].out + 1.2)
	var k := clampf(t / LEAP, 0.0, 1.0)
	_fish.visible = k < 1.0
	_fish.position = _leap_at + way * lerpf(-1.1, 1.1, k) * _fish_size + Vector3(0, (4.0 * k * (1.0 - k) * 1.5 - 0.35) * _fish_size, 0)
	_fish.basis = Basis(Vector3.UP, atan2(way.x, way.z)) * Basis(Vector3.RIGHT, lerpf(-0.9, 0.9, k)) * Basis.from_scale(Vector3.ONE * _fish_size)
	_look(_fish.position, 1.2)
	for edge: float in [0.08, 0.92]:
		if was - 0.8 < edge * LEAP and t >= edge * LEAP:
			var there := _leap_at + way * lerpf(-1.1, 1.1, edge) * _fish_size
			_add_ring(there, 1.7 * _fish_size, 3.0, _fish_size)
			for i in 5:
				_add_drop(there, Vector3(randf_range(-0.8, 0.8), randf_range(1.6, 3.0), randf_range(-0.8, 0.8)), 0.07 * _fish_size)
			sound("plop" if game.sound.has("plop") else "water", 0.5, 1.2)
	if k >= 1.0:
		_leap_t = -1.0
