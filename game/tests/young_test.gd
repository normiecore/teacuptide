extends "res://tests/pastime_kit.gd"
## Young that hatch at home: the rules, then the egg, the hatching and the family page in the real game.
## godot --headless --path game -s res://tests/young_test.gd

const T0 := 1782000000.0
const DAY := 86400.0


func play() -> void:
	waits()
	hatches()
	in_turn()
	what_is_said()
	nothing_lost()
	old_and_broken()
	jobs()
	await seen()


func fresh() -> Sim:
	var s := Sim.new(main.content, 7)
	s.start_new(T0)
	s.state.home.items.clear()
	var dot := Kin.arrive(s, T0)
	Kin.meet(s, dot, T0)
	dot.merge({"name": "Dot", "age": "grown", "made": {"bowl": {}, "nest": {}}}, true)
	return s


func settle(s: Sim, id: String, now := T0) -> Dictionary:
	s.state.creatures[id] = {"step": "settled", "since_utc": T0}
	Kin.step(s, now)
	var c := Kin.settled(s, id)
	c.merge({"name": "Fig", "knows": true, "shared": Young.KNOWN}, true)
	return c


func nests(s: Sim, n: int) -> void:
	for i in n:
		s.state.home.items.append({"id": "clay_nest", "uid": s._uid(), "tile": [i, 2], "turn": 0, "from_place": "long_sand", "skin": null, "placed_utc": T0, "memory": null, "look": Pottery.tidy({})})


func mine(s: Sim) -> Array:
	return Tasks.open(s, main.words).filter(func(t: Dictionary) -> bool: return t.id.begins_with("young_"))


func said(s: Sim) -> String:
	var out := []
	Guide._family(s, out)
	return "" if out.is_empty() else out[0].id


func waits() -> void:
	var s := fresh()
	var frog := settle(s, "tree_frog")
	check(Young.parent(s) == frog and mine(s).size() == 1, "somebody who knows the player would like a nest")
	nests(s, 1)
	check(Young.nest(s).is_empty(), "the only nest is slept in")
	s.state.home.items.append({"id": Kin.WHEEL, "uid": s._uid(), "tile": [6, 5], "turn": 0, "from_place": "long_sand"})
	check(said(s) == "young_nest", "and Nipper says that one more would be used")
	var wheel: Dictionary = s.state.home.items.pop_back()
	s.state.bag.stored_items.append({"id": Kin.WHEEL, "from_place": "long_sand", "skin": null})
	check(said(s) == "young_wheel" and mine(s)[0].steps[0].idea == "young_wheel", "with the wheel packed away, that comes first")
	s.state.bag.stored_items.pop_back()
	s.state.home.items.append(wheel)
	nests(s, 1)
	check(Young.nest(s).uid == s.state.home.items[0].uid, "the older of two is free")
	for less: Dictionary in [{"name": ""}, {"knows": false}, {"shared": Young.KNOWN - 1}]:
		var was := frog.duplicate()
		frog.merge(less, true)
		check(Young.parent(s).is_empty(), "nobody is ready with %s" % less)
		frog.merge(was, true)
	var dot: Dictionary = Kin.about(s)[0]
	dot.age = "young"
	check(Young.parent(s).is_empty(), "one little one at a time")
	for id: String in ["penguin", "gull"]:
		check(id not in Young.ONES, "the %s has a family elsewhere" % id)


func hatches() -> void:
	var s := fresh()
	var frog := settle(s, "tree_frog")
	for i in 3:
		Wildlife.meet(s, "tree_frog", 4, T0)
	var other: String = Wildlife.all().tree_frog.kinds[4].id
	if frog.kind == other:
		frog.kind = Wildlife.all().tree_frog.kinds[0].id
	nests(s, 2)
	Kin.step(s, T0)
	Kin.step(s, T0 + Young.LAYS_IN - 1.0)
	check(Young.egg(s).is_empty(), "it takes a while")
	Kin.step(s, T0 + Young.LAYS_IN)
	check(int(Young.egg(s).parent) == int(frog.uid), "then something lies in the nest")
	check(said(s) == "young_warm", "and Nipper says that it likes a warm hand")
	check(Young.warm(s) and not Young.warm(s), "a warm hand counts once a day")
	Kin.step(s, T0 + DAY)
	Kin.step(s, T0 + 2 * DAY)
	check(int(Young.egg(s).days) == 1, "a day without anybody changes nothing")
	Young.warm(s)
	Kin.step(s, T0 + 3 * DAY)
	check(Young.egg(s).is_empty() and Young.born(s).size() == 1, "and after two it hatches")
	var c: Dictionary = Young.born(s)[0]
	check(c.id == "tree_frog" and c.kind == other and Kin.nature_of(c) == Kin.nature_of(frog), "with the markings of one and the temper of the other")
	check(c.age == "little" and Young.of(s, frog) == [c] and Kin.likes(c) == Kin.likes(frog) and not Kin.is_many(c), "small, with a parent")
	check(c.name != "" and c.name != frog.name and not Kin.is_due(s, s.state.last_seen_utc + 3600.0), "it has a name of its own, and the little one who came alone doesn't come twice")
	check(Kin.news(s).any(func(n: Dictionary) -> bool: return n.what == "born"), "and there is news")
	Kin.give_name(s, c, "Tad", T0 + 3 * DAY)
	var day := 3
	while c.age != "grown" and day < 30:
		Kin.be_kind(s, c, "stroke")
		day += 1
		Kin.step(s, T0 + day * DAY)
	check(day == 3 + Kin.BORN_GROWS.grown, "it is grown after a week of company, not %d days" % (day - 3))
	check(Kin.wish(s, c) == "", "and then asks for nothing")


func in_turn() -> void:
	var s := fresh()
	var frog := settle(s, "tree_frog")
	var bird := settle(s, "honeyeater")
	nests(s, 2)
	var now := T0
	for n in 12:
		now += DAY
		Kin.step(s, now)
		Kin.step(s, now + Young.LAYS_IN)
		for d in 3:
			Young.warm(s)
			now += DAY
			Kin.step(s, now)
		for c: Dictionary in Young.born(s):
			c.merge({"age": "grown", "name": "Tad"}, true)
	check(Young.of(s, frog).size() == Young.EACH and Young.of(s, bird).size() == Young.EACH, "two each and no more")
	check(Young.of(s, frog)[1].kind == frog.kind and Young.of(s, frog)[1].nature != Kin.nature_of(frog), "the second takes after them the other way round")
	check(Young.parent(s).is_empty() and mine(s).is_empty(), "and nothing more is asked for")


## A young bird is one bird, whatever its parents are called, and nobody but a quokka is spoken of as one.
func what_is_said() -> void:
	var called: Array = Kin.data.settled.honeyeater.called
	for i in 12:
		var s := fresh()
		s.state.save_id = "home %d" % i
		var pair := settle(s, "honeyeater")
		var c := Kin._new(s, "honeyeater", "born", T0, {"creature": "honeyeater", "parents": [int(pair.uid)], "age": "little"})
		Kin.step(s, T0)
		check(c.name != "" and c.name not in called, "one small bird isn't called %s" % c.name)
	var lines: Dictionary = Kin.data.say
	var born := {"from": "born", "creature": "honeyeater"}
	for what: String in ["stroke", "asleep", "eats", "welcome", "likes", "favourite", "favourite_again", "learnt_pick", "learnt_water", "job_from", "brought", "born", "grew_young", "grew_grown"]:
		for line: String in [lines[Kin.line(lines, what, born)]] if lines[Kin.line(lines, what, born)] is String else lines[Kin.line(lines, what, born)]:
			for word: String in ["ears", "One ear", "both hands", "hopped", "your knee"]:
				check(word not in line, "nobody hatched here has that: " + line)
	check("ears" not in Kin.data.tasks[Kin.line(Kin.data.tasks, "stroke", born)] and "ears" not in Kin.data.page.wants[Kin.line(Kin.data.page.wants, "stroke", born)] and "ears" not in main.words.guide.kin_stroke.say, "nor in what it would like")
	var two := {"from": "settled", "creature": "honeyeater"}
	for what: String in ["page", "likes", "not_that", "favourite", "favourite_again", "egg"]:
		var line: String = lines[Kin.line(lines, what, two)]
		check("{name} has" not in line and "{parent} has " not in line and "{name} looks" not in line and "{name} smells" not in line, "two of them are spoken of as two: " + line)
	check(Kin.line(lines, "stroke", {"from": "alone", "creature": ""}) == "stroke", "and the little one as ever")


func nothing_lost() -> void:
	var s := fresh()
	settle(s, "water_dragon")
	nests(s, 2)
	Kin.step(s, T0)
	Kin.step(s, T0 + Young.LAYS_IN)
	Young.warm(s)
	Kin.step(s, T0 + DAY)
	Young.warm(s)
	check(said(s) == "" and mine(s)[0].steps[1].done, "nothing to do today but wait")
	var laid := Young.nest(s)  # The one it lies in, whichever stood there first.
	s.state.home.items.erase(laid)
	laid.erase("tile")
	s.state.bag.stored_items.append(laid)
	Kin.step(s, T0 + 2 * DAY)
	check(not Young.egg(s).is_empty() and Young.born(s).is_empty(), "with the nest put away it waits")
	var next := func() -> Dictionary: return Tasks.next_step(mine(s)[0])
	s.state.bag.stored_items = [{"id": "clay_nest", "from_place": "long_sand", "skin": null, "look": Pottery.tidy({})}]
	check(said(s) == "young_back" and next.call().idea == "young_back" and next.call().text == Kin.data.tasks.nest_back, "and Nipper and the page ask for the nest: %s" % [next.call()])
	s.state.bag.stored_items.clear()
	s.state.rooms = {"1": {"items": [{"id": "clay_nest", "uid": 901, "tile": [20, 0], "turn": 0, "look": Pottery.tidy({})}], "plants": [], "terraces": ["room_hut"], "next_uid": 902, "style": 0}}
	s.state.home.items.append({"id": "hut", "uid": 900, "tile": [2, -8], "turn": 0, "from_place": "long_sand", "skin": null, "room": 1})
	check(said(s) == "kin_inside" and next.call().idea == "kin_inside", "also from a room")
	s.state.home.items.pop_back()
	s.state.rooms = {}
	nests(s, 1)
	Kin.step(s, T0 + 90 * DAY)
	check(Young.born(s).size() == 1, "for as long as it takes")


func old_and_broken() -> void:
	var s := fresh()
	for bad: Variant in ["egg", {"parent": "x"}, {"parent": 4, "kind": "green"}]:
		s.state.kin.egg = bad
		s.state.kin.lays_utc = "soon"
		Mend.home(s.state, main.content, T0)
		Kin.step(s, T0 + DAY)
		check(s.state.kin.lays_utc == null, "a home with %s in it opens" % [bad])


func jobs() -> void:
	var s := fresh()
	var dot: Dictionary = Kin.about(s)[0]
	var learnt := {}
	for i in Jobs.WATCHES.water:
		learnt = Jobs.watched(s, "water")
	check(learnt.is_empty() and int(dot.seen.water) == Jobs.DAILY, "not everything is learnt in a day")
	Kin.step(s, T0 + DAY)
	for i in Jobs.WATCHES.water - Jobs.DAILY:
		learnt = Jobs.watched(s, "water")
	check(learnt == dot and dot.job == "water", "but on the next")
	s.state.home.plants.clear()
	for i in 6:
		s.state.home.plants.append({"id": "taro", "uid": s._uid(), "tile": [i, 3], "from_place": "long_sand", "planted_utc": T0, "stage": 1, "stage_ready_utc": T0 + 9 * DAY, "gift_ready_utc": null, "cared_this_stage": false})
	var n := 0
	while not Jobs.next(s, dot, T0 + DAY).is_empty():
		s.care(Jobs.next(s, dot, T0 + DAY), T0 + DAY)
		Jobs.did(s, dot)
		n += 1
	check(n == Jobs.A_DAY.water, "it sees to a few a day and leaves the rest")
	Kin.step(s, T0 + 2 * DAY)
	check(not Jobs.next(s, dot, T0 + 2 * DAY).is_empty(), "and goes on the day after")
	Jobs.choose(s, dot, "")
	check(Jobs.next(s, dot, T0 + 2 * DAY).is_empty(), "unless the player would rather it didn't")
	Jobs.choose(s, dot, "pick")
	check(dot.job == "", "nobody does what they haven't learnt")
	var c := Kin._new(s, "tree_frog", "born", T0, {"creature": "tree_frog", "age": "young", "name": "Tad", "met": true, "day": "2026-01-01"})
	Kin.step(s, T0 + 2 * DAY)
	check(c.job == "water" and Kin.news(s).any(func(e: Dictionary) -> bool: return e.what == "job_from"), "the young learn from whoever is here")
	var pink := {"id": "pigface", "uid": s._uid(), "tile": [1, 5], "from_place": "long_sand", "planted_utc": T0, "stage": s.content.rules.growth_stages, "stage_ready_utc": null, "gift_ready_utc": T0, "cared_this_stage": false}
	s.state.home.plants = [pink, pink.merged({"id": "sea_daisy", "tile": [2, 5], "uid": s._uid()}, true)]
	s.state.crosses = {"coral_daisy": T0}
	Jobs.learn(s, dot, "pick", T0)
	Jobs.choose(s, dot, "pick")
	check(Jobs.next(s, dot, T0 + 2 * DAY).is_empty(), "a bloom in a new colour is left for the player")


func seen() -> void:
	var now: float = main.clock.now()
	var dot := Kin.arrive(sim, now)
	Kin.meet(sim, dot, now)
	dot.merge({"name": "Dot", "age": "grown", "made": {"bowl": Pottery.tidy({}), "nest": Pottery.tidy({})}}, true)
	for id: String in Young.ONES:
		sim.state.creatures[id] = {"step": "settled", "since_utc": now - 90000.0}
	sim.tick(now)
	var i := 0
	for id: String in Young.ONES:
		Kin.settled(sim, id).merge({"name": ["Fig", "Olly", "The Figgys"][i], "knows": true, "shared": 6}, true)
		i += 1
	for t: Vector2i in [Vector2i(1, 2), Vector2i(3, 4)]:
		sim.state.bag.stored_items.append({"id": "clay_nest", "from_place": "long_sand", "skin": null, "look": Pottery.tidy({"glaze": "sea_daisy"})})
		sim.place_stored("clay_nest", main.free_tile_near(t), 0, now)
	Young._lay(sim, Kin.settled(sim, "water_dragon"), now)
	main.home.refresh()
	main.kin.begin()
	await until(func() -> bool: return is_instance_valid(main.kin._egg), "the egg lies in the nest")
	await until(func() -> bool: return Young.egg(sim).told, "and somebody says so")
	var uid := int(Young.nest(sim).uid)
	if pictures:
		main.view.zoom = 0.35
		main.view.slide = main.home.things[uid].global_position - main.view._focus
		await wait(1.5)
		await picture("egg")
	main.kin.at_nest(uid)
	check(Young.egg(sim).done, "a touch on the nest is a warm hand")
	await wait(1.0)
	for id: String in Young.ONES:
		var e := {"parent": int(Kin.settled(sim, id).uid), "kind": Young.other_kind(sim, Kin.settled(sim, id)), "nature": "jolly", "t": now, "days": 2, "day": "", "done": false, "told": true}
		sim.state.kin.egg = e
		Young._warmed(sim, now)
		var c: Dictionary = Young.born(sim)[-1]
		await until(func() -> bool: return main.kin._one_of(int(c.uid)) != null, "the young %s is there" % id)
		Kin.give_name(sim, c, "Tad", now)
		await wait(1.5)
		check(not is_instance_valid(main.kin._egg), "and the nest is empty")
		main.kin._touch(main.kin._one_of(int(c.uid)))
		await until(func() -> bool: return c.done, "the young %s can be stroked" % id)
		await wait(0.5)
		if pictures:
			main.view.zoom = 0.35
			main.view.slide = main.kin._one_of(int(c.uid)).node.global_position - main.view._focus
			await wait(1.0)
		await picture("young_" + id)
		c.age = "grown"
	Jobs.learn(sim, dot, "pick", now)
	check(dot.job != "pick", "nobody picks the player's flowers without being asked")
	Jobs.choose(sim, dot, "pick")
	for plant: Dictionary in sim.state.home.plants:
		plant.merge({"stage": main.content.rules.growth_stages, "stage_ready_utc": null, "gift_ready_utc": now - 5.0}, true)
	var up: Critters.One = main.kin._one_of(int(dot.uid))
	if up.spot == "nest":
		main.kin._get_up(up)
	main.kin._idle[int(dot.uid)] = 0.0
	await until(func() -> bool: return int(dot.did) > 0, "somebody who has learnt to pick does so")
	main.kin.open_page()
	await wait(1.0)
	main.crabs.book.show_one(int(Kin.settled(sim, "water_dragon").uid))
	await wait(1.5)
	await picture("family_page")
	main.crabs.book.show_one(int(Young.born(sim)[1].uid))
	await wait(1.5)
	await picture("child_page")
	main.crabs.book.show_one(int(dot.uid))
	await wait(1.5)
	await picture("job_page")
	main.crabs.book.show_kinds()
	await wait(1.0)
	await picture("kin_list")
	main.crabs.book._portrait(Kin.mine(sim))
	await wait(1.5)
	check(main.postcards.is_open(), "the family portrait is a postcard")
	await picture("portrait")
	main.postcards.close()
	await wait(0.5)
	check(main.crabs.book.visible, "and the book is there again after")
	main.crabs.close_book()
	await wait(0.3)
