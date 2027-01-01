class_name CrabMoods
extends Node
## What the giant crab does when nobody asks anything of it, and how it answers a hand. It wipes an eye, yawns when the light
## goes, blows bubbles, stretches a claw, taps along with the music, watches whatever is alive, and takes an interest in what
## you make. At night it sleeps, and one eye opens when you come near. One habit at a time, with long quiet in between.
## CrabModel knows how each of these looks. This only says when, and lets everything ease in and out again.

const LASTS := {"wipe": 4.6, "yawn": 3.4, "bubbles": 5.0, "stretch": 4.4, "watch": 6.0, "listen": 13.0}
const BIG := ["wipe", "stretch", "listen"]  ## Left out for whoever asked for less movement.
const QUIET := [16.0, 38.0]  ## Seconds between two habits.
const NEAR := 6.5  ## This close to its face, a sleeping crab knows you are there.
const LONG_AWAY := 3600.0  ## Seconds away after which it looks for you.
const SLOW := 420.0  ## Points a second. A hand that moves faster than this is turning the view, not stroking.
const MEANT := ["eye", "face"]  ## Where a stroke can begin. The rest of it is so large that a finger there is mostly turning the view.
const EYES := ["travel", "see", "see_again", "give"]  ## Ideas for which its eyes are the thing to touch.
const ASK_AFTER := 7.0  ## Seconds without a touch before it looks at whoever is playing.
const ASK_AGAIN := 16.0
const ASKS := 4  ## In one visit.
const STROKE := {"eye": 1.0, "face": 1.0, "claw": 0.6, "shell": 0.45}  ## What can be stroked, and how fast at most.

var lent := false  ## The story has one of its claws for a moment (play/story).
var game: Node
var habit := ""
var stroking := ""  ## The part under the player's hand.
var _side := 0
var _t := 0.0
var _next := 9.0
var _last := ""
var _hand := {}  ## What the finger came down on.
var _petted := 0.0  ## Seconds it still enjoys the last stroke.
var _hum := 0.0
var _offer_for := 0.0  ## Seconds left of holding a claw out.
var _wink_for := 0.0
var _chew_for := 0.0
var _waking := -1.0  ## Seconds since it began to wake for somebody who was away, or -1.
var _light := ""
var _was_near := false
var _peep_for := 0.0
var _watched: Node3D
var _made_at := Vector3.ZERO  ## Where something was last being made.
var _admire := 0.0
var _half := -1  ## The half bar it last tapped to.
var _love := 0.0
var _asks := 0.0  ## Seconds until it next catches your eye.
var _asking := 0.0  ## Seconds left of doing so.
var _asked := 0  ## How often it has on this visit.
var _visit := -1


func _init(main: Node) -> void:
	game = main


func _ready() -> void:
	game.chores.finished.connect(_on_finished)


# --- Every frame --------------------------------------------------------------------------------------------------


## Comes after everything else has said what the crab should do, and before the crab moves.
func step(dt: float) -> void:
	var crab: CrabModel = game.crab
	var light: String = game.light_now()
	if light != _light:
		if _light != "" and light in ["dusk", "night"]:  # The light goes, and it yawns.
			_next = randf_range(2.0, 5.0)
			_last = "dark"
		_light = light
	_wake(dt)
	_sleep(dt, light)
	_petted = maxf(0.0, _petted - dt)
	_offer_for = maxf(0.0, _offer_for - dt)
	_wink_for = maxf(0.0, _wink_for - dt)
	_chew_for = maxf(0.0, _chew_for - dt)
	_admire = maxf(0.0, _admire - dt)
	_have_habits(dt)
	_ask(dt)
	_attend()
	_stroked(dt)
	crab.night = move_toward(crab.night, {"dusk": 0.5, "night": 1.0}.get(light, 0.0), dt * 0.4)
	_pose(dt)


## Whether it is at rest and nothing is asked of its body just now.
func is_free() -> bool:
	return game.mode in [game.Mode.HOME, game.Mode.PROW, game.Mode.LOOKING, game.Mode.SHORE] and not game.travel.busy \
			and (game.ashore.near <= 0.0 or game.shore != null) and game.crab.offer <= 0.0 and game.crab.tap_claw <= 0.0 and game.crab.tuck_for <= 0.0


func _have_habits(dt: float) -> void:
	if habit != "":
		_t += dt
		if _t > LASTS[habit] or not is_free() or stroking != "" or _petted > 0.0 or (habit in BIG and game.crab_is_moving()):
			_last = habit
			habit = ""
			_next = randf_range(QUIET[0], QUIET[1])
		return
	if not is_free() or stroking != "" or _petted > 0.0 or _waking >= 0.0 or game.crab.happy > 0.0 or game.crab.asleep > 0.0 or not game.chores.jobs.is_empty():
		return
	_next -= dt
	if _next <= 0.0:
		_begin("listen" if _hears_music() and _last != "listen" and _can("listen") else _choose())


func _can(which: String) -> bool:
	return which not in BIG or not (game.less_motion() or game.crab_is_moving() or _arms_busy())


func _arms_busy() -> bool:
	var crab: CrabModel = game.crab
	return crab.wipe > 0.0 or crab.stretch > 0.0 or crab.bump > 0.0


func _choose() -> String:
	if _last == "dark":
		return "yawn"
	var some := ["wipe", "bubbles", "stretch", "watch", "watch"]
	if _light in ["dusk", "night"]:
		some.append("yawn")
	some = some.filter(func(h: String) -> bool: return h != _last and _can(h))
	return some.pick_random()


## Does this now. Also for pictures and tests.
func _begin(which: String) -> void:
	habit = which
	_t = 0.0
	# Mostly with the side that can be seen.
	var seen := int((game.crab.transform_here().affine_inverse() * (game.view.global_position / CrabModel.SIZE)).x > 0.0)
	_side = seen if randf() < 0.75 else 1 - seen
	if which == "watch":
		_watched = _somebody()
		if _watched == null:
			habit = ""
			_next = 6.0


func _hears_music() -> bool:
	return game.sound.tune_playing()


## Something alive that it can see: birds before anybody else.
func _somebody() -> Node3D:
	if game.new_shell.is_out() and randf() < 0.6:
		return game.new_shell.empty.body
	if Bay.calls(game.sim) and not game.shore and Landmarks.nodes.has(Bay.PLACE) and Landmarks.nodes[Bay.PLACE].visible and randf() < 0.7:
		return Landmarks.nodes[Bay.PLACE]
	var all := []
	var birds: Array = game.wildlife.in_sight()
	var animals: Dictionary = game.shore.animals if game.shore else game.home.animals
	for id: String in animals:
		if is_instance_valid(animals[id]) and animals[id].is_visible_in_tree():
			(birds if id in ["gull", "honeyeater", "heron", "penguin"] else all).append(animals[id])
	var small: SmallCrabs = game.crabs.ashore if game.shore else game.crabs.at_home
	for p: SmallCrabs.Pal in small.pals if small else []:
		if is_instance_valid(p.node) and p.node.is_visible_in_tree():
			all.append(p.node)
	if not birds.is_empty() and randf() < 0.7:
		return birds.pick_random()
	return all.pick_random() if not all.is_empty() else null


# --- What it looks at, and how it feels about it -------------------------------------------------------------------


func _attend() -> void:
	var crab: CrabModel = game.crab
	crab.feeling = "content"
	var at := Vector3.INF
	var love := 0.0
	if _light == "night" and crab.asleep <= 0.0 and game.travel.untouched > 5.0:
		crab.feeling = "sleepy"
	if habit == "watch" and is_instance_valid(_watched) and _watched.is_visible_in_tree():
		at = _watched.global_position + Vector3(0, 0.3, 0)
		crab.feeling = "curious"
		love = 0.4
	var gift: Dictionary = game.hands.carrying
	if gift.get("how") in ["gift", "dish"] and is_instance_valid(gift.get("node")):
		at = gift.node.global_position
		crab.feeling = "curious"
		love = 1.0
	elif game.postcards.framing and not game.travel.busy:
		at = game.view.global_position
		crab.feeling = "delighted"
	elif not game.travel.seated and game.shore == null:
		if _is_making():
			at = _made_at
			crab.feeling = "curious"
		elif _admire > 0.0:
			at = _made_at
			love = 0.6
	if at == Vector3.INF and _asking > 0.0:
		at = game.view.global_position
		crab.feeling = "curious"
	if stroking != "" or _petted > 0.0:
		at = game.view.global_position
		crab.feeling = "blissful"
		love = 1.0
	if _waking >= 0.0:
		at = _search()
		love = float(_waking > 4.6)
		crab.feeling = "sleepy" if _waking < 1.8 else "curious"
	if at != Vector3.INF:
		crab.look_at_point(at, 0.3)
		crab.wander = -1
	_love = love


## While its eyes are what there is to touch, it looks at the player now and then and blinks slowly. No mark is needed:
## somebody who looks at you is somebody you can touch.
func _ask(dt: float) -> void:
	var visit := int(game.sim.state.visit.number)
	if visit != _visit:
		_visit = visit
		_asked = 0
	var idle: bool = game.mode == game.Mode.HOME and is_free() and habit == "" and _waking < 0.0 and game.crab.asleep <= 0.0 \
			and game.nipper.idea.get("id", "") in EYES and game.travel.untouched > ASK_AFTER and not game.hud.is_open() \
			and not game.nipper.is_talking() and not game.hands.busy() and not game.rooms.on()
	if not idle:
		_asking = 0.0
		_asks = 0.0
		return
	if _asking > 0.0:
		var before := _asking
		_asking -= dt
		if before > 2.0 and _asking <= 2.0:  # Once it has found you.
			game.crab.slow_blink = 1.5
		return
	_asks -= dt
	if _asks <= 0.0 and _asked < ASKS and _is_seen():
		_asking = 3.4
		_asks = ASK_AGAIN
		_asked += 1


func _is_seen() -> bool:
	for i in 2:
		if game.view.is_position_in_frustum(game.crab.eye(i)):
			return true
	return false


## Whether something is being put together or planted, and where.
func _is_making() -> bool:
	for job: Dictionary in game.chores.jobs:
		if job.has("pieces") and is_instance_valid(job.node):
			_made_at = job.node.global_position + Vector3(0, 0.4, 0)
			return true
	return false


func _on_finished(kind: String, _id: String) -> void:
	if kind in ["build", "sow"] and game.shore == null:
		_admire = 3.0
		game.crab.happy = maxf(game.crab.happy, 2.6)


## It was given something, and eats it.
func eat() -> void:
	_chew_for = 3.4


# --- Night --------------------------------------------------------------------------------------------------------


func _sleep(dt: float, light: String) -> void:
	var crab: CrabModel = game.crab
	var may: bool = crab.drowsy and light == "night" and habit == "" and _waking < 0.0 and stroking == "" and _petted <= 0.0 and crab.happy <= 0.0 \
			and game.mode in [game.Mode.HOME, game.Mode.LOOKING]
	crab.asleep = move_toward(crab.asleep, float(may), dt * (0.22 if may else 0.9))
	var near: bool = game.person.global_position.distance_to(crab.face()) < NEAR
	if near and not _was_near and crab.asleep > 0.9:
		crab.peeping = 0 if crab.eye(0).distance_squared_to(game.person.global_position) < crab.eye(1).distance_squared_to(game.person.global_position) else 1
		_peep_for = 5.0
	_was_near = near
	_peep_for = maxf(0.0, _peep_for - dt)
	if _peep_for <= 0.0:
		crab.peeping = -1
	else:
		crab.look_at_point(game.person.global_position + Vector3(0, 1.0, 0), 0.3)
		crab.wander = -1


# --- Somebody comes back ------------------------------------------------------------------------------------------


## The game has been opened again. After a good while away it is woken by that, looks round, and finds you.
func opened(seconds_away: float) -> void:
	habit = ""
	_next = randf_range(12.0, 20.0)
	stroking = ""
	_petted = 0.0
	if seconds_away > LONG_AWAY:
		_waking = 0.0
		game.crab.asleep = 1.0


func _wake(dt: float) -> void:
	if _waking < 0.0:
		return
	var before := _waking
	_waking += dt
	var crab: CrabModel = game.crab
	crab.drowsy = false
	crab.peeping = 0 if _waking < 1.8 else -1
	crab.asleep = 1.0 if _waking < 1.4 else move_toward(crab.asleep, 0.0, dt * 1.6)
	if before < 4.6 and _waking >= 4.6:
		crab.happy = 2.2
		crab.slow_blink = 1.5
	if _waking > 7.0 or not is_free():
		_waking = -1.0


## One way, the other way, and there you are.
func _search() -> Vector3:
	if _waking > 4.2:
		return game.person.global_position + Vector3(0, 1.0, 0)
	var way := -0.9 if _waking < 3.0 else 0.9
	var yaw: float = game.crab.yaw() + way
	return game.crab.position + Vector3(sin(yaw) * 20.0, 9.0, cos(yaw) * 20.0)


# --- A hand on it -------------------------------------------------------------------------------------------------


## A finger has come down. Remembers what was under it, in case it begins to stroke.
func press(at: Vector2) -> void:
	_hand = {}
	if game.mode in [game.Mode.HOME, game.Mode.PROW, game.Mode.LOOKING, game.Mode.SHORE] and is_free():
		_hand = _under(at)


## What of the crab is under a touch, unless the home or the land is in front of it.
func _under(at: Vector2) -> Dictionary:
	if game.shore == null and not game.travel.seated and not game.hands.thing_at(at).is_empty():
		return {}
	var origin: Vector3 = game.view.project_ray_origin(at)
	var ray: Vector3 = game.view.project_ray_normal(at)
	if game.travel.eye_gap(at) < 34.0:  # Eyes are small from the garden.
		var side := 0 if game.screen_gap(game.crab.eye(0), at) < game.screen_gap(game.crab.eye(1), at) else 1
		return {"what": "eye", "side": side, "along": origin.distance_to(game.crab.eye(side))}
	if game.shore == null and game.home.tile_under(origin, ray) != null:
		return {}
	return game.crab.touched(origin, ray)


## The finger has begun to move, this fast. Returns whether it strokes the crab, so that the view stays where it is.
func strokes(at: Vector2, speed: float) -> bool:
	if stroking == "" and not _hand.is_empty():
		if _hand.what in MEANT and speed < SLOW * STROKE.get(_hand.what, 0.0) and is_free():
			stroking = _hand.what
			_side = _hand.side
			_hum = 0.0
		_hand = {} if stroking == "" else _hand
	if stroking == "":
		return false
	var here := _under(at)
	if not here.is_empty() and STROKE.has(here.what):
		stroking = here.what  # The hand wanders from one part to the next.
		_side = here.side
	return true


func let_go() -> void:
	_hand = {}
	if stroking == "":
		return
	stroking = ""
	_petted = 1.6
	game.scratch()


func _stroked(dt: float) -> void:
	if stroking == "":
		return
	if game.fingers_down() != 1:
		let_go()
		return
	_petted = 0.6
	if stroking == "claw":
		_offer_for = 0.8
	_hum -= dt
	if _hum <= 0.0:  # Low and slow, for as long as the hand is there.
		_hum = 4.5
		game.sound.effect("crab", 0.62, 0.35)
		game.buzz(0.12)


## A short touch. Each part answers in its own way.
func touch(at: Vector2) -> String:
	var hit := _under(at)
	if hit.is_empty() or not is_free():
		return ""
	habit = ""
	_next = maxf(_next, 8.0)
	_side = hit.side
	match hit.what:
		"eye":
			_wink_for = 0.55
		"face":
			_petted = 1.8
		"claw":
			_offer_for = 1.9
		"leg":
			game.crab.slow_blink = 1.5
	return hit.what


# --- How far along all of it is ------------------------------------------------------------------------------------


## Rises at the start, holds, and falls again before the end.
func _part(which: String, rise: float, fall: float) -> float:
	return smoothstep(0.0, rise, _t) * smoothstep(LASTS[which], LASTS[which] - fall, _t) if habit == which else 0.0


func _pose(dt: float) -> void:
	var crab: CrabModel = game.crab
	var quick := dt * (4.0 if crab.offer > 0.0 or crab.tap_claw > 0.0 else 1.5)
	if not _arms_busy():
		crab.wipe_side = _side
		crab.stretch_side = _side
		if not lent:
			crab.bump_side = _side
	var free: bool = is_free()
	crab.wipe = move_toward(crab.wipe, _part("wipe", 1.2, 1.2), quick)
	crab.stretch = move_toward(crab.stretch, _part("stretch", 1.5, 1.4), quick)
	var reach := smoothstep(0.0, 0.5, _offer_for) if free and crab.wipe <= 0.0 and crab.stretch <= 0.0 and not game.less_motion() else 0.0
	if not lent:
		crab.bump = move_toward(crab.bump, reach, quick)
		crab.bump_at = bump_place(crab.bump_side, crab.transform_here())
	crab.yawn = move_toward(crab.yawn, _part("yawn", 1.0, 0.9), dt * 1.6)
	crab.bubbling = float(habit == "bubbles")
	crab.chew = move_toward(crab.chew, float(_chew_for > 0.0), dt * 4.0)
	var pet := float(stroking != "" or _petted > 0.0)
	crab.near = move_toward(crab.near, pet if stroking != "shell" else 0.3, dt * 1.6)
	crab.love = move_toward(crab.love, _love, dt * 1.5)
	var listens := 0.0
	if habit == "listen":
		listens = 0.6 if _hears_music() else 0.0
		_keep_time()
	crab.sway = move_toward(crab.sway, 0.0 if game.less_motion() else maxf(listens, 0.8 * pet), dt * 0.6)
	var side := -1.0 if _side == 0 else 1.0
	crab.tilt = move_toward(crab.tilt, side * maxf(pet, _part("watch", 1.0, 1.0)) * 0.9, dt * 1.4)
	for i in 2:
		var shut := _wink_for > 0.0 or stroking == "eye"
		crab.wink[i] = move_toward(crab.wink[i], float(shut and i == _side), dt * 6.0)


## Where a claw is held out: up in front of its face, on its own side, and never back over its head or the home.
static func bump_place(side: int, here: Transform3D) -> Vector3:
	return (here * Vector3(-3.0 if side == 0 else 3.0, 8.4, 9.4)) * CrabModel.SIZE


## A claw goes down on the first beat of each bar and again half way.
func _keep_time() -> void:
	var now: int = game.sound.music.half_bars()
	if now != _half and now >= 0:
		game.crab.beat(0.6 if now % 2 else 1.0)
	_half = now


## Somebody else's crab is being visited, or the home is being changed: nothing of this carries over.
func stop() -> void:
	habit = ""
	stroking = ""
	_petted = 0.0
	_waking = -1.0
	var crab: CrabModel = game.crab
	for what: String in ["wipe", "stretch", "bump", "yawn", "bubbling", "chew", "near", "love", "sway", "tilt", "asleep"]:
		crab.set(what, 0.0)
	crab.wink = [0.0, 0.0] as Array[float]
	crab.peeping = -1
	crab.feeling = "content"
