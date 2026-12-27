class_name BunchesPlay
extends RefCounted
## What the bunches on the walls do while the player is at home: warmth for whoever is in the room, and somebody with wings
## round the flowers. The rules are in core/bunches.gd. Which room the animals choose is in core/cosy.gd.

const FLIERS := 2
const MOST := 3  ## So many bunches have somebody round them.
const WIDE := 0.34  ## How far out they go.
const LONGER := 4.0  ## How many times as long as a fire the warmth lasts.
const ABOUT := Vector3(0, 1.36, 0.02)  ## The middle of where they fly, from the tile in front of the wall.

var game: Node
var _look_in := 0.0
var _round := {}  ## Who flies round which hook: {uid: [what they are, their node]}.


func _init(main: Node) -> void:
	game = main


func new_home() -> void:
	for uid: int in _round.keys():
		_let_go(uid)
	_look_in = 0.0


func step(dt: float) -> void:
	_look_in -= dt
	if _look_in <= 0.0:
		_look_in = 1.0
		_look()
	for uid: int in _round:
		if is_instance_valid(_round[uid][1]) and _round[uid][1].is_visible_in_tree():
			_fly(_round[uid][0], _round[uid][1], dt)


func _look() -> void:
	var home: bool = game.mode in [game.Mode.HOME, game.Mode.PROW]
	var want := {}
	for hook: Dictionary in game.sim.state.home.items if home else []:
		if hook.id == Bunches.ID and game.home.things.has(int(hook.uid)) and want.size() < MOST:
			var kind := Bunches.does(hook)
			var dark: bool = game.light_now() == "night"
			if kind == "day" and not dark or kind == "night" and dark:
				want[int(hook.uid)] = kind
	for uid: int in _round.keys():
		if _round[uid][0] != want.get(uid, "") or not is_instance_valid(_round[uid][1]):  # The thing has been drawn anew.
			_let_go(uid)
	for uid: int in want:
		if not _round.has(uid):
			_round[uid] = [want[uid], _come(want[uid], game.home.things[uid])]
	if home and game.shore == null and not game.travel.seated and Bunches.has(game.sim, game.walker.tile, "herbs"):
		Kitchen.warm_up(game.sim, game.clock.now(), LONGER)


func _let_go(uid: int) -> void:
	if is_instance_valid(_round[uid][1]):
		_round[uid][1].queue_free()
	_round.erase(uid)


func _come(kind: String, by: Node3D) -> Node3D:
	var all := Node3D.new()
	by.add_child(all)
	all.position = ABOUT
	for i in FLIERS:
		if kind == "night":
			all.add_child(Regulars.make(game.look, "hawk_moth", i))
			continue
		var one := Node3D.new()
		all.add_child(one)
		for s in 2:
			var wing: Node3D = game.look.put_mesh(TideModels.other("wing"), one, Vector3.ZERO, false)
			wing.name = ["wing_r", "wing_l"][s]
			wing.scale = Vector3(1.0 - 2.0 * s, 1, 1)
	return all


func _fly(kind: String, all: Node3D, dt: float) -> void:
	var time: float = game.time()
	for i in all.get_child_count():
		var one: Node3D = all.get_child(i)
		if kind == "night":
			Shore.fly_moth(one, time, i, WIDE - 0.08 * i, Vector3.ZERO)
			Regulars.flutter(one as Animal, dt, true)
			continue
		var a := time * (0.45 + 0.13 * i) + i * PI
		one.position = Vector3(cos(a) * WIDE, 0.16 * sin(time * 1.1 + i * 2.0), sin(a) * WIDE * 0.7)
		one.rotation.y = -a
		var open := absf(sin(time * (0.0 if game.view.still else 11.0) + i + 0.7))
		one.get_node("wing_r").rotation.z = open
		one.get_node("wing_l").rotation.z = -open
