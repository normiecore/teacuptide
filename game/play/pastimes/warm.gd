extends Pastime
## The warm spring beside the Green Pool (world/pool_home.gd). The copper jug pours when it is touched: the water steams, and
## whoever sits in it sinks a little lower. It can be done as often as anybody likes, and it never gets cold for want of it.
## A touch on the pipe is answered from its other end, a long way off, if somebody there is singing.

const FAR := 1.2
const BEHIND := 8.0  ## Points by which whoever sits there goes first.
const NOTES := [0, 4, 7]

var _run := 0
var _busy := false
var _since := 0.0
var _puff := 0.0  ## More steam than usual for a moment after a pour.
var _still := 2.0  ## Seconds until the jug rattles again.
var _rocks: Tween
var _sings := 14.0


func begin() -> void:
	_run += 1
	_busy = false
	_puff = 0.0


func _river() -> Shore:
	var river: Shore = game.ashore.shores.get("river_mouth")
	return river if river and river.extras.has("spring") and is_instance_valid(river.extras.spring) else null


func _here() -> Node3D:
	var river := _river()
	return river.extras.spring if river and game.shore == river and game.walker.tile.y < 0 else null


func step(dt: float) -> void:
	_since += dt
	if _busy and _since > 7.0:
		_busy = false
	var river := _river()
	if river == null or game.shore != river:
		return
	_rattle(dt)
	PoolHome.set_day(river, 0.0 if game.light_now() == "night" else 0.6 if game.light_now() == "dusk" else 1.0)
	if _puff > 0.0:
		_puff = maxf(0.0, _puff - dt / 6.0)
		PoolHome.set_warm(river, _warmth() + 0.8 * _puff)
	# At night it comes down the pipe by itself, very faint. Nobody has to notice.
	if _here() and game.light_now() in ["dusk", "night"] and PoolDays.sings(game.sim, game.light_now()):
		_sings -= dt
		if _sings <= 0.0 and not game.hud.is_open():
			_sings = randf_range(26.0, 44.0)
			_down_the_pipe(0.10)


func _warmth() -> float:
	return 1.0 if Named.did(game.sim, "walter", "warm") > 0 else 0.25


func _spots() -> Array:
	var on := _here()
	if on == null:
		return []
	return [["jug", on.global_transform * (SpringModels.JUG + Vector3(0, 0.2, 0))], ["pipe", on.global_transform * (SpringModels.MOUTH + Vector3(-0.10, 0.06, -0.16))]]


func _under(at: Vector2) -> Array:
	var best := []
	for s: Array in _spots():
		var gap: float = game.screen_gap(s[1], at) + BEHIND
		if gap < game.REACH * FAR and (best.is_empty() or gap < best[2]):
			best = [s[0], s[1], gap]
	return best


func gap_ashore(at: Vector2) -> float:
	var it := _under(at)
	return INF if it.is_empty() else it[2]


func tap_ashore(at: Vector2, _origin: Vector3, _ray: Vector3) -> bool:
	var it := _under(at)
	if it.is_empty():
		return false
	if _busy:
		return true
	if it[0] == "pipe" and not _is_wanted():
		game.person.look_at_point(it[1], 2.0)
		sound("clink", 0.35, 0.8)
		game.buzz(0.08)
		if PoolDays.sings(game.sim, game.light_now()):
			_down_the_pipe(0.22)
		return true
	var run := _run
	game.sound.play("step")
	game.walker.go([PoolHome.JUG_STAND] as Array[Vector2i], not game.shore.can_walk(PoolHome.JUG_STAND), func() -> void:
		if run == _run and not _busy and _here() and game.mode == game.Mode.SHORE:
			_pour())
	return true


func _down_the_pipe(loud: float) -> void:
	var run := _run
	for i in 3:
		game.sound.effect("note", pow(2.0, (NOTES[(i * 2) % 3] - 5) / 12.0), loud * (1.0 - 0.2 * i))
		await get_tree().create_timer(0.85).timeout
		if run != _run or _here() == null:
			return


## The story waits for the bath to be warm. Then any touch on it pours, and the jug gives itself away.
func _is_wanted() -> bool:
	return Story.on and _warmth() < 1.0 and Named.is_told(game.sim, "walter", "met")


func _rattle(dt: float) -> void:
	_still -= dt
	if _still > 0.0 or _busy or _here() == null or not _is_wanted() or game.less_motion() or game.hud.is_open():
		return
	_still = 2.6
	var jug: Node3D = _river().extras.jug
	_rocks = jug.create_tween()
	for lean: float in [0.13, -0.11, 0.08, -0.05, 0.0]:
		_rocks.tween_property(jug, "rotation:z", lean, 0.09)


## It counts as soon as the jug is lifted.
func _pour() -> void:
	_busy = true
	_since = 0.0
	if _rocks:
		_rocks.kill()
	var wanted := _is_wanted()
	var run := _run
	var river := _river()
	var on := _here()
	var jug: Node3D = river.extras.jug
	Named.do(game.sim, "walter", "warm", game.clock.now()) if _warmth() < 1.0 else null
	game.save()
	var to: Vector3 = game.shore.to_local(on.global_position) - game.person.position
	game.person.rotation.y = atan2(to.x, to.z)
	game.person.look_at_point(on.global_position + Vector3(0, 0.3, 0), 4.0)
	game.person.action = "pat"
	sound("clink", 0.4, 0.9)
	game.buzz(0.12)
	var rests := Transform3D(Basis.IDENTITY, SpringModels.JUG)
	var held := Transform3D(Basis(Vector3.UP, 0.35), Vector3(0.74, 0.62, 0.34))
	var tips := Transform3D(Basis(Vector3.UP, 0.35) * Basis(Vector3.BACK, 1.15), Vector3(0.66, 0.62, 0.30))
	var move := func(from: Transform3D, to: Transform3D) -> Callable:
		return func(k: float) -> void: jug.transform = from.interpolate_with(to, smoothstep(0.0, 1.0, k))
	var t := jug.create_tween()
	t.tween_method(move.call(rests, held), 0.0, 1.0, 0.45)
	t.tween_method(move.call(held, tips), 0.0, 1.0, 0.40)
	await t.finished
	if not is_instance_valid(jug):
		return
	if run != _run:
		_put_down(jug, rests)
		return
	var lip: Vector3 = tips * (Vector3(-0.15, 0.37, 0) * SpringModels.JUG_BIG)
	var stream := MeshInstance3D.new()
	stream.mesh = SpringModels.pour(lip, Vector3(lip.x - 0.10, SpringModels.WATER, lip.z - 0.03))
	stream.material_override = game.look.joined
	stream.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	on.add_child(stream)
	sound("water", 0.5, 1.15)
	_puff = 1.0
	var walter: Node3D = game.whereabouts.node_of("walter")
	if walter and "mood" in walter:
		walter.mood = "glad"
	for i in 4:
		sound("bubble", 0.22, 0.9 + 0.12 * i)
		game.buzz(0.06)
		await get_tree().create_timer(0.38).timeout
		if run != _run or not is_instance_valid(stream):
			break
	if is_instance_valid(stream):
		stream.queue_free()
	if not is_instance_valid(jug):
		return
	if run != _run:
		_put_down(jug, rests)
		return
	t = jug.create_tween()
	t.tween_method(move.call(tips, held), 0.0, 1.0, 0.30)
	t.tween_method(move.call(held, rests), 0.0, 1.0, 0.45)
	t.tween_callback(func() -> void:
		sound("place_metal", 0.35, 1.2)
		game.buzz(0.10))
	if game.person.action == "pat":
		game.person.action = ""
	game.person.be_glad(1.6)
	game.whereabouts.begin()  # He may have something to say to that.
	_busy = false
	if wanted and walter and is_instance_valid(walter) and not game.hud.is_open() and not game.walker.is_walking():
		game.whereabouts.talk("walter")


## At once, for when they were called away in the middle.
func _put_down(jug: Node3D, rests: Transform3D) -> void:
	if _busy:  # Another pour has it by now.
		return
	jug.transform = rests
	if game.person.action == "pat":
		game.person.action = ""
