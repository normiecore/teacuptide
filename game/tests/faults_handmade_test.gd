extends "res://tests/faults.gd"
## Faults once found in what is made at the bench, in tables and shelves, in making space, and in what only knew the garden.


## Puts one of these where it was told, out of the satchel.
func put(id: String, tile: Vector2i, more := {}) -> Dictionary:
	sim.state.bag.stored_items.append({"id": id, "from_place": "long_sand", "skin": null}.merged(more))
	var item := sim.place_stored(id, tile, 0, main.clock.now())
	check(not item.is_empty(), "the %s has a place at %s" % [id, tile])
	main.home.refresh()
	return item


func go_into(house: Dictionary) -> void:
	main.rooms.enter(house)
	await until(func() -> bool: return main.rooms.on(), "the player is indoors")
	await wait(2.0)


func said(key: String) -> bool:
	return main.hud.toast_text() == main.content.said.workshop[key]


func small_crab(state: Dictionary) -> void:
	var made := Sim.new(sim.content, 7)
	made.resume(state, GameClock.time())
	made.crabs.data.mine.append({"uid": 1, "kind": made.crabs.kinds.keys()[0], "glaze": 0, "name": "", "met_utc": GameClock.time() - 500000.0, "met_at": "long_sand",
		"age": "grown", "shell": "", "shared": 90, "last_day": "", "extra_day": "", "out": true, "ready_utc": null, "for_uid": -1})
	made.crabs._stamp(made.crabs.data.mine[0])
	made.crabs.data.next_uid = 2
	made.crabs.data.nook_given = true


## Two levels of a house on the first terrace, and nobody in it.
func two_floors() -> Array:
	sim.state.bag.materials = {"driftwood": 200, "stone": 200, "fibre": 200}
	var tiles := [Vector2i(1, 2), Vector2i(2, 2), Vector2i(3, 2), Vector2i(4, 2), Vector2i(1, 3), Vector2i(2, 3), Vector2i(3, 3), Vector2i(4, 3)]
	for up: bool in [false, true]:
		for t: Vector2i in tiles:
			Groundwork.change(sim, "wall_timber+shingle", House.up(t) if up else t, main.clock.now())
	check(House.floors(sim).size() > 0, "there is a floor above")
	main.home.refresh()
	return tiles


# --- The bench --------------------------------------------------------------------------------------------------------


## The bell said that nobody lives here, with a small crab beside it, or with an animal still on its way to it.
func case_everybody_who_lives_here_hears_the_bell() -> void:
	await quiet_home([["copper_bell", 3, 3]])
	var bell: Object = main.furniture.sets.workshop
	bell._ring(thing("copper_bell"))
	check(said("nobody"), "with nobody here it says so: " + main.hud.toast_text())
	var state: Dictionary = sim.state.duplicate(true)
	small_crab(state)
	await open_home(state)
	check(main.crabs.at_home.pals.size() == 1, "a small crab is out")
	var p: SmallCrabs.Pal = main.crabs.at_home.pals[0]
	bell._ring(thing("copper_bell"))
	check(said("rung"), "a small crab hears it: " + main.hud.toast_text())
	await until(func() -> bool: return Vector2(p.tile - main.walker.tile).length() < 2.0 and p.path.is_empty(), "and comes over")
	await quiet_home([["copper_bell", 3, 3]])
	var c := Kin.arrive(sim, main.clock.now())
	Kin.meet(sim, c, main.clock.now())
	await until(func() -> bool: return not main.kin.out.ones.is_empty(), "an animal is out")
	sim.state.steps_seen.erase("rung")
	bell._ring(thing("copper_bell"))
	check(said("rung"), "it comes: " + main.hud.toast_text())
	main.hud.hush()
	sim.state.steps_seen.erase("rung")
	bell._ring(thing("copper_bell"))
	check(said("rung"), "and is still coming at the next ring: " + main.hud.toast_text())


## A glasshouse did nothing in a room. Every room has the same squares, so it must not work in the one next door.
func case_glass_works_in_a_room() -> void:
	await quiet_home([["hut", 0, 0]])
	var hut := thing("hut")
	await go_into(hut)
	var at := Vector2i(21, 1)
	put("glasshouse", at)
	var cell: Vector2i = sim.cells("glasshouse", at, 0)[0]
	check(Workshop.haste(sim, cell) == Workshop.UNDER_GLASS, "it takes half as long in there")
	var plant := sim._add_plant("ginger", cell, "long_sand", main.clock.now())
	check(is_equal_approx(plant.stage_ready_utc - main.clock.now(), sim._stage_seconds("ginger") * 0.5), "from the first day")
	var next_door := plant.duplicate(true)
	sim.state.rooms["9"] = {"items": [], "plants": [next_door], "terraces": ["room_hut"], "next_uid": 1, "style": 0}
	var out := Rooms.step_out(sim)
	check(Workshop.haste(sim, cell, plant) == Workshop.UNDER_GLASS, "and when it grows by itself")
	check(Workshop.haste(sim, cell, next_door) == 1.0, "but not in the room next door")
	Rooms.step_in(sim, out)
	sim.state.rooms.erase("9")
	main.home.refresh()


## A feeder took fruit in a room, where nobody ever came for it, and a shelter there promised wrens.
func case_what_is_for_the_garden_says_so_indoors() -> void:
	await quiet_home([["hut", 0, 0]])
	await go_into(thing("hut"))
	sim.state.bag.gifts = {"taro": 5}
	var feeder := put("feeder", Vector2i(21, 1), {"look": {"of": "clay", "food": ["taro", "taro"]}})
	var set_: Object = main.furniture.sets.workshop
	check(not main.uses.takes(feeder, "gift", "taro"), "a feeder takes no fruit in there")
	check(main.furniture.given(feeder, "gift", "taro") and said("feeder_indoors") and int(sim.state.bag.gifts.taro) == 5, "it says why: " + main.hud.toast_text())
	main.hud.hush()
	set_._at_feeder(feeder)
	check(said("feeder_indoors") and not main.hud.cloth.open, "and to a touch")
	set_._look_in(put("reed_nest", Vector2i(22, 1)))
	check(said("shelter_indoors"), "a shelter too: " + main.hud.toast_text())
	set_._ring(put("copper_bell", Vector2i(23, 1)))
	check(said("bell_indoors"), "and a bell: " + main.hud.toast_text())
	sim.put_away(feeder)
	await wait(0.1)
	main.rooms.leave()
	await until(func() -> bool: return not main.rooms.on(), "out again")
	main.clock.skipped += 48.0 * 3600.0
	await wait(2.0)
	var out := sim.place_stored("feeder", Vector2i(4, 4), 0, main.clock.now())
	main.home.refresh()
	await wait(2.0)
	check(Workshop.food(out) == 2, "what was in it is there for whoever comes in the garden: %s" % out.look)


## A feeder kept counting in the satchel, and was empty a second after it was set down.
func case_a_feeder_waits_in_the_satchel() -> void:
	await quiet_home([["feeder", 3, 3]])
	sim.state.bag.gifts = {"taro": 9}
	check(Workshop.fill(sim, thing("feeder"), "taro") == 6, "it is full")
	await wait(1.5)
	check(thing("feeder").look.eats_utc != null, "and somebody is on the way")
	sim.put_away(thing("feeder"))
	main.home.refresh()
	main.clock.skipped += 48.0 * 3600.0
	await wait(1.5)
	var feeder := sim.place_stored("feeder", Vector2i(3, 3), 0, main.clock.now())
	main.home.refresh()
	await wait(2.0)
	check(Workshop.food(feeder) == 6 and Workshop.left(feeder).is_empty(), "nobody ate from it meanwhile: %s" % feeder.look)
	Workshop.step(sim, main.clock.now() + 4.5 * 3600.0)
	check(Workshop.food(feeder) == 5, "and from now on somebody does")


## Nipper took walking up to a thing for having used it, and praised what had not been done.
func case_nothing_is_done_by_walking_up_to_it() -> void:
	for each: Array in [["feeder", "taro"], ["workbench", ""], ["drying_rack", "pigface"], ["pantry", ""], ["photo_line", "pigface"], ["tea_tray", "taro"], ["loom", ""]]:
		await quiet_home([[each[0], 3, 3]])
		sim.state.bag.gifts = {"taro": 3} if each[0] == "tea_tray" else {}
		sim.state.kitchen.dishes = {}
		var it := thing(each[0])
		main.furniture.touch(it, on_screen(main.home.things[int(it.uid)].global_position + Vector3(0, 0.6, 0)))
		await wait(0.3)
		await until(func() -> bool: return not main.walker.is_walking(), "standing at the %s" % each[0])
		await wait(1.0)
		check(not sim.seen("used:" + each[0]), "the %s has not been used yet" % each[0])
		main.hud.cloth.open = false
		if each[0] == "workbench":
			var bench: Object = main.furniture.sets.craft
			check(bench.picking != null, "the bench is open")
			bench._to_job("feeder")
			sim.state.bag.materials.driftwood = 9
			bench._make()
		elif each[0] == "loom":
			main.furniture.sets.craft._web = it
			main.furniture.sets.craft.act({"kind": "stripe", "id": Pottery.WHITE})
		elif each[0] == "pantry":
			var dish: String = Kitchen.dishes().keys()[0]
			sim.state.kitchen.dishes[dish] = 1
			main.furniture.sets.kitchen.put(it, "dish", dish)
		elif each[0] == "tea_tray":
			main.furniture.sets.kitchen.pour(it, "taro")
		else:
			sim.state.bag.gifts = {each[1]: 1}
			check(main.furniture.given(it, "gift", each[1]), "the %s takes %s" % [each[0], each[1]])
		check(sim.seen("used:" + each[0]), "now the %s has" % each[0])
		main.hud.close()
		await wait(0.5)


# --- Making space, and tables -----------------------------------------------------------------------------------------


## "Put it back" brought tables and shelves back empty, with what had been on them in the satchel.
func case_put_back_is_as_it_was() -> void:
	await quiet_home()
	var now: float = main.clock.now()
	var table := put("table", Vector2i(0, 0))
	var shelf := put("keepsake_shelf", Vector2i(1, 0))
	var vase := put("clay_vase", Vector2i(0, 1), {"look": Pottery.tidy({})})
	var rack := put("drying_rack", Vector2i(1, 1)) if sim.can_place("drying_rack", Vector2i(1, 1), 0) else {}
	sim.state.bag.keepsakes = ["k_key", "k_button", "s_sock"]
	sim.state.bag.gifts = {"pigface": 3}
	Shelf.set_at(sim, table, 0, "gift", "pigface")
	Shelf.set_at(sim, table, 2, "keepsake", "k_key")
	Shelf.put(sim, shelf, "k_button", 3)
	vase.look.flower = "pigface"
	sim.state.bag.gifts.pigface = 1
	if not rack.is_empty():
		check(Holds.put(sim, rack, "gift", "pigface", now, 2) == 2, "one hangs up to dry")
	for t: Vector2i in sim.tiles_of("terrace_1"):  # No room to step aside.
		if sim.can_place("lantern", t, 0):
			put("lantern", t)
	sim.state.home.terraces = ["terrace_1"]
	var was := {}
	for id: String in ["table", "keepsake_shelf", "clay_vase", "drying_rack"]:
		var it := thing(id)
		was[id] = [it.get("tile"), it.get("holds"), it.get("shows"), it.get("spots"), it.get("look")].duplicate(true)
	var bag := [sim.state.bag.keepsakes.duplicate(), sim.state.bag.gifts.duplicate()]
	sim.state.bag.stored_items.append({"id": "cottage", "from_place": "long_sand", "skin": null})
	var done := MakeSpace.clear(sim, "cottage", Vector2i(0, 0), 0, now, main.furniture.put_away)
	check("table" in done.stowed and "keepsake_shelf" in done.stowed and "clay_vase" in done.stowed, "they made way: %s" % [done.stowed])
	check(sim.state.bag.keepsakes.size() == 3, "and what was on them is in the satchel")
	var large := sim.place_stored("cottage", Vector2i(0, 0), 0, now)
	MakeSpace.undo(sim, large, done.was, now)
	main.home.refresh()
	for id: String in was:
		var it := thing(id)
		check(str([it.get("tile"), it.get("holds"), it.get("shows"), it.get("spots"), it.get("look")]) == str(was[id]), "the %s is as it was: %s and was %s" % [id, it, was[id]])
	check(bag[0] == sim.state.bag.keepsakes and int(sim.state.bag.gifts.get("pigface", 0)) == int(bag[1].get("pigface", 0)), "and nothing is there twice")
	sim.state.home.terraces = ["terrace_1"]  # Another opens by itself when there is so much.
	done = MakeSpace.clear(sim, "cottage", Vector2i(0, 0), 0, now, main.furniture.put_away)
	large = sim.place_stored("cottage", Vector2i(0, 0), 0, now)
	sim.state.bag.keepsakes.erase("k_button")  # It went somewhere else meanwhile.
	MakeSpace.undo(sim, large, done.was, now)
	main.home.refresh()
	check(Shelf.shows(thing("keepsake_shelf")).is_empty() and "k_button" not in sim.state.bag.keepsakes and Shelf.shows(thing("table")) == ["k_key"], "what has gone is not made again: %s %s %s" % [thing("keepsake_shelf"), thing("table"), sim.state.bag.keepsakes])


## A find went to the first table within reach and not to the nearest, and to one on a floor that nobody could see.
func case_a_find_goes_on_the_table_under_it() -> void:
	await quiet_home([["table", 2, 3], ["table", 3, 3]])
	for i in 2:
		var table: Dictionary = sim.state.home.items[i]
		var at := on_screen(main.home.things[int(table.uid)].global_transform * ObjectModels.PLATE)
		check(is_same(main.uses.table_at(at, "keepsake"), table), "the one under the finger, %d" % i)
		sim.state.bag.keepsakes = ["k_key"]
		check(main.hands._use_small({"how": "keepsake", "id": "k_key"}, at) and Shelf.at(table, 0).get("id") == "k_key", "and this very table takes it")
	await quiet_home()
	two_floors()
	var high := put("table", House.up(Vector2i(3, 3)))
	var places: Array = sim.tiles_of("above_terrace_1").filter(func(t: Vector2i) -> bool: return sim.can_place("washing_line", t, 0))
	var line := put("washing_line", places[0]) if not places.is_empty() else {}
	main.walker.tile = Vector2i(5, 5)
	sim.state.bag.keepsakes = ["k_key"]
	main.hands.finger = Vector2(195, 700)
	touch(Vector2(195, 700), true)
	main.hands.take_out("keepsake", "k_key")
	await wait(1.0)
	var node: Node3D = main.home.things[int(high.uid)]
	check(not node.visible, "from outside, the table above is out of sight")
	check(main.uses.table_at(on_screen(node.global_transform * ObjectModels.PLATE), "keepsake").is_empty(), "and nothing lands on it")
	check(not line.is_empty(), "a washing line fits up there")
	if line.is_empty():
		return
	var peg := on_screen(main.home.things[int(line.uid)].global_transform * (ObjectModels.peg(1) - Vector3(0, 0.32, 0)))
	check(main.dressing._peg_under(peg, peg).is_empty(), "nor on the washing line up there")
	check("table" not in main.uses.not_there("keepsake", "k_key", peg), "and nobody is sent to them")
	main.hands.lay_down()
	touch(Vector2(195, 700), false)


## From upstairs something large could be set down in the room below. And a parcel that came while a hut was in the hand
## took away every place where things would have made way for it.
func case_making_space_keeps_to_what_is_seen() -> void:
	await quiet_home()
	var tiles := two_floors()
	main.walker.tile = House.up(Vector2i(2, 3))
	check(main.hands.is_high(), "the player is upstairs")
	var job := {"plant": false, "how": "stored", "id": "bench", "turn": 0, "fits": []}
	main.space.begin(job)
	check(not job.fits.is_empty() and not job.fits.any(func(t: Vector2i) -> bool: return t in tiles), "the room below is not among the places: %s" % [job.fits])
	await quiet_home()
	for t: Vector2i in sim.tiles_of("terrace_1"):
		if (t.x + t.y) % 2 == 0 and sim.can_place("lantern", t, 0):
			put("lantern", t)
	job = {"plant": false, "how": "stored", "id": "cottage", "turn": 0, "uid": -1}
	job.fits = main.hands._places_for(job)
	main.space.begin(job)
	var before: int = job.fits.size()
	main.hands.carrying = job
	main.hands.look_again()
	main.hands.carrying = {}
	check(before > 0 and job.fits.size() == before, "it still has its places: %d and then %d" % [before, job.fits.size()])


# --- The garden and beyond --------------------------------------------------------------------------------------------


## A channel or a rug over the bird's seed took the touch, and as long as it lay there no other seed came.
func case_a_seed_under_a_rug_can_be_taken() -> void:
	for flat: String in ["channel_clay", "path", "rug", ""]:
		await quiet_home([[flat, 3, 4]] if flat != "" and sim.content.objects.has(flat) else [])
		Links.of(sim).seed = {"id": "taro", "tile": [3, 4]}
		await wait(2.0)
		check(Links.seed_tile(sim) == Vector2i(3, 4), "it lies there")
		sim.state.bag.seeds.erase("taro")
		await tap_at(on_screen(main.home.to_global(main.home.tile_middle(Vector2i(3, 4))) + Vector3(0, 0.1, 0)))
		await until(func() -> bool: return int(sim.state.bag.seeds.get("taro", 0)) == 1, "a touch takes it, with %s there" % flat, 10.0)


## Whatever grew up in the dunes had never been grown.
func case_what_grows_in_the_dunes_counts() -> void:
	await quiet_home()
	var now: float = main.clock.now()
	var tree := {"grown": ["coconut", "pandanus"], "n": 1}
	check(not Deeds.holds(sim, tree), "no tree yet")
	Revive.plant(sim, "dunes", "plot_1", "coconut", now - 1.0e7)
	Revive.look_after(sim, now)
	check(Deeds.holds(sim, tree) and Deeds.when(sim, [tree]) == now, "the first tree is one, wherever it grew")
	var asked: Array = Favours.all().f_tree.want
	check(not Deeds.met(sim, asked), "but whoever asks for one at home means there")
	check(Deeds.fault(sim.content, asked) == "", "and says it so that it is understood")
	Revive.look_after(sim, now + 5.0)
	check(sim.state.events.filter(func(e: Dictionary) -> bool: return e.id == "coconut").size() == 1, "it is written down once")
	Revive.dig_up(sim, "dunes", "plot_1", now)
	check(Deeds.holds(sim, tree), "and still has been, once it is dug up")
	check(not MakeSpace.set_down(sim, "coconut", Vector2i(2, 2), now).is_empty() and Deeds.met(sim, asked), "at home it is one at home")
	main.home.refresh()


## In a hut the page In mind asked the room what stands in the garden, and every filling of the satchel was a script fault.
func case_in_mind_is_the_same_in_a_hut() -> void:
	Story.switch(false)  # A new home that skips its first hour, in which the story holds things back.
	await quiet_home([["hut", 0, 0], ["lantern", 4, 4], ["bench", 4, 5]])
	sim.mark_seen("made")
	var all := func() -> Array: return Tasks.all(sim, main.words).map(func(t: Dictionary) -> Array: return [t.id, t.done, t.steps])
	Rooms.number_of(sim, thing("hut"))  # With the bed-roll that lies in it from the first.
	var was: Array = all.call()
	check(was.any(func(t: Array) -> bool: return t[0] == "terrace"), "there is something about more room")
	await go_into(thing("hut"))
	var now_in: Array = all.call()
	check(str(now_in) == str(was), "the same is in mind indoors: %s" % [now_in.filter(func(t: Array) -> bool: return str(t) not in was.map(str))])
	check(Rooms.is_inside(sim), "and the player is still in there")
	main.satchel.open()
	await wait(1.0)
	main.hud.close()


## Grass laid while the phone's clock was ahead was drawn thin until that day came.
func case_grass_from_a_clock_that_was_ahead_is_thick() -> void:
	await quiet_home()
	var now: float = main.clock.now()
	check(Land.is_thin({"placed_utc": now - 5.0}, now) and Land.is_thin({"placed_utc": now}, now), "new grass is thin")
	check(not Land.is_thin({"placed_utc": now - 200.0}, now) and not Land.is_thin({"placed_utc": now + 90000.0}, now), "and no other")
