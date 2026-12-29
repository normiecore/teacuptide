extends "res://tests/home_base.gd"
## The workbench, feeders and channels: the rules, then by touch in the garden.
## godot --headless --path game --fixed-fps 160 -s res://tests/workshop_test.gd

const T0 := 1782000000.0
const H := 3600.0


func play() -> void:
	making_rules()
	feeder_rules()
	channel_rules()
	await by_hand()


func fresh() -> Sim:
	var s := Sim.new(main.content, 7)
	s.start_new(T0)
	s.state.home.items = []
	s.state.home.plants = []
	s.state.bag.materials = {"driftwood": 20, "stone": 0, "fibre": 0}
	return s


func lay(s: Sim, id: String, x: int, y: int, look: Variant = null) -> Dictionary:
	var item := {"id": id, "from_place": "long_sand", "skin": null, "uid": 5000 + s.state.home.items.size(), "tile": [x, y], "turn": 0}
	if look != null:
		item.look = look
	s.state.home.items.append(item)
	return item


func making_rules() -> void:
	var s := fresh()
	check(Workshop.materials(s) == ["driftwood"], "only what has been found is offered")
	s.state.bag.materials.copper = 1
	check(Workshop.materials(s) == ["driftwood", "copper"], "and more once it has")
	check(Workshop.make(s, "feeder", {"of": "copper"}).is_empty() and int(s.state.bag.materials.copper) == 1, "nothing is taken when there is too little")
	var got := Workshop.make(s, "feeder", {"of": "driftwood", "paint": "pigface", "mark": "dots"})
	check(got.size() == 1 and got[0].look == {"of": "driftwood", "paint": "pigface", "mark": "dots"} and int(s.state.bag.materials.driftwood) == 17, "a feeder is as it was chosen")
	got = Workshop.make(s, "channel", {"of": "driftwood", "paint": "ginger"})
	check(got.size() == 3 and got.all(func(i: Dictionary) -> bool: return i.id == "channel_driftwood" and i.skin == "ginger"), "channels come three at a time, in the colour chosen")
	check(Workshop.tidy({"of": 3, "paint": ["x"], "mark": "later"}) == {"of": "driftwood", "paint": "", "mark": ""}, "a damaged one is a plain one")


func feeder_rules() -> void:
	var s := fresh()
	var f := lay(s, "feeder", 1, 1, {"of": "clay", "paint": "", "mark": ""})
	s.state.bag.gifts = {"lilly_pilly": 4, "taro": 9, "pigface": 1}
	check(Workshop.fill(s, f, "lilly_pilly") == 4 and Workshop.fill(s, f, "taro") == 2 and int(s.state.bag.gifts.taro) == 7, "it takes six helpings and no more")
	check(Workshop.is_fed(s, "clay") and not Workshop.is_fed(s, "copper"), "it is there for whoever likes that kind")
	Workshop.step(s, T0)
	check(not Workshop.step(s, T0 + 3.9 * H) and Workshop.step(s, T0 + 4.1 * H) and Workshop.food(f) == 5, "a helping goes every four hours")
	Workshop.shift(s, -100.0 * H)
	check(not Workshop.step(s, T0 - 96.5 * H) and Workshop.step(s, T0 - 91.9 * H) and Workshop.food(f) == 4, "the same when the clock was put back")
	var again := Sim.new(main.content, 7)
	again.resume(SaveFile.decode(SaveFile.encode(s.state)), T0 + 1000.0 * H)
	f = Workshop.feeders(again)[0]
	check(Workshop.food(f) == 0 and Workshop.left(f).size() == 3 and f.look.eats_utc == null, "somebody away a long time finds it empty, with three seeds: %s" % f.look)
	var before: int = again.state.bag.seeds.values().reduce(func(a: int, b: Variant) -> int: return a + int(b), 0)
	check(Workshop.collect(again, f).size() == 3 and again.state.bag.seeds.values().reduce(func(a: int, b: Variant) -> int: return a + int(b), 0) == before + 3 and Workshop.left(f).is_empty(), "which are theirs")
	f.look = {"of": 4, "food": "x", "left": {"a": 1}, "eats_utc": "never", "n": []}
	Workshop.step(again, T0)
	check(Workshop.food(f) == 0 and Workshop.collect(again, f).is_empty(), "a damaged one is an empty one")
	for of: String in Workshop.OF:
		var who := Wildlife.all().keys().filter(func(id: String) -> bool: return Wildlife.all()[id].where.any(func(w: Dictionary) -> bool: return "feeder:" + of in w.get("likes", [])))
		check(not who.is_empty(), "somebody comes for %s" % of)
		var seats := {"ground": 2}
		var here := Wildlife.about(sim, "home", "day", "clear", {}, 1, func(what: String) -> bool: return what == "feeder:" + of)
		check(who.any(func(id: String) -> bool: return here.any(func(a: Dictionary) -> bool: return a.id == id)) or sim.state.wildlife.met_utc.is_empty(), "and is there for it: %s" % [here])


func channel_rules() -> void:
	var s := fresh()
	lay(s, "rain_barrel", 0, 0)
	for x in [1, 2, 3]:
		lay(s, "channel_driftwood", x, 0)
	lay(s, "channel_clay", 5, 5)
	check(Workshop.running(s).size() == 3, "water runs from the barrel along those that touch")
	var wet := Workshop.watered(s)
	check(wet.has(Vector2i(4, 1)) and not wet.has(Vector2i(2, 2)), "wood waters what is right beside it")
	s.state.home.items[2].id = "channel_copper"
	check(Workshop.watered(s).has(Vector2i(2, 2)), "copper two deep")
	var near := s._add_plant("sea_daisy", Vector2i(3, 1), "long_sand", T0)
	var far := s._add_plant("sea_daisy", Vector2i(5, 4), "long_sand", T0)
	var alone := Sim.new(main.content, 7)
	alone.resume(SaveFile.decode(SaveFile.encode(s.state)), T0 + 1.0)
	s._advance_plants(T0)
	check(near.cared_this_stage and not far.cared_this_stage and absf(near.stage_ready_utc - (T0 + 6.0 * H)) < 5.0, "it is as good as a watering by hand")
	s._advance_plants(T0 + 11.9 * H)
	check(int(near.stage) == 1, "in the next stage as well")
	s._advance_plants(T0 + 12.1 * H)
	check(int(near.stage) == 2 and int(far.stage) == 1, "so what stands beside it is grown first")
	alone.resume(alone.state, T0 + 12.1 * H)
	check(int(alone.state.home.plants[0].stage) == 2, "also while the game is closed")
	s.state.home.items.remove_at(0)
	check(Workshop.running(s).is_empty(), "without the barrel they are dry")


func making() -> Making:
	return main.furniture.sets.craft.making


func by_hand() -> void:
	sim.state.bag.materials.merge({"clay": 9, "copper": 9})
	sim.state.bag.gifts = {"lilly_pilly": 5, "ginger": 1, "coast_rosemary": 2}
	put("workbench", Vector2i(2, 2))
	await tap_thing("workbench", Vector3(-0.5, 0.8, 0))
	await until(func() -> bool: return main.furniture.sets.craft.picking != null, "a touch on the bench begins")
	await wait(1.5)
	await picture("bench")
	await tap_job("feeder")
	check(making() != null and making().job == "feeder", "and what is touched there is made next")
	check(making().look.of == "driftwood" and making().lacking() == "", "of something there is enough of")
	await wait(0.5)
	await tap_at(making().of_middle(1))
	check(making().look.of == "clay", "clay is chosen")
	await drag(making().colour_middle(4), making().colour_middle(0))
	check(making().look.paint == "" and making()._slide > 50.0, "the colours slide along")
	await tap_at(making().colour_middle(making().colours.find("coast_rosemary")))
	check(making().look.paint == "coast_rosemary", "and a colour")
	await tap_at(making().place.call())
	check(making().look.mark == "bands", "a touch on it tries a pattern")
	await wait(0.6)
	await picture("bench_clay")
	await tap_at(making().make_box().get_center())
	check(sim.state.bag.stored_items.any(func(i: Dictionary) -> bool: return i.id == "feeder" and i.look.paint == "coast_rosemary"), "it is made")
	await tap_job("channel")
	await tap_at(making().of_middle(2))
	await wait(0.6)
	await picture("bench_channel")
	await tap_at(making().make_box().get_center())
	check(sim.stored_count("channel_copper") == 3, "three lengths of channel")
	await tap_at(Vector2(195, 80))
	await until(func() -> bool: return making() == null and not main.hud.framing, "a touch beside it steps back")
	await wait(1.5)
	check(main.view.slide.length() < 0.05 and main.hud.satchel_shown(), "and the garden is as it was")
	put("rain_barrel", Vector2i(0, 4))
	for at: Vector2i in [Vector2i(1, 4), Vector2i(2, 4), Vector2i(2, 5)]:
		put("channel_copper", at)
	check(sim.stored_count("channel_copper") == 3, "laid without using up the others")
	sim._add_plant("sea_daisy", Vector2i(3, 4), "long_sand", main.clock.now())
	sim._add_plant("ginger", Vector2i(1, 5), "long_sand", main.clock.now())
	var feeder := sim.place_stored("feeder", Vector2i(4, 2), 0, main.clock.now())
	main.home.refresh()
	await wait(2.0)
	check(sim.state.home.plants.all(func(p: Dictionary) -> bool: return p.cared_this_stage), "the beds beside them are watered")
	check(main.home.drawn(sim.item_at(Vector2i(2, 4), true)).ends_with("~corner~wet") or main.home.drawn(sim.item_at(Vector2i(2, 4), true)).ends_with("~wet"), "and water is drawn in them: %s" % main.home.drawn(sim.item_at(Vector2i(2, 4), true)))
	await tap_thing("feeder", Vector3(0, 0.3, 0))
	await until(func() -> bool: return main.hud.cloth.open, "a touch on an empty feeder opens the satchel")
	check(main.hud.cloth.things.all(func(t: Dictionary) -> bool: return Kitchen.is_edible(sim.content, t.id)), "with what can be eaten")
	main.satchel._choose(main.hud.cloth.things[0], 0)
	await wait(1.5)
	check(Workshop.food(feeder) > 0, "which goes in")
	await picture("garden")
	feeder.look.left = ["taro"]
	main.home.refresh()
	var had := int(sim.state.bag.seeds.get("taro", 0))
	await tap_thing("feeder", Vector3(0, 0.3, 0))
	await until(func() -> bool: return int(sim.state.bag.seeds.get("taro", 0)) == had + 1, "what a guest left is picked up")
