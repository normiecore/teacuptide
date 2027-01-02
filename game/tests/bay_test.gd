extends "res://tests/home_base.gd"
## The sandbanks out past Long Sand (core/bay.gd): when they can be gone to, the way there on the crab and back, and the shells
## that lie there, by touch (play/bank_shells.gd).
##   scripts/test.py bay


func _init() -> void:
	Story.switch(false)  # About what the story replaced. With it: story_part_N_test.gd.


func play() -> void:
	rest_at("long_sand")
	sim.state.places.get_or_add("long_sand", {"spots": [], "visits": 0, "refills_utc": main.clock.now()}).visits = 2
	await wait(1.0)
	shut()
	rules()
	poses()
	ground()
	room()
	await there()
	await seen()
	await and_back()


## However many of them have grown, and whichever bank today's larger one is given, none stands in another or in the crab.
func room() -> void:
	var seen_from_above := {}
	for n: int in Bay.lying() + [2]:
		for size: int in ([Shell.SIZES.size()] if n == 2 else [1, Raising.BY_THEN, Shell.SIZES.size()]):
			var one := LoneShell.new()
			main.look.stage.add_child(one)
			one.build(main.look, main.content, {"nth": n}.merged({"size": size} if size < Shell.SIZES.size() else {}), [], 0.0)
			var points := PackedVector2Array()
			for s in one.body.mesh.get_surface_count():
				for v: Vector3 in one.body.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
					var at := one.body.transform * v
					points.append(Vector2(at.x, at.z))
			seen_from_above[[n, size]] = Geometry2D.convex_hull(points)
			one.free()
	var lie := []
	for key: Array in seen_from_above:
		for bank: int in (Bay.lying() if key[0] == 2 else [key[0]]):
			var at := Bay.room_for(bank, key[1], key[0] == 2)
			var turned := PackedVector2Array()
			for p: Vector2 in seen_from_above[key]:
				var q: Vector3 = at[0] + Basis(Vector3.UP, at[1]) * Vector3(p.x, 0, p.y)
				turned.append(Vector2(q.x, q.z))
			lie.append([bank, key, turned])
	var was := [sim.state.crab.place, main.ashore.near]  # And the crab, where it rests and on its way in to set somebody down, in whichever shell.
	sim.state.crab.place = Bay.PLACE
	for step in 11:
		main.ashore.near = step / 10.0
		var pose: Array = main.ashore.pose(Bay.crab_pose(Bay.FROM, 1.0))
		var faces := Bay.landing().affine_inverse() * Transform3D(Basis(Vector3.UP, pose[1]), pose[0])
		for n: int in Bay.lying() + [2]:
			var worn := PackedVector2Array()
			for p: Vector2 in seen_from_above[[n, Shell.SIZES.size()]]:
				var q := faces * Vector3(p.x, 0, p.y)
				worn.append(Vector2(q.x, q.z))
			lie.append([0, [n, step], worn])
	sim.state.crab.place = was[0]
	main.ashore.near = was[1]
	for i in lie.size():
		for j in i:
			var crab: Array = lie[i] if lie[i][0] == 0 else []
			var other: Array = lie[j]
			var can_be: bool = lie[i][0] != other[0] and lie[i][1][0] != other[1][0]
			if not crab.is_empty() and other[1][0] == 2:  # The older one has the bank of whichever the crab has on.
				can_be = other[0] == crab[1][0]
			if can_be:
				var both := 0.0
				for piece: PackedVector2Array in Geometry2D.intersect_polygons(lie[i][2], lie[j][2]):
					for k in piece.size():
						both += piece[k].cross(piece[(k + 1) % piece.size()]) * 0.5
				both = absf(both)
				check(both < 2.0, "%s on bank %d and %s on bank %d stand in each other: %.1f" % [lie[i][1], lie[i][0], lie[j][1], lie[j][0], both])


func rest_at(place: String) -> void:
	sim.state.crab.merge({"place": place, "next_place": null, "state": "resting", "walk_started_utc": null}, true)
	sim._choose_heading(main.clock.now())
	var pose: Array = main.crab_pose()
	main.crab.jump_to(pose[0], pose[1])


func by_then(what: Callable, most: float) -> void:
	var t := 0.0
	while not what.call() and t < most:
		await wait(0.5)
		t += 0.5


func tasks() -> Array:
	return Tasks.all(sim, main.words).filter(func(t: Dictionary) -> bool: return t.id == "bay")


func shut() -> void:
	check(not Bay.is_open(sim) and Bay.PLACE not in sim.can_go() and Bay.PLACE not in main.travel.ring(), "nobody can ask for it at first")
	check(not Landmarks.nodes[Bay.PLACE].visible and tasks().is_empty(), "and nothing shows that it is there")
	check(not sim.go_to(Bay.PLACE, main.clock.now()), "nor does the crab go")
	sim.mark_seen(Moving.FOUND)
	check(Bay.is_open(sim), "a home that has an empty shell waiting can go at once")
	sim.state.steps_seen.erase(Moving.FOUND)
	for chapter: String in ["met", "joke", "hand"]:
		Named.tell(sim, "nettle", main.clock.now(), "", Named.chapters("nettle").filter(func(c: Dictionary) -> bool: return c.id == chapter)[0])
	check(Bay.is_open(sim) and Bay.calls(sim), "after that talk with Nettle it is open")


## Alone it never goes there, however long nobody asks, and once there it comes back by itself.
func rules() -> void:
	var now: float = main.clock.now()
	check(Bay.PLACE in sim.can_go() and sim.content.way_to("sounding_caves", Bay.PLACE) != Bay.PLACE and sim.content.way_to("long_sand", Bay.PLACE) == Bay.PLACE, "it lies behind Long Sand from everywhere")
	var own := Sim.new(sim.content, 3)
	own.state = sim.state.duplicate(true)
	for i in 60:
		own._choose_heading(now)
		check(own.state.crab.next_place != Bay.PLACE, "the crab never picks it")
	check(own.go_to(Bay.PLACE, now), "it goes when it is asked")
	own.set_off(now)
	check(own.is_walking() and is_equal_approx(CrabWalk.walk_seconds(own), Bay.FIRST_MINUTES * 60.0), "and the first time it is a short walk")
	check(SaveFile.version_of(own.state) == 11, "an older build leaves a home on its way there alone")
	var copy: Dictionary = SaveFile.decode(SaveFile.encode(own.state))
	check(Mend.home(copy, own.content, now).is_empty() and copy.crab.next_place == Bay.PLACE, "and this one finds nothing to mend in it")
	own.tick(now + 200.0)
	check(own.state.crab.place == Bay.PLACE and not own.is_walking(), "it gets there: %s" % [own.state.crab])
	check(own.state.crab.next_place == Bay.FROM, "from there it can only go back")
	for day in 4:
		own.tick(now + 86400.0 * (day + 1))
	check(own.state.crab.place != Bay.PLACE, "and after some days it has: %s" % own.state.crab.place)
	check(SaveFile.version_of(own.state) < 11, "then any build can open it again")


## It walks there and back without a jump and without turning on the spot.
func poses() -> void:
	for way: Array in [[Bay.FROM, Bay.PLACE], [Bay.PLACE, Bay.FROM]]:
		var was: Array = Island.crab_pose(way[0], way[1], 0.0)
		for i in range(1, 201):
			var at: Array = Island.crab_pose(way[0], way[1], i / 200.0)
			check(at[0].distance_to(was[0]) < 4.0 and absf(wrapf(at[1] - was[1], -PI, PI)) < 0.12, "no jump on the way from %s at %d" % [way[0], i])
			was = at
		var rests: Array = Island.crab_pose(way[1], "", 0.0)
		check(was[0].distance_to(rests[0]) < 0.1 and absf(wrapf(was[1] - rests[1], -PI, PI)) < 0.05, "it ends where it rests at %s" % way[1])


## Everything can be walked to, and nobody stands in a shell.
func ground() -> void:
	var shore: Shore = main.ashore.shores[Bay.PLACE]
	var entry := shore.spot("entry")
	var came := {entry: true}
	var next := [entry]
	while not next.is_empty():
		var t: Vector2i = next.pop_back()
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if not came.has(t + d) and shore.can_walk(t + d) and t + d not in Bay.under():
				came[t + d] = true
				next.append(t + d)
	check(came.size() > 200, "there is ground to walk on: %d" % came.size())
	for n: int in Bay.lying():
		check(came.has(Bay.before(n)), "the %s can be walked up to" % Shell.NEWER[n].name)
		check(main.words.bay.ground.has(str(n)), "and there is a word about its ground")
	for i in Bay.BANKS.size():
		var bank: Array = Bay.BANKS[i]
		var at: Vector3 = bank[0] + Basis(Vector3.UP, bank[1]) * Vector3(0, 0, Bay.BEFORE)
		check(came.has(Shore.tile_under(at.x, at.z)), "so can bank %d" % i)
	for t: Array in Shore.SPOTS.bay.pickups:
		check(came.has(Vector2i(t[0], t[1])), "what lies at %s can be had" % [t])


func there() -> void:
	await by_then(func() -> bool: return sim.seen(Bay.NEWS) and Landmarks.nodes[Bay.PLACE].visible, 6.0)
	check(Landmarks.nodes[Bay.PLACE].visible and sim.seen(Bay.NEWS), "the humps are on the horizon, and somebody says so")
	check(tasks().size() == 1 and not tasks()[0].done and Quests.face(sim, tasks()[0]) == "named:nettle", "it is on the list, from Nettle")
	var was: float = main.view.turn
	main.view.turn = 2.1  # Out to sea, and low enough for the horizon.
	main.view.tilt = -0.25
	await wait(2.5)
	var on: Vector2 = main.view.unproject_position(Landmarks.point(Bay.PLACE, 3.0) + Vector3(20, 0, 0))
	var humps: String = main.travel.place_at(on)
	check(on.y > 0.0 and humps == Bay.PLACE, "the humps answer a touch from the garden: '%s' at %s" % [humps, on])
	main.view.turn = was
	main.view.tilt = 0.0
	check(main.travel.go_to_place(Bay.PLACE), "take me there")
	await by_then(func() -> bool: return sim.is_walking(), 40.0)
	check(sim.is_walking() and sim.state.crab.next_place == Bay.PLACE, "the crab wades out")
	sim.state.crab.walk_started_utc -= 50.0
	await wait(1.0)
	check(main.crab.position.z > Bay.NEAR and main.island._floor == 1 and main.crab.position.x > 20.0, "half way it is out at sea, with the bottom of the bay under it: %s" % main.crab.position)
	sim.state.crab.walk_started_utc -= 50.0
	await by_then(func() -> bool: return not main.crab_is_moving(), 140.0)
	check(sim.state.crab.place == Bay.PLACE, "and gets there")
	if sim.state.crab.place != Bay.PLACE:
		rest_at(Bay.PLACE)
	check(main.crab.position.distance_to(Vector3(-Bay.ALONG, main.crab.position.y, Bay.DOCK)) < 3.0, "it stops in front of the banks: %s" % main.crab.position)
	main.travel.leave()
	await wait(1.0)
	if main.mode != main.Mode.SHORE:
		main.ashore.go_down()
	await by_then(func() -> bool: return main.mode == main.Mode.SHORE and main.bank_shells.all_there() and main.ashore.is_dressed(), 30.0)
	check(main.mode == main.Mode.SHORE and main.shore.place == Bay.PLACE and sim.been_to(Bay.PLACE), "they step ashore")
	check(main.bank_shells.shells.keys() == Bay.lying(), "every shell lies on its bank")


func seen() -> void:
	var n: int = Bay.lying()[0]
	var w: Dictionary = main.words.bay
	var one: LoneShell = main.bank_shells.shells[n]
	var mid: Vector3 = one.global_transform * Vector3(0, 5.0, 2.0)
	var from: Vector3 = mid + (main.view.global_position - mid).normalized() * 30.0
	check(main.bank_shells.tap(from, (mid - from).normalized()), "a touch on a shell is felt")
	check(not main.bank_shells.tap(mid + Vector3(0, 60, 0), Vector3.UP), "and one beside it isn't")
	await by_then(main.hud.is_open, 30.0)
	check(main.hud.is_open() and main.walker.tile == Bay.before(n), "they walk up to it and are told what it is")
	var home := JSON.stringify(sim.state.home)
	pick(w.look)
	await by_then(main.bank_shells.on, 6.0)
	await wait(0.5)
	check(main.bank_shells.on() and main.home.things.keys().all(func(uid: int) -> bool: return main.bank_shells._grown.home.things.has(uid)), "their whole home stands on it")
	check(not main.person.visible and not one.visible and not main.hud.is_open(), "and nothing in front of it")
	check(JSON.stringify(sim.state.home) == home and not Shell.has_moved(sim.state), "nothing has moved")
	main.bank_shells.tapped()
	await wait(1.0)
	check(not main.bank_shells.on() and main.person.visible and one.visible and main.view.shot == main.ashore.shot(), "a touch brings the beach back")
	check(main.hud.is_open(), "with the same page")
	pick(w.not_yet)
	await wait(0.5)
	check(not main.hud.is_open() and tasks()[0].done, "and that is the whole of it")
	await raised(n)


## Up onto it, something planted, watered and dug up, and down again.
func raised(n: int) -> void:
	var w: Dictionary = main.words.bay
	for id: String in main.content.plants.keys().slice(0, 30):  # Enough that the tray can be pulled up.
		sim.state.bag.seeds[id] = 2
	sim.state.bag.seeds.pigface = 3
	main.bank_shells.ask(n)
	await wait(0.3)
	pick(w.climb)
	await wait(1.5)
	var up: Pastime = main.pastimes.now
	check(up != null and up.id == "raise" and main.person.get_parent() == main.bank_shells.shells[n].home, "they climb up onto it")
	if up == null:
		return
	check(main.person.global_position.y > 4.0, "and stand on top: %s" % main.person.global_position)
	var to := Vector2i(1, 2)
	up._tap(main.view.unproject_position(main.bank_shells.shells[n].home.to_global(main.bank_shells.shells[n].home.tile_middle(to))))
	await by_then(func() -> bool: return main.walker.tile == to and not main.walker.is_walking(), 20.0)
	check(main.walker.tile == to, "they walk about on it: %s" % main.walker.tile)
	check(up.next_step().get("say", "") == main.words.wild.plant, "and can plant where they stand")
	await _lay_out_to_plant()
	var cloth: Cloth = main.hud.cloth
	check(cloth.things.any(func(t: Dictionary) -> bool: return t.id == "pigface"), "what can be planted is laid out")
	check(cloth.piles.is_empty(), "without wood and stone, which it doesn't take")
	check(not main.pastimes._button.visible and not main.pastimes._next.visible and not main.pastimes._camera.visible, "and no button lies over it")
	# The tray hears fingers up here as it does anywhere. (In one build it heard none, and nobody could plant.)
	await tap_at(Tray.closer_at(cloth.size.x, cloth.position.y))
	await wait(0.6)
	check(not cloth.open and main.pastimes.now == up, "the round button closes it, and they are still up there")
	await _lay_out_to_plant()
	await tap_at(Vector2(195, 120))
	await wait(0.6)
	check(not cloth.open and main.pastimes.now == up, "and so does a touch on the world")
	await _lay_out_to_plant()
	var low := cloth.position.y
	await drag(Vector2(195, low + 12), Vector2(195, low - 260))
	await wait(0.6)
	check(cloth.open and cloth.position.y < low - 40.0, "it is pulled up: %s, from %s" % [cloth.position.y, low])
	main.hud.cloth.open = false
	await wait(0.6)
	await _lay_out_to_plant()
	var i := cloth.things.find_custom(func(t: Dictionary) -> bool: return t.id == "pigface")
	cloth.slide = clampf((i - 1) * Cloth.each(), 0.0, cloth.widest())
	await wait(0.1)
	await tap_at(cloth.middle_of(i))
	await wait(0.6)
	check(Raising.mine(sim) == n and sim.state.bag.seeds.pigface == 2 and main.bank_shells.shells[n].home.things.size() == 1, "the first plant makes it theirs, and is there to be seen")
	up._tap(main.view.unproject_position(main.bank_shells.shells[n].home.to_global(main.bank_shells.shells[n].home.tile_middle(to))))
	await by_then(func() -> bool: return Raising.plant_on(sim, n, to).has("cared"), 20.0)
	check(Raising.plant_on(sim, n, to).has("cared"), "a touch waters it")
	await wait(0.5)
	check(up.also().get("say", "") == main.words.wild.dig, "and it can be dug up")
	up.back()
	await wait(1.0)
	check(main.mode == main.Mode.SHORE and main.person.get_parent() == main.shore and main.walker.tile == Bay.before(n), "they climb down where they came from")
	# Flowers that have opened bring somebody.
	for x in 4:
		sim.state.bay.at[str(n)][Raising.square(Content.tiles_in(Shell.FIXED)[x * 3])] = {"id": "sea_daisy", "t": main.clock.now() - 9000000.0}
	main.bank_shells.show_plants(n)
	await by_then(func() -> bool: return main.bank_shells.visitors.about != null and main.bank_shells.visitors.about.all_here(), 5.0)
	check(main.bank_shells.visitors.about != null and not main.bank_shells.visitors.about.ones.is_empty() or main.light_now() == "night", "what grows there brings visitors")
	for at: String in sim.state.bay.at[str(n)].keys():
		if sim.state.bay.at[str(n)][at].id == "sea_daisy":
			sim.state.bay.at[str(n)].erase(at)
	main.bank_shells.show_plants(n)
	# The story has gone on since: it grows while they look, and what was planted is still there.
	var small: LoneShell = main.bank_shells.shells[n]
	var on := Story.on
	var story: Variant = sim.state.get("story")
	Story.on = true
	sim.state.story = {"began": {"0": 0.0, "1": 0.0, "2": 0.0}, "ended": {"0": 0.0, "1": 0.0, "2": 0.0}}
	await by_then(main.bank_shells.on, 5.0)
	Story.on = on
	sim.state.story = story
	if story == null:
		sim.state.erase("story")
	check(main.bank_shells.on() and Raising.size(sim) == 2 and main.bank_shells.shells[n] != small, "it grows a size while they look")
	await by_then(func() -> bool: return not main.bank_shells.on(), 10.0)
	check(not main.bank_shells.on() and main.view.shot == main.ashore.shot(), "and then the beach is back")
	check(main.bank_shells.shells[n].home.things.size() == 1 and Raising.plants(sim, n).size() == 1, "with their plant on it")


## As a finger does it.
func _lay_out_to_plant() -> void:
	await by_then(func() -> bool: return main.pastimes._next.modulate.a > 0.9, 5.0)
	await tap_at(main.pastimes._next.position + main.pastimes._next.size * 0.5)
	await wait(1.0)
	check(main.hud.cloth.open, "Plant here opens the tray")


func pick(label: String) -> void:
	for b: Node in main.hud.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and b.text == label:
			b.pressed.emit()
			return
	check(false, "there is an answer '%s'" % label)


func and_back() -> void:
	main.ashore.leave_now()
	main.set_mode(main.Mode.HOME)
	await wait(1.0)
	check(main.travel.go_to_place(Bay.FROM), "back to Long Sand")
	await by_then(func() -> bool: return sim.is_walking(), 40.0)
	check(sim.is_walking() and sim.state.crab.next_place == Bay.FROM, "the crab turns for the island")
	check(Bay.PLACE in sim.can_go() or sim.is_walking(), "and can be asked again")
