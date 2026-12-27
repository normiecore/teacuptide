extends "res://tests/faults.gd"
## Ways to somebody and home again: the small house on every beach, the way to whoever waits for something from In mind, and
## from the page of an animal or a small crab to that very one.
##   scripts/test.py nine_ways


## It used to be there only with names switched on, which they are not to begin with.
func case_the_way_home_is_on_every_beach() -> void:
	await home_at("washing_cove")
	check(not main.hud.labels_on and not main.hud.way_home.visible, "names are off, and up at home there is no such button")
	await down()
	await wait(0.6)
	var way: WayHome = main.hud.way_home
	check(way.visible and way.says == "Go home" and not way.covers().intersects(main.hud.cog.get_global_rect()), "it is there, clear of Settings")
	await tap_at(way.covers().get_center())
	await until(func() -> bool: return main.mode == main.Mode.HOME, "it leads home", 60.0)


## Somebody with a bun for Bartle had to keep it at the top, close the page and touch the line.
func case_a_favour_that_is_ready_leads_there() -> void:
	await home_at("river_mouth", func(s: Dictionary) -> void:
		s.created_utc = GameClock.time() - 30.0 * 86400.0
		s.people = {"bartle": {"talks": 3}, "baker": {"talks": 3}}
		s.places["river_mouth"] = {"spots": [], "visits": 2, "refills_utc": 0.0})
	Favours.ask(sim, "f_bun", main.clock.now())
	main.arrivals.know_all()
	var way := _bun_way()
	check(way.answer == "Go to Bartle" and way.beside.answer == main.words.mind.keep, "to him first, and the line beside it: %s" % way)
	sim.state.hope = "favour:f_bun"
	check(_bun_way().beside.answer == main.words.hopes.let_go, "one that is at the top already can be let go of")
	sim.state.hope = ""
	main.hopes.open_page()
	main.hopes.page._unrolled = "f_bun"
	main.hopes.page._lay(false)
	main.hopes.page._bring_up()
	await wait(0.6)
	check(button(main.words.mind.keep) != null, "both are on the page")
	await press("Go to Bartle")
	await until(func() -> bool: return main.close.is_on() and main.close.talks_to == "Bartle", "a touch goes down to him and into the talk", 60.0)
	main.close.finish()
	main.hud.close()
	for t: Dictionary in Tasks.all(sim, main.words):
		if t.pin.begins_with("favour:") and not t.done and not Favours.all()[Hopes.id_of(t.pin)].has("to") and not Favours.is_met(sim, Hopes.id_of(t.pin)):
			check(not main.hopes.way_to(t).has("beside"), "%s isn't ready, so it is only kept" % t.id)


func _bun_way() -> Dictionary:
	return main.hopes.way_to(_task("f_bun"))


func _task(id: String) -> Dictionary:
	for t: Dictionary in Tasks.all(sim, main.words):
		if t.id == id:
			return t
	return {}


func _crab(out: bool) -> Dictionary:
	return sim.crabs.mine().filter(func(c: Dictionary) -> bool: return c.out == out)[0]


func _on_the_ground() -> Dictionary:
	for p: SmallCrabs.Pal in main.crabs.at_home.pals:
		if p.rides == null and p.perch.is_empty() and p.hop.is_empty() and not p.held and p.node.visible and not main.known.seek._round(p.node).is_empty():
			return p.c
	return {}


## Not on the largest land: with one of everything thrown down there, nobody could take a step.
func case_a_small_crab_is_found() -> void:
	await open_home(Homes.undrawn(Homes.full(sim.content, 7, ["terrace_1", "terrace_2", "terrace_3"])))
	await until(func() -> bool: return not main.crabs.busy() and main.crabs.at_home != null and main.crabs.at_home.pals.size() > 2, "they are out", 60.0)
	await wait(1.0)
	main.hud.close()
	sim.state.home.items = []  # Where everything is full they sit on each other's shells and on roofs, and nobody can walk up to that.
	sim.state.home.plants = []
	main.home.refresh()
	await until(func() -> bool: return not _on_the_ground().is_empty(), "one of them is on the ground", 60.0)
	var c := _on_the_ground()
	c.name = "Pebble"
	main.crabs.open_book("mine")
	main.crabs.book.show_crab(int(c.uid))
	await wait(0.2)
	await press("Go to Pebble")
	check(main.crabs.book == null, "the page is closed")
	await until(func() -> bool: return main.hud.label_rect("Pebble").has_area(), "its name is over it")
	await until(func() -> bool: return not main.walker.is_walking(), "they get there", 40.0)
	await wait(0.3)
	var p := main.crabs.at_home.find_pal(int(c.uid)) as SmallCrabs.Pal
	check(p.node.global_position.distance_to(main.person.global_position) < Finding.FAR + 1.5, "beside it: %.1f" % p.node.global_position.distance_to(main.person.global_position))
	check(p.stay and not main.close.is_on() and c.get("extra_day", "") == "", "it waits, and the stroke is left to them")
	var way: Dictionary = main.known.find.way_to(_crab(false))
	check(way.answer == "" and way.says.ends_with("is resting in the nook."), "one that rests is said to: %s" % way)
	await wait(Finding.STAYS)
	check(not p.stay and not main.hud.label_rect("Pebble").has_area(), "it goes about again, and the name has gone")


func case_an_animal_is_found() -> void:
	sim.state.home.items = []  # Nobody can go up to one that stands where everything around it is full.
	sim.state.home.plants = []
	main.home.refresh()
	var kin: Dictionary = Kin.arrive(sim, main.clock.now())
	Kin.meet(sim, kin, main.clock.now())
	kin.name = "Pocket"
	await until(func() -> bool: return main.kin._one_of(int(kin.uid)) != null, "it is out", 20.0)
	await wait(1.0)
	main.hud.close()
	main.kin.open_page(int(kin.uid))
	await wait(0.2)
	await press("Go to Pocket")
	await until(func() -> bool: return main.hud.label_rect("Pocket").has_area() and not main.walker.is_walking(), "to it", 40.0)
	await wait(2.0)
	var one: Critters.One = main.kin._one_of(int(kin.uid))
	check(one.node.global_position.distance_to(main.person.global_position) < Finding.FAR + 1.5, "beside it: %.1f" % one.node.global_position.distance_to(main.person.global_position))
	await down()
	var way: Dictionary = main.known.find.way_to(kin)
	check(way.how == "up" and way.answer == "Climb up to Pocket", "from a beach it is up at home: %s" % way)
	main.known.find.go_to(kin)
	await until(func() -> bool: return main.mode == main.Mode.HOME, "up", 60.0)
	await until(func() -> bool: return main.hud.label_rect("Pocket").has_area(), "and over to it", 20.0)


## One that moved in for something is not promised while it can't be there.
func case_one_that_is_not_about() -> void:
	await open_home(Homes.undrawn(Homes.full(sim.content)))
	await wait(1.0)
	for c: Dictionary in Kin.mine(sim):
		if c.from != "settled" or not main.home.animals.has(c.creature) or Whereabouts.AT_HOME.has(c.creature):
			continue
		var way: Dictionary = main.known.find.way_to(c)
		if main.home.animals[c.creature].visible:
			check(way.how == "here" and way.answer != "", "%s is there: %s" % [c.creature, way])
		else:
			check(way.answer == "" and (way.says != "" or Kin.misses(sim, c) != ""), "%s isn't, and the page says so: %s" % [c.creature, way])
