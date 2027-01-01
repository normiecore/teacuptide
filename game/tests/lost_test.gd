extends "res://tests/pastime_kit.gd"
## What somebody has lost, in the old boat at the far end of Long Sand: who may have lost something, one at a time, taken
## by touch, on the page of things to do and in the satchel, and given back when they are met.
##   godot --path game --fixed-fps 30 -s res://tests/lost_test.gd -- FOLDER

const DAY := 86400.0


func _init() -> void:
	Story.switch(false)  # The old beginning. With the story: story_hour_test.gd and story_test.gd.


func play() -> void:
	light("day")
	var ids: Array = Favours.all().keys().filter(func(id: String) -> bool: return Favours.is_lost(id) and not Favours.is_washed(id))
	check(ids.size() == 6, "six people have lost something")
	var now: float = main.clock.now()
	var clean: Dictionary = sim.state.duplicate(true)
	check(Favours.adrift(sim, now) == "", "nobody has lost anything whom the player hasn't met")
	for id: String in ids:
		meet(id)
	sim.state.places.long_sand.erase("picked")
	check(not Favours.is_lost(Patches.at_tide(sim, "long_sand", now).patch_boat), "first the boat holds what the tide leaves")
	Patches.take(sim, "long_sand", "patch_boat", now)
	var t := now
	var seen := []
	for i in 60:  # Two months of looking in every tide.
		t = Wildlife.next_tide(t) + 1.0
		var got := Patches.take(sim, "long_sand", "patch_boat", t)
		check(not got.is_empty(), "there is always something in the boat")
		if Favours.is_lost(got.kind):
			check(got.kind not in seen and Favours.parcels(sim) == [got.kind], "%s is found once, with nothing else to carry" % got.kind)
			seen.append(got.kind)
			var to: String = Favours.all()[got.kind].to
			check(Favours.next_from(sim, to) == "" or not Favours.is_lost(Favours.next_from(sim, to)), "nobody asks for it")
			if seen.size() == 1:
				for j in 5:
					t = Wildlife.next_tide(t) + 1.0
					check(not Favours.is_lost(Patches.take(sim, "long_sand", "patch_boat", t).kind), "nothing else is found while this one is carried")
			var what := Folk.next(sim, to)
			check(what.kind == "parcel" and what.id == got.kind, "%s sees what the player has for them" % to)
			Folk.heard(sim, to, what, t)
			check(Favours.done(sim).has(got.kind) and Favours.parcels(sim).is_empty(), "%s has it back" % to)
	check(seen.size() == ids.size(), "all six come back in time: %s" % [seen])
	sim.state.merge(clean, true)
	await by_touch(ids)


func meet(id: String) -> void:
	var f: Dictionary = Favours.all()[id]
	for who: String in [f.to, "boat_child"]:
		if not Folk.is_known(sim, who):
			sim.talk(who)
	for asked: String in ["f_boats", "f_sandwich"]:
		Favours.finish(sim, asked, 1.0)


## One is found and taken with a finger. A picture is taken of each.
func by_touch(ids: Array) -> void:
	for id: String in ids:
		for other: String in ids:
			Favours.of(sim).asked.erase(other)
			Favours.of(sim).done.erase(other)
			if other != id:
				Favours.of(sim).asked[other] = 1.0
				Favours.of(sim).done[other] = 2.0
		meet(id)
		sim.state.places.long_sand.get_or_add("picked", {}).patch_boat = 1.0
		if main.mode != main.Mode.SHORE:
			await stand_on("long_sand")
		await wait(1.5)
		check(main.shore.patches.patch_boat.kind == id, "%s lies in the boat" % id)
		main.walker.enter(Vector2i(25, 6), main.shore.at, main.shore.can_walk)
		main.view.recentre()
		await wait(1.6)
		main.hud.hush()
		await picture(id)
	var last: String = ids[-1]
	await tap_at(on_screen(main.shore.patch_middle("patch_boat")))
	await until(func() -> bool: return Favours.is_open(sim, last), "a touch takes it", 10.0)
	await until(func() -> bool: return main.hud.toast_text() == Favours.all()[last].find, "and says what it is", 10.0)
	check(Tasks.open(sim, main.words).any(func(task: Dictionary) -> bool: return task.id == last), "it is on the page of things to do")
	await wait(1.0)
	check(not main.shore.patches.patch_boat.gift.visible, "the boat is empty until the next tide")
	# What lies about: near by on the first evening, and some of it further off afterwards.
	main.shore.goes_far = false
	check(range(9).all(func(i: int) -> bool: return main.shore.pickup_tile(i).x < Shore.SIZE), "nothing lies far off on the first evening")
	main.shore.goes_far = true
	var tiles := range(9).map(main.shore.pickup_tile)
	check(tiles.filter(func(tile: Vector2i) -> bool: return tile.x >= Shore.SIZE).size() == 3, "later some of it does")
	check(tiles.all(func(tile: Vector2i) -> bool: return tiles.count(tile) == 1), "and no two lie in one spot")
	# The rock pools out there answer as the others do.
	main.walker.enter(Vector2i(26, 10), main.shore.at, main.shore.can_walk)
	main.view.recentre()
	await wait(1.6)
	main.hud.hush()
	await tap_at(on_screen(main.shore.global_transform * Vector3(14.2, 0.24, 5.3)))
	await until(func() -> bool: return main.person.action == "pick", "a touch on a far pool puts a hand in it", 10.0)
