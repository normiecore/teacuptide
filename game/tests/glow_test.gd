extends "res://tests/walls_test.gd"
## A lamp on the player's own pot, a coloured window, a framed painting and a garland of dried fruit: made of the player's
## own things, touched where they stand, seen by friends without the picture, and taken apart with nothing lost.
## godot --headless --path game --fixed-fps 160 -s res://tests/glow_test.gd
## The pictures of them are taken by tests/glow_shot.gd.

const Models := preload("res://look/models/home/glow.gd")
const HOUR := 3600.0

var pot := {}  ## A pot of the player's own, as it came off the wheel.
var painted := ""


func play() -> void:
	sim.state.bag.stored_items.clear()
	for id: String in ["pot_lamp", "framed_painting", "coloured_window", "fruit_garland"]:
		Patterns.learn(sim, id, main.clock.now())
	own_pot()
	own_painting()
	fruit_dries()
	triangles()
	await touched_at_home()


func materials() -> void:
	sim.state.bag.materials = {"driftwood": 90, "stone": 90, "fibre": 90, "wax": 9, "bark": 9, "reeds": 9, "glass": 18, "copper": 9, "shells": 18, "cloth": 9, "rope": 9}


func own_pot() -> void:
	materials()
	var rings := Pottery.form("teapot")
	pot = {"id": "clay_teapot", "from_place": "long_sand", "skin": null, "look": {"rings": rings, "glaze": "banksia", "bands": [[0.5, "white"]]}}
	check(not sim.can_make("pot_lamp"), "a lamp needs a pot")
	sim.state.bag.stored_items.append(pot.duplicate(true))
	check(sim.make("pot_lamp") and sim.stored_count("clay_teapot") == 0, "the teapot is its foot")
	var lamp: Dictionary = sim.next_stored("pot_lamp")
	check(lamp.parts == [pot], "just as it was made")
	var own := Models.own_look(lamp)
	var mesh := Models.own_mesh("pot_lamp", own)
	check(Better.parts_of(mesh)[0][Mesh.ARRAY_VERTEX].size() != Better.parts_of(ObjectModels.get_mesh("pot_lamp"))[0][Mesh.ARRAY_VERTEX].size(), "and it can be seen")
	for bad: String in ["", "{}", "[]", "{\"parts\": [3]}", "{\"parts\": [{\"id\": \"unknown\", \"look\": {}}]}"]:
		for id: String in ["pot_lamp", "pot_lamp_off", "framed_painting", "hung_framed_painting", "coloured_window_day", "fruit_garland"]:
			check(Models.own_mesh(id, bad).get_surface_count() == 1, "%s is drawn, whatever it was given: %s" % [id, bad])
	sim.unmake("pot_lamp")
	check(sim.next_stored("clay_teapot").look == pot.look and int(sim.state.bag.materials.wax) == 9, "and the teapot comes back")


func a_view() -> Image:
	var view := Image.create_empty(64, 48, false, Image.FORMAT_RGB8)
	for y in 48:  # An evening sky, the sea and a beach.
		for x in 64:
			var c := Color("f2a26b").lerp(Color("7fb6cf"), y / 26.0) if y < 26 else Color("2d6f96") if y < 38 else Color("e8cf94")
			view.set_pixel(x, y, Color("fff0b8") if Vector2(x - 44, y - 13).length() < 6.0 else Color("4f7f4a") if y > 18 and y < 27 and absf(x - 16) < (y - 16) * 1.3 else c)
	return view


func own_painting() -> void:
	painted = Paintings.add(sim, a_view())
	sim.state.bag.stored_items.append({"id": "painting", "from_place": "long_sand", "skin": null, "look": {"painting": painted}})
	check(sim.make("framed_painting"), "a painting goes into a frame")
	var framed: Dictionary = sim.next_stored("framed_painting")
	check(Paintings.is_shown(sim, painted), "a picture in a frame counts as shown")
	check(Presents.stays(sim, "stored", "framed_painting", framed) == "stays_painting", "it can't be given away")
	check(not painted in JSON.stringify(Friends.thing_for(framed)), "friends don't get it: %s" % [Friends.thing_for(framed)])
	var bare := Models.own_mesh("framed_painting", "{\"parts\": [{\"id\": \"painting\", \"look\": {}}], \"look\": {}}")
	check(bare.surface_get_array_len(0) < Models.own_mesh("framed_painting", Models.own_look(framed)).surface_get_array_len(0), "they see canvas")
	sim.unmake("framed_painting")
	check(sim.next_stored("painting").look.painting == painted, "taken apart, the painting is there again")


func fruit_dries() -> void:
	var now: float = main.clock.now()
	var rack := put("drying_rack", Vector2i(2, 2))
	sim.state.bag.gifts = {"starfruit": 2, "mango": 1, "lychee": 1, "coconut": 1, "pandanus": 1}
	check(Holds.put(sim, rack, "gift", "coconut", now) < 0 and Holds.put(sim, rack, "gift", "pandanus", now) < 0, "neither of those dries on a string")
	for id: String in ["starfruit", "starfruit", "mango", "lychee"]:
		check(Holds.put(sim, rack, "gift", id, now) >= 0, "%s can be hung up" % id)
	check(not sim.can_make("fruit_garland") and Dried.short(sim, "fruit_garland") == 3, "fresh fruit won't do")
	for each: Dictionary in rack.look.on:
		each.t -= 25.0 * HOUR
	sim.state.last_seen_utc = now
	check(sim.can_make("fruit_garland"), "a day later it will")
	check(sim.make("fruit_garland"), "and a garland is made")
	var made: Dictionary = sim.next_stored("fruit_garland")
	check(made.look.dried == ["starfruit", "lychee", "mango"], "of three kinds, as there were: %s" % [made.look])
	check(Dried.hanging(sim).size() == 1, "one is left on the rack")
	Holds.put(sim, rack, "gift", "coast_rosemary", now)
	sim.state.bag.gifts.pigface = 1
	Holds.put(sim, rack, "gift", "pigface", now)
	var had := all_fruit()
	var hung := Holds.count(rack)
	sim.unmake("fruit_garland")
	check(Holds.count(rack) == 4 and all_fruit() == had + 3 - (4 - hung), "what has room hangs on the rack again, dry, and the rest is in the satchel")
	check(Dried.hanging(sim).size() == 1 + 4 - hung, "still dry")
	check(int(sim.state.bag.materials.rope) == 9 and int(sim.state.bag.materials.shells) == 18, "with the rope and the shells")
	check(Friends._tidy_look({"id": "fruit_garland", "look": {"dried": ["mango", "stone", 4, "fig", "fig", "fig"]}}).dried == ["mango", "fig", "fig"], "friends see only fruit there is")
	check(not Friends._tidy_look({"id": "coloured_window", "look": {"design": "a word"}}).has("design"), "and only pictures there are")
	sim.put_away(rack)
	check(Holds.count(rack) == 0 or all_fruit() > 0, "put away, the rack gives back what hung on it")
	sim.state.home.items.clear()
	sim.state.bag.stored_items.clear()
	main.home.refresh()


func all_fruit() -> int:
	return Dried.FRUITS.reduce(func(n: int, id: String) -> int: return n + int(sim.state.bag.gifts.get(id, 0)), 0)


## No more than 2,000 on one tile, whatever went into it.
func triangles() -> void:
	var count := func(mesh: Mesh) -> int: return mesh.surface_get_array_index_len(0) / 3
	for id: String in ["clay_pot", "clay_vase", "clay_jar", "clay_jug", "clay_teapot"]:
		var n: int = count.call(Models._lamp({"id": id, "look": {"rings": Pottery.form(Pottery.made_as(id)), "glaze": "ginger", "bands": [[0.4, "white"]]}}, true))
		print("a lamp on a %s: %d" % [id, n])
		check(n <= 2000, "%s: %d triangles" % [id, n])
	for design: String in Models.DESIGNS:
		var n: int = count.call(Models._pane(design, "_day"))
		print("window, %s: %d" % [design, n])
		check(n <= 2000, "%s: %d triangles" % [design, n])
	for id: String in Dried.FRUITS:
		var n: int = count.call(Models.own_mesh("fruit_garland", ",".join([id, id, id])))
		print("garland of %s: %d" % [id, n])
		check(n <= 2000, "%s: %d triangles" % [id, n])
	for id: String in ["framed_painting", "hung_framed_painting"]:
		var n: int = count.call(Models._framed(painted, id.begins_with("hung")))
		print("%s: %d" % [id, n])
		check(n <= 2000, "%s: %d triangles" % [id, n])


func touched_at_home() -> void:
	draw_house()
	main.light_override = "day"
	main.walker.enter(Vector2i(3, 3), main.home.tile_middle, main.open_at_home)
	await wait(1.5)
	await recentre()
	var window := await hang("coloured_window", WALL, 0)
	var garland := await hang("fruit_garland", Vector2i(3, 1), 0)
	garland.look = {"dried": ["starfruit", "mango", "fig"]}
	take("framed_painting")
	sim.state.bag.stored_items[-1].parts = [{"id": "painting", "from_place": "long_sand", "skin": null, "look": {"painting": painted}}]
	await let_go_at(before.bind(Vector2i(4, 1), 0))
	var frame := Hanging.at(sim, Vector2i(4, 1), 0)
	check(frame.get("id") == "hung_framed_painting" and Paintings.of_thing(frame) == painted, "a frame hangs with the painting in it")
	sim.state.bag.stored_items.append({"id": "pot_lamp", "from_place": "long_sand", "skin": null, "parts": [pot.duplicate(true)]})
	var lamp := sim.place_stored("pot_lamp", Vector2i(1, 2), 0, main.clock.now())
	main.home.refresh()
	await wait(2.5)
	check(main.home.drawn(window) == "coloured_window_day", "by day its colours are on the floor")

	await tap_it(window)
	await until(func() -> bool: return Models.design_of(window) == "shell", "a touch brings the next picture")
	await tap_it(garland)
	await until(func() -> bool: return sim.seen("used:fruit_garland"), "the garland swings")
	await wait(2.0)
	check(main.home.things[int(garland.uid)].transform.is_equal_approx(main.home.rest_of(garland)), "and hangs still again")
	await tap_it(frame)
	await until(func() -> bool: return sim.seen("said:shell_frame"), "they look at their painting")
	var was: bool = sim.is_on(lamp)
	await tap_it(lamp)
	await until(func() -> bool: return sim.is_on(lamp) != was, "the lamp answers to a touch")
	sim.switch(lamp) if not sim.is_on(lamp) else null
	main.light_override = "night"
	await wait(6.0)
	check(main.home.drawn(window) == "coloured_window_night", "at night nothing shines through it")
