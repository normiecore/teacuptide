extends "res://tests/home_base.gd"
## The storehouse, the machines and what is made of planks and bricks: the rules, then by touch in the garden.
## godot --headless --path game --fixed-fps 160 -s res://tests/yard_test.gd

const T0 := 1782000000.0


func play() -> void:
	machine_rules()
	two_blades()
	order_rules()
	await by_hand()
	await says_how_many()
	await twice_as_much()


func fresh() -> Sim:
	var s := Sim.new(main.content, 7)
	s.start_new(T0)
	s.state.home.items = []
	s.state.home.plants = []
	s.state.bag.materials = {"driftwood": 21, "stone": 0, "fibre": 0, "clay": 3}
	return s


func lay(s: Sim, id: String, look: Variant = null) -> Dictionary:
	var item := {"id": id, "from_place": "long_sand", "skin": null, "uid": 5000 + s.state.home.items.size(), "tile": [1 + s.state.home.items.size() * 2, 1], "turn": 0}
	if look != null:
		item.look = look
	s.state.home.items.append(item)
	return item


func has(s: Sim, what: String) -> int:
	return int(s.state.bag.materials.get(what, 0))


func machine_rules() -> void:
	var s := fresh()
	var saw := lay(s, "saw_bench")
	check(Refine.could_take(s, "saw_bench", 1) == 8 and Refine.could_take(s, "kiln") == 3, "as much as it holds, or as there is")
	check(Refine.fill(s, saw, 3, T0) == 3 and has(s, "driftwood") == 15 and Refine.is_working(s, saw, T0), "six pieces of wood go in")
	check(Refine.fill(s, saw, 1, T0) == 0 and Refine.collect(s, saw, T0) == 0 and has(s, "driftwood") == 15, "one load at a time, and nothing before it is done")
	check(Refine.take_back(s, saw) == 6 and has(s, "driftwood") == 21 and not saw.has("look"), "all of it can be had back")
	Refine.fill(s, saw, 2, T0)
	check(Refine.is_done(s, saw, T0 + s.walk_seconds() + 1.0), "it is done after as long as a walk takes")
	s.state.crab.walks = int(s.state.crab.walks) + 1
	check(Refine.is_done(s, saw, T0 + 1.0), "or when the crab has got somewhere")
	check(Refine.collect(s, saw, T0 + 1.0) == 2 and has(s, "planks") == 2 and "planks" in Materials.shown(s), "two planks")
	var kiln := lay(s, "kiln")
	Refine.fill(s, kiln, 8, T0)
	check(Refine.comes_of(kiln) == 6 and has(s, "clay") == 0, "a kiln takes what there is")
	Refine.shift(s, -9000.0)
	check(Refine.is_done(s, kiln, T0 - 9000.0 + s.walk_seconds() + 1.0) and not Refine.is_done(s, kiln, T0 - 9000.0), "the same when the clock was put back")
	var again := Sim.new(main.content, 7)
	again.resume(SaveFile.decode(SaveFile.encode(s.state)), T0 + 1000000.0)
	kiln = again.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "kiln")[0]
	check(Refine.comes_of(kiln) == 6 and Refine.is_done(again, kiln, T0 + 1000000.0), "it waits for somebody who was away for long")
	again.put_away(kiln)
	check(has(again, "bricks") == 6 and has(again, "clay") == 0, "and comes along when the kiln is put away")
	Refine.fill(s, saw, 2, T0)
	s.put_away(saw)
	check(has(s, "driftwood") == 17 and s.stored_count("saw_bench") == 1, "what wasn't done comes back as it was")
	for bad: Variant in [{"n": "x"}, {"n": 99}, {"n": -1, "walks": 2}, {"n": 2, "walks": "x", "done_utc": []}, {"n": 2}]:
		var said := PackedStringArray()
		var one := {"id": "saw_bench", "look": bad.duplicate()}
		Refine.mend(one, said)
		check(Refine.load_of(one) == (2 if bad.n is int and bad.n == 2 else 0) and (Refine.load_of(one) == 0 or Refine.is_done(s, one, T0)), "a damaged one is mended: %s" % [one])
	check(Friends._tidy_look({"id": "kiln", "look": {"n": 400, "done_utc": T0, "walks": 3, "x": "words"}}) == {"n": 8, "done_utc": T0}, "friends see no more than they need")
	var table := {"id": "dining_table", "look": {"on": [{"kind": "dish", "id": "honey", "t": T0, "done": 9}, {"kind": "dish", "id": "honey", "t": T0}]}}
	var given: Array = Friends._tidy_look(table).on
	check(given[0].get("done") == 3 and not given[1].has("done"), "what was eaten at a table is not a meal again for a friend")


## The second blade takes twice as much at a time. A build that knows only the first finds nothing in it that it would take away.
func two_blades() -> void:
	var s := fresh()
	var saw := lay(s, "saw_bench")
	s.state.bag.materials.driftwood = 60
	check(Refine.fill(s, saw, 16, T0) == 8 and not saw.look.has("more"), "with one blade it is eight")
	Refine.take_back(s, saw)
	saw.built = 2
	check(Refine.fill(s, saw, 16, T0) == 16 and has(s, "driftwood") == 28, "with two it is sixteen")
	check(int(saw.look.n) == 8 and int(saw.look.more) == 8, "kept as an older build can read it: %s" % [saw.look])
	var older: Dictionary = saw.duplicate(true)
	older.look = {"more": older.look.more}  # It has taken the eight it knows of.
	check(Refine.load_of(older) == 8 and Refine.is_done(s, older, T0), "and the other eight still wait")
	Refine.mend(saw, PackedStringArray())
	var again := Sim.new(main.content, 7)
	again.resume(SaveFile.decode(SaveFile.encode(s.state)), T0 + 1000000.0)
	saw = again.state.home.items[0]
	check(Refine.collect(again, saw, T0 + 1000000.0) == 16 and not saw.has("look") and has(again, "planks") == 16, "sixteen planks come out")
	var damaged := {"id": "saw_bench", "look": {"n": 8, "more": 900}}
	Refine.mend(damaged, PackedStringArray())
	check(Refine.load_of(damaged) == 8, "too much is mended")


func order_rules() -> void:
	var s := fresh()
	check(Refine.next(s) == "storehouse" and not Patterns.knows(s, "storehouse"), "first a storehouse")
	check(s.where_is("bricks", T0).how == "made_workbench", "which comes after the workbench")
	s.mark_seen("used:workbench")
	check(Refine.waits_for(s, "storehouse")[0] == ["wait_seen_used_workbench", true], "after something was made at the workbench")
	check(Refine.waits_for(s, "storehouse")[1] == ["wait_made_any", false], "and after five different things")
	saw_first()
	bit_by_bit()
	for id: String in Refine.NEXT:
		for wait: Array in Refine.waits_for(s, id):
			check(main.content.said.yard.has(wait[0]), "what %s waits for is said: %s" % [id, wait[0]])
	s._event("made", "storehouse", T0)
	Patterns.learn(s, "storehouse", T0)
	for made: String in Refine.MACHINES.values().map(func(m: Dictionary) -> String: return m.to):
		var id := Refine.maker_of(made)
		check(Refine.where_is(s, made, T0).how == "made_unknown", "nobody knows yet how to make %s" % made)
		Patterns.learn(s, id, T0)
		check(s.where_is(made, T0).how == "made_to_make", "then it could be built")
		var one := lay(s, id)
		check(s.where_is(made, T0).how == "made_machine", "then it only has to be filled")
		s.state.bag.materials.fibre = 3
		Refine.fill(s, one, 1, T0)
		check(s.where_is(made, T0).how == "made_working" and s.where_is(made, T0 + 9999.0).how == "made_ready", "and then it is waited for")


## The kiln waits until something has been done with planks, and whoever builds nothing of them only has to saw again.
func saw_first() -> void:
	var busy := fresh()
	lay(busy, "storehouse")
	busy.was_made("storehouse", T0)
	check(not Deeds.met(busy, busy.content.objects.saw_bench.after), "a storehouse nobody has looked in brings no saw at once")
	for id: String in busy.content.objects.keys().slice(0, 40):
		busy.was_made(id, T0)
	check(Deeds.met(busy, busy.content.objects.saw_bench.after), "but it comes in the end to somebody who never looks")
	for how: String in ["again", "pergola", "square"]:
		var s := fresh()
		s.state.bag.materials = {"driftwood": 40, "planks": 20, "fibre": 9}
		s.mark_seen("made:planks")
		s._event("place", "green_pool", T0)
		s.state.places.get_or_add("green_pool", {"visits": 1, "spots": [], "refills_utc": T0}).visits = 1
		check(not Deeds.met(s, s.content.objects.kiln.after), "a first load alone brings no kiln")
		match how:
			"again":
				var saw := lay(s, "saw_bench")
				Refine.fill(s, saw, 1, T0)
				Refine.collect(s, saw, T0 + 9999.0)
			"pergola":
				s.was_made("pergola", T0)
			"square":
				for i in Land.PLAIN:
					s.state.home.items.append({"uid": 9100 + i, "id": Land.BOARDS, "tile": [40 + i, 40], "turn": 0, "placed_utc": T0})
				Land.forget()
				var laid := false
				for x in range(-3, 12):
					for y in range(-14, 8):
						laid = laid or s.terrace_of(Vector2i(x, y)) == "" and Groundwork.change(s, "boards", Vector2i(x, y), T0) == "" and s.seen(Refine.USED)
				check(laid, "a square can be laid on planks")
		check(Deeds.met(s, s.content.objects.kiln.after), "and then it can come: %s" % how)
	Land.forget()


## Nobody has to have all of it at once: each can be marked out and filled as things are found.
func bit_by_bit() -> void:
	for id: String in Refine.NEXT:
		var s := fresh()
		for i in 6:
			s.state.home.items.append({"uid": 9200 + i, "id": "lantern", "tile": [i, 5], "turn": 0, "placed_utc": T0})
		Patterns.learn(s, id, T0)
		s.state.bag.materials = {}
		check(Sites.can_begin(s, Sites.MARK + id), "%s can be begun with nothing" % id)
		var site := lay(s, Sites.MARK + id)
		var cost: Dictionary = s.content.objects[id].cost
		var asked: Array = Tasks.open(s, main.words).filter(func(t: Dictionary) -> bool: return t.id == "site")
		check(asked.size() == 1 and asked[0].steps.size() == cost.size(), "In mind lists all that %s takes" % id)
		for m: String in cost:
			s.state.bag.materials = {m: int(cost[m])}
			check(Sites.put_in(s, site, T0) == {m: int(cost[m])}, "%s takes its %s" % [id, m])
		check(site.id == id and Deeds.holds(s, {"made": id}), "and with the last of it, it is %s" % id)


func page() -> YardPage:
	return main.furniture.sets.yard.page


func by_hand() -> void:
	sim.state.bag.materials.merge({"clay": 9, "copper": 3, "glass": 2, "shells": 14}, true)
	put("storehouse", Vector2i(1, 2))
	put("saw_bench", Vector2i(4, 2))
	sim.mark_seen("made:planks")
	await wait(1.0)
	await picture("yard")
	await tap_thing("storehouse", Vector3(0, 0.9, 0))
	await until(func() -> bool: return page() != null, "a touch on the storehouse opens its shelves")
	await wait(1.5)
	await picture("shelves")
	await tap_at(page().place_of.call("clay"))
	check(page().help.contains("bricks"), "clay says what it is for: %s" % page().help)
	check(page().next.get("id", "") == "kiln" and not page().next.known, "and it says what comes next")
	await wait(0.4)
	await picture("shelves_clay")
	await tap_at(page().closer())
	await until(func() -> bool: return page() == null and not main.hud.framing, "the button leaves the shelves")
	sim.state.bag.materials.stone = int(sim.state.bag.materials.get("stone", 0)) + 4
	sim.state.pack = {"stone": 4}
	await wait(0.5)
	await hold_at(on_screen(main.home.things[int(thing("storehouse").uid)].to_global(Vector3(0, 0.9, 0))))
	touch(main.hands.finger, false)
	await wait(1.5)
	await picture("shelves_held")
	var look: Array = main.arrange.tokens.filter(func(t: Dictionary) -> bool: return t.kind == "look")
	check(look.size() == 1, "held, they can be looked at with a full satchel: %s" % [main.arrange.tokens.map(func(t: Dictionary) -> String: return t.kind)])
	if look.size() == 1:
		await tap_at(look[0].at)
		await until(func() -> bool: return page() != null, "and there they are")
		check(Carry.pack(sim) == {"stone": 4}, "with the satchel as full as it was")
		await wait(1.0)
		await tap_at(page().closer())
		await until(func() -> bool: return page() == null and not main.hud.framing, "and away again")
	sim.state.pack = {}
	sim.state.steps_seen.erase("made:planks")
	put("kiln", Vector2i(3, 4))
	await tap_thing("saw_bench", Vector3(0, 0.9, 0))
	await until(func() -> bool: return page() != null, "a touch on the saw opens it")
	await wait(1.0)
	await picture("saw")
	check(page().times == 4, "four planks to begin with")
	await tap_at(page().more_box().get_center())
	await tap_at(page().more_box().get_center())
	await tap_at(page().less_box().get_center())
	check(page().times == 5, "more, more and one less")
	var wood := int(sim.state.bag.materials.driftwood)
	await tap_at(page().button_box().get_center())
	check(int(sim.state.bag.materials.driftwood) == wood - 10 and page() == null, "ten pieces of wood go in")
	await wait(1.6)
	await picture("sawing")
	check(not sim.is_walking(), "the giant crab stands still")
	var far := 0.0
	for i in 40:
		await wait(0.05)
		far = maxf(far, absf(main.home.part_of(int(thing("saw_bench").uid), "saw").rotation.x))
	check(far > 0.25, "the saw goes the whole way all the same: %.2f" % far)
	await tap_thing("saw_bench", Vector3(0, 0.9, 0))
	await until(func() -> bool: return page() != null, "it can be looked at while it works")
	await wait(1.0)
	await picture("saw_working")
	await tap_at(Vector2(195, 80))
	await until(func() -> bool: return page() == null, "a touch beside it steps back")
	await tap_thing("kiln", Vector3(0, 0.9, 0))
	await until(func() -> bool: return page() != null, "so does the kiln")
	await wait(1.0)
	await picture("kiln")
	await tap_at(page().button_box().get_center())
	check(int(sim.state.bag.materials.clay) == 5, "four lumps of clay go in")
	await wait(2.5)
	await picture("baking")
	sim.state.crab.walks = int(sim.state.crab.walks) + 1
	await wait(1.5)
	await picture("ready")
	await until(func() -> bool: return int(sim.state.bag.materials.get("planks", 0)) == 5 and int(sim.state.bag.materials.get("bricks", 0)) == 8, "planks and bricks go to the storehouse by themselves", 8.0)
	await wait(0.5)
	await picture("brought_over")
	check(int(Carry.pack(sim).get("planks", 0)) == 0, "and weigh nothing in the satchel")
	check(sim.seen("made:planks") and sim.seen("made:bricks"), "which is remembered")
	Refine.fill(sim, thing("saw_bench"), 1, main.clock.now() - 99999.0)
	main.furniture.sets.yard._look_again = 0.6
	await tap_thing("saw_bench", Vector3(0, 0.9, 0))
	await until(func() -> bool: return int(sim.state.bag.materials.get("planks", 0)) == 6, "a touch still takes what is done", 8.0)
	await wait(1.0)
	sim.state.home.items = []
	put("pergola", Vector2i(1, 2))
	for i in 4:
		put("brick_path", Vector2i(1 + i, 4))
	await tap_thing("pergola", Vector3(-1.0, 0.5, 0))
	await until(func() -> bool: return main.furniture.sets.yard.is_on(thing("pergola")), "the pergola is sat in")
	await wait(1.0)
	await picture("pergola")
	sim.state.home.items = []
	put("brick_arch", Vector2i(1, 1))
	put("tiled_pool", Vector2i(2, 3))
	await wait(1.0)
	await picture("made")
	await tap_thing("tiled_pool", Vector3(0, 0.3, 0.8))
	await until(func() -> bool: return main.person.action == "sit", "the rim of the pool is sat on")
	await wait(1.0)
	await picture("pool")
	var arch := thing("brick_arch")
	var lit: bool = sim.is_on(arch)
	await tap_thing("brick_arch", Vector3(-1.05, 0.5, 0))
	check(sim.is_on(arch) != lit, "the lamp in the arch is switched")


## With two pieces of wood only one plank can be sawn, and the page says that it is the wood, and not the saw.
func says_how_many() -> void:
	for made: String in ["planks", "bricks", "rope"]:
		sim.mark_seen("made:" + made)
	for each: Array in [["saw_bench", "driftwood", 2, "2 pieces of wood", "16", 16], ["kiln", "clay", 1, "1 lump of clay", "8", 8], ["rope_walk", "fibre", 3, "3 bundles of long grass", "6", 6]]:
		sim.state.home.items = []
		sim.state.home.plants = []
		main.home.refresh()
		var machine := put(each[0], Vector2i(1, 2))
		sim.state.bag.materials[each[1]] = each[2]
		var yard: Variant = main.furniture.sets.yard
		yard._at_machine(machine)
		check(page() != null and page().times == 1 and page().help.contains(each[3]) and page().help.contains(each[4]), "%s says what there is and what fits: %s" % [each[0], page().help])
		page().help = ""
		page()._do("more")
		check(page().times == 1 and page().help.contains(each[3]), "and so it does when more is asked for: %s" % page().help)
		if each[0] == "saw_bench":
			await wait(1.0)
			await picture("saw_two_pieces")
		yard._close()
		sim.state.bag.materials[each[1]] = 40
		yard._at_machine(machine)
		for i in 9:
			page()._do("more")
		check(page().help.contains(str(each[5]) + " "), "%s says when it is full: %s" % [each[0], page().help])
		check(page().help.contains("next part") == (each[0] in ["saw_bench", "rope_walk"]), "only what is still being built can take more later")
		yard._close()
	await wait(0.5)


## The second blade is put onto the saw that stands there, and can be seen.
func twice_as_much() -> void:
	sim.state.home.items = []
	sim.mark_seen(Refine.USED)
	var saw := put("saw_bench", Vector2i(1, 2))
	check(Stages.is_open(sim, saw), "it can have a second blade")
	sim.state.bag.materials.merge({"planks": 20, "driftwood": 60, "stone": 20}, true)
	while Stages.built(saw) < 2 and not Stages.put_in(sim, saw, main.clock.now()).is_empty():
		pass
	check(Stages.built(saw) == 2, "what it takes goes in")
	main.home.refresh()
	await wait(0.5)
	var yard: Variant = main.furniture.sets.yard
	yard._at_machine(saw)
	for i in 20:
		page()._do("more")
	check(page().times == 16, "sixteen at a time: %d" % page().times)
	await wait(1.0)
	await picture("two_blades")
	page()._do("go")
	await wait(3.0)
	await picture("two_blades_on")
	sim.state.crab.walks += 1
	main.home.refresh()
	await wait(0.4)
	await picture("two_blades_done")
