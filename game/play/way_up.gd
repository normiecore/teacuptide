class_name WayUp
extends Node
## Ledges at home that are too high to step up (Walker.STEEP) need a ladder, steps or a rope, up and down. Somebody who is sent
## over one that has none walks up to it, a pale ladder stands there, and one button puts a real one up. Then they go on.
## Nobody is ever shut in: whoever nothing leads away from slides down, or scrambles up if they have no wood (world/walker.gd).
## So do guests and scenes, who can't put a ladder up.
## Homes from before this, and a shell somebody moves to, get the ladders they need once, for nothing.
## What is said: the lines of "ropes" in data/home/ropes.json.

const Models := preload("res://look/models/home/ropes.gd")
const STAYS := 9.0  ## Seconds the button is there.
const COMES_HOME := Vector2i(2, 4)  ## As in play/ashore.gd.
const KEY := "way_up"
const DONE := "ways_up:%d"  ## Seen once the ladders a shell needs have been put up, with its number.

var game: Node
var _want := {}  ## What they are on their way to: {at, next, up, foot, turn, targets, beside, home}. They stand on `at`, and `next` is where the ladder takes them.
var _pale: Node3D = null
var _goes_on := {}  ## The same while the ladder is being put up, with its uid.
var _looks_in := 0.0


func _init(main: Node) -> void:
	game = main


func _ready() -> void:
	game.walker.needs_ladder = is_needed
	game.walker.cut_off = is_cut_off
	game.walker.no_way = _no_way
	game.chores.finished.connect(_finished)


## Whether the player is on their own ground now, where they can put a ladder up.
func is_needed() -> bool:
	return game.mode == game.Mode.HOME and not game.rooms.on() and not game.together.away.on()


# --- The offer --------------------------------------------------------------------------------------------------------


func _no_way(from: Vector2i, to: Vector2i, targets: Array[Vector2i], beside: bool) -> bool:
	if not _short().is_empty() and is_cut_off():  # They can't be asked for what they have no way to fetch.
		return false
	_forget()
	var up: bool = Ladders.rise(game.sim, from, Rims.SIDES.find(to - from)) > 0.0
	var want := {"at": from, "next": to, "up": up, "foot": from if up else to, "turn": Rims.SIDES.find(to - from if up else from - to), "targets": targets.duplicate(), "beside": beside, "home": game.home}
	game.walker.go([from] as Array[Vector2i], false, func() -> void: _offer.call_deferred(want))  # Later, so that whoever sent them has seen them go.
	return true


## Whether nothing leads from where they are to the garden they come home to.
func is_cut_off() -> bool:
	var base: String = game.sim.terrace_of(COMES_HOME)
	return not game.walker.reach(game.walker.tile, Walker.Bare.NONE).keys().any(func(t: Vector2i) -> bool: return game.sim.terrace_of(t) == base)


func _offer(want: Dictionary) -> void:
	var walker: Walker = game.walker
	if not is_needed() or walker.tile != want.at or walker.is_walking() or want.home != game.home or not Ladders.fits(game.sim, want.foot, want.turn):
		return
	walker.errand += 1  # Whoever sent them doesn't wait for them any longer.
	_want = want
	walker._turn_to(game.home.tile_middle(want.next), 1.0)
	_pale = Node3D.new()
	game.home.add_child(_pale)
	var rise := Ladders.rise(game.sim, want.foot, want.turn)
	var part: MeshInstance3D = game.look.put_mesh(Models.ladder(rise), _pale, Vector3.ZERO, false)
	part.set_instance_shader_parameter("ghost", 1.0)
	_pale.position = game.home.tile_middle(want.foot)
	_pale.rotation.y = -want.turn * PI * 0.5
	var short := _short()
	game.arrange.lay_beside({"key": KEY, "offers": [["ladder" if short.is_empty() else "ladder_short", _put_up, {"faint": not short.is_empty()}]], "rect": _rect.bind(_pale, rise), "tile": want.at, "left": STAYS * game.arrange._slowly()})
	var about := {"ledge": game.content.said.ropes["high" if want.up else "deep"], "price": Satchel.list(Either.price(game.sim, Ladders.ID)), "short": Satchel.list(short)}
	_say("have" if game.sim.stored_count(Ladders.ID) > 0 else "costs" if short.is_empty() else "short", about)


func _say(key: String, about: Dictionary) -> void:
	game.hud.say(game.content.said.ropes[key].format(about), STAYS - 1.0)


## What is missing for one, or {}.
func _short() -> Dictionary:
	return {} if game.sim.stored_count(Ladders.ID) > 0 else game.satchel._short_of(Ladders.ID)


func _rect(pale: Variant, rise: float) -> Rect2:
	if not is_instance_valid(pale):
		return Rect2()
	return game.arrange._box_on_screen(pale, AABB(pale.basis * Vector3(0, 0, -0.4) - Vector3(0.3, 0, 0.3), Vector3(0.6, rise, 0.6)))


func _put_up() -> void:
	var want := _want
	_forget()
	if want.is_empty() or not Ladders.fits(game.sim, want.foot, want.turn):
		return
	if not _short().is_empty():  # What it takes is on its page, and where to find that.
		game.satchel.open("making", Ladders.ID)
		return
	var now: float = game.clock.now()
	if game.sim.stored_count(Ladders.ID) == 0:
		if not Patterns.knows(game.sim, Ladders.ID):
			game.sim.state.patterns_utc[Ladders.ID] = now
		if not game.sim.make(Ladders.ID):
			return
	var ladder: Dictionary = game.sim.place_stored(Ladders.ID, want.foot, want.turn, now)
	if ladder.is_empty():
		return
	game.hud.hush()
	game.home.refresh()
	game.hud.bump()
	game.chores.build(ladder)
	_goes_on = want.merged({"uid": int(ladder.uid)})


## It stands, so they go where they were going. What they were to do there takes another touch: a lot can have changed.
func _finished(_kind: String, id: String) -> void:
	if id != Ladders.ID or _goes_on.is_empty():
		return
	var want := _goes_on
	_goes_on = {}
	if is_needed() and want.home == game.home and not game.walker.is_walking() and (game.walker.tile - want.at).length_squared() <= 2:
		game.walker.go(want.targets, want.beside)


func _forget() -> void:
	_want = {}
	if is_instance_valid(_pale):
		_pale.queue_free()
	_pale = null


func step(dt: float) -> void:
	if _pale != null:
		if not is_instance_valid(_pale) or game.arrange._beside.get("key", "") != KEY or game.walker.is_walking():
			if game.arrange._beside.get("key", "") == KEY:
				game.arrange.something_new()
			_forget()
	_looks_in -= dt
	if _looks_in <= 0.0:
		_looks_in = 1.0
		_look_in()


## A touch on the pale ladder is a touch on its button.
func tapped(at: Vector2) -> bool:
	if _want.is_empty() or not is_instance_valid(_pale) or not _rect(_pale, Ladders.rise(game.sim, _want.foot, _want.turn)).has_point(at):
		return false
	game.sound.play("tap")
	game.arrange.something_new()
	_put_up()
	return true


# --- The ones a home already needs --------------------------------------------------------------------------------------


func _look_in() -> void:
	if game.home == null or not is_needed() or game.hud.is_open() or game.hands.busy():
		return
	var done := DONE % Shell.nth(game.sim.state)
	if game.sim.seen(done):
		return
	game.sim.mark_seen(done)
	if stand_missing() > 0:
		game.nipper.later(game.content.said.ropes.nipper)


## A ladder wherever a part of the home could only be climbed to, and no more than that. Gives how many.
func stand_missing() -> int:
	var sim: Sim = game.sim
	var walker: Walker = game.walker
	var start: Vector2i = game.free_tile_near(Vector2i(5, 5))
	var whole := walker.reach(start, Walker.Bare.BOTH)
	var out := 0
	while out < 20:
		var near := walker.reach(start, Walker.Bare.NONE)
		var best := []
		var least := INF
		for t: Vector2i in near:
			for side in 4:
				var next: Vector2i = t + Rims.SIDES[side]
				if near.has(next) or not whole.has(next):
					continue
				var up := Ladders.rise(sim, t, side) > 0.0
				var foot: Vector2i = t if up else next
				var turn := side if up else (side + 2) % 4
				if not Ladders.fits(sim, foot, turn):
					continue
				var cost := Ladders.rise(sim, foot, turn) * 3.0 + _in_the_way(t) + _in_the_way(next) + _off_middle(foot, turn)
				if cost < least:
					least = cost
					best = [foot, turn]
		if best.is_empty() or Ladders.stand(sim, best[0], best[1], game.clock.now()).is_empty():
			break
		out += 1
		game.home.refresh()
	return out


func _in_the_way(t: Vector2i) -> float:
	return 0.0 if game.open_at_home(t) else 4.0


## How far it is from the middle of the ledge, and a little more at its very end.
func _off_middle(foot: Vector2i, turn: int) -> float:
	var along := Vector2i(Rims.SIDES[turn].y, Rims.SIDES[turn].x)
	var runs := [0, 0]
	for i in 2:
		var way := along if i == 0 else -along
		while runs[i] < 8 and Ladders.rise(game.sim, foot + way * (runs[i] + 1), turn) > Walker.STEEP:
			runs[i] += 1
	return 0.25 * absi(runs[0] - runs[1]) + (1.0 if 0 in runs else 0.0)
