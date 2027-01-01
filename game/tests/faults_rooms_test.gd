extends "res://tests/faults.gd"
## Faults once found in the rooms inside huts and cottages, and in what goes on outside while somebody is in one.


## A quiet home some weeks in with a house in the garden. `items` stand in the room, as [id, across, along, turn], and
## `outside` in the garden. A room begins at (20, 0) in a hut and at (28, 0) in a cottage.
func calm(items := [], outside := [], house := "hut", stored := []) -> void:
	await open_home(a_home(items, outside, house, stored))


func a_home(items := [], outside := [], house := "hut", stored := []) -> Dictionary:
	var now := GameClock.time()
	var s := Homes.new_home(sim.content)
	s.crab.merge({"name": "Biscuit", "arrived_utc": now - 4.0 * 3600.0, "leaves_utc": now + 20.0 * 3600.0, "rest_until_utc": now - 3600.0, "walks": 9}, true)
	s.merge({"created_utc": now - 20.0 * 86400.0, "last_seen_utc": now - 5.0}, true)
	s.visit = {"started_utc": now - 600.0, "number": 20, "creature_stepped": true, "wonder_rolled": true, "flowers_rolled": true}
	s.steps_seen = Homes.seen_all(sim.content)
	s.bag.materials = {"driftwood": 10, "stone": 10, "fibre": 10}
	s.bag.stored_items = stored.map(func(id: String) -> Dictionary: return {"id": id, "from_place": "long_sand", "skin": null})
	s.home.items = []
	s.home.plants = []
	s.rooms = {"1": {"items": [], "plants": [], "terraces": [Rooms.LEVELS[house]], "next_uid": 1, "style": 0}}
	for i: Array in [[house, 1, 1]] + outside:
		s.home.items.append(_thing(s, i, now))
	s.home.items[0].room = 1
	for i: Array in items:
		s.rooms["1"].items.append(_thing(s, i, now))
	return s


func _thing(s: Dictionary, i: Array, now: float) -> Dictionary:
	s.home.next_uid = int(s.home.next_uid) + 1
	return {"id": i[0], "from_place": "long_sand", "skin": null, "uid": int(s.home.next_uid) - 1, "tile": [i[1], i[2]], "turn": i[3] if i.size() > 3 else 0,
		"placed_utc": now, "placed_at": "long_sand", "memory": null}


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


func go_in() -> void:
	for t: Dictionary in sim.state.home.items:
		if Rooms.LEVELS.has(t.id):
			await tap_at(await spot(int(t.uid)))
			break
	await until(func() -> bool: return main.rooms.on() and main.mode == main.Mode.HOME and main._page <= 0.05, "through the door")
	await wait(0.5)


func go_out() -> void:
	main.rooms.leave()
	await until(func() -> bool: return not main.rooms.on() and main.mode == main.Mode.HOME and main._page <= 0.05, "out again")
	await wait(0.5)


# --- Cases ------------------------------------------------------------------------------------------------------------


class Files extends Node:
	signal happened(event: Dictionary)
	func ask(_what: String, _with := {}) -> bool:
		return true


## Saved to Files from inside a hut, the home in the file was only the room: opened again, the garden and all in it was gone.
func case_a_home_saved_to_files_from_a_room_is_all_there() -> void:
	await calm([["armchair", 21, 1]], [["bench", 4, 4]])
	await go_in()
	var was: Variant = main.backup.apple
	var files := Files.new()
	main.backup.apple = files
	main.backup.save_to_files()
	main.backup.apple = was
	files.free()
	main.hud.close()
	var state := HomeCopies.open(HomeCopies.read(FileAccess.get_file_as_string(Backup.FILE)))
	check(state.home.terraces == ["terrace_1"] and state.home.items.map(func(i: Dictionary) -> String: return i.id) == ["hut", "bench"], "the garden is the home in the file: %s" % [state.home.items])
	check(state.rooms["1"].items.size() == 1, "and the room is there")
	await go_out()


## Looking back over the weeks showed the inside of the hut in place of the garden, if the picture was kept while indoors.
func case_plans_of_the_garden_kept_from_a_room_are_of_the_garden() -> void:
	await calm([["tea_dresser", 21, 0]], [["bench", 4, 4]])
	await go_in()
	sim.state.cups_utc = {}
	sim.state.cups_due_utc = {}
	var plans: int = sim.state.home_snapshots.size()
	var t: float = main.clock.now()
	for i in 200:
		sim.tick(t + i)
	check(sim.state.home_snapshots.size() > plans, "a day worth a cup has come")
	for plan: Dictionary in sim.state.home_snapshots.slice(plans):
		check("room_hut" not in plan.terraces and "hut," in str(plan.layout), "it is a plan of the garden: %s" % plan)
	await go_out()


## From a dresser in a room, looking back said that everything in the garden had changed since.
func case_looking_back_from_a_room_compares_with_the_garden() -> void:
	await calm([["tea_dresser", 21, 0]], range(10).map(func(i: int) -> Array: return ["path", i % 5, 3 + i / 5]))
	Then.keep(sim, main.clock.now())
	var plan: Dictionary = sim.state.home_snapshots[-1]
	check(Then.difference(sim, plan) == 0, "nothing has changed")
	await go_in()
	check(Then.difference(sim, plan) == 0, "nothing has changed from in here, either: %d" % Then.difference(sim, plan))
	await go_out()


## A shelf in a room is seen from close by as well, and leaving in the middle of that leaves nothing of it behind.
func case_a_shelf_in_a_room_from_close_by() -> void:
	await calm([["keepsake_shelf", 21, 0], ["table", 22, 2]])
	sim.state.bag.keepsakes = ["s_teapot", "s_sock"]
	await go_in()
	for id: String in ["keepsake_shelf", "table"]:
		main.uses.touch(thing(id), Vector2.ZERO)
		await until(func() -> bool: return main.shelf.is_on() and main.hud.cloth.out > 0.95 and main.view.held == 0.0, "the %s from close by" % id)
		for place in 4:
			var at := on_screen(main.shelf._spot(thing(id), place))
			check(in_view(at) and at.y < main.hud.cloth.position.y, "place %d of the %s can be seen: %s" % [place, id, at])
		await picture("room_" + id)
		await tap_at(on_screen(main.shelf._spot(thing(id), 2)))
		main.shelf.act({"kind": "keepsake", "id": sim.state.bag.keepsakes[0]})
		check(Shelf.at(thing(id), 2).get("kind") == "keepsake", "something is put there")
		if id == "keepsake_shelf":
			await tap_at(Vector2(20, 150))
			await until(func() -> bool: return not main.close.has_view() and main.view.held == 0.0, "and back to the room")
	await go_out()
	await wait(1.0)
	check(not main.shelf.is_on() and not main.close.has_view() and main.view.shot == "home", "nothing of it is left outside: %s" % main.view.shot)


## After the phone's clock went back, flowers on a rack in a room hung there for days without drying.
func case_flowers_drying_in_a_room_dry_when_the_clock_goes_back() -> void:
	await calm([["drying_rack", 21, 1]])
	sim.state.bag.gifts = {"pigface": 1}
	await go_in()
	var rack := thing("drying_rack")
	Holds.put(sim, rack, "gift", "pigface", main.clock.now())
	await go_out()
	main.clock.skipped -= 5.0 * 86400.0
	await wait(3.0)
	check(Holds.is_dry(Holds.on(rack)[0], main.clock.now() + 86400.0), "it is dry after a day")
	await close_and_open()


## A present carried in a room turned the room round, and let go at the wrong place it was eaten by the crab outside.
func case_a_present_let_go_in_a_room_is_not_eaten_outside() -> void:
	await calm([["armchair", 21, 1]])
	sim.state.bag.gifts = {"taro": 40}
	await go_in()
	for turn: float in [0.0, 1.5, 3.0]:
		main.view.turn = turn
		main.view.zoom = 1.2
		await wait(1.5)
		for y in range(130, 720, 90):
			for x in range(30, 380, 80):
				main.hands.finger = Vector2(x, y)
				main.hands.take_out("gift", "taro")
				await process_frame
				await process_frame
				main.hands.let_go()
		check(absf(wrapf(main.view.turn - turn, -PI, PI)) < 0.01, "nor does the room turn round to it")
	check(int(sim.state.bag.gifts.get("taro", 0)) == 40 and int(sim.state.crab.gifts) == 0, "all of it is still in the satchel: %s" % sim.state.bag.gifts)
	await go_out()


## The potter's wheel in a hut or a cottage stopped as soon as it began, and no pot could be made there.
func case_the_wheel_can_be_used_in_a_room() -> void:
	for house: String in ["hut", "cottage"]:
		await calm([["potters_wheel", 21 if house == "hut" else 30, 1]], [], house)
		await go_in()
		main.uses.touch(thing("potters_wheel"), Vector2(195, 400))
		await until(func() -> bool: return is_instance_valid(main.furniture.sets.craft.potting), "the wheel turns", 15.0)
		await wait(3.0)
		var craft: Node = main.furniture.sets.craft
		check(is_instance_valid(craft.potting), "and goes on turning in the %s" % house)
		if is_instance_valid(craft.potting):
			var at: Vector2 = on_screen(main.home.things[int(thing("potters_wheel").uid)].to_global(Vector3(0, 0.7, 0)))
			check(at.x > 60 and at.x < 330 and at.y > 200 and at.y < 640, "it is in the picture, at %s" % at)
			check(main.view.global_position.distance_to(main.home.things[int(thing("potters_wheel").uid)].global_position) < 6.0, "close to, at %.1f" % main.view.global_position.distance_to(main.home.things[int(thing("potters_wheel").uid)].global_position))
			craft._leave()
		await wait(1.5)
		await go_out()


## A telescope in a room showed no coast, and afterwards the room was seen from far off, as if it were the garden.
func case_after_the_telescope_the_room_is_seen_as_before() -> void:
	await calm([["telescope", 21, 1]])
	await go_in()
	var from: Transform3D = main.view.global_transform
	main.uses.touch(thing("telescope"), Vector2(195, 400))
	var play: Node = main.furniture.sets.play
	await until(func() -> bool: return play.looking_at() != "", "looking through it", 15.0)
	await wait(0.5)
	check(main.island.visible and main.look._sea.visible, "there is a coast to be seen")
	await until(func() -> bool: return play._glass.is_empty(), "it comes to an end", 25.0)
	await wait(3.0)
	check(main.view.shot == "room_hut", "the view is of the room and not of %s" % main.view.shot)
	check(not main.island.visible and main.home.visible and main.person.visible and not main.look._sea.visible, "with nothing of outside in it")
	check(main.view.global_position.distance_to(from.origin) < 6.0, "from where it was, not %.1f away" % main.view.global_position.distance_to(from.origin))
	await go_out()
	check(main.island.visible and main.crab.visible, "outside is there again")


## Asked at the map in a room to go somewhere, the player walked into the wall and never came to the front seat.
func case_the_map_in_a_room_leads_out_to_the_front_seat() -> void:
	await calm([["map_table", 21, 1]])
	await go_in()
	var island: Node = main.furniture.sets.island
	var place: String = main.travel.ring()[0]
	var table := thing("map_table")
	var on_map := func() -> Vector2: return on_screen(main.home.things[int(table.uid)].global_transform * (island.Models.PLACES[place] + Vector3(0, 0.05, 0)))
	island._touch_map(table, on_map.call())
	await until(func() -> bool: return not island._told.is_empty(), "the map is read", 15.0)
	await wait(0.5)
	island._touch_map(table, on_map.call())
	await until(func() -> bool: return main.travel.seated, "on the front seat", 30.0)
	check(not main.rooms.on() and main.mode == main.Mode.PROW and main.person.get_parent() == main.home and main.crab.visible, "outside, between its eyes")
	await wait(3.0)
	main.travel.leave()
	await wait(1.0)


## "Go to" the beach the crab is at, on the page In mind, went down from inside a hut: the room stayed on the screen, and the
## beach could not be reached any more.
func case_in_mind_leads_out_of_a_room_and_down() -> void:
	await calm([], [["bench", 3, 5]])
	await go_in()
	main.hopes.open_page()
	await wait(0.5)
	main.hopes._go(sim.state.crab.place)
	await until(func() -> bool: return main.mode == main.Mode.SHORE, "down on the beach", 60.0)
	check(not main.rooms.on() and not Rooms.is_inside(sim) and main.shore != null and main.person.get_parent() == main.shore, "out of the hut, and on the sand")
	main.ashore.go_up()
	await until(func() -> bool: return main.mode == main.Mode.HOME and main.shore == null, "home again", 60.0)
	check(main.person.get_parent() == main.home, "in the garden")


## "Show me" from in there left Nipper pointing at something in a garden nobody could see.
func case_in_mind_shows_things_in_the_garden() -> void:
	Story.switch(false)  # With it no quest asks for more ground.
	await calm([], [["potters_wheel", 3, 5]])
	Kin.arrive(sim, main.clock.now())
	await wait(1.0)
	var was := Tasks.all(sim, main.words)
	var thought := Guide.ideas(sim, main.clock.now()).map(main.nipper._key)
	await go_in()
	check(Tasks.all(sim, main.words) == was and was.any(func(t: Dictionary) -> bool: return t.id == "terrace"), "the page is the same in here")
	check(Guide.ideas(sim, main.clock.now()).map(main.nipper._key) == thought and Rooms.is_inside(sim), "and so is what there is to do")
	main.hopes.open_page()
	await wait(0.5)
	main.hopes._show({"steps": [{"text": "", "done": false, "idea": "kin_meet"}]})
	await until(func() -> bool: return not main.rooms.on() and main.mode == main.Mode.HOME and main.nipper.idea.get("id", "") == "kin_meet", "outside, where it is", 20.0)


## Rain watered the plants in the room, and those in the garden stayed dry for as long as the player was indoors.
func case_rain_stays_outside() -> void:
	await calm([["pot", 21, 1]])
	var plant := sim._add_plant("taro", Vector2i(5, 5), "long_sand", main.clock.now())
	main.home.refresh()
	await go_in()
	var potted := sim._add_plant("taro", Vector2i(21, 1), "long_sand", main.clock.now())
	main.home.refresh()
	for i in 3:
		main.weather._water_in = 0.0
		main.weather._water_plants(0.1)
	check(not potted.cared_this_stage, "it doesn't rain in the room")
	check(plant.cared_this_stage, "and does in the garden")
	await go_out()


## Drops of water and puffs of earth hung still in the garden after coming out, if they were in the air on going in.
func case_nothing_is_left_hanging_in_the_air() -> void:
	await calm()
	main.drip(main.person.global_position)
	main.hands.puff(main.person.global_position, 1.0)
	await process_frame
	await process_frame
	main.rooms._put_up(int(thing("hut").uid), 1)
	main.set_mode(main.Mode.HOME)
	await wait(3.0)
	await go_out()
	check(not main._drops[0].visible, "no water hangs in the garden")
	check(not main.hands._dust[0].visible, "and no earth")


## Indoors, the count of plants grown in the garden went down to what stood in the room.
func case_days_of_the_garden_are_not_counted_in_a_room() -> void:
	await calm()
	for i in 3:
		var p := sim._add_plant("taro", Vector2i(3 + i, 5), "long_sand", main.clock.now() - 9e6)
		p.merge({"stage": 3, "stage_ready_utc": null, "gift_ready_utc": main.clock.now() + 9e6}, true)
	main.home.refresh()
	await go_in()
	check(Deeds._number(sim, "garden") == 3, "three plants are grown out there: %d" % Deeds._number(sim, "garden"))
	await go_out()


## With one part of a room damaged in the save, the whole room and everything in it was gone.
func case_a_room_whose_floor_was_lost_gives_its_things_back() -> void:
	var s := a_home([["armchair", 21, 1]])
	s.rooms["1"].terraces = "what"
	s.rooms["1"].plants = [{"id": "taro", "uid": 88, "tile": [21, 2]}]
	await open_home(s)
	check(Rooms.all(sim).has("1") and Rooms.all(sim)["1"].items.size() == 1, "the armchair is still there")
	check(int(sim.state.bag.seeds.get("taro", 0)) >= 1, "and the seed of what can't grow there is in the satchel")
	await go_in()
	check(sim.state.home.terraces == ["room_hut"], "it is the room of a hut")
	await go_out()


## Two things with one number in a damaged save: touching or moving one did it to the other, and some stood inside each other.
func case_things_with_the_same_number_in_a_room() -> void:
	var s := a_home([["armchair", 21, 1], ["stove", 22, 1]], [["bench", 4, 4]])
	s.rooms["1"].items[1].uid = s.rooms["1"].items[0].uid
	s.rooms["1"].items[0].uid = s.home.items[1].uid
	s.rooms["1"].items[1].uid = s.home.items[1].uid
	s.rooms["1"].items.append({"id": "bookcase", "uid": 77, "tile": [21, 1], "turn": 0})
	s.rooms["1"].items.append({"id": "mirror", "uid": 78, "tile": [2, 2], "turn": 0})
	await open_home(s)
	await go_in()
	check(sim.state.home.items.size() == 2 and sim.stored_count("bookcase") == 1 and sim.stored_count("mirror") == 1, "what can't stand there is in the satchel")
	for line in odd():
		check(false, line)
	await go_out()


## A present let go in a room was eaten by a small crab that was outside.
func case_a_small_crab_outside_is_not_fed_from_a_room() -> void:
	await calm()
	sim.state.bag.gifts = {"taro": 40}
	sim.crabs.data.mine = [{"uid": 1, "kind": "bell", "glaze": 0, "name": "", "met_utc": 1.0, "met_at": "long_sand", "age": "little", "shell": "", "shared": 0,
		"last_day": "", "extra_day": "", "out": true, "ready_utc": null, "for_uid": -1}]
	sim.crabs.data.next_uid = 2
	await wait(2.0)
	await go_in()
	var at: Vector2 = on_screen(main.crabs.at_home.pals[0].middle())
	main.hands.finger = at
	main.hands.take_out("gift", "taro")
	await process_frame
	await process_frame
	main.hands.let_go()
	check(int(sim.state.bag.gifts.get("taro", 0)) == 40, "the present is still in the satchel")
	await go_out()


## The phone put away on the way through the door, and hours later the player was put into the room after the welcome.
func case_nobody_goes_in_after_hours_away() -> void:
	await calm([["armchair", 21, 1]])
	main.rooms.enter(thing("hut"))
	await process_frame
	check(main.mode == main.Mode.MOVING, "the page turns")
	await put_away(9.0)
	await wait(4.0)
	check(not main.rooms.on() and main.mode == main.Mode.HOME and main.home.visible and main.view.shot != "room_hut", "they are in the garden")
	await go_in()
	check(main.view.shot == "room_hut", "and can go in")
	await go_out()


## Another home opened on the way through the door, and it opened in one of its rooms, or a new home skipped its beginning.
func case_the_next_home_does_not_open_in_a_room() -> void:
	await calm([["armchair", 21, 1]])
	var other := a_home([["stove", 22, 1]])
	other.save_id = "another"
	main.rooms.enter(thing("hut"))
	await process_frame
	main.save_file.write(other)
	main.swap_home(0.0)
	sim = main.sim
	await wait(4.0)
	check(sim.state.save_id == "another" and not main.rooms.on() and main.mode == main.Mode.HOME, "the other home opens in its garden")
	await go_in()
	main.rooms.leave()
	await process_frame
	main.swap_home(0.0, true)
	await wait(4.0)
	check(main.mode == main.Mode.WAKING, "a new home begins with somebody asleep: %d" % main.mode)


## Two benches just alike in the satchel. Setting one down where something had to make way, and then the other, put both on one spot as one thing.
func case_two_things_alike_in_the_satchel_stay_two() -> void:
	await calm()
	sim.state.home.items.clear()
	sim.state.home.terraces = ["terrace_1", "terrace_2", "terrace_3"]  # As many pots would open them on the way.
	for x in range(-2, 7):  # Pots with an empty tile between them, so that there is room only if one makes way.
		for y in range(-10, 7):
			if (x + y) % 2 == 0 and sim.can_place("pot", Vector2i(x, y), 0):
				sim.state.bag.stored_items.append({"id": "pot", "from_place": "long_sand", "skin": null})
				sim.place_stored("pot", Vector2i(x, y), 0, 0.0)
	main.home.refresh()
	sim.state.bag.stored_items.clear()
	var pots: int = sim.state.home.items.size()
	for i in 2:
		sim.state.bag.stored_items.append({"id": "bench", "from_place": "long_sand", "skin": null, "memory": "given", "by": "nell"})
	for i in 2:
		main.hands.finger = Vector2(195 - 60 * i, 480 - 60 * i)
		main.hands.take_out("stored", "bench")
		if i == 0:
			check(not main.space._aside.is_empty(), "there is only room if something makes way")
		await wait(0.3)
		main.hands.let_go()
		await wait(3.0)
		check(sim.state.home.items.filter(func(t: Dictionary) -> bool: return t.id == "bench").size() == i + 1 and sim.stored_count("bench") == 1 - i, "one more stands in the garden")
	check(sim.state.home.items.size() + sim.stored_count("pot") == pots + 2, "and no pot is lost")


## Everything anybody owns, wherever it is, as {what: how many}.
static func owned(state: Dictionary) -> Dictionary:
	var out := {}
	var add := func(what: String, n := 1) -> void: out[what] = int(out.get(what, 0)) + n
	var homes: Array = [state.home] + state.rooms.values()
	for h: Dictionary in homes:
		for p: Dictionary in h.plants:
			add.call("plant " + p.id)
	for p: Dictionary in state.bag.potted:
		add.call("plant " + p.id)
	var things: Array = state.bag.stored_items.duplicate()
	for h: Dictionary in homes:
		things += h.items
	for i: Dictionary in things:
		add.call(Hanging.of(i.id))
		for id: String in i.get("shows", []):
			add.call("keepsake " + id)
		if i.get("holds") != null:
			add.call(i.holds.kind + " " + i.holds.id)
		for each: Variant in Holds.on(i):
			if each != null:
				add.call(each.kind + " " + each.id)
		if i.get("look") is Dictionary and i.look.has("flower"):
			add.call("gift " + i.look.flower)
	for id: String in state.bag.keepsakes:
		add.call("keepsake " + id)
	for id: String in state.bag.gifts:
		add.call("gift " + id, int(state.bag.gifts[id]))
	for id: String in state.kitchen.dishes:
		add.call("dish " + id, int(state.kitchen.dishes[id]))
	for id: String in state.bag.seeds:
		add.call("seed " + id, int(state.bag.seeds[id]))
	for id: String in state.bag.materials:
		add.call(id, int(state.bag.materials[id]))
	for g: Dictionary in state.wardrobe.items:
		add.call("garment %s %s" % [g.id, g.uid])
	return out.merged({}).keys().filter(func(k: String) -> bool: return out[k] != 0).reduce(func(o: Dictionary, k: String) -> Dictionary:
		o[k] = out[k]
		return o, {})


static func gone(was: Dictionary, now: Dictionary) -> Array:
	var out := []
	for k: String in was.merged(now):
		if int(was.get(k, 0)) != int(now.get(k, 0)):
			out.append("%s: %d, now %d" % [k, was.get(k, 0), now.get(k, 0)])
	return out


## Nothing that is owned is lost or doubled by going in and out, moving things and houses about, saving and loading. By the


## rules alone, so that it can be done thousands of times.
func case_nothing_is_lost_in_thousands_of_goes() -> void:
	for round in 6:
		var s := Homes.full(sim.content, 11 + round)
		var rules := Sim.new(sim.content, 5 + round)
		var now: float = GameClock.time()
		rules.resume(s, now)
		for i in 5:
			rules.state.bag.stored_items.append({"id": ["hut", "cottage"][i % 2], "from_place": "long_sand", "skin": null})
		var r := rules.rng
		var was := owned(rules.state)
		var did := []
		for step in 700:
			var bag: Array = rules.state.bag.stored_items
			var here: Dictionary = rules.state.home
			var things: Array = here.items.filter(func(t: Dictionary) -> bool: return t.id not in [Bond.SHELL, Friends.PARCEL] and not Sites.is_site(t.id) and not Groundwork.is_drawn(t))  # No hand lifts what is drawn.
			var one: Dictionary = things[r.randi() % things.size()] if not things.is_empty() else {}
			var rect: Rect2i = Content.rect_of(here.terraces[r.randi() % here.terraces.size()])
			var tile := Vector2i(r.randi_range(rect.position.x, rect.end.x - 1), r.randi_range(rect.position.y, rect.end.y - 1))
			var act := r.randi() % 12
			did.append([act, one.get("id"), tile])
			match act:
				0, 1:
					if Rooms.is_inside(rules):
						Rooms.leave(rules)
					else:
						var houses: Array = here.items.filter(func(t: Dictionary) -> bool: return Rooms.LEVELS.has(t.id))
						if not houses.is_empty():
							var held := owned(rules.state)
							var n := Rooms.number_of(rules, houses[r.randi() % houses.size()])
							var more := gone(held, owned(rules.state))
							check(more.size() <= 1, "a new room has only a bed-roll in it: %s" % [more])
							was = owned(rules.state) if more.size() == 1 and more[0].begins_with("bed_roll") else was
							if n > 0:
								Rooms.enter(rules, n)
				2, 3:
					if not bag.is_empty():
						rules.place_stored(bag[r.randi() % bag.size()].id, tile, r.randi() % 4, now)
				4:
					if not one.is_empty():
						rules.move_thing(one, tile, r.randi() % 4)
				5:
					if not one.is_empty():
						rules.put_away(one)
				6:
					var id: String = bag[r.randi() % bag.size()].id if not bag.is_empty() else "bed"
					if rules.stored_count(id) > 0 and MakeSpace.would_fit(rules, id, tile, 0):
						MakeSpace.clear(rules, id, tile, 0, now)
						rules.place_stored(id, tile, 0, now)
				7:
					if not here.plants.is_empty() and r.randi() % 3 == 0:
						MakeSpace.lift_out(rules, here.plants[r.randi() % here.plants.size()], now)
				8:
					if not rules.state.bag.potted.is_empty():
						MakeSpace.set_down(rules, rules.state.bag.potted[r.randi() % rules.state.bag.potted.size()].id, tile, now)
				9:
					if not one.is_empty() and not rules.state.bag.keepsakes.is_empty():
						Shelf.put(rules, one, rules.state.bag.keepsakes[0])
						Holds.put(rules, one, "gift", "pigface", now)
				10:  # Saved, put away and opened again some days later, or a moment.
					var kept := SaveFile.decode(SaveFile.encode(Rooms.whole(rules)))
					Mend.home(kept, rules.content, now)
					var lost := gone(owned(Rooms.whole(rules)), owned(kept))
					check(lost.is_empty(), "nothing goes in saving: %s" % [lost])
					rules = Sim.new(sim.content, 5 + round * 1000 + step)
					rules.rng = r
					rules.resume(kept, now)
				11:
					if r.randi() % 2:
						Rooms.sweep(rules)
			var now_owned := owned(rules.state if not Rooms.is_inside(rules) else Rooms.whole(rules))
			var odd_ones := gone(was, now_owned)
			if not odd_ones.is_empty():
				check(false, "after %s: %s" % [did.slice(-4), odd_ones])
				return
			var uids := {}
			for t: Dictionary in Rooms.items(rules) + Rooms.plants(rules):
				if uids.has(int(t.uid)):
					check(false, "two things have number %d after %s: %s" % [t.uid, did.slice(-4), (Rooms.items(rules) + Rooms.plants(rules)).filter(func(o: Dictionary) -> bool: return int(o.uid) == int(t.uid))])
					return
				uids[int(t.uid)] = true


## Two things just alike on one spot in a damaged save: the home opened with errors, and one of them could not be used.
func case_a_thing_twice_in_the_garden() -> void:
	var s := a_home([], [["bench", 4, 4], ["bench", 4, 4]])
	s.home.items[2].uid = s.home.items[1].uid
	await open_home(s)
	check(sim.state.home.items.size() == 2 and sim.state.home.items[1].has("tile") and sim.stored_count("bench") == 1, "one stands there and one is in the satchel: %s" % [sim.state.home.items])


## The same in a room.
func case_a_thing_twice_in_a_room() -> void:
	var s := a_home([["armchair", 21, 1]])
	s.rooms["1"].items.append(s.rooms["1"].items[0].duplicate(true))
	s.rooms["1"].plants = [{"id": "taro", "uid": 88, "tile": [23, 3]}, {"id": "taro", "uid": 88, "tile": [23, 3]}]
	await open_home(s)
	var room: Dictionary = Rooms.all(sim)["1"]
	check(room.items.size() == 1 and room.items[0].has("tile") and sim.stored_count("armchair") == 1, "one stands there and one is in the satchel: %s" % [room.items])
	await go_in()
	await go_out()


## Whatever is wrong with a room in a save, the home opens, and no thing that can still be read is gone.
func case_damaged_rooms_lose_nothing() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 7
	var bad: Array = [null, "what", -1, 1e9, 0.5, [], {}, [1], ["a", "b"], [21, 1], true]
	var whole := a_home([["armchair", 21, 1], ["stove", 22, 1], ["bed", 20, 2], ["potters_wheel", 23, 0]], [["bench", 4, 4], ["cottage", 3, 5]])
	var seeds: int = owned(whole).get("seed taro", 0)
	for round in 1500:
		var s := whole.duplicate(true)
		var things: Array = s.rooms["1"].items
		s.rooms["1"].plants = [{"id": "taro", "uid": 90, "tile": [22, 3], "stage": 1}]
		for i in r.randi_range(1, 4):
			var value: Variant = bad[r.randi() % bad.size()]
			match r.randi() % 6:
				0, 1:
					things[r.randi() % things.size()][["uid", "tile", "turn", "skin", "memory", "placed_utc", "on"][r.randi() % 7]] = value
				2:
					s.rooms["1"].plants[0][["uid", "tile", "stage", "stage_ready_utc", "gift_ready_utc", "cared_this_stage"][r.randi() % 6]] = value
				3:
					s.rooms["1"][["terraces", "style", "next_uid"][r.randi() % 3]] = value
				4:
					s.home.items[r.randi() % 3].room = value
				5:
					things[r.randi() % things.size()].merge({"uid": s.home.items[1].uid, "tile": things[0].get("tile")}, true)
		var before := func() -> String: return JSON.stringify([s.rooms, s.home.items])  # Written out only for a message.
		var kept := SaveFile.decode(SaveFile.encode(s))
		Mend.home(kept, sim.content, GameClock.time())
		var rules := Sim.new(sim.content, round)
		rules.resume(kept, GameClock.time())
		var now := owned(rules.state)
		for id: String in ["armchair", "stove", "bed", "potters_wheel", "bench", "hut", "cottage"]:
			if int(now.get(id, 0)) != 1:
				check(false, "there are %d of %s after %s" % [now.get(id, 0), id, before.call()])
				return
		if int(now.get("plant taro", 0)) + int(now.get("seed taro", 0)) != 1 + seeds:
			check(false, "the taro is gone after %s" % before.call())
			return
		Deeds._dates(rules, "made")
		for house: Dictionary in rules.state.home.items.filter(func(t: Dictionary) -> bool: return Rooms.LEVELS.has(t.id)):
			var n := Rooms.number_of(rules, house)
			if n > 0:
				Rooms.enter(rules, n)
				check(Rooms.is_inside(rules), "it can be gone into")
				rules.tick(GameClock.time() + 1.0)
				Rooms.leave(rules)


## After birds had bathed in a room, or an oven had smoked in one, no bird and no smoke was ever seen again.
func case_birds_bees_and_smoke_come_again_outside() -> void:
	await calm([["bird_bath", 20, 1], ["bread_oven", 21, 0]], [["bird_bath", 4, 4], ["bread_oven", 3, 0]])
	var life: Node = main.furniture.sets.garden.life
	var kitchen: Node = main.furniture.sets.kitchen
	for where: String in ["in the room", "outside", "in the room again"]:
		if where == "outside":
			await go_out()
		else:
			await go_in()
		var oven := thing("bread_oven")
		oven.on = true
		main.home.refresh()
		life.bathe(thing("bird_bath"), 20.0)
		await wait(4.0)
		check(life.are_at(thing("bird_bath")) == 3 and life.birds.all(func(b: Dictionary) -> bool: return b.node.get_parent() == main.home), "birds bathe %s" % where)
		check(kitchen._smoke.size() == 3 and kitchen._smoke.all(func(p: Node3D) -> bool: return p.get_parent() == main.home and p.visible), "the oven smokes %s" % where)
	await go_out()


## The same for bees, whose hive had flowers beside it in the room.
func case_bees_come_again_outside() -> void:
	await calm([["beehive", 21, 1], ["pot", 20, 2], ["pot", 22, 2]], [["beehive", 4, 4]])
	for at: Array in [[20, 2], [22, 2]]:
		var pot := _thing(sim.state, ["pigface", at[0], at[1]], main.clock.now())
		pot.merge({"stage": 3, "stage_ready_utc": null, "watered": false, "gift_ready_utc": null}, true)
		sim.state.rooms["1"].plants.append(pot)
	await go_in()
	var life: Node = main.furniture.sets.garden.life
	await until(func() -> bool: return life.bees.size() == 1, "bees fly in the room")
	await go_out()
	await wait(2.0)
	check(life.bees.is_empty(), "and none are left over outside")


## A music stand in a room was silent, and all of its notes were heard at once at the door.
func case_music_is_heard_in_a_room() -> void:
	await calm([["music_stand", 21, 1]])
	await go_in()
	main.crabs.tune([0, 4, 7], 0.2)
	await wait(1.5)
	check(main.crabs._notes.is_empty(), "every note has been played: %d left" % main.crabs._notes.size())
	await go_out()


## The phone was kept from locking for as long as somebody had left it in a room.
func case_the_phone_may_lock_in_a_room() -> void:
	await calm([["armchair", 21, 1]])
	await go_in()
	check(main.quiet.keeps_awake(), "it stays awake while somebody plays")
	await wait(100.0)
	check(main.rooms.on() and not main.quiet.keeps_awake(), "and may lock once nobody has touched it for a while")
	main.travel.touched()
	await wait(0.2)
	check(main.quiet.keeps_awake(), "a touch keeps it awake again")
	await go_out()


## The odd sock hung on a line in a room was never seen again, or hung on another line in the garden.
func case_the_sock_hangs_on_a_line_in_a_room() -> void:
	await calm([["washing_line", 20, 1]], [["washing_line", 3, 4]])
	await go_in()
	Tales.of(sim).sock = "held"
	main.stories.hang(thing("washing_line"))
	await until(func() -> bool: return Tales.of(sim).sock == "hung", "it is hung up")
	await wait(0.5)
	check(is_instance_valid(main.stories._sock) and main.stories._sock.get_parent() == main.home and main.stories._sock.visible, "it hangs there")
	await go_out()
	check(not is_instance_valid(main.stories._sock), "and not on the line in the garden")
	sim.state.visit.number += 1
	check(not Guide.ideas(sim, main.clock.now()).any(func(i: Dictionary) -> bool: return i.id == "pair"), "Nipper doesn't point at the wrong line")
	await go_in()
	var sock := func() -> Vector2: return on_screen(main.stories._sock.global_transform * Vector3(1.14, 1.42, 0))
	await bring(sock)
	await tap_at(sock.call())
	await until(func() -> bool: return Tales.of(sim).sock == "pair" and main.hud.is_open(), "the second one is found")
	main.hud.close()
	await go_out()


## The same in the game itself, with fingers all over a room: things carried about, houses put away around the player, the
## phone put away and the game closed in the middle of anything.
func case_nothing_is_lost_by_playing_in_rooms() -> void:
	for house: String in ["hut", "cottage"]:
		var r := RandomNumberGenerator.new()
		r.seed = 3
		var x := 0 if house == "hut" else 8
		await calm([["armchair", 21 + x, 1], ["pot", 22 + x, 2], ["shelf", 20 + x, 0]], [["bench", 4, 4], ["pot", 5, 5]], house, ["bench", "bench", "bed", "mirror", "pot", "stove"])
		var was := owned(sim.state)
		for step in 90:
			var act := r.randi() % 9
			if act < 5 and main.mode == main.Mode.HOME:
				if act < 2:  # Something out of the satchel, let go anywhere.
					if not sim.state.bag.stored_items.is_empty():
						main.hands.finger = Vector2(r.randf_range(30, 360), r.randf_range(150, 700))
						main.hands.take_out("stored", sim.state.bag.stored_items[r.randi() % sim.state.bag.stored_items.size()].id)
				elif act < 4:  # Something that stands there.
					var things: Array = sim.state.home.items
					if not things.is_empty():
						var one: Dictionary = things[r.randi() % things.size()]
						await drag(on_screen(main.home.things[int(one.uid)].global_position), Vector2(r.randf_range(30, 360), r.randf_range(150, 700)))
				else:
					await tap_at(Vector2(r.randf_range(30, 360), r.randf_range(150, 700)))
				await wait(r.randf_range(0.0, 0.3))
				if not main.hands.carrying.is_empty() and r.randi() % 4:
					main.hands.let_go()
			elif act == 5:
				if main.rooms.on():
					main.rooms.leave()
				else:
					var houses: Array = sim.state.home.items.filter(func(t: Dictionary) -> bool: return Rooms.LEVELS.has(t.id))
					if not houses.is_empty() and main.mode == main.Mode.HOME:
						main.rooms.enter(houses[0])
				await wait(r.randf_range(0.0, 2.0))
			elif act == 6:
				await put_away([0.0, 0.1, 9.0, 72.0][r.randi() % 4])
			elif act == 7 and r.randi() % 3 == 0:
				await close_and_open([0.0, 30.0][r.randi() % 2])
			elif not sim.state.home.items.is_empty() and main.mode == main.Mode.HOME:
				sim.put_away(sim.state.home.items[r.randi() % sim.state.home.items.size()])
				main.home.refresh()
			main.hud.close()
			var here := gone(was, owned(Rooms.whole(sim))).filter(func(line: String) -> bool: return line.get_slice(":", 0) in ["armchair", "pot", "shelf", "bench", "bed", "mirror", "stove", "hut", "cottage"])
			if not here.is_empty():
				check(false, "in step %d, %d: %s" % [step, act, here])
				return
		main.hands.cancel()
		await until(func() -> bool: return main.mode == main.Mode.HOME, "the game goes on")
		main.rooms.out_now()
		for line in odd():
			check(false, line)


## "Just lie here", chosen in a room, began to watch the stars, which doesn't work in there: nothing could be touched any
## more, and nothing led out.
func case_lying_down_in_a_room_ends_with_a_touch() -> void:
	for what: Array in [["hammock", 30, 1, "cottage"], ["bed", 20, 2, "hut"]]:
		await calm([what.slice(0, 3)], [], what[3])
		await go_in()
		main.uses.touch(thing(what[0]), Vector2(195, 400))
		await until(func() -> bool: return main.hud.is_open(), "it is asked when to get up from the %s" % what[0], 12.0)
		main.lie_back()
		await wait(4.0)
		check(main.mode == main.Mode.HOME and main.walker.is_seated() and not main.hud.is_open(), "they stay lying in the %s" % what[0])
		await tap_at(floor_spot())
		await until(func() -> bool: return not main.walker.is_seated(), "a touch on the floor gets them up from the %s" % what[0], 6.0)
		main.pastimes.leave()
		await go_out()


## A point on the screen where a touch meets nothing but floor.
func floor_spot() -> Vector2:
	var room: Room = main.rooms.room
	for x in range(18, 36):
		for y in 8:
			var tile := Vector2i(x, y)
			if main.open_at_home(tile):
				var p := on_screen(room.to_global(room.tile_middle(tile)))
				if in_view(p) and main.hands.thing_at(p).is_empty() and room.tile_under(main.view.project_ray_origin(p), main.view.project_ray_normal(p)) == tile:
					return p
	check(false, "there is some floor to touch")
	return Vector2.ZERO


## Whoever went in while the easel was painting found the picture half done ever after.
func case_a_picture_begun_at_the_door_is_finished() -> void:
	await calm([], [["easel", 5, 5]])
	var craft: Node = main.furniture.sets.craft
	var easel := thing("easel")
	craft._at_easel(int(easel.uid))
	await wait(0.4)
	check(craft._easel_t > 0.0, "it is being painted")
	main.rooms._put_up(int(thing("hut").uid), 1)
	main.set_mode(main.Mode.HOME)
	await wait(1.0)
	await go_out()
	var shown: Mesh = main.home.things[int(easel.uid)].get_node("picture").mesh
	var whole: Mesh = craft.Models.begun(sim, easel.look.painting, 1.0)
	check(shown.get_aabb().is_equal_approx(whole.get_aabb()) and shown.surface_get_array_index_len(0) == whole.surface_get_array_index_len(0), "and is whole when they come out")


## A ball kicked just before going in hung in the air ever after.
func case_a_ball_kicked_at_the_door_comes_to_rest() -> void:
	await calm([], [["beach_ball", 5, 4]])
	var play: Node = main.furniture.sets.play
	var ball := thing("beach_ball")
	play._kick(ball)
	await wait(0.2)
	check(not play._ball.is_empty(), "it is on its way")
	main.rooms._put_up(int(thing("hut").uid), 1)
	main.set_mode(main.Mode.HOME)
	await wait(1.0)
	await go_out()
	check(main.home.things[int(ball.uid)].position.distance_to(main.home.rest_of(ball).origin) < 0.01, "it lies where the home has it")
	check(not main.home._batch.held.has(int(ball.uid)), "and nobody holds it")


## The hint sent the player to the giant crab's face from inside a room, where it can't be reached.
func case_nobody_in_a_room_is_sent_to_the_crabs_face() -> void:
	await calm()
	check("face" in main.uses.not_there("gift", "pigface", Vector2(200, 400)), "outside, the crab would have it")
	await go_in()
	for how: String in ["gift", "dish", "keepsake"]:
		var told: String = main.uses.not_there(how, "pigface", Vector2(200, 400))
		check(told.length() > 10 and "face" not in told and "{" not in told and "try ." not in told, "in here it isn't sent there: %s" % told)
	await go_out()
