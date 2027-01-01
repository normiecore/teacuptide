extends "res://tests/pastime_kit.gd"
## The dunes behind Long Sand: the way in, and their four looks. What is done there is in beds_test.gd.

var behind: Shore


## The game without the main story: the way in is open from the start, as in every home from before the story.
func _init() -> void:
	Story.switch(false)


func play() -> void:
	if wants("save"):
		the_save()
	light("day")
	await stand_on("long_sand")
	behind = main.shore.inland
	check(behind != null and behind.place == "dunes", "the dunes lie behind Long Sand")
	if behind == null:
		return
	if wants("data"):
		the_place()
	if wants("walk"):
		await the_way_in()
	if wants("looks"):
		await the_looks()
	if wants("beds"):
		await the_beds()
		await between_them()


## A home from before there were dunes opens, and gets an empty record of them.
func the_save() -> void:
	var old := Sim.new(Content.new())
	old.state.erase("revive")
	check(Revive.step(old, "dunes") == 0 and Revive.planted(old, "dunes").is_empty() and not old.state.has("revive"), "an old home starts at bare sand, and looking changes nothing")
	Revive.set_step(old, "dunes", 2, 50.0)
	check(Revive.step(old, "dunes") == 2 and old.state.revive.dunes.since_utc == 50.0, "it is written down when a step is reached")
	Revive.set_step(old, "dunes", 1, 60.0)
	check(Revive.step(old, "dunes") == 2, "and it never goes back")
	Revive.set_step(old, "dunes", 9, 70.0)
	check(Revive.step(old, "dunes") == Revive.LAST, "or past the last")
	Revive.plant(old, "dunes", "plot_1", "pigface", 0.0)
	var there: Dictionary = Revive.planted(old, "dunes").plot_1
	check(Revive.stage(old, there, 60.0) == 0 and Revive.stage(old, there, 2.5 * 3600.0) == 1 and Revive.stage(old, there, 4.5 * 3600.0) == 2, "what is planted grows in its own time")
	var again: Dictionary = JSON.parse_string(JSON.stringify(old.state.revive))
	old.state.revive = again
	check(Revive.step(old, "dunes") == 3 and Revive.planted(old, "dunes").plot_1.id == "pigface", "and it comes back from the save as it was")


## What tests/data_test.gd asks of every place that is open.
func the_place() -> void:
	var place: Dictionary = main.content.places.dunes
	check(main.words.arrive.has("dunes") and main.words.nipper.has("dunes") and CrabBook.FAR.has("dunes"), "it is announced")
	check(main.words.guide.has("dunes") and main.words.guide.has("dunes_home") and main.words.home.stuff_where.has("dunes"), "Nipper knows the way")
	var lying: int = place.get("later", []).size()
	for what: String in place.spots:
		lying += int(place.spots[what])
	check(lying <= Shore.SPOTS.dunes.pickups.size(), "there is room for the %d things that lie there" % lying)
	var taken := {}
	for what: String in Shore.SPOTS.dunes:
		for t: Array in (Shore.SPOTS.dunes.pickups if what == "pickups" else [Shore.SPOTS.dunes[what]]):
			check(not taken.has(t), "%s has a tile of its own" % what)
			taken[t] = true
			if what not in Dunes.PLOTS:
				check(what.begins_with("patch_") or behind.can_walk(Vector2i(t[0], t[1] - Shore.SIZE)), "%s at %s can be stood on" % [what, t])
	for s: Array in Dunes.SOLID:
		check(main.words.steps.look_at.has(s[2]), "there is a word about a %s" % s[2])
		check(not taken.has([s[0], s[1]]), "nothing is put down inside the %s" % s[2])
	for x in Shore.SIZE:
		check(absf(Shore.tile_height("long_sand", Vector2i(x, 0)) - Shore.tile_height("dunes", Vector2i(x, -1))) < 0.4, "the sand carries on at column %d" % x)
	check(sim.seen("made") and Guide.ideas(sim, main.clock.now()).size() > 0, "there are ideas on the beach")


func the_way_in() -> void:
	var way: Array = main.walker.find_path(main.walker.tile, {Vector2i(7, -4): true})
	check(not way.is_empty(), "there is a way in from the beach")
	for id: String in Dunes.PLOTS:
		var bed := behind.spot(id)
		check([Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)].any(func(d: Vector2i) -> bool: return main.shore.can_walk(bed + d)), "somebody can stand beside %s" % id)
	var gone := 0
	for y in range(-Shore.SIZE, 0):
		for x in Shore.SIZE:
			gone += int(main.shore.is_cut_off(Vector2i(x, y)))
	check(gone == 0, "all of it can be reached on foot, but for %d tiles" % gone)
	for to: Vector2i in [Vector2i(7, 3), Vector2i(7, 0), Vector2i(7, -3)]:  # By touching the ground, as a player would.
		var there := func() -> Vector2: return on_screen(main.shore.transform * main.shore.at(to))
		for i in 4:
			if main.walker.tile.distance_to(to) < 1.5:
				break
			await bring(there)
			await tap_at(there.call())
			await until(func() -> bool: return not main.walker.is_walking(), "walking to %s" % to, 25.0)
			await wait(1.5)
			await meet_on_the_way()
	check(sim.here() == "dunes", "they walk in, and got to %s" % main.walker.tile)
	await until(func() -> bool: return not main.walker.is_walking(), "and stop inside", 20.0)
	check(sim.been_to("dunes") and main.view.shot == "dunes", "the view comes round")
	await picture("in")
	main.walker.go([Vector2i(7, 6)] as Array[Vector2i], false)
	await until(func() -> bool: return sim.here() == "long_sand", "and they walk out again", 20.0)


func shown() -> Array:
	return behind.extras.sheets.filter(func(s: Array) -> bool: return s[2].visible)


func the_looks() -> void:
	main.walker.enter(Vector2i(7, -3), main.shore.at, main.shore.can_walk)
	await wait(1.0)
	for step in 4:
		Revive.set_step(sim, "dunes", step, main.clock.now())
		behind.show_revive(sim, main.clock.now(), step == 3)
		if step == 3:
			await wait(Dunes.SLOW * 0.5)
			check(shown().size() > 3, "the old look goes while the new one comes")
			await wait(Dunes.SLOW)
		await wait(0.3)
		check(shown().all(func(s: Array) -> bool: return step >= s[0] and step <= s[1]) and not shown().is_empty(), "step %d shows its own look: %d sheets" % [step, shown().size()])
		check(is_equal_approx(main.look.ground.get_shader_parameter("turf"), float(step)), "and the ground is as green as it should be at step %d" % step)
		var seats := Haunts.of(behind)
		for s: Dictionary in seats:
			var up: float = s.at.y - behind.floor_at(s.at.x, s.at.z)
			check(up > 0.05 and up < 1.4, "the %s seat is %.2f over the ground" % [s.kind, up])
		check(Wildlife.room(sim, "dunes") == step, "small lives come as it grows")
		check(seats.any(func(s: Dictionary) -> bool: return s.kind == "flowers") == (step >= 2), "and flowers with them at step %d" % step)
		await picture("step_%d" % step)
	var before := shown()
	main.ashore.dress()
	check(shown() == before, "coming back finds it as it was")


func the_beds() -> void:
	var now: float = main.clock.now()
	for i in Dunes.PLOTS.size():
		Revive.plant(sim, "dunes", Dunes.PLOTS[i], sim.content.plants.keys()[i], now)
	behind.show_revive(sim, now)
	var small: Array = behind.extras.beds.values().map(func(b: Array) -> Variant: return b[1])
	check(small.all(func(n: Variant) -> bool: return n is Node3D), "every bed shows what was planted")
	behind.show_revive(sim, now + 90.0 * 86400.0)
	check(behind.extras.beds.values().all(func(b: Array) -> bool: return b[0].ends_with(" 2 1") and b[1] not in small), "and what has grown since")
	await wait(0.5)
	await picture("beds")


## The six old hollows are walked between as the rows of the field are, full or empty, and nobody goes through a plant.
func between_them() -> void:
	for full: bool in [true, false]:
		if not full:
			sim.state.revive.dunes.planted = {}
		behind.show_revive(sim, main.clock.now() + 90.0 * 86400.0)
		for id: String in Dunes.PLOTS:
			var bed := behind.spot(id)
			check(main.shore.can_walk(bed), "%s is no wall, %s" % [id, "planted" if full else "empty"])
			for way: Vector2i in [Vector2i(0, 1), Vector2i(1, 0)]:
				if not main.shore.can_walk(bed - way) or not main.shore.can_walk(bed + way):
					continue
				main.walker.enter(bed - way, main.shore.at, main.shore.can_walk)
				await wait(0.1)
				main.walker.go([bed + way] as Array[Vector2i], false)
				var walked := [main.walker.tile]
				var least := INF
				while main.walker.is_walking():
					await process_frame
					if main.walker.tile != walked[-1]:
						walked.append(main.walker.tile)
					var off: Vector3 = main.person.position - main.shore.at(bed)
					least = minf(least, Vector2(off.x, off.z).length())
				check(main.walker.tile == bed + way and walked.size() <= 5, "a few steps past %s: %s" % [id, walked])
				check(not full or least > 0.2, "beside the plant and not through it, %s: %.2f" % [id, least])
