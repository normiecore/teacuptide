extends StoryPart
## The first hour of a new home with the story on (core/story.gd): the walk past Washing Cove right after the naming, where somebody
## waves, and the claw that tries the teacup. What is done by hand in it is in data/story/jobs_0.json, as for every other part.
## Each happens once in a home and is never waited for: whoever looks away finds them again in The story so far.

const WAVED := "story:waved"
const OPENED := "story:opening"
const TRIED := "story:cup_tried"
const CALLS := 0.045  ## How far along the walk she calls.
const PAST := 0.55  ## And how far it has to be before nobody can see her any more.
const AGAIN := 7.0  ## Seconds between two of her waves.
const LIFTS := 3.4  ## Seconds the claw takes to come up.
const TRIES := 2.2  ## It tries for so long.

var _wave_in := 0.0
var _drawn := 0  ## Frames a new home has been looked at.
var _trying := false


## It has a name, and gets up. Long Sand is where it was going.
func set_off() -> void:
	if not Story.on or not game.sim.seen(Story.NEW) or game.sim.seen(WAVED) or game.sim.is_walking() or int(game.sim.state.crab.walks) > 0:
		return
	game.sim.state.crab.next_place = "long_sand"
	game.sim.set_off(game.clock.now())
	game.save()


## How it all began, before anybody wakes up: once the new home has been drawn, or there is nothing to come back to.
func _opens() -> void:
	if game.mode != game.Mode.WAKING or not game.sim.seen(Story.NEW) or game.sim.seen(OPENED) or int(game.sim.state.crab.walks) > 0:
		return
	if game.keeper.holding or game.hud.is_open():  # Something is being asked about the home that was here before.
		return
	_drawn += 1
	if _drawn < 4:
		return
	_drawn = 0
	game.sim.mark_seen(OPENED)
	game.story_play.begin_scene("button", func(_was_shown: bool) -> void: pass)


func step(dt: float) -> void:
	_opens()
	if not game.sim.is_walking() or int(game.sim.state.crab.walks) > 0 or not game.sim.seen(Story.NEW):
		return
	var far: float = game.sim.walk_progress(game.clock.now())
	if far < CALLS or game.mode != game.Mode.HOME or game.together.away.on():
		return
	if not game.sim.seen(WAVED):
		game.sim.mark_seen(WAVED)
		game.sim.mark_seen("story:nell_seen")
		game.save()
		game.story_play.begin_scene("somebody_waves", _she_calls)
		return
	_wave_in -= dt
	if _wave_in > 0.0 or far > PAST or game.hud.is_open():
		return
	_wave_in = AGAIN
	var nell := nell_there()
	if nell and nell.gesture == "":
		nell.play("wave")


func nell_there() -> PersonModel:
	var cove: Shore = game.ashore.shores.get("washing_cove")
	return cove.people.get("nell") if cove else null


## Without the scene: she calls, the crab waves back, and Nipper says who that is.
func _she_calls(was_shown: bool) -> void:
	var nell := nell_there()
	if nell == null:
		return
	nell.play("wave")
	_wave_in = AGAIN
	game.turn_towards(nell.global_position, 0.3)
	var said: Dictionary = StoryJobs.words().first_hour
	if was_shown:
		_offers(nell)
		return
	game.hud.say(said.calls, 4.0, "Nell", true, [], game.scenes.above(nell))
	game.sound.voice("nell", said.calls, "", 1.0)
	_crab_waves()
	game.story_play.say_all([said.who])
	_offers(nell)


## A button to wave back with.
func _offers(nell: PersonModel) -> void:
	game.arrange.offer("wave", func() -> Vector3: return nell.global_position + Vector3(0, 1.0, 0) if is_instance_valid(nell) else Vector3.INF, func() -> void:
		game.person.look_at_point(nell.global_position, 2.0)
		game.person.play("wave")
		nell.play("wave"))


## One claw up, as high as it goes, and down again.
func _crab_waves() -> void:
	var t := create_tween()
	t.tween_interval(1.4)
	for up: float in [1.0, 0.72, 1.0, 0.72, 1.0]:
		t.tween_property(game.crab, "lift", up, 0.9 if up == 1.0 and game.crab.lift < 0.1 else 0.4).set_trans(Tween.TRANS_SINE)
	t.tween_property(game.crab, "lift", 0.0, 1.1).set_trans(Tween.TRANS_SINE)
	game.sound.play("rumble")


# --- The cup that doesn't fit ---------------------------------------------------------------------------------------------


## Whether the cup has to wait on its string: somebody else would like a turn first.
func holds_cup() -> bool:
	return _trying


## The player is letting the cup down for the first time. `cup` is the cup itself. Returns whether the crab comes for it.
func cup_goes_down(cup: Node3D, push: Callable) -> bool:
	if not Story.on or not game.sim.seen(Story.NEW) or game.sim.seen(TRIED) or _trying:
		return false
	_trying = true
	_try(cup, push)
	return true


func _try(cup: Node3D, push: Callable) -> void:
	var crab: CrabModel = game.crab
	game.moods.lent = true
	crab.bump_side = 0 if crab.to_local(cup.global_position).x < 0.0 else 1
	var aim := func(high: float) -> void:
		if is_instance_valid(cup):
			crab.bump_at = cup.global_position + Vector3(0, high, 0)
			crab.look_at_point(cup.global_position, 0.5)
	aim.call(0.5)
	game.sound.play("rumble")
	var t := create_tween()
	t.tween_method(func(k: float) -> void:
		aim.call(0.45)
		crab.bump = smoothstep(0.0, 1.0, k), 0.0, 1.0, LIFTS)
	t.tween_method(func(k: float) -> void: aim.call(0.30 + 0.10 * cos(k * TAU * 2.0)), 0.0, 1.0, TRIES)
	t.tween_callback(func() -> void:
		game.sound.effect("clay", 1.1, 0.6)
		game.buzz(0.4)
		push.call())
	t.tween_interval(0.7)
	t.tween_property(crab, "bump", 0.0, 1.8).set_trans(Tween.TRANS_SINE)
	await t.finished
	game.moods.lent = false
	_trying = false
	game.sim.mark_seen(TRIED)
	game.save()
	game.story_play.say_all([StoryJobs.words().first_hour.cup])
