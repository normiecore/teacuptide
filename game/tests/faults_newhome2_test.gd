extends "res://tests/faults.gd"
## Faults once found in the things of the home that are played with, sat on, looked at and lit (play/home).


## A quiet home some weeks in, holding only these: things as [id, across, along], plants as [id, across, along, stage].
func calm(items := [], plants := [], terraces := ["terrace_1"]) -> void:
	var now := GameClock.time()
	var s := Homes.new_home(sim.content)
	s.crab.merge({"name": "Biscuit", "arrived_utc": now - 4.0 * 3600.0, "leaves_utc": now + 20.0 * 3600.0, "rest_until_utc": now - 3600.0, "walks": 9}, true)
	s.merge({"created_utc": now - 20.0 * 86400.0, "last_seen_utc": now - 5.0}, true)
	s.visit = {"started_utc": now - 600.0, "number": 20, "creature_stepped": true, "wonder_rolled": true, "flowers_rolled": true}
	s.steps_seen = Homes.seen_all(sim.content)
	s.wardrobe.items = s.wardrobe.items.filter(func(g: Dictionary) -> bool: return g.at == "worn")
	s.bag.materials = {"driftwood": 10, "stone": 10, "fibre": 10}
	s.bag.stored_items = []
	s.home.items = []
	s.home.plants = []
	s.home.terraces = terraces
	for i: Array in items:
		s.home.items.append({"id": i[0], "from_place": "long_sand", "skin": null, "uid": int(s.home.next_uid), "tile": [i[1], i[2]], "turn": 0, "placed_utc": now, "placed_at": "long_sand", "memory": null})
		s.home.next_uid = int(s.home.next_uid) + 1
	for p: Array in plants:
		s.home.plants.append({"uid": int(s.home.next_uid), "id": p[0], "tile": [p[1], p[2]], "planted_utc": now, "from_place": "long_sand", "stage": p[3],
			"stage_ready_utc": now + 9000.0, "cared_this_stage": true, "gift_ready_utc": null})
		s.home.next_uid = int(s.home.next_uid) + 1
	await open_home(s)


## A point on the screen where a touch meets this very thing.
func spot(uid: int) -> Vector2:
	var at := func() -> Vector2: return on_screen(main.home.things[uid].global_position + Vector3(0, 0.15, 0))
	await bring(at)
	for r in 10:
		for i in 12:
			var p: Vector2 = at.call() + Vector2.from_angle(i * TAU / 12.0) * r * 7.0
			if in_view(p) and int(main.hands.thing_at(p).get("uid", -1)) == uid:
				return p
	check(false, "the %s can be touched" % sim.by_uid(uid).id)
	return at.call()


## Holds a thing until it is in the hand, and returns where the finger is.
func lift(id: String) -> Vector2:
	var at: Vector2 = await spot(int(thing(id).uid))
	touch(at, true)
	await until(func() -> bool: return main.hands.busy(), "holding the %s lifts it" % id, 3.0)
	return at


# --- Cases ------------------------------------------------------------------------------------------------------------


## A jar of sea touched after dark stayed squat for good, and tipped to one side if the view was turned from it while it
## shook.
func case_a_shaken_jar_stands_as_it_did() -> void:
	await calm([["spark_jar", 3, 3]])
	var uid := int(thing("spark_jar").uid)
	await tap_at(await spot(uid))
	await wait(1.5)
	var node: Node3D = main.home.things[uid]
	check(node.scale.is_equal_approx(Vector3.ONE), "it has its own shape again, and not %s" % node.scale)
	for early in 4:
		var at: Vector2 = await spot(uid)
		await tap_at(at)
		await wait(0.09 + 0.05 * early)
		await drag(at, at + Vector2(60, 0))
		await wait(1.5)
		check(absf(node.rotation.z) < 0.001, "it stands straight, and does not lean by %.2f" % node.rotation.z)
		await recentre()


## A fourth dish let go over the blanket was told to be a present for the crab. What the blanket has to say about three
## dishes was never heard.
func case_a_full_blanket_says_so() -> void:
	await calm([["picnic_blanket", 2, 2]])
	var dishes: Array = Kitchen.dishes().keys().slice(0, 4)
	thing("picnic_blanket").look = {"dishes": dishes.slice(0, 3)}
	sim.state.kitchen.dishes = {dishes[3]: 1}
	main.home.refresh()
	await wait(0.5)
	await pick_from_cloth("dish", dishes[3])
	var to: Vector2 = await spot(int(thing("picnic_blanket").uid))
	await carry(main.hands.finger, to)
	touch(to, false)
	await wait(0.3)
	check(main.hud.toast_text() == main.content.said.ground.blanket_full, "it says it is full, and not \"%s\"" % main.hud.toast_text())
	check(Kitchen.bowls(sim, dishes[3]) == 1, "the dish is still in the satchel")


## A second dish touched while the first was being eaten went from the blanket into the satchel, unseen and uneaten.
func case_a_dish_waits_on_the_blanket_until_the_last_is_eaten() -> void:
	Story.switch(false)  # A new home that skips its first hour, in which the story holds things back.
	await calm([["picnic_blanket", 2, 2]])
	var dishes: Array = Kitchen.dishes().keys().slice(0, 3)
	thing("picnic_blanket").look = {"dishes": dishes}
	sim.state.kitchen.dishes = {}
	main.home.refresh()
	await wait(0.5)
	var on := func() -> Array: return HomeSet.own(thing("picnic_blanket"), "dishes", [])
	var models: GDScript = load("res://look/models/home/ground.gd")
	var dish := func(i: int) -> Vector2: return on_screen(main.home.things[int(thing("picnic_blanket").uid)].global_transform * (models.DISHES[i] + Vector3(0, 0.05, 0)))
	await tap_at(dish.call(0))
	await until(func() -> bool: return on.call().size() == 2, "they sit down and take the first")
	await wait(0.5)
	await tap_at(dish.call(1))
	await wait(0.5)
	check(sim.state.kitchen.dishes.is_empty(), "no dish goes into the satchel: %s" % sim.state.kitchen.dishes)


## The tune went on in another home that was opened meanwhile, from whatever stood there under the same number.
func case_a_record_stops_with_the_home_it_was_in() -> void:
	await calm([["gramophone", 2, 3]])
	await tap_at(await spot(int(thing("gramophone").uid)))
	await until(func() -> bool: return main.furniture.sets.play.playing() >= 0, "it plays")
	await calm([["bench", 2, 3]])
	check(main.furniture.sets.play.playing() < 0, "a bench does not play it")


## A small round token lay in front of a kite in the air, and a touch on it brought the kite down as well.
func case_a_token_is_not_the_kite_behind_it() -> void:
	await calm([["kite", 0, 4], ["bench", 1, 1]], [], ["terrace_1", "terrace_2", "terrace_3"])
	thing("kite").look = {"up": true}
	main.home.refresh()
	await wait(1.0)
	var over := func() -> Vector2: return on_screen(main.home.things[int(thing("kite").uid)].get_node("kite").global_position)
	main.view.turn = 0.6
	await wait(1.0)
	await bring(over)
	var token := {}
	for i in 60:
		if not sim.move_thing(thing("bench"), Vector2i(i % 6 - 2, i / 6 - 10), 0):
			continue
		main.home.refresh()
		main.hands.keep_warm(int(thing("bench").uid))
		await wait(1.2)
		for one: Dictionary in main.arrange.tokens:
			if token.is_empty() and main.arrange._out >= 1.0 and one.kind == "turn" and one.at.distance_to(over.call()) < 28.0:
				token = one
		if not token.is_empty():
			break
	check(not token.is_empty(), "one of them lies over the kite")
	await tap_at(token.get("at", Vector2.ZERO))
	await wait(0.5)
	check(int(thing("bench").turn) != 0, "the bench turns")
	check(HomeSet.own(thing("kite"), "up", false), "and the kite stays up")


## Holding a finger where a kite hung in front of a bench lifted the bench, and letting go of that brought the kite down too.
func case_letting_go_of_a_thing_leaves_the_kite_up() -> void:
	await calm([["kite", 0, 4]], [], ["terrace_1", "terrace_2", "terrace_3"])
	thing("kite").look = {"up": true}
	main.home.refresh()
	await wait(1.0)
	var kite: Node3D = main.home.things[int(thing("kite").uid)].get_node("kite")
	var found := false
	await bring(func() -> Vector2: return on_screen(kite.global_position))
	for x in 7:
		for y in range(-9, 6):
			if not found and sim.can_place("lantern", Vector2i(x, y), 0) and in_view(on_screen(kite.global_position)):
				var at: Vector3 = main.home.to_global(main.home.tile_middle(Vector2i(x, y)) + Vector3(0, 0.3, 0))
				if on_screen(at).distance_to(on_screen(kite.global_position)) < 26.0:
					sim.state.bag.stored_items.append({"id": "lantern", "from_place": "long_sand", "skin": null})
					found = not sim.place_stored("lantern", Vector2i(x, y), 0, main.clock.now()).is_empty()
	main.home.refresh()
	check(found, "there is a place behind the kite (it is at %s)" % on_screen(kite.global_position))
	await wait(0.5)
	var at := on_screen(kite.global_position)
	touch(at, true)
	await until(func() -> bool: return main.hands.busy(), "the lantern comes up", 3.0)
	touch(on_screen(kite.global_position) if on_screen(kite.global_position).distance_to(at) < 5.0 else at, false)
	await wait(1.0)
	check(HomeSet.own(thing("kite"), "up", false), "the kite is still up")


## The phone put away for a good while in the middle of a look through the telescope: back in the garden, the satchel and
## the sun lay over the round picture and did not answer, and nobody stood in the garden.
func case_coming_back_puts_the_telescope_down() -> void:
	await calm([["telescope", 2, 3]])
	await tap_at(await spot(int(thing("telescope").uid)))
	var toy: HomeSet = main.furniture.sets.play
	await until(func() -> bool: return toy.looking_at() != "", "they look through it")
	await wait(0.5)
	await put_away(0.6)
	await wait(1.5)
	check(toy.looking_at() == "" and main.person.visible, "they stand in the garden")
	check(main.view.shot != "vista", "and see it")


## Some minutes away change nothing: they still look through it, and a touch puts it down as ever.
func case_a_short_while_away_leaves_the_telescope_up() -> void:
	await calm([["telescope", 2, 3]])
	await tap_at(await spot(int(thing("telescope").uid)))
	var toy: HomeSet = main.furniture.sets.play
	await until(func() -> bool: return toy.looking_at() != "", "they look through it")
	await wait(0.6)
	await put_away(0.1)
	await wait(1.5)
	check(toy.looking_at() != "" and main.view.shot == "vista", "they are still looking")
	await tap_at(Vector2(200, 420))
	await wait(1.5)
	check(toy.looking_at() == "" and main.person.visible, "a touch puts it down")
	check(main.view.shot != "vista", "and they see the garden")


## The ball rolled through a small crab that stood in its way, and came to rest inside it.
func case_the_ball_does_not_roll_into_a_crab() -> void:
	await calm([["beach_ball", 2, 2]])
	sim.crabs.data.mine = [{"uid": 1, "kind": "bell", "glaze": 0, "name": "", "met_utc": 1.0, "met_at": "long_sand", "age": "grown", "shell": "", "shared": 9,
		"last_day": "", "extra_day": "", "out": true, "ready_utc": null, "for_uid": -1}]
	sim.crabs.data.next_uid = 2
	await until(func() -> bool: return main.crabs.at_home != null and not main.crabs.at_home.pals.is_empty(), "the crab is out")
	var toy: HomeSet = main.furniture.sets.play
	var hit := 0
	for i in 12:
		var ball := thing("beach_ball")
		var pal: Object = main.crabs.at_home.pals[0]
		var here := Sim.tile_of(ball)
		var beyond: Vector2i = here + (here - main.walker.tile).sign()
		if beyond == here or not main.open_at_home(beyond):
			sim.move_thing(ball, Vector2i(2, 2), 0)
			main.home.refresh()
			here = Vector2i(2, 2)
			main.walker.enter(Vector2i(2, 3), main.home.tile_middle, main.open_at_home)
			beyond = Vector2i(2, 1)
		pal.path.clear()
		pal.hop = {}
		pal.stay = true
		pal.tile = beyond
		pal.node.position = main.home.tile_middle(beyond)
		toy._kick(ball)
		hit += int(Sim.tile_of(ball) == beyond or (Sim.tile_of(ball) - here).sign() == (beyond - here) and Sim.tile_of(ball) != here)
		await until(func() -> bool: return toy._ball.is_empty(), "it comes to rest")
	check(hit == 0, "it went through the crab %d times" % hit)


## On an iPhone, turning the telescope for longer than half a second and letting go put it down.
func case_turning_the_telescope_slowly_does_not_put_it_down() -> void:
	await calm([["telescope", 2, 3]])
	await tap_at(await spot(int(thing("telescope").uid)))
	var toy: HomeSet = main.furniture.sets.play
	await until(func() -> bool: return toy.looking_at() != "", "they look through it")
	await wait(0.6)
	touch(Vector2(120, 400), true)
	for i in 20:
		await process_frame
		if i == 17:
			var e := InputEventScreenTouch.new()
			e.index = 5
			e.position = root.get_final_transform() * Vector2(120 + i * 6, 400)
			e.pressed = true
			e.long_press = true
			Input.parse_input_event(e)
			Input.flush_buffered_events()
		else:
			slide_to(Vector2(126 + i * 6, 400), Vector2(120 + i * 6, 400))
	touch(Vector2(240, 400), false)
	await wait(0.6)
	check(toy.looking_at() != "", "they are still looking")


## Whoever went to the front seat from a stool right beside it was put back on the ground, and sat there in the air
## while the view was from the front.
func case_from_a_stool_to_the_front_seat() -> void:
	await calm([["log_stool", 2, 4]])
	await tap_at(await spot(int(thing("log_stool").uid)))
	await until(func() -> bool: return main.person.action == "sit", "they sit down")
	await wait(0.8)
	main.travel.go()
	await until(func() -> bool: return main.travel.seated, "they go to the front")
	await wait(1.0)
	check(main.person.position.is_equal_approx(Travel.SEAT), "they are in the front seat, and not at %s" % main.person.position)


## Whoever opened the satchel on the way to the telescope saw the coast through it with the cloth across, and no touch on
## the cloth did anything.
func case_the_satchel_opened_on_the_way_to_the_telescope() -> void:
	await calm([["telescope", 0, 1]])
	await tap_at(await spot(int(thing("telescope").uid)))
	await tap_at(main.hud.satchel.get_global_rect().get_center())
	await until(func() -> bool: return main.hud.cloth.open, "the cloth rolls out")
	await until(func() -> bool: return not main.walker.is_walking(), "they get there")
	await wait(1.0)
	check(main.hud.cloth.open and main.furniture.sets.play.looking_at() == "", "the cloth is there to choose from, and nothing else")


## The steam of a bath went with the home it was in. In a bath in the next home there was none, nor any warmth, and every
## frame from then on was a script fault.
func case_a_bath_in_another_home_is_warm_too() -> void:
	for home in 2:
		await calm([["bath_tub", 2, 3]])
		await tap_at(await spot(int(thing("bath_tub").uid)))
		await until(func() -> bool: return main.person.action == "floor", "they get in")
		await wait(1.5)
		check(sim.seen("told:bath") and Kitchen.is_hot(sim, main.clock.now()), "it warms them")
