extends Pastime
## Looking after somebody with a hurt leg, on a bed of towels beside the Green Pool. First a teaspoon goes along it and a
## strip of towel round that, wound on by a finger going any way it likes. On the days after there is only sitting with him,
## for as long as the player wants to. He falls asleep when he has had company for a while, and it can't be done wrong.

const WINDS := 5  ## Times round.
const EACH := 95.0  ## Points a finger goes for one of them.
const COMPANY := 14.0  ## Seconds of sitting there until he is asleep.
const VIEW := {"yaw": -0.30, "pitch": 0.62, "distance": 3.6, "fov": 40.0, "lift": 0.10}
const BESIDE := {"yaw": -0.55, "pitch": 0.34, "distance": 5.0, "fov": 44.0, "lift": 0.35}

var _run := 0
var _part := ""  ## "splint" or "sit".
var _laid := false  ## The spoon is where it should be.
var _busy := false
var _gone := 0.0  ## How far the finger has gone since the last time round.
var _wound := 0
var _last := Vector2.INF
var _sat := 0.0
var _asleep := false
var _look_in := 0.0


func begin() -> void:
	_run += 1


func _river() -> Shore:
	var river: Shore = game.ashore.shores.get("river_mouth")
	return river if river and game.shore == river and game.walker.tile.y < 0 else null


func _bed() -> Node3D:
	var river := _river()
	var on: Variant = river.extras.get("bed") if river else null
	return on if is_instance_valid(on) and on.get_meta("how") == "made" else null


func _him() -> Animal:
	return game.whereabouts.node_of("button") as Animal


## What there is to do for him just now, or "". Whatever he has to say comes first.
func _needs() -> String:
	if _bed() == null or _him() == null or not PoolDays.is_in_bed(game.sim):
		return ""
	if Named.did(game.sim, "button", "splint") == 0:
		return "splint" if PoolHome.has_spoon(game.sim) else ""
	return "sit" if not Story.on or StoryJobs.is_done(game.sim, "olive_to_bed") else ""


## Until the splint is on there is none to be seen.
func step(dt: float) -> void:
	_look_in -= dt
	if _look_in <= 0.0 and not on and _river():  # What a talk has just changed is there when it ends.
		_look_in = 0.4
		if not game.close.is_on():
			PoolHome.dress(game.shore, game.sim)
			if not game.pastimes.named("stage")._busy:  # It knows about the branch in the player's hands, and this doesn't.
				PoolStage.dress(game.shore, game.sim)
	var him := _him()
	if him:
		var on_leg := 1.0 if Named.did(game.sim, "button", "splint") > 0 and PoolDays.is_in_bed(game.sim) else 0.0
		if on and _part == "splint" and _laid:
			on_leg = 0.35 + 0.65 * _wound / WINDS
		him.set_meta("splint", move_toward(float(him.get_meta("splint", on_leg)), on_leg, dt * 2.0))
	if not on:
		return
	if _part == "sit" and not _asleep and him:
		him.mood = "tired" if _sat > COMPANY * 0.5 else "glad"
		_sat += dt
		if _sat > COMPANY:
			_falls_asleep()


func gap_ashore(at: Vector2) -> float:
	var bed := _bed()
	if bed == null or _needs() == "":
		return INF
	var spots := [bed.global_transform * Vector3(-0.50, 0.10, 0.30)]
	if _needs() == "sit":  # The edge of the bed. He himself is for talking to.
		spots = [bed.global_transform * Vector3(-0.42, 0.12, 0.42), bed.global_transform * Vector3(0.20, 0.05, 0.55)]
	var gap: float = spots.map(func(p: Vector3) -> float: return game.screen_gap(p, at)).min()
	return gap if gap < game.REACH else INF


func tap_ashore(at: Vector2, _origin: Vector3, _ray: Vector3) -> bool:
	if gap_ashore(at) == INF:
		return false
	var shore: Shore = game.shore
	var run := _run
	game.sound.play("step")
	game.walker.go([PoolHome.BED_STAND] as Array[Vector2i], not shore.can_walk(PoolHome.BED_STAND), func() -> void:
		if run == _run and not on and may_begin(shore) and _needs() != "":
			start())
	return true


func began() -> void:
	_part = _needs()
	_laid = false
	_busy = false
	_gone = 0.0
	_wound = 0
	_last = Vector2.INF
	_sat = 0.0
	_asleep = false
	var bed := _bed()
	look_from = (VIEW if _part == "splint" else BESIDE).duplicate()
	look_from.at = bed.global_position + Vector3(0, 0.22, 0)
	var to: Vector3 = game.shore.to_local(bed.global_position) - game.person.position
	game.person.rotation.y = atan2(to.x, to.z)
	game.person.action = "floor"
	game.person.look_at_point(bed.global_position + Vector3(0, 0.2, 0), 60.0)
	if _part == "splint":
		_lay_spoon()


## The spoon goes along the leg by itself, so that the first touch already finds something to wind.
func _lay_spoon() -> void:
	_busy = true
	var run := _run
	await get_tree().create_timer(0.7).timeout
	var bed := _bed()
	if run != _run or not on or bed == null:
		return
	var spoon: Node3D = bed.get_node_or_null("spoon")
	if spoon:
		var from := spoon.transform
		var to := Transform3D(Basis(Vector3.UP, -1.0), Vector3(0.0, 0.20, 0.16))
		var t := spoon.create_tween()
		t.tween_method(func(k: float) -> void:
			spoon.transform = from.interpolate_with(to, smoothstep(0.0, 1.0, k))
			spoon.position.y += 0.18 * sin(k * PI), 0.0, 1.0, 0.8)
		await t.finished
		if run != _run or not on:
			return
		spoon.visible = false
	_laid = true
	_busy = false
	sound("clink", 0.3, 1.6)
	game.buzz(0.10)


func trail() -> Dictionary:
	if not on or _part != "splint" or not _laid or _busy:
		return {}
	var bed := _bed()
	if bed == null:
		return {}
	var middle: Vector2 = game.view.unproject_position(bed.global_position + Vector3(0, 0.2, 0.1))
	var path := PackedVector2Array()
	for i in 21:
		path.append(middle + Vector2(cos(i / 20.0 * TAU) * 62.0, sin(i / 20.0 * TAU) * 34.0))
	return {"id": "nurse", "path": path, "any": true}


func next_step() -> Dictionary:
	return step_of("wind") if _part == "splint" and _laid and not _busy else {}


func touched(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_last = event.position if event.pressed else Vector2.INF
		if event.pressed and _part == "sit":
			sound("brush", 0.18, 1.3)
			if _asleep:
				leave()
		return
	if _part != "splint" or not _laid or _busy or not _last.is_finite():
		return
	_gone += event.position.distance_to(_last)
	_last = event.position
	if _gone >= EACH:
		_gone = 0.0
		_wound += 1
		sound("brush", 0.40, 1.0 + 0.07 * _wound)
		game.buzz(0.10)
		if _wound >= WINDS:
			_tied()


func _tied() -> void:
	_busy = true
	var run := _run
	Named.do(game.sim, "button", "splint", game.clock.now())
	game.save()
	var bed := _bed()
	for each: String in ["spoon", "strip"]:
		var node: Node3D = bed.get_node_or_null(each) if bed else null
		if node:
			node.visible = false
	var him := _him()
	if him:
		him.mood = "glad"
	game.sound.play("found")
	game.buzz(0.3)
	await get_tree().create_timer(2.0).timeout
	if run == _run and on:
		leave()


## He has had somebody there. It counts once, and the player stays for as long as it's nice.
func _falls_asleep() -> void:
	_asleep = true
	if Named.did(game.sim, "button", "sat") == 0:
		Named.do(game.sim, "button", "sat", game.clock.now())
		game.save()
	var s: NeighbourSpots = game.whereabouts.spots.get(PoolDays.POOL)
	if is_instance_valid(s) and s.has("button"):
		s.ones.button.act = "sleep"
		s.ones.button.mood = "tired"
	game.sound.effect("note", 0.75, 0.10)
	game.person.be_glad(3.0)


func ended() -> void:
	_run += 1
	game.person.action = ""
	var river: Shore = game.ashore.shores.get("river_mouth")
	if river:
		PoolHome.dress(river, game.sim)
	game.whereabouts.begin()
