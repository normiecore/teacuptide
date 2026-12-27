extends "res://tests/home_base.gd"
## The giant crab grows: ground comes one terrace at a time, nothing that stood at home moves for it, every new square can be
## walked to and used, the shell clears the beaches, and only a home that lives on the new ground needs this build.
##   scripts/test.py grown

const RoomRound := preload("res://tests/grown_room.gd")
const CLEAR := -0.5  ## Metres. No ground under the shell is higher than this.


func play() -> void:
	one_at_a_time()
	old_homes_stay()
	what_needs_this_build()
	more_house()
	clears_the_beaches()
	keeps_its_way()
	await by_touch()
	await reached()


func fresh() -> Sim:
	var out := Sim.new(sim.content, 3)
	out.start_new(main.clock.now() - 9000000.0)
	return out


## A garden that was past full before there was more to come.
func one_at_a_time() -> void:
	var it := full()
	var now: float = main.clock.now()
	Ledge.step(it, now, true)
	check(Ledge.at(it.state) == "", "a home that was full already opens as it was")
	for i in 5:
		var id: String = Grown.GROUND[i]
		it.state.crab.walks += 1
		Ledge.step(it, now, false)
		check(Ledge.at(it.state) == "", "%s: nothing grows while the crab rests and somebody looks" % id)
		it.state.crab.state = "walking"
		Ledge.step(it, now, false)
		it.state.crab.state = "resting"
		check(Ledge.at(it.state) == id and Ledge.extent(it.state, now) == 0.0 and Ledge.extent(it.state, now + Ledge.GROWS) == 1.0, "%s grows while it walks, from nothing" % id)
		var last := 0.0
		for t in 76:
			var here := Ledge.extent(it.state, now + t)
			check(here >= last and here - last < 0.03, "%s: slowly" % id)
			last = here
		it.state.crab.walks += 1
		Ledge.step(it, now + 1e6, true)
		check(Ledge.at(it.state) == id and it.state.home.terraces.size() == 3 + i, "%s: it stays bare for as long as they like, and no other comes" % id)
		check(Guide.more_room(it).is_empty(), "nobody is asked for more things while it is there")
		it.state.bag.materials = {}
		check(not Ledge.can_give(it) and Ledge.give(it, now).is_empty(), "%s: nothing is laid out of nothing" % id)
		var takes: Dictionary = sim.content.terraces[id].opens.wants
		var one: String = takes.keys()[0]
		it.state.bag.materials = {one: 3}
		var went := Ledge.give(it, now)
		check(went == {one: 3} and int(it.state.bag.materials[one]) == 0 and Ledge.share(it.state, sim.content) > 0.0, "%s: a few go in" % id)
		Ledge.take_back(it, went)
		check(int(it.state.bag.materials[one]) == 3 and Ledge.share(it.state, sim.content) == 0.0, "%s: and come out" % id)
		it.state.bag.materials = takes.duplicate()
		Ledge.give(it, now)
		check(it.state.home.terraces[-1] == id and it.state.bag.materials.values().all(func(n: Variant) -> bool: return int(n) == 0), "%s: with the last of it there is garden" % id)
		check(Ledge.at(it.state) == "", "%s: and no ledge" % id)
		Ledge.step(it, now + 1e6, true)
		check(Ledge.at(it.state) == "", "the next waits until it has walked again")
		now += 100000.0
	it.state.crab.walks += 1
	Ledge.step(it, now + 1e6, true)
	check(Ledge.at(it.state) == "" and it.state.home.terraces.size() == 8, "and then there is no more")
	it = full()
	it.state.home.items.resize(3)
	it.state.crab.walks += 1
	Ledge.step(it, now, true)
	check(Ledge.at(it.state) == "", "a garden with room in it waits")
	it.state.home.items = full().state.home.items.slice(-44)
	check(not Guide.more_room(it).is_empty() and Guide.more_room(it).where != "", "and says what the next takes, and where it will be")
	it = full()
	it.state.home.items.resize(420)
	var crowded: Array = it.state.home.items.duplicate()
	while Placing.things_placed(it) >= 90:
		it.state.home.items.pop_front()
	it.state.crab.walks += 1
	Ledge.step(it, now, true)
	check(Ledge.at(it.state) == "", "and so does one with boards still to lay")
	check(Guide.more_room(it).is_empty(), "and it promises nothing before they are")
	it.state.home.items = crowded
	Ledge.step(it, now, true)
	check(Placing.things_placed(it) >= 110 and Ledge.at(it.state) == Grown.FIRST, "but not once it is full to the edges without them: %d" % Placing.things_placed(it))
	it = full()
	it.state.crab.walks += 1
	Unfold.came(it, now)
	Ledge.step(it, now + 1.0, true)
	check(Ledge.at(it.state) == "", "and nothing comes on top of something else that is new")
	check(Grown.stage(it.state.home.terraces) == 0 and Grown.stage([Grown.FIRST]) == 1 and Grown.stage([Grown.FIRST, Grown.SECOND]) == 2, "the shell goes by what is open")
	it.state.ledge = {"id": Grown.FIRST, "since_utc": now}
	Mend.home(it.state, sim.content, now)
	check(it.state.ledge.id == Grown.FIRST and it.state.ledge.given == {} and Ledge.wants(it) == {"planks": 12, "stone": 10}, "half a record is made whole")
	check(is_equal_approx(Grown.amount(it.state.home.terraces, it.state, now + Ledge.GROWS * 0.5), 0.5), "the shell swells with its ledge")
	it.state.ledge.since_utc = now + 1e6
	Ledge.step(it, now, false)
	check(it.state.ledge.since_utc == now, "a ledge begun by a clock that was ahead grows from now on")


func full() -> Sim:
	var it := fresh()
	it.state.home.terraces = ["terrace_1", "terrace_2", "terrace_3"]
	it.state.home.items = []
	it.state.home.plants = []
	for i in 400:
		it.state.home.items.append({"id": "flat_stone", "tile": [i % 6, i % 6], "turn": 0, "uid": 1000 + i, "from_place": "long_sand", "skin": null})
	for i in 44:  # Nearly every square there is boards for.
		it.state.home.items.append({"id": Land.BOARDS, "tile": [-50 + i, 50], "turn": 0, "uid": 2000 + i, "from_place": "long_sand", "skin": null})
	it.state.unfold.last_utc = null
	return it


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
	it.state.home.terraces = Content.TERRACE_RECTS.keys()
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
	check(Grown.houses(Content.TERRACE_RECTS.keys()) > House.MOST, "and more on more ground")


## At every landing, and all along the way between them, both ways round.
func clears_the_beaches() -> void:
	var order: Array = Island.ORDER
	for stage in 3:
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
	sim.state.home.terraces = Content.TERRACE_RECTS.keys()
	check(main._wide_shell() == 0, "on the way it goes on as it set out")
	c.clear()
	c.merge(was)
	check(main._wide_shell() == 2, "and next time it goes further out")


## What somebody does who sees it: a touch, the button beside it, and then it is garden.
func by_touch() -> void:
	sim.state.home.terraces = ["terrace_1", "terrace_2", "terrace_3"]
	sim.state.ledge = Ledge.fresh(0)
	sim.state.ledge.merge({"id": Grown.FIRST, "since_utc": main.clock.now() - 5.0}, true)
	sim.state.bag.materials = {"planks": 5}
	main._build_home()
	main.walker.enter(Vector2i(2, -8), main.home.tile_middle, main.open_at_home)
	await wait(0.5)
	main.ledge.touch(Grown.FIRST)
	check(not sim.state.ledge.seen and main.hud.toast_text() != "", "while it grows a touch says that it does")
	sim.state.ledge.since_utc = main.clock.now() - 1000.0
	await wait(1.0)
	check(main.crab.grown == 1.0, "the shell has come with it: %s" % main.crab.grown)
	var middle: Vector3 = main.ledge._middle(Grown.FIRST)
	var from: Vector3 = middle + Vector3(3, 14, 3)
	check(main._touch_crust(from, (middle - from).normalized()), "a touch meets it")
	check(sim.state.ledge.seen and main.hud.toast_text().contains("12 planks, 10 stone"), "and hears what it takes: %s" % main.hud.toast_text())
	check(Tasks.all(sim, main.words).any(func(t: Dictionary) -> bool: return t.id == "ledge"), "that can be read again")
	var task: Dictionary = Tasks.all(sim, main.words).filter(func(t: Dictionary) -> bool: return t.id == "ledge")[0]
	check(not task.note.contains("{"), "in whole words: %s" % task.note)
	var way: Dictionary = main.hopes.way_to(task)
	check(way.answer == main.words.mind.show, "with a way to see it")
	way.go.call()
	check(main.showing.is_on() and main.showing.last().distance_to(middle) < 0.1, "which is where it goes")
	main.showing.end()
	check(main.stories.step_at().z > Home.at(Vector2i(1, -10), "terrace_3").z - 0.3, "the old doorstep isn't inside its bank")
	await until(func() -> bool: return main.arrange._out >= 1.0 or not main.arrange._away.is_empty(), "one button lies beside it")
	check(main.arrange._away.get("kind") == "give", "to lay it")
	main.arrange._bring_out()
	await until(func() -> bool: return int(sim.state.ledge.given.get("planks", 0)) == 5, "what there is goes on", 40.0)
	check(sim.state.home.terraces.size() == 3, "that is not all")
	await wait(1.5)
	main.arrange._bring_out()
	check(int(sim.state.bag.materials.planks) == 5, "Undo hands it back")
	sim.state.bag.materials = {"planks": 17, "stone": 10}
	main.ledge.touch(Grown.FIRST)
	main.arrange._bring_out()
	await until(func() -> bool: return Grown.FIRST in sim.state.home.terraces, "with all of it there is garden", 40.0)
	check(int(sim.state.bag.materials.planks) == 5, "and no more than that was taken")
	await until(func() -> bool: return main.home.ground._comes.is_empty(), "it comes up")
	check(absf(main.home._grounds[Grown.FIRST].position.y) < 0.01 and not main.home._crusts.has(Grown.FIRST), "and lies where it should")


## Up, down and along to every new terrace, from the front of the garden, and something can stand there.
func reached() -> void:
	sim.state.home.terraces = Content.TERRACE_RECTS.keys()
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
