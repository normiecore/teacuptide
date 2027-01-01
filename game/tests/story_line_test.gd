extends "res://tests/story_by_hand.gd"
## The line at the top keeps to the main story: what is next stands there first, wherever it is, and says where.
##   scripts/test.py story_line


func begins(part: int, place: String) -> void:
	var state: Dictionary = StoryPath.at_part(main.content, part).state.duplicate(true)
	var now: float = main.clock.now()
	for at: String in ["long_sand", "river_mouth", "green_pool", "dunes", "washing_cove", "sounding_caves", "grass_shoulder"]:
		state.places[at] = {"spots": [{"kind": "driftwood", "taken": false}, {"kind": "stone", "taken": false}], "visits": 2, "refills_utc": now + 9000.0}
	state.steps_seen.append_array(["shore", "made", "planted", "nudged", "hopes"])
	state.crab.merge({"place": place, "next_place": "long_sand" if place != "long_sand" else "river_mouth", "state": "resting", "walk_started_utc": null, "arrived_utc": now - 100.0, "leaves_utc": now + 40.0 * 3600.0}, true)
	state.crab.name = "Pebble"
	state.visit.number = 14
	state.last_seen_utc = now - 5.0
	await open_home(state)
	main._approach = 0.0
	main._woken = true
	main.set_mode(main.Mode.HOME)
	await wait(1.5)
	main.hud.close()


func first() -> Dictionary:
	return Guide.ideas(sim, main.clock.now())[0]


func step_named(idea: String) -> Dictionary:
	for s: Dictionary in Story.task(sim).steps:
		if s.idea == idea:
			return s
	return {}


func case_every_step_has_words() -> void:
	await begins(1, "long_sand")
	for part: int in range(1, Story.LAST + 1):
		for s: Dictionary in Story.steps(Story.about(part)):
			check(s.idea != "" and main.words.guide.has(s.idea), "part %d, %s: has words for the line" % [part, s.text])
			check(IdeaKinds.known(s.idea) != "", "%s has a sign" % s.idea)


func case_at_the_top_everywhere() -> void:
	for part: int in range(1, Story.LAST + 1):
		for place: String in ["long_sand", "river_mouth"]:
			await begins(part, place)
			check(Story.part(sim) == part, "the home is in part %d: %d" % [part, Story.part(sim)])
			var ideas := Guide.ideas(sim, main.clock.now())
			var ids := ideas.map(func(i: Dictionary) -> String: return i.id)
			var at := ids.find_custom(func(id: String) -> bool: return not step_named(id).is_empty())
			check(at >= 0 and at <= 2, "part %d at home, near %s: %s" % [part, place, ids.slice(0, 5)])
			check(ids.size() == PackedStringArray(ids).size() and ids.count(ids[at]) == 1, "only once")
			await down()
			var top := first()
			var step := step_named(top.id)
			check(not step.is_empty(), "part %d on %s: %s" % [part, place, top])
			if not step.is_empty():
				var here: bool = step.at in [sim.here(), sim.content.inland_of(sim.here())]
				check(here != (top.at == "crab"), "%s is %s: %s" % [step.text, step.at, top.at])
				main.nipper._rethink()
				var row: Dictionary = main.nipper._row(main.nipper.idea)
				var place_said: String = main.content.name_of(step.at) if main.content.places.has(step.at) else main.words.mind.home if step.at == Tasks.HOME else ""
				check(main.nipper.idea.id != top.id or row.place == place_said, "it says where: %s, %s" % [row.place, place_said])


func case_the_way_from_the_list() -> void:
	await begins(2, "long_sand")
	main.nipper._rethink()
	var task := Story.task(sim)
	var way: Dictionary = main.hopes.way_to(task)
	check(way.answer != "" and way.answer != main.words.mind.show, "it is somewhere else, so there is a way to it: %s" % way.answer)


func case_a_part_ends_out_loud() -> void:
	await begins(2, "long_sand")
	main.hud.close()
	main._on_happened("story_ended", "2")
	await until(func() -> bool: return Story.about(2).question in main.hud.toast_text(), "the end of a part is said", 20.0)
	check(main.hud.toast_text().begins_with("That's the end of"), main.hud.toast_text())


## A long quest shows what is next without two screens of crossed-out lines over it.
func case_done_steps_fold_away() -> void:
	await begins(2, "river_mouth")
	for id: String in ["towel", "list_held", "towels_off", "towels_in", "one_further", "list_round", "list_far", "list_edge"]:
		sim.state.story.get_or_add("jobs", {})[id] = {"n": StoryJobs.need(StoryJobs.by_id(id)), "asked": true, "left": true}
	sim.mark_seen("story:towel")
	sim.mark_seen("pool_low")
	main.hopes.open_page()
	await until(func() -> bool: return main.crabs.book is HopePage, "the list opens", 5.0)
	var book: HopePage = main.crabs.book
	book.side = HopePage.STORY
	var task := Story.task(sim)
	book.unroll(task.id)
	book._lay(false)
	await wait(1.0)
	var done: Array = task.steps.filter(func(s: Dictionary) -> bool: return s.done).map(func(s: Dictionary) -> String: return s.text)
	check(done.size() > 5, "much of it is done: %d" % done.size())
	var shown := func() -> int:
		return book._list.find_children("*", "Label", true, false).filter(func(l: Label) -> bool: return l.text in done).size()
	check(shown.call() == HopePage.LATELY, "only the last of them are there: %d" % shown.call())
	await picture("folded")
	await press(main.words.mind.earlier.format({"n": done.size() - HopePage.LATELY}))
	await wait(0.6)
	check(shown.call() == done.size(), "and all of them when asked for: %d of %d" % [shown.call(), done.size()])


## "Go there" in the list led home, or to a seat, whenever the next step was in another place.
func case_go_there_goes_there() -> void:
	var gone := 0
	for part: int in range(1, Story.LAST + 1):
		for place: String in ["grass_shoulder" if part % 2 else "long_sand"]:
			await begins(part, place)
			main.person.action = ""  # Up, and not as on the first morning.
			for ashore: bool in [false, true]:
				if ashore:
					await down()
				var idea: Dictionary = Guide.ideas(sim, main.clock.now()).filter(func(i: Dictionary) -> bool: return not step_named(i.id).is_empty())[0]
				var to: String = step_named(idea.id).at
				if not main.content.places.has(to) or to == sim.here() or idea.at not in ["beach", "face", "crab"]:
					continue
				var way: Dictionary = main.hopes.way_at_hand(idea)
				var tag := "part %d from %s%s to %s" % [part, place, " ashore" if ashore else "", to]
				if not check_way(way, tag) or gone > 2:
					continue
				gone += 1
				way.go.call()
				var stop: String = main.content.landing_of(to)
				await until(func() -> bool: return sim.here() == to or stop != place and sim.state.crab.next_place == main.content.way_to(place, stop) and main.crab_is_moving() or sim.state.crab.place == stop and stop != place, tag + ": there they go", 60.0)
				break
	check(gone > 1, "it was tried: %d" % gone)


func check_way(way: Dictionary, tag: String) -> bool:
	check(way.answer != "" and way.go.is_valid() and way.answer != main.words.mind.show, "%s: '%s' %s" % [tag, way.answer, way.says])
	return way.go.is_valid()
