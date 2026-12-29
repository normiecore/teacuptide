extends "res://tests/uses_test.gd"
## For testing a set of furniture by touch alone. A test extends this, and gives play() to say what is done:
##
##   extends "res://tests/home_base.gd"
##   func play() -> void:
##       put("log_stool", Vector2i(2, 2))
##       await tap_thing("log_stool", Vector3(0, 0.3, 0))
##       await until(func() -> bool: return main.person.action == "sit", "the stool is sat on")
##
## The garden starts empty, with plenty of materials, flowers and dishes in the satchel. Give it a folder after `--`, and a
## real display, to save a picture wherever picture("name") is called.


func _initialize() -> void:
	InsideView.off = true  # inside_test.gd plays the closer view.
	var args := OS.get_cmdline_user_args()
	pictures = args[0] if args.size() else ""
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 7)
	await process_frame
	root.size = Vector2i(390, 844)
	Engine.time_scale = 2.0 if pictures else 12.0
	Engine.max_fps = 0
	main = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://%s_%d.json" % [(get_script() as Script).resource_path.get_file().get_basename(), OS.get_process_id()])
	main.save_file.erase()
	root.add_child(main)
	sim = main.sim
	await until(func() -> bool: return main.mode == main.Mode.WAKING and main._page <= 0.05, "the first scene opens")
	(load("res://tests/shot.gd") as Script).furnish(main)
	for step: String in ["lifted", "turned_one", "picked", "sewed", "cooked", "ate", "gave"]:
		sim.mark_seen(step)
	sim.state.home.items = []
	sim.state.home.plants = []
	sim.state.creatures = {}
	sim.state.bag.materials = {"driftwood": 40, "stone": 40, "fibre": 40}
	sim.state.bag.gifts = {"pigface": 3, "taro": 3, "sea_spinach": 3, "lilly_pilly": 3, "beach_glory": 3}
	main.person.action = ""
	main.crab.drowsy = false
	main.ideas_on = false
	main.nipper.body.visible = false
	main.set_mode(main.Mode.HOME)
	main.walker.enter(Vector2i(5, 5), main.home.tile_middle, main.open_at_home)
	main.home.refresh()
	main.home.show_animals()
	main.dressing.refresh()
	await wait(2.0)
	await play()
	for f in failures:
		printerr("FAILED: " + f)
	print("%s %s" % [(get_script() as Script).resource_path.get_file(), "passed" if failures.is_empty() else "failed"])
	quit(0 if failures.is_empty() else 1)


func play() -> void:
	pass


## Stands a finished thing in the garden.
func put(id: String, tile: Vector2i, turn := 0) -> Dictionary:
	sim.state.bag.stored_items.append({"id": id, "from_place": "long_sand", "skin": null})
	var item := sim.place_stored(id, tile, turn, main.clock.now())
	check(not item.is_empty(), "there is room for %s at %s" % [id, tile])
	main.home.refresh()
	return item


## Goes to another job on whichever page of the workbench is open: its kind first, if another is open, then the job itself.
func tap_job(job: String) -> void:
	var craft: Node = main.furniture.sets.craft
	var on: Control = craft.making if craft.making else craft.cleaning if craft.cleaning else craft.flowers.page
	var row: BenchJobs = on.row
	if job not in row.shown():
		var kind: String = BenchJobs.KINDS.keys().filter(func(k: String) -> bool: return job in BenchJobs.KINDS[k])[0]
		await tap_at(row.kind_box(kind, on.jobs_box()).get_center())
		on = craft.making if craft.making else craft.cleaning if craft.cleaning else craft.flowers.page
		if on == null or craft.making and craft.making.job == job or craft.cleaning and job == "find" or job == "flowers":
			return
	on.row.bring(job, on.jobs_box())
	await tap_at(on.row.box(on.row.ids.find(job), on.jobs_box()).get_center())


func plant(id: String, tile: Vector2i, grown := true) -> Dictionary:
	sim.state.bag.seeds[id] = 1
	var out := sim.plant_seed(id, tile, main.clock.now() - (400000.0 if grown else 0.0))
	check(not out.is_empty(), "there is room for %s at %s" % [id, tile])
	sim.tick(main.clock.now())
	main.home.refresh()
	return out


## Makes one from the satchel by touch: opens "Make", finds its pocket, pulls it out and sets it down near the middle.
func make_by_hand(id: String) -> Dictionary:
	Patterns.learn(sim, id, main.clock.now())
	var before: int = sim.state.home.items.size()
	main.satchel.open("making", id)
	await until(func() -> bool: return main.hud.cloth.out > 0.95, "the cloth rolls out")
	var cloth: Cloth = main.hud.cloth
	var index := cloth.things.find_custom(func(t: Dictionary) -> bool: return t.id == id)
	check(index >= 0, "%s lies in its pocket" % id)
	if index < 0:
		return {}
	for i in 12:
		var x := cloth.middle_of(index).x
		if x > 50.0 and x < 340.0:
			break
		var by := clampf(195.0 - x, -250.0, 250.0)
		await drag(Vector2(195 - by * 0.5, cloth.middle_of(index).y), Vector2(195 + by * 0.5, cloth.middle_of(index).y))
		await until(func() -> bool: return cloth.glide == 0.0, "the cloth stops sliding")
	var at := cloth.middle_of(index)
	touch(at, true)
	await process_frame
	for i in 6:
		slide_to(at - Vector2(0, 10.0 * (i + 1)), at - Vector2(0, 10.0 * i))
		await process_frame
	check(main.hands.busy(), "pulling %s up puts it in the hand" % id)
	await set_down(Vector2(195, 480))
	await until(func() -> bool: return sim.state.home.items.size() > before, "%s is set down" % id)
	if sim.state.home.items.size() == before:
		return {}
	await until(func() -> bool: return not main.chores.busy(), "%s is put together" % id, 40.0)
	return sim.state.home.items[-1]
