extends "res://tests/pastime_kit.gd"
## Planting in the dunes until they come back: the rules, then by touch in the real game.
## godot --headless --path game -s res://tests/beds_test.gd

const T0 := 1782000000.0
const H := 3600.0
const HERE := "dunes"


func play() -> void:
	rules()
	what_grows()
	dug_up()
	kept()
	await by_hand()


func fresh() -> Sim:
	var s := Sim.new(main.content, 7)
	s.start_new(T0)
	for id: String in s.content.plants:
		s.state.bag.seeds[id] = 3
	return s


func rules() -> void:
	var s := fresh()
	check(Revive.look_after(s, T0).is_empty() and Revive.wants(s, HERE, T0).size() == 1, "nothing happens by itself")
	check(not Revive.put_in(s, HERE, "plot_1", "seed", "taro", T0), "a plant from the forest would not stand the wind")
	check(Revive.put_in(s, HERE, "plot_1", "seed", "pigface", T0) and int(s.state.bag.seeds.pigface) == 2, "one from the beach goes in")
	check(not Revive.put_in(s, HERE, "plot_1", "seed", "sea_daisy", T0), "one in each hollow")
	Revive.put_in(s, HERE, "plot_2", "seed", "pigface", T0)
	check(Revive.look_after(s, T0 + 3.0 * H).is_empty(), "seedlings are not enough")
	check(Revive.look_after(s, T0 + 5.0 * H) == [HERE] and Revive.step(s, HERE) == 1, "two grown ones bring the first green")
	check(Deeds.holds(s, {"revived": "dunes:1"}) and not Deeds.holds(s, {"revived": "dunes:2"}), "a story can wait for that")
	check(Deeds.fault(s.content, [{"revived": "dunes:3"}]) == "" and Deeds.fault(s.content, [{"revived": "dunes:4"}]) != "", "and only for steps there are")
	Revive.put_in(s, HERE, "plot_3", "seed", "pigface", T0)
	Revive.put_in(s, HERE, "plot_4", "seed", "sea_spinach", T0)
	check(Revive.look_after(s, T0 + 30.0 * H).is_empty(), "four of two sorts are not enough for the next")
	Revive.dig_up(s, HERE, "plot_3", T0 + 30.0 * H)
	Revive.put_in(s, HERE, "plot_3", "seed", "sea_daisy", T0 + 30.0 * H)
	check(Revive.look_after(s, T0 + 50.0 * H) == [HERE] and Revive.step(s, HERE) == 2, "four of three sorts are")
	check(Revive.put_in(s, HERE, "plot_5", "seed", "ginger", T0 + 50.0 * H), "with some shelter the forest will grow, too")
	Revive.put_in(s, HERE, "plot_6", "seed", "silver_grass", T0 + 50.0 * H)
	check(Revive.look_after(s, T0 + 80.0 * H).is_empty(), "not until all are grown")
	check(Revive.look_after(s, T0 + 130.0 * H) == [HERE] and Revive.step(s, HERE) == Revive.LAST, "six, with flowers and shade, bring all of it back")
	for spot: String in Dunes.PLOTS:
		Revive.dig_up(s, HERE, spot, T0 + 140.0 * H)
	Revive.look_after(s, T0 + 140.0 * H)
	check(Revive.step(s, HERE) == Revive.LAST and Revive.wants(s, HERE, T0 + 140.0 * H).is_empty(), "it stays, whatever is dug up")
	var quick := fresh()
	for i in 6:
		Revive.put_in(quick, HERE, Dunes.PLOTS[i], "seed", ["pigface", "sea_daisy", "silver_grass", "coconut", "sea_spinach", "beach_glory"][i], T0)
	check(Revive.look_after(quick, T0 + 1000.0 * H) == [HERE] and Revive.step(quick, HERE) == Revive.LAST, "somebody who was away a long time finds all of it")


func what_grows() -> void:
	var s := fresh()
	Revive.put_in(s, HERE, "plot_1", "seed", "sea_daisy", T0)
	var p: Dictionary = Revive.planted(s, HERE).plot_1
	check(Revive.water(s, HERE, "plot_1", T0) and not Revive.water(s, HERE, "plot_1", T0), "water helps once in each stage")
	check(Revive.stage(s, p, T0 + 6.1 * H) == 1 and Revive.stage(s, p, T0 + 5.9 * H) == 0, "by a quarter of what was left")
	check(Revive.water(s, HERE, "plot_1", T0 + 6.1 * H), "and again in the next")
	check(Revive.pick(s, HERE, "plot_1", T0 + 6.1 * H).is_empty(), "a young one gives nothing")
	var got := Revive.pick(s, HERE, "plot_1", T0 + 20.0 * H)
	check(got.get("gift") == "sea_daisy" and int(got.n) == 1 and Revive.pick(s, HERE, "plot_1", T0 + 21.0 * H).is_empty(), "a grown one gives as at home")
	Revive.shift(s, -100.0 * H)
	check(Revive.pick(s, HERE, "plot_1", T0 - 60.0 * H).is_empty() and Revive.has_gift(s, HERE, "plot_1", T0 - 55.0 * H), "the same when the clock was put back")
	Revive.set_step(s, HERE, 3, T0)
	check(int(Revive.pick(s, HERE, "plot_1", T0 - 55.0 * H).n) == 2, "and two once the place thrives")


## A plant goes there from the garden and back again, and is as far on as it was.
func dug_up() -> void:
	var s := fresh()
	for hours: float in [0.0, 5.0, 9.0, 40.0]:
		s.state.home.plants.clear()
		var plant := s._add_plant("sea_daisy", Vector2i(2, 2), "long_sand", T0)
		s._advance_plants(T0 + hours * H)
		var now := T0 + hours * H
		var at := int(plant.stage)
		MakeSpace.lift_out(s, plant, now)
		check(Revive.put_in(s, HERE, "plot_1", "potted", "sea_daisy", now) and MakeSpace.potted(s, "sea_daisy") == 0, "a plant from the garden goes in")
		check(Revive.stage(s, Revive.planted(s, HERE).plot_1, now + 1.0) == at, "as grown as it was after %d hours" % hours)
		check(Revive.dig_up(s, HERE, "plot_1", now) == "sea_daisy" and MakeSpace.potted(s, "sea_daisy") == 1, "and comes out again")
		var back := MakeSpace.set_down(s, "sea_daisy", Vector2i(2, 2), now)
		check(not back.is_empty() and int(back.stage) == at and (at == 2 or absf(float(back.stage_ready_utc) - (T0 + (8.0 if at == 0 else 16.0) * H)) < 5.0), "with as long to go")
		s.state.bag.potted.clear()


func kept() -> void:
	var s := fresh()
	Revive.put_in(s, HERE, "plot_1", "seed", "pigface", T0)
	Revive.put_in(s, HERE, "plot_2", "seed", "pigface", T0)
	var again := Sim.new(main.content, 7)
	again.resume(SaveFile.decode(SaveFile.encode(s.state)), T0 + 48.0 * H)
	check(Revive.step(again, HERE) == 1 and Revive.planted(again, HERE).size() == 2, "it goes on while the game is closed")


func by_hand() -> void:
	light("day")
	sim.mark_seen("made")
	await stand_on("long_sand")
	sim.state.places.dunes.visits = 1
	sim.state.bag.seeds = {"pigface": 2, "taro": 1}
	main.walker.enter(Vector2i(7, -4), main.shore.at, main.shore.can_walk)
	sim.walk_in(main.clock.now())
	await wait(1.0)
	check(sim.here() == HERE, "standing in the dunes")
	check(Guide.ideas(sim, main.clock.now()).any(func(i: Dictionary) -> bool: return i.id == "beds"), "Nipper has an idea about the hollows")
	await touch_bed("plot_1")
	await until(func() -> bool: return main.hud.cloth.open, "a touch on a hollow opens the satchel", 20.0)
	check(main.hud.cloth.things.size() == 1 and main.hud.cloth.things[0].id == "pigface", "with only what would grow there")
	await picture("beds_choose")
	main.satchel._choose(main.hud.cloth.things[0], 0)
	await wait(1.5)
	check(Revive.planted(sim, HERE).has("plot_1") and not main.hud.cloth.open, "and it is planted")
	await touch_bed("plot_1")
	await until(func() -> bool: return Revive.planted(sim, HERE).plot_1.has("cared"), "a touch on a seedling waters it", 20.0)
	Revive.put_in(sim, HERE, "plot_2", "seed", "pigface", main.clock.now())
	for spot: String in ["plot_1", "plot_2"]:
		Revive.planted(sim, HERE)[spot].t -= 5.0 * H
	await until(func() -> bool: return sim.seen("revived:1"), "the first green comes up while somebody is there", 10.0)
	check(main.shore.inland.extras.get("step") == 1, "and is drawn")
	var had := int(sim.state.bag.gifts.get("pigface", 0))
	await touch_bed("plot_1")
	await touch_button("all")
	await until(func() -> bool: return int(sim.state.bag.gifts.get("pigface", 0)) == had + 2, "Pick all picks both", 20.0)
	await wait(1.0)
	await touch_bed("plot_1")
	await until(func() -> bool: return main.wild._bed == main.beds and main.wild._id == "plot_1", "Dig up lies beside it", 20.0)
	await picture("beds_dig_up")
	main.wild._act("dig")
	check(not Revive.planted(sim, HERE).has("plot_1") and MakeSpace.potted(sim, "pigface") == 1 and not main.hud.is_open(), "it can be dug up")
	var on_page: Array = Tasks.open(sim, main.words).filter(func(t: Dictionary) -> bool: return t.id == "dunes")
	check(on_page.size() == 1 and on_page[0].steps[0].done and on_page[0].steps.size() == 3, "it is on the page, with the first step done")
	await wait(8.0)
	await picture("beds_first")
	await a_card()


## A picture taken there has the bare sand on it as well.
func a_card() -> void:
	Revive.set_step(sim, HERE, 3, main.clock.now())
	for i in Dunes.PLOTS.size():
		if not Revive.planted(sim, HERE).has(Dunes.PLOTS[i]):
			Revive.plant(sim, HERE, Dunes.PLOTS[i], ["pigface", "sea_daisy", "silver_grass", "coconut", "sea_spinach", "beach_glory"][i], main.clock.now() - 100.0 * H)
	await wait(Dunes.SLOW + 2.0)
	var cards: Postcards = main.postcards
	cards.open()
	await wait(1.0)
	await picture("beds_frame")
	await cards._do("take")
	await wait(1.0)
	check(cards.framing, "the camera stays up for another")
	cards.close()
	cards.show_card(cards.kept, Callable())
	await wait(1.0)
	check(cards.page.card.before != null and cards.page.card.picture != null, "a card from there has then and now")
	check(main.person.visible and main.shore.inland.extras.sheets.all(func(s: Array) -> bool: return s[2].visible == (s[0] <= 3 and s[1] >= 3)), "and the place is as it was")
	check(main.shore.inland.extras.beds.values().all(func(b: Array) -> bool: return b[1] == null or b[1].visible), "with everything in its beds")
	await picture("beds_card")
	await tap_at(cards.page._handle.get_global_rect().get_center())
	check(cards.page.card.before == null, "a touch on the picture leaves only today")
	await picture("beds_card_today")
	await tap_at(cards.page._handle.get_global_rect().get_center())
	check(cards.page.card.before != null, "and another brings it back")
	var made: Image = await cards.compose()
	if made and not OS.get_cmdline_user_args().is_empty():
		made.save_png(OS.get_cmdline_user_args()[0] + "/card.png")
	cards.close()


func touch_bed(spot: String) -> void:
	var at := func() -> Vector2: return main.view.unproject_position(main.beds._middle(spot))
	await bring(at)
	await tap_at(at.call())
