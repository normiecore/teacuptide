extends Pastime
## The bowerbird's stage beside the Green Pool (world/pool_stage.gd). A blue thing hops when it is touched and lies down
## again, and the seats are looked at but not sat on. While the stage is down its three branches can be picked up, and each
## swings back into its place. Nothing here has any words, and none of it can be done wrong.

const LIFT := 0.55
const SWING := 0.85
const BEHIND := 16.0  ## Points by which whoever stands there goes first.

var _hopping := -1
var _busy := false
var _since := 0.0  ## Seconds since one was picked up.
var _run := 0


func begin() -> void:
	_run += 1
	if _busy:
		_let_go()
	_hopping = -1
	var river := _river()
	if river:
		PoolStage.dress(river, game.sim)


## A branch whose stage was taken from under it, as when the beach is left, must not keep the rest waiting.
func step(dt: float) -> void:
	_since += dt
	if _busy and _since > 5.0:
		_let_go()


func _let_go() -> void:
	_busy = false
	if game.person.action == "pick":
		game.person.action = ""


func _river() -> Shore:
	return game.ashore.shores.get("river_mouth")


func _here() -> Node3D:
	var river := _river()
	if river == null or game.shore != river or game.walker.tile.y >= 0:
		return null
	return PoolStage.root(river)


## Everything there that answers: {what, which, at, tile, far}.
func _things() -> Array:
	var out := []
	var on := _here()
	if on == null:
		return out
	var river := _river()
	var down := PoolStage.state(game.sim) == "down"
	if down:
		for i in PoolStage.PLANKS:
			if not PoolStage.is_up(game.sim, i) and PoolStage.is_here(game.sim, i):
				var flat := PoolStage.lying(river, i)
				var at := flat * Vector3(0, 0.5, 0)
				out.append({"what": "plank", "which": i, "at": river.global_transform * at, "tile": Shore.tile_under(at.x, at.z), "far": 1.2})
	var row: Array = StageModels.IN_ROW if down else StageModels.BLUES
	for i in row.size():
		out.append({"what": "blue", "which": i, "at": on.global_transform * row[i], "tile": PoolStage.TILE, "far": 0.7})
	for i in StageModels.ROW.size() if PoolStage.benches(game.sim) == 0 else [StageModels.KEPT]:
		out.append({"what": "seat", "which": i, "at": on.global_transform * (StageModels.ROW[i] + Vector3(0, 0.12, 0)), "tile": PoolStage.FRONT, "far": 0.7})
	return out


## The nearest of them to a finger, or {}.
func _under(at: Vector2) -> Dictionary:
	var best := {}
	for t: Dictionary in _things():
		t.gap = game.screen_gap(t.at, at) + (0.0 if t.what == "plank" else BEHIND)
		if t.gap < game.REACH * t.far and (best.is_empty() or t.gap / t.far < best.gap / best.far):
			best = t
	return best


func gap_ashore(at: Vector2) -> float:
	return _under(at).get("gap", INF)


func tap_ashore(at: Vector2, _origin: Vector3, _ray: Vector3) -> bool:
	var it := _under(at)
	if it.is_empty():
		return false
	if _busy:
		return true
	match it.what:
		"blue":
			_hop(it.which)
			game.person.look_at_point(it.at, 1.6)
		"seat":
			game.sound.play("step")
			_go(it.tile, _regard.bind(it.at, it.which))
		"plank":
			game.sound.play("step")
			_go(it.tile, _pick_up.bind(it.which))
	return true


func _go(tile: Vector2i, then: Callable) -> void:
	var run := _run
	game.walker.go([tile] as Array[Vector2i], true, func() -> void:
		if run == _run and not _busy and game.mode == game.Mode.SHORE and _here():
			then.call())


# --- Looking ------------------------------------------------------------------------------------------------------------


## Up it goes, turns over once and settles, with the ring of whatever it is made of.
func _hop(i: int) -> void:
	if _hopping >= 0:
		return
	_hopping = i
	var on := _here()
	var river := _river()
	PoolStage.show_blues(river, on, i)
	var m := MeshKit.new(172)
	m.keep_shape = true
	StageModels.treasure(m, i)
	var foot: Vector3 = (StageModels.IN_ROW if PoolStage.in_row(on) else StageModels.BLUES)[i]
	var node: MeshInstance3D = game.look.put(m, on, foot, false)
	sound("clink" if i in [0, 2, 3] else "brush", 0.4, [1.5, 1.2, 1.25, 1.8, 1.4][i])
	game.buzz(0.10)
	var still: bool = game.view.still
	var t := node.create_tween()
	t.tween_method(func(k: float) -> void:
		var up := 4.0 * k * (1.0 - k)
		node.position = foot + Vector3(0, up * (0.05 if still else 0.20), 0)
		if not still:
			node.rotation = Vector3(0, k * TAU, 0.5 * up), 0.0, 1.0, 0.5)
	t.tween_callback(func() -> void:
		sound("clink", 0.18, 1.7)
		game.buzz(0.05))
	t.tween_method(func(k: float) -> void: node.scale = Vector3(1.0 + 0.16 * k, 1.0 - 0.28 * k, 1.0 + 0.16 * k), 0.0 if still else 1.0, 0.0, 0.22)
	t.tween_callback(func() -> void:
		_hopping = -1
		node.queue_free()
		if is_instance_valid(on):
			PoolStage.show_blues(river, on))


func _regard(at: Vector3, which: int) -> void:
	game.person.look_at_point(at, 2.4)
	if which == StageModels.KEPT and PoolStage.seat(game.sim) != "empty":
		game.person.play("bow")
		if Story.on and PoolStage.state(game.sim) == "down":
			game.story_play.say_all(["monty: That one stays. That one isn't mine."])
		sound("brush", 0.25, 1.5)
	else:
		sound("step_wood", 0.35, 1.5)


# --- Putting it up again --------------------------------------------------------------------------------------------------


## Off the ground, up between the hands, and over into its place. It counts from the moment it is picked up, so a phone
## call in the middle loses nothing.
func _pick_up(i: int) -> void:
	if PoolStage.is_up(game.sim, i):
		return
	_busy = true
	_since = 0.0
	var run := _run
	var river := _river()
	var on := _here()
	var back := on.transform.affine_inverse()
	var lies := back * PoolStage.lying(river, i)
	var m := MeshKit.new(173)
	m.keep_shape = true
	StageModels.branch(m, i)
	if Story.on:
		StageModels.given(m, i)
	game.person.look_at_point(on.global_transform * Vector3(0, 0.6, 0), 2.6)
	game.person.action = "pick"
	did(i)
	_hopping = -1  # One that was in the air goes with the stage it hung on.
	_all_but(river, i)
	on = PoolStage.root(river)
	var node: MeshInstance3D = game.look.put(m, on, Vector3.ZERO, false)
	node.transform = lies
	sound("creak", 0.35, 1.2)
	game.buzz(0.12)
	var held := Transform3D(Basis.from_euler(Vector3(0.5, 0.3, 0.12)), on.to_local(game.person.global_position).lerp(Vector3.ZERO, 0.35) + Vector3(0, 0.55, 0))
	var stands := StageModels.put_up(i)
	var still: bool = game.view.still
	var t := node.create_tween()
	t.tween_method(func(k: float) -> void: node.transform = lies.interpolate_with(held, smoothstep(0.0, 1.0, k)), 0.0, 1.0, LIFT)
	t.tween_callback(func() -> void:
		if game.person.action == "pick":
			game.person.action = "")
	t.tween_method(func(k: float) -> void:
		var at := held.interpolate_with(stands, k * k * (3.0 - 2.0 * k))
		at.origin.y += 0.22 * sin(k * PI)
		node.transform = at, 0.0, 1.0, SWING)
	t.tween_callback(func() -> void:
		sound("place_clay", 0.7, 0.9 + 0.12 * PoolStage.planks(game.sim))
		game.buzz(0.35))
	t.tween_method(func(k: float) -> void: node.transform = stands * Transform3D(Basis(Vector3.BACK, 0.10 * sin(k * TAU * 1.5) * (1.0 - k)), Vector3.ZERO), 0.0 if not still else 1.0, 1.0, 0.45 if not still else 0.1)
	await t.finished
	if run != _run or not is_instance_valid(on):
		return
	node.queue_free()
	_settle(river, i, run)


## The stage without the branch that is in the player's hands.
func _all_but(river: Shore, i: int) -> void:
	PoolStage.dress(river, game.sim, i)


## Then somebody finds something to go with it. It doesn't.
func _settle(river: Shore, i: int, run: int) -> void:
	PoolStage.dress(river, game.sim)
	var on := PoolStage.root(river)
	sound("clink", 0.45, [1.0, 0.7, 1.2][i])
	var t := on.create_tween()
	if not game.view.still:
		t.tween_method(func(k: float) -> void: on.scale = Vector3(1.0 + 0.05 * k, 1.0 - 0.08 * k, 1.0 + 0.05 * k), 1.0, 0.0, 0.30).set_trans(Tween.TRANS_BACK)
	t.tween_interval(0.2)
	await t.finished
	if run != _run:
		return
	if PoolStage.planks(game.sim) == PoolStage.PLANKS:
		game.sound.play("done")
		game.buzz(0.4)
		game.person.be_glad(2.0)
	_busy = false


## Which one, for the drawing, and one more, for the story.
func did(i: int) -> void:
	var now: float = game.clock.now()
	Named.do(game.sim, PoolStage.WHO, "plank_%d" % (i + 1), now)
	Named.do(game.sim, PoolStage.WHO, "plank", now)
	game.save()
