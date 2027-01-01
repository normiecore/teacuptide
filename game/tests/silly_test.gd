extends "res://tests/housemates_test.gd"
## The small silly things that animals and crabs do with what the player has made (play/silly.gd): each begins, is what it says
## it is, ends, and ends at once when somebody touches one of them or puts the thing away. Nothing is ever saved or used up.
## godot --headless --path game --fixed-fps 160 -s res://tests/silly_test.gd

const THINGS := {"pot": "pot", "ball": "beach_ball", "throne": "armchair", "mirror": "mirror", "statue": "crab_statue", "tangle": "knitting_basket"}


func _init() -> void:
	if OS.get_environment("ONLY") == "":
		OS.set_environment("ONLY", ",".join(["crabs_and_things", "a_hat", "a_rug_for_two", "a_warm_pillow", "never_at_a_bad_time", "by_themselves", "indoors", "what_they_always_did", "words_for_all"]))


## A garden with one thing in the middle, two small crabs and the animals beside it, and nothing beginning by itself.
func yard(id: String, more := []) -> void:
	await quiet_home(([[id, 2, 2]] if id else []) + more)
	company()
	crabs(["little", "little"])
	main.silly._next = 9999.0
	main.crabs.helping.stop()
	main.crabs.helping._rest = 9999.0  # What small crabs do about the place is in crab_help_test.
	main.kin._cosy_in = 9999.0
	main.kin._welcomed = true
	await until(func() -> bool: return main.crabs.at_home.pals.size() == 2, "two small crabs are out", 20.0)
	if main.crabs.at_home.games:
		main.crabs.at_home.games.stop()
	stand(Vector2i(4, 5))


func crabs(ages: Array) -> void:
	var from: Array = Homes.full(main.content).crabs.mine
	sim.crabs.data.mine = []
	for i in ages.size():
		var c: Dictionary = from[i].duplicate(true)
		c.merge({"uid": 70 + i, "age": ages[i], "out": true, "name": "Pip" if i == 0 else "Dot", "shared": 0}, true)  # Nobody wants a larger shell: whoever does tries on cups all day, and is then never free.
		c.erase("at")
		sim.crabs.data.mine.append(c)


func pals() -> Array:
	return main.crabs.at_home.pals


## Begins it, again and again if need be, until somebody is in it.
func begin(what: String, secs := 60.0) -> bool:
	var silly: SillyPlay = main.silly
	await until(func() -> bool:
		if silly.now.is_empty():
			silly.start(what)
		return silly.now.get("part", 0) == 1, "somebody is in it: %s" % what, secs)
	if silly.now.get("part", 0) != 1:
		for p: SmallCrabs.Pal in pals():
			print("%s: tile %s, pose %s, stay %s, at work %s, path %s, hop %s, then %s, sent %s, scene %s, perch %s, held %s, seen %s, %.2f m off, wears %s" % [p.c.name, p.tile, p.pose, p.stay, p.at_work, p.path, p.hop, p.then, p.sent.is_valid(), p.scene, p.perch, p.held, p.node.visible, silly._off(p.node.position), Wardrobe.on(sim, CrabPlay.key(p.c))])
	return silly.now.get("part", 0) == 1


## All there was, but not what an animal has brought home or picked up since.
func kept(only := -1) -> String:
	var items: Array = sim.state.home.items.filter(func(t: Dictionary) -> bool: return only < 0 or int(t.uid) < only)
	return JSON.stringify([items, sim.state.home.plants, sim.state.bag if only < 0 else {}, sim.state.wardrobe])


func differs(a: String, b: String) -> Array:
	for i in mini(a.length(), b.length()):
		if a[i] != b[i]:
			return [a.substr(maxi(0, i - 160), 260), b.substr(maxi(0, i - 160), 260)]
	return [a.length(), b.length()]


func nobody_is_in_one(what: String) -> void:
	for one: Variant in pals() + main.kin.out.ones:
		check(one.scene in ["", "try", "bath"] and (one.scene != "" or one.scene_with.is_empty()), "%s: nobody is still in it (%s)" % [what, one.scene])


# --- Cases ------------------------------------------------------------------------------------------------------------


func case_crabs_and_things() -> void:
	for what: String in THINGS:
		await yard(THINGS[what])
		var was := kept()
		if not await begin(what):
			continue
		var p: SmallCrabs.Pal = main.silly.now.pal
		check(p.scene == what, "%s: it says what it is in" % what)
		var secs := 0.0
		while p.scene == what and secs < 60.0:
			await wait(0.5)
			secs += 0.5
		check(secs >= 12.0 and secs < 40.0, "%s: long enough to notice, and then it ends (%.0f s)" % [what, secs])
		nobody_is_in_one(what)
		check(p.nudge == Vector3.ZERO and p.prop == null or p.pose == "try", "%s: it holds nothing any more" % what)
		await until(func() -> bool: return p.perch.is_empty(), "%s: it gets down again" % what, 40.0)
		check(kept() == was, "%s: nothing is changed or used up" % what)
		# A touch ends it at once. Before that, a card that is up holds it there.
		if await begin(what):
			p = main.silly.now.pal
			p.posing = true
			for i in 8:
				await wait(5.0)
				main.travel.touched()  # Or the player goes and sits down on it.
			check(p.scene == what, "%s: it holds on while a card is up" % what)
			p.posing = false
			main.crabs.pet(p)
			await wait(0.1)
			check(p.scene == "", "%s: a touch ends it" % what)
			for i in 6:  # It says something to that, and touches lead on to the end of it.
				await wait(0.6)
				if main.hud.is_open():
					main.hud._outside.call()
			await wait(2.0)
		# The thing goes, and so does this.
		if main.silly.now.is_empty():
			await begin(what)
		if not main.silly.now.is_empty():
			p = main.silly.now.pal
			sim.put_away(main.silly.now.thing)
			main.home.refresh()
			await wait(0.2)
			check(main.silly.now.is_empty() and p.scene == "", "%s: it is over when the thing is put away" % what)
			await wait(4.0)
			check(p.node.position.y < main.home.tile_middle(p.tile).y + 0.1, "%s: and nobody is left in the air" % what)


func hat_for(who: String, id := "straw_hat") -> void:
	var item := Wardrobe._add(sim, id, main.clock.now())
	check(Wardrobe.lend_to(sim, int(item.uid), who), "%s wears a hat" % who)


func case_a_hat() -> void:
	await yard("")
	hat_for(CrabPlay.key(sim.crabs.data.mine[0]), "woolly_hat")
	await wait(1.0)
	stand(pals()[0].tile)
	check(not main.silly.start("hat"), "not at the player's feet, where it would have to make way at once")
	stand(Vector2i(4, 5))
	if await begin("hat"):
		var p: SmallCrabs.Pal = main.silly.now.pal
		check(p.looks.contains("down"), "the hat is down over its eyes")
		await wait(12.0)
		check(p.scene == "hat", "a crab under its hat stays there")
		p.stay = true
		await wait(0.1)
		check(p.scene == "" and not p.looks.contains("down"), "until it is touched, and it is up again")


func case_a_rug_for_two() -> void:
	await cottage([["rug", 2, 2]])
	if await begin("share", 90.0):
		var a: Critters.One = main.silly.now.one
		var b: Critters.One = main.silly.now.other
		check(a.scene == "share" and b.scene == "share" and a.scene_with == [Kin.key(b.own)] and b.scene_with == [Kin.key(a.own)], "both are in it, and each says with whom")
		check(a.asleep and b.asleep, "both asleep")
		var gap := a.node.position.distance_to(b.node.position)
		check(gap > 0.1 and gap < 0.7, "close together (%.2f)" % gap)
		await wait(12.0)
		check(a.scene == "share", "for a while")
		sim.put_away(main.silly.now.thing)
		main.home.refresh()
		await wait(0.3)
		check(a.scene == "" and b.scene == "" and main.silly.now.is_empty(), "over when the rug goes")


func case_a_warm_pillow() -> void:
	await yard("rug")
	var one: Critters.One = main.kin.out.ones[0]
	main.kin._send(one, "cosy", thing("rug"))
	await until(func() -> bool: return one.spot == "nest" and one.asleep and one.flight.is_empty(), "somebody is asleep on the rug", 60.0)
	stand(Vector2i(4, 5))
	var was := kept()
	if await begin("pillow"):
		var p: SmallCrabs.Pal = main.silly.now.pal
		await wait(2.0)
		check(p.scene == "pillow" and p.scene_with == [Kin.key(one.own)] and one.scene == "", "it is in it, with the pillow, who knows nothing")
		var gap := p.node.position.distance_to(one.node.position)
		check(gap > 0.15 and gap < 0.75, "right against it (%.2f)" % gap)
		await wait(8.0)
		main.kin._get_up(one)
		await wait(0.2)
		check(p.scene == "" and p.nudge == Vector3.ZERO, "over when the pillow gets up")
	check(kept() == was, "a pillow: nothing is changed")


func case_never_at_a_bad_time() -> void:
	await yard("beach_ball")
	var silly: SillyPlay = main.silly
	check(silly._is_quiet(), "a quiet moment")
	main.set_mode(main.Mode.WAKING)
	check(not silly._is_quiet(), "not while something else is going on")
	main.set_mode(main.Mode.HOME)
	var at: Vector3 = main.home.things[int(thing("beach_ball").uid)].position
	stand(Vector2i(2, 3))
	check(not silly.start("ball"), "not with something the player is standing at")
	stand(Vector2i(4, 5))
	if await begin("ball"):
		await wait(1.0)
		check(not silly.now.is_empty(), "somebody looking on from there doesn't end it")
		main.walker.go([Vector2i(2, 3)] as Array[Vector2i], false)
		await until(func() -> bool: return not main.walker.is_walking(), "over there", 20.0)
		check(silly.now.is_empty(), "over when the player comes for it (%s, %.2f)" % [main.walker.tile, silly._off(at)])
	stand(Vector2i(4, 5))
	sim.state.home.items = []
	main.home.refresh()
	for what: String in SillyPlay.CRAB.keys() + ["hat", "share", "pillow"]:
		check(not silly.start(what) and silly.now.is_empty(), "nothing to be silly with: %s" % what)


## Left alone in a home with plenty in it, they get up to different things, one at a time, with quiet between.
func case_by_themselves() -> void:
	await yard("beach_ball", [["pot", 1, 1], ["armchair", 5, 1], ["mirror", 1, 4], ["rug", 5, 4]])
	var next := int(sim.state.home.next_uid)
	var was := kept(next)
	main.silly._next = 1.0
	var seen := {}
	var quiet := 0.0
	# Ten minutes, or up to twenty: now and then so few begin in ten that they are only two kinds.
	var secs := 0.0
	while secs < 600.0 or secs < 1200.0 and seen.size() < 3:
		await wait(0.5)
		secs += 0.5
		var scenes: Array = (pals() + main.kin.out.ones).filter(func(o: Variant) -> bool: return o.scene not in ["", "try", "bath"])
		for o: Variant in scenes:
			seen[o.scene] = true
		quiet += 0.5 if scenes.is_empty() else 0.0
		check(scenes.size() <= 2, "one thing at a time")
	check(seen.size() >= 3, "different things in %.0f minutes: %s" % [secs / 60.0, seen.keys()])
	check(quiet > secs / 2.0, "and quiet most of the time (%.0f of %.0f s)" % [quiet, secs])
	check(kept(next) == was, "and the home is as it was: %s" % [differs(was, kept(next))])


## In a cottage, with these in it, two animals and a small crab.
func cottage(what: Array) -> void:
	await quiet_home([["cottage", 1, 1], ["water_bowl", 0, 5]])
	company()
	crabs(["little"])
	await go_in("cottage")
	var r := Content.rect_of(main.rooms.room.level).position
	furnish(what.map(func(each: Array) -> Array: return [each[0], r.x + each[1], r.y + each[2]]))
	main.silly._next = 9999.0
	await until(func() -> bool:
		main.housemates._next = 0.0
		main.housemates._cosy_in = 9999.0
		return mates().size() == 2 and main.housemates.crabs != null and not main.housemates.crabs.pals.is_empty(), "two animals and a small crab are in", 60.0)


func case_indoors() -> void:
	await cottage([["armchair", 3, 0], ["rug", 0, 3]])
	if await begin("throne"):
		check(main.housemates.crabs.pals[0].scene == "throne", "indoors too")
	await go_out()
	await wait(1.0)
	check(main.silly.now.is_empty(), "over on the way out")


func case_what_they_always_did() -> void:
	await yard("")
	var p: SmallCrabs.Pal = pals()[0]
	main.crabs.at_home._take_pose(p, "try", 8.0, "hat")
	await wait(0.2)
	check(p.scene == "try", "trying something on counts")
	main.crabs.at_home.set_pose(p, "", 1.0)
	await wait(0.2)
	check(p.scene == "", "and is over when it is over")


func case_words_for_all() -> void:
	await quiet_home([])
	var moments: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/album.json")).moments
	for what: String in SillyPlay.CRAB.keys() + ["hat", "share", "pillow", "try", "bath"]:
		check(moments.has(what) and moments[what].words.size() >= 2 and moments[what].hint != "", "there are words for %s" % what)
	for of: Dictionary in SillyPlay.CRAB.values():
		for id: String in of.of:
			check(main.content.objects.has(id), "there is such a thing as %s" % id)
	for id: String in SillyPlay.SOFT_HATS:
		check(Wardrobe.garments().has(id), "there is such a hat as %s" % id)
