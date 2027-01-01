extends StoryPart
## What the side stories of the old turtle and the two islanders need in code (data/story/beside_4.json): sitting with her with the lamp turned down,
## and the night itself. Who stands where meanwhile is in world/neighbours/beside_4.gd.

const Cast := preload("res://world/neighbours/beside_4.gd")
const Things := preload("res://look/models/story/things_beside_4.gd")
const TURNED_DOWN := 1.3  ## Seconds until the lamp is low,
const ON_SAND := Vector3(0, -0.23, 0)
const TREE := "story:tree"  ## Seen once one of them is in the ground.
const SITS := 6.0  ## and how long they sit there and say nothing.

var _wanted := ""
var _sands: TurtleScene
var _look_in := 0.0
var _boats: Elevenths

signal _picked(which: int)


func _ready() -> void:
	_boats = Elevenths.new(game, self)
	game.scene_view.shown.connect(_shown)


## Everything in that scene but the people is put out by this, on the scene's own stage.
func _shown(id: String, shot: int) -> void:
	if id != TurtleScene.SCENE:
		return
	game.weather.drifts(shot < 0)
	if shot < 0 or game.scene_view._stage == null:
		return
	if not is_instance_valid(_sands):
		_sands = TurtleScene.put_on(game.scene_view._stage, game.ashore.part(), game.sim)
	_sands.shot(shot, game.scene_view.is_still())


func step(dt: float) -> void:
	_boats.step(dt)
	_look_in -= dt
	if _look_in > 0.0:
		return
	_look_in = 0.5
	_plants_a_tree()
	_brings_dot()
	var wanted := Cast.where(game.sim, "doris") + str(Cast.wants(game.sim, "agnes"))
	if wanted != _wanted:  # Somebody is to be somewhere else now.
		_wanted = wanted
		game.whereabouts.begin()
	var night: StrandNight = game.shore.extras.get("night") if game.shore else null
	if night and night.stage < 0 and not game.scene_view.is_on() and not game.close.is_on() and Named.is_told(game.sim, StrandNight.TELLS, StrandNight.CHAPTER):
		night.is_over()


## Maud has asked for one, and it counts as soon as it's in the ground. What she says of a grown one is the favour's own.
func _plants_a_tree() -> void:
	var sim: Sim = game.sim
	if sim.seen(TREE) or not Deeds.met(sim, [{"told": "r_maud"}]):
		return
	var trees: Array = Favours.all().f_tree.want[0].grown
	if Rooms.plants(sim).any(func(p: Dictionary) -> bool: return p.id in trees):
		sim.mark_seen(TREE)


## Dot has come along with her envelope, and stands beside Sid wherever the player finds him.
func _brings_dot() -> void:
	var shore: Shore = game.ashore.part() if game.shore else null
	if shore == null or game.shore.people.has("postie") or not Deeds.met(game.sim, [{"job": "dot_sid"}, {"not": [{"job": "sid_letter"}]}]):
		return
	var sid: Node3D = game.story_play.node_of("sid")
	if sid == null or not sid.is_visible_in_tree():
		return
	var at: Vector3 = shore.to_local(sid.global_position)
	var by := Vector2i(roundi(at.x + 7.5), roundi(at.z + 7.5))
	for off: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(-2, 0), Vector2i(2, 0), Vector2i(-1, 1), Vector2i(1, 1), Vector2i(0, 2)]:
		if not shore.landing().can_walk(by + off) or game.walker.tile == by + off:
			continue
		var dot: PersonModel = FolkModels.today(FolkModels.make(game.look, "postie"), "postie", game.sim)
		game.shore.add_child(dot)
		game.shore.people.postie = dot
		game.shore.stands.postie = by + off - game.shore._origin
		dot.position = game.shore.at(by + off)
		dot.rotation.y = atan2(at.x - dot.position.x, at.z - dot.position.z)
		return


## She has gone the rest of the way by herself, and from here there are two large shapes, side by side.
func did(job: String) -> void:
	if job in Cast.WAITS and game.shore:
		game.whereabouts.begin()
		var node: Node3D = game.story_play.node_of("agnes")
		if node:
			game.turn_towards(node.global_position, 0.3)


func sit_with_her() -> bool:
	var shore: Shore = game.shore
	if shore == null:
		return false
	var person: PersonModel = game.person
	var by: Vector3 = person.global_transform * Vector3(0.34, 0, 0.22)
	var lamps := [1.0, 0.25].map(func(glow: float) -> Node3D:
		var m := MeshKit.new(6)
		Things.lamp(m, Vector3.ZERO, glow)
		var node: Node3D = game.look.put(m, shore, shore.to_local(by))
		node.visible = glow == 1.0
		return node)
	person.action = "pat"
	await get_tree().create_timer(TURNED_DOWN).timeout
	if person.action != "pat" or game.shore != shore:
		_clear(lamps)
		return false
	lamps[0].visible = false
	lamps[1].visible = true
	game.walker.take_seat(Transform3D(Basis(Vector3.UP, person.rotation.y), person.position + ON_SAND), "floor")
	var left := SITS
	while left > 0.0 and game.shore == shore and not game.walker.is_walking():
		await get_tree().create_timer(0.25).timeout
		left -= 0.25
	if left <= 0.0:
		game.walker.get_up()
	_clear(lamps)
	return left <= 0.0  # Walking off breaks it off, and it can be done another time.


func _clear(lamps: Array) -> void:
	for lamp: Variant in lamps:
		if is_instance_valid(lamp):
			lamp.queue_free()


# --- Eleven boats (play/story/elevenths.gd) -----------------------------------------------------------------------------


func fold_boat() -> bool:
	return await _boats.fold()


func name_boat() -> bool:
	return await _boats.names()


func send_boats() -> bool:
	return await _boats.send()


func arrives(place: String) -> void:
	if place == "home":
		_boats.night_at_home()


func gap(at: Vector2) -> float:
	return _boats.gap(at)


func tap(_at: Vector2) -> void:
	_boats.tap()


func _for(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


## The player goes there, on the grid of the place. False if they were called away.
func _walk(tiles: Array) -> bool:
	var there := [false]
	var to: Array[Vector2i] = []
	for t: Vector2i in tiles:
		to.append(t + game.shore._origin)
	game.walker.go(to, false, func() -> void: there[0] = true)
	var errand: int = game.walker.errand
	var idle := 0  # It says so a frame or two after the last step.
	while not there[0]:
		await get_tree().process_frame
		idle = 0 if game.walker.is_walking() else idle + 1
		if not there[0] and (game.shore == null or game.walker.errand != errand or idle > 5):
			return false
	return true


func _choose(question: String, answers: Array, note := "") -> int:
	var options := []
	for i in answers.size():
		options.append([answers[i], func() -> void: _picked.emit(i)])
	game.hud.open_choice(question, options, func() -> void: _picked.emit(-1), note)
	var which: int = await _picked
	game.hud.close()
	return which
