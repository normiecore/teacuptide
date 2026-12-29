extends "res://tests/pastime_kit.gd"
## What grows back ashore, by touch, at every landing: a touch takes what is there, what always stands there stays, a
## second touch says that it is still growing, and then it is back for somebody who never left. A bare beach fills again.
##   godot --path game --fixed-fps 30 -s res://tests/patches_test.gd -- FOLDER [river_mouth]


func play() -> void:
	light("day")
	for place: String in ["long_sand", "river_mouth", "grass_shoulder", "sounding_caves", "washing_cove"]:
		if not wants(place):
			continue
		await stand_on(place)
		for there: Critters in main.wildlife.ashore.values():  # A galah in front of one is touched first, as it should be.
			there.clear()
		check(main.shore.patches.size() == Patches.AT[place].size() + Patches.TIDES.get(place, {}).size(), "%s has its patches" % place)
		for id: String in main.shore.patches:
			await one(place, id)
		var pool: Shore = main.shore.inland
		while pool != null:
			if Patches.AT.get(pool.place, {}).has("patch_found"):
				await further(pool)
			pool = pool.inland
		await bare(place)
		main.ashore.leave_now()
		main.set_mode(main.Mode.HOME)
		await wait(0.5)
	if wants("river_mouth"):
		await stand_on("river_mouth")
		await roots(main.shore.inland)


## Stands somewhere beside it from which a touch on it is a touch on nothing else.
func beside(id: String) -> Vector2:
	var tile: Vector2i = main.shore.spot(id)
	check(not main.shore.can_walk(tile), "nobody walks through %s" % id)
	for off: Vector2i in [Vector2i(0, 2), Vector2i(1, 2), Vector2i(-1, 2), Vector2i(2, 1), Vector2i(-2, 1), Vector2i(0, 1), Vector2i(2, 0), Vector2i(-2, 0), Vector2i(2, -2), Vector2i(0, -2)]:
		if not main.shore.can_walk(tile + off):
			continue
		main.walker.enter(tile + off, main.shore.at, main.shore.can_walk)
		main.view.recentre()
		await wait(1.6)
		var at := on_screen(main.shore.patch_middle(id))
		if Rect2(40, 200, 310, 480).has_point(at) and main.screen_gap(main.nipper.head(), at) > 40.0:
			return at
	check(false, "%s can be seen from beside it" % id)
	return Vector2.ZERO


func one(place: String, id: String) -> void:
	for spot: Dictionary in sim.state.places[place].spots:
		spot.taken = true
	sim.state.places[place].refills_utc = main.clock.now() + 9000.0
	for node: Node3D in main.shore.pickup_nodes:
		node.hide()
	var kind: String = main.shore.patches[id].kind
	var bag: Dictionary = sim.state.bag.gifts if sim.content.plants.has(kind) else sim.state.bag.materials
	var had := int(bag.get(kind, 0))
	var gift: Node3D = main.shore.patches[id].gift
	check(gift.visible, "%s at %s is ready" % [id, place])
	var at: Vector2 = await beside(id)
	await picture("%s_%s" % [place, id])
	main.hud.hush()
	await tap_at(at)
	if sim.content.plants.has(kind):  # What grows there is asked about first. Reeds and stones are simply taken.
		await touch_button("pick")
	await until(func() -> bool: return int(bag.get(kind, 0)) > had, "a touch on %s at %s takes some" % [id, place], 8.0)
	await wait(1.0)
	check(not gift.visible and main.shore.patches[id].stem.visible, "and leaves what grows there")
	had = int(bag.get(kind, 0))
	at = await beside(id)
	main.hud.hush()
	await wait(0.4)
	await tap_at(at)
	var said: Dictionary = main.words.steps.patch
	await until(func() -> bool: return main.hud.toast_text() in said.get("boat" if id == "patch_boat" else kind, said.plant), "touched again, %s at %s says it is growing" % [id, place], 16.0)
	check(int(bag.get(kind, 0)) == had, "and gives nothing yet")
	sim.state.places[place].picked[id] = main.clock.now() - 1.0
	await wait(3.0)
	check(gift.visible, "then it is back, without going away")


## What is found further in, reached on foot.
func further(pool: Shore) -> void:
	var kind: String = Patches.AT[pool.place].patch_found
	main.walker.enter(pool.spot("patch_found") + Vector2i(0, 2), main.shore.at, main.shore.can_walk)
	main.view.recentre()
	await wait(1.6)
	await picture("%s_patch_found" % pool.place)
	main.hud.hush()
	sim.state.bag.materials.erase(kind)  # The last place may have had the same.
	await tap_at(on_screen(pool.patch_middle("patch_found")))
	await until(func() -> bool: return int(sim.state.bag.materials.get(kind, 0)) > 0, "a touch on it at %s gives %s" % [pool.place, kind], 8.0)
	check(sim.state.bag.material_sources.get(kind, "") == pool.place, "and it is known where it is from")
	main.walker.enter(main.shore.spot("entry"), main.shore.at, main.shore.can_walk)
	await wait(1.0)


func bare(place: String) -> void:
	check(Guide.left_lying(sim, place) == 0, "nothing lies here")
	sim.state.places[place].refills_utc = main.clock.now() - 1.0
	await wait(3.0)
	check(Guide.left_lying(sim, place) > 4 and main.shore.pickup_nodes.size() == sim.state.places[place].spots.size(), "the sea brings more to %s" % place)


## The wild plant at the Green Pool, with a small shell rocking right behind it. Every touch used to go to the shell.
func roots(pool: Shore) -> void:
	var tile := pool.spot("patch_flower")
	main.crabs._turn_to(pool)
	if main.crabs.shell:
		main.crabs.shell.queue_free()
	main.crabs._here = {"kind": main.crabs.rules.kinds.keys()[0], "glaze": 0, "from_utc": main.clock.now(), "met": false, "shell": ""}
	main.crabs._put_shell(tile + Vector2i(0, -1))
	check(main.crabs.shell != null, "a shell lies behind the taro")
	main.walker.enter(tile + Vector2i(0, 2), main.shore.at, main.shore.can_walk)
	main.view.recentre()
	await wait(1.6)
	await picture("green_pool_patch_flower")
	main.hud.hush()
	var had := int(sim.state.bag.gifts.get("taro", 0))
	await tap_at(on_screen(pool.patch_middle("patch_flower")))
	await touch_button("pick")
	await until(func() -> bool: return int(sim.state.bag.gifts.get("taro", 0)) > had, "a touch on the taro picks its roots, with a shell behind it", 8.0)
	check(not main.crabs._scene, "and nobody is met by accident")
