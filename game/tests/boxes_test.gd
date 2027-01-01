extends "res://tests/home_base.gd"
## Sea salt, soap, the tune box and the tea box: the rules, then by touch, at home and on a beach.
## godot --headless --path game --fixed-fps 160 -s res://tests/boxes_test.gd

const T0 := 1782000000.0
const TUNE := [0, 2, -1, 4, 5, -1, 3, 1]

var boxes: HomeSet:
	get: return main.furniture.sets.boxes


func _init() -> void:
	Story.switch(false)  # The old beginning. With the story: story_hour_test.gd and story_test.gd.


func play() -> void:
	sim.mark_seen("made")
	sim.state.visit.number = 4
	sim.state.creatures = {}
	salt_rules()
	soap_rules()
	box_rules()
	what_others_see()
	await a_bowl()
	await at_the_bench()
	await a_wash()
	await a_tune()
	await a_pinch()
	await tea_at_home()
	await tea_ashore()


func node(id: String) -> Node3D:
	return main.home.things[int(thing(id).uid)]


func fresh() -> Sim:
	var s := Sim.new(main.content, 7)
	s.start_new(T0)
	s.state.home.items = []
	s.state.home.plants = []
	return s


func bowl_in(s: Sim) -> Dictionary:
	var item := {"id": "clay_bowl", "from_place": "long_sand", "skin": null, "uid": 6000 + s.state.home.items.size(), "tile": [2, 2 + s.state.home.items.size()], "turn": 0, "look": Pottery.tidy({"glaze": "pigface", "rings": Pottery.form("bowl")})}
	s.state.home.items.append(item)
	return item


func salt_rules() -> void:
	var s := fresh()
	check(Salt.where_is(s, T0).how == "salt_make", "without a bowl it says to make one")
	var bowl := bowl_in(s)
	check(Salt.where_is(s, T0).how == "salt_fill" and Salt.can_fill(s, bowl), "an empty bowl can be filled")
	check(Salt.fill(s, bowl, T0) and not Salt.fill(s, bowl, T0) and Salt.stage(s, bowl, T0) == Salt.WATER, "once")
	check(Salt.collect(s, bowl, T0) == 0 and Salt.where_is(s, T0).how == "salt_drying", "nothing comes of it yet")
	check(Salt.stage(s, bowl, T0 + s.walk_seconds() * 0.7) == Salt.RIM, "half way there is a white rim")
	s.state.crab.walks = int(s.state.crab.walks) + 1
	check(Salt.is_dry(s, bowl, T0 + 5.0), "it is dry once the crab gets where it is going")
	check(Salt.collect(s, bowl, T0 + 5.0) == 2 and int(s.state.bag.materials.salt) == 2 and not Salt.is_in(bowl), "a touch takes two")
	check(Salt.can_fill(s, bowl), "and it can be filled again")
	Salt.fill(s, bowl, T0)
	check(Salt.is_dry(s, bowl, T0 + s.walk_seconds() + 1.0), "or it dries by itself, however long nobody walks")
	bowl.look.brine.done_utc = T0 + 100.0
	Salt.shift(s, 50.0)
	check(is_equal_approx(bowl.look.brine.done_utc, T0 + 150.0), "the clock put back moves it along")
	s.put_away(bowl)
	check(not s.state.bag.stored_items[-1].look.has("brine"), "put away, the water is poured out")
	var full := bowl_in(s)
	full.look.stems = [{"id": "sea_daisy"}]
	check(not Salt.can_fill(s, full), "a bowl with flowers in it is not offered")
	for wrong: Variant in [7, "x", [], {"walks": "x", "done_utc": {}, "s": []}]:
		var spoilt := bowl_in(s)
		spoilt.look.brine = wrong
		var said := PackedStringArray()
		Mend._thing(spoilt, said)
		check(not said.is_empty() and Salt.is_dry(s, spoilt, T0), "what can't be read is dry, and nothing is lost: %s" % [wrong])


func soap_rules() -> void:
	var s := fresh()
	s.state.bag.materials.driftwood = 2
	check("soap" not in Workshop.jobs(s), "soap waits for its turn")
	Unfold.met_alone(s, Soap.PART, T0)
	check("soap" in Workshop.jobs(s), "and is at the bench after that")
	s.state.bag.gifts = {"pigface": 1}
	check(Workshop.make(s, "soap", {"of": "driftwood", "paint": "pigface"}).is_empty() and int(s.state.bag.materials.driftwood) == 2, "without a coconut nothing is taken")
	s.state.bag.gifts.coconut = 1
	var got := Workshop.make(s, "soap", {"of": "driftwood", "paint": "pigface"})
	check(got.size() == 2 and got[0].look == {"scent": "pigface", "left": 4}, "two bars, with its scent: %s" % [got])
	check(int(s.state.bag.gifts.get("coconut", 0)) == 0 and int(s.state.bag.gifts.get("pigface", 0)) == 0 and int(s.state.bag.materials.driftwood) == 1, "made of all three")
	check(Workshop.unmake(s, "soap", "driftwood", got) and int(s.state.bag.gifts.coconut) == 1 and int(s.state.bag.gifts.pigface) == 1 and int(s.state.bag.materials.driftwood) == 2, "and all three come back")
	s.state.bag.gifts = {"coconut": 1}
	got = Workshop.make(s, "soap", {"of": "driftwood", "paint": "pigface"})
	check(got.size() == 2 and got[0].look.scent == "", "without the flower it is plain")
	for i in 4:
		check(Soap.use(s, got[0]) == "", "a wash")
	check(s.stored_count("soap") == 1, "after four washes there is none of it left")


func box_rules() -> void:
	var s := fresh()
	HomeTune.keep(s, TUNE)
	var box := {"id": "tune_box", "from_place": "long_sand", "skin": null}
	check(TuneBox.could_learn(s, box), "a new one can learn the tune")
	TuneBox.learn(s, box)
	check(TuneBox.notes(box) == HomeTune.notes(s) and not TuneBox.could_learn(s, box), "and then has it")
	HomeTune.keep(s, [1, 1, 1, 1, 1, 1, 1, 1])
	check(TuneBox.notes(box) == TUNE and TuneBox.could_learn(s, box), "and keeps it when the home has another")
	for wrong: Variant in [null, 4, "x", [1, 2], [1, 2, 3, 4, 5, 6, 7, 8], [0, 0, 0, 0, 0, 0, 0, 0.5], [0, 0, 0, 0, 0, 0, 0, "a"], [-1, -1, -1, -1, -1, -1, -1, -1], [0, 0, 0, 0, 0, 0, 0, 0, 0]]:
		check(TuneBox.checked(wrong).is_empty(), "no tune: %s" % [wrong])
	s.state.bag.materials.merge({"planks": 9, "copper": 9}, true)
	for id: String in ["tune_box", "tea_box"]:
		Patterns.learn(s, id, T0)
	check(s.make("tune_box") and TuneBox.notes(s.state.bag.stored_items[-1]) == HomeTune.notes(s), "one that is made knows the tune of the home")
	s.state.bag.stored_items = []
	check(not s.can_make("tea_box"), "a tea box wants two cups")
	var cups := []
	for glaze: String in ["pigface", "sky_daisy"]:
		cups.append({"id": "clay_cup", "from_place": "x", "skin": null, "look": Pottery.tidy({"glaze": glaze, "rings": Pottery.form("cup")})})
	s.state.bag.stored_items = cups.duplicate(true)
	check(s.make("tea_box") and s.stored_count("clay_cup") == 0 and s.state.bag.stored_items[-1].parts.size() == 2, "and has them in it")
	var tea: Dictionary = s.state.bag.stored_items[-1]
	TeaBox.fill(s, tea, "nonsense")
	check(TeaBox.blend(tea) == "", "only tea goes in")
	TeaBox.fill(s, tea, "ginger")
	check(TeaBox.blend(tea) == "ginger", "the tea is in it")


func what_others_see() -> void:
	var c: Content = main.content
	for each: Array in [
		[{"id": "tune_box", "look": {"notes": TUNE, "x": "rude"}}, {"notes": TUNE}],
		[{"id": "tune_box", "look": {"notes": ["rude"]}}, {}],
		[{"id": "soap", "look": {"scent": "rude", "left": 99}}, {"scent": "", "left": 4}],
		[{"id": "soap", "look": {"scent": "pigface", "left": 2}}, {"scent": "pigface", "left": 2}],
		[{"id": "tea_box", "look": {"blend": "ginger+taro", "open": true}}, {"blend": "ginger+taro", "open": true}],
		[{"id": "tea_box", "look": {"blend": "rude words"}}, {}]]:
		check(Friends._tidy_look(each[0]) == each[1], "a friend sees %s as %s, not %s" % [each[0], each[1], Friends._tidy_look(each[0])])
		if not each[1].is_empty():
			var gift := Presents.tidy(c, {"kind": "stored", "id": each[0].id, "look": each[0].look, "many": 1})
			check(gift.get("look") == each[1], "and so it is in a present: %s" % [gift])


func tokens() -> Array:
	return main.arrange.tokens.map(func(t: Dictionary) -> String: return t.kind)


func press(kind: String) -> void:
	await until(func() -> bool: return kind in tokens(), "%s lies beside it: %s" % [kind, tokens()], 8.0)
	for t: Dictionary in main.arrange.tokens:
		if t.kind == kind and t["do"].is_valid():
			t["do"].call()
			return
	check(false, "%s does something" % kind)


## The garden is empty again, with the player at one side of it.
func clear() -> void:
	sim.state.home.items = []
	main.home.refresh()
	main.arrange.clear()
	main.walker.enter(Vector2i(0, 5), main.home.tile_middle, main.open_at_home)
	await wait(1.5)


func a_bowl() -> void:
	await clear()
	sim.state.bag.stored_items.append({"id": "clay_bowl", "from_place": "long_sand", "skin": null, "look": Pottery.tidy({"glaze": "pigface", "rings": Pottery.form("bowl")})})
	var bowl := sim.place_stored("clay_bowl", Vector2i(3, 3), 0, main.clock.now())
	main.home.refresh()
	await tap_thing("clay_bowl", Vector3(0, 0.1, 0))
	await until(func() -> bool: return bowl.look.get("full", false), "a touch still pours fresh water")
	await press("sea")
	await until(func() -> bool: return Salt.is_in(bowl), "sea water goes in")
	await picture("salt_water")
	await wait(1.0)
	await tap_thing("clay_bowl", Vector3(0, 0.1, 0))
	await wait(3.0)
	check(Salt.is_in(bowl), "a touch before it is dry takes nothing away")
	bowl.look.brine.done_utc = main.clock.now() + sim.walk_seconds() * 0.3
	await until(func() -> bool: return int(bowl.look.brine.s) == Salt.RIM, "a rim is seen")
	await picture("salt_rim")
	bowl.look.brine.done_utc = main.clock.now() - 1.0
	await until(func() -> bool: return int(bowl.look.brine.s) == Salt.DRY, "then only salt")
	await picture("salt_dry")
	await tap_thing("clay_bowl", Vector3(0, 0.1, 0))
	await until(func() -> bool: return int(sim.state.bag.materials.get("salt", 0)) == 2, "and a touch takes it")
	await wait(2.0)


func at_the_bench() -> void:
	await clear()
	Unfold.met_alone(sim, Soap.PART, main.clock.now())
	sim.state.bag.gifts.coconut = 2
	var bench := put("workbench", Vector2i(2, 2))
	await tap_thing("workbench", Vector3(0, 0.6, 0))
	var craft: Node = main.furniture.sets.craft
	await until(func() -> bool: return is_instance_valid(craft.picking), "the bench opens")
	craft._to_job("soap")
	craft.making.choose("soap")
	craft.making.changed.emit()
	await wait(1.0)
	check(craft.making.colours == [""] + Soap.scents(sim), "the flowers they have are there to choose from")
	craft.making.look.paint = "pigface"
	craft.making.changed.emit()
	await wait(1.0)
	await picture("soap_bench")
	craft.making.made.emit()
	check(sim.stored_count("soap") == 2 and int(sim.state.bag.gifts.pigface) == 2, "two bars go into the satchel")
	craft.making.unmade.emit()
	check(sim.stored_count("soap") == 0 and int(sim.state.bag.gifts.pigface) == 3, "Put back undoes it")
	craft.making.made.emit()
	await wait(1.0)
	craft.making.done.emit()
	await wait(2.0)
	check(not bench.is_empty() and sim.stored_count("soap") == 2, "and they are kept")


func a_wash() -> void:
	await clear()
	put("rain_barrel", Vector2i(2, 3))
	await tap_thing("rain_barrel", Vector3(0, 0.5, 0))
	await wait(3.0)
	main.hands.keep_warm(int(thing("rain_barrel").uid))
	await press("soap")
	var suds: Suds = main.pastimes.named("suds")
	await until(func() -> bool: return suds.on, "the wash begins")
	check(suds._bubbles.size() == Suds.WITH_SOAP, "with more bubbles")
	await wait(1.0)
	suds._swirl(0.7, 1.0)
	await wait(1.0)
	await picture("soap_wash")
	suds._swirl(1.0, 1.0)
	await until(func() -> bool: return suds.clean, "it is clean")
	check(Wardrobe.items(sim).any(func(i: Dictionary) -> bool: return i.get("scent", "") == "pigface"), "and smells of the flower")
	check(sim.state.bag.stored_items.any(func(i: Dictionary) -> bool: return i.id == "soap" and int(i.look.left) == 3), "one wash has gone from one bar")
	suds.leave()
	await wait(1.0)
	put("soap", Vector2i(4, 4))
	await wait(1.0)
	await picture("soap")


func a_tune() -> void:
	await clear()
	HomeTune.keep(sim, TUNE)
	var box := put("tune_box", Vector2i(3, 3))  # Given by somebody without a tune.
	await tap_thing("tune_box", Vector3(0, 0.3, 0))
	await wait(3.0)
	check(not boxes.is_playing(int(box.uid)), "an empty one says so")
	await press("this_tune")
	await until(func() -> bool: return boxes.is_playing(int(box.uid)), "it plays what it has learnt")
	await wait(1.4)
	check(boxes._song.lid.rotation.x < -1.0, "with its lid open")
	await picture("tune_box")
	check("this_tune" not in tokens(), "there is nothing to learn when it is the same")
	await until(func() -> bool: return not boxes.is_playing(int(box.uid)), "and stops by itself", 20.0)
	await until(func() -> bool: return node("tune_box").get_child_count() == 1, "one drawing again")
	check((node("tune_box").get_child(0) as MeshInstance3D).mesh == ObjectModels.get_mesh("tune_box"), "and shut")
	await tap_thing("tune_box", Vector3(0, 0.3, 0))
	await until(func() -> bool: return boxes.is_playing(int(box.uid)), "a touch plays it")
	boxes.put_away(box)
	sim.put_away(box)
	main.home.refresh()
	await wait(0.5)
	check(not boxes.is_playing(int(box.uid)), "put away, it is quiet")


func a_pinch() -> void:
	await clear()
	sim.state.bag.materials.salt = 2
	sim.state.bag.gifts.taro = 3
	var now: float = main.clock.now()
	check(Kitchen.cook(sim, ["taro"], now, false, true) != "" and int(sim.state.bag.materials.salt) == 1, "a pinch goes in the pot")
	var dish: String = sim.state.kitchen.salted.keys()[0]
	Kitchen.take_bowl(sim, dish)
	Kitchen.eaten(sim, now, dish)
	check(is_equal_approx(Kitchen.hours(sim, now), 6.0) and int(sim.state.kitchen.salted[dish]) == 0, "and the meal does good for half as long again")
	Kitchen.eaten(sim, now + 60.0, dish)
	check(is_equal_approx(Kitchen.hours(sim, now + 60.0), 6.0 - 1.0 / 60.0), "a plain one after it takes nothing away")
	put("fire_ring", Vector2i(3, 3))
	for i in 2:  # Lit, and then touched.
		if not main.hud.cloth.open:
			await tap_thing("fire_ring", Vector3(0, 0.2, 0))
			await wait(3.0)
	check(main.hud.cloth.open and main.satchel.mode == "cooking", "the tray for the pot")
	check(main.hud.cloth.things.any(func(t: Dictionary) -> bool: return t.kind == "pinch"), "salt lies among what could go in")
	main.cooking.act({"kind": "pinch", "id": "pinch"})
	await wait(1.0)
	await picture("salt_pot")
	check(main.cooking.pinch and int(sim.state.bag.materials.salt) == 1, "it is only used once it is cooked")
	main.cooking.act({"kind": "food", "id": "taro"})
	main.cooking.start()
	check(int(sim.state.bag.materials.salt) == 0 and not main.cooking.pinch, "and then it is")
	await until(func() -> bool: return not main.cooking.busy(), "it is cooked", 20.0)
	await wait(3.0)


func tea_at_home() -> void:
	await clear()
	Tea.of(sim).blends = {"ginger": main.clock.now(), "ginger+taro": main.clock.now() - 9.0}
	Tea.of(sim).n = 2
	for glaze: String in ["pigface", "sky_daisy"]:
		sim.state.bag.stored_items.append({"id": "clay_cup", "from_place": "x", "skin": null, "look": Pottery.tidy({"glaze": glaze, "rings": Pottery.form("cup")})})
	Patterns.learn(sim, "tea_box", main.clock.now())
	sim.state.bag.materials.driftwood = 9
	check(sim.make("tea_box"), "a tea box can be made")
	var box := sim.place_stored("tea_box", Vector2i(3, 3), 0, main.clock.now())
	check(not box.is_empty(), "and put down")
	main.home.refresh()
	await tap_thing("tea_box", Vector3(0, 0.3, 0))
	await until(func() -> bool: return HomeSet.own(box, "open", false), "a touch opens it")
	await press("blend")
	await until(func() -> bool: return main.hud.cloth.out > 0.9, "the teas are laid out")
	await picture("tea_box_tray")
	boxes.act({"kind": "blend", "id": "ginger+taro"})
	await until(func() -> bool: return TeaBox.blend(box) == "ginger+taro", "the one that is chosen goes in")
	await wait(3.0)
	await picture("tea_box")
	await tap_thing("tea_box", Vector3(0, 0.3, 0))
	await until(func() -> bool: return not HomeSet.own(box, "open", false), "and another touch shuts it")
	sim.put_away(box)
	main.home.refresh()
	await wait(1.0)


func tea_ashore() -> void:
	for id: String in Named.all():  # Everybody is known, and nobody has news.
		Named.of(sim)[id] = Named.NEW.duplicate(true)
		Named.of(sim)[id].days = 9
		for c: Dictionary in Named.chapters(id):
			Named.of(sim)[id].told[c.id] = main.clock.now() - 99.0 * 86400.0
	main.ashore.go_down()
	await until(func() -> bool: return main.mode == main.Mode.SHORE and not main.walker.is_walking(), "down on the beach", 60.0)
	await wait(3.0)
	main.hud.close()
	await wait(1.0)
	var item: Dictionary = TeaBox.carried(sim)
	check(main.satchel._what_to_do({"kind": "stored", "id": "tea_box", "key": Sim.look_key(item)}).has("says"), "the satchel offers it here")
	var before := sim.stored_count("tea_box")
	var stood: Vector2i = main.walker.tile + Vector2i(3, 0)
	main.whereabouts._told.long_sand.marram = {"at": stood}
	await until(func() -> bool: return main.whereabouts.spots.long_sand.has("marram"), "Marram is on the sand")
	boxes.ashore(item)
	var sits := SitAshore.of(main)
	check(sits.on, "they sit down")
	await until(func() -> bool: return main.person.action == "floor", "on the sand")
	await until(func() -> bool: return main.pastimes._next.modulate.a > 0.9, "the next step is on show")
	main.pastimes._step.do.call()
	check(sim.is_warm(main.clock.now()), "the tea warms")
	await until(func() -> bool: return sits.guest != "", "somebody comes", 25.0)
	await wait(1.0)
	main.pastimes._step.do.call()
	await wait(3.0)
	await picture("tea_ashore")
	main.wild.company.who = "nell"  # As if somebody sat by the hamper.
	check(sits._nearest().is_empty(), "nobody else comes while somebody is here for the hamper")
	main.wild.company.who = ""
	sits.back()
	await wait(2.0)
	check(main.mode == main.Mode.SHORE and main.person.action == "" and sim.stored_count("tea_box") == before and not is_instance_valid(sits._things), "all of it is packed up again")
	await until(func() -> bool: return main.whereabouts.spots.long_sand.ones.marram.tile == stood, "and Marram goes back")
	boxes.ashore(item)
	await wait(1.0)
	main.ashore.leave_now()
	await wait(2.0)
	check(not sits.on and main.mode != main.Mode.PASTIME and sim.stored_count("tea_box") == before, "going home ends it, and nothing is lost")
