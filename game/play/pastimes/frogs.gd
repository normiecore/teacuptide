extends Pastime
## The four stone frogs round the Green Pool. Water from the fig tree's roots reaches the first, and each spits it wherever
## it is turned to look. A touch turns one a step. Turned to look at each other they pass the water along, and the last can
## fill a stone bowl. The bowl goes down, the pool goes down after it, and there is a way across the bottom to an arch
## beside the fall. Nothing here can go wrong: every way round does something, and the water always comes back.
## Kept with the home: `aims`, which way each looks, `open`, once the pool has been down, and `high`, while it is up again.

const STAND := [Vector2i(11, -6), Vector2i(5, -5), Vector2i(10, -5), Vector2i(4, -6)]
const BY_BOWL := Vector2i(3, -7)
const BY_DOOR := Vector2i(5, -13)
const FALL_FOOT := Vector3(0.0, 0.2, -20.9)
const SEAT := Vector3(0.45, -0.42, -21.22)  ## Behind the fall.
const NOTES := [0, 4, 7, 12, 16]
const LINK := 2  ## The third way each can look is at the next.
const SECONDS := 6.5  ## For the pool to go down.

var words: Dictionary
var pool: Shore
var _frogs: Array[Node3D] = []
var _bowl: MeshInstance3D
var _streams: Array[MeshInstance3D] = []
var _aims := [0, 0, 0, 0]
var _grown := [0.0, 0.0, 0.0, 0.0]
var _gone := [0.0, 0.0, 0.0, 0.0]
var _late := [0.0, 0.0, 0.0, 0.0]  ## How long each has had water in it before it spits.
var _shown_aim := [-1, -1, -1, -1]  ## What the arc of each was drawn for.
var _drawn_low := -1.0
var _turning := [0.0, 0.0, 0.0, 0.0]
var _hop := [0.0, 0.0, 0.0, 0.0]
var _fill := 0.0
var _low := 0.0
var _run := 0
var _busy := false
var _behind := false
var _near := 0.1
var _idle := 0.0
var _said := {}
var _open := false  ## Whether the land and the sea leave room for the pool just now.


func build() -> void:
	words = game.words.frogs
	var river: Shore = game.ashore.shores.get("river_mouth")
	if river == null or river.inland == null:
		return
	pool = river.inland
	var m := MeshKit.new(151)
	FrogModels.frog(m)
	var body := m.mesh()
	for i in 4:
		var node := Node3D.new()
		node.position = foot(i)
		pool.add_child(node)
		_quiet(game.look.put_mesh(body, node))
		_frogs.append(node)
		river.details.append(node)
		var arc := MeshInstance3D.new()
		var paint := ShaderMaterial.new()
		paint.shader = load("res://look/shaders/stream.gdshader")
		arc.material_override = paint
		arc.visible = false
		pool.add_child(_quiet(arc))
		_streams.append(arc)
	var b := MeshKit.new(152)
	FrogModels.bowl(b)
	_bowl = _quiet(game.look.put(b, pool))
	river.details.append(_bowl)


static func _quiet(node: MeshInstance3D) -> MeshInstance3D:
	node.set_meta("no_shadow", true)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


static func foot(i: int) -> Vector3:
	return Vector3(FrogModels.PLACES[i][0], FrogModels.TOP, FrogModels.PLACES[i][1])


## As it was left, without any of it being shown happening.
func begin() -> void:
	if pool == null:
		return
	_run += 1
	_busy = false
	_said = {}
	var aims: Array = kept().get("aims", [])
	for i in 4:
		_aims[i] = clampi(int(aims[i]), 0, LINK) if i < aims.size() else 0
		_turning[i] = 0.0
		_hop[i] = 0.0
		_frogs[i].rotation.y = _way(i)
		_frogs[i].scale = Vector3.ONE
	for i in 4:
		_grown[i] = 1.0 if _fed(i) else 0.0
		_gone[i] = 0.0
		_late[i] = 0.0
	settle()


func is_low() -> bool:
	return bool(kept().get("open", false)) and not bool(kept().get("high", false))


func settle() -> void:
	_low = 1.0 if is_low() else 0.0
	_fill = _low
	_place_water()


func _place_water() -> void:
	pool.set_pool(_low)
	var stands := _low >= 1.0
	if Shore.raised.is_empty() == stands:
		Shore.raised = FrogModels.WAY.duplicate() if stands else {}
		if stands:
			Shore.raised[FrogModels.BEHIND] = -0.68
		(pool.get_parent() as Shore)._find_cut_off()
	_bowl.position = Vector3(FrogModels.BOWL.x, FrogModels.BOWL.y + lerpf(FrogModels.BOWL_HIGH, FrogModels.BOWL_LOW, smoothstep(0.0, 0.25, _low)), FrogModels.BOWL.z)


# --- Where the water goes ---------------------------------------------------------------------------------------------


## Where each can spit, in the order it turns.
func target(i: int, aim: int) -> Vector3:
	var wet := Shore.pool_at()
	if aim == LINK:
		return foot(i + 1) + FrogModels.HEAD if i < 3 else _bowl.position + Vector3(0, -0.12, 0)
	return [[Vector3(1.75, wet, -15.9), Vector3(2.45, 0.50, -17.25)], [Vector3(-0.35, wet, -14.6), Vector3(-2.35, wet + 0.03, -13.6)],
		[Vector3(0.55, Shore.POOL_AT, -10.5), Vector3(5.45, 2.24, -11.35)], [Vector3(-2.35, wet, -16.9), Vector3(-5.35, 1.75, -15.55)]][i][aim]


func _way(i: int) -> float:
	var to := target(i, _aims[i]) - foot(i)
	return atan2(to.x, to.z)


## Whether water reaches it: the first always has some, the others only from the one before.
func _fed(i: int) -> bool:
	return i == 0 or _aims[i - 1] == LINK and _full(i - 1)


func _full(i: int) -> bool:
	return _grown[i] >= 1.0 and _gone[i] <= 0.0


func _draw_arc(i: int) -> void:
	_shown_aim[i] = _aims[i]
	_streams[i].mesh = _arc(foot(i) + Basis(Vector3.UP, _way(i)) * FrogModels.MOUTH, target(i, _aims[i]))


static func _arc(from: Vector3, to: Vector3) -> ArrayMesh:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var far := Vector2(to.x - from.x, to.z - from.z).length()
	var high := 0.35 + 0.20 * far
	var on := func(k: float) -> Vector3: return from.lerp(to, k) + Vector3(0, high * 4.0 * k * (1.0 - k), 0)
	var steps := 18
	for j in steps + 1:
		var k := float(j) / steps
		var way: Vector3 = (on.call(k + 0.01) - on.call(k - 0.01)).normalized()
		var side := way.cross(Vector3.UP).normalized()
		var up := side.cross(way)
		for n in 6:
			var a := n * TAU / 5.0
			var out := side * cos(a) + up * sin(a)
			points.append(on.call(k) + out * lerpf(0.050, 0.085, k))
			normals.append(out)
			colors.append(Color(k, n / 5.0, 0))
	for j in steps:
		for n in 5:
			var a := j * 6 + n
			indices.append_array([a, a + 1, a + 6, a + 1, a + 7, a + 6])
	for n in 11:  # The drops that jump.
		var a := n * 2.4
		var way := Vector3(cos(a), 0.7 + 0.5 * fposmod(n * 0.37, 1.0), sin(a))
		var at := points.size()
		var r := 0.030 + 0.016 * fposmod(n * 0.61, 1.0)
		for p: Vector3 in [Vector3.UP, Vector3.RIGHT, Vector3.BACK, Vector3.LEFT, Vector3.FORWARD, Vector3.DOWN]:
			points.append(to + p * r)
			normals.append(way)
			colors.append(Color(1, fposmod(n * 0.283, 1.0), 1))
		for q in 4:
			var b := (q + 1) % 4
			indices.append_array([at, at + 1 + q, at + 1 + b, at + 5, at + 1 + b, at + 1 + q])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


# --- Every frame --------------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	if pool == null:
		return
	var here: bool = game.shore == pool.get_parent() and game.walker.tile.y < 0
	if _open != (here and _low > 0.0):
		_open = not _open
		game.look.open_pool(pool.global_transform * Vector3(0, 0, -16.7), 6.9 if _open else 0.0)
	if not here:
		if _behind:
			_come_out()
		game.view.lean = Vector3.ZERO
		for arc in _streams:
			arc.visible = false
		return
	var drips := PackedVector4Array()
	for i in 4:
		_step_frog(i, dt)
		var lands := target(i, _aims[i])
		var wets: bool = _streams[i].visible and _full(i) and _aims[i] == 0
		drips.append(Vector4(lands.x, lands.z, 1.0, 1.0 if wets else 0.0))
	pool._pool.set_shader_parameter("drips", drips)
	pool._pool.set_shader_parameter("from_behind", 1.0 if _behind else 0.0)
	if _full(0):
		game.sound.keep("river", 0.22)
	if not _busy and not kept().get("open", false) and _aims[3] == LINK and _full(3):
		_fill = minf(1.0, _fill + dt / 2.6)
		if _fill >= 1.0:
			_goes_down()
	_idle += dt
	# All four frogs in the picture, wherever they stand.
	game.view.lean = pool.global_transform.basis * Vector3(-0.85 * game.person.position.x, 0, 0.5 * (-13.6 - game.person.position.z)) if game.view.shot == "frogs" else Vector3.ZERO
	if game.view.shot == "frogs" and (_idle > 16.0 or game.walker.tile.y > -4) and not _busy:
		game.view.reframe("pool")
	if _behind and (game.walker.is_walking() or game.person.action != "sit" and game.walker._hop.is_empty()):
		_come_out()
		game.view.reframe("pool")


func _step_frog(i: int, dt: float) -> void:
	var paint := _streams[i].material_override as ShaderMaterial
	var node := _frogs[i]
	_hop[i] = move_toward(_hop[i], 0.0, dt * 2.2)
	node.scale = Vector3(1.0 + 0.07 * sin(_hop[i] * PI * 3.0) * _hop[i], 1.0 - 0.13 * sin(_hop[i] * PI * 3.0) * _hop[i], 1.0 + 0.07 * sin(_hop[i] * PI * 3.0) * _hop[i])
	if _turning[i] > 0.0:
		_turning[i] = maxf(0.0, _turning[i] - dt)
		node.rotation.y = lerp_angle(node.rotation.y, _way(i), 1.0 - exp(-dt * 7.0))
		if _turning[i] == 0.0:
			node.rotation.y = _way(i)
			_thump()
	var fed: bool = _fed(i) and _turning[i] == 0.0 and _shown_aim[i] == _aims[i]
	if _grown[i] == 0.0 and _turning[i] == 0.0 and (_shown_aim[i] != _aims[i] or not is_equal_approx(_drawn_low, _low)):
		for all in 4:
			if _grown[all] == 0.0:
				_draw_arc(all)
		_drawn_low = _low
		fed = _fed(i)
	if fed and _gone[i] == 0.0:
		_late[i] += dt
		if _late[i] > (0.0 if i == 0 else 0.55):
			var was: float = _grown[i]
			_grown[i] = minf(1.0, was + dt / 0.75)
			if was == 0.0 and i > 0:
				_wakes(i)
			if was < 1.0 and _grown[i] >= 1.0:
				_lands(i)
	elif _grown[i] > 0.0:
		_late[i] = 0.0
		_gone[i] = minf(1.0, _gone[i] + dt / 0.6)
		if _gone[i] >= _grown[i] or _gone[i] >= 1.0:
			_grown[i] = 0.0
			_gone[i] = 0.0
	paint.set_shader_parameter("grown", _grown[i])
	paint.set_shader_parameter("gone", _gone[i])
	_streams[i].visible = _grown[i] > 0.0


func _thump() -> void:
	sound("place_stone", 0.5, 0.8)
	game.buzz(0.2)


## Water has come from the one before, and it finds its voice.
func _wakes(i: int) -> void:
	_hop[i] = 1.0
	sound("bubble", 0.7, 0.62)
	game.sound.effect("note", pow(2.0, (NOTES[i] - 5) / 12.0), 0.30)
	game.buzz(0.18)


func _lands(i: int) -> void:
	sound("splash" if _aims[i] != LINK else "drip", 0.35, 1.25)
	var key: String = ["", ["dragon", "frogs", "towels", "fern"][i], ""][_aims[i]]
	if key == "" or _said.has(key) or _busy:
		return
	_said[key] = true  # Once in a visit.
	if key == "fern" and "s_steps" in game.sim.state.secrets:
		key = "fern_after"
	if key == "towels" and not game.ashore.land().people.has("olive"):
		key = "towels_alone"
	say(words[key], 5.0, "Olive" if key == "towels" else "")


# --- Touches ------------------------------------------------------------------------------------------------------------


func _points() -> Array:
	var out := []
	if pool == null or game.shore != pool.get_parent() or game.walker.tile.y > 1:
		return out
	var on := pool.global_transform
	for i in 4:
		out.append(["frog", on * (foot(i) + Vector3(0, 0.5, 0)), i])
	out.append(["bowl", on * _bowl.position, 0])
	if _low >= 1.0:
		out.append(["door", on * (FrogModels.DOOR + Vector3(0, 0.8, 0)), 0])
		if game.walker.tile in [BY_DOOR, BY_DOOR + Vector2i(0, 1), FrogModels.BEHIND]:
			out.append(["fall", on * (FALL_FOOT + Vector3(0.3, 1.0, 0)), 0])
	return out


func gap_ashore(at: Vector2) -> float:
	return _points().reduce(func(least: float, p: Array) -> float: return minf(least, game.screen_gap(p[1], at)), INF)


func tap_ashore(at: Vector2, _origin: Vector3, _ray: Vector3) -> bool:
	var best: float = game.REACH * 1.2
	var found := []
	for p: Array in _points():
		var gap: float = game.screen_gap(p[1], at)
		if gap < best:
			best = gap
			found = p
	if found.is_empty():
		return false
	_idle = 0.0
	game.sound.play("step")
	var shore: Shore = game.shore
	match found[0]:
		"frog":
			if game.story_play.stops("frogs"):
				return true
			game.view.reframe("frogs")
			_walk(STAND[found[2]], shore, _turn.bind(found[2]))
		"bowl":
			_walk(BY_BOWL, shore, _touch_bowl)
		"door":
			_walk(BY_DOOR, shore, func() -> void:
				if game.together.party:
					game.stories.say("company", 4.0)
				else:
					game.pastimes.named("bath").enter(shore))
		"fall":
			_walk(FrogModels.BEHIND, shore, _slip_behind)
	return true


func _walk(tile: Vector2i, shore: Shore, then: Callable) -> void:
	game.walker.go([tile] as Array[Vector2i], false, func() -> void:
		if game.shore == shore and game.walker.tile == tile:
			then.call())


func _pat(at: Vector3) -> void:
	var person: PersonModel = game.person
	var to := at - person.position
	person.rotation.y = atan2(to.x, to.z)
	person.action = "pat"
	person.strike = 1.0
	var errand: int = game.walker.errand
	await get_tree().create_timer(0.45).timeout
	if errand == game.walker.errand and person.action == "pat":
		person.action = ""


func _turn(i: int) -> void:
	_pat(foot(i))
	_idle = 0.0
	if _turning[i] > 0.0:
		return
	var dry: bool = not _fed(i)
	_aims[i] = (_aims[i] + 1) % 3
	kept().aims = _aims.duplicate()
	game.sim.dirty = true
	_turning[i] = 0.75
	sound("rumble", 0.30, 1.7)
	game.buzz(0.12)
	if dry and not _said.has("dry"):
		_said.dry = true
		say(words.dry, 4.5)


# --- The pool goes down -------------------------------------------------------------------------------------------------


func _goes_down() -> void:
	_busy = true
	var first: bool = not kept().get("open", false)
	kept().open = true  # Whatever calls them away now, it will be down when they are back.
	kept().high = false
	game.sim.mark_seen("pool_low")
	game.sim.dirty = true
	_run += 1
	var run := _run
	var shore: Shore = game.shore
	game.hud.hush()
	sound("rumble", 0.9, 0.8)
	game.buzz(0.5)
	game.shake(0.8)
	game.turn_towards(pool.global_transform * Vector3(-2.2, 0, -19.5))
	if first:
		say(words.sinking, 4.5)
	if not await _move_water(1.0, run):
		return
	_busy = false
	game.sound.play("found")
	for i in 5:
		game.sound.effect("note", pow(2.0, (NOTES[i] - 5) / 12.0), 0.24)
		await get_tree().create_timer(0.13).timeout
		if run != _run:
			return
	if game.shore != shore or game.mode != game.Mode.SHORE:
		return
	if game.sim.find_secret("s_steps", game.clock.now()):  # They never looked behind the fern. There is no missing it now.
		pool._show_steps(true)
	say(words.low if first else words.low_again, 6.0)
	if first:
		game.nipper.later(game.words.nipper.pool_low)
	game.save()


## Returns whether it got there without being called off.
func _move_water(to: float, run: int) -> bool:
	var from := _low
	var t := 0.0
	var seconds := 1.5 if game.view.still else SECONDS
	while t < 1.0:
		await get_tree().process_frame
		if run != _run:
			return false
		t = minf(1.0, t + get_process_delta_time() / seconds)
		_low = lerpf(from, to, smoothstep(0.0, 1.0, t))
		_place_water()
		game.sound.keep("river", 0.8)
	_low = to
	_place_water()
	return true


## Once it has been down, the bowl can be sent either way by hand.
func _touch_bowl() -> void:
	_pat(_bowl.position)
	if _busy:
		return
	if not kept().get("open", false):
		say(words.bowl, 5.0)
		sound("place_stone", 0.4, 1.1)
		return
	if not is_low():
		_goes_down()
		return
	_busy = true
	kept().high = true
	game.sim.dirty = true
	_run += 1
	var run := _run
	Shore.raised = {}
	(pool.get_parent() as Shore)._find_cut_off()
	sound("rumble", 0.7, 1.0)
	game.buzz(0.3)
	if await _move_water(0.0, run):
		_busy = false
		_fill = 0.0
		say(words.high, 4.5)
		game.save()


# --- Behind the fall ------------------------------------------------------------------------------------------------------


## Nobody ever says that there is room in there.
func _slip_behind() -> void:
	if not _behind:  # They may touch the fall again from in there.
		_near = game.view.near
	_behind = true
	game.view.blink()
	game.view.near = 3.0  # There is rock between them and whoever looks on.
	game.view.cut()
	game.walker.take_seat(Transform3D(Basis(Vector3.UP, 0.12), SEAT), "sit")
	sound("splash", 0.5, 1.1)
	game.buzz(0.25)
	game.view.reframe("behind")
	var run := _run
	await get_tree().create_timer(2.6).timeout
	if run == _run and _behind:
		say(words.behind if not game.sim.seen("told:behind") else words.behind_again, 5.0)
		game.sim.mark_seen("told:behind")


func _come_out() -> void:
	_behind = false
	game.view.near = _near
	game.view.blink()
	game.view.cut()


## Stands them on the stones before the arch, for the way back out of it.
func out_of_the_door() -> void:
	game.walker.enter(BY_DOOR, game.shore.at, game.shore.can_walk)
	game.person.rotation.y = 0.0
