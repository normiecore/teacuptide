extends Pastime
## The end of the jetty in Washing Cove, where Nell waits to be brought what was in her cupboard. She and the crab have not
## stood this near to each other for a long time. Whoever is called away in the middle of it finds her there again.

const WAVES := [[0.0, 0.0], [0.8, 1.0], [4.4, 1.0], [5.4, 0.0]]
const BESIDE := Vector2i(7, 15)
const NOTES := [0, 4, 7, 12, 16, 19]
const SHOULDER := Vector3(-1.75, 2.45, 4.1)  ## Of the smaller claw, in the space of its body,
const END := Vector3(0.16, 0.02, 3.36)  ## and the very end of that claw, from the wrist.
const CUP := "first_cup"

var words: Dictionary
var _cup: Node3D
var _held := 0.0  ## How far she holds it up.
var _holds := false
var _give := 0.0
var _gives := false
var _touch := 0.0
var _wave := 99.0
var _low := 0.0
var _run := 0
var _time := 0.0


func build() -> void:
	words = game.words.jetty


func begin() -> void:
	_run += 1


## Whether a word with her is this. Everything else she has to say can wait until it has been given to her.
func is_next() -> bool:
	return Cove.is_at_the_end(game.sim) and game.shore != null and game.shore.place == "washing_cove"


func meet() -> void:
	if game.together.party:
		game.stories.say("company", 4.0)
	elif may_begin(game.shore):
		start()


func _nell() -> PersonModel:
	return game.shore.people.get("nell") if game.shore else null


func began() -> void:
	_run += 1
	_held = 0.0
	_holds = false
	_give = 0.0
	_gives = false
	_touch = 0.0
	_wave = 99.0
	_low = 0.0
	var shore: Shore = game.shore
	game.walker.enter(BESIDE, shore.at, shore.can_walk)
	game.person.rotation.y = 0.9
	var m := MeshKit.new(196)
	CupboardModels.cup(m, 0.24)
	_cup = game.look.put(m, game, _hand())
	_look_at_her()
	if Story.on and game.story_play.may_show("teacup"):
		_keeps()
		game.story_play.begin_scene("teacup", func(_was_shown: bool) -> void:
			if await _wait(0.6):  # By then she stands there again herself, and not as in the film.
				_talk(words.reason + _gentleman(), _goes_in))
		return
	_begins()


func _look_at_her() -> void:
	look_from = {"at": func() -> Vector3: return game.shore.global_transform * Vector3(0.0, 1.45, 7.5), "yaw": 2.62, "pitch": 0.10, "distance": 5.6, "fov": 50.0, "lift": 0.55, "clear": true}


func _look_at_both() -> void:
	look_from = {"at": func() -> Vector3: return game.shore.global_transform * Vector3(0.0, 2.6, 8.2), "yaw": 2.86, "pitch": 0.06, "distance": 11.5, "fov": 54.0, "lift": 1.7, "clear": true}


## From the other side, past the player, where the cup is between her and an eye.
func _look_at_cup() -> void:
	look_from = {"at": func() -> Vector3: return _hand() + Vector3(0, 0.05, 0), "yaw": 3.5, "pitch": 0.0, "distance": 7.4, "fov": 50.0, "lift": 0.0, "clear": true}


## Down over her shoulder, to see it fit.
func _look_in_cup() -> void:
	look_from = {"at": func() -> Vector3: return _hand() + Vector3(0, 0.05, 0), "yaw": 2.7, "pitch": 0.86, "distance": 4.2, "fov": 46.0, "lift": 0.0, "clear": true}


func ended() -> void:
	_run += 1
	if is_instance_valid(_cup):
		_cup.queue_free()
	_cup = null
	var nell := _nell()
	if nell:
		nell.action = ""
	var crab: CrabModel = game.crab
	crab.give = 0.0
	crab.tap_claw = 0.0
	crab.clack[1] = 0.0
	crab.sit = 0.0


## Nobody can turn round in the middle of it, but they can always go.
func back() -> void:
	game.hud.close()
	leave()


func _wait(seconds: float) -> bool:
	var run := _run
	await get_tree().create_timer(seconds).timeout
	return run == _run and on


func _talk(lines: Array, then: Callable) -> void:
	var run := _run
	game.islanders._play("nell", lines, func() -> void:
		if run == _run and on:
			game.hud.close()
			then.call())


func _begins() -> void:
	if not await _wait(0.8):
		return
	var nell := _nell()
	if nell == null:
		leave()
		return
	nell.look_at_point(game.person.face(), 6.0)
	_talk(words.gives, _she_holds_it_up)


func _she_holds_it_up() -> void:
	_holds = true
	sound("cup", 0.6, 1.0)
	_look_at_cup()
	if not await _wait(1.4):
		return
	_gives = true
	game.sound.play("crab")
	sound("rumble", 0.35, 0.8)
	say(words.comes % game.sentence_name(), 6.0)
	if not await _wait(2.5):
		return
	_look_in_cup()
	if not await _wait(1.2):
		return
	sound("clink", 0.7, 0.9)
	game.buzz(0.45)
	_touch = 1.0
	game.crab.happy = 4.0
	for i in NOTES.size():
		game.sound.effect("note", pow(2.0, (NOTES[i] - 5) / 12.0), 0.24)
		if not await _wait(0.2):
			return
	say(words.fits, 6.0)
	_nell().be_glad(5.0)
	game.person.be_glad(4.0)
	if not await _wait(4.6):
		return
	_look_at_cup()
	if not await _wait(1.0):
		return
	_talk(words.hello, _she_lets_go)


func _she_lets_go() -> void:
	_gives = false
	if not await _wait(1.0):
		return
	_holds = false
	if not await _wait(1.0):
		return
	_look_at_her()
	_talk((words.reason if Story.on else []) + _gentleman(), _all_wave)


func _gentleman() -> Array:
	return words.waved_home if Favours.is_told(game.sim, "r_bartle") else words.waved


## Kept before anything else is shown, whatever calls them away now.
func _keeps() -> void:
	var sim: Sim = game.sim
	sim.mark_seen("told:cup")
	sim.state.bag.stored_items.append({"id": CUP, "from_place": "washing_cove", "skin": null, "memory": "given", "by": "nell"})
	sim.dirty = true
	game.save()


func _into_the_satchel() -> void:
	if is_instance_valid(_cup):
		var cup := _cup
		_cup = null
		game.into_satchel(cup, cup.queue_free)
	game.hud.got(words.got)


## After the scene there is only this left to do.
func _goes_in() -> void:
	_into_the_satchel()
	if not await _wait(1.6):
		return
	leave()
	game.nipper.later(game.words.nipper.told_cup)


func _all_wave() -> void:
	_keeps()
	_holds = false
	_look_at_both()
	_into_the_satchel()
	if not await _wait(1.2):
		return
	_wave = 0.0
	_nell().play("wave")
	game.person.play("wave")
	game.crab.happy = 5.0
	game.sound.effect("crab_yes", 1.0, 0.7)
	game.buzz(0.5)
	say(words.waves % game.sentence_name(), 6.0)
	for i in NOTES.size():
		game.sound.effect("note", pow(2.0, (NOTES[i] - 5) / 12.0), 0.22)
		if not await _wait(0.24):
			return
	if not await _wait(2.0):
		return
	_nell().play("wave")
	if not await _wait(3.0):
		return
	game.sound.play("found")
	leave()
	game.nipper.later(game.words.nipper.told_cup)


# --- Every frame --------------------------------------------------------------------------------------------------------------


## Between her hands, and over her head when she holds it up.
func _hand() -> Vector3:
	var nell := _nell()
	if nell == null:
		return Vector3.ZERO
	return nell.global_transform * Vector3(0.0, 0.66, 0.38).lerp(Vector3(0.0, 1.24, 0.40), smoothstep(0.0, 1.0, _held))


func step(dt: float) -> void:
	if not on:
		return
	_time += dt
	var quick := 3.0 if game.view.still else 1.0
	_held = move_toward(_held, float(_holds), dt * quick / 1.1)
	_give = move_toward(_give, float(_gives), dt * quick / (3.0 if _gives else 1.8))
	_low = move_toward(_low, float(_gives), dt / 2.4)
	_wave += dt
	var nell := _nell()
	if nell:
		# Out to the crab with it held up, and round to whoever brought it the rest of the time.
		nell.rotation.y = lerp_angle(nell.rotation.y, 0.25 if _holds or _wave < 90.0 else PI - 0.6, 1.0 - exp(-dt * 4.0))
		nell.action = "" if _cup == null else "offer" if _holds else "hold"
	if is_instance_valid(_cup) and nell:
		_cup.global_position = _hand() + Vector3(0, -0.02 * _touch * absf(sin(_time * 3.0)) * _give, 0)
		_cup.rotation.y = nell.global_rotation.y - 0.6


## Called by main.gd just before the crab moves.
func pose_crab(crab: CrabModel) -> void:
	crab.lean = 0.0
	crab.stare = 1.0
	crab.wander = -1
	crab.sit = 0.55 * smoothstep(0.0, 1.0, _low)
	var nell := _nell()
	if nell == null:
		return
	crab.look_at_point(nell.face(), 0.3)
	# The smaller claw comes round and down, and its very end goes into the cup.
	var inside := (crab.transform * crab._body.transform).affine_inverse()
	var cup: Vector3 = inside * (_hand() + Vector3(0, 0.14 + 1.9 * (1.0 - smoothstep(0.55, 1.0, _give)), 0))
	crab.give = smoothstep(0.0, 0.6, _give)
	var points := Vector3.FORWARD
	for steep: float in [0.7, 0.6, 0.5, 0.4, 0.3, 0.2, 0.1, 0.0]:  # As far down on it as the arm is long.
		points = ((cup - SHOULDER).normalized() - Vector3(0, steep, 0)).normalized()
		var aside := Vector3.UP.cross(points).normalized()
		crab.give_wrist = cup - Basis(aside, points.cross(aside), points) * END
		if crab.give_wrist.distance_to(SHOULDER) < 4.35:
			break
	crab.give_tip = crab.give_wrist + points * 3.4
	crab.tap_side = 1
	crab.tap_claw = 0.0
	for i in WAVES.size() - 1:
		if _wave >= WAVES[i][0] and _wave <= WAVES[i + 1][0]:
			crab.tap_claw = lerpf(WAVES[i][1], WAVES[i + 1][1], smoothstep(WAVES[i][0], WAVES[i + 1][0], _wave)) * (1.0 - 0.05 * (1.0 + sin(_wave * 7.0)))
	crab.clack[1] = crab.tap_claw * maxf(0.0, sin(_wave * 7.0))
