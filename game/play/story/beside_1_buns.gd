extends StoryPart
## Hetty's half of it, for play/story/beside_1.gd: she comes up to see the player's own oven, a loaf is baked with her, and from then
## on there is a bun beside her oven of a morning. What else she asks for is in data/story/jobs_beside_1.json.

const LOAF := "buns_loaf"
const OVEN := "bread_oven"
const HOURS := Vector2(5.0, 11.0)  ## Of a morning.
const BOX := [2.05, 7.75]  ## By her oven, in the rows of Washing Cove. Her house is out of the picture when somebody stands behind it.
const BUN := "ginger_banana_loaf"

var _she: PersonModel
var _home: Node3D
var _legs: Walker
var _climb: Climbing
var _bun: Node3D
var _look_in := 0.0


func step(dt: float) -> void:
	_live(dt)
	_look_in -= dt
	if _look_in > 0.0:
		return
	_look_in = 0.5
	_comes()
	_lay_bun()


func arrives(place: String) -> void:
	if place == "home" and not is_instance_valid(_she) and _is_wanted():
		_stand(true)


# --- Up to see the oven -------------------------------------------------------------------------------------------------


func _is_at_home() -> bool:
	return game.mode == game.Mode.HOME and game.shore == null and not game.rooms.on() and not game.together.away.on()


func _oven() -> Dictionary:
	var at: int = game.sim.state.home.items.find_custom(func(i: Dictionary) -> bool: return i.id == OVEN)
	return game.sim.state.home.items[at] if at >= 0 else {}


## She is at home already if she has come for tea, or sits on the crab. Then she needs no other way up.
func _is_wanted() -> bool:
	return Story.on and StoryJobs.is_open(game.sim, StoryJobs.by_id(LOAF)) and not _oven().is_empty() and Folk.caller(game.sim) != "baker" and not Folk.is_aboard(game.sim, "baker")


func _comes() -> void:
	if is_instance_valid(_she) and (_home != game.home or game.shore != null or game.sim.is_walking()):  # She goes home when the player is somewhere else.
		_she.queue_free()
		_she = null
		_legs = null
		_climb = null
	if not is_instance_valid(_she) and _is_wanted() and _is_at_home() and not game.hud.is_open() and not game.hands.busy():
		_stand(false)


func _by_oven() -> Vector2i:
	var oven := _oven()
	return game.free_tile_near(Vector2i(int(oven.tile[0]) + 1, int(oven.tile[1]) + 1))


func _stand(was_here: bool) -> void:
	_home = game.home
	_she = FolkModels.today(FolkModels.make(game.look, "baker"), "baker", game.sim)
	_home.add_child(_she)
	_legs = Walker.new(_she)
	if was_here:
		_legs.enter(_by_oven(), game.home.tile_middle, _may_stand)
		_faces_oven()
		return
	_climb = Climbing.up(_she)


func _may_stand(tile: Vector2i) -> bool:
	return game.open_at_home(tile) and tile != game.walker.tile


func _faces_oven() -> void:
	var node: Variant = game.home.things.get(int(_oven().get("uid", -1)))
	if is_instance_valid(node) and is_instance_valid(_she):
		_she.look_at_point(node.global_position + Vector3(0, 0.6, 0), 3.0)
		var way: Vector3 = node.position - _she.position
		_she.rotation.y = atan2(way.x, way.z)


func _live(dt: float) -> void:
	if not is_instance_valid(_she):
		return
	if _climb:
		if _climb.step(dt):
			_climb = null
			_legs.enter(game.free_tile_near(Islanders.NEAR_LADDER), game.home.tile_middle, _may_stand)
			_she.position = Climbing.EDGE
			_legs.go([_by_oven()] as Array[Vector2i], false, _faces_oven)
		return
	if _legs and _legs.is_walking():
		_legs.step(dt)
		return
	if _she.action == "":
		FolkHabits.live(_she, "baker", game.time(), dt, game.person.global_position)
	_she.step(dt, false)


func node_of(who: String) -> Node3D:
	return _she if who == "baker" and is_instance_valid(_she) and _climb == null and _is_at_home() else null


func about() -> Array:
	return [{"node": _she, "new": game.story_play.waits("baker"), "who": "baker", "touch": _up_to}] if node_of("baker") else []


func _up_to() -> void:
	game.known.seek.up_to(_she, func() -> void:
		if node_of("baker"):
			game.story_play.talk("baker", _she))


func bakes_loaf() -> bool:
	var oven := _oven()
	if oven.is_empty() or not _is_at_home():
		return false
	var words: Dictionary = StoryJobs.words().beside_1
	var node: Node3D = game.home.things[int(oven.uid)]
	game.person.look_at_point(node.global_position + Vector3(0, 0.6, 0), 4.0)
	game.person.action = "give"
	game.sound.effect("cloth", 0.9, 0.6)
	await get_tree().create_timer(1.1).timeout
	if game.person.action == "give":
		game.person.action = ""
	game.sound.effect("match", 1.0, 0.7)
	_faces_oven()
	game.hud.say(words.foot, 4.5)
	await get_tree().create_timer(4.6).timeout
	if not _is_at_home() or _oven().is_empty():
		return false
	game.home.pop(int(oven.uid), 0.05, false)
	game.sound.play("arrive")
	return true


# --- One left out ----------------------------------------------------------------------------------------------------


func _cove() -> Shore:
	for area: Shore in game.shore.parts() if game.shore and not game.together.away.on() else []:
		if area.place == "washing_cove":
			return area
	return null


func _is_morning() -> bool:
	var hour: float = game.clock.local_hour() if game.light_override == "" else Look.hour_of(game.light_override)
	return hour >= HOURS.x and hour < HOURS.y


static func _today() -> String:
	return Time.get_date_string_from_unix_time(int(GameClock.time() + GameClock.zone()))


## One of a morning, whenever somebody comes by. Those nobody fetched aren't spoken of.
func has_bun() -> bool:
	return Story.on and StoryJobs.is_done(game.sim, LOAF) and _is_morning() and str(Story.of(game.sim).get("bun", "")) != _today()


func _lay_bun() -> void:
	var cove := _cove()
	var wanted := cove != null and has_bun()
	if is_instance_valid(_bun) and (not wanted or _bun.get_parent() != cove):
		_bun.queue_free()
		_bun = null
	if wanted and not is_instance_valid(_bun):
		var m := MeshKit.new(19)
		load("res://look/models/story/things_beside_1.gd").bun(m)
		_bun = game.look.put(m, cove, game.story_play._at(cove, BOX))


func gap(at: Vector2) -> float:
	if node_of("baker"):
		var to_her: float = game.screen_gap(_she.global_position + Vector3(0, 0.6, 0), at)
		return to_her if to_her < game.REACH else INF
	if not is_instance_valid(_bun) or game.shore == null:
		return INF
	var near: float = game.screen_gap(_bun.global_position + Vector3(0, 0.35, 0), at)
	return near if near < game.REACH else INF


func tap(_at: Vector2) -> void:
	if node_of("baker"):
		game.sound.play("tap")
		_up_to()
		return
	game.sound.play("step")
	var at: Vector3 = game.shore.to_local(_bun.global_position)
	game.walker.go([Shore.tile_under(at.x, at.z)] as Array[Vector2i], true, func() -> void:
		if not is_instance_valid(_bun) or not has_bun():
			return
		Story.of(game.sim).bun = _today()
		Kitchen.give_bowl(game.sim, BUN)
		game.sim.dirty = true
		var it := _bun
		_bun = null
		game.into_satchel(it, it.queue_free)
		game.save())
