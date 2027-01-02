extends "res://tests/evening_kit.gd"
## Cooking supper at the penguins' cafe (core/supper.gd, play/pastimes/supper.gd): the shelves, every wish, and an evening alone.
##   godot --headless --path game -s res://tests/supper_test.gd


func supper() -> Pastime:
	return pastime("supper")


func case_every_wish_can_be_met() -> void:
	await quiet_home([], [], "river_mouth")
	for who: String in Supper.data.people:
		for w in Supper.data.people[who].wishes.size():
			for n in 12:
				var s := Supper.fresh(sim, n, 7)
				s.who[0] = [who, w]
				var halves := [Supper.shelf(s, 0), Supper.shelf(s, 1)]
				check(halves[0].size() == Supper.HALF and halves[1].size() == Supper.HALF, "%s has two full halves: %s" % [who, halves])
				check(not halves[0].any(func(x: String) -> bool: return x in halves[1]), "nothing is on both")
				check(halves == [Supper.shelf(s, 0), Supper.shelf(s, 1)], "and they stay as they are")
				var right := 0
				for a: String in halves[0]:
					for b: String in halves[1]:
						s.pot = [a, b]
						check(Supper.dish(s) != "pot_luck" and Kitchen.dishes().has(Supper.dish(s)), "%s and %s make a dish of their own" % [a, b])
						right += int(Supper.missing(s) == "")
						check(Supper.says(s) != "", "and they say something")
				for b: String in Supper.data.basics + Supper.data.seasonal:  # Neither of them.
					if Supper.wish(s).needs.all(func(t: String) -> bool: return not Supper.has_taste(b, t)):
						s.pot = [b, b]
						check(Supper.says(s) == Supper.data.people[who].lost, "with neither in it they say so")
				check(right == 1, "one pair of nine is right for %s %d: %d" % [who, w, right])
			check(Supper.data.people[who].wishes[w].near.keys() == Supper.data.people[who].wishes[w].needs, "there is a word for each that may be missing")


func case_how_it_goes() -> void:
	await quiet_home([], [], "river_mouth")
	check(Supper.guests(sim, 0).map(func(g: Array) -> String: return g[0]) == ["beryl", "keith", "sid"], "whoever knows nobody has the three of the café")
	for who in ["postie", "holiday", "ines", "nell", "baker"]:
		sim.state.people[who] = {"talks": 2}
	check(Supper.guests(sim, 0)[0][0] == "beryl", "the first evening is for Beryl")
	Calm.part(sim, "supper").n = 1
	var second := Supper.guests(sim, 1)
	check(second.all(func(g: Array) -> bool: return Folk.is_known(sim, g[0])), "after that people come who are known: %s" % [second])
	check(Supper.guests(sim, 2) != second, "and others the next evening")
	var s := Supper.fresh(sim, 5, 11)
	check(s.cooks == [11, Supper.KEITH], "alone, Keith has the other half")
	check(Supper.act(s, 22, "come") and s.cooks == [11, 22], "and gives it up to whoever comes")
	check(Supper.act(s, 33, "come") and Supper.act(s, 44, "come") and not Supper.act(s, 55, "come"), "four are in, and no more")
	check(not Supper.act(s, 33, "hold", "taro"), "only the two who cook hold things up")
	check(not Supper.act(s, 11, "put"), "nothing goes in that isn't held up")
	check(not Supper.act(s, 11, "hold", "boots"), "and only what can be cooked")
	check(Supper.act(s, 11, "hold", "taro") and Supper.act(s, 11, "put") and s.p == Supper.COOK, "one thing is in")
	check(Supper.act(s, 11, "out") and s.up[0] == "taro" and Supper.act(s, 11, "put"), "and can come out again")
	check(Supper.act(s, 22, "hold", "ginger") and Supper.act(s, 22, "put") and s.p == Supper.READY, "both are in")
	check(Supper.dish(s) == "ginger_taro_soup", "that is soup")
	check(not Supper.act(s, 11, "out") and not Supper.act(s, 33, "take"), "there is no way back, and nothing to carry yet")
	for i in 3:
		check(Supper.act(s, 44, "stir") and Supper.act(s, 33, "lay"), "the others can help")
	check(not Supper.act(s, 44, "stir") and Supper.act(s, 33, "take") and s.by == 33, "then it is carried over")
	check(Supper.act(s, 33, "go") and s.by == 11, "if they go, somebody else has it")
	check(Supper.act(s, 11, "there") and Supper.act(s, 11, "eaten") and s.ate.size() == 1, "it is eaten")
	s.who[0] = ["bartle", 0]
	check(Supper.missing(s) == "" and Supper.says(s) == Supper.data.people.bartle.wishes[0].right and not Supper.act(s, 11, "again"), "and it was right")
	check(Supper.act(s, 11, "next") and s.i == 1 and s.cooks == [44, 11], "two others cook the next: %s" % [s.cooks])
	check(Supper.act(s, 44, "go") and s.cooks == [22, 11], "whoever goes is stood in for: %s" % [s.cooks])
	check(Supper.act(s, 11, "go") and Supper.act(s, 22, "hold", "taro") and s.cooks == [22, Supper.KEITH] and not Supper.act(s, 22, "go"), "down to one and Keith")
	check(Supper.read(JSON.parse_string(JSON.stringify(s))) == s, "it comes through to another phone as it was")
	for key: String in s:
		for bad: Variant in [null, "x", [], {}, -5, [null, {}], NAN]:
			var broken := s.duplicate(true)
			broken[key] = bad
			Supper.read(broken)
	for bad: Variant in [null, 3, "x", [], {"n": "x", "called": [], "cloth": 99, "likes": 3, "last": "y"}, {"likes": {"nell": [3, "nonsense"]}, "last": {"nell": []}}]:
		sim.state.quiet.supper = bad
		Mend.home(sim.state, sim.content, main.clock.now())
		Supper.guests(sim, 3)
		Supper.look_of(sim)
		Supper.learn(sim, {"ate": [["nell", "shore_stew", true]]}, 5.0)
		check(Supper.likes(sim, "nell") == ["shore_stew"], "what Nell likes is kept after %s" % [bad])
		Supper.done(sim, s)
		check(Supper.evenings(sim) == 1, "and the evening")
	sim.state.quiet.erase("supper")


func press(what: String) -> void:
	await until(func() -> bool: return supper().next_step().get("say", "") == what, "the button says " + what + ", and not " + str(supper().next_step()) + str(supper().state))
	if supper().next_step().has("do"):
		supper().next_step().do.call()


func dish_up(right: bool) -> void:
	var words: Dictionary = Supper.data.words
	var s: Dictionary = supper().state
	var needs: Array = Supper.wish(s).needs
	await until(func() -> bool: return supper().next_step().get("say", "") == words.shelf, "the shelf can be looked at")
	supper()._open_shelf()
	check(main.hud.is_open(), "the shelf is open")
	await picture("s_shelf")
	var mine: String = Supper.shelf(s, 0).filter(func(x: String) -> bool: return needs.any(func(t: String) -> bool: return Supper.has_taste(x, t)) == right)[0]
	supper()._hold(mine)
	check(not main.hud.is_open() and s.up[0] == mine and s.up[1] != "", "they hold something up, and so does Keith")
	await wait(1.0)
	await picture("s_holds")
	for i in 3:
		if needs.any(func(t: String) -> bool: return Supper.has_taste(s.up[1], t)):
			break
		supper()._touch_other()
	check(needs.any(func(t: String) -> bool: return Supper.has_taste(s.up[1], t)), "asked again, he gets to what is wanted")
	await press(words.put_both)
	check(s.p == Supper.READY, "both are in the pot")
	await picture("s_ready")
	for i in 3:
		await press(words.stir)
	await wait(0.5)
	await press(words.carry)
	await wait(1.6)
	await picture("s_carries")
	await until(func() -> bool: return s.p == Supper.TOLD, "it is eaten")
	await wait(0.6)
	await picture("s_told")
	check((Supper.missing(s) == "") == right, "and it was %s" % ["right" if right else "not"])


func case_an_evening_alone() -> void:
	await quiet_home([], [], "river_mouth")
	await go_ashore()
	for who in ["bartle", "nell", "ines", "baker"]:
		sim.state.people[who] = {"talks": 2}
	var words: Dictionary = Supper.data.words
	Calm.part(sim, "supper").n = 2
	check(Outings.is_open(sim, "supper"), "it is on the list")
	supper().go_to()
	await until(func() -> bool: return supper().on, "they go in by the café's door")
	await wait(1.0)
	await picture("s_in")
	check(main.person.visible, "the player is to be seen")
	await dish_up(false)
	await press(words.once_more)
	check(supper().state.i == 0 and supper().state.p == Supper.COOK, "the same again")
	for i in 3:
		await dish_up(true)
		await press(words.next if i < 2 else words.sit)
	check(supper().state.p == Supper.SITS and Supper.evenings(sim) == 3, "everybody sits down together")
	check(Outings.times(sim, "supper") == 1 and Outings.pages(sim)[-1].came.size() == 3, "there is a page of it: %s" % [Outings.pages(sim)])
	await picture("s_all")
	await until(func() -> bool: return main.hud.is_open(), "after the third the place is theirs to name")
	await picture("s_name")
	supper()._ask_cloth(1)
	supper()._name_it(1, 2)
	check(Supper.look_of(sim) == [1, 2, 3], "it has a name, a colour and three plates")
	await wait(2.0)
	await picture("s_ours")
	supper().back()
	await until(func() -> bool: return not supper().on and main.mode == main.Mode.SHORE, "and out they go")
	check(main.person.visible and main.shore.can_walk(main.walker.tile), "on their feet")
	check(Outings.pages(sim).size() == 1, "one page for one evening")


## What the crab cart has delivered lies on the shelf as well, and nothing of the player's own is taken for it.
func case_from_the_cart() -> void:
	await quiet_home([], [], "river_mouth")
	await go_ashore()
	sim.state.bag.gifts = {"banana": 2}
	supper().start()
	await wait(0.5)
	check(Supper.by_cart(sim, supper().state, 0).is_empty(), "nothing before the first load")
	CartRun.deliver(sim, "fruit", false)
	check(Supper.by_cart(sim, supper().state, 0) == ["banana"], "the load of fruit puts bananas there")
	check("banana" not in Supper.brought(sim, supper().state, 0), "so their own aren't asked for")
	supper()._open_shelf()
	supper()._hold("banana")
	supper()._act("put")
	check(supper().state.pot[0] == "banana" and Kitchen.held(sim, "banana") == 2, "in the pot, and they still have both")
	supper().leave()
	await wait(3.0)


## What was brought from home is gone only once it has been eaten.
func case_from_home() -> void:
	await quiet_home([], [], "river_mouth")
	await go_ashore()
	Season.want = 200.0  # In summer the café has mangoes too.
	sim.state.bag.gifts = {"mango": 2}
	supper().start()
	await wait(0.5)
	check("mango" in Supper.brought(sim, supper().state, 0), "their own mangoes are on offer")
	supper()._hold("mango")
	check(Kitchen.held(sim, "mango") == 2, "held up, it is still theirs")
	supper()._act("put")
	check(Kitchen.held(sim, "mango") == 1, "in the pot it isn't")
	supper()._act("out")
	check(Kitchen.held(sim, "mango") == 2, "and out again it is")
	supper()._act("put")
	supper().leave()
	check(Kitchen.held(sim, "mango") == 2, "nobody loses it by going home")
	Season.want = -1.0
	await wait(3.0)
	check(not supper().on and not is_instance_valid(supper()._root), "nothing that was under way goes on")
