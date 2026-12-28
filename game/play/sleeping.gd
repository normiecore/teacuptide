class_name Sleeping
extends Node
## Lying down until morning, or resting until evening. The sky goes round over the home while the player lies there, and the
## parts of the story that needed a night go on. How a night counts is in core/sleep.gd.
## In somebody else's home, or with friends about, nobody sleeps the time away: there is only lying there and getting up.

const NIGHT := 5.0  ## Seconds a night takes to go by.
const MORE := 1.6  ## And each one after the first.
const REST := 2.6
const NUMBERS := ["", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve"]

var game: Node
var _t := -1.0  ## Seconds into it, or -1.
var _long := 0.0
var _hours := 0.0  ## How many hours go by.
var _from := 0.0  ## The hour it began at.
var _to := ""
var _nights := 0
var _after := Callable()
var _quick := 1.0  ## A touch makes the rest of it go by at once.
var _before := {}


func _init(main: Node) -> void:
	game = main


func is_on() -> bool:
	return _t >= 0.0


## The question for whoever lies in a hammock or a bed.
func ask() -> void:
	var said: Dictionary = game.words.sleeping
	var out := ways()
	if out.size() < 3:  # With more the tray would hide the home. A touch beside it leaves them lying there too.
		out.append([said.lie, game.lie_back])
	game.hud.open_choice(said.ask, out + [[said.now, game.get_up]], Callable(), _news())


## What there is to choose from: {morning}, {several nights, if that is what the next part of the story takes}, {evening}. `then` is
## called when the time has gone by.
func ways(then := Callable()) -> Array:
	if game.together.away.on() or game.together.in_company():
		return []
	var words: Dictionary = game.words.sleeping
	var out := [[words.morning, until.bind("dawn", 1, then)]]
	var next := Sleep.soonest(game.sim, game.clock.now())
	var light: String = game.light_now()
	if light == "dusk" or light != "night" and _in_the_dark(next):
		out.append([words.dark, until.bind("night", 0, then)])
	elif light != "night":
		out.append([words.evening, until.bind("dusk", 0, then)])
	if int(next.get("nights", 0)) > 1:
		out.append([words.nights.format({"n": NUMBERS[next.nights]}), until.bind("dawn", int(next.nights), then)])
	return out


## Whether somebody's next part is only waiting for tonight.
func _in_the_dark(next: Dictionary) -> bool:
	return int(next.get("nights", -1)) == 0


## Who will have something to tell, and when.
func _news() -> String:
	var words: Dictionary = game.words.sleeping
	var next := Sleep.soonest(game.sim, game.clock.now())
	if next.is_empty() or game.together.away.on() or game.together.in_company():
		return ""
	var key := "tells_dark" if _in_the_dark(next) else "tells_morning" if int(next.nights) == 1 else "tells_nights"
	return words[key].format({"who": Named.about(next.who).name, "n": NUMBERS[next.nights]})


## The time goes by until then: "dawn" after so many nights, or "dusk" or "night" today.
func until(light: String, nights: int, then := Callable()) -> void:
	game.hud.close()
	_from = game.hud.dial.hour
	_to = light
	_nights = nights
	_after = then
	_hours = fposmod(Look.hour_of(light) - _from, 24.0)
	if nights > 0:
		_hours += 24.0 * (nights - 1 + int(_hours < 6.0))
	_long = NIGHT + MORE * (nights - 1) if nights > 0 else REST
	_quick = 1.0
	_t = 0.0
	game.hud.hush()
	_look_up()


## The view sinks to where the sky is, if there is one.
func _look_up() -> void:
	_before = {}
	if game.rooms.on() or game.stories.inside >= 0:
		return
	var view: Dictionary = game.quiet.views.first("seat")
	if view.is_empty():
		return
	_before = {"turn": game.view.turn, "tilt": game.view.tilt, "zoom": game.view.zoom, "slide": game.view.slide, "shot": game.view.shot}
	game.view.frame(view, [0.5, 1.6, -0.3, 1.2, 0.0])


func aims(dt: float) -> bool:
	if not is_on() or _before.is_empty():
		return false
	game.view.follow(dt, game.crab.yaw(), game.quiet.views.focus(game.view.framed))
	return true


## The hour the sky shows meanwhile, or -1.
func hour() -> float:
	return fposmod(_from + _hours * smoothstep(0.0, 1.0, _t / _long), 24.0) if is_on() else -1.0


func step(dt: float) -> void:
	if not is_on():
		return
	if game.mode != game.Mode.HOME:  # Something else has begun.
		_end()
		return
	_t += dt * _quick
	if _t >= _long:
		_end()


## Every touch comes here first while the time goes by, and only hurries it.
func takes(event: InputEvent) -> bool:
	if not is_on():
		return false
	if event is InputEventScreenTouch and event.pressed:
		_quick = 5.0
	return true


func _end() -> void:
	_t = -1.0
	var now: float = game.clock.now()
	if _nights > 0:
		Sleep.through(game.sim, now, _nights)
	game.rest_until(_to)
	if game.person.action == "lie":
		game.walker.enter(game.walker.tile, game.home.tile_middle, game.open_at_home)
	if not _before.is_empty() and game.view.shot == "framed":
		game.view.shot = _before.shot
		for what: String in ["turn", "tilt", "zoom", "slide"]:
			game.view.set(what, _before[what])
		game.view.pace = 1.5
	_before = {}
	game.travel.touched()
	if _nights > 0:
		game.furniture.sets.parlour.slept()
		if not game.sim.seen("slept") and game.sim.state.home.plants.any(func(p: Dictionary) -> bool: return not game.sim.is_grown(p)):
			game.sim.mark_seen("slept")
			game.nipper.later(game.words.sleeping.garden)
	if _after.is_valid():
		_after.call()
	game.save()
