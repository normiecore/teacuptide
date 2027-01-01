extends "res://tests/home_base.gd"
## More ground at home: old crust comes off, and the giant crab grows on the side that is picked, one terrace at a time, nothing that stood at home moves for it, every new square can be
## walked to and used, the shell clears the beaches, and only a home that lives on the new ground needs this build.
##   scripts/test.py grown

const RoomRound := preload("res://tests/grown_room.gd")
const CLEAR := -0.5  ## Metres. No ground under the shell is higher than this.


## The game without the main story: the ground as it came before each part of the story brought some.
func _init() -> void:
	Story.switch(false)


func play() -> void:
	crust_comes_off()
	one_at_a_time()
	has_its_turn()
	old_homes_stay()
	what_needs_this_build()
	more_house()
	clears_the_beaches()
	keeps_its_way()
	await by_hand()
	await by_touch()
	await reached()


func fresh() -> Sim:
	var out := Sim.new(sim.content, 3)
	out.start_new(main.clock.now() - 9000000.0)
	return out


const SHORES := ["long_sand", "river_mouth", "grass_shoulder", "sounding_caves", "washing_cove"]


func see(it: Sim, beaches: int) -> void:
	for place: String in SHORES.slice(0, beaches):
		it.state.places.get_or_add(place, {"spots": [], "visits": 0, "refills_utc": 0.0}).visits = 1


## Two terraces under old crust, by going places and one touch each. An empty garden opens as far as a full one.
func crust_comes_off() -> void:
	var it := fresh()
	var now: float = main.clock.now()
	it.state.places = {}
	for i in 60:
		it.state.home.items.append({"id": "flat_stone", "tile": [i % 6, i % 6], "turn": 0, "uid": 1000 + i, "from_place": "long_sand", "skin": null})
	it.tick(now)
	check(it.state.home.terraces == ["terrace_1"] and not OldCrust.clear(it, "terrace_2", now), "a full garden opens nothing")
	check(Guide.more_room(it).id == "terrace" and Guide.more_room(it).need == 1 and Guide.more_room(it).where != "", "and hears what does")
	it.state.home.items = []
	for i in 2:
		var id: String = ["terrace_2", "terrace_3"][i]
		see(it, i + 1)
		it.tick(now)
		check(id not in it.state.home.terraces and OldCrust.is_loose(it, id) and Guide.more_room(it).is_empty(), "%s: loose, and it waits for a touch" % id)
		check(not OldCrust.is_loose(it, "terrace_1") and not OldCrust.is_loose(it, ""), "nothing else is")
		check(OldCrust.clear(it, id, now) and it.state.home.terraces[-1] == id and not OldCrust.clear(it, id, now), "%s: and comes off once" % id)
	check(OldCrust.next(it) == "" and Guide.more_room(it).id == "more_shell", "from there on it is shell that grows")


## Five ledges, the side of each picked, in a garden with nothing in it.
func one_at_a_time() -> void:
	var it := bare()
	var now: float = main.clock.now()
	var order := ["terrace_5", "terrace_8", "terrace_4", "terrace_6", "terrace_7"]
	it.state.crab.walks = 1
	Ledge.step(it, now, true)
	check(not Ledge.is_budding(it.state) and Guide.more_room(it).have == 2 and Guide.more_room(it).need == 3, "two beaches are not enough")
	for i in 5:
		var id: String = order[i]
		see(it, 3 + i)
		if i > 0:
			Ledge.step(it, now, true)
			check(not Ledge.is_budding(it.state), "the next waits until it has walked again")
			check(Guide.more_room(it).need == 0, "and that is all it waits for")
			it.state.crab.walks += 1
		Ledge.step(it, now, false)
		check(not Ledge.is_budding(it.state), "%s: nothing comes while the crab rests and somebody looks" % id)
		it.state.crab.state = "walking"
		Ledge.step(it, now, false)
		it.state.crab.state = "resting"
		var sides := Ledge.sides(it)
		check(Ledge.is_budding(it.state) and Ledge.at(it.state) == "" and id in sides, "%s is among the sides: %s" % [id, sides])
		check(Grown.amount(it.state.home.terraces, it.state, now) == Grown.stage(it.state.home.terraces), "the shell is as it was until then")
		check(Guide.more_room(it).is_empty(), "nobody is told of what is there")
		check(not Ledge.choose(it, "terrace_2", now) and not Ledge.choose(it, "", now), "only a side there is")
		check(Ledge.choose(it, id, now) and not Ledge.is_budding(it.state) and Ledge.at(it.state) == id, "%s: this one" % id)
		check(Ledge.extent(it.state, now) == 0.0 and Ledge.extent(it.state, now + Ledge.GROWS) == 1.0, "%s grows from nothing" % id)
		it.state.crab.walks += 1
		Ledge.step(it, now + 1e6, true)
		check(Ledge.at(it.state) == id and not Ledge.is_budding(it.state) and it.state.home.terraces.size() == 3 + i, "%s: it stays bare for as long as they like, and no other comes" % id)
		it.state.bag.materials = {}
		check(not Ledge.can_give(it) and Ledge.give(it, now).is_empty(), "%s: nothing is laid out of nothing" % id)
		var takes := Ledge.price(it)
		check(takes == sim.content.rules.ledges[i].wants, "what it takes goes by how many there were")
		var one: String = takes.keys()[0]
		it.state.bag.materials = {one: 3}
		var went := Ledge.give(it, now)
		check(went == {one: 3} and int(it.state.bag.materials[one]) == 0 and Ledge.share(it) > 0.0, "%s: a few go in" % id)
		Ledge.take_back(it, went)
		check(int(it.state.bag.materials[one]) == 3 and Ledge.share(it) == 0.0, "%s: and come out" % id)
		it.state.bag.materials = takes.duplicate()
		Ledge.give(it, now)
		check(it.state.home.terraces[-1] == id and it.state.bag.materials.values().all(func(n: Variant) -> bool: return int(n) == 0), "%s: with the last of it there is garden" % id)
		check(Ledge.at(it.state) == "", "%s: and no ledge" % id)
		now += 100000.0
	it.state.crab.walks += 1
	Ledge.step(it, now + 1e6, true)
	check(Ledge.at(it.state) == "" and not Ledge.is_budding(it.state) and it.state.home.terraces.size() == 8 and Guide.more_room(it).is_empty(), "and then there is no more")
	it = bare()
	see(it, 5)
	it.state.crab.walks = 1
	Unfold.came(it, now)
	Ledge.step(it, now + 1.0, true)
	check(not Ledge.is_budding(it.state), "nothing comes on top of something else that is new")
	it.state.unfold.last_utc = null
	it.state.home.terraces = ["terrace_1", "terrace_2"]
	Ledge.step(it, now + 1.0, true)
	check(not Ledge.is_budding(it.state), "nor before the old crust is off")
	for seed: int in 200:  # Whatever they pick, there is always one more to pick, and never one that nobody could walk to.
		var home := bare()
		var luck := RandomNumberGenerator.new()
		luck.seed = seed
		while home.state.home.terraces.size() < 8:
			var could := Ledge.sides(home)
			if could.is_empty():
				check(false, "no side is left with %s open" % [home.state.home.terraces])
				break
			home.state.home.terraces.append(could[luck.randi() % could.size()])
	check(Grown.stage(["terrace_1"]) == 0 and Grown.stage([Grown.FIRST]) == 1 and Grown.SECOND.all(func(id: String) -> bool: return Grown.stage([id]) == 2), "the shell goes by what is open")
	an_old_ledge(now)


## While there are also many things to learn, each of which would like to be the next new thing.
func has_its_turn() -> void:
	var lent := {}
	for id: String in Patterns.all(sim):
		if sim.content.objects.has(id) and Unfold.turn_of(sim, id) > 0 and lent.size() < 9:
			lent[id] = sim.content.objects[id].after
			sim.content.objects[id].after = [{"visits": 1}]
	for how: String in ["on a walk", "at the next visit"]:
		var it := bare()
		var now: float = main.clock.now()
		see(it, 5)
		it.state.last_seen_utc = now
		Unfold.came(it, now)
		it.state.crab.walks += 1
		check(Patterns.all(it).keys().filter(func(id: String) -> bool: return lent.has(id) and not Patterns.knows(it, id) and Deeds.met(it, sim.content.objects[id].after)).size() > 3, "much waits to be learnt")
		now += Sim.DAY
		if how == "on a walk":
			it.state.crab.merge({"state": "walking", "walk_started_utc": now, "next_place": "river_mouth"}, true)
			it.tick(now, true)
		else:
			it.resume(it.state, now)
		check(Ledge.is_budding(it.state), "%s: the ledge comes though there is more to learn" % how)
	for id: String in lent:
		sim.content.objects[id].after = lent[id]


func bare() -> Sim:
	var it := fresh()
	it.state.places = {}
	see(it, 2)
	it.state.home.terraces = ["terrace_1", "terrace_2", "terrace_3"]
	it.state.home.items = []
	it.state.home.plants = []
	it.state.unfold.last_utc = null
	return it


## One that a build from before the sides began, half laid with what it asked for then.
func an_old_ledge(now: float) -> void:
	var it := bare()
	it.state.ledge = {"id": Grown.FIRST, "since_utc": now, "given": {"planks": 5, "stone": 9}, "seen": true, "walks": 3}
	it.state.bag.materials = {"stone": 1}
	Mend.home(it.state, sim.content, now)
	Ledge.ensure(it)
	check(it.state.ledge.id == Grown.FIRST and it.state.ledge.buds == false and it.state.ledge.given == {"planks": 0, "stone": 7}, "it stays, with what still counts: %s" % [it.state.ledge])
	check(int(it.state.bag.materials.planks) == 5 and int(it.state.bag.materials.stone) == 3, "and the rest is in the satchel again")
	check(Ledge.wants(it) == {"driftwood": 8}, "what is left to lay: %s" % [Ledge.wants(it)])
	it.state.ledge = {"id": Grown.FIRST, "since_utc": now}
	Mend.home(it.state, sim.content, now)
	check(it.state.ledge.given == {} and Ledge.wants(it) == {"driftwood": 8, "stone": 7}, "half a record is made whole")
	check(is_equal_approx(Grown.amount(it.state.home.terraces, it.state, now + Ledge.GROWS * 0.5), 0.5), "the shell swells with its ledge")
	it.state.ledge.since_utc = now + 1e6
	Ledge.step(it, now, false)
	check(it.state.ledge.since_utc == now, "a ledge begun by a clock that was ahead grows from now on")


## Every home that a build has left behind stands as it stood. One from before the crab could grow also has a shell as it was
## and no new number.
func old_homes_stay() -> void:
	var old := 0
	for file: String in DirAccess.get_files_at("res://tests/homes/"):
		if not file.ends_with(".json"):
			continue
		var was := SaveFile.decode(FileAccess.get_file_as_string("res://tests/homes/" + file))
		if was.is_empty():
			continue
		var stood := standing(was.home)
		var before := SaveFile.version_of(was) < 7
		if before:
			old += 1
			check(not Grown.is_lived_on(was.home) and Grown.stage(was.home.terraces) == 0, "%s has nothing on new ground" % file)
		var it := Sim.new(sim.content, 3)
		it.resume(was, main.clock.now())
		it.state.crab.walks += 1
		Ledge.step(it, main.clock.now(), true)
		var stands := standing(it.state.home)
		check(stood.all(func(one: String) -> bool: return one in stands), "%s: everything stands where it stood" % file)
		if before:
			check(SaveFile.version_of(it.state) < 7, "%s: the builds before can still open it" % file)
	check(old >= 21, "the homes from before the crab could grow are counted as such: %d" % old)


func standing(at: Dictionary) -> Array:
	return (at.items + at.plants).map(func(t: Dictionary) -> String: return "%s %d %d %d" % [t.id, int(t.uid), int(t.tile[0]), int(t.tile[1])])


func what_needs_this_build() -> void:
	var it := fresh()
	it.state.home.terraces = Shell.FIRST.keys()
	var before := SaveFile.version_of(it.state)
	check(before < 6, "ground that is only there needs nothing of an older build")
	for id: String in Grown.GROUND:
		var tile: Vector2i = Content.TERRACE_RECTS[id].position + Vector2i(1, 1)
		it.state.bag.seeds["taro"] = 1
		var one := it.plant_seed("taro", tile, main.clock.now())
		check(not one.is_empty() and SaveFile.version_of(it.state) == 7, "%s: something grows there, and an older build leaves the home alone" % id)
		it.state.home.plants.erase(one)
		check(SaveFile.version_of(it.state) == before, "%s: and once it is gone it doesn't" % id)
	var up := Content.TERRACE_RECTS[Grown.FIRST].position as Vector2i
	it.state.home.items.append({"id": "bench", "tile": [up.x + House.ABOVE, up.y], "turn": 0, "uid": 77})
	check(SaveFile.version_of(it.state) == 7, "the floor above it counts as well")
	it.state.home.items = [{"id": "bench"}, {"id": "bench", "tile": "x"}, 4]
	check(not Grown.is_lived_on(it.state.home), "what is broken isn't anywhere")


func more_house() -> void:
	check(Grown.houses(["terrace_1", "terrace_2", "terrace_3"]) == House.MOST, "as much house as before on a crab as before")
	check(Grown.houses(Shell.FIRST.keys()) > House.MOST, "and more on more ground")


## At every landing, and all along the way between them, both ways round.
func clears_the_beaches() -> void:
	var order: Array = Island.ORDER
	for stage in 4:
		var under: PackedVector3Array = RoomRound.outline(stage)
		for i in order.size():
			for by: int in [1, -1]:
				var to: String = order[posmod(i + by, order.size())]
				var worst := -INF
				var last: Array = Island.crab_pose(order[i], to, 0.0, stage)
				var leap := 0.0
				for step in 101:
					var pose: Array = Island.crab_pose(order[i], to, step / 100.0, stage)
					leap = maxf(leap, last[0].distance_to(pose[0]))
					last = pose
					var at := Transform3D(Basis(Vector3.UP, pose[1]), pose[0])
					for p in under:
						var here := at * p
						worst = maxf(worst, main.island.height(here.x, here.z))
				check(worst <= CLEAR, "shell %d from %s to %s: ground at %.1f m" % [stage, order[i], to, worst])
				check(leap < 6.0, "shell %d from %s to %s goes evenly: %.1f m in a hundredth" % [stage, order[i], to, leap])
				var rests: Array = Island.crab_pose(to, "", 0.0, stage)
				check(last[0].distance_to(rests[0]) < 0.01 and absf(angle_difference(last[1], rests[1])) < 0.01, "and ends where it rests")


## Ground that comes while it walks doesn't put it somewhere else.
func keeps_its_way() -> void:
	sim.state.home.terraces = ["terrace_1", "terrace_2", "terrace_3"]
	main.crab_pose()
	var c: Dictionary = sim.state.crab
	var was: Dictionary = c.duplicate(true)
	check(not sim.is_walking() and main._wide_shell() == 0, "it stands, small as it is")
	c.merge({"state": "walking", "next_place": Island.ORDER[posmod(Island.ORDER.find(c.place) - 1, Island.ORDER.size())], "walk_started_utc": main.clock.now()}, true)
	sim.state.home.terraces = Shell.FIRST.keys()
	check(main._wide_shell() == 0, "on the way it goes on as it set out")
	c.clear()
	c.merge(was)
	check(main._wide_shell() == 2, "and next time it goes further out")


## The old crust and the sides, as somebody touches them.
func by_hand() -> void:
	sim.state.home.terraces = ["terrace_1", "terrace_2"]
	sim.state.places = {}
	see(sim, 1)
	main._build_home()
	main.walker.enter(Vector2i(2, 4), main.home.tile_middle, main.open_at_home)
	await wait(0.5)
	main.ledge.touch_crust("terrace_3")
	await wait(0.5)
	check(main.hud.toast_text().contains("new beach") and not main.hud.toast_text().contains("{"), "crust that holds says what loosens it: %s" % main.hud.toast_text())
	see(sim, 2)
	check(Guide.ideas(sim, main.clock.now()).any(func(i: Dictionary) -> bool: return i.id == "crust"), "loose, it is something to do")
	main.nipper._rethink()
	var task: Dictionary = Tasks.all(sim, main.words).filter(func(t: Dictionary) -> bool: return t.id == "crust")[0]
	check(not task.note.contains("{") and main.hopes.way_to(task).answer == main.words.mind.show, "with a way to see it: %s" % task.note)
	check(Quests.home(main.words, Tasks.open(sim, main.words)).get("steps", []).any(func(s: Dictionary) -> bool: return s.of.id == "crust"), "in the list it stands with the rest that is for the home")
	main.ledge.touch_crust("terrace_3")
	await until(func() -> bool: return "terrace_3" in sim.state.home.terraces, "somebody walks there and takes it off", 30.0)
	await until(func() -> bool: return main.hud.toast_text() == main.words.ledge.cleared.format({"where": sim.content.terraces.terrace_3.where}), "and it says so")
	sim.state.ledge = Ledge.fresh(0)
	sim.state.ledge.buds = true
	await wait(1.0)
	check(main.home._crusts.keys() == ["terrace_4", "terrace_5"], "new shell shows on both sides: %s" % [main.home._crusts.keys()])
	main.ledge.touch("terrace_5")
	check(main.hud.toast_text().contains("30") and not main.hud.toast_text().contains("{"), "a touch says how much it would be: %s" % main.hud.toast_text())
	check(main.arrange._away.get("kind") == "here", "with a button to grow it there")
	main.ledge.touch("terrace_4")
	main.ledge.touch("terrace_5")
	main.arrange._bring_out()
	check(Ledge.at(sim.state) == "terrace_5" and not Ledge.is_budding(sim.state), "which it does")
	await wait(1.0)
	check(main.home._crusts.keys() == ["terrace_5"], "and the other side goes back in: %s" % [main.home._crusts.keys()])
	sim.state.ledge.since_utc -= Ledge.GROWS  # It grows by the clock on the wall.
	await until(func() -> bool: return main.crab.grown == 2.0, "the shell comes with it", 40.0)


## What somebody does who sees it: a touch, the button beside it, and then it is garden.
func by_touch() -> void:
	sim.state.home.terraces = ["terrace_1", "terrace_2", "terrace_3"]
	sim.state.ledge = Ledge.fresh(0)
	sim.state.ledge.merge({"id": Grown.FIRST, "since_utc": main.clock.now() - 5.0}, true)
	sim.state.bag.materials = {"driftwood": 5}
	main._build_home()
	main.walker.enter(Vector2i(2, -8), main.home.tile_middle, main.open_at_home)
	await wait(0.5)
	main.ledge.touch(Grown.FIRST)
	check(not sim.state.ledge.seen and main.hud.toast_text() != "", "while it grows a touch says that it does")
	sim.state.ledge.since_utc = main.clock.now() - 1000.0
	await wait(1.0)
	check(main.crab.grown == 1.0, "the shell has come with it: %s" % main.crab.grown)
	var middle: Vector3 = main.ledge.middle(Grown.FIRST)
	var from: Vector3 = middle + Vector3(3, 14, 3)
	check(main._touch_crust(from, (middle - from).normalized()), "a touch meets it")
	check(sim.state.ledge.seen and main.hud.toast_text().contains("8 wood, 7 stone"), "and hears what it takes: %s" % main.hud.toast_text())
	check(Tasks.all(sim, main.words).any(func(t: Dictionary) -> bool: return t.id == "ledge"), "that can be read again")
	var task: Dictionary = Tasks.all(sim, main.words).filter(func(t: Dictionary) -> bool: return t.id == "ledge")[0]
	check(not task.note.contains("{"), "in whole words: %s" % task.note)
	var way: Dictionary = main.hopes.way_to(task)
	check(way.answer == main.words.mind.show, "with a way to see it")
	way.go.call()
	check(main.showing.is_on() and main.showing.last().distance_to(middle) < 0.1, "which is where it goes")
	main.showing.end()
	check(main.stories.step_at().z > Home.at(Vector2i(1, -10)).z - 0.3, "the old doorstep isn't inside its bank")
	await until(func() -> bool: return main.arrange._out >= 1.0 or not main.arrange._away.is_empty(), "one button lies beside it")
	check(main.arrange._away.get("kind") == "give", "to lay it")
	main.arrange._bring_out()
	await until(func() -> bool: return int(sim.state.ledge.given.get("driftwood", 0)) == 5, "what there is goes on", 40.0)
	check(sim.state.home.terraces.size() == 3, "that is not all")
	await wait(1.5)
	main.arrange._bring_out()
	check(int(sim.state.bag.materials.driftwood) == 5, "Undo hands it back")
	sim.state.bag.materials = {"driftwood": 13, "stone": 7}
	main.ledge.touch(Grown.FIRST)
	main.arrange._bring_out()
	await until(func() -> bool: return Grown.FIRST in sim.state.home.terraces, "with all of it there is garden", 40.0)
	check(int(sim.state.bag.materials.driftwood) == 5, "and no more than that was taken")
	await until(func() -> bool: return main.home.ground._comes.is_empty(), "it comes up")
	check(absf(main.home._grounds[Grown.FIRST].position.y) < 0.01 and not main.home._crusts.has(Grown.FIRST), "and lies where it should")


## Up, down and along to every new terrace, from the front of the garden, and something can stand there.
func reached() -> void:
	sim.state.home.terraces = Shell.FIRST.keys()
	sim.state.home.items = []
	sim.state.home.plants = []
	main._build_home()
	for id: String in Grown.GROUND:
		var r: Rect2i = Content.TERRACE_RECTS[id]
		for to: Vector2i in [r.position, r.end - Vector2i.ONE]:
			main.walker.enter(Vector2i(2, 4), main.home.tile_middle, main.open_at_home)
			main.walker.go([to] as Array[Vector2i], false)
			await until(func() -> bool: return not main.walker.is_walking(), "they get to %s" % id, 40.0)
			check(main.walker.tile == to, "%s: somebody walks from the front to %s, not %s" % [id, to, main.walker.tile])
			check(absf(main.person.position.y - main.home.tile_middle(to).y) < 0.2, "%s: and stands on it" % id)
		check(sim.can_place("bench", r.position + Vector2i(1, 1), 0), "%s: a bench can stand there" % id)
	await wait(0.5)
	check(main.crab.grown == 2, "the shell under it all has grown")
