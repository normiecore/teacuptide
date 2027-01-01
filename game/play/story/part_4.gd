extends StoryPart
## What only the fourth part of the main story needs (core/story.gd): walking home behind the gull, what lies beside the fire at home, the
## crab that can't get comfortable, and bringing the new shell in. Everything else in it is a job in data/story/jobs_4.json.
## Who stands where meanwhile is in world/neighbours/part_4.gd.

const Cast := preload("res://world/neighbours/part_4.gd")
const Gull := preload("res://world/neighbours/sid.gd")
const WAY := "gull"  ## In core/ways.gd.
const NEAR := 3.4  ## Metres at which he goes on.
const TURNS := 13.0  ## Seconds from one try at getting comfortable to the next.
const Things := preload("res://look/models/story/things_4.gd")
const CARRIES := 3  ## How many things the player takes in their own arms.
const SHOWN := "story:front_door"
const ON_THE_WAY := [
	["~ He stops to shout at a bush. The bush hasn't done anything.", "sid: What are you looking at? I'm not going anywhere. I live in a bush."],
	["~ He can see you perfectly well.", "sid: You're a very bad hedge."],
	["sid: Well, keep up, then. I'm not waiting. I'm standing here."],
]

var _dusk := false  ## The light was turned for his walk, and goes back at home.
var _own := ""  ## What it was before.
var _turns := 6.0
var _knew := -1  ## Whether the old shell's own story had been told when this was last looked at. -1 before that.
var _home := -1
var _chosen := -1
var _looked := false  ## The view was turned to the crab once. After that it is the player's.
var _call_in := 0.0
var _wanted := ""
var _star: MeshInstance3D  ## Over the feather, which is small and lies in the grass.
var _pot: MeshInstance3D  ## The cooking pot, where there is no fire for it to hang over.
var _plate := false  ## With a plate on top. It stands there until the player goes somewhere.


func step(dt: float) -> void:
	_call_in -= dt
	if _call_in <= 0.0:
		_call_in = 0.5
		var wanted := str(["sid", "doris", "nettle"].map(func(id: String) -> String: return Cast.where(game.sim, id)))
		if wanted != _wanted:  # Somebody is to be somewhere else now.
			_wanted = wanted
			game.whereabouts.begin()
	_show_front_door()
	_show_pot()
	_cannot_settle(dt)


func arrives(place: String) -> void:
	_plate = false
	if place == "home" and _dusk:
		_dusk = false
		if game.light_override == "dusk":
			game.light_goes(_own)


# --- What lies at home --------------------------------------------------------------------------------------------------


## Beside the fire, and the baskets near the ladder. Once found, such a place is kept, unless something has been put there.
func where(job: Dictionary, _i: int) -> Array:
	if job.id not in ["lid", "packing"]:
		return []
	var kept: Dictionary = StoryJobs.of(game.sim, job.id)
	if kept.has("at"):
		var was := Vector2i(int(kept.at[0]), int(kept.at[1]))
		if _is_free(was):
			return [was.x, was.y]
	elif not StoryJobs.is_open(game.sim, job):
		return []
	var near := MovingDay.FROM + Vector2i(0, 2)
	var to: Vector2i
	if job.id == "lid":
		var fire := _fire()
		to = _in_sight(near if fire.is_empty() else Sim.tile_of(fire))
	else:
		to = game.free_tile_near(near)
	StoryJobs.lies_at(game.sim, job.id, to)
	return [to.x, to.y]


## The fire that the cooking pot hangs over, or {}.
func _fire() -> Dictionary:
	for item: Dictionary in game.sim.state.home.items:
		if item.id == "fire_ring":
			return item
	return {}


## The free tile nearest to this one that can be seen as home is first seen, with nothing tall before it and little round it.
func _in_sight(near: Vector2i) -> Vector2i:
	var best: Vector2i = game.free_tile_near(near)
	var least := INF
	var yaw: float = View.SHOTS.home.yaw
	var eye := Vector2(sin(yaw), cos(yaw))
	for x in range(-5, 6):
		for y in range(-5, 6):
			var tile := near + Vector2i(x, y)
			if not game.open_at_home(tile):
				continue
			var cost := Vector2(x, y).length()
			if _is_behind(tile, eye):
				cost += 8.0
			for next: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				cost += 1.0 if _high(tile + next) > 0.3 else 0.0
			if cost < least:
				least = cost
				best = tile
	return best


## Whether anything that stands nearer to the eye lies over what is on the ground there.
func _is_behind(tile: Vector2i, eye: Vector2) -> bool:
	for x in range(-3, 4):
		for y in range(-3, 4):
			var ahead := Vector2(x, y).dot(eye)
			if ahead > 0.3 and absf(Vector2(x, y).cross(eye)) < 0.95 and _high(tile + Vector2i(x, y)) > maxf(0.2, 0.55 * (ahead - 0.7)):
				return true
	return false


func _high(tile: Vector2i) -> float:
	var item: Dictionary = game.sim.item_at(tile)
	var plant: Dictionary = game.sim.plant_at(tile)
	return maxf(0.0 if item.is_empty() else ObjectModels.height_of(item), 0.0 if plant.is_empty() else PlantModels.height(plant.id, int(plant.stage)))


## The pot without its lid, in a home with no fire, and a star over the feather. Afterwards the pot has a plate on it.
func _show_pot() -> void:
	var job := StoryJobs.by_id("lid")
	var open: bool = Story.on and game.shore == null and not game.rooms.on() and not game.together.away.on() and StoryJobs.is_open(game.sim, job)
	if not open and not _plate:
		if is_instance_valid(_star):
			_star.hide()
		if is_instance_valid(_pot):
			_pot.hide()
		return
	var at: Array = where(job, 0)
	if at.is_empty():
		return
	var middle: Vector3 = game.home.tile_middle(Vector2i(at[0], at[1]))
	if not is_instance_valid(_star):  # Another home has a ground of its own.
		_star = Shore._star()
		game.home.add_child(_star)
	var stands := _fire().is_empty()
	_star.position = middle + Vector3(0.0, 0.42, 0.0)
	_star.hide()
	if open:
		game.nipper.shine(_star)
	if stands and (not is_instance_valid(_pot) or _pot.get_meta("plate") != _plate):
		if is_instance_valid(_pot):
			_pot.queue_free()
		var m := MeshKit.new(4)
		Things.draw(m, "pot_plate" if _plate else "pot", Transform3D.IDENTITY, Callable())
		_pot = game.look.put(m, game.home)
		_pot.set_meta("plate", _plate)
	if is_instance_valid(_pot):
		_pot.position = middle + Vector3(0.0, 0.0, -0.24)
		_pot.visible = stands


func _is_free(tile: Vector2i) -> bool:
	return game.is_clear_but_for_plants(tile) and game.sim.plant_at(tile).is_empty()


# --- Home behind the gull -----------------------------------------------------------------------------------------------


## He goes from stop to stop while it gets dark, and waits at each until the player has come up. False if the player went away instead:
## then he is back on his post, and can be followed another time.
func sets_off() -> bool:
	var shore: Shore = game.shore
	if shore == null or not shore.place == "river_mouth":
		return false
	_own = game.light_override
	_dusk = true
	if game.light_now() not in ["dusk", "night"]:
		game.light_goes("dusk")
	for i in Cast.STOPS.size():
		Cast.stop = i
		_flies(shore, Cast.STOPS[i])
		game.turn_towards(shore.to_global(shore.at(Cast.STOPS[i])), 0.4)
		while _is_with(shore) and not _has_come_up(shore, Cast.STOPS[i]):
			await get_tree().create_timer(0.3).timeout
		if not _is_with(shore):
			_gives_up()
			return false
		var node: Node3D = game.story_play.node_of("sid")
		if node:
			game.person.look_at_point(node.global_position, 1.5)
		game.story_play.say_all(ON_THE_WAY[i])
		await get_tree().create_timer(3.0 + 2.6 * ON_THE_WAY[i].size()).timeout
	if not _is_with(shore):
		_gives_up()
		return false
	await game.ashore.go_through(WAY)
	Cast.stop = -1
	if game.sim.here() != Cast.SHOULDER:
		return false
	Cast.is_home = true
	game.whereabouts.begin()
	_look_later(func() -> Vector3: return game.shore.to_global(game.shore.at(game.shore.spot("round_door"))))
	return true


## The view can't turn while the page or the last picture is still over it.
func _look_later(where_to: Callable) -> void:
	for i in 40:
		await get_tree().create_timer(0.15).timeout
		if game.mode != game.Mode.SHORE or game.hud.is_open():
			return
		if not game.view.is_leaving() and game.view.can_move():
			game.turn_towards(where_to.call(), 0.4)
			return


func _is_with(shore: Shore) -> bool:
	return is_instance_valid(shore) and game.shore == shore and game.mode == game.Mode.SHORE and game.ashore.part() == shore


func _has_come_up(shore: Shore, tile: Vector2i) -> bool:
	var spots: NeighbourSpots = game.whereabouts.spots.get("river_mouth")
	if spots and spots.has("sid") and spots.ones.sid.is_busy():
		return false
	return shore.at(tile).distance_to(shore.to_local(game.person.global_position)) < NEAR


func _flies(shore: Shore, to: Vector2i) -> void:
	var spots: NeighbourSpots = game.whereabouts.spots.get("river_mouth")
	game.whereabouts.begin()
	if spots == null or not spots.has("sid"):
		return
	spots.let_go("sid")
	var one: NeighbourSpots.One = spots.ones.sid
	one.live = Callable()
	one.minds.at = to  # So that nobody sends him there a second time.
	spots.along("sid", Gull._arc(one.node.position, shore.at(to), 0.7), "fly", to, Callable(), Gull.WINGS * 0.6)


func _gives_up() -> void:
	Cast.stop = -1
	game.whereabouts.begin()
	arrives("home")


# --- The old shell, and the one it has now --------------------------------------------------------------------------------


## The last of the three evenings in there was seen, and the player is out on the grass again.
func _show_front_door() -> void:
	var knows := int(game.sim.seen("told:shell"))
	if _home != game.homes:  # Another home was opened. What the last one knew says nothing here.
		_home = game.homes
		_knew = -1
	if _knew < 0 or not Story.has_begun(game.sim, 4):
		_knew = knows
	if knows == _knew or game.mode != game.Mode.SHORE or game.hud.is_open() or game.close.is_on():
		return
	_knew = knows
	if knows == 1 and not game.sim.seen(SHOWN):
		game.sim.mark_seen(SHOWN)
		game.save()
		game.story_play.begin_scene("front_door", func(_was_shown: bool) -> void: pass)


## It gets up, turns a little and lies down again, until there is a hand on its claw.
func _cannot_settle(dt: float) -> void:
	if game.mode != game.Mode.SHORE or game.sim.here() != Cast.SHOULDER or not StoryJobs.is_open(game.sim, StoryJobs.by_id("restless")):
		return
	_turns -= dt
	if _turns > 0.0:
		return
	_turns = TURNS
	if not _looked and not game.hud.is_open() and not game.walker.is_walking():
		_looked = true
		game.turn_towards(game.crab.position)
	var crab: CrabModel = game.crab
	var t := create_tween().set_trans(Tween.TRANS_SINE)
	t.tween_property(crab, "rise", 0.0 if game.less_motion() else 0.55, 1.6)
	t.tween_callback(game.sound.effect.bind("rumble", 0.9, 0.5))
	if not game.less_motion():
		t.tween_property(crab, "lean", 0.14, 1.2)
		t.tween_property(crab, "lean", -0.10, 1.6)
		t.tween_property(crab, "lean", 0.0, 1.0)
	t.tween_property(crab, "rise", 0.0, 1.8)


func did(job: String) -> void:
	if job == "lid":
		_plate = true
	elif job == "follow":
		Cast.is_home = false
	elif job == "restless":
		_turns = TURNS
		game.crab.look_at_point(game.crab.global_position + Vector3(0, 6, 60), 9.0)
	elif job.begins_with("hole_"):  # The same place, and a few steps on.
		game.whereabouts.begin()


## What was said about it has been heard.
func said(job: String) -> void:
	if job == "knock":  # The door opens, and the rest is theirs.
		var node: Node3D = game.story_play.node_of("doris")
		if node:
			game.neighbours.talk("doris", node)


## The ropes are tied and it pulls. The page is turned for it, and then the shell lies in the shallows.
func tows() -> void:
	game.sound.play("rumble")
	await game._turn_page(func() -> void:
		game.sim.mark_seen("story:towed")
		game.sim.mark_seen(Moving.FOUND)
		game.new_shell.anew())
	game.save()
	_look_later(func() -> Vector3: return NewShell.EMPTY)


## At the edge of the water the new shell is asked about. It is over once the home was seen on it, or has moved.
func at_the_shell() -> bool:
	game.new_shell.ask()
	return false


# --- Packing ------------------------------------------------------------------------------------------------------------


## Each time one more thing is chosen that goes in the player's own arms. False if they would rather do it later.
func packs() -> bool:
	var kept: Dictionary = StoryJobs.of(game.sim, "packing")
	var mine: Array = kept.get("mine", []).map(func(n: Variant) -> int: return int(n))
	var kinds := {}
	var options := []
	_chosen = -1
	for thing: Dictionary in game.sim.state.home.items:
		var uid := int(thing.uid)
		if uid in mine or kinds.has(thing.id) or options.size() >= 4 or House.is_house(thing) or game.sim.content.layer_of(thing.id) != Content.SOLID:
			continue
		kinds[thing.id] = true
		options.append([game.sim.content.objects[thing.id].name, _choose.bind(uid)])
	if not options.is_empty():
		options.append([StoryJobs.words().later, _choose.bind(-2)])
		game.hud.open_choice(game.words.story_part_4.arms[mini(mine.size(), CARRIES - 1)], options, _choose.bind(-2))
		while _chosen == -1:
			await get_tree().process_frame
		game.hud.close()
		if _chosen == -2:
			return false
		mine.append(_chosen)
		StoryJobs.take_along(game.sim, "packing", mine)
	game.person.play("pat")
	game.sound.effect("pad", 1.0, 0.8)
	await get_tree().create_timer(0.9).timeout
	return true


func _choose(uid: int) -> void:
	_chosen = uid
