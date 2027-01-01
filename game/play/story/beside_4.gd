extends StoryPart
## What the side stories of the old turtle and the two islanders need in code (data/story/beside_4.json): sitting with her with the lamp turned down,
## and the night itself. Who stands where meanwhile is in world/neighbours/beside_4.gd.

const Cast := preload("res://world/neighbours/beside_4.gd")
const Things := preload("res://look/models/story/things_beside_4.gd")
const TURNED_DOWN := 1.3  ## Seconds until the lamp is low,
const SITS := 6.0  ## and how long they sit there and say nothing.

var _wanted := ""
var _look_in := 0.0


func step(dt: float) -> void:
	_look_in -= dt
	if _look_in > 0.0:
		return
	_look_in = 0.5
	var wanted := Cast.where(game.sim, "doris") + str(Cast.wants(game.sim, "agnes"))
	if wanted != _wanted:  # Somebody is to be somewhere else now.
		_wanted = wanted
		game.whereabouts.begin()
	var night: StrandNight = game.shore.extras.get("night") if game.shore else null
	if night and night.stage < 0 and not game.scene_view.is_on() and not game.close.is_on() and Named.is_told(game.sim, StrandNight.TELLS, StrandNight.CHAPTER):
		night.is_over()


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
	if is_instance_valid(shore):
		lamps[0].visible = false
		lamps[1].visible = true
	if person.action == "pat":
		person.action = "floor"
	var left := SITS
	while left > 0.0 and game.shore == shore and person.action == "floor":
		await get_tree().create_timer(0.25).timeout
		left -= 0.25
	if person.action == "floor":
		person.action = ""
	for lamp: Variant in lamps:
		if is_instance_valid(lamp):
			lamp.queue_free()
	return left <= 0.0  # Walking off breaks it off, and it can be done another time.
