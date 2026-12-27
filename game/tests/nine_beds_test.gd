extends "res://tests/faults.gd"
## Beds out on the island: one rule for all eighteen in the circle in the dunes, and Dig up beside a plant in a bed instead
## of a second touch in time. godot --headless --path game -s res://tests/nine_beds_test.gd

const START := 1782000000.0
const H := 3600.0
const HERE := "dunes"


func fresh(step := Revive.SHELTER) -> Sim:
	var s := Sim.new(main.content, 7)
	s.start_new(START)
	Revive.ensure(s, HERE)
	Revive.set_step(s, HERE, step, START)
	for id: String in s.content.plants:
		s.state.bag.seeds[id] = 9
	return s


## Two of a kind, one in an old bed and one in a new, go on alike whatever happens to the creek.
func case_one_pace() -> void:
	for id: String in ["taro", "sea_daisy"]:
		var s := fresh()
		Revive.put_in(s, HERE, "plot_1", "seed", id, START)
		Fields.put_in(s, HERE, "0_0", "seed", id, START)
		var hours := float(s.content.plants[id].grow_hours)
		var now := START
		for share: float in [0.1, 0.0, 0.15, 0.3, 0.1, 0.5, 0.2, 1.0]:
			now += share * hours * H
			if share == 0.0 or share == 0.15:
				check(Fields.let_in(s, now) or Fields.shut_out(s, now), "the gate moves")
			var old: Dictionary = Revive.planted(s, HERE).plot_1
			check(Revive.stage(s, old, now) == Fields.stage(s, HERE, "0_0", now), "%s: as big in both at %.0f h" % [id, (now - START) / H])
			check(absf(Revive.waits(s, HERE, "plot_1", now) - Fields.waits(s, HERE, "0_0", now)) < 2.0, "%s: and as long to go" % id)
			if Revive.stage(s, old, now) == 2 and not Fields.has_creek(s):
				Fields.let_in(s, now)
		Revive.pick(s, HERE, "plot_1", now)
		Fields.pick(s, HERE, "0_0", now)
		check(absf(Revive.waits(s, HERE, "plot_1", now) - float(s.content.plants[id].bear_hours) * H / (2.0 if id == "taro" else 1.0)) < 2.0 \
				and absf(Revive.waits(s, HERE, "plot_1", now) - Fields.waits(s, HERE, "0_0", now)) < 2.0, "%s: both bear again at once" % id)
		Revive.dig_up(s, HERE, "plot_1", now)
		Fields.dig_up(s, HERE, "0_0", now)
		var p: Array = s.state.bag.potted.slice(-2)
		check(p[0].stage == p[1].stage and absf(float(p[0].gift_ready_utc) - float(p[1].gift_ready_utc)) < 2.0, "%s: and come out alike" % id)


func case_two_from_every_bed_once_it_thrives() -> void:
	for step: int in [Revive.SHELTER, Revive.LAST]:
		var s := fresh(step)
		Revive.put_in(s, HERE, "plot_1", "seed", "pigface", START)
		Fields.put_in(s, HERE, "0_0", "seed", "pigface", START)
		Fields.ensure(s)
		s.state.fields.plough = true
		Fields.plough(s, "long_sand")
		Fields.put_in(s, "long_sand", "0_0", "seed", "pigface", START)
		var n := 2 if step == Revive.LAST else 1
		check(int(Revive.pick(s, HERE, "plot_1", START + 99 * H).n) == n and int(Fields.pick(s, HERE, "0_0", START + 99 * H).n) == n, "%d from both" % n)
		check(int(Fields.pick(s, "long_sand", "0_0", START + 99 * H).n) == 1, "and one elsewhere as ever")


## Homes as they were saved, and one that is full: nothing moves, is lost or goes back.
func case_older_homes_keep_every_plant() -> void:
	var homes := {"full": Homes.full(main.content)}
	for file in DirAccess.get_files_at("res://tests/homes"):
		if file.ends_with(".json"):
			homes[file] = SaveFile.decode(FileAccess.get_file_as_string("res://tests/homes/" + file))
	for called: String in homes:
		var now := float(homes[called].last_seen_utc) + 60.0
		var state: Dictionary = homes[called].duplicate(true)
		state.revive = state.get("revive", {})
		state.revive[HERE] = {"step": 3, "since_utc": now - 9 * H, "planted": {}}
		for i in 6:
			state.revive[HERE].planted[Dunes.PLOTS[i]] = {"id": ["taro", "ginger", "sea_daisy"][i % 3], "t": now - i * 5 * H, "from": HERE}
		state.fields = {"plough": true, "at": {HERE: {"rows": 3, "creek": true, "beds": {"1_1": {"id": "taro", "t": now - H, "from": HERE}}}}}
		var was: Dictionary = state.duplicate(true)
		var s := Sim.new(main.content, 7)
		s.resume(state, now)
		for spot: String in was.revive[HERE].planted:
			var before: Dictionary = was.revive[HERE].planted[spot]
			var after: Dictionary = Revive.planted(s, HERE).get(spot, {})
			var hours := float(main.content.plants[before.id].grow_hours)
			check(after.get("id") == before.id and Revive.stage(s, after, now) >= mini(2, floori((now - float(before.t)) / H / hours * 2.0)), "%s: %s is where it was, and no smaller" % [called, spot])
		check(Fields.beds(s, HERE).keys() == ["1_1"] and Fields.beds(s, HERE)["1_1"].id == "taro", "%s: and the other sort too" % called)


func calm_down() -> void:
	main.hud.hush()
	main.hud.cloth.open = false
	main.ideas_on = false
	main.nipper.body.visible = false
	await wait(0.6)


func in_the_dunes() -> void:
	await home_at("long_sand", func(s: Dictionary) -> void:
		s.fields = {"plough": true, "at": {HERE: {"rows": 1, "beds": {}}}}
		s.revive = {HERE: {"step": 0, "since_utc": null, "planted": {}}}
		s.places.dunes = {"visits": 1}
		s.steps_seen = Homes.seen_all(main.content))
	await down()
	await wait(2.0)
	main.walker.enter(Vector2i(7, -4), main.shore.at, main.shore.can_walk)
	sim.walk_in(main.clock.now())
	await wait(1.0)
	await calm_down()


func press(kind: String) -> void:
	await until(func() -> bool: return main.wild.tokens.any(func(t: Dictionary) -> bool: return t.kind == kind and t.at != Vector2.INF) and main.wild._out >= 1.0, "%s lies beside it" % kind, 10.0)
	for token: Dictionary in main.wild.tokens:
		if token.kind == kind:
			await tap_at(token.at)
			return


## By touch, in both sorts of bed: the first touch waters all of them and has the name and Dig up beside it, a second does no
## more than say how it is, and Undo puts back what was dug up.
func case_dig_up_lies_beside_it() -> void:
	await in_the_dunes()
	var now: float = main.clock.now()
	sim.state.bag.seeds = {"sea_daisy": 5}
	main.beds._spot = "plot_4"
	main.beds.act({"kind": "seed", "id": "sea_daisy"})
	check(Revive.planted(sim, HERE).keys() == ["plot_4"] and int(sim.state.bag.seeds.sea_daisy) == 4, "one seed goes in where it was meant")
	check(main.beds.can_sow_on(HERE, "plot_4"), "there is more of it, and room")
	main.beds.sow_on(HERE, "plot_4")
	check(Revive.planted(sim, HERE).size() == 5 and not sim.state.bag.seeds.has("sea_daisy"), "and the rest of them with the button")
	sim.state.bag.seeds = {"sea_daisy": 2}
	Fields.sow_row(sim, HERE, 0, "sea_daisy", now)
	for each: Array in [[main.beds, "plot_4", func() -> Dictionary: return Revive.planted(sim, HERE)], [main.field, "0_0", func() -> Dictionary: return Fields.beds(sim, HERE)]]:
		var who: Node = each[0]
		var b: String = each[1]
		var kept: Dictionary = each[2].call()
		await calm_down()
		var use := func() -> void:
			if who == main.beds: who._use(b)
			else: who._use_bed(HERE, b)
		use.call()
		check(kept.values().all(func(p: Dictionary) -> bool: return p.has("cared")), "%s: one touch waters all of them" % b)
		check(main.wild._id == b and main.wild._bed == who and main.wild.plant_name() == "Sea daisy", "%s: with its name beside it" % b)
		for i in 3:
			use.call()
		check(kept.has(b) and not main.hud.is_open() and main.hud.toast_text() != "", "%s: touching it again asks nothing" % b)
		main.walker.enter(main.ashore.part().spot(b) + Vector2i(0, 1) if who == main.beds else Field.tile(HERE, b) + Vector2i(0, 1), main.shore.at, main.shore.can_walk)
		var was := JSON.stringify(kept[b])
		await wait(0.5)
		await picture("bed_" + b)
		await press("dig")
		await until(func() -> bool: return not kept.has(b), "%s: it comes out" % b, 5.0)
		check(MakeSpace.potted(sim, "sea_daisy") == 1, "into the satchel")
		await wait(0.5)
		await picture("undo_" + b)
		await press("back")
		await until(func() -> bool: return kept.has(b), "%s: and Undo puts it back" % b, 5.0)
		check(JSON.stringify(kept[b]) == was and MakeSpace.potted(sim, "sea_daisy") == 0, "%s: just as it was" % b)
		await press("dig")
		await until(func() -> bool: return not kept.has(b), "%s: out again" % b, 5.0)
		sim.state.bag.potted.clear()
		await press("back")
		await wait(0.5)
		check(not kept.has(b) and main.hud.toast_text() == main.words.wild.undo_not, "%s: what was planted elsewhere since can't come back twice" % b)


## Six kinds picked at once: no more lines than can be read.
func case_many_kinds_are_told_in_three_lines() -> void:
	await in_the_dunes()
	var kinds := ["pigface", "sea_daisy", "silver_grass", "coconut", "sea_spinach", "beach_glory"]
	for i in 6:
		Revive.plant(sim, HERE, Dunes.PLOTS[i], kinds[i], main.clock.now() - 9.0e6)
	main.beds._use("plot_2")
	check(sim.state.bag.gifts.is_empty() or kinds.all(func(id: String) -> bool: return int(sim.state.bag.gifts.get(id, 0)) == 0), "a touch alone picks nothing")
	main.beds.pick_ripe(HERE, "plot_2")
	check(kinds.all(func(id: String) -> bool: return int(sim.state.bag.gifts.get(id, 0)) >= 1), "Pick all picks all six")
	check(main.hud._got.text.count("\n") == 2 and main.hud._got.text.ends_with("and 4 other kinds"), "told in three lines: " + main.hud._got.text)
