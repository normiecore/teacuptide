extends "res://tests/faults.gd"
## Plants brought to those with a name (core/brought.gd): the words and spots, and giving one by touch, wrong and right.


## The game without the main story: a new home begins at Long Sand.
func _init() -> void:
	Story.switch(false)


func case_every_word_and_spot() -> void:
	var content: Content = main.content
	check(Brought.all().keys().all(func(id: String) -> bool: return Named.all().has(id) and Brought.SPOTS.has(id)), "everybody who would love one has a name and a spot")
	for who: String in Brought.all():
		var it: Dictionary = Brought.all()[who]
		check(content.plants.has(it.plant), "%s would love a plant that there is" % who)
		check(Deeds.fault(content, it.after) == "", "%s: %s" % [who, Deeds.fault(content, it.after)])
		for line: String in [it.hint] + it.planted + it.later + [it.get("touched", "")] + [Brought._data.wrong.get(who, Brought._data.wrong.any)]:
			check(line.length() <= 110, "fits a bubble: " + line)
	var taken := {}
	for who: String in Brought.SPOTS:
		for spot: Array in Brought.SPOTS[who].values():
			check(taken.get(spot, who) == who, "one each: %s" % [spot])
			taken[spot] = who


## Nobody stands, lies or is picked up where a plant goes, and the way is still open round it.
func case_spots_are_free() -> void:
	for land: String in ["long_sand", "river_mouth", "grass_shoulder", "sounding_caves"]:
		var s := Shore.new()
		root.add_child(s)
		await s.build(main.look, land, 99)
		for part: Shore in s.parts():
			for who: String in Brought.SPOTS:
				for spot: Array in Brought.SPOTS[who].values():
					if spot[0] != part.place:
						continue
					var own: Vector2i = spot[1] - part._origin
					check(part.can_walk(spot[1]), "%s's is on open ground in %s" % [who, part.place])
					for what: String in Shore.SPOTS[part.place]:
						var at: Array = Shore.SPOTS[part.place][what]
						check(own not in (at if at[0] is Array else [at]).map(func(t: Array) -> Vector2i: return Vector2i(t[0], t[1])), "%s's isn't where %s is" % [who, what])
		s.queue_free()


func case_given_and_planted() -> void:
	await open_home(Homes.full(main.content))
	main.light_override = "day"
	sim.state.crab.place = "sounding_caves"
	sim.state.crab.whims = {}
	var pose: Array = main.crab_pose()
	main.crab.jump_to(pose[0], pose[1])
	main.nipper._queue.clear()
	var now: float = main.clock.now()
	Named.of(sim).norris = Named.NEW.duplicate(true)
	Named.of(sim).norris.told = {"met": now}
	Named.of(sim).norris.days = 1
	sim.state.brought = {}
	sim.state.bag.potted = []
	main.ashore.go_down()
	await until(func() -> bool: return main.mode == main.Mode.SHORE, "ashore", 60.0)
	main.walker.enter(Vector2i(4, 11), main.shore.at, main.shore.can_walk)
	await wait(2.0)
	check(not Brought.can_offer(sim, "norris", "sounding_caves"), "with nothing to give there is no question")
	_put_in_satchel("taro")
	_put_in_satchel("coast_rosemary")
	sim.state.bag.potted.append({"id": "banksia", "planted_utc": now, "from_place": "long_sand", "stage": 1, "cared_this_stage": false, "stage_ready_utc": 90.0, "gift_ready_utc": null})
	check(Brought.plants(sim) == ["taro", "coast_rosemary"], "only grown ones can be given")
	check(Named.small_talk(sim, "norris") != Brought.all().norris.hint, "the hint is said where he lives")
	check(Brought.lines(sim, "norris", "sounding_caves") == [Brought.all().norris.hint], "and stands among his other words")
	await _give("taro")
	check(sim.state.brought.is_empty() and MakeSpace.potted(sim, "taro") == 1, "another one is given back")
	await _over()
	await _give("coast_rosemary")
	check(sim.state.brought.has("norris") and MakeSpace.potted(sim, "coast_rosemary") == 0, "the right one is his")
	check(main.hud.toast_text().contains(Brought.all().norris.planted[0]), "he says so: " + main.hud.toast_text())
	check(BroughtPlants.node_of(main.shore, "norris") != null and main.shore.can_walk(Vector2i(1, 12)), "it stands there, and people get by")
	check(Brought.lines(sim, "norris", "sounding_caves").is_empty() and not Brought.is_open(sim, "norris", "sounding_caves"), "no more hints")
	check(Brought.news(sim, "norris", "sounding_caves", now).is_empty() and not Brought.news(sim, "norris", "sounding_caves", now + 90000.0).is_empty(), "a word about it comes after a night")
	await _over()
	main.ashore._say_about("brought:norris", main.shore.to_global(main.shore.at(Vector2i(1, 12))))
	await wait(0.3)
	check(main.hud.toast_text().contains("Norris"), "touched, it says whose it is: " + main.hud.toast_text())
	var home := SaveFile.decode(SaveFile.encode(sim.state))
	check(Mend.home(home, sim.content, GameClock.time()).is_empty() and home.brought.has("norris"), "it is kept")
	sim.state.brought.norris.heard = false
	sim.state.brought.norris.given_utc = now - 90000.0
	Brought.heard(sim, "norris")
	check(Brought.lines(sim, "norris", "sounding_caves") == Brought.all().norris.later, "and he may say it again")
	sim.state.brought = {}
	main.ashore.dress()
	check(BroughtPlants.node_of(main.shore, "norris") == null, "in another home there is none")


func _put_in_satchel(id: String) -> void:
	sim.state.bag.potted.append({"id": id, "planted_utc": main.clock.now(), "from_place": "long_sand", "stage": 2, "cared_this_stage": false, "stage_ready_utc": null, "gift_ready_utc": 90.0})


func _give(id: String) -> void:
	var asks: Array = main.neighbours.bringing.offer({"who": "norris"})
	check(asks.size() == 2 and asks[0] == main.words.wild.bring, "there is a button")
	if asks.is_empty():
		return
	asks[1].call()
	await wait(0.5)
	check(main.hud.cloth.open and main.hud.cloth.things.filter(func(t: Dictionary) -> bool: return t.kind == "potted").size() == Brought.plants(sim).size(), "the plants are laid out")
	check(main.whereabouts.talking_to() == "norris", "he waits meanwhile")
	main.neighbours.bringing.act({"kind": "potted", "id": id})
	await wait(0.4)


func _over() -> void:
	for i in 4:
		main.hud.close()
		await wait(0.4)
	main.hud.hush()
	await wait(0.3)
