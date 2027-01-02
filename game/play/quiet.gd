class_name Quiet
extends Node
## Sitting still. After a few seconds without a touch the words and buttons go, the view sinks to where the horizon is,
## and about once a minute it shuts its eyes and opens them somewhere else. The first touch only brings everything back.
## It is also what happens when the game is left open beside somebody, so it draws less, lets the phone lock when it
## should, and begins a new visit when hours have gone by. Nothing in here ever asks for anything.

const SETTLE := 8.0  ## Seconds without a touch before someone sitting down has settled.
const STAND := 45.0  ## The same for someone standing about, who sits down first.
const LIE := 15.0  ## Seconds in the hammock before the question of when to get up goes away by itself.
const STAND_NEW := 150.0  ## And on the very first visit, when they may be waiting for Nipper.
const HELLO := 20.0  ## Rest longer than this, and the first touch does nothing but bring everything back.
const FRESH := 25.0  ## Seconds since a touch in which somebody is certainly still looking.
const STAY := [44.0, 62.0]  ## How long each view lasts.
const SHUT := 0.9
const OPEN := 1.4
const AGAIN := 40.0  ## Seconds a view is kept after the player has turned it.
const DEEP := 300.0  ## After this long nobody is likely to be watching closely.
const DIM_AFTER := 600.0
const DIM := 0.20
const ON_BATTERY := 2700.0  ## How long the phone is kept from locking when it isn't charging.
const SAVING := 900.0  ## In Low Power Mode.
const PLAYING := 90.0  ## In play and on pages. After that the phone locks when its owner has told it to.
const BRING_AFTER := 25.0
const SLIP := 14.0

var game: Node
var veil := 0.0  ## How far the eyes are shut.
var words_gone := 0.0  ## How far the words and buttons have faded, 0 to 1.
var views := QuietViews.new(self)
var _on := false
var _for := 0.0  ## Seconds of rest so far.
var _shut := -1.0  ## Seconds into closing the eyes, or -1.
var _open := 0.0
var _next := {}
var _left := 0.0  ## Seconds this view has left.
var _check := 0.0
var _asked := false  ## Somebody in the hammock has been asked when to get up.
var _dozes := false  ## Nipper has fallen asleep beside them.
var _hold := 0.0  ## Seconds to let them get comfortable first.
var _goal_gone := 0.0
var _spoilt := 0.0  ## How long something has been in the way of it.
var _view := {}
var _dim := 0.0
var _before := {}
var _fingers := {}
var _from := Vector2.ZERO
var _slid := 0.0
var _spun_at := -9.0  ## When a finger last turned the view, counted as _for is.
var _down := 0.0
var _kept_on := true
var _look_in := 0.0
var _step := 0
var _brought := ""  ## What Nipper will say about something he set down meanwhile.
var _tried := false
var _watch := {}  ## Something out there to look at for a while.


func _init(main: Node) -> void:
	game = main


## Whether somebody has settled down.
func lies_down() -> void:
	_asked = true
	game.travel.touched()


func resting() -> bool:
	return _on


## Whether everybody else should keep quiet: they are resting, or busy with one of the small quiet things.
func hushes() -> bool:
	return _on or game.pastimes.is_on()


## Whether the player is certainly looking, so that something new may begin.
func is_watched() -> bool:
	return game.travel.untouched < FRESH


func sees_far() -> bool:
	return _on and _view.get("far", false)


## Seconds of rest so far, for whoever comes closer to someone who sits still.
func still_for() -> float:
	return _for if _on else 0.0


# --- Every frame ------------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	if _asked:
		_asked = game.hud.is_open()
		if _asked and game.travel.untouched > LIE:  # No answer is an answer: they have put the phone aside.
			_asked = false
			game.lie_back()
	_down += dt
	_hold = maxf(0.0, _hold - dt)
	var pastime: bool = game.pastimes.is_on()
	if _on:
		_for += dt
		if not _may_go_on():
			wake()
		else:
			_rest(dt)
	elif not pastime and _may_settle():
		var waited: float = game.travel.untouched
		if _place() == "stand":
			if waited > (STAND_NEW if game.sim.is_first_visit() else STAND):
				_sit_down()
		elif waited > (SETTLE if game.sim.seen("nudged") else STAND) and _hold <= 0.0:  # Whoever has never chosen a place may still be looking for how.
			_settle()
	words_gone = move_toward(words_gone, float(_on or game.sleeping.is_on()), dt / (1.5 if _on else 0.6 if game.sleeping.is_on() else 0.4))
	_goal_gone = move_toward(_goal_gone, float(_on or pastime or game.sleeping.is_on()), dt / 0.6)
	game.hud.set_rest(words_gone, _goal_gone)
	game.hud.goal_gone = _goal_gone  # Nothing else to do is mentioned over a small quiet thing either.
	game.hud.hushed = hushes()
	_eyes(dt)
	var away: bool = _on or pastime and game.travel.untouched > 60.0
	_draw_less(away)
	game.sound.set("resting", move_toward(float(game.sound.get("resting") if game.sound.get("resting") != null else 0.0), float(away), dt / 6.0))
	game.person.at_rest = float(_on)
	if _on and _for > 20.0:  # Whoever wakes, wakes him as well.
		_dozes = true
		game.nipper.asleep = true
	elif _dozes:
		_dozes = false
		game.nipper.asleep = false
	game.home.sitter = game.person if _on and game.shore == null else null
	game.home.still_for = still_for()
	_look_in -= dt
	if _look_in <= 0.0:
		_look_in = 1.0
		_keep_awake(away)


## At a friend's nobody drifts off, but the few quiet things that can be done there keep the way out of them as clear.
func step_away(dt: float) -> void:
	_goal_gone = move_toward(_goal_gone, float(game.pastimes.is_on()), dt / 0.6)
	game.hud.set_rest(0.0, _goal_gone)


## Where the player is, as far as resting goes: seat, front, crab, shore, stand, or "" where nobody rests.
func _place() -> String:
	var seated: bool = game.walker.is_seated()
	match game.mode:
		game.Mode.HOME: return "seat" if seated else "stand"
		game.Mode.SHORE: return "shore" if seated else "stand"
		game.Mode.PROW: return "front"
		game.Mode.LOOKING: return "crab"
	return ""


func _busy() -> bool:
	return game.hud.is_open() or game.hud.cloth.open or game.build.on or game.hands.busy() or game.chores.busy() or game.cooking.busy() or game.crabs.busy() \
			or game.postcards.is_open() or game.travel.busy or game.walker.is_walking() or game.stories.inside >= 0 or game.is_coming_in() \
			or game.together.party != null or game._close_for > 0.0 or game.showing.is_on() or game.person.eating > 0.0 \
			or game.scene_view.is_on()  # Nobody touches anything while they watch, and the eyes would shut over the scene.


func _may_settle() -> bool:
	return _place() != "" and not _busy() and game.hud.toast_text() == "" and game.fingers_down() == 0 and game._whale_t < 0.0 \
			and not game.stories.is_showing() and game.sim.seen("water") and not game.sim.state.crab.name == "" \
			and (not game.nipper.has_something_to_say() or game.travel.untouched > SETTLE * 3.0)  # News first, unless he can't get it out.


func _may_go_on() -> bool:
	return _place() not in ["", "stand"] and not _busy()


## Someone who has stood about untouched for a while sits down on the nearest seat, or else on the ground.
func _sit_down() -> void:
	if game.shore == null:
		var best := {}
		var near := 5.0
		for item: Dictionary in game.sim.state.home.items:
			if item.id == "hammock" or not ObjectModels.is_seat(item.id) or not game.uses.can_sit(item):
				continue
			var gap := Vector2(Sim.tile_of(item) - game.walker.tile).length()
			if gap < near and game.sim.terrace_of(Sim.tile_of(item)) == game.sim.terrace_of(game.walker.tile):
				near = gap
				best = item
		if not best.is_empty():
			game.uses.sit(best)
			_hold = SETTLE * 0.6
			return
	game.uses.sit_here(-0.3 if game.shore == null else 0.0)
	_hold = SETTLE * 0.6


func _settle() -> void:
	var first: bool = not game.sim.seen("rested")
	if first:
		game.sim.mark_seen("rested")
		game.nipper.say(game.words.quiet.first, 6.0)
		return  # He says it once ever, and then it is quiet.
	_on = true
	_for = 0.0
	_spun_at = -9.0
	_tried = false
	_brought = ""
	game.hud.kept = []
	game.hud.hush()
	_before = {"turn": game.view.turn, "tilt": game.view.tilt, "zoom": game.view.zoom, "slide": game.view.slide, "shot": game.view.shot}
	_show(views.first(_place()), false)


func _show(view: Dictionary, at_once: bool) -> void:
	_view = view
	_spoilt = 0.0
	_left = randf_range(STAY[0], STAY[1]) * (1.6 if _for > DEEP else 1.0)
	if view.is_empty():  # Nowhere better than where it is. It looks again soon.
		_left = 20.0
		return
	game.view.frame(view, [0.5, 1.6, -0.3, 1.2, 0.0])
	game.view.pace = 0.4
	if at_once:
		game.view.cut()


func _rest(dt: float) -> void:
	_left -= dt
	_check -= dt
	if _check <= 0.0 and _shut < 0.0 and _fingers.is_empty() and _open <= 0.0:
		_check = 0.5
		_spoilt = _spoilt + 0.5 if views.is_spoilt(_view) else 0.0
		if _spoilt >= 1.0:  # A claw has come to rest in front of it.
			_spoilt = 0.0
			_left = 0.0
	if _left <= 0.0 and _shut < 0.0 and _fingers.is_empty():
		_next = _watch if not _watch.is_empty() else views.another(_place(), _view)
		_watch = {}
		if _next.is_empty():
			_left = 20.0
		else:
			_shut = 0.0
	if _for > BRING_AFTER and not _tried and game.mode == game.Mode.HOME and int(game.sim.state.visit.number) >= 2 and _shut < 0.0:
		_tried = true
		_brought = game.pastimes.bring()
	if game.light_now() == "night" and _for > DIM_AFTER:
		_dim = move_toward(_dim, DIM, dt * DIM / 60.0)
	var now: float = game.clock.now()
	if _for > 120.0 and now - float(game.sim.state.visit.started_utc) >= Sim.VISIT_GAP and not game.sim.is_walking():
		Calm.turn_over(game.sim, now, game.walker.tile)
		game.stories.begin()
		game.tides.begin()
		game.pastimes.begin()
		game.islanders.begin()
		game.cups.begin()
		game.chill.place()
		game.home.refresh()
		game.home.show_animals()
		game.save()


## The eyes close and open again on another view. With nobody resting they are simply open.
func _eyes(dt: float) -> void:
	if not _on:
		_shut = -1.0
		_dim = move_toward(_dim, 0.0, dt)
		_open = move_toward(_open, 0.0, dt / 0.5)
	elif _shut >= 0.0:
		_shut += dt
		_open = clampf(_shut / SHUT, 0.0, 1.0)
		if _shut >= SHUT + 0.12:
			_shut = -1.0
			_show(_next, true)
	else:
		_open = move_toward(_open, 0.0, dt / OPEN)
	veil = lerpf(_dim, 1.0, smoothstep(0.0, 1.0, _open))


## The view while resting. Returns whether it took care of it.
func aims(dt: float) -> bool:
	if not _on or _view.is_empty():
		return false
	if _fingers.is_empty() and not game.view.still:
		game.view.turn += dt * float(_view.get("drift", 0.0)) * smoothstep(0.0, 8.0, _for)
	game.view.follow(dt, game.shore.rotation.y if game.shore else game.crab.yaw(), views.focus(_view))
	return true


## Something is going by out there. Whoever rests is shown it, after a blink, for that many seconds.
func watch(at: Vector3, seconds: float) -> void:
	if not _on:
		return
	_watch = views.towards(at)
	_left = 0.0
	await get_tree().create_timer(SHUT + 0.5).timeout
	_left = seconds


# --- Waking -----------------------------------------------------------------------------------------------------------


## Everything back as it was. With `tell`, one line about what happened meanwhile.
func wake(tell := true) -> void:
	if not _on:
		return
	var long := _for
	_on = false
	_fingers.clear()
	_shut = -1.0
	_watch = {}
	game.travel.touched()
	game.hud.hushed = false
	var view: View = game.view
	if view.shot == "framed":
		view.shot = _before.shot
		for what: String in ["turn", "tilt", "zoom", "slide"]:
			view.set(what, _before[what])
		view.pace = 1.5
		if not _view.get("near", false):  # Too far off to swing back from.
			_open = maxf(_open, 0.75)
			view.cut()
	_view = {}
	var news: Array = game.hud.kept
	game.hud.kept = []
	if not tell:
		return
	if not news.is_empty() and long > 4.0:
		game.hud.say(news[0], news[1], news[2])
	if _brought != "":
		game.nipper.later(_brought)


## Wide awake, with nothing left over the picture, for a scene that is about to take the view.
func wake_at_once() -> void:
	wake(false)
	_open = 0.0
	_dim = 0.0
	veil = 0.0


## Every touch while resting comes here first. Early on it wakes everything and does what it always does. Later the
## first touch only says hello, and a finger sliding over the picture looks round without ending the rest.
func takes(event: InputEvent) -> bool:
	if not _on or not (event is InputEventScreenTouch or event is InputEventScreenDrag):
		return false
	if _for < HELLO and event is InputEventScreenTouch and event.pressed and _fingers.is_empty():
		wake()
		return false
	if event is InputEventScreenTouch:
		if event.pressed:
			if _fingers.is_empty():
				_from = event.position
				_slid = 0.0
				_down = 0.0
			else:
				_slid = 999.0
			_fingers[event.index] = event.position
		else:
			var was := _fingers.erase(event.index)
			_slid = maxf(_slid, event.position.distance_to(_from))
			if was and _fingers.is_empty() and _slid < SLIP and _down < game.TAP_TIME:
				var view: View = game.view
				var sure: bool = _slid <= game.SURE_SLIP and _for - _down - _spun_at >= game.TURNING  # As is_sure() in main.gd.
				if not sure or not game.pastimes.tap_resting(event.position, view.project_ray_origin(event.position), view.project_ray_normal(event.position)):
					wake()
	elif _fingers.has(event.index):
		_fingers[event.index] = event.position
		_slid = maxf(_slid, event.position.distance_to(_from))
		if _slid >= SLIP and _fingers.size() == 1 and game.view.can_move():
			game.view.spin(event.relative * 0.7)
			_spun_at = _for
			_left = maxf(_left, AGAIN)
	return true


## The phone has taken the fingers away. That is no touch, so the rest goes on.
func lose_fingers() -> void:
	_fingers.clear()


## A free place for something beside whoever is resting, or far away when there is none.
func beside_player(id: String) -> Vector2i:
	var here: Vector2i = game.walker.tile
	for r in range(1, 4):
		for x in range(-r, r + 1):
			for y in range(r, -r - 1, -1):
				var t := here + Vector2i(x, y)
				if maxi(absi(x), absi(y)) == r and game.sim.can_place(id, t, 0) and game.sim.terrace_of(t) == game.sim.terrace_of(here) and t != game.nipper._tile:
					return t
	return Vector2i(-99, 0)


# --- Being kind to the phone ------------------------------------------------------------------------------------------


func _draw_less(away: bool) -> void:
	var saving: bool = game.gauge.phone.get("saving", false)
	var to := 0 if not away else (2 if game.travel.untouched > DEEP or saving else 1)
	if to != _step:
		_step = to
		game.look.rest(to)


## The phone may lock by itself, except while somebody plays or rests. On its battery that ends after a while, too.
func _keep_awake(away: bool) -> void:
	var phone: Dictionary = game.gauge.phone
	var untouched: float = game.travel.untouched
	var on := untouched < PLAYING
	if away:
		on = phone.get("charging", false) or untouched < (SAVING if phone.get("saving", false) else ON_BATTERY)
	if on != _kept_on:
		_kept_on = on
		DisplayServer.screen_set_keep_on(on)


func keeps_awake() -> bool:
	return _kept_on
