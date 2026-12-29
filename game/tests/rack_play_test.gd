extends "res://tests/pastime_kit.gd"
## The wood rack at Long Sand and the deck on the flat, worked by touch in the real game: the broken one, putting it up,
## taking the wood, a crab who offers to mind it, making it wider, and the deck that Mr Dace walks over to. The rules alone
## are in tests/rack_test.gd.

const DAY := 86400.0


func play() -> void:
	light("day")
	sim.mark_seen("made")
	await stand_on("long_sand")
	for step: String in ["puts_it_up", "takes", "minds", "widens", "deck", "he_sits", "home_again"]:
		var before := failures.size()
		await call(step)
		print(("ok      " if failures.size() == before else "FAILED  ") + step)


func view() -> RackView:
	return main.rack.view()


func touch_at(where: Callable) -> void:
	var at := func() -> Vector2: return main.view.unproject_position(where.call())
	await bring(at)
	await tap_at(at.call())


func work(what: String) -> void:
	await touch_at(func() -> Vector3:
		var v := view()
		return v._shore.to_global(v.rack_at() + Vector3(0, 0.3, -0.2) if what == "rack" else v.deck_at() + Vector3(0, 0.2, 0)))


## The usual view from a tile, with nothing said.
func look_from(tile: Vector2i) -> void:
	main.walker.enter(tile, main.shore.at, main.shore.can_walk)
	main.view.recentre()
	main.hud.hush()
	await wait(1.8)


func hold(stuff: Dictionary) -> void:
	sim.state.bag.materials = stuff.duplicate()
	sim.state.pack = stuff.duplicate()
	sim.had = stuff.duplicate()


func puts_it_up() -> void:
	main.walker.enter(Vector2i(14, 11), main.shore.at, main.shore.can_walk)
	hold({"driftwood": 1, "fibre": 4})
	await wait(1.0)
	check(view() != null and view().rack != null and view().wood == null, "the old rack lies there, empty")
	await work("rack")
	await until(func() -> bool: return "old posts" in main.hud.toast_text(), "before the workbench it is only old posts", 20.0)
	Unfold.met_alone(sim, "rack", main.clock.now())
	sim._event("made", "workbench", main.clock.now())
	check(Rack.is_open(sim), "with a workbench it can be put up")
	check(Guide.ideas(sim, main.clock.now()).any(func(i: Dictionary) -> bool: return i.id == "rack"), "Nipper has an idea about it")
	await work("rack")
	await until(func() -> bool: return "3 wood" in main.hud.toast_text(), "short of wood, it says how much: " + main.hud.toast_text(), 20.0)
	check(not Rack.is_up(sim) and int(sim.state.bag.materials.driftwood) == 1, "and takes nothing")
	hold({"driftwood": 5, "fibre": 5})
	await work("rack")
	await touch_button("mend")
	await until(func() -> bool: return Rack.is_up(sim), "with enough, it can be put up", 20.0)
	check(int(sim.state.bag.materials.driftwood) == 1 and int(sim.state.bag.materials.fibre) == 1, "for what it costs")
	check(view().wood != null, "and the first wood floats in")
	await wait(2.5)
	await look_from(Vector2i(17, 11))
	await picture("rack_up")


func takes() -> void:
	await work("rack")
	await until(func() -> bool: return int(sim.state.bag.materials.driftwood) == 3, "a touch takes all of it", 20.0)
	await wait(1.0)
	check(view().wood == null, "and it is empty")
	await work("rack")
	await until(func() -> bool: return "empty" in main.hud.toast_text(), "which it says", 20.0)
	sim.state.rack.t -= DAY
	await until(func() -> bool: return Rack.wood(sim) == 2 and view().wood != null, "after a day there are two more, for whoever is still there", 12.0)


func minds() -> void:
	sim.crabs.data.mine.clear()
	sim.crabs.data.waiting.long_sand = {"kind": "mudpie", "glaze": 0, "from_utc": main.clock.now(), "met": false, "shell": ""}
	sim.crabs.meet("long_sand", main.clock.now())
	var c: Dictionary = sim.crabs.bring_home("long_sand", main.clock.now())
	c.shared = 9
	sim.crabs.data.walking_uid = -1
	main.crabs._shown_companion = true
	for p in main.crabs.ashore.pals.duplicate():
		main.crabs.ashore.remove(p)
	await until(func() -> bool: return is_instance_valid(main.rack.crab) and not main.rack.crab.pals.is_empty(), "one who knows this beach stands by the rack", 15.0)
	if not is_instance_valid(main.rack.crab):
		return
	check(Rack.minder(sim).is_empty(), "and waits to be asked")
	check(main.crabs.at_home.find_pal(int(c.uid)) == null, "and isn't at home at the same time")
	await look_from(Vector2i(17, 11))
	await wait(1.0)
	await picture("rack_offers")
	await touch_at(func() -> Vector3: return main.rack.crab.pals[0].middle())
	await until(func() -> bool: return not Rack.minder(sim).is_empty(), "a touch says yes", 20.0)
	check(is_equal_approx(Rack.a_day(sim), 6.0) and view().rag != null, "it catches more, and has its flag")
	await touch_at(func() -> Vector3: return main.rack.crab.pals[0].middle())
	await until(func() -> bool: return main.close.is_on() or main.rack.crab.pals[0].joy > 0.0, "another touch is for the crab itself", 10.0)
	main.close.finish()
	main.hud.close()
	await wait(1.0)


func widens() -> void:
	sim.mark_seen("made:planks")
	Rack.minder(sim).skill = {"mind": 3}
	hold({"planks": 3, "fibre": 4, "driftwood": 0})
	await work("rack")
	await touch_button("build")
	await until(func() -> bool: return Rack.is_wide(sim), "it can be made wider", 20.0)
	sim.state.rack.t -= DAY * 3.0
	await until(func() -> bool: return Rack.wood(sim) == 8, "and holds eight", 12.0)
	await until(func() -> bool: return view()._shown.get("wood", "") == "8", "which can be seen", 12.0)
	await look_from(Vector2i(17, 11))
	await picture("rack_wide")


func deck() -> void:
	sim.state.people["holiday"] = {"talks": 2, "gifts": 0}
	Folk.of(sim).about["long_sand"] = ["holiday"]
	Folk.of(sim).about[FarSand.PLACE] = []
	main.shore.show_life(sim)
	Favours.ask(sim, "f_deck", main.clock.now())
	main.walker.enter(Vector2i(25, 12), main.shore.at, main.shore.can_walk)
	await until(func() -> bool: return view().deck != null, "his pegs are there", 12.0)
	await look_from(Vector2i(25, 11))
	await picture("deck_marks")
	hold({"driftwood": 8, "fibre": 4})
	await work("deck")
	await touch_button("build")
	await until(func() -> bool: return Deck.given(sim, "driftwood") == 8, "what there is goes in", 20.0)
	check(not Deck.is_up(sim), "and it isn't done yet")
	await wait(1.0)
	await picture("deck_half")
	hold({"driftwood": 9})
	await work("deck")
	await touch_button("build")
	await until(func() -> bool: return Deck.is_up(sim), "with the rest it is", 20.0)
	check(int(sim.state.bag.materials.driftwood) == 3, "and takes no more than it needs")


func he_sits() -> void:
	var he: Variant = main.shore.people.get("holiday")
	check(is_instance_valid(he), "Mr Dace is on the beach")
	if not is_instance_valid(he):
		return
	await until(func() -> bool: return he.action == "sit" and view().chairs.size() == 1, "he walks over and opens his chair", 60.0)
	await wait(1.0)
	await picture("deck_dace")
	check(Folk.is_far(sim, "holiday"), "and is found there for the rest of the visit")
	main.walker.go([Vector2i(26, 13)] as Array[Vector2i], false)
	await until(func() -> bool: return main.walker.tile == Vector2i(26, 13) and not main.walker.is_walking(), "people can step up on it", 20.0)
	check(absf(main.person.position.y - 0.38) < 0.06, "and stand on top: %.2f" % main.person.position.y)
	check(Favours.ready_from(sim, "holiday") == "f_deck", "he has something to say about it")
	await touch_at(func() -> Vector3: return he.global_position + Vector3(0, 0.9, 0))
	await until(func() -> bool: return main.close.is_on() or main.hud.is_open(), "and a touch talks to him", 20.0)
	await picture("deck_talk")
	check(he.action == "sit", "sitting down")


## The beach and the crab at the rack are still in sight from there.
func home_again() -> void:
	main.close.finish()
	main.hud.close()
	await until(func() -> bool: return not main.close.is_on(), "the talk is over", 10.0)
	main.ashore.go_up()
	await until(func() -> bool: return main.mode == main.Mode.HOME and main.shore == null, "home again", 60.0)
	await wait(3.0)
	check(main.crabs.at_home.pals.size() + main.rack.away().size() == sim.crabs.out().size(), "every crab is in one place")
