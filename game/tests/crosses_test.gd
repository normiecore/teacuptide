extends "res://tests/pastime_kit.gd"
## Two flowers side by side that make a third in a new colour: the rules, then the same in the real game.
## godot --headless --path game -s res://tests/crosses_test.gd

const T0 := 1782000000.0


func play() -> void:
	every_one()
	made()
	left_alone()
	second()
	in_mind()
	said()
	await seen()


func fresh() -> Sim:
	var s := Sim.new(main.content, 7)
	s.start_new(T0)
	s.state.home.plants.clear()
	s.state.home.items.clear()
	return s


func grown(s: Sim, id: String, tile: Vector2i) -> Dictionary:
	var plant := {"id": id, "uid": s._uid(), "tile": [tile.x, tile.y], "from_place": "long_sand", "planted_utc": T0, "stage": s.content.rules.growth_stages,
		"stage_ready_utc": null, "gift_ready_utc": T0, "cared_this_stage": false}
	s.state.home.plants.append(plant)
	return plant


func every_one() -> void:
	var colours := {}
	for id: String in Crosses.ALL:
		var about: Dictionary = Crosses.ALL[id]
		check(about.of.size() == 2 and about.of[0] != about.of[1] and Crosses.of(about.of[1], about.of[0]) == id, "%s comes of two, either way round" % id)
		check(main.content.plants.has(id) and Wardrobe.dyes().has(id), "%s is a plant and a colour" % id)
		check(about.like in main.content.plants and not Crosses.is_one(about.like), "%s is drawn as a plant that has a drawing" % id)
		check(about.of.all(func(p: String) -> bool: return "flower" in main.content.plants[p].tags), "%s has two flowers for parents" % id)
		check(main.content.places.values().all(func(p: Dictionary) -> bool: return main.content.plants[id].area not in p.get("seed_areas", [p.area])), "%s is never lying about" % id)
		var c := Color(Wardrobe.dyes()[id])
		for other: String in Wardrobe.dyes():
			var o := Color(Wardrobe.dyes()[other])
			check(other == id or Vector3(c.r - o.r, c.g - o.g, c.b - o.b).length() > 0.09, "%s can be told from %s" % [id, other])
		colours[Wardrobe.dyes()[id]] = true
	check(colours.size() == Crosses.ALL.size(), "each has a colour of its own")


func made() -> void:
	var s := fresh()
	var pink := grown(s, "pigface", Vector2i(1, 2))
	var yellow := grown(s, "sea_daisy", Vector2i(3, 2))
	Crosses.step(s, T0)
	check(s.state.crosses.is_empty(), "two that don't touch make nothing")
	yellow.tile = [2, 3]
	yellow.stage = 1
	Crosses.step(s, T0)
	check(s.state.crosses.is_empty(), "nor two that aren't both grown")
	yellow.stage = s.content.rules.growth_stages
	Crosses.step(s, T0)
	check(Crosses.on(s, pink, T0) == "" and Crosses.on(s, pink, T0 + Crosses.FIRST) == "coral_daisy", "the first opens after ten minutes")
	check(Crosses.open(s, T0 + Crosses.FIRST).size() == 1, "and is seen on one of the two")
	var now := T0 + Crosses.FIRST
	var got := s.pick(yellow, now)
	check(got.crossed == "coral_daisy" and int(s.state.bag.seeds.coral_daisy) == 1, "picking either gives its seed")
	check(s.pick(pink, now).crossed == "", "once")
	yellow.gift_ready_utc = now
	check(s.pick(yellow, now + Crosses.BETWEEN).crossed == "coral_daisy", "and another two days on")
	grown(s, "coast_rosemary", Vector2i(3, 3))
	Crosses.step(s, now)
	check(is_equal_approx(s.state.crosses.lagoon_daisy, now + Crosses.SOON), "the next sort takes some hours")


func left_alone() -> void:
	var s := fresh()
	var red := grown(s, "ginger", Vector2i(1, 2))
	var purple := grown(s, "beach_glory", Vector2i(1, 3))
	Crosses.step(s, T0)
	check(Crosses.on(s, red, T0 + 90.0 * 86400.0) == "plum_ginger", "it waits for as long as it has to")
	purple.tile = [4, 4]
	check(Crosses.on(s, red, T0 + 9000.0) == "", "and isn't there while the two are apart")
	purple.tile = [1, 3]
	check(Crosses.on(s, red, T0 + 9000.0) == "plum_ginger", "but is again as soon as they aren't")
	s._shift_pending(-5000.0)
	check(is_equal_approx(s.state.crosses.plum_ginger, T0 + Crosses.FIRST - 5000.0), "putting the clock back changes no wait")


func second() -> void:
	var s := fresh()
	var blue := grown(s, "blue_glory", Vector2i(1, 2))
	grown(s, "plum_ginger", Vector2i(2, 2))
	Crosses.step(s, T0)
	var got := s.pick(blue, T0 + Crosses.FIRST)
	check(got.gift == "blue_glory" and got.crossed == "midnight_glory", "two that were made at home make another")
	check("blue_glory" in Colours.known(s), "and what they give is a colour to use")


func in_mind() -> void:
	var s := fresh()
	var mine := func() -> Array: return Tasks.all(s, main.words).filter(func(t: Dictionary) -> bool: return t.id.begins_with("cross_"))
	for id: String in ["pigface", "sea_daisy", "beach_glory", "coast_rosemary"]:
		s._event("grown", id, T0)
	check(mine.call().is_empty(), "nothing is asked for before the first has been found")
	s._event("grown", "coral_daisy", T0)
	var all: Array = mine.call()
	check(all.size() == 2 and all[0].done and not all[1].done and all[1].id == "cross_blue_glory", "then the next that could be made, one at a time")
	# Whatever else grows while they are away, the one they have read about is still there.
	for id: String in Crosses.ALL:
		for p: String in Crosses.ALL[id].of:
			if not Crosses.ALL.has(p):
				s._event("grown", p, T0)
	var last := ""
	for id: String in Crosses.ALL:
		if id != "coral_daisy" and Crosses.ALL[id].of.all(func(p: String) -> bool: return Deeds.holds(s, {"grown": p})):
			last = id
	check(last != "blue_glory", "there is more than one to choose from")
	s.mark_seen(Tasks.HEARD + "cross_" + last)
	all = mine.call()
	check(all.size() == 2 and all[1].id == "cross_" + last, "the one that has been read about stays")


## The line at the top names two flowers, means the same two as the page In mind, and is quiet once they stand together.
func said() -> void:
	var s := fresh()
	var line := func() -> Dictionary:
		var out := []
		Guide._side_by_side(s, out)
		return {} if out.is_empty() else out[0]
	for id: String in ["pigface", "sea_daisy", "beach_glory", "coast_rosemary"]:
		s._event("grown", id, T0)
	var pig := grown(s, "pigface", Vector2i(-3, 0))
	var goal: String = (main.words.guide.cross.goal as String).format(line.call().get("words", {}))
	check("pigface" in goal and "daisy" in goal and "{" not in goal, "it says which two: " + goal)
	s.mark_seen(Tasks.HEARD + "cross_blue_glory")
	grown(s, "beach_glory", Vector2i(0, 3))
	check(line.call().words.one == "morning glory", "the same two as the page In mind: %s" % [line.call().words])
	var young := grown(s, "sea_daisy", Vector2i(-2, 0))
	young.stage = 0
	check(line.call().is_empty(), "once two stand together it asks for no more, however small one is")
	young.stage = pig.stage
	Crosses.step(s, T0)
	check(s.state.crosses.has("coral_daisy") and line.call().is_empty() and Crosses.next(s) == "coral_daisy", "nor while their flower is on its way")
	s._event("grown", "coral_daisy", T0)
	check(line.call().get("words", {}).get("one", "") == "morning glory", "then it may name the next two")


func seen() -> void:
	var sim: Sim = main.sim
	sim.state.home.terraces = ["terrace_1", "terrace_2", "terrace_3"]  # Room for two side by side.
	var free: Array = []
	for x in range(-4, 6):
		for y in range(-4, 6):
			var t := Vector2i(x, y)
			if free.size() < 2 and Links._is_free(sim, t) and (free.is_empty() or (t - free[0]).abs() <= Vector2i.ONE):
				free.append(t)
	var now: float = main.clock.now()
	for i in 2:
		var plant := grown(sim, ["pigface", "sea_daisy"][i], free[i])
		plant.gift_ready_utc = now - 5.0
	sim.state.crosses = {"coral_daisy": now - 1.0}
	main.home.refresh()
	await wait(2.5)
	check(main.links._odd.size() == 1, "one bloom unlike the rest is there to be seen")
	for odd: Array in main.links._odd.values():
		check(odd[1].visible and odd[1].is_inside_tree(), "in the garden")
	var plant: Dictionary = Crosses.open(sim, now)[0][0]
	if pictures:
		main.hud.visible = false
		main.view.zoom = 0.3
		main.view.slide = main.home.things[int(plant.uid)].global_position - main.view._focus
		await wait(1.5)
		await picture("bloom")
		main.hud.visible = true
	await main._pick(plant)
	await wait(1.5)
	check(main.links._odd.is_empty() and int(sim.state.bag.seeds.get("coral_daisy", 0)) == 1, "and gone once it has been picked, with its seed in the satchel")
	if pictures:
		for each: Dictionary in sim.state.home.plants.filter(func(p: Dictionary) -> bool: return Vector2(Sim.tile_of(p) - free[0]).length() < 4.0):
			sim.state.home.plants.erase(each)
		var i := 0
		for id: String in Crosses.ALL:
			grown(sim, id, free[0] + Vector2i(i % 2, i / 2))
			i += 1
		main.hud.visible = false
		main.view.zoom = 0.45
		main.view.slide += Vector3(0.7, 0, 1.3)
		main.home.refresh()
		await wait(1.5)
		await picture("all_of_them")
