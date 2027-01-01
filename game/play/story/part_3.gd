extends StoryPart
## What only the third part of the main story needs in code: somebody who is hard to find by ear, a pair of feet in warm water, a
## chin held up, a walk from one bench to the next, and what two people bring with them when they move. Everything else in it is a job
## in data/story/jobs_3.json, and where the two of them are is in core/walter_out.gd.

const CAVES := "sounding_caves"
const SINGS_AT := [Vector2(10, 11), Vector2(9, 8)]  ## Where the singing seems to come from, one after the other, in tiles.
const NOTES := [7, 16, 12]
const FOLLOWED := "story:followed"
const PACE := 3.2  ## Times as quick as he goes about otherwise, which is hardly at all.
const MOST := 30.0  ## Seconds a walk from one bench to the next can take before he is simply there.
const FEET := Vector3(4.22, 0.94, -10.40)  ## On the edge of the warm spring.
const TICKETS := Vector3(4.86, 1.62, -11.20)  ## On the post of the towel rail.

var _stage := 0  ## How many times the singing has gone on further in.
var _note_in := 2.0
var _look_in := 0.0
var _extra := {}  ## Who stands about in a place only for this: {who: node}.
var _extra_on: Shore
var _hung: Node3D
var _walks := false
var _sits := false
var _opens := false


func step(dt: float) -> void:
	if not Story.has_begun(game.sim, 3):
		return
	_sing_ahead(dt)
	_live(dt)
	if _sits and (game.walker.is_walking() or game.person.action == ""):
		_sits = false
	_look_in -= dt
	if _look_in > 0.0:
		return
	_look_in = 0.4
	_put_out()
	_hang_tickets()
	_open_the_way()
	_see_the_slope()


func arrives(place: String) -> void:
	_stage = 0
	var sim: Sim = game.sim
	if place != CAVES and WalterOut.is_out(sim) and Named.is_told(sim, "walter", "voice") and not sim.seen(WalterOut.BACK):
		sim.mark_seen(WalterOut.BACK)
		Whereabouts.ask_again = true


func did(job: String) -> void:
	if job in ["button_swim", "walter_out", "slope_seat", "benches"]:
		Whereabouts.ask_again = true


func _river() -> Shore:
	return _part("river_mouth")


func _part(place: String) -> Shore:
	for area: Shore in game.shore.parts() if game.shore else []:
		if area.place == place:
			return area
	return null


func _spots(place: String) -> NeighbourSpots:
	var s: Variant = game.whereabouts.spots.get(place)
	return s if is_instance_valid(s) else null


func _pause(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


# --- Singing that is always a little further in -----------------------------------------------------------------------------


func _sing_ahead(dt: float) -> void:
	var caves := _part(CAVES)
	var sim: Sim = game.sim
	if caves == null or game.mode != game.Mode.SHORE or _stage >= SINGS_AT.size() or sim.seen(FOLLOWED) or not Named.is_told(sim, "walter", "bath") or Named.is_met(sim, "pearl"):
		return
	var at: Vector3 = game.story_play._at(caves, [SINGS_AT[_stage].x, SINGS_AT[_stage].y])
	if caves.to_local(game.person.global_position).distance_to(at) < 2.2:
		_stage += 1
		if _stage == SINGS_AT.size():
			sim.mark_seen(FOLLOWED)
			game.story_play.say_all(["~ It stops again. It was coming from inside the cave."])
		else:
			game.story_play.say_all(["~ The singing stops when you get near. Then it goes on, further in."])
		_note_in = 2.5
		return
	_note_in -= dt
	if _note_in <= 0.0 and not game.hud.is_open():
		_note_in = 6.5
		_three_notes(0.22 + 0.10 * _stage)


func _three_notes(loud: float) -> void:
	for n: int in NOTES:
		game.sound.effect("pad", pow(2.0, n / 12.0), loud)
		await _pause(0.9)


# --- Who stands about ---------------------------------------------------------------------------------------------------------


func node_of(who: String) -> Node3D:
	if who == "jug":  # Once it has poured, it is he who has something to say.
		var river := _river()
		return null if river == null or not river.extras.has("jug") else game.scenes.node_of("walter") if Named.did(game.sim, "walter", "warm") > 0 else river.extras.jug
	var node: Variant = _extra.get(who)
	return node if is_instance_valid(node) and node.is_visible_in_tree() else null


## Who is here only because of what is being done: {who: [where, yaw]}, in the place's own space.
func _wanted() -> Dictionary:
	var out := {}
	var sim: Sim = game.sim
	var caves := _part(CAVES)
	if caves and StoryJobs.count(sim, "benches") > 0 and int(StoryJobs.of(sim, "benches").get("n", 0)) > 0 and not WalterOut.is_out(sim):
		var all := WalterOut.benches(sim)
		out.button = [WalterOut.seat(sim, all.size() - 1, -1.0), 0.0]  # He tries the newest, or the one further up.
		if all.size() == 1 and Folk.is_known(sim, "bartle") and not caves.people.has("bartle") and not Folk.is_aboard(sim, "bartle"):
			out.bartle = [caves.at(Vector2i(9, 13)), 0.9]
	if _river() and Named.is_met(sim, "tuck") and StoryJobs.is_open(sim, StoryJobs.by_id("button_swim")):
		out.tuck = [Vector3(1.55, Shore.pool_at() - 0.10, -12.9), 0.9]
	return out


func _put_out() -> void:
	var land: Shore = game.shore
	if land != _extra_on:
		_take_in(_extra.keys())
		_extra_on = land
	var wanted := _wanted() if land else {}
	_take_in(_extra.keys().filter(func(who: String) -> bool: return not wanted.has(who)))
	for who: String in wanted:
		if not is_instance_valid(_extra.get(who)):
			var node: Node3D = FolkModels.make(game.look, who) if Folk.people().has(who) else _animal(who)
			var on := _part(CAVES) if who != "tuck" else _river()
			on.add_child(node)
			_extra[who] = node
		_extra[who].position = wanted[who][0]
		_extra[who].rotation.y = wanted[who][1]


func _animal(who: String) -> Animal:
	if who == "tuck":
		return Animal.make(game.look, "crablet", Residents.LINE.find(who))
	return Regulars.make(game.look, who)


func _take_in(whom: Array) -> void:
	for who: String in whom:
		if is_instance_valid(_extra[who]):
			_extra[who].queue_free()
		_extra.erase(who)


func _live(dt: float) -> void:
	for who: String in _extra:
		var node: Variant = _extra[who]
		if not is_instance_valid(node):
			continue
		var near: Vector3 = node.get_parent().to_local(game.person.global_position)
		if node is PersonModel:
			FolkHabits.live(node, who, game.time(), dt, game.person.global_position)
		else:
			node.play("sit" if node.can("sit") else "rest")
			node.near = node.transform.affine_inverse() * (near + Vector3(0, 1.1, 0))
			node.step(dt)


# --- Feet in the water ----------------------------------------------------------------------------------------------------------


## The player sits down on the edge, and stays for as long as they like. Nothing else is asked.
func feet() -> void:
	var river := _river()
	if river == null:
		return
	var stand := PoolHome.JUG_STAND
	await _walk_to(stand if river.can_walk(stand) else PoolHome.BY_SPRING, 5.0)
	if not is_instance_valid(river) or game.shore != river:
		return
	game.walker.take_seat(Transform3D(Basis(Vector3.UP, -PI * 0.5), FEET), "sit")
	_sits = true
	await _pause(0.7)
	game.sound.effect("water", 1.1, 0.5)
	await _pause(1.6)


func _walk_to(tile: Vector2i, most: float) -> void:
	var there := [false]
	game.walker.go([tile] as Array[Vector2i], false, func() -> void: there[0] = true)
	while not there[0] and most > 0.0 and game.walker.is_walking():
		most -= get_process_delta_time()
		await get_tree().process_frame


# --- A chin held up ---------------------------------------------------------------------------------------------------------------


## Once across and back, with a hand under his chin.
func chin() -> void:
	var s := _spots(PoolDays.POOL)
	var one: NeighbourSpots.One = s.ones.get("button") if s else null
	game.person.action = "reach" if game.person.GESTURE_FOR.has("reach") else "offer"
	var t := create_tween()
	if one and is_instance_valid(one.node):
		var from := one.node.position
		game.person.look_at_point(one.node.global_position, 3.0)
		t.tween_method(func(k: float) -> void:
			if is_instance_valid(one.node):
				one.node.position = from + Vector3(0.28 * sin(k * TAU), 0.03 * sin(k * TAU * 4.0), -0.20 * sin(k * PI)), 0.0, 1.0, 2.4)
	else:
		t.tween_interval(2.4)
	for i in 4:
		game.sound.effect("water" if i % 2 else "splash", 1.5, 0.28)
		await _pause(0.55)
	if t.is_running():
		await t.finished
	if game.person.action in ["offer", "reach"]:
		game.person.action = ""


# --- Two benches and a walk -----------------------------------------------------------------------------------------------------------


func may(job: Dictionary, spot: int) -> String:
	if job.id != "benches" or StoryJobs.count(game.sim, job.id) == 0:
		return ""
	var rows := StoryJobs.chosen(game.sim, job).map(func(i: int) -> int: return int(job.spots[i][1])) + [int(job.spots[spot][1])]
	if WalterOut.is_near_enough(rows):
		return ""
	return "button: He'd never get that far without a sit-down. You want one further up." if rows.min() > 9 else "button: He'd never get that far without a sit-down. You want one in between."


## With him from where he is to the next bench, at his own pace, and then he sits down.
func walk() -> void:
	var sim: Sim = game.sim
	var s := _spots(CAVES)
	var caves := _part(CAVES)
	var gone := StoryJobs.count(sim, "walter_walk")
	if s == null or caves == null or not s.has("walter"):
		return
	_walks = true
	var one: NeighbourSpots.One = s.ones.walter
	var seat := WalterOut.seat(sim, gone, 1.0)
	var bench: Array = WalterOut.benches(sim)[gone]
	var to := Vector2i(floori(bench[0]), int(bench[1]) + 1)
	if gone > 0:
		one.node.position = caves.at(_beside(caves, one.node.position))
		one.tile = Shore.tile_under(one.node.position.x, one.node.position.z)
		game.story_play.say_all(["walter: I've been practising not minding. I'm not very good yet."] if sim.state.neighbours.pearl.choice.get("tell") == "first"
				else ["walter: Pearl said, come and hear something. I said, is it you? She said no."])
	var there := [false]
	s.let_go("walter")
	var goes := s.go("walter", to, func() -> void: there[0] = true, PACE)
	var beside := _beside(caves, caves.at(to) + Vector3(-1.2, 0, 0.8))
	game.walker.go([beside] as Array[Vector2i], false)
	var left := MOST
	while goes and not there[0] and left > 0.0 and is_instance_valid(caves) and game.shore == caves and s.has("walter"):
		left -= get_process_delta_time()
		await get_tree().process_frame
	if is_instance_valid(caves) and game.shore == caves and s.has("walter"):
		s.stop("walter")
		var from := one.node.position
		var t := create_tween()
		t.tween_method(func(k: float) -> void:
			if is_instance_valid(one.node):
				one.node.position = from.lerp(seat, k) + Vector3(0, 0.25 * sin(k * PI), 0)
				one.node.rotation.y = lerp_angle(one.node.rotation.y, 0.0, k), 0.0, 1.0, 0.6)
		await t.finished
		if s.has("walter"):
			_is_at(one, seat)
		game.sound.effect("pad", 0.8, 0.5)
		await _pause(0.5)
		if gone > 0:
			await _asks_about_june(one.node)
	_walks = false


## Whoever says where he is has him there from now on, so that nobody sends him back.
func _is_at(one: NeighbourSpots.One, seat: Vector3) -> void:
	one.tile = NeighbourSpots.NOWHERE
	one.minds.at = seat
	one.yaw = 0.0
	one.act = "sit"
	one.acts = []
	var told: Dictionary = game.whereabouts._told.get(CAVES, {}).get("walter", {})
	if not told.is_empty():
		told.merge({"at": seat, "yaw": 0.0, "acts": [], "act": "sit"}, true)


func _beside(caves: Shore, point: Vector3) -> Vector2i:
	var middle := Shore.tile_under(point.x, point.z)
	var best := middle
	var least := INF
	for x in range(-2, 3):
		for y in range(-2, 3):
			var t := middle + Vector2i(x, y)
			if caves.can_walk(t) and caves.at(t).distance_to(point) < least:
				least = caves.at(t).distance_to(point)
				best = t
	return best


func _asks_about_june(node: Node3D) -> void:
	var play: StoryPlay = game.story_play
	await play.tells("walter", node, ["I've told Pearl about the soap. I've told her everything about the soap.", "I don't know what else I've got."])
	if not is_instance_valid(node) or game.shore == null:
		return
	if await play.chooses("He looks at his feet. All eight.", ["Tell her about June", "Say nothing"]) == 0 and is_instance_valid(node):
		await play.tells("walter", node, ["I did. She asked, and I said, mind your own business. And then I told her."])


## A bench is for sitting on, whoever it was made for.
func gap(at: Vector2) -> float:
	return _bench_under(at)[0]


func _bench_under(at: Vector2) -> Array:
	var best := [INF, Vector3.ZERO]
	var caves := _part(CAVES)
	if caves == null or _walks or int(StoryJobs.of(game.sim, "benches").get("n", 0)) == 0:
		return best
	for which: int in WalterOut.benches(game.sim).size():
		for side: float in [-1.0, 1.0]:
			var seat := WalterOut.seat(game.sim, which, side)
			if _is_taken(seat):
				continue
			var off: float = game.screen_gap(caves.to_global(seat), at)
			if off < game.REACH and off < best[0]:
				best = [off, seat]
	return best


func _is_taken(seat: Vector3) -> bool:
	var s := _spots(CAVES)
	return s != null and s.ones.values().any(func(one: NeighbourSpots.One) -> bool: return is_instance_valid(one.node) and one.node.position.distance_to(seat) < 0.4) \
			or _extra.values().any(func(node: Variant) -> bool: return is_instance_valid(node) and node.position.distance_to(seat) < 0.4)


func tap(at: Vector2) -> void:
	var it := _bench_under(at)
	var caves := _part(CAVES)
	if it[0] == INF or caves == null:
		return
	game.sound.play("step")
	var seat: Vector3 = it[1]
	game.walker.go([_beside(caves, seat + Vector3(0, 0, 0.9))] as Array[Vector2i], false, func() -> void:
		if game.shore == caves and not _is_taken(seat):
			game.walker.take_seat(Transform3D(Basis(), seat - Vector3(0, WalterOut.HIGH - 0.18, 0.06 - 0.15)), "sit")
			_sits = true)


# --- The way down -------------------------------------------------------------------------------------------------------------------------


## The slab went a little at her song, and far enough by the time he has come all this way. Whoever had found the steps before has nothing
## left to open.
func _open_the_way() -> void:
	var caves := _part(CAVES)
	if caves == null or _opens or "s_marks" in game.sim.state.secrets or Named.did(game.sim, "walter", "walked") == 0 or game.mode != game.Mode.SHORE \
			or game.hud.is_open() or game.close.is_on() or game.story_play._busy:
		return
	_opens = true
	await _three_notes(0.5)
	if is_instance_valid(caves) and game.shore == caves and game.mode == game.Mode.SHORE:
		await game.stories.open_slab(caves)
		if Named.did(game.sim, "walter", "walked") > 0 and not game.sim.seen("told:below"):
			game.story_play.say_all(["~ Pearl isn't on her seat. Her three notes come up from behind the slab."])
	_opens = false


# --- Two tickets on one nail ------------------------------------------------------------------------------------------------------------------


## Beside wherever they live now.
func _hang_tickets() -> void:
	var sim: Sim = game.sim
	var on: Node3D = null
	var at := Vector3.ZERO
	if Named.did(sim, "walter", "moved") > 0:
		if Named.place_of(sim, "walter") == PoolDays.HOME:
			var s := _spots("home")
			if s and s.has("walter") and s.ones.walter.tile != NeighbourSpots.NOWHERE:
				on = game.home
				at = game.home.tile_middle(s.ones.walter.tile) + Vector3(0.40, 0, -0.36)
		else:
			on = _river()
			at = TICKETS
	if is_instance_valid(_hung) and (on == null or _hung.get_parent() != on):
		_hung.queue_free()
		_hung = null
	if on == null:
		return
	if not is_instance_valid(_hung):
		var m := MeshKit.new(83)
		load("res://look/models/story/things_3.gd").tickets(m, on == game.home)
		_hung = game.look.put(m, on)
	_hung.position = at


# --- The slope ----------------------------------------------------------------------------------------------------------------------------------


## The newer shells have gardens of their own and never get a slope. There the part is over once Walter has moved.
func _do_without() -> void:
	var sim: Sim = game.sim
	if Shell.nth(sim.state) <= 2 or sim.seen(WalterOut.SEAT) or sim.seen(WalterOut.FLAT) or not (StoryJobs.is_done(sim, "moved_pool") or StoryJobs.is_done(sim, "moved_home")):
		return
	sim.mark_seen(WalterOut.FLAT)
	Whereabouts.ask_again = true


func _see_the_slope() -> void:
	_do_without()
	var sim: Sim = game.sim
	if game.shore != null or game.mode != game.Mode.HOME or sim.seen(WalterOut.SEAT) or not Named.is_told(sim, "walter", "after") or not sim.seen("told:below"):
		return
	if not sim.seen(WalterOut.SLOPE):
		if not (StoryJobs.is_done(sim, "moved_pool") or StoryJobs.is_done(sim, "moved_home")) or not WalterOut.has_slope(sim) or game.hud.is_open() or game.close.is_on():
			return
		slope_came()
	elif not sim.seen("story:seat_tips") and StoryJobs.is_done(sim, "slope_look") and not WalterOut.slope_seat(sim).is_empty():
		sim.mark_seen("story:seat_tips")
		Whereabouts.ask_again = true


## It is there from now on, and is seen coming, once. Whoever picks a side for it can have this said at once.
func slope_came() -> void:
	if game.sim.seen(WalterOut.SLOPE):
		return
	game.sim.mark_seen(WalterOut.SLOPE)
	game.save()
	game.story_play.begin_scene("the_slope", func(was_shown: bool) -> void:
		Whereabouts.ask_again = true
		if not was_shown:
			game.story_play.say_all(["~ The crab lay on one side all night, with its head against the caves. It has got up with a slope."]))
