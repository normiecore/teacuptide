extends "res://tests/pastime_kit.gd"
## The mark that shows which way to drag: that each quiet thing has one, that making the movement it shows gets somebody
## on, and that it goes quiet for whoever knows. With a folder it keeps a picture of each, moving and still:
##   godot --path game --fixed-fps 30 -s res://tests/hints_test.gd -- FOLDER [cup,shell,string,plug,stones,sand,stars,clouds,mending,knitting,lift]

var hints: Hints


func play() -> void:
	hints = main.hints
	RenderingServer.render_loop_enabled = false  # Only what is kept is drawn. Drawing is most of the time it takes.
	sim.mark_seen("turned")
	light("day")
	if pictures == "":
		await rules()
	if wants("lift"):
		await lift()
	if wants("cup"):
		var cup := pastime("cup")
		await begin("cup", func() -> Vector2: return on_screen(cup._cup.global_transform * Vector3(0, 1.5, 0)))
		await shown("cup", func() -> bool: return cup.goal > 0.0 or cup.low > 0.0)
		await home_again()
	for id: String in ["knitting", "mending"]:
		if wants(id):
			var bench := put("workbench", main.quiet.beside_player("workbench")) if id == "mending" else {}  # A touch on the tray leads there.
			var item := put(id + ("_tray" if id == "mending" else "_basket"), main.quiet.beside_player(id + ("_tray" if id == "mending" else "_basket")))
			await wait(1.5)
			main.view.recentre()
			main.view.cut()
			await wait(1.5)
			await begin(id, func() -> Vector2: return on_screen(main.home.things[int(item.uid)].global_position + Vector3(0, 0.27, 0)))
			await wait(4.0)
			if id == "mending" and pictures == "":
				await at_a_loss()
			await shown(id, func() -> bool: return true)
			await home_again()
			sim.state.home.items.erase(item)  # So that the next one has somewhere to stand.
			sim.state.home.items.erase(bench)
			main.home.refresh()
	if wants("clouds"):
		light("day")
		await sky("clouds")
	if wants("stars"):
		light("night")
		await sky("stars")
		light("day")
	if wants("shell"):
		var shell := pastime("shell")
		await stand_on("long_sand")
		main.walker.enter(shell.STAND, main.shore.at, main.shore.can_walk)
		shell.start()
		await shown("shell", func() -> bool: return shell.goal > 0.0)
		await up_again()
	if wants("sand"):
		var sand := pastime("sand")
		await stand_on("long_sand")
		var wet := func() -> Vector2: return on_screen(sand._sheets["long_sand"].global_transform * sand._on_sand(SandModels.SIZE * Vector2(0.8, 0.9), 0.0))
		await bring(wet)
		for beach: Critters in main.wildlife.ashore.values():  # One standing just there would answer the touch instead.
			beach.clear()
		await begin("sand", wet)
		await shown("sand", func() -> bool: return not sand.kept().get("lines", []).is_empty())
		await up_again()
	if wants("string"):
		var string := pastime("string")
		await stand_on("grass_shoulder")
		main.walker.enter(string.STAND, main.shore.at, main.shore.can_walk)
		string.start()
		await shown("string", func() -> bool: return string.goal > 0.0)
		await up_again()
	if wants("plug"):
		var plug := pastime("plug")
		await stand_on("washing_cove")
		main.walker.enter(plug.STAND, main.shore.at, main.shore.can_walk)
		await wait(1.5)
		await begin("plug", func() -> Vector2: return on_screen(plug._shore.to_global(plug.POOL)))
		await shown("plug", func() -> bool: return plug._want > 0.0 or plug.goal > 0.0)
		await up_again()
	if wants("stones"):
		var stones := pastime("stones")
		var place: String = stones.PLACES.keys()[0]
		await stand_on(place)
		main.walker.enter(stones._tile(place, "stand") + Vector2i(1, -2), main.shore.at, main.shore.can_walk)
		await wait(1.5)
		await begin("stones", func() -> Vector2: return on_screen(stones.heap_at(place)))
		await until(func() -> bool: return not stones.trail().is_empty(), "a stone is in hand")
		await shown("stones", func() -> bool: return stones._doing != "ready" or not stones._flying.is_empty())
		await up_again()


func up_again() -> void:
	main.pastimes.leave()
	main.ashore.leave_now()
	main.set_mode(main.Mode.HOME)
	await process_frame


func home_again() -> void:
	main.pastimes.leave()
	main.set_mode(main.Mode.HOME)
	main.walker.enter(Vector2i(2, 2), main.home.tile_middle, main.open_at_home)
	main.view.recentre()
	main.view.cut()
	await wait(1.0)


func begin(id: String, at: Callable) -> void:
	main.hud.hush()
	await tap_at(at.call())
	await until(func() -> bool: return pastime(id).on, "a touch begins the %s" % id)
	await wait(1.0)


func sky(id: String) -> void:
	main.uses.sit(sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "bench")[0])
	await until(func() -> bool: return main.walker.is_seated() and not main.walker.is_walking(), "sitting down")
	pastime("stars").start()
	await wait(3.0)
	await shown(id, func() -> bool: return true)
	await home_again()


## It comes by itself, following it does what was wanted, and then it stops coming.
func shown(id: String, works: Callable) -> void:
	await until(func() -> bool: return hints.shown == id, "%s: it is shown" % id, 40.0)
	var size := main.get_viewport().get_visible_rect().size as Vector2
	var path: PackedVector2Array = hints._want.path
	for p in path:
		check(Rect2(20, 90, size.x - 40.0, size.y - 170.0).has_point(p), "%s: %s is where a thumb can reach" % [id, p])
	if pictures:
		hints._t = 0.35 + hints._presses() + hints._slides() * 0.6
		await picture(id)
		sim.state.options["still"] = true
		hints._t = 1.0
		await process_frame
		await picture(id + "_still")
		sim.state.options.erase("still")
		return
	if path.size() == 1:
		touch(path[0], true)
		await wait(1.6)
		touch(path[0], false)
	else:
		await stroke(Array(path), 0.25 if id == "stones" else 0.8)
	await process_frame
	check(sim.seen("hand:%s:1" % id), "%s: following it counts" % id)
	await wait(0.6)
	check(works.call(), "%s: and does what was wanted" % id)


## What holds for every one of them, tried on the first look round and on the cup.
func rules() -> void:
	sim.state.steps_seen.erase("turned")
	await wait(1.0)
	check(hints.shown == "", "nothing at once: they may be looking")
	await until(func() -> bool: return hints.shown == "turn", "the way to look round is shown", 40.0)
	touch(Vector2(200, 500), true)
	await wait(0.4)
	check(hints.shown == "", "a finger on the screen takes it away")
	touch(Vector2(200, 500), false)
	await drag(Vector2(110, 500), Vector2(290, 500))
	check(sim.seen("turned"), "looking round")
	check(await quiet_for(12.0), "whoever has looked round is not shown how")

	await home_again()
	var cup := pastime("cup")
	for id in ["hand:cup:1", "hand:cup:2"]:
		sim.mark_seen(id)
	await begin("cup", func() -> Vector2: return on_screen(cup._cup.global_transform * Vector3(0, 1.5, 0)))
	check(await quiet_for(12.0), "whoever knows is left in peace")
	for id in ["hand:cup:1", "hand:cup:2"]:
		sim.state.steps_seen.erase(id)
	await home_again()


## On the mending tray, where a touch does nothing: it stops after a few, and comes back for whoever knew it and forgot.
func at_a_loss() -> void:
	var runs := 0
	var was := ""
	var t := 0.0
	while t < 85.0:
		await process_frame
		t += root.get_process_delta_time()
		runs += int(hints.shown != "" and was == "")
		was = hints.shown
	check(runs > 1 and runs <= hints.IN_ALL, "it gives up after a few: %d" % runs)
	for id in ["hand:mending:1", "hand:mending:2"]:
		sim.mark_seen(id)
	hints._runs.clear()
	check(await quiet_for(15.0), "whoever knows is left in peace")
	await tap_at(Vector2(195, 420))
	await tap_at(Vector2(195, 420))
	await until(func() -> bool: return hints.shown == "mending", "two touches where it wants a drag bring it back", 3.0)
	for id in ["hand:mending:1", "hand:mending:2"]:
		sim.state.steps_seen.erase(id)
	hints._runs.clear()


func quiet_for(seconds: float) -> bool:
	var t := 0.0
	while t < seconds:
		await process_frame
		t += root.get_process_delta_time()
		if hints.shown != "":
			return false
	return true


## Nipper's idea to move something: a thing in the picture, held and then carried.
func lift() -> void:
	main.nipper.idea = {"id": "lift"}
	var want := hints.wanted()
	check(want.get("id", "") == "lift" and want.get("hold", false), "something to lift is pointed at: %s" % want)
	if pictures == "" or want.is_empty():
		return
	await process_frame
	hints._want = want
	hints._clear = 1.0
	for part: Array in [["lift_hold", 0.8], ["lift", 1.9]]:
		hints._t = part[1]
		hints._show()
		await RenderingServer.frame_post_draw
		await picture(part[0])


func picture(what: String) -> void:
	RenderingServer.render_loop_enabled = true
	await process_frame
	await super(what)
	RenderingServer.render_loop_enabled = false
