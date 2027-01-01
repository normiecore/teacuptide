extends "res://tests/monkey.gd"
## What pressing at random has found, each cut down to a few touches, and a short run of it.


## The early home with Nipper already met, so that nobody talks over the case.
func early() -> Dictionary:
	var state := Homes.early()
	state.steps_seen.append("nipper")
	return state


func plant_in_view() -> Dictionary:
	for plant: Dictionary in sim.state.home.plants:
		var at := on_plant(plant)
		if in_view(at) and int(main.hands.thing_at(at).get("uid", -1)) == int(plant.uid):
			return plant
	check(false, "a plant can be seen")
	return {}


func on_plant(plant: Dictionary) -> Vector2:
	return on_screen(main.home.things[int(plant.uid)].global_position + Vector3(0, 0.2, 0))


## Its picture was made anew when the gift came off, and the hand was left holding the one thrown away. Letting go then
## stopped halfway: the plant stayed out of its place and the garden was no longer drawn right.
func case_a_plant_lifted_while_it_is_being_picked() -> void:
	var state := early()
	for plant: Dictionary in state.home.plants:
		plant.stage = 3
		plant.stage_ready_utc = null
		plant.gift_ready_utc = GameClock.time() - 60.0
	await open_home(state)
	var plant := plant_in_view()
	await hold_at(on_plant(plant))
	await touch_button("pick")
	await until(func() -> bool: return main.person.action == "pick", "it is being picked")
	var at := on_plant(plant)
	touch(at, true)
	await until(func() -> bool: return main.hands.busy(), "it can be lifted meanwhile", 3.0)
	await wait(1.0)
	check(is_instance_valid(main.hands.carrying.get("node")), "what is in the hand is still there")
	await carry(at, at + Vector2(60, 40))
	touch(at + Vector2(60, 40), false)
	await wait(1.0)
	check(not main.home._batch.held.has(int(plant.uid)), "it stands in the garden again")


## The seedling was on its way to being watered when something else came up into the hand. Nobody went back to it, and
## touching it did nothing any more, so the first morning never ended.
func case_the_first_morning_goes_on_after_something_is_lifted() -> void:
	Story.switch(false)  # The old beginning. With the story: story_hour_test.gd and story_test.gd.
	await open_home()
	await tap_at(Vector2(195, 400))
	await wait(0.6)
	var plant: Dictionary = sim.state.home.plants[0]
	await tap_at(on_plant(plant))
	check(main.walker.is_walking(), "on the way to the seedling")
	for item: Dictionary in sim.state.home.items:
		var at := on_screen(main.home.things[int(item.uid)].global_position + Vector3(0, 0.15, 0))
		if in_view(at) and not main.hands.thing_at(at).is_empty():
			touch(at, true)
			await wait(0.5)
			touch(at, false)
			break
	await wait(2.0)
	await tap_at(on_plant(plant))
	await until(func() -> bool: return main.mode == main.Mode.NAMING, "the seedling is watered and the crab wakes")


func on_thing(uid: int) -> Vector2:
	return on_screen(main.home.things[uid].global_position + Vector3(0, 0.25, 0))


## Taps a thing where nothing else is in the way of it.
func tap_thing(uid: int) -> void:
	await wait(0.8)
	var middle := on_thing(uid)
	for by: Vector2 in [Vector2.ZERO, Vector2(0, 20), Vector2(0, -20), Vector2(20, 0), Vector2(-20, 0), Vector2(30, 20), Vector2(-30, 20), Vector2(0, 40)]:
		if in_view(middle + by) and int(main.hands.thing_at(middle + by).get("uid", -1)) == uid and main.crabs._pal_at(middle + by) == null:
			await tap_at(middle + by)
			return
	check(false, "the %s can be touched" % sim.by_uid(uid).id)


## The early home with one more thing in it, where there is room for it in plain view.
func home_with(id: String) -> int:
	var state := early()
	var uid := int(state.home.next_uid)
	state.home.next_uid = uid + 1
	state.home.items = state.home.items.filter(func(i: Dictionary) -> bool: return i.id != id)
	state.bag.materials.fibre = 9
	var spare := Sim.new(sim.content, 7)
	spare.state = state
	for tile: Vector2i in [Vector2i(2, 1), Vector2i(3, 1), Vector2i(1, 1), Vector2i(4, 1), Vector2i(3, 0)]:
		if spare.can_place(id, tile, 0, -1):
			state.home.items.append({"uid": uid, "id": id, "tile": [tile.x, tile.y], "turn": 0, "from_place": "river_mouth", "placed_utc": GameClock.time() - 9e4, "skin": null})
			break
	await open_home(state)
	check(main.home.things.has(uid), "there is a %s" % id)
	return uid


## Someone on the way to the sewing basket laid its cloth out under the page that had been opened meanwhile, or on top of
## Settings, where neither could be used properly.
func case_a_page_opened_on_the_way_to_the_basket_stays_alone() -> void:
	var uid := await home_with("sewing_basket")
	for page: String in ["settings", "book", "postcard"]:
		main.walker.enter(main.free_tile_near(Vector2i(4, 5)), main.home.tile_middle, main.open_at_home)
		sim.mark_seen("made")
		await tap_thing(uid)
		if page == "settings":
			await tap_at(main.hud.cog.get_global_rect().get_center())
		else:
			main.satchel.open()  # As a touch on the satchel does at once, but without its cloth taking a moment to roll out.
			await until(func() -> bool: return main.hud.cloth.out > 0.7, "the cloth is out")
			var pages: Array = main.hud.cloth.pages
			await tap_at(main.hud.cloth.middle_of_page(pages.find_custom(func(p: Dictionary) -> bool: return p.id == page)))
		check(main.hud.is_open(), "%s opens" % page)
		await wait(4.0)
		check(main.hud.is_open() and not main.hud.cloth.open, "nothing opens under %s (%s)" % [page, main.satchel.mode])
		main.postcards.close()
		main.crabs.close_book()
		main.hud.close()
		await wait(0.8)


## Someone on the way to the hammock was asked when to get up in the middle of the crab book, or of a postcard. The words
## lay across the page, and most of it could no longer be touched.
func case_nobody_is_asked_anything_across_a_page() -> void:
	var uid := await home_with("hammock")
	for page: String in ["book", "postcard"]:
		main.walker.enter(main.free_tile_near(Vector2i(5, 5)), main.home.tile_middle, main.open_at_home)
		await tap_thing(uid)
		check(main.walker.is_walking(), "on the way to the hammock")
		if page == "book":
			main.crabs.open_book()
		else:
			main.postcards.open()
		await wait(5.0)
		check(main.hud._sheet == null, "the %s is left alone: %s" % [page, on_panel() if main.hud._sheet else ""])
		if page == "book":
			main.crabs.close_book()
			await until(func() -> bool: return button("Now") != null, "the question comes once the page is closed", 6.0)
		main.postcards.close()
		main.hud.close()
		main.walker.stop()
		await wait(0.8)


## Whoever was in the middle of a jump up to the next terrace when a thing was lifted stayed hanging in the air, for as
## long as nobody sent them anywhere else.
func case_nobody_is_left_in_the_air_when_something_is_lifted() -> void:
	var state := early()
	state.home.terraces = ["terrace_1", "terrace_2"]
	await open_home(state)
	var up := main.free_tile_near(Vector2i(4, -2)) as Vector2i
	var there := func() -> Vector2: return on_screen(main.home.global_transform * main.home.tile_middle(up))
	await bring(there)
	var at: Vector2 = there.call()
	main.walker.enter(main.free_tile_near(Vector2i(up.x, 0)), main.home.tile_middle, main.open_at_home)
	await tap_at(at)
	var plant := plant_in_view()
	var held := on_plant(plant)
	var low: float = main.person.position.y
	await until(func() -> bool:
		if not main.hands.busy() and main.hands._press < 0 and main.walker._path.size() > 0 and absf(main.home.tile_middle(main.walker._path[0]).y - low) > 0.5:
			touch(held, true)  # Held just long enough that it comes loose in the middle of the jump.
		return main.person.position.y > low + 0.25, "they jump up")
	await until(func() -> bool: return main.hands.busy(), "something is lifted", 1.0)
	await wait(1.0)
	var off: float = main.person.position.distance_to(main.home.tile_middle(main.walker.tile))
	check(off < 0.05, "they stand on the ground again, not %.2f m off" % off)
	touch(held, false)


## Sent on their way in the middle of a step and stopped in the same moment, they stayed between two tiles.
func case_nobody_stops_between_two_tiles() -> void:
	await open_home(early())
	var here: Vector2i = main.walker.tile
	for again in 2:
		main.walker.go([main.free_tile_near(here + Vector2i(-2, 0) if again == 0 else here)] as Array[Vector2i], false)
		await until(func() -> bool: return main.walker._t > 0.4 or not main.walker.is_walking(), "they are on their way")
		var mid: float = main.person.position.distance_to(main.home.tile_middle(main.walker.tile))
		check(mid > 0.2, "between two tiles")
		if again == 0:
			main.walker.go([here] as Array[Vector2i], false)
			main.walker.stop()
		else:
			main.walker.go([main.walker.tile] as Array[Vector2i], false)
		await until(func() -> bool: return not main.walker.is_walking(), "they come to rest")
		var off: float = main.person.position.distance_to(main.home.tile_middle(main.walker.tile))
		check(off < 0.06, "on a tile, not %.2f m off" % off)
		here = main.walker.tile + Vector2i(2, 0)
