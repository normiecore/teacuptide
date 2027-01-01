extends "res://tests/faults.gd"
## Faults once found among the small crabs when something comes in between: a call, another home, a day away, a page.


## A quiet home some weeks in with an open garden and these small crabs, each as [kind, age, days shared]. The things are
## [id, across, along], and `edit` changes the home before it opens.
func calm(crabs := [], items := [], edit := Callable()) -> void:
	var now := GameClock.time()
	var s := Homes.new_home(sim.content)
	s.crab.merge({"name": "Biscuit", "place": "long_sand", "next_place": "river_mouth", "arrived_utc": now - 4.0 * 3600.0, "leaves_utc": now + 20.0 * 3600.0, "rest_until_utc": now - 3600.0, "walks": 9}, true)
	s.merge({"created_utc": now - 20.0 * 86400.0, "last_seen_utc": now - 5.0}, true)
	s.visit = {"started_utc": now - 600.0, "number": 20, "creature_stepped": true, "wonder_rolled": true, "flowers_rolled": true}
	s.steps_seen = Homes.seen_all(sim.content) + ["rested"]
	s.wardrobe.items = s.wardrobe.items.filter(func(g: Dictionary) -> bool: return g.at == "worn")
	s.bag.stored_items = []
	s.home.items = []
	s.home.plants = []
	for i: Array in items:
		s.home.items.append({"id": i[0], "from_place": "long_sand", "skin": null, "uid": int(s.home.next_uid), "tile": [i[1], i[2]], "turn": 0, "placed_utc": now, "placed_at": "long_sand", "memory": null})
		s.home.next_uid = int(s.home.next_uid) + 1
	var mine := []
	var today := Crabs.day_of(now)
	for c: Array in crabs:
		mine.append({"uid": mine.size() + 1, "kind": c[0], "glaze": 0, "name": "", "met_utc": now - 86400.0, "met_at": "long_sand", "age": c[1], "shell": "smooth" if c[1] == "grand" else "", "shared": c[2],
			"last_day": today, "extra_day": today, "out": true, "ready_utc": null, "for_uid": -1})
	s.crabs = Crabs.EMPTY.duplicate(true)
	s.crabs.merge({"mine": mine, "next_uid": mine.size() + 1, "nook_given": true, "helped_visit": 20,
		"waiting": {"long_sand": {"kind": "biscuit", "glaze": 1, "from_utc": now, "met": false, "shell": "shell_smooth"}}}, true)
	if edit.is_valid():
		edit.call(s)
	await open_home(s)


## Nobody goes off to help in between. What small crabs do about the place is in crab_help_test.
func no_jobs() -> void:
	main.crabs.helping.stop()
	main.crabs.helping._rest = 9999.0


func beach() -> void:
	main.ashore.go_down()
	await until(func() -> bool: return main.mode == main.Mode.SHORE and main.crabs.shell != null, "going ashore", 40.0)
	await wait(1.0)


## Walks up to the shell somebody is in.
func at_the_shell() -> void:
	await beach()
	main.walker.go([main.crabs._shell_tile] as Array[Vector2i], true, main.crabs._meet)
	await until(func() -> bool: return main.crabs.busy(), "somebody begins to come out", 30.0)


func pal(i := 0) -> SmallCrabs.Pal:
	return main.crabs.at_home.pals[i]


## Puts one of them down here, with nothing to do for a while.
func still(p: SmallCrabs.Pal, tile: Vector2i) -> void:
	p.path.clear()
	p.perch = {}
	p.hop = {}
	p.tile = tile
	p.node.position = main.home.tile_middle(tile)
	p.wait = 5.0


# --- Cases ------------------------------------------------------------------------------------------------------------


## Coming back after hours, or into another home, just as the claw felt about on the sand was a script fault.
func case_left_as_a_claw_comes_out() -> void:
	for how: String in ["day", "home"]:
		for after: float in [2.05, 2.3]:
			await calm()
			await at_the_shell()
			await until(func() -> bool: return main.crabs.ashore.pals.size() == 1, "somebody is there", 10.0)
			await wait(after - 2.0)
			if how == "day":
				await put_away(5.0)
				main._tick_in = 0.0
			else:
				await calm()
			await wait(2.0)
			check(not main.crabs.busy() and not main.hud.is_open() and main.person.action == "", "%s: it is over" % how)
			check(sim.crabs.mine().is_empty() and sim.crabs.data.book.is_empty(), "%s: and nobody has been met" % how)


## "A big smooth shell, and nobody in it", said in a new home where nobody had picked anything up.
func case_a_shell_is_not_found_in_the_next_home() -> void:
	await calm()
	await beach()
	main.walker.go([main.crabs._spare_tile] as Array[Vector2i], true, main.crabs._take_shell)
	await until(func() -> bool: return main.crabs.spare == null, "the shell is picked up", 30.0)
	check(sim.stored_count("shell_smooth") == 1, "it is in the satchel")
	main.start_again()
	sim = main.sim
	for i in 20:
		await wait(0.1)
		check(main.hud.toast_text() == "", "nothing is said about it: %s" % main.hud.toast_text())


## What was found in the sand was told over a crab that was coming out. The crab's question then took its place, whether it
## had been read or not, and what follows from it never came.
func case_a_find_and_a_small_crab_wait_for_each_other() -> void:
	for first: String in ["find", "crab"]:
		await calm()
		await beach()
		var crabs: CrabPlay = main.crabs
		main.walker.enter(crabs.ashore.free_near(crabs._shell_tile, null, 1), main.shore.at, main.shore.can_walk)
		if first == "find":
			main.ashore._found(Shore.SECRETS[main.shore.place], main.shore)
			await wait(0.1)
			check(main.hud.is_open(), "a find is being told")
			crabs._meet()
			check(not crabs.busy(), "nobody comes out under the words")
		else:
			main.ashore._find(main.shore)
			await wait(0.1)
			crabs._meet()
			await until(func() -> bool: return main.hud.is_open(), "something is asked or told", 30.0)
			check(button("Not now") != null, "the crab comes first")
			check(Shore.SECRETS[main.shore.place] not in sim.state.secrets, "and the find has not been told")
			await press("Not now")
			await until(func() -> bool: return Shore.SECRETS[main.shore.place] in sim.state.secrets, "then it is", 10.0)
			check(main.hud.is_open(), "in words")
		main.hud.close()


## A question that opened while a finger was on a small crab, or on a thing, left it hanging in the air, held by nobody.
func case_nothing_is_lifted_from_under_a_question() -> void:
	await calm([["button", "little", 30]], [["table", 1, 1]])
	for what: String in ["crab", "table"]:
		still(pal(), Vector2i(3, 3))
		await wait(0.3)
		var at := on_screen(pal().middle() if what == "crab" else main.home.things[int(thing("table").uid)].global_position + Vector3(0, 0.3, 0))
		touch(at, true)
		check(main.crabs._pressed != null if what == "crab" else main.hands._press >= 0, "the finger is on the %s" % what)
		main.hud.open_choice("A question?", [["Yes", main.hud.close]])
		await wait(1.0)
		check(not main.hands.busy(), "the %s is not lifted" % what)
		touch(at, false)
		await wait(0.5)
		main.hud.close()
		await wait(0.7)
		check(not main.hands.busy() and not pal().held and not pal().stay, "and it all goes on as before")


## A call that came while a small crab was carried past the nook sent it in there to rest.
func case_a_call_does_not_send_a_crab_to_the_nook() -> void:
	await calm([["button", "little", 30]], [["crab_nook", 1, 1]])
	still(pal(), Vector2i(4, 4))
	await wait(0.3)
	var at := on_screen(pal().middle())
	touch(at, true)
	await until(func() -> bool: return main.hands.busy(), "it is in the hand", 3.0)
	var nook: Vector2 = on_screen(main.home.things[int(thing("crab_nook").uid)].global_position + Vector3(0, 0.3, 0)) + Vector2(0, Hands.ABOVE * 0.8)
	await carry(at, nook)
	await wait(0.5)
	take_fingers_away()
	check(not main.hands.busy() and sim.crabs.mine()[0].out, "it is still out")
	if sim.crabs.mine()[0].out:
		check(pal().tile == Vector2i(4, 4), "back where it was picked up, and not at %s" % pal().tile)
	# Let go of there, it does go in.
	still(pal(), Vector2i(4, 4))
	await wait(0.3)
	at = on_screen(pal().middle())
	touch(at, true)
	await until(func() -> bool: return main.hands.busy(), "it is in the hand again", 3.0)
	await carry(at, nook)
	await wait(0.5)
	touch(nook, false)
	await wait(0.3)
	check(not sim.crabs.mine()[0].out, "and rests in the nook")


## One that was stopped on its way to sleep beside the others slid to them over whatever lay between, right across the garden.
func case_nobody_slides_across_the_garden_to_the_heap() -> void:
	await calm([["button", "little", 30], ["reed", "little", 30], ["berry", "little", 30], ["moss", "little", 30]])
	no_jobs()
	var g: CrabGames = main.crabs.at_home.games
	for i in 4:
		still(pal(i), [Vector2i(0, 0), Vector2i(4, 0), Vector2i(0, 4), Vector2i(4, 4)][i])
	await wait(0.1)
	check(g.begin("heap"), "a heap begins")
	await wait(0.3)
	var stopped: SmallCrabs.Pal = g.players[-1]
	stopped.path.clear()  # As when somebody steps in front of it.
	stopped.next = {}
	for i in 40:
		await wait(0.2)
		for p: SmallCrabs.Pal in main.crabs.at_home.pals:
			var off: Vector3 = p.node.position - main.home.tile_middle(p.tile)
			if p.path.is_empty() and p.hop.is_empty() and Vector2(off.x, off.z).length() > 1.0:
				check(false, "the %s crab lies %.1f from its tile" % [p.c.kind, off.length()])
				return


## What one of them had found for its shell was never shown or told if it was in a game just then.
func case_what_was_found_is_told_after_the_game() -> void:
	await calm([["button", "little", 30], ["reed", "little", 30]])
	no_jobs()
	still(pal(0), Vector2i(1, 3))
	still(pal(1), Vector2i(3, 3))
	await wait(0.2)
	check(main.crabs.at_home.games.begin("noses"), "a game begins")
	sim.crabs.found = {"uid": 1, "what": "button"}
	main.crabs._calm = 9.0
	var told := [false]
	await until(func() -> bool:
		main.nipper._hush = 99.0  # Nobody else has anything to say.
		told[0] = told[0] or main.crabs.at_home.find_pal(1).pose == "admire"
		return told[0] or sim.crabs.found.is_empty(), "it is told", 60.0)
	check(told[0], "it shows what it has found once the game is over")


## Whoever sat on the ground with their legs out had small crabs walk through their feet, round the corner of their tile.
func case_small_crabs_walk_round_the_feet_of_somebody_sitting() -> void:
	await calm([["berry", "grand", 1]])
	main.walker.enter(Vector2i(2, 2), main.home.tile_middle, main.open_at_home)
	main.uses.sit_here(0.0)
	await wait(4.0)
	check(main.person.action == "floor", "they sit on the ground")
	var feet := TriangleMesh.new()
	feet.create_from_faces(solid(main.person.rig, main.person.rig.points()))
	var p := pal()
	still(p, Vector2i(2, 3))
	main.crabs.at_home.face(p, main.home.tile_middle(Vector2i(3, 3)))
	p.node.rotation.y = p.yaw
	main.nipper._place(Vector2i(5, 5))  # Not on the corner that it has to go round by: it gives way to him.
	main.crabs.at_home.go(p, Vector2i(3, 2), {"for": 9.0})
	check(not p.path.is_empty(), "it sets off")
	var through := 0
	while not p.path.is_empty():
		await process_frame
		var tri := solid(p.whole, p.whole.points())
		for i in range(0, tri.size(), 3):
			through += int(not feet.intersect_segment(tri[i], tri[i + 1]).is_empty())
	check(through == 0, "and goes through nobody (%d)" % through)
	check(p.tile == Vector2i(3, 2), "and gets there")


## Its triangles as it stands now, in the world.
func solid(of: MeshInstance3D, points: PackedVector3Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i: int in of.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX]:
		out.append(of.global_transform * points[i])
	return out


## They were all over the garden and under every finger, and nobody knew what the nook was for.
func case_they_keep_to_their_corner() -> void:
	await calm([["button", "little", 30], ["reed", "grown", 30], ["mudpie", "little", 3], ["garden", "little", 0]], [["crab_nook", 1, 1], ["crab_slide", 1, 3], ["sandpit", 3, 0], ["pot", 5, 5]])
	var group: SmallCrabs = main.crabs.at_home
	main.silly._next = INF  # Now and then one is asked into a flower pot for a moment, wherever that is.
	still(pal(0), Vector2i(5, 4))
	for p in group.pals:
		p.wait = 0.1
	await wait(12.0)
	var slid := {}
	var dug := {}
	var strayed := 0
	for i in 120:
		await wait(0.5)
		for p in group.pals:
			if p.perch.get("uid", -1) == int(thing("crab_slide").uid):
				slid[p.c.uid] = true
			if p.perch.get("uid", -1) == int(thing("sandpit").uid):
				dug[p.c.uid] = true
			if p.path.is_empty() and not group.in_corner(p.tile, SmallCrabs.TOYS + 1):  # Up to the far side of a sandpit.
				strayed += 1
		if i == 60 or i == 100:
			await picture("corner")
	check(strayed == 0, "they stay round the nook: %d times out of it" % strayed)
	check(slid.size() > 0, "and use the slide")
	check(dug.size() > 0, "and the sandpit")
	main.crabs.call_all()
	await wait(6.0)
	check(group.pals.any(func(p: SmallCrabs.Pal) -> bool: return Vector2(p.tile - main.walker.tile).length() < 2.5), "they still come when they are called")
	await tap_away_thing("crab_nook")
	for p in group.pals:
		p.wait = 0.1
	await wait(1.0)
	check(group._corner == sim.crabs.corner() and group._corner != SmallCrabs.NOWHERE, "without the nook they find a corner for themselves")


func case_they_find_a_corner_without_the_nook() -> void:
	await calm([["button", "little", 30], ["reed", "grown", 30], ["mudpie", "little", 3], ["garden", "little", 0], ["moss", "little", 3]], [["pot", 5, 5]])
	var group: SmallCrabs = main.crabs.at_home
	main.silly._next = INF
	await wait(12.0)
	var at := sim.crabs.corner()
	check(at != SmallCrabs.NOWHERE and group._corner == at, "a spot of their own: %s" % at)
	var strayed := 0
	for i in 100:
		await wait(0.5)
		var far := group.pals.filter(func(p: SmallCrabs.Pal) -> bool: return p.path.is_empty() and not group.in_corner(p.tile, SmallCrabs.TOYS + 1))
		strayed = maxi(strayed, far.size())
		if i == 50:
			await picture("own_corner")
	check(strayed <= 1, "they keep to it, but for one at a time: %d" % strayed)


func tap_away_thing(id: String) -> void:
	sim.put_away(thing(id))
	main.home.refresh()
	await wait(0.2)


func case_the_nook_is_not_forgotten_in_the_satchel() -> void:
	await calm([["button", "little", 30]], [], func(s: Dictionary) -> void: s.bag.stored_items = [{"id": "crab_nook", "from_place": "", "skin": null}])
	check(not Guide.wants_corner(sim), "one crab is in nobody's way")
	await calm([["button", "little", 30], ["reed", "little", 30]], [], func(s: Dictionary) -> void: s.bag.stored_items = [{"id": "crab_nook", "from_place": "", "skin": null}])
	check(Guide.ideas(sim, main.clock.now()).any(func(i: Dictionary) -> bool: return i.id == "crab_corner"), "with two, Nipper has an idea")
	var tasks := Tasks.open(sim, main.words)
	check(Quests.home(main.words, tasks).get("steps", []).any(func(s: Dictionary) -> bool: return s.of.id == "crab_corner"), "and it stands in the list for the home")
	sim.place_stored("crab_nook", main.free_tile_near(Vector2i(3, 4)), 0, main.clock.now())
	main.home.refresh()
	check(not Guide.ideas(sim, main.clock.now()).any(func(i: Dictionary) -> bool: return i.id == "crab_corner"), "once it is out, that is that")
