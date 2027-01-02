extends "res://tests/faults.gd"
## What makes the first minutes plain: the whole crab before anybody wakes up, the first quest large, what lies on a beach shown
## in the list and by its light, a way to somewhere else at a touch on the crab, and the squares that a barrel waters.
##   scripts/test.py easy_start


func case_the_crab_is_seen_before_somebody_wakes() -> void:
	main._wake_up()
	await wait(1.0)
	check(main.view.shot == "look", "the whole crab is in view at first")
	if main.scene_view.is_on():
		await wait(1.0)
		await tap_at(Vector2(336, 46))
		await until(func() -> bool: return not main.scene_view.is_on(), "the first scene is over")
		await wait(3.0)
	check(main.view.shot == "look", "and after the scene")
	await picture("easy_1_crab")
	await tap_at(Vector2(195, 420))
	await wait(6.0)
	await picture("easy_1b_wake")
	check(main.view.shot == "wake", "a touch goes to whoever lies there, and not to %s" % main.view.shot)


func case_the_first_quest_is_large() -> void:
	await open_home(Homes.full(main.content))
	main.arrivals.sign.still = false
	main.arrivals.sign.bring({"text": "Why is a crab this big called the Teacup?", "names": [], "kind": "find"}, "Nipper has spotted something", Vector2(195, 800), Vector2(195, 90), 91.0, true)
	await wait(1.2)
	await picture("easy_2_quest")
	check(main.arrivals.sign.size.x > 300.0, "it is wide")
	main.arrivals.sign.drop()


func case_the_list_shows_what_lies_here() -> void:
	await home_at("long_sand")
	main.ashore.go_down()
	await until(func() -> bool: return main.mode == main.Mode.SHORE, "ashore")
	await wait(1.0)
	var spots: Array = sim.state.places.long_sand.spots
	for spot: Dictionary in spots:
		spot.taken = false
	sim.state.bag.materials.driftwood = 2
	sim.mark_seen("made")
	main.nipper.choose_idea("gather")
	check(main.nipper.idea.id == "gather", "what lies about is something to do: %s" % [main.nipper._all.map(func(i: Dictionary) -> String: return i.id)])
	main.hopes.open_page()
	await wait(1.0)
	await picture("easy_5_list")
	var page: HopePage = main.hopes.page
	var rows: Array = page._lying_here("now")
	var kinds := {}
	for spot: Dictionary in spots:
		kinds[spot.kind.get_slice(":", 0)] = true
	check(rows.size() == kinds.size() and rows.size() > 1, "a row for each kind: %d rows, %s" % [rows.size(), kinds.keys()])
	for row: Control in rows:
		row.free()
	for spot: Dictionary in spots:
		spot.taken = true
	check(page._lying_here("now").is_empty(), "and nothing once it is all picked up")


func case_the_crab_offers_another_place() -> void:
	await home_at("long_sand")
	main.ashore.go_down()
	await until(func() -> bool: return main.mode == main.Mode.SHORE, "ashore")
	await wait(1.0)
	main.ashore._touch_crab(Vector2(195, 400), Vector3.ZERO, Vector3.FORWARD)
	await wait(0.3)
	var offered: Array = main.wild._asks.get("offers", []).map(func(o: Array) -> String: return o[0])
	check(str(offered).contains("map"), "a way to somewhere else lies beside the crab: %s" % [offered])
	await picture("easy_3_crab")


func case_a_barrel_shows_what_it_waters() -> void:
	var s: Dictionary = Homes.full(main.content)
	s.home.items = [{"id": "rain_barrel", "from_place": "long_sand", "skin": null, "uid": 1, "tile": [3, 3], "turn": 0, "placed_utc": 0.0, "placed_at": "long_sand", "memory": null}, {"id": "stool", "from_place": "long_sand", "skin": null, "uid": 2, "tile": [5, 5], "turn": 0, "placed_utc": 0.0, "placed_at": "long_sand", "memory": null}]
	s.home.plants = []
	s.home.next_uid = 3
	await open_home(s)
	check(main.hands.water.count() == 0, "nothing is lit by itself")
	for uid: int in [1, 2]:
		var one: Dictionary = sim.by_uid(uid)
		main.hands.finger = main.view.unproject_position(main.home.to_global(main.home.tile_middle(Sim.tile_of(one)))) + Vector2(0, Hands.ABOVE)
		main.hands.lift({"id": one.id, "how": "move", "thing": one, "plant": false, "turn": 0, "uid": uid}, main.home.things[uid])
		main.hands.carrying.merge({"moved": 200.0, "settles": 0.0}, true)
		await wait(0.8)
		if uid == 1:
			await picture("easy_4_barrel")
		check((main.hands.water.count() > 8) == (uid == 1), "%s lights %d squares" % [one.id, main.hands.water.count()])
		main.hands.cancel()
		await wait(0.8)
	check(main.hands.water.count() == 0, "and they go with it")


func case_a_seed_shows_where_it_grows() -> void:
	await open_home(Homes.full(main.content))
	sim.state.bag.seeds = {"lavender": 3}
	var id: String = sim.state.bag.seeds.keys()[0]
	var open: Array = FreeSquares.for_seed(sim, id, main.walker.tile)
	check(open.all(func(t: Vector2i) -> bool: return sim.can_plant(t, -1, id)), "only where it may be planted")
	check(main.satchel.seed_chosen() == "", "and nothing while the satchel is shut")


## A bird at the water's edge that makes room for the player stood in the air, where the bank slopes (a tester, 2 January).
func case_nobody_floats_beside_a_bank() -> void:
	await home_at("river_mouth")
	main.ashore.go_down()
	await until(func() -> bool: return main.mode == main.Mode.SHORE, "ashore")
	var shore: Shore = main.ashore.part()
	var crowd: Critters = main.wildlife.ashore[shore]
	var sloped := 0
	for x in range(0, 16):
		for y in range(0, 16):
			if not shore.can_walk(Vector2i(x, y)):
				continue
			var rest := shore.at(Vector2i(x, y))
			for way: Vector3 in [Vector3(0.3, 0, 0), Vector3(-0.3, 0, 0), Vector3(0, 0, 0.3), Vector3(0, 0, -0.3)]:
				var stands := crowd._on_ground(rest, rest + way)
				sloped += int(absf(stands.y - rest.y) > 0.05)
				check(absf(stands.y - shore.floor_at(stands.x, stands.z)) < 0.03, "it stands on the ground beside %s" % Vector2i(x, y))
	check(sloped > 3, "and there are banks that slope: %d" % sloped)
