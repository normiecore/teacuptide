extends "res://tests/pastime_kit.gd"
## Mending a plate with real strokes: starting, looking away, leaving it half done, coming back to it, finishing it, and
## the next one under its cloth. With a folder: garden, mend, film, dusk, night, still, plates.

const SPOT := Vector2i(3, 4)

var m: Pastime
var tray := {}


func play() -> void:
	m = pastime("mending")
	light("day")
	if pictures == "":
		await old_home()
		await brought()
		await leads_to_the_bench()
		await rules()
		return
	tray = put("mending_tray", SPOT) if sim.can_place("mending_tray", SPOT, 0) else put("mending_tray", main.quiet.beside_player("mending_tray"))
	await wait(1.5)
	RenderingServer.render_loop_enabled = false  # Only what is kept is drawn. Drawing is most of the time it takes.
	if wants("garden"):
		await garden()
	if wants("mend"):
		await mend()
	if wants("film"):
		await short_film()
	for which: String in ["dusk", "night"]:
		if only.has(which):
			await at_light(which)
	if only.has("plates"):
		await all_plates()


## These are mended, and this one lies open on the tray.
func begun(plates: Array, on: String) -> void:
	m.kept().merge({"plates": plates, "on": on, "on_n": plates.size(), "open": true, "at": [], "order": []}, true)


# --- The test ---------------------------------------------------------------------------------------------------------


## A home from before there was any of this, and one that kept nonsense.
func old_home() -> void:
	sim.state.erase("quiet")
	main.pastimes.begin()
	await wait(0.5)
	check(m.kept().plates == [] and m.idea().is_empty(), "an old home opens with nothing mended")
	for odd: Variant in [{"plates": "x", "at": [1, 2], "order": 3, "open": 7}, {"plates": ["heron", "nothing", 4], "at": [[0.1], null], "order": [99, "a"], "open": true}]:
		sim.state.quiet = {"brought": [], "mending": odd}
		main.pastimes.begin()
		await wait(0.2)
		check(m.kept().plates is Array and m.kept().at == [], "odd numbers in a save are left out: %s" % [m.kept()])
	sim.state.quiet = {"brought": []}
	main.pastimes.begin()


## Nipper sets it down beside somebody who sits still, once.
func brought() -> void:
	check(m.brings() == "mending_tray", "it is something he can bring")
	for i in 12:
		var said: String = main.pastimes.bring()
		var got: Array = sim.state.home.items.filter(func(t: Dictionary) -> bool: return t.id == "mending_tray")
		if not got.is_empty():
			tray = got[0]
			check(said != "", "and he says a word about it")
			break
	check(not tray.is_empty(), "the tray stands in the garden")
	if tray.is_empty():
		tray = put("mending_tray", main.quiet.beside_player("mending_tray"))
	await wait(1.0)
	check(m._rack.all(func(p: Variant) -> bool: return p == null) and m._still.visible, "the first broken plate lies ready on it")
	check(not m.idea().is_empty(), "Nipper mentions it when asked")


## A touch on the tray, with no bench, one in the satchel and one at home. Then what stands on it can be had.
func leads_to_the_bench() -> void:
	sim.state.patterns_utc.workbench = 1.0
	var had: Array = sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "workbench")
	for bench: Dictionary in had:
		sim.put_away(bench)
	sim.state.bag.stored_items = sim.state.bag.stored_items.filter(func(i: Dictionary) -> bool: return i.id != "workbench")
	main.home.refresh()
	await wait(0.5)
	main.pastimes.use(tray)
	await wait(0.5)
	check(main.hud.cloth.open and main.satchel.mode == "making" and main.satchel._chosen.contains("workbench"), "without a bench, the satchel opens where one is made: %s" % main.satchel._chosen)
	check(not m.on, "and nobody mends at the tray")
	main.hud.cloth.open = false
	await wait(0.5)
	sim.state.bag.stored_items.append({"id": "workbench", "from_place": "long_sand", "skin": null})
	check(main.plate_finds.no_bench() == main.words.plates.bench_in_bag, "with one in the satchel it says so")
	for y in range(8, -1, -1):
		for x in 8:
			if sim.stored_count("workbench") > 0 and sim.can_place("workbench", Vector2i(x, y), 0):
				sim.place_stored("workbench", Vector2i(x, y), 0, main.clock.now())
	main.home.refresh()
	await wait(0.5)
	check(sim.stored_count("workbench") == 0, "a bench stands")
	var kept: Dictionary = m.kept().duplicate(true)
	begun(["heron", "wave"], "whale_moon")
	main.pastimes.begin()
	await wait(0.5)
	main.pastimes.use(tray)
	await wait(0.2)
	check(main.arrange.is_asking(int(tray.uid)) and main.arrange._ask.offers.map(func(o: Array) -> String: return o[0]) == ["mend", "take"] and not m.on, "with plates on it, a touch only shows what can be done")
	main.arrange._ask.offers[1][1].call()
	await until(func() -> bool: return Plates.at_tray(sim).is_empty(), "the mended ones are taken along")
	check(sim.state.bag.keepsakes.count("plate:heron:0") == 1 and sim.state.bag.keepsakes.count("plate:wave:1") == 1, "each once: %s" % [sim.state.bag.keepsakes])
	for shelf: String in Shelf.ROOMS:
		check(Shelf.fits({"id": shelf}, "plate:heron:0"), "a plate can stand in or on a %s" % shelf)
	for id: String in ["plate:heron:0", "plate:wave:1"]:
		sim.state.bag.keepsakes.erase(id)
	m.kept().clear()
	m.kept().merge(kept)
	main.pastimes.begin()
	await wait(0.5)


func rules() -> void:
	await sit()
	check(m._pieces.size() == 6, "six pieces the first time")
	for i in m._pieces.size():
		check(m._gap(i) > m._break.sizes[i] * 0.5, "piece %d lies clear of its place" % i)
		check(Rect2(20, 100, 350, 640).has_point(screen_of(i)), "piece %d can be reached: %s" % [i, screen_of(i)])
	# A wrong place just lets it lie, and a tap moves nothing.
	var one: int = m._order[0]
	var was: Vector3 = m._goal[one]
	await tap_at(screen_of(one))
	await wait(0.5)
	check(Vector2(m._goal[one].x - was.x, m._goal[one].z - was.z).length() < 0.001, "a tap moves nothing")
	var corner := screen_of(one)
	await stroke([corner, corner + Vector2(0, -60), Vector2(300, 700)], 0.8)
	await wait(0.6)
	check(not m._home[one] and m._goal[one] != was, "put down anywhere, it lies there")
	check(m._at[one].is_equal_approx(m._goal[one]), "and has come to rest")
	# Look away for a minute.
	var lies := str(m._goal)
	await wait(60.0)
	check(m.on and str(m._goal) == lies, "a minute later it is all as it was")
	check(main.quiet.hushes(), "and nobody has said anything")
	await slide_home(one)
	await wait(2.5)
	check(m._home[one] and m._landing.is_empty(), "near its place it settles in")
	check(m.kept().at[one] == null, "and is kept as mended")
	# Released a good way off, but near enough.
	var two: int = m._order[0]
	await stroke([screen_of(two), screen_of(two, true) + Vector2(14, m.ABOVE + 8)], 0.7)
	await wait(2.0)
	check(m._home[two], "a third of a piece off is near enough")
	# Leave half way, with a piece in the hand.
	var three: int = m._order[0]
	var from := screen_of(three)
	await stroke([from, from + Vector2(20, -40), Vector2(90, 640)], 0.6, false)
	await wait(0.4)
	main.pastimes.leave()
	touch(Vector2(90, 640), false)
	await wait(0.5)
	check(not m.on and m._still.visible and not m._plate.visible, "it is a thing in the garden again")
	check(main.mode == main.Mode.HOME, "and the garden is there")
	var kept_as := str(m.kept().at)
	await through_file()
	await wait(0.5)
	check(str(m.kept().at) == kept_as, "all of it is in the save")
	check(m._home[one] and m._home[two] and not m._home[three], "and comes back the same")
	await sit()
	check(str(m.kept().at) == kept_as and m._order.size() == 4, "sitting down again finds it as it was")
	# The leave button, then back again.
	await tap_at(main.pastimes._button.position + main.pastimes._button.size * 0.5)
	await wait(1.0)
	check(not m.on, "the button leaves")
	m.kept().found.append("whale_moon")  # Another has been found meanwhile.
	await sit()
	while not m._order.is_empty() and failures.is_empty():
		await slide_home(m._order[0])
		await wait(0.7)
	await until(func() -> bool: return m.kept().plates == ["crab_tree"], "the first plate is whole")
	check(not m.kept().open, "the next one is still under its cloth")
	await wait(2.0)
	main.pastimes.leave()  # Half way through its turn in the light.
	await wait(0.3)
	check(m._rack[0] != null and m._cloth.visible and not m._plate.visible, "left early, it stands in the rack all the same")
	await through_file()
	await sit()
	check(m.now == m.Now.COVERED, "the cloth waits")
	await wait(30.0)
	check(m.now == m.Now.COVERED, "for as long as anyone likes")
	await tap_at(place_on_screen())
	await until(func() -> bool: return m.now == m.Now.MENDING, "a touch takes the cloth off")
	check(m._pieces.size() >= 7 and m._id() == "whale_moon", "the second plate is another one")
	# Many plates later, in a home from when they began again, broken another way.
	main.pastimes.leave()
	begun(PlateModels.IDS.duplicate(), "crab_tree")
	await through_file()
	await sit()
	check(m._id() == "crab_tree" and m._pieces.size() == Plates.pieces(12), "the one that had come round again is still there")
	check(PlateModels.broken(12, 8).shapes != PlateModels.broken(0, 8).shapes, "broken another way")
	check(m._rack.all(func(p: Variant) -> bool: return p != null), "with four in the rack")
	main.view.still = true  # With less movement nothing flies.
	while not m._order.is_empty() and failures.is_empty():
		await slide_home(m._order[0])
		await wait(0.5)
	await until(func() -> bool: return m.now == m.Now.EMPTY, "it goes on with less movement, too, and that was the last")
	main.view.still = false
	check(m.kept().plates.size() == 13, "thirteen kept")
	main.pastimes.leave()
	for number in range(0, 60):  # Every one of them can be mended.
		var broken := PlateModels.broken(number, m._count(number))
		check(broken.shapes.size() == m._count(number), "plate %d breaks into %d" % [number, m._count(number)])
		var gold := {}
		for seam: Dictionary in broken.seams:
			gold[seam.sides[0]] = true
			gold[seam.sides[1]] = true
		check(gold.size() == broken.shapes.size() and broken.sizes.min() > 0.06, "every piece of plate %d touches gold and is large enough for a thumb" % number)
	# Put away and taken out again.
	var before := str(m.kept())
	sim.put_away(m._thing())
	main.home.refresh()
	await wait(0.5)
	check(m._tray() == null and m.idea().is_empty(), "it can be put away")
	tray = sim.place_stored("mending_tray", main.quiet.beside_player("mending_tray"), 1, main.clock.now())
	main.home.refresh()
	await wait(0.5)
	check(str(m.kept()) == before and m._rack.all(func(p: Variant) -> bool: return p != null), "and stood somewhere else with everything on it")
	await sit()
	check(absf(on_screen(m._base.global_transform * MendingModels.PLACE).x - 195.0) < 25.0, "turned sideways, it is still seen from its front")
	main.pastimes.leave()


# --- Pictures ---------------------------------------------------------------------------------------------------------


func picture(what: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await process_frame
	await super(what)
	RenderingServer.render_loop_enabled = false


func garden() -> void:
	begun(["heron", "octopus_tea", "own_crab", "whale_moon"], "wave")
	main.pastimes.begin()
	await wait(1.5)
	await picture("garden")
	await near("tray", {"yaw": 0.10, "pitch": 0.42, "distance": 3.4, "fov": 38.0, "lift": 0.0})
	await sit()
	main.pastimes.leave()
	await wait(0.5)
	main.hud.hush()
	await near("beside", {"yaw": 0.75, "pitch": 0.35, "distance": 5.0, "fov": 38.0, "lift": 0.0})
	main.walker.enter(Vector2i(2, 2), main.home.tile_middle, main.open_at_home)
	begun([], "crab_tree")
	main.pastimes.begin()
	await wait(0.5)


## The tray from close by.
func near(what: String, from: Dictionary) -> void:
	var node: Node3D = main.home.things[int(tray.uid)]
	main.set_mode(main.Mode.LOOKING)
	main.set_process(false)
	main.view.frame(from)
	main.view.cut()
	for i in 3:
		main.view.follow(1.0, main.crab.yaw(), node.global_position + Vector3(0, 0.45, 0))
		await process_frame
	await picture(what)
	main.set_process(true)
	main.view.shot = "home"
	main.set_mode(main.Mode.HOME)
	await wait(0.5)


func sit() -> void:
	main.view.recentre()
	await wait(1.5)
	main.plate_finds.to_a_bench()
	await until(func() -> bool: return m.on, "at the bench it can be mended")
	await wait(4.0)


func screen_of(i: int, home := false) -> Vector2:
	var at: Vector3 = m._goal[i]
	if home:
		at = Vector3(m._break.middles[i].x, 0, m._break.middles[i].y)
	return place_on_screen(at + Vector3(0, 0.012, 0))


func place_on_screen(off := Vector3.ZERO) -> Vector2:
	return on_screen(m._tray().global_transform * (MendingModels.PLACE + off))


func mend() -> void:
	await sit()
	await picture("start")
	while m.now == m.Now.MENDING and not m._order.is_empty():
		await slide_home(m._order[0])
		await wait(0.8)
		if m._order.size() == 3:
			await wait(1.5)
			await picture("half")
	await wait(3.6)
	await picture("whole")
	await until(func() -> bool: return m.now == m.Now.COVERED, "the next one comes under a cloth")
	await wait(0.5)
	await picture("covered")
	await tap_at(place_on_screen())
	await until(func() -> bool: return m.now == m.Now.MENDING, "it is uncovered")
	await wait(0.3)
	await picture("second")


## The last three pieces of a plate, by somebody's thumb.
func short_film() -> void:
	light(OS.get_environment("LIGHT") if OS.has_environment("LIGHT") else "day")
	m.kept().told = true
	begun(["crab_tree", "octopus_tea", "own_crab", "gulls_teapot", "heron"], "tortoise_town")
	m.kept().at = []
	main.pastimes.begin()
	await wait(0.5)
	await sit()
	var last: Array = m._order.slice(-3)
	m.kept().at = range(m._pieces.size()).map(func(i: int) -> Variant: return [m._goal[i].x, m._goal[i].z] if i in last else null)
	m.kept().order = last
	main.pastimes.leave()
	main.pastimes.begin()
	await wait(0.3)
	m.start()
	await wait(4.0)
	var layer := CanvasLayer.new()
	layer.layer = 90
	root.add_child(layer)
	layer.add_child(thumb)
	thumb.draw.connect(func() -> void:
		thumb.draw_circle(Vector2(0, 9), 25, Color(0.95, 0.78, 0.64, 0.55), true, -1.0, true)
		thumb.draw_circle(Vector2(0, 9), 25, Color(0.45, 0.28, 0.20, 0.75), false, 2.0, true))
	thumb.position = Vector2(300, 860)
	RenderingServer.render_loop_enabled = true
	await process_frame
	film("mending")
	await wait(0.1)
	for i: int in last:
		await reach(screen_of(i), 0.36)
		var from := screen_of(i)
		var to := screen_of(i, true) + Vector2(0, m.ABOVE)
		var side := (to - from).orthogonal() * 0.10
		touch(from, true)
		await wait(0.12)
		var t := 0.0
		var at := from
		while t < 0.95:
			t += root.get_process_delta_time()
			var k := smoothstep(0.0, 1.0, t / 0.95)
			var next := from.lerp(to, k) + side * sin(k * PI)
			slide_to(next, at)
			at = next
			thumb.position = at
			await process_frame
		touch(at, false)
		await wait(0.12)
	reach(Vector2(330, 880), 0.7)
	await until(func() -> bool: return m.now == m.Now.COMING, "it goes into the rack")
	await wait(0.35)
	cut()
	RenderingServer.render_loop_enabled = false
	thumb.visible = false


var thumb := Node2D.new()


## The thumb goes over to somewhere, off the glass.
func reach(to: Vector2, seconds: float) -> void:
	var from := thumb.position
	var t := 0.0
	while t < seconds:
		t += root.get_process_delta_time()
		thumb.position = from.lerp(to, smoothstep(0.0, 1.0, t / seconds))
		await process_frame


func at_light(which: String) -> void:
	light(which)
	begun(["heron", "octopus_tea", "own_crab", "whale_moon"], "wave")
	m.kept().at = []
	main.pastimes.begin()
	await wait(2.0)
	await picture("garden_" + which)
	if not m.on:
		await sit()
	for i in 4:
		await slide_home(m._order[0])
		await wait(0.8)
	await wait(1.5)
	await picture(which)
	main.pastimes.leave()
	await wait(1.0)


func all_plates() -> void:
	for i in 12:
		main.pastimes.leave()
		begun(PlateModels.IDS.slice(0, i), PlateModels.IDS[i])
		m.kept().at = []
		main.pastimes.begin()
		await wait(0.5)
		if i == 0:
			await sit()
		else:
			m.start()
			await wait(2.0)
		await picture("p%02d" % i)


func slide_home(i: int, seconds := 0.8) -> void:
	var from := screen_of(i)
	var to := screen_of(i, true) + Vector2(0, m.ABOVE)
	await stroke([from, from.lerp(to, 0.5) + Vector2(10, 14), to], seconds)
