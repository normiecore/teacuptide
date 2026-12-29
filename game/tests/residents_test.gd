extends "res://tests/play_test.gd"
## Meeting the four in a line by touch: they climb up when the pigface flowers, Pim speaks first whoever is touched, the
## rest take turns, and after that each has something to say. Then the same in a home they moved into before they had names.


func _initialize() -> void:
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 7)
	await process_frame
	root.size = Vector2i(390, 844)
	Engine.time_scale = 6.0
	written()
	var path := "user://residents_test_%d.json" % OS.get_process_id()
	var older: Dictionary = SaveFile.decode(FileAccess.get_file_as_string("res://tests/home_20261222.json"))
	var fresh: Dictionary = older.duplicate(true)
	fresh.creatures.erase(Residents.CRABLETS)
	await open(path, fresh)
	if failures.is_empty():
		await they_come()
		await nobody_in_the_way()
		await the_paper_is_touched()
		check(not bees_are_news(), "Nipper keeps the bees for after the four have said hello")
		await hello("here")
		check(bees_are_news(), "and then tells of them")
		await afterwards()
		await a_hat_for_pim()
		await later()
	main.queue_free()
	await wait(1.0)
	await open(path)
	check(Residents.unmet(sim).is_empty() and main.home.crablets() != null, "they are known the next time")
	main.queue_free()
	await wait(1.0)
	await open(path, older)
	if failures.is_empty():
		check(Residents.first_words(sim) == "late" and main.home.crablets().one("pim").visible, "in an older home they are already there")
		await hello("late")
	for f in failures:
		printerr("FAILED: " + f)
	print("Residents test passed" if failures.is_empty() else "Residents test failed")
	quit(0 if failures.is_empty() else 1)



## Whether Nipper would say now that there are bees between two flowers.
func bees_are_news() -> bool:
	sim.state.steps_seen.erase("link:bees")
	main.links._pairs = [[]]
	main.links._mention()
	main.nipper._queue.clear()
	main.links._look_round()
	return sim.seen("link:bees")


## A red hat out of the sewing basket, let go over the one in front.
func a_hat_for_pim() -> void:
	main.hud.close()
	await wait(1.0)
	var hat := Wardrobe.find(sim, "woolly_hat", main.clock.now())
	var pim := func() -> Vector2: return on_screen(main.home.crablets().one("pim").global_position + Vector3(0, 0.2, 0))
	await until(func() -> bool: return not main.home.crablets().is_marching(), "they stand still", 40.0)
	await bring(pim, Vector2(195, 330))
	check(main.dressing.who_at(pim.call(), pim.call()).get("who") == "named:pim", "she is found by touch: %s" % main.dressing.who_at(pim.call(), pim.call()))
	check(main.dressing.drop_garment(int(hat.uid), pim.call(), pim.call()), "the hat is let go")
	await wait(0.5)
	check(main.home.crablets().one("pim").get_meta("worn", {}).get("head", {}).get("id") == "woolly_hat", "and she has it on")
	check(main.dressing.offer({"who": "pim"}).is_empty(), "but nobody asks about clothes after each talk with her")


func written() -> void:
	for id: String in Residents.LINE:
		var first: Dictionary = Named.chapters(id)[0]
		var said: Array = Named.about(id).lines + first.says + first.get("new", []) + first.get("late", [])
		check(Named._words(said).all(func(l: String) -> bool: return l.length() <= 110), "%s keeps it short" % id)
		check([first.says, first.get("new", []), first.get("late", [])].all(func(l: Array) -> bool: return l.size() <= 4), "%s says no more than four things at once" % id)


func open(path: String, home := {}) -> void:
	if not home.is_empty():
		var file := FileAccess.open(path, FileAccess.WRITE)
		file.store_string(JSON.stringify(home))
		file.close()
	main = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new(path)
	root.add_child(main)
	sim = main.sim
	await until(func() -> bool: return main.mode == main.Mode.HOME, "the home opens")
	for i in 80:  # An older home meets Nipper first.
		if main.hud.note.there >= 1.0:
			break
		if main.hud._sheet:
			await tap_at(Vector2(195, 300))
		await wait(1.0)


## The pigface of this home is in flower, so they come as soon as it is opened.
func they_come() -> void:
	await until(func() -> bool: return main.home.crablets() != null and not main.home.crablets().is_marching(), "the four climb in and stand in a line")
	var line: Crablets = main.home.crablets()
	check(Residents.LINE.all(func(id: String) -> bool: return line.one(id).visible), "all four of them")
	await wait(1.5)
	check(line.hails.keys() == ["pim"] and main.residents.about().filter(func(a: Dictionary) -> bool: return a.new).size() == 1, "only Pim waves to begin with: %s" % [line.hails.keys()])


## Reads to the end of whatever is being said, and returns all of it.
func read() -> Array:
	var said := []
	for i in 12:
		if main.hud._sheet == null:
			break
		said.append("%s %s" % [main.hud._sheet._who.text, main.hud._sheet.said.text] if main.hud.has_bubble() else "")
		await tap_at(Vector2(195, 300))
		await wait(0.8)
	return said


func go_to(id: String) -> void:
	var line: Crablets = main.home.crablets()
	main.residents._show(line)
	await wait(2.0)
	await tap_at(main.view.unproject_position(line.one(id).global_transform * Vector3(0, 0.2, 0)))
	await spoken_to()


## They are walked up to before a word is said.
func spoken_to() -> void:
	await until(func() -> bool: return main.close.is_on(), "the player walks over and the talk begins", 30.0)
	await wait(0.6)


## Every plant gets what it wants with a touch on its middle, though Pim waves in front of it with a bubble over her.
func nobody_in_the_way() -> void:
	var line: Crablets = main.home.crablets()
	var tried := 0
	for plant: Dictionary in sim.state.home.plants.duplicate():
		if not main._is_ready(plant):
			continue
		var middle := func() -> Vector2: return main.view.unproject_position(main.home.things[int(plant.uid)].global_transform * Vector3(0, PlantModels.height(plant.id, int(plant.stage)) * 0.5, 0))
		var at: Vector2 = middle.call()
		if not in_view(at) or main.hands.thing_at(at) != plant or main.arrange.token_at(at) >= 0:
			continue
		line.position = main.home.tile_middle(Sim.tile_of(plant)) + Vector3(-line._spot(0).x, 0, 0.6)
		await process_frame
		tried += 1
		await tap_at(middle.call())
		await wait(0.3)
		check(not main.close.is_on() and not Named.is_met(sim, "pim"), "a touch on the %s is for the %s" % [plant.id, plant.id])
		await read()
		if sim.has_gift(plant, main.clock.now()):
			main.hud.hush()
			await hold_at(middle.call())
			await touch_button("pick")
		await until(func() -> bool: return not main._is_ready(plant), "it is seen to")
		await wait(1.0)
		main.hud.hush()
	check(tried > 0, "some plant wanted something")
	line.settle(line.middle)
	await wait(1.0)


## The lantern behind the small bubble lit up instead of Pim saying hello, and of two bubbles that overlap the wrong one answered.
func the_paper_is_touched() -> void:
	var line: Crablets = main.home.crablets()
	var pim: Dictionary = main.residents.about().filter(func(a: Dictionary) -> bool: return a.new)[0]
	var at := func() -> Vector2: return main.beckon._spot(pim) + BeckonMarks.MIDDLE + Vector2(7, -6)  # On the paper, not quite in the middle.
	await until(func() -> bool: return main.beckon._here.any(func(e: Dictionary) -> bool: return e.node == pim.node), "her bubble is out")
	pim.up = main.beckon._here.filter(func(e: Dictionary) -> bool: return e.node == pim.node)[0].get("up", 0.0)
	var behind := {}
	for item: Dictionary in sim.state.home.items:
		if main.content.is_ground(item.id) or not behind.is_empty():
			continue
		for i in 200:  # Walked about until her bubble hangs in front of it.
			line.position = main.home.tile_middle(Sim.tile_of(item)) + Vector3((i % 20 - 10) * 0.2 - line._spot(0).x, 0, (i / 20 - 3) * 0.4)
			await process_frame
			var there: Dictionary = main.hands.thing_at(at.call())
			if in_view(at.call()) and there == item and main.hands.gap_to_thing < 6.0:
				behind = there
				break
	check(not behind.is_empty(), "something stands behind it")
	var before := hash(sim.state.home.items)
	touch(at.call(), true)
	await process_frame
	touch(at.call(), false)
	await spoken_to()
	check(main.close.is_on() and hash(sim.state.home.items) == before, "a touch on the bubble in front of the %s is for Pim" % behind.get("id", ""))
	main.hud.close()  # She says it again to whoever comes back.
	await wait(1.0)
	line.settle(line.middle)
	await wait(1.0)


func hello(how: String) -> void:
	await go_to("tuck")
	var said := await read()
	check(said.size() == 3 and said[0].begins_with("Pim ") and said[0].ends_with(Named.chapters("pim")[0].get(how, Named.chapters("pim")[0].says)[0]), "whoever is touched, Pim goes first: %s" % [said])
	check(Named.is_met(sim, "pim") and Residents.unmet(sim) == ["bo", "dilly", "tuck"], "and has said hello")
	await go_to("tuck")
	said = await read()
	check(said.size() == 2 and said[0].begins_with("Tuck ") and said[1].begins_with("Pim "), "Pim speaks for Tuck: %s" % [said])
	for left in 2:  # The line at the top does it as well.
		main.nipper._rethink()
		var row: Array = main.nipper._all.map(main.nipper.row_of).filter(func(r: Dictionary) -> bool: return r.key.begins_with("line_rest"))
		check(row.size() == 1 and row[0].have == 2 + left, "it is on the cloth, with how many have said hello")
		if row.is_empty():
			return
		main.nipper.choose(row[0].key)
		await spoken_to()
		check(not (await read()).is_empty(), "a touch on it is a hello")
	check(Residents.unmet(sim).is_empty(), "all four are met")
	main.nipper._rethink()
	check(main.nipper._all.map(main.nipper.row_of).all(func(r: Dictionary) -> bool: return not r.key.begins_with("line_")), "and Nipper has other things on his mind")


func afterwards() -> void:
	var heard := {}
	for i in 3:
		await wait(1.0)
		main.residents.talk("bo")
		await wait(0.3)
		for l: String in await read():
			heard[l] = true
	check(heard.size() == 3 and Named.step(sim, "bo") == 1, "after that each has something else to say: %s" % [heard.keys()])


## A question of Pim's waits until it is answered, and the place in the line is there until the story has filled it.
func later() -> void:
	var line: Crablets = main.home.crablets()
	var long_ago: float = main.clock.now() - 9.0 * 86400.0
	var pim: Dictionary = sim.state.neighbours.pim
	pim.told = {"met": long_ago, "three": long_ago}
	sim.state.neighbours.dilly.told.petal = long_ago
	main.residents.talk("pim")
	await read()
	check(not pim.told.has("charge"), "closing a question leaves it for another time")
	main.hud.close()
	main.residents.talk("pim")
	for i in 2:
		await wait(0.6)
		await tap_at(Vector2(195, 300))
	await wait(0.6)
	var asked := Named.ready(sim, "pim", main.clock.now())
	main.residents._answer("pim", asked.choice.options[0], asked)
	await read()
	check(Named.chosen(sim, "pim", "charge") == "garden" and pim.told.has("charge"), "an answer is kept")
	var apart := line.one("dilly").position.distance_to(line.one("tuck").position)
	pim.told.place = main.clock.now()
	await wait(2.5)
	check(line.gap() == Vector3.INF and (not line._wide or line.is_marching() or line.one("dilly").position.distance_to(line.one("tuck").position) < apart - 0.2), "in the end nobody is missing")
	pim.told.erase("place")
	pim.told.merge({"charge": long_ago, "sorry": long_ago, "gap": long_ago}, true)
	await wait(0.5)
	check(Named.ready(sim, "pim", main.clock.now()).get("id", "") == "place" and line.gap() == Vector3.INF, "and they have closed up by the time she tells of it")
	for each: String in ["sorry", "gap"]:
		pim.told.erase(each)
