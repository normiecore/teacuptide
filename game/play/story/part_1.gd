extends StoryPart
## What only the first part of the main story needs (core/story.gd): the small one that sits down at the old fence, the teapot in the
## giant crab's claw, and the dune that is gone down on one's face. Everything else in it is a job in data/story/jobs_1.json.

const AT_THE_FENCE := Vector2(5.3, 0.9)  ## Where it sits, on Long Sand, in tiles.
const TOP := Vector2(12.0, 1.7)  ## Of the slide, in the dunes' own rows.
const FOOT := Vector2(11.6, 8.3)
const DOWN := 2.3  ## Seconds it takes.
const SLID := "story:slid"

var _small: Animal
var _sits_on: Shore
var _sliding := false


func step(dt: float) -> void:
	_sit_at_the_fence(dt)


# --- At the old fence ---------------------------------------------------------------------------------------------------


func node_of(who: String) -> Node3D:
	return _small if who == "little_one" and is_instance_valid(_small) and _small.is_visible_in_tree() else null


## It comes along as far as the fence, from the day the part begins until those it is looking for are back.
func _sits_here() -> bool:
	var sim: Sim = game.sim
	return game.shore != null and game.shore.place == "long_sand" and not game.together.away.on() and Story.part(sim) >= 1 and StoryJobs.is_done(sim, "pocket_corner") \
			and sim.seen("story:pocket") and Named.did(sim, "marram", "way") == 0 and not Named.is_met(sim, "marram")


func _sit_at_the_fence(dt: float) -> void:
	if not _sits_here():
		if is_instance_valid(_small):
			_small.queue_free()
			_small = null
		return
	if not is_instance_valid(_small) or _sits_on != game.shore:
		_sits_on = game.shore
		_small = Regulars.make(game.look, "quokka", 0)
		_small.scale *= 0.80
		_small.young = 0.5
		_small.holds_out = 1.0
		_sits_on.add_child(_small)
		_small.position = game.story_play._at(_sits_on, [AT_THE_FENCE.x, AT_THE_FENCE.y])
		_small.rotation.y = PI - 0.25  # Facing the dunes.
	Regulars.live(_small, dt, Vector3.INF, false)


# --- The teapot in its claw -----------------------------------------------------------------------------------------------


## The player holds the teapot up, and the crab takes it, and keeps it for longer than it needs to.
func holds(job: Dictionary) -> void:
	var crab: CrabModel = game.crab
	var person: PersonModel = game.person
	var m := MeshKit.new(5)
	Thumbs.teapot(m)
	var pot: Node3D = game.look.put(m, game.home)
	var from := person.global_position + Vector3(0, 1.25, 0) + person.global_basis.z * 0.45
	pot.global_position = from
	var sat: String = person.action
	if sat != "sit":
		person.action = "offer"
	game.sound.effect(job.sound, 0.9, 0.8)
	crab.bump_side = 0 if crab.to_local(from).x < 0.0 else 1
	crab.bump_at = from + Vector3(0, 0.25, 0)
	crab.look_at_point(from, 0.6)
	var t := create_tween()
	t.tween_property(crab, "bump", 1.0, 2.6).set_trans(Tween.TRANS_SINE)
	t.tween_callback(func() -> void: game.sound.effect("clay", 1.0, 0.5))
	t.tween_method(func(k: float) -> void:
		var up := Vector3(0, 1.3 * k, 0)
		crab.bump_at = from + Vector3(0, 0.25, 0) + up
		if is_instance_valid(pot):
			pot.global_position = from + up, 0.0, 1.0, 1.8).set_trans(Tween.TRANS_SINE)
	t.tween_interval(3.2)  # It goes quite still.
	t.tween_method(func(k: float) -> void:
		var up := Vector3(0, 1.3 * k, 0)
		crab.bump_at = from + Vector3(0, 0.25, 0) + up
		if is_instance_valid(pot):
			pot.global_position = from + up, 1.0, 0.0, 2.0).set_trans(Tween.TRANS_SINE)
	await t.finished
	if is_instance_valid(pot):
		pot.queue_free()
	if person.action == "offer":
		person.action = ""
	create_tween().tween_property(crab, "bump", 0.0, 1.6).set_trans(Tween.TRANS_SINE)


# --- Down the dune on your face -----------------------------------------------------------------------------------------


## How near a finger is to the run in the sand, once somebody has been down it.
func gap(at: Vector2) -> float:
	var area := _dunes()
	if area == null or _sliding or not game.sim.seen(SLID):
		return INF
	var near: float = game.screen_gap(area.to_global(_on(area, 0.06)), at)
	return near if near < game.REACH * 1.2 else INF


func tap(_at: Vector2) -> void:
	game.sound.play("step")
	var top := Vector2i(roundi(TOP.x), roundi(TOP.y)) + Shore.ORIGIN.dunes as Vector2i
	game.walker.go([top] as Array[Vector2i], true, slide)


func _dunes() -> Shore:
	for area: Shore in game.shore.parts() if game.shore else []:
		if area.place == "dunes":
			return area
	return null


## A point of the run, `k` of the way down.
func _on(area: Shore, k: float) -> Vector3:
	var p := TOP.lerp(FOOT, k)
	return game.story_play._at(area, [p.x + 0.35 * sin(k * PI), p.y])


## Head first, arms out. The hill does the rest. With less movement they are at the foot of it at once.
func slide() -> void:
	var area := _dunes()
	if area == null or _sliding:
		return
	_sliding = true
	var person: PersonModel = game.person
	game.walker.stop()
	if not game.view.still:
		var t := create_tween()
		game.sound.effect("scoop", 0.7, 0.9)
		var puffs := [0.2, 0.45, 0.7, 0.95]
		t.tween_method(func(k: float) -> void:
			var here := _on(area, k)
			var next := _on(area, minf(k + 0.03, 1.0))
			var flat := Vector2(next.x - here.x, next.z - here.z)
			person.global_position = area.to_global(here + Vector3(0, 0.16, 0))
			if flat.length() > 0.001:
				person.rotation.y = atan2(flat.x, flat.y)
				person.rotation.x = PI * 0.5 - atan2(next.y - here.y, flat.length()) * 0.9
			while not puffs.is_empty() and k > puffs[0]:
				puffs.pop_front()
				game.hands.puff(area.to_global(here), 0.5), 0.0, 1.0, DOWN).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		await t.finished
		game.sound.effect("pad", 0.7, 1.0)
		await get_tree().create_timer(0.7).timeout
		person.rotation.x = 0.0
	if not is_instance_valid(area) or game.shore == null:
		_sliding = false
		return
	var foot := Vector2i(roundi(FOOT.x), roundi(FOOT.y)) + Shore.ORIGIN.dunes as Vector2i
	game.walker.enter(foot, game.walker._middle, game.walker._open)
	game.person.play("laugh")
	_sliding = false
