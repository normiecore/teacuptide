extends "res://tests/alongside_test.gd"
## Out in the boat with friends: room for three, anybody steers, everybody has a line, and the boat is there for whoever
## stays behind. Ann lives here, Ben and Cat are over.
##   godot --headless --path game -s res://tests/boat_together_test.gd

var thing := {}


func _initialize() -> void:
	await set_up(["ann", "ben", "cat"])
	await play([begin_here, two_out, finds, lines, writing, great_one, visitors, three_out, one_goes, left_alone, rubbish, all_home])
	finish("Boat together test")


func boat(who: String) -> Pastime:
	return pastime(who, "sailing")


func begin_here() -> void:
	for who: String in phones:
		doorman.phones[who].main.together.door.may_write = true
	phones.ann.sim.mark_seen("shore")
	thing = put("sail_boat")
	thing.built = int(OS.get_environment("BUILT")) if OS.has_environment("BUILT") else 3
	for who: String in phones:
		Unfold.came(phones[who].sim, 0.0)
		phones[who].sim.state.unfold.known.fishing = {"t": 0.0}
		for told in ["boat", "boat_sail", "boat_night", "boat_deep"]:
			Fishing.of(phones[who].sim).told[told] = true
	for id in ["sea_lion", "pelican", "manta", "sea_turtle"]:
		Wildlife.of(phones.ann.sim).met_utc[id] = 1.0
	phones.ann.main.home.refresh()
	await gather(["ben", "cat"])
	await until(func() -> bool: return away("ben").home.things.has(int(thing.uid)), "Ben sees the boat")
	light("dusk", 18.4)


func near(a: String, b: String) -> float:
	return boat(a).here().distance_to(boat(b).here())


func two_out() -> void:
	hush("ann")
	hush("ben")
	check(boat("ann").can_go() == "" and boat("ben").can_go() == "", "it can go out with friends here: '%s' '%s'" % [boat("ann").can_go(), boat("ben").can_go()])
	boat("ann").go_to()
	await until(func() -> bool: return boat("ann").on, "Ann is out", 30.0)
	await until(func() -> bool: return phones.ben.main.together.answers.is_up(), "Ben is asked along")
	await until(func() -> bool: return boat("cat").company.placed and boat("cat")._root.visible, "and Cat sees the boat go")
	check(not away("cat").home.things[int(thing.uid)].visible, "and no second one in the garden")
	await wait(1.0)
	await picture("cat", "b_seen_from_home")
	hush("ben")
	boat("ben").go_to()
	await until(func() -> bool: return boat("ben").on and boat("ann").company.aboard() == ["me", "ben"], "Ben is in it too")
	check(boat("ben").company.aboard() == ["ann", "me"], "behind Ann: %s" % [boat("ben").company.aboard()])
	await wait(2.0)
	check(near("ann", "ben") < 0.8 and near("ann", "cat") < 0.8, "it is where it is for everybody: %.2f %.2f" % [near("ann", "ben"), near("ann", "cat")])
	await picture("ann", "b_two")
	boat("ben")._go(0.3, 44.0)
	await until(func() -> bool: return boat("ann")._to.y > 43.0, "Ben touches the water, and Ann's phone goes there")
	await until(func() -> bool: return boat("ben")._r > 43.0, "they are out where it's deep", 40.0)
	check(near("ann", "ben") < 1.0, "together: %.2f" % near("ann", "ben"))
	var him: PersonModel = phones.ann.main.together.company.people.ben.person
	check(him.global_position.distance_to(boat("ann").here()) < 1.5, "and Ben sits in the boat: %.2f" % him.global_position.distance_to(boat("ann").here()))


## What floats past is there for both, a net takes two, and everybody has all of it.
func finds() -> void:
	var a := boat("ann")
	var b := boat("ben")
	a.finds._next = 999.0
	for n: int in a.finds.all():
		for who: String in phones:
			if boat(who).finds and boat(who).finds._there.has(n):
				boat(who).finds._lose(n)
	a._to = Vector2(a._a, a._r)
	await wait(2.5)
	for one: Array in [[101, 1, 0.065, 0.6], [102, 4, -0.055, 0.4], [103, 0, 0.09, -5.0], [104, 2, -0.07, -3.0], [105, 3, 0.03, -3.4]]:
		var it := [one[0], one[1], a._a + one[2], a._r + one[3]]
		a.share({"j": it})
		a.finds.comes(it[0], it[1], it[2], it[3])
	await until(func() -> bool: return b.finds.all().size() == 5, "Ben sees what floats there")
	await wait(1.7)
	await picture("ann", "b_floats")
	var at: Vector2 = phones.ben.main.view.unproject_position(b.finds._there[101].node.global_position)
	check(b.finds.nearest(at, 30.0) == 101, "he can touch the float")
	b._touch_something(at)
	await until(func() -> bool: return a.finds.got == ["glass"] and b.finds.got == ["glass"], "it is in the boat for both")
	a._scoop(102)
	await until(func() -> bool: return b.finds.holder(102) == "ann", "Ann has hold of the net")
	a._scoop(102)
	check(102 in a.finds.all(), "and can't pull it in as well")
	await wait(1.4)
	await picture("ben", "b_net")
	b._scoop(102)
	await until(func() -> bool: return a.finds.got.size() == 4 and b.finds.got.size() == 4, "Ben does: %s" % [b.finds.got])
	await wait(0.4)
	await picture("ann", "b_pulled")
	check(not a.finds.in_reach(103), "the wood is too far off to reach")
	b._scoop(103)
	await until(func() -> bool: return 103 not in a.finds.all() and a.finds.got.size() == 5, "so the boat goes over, and takes it there", 20.0)
	check(a.finds.got == b.finds.got, "the same for both: %s %s" % [a.finds.got, b.finds.got])
	for who: String in ["ann", "ben"]:
		hush(who)


func lines() -> void:
	await until(func() -> bool: return boat("ann")._can_fish() and boat("ben")._can_fish(), "both can let a line down")
	boat("ben")._cast()
	await until(func() -> bool: return boat("ann").company.fishes() == "ben", "Ann sees Ben's line")
	boat("ann")._go(-0.5, 30.0)
	check(boat("ann")._to.y > 40.0, "and the boat stays for it")
	hush("ann")
	boat("ann")._cast()
	await until(func() -> bool: return boat("ann").stage == boat("ann").OUT and boat("ben").stage == boat("ben").OUT, "both lines are out")
	check(boat("ann")._float_at().distance_to(boat("ben")._float_at()) > 0.5, "side by side: %.2f" % boat("ann")._float_at().distance_to(boat("ben")._float_at()))
	await wait(1.0)
	await picture("ann", "b_lines")
	boat("ben")._hooked = true
	boat("ben")._who = {"id": "pearl_perch", "cm": 42.0}
	boat("ben")._pull()
	await until(func() -> bool: return boat("ann").company.people.ben.line.fish.get("id", "") == "pearl_perch", "Ann sees what he has")
	await wait(1.5)
	await picture("ann", "b_his_fish")
	boat("ben")._free()
	boat("ann")._pull()
	await until(func() -> bool: return boat("ann").company.people.ben.line.fish.is_empty(), "and that it goes back")
	hush("ann")
	hush("ben")


func writing() -> void:
	var t: Together = phones.ben.main.together
	await until(func() -> bool: return t._button.visible and t._button.modulate.a > 0.9, "the speech button is there")
	await picture("ben", "b_button")
	await tap_at("ben", t._button.position + t._button.size * 0.5)
	await until(func() -> bool: return phones.ben.main.hud.is_open(), "it opens the line")
	check(boat("ben").on, "and the boat goes on")
	hush("ben")
	t.company.speak("ann", "Look at the light")
	phones.ann.main.together.company.speak("ben", "I see it")
	await wait(0.5)
	await picture("ann", "b_said")


func great_one() -> void:
	boat("ben")._cast()
	await until(func() -> bool: return boat("ben").stage == boat("ben").OUT, "Ben's line is out again")
	boat("ben")._hooked = true
	boat("ben")._who = {"id": "southern_bluefin_tuna", "cm": 170.0}
	boat("ben")._pull()
	await until(func() -> bool: return boat("ann").also().get("say", "") == boat("ann").words_of("net"), "Ann can hold the net")
	await wait(1.0)
	await picture("ann", "b_great")
	boat("ann").also().do.call()
	check(Fishing.of(phones.ann.sim).best.has("southern_bluefin_tuna"), "and it is in her book too")
	check(boat("ann").also().get("say", "") != boat("ann").words_of("net"), "once")
	boat("ben")._free()
	hush("ann")
	hush("ben")


func visitors() -> void:
	for id: String in BoatVisitors.data.visits:
		var v: BoatVisitors = boat("ann").visitors
		v.go()
		boat("ben").visitors.go()
		boat("ann").share({"v": id, "s": 1.0})
		v.come(id, 1.0)
		await until(func() -> bool: return boat("ben").visitors.now == id, "Ben sees the %s" % id)
		await wait({"whale": 9.5, "sea_lion": 3.0, "pelican": 7.0, "manta": 3.7, "sea_turtle": 12.0}[id])
		await picture("ann", "b_" + id)
		if id != "manta":
			check(boat("ben")._touch_something(phones.ben.main.view.unproject_position(boat("ben").visitors.sight())), "Ben touches the %s" % id)
			await until(func() -> bool: return v._since < 3.0, "and Ann sees it answer")
			await wait(0.5)
			await picture("ann", "b_%s_answers" % id)
		await until(func() -> bool: return v.now == "", "and it goes", 40.0)


func three_out() -> void:
	hush("cat")
	boat("cat").go_to()
	await until(func() -> bool: return boat("cat").on and boat("ann").company.aboard().size() == 3 and boat("ben").company.aboard().size() == 3, "Cat gets in")
	check([boat("ann"), boat("ben"), boat("cat")].map(func(b: Pastime) -> int: return b._mine()) == [0, 1, 2], "each has a place")
	await wait(1.5)
	await picture("ann", "b_three")
	for who: String in ["ann", "ben", "cat"]:
		if boat(who)._can_fish():
			boat(who)._cast()
	await wait(2.5)
	await picture("cat", "b_three_lines")
	for who: String in phones:
		boat(who)._pull()
		hush(who)
	check(not boat("ann").company.people.is_empty() and not boat("ann").company.has_room(), "and it is full")


func one_goes() -> void:
	var had_glass := int(phones.ann.sim.state.bag.materials.get("glass", 0))
	var at: Vector3 = boat("ben").here()
	boat("ann").leave()
	await until(func() -> bool: return boat("ben").company.is_mine() and boat("cat").company.helm() == "ben", "Ann goes home, and Ben has the helm")
	check(boat("ben").here().distance_to(at) < 1.0, "from where it was")
	check(not phones.ann.main.home.things[int(thing.uid)].visible, "the cradle is empty")
	await wait(1.5)
	check(boat("ann")._root.visible and not boat("ann").on, "Ann sees them from the garden")
	await picture("ann", "b_from_garden")
	check(int(phones.ann.sim.state.bag.materials.get("glass", 0)) >= had_glass + 1, "what was in the boat is in her satchel")
	check(int(Outings.times(phones.ann.sim, "sailing")) == 1, "it counts once for her")
	check(Outings.pages(phones.ann.sim).size() == 1 and Outings.pages(phones.ann.sim)[0].with.size() == 2, "with a page that names both: %s" % [Outings.pages(phones.ann.sim)])
	boat("cat")._go(-0.2, 30.0)
	await until(func() -> bool: return absf(boat("cat")._r - 30.0) < 1.5, "Cat can still steer", 40.0)


func left_alone() -> void:
	var was: float = boat("ben")._a
	for who: String in ["ben", "cat"]:
		boat(who)._quiet = 60.0
		boat(who)._idle = 60.0
	boat("ben").visitors._next = 999.0
	await wait(6.0)
	check(absf(boat("ben")._a - was) * 30.0 > 0.7 and boat("ben")._speed < 0.6, "left alone it drifts, slowly: %.2f m, %.2f m/s" % [absf(boat("ben")._a - was) * 30.0, boat("ben")._speed])
	check(near("ben", "cat") < 0.6, "for both")


func rubbish() -> void:
	for bad: Variant in NONSENSE:
		for key: String in ["g", "l", "z", "f", "go", "v", "s", "a", "r", "h", "x", "y", "j", "u", "o", "p", "t"]:
			for base: Dictionary in [{"g": 4, "l": 0.5}, {"a": 0.1, "r": 30.0}, {"go": [0.1, 30.0]}, {"v": "whale"}, {"j": [900, 1, 0.1, 30.0]}, {"u": 1}]:
				boat("cat").heard("ben", base.merged({key: bad}, true))
				boat("ben").heard("cat", base.merged({key: bad}, true))
		await process_frame
	check(boat("cat").on and boat("ben").on and is_finite(boat("cat")._a) and is_finite(boat("ben")._r), "nonsense from another phone does nothing")


func all_home() -> void:
	boat("ben").leave()
	boat("cat").leave()
	await wait(2.0)
	for who: String in phones:
		check(not is_instance_valid(boat(who)._root), "%s: nothing is left at sea" % who)
		var things: Dictionary = phones[who].main.here_home().things
		check(things[int(thing.uid)].visible, "%s: the boat is on its cradle" % who)
		var him: Node = phones[who].main
		check(him.person.global_position.y > 2.0, "%s is in the garden" % who)
	for id: String in ["ben", "cat"]:
		var g: Company.Guest = phones.ann.main.together.company.people[id]
		check(absf(g.person.scale.x - 0.95) < 0.02, "%s is their own size" % id)
