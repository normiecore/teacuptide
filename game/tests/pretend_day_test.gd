extends "res://tests/home_base.gd"
## What pretend players met in a day, each as they met it: a house nobody can stand in says so, a quest that asks for boot
## prints waits for the prints, new ground that isn't to be had yet leaves the tray open, what was planted in the dunes is
## counted as growing, the four small crabs wait while one of them is spoken to, and a touch on the next step of a wish doesn't put the wish away.
##   godot --headless --path game --fixed-fps 160 -s res://tests/pretend_day_test.gd


func play() -> void:
	await full_house()
	boot_prints()
	signs()
	dunes()
	await spoken_to_on_the_way()


func full_house() -> void:
	sim.state.bag.materials = {"driftwood": 300, "stone": 300, "fibre": 300, "glass": 90}
	var room: Array[Vector2i] = [Vector2i(2, 1), Vector2i(3, 1)]
	for t in room:
		Groundwork.change(sim, "wall_timber+thatch", t, main.clock.now())
	var screen := put("folding_screen", room[0])
	var ball := put("log_stool", room[1])
	main.home.refresh()
	await wait(1.0)
	check(main.home.houses.shut_round(room[0]).size() == 2 and not room.any(main.open_at_home), "a small house, shut, with something on both squares")
	main.hud.hush()
	check(main._go_in(room[0]), "a touch on it is heard")
	await wait(0.4)
	var said: String = main.hud.toast_text()
	check("nowhere to stand" in said and "screen" in said and "{" not in said, "and it is said what is in the way: %s" % said)
	sim.put_away(screen)
	main.home.refresh()
	await wait(0.5)
	main.hud.hush()
	check(main._go_in(room[0]), "with that gone it is heard too")
	await until(func() -> bool: return main.walker.tile == room[0], "and they go in", 20.0)
	check("nowhere to stand" not in main.hud.toast_text(), "without a word about it")
	await dots_indoors()
	sim.put_away(ball)


## Somebody outside has something to say. Their dots hung on the wall of the room.
func dots_indoors() -> void:
	InsideView.off = false
	await until(func() -> bool: return main.inside.walls_in(), "the view is in the house", 20.0)
	var outside := Node3D.new()
	var within := Node3D.new()
	main.home.add_child(outside)
	main.home.add_child(within)
	outside.position = main.home.tile_middle(Vector2i(2, 4))
	within.position = main.home.tile_middle(Vector2i(3, 1))
	var asks: Array[Callable] = [func() -> Array: return [outside, within].map(func(n: Node3D) -> Dictionary: return {"node": n, "new": true, "touch": Callable()})]
	var before: Array[Callable] = main.beckon.asks
	main.beckon.asks = asks
	main.hud.hush()
	main.beckon._look_round()
	check(main.beckon._here.map(func(e: Dictionary) -> Node3D: return e.node) == [within], "only whoever is in the room has dots: %s" % [main.beckon._here])
	InsideView.off = true
	await until(func() -> bool: return not main.inside.walls_in(), "and seen from the garden", 20.0)
	main.beckon._look_round()
	check(main.beckon._here.size() == 2, "both have them: %s" % [main.beckon._here])
	main.beckon.asks = before
	main.beckon._here.clear()
	outside.queue_free()
	within.queue_free()


## The list and the beach count visits in the same way.
func boot_prints() -> void:
	sim.state.secrets = ["s_teapot"]
	sim.mark_seen("made")
	sim.state.places.long_sand = {"refills_utc": 0.0, "visits": 2, "spots": []}
	sim.state.people = {}
	sim.state.neighbours = {}
	var asked := 0
	for heard in [false, true]:
		for visit in [1, 2, 3]:
			sim.state.visit.number = visit
			if heard:  # Parts of stories count as visits in the list (core/deeds.gd).
				sim.state.neighbours = {"sid": Named.NEW.duplicate(true)}
				for c: Dictionary in Named.chapters("sid"):
					sim.state.neighbours.sid.told[c.id] = 1.0
			var listed: bool = Tasks.story_of(sim, "prints").get("n", 0) > 0 and Tasks.open(sim, main.words).any(func(t: Dictionary) -> bool: return t.steps.any(func(s: Dictionary) -> bool: return s.idea == "prints"))
			asked += int(listed)
			check(listed == Guide.prints_out(sim), "on visit %d, with stories %s, the prints are asked for (%s) only when they show (%s)" % [visit, heard, listed, Guide.prints_out(sim)])
	check(asked == 5, "asked for from the second visit on, or from the first once enough has been heard: %d of 6" % asked)
	sim.state.neighbours = {}


func signs() -> void:
	for id: String in ["line_new", "line_late", "line_rest"]:
		check(IdeaKinds.of({"id": id}) == "crab", "the small crabs have a crab beside them, and nobody in a straw hat: %s" % id)


func dunes() -> void:
	sim.state.places.dunes = {"refills_utc": 0.0, "visits": 1, "spots": []}
	var now: float = sim.state.last_seen_utc
	Revive.set_step(sim, "dunes", 0, now)
	Revive.plant(sim, "dunes", "plot_1", "pigface", now)
	Revive.plant(sim, "dunes", "plot_2", "sea_daisy", now)
	var task: Dictionary = Tasks.open(sim, main.words).filter(func(t: Dictionary) -> bool: return t.id == "dunes")[0]
	var step: Dictionary = Tasks.next_step(task)
	check(step.have == 0 and step.need == 2 and step.growing == 2, "both are planted and growing: %s" % step)
	check(Tasks.rests(task), "and there is nothing to do about it meanwhile")
	Revive.plant(sim, "dunes", "plot_1", "pigface", now - 9e8)
	step = Tasks.next_step(Tasks.open(sim, main.words).filter(func(t: Dictionary) -> bool: return t.id == "dunes")[0])
	check(step.have == 1 and step.growing == 1, "one is up and one is growing: %s" % step)


## Tuck's first words are of two eyes in the ground. The line walked on meanwhile, with him upright at the end of it, and the
## view took in all of them.
func spoken_to_on_the_way() -> void:
	sim.state.creatures[Residents.CRABLETS] = {"step": "settled", "since_utc": main.clock.now() - 90000.0}
	sim.state.neighbours = {}
	for id: String in ["pim", "bo", "dilly"]:
		sim.state.neighbours[id] = Named.NEW.duplicate(true)
		sim.state.neighbours[id].told.met = 1.0
	main.home.refresh()
	main.home.show_animals()
	main.home.bring_crablets()
	await until(func() -> bool: return main.residents.line() != null and main.residents.line().is_marching() and main.residents.line().one("tuck").visible, "they come up the ladder", 30.0)
	await until(func() -> bool: return main.residents.line()._far > main.residents.line()._behind(3) + 1.0, "all four are up", 20.0)
	var here: Crablets = main.residents.line()
	check(here.is_marching(), "and still on their way")
	main.hud.hush()
	main.residents.talk("tuck")
	await wait(0.5)
	var far := here._far
	await wait(1.2)
	check(here._down == 1.0, "he goes down to his eyes first: %.2f" % here._down)
	await wait(3.0)
	check(here._far == far and here._down > 0.2 and here._down < 0.8, "nobody walks on, and he has come up a little: %.2f, %.2f of %.2f" % [here._down, here._far, far])
	check(main.close.has_view() and main.close._all.size() == 1, "he is in the picture by himself")
	main.hud.close()
	await until(func() -> bool: return not here.is_marching(), "afterwards they go on to where they were going", 40.0)
