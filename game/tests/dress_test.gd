extends "res://tests/home_base.gd"
## Dresses a small crab and a frog by touch alone: a hat pulled out of the sewing basket and let go over them, what they
## think of it, taking it back, dyeing it where it sits, and the same from their page in the book.
##   godot --headless --path game --fixed-fps 160 -s res://tests/dress_test.gd [-- FOLDER, for pictures]


func _init() -> void:
	Story.switch(false)  # A new home that skips its first hour: with the story, that hour and the parts after it still hold back what this is about.


func play() -> void:
	main.nipper._hush = 99.0
	for id: String in ["straw_hat", "neckerchief", "bell_ribbon", "gumnut_hat"]:
		Wardrobe.find(sim, id, main.clock.now())
	put("sewing_basket", Vector2i(3, 3))
	come_home("pebble")
	come_home("dapple")
	sim.state.creatures["tree_frog"] = {"step": "settled", "since_utc": main.clock.now() - 90000.0}
	put("water_bowl", Vector2i(1, 4))
	sim.tick(main.clock.now())
	main.home.refresh()
	main.home.show_animals()
	main.crabs._show_home()
	await wait(3.0)
	await a_hat_on_a_crab()
	await one_it_turns_down()
	await missed()
	await a_colour()
	await the_frog()
	await from_its_page()
	await somebody_with_a_name()
	await the_same_at_home()
	await no_name_twice()
	await kept()


func come_home(kind: String) -> void:
	sim.crabs.data.waiting["long_sand"] = {"kind": kind, "glaze": 0, "from_utc": main.clock.now(), "met": false, "shell": "shell_ridged"}
	sim.crabs.bring_home("long_sand", main.clock.now())


func pal(kind: String) -> SmallCrabs.Pal:
	for p in main.crabs.at_home.pals:
		if p.c.kind == kind:
			return p
	return null


func own(id: String) -> Dictionary:
	return Wardrobe.items(sim).filter(func(i: Dictionary) -> bool: return i.id == id)[0]


## Closes the basket and turns to somebody, so that they are in the picture and stay near it.
func see(place: Callable) -> void:
	main.hud.close()
	await wait(1.0)
	await bring(func() -> Vector2: return on_screen(place.call()), Vector2(195, 330))


## Opens the basket and pulls something up out of it. It is in the hand afterwards.
func pull(kind: String, id: String) -> void:
	if not main.hud.cloth.open:
		main.satchel.open("sewing")
	await until(func() -> bool: return main.hud.cloth.out > 0.95, "the basket is laid out")
	var cloth: Cloth = main.hud.cloth
	var index := cloth.things.find_custom(func(t: Dictionary) -> bool: return t.kind == kind and t.id == id)
	check(index >= 0, "%s %s lies there" % [kind, id])
	if index < 0:
		return
	for i in 14:
		var x := cloth.middle_of(index).x
		if x > 50.0 and x < 340.0:
			break
		var by := clampf(195.0 - x, -250.0, 250.0)
		await drag(Vector2(195 - by * 0.5, cloth.middle_of(index).y), Vector2(195 + by * 0.5, cloth.middle_of(index).y))
		await until(func() -> bool: return cloth.glide == 0.0, "the cloth stops sliding")
	var at := cloth.middle_of(index)
	touch(at, true)
	await process_frame
	for i in 6:
		slide_to(at - Vector2(0, 10.0 * (i + 1)), at - Vector2(0, 10.0 * i))
		await process_frame
	check(main.hands.busy(), "pulling it up puts it in the hand")


## Carries what is in the hand over somebody who may be walking, and lets go.
func over(place: Callable, shot := "") -> void:
	await wait(1.2)  # The view goes back out, so that they can all be seen.
	for i in 8:
		await carry(main.hands.finger, (on_screen(place.call()) + Vector2(0, Hands.ABOVE * 0.6)).clamp(Vector2(20, 60), Vector2(370, 800)))
		await wait(0.3)
		if (on_screen(place.call()) + Vector2(0, Hands.ABOVE * 0.6)).distance_to(main.hands.finger) < 14.0:
			break
	await picture(shot)
	touch(main.hands.finger, false)
	await wait(0.6)


func a_hat_on_a_crab() -> void:
	await see(func() -> Vector3: return pal("dapple").middle())
	await pull("garment", str(int(own("straw_hat").uid)))
	await over(func() -> Vector3: return pal("dapple").middle(), "over")
	var who := CrabPlay.key(pal("dapple").c)
	check(Wardrobe.on(sim, who).get("head", {}).get("id") == "straw_hat", "the hat is on it")
	check(pal("dapple").dressed, "and can be seen")
	check(Wardrobe.knows_love(sim, "dapple"), "it's the one it loves")
	check("Dapple" in main.hud.toast_text() or "shade" in main.hud.toast_text(), "and it says so: %s" % main.hud.toast_text())
	await picture("loves")


func one_it_turns_down() -> void:
	await see(func() -> Vector3: return pal("pebble").middle())
	await pull("garment", str(int(own("bell_ribbon").uid)))
	await over(func() -> Vector3: return pal("pebble").middle())
	check(own("bell_ribbon").at == "basket" and Wardrobe.on(sim, CrabPlay.key(pal("pebble").c)).is_empty(), "it hands back what it doesn't care for")
	await picture("wont")


func missed() -> void:
	var before := str(Wardrobe.items(sim))
	await pull("garment", str(int(own("bell_ribbon").uid)))
	await carry(main.hands.finger, Vector2(30, 90))
	touch(main.hands.finger, false)
	await wait(0.5)
	check(str(Wardrobe.items(sim)) == before, "let go over nothing, it is where it was")


func a_colour() -> void:
	await see(func() -> Vector3: return pal("dapple").middle())
	await pull("dye", "pigface")
	await over(func() -> Vector3: return pal("dapple").middle())
	check(own("straw_hat").dye == "pigface", "a flower dyes the hat it has on")


func the_frog() -> void:
	var frog := Kin.settled(sim, "tree_frog")
	check(not frog.is_empty(), "the frog lives here")
	await see(func() -> Vector3: return main.home.animal_middle("tree_frog"))
	await pull("garment", str(int(own("gumnut_hat").uid)))
	await over(func() -> Vector3: return main.home.animal_middle("tree_frog"))
	check(Wardrobe.on(sim, Kin.key(frog)).get("head", {}).get("id") == "gumnut_hat", "a frog can have a hat")
	var bodies: Array = main.dressing._animals_of(frog)
	check(bodies.size() == 1 and bodies[0].get_meta("worn", {}).has("head"), "and is drawn in it")
	await picture("frog")
	main.hud.close()


## Norris, who doesn't care for bright colours, put out in the garden for this.
func somebody_with_a_name() -> void:
	main.hud.close()
	var norris := Animal.make(main.look, "norris", 0)
	main.home.add_child(norris)
	norris.position = main.home.tile_middle(Vector2i(4, 5))
	main.dressing.cast.append(func(id: String) -> Node: return norris if id == "norris" else null)
	var middle := func() -> Vector3: return norris.global_position + Vector3(0, 0.25, 0)
	Wardrobe.find(sim, "woolly_hat", main.clock.now())
	await see(middle)
	await pull("garment", str(int(own("woolly_hat").uid)))
	await over(middle)
	check(own("woolly_hat").at == "basket", "Norris won't have a red hat")
	check(main.hud.toast_text().begins_with("Norris"), "and says so: %s" % main.hud.toast_text())
	own("woolly_hat").dye = "silver_grass"
	check(main.dressing.offer({"who": "norris"}).is_empty(), "nobody offers clothes to somebody they haven't met")
	Named.of(sim).norris = Named.NEW.duplicate(true)
	Named.of(sim).norris.told.first = main.clock.now()
	main.hud.close()
	await wait(1.0)
	main.close.talk(norris, "Norris", ["It's late. It's always late."], Callable(), {"who": "norris"})
	await wait(1.0)
	await tap_at(Vector2(200, 800))
	await wait(0.5)
	check(main.dressing.offer({"who": "norris"}).is_empty(), "it is only offered once")
	await press("Dress up")
	await until(func() -> bool: return main.hud.cloth.out > 0.95, "what he could wear is laid out")
	var things: Array = main.hud.cloth.things
	check(things.all(func(t: Dictionary) -> bool: return Wardrobe.about(t.id if t.kind == "sew" else Wardrobe.by_uid(sim, int(t.id)).id).slot == "head"), "and only hats, because he has a scarf")
	main.satchel._choose(things.filter(func(t: Dictionary) -> bool: return t.id == str(int(own("woolly_hat").uid)))[0], 0)
	await wait(0.5)
	check(Wardrobe.on(sim, "named:norris").get("head", {}).get("id") == "woolly_hat" and norris.get_meta("worn", {}).has("head"), "a grey one is another matter")
	await wait(1.0)
	await picture("norris")
	main.hud.close()
	main.dressing.cast.clear()
	norris.queue_free()


## Sid, once he has moved in and is known: dressed at home, he has it on wherever he is, and is as choosy as ashore.
func the_same_at_home() -> void:
	put("perch_post", Vector2i(5, 2))
	sim.state.creatures["gull"] = {"step": "settled", "since_utc": main.clock.now() - 90000.0}
	Named.of(sim).sid = Named.NEW.duplicate(true)
	for id: String in ["met", "back"]:
		Named.of(sim).sid.told[id] = main.clock.now() - 9 * 86400.0
	sim.tick(main.clock.now())
	main.home.refresh()
	main.home.show_animals()
	var gull := Kin.settled(sim, "gull")
	check(Kin.key(gull) == "named:sid", "at home he is the same one as ashore")
	var hat := Wardrobe.find(sim, "paper_hat", main.clock.now())
	var scarf := Wardrobe.find(sim, "scarf", main.clock.now())
	main.kin.open_page(int(gull.uid))
	await wait(1.0)
	await press("Dress up")
	await until(func() -> bool: return main.hud.cloth.out > 0.95, "his page lays out what he could wear")
	var choose := func(uid: int) -> void: main.satchel._choose(main.hud.cloth.things.filter(func(t: Dictionary) -> bool: return t.id == str(uid))[0], 0)
	choose.call(int(hat.uid))
	await wait(0.5)
	check(hat.at == "basket", "a paper hat isn't for him at home either")
	choose.call(int(scarf.uid))
	await wait(0.5)
	check(Wardrobe.on(sim, "named:sid").get("neck", {}).get("id") == "scarf", "a scarf is, and he has it on ashore too")
	check(main.dressing._animals_of(gull)[0].get_meta("worn", {}).has("neck"), "and it is drawn on him at home")
	check(main.home.animals["gull"].visible and main.dressing._middle_of("named:sid") != Vector3.INF, "where a touch finds him")
	await wait(1.0)
	await picture("sid_at_home")
	main.hud.close()
	Wardrobe.take_off(sim, int(scarf.uid))


## The frog's name isn't offered for a small crab.
func no_name_twice() -> void:
	var c: Dictionary = pal("pebble").c
	var frog := Kin.settled(sim, "tree_frog")
	var had: String = frog.name
	frog.name = sim.crabs.called[c.kind][0] if sim.crabs.called[c.kind][0] != c.name else sim.crabs.called[c.kind][1]
	main.crabs.open_book()
	await wait(0.5)
	var offered := []
	for i in 30:
		main.crabs.book._name_it(int(c.uid))
		offered.append_array(main.hud._sheet.find_children("*", "Button", true, false).map(func(b: Button) -> String: return b.text))
		main.hud.close()
	check(offered.size() > 100 and frog.name not in offered, "nobody else is offered %s" % frog.name)
	frog.name = had
	main.crabs.close_book()
	await wait(0.5)


func from_its_page() -> void:
	await wait(1.0)
	var c: Dictionary = pal("pebble").c
	main.dressing.dress_up(CrabPlay.key(c))
	await until(func() -> bool: return main.hud.cloth.out > 0.95, "what would fit it is laid out")
	var things: Array = main.hud.cloth.things
	check(things.all(func(t: Dictionary) -> bool: return Wardrobe.about(t.id if t.kind == "sew" else Wardrobe.by_uid(sim, int(t.id)).id).slot in Wardrobe.FITS_ANYONE), "and nothing else")
	await picture("dress_up")
	main.satchel._choose(things.filter(func(t: Dictionary) -> bool: return t.id == str(int(own("neckerchief").uid)))[0], 0)
	await wait(0.5)
	check(Wardrobe.on(sim, CrabPlay.key(c)).get("neck", {}).get("id") == "neckerchief", "one touch and it's on")
	await wait(1.0)
	await picture("dressed_up")
	main.hud.close()
	await wait(1.0)
	main.crabs.open_book()
	await wait(0.5)
	main.crabs.book.show_crab(int(c.uid))
	await wait(1.0)
	await picture("page")
	check(button("Dress up") != null, "its page has a way there too")
	await press("Dress up")
	await until(func() -> bool: return main.satchel.mode == "dress" and main.hud.cloth.open, "which lays the clothes out")
	main.satchel._choose(main.hud.cloth.things[0], 0)
	await wait(0.5)
	check(own("neckerchief").at == "basket", "a touch on what it has on takes it off")
	main.hud.close()


func kept() -> void:
	main.save()
	var again := Sim.new(sim.content, 7)
	again.resume(main.save_file.read(), main.clock.now())
	check(Wardrobe.on(again, CrabPlay.key(pal("dapple").c)) == {"head": {"id": "straw_hat", "dye": "pigface"}}, "it is all in the save")
