extends "res://tests/faults.gd"
## Off the crab and back on, whatever interrupts it, and everyone and everything met on foot.
##   scripts/test.py faults_ashore


func up() -> void:
	main.ashore.go_up()
	await until(func() -> bool: return main.mode == main.Mode.HOME, "coming back up")


## Whether the crab is back where it rests, with its claw down.
func crab_at_rest(when: String) -> void:
	check(main.ashore.near == 0.0 and main.crab.offer == 0.0, "%s, the crab rests where it should with its claw down (%.2f in, claw %.2f)" % [when, main.ashore.near, main.crab.offer])


## Walks up to somebody and touches them.
func talk_to(who: String) -> void:
	await wait(1.0)
	var at := func() -> Vector2: return on_screen(main.shore.people[who].global_position + Vector3(0, 0.8, 0))
	await bring(at)
	await tap_at(at.call())
	await until(func() -> bool: return main.hud.is_open(), "%s talks" % who)
	await wait(0.4)


## Reads to the end, and gives this answer if there is one to give.
func answer(option: String) -> void:
	for i in 12:
		if button(option):
			await press(option)
			return
		await tap_at(Vector2(195, 300))
		await wait(0.3)
	check(false, "\"%s\" is offered" % option)


## Walks up to one of the things a place has a story about, and touches it.
func touch_part(id: String) -> void:
	await wait(1.0)
	var at := func() -> Vector2:
		for p: Array in main.stories.points(main.shore):
			if p[0] == id:
				return on_screen(p[1])
		return Vector2.INF
	await bring(at)
	await tap_at(at.call())


# --- Off and on -------------------------------------------------------------------------------------------------------


## The crab went on easing in to the beach after the trip was called off. It then stood there with its claw in the air
## until the next trip, and did not move from the spot even while it walked to the next place.
func case_put_away_on_the_way_down() -> void:
	await home_at("long_sand")
	for seconds: float in [0.4, 1.8]:
		main.ashore.go_down()
		await wait(seconds)
		await put_away(3.0)
		await wait(4.0)
		crab_at_rest("put away after %.1f s on the way down" % seconds)


## One last step of a jump was taken after the player had been put back in the garden, and left them hanging in the air
## where the claw had been.
func case_put_away_in_the_middle_of_a_jump() -> void:
	await home_at("long_sand")
	for way: String in ["go_down", "go_up"]:
		if way == "go_up":
			await down()
		main.ashore.call(way)
		await until(func() -> bool: return main.person.global_position.distance_to(main.crab.on_claw(Ashore.STAND)) < 0.6, "jumping onto the claw")
		main._tick_in = 0.0
		await put_away(3.0)
		await wait(3.0)
		var off: Vector3 = main.person.position - main.home.tile_middle(main.walker.tile)
		check(main.person.get_parent() == main.home and off.length() < 0.1, "%s: the player stands in the garden (off by %s)" % [way, off])


## Two moves pulled the crab both ways at once, and it jumped several metres when the first one ended.
func case_up_again_at_once() -> void:
	await home_at("long_sand")
	for way: String in ["go_down", "go_up", "go_down", "go_up"]:
		var jump := [0.0, main.ashore.near]  # A list, because the function below only gets a copy of plain values.
		main.ashore.call(way)
		await until(func() -> bool:
			jump[0] = maxf(jump[0], absf(main.ashore.near - jump[1]))
			jump[1] = main.ashore.near
			return main.mode in [main.Mode.SHORE, main.Mode.HOME], way)
		check(jump[0] < 0.1 and main.ashore.near > 0.9, "%s: the crab comes in smoothly and stays (a jump of %.2f, %.2f in)" % [way, jump[0], main.ashore.near])


# --- Everyone met there -----------------------------------------------------------------------------------------------


## On one visit in three, Bartle and Nell were gone in the moment they were given an answer that lets them go about.
func case_nobody_vanishes_when_answered() -> void:
	for a: Array in [["river_mouth", "bartle", "c_lamp", "Leave it dark", 32], ["washing_cove", "nell", "c_boat", "Leave the nest", 31]]:
		await home_at(a[0], func(s: Dictionary) -> void:
			s.visit.number = a[4]
			s.choices = {}
			s.people[a[1]] = {"talks": 1})
		await down()
		await talk_to(a[1])
		await answer(a[3])
		check(sim.state.choices.has(a[2]) and main.shore.people.has(a[1]), "%s is still there after \"%s\"" % [a[1], a[3]])
		await up()
		check(main.home.bartle == null, "and is not in two places")
		sim.state.visit.number += 2
		await put_away(3.0)
		await wait(1.5)
		check(not main.ashore.land().people.has(a[1]), "%s goes about on a later visit" % a[1])


# --- The caves --------------------------------------------------------------------------------------------------------


## How far the player is from the middle of the great stone, along the ground.
func from_the_stone() -> float:
	var gap: Vector3 = main.shore.extras.boulder.position - main.person.position
	return Vector2(gap.x, gap.z).length()


## A touch on the great stone walked the player right into it, both before it was pushed and after.
func case_the_stone_is_solid() -> void:
	await home_at("sounding_caves", func(s: Dictionary) -> void: s.choices = {})
	await down()
	await touch_part("boulder")
	await until(func() -> bool: return main.hud.is_open(), "the stone is asked about")
	check(from_the_stone() > 1.2, "the player stands in front of the stone (%.2f m)" % from_the_stone())
	await wait(0.4)
	await press("Push it aside")
	await wait(9.0)
	await touch_part("boulder")
	await until(func() -> bool: return main.hud.toast_text() == main.words.tales.boulder_push, "touching it where it is now")
	check(from_the_stone() > 1.9, "and beside it afterwards (%.2f m)" % from_the_stone())
	check(main.shore.can_walk(Vector2i(4, 7)) and main.shore.can_walk(Vector2i(4, 8)), "and the way in is open")


## Put away on a beach for weeks, the crab made every walk it would have made with somebody there.
func case_weeks_away_on_a_beach_are_like_weeks_away_at_home() -> void:
	await home_at("long_sand")
	await down()
	var told := []
	var hear := func(kind: String, id: String) -> void:
		if kind in ["left", "arrived"]:
			told.append(id)
	sim.happened.connect(hear)
	await put_away(21.0 * 24.0)
	await until(func() -> bool: return main.mode == main.Mode.HOME, "the game comes back")
	sim.happened.disconnect(hear)
	check(main.mode == main.Mode.HOME and not sim.ashore, "the player is home again")
	check(told.is_empty(), "no walk is told as if somebody had been there: %s" % [told])


# --- What looks as if it could be used ---------------------------------------------------------------------------------


## Rock pools looked like the place to catch things, and a palm or the giant crab answered for them.
func case_a_rock_pool_answers_and_says_where_catching_is() -> void:
	await home_at("long_sand")
	await down()
	sim.mark_seen("nipper")
	var land: Shore = main.ashore.land()
	var pools: Array = main.ashore._pools(land)
	check(pools.size() == 5, "Long Sand has its five rock pools (%d)" % pools.size())
	for pool: Vector3 in pools.slice(0, 2):
		await until(func() -> bool: return main.hud.toast_text() == "", "it is quiet", 30.0)
		var at := func() -> Vector2: return on_screen(land.global_transform * pool)
		var by := Shore.tile_under(pool.x, pool.z - 3.0)
		while not land.can_walk(by):  # Up to it first: from across the beach the giant crab's claw is in front.
			by += Vector2i(1 if pool.x < 0.0 else -1, 0)
		main.walker.go([by] as Array[Vector2i], false)
		await until(func() -> bool: return not main.walker.is_walking(), "walking up to the pool", 20.0)
		await wait(2.0)  # Until the view has come to rest behind you.
		await bring(at)
		await tap_at(at.call())
		await until(func() -> bool: return main.hud.toast_text() in main.words.steps.pools + main.words.steps.about_the_sea, "the pool at %s has a word" % pool, 15.0)
		check(main.person.global_position.distance_to(land.global_transform * pool) < 3.0, "you stand beside the pool at %s" % pool)
	for i in 3:
		if sim.seen("about_the_sea"):
			break
		await until(func() -> bool: return main.hud.toast_text() == "", "it is quiet again", 30.0)
		main.ashore.about_the_sea()
	check(sim.seen("about_the_sea"), "somebody has said where catching is")
	check(not main.ashore.about_the_sea(), "and says it once")


## "Good for sitting", and nobody could.
func case_a_stone_seat_is_for_sitting() -> void:
	await home_at("long_sand")
	Revive.set_step(sim, "dunes", Revive.LAST, main.clock.now())
	await down()
	await until(func() -> bool: return main.shore.parts().any(func(p: Shore) -> bool: return p.place == "middle"), "the Middle is there", 30.0)
	for part: Shore in main.shore.parts():
		if part.place == "middle":
			var stone := Vector2i(6, 10) + part._origin
			main.walker.enter(part.spot("meet_1"), main.shore.at, main.shore.can_walk)
			await wait(0.5)
			main.walker.go([stone] as Array[Vector2i], true, main.ashore._look_at.bind(stone))
			await until(func() -> bool: return main.person.action == "sit", "sitting on the stone", 20.0)
			await wait(1.0)
			await picture("stone_seat")


func case_a_log_is_for_sitting() -> void:
	await home_at("long_sand")
	await down()
	main.walker.go([Vector2i(6, 10)] as Array[Vector2i], true, main.ashore._look_at.bind(Vector2i(6, 10)))
	await until(func() -> bool: return main.person.action == "sit", "sitting on the log", 20.0)
	main.walker.go([Vector2i(8, 12)] as Array[Vector2i], false)
	await until(func() -> bool: return main.person.action == "" and not main.walker.is_walking(), "and getting up again", 20.0)


## A touch on Nell's face went past her to the sand, and began a drawing.
func case_somebody_answers_from_head_to_foot() -> void:
	await home_at("washing_cove")
	await down()
	if not main.shore.people.has("nell"):
		return
	var nell: Node3D = main.shore.people.nell
	await bring(func() -> Vector2: return on_screen(nell.global_position + Vector3(0, 0.8, 0)))
	for high: float in [0.4, 0.9, 1.4]:
		check(main.ashore._gap_to_person(nell, on_screen(nell.global_position + Vector3(0, high, 0))) < main.REACH, "a touch %.1f up is on her" % high)


## Whoever had looked out to sea before going up found the trees behind the beach gone from the garden's view.
func case_the_trees_are_there_from_home() -> void:
	for beach: String in ["long_sand", "river_mouth"]:
		await home_at(beach)
		await down()
		await wait(1.0)
		var land: Shore = main.ashore.land()
		var trees := []
		for part: Shore in land.parts():
			trees.append_array([part._trees, part._more_trees].filter(func(t: Variant) -> bool: return t != null))
		await until(func() -> bool:
			main.view.turn = 0.0  # Straight out to sea, whatever else there is to see.
			return trees.any(func(t: MeshInstance3D) -> bool: return not t.visible), "%s: they aren't drawn while nobody looks that way" % beach, 10.0)
		await up()
		check(land.is_far and trees.all(func(t: MeshInstance3D) -> bool: return t.visible), "%s: they are there again from home" % beach)


# --- What lies further in ---------------------------------------------------------------------------------------------


## Puts the player on a tile of the landing's grid, which counts back from 0 for what lies further in, and waits for the view.
func on_tile(tile: Vector2i, turned := 0.0) -> void:
	main.walker.enter(tile, main.shore.at, main.shore.can_walk)
	await wait(0.5)
	main.view.recentre()
	main.view.turn = turned
	await wait(3.0)
	main.hud.close()
	main.hud.hush()


## Where the floor of a tile is on the screen.
func floor_at(tile: Vector2i) -> Vector2:
	return on_screen(main.shore.to_global(main.shore.at(tile)))


func who_answers(at: Vector2) -> Array:
	return main.ashore._under_finger(at, main.view.project_ray_origin(at), main.view.project_ray_normal(at)).filter(func(a: Array) -> bool: return a[0] < INF)


## The old shell on the slope took touches on the floor of the rooms under it, though nobody can see it from in there.
func case_a_touch_on_the_floor_inside_the_hill_stays_inside() -> void:
	await home_at("grass_shoulder")
	await down()
	await on_tile(Vector2i(8, -4))
	check(sim.here() == "burrows", "they are inside")
	await tap_at(floor_at(Vector2i(8, -3)))
	await wait(6.0)
	check(sim.here() == "burrows" and "s_old_shell" not in sim.state.secrets, "a step across the floor ends at %s in %s" % [main.walker.tile, sim.here()])


## Everything that wasn't a rock or a log took touches as high as a tree does. A dip in the sand took them from the ground
## well behind it.
func case_low_things_take_no_touches_from_the_ground_behind() -> void:
	await home_at("long_sand")
	await down()
	await on_tile(Vector2i(7, -1))
	var pan: Vector2 = floor_at(Vector2i(8, -7))
	check(main.ashore._standing_at(pan) in [Vector2i(8, -7), Vector2i(9, -7)], "the clay pan still answers where it is")
	var taken := []
	for y in range(-16, -1):
		for x in range(2, 14):
			var t := Vector2i(x, y)
			var there: Variant = main.ashore._standing_at(floor_at(t))
			if in_view(floor_at(t)) and main.shore.can_walk(t) and there != null and part_kind(there) in ["pan", "plot", "fence"] and (there - t).length() >= 2.0:
				taken.append([t, there])
	check(taken.is_empty(), "free ground is taken by something low in front of it: %s" % [taken])


func part_kind(tile: Vector2i) -> String:
	for part: Shore in main.shore.parts():
		if part.kinds.has(tile):
			return part.kinds[tile]
	return ""


## What lies in the rooms under the hill took touches on the grass above it, and so did whoever was in there.
func case_nothing_under_the_turf_answers_from_outside() -> void:
	await home_at("grass_shoulder", func(s: Dictionary) -> void:
		s.neighbours.doris = Named.NEW.duplicate(true)
		s.neighbours.doris.told.merge({"met": 1.0, "wants": 2.0}))
	await down()
	var rooms: Shore = main.shore.parts()[1]
	await on_tile(Vector2i(5, 6))
	main.whereabouts.begin()
	await wait(1.0)
	var spots := range(rooms.pickup_nodes.size()).map(func(i: int) -> Vector3: return rooms.pickup_nodes[i].global_position + Vector3(0, 0.15, 0))
	spots.append(main.whereabouts._high("burrows", "doris"))
	for there: Vector3 in spots:
		var at := on_screen(there)
		check(main.view.is_position_behind(there) or who_answers(at).all(func(a: Array) -> bool: return a[0] > 0.5), "nobody answers from under the grass at %s" % at)
	await on_tile(rooms.pickup_tile(0) + Vector2i(0, 1))
	check(sim.here() == "burrows" and who_answers(on_screen(spots[0])).any(func(a: Array) -> bool: return a[0] < 0.5), "inside, what lies there can be picked up")


## Whoever was on the slope stayed in the picture, standing on nothing, once the slope was hidden for the player inside.
func case_nobody_stands_on_a_slope_that_is_not_drawn() -> void:
	await home_at("grass_shoulder")
	main.light_override = "day"
	main.wildlife._drawn["grass_shoulder %d day" % int(sim.state.visit.number)] = [{"id": "galah", "kind": 0, "spot": "ground", "count": 3}]
	await down()
	await on_tile(Vector2i(3, 0))
	var c: Critters = main.wildlife.ashore[main.shore]
	check(not c.ones.is_empty() and c.is_visible_in_tree(), "there are birds on the slope")
	main.walker.go([Vector2i(3, -3)] as Array[Vector2i], false)
	await until(func() -> bool: return sim.here() == "burrows" and not main.walker.is_walking(), "walking in")
	await wait(0.5)
	check(not c.is_visible_in_tree() and not main.whereabouts.spots.grass_shoulder.is_visible_in_tree(), "nobody of the slope is drawn from inside")
	check(c.ones.all(func(one: Critters.One) -> bool: return main.wildlife.gap_ashore(on_screen(one.middle())) == INF), "and none of them takes a touch")
	main.walker.go([Vector2i(3, 2)] as Array[Vector2i], false)
	await until(func() -> bool: return sim.here() == "grass_shoulder", "walking out")
	await wait(0.5)
	check(c.is_visible_in_tree() and main.whereabouts.spots.grass_shoulder.is_visible_in_tree(), "outside they are back")
	main.light_override = ""


## The way home from under the hill was walked under closed turf, with nobody in the picture for seconds.
func case_nobody_walks_home_under_the_grass() -> void:
	await home_at("grass_shoulder")
	await down()
	await on_tile(Vector2i(8, -6))
	check(main.shore.can_walk(main.shore.spot("entry") + Vector2i(0, -3)), "there is room outside to be seen walking the rest")
	var unseen := [0.0]
	main.ashore.go_up()
	await until(func() -> bool:
		if main.shore and main.walker.tile.y < 0 and sim.walked_in == "":
			unseen[0] += root.get_process_delta_time()
		return main.mode == main.Mode.HOME, "home from inside the hill", 40.0)
	check(unseen[0] < 0.4, "they are out of sight for %.1f seconds" % unseen[0])


## A small quiet thing done at the Green Pool gave the view back as it is down on the beach.
func case_the_pool_keeps_its_own_view() -> void:
	await home_at("river_mouth")
	await down()
	await on_tile(Vector2i(5, -3))
	check(main.view.shot == "pool", "the view of the pool (%s)" % main.view.shot)
	var bath: Pastime = main.pastimes.named("bath")
	bath.enter(main.shore)
	await until(func() -> bool: return main.pastimes.is_on(), "in at the bath house")
	await wait(2.0)
	bath.back()
	await until(func() -> bool: return main.mode == main.Mode.SHORE, "out again")
	await wait(1.0)
	check(sim.here() == "green_pool" and main.view.shot == "pool", "and the same afterwards (%s, in %s)" % [main.view.shot, sim.here()])


## Walking over to somebody across the edge of a place turned the view away while they were talking.
func case_the_edge_of_a_place_waits_for_a_talk() -> void:
	await home_at("river_mouth", func(s: Dictionary) -> void:
		for id: String in ["walter", "monty", "button"]:
			s.neighbours[id] = Named.NEW.duplicate(true)
			s.neighbours[id].told.met = GameClock.time() - 3.0 * 86400.0)
	await down()
	sim.state.places.green_pool.visits = 2
	await on_tile(Vector2i(8, 1))
	check(main.whereabouts.talk("button"), "somebody at the pool talks")
	await wait(0.3)
	check(main.close.has_view() and main.walker.is_walking(), "seen from close by, with the player on the way")
	await until(func() -> bool: return not main.walker.is_walking(), "walking over")
	await wait(1.0)
	check(main.walker.tile.y < -1 and main.close.has_view(), "the view stays with them over the edge (at %s)" % main.walker.tile)
	main.hud.close()
	await wait(1.5)
	check(sim.here() == "green_pool" and main.view.shot == "pool", "and the pool's own comes after the talk (%s, in %s)" % [main.view.shot, sim.here()])


## What is said on coming to a place for the first time was said at the next one, and on the rope line the words were
## those for the way through the hill.
func case_words_about_a_place_stay_there() -> void:
	Ways.early = ["hill", "rope"]
	await home_at("river_mouth")
	await down()
	await on_tile(Vector2i(8, -4))
	var hill: String = Named.about("doris").things.through.trim_prefix("~ ")
	await through("rope", "middle")
	await through("rope", "green_pool")
	check(main.hud.toast_text() != hill, "a ride isn't a walk through the hill")
	await through("rope", "middle")
	main.nipper.come(60.0)  # Since the first hour he has stayed at home.
	main.ashore._first_time("middle")
	check(main.words.nipper.middle in main.nipper._queue, "there is something to say about the Middle")
	await through("hill", "burrows")
	main.nipper._drop_what_is_past()  # As he does before he speaks.
	check(main.words.nipper.middle not in main.nipper._queue, "and it isn't said inside the hill")
	await through("hill", "middle")
	check(main.hud.toast_text() == hill, "the way through the hill has words of its own")
	Ways.early = []


## Through one of the ways as if it were the first time.
func through(way: String, to: String) -> void:
	sim.state.steps_seen.erase("through_" + way)
	main.ashore.go_through(way)
	await until(func() -> bool: return sim.here() == to and main.mode == main.Mode.SHORE, "by the %s to %s" % [way, to])
	await wait(0.2)


## Ashore, the scarf round the crab's eyes took the touch, and the tray for taking it off came up instead of the way home.
## It did so through hills, too, and in the rooms under them, where nobody could see the crab.
func case_ashore_a_touch_on_the_crab_is_about_going_home() -> void:
	for place: String in ["long_sand", "river_mouth", "grass_shoulder", "sounding_caves", "washing_cove"]:
		await home_at(place)
		main.view.cut()
		var knit: Pastime = main.pastimes.named("knitting")
		knit.kept().merge({"runs": [["ginger", 140.0]], "on": true, "done": true, "shown": true}, true)
		knit._put_on()
		await down()
		await wait(4.0)
		check(knit._scarf.is_worn(), "the crab wears a scarf at %s" % place)
		main.turn_towards(main.crab.eyes_position())
		await wait(3.0)
		if not main.view.is_position_in_frustum(main.crab.eyes_position()):
			main.ashore.look_for_crab()
			await wait(4.0)
		var worn: Vector3 = knit._scarf.to_global(knit._scarf.now(knit._scarf.way.size() / 2))
		var best := Vector2.INF
		for i in range(0, knit._scarf.way.size(), 3):
			var p := on_screen(knit._scarf.to_global(knit._scarf.now(i)))
			if knit._scarf.way[i].y >= 0.75 and in_view(p) and main.ashore.on_crab(main.view.project_ray_origin(p), main.view.project_ray_normal(p), INF):
				best = p
				break
		check(best != Vector2.INF, "the scarf can be seen from %s (%s)" % [place, on_screen(worn)])
		if best == Vector2.INF:
			continue
		await tap_at(best)
		await wait(0.6)
		check(not main.hud.is_open(), "a touch on the scarf brings up no tray at %s" % place)
		check(main.hud.toast_text() == (main.words.steps.leans_in as String).format({"crab": main.crab_name()}), "and is a pat at %s: \"%s\"" % [place, main.hud.toast_text()])
		await until(func() -> bool: return main.wild._out >= 1.0, "the way home lies beside it at %s" % place, 4.0)
		await picture("crab_%s" % place)
		await tap_at(best)
		await wait(1.0)
		check(main.mode == main.Mode.SHORE, "a second pat is a pat too, and nobody is carried off %s" % place)
		await until(func() -> bool: return main.wild._out >= 1.0 and not main.wild.tokens.is_empty(), "with the way home again at %s" % place, 4.0)
		if not main.wild.tokens.is_empty():
			await tap_at(main.wild.tokens[0].at)
		await until(func() -> bool: return main.mode == main.Mode.HOME, "the button goes home from %s" % place, 60.0)


## Where hills or a roof hide the crab, a touch in its direction is a touch on what is there.
func case_a_crab_nobody_can_see_takes_no_touch() -> void:
	for one: Array in [["long_sand", "dunes"], ["long_sand", "middle"], ["grass_shoulder", "burrows"], ["river_mouth", "green_pool"]]:
		await home_at(one[0])
		var knit: Pastime = main.pastimes.named("knitting")
		knit.kept().merge({"runs": [["ginger", 140.0]], "on": true, "done": true, "shown": true}, true)
		knit._put_on()
		await down()
		var from: Vector2i = Shore.ORIGIN[one[1]]
		var stood := Vector2i.ZERO
		for y in range(from.y + 3, from.y + 14):
			for x in range(3, 13):
				if stood == Vector2i.ZERO and main.shore.can_walk(Vector2i(x, y)) and Vector2i(x, y) != Vector2i.ZERO:
					stood = Vector2i(x, y)
		await on_tile(stood)
		main.turn_towards(main.crab.eyes_position())
		await wait(3.0)
		var hidden := 0
		var taken := []
		var spots := []
		for y in range(60, 780, 24):
			for x in range(12, 390, 24):
				spots.append(Vector2(x, y))
		var eyes := on_screen(main.crab.eyes_position())
		for y in range(-60, 61, 8):
			for x in range(-60, 61, 8):
				spots.append(eyes + Vector2(x, y))
		for p: Vector2 in spots:
			var o: Vector3 = main.view.project_ray_origin(p)
			var r: Vector3 = main.view.project_ray_normal(p)
			var far: float = main.ashore.crab_along(o, r)
			if far == INF:
				continue
			var shut: bool = one[1] == "burrows"
			for k in range(2, 60):
				var q := o + r * far * k / 60.0
				shut = shut or q.distance_to(o) < far - 5.0 and q.y > 0.0 and main.island.height(q.x, q.z) > q.y + 0.6
			if shut:
				hidden += 1
				if main.ashore.on_crab(o, r, INF) or knit.gap_ashore(p) < INF:
					taken.append(p)
		print("%s: from %s the crab is hidden at %d of the touches" % [one[1], stood, hidden])
		check(taken.is_empty(), "in the %s a crab that can't be seen takes touches at %s" % [one[1], taken.slice(0, 5)])
