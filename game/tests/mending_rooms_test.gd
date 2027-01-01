extends "res://tests/pastime_kit.gd"
## A broken plate can be mended at any workbench: out in the garden, in a hut and in a cottage, upstairs too. Wherever the
## player is, "Mend it" in the satchel leads to the one they have, and nobody who has one is told to make one.
##   scripts/test.py mending_rooms      With a folder: a picture of each.

const PLATE := "whale_moon"

var m: Pastime


func play() -> void:
	m = pastime("mending")
	light("day")
	sim.state.patterns_utc.workbench = 1.0
	for part: Callable in [in_the_garden, behind_a_door.bind("hut"), behind_a_door.bind("cottage"), upstairs, in_a_packed_house]:
		if wants(part.get_method()):
			await bare()
			await part.call()


## A garden with nothing in it, and one broken plate in the satchel.
func bare() -> void:
	if main.rooms.on():
		main.rooms.out_now()
		await wait(1.0)
	main.hud.cloth.open = false
	sim.state.home.items = []
	sim.state.home.plants = []
	sim.state.home.terraces = ["terrace_1", "terrace_2"]
	sim.state.rooms = {}
	Rooms.ensure(sim)
	sim.state.bag.stored_items = []
	sim.state.quiet = {"brought": [], "mending": {"plates": [], "found": [PLATE], "on": PLATE, "on_n": 0, "open": true, "at": [], "order": []}}
	main.home.refresh()
	main.pastimes.begin()
	await wait(0.5)
	check(Plates.any_to_mend(sim), "there is one to mend")


func house(id: String) -> Dictionary:
	sim.state.bag.stored_items.append({"id": id, "from_place": "sea", "skin": null})
	for y in 8:
		for x in 8:
			if sim.stored_count(id) > 0 and sim.can_place(id, Vector2i(x, y), 0):
				sim.place_stored(id, Vector2i(x, y), 0, main.clock.now())
	check(sim.stored_count(id) == 0, "the %s stands" % id)
	main.home.refresh()
	return sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == id)[0]


## A workbench somewhere in a room, with its back to a wall or not.
func bench_in(n: int) -> void:
	var was := Rooms.step_out(sim)
	Rooms.enter(sim, n)
	sim.state.bag.stored_items.append({"id": "workbench", "from_place": "sea", "skin": null})
	var rect := Content.rect_of(sim.state.home.terraces[0])
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			if sim.stored_count("workbench") > 0 and sim.can_place("workbench", Vector2i(x, y), 0):
				sim.place_stored("workbench", Vector2i(x, y), 0, main.clock.now())
	Rooms.leave(sim)
	Rooms.step_in(sim, was)
	check(sim.stored_count("workbench") == 0, "the bench stands in room %d" % n)


func bench() -> Dictionary:
	return main.furniture.sets.craft.flowers.bench()


## From the satchel, as a touch on "Mend it" does. Then the plate lies there to be mended and one piece is slid home.
func mends(where: String) -> void:
	check(main.plate_finds.can_be_mended(), "the satchel offers to mend it, %s" % where)
	main.plate_finds.to_mend()
	await until(func() -> bool: return m.on, "it is at the bench, %s" % where, 30.0)
	if not m.on:
		return
	check(not main.hud.cloth.open and "make one" not in main.hud.toast_text(), "nobody is told to make one: %s" % main.hud.toast_text())
	await wait(4.0)
	await picture("mend_%s" % where.replace(" ", "_"))
	check(m._pieces.size() == 6, "six pieces lie there")
	var tray: Transform3D = m._tray().global_transform
	for i in m._pieces.size():
		var at := on_screen(tray * (MendingModels.PLACE + m._goal[i]))
		check(Rect2(20, 90, 350, 660).has_point(at), "piece %d can be reached, %s: %s" % [i, where, at])
	var one: int = m._order[0]
	var to := Vector3(m._break.middles[one].x, 0, m._break.middles[one].y)
	await stroke([on_screen(tray * (MendingModels.PLACE + m._goal[one])), on_screen(tray * (MendingModels.PLACE + to)) + Vector2(0, m.ABOVE)], 1.2)
	await wait(1.0)
	check(m._home[one], "a piece slides into its place, %s" % where)
	m.leave()
	await wait(2.0)
	check(not m.on and main.mode == main.Mode.HOME, "and they can stop, %s" % where)
	check("plate" in main.furniture.sets.craft._jobs(bench()), "the bench itself has it among its jobs, %s" % where)


func in_the_garden() -> void:
	put("workbench", Vector2i(3, 3))
	await mends("in the garden")
	var hut := house("hut")
	check(main.rooms.enter(hut), "into the hut")
	await until(func() -> bool: return main.rooms.on() and main.mode == main.Mode.HOME, "they are in the hut")
	await wait(1.0)
	await mends("from a room, out to the garden")
	check(not main.rooms.on(), "they came out for it")


func behind_a_door(id: String) -> void:
	var it := house(id)
	bench_in(Rooms.number_of(sim, it))
	await mends("in a %s" % id)
	check(main.rooms.on(), "they are in the %s" % id)
	await mends("already in a %s" % id)
	# The tray in the garden leads there too.
	main.rooms.out_now()
	await wait(1.0)
	var tray := put("mending_tray", main.quiet.beside_player("mending_tray"))
	check(main.pastimes.use(tray), "a touch on the tray")
	await until(func() -> bool: return m.on, "leads through the door of the %s" % id, 30.0)
	m.leave()
	await wait(1.5)


func upstairs() -> void:
	var it := house("cottage")
	it.built = Loft.ROOF
	var n := Rooms.number_of(sim, it)
	Rooms.ensure(sim)
	check(Loft.has_loft(sim, it), "the cottage has an upstairs")
	main.home.refresh()
	bench_in(Loft.above(n))
	await mends("upstairs")
	check(main.rooms.is_upstairs(), "they climbed the stairs")


func in_a_packed_house() -> void:
	var it := house("hut")
	bench_in(Rooms.number_of(sim, it))
	sim.put_away(it)
	main.home.refresh()
	main.plate_finds.to_mend()
	await wait(1.0)
	check(main.hud.cloth.open and "hut" in main.hud.toast_text(), "it says that the bench is in the hut in the satchel: %s" % main.hud.toast_text())
