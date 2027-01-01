class_name Elevenths
extends RefCounted
## Wren's boats (data/story/beside_4.json, "own_boats"): ten in a row along the jetty and then eleven, a name for the last, and all of
## them out to sea with a candle in each while it gets dark. They go past home that same evening (core/tides.gd, "paper_boats").

const Things := preload("res://look/models/story/things_beside_4.gd")
const WHO := "boat_child"
const SENDS := "f_boats"
const ALL := 11
const ROW := [7.15, 12.0, 0.33]  ## Where the first stands on the jetty, on the grid of the cove, and how far apart they are.
const TOP := 0.50  ## Of the jetty.
const OFF_END := Vector3(0.1, 0.0, 9.3)  ## Where they are put down on the water.
const NAMES := ["The Other Teacup", "Unsinkable Four", "Somebody's"]
const ONE_BY_ONE := 1.5  ## Seconds between two of them.
const OUT := 20.0  ## And how long each can be seen on its way.
const YOURS := 14.0  ## Somebody who doesn't touch the last one sees it go all the same.

var game: Node
var part: StoryPart  ## play/story/beside_4.gd
var _boats: Array[Node3D] = []
var _gone := {}  ## {which: seconds since it was put down}
var _shown := ""
var _on: Node
var _waits: Node3D  ## What a touch is waited for: the last boat, or the paper.
var _paper: Node3D
var _folds := 0
var _faces := 0.3  ## Which way up the paper lies, for whoever folds it.
var _close := false


func _init(main: Node, of: StoryPart) -> void:
	game = main
	part = of


func step(dt: float) -> void:
	if game.shore == null or game.shore.place != CoveStory.PLACE:
		_boats.clear()
		_gone.clear()
		_shown = ""
		_waits = null
		_close = false
		_folds = 0
		return
	if _gone.is_empty():
		_lay_out()
	for i: int in _gone:
		if _gone[i] < 1.1 or not is_instance_valid(_waits) or _waits != _boats[i]:  # Yours lies on the water until it is let go.
			_gone[i] += dt
		_drifts(i, _gone[i])


# --- The row ------------------------------------------------------------------------------------------------------------


func _count() -> int:
	var sim: Sim = game.sim
	if StoryJobs.is_done(sim, "boat_send") or not Folk.guests_at(sim, CoveStory.PLACE).has(WHO):
		return 0
	return ALL if StoryJobs.is_done(sim, "boat_fold") else ALL - 1


func _lay_out() -> void:
	var n := _count()
	var has_paper := StoryJobs.is_open(game.sim, StoryJobs.by_id("boat_fold"))
	var key := "%d %d %s %d" % [game.shore.get_instance_id(), n, has_paper, _folds]
	if key == _shown:
		return
	_shown = key
	for b: Node3D in _boats:
		if is_instance_valid(b):
			b.queue_free()
	_boats.clear()
	for i in n:
		_boats.append(_boat(i, false))
	if is_instance_valid(_paper):
		_paper.queue_free()
	_paper = null
	if has_paper:
		var m := MeshKit.new(89)
		Things.draw(m, "fold_%d" % _folds, Transform3D.IDENTITY, Callable())
		var spot: Array = StoryJobs.by_id("boat_fold").spots[0]
		_paper = game.look.put(m, game.shore)
		_paper.position = game.story_play._at(game.shore, spot)
		_paper.rotation.y = _faces


func _boat(i: int, lit: bool) -> Node3D:
	var m := MeshKit.new(90 + i)
	Things.paper_boat(m, lit)
	var b: Node3D = game.look.put(m, game.shore)
	b.position = _in_row(i)
	b.rotation.y = 0.12 * sin(i * 2.1)
	return b


func _in_row(i: int) -> Vector3:
	return Vector3(ROW[0] - 7.5, TOP, ROW[1] - 7.5 + ROW[2] * i)


## Down onto the water, and away past the crab's claw, each a little to one side of the one before.
func _drifts(i: int, t: float) -> void:
	var b := _boats[i]
	if not is_instance_valid(b):
		return
	var down := smoothstep(0.0, 1.0, t / 1.2)
	var go := maxf(0.0, t - 1.0)
	var at := OFF_END + Vector3(3.2 * smoothstep(0.0, 1.0, go / OUT) + 0.25 * sin(i * 2.4) * minf(1.0, go * 0.3), 0, 0.62 * go)
	at.y = -0.02 + 0.03 * sin(go * 1.9 + i)
	b.position = _in_row(i).lerp(at, down) + Vector3(0, 0.45 * sin(down * PI), 0)
	b.rotation = Vector3(0.06 * sin(go * 1.6 + i), 0.16 * sin(go * 0.5 + i), 0.06 * sin(go * 1.3 + i * 2.0)) * down
	b.visible = go < OUT + 6.0


# --- A name -------------------------------------------------------------------------------------------------------------


func names() -> bool:
	var which: int = await part.game.story_play.chooses("What does it say on the side?", NAMES)
	if which < 0:
		return false
	StoryJobs.answer(game.sim, "boat_name", which)
	return true


# --- Four folds ---------------------------------------------------------------------------------------------------------


const HAT := 2  ## After which of them somebody has something to say.


## Seen from where the player stands. Each touch on the paper is a fold, and it can be left and taken up again.
func fold() -> bool:
	_lay_out()
	if not is_instance_valid(_paper):
		return false
	var shore: Shore = game.shore
	var to: Vector3 = _paper.global_position - game.person.global_position
	_faces = atan2(to.x, to.z) + PI - shore.global_rotation.y
	_paper.rotation.y = _faces
	_look_at(_paper.global_position, {"high": 1.9, "low": 0.5, "pitch": 0.95})
	while _folds < 4:
		if not await _touched(_paper, INF):
			_looks_up()
			return false
		game.person.action = "pat"
		game.sound.effect("page", 1.0 + 0.06 * _folds, 0.9)
		await part._for(0.45)
		if game.shore != shore:
			return false
		_folds += 1
		_lay_out()
		if _folds == HAT + 1:
			game.story_play.say_all(["boat_child: That's the hat bit. Everybody stops at the hat bit."])
		await part._for(0.5)
		game.person.action = ""
	await part._for(1.6)
	_looks_up()
	_folds = 0
	return game.shore == shore


func _look_at(at: Vector3, how: Dictionary) -> void:
	_close = true
	game.close.work_at(game.person, at, game.person.global_position, how, func() -> bool: return _close)


func _looks_up() -> void:
	_close = false
	game.close.stop_work()


## Waits until that has been touched, or for so many seconds. False once the player has gone off to do something else.
func _touched(what: Node3D, left: float) -> bool:
	_waits = what
	var shore: Shore = game.shore
	while is_instance_valid(_waits) and left > 0.0:
		await part._for(0.1)
		left -= 0.1
		if game.shore != shore or not game.close.is_at_work():
			_waits = null
			return false
	_waits = null
	return true


# --- In order -----------------------------------------------------------------------------------------------------------


func send() -> bool:
	var shore: Shore = game.shore
	_lay_out()
	if shore == null or _boats.size() < ALL:
		return false
	if not await part._walk([Vector2i(8, 15)]):
		return false
	evening()
	game.person.look_at_point(shore.to_global(OFF_END), 3.0)
	game.story_play.say_all(["boat_child: Not yet. Not yet. They've got to be in order.", "boat_child: Now."])
	await part._for(2.0)
	_look_at(shore.to_global(OFF_END + Vector3(0.25, 0.2, 1.2)), {"high": 3.4, "low": 0.5, "pitch": 0.42})
	await part._for(3.5)
	for i in ALL:
		if game.shore != shore:
			return _stops()
		_light(i)
		if i == ALL - 1:
			_gone[i] = 0.0
			game.sound.shimmer(0.8)
			await _touched(_boats[i], YOURS)
			if game.shore != shore:
				return _stops()
			break
		await part._for(0.35)
		_gone[i] = 0.0
		await part._for(ONE_BY_ONE)
	await part._for(6.0)
	_looks_up()
	if game.shore != shore:
		return _stops()
	if not Favours.of(game.sim).done.has(SENDS):
		Favours.ask(game.sim, SENDS, game.clock.now())
	return true


func _light(i: int) -> void:
	_boats[i].queue_free()
	_boats[i] = _boat(i, true)
	game.sound.effect("match", 1.0, 0.5)


func _stops() -> bool:
	_close = false
	_gone.clear()
	_shown = ""
	return false


## It gets dark over it, and stays dark for them to be seen from home.
func evening() -> void:
	if game.light_now() not in ["dusk", "night"]:
		game.light_goes("dusk")
	game._rested = "dusk"
	game._set_dark()


func night_at_home() -> void:
	if StoryJobs.is_done(game.sim, "boat_send") and not Deeds.met(game.sim, [{"tide": "paper_boats"}]) and game._rested == "dusk":
		game.rest_until("night")


## How far a touch is from what waits for one.
func gap(at: Vector2) -> float:
	if not is_instance_valid(_waits):
		return INF
	var to := _waits.global_position
	var off: float = INF if game.view.is_position_behind(to) else game.screen_gap(to, at)
	return off * 0.5 if off < game.REACH * 2.4 else INF


func tap() -> void:
	_waits = null
