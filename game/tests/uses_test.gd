extends "res://tests/play_test.gd"
## Uses everything that can be used, with taps and drags alone: clothes, the fire, the table and seats, then an iceberg.
## godot --headless --path game -s res://tests/uses_test.gd
## Add `-- FOLDER` (and a real display) to save a picture after each step.


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	pictures = args[0] if args.size() else ""
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 7)
	await process_frame
	root.size = Vector2i(390, 844)
	Engine.time_scale = 2.0 if pictures else 12.0
	Engine.max_fps = 0
	main = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://uses_test_%d.json" % OS.get_process_id())
	main.save_file.erase()
	root.add_child(main)
	sim = main.sim
	await until(func() -> bool: return main.mode == main.Mode.WAKING and main._page <= 0.05, "the first scene opens")
	(load("res://tests/shot.gd") as Script).furnish(main)
	sim.state.bag.materials = {"driftwood": 9, "stone": 9, "fibre": 9}
	sim.state.bag.gifts = {"pigface": 2, "taro": 2, "sea_spinach": 2, "lilly_pilly": 1}
	for step: String in ["idea", "fire_lit", "cold_told"]:
		sim.state.erase(step)
	main.person.action = ""
	main.crab.drowsy = false
	main.set_mode(main.Mode.HOME)
	main.walker.enter(Vector2i(2, 2), main.home.tile_middle, main.open_at_home)
	main.home.refresh()
	main.home.show_animals()
	main.dressing.refresh()
	await wait(2.0)
	for part: String in OS.get_environment("ONLY").split(",") if OS.has_environment("ONLY") else ["line", "basket", "fire", "table", "small_things", "finds", "iceberg"]:
		await call(part)
	for f in failures:
		printerr("FAILED: " + f)
	print("Uses test passed" if failures.is_empty() else "Uses test failed")
	quit(0 if failures.is_empty() else 1)


func thing(id: String) -> Dictionary:
	return sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == id)[0]


## A tap on a point of a thing, once the view shows it and nothing else would take the touch.
func tap_thing(id: String, on: Vector3) -> void:
	await recentre()
	var uid := int(thing(id).uid)
	var at := func() -> Vector2: return on_screen(main.home.things[uid].global_transform * on)
	await bring(at)
	for i in 8:
		if in_view(at.call()) and int(main.hands.thing_at(at.call()).get("uid", -1)) == uid:
			break
		await drag(Vector2(120, 380), Vector2(200, 380))
		await wait(0.8)
	check(int(main.hands.thing_at(at.call()).get("uid", -1)) == uid, "the %s can be touched (%s instead)" % [id, main.hands.thing_at(at.call()).get("id", "nothing")])
	await tap_at(at.call())


func tap_on_cloth(kind: String, id := "") -> bool:
	var cloth: Cloth = main.hud.cloth
	await until(func() -> bool: return cloth.open and cloth.out > 0.95, "the cloth rolls out for %s" % kind)
	if kind == "cook":  # The button over the tray.
		await tap_act()
		return true
	var index := -1
	for i in cloth.things.size():
		if index < 0 and cloth.things[i].kind == kind and (id == "" or cloth.things[i].id == id):
			index = i
	check(index >= 0, "%s %s is on the cloth: %s" % [kind, id, cloth.things.map(func(t: Dictionary) -> String: return t.kind + ":" + t.id)])
	if index < 0:
		return false
	for i in 12:
		var x := cloth.middle_of(index).x
		if x > 50.0 and x < 340.0:
			break
		var by := clampf(195.0 - x, -250.0, 250.0)
		await drag(Vector2(195 - by * 0.5, cloth.middle_of(index).y), Vector2(195 + by * 0.5, cloth.middle_of(index).y))
		await until(func() -> bool: return cloth.glide == 0.0, "the cloth stops sliding")
	await tap_at(cloth.middle_of(index))
	await wait(0.4)
	if kind == "dish" and main.satchel.mode == "":
		await tap_act()
	return true


func close_cloth() -> void:
	await tap_at(Vector2(195, 250))
	await until(func() -> bool: return not main.hud.cloth.open and main.hud.cloth.out < 0.05, "the cloth rolls away")


func worn(slot: String) -> String:
	return Wardrobe.worn(sim).get(slot, {}).get("id", "")


func line() -> void:
	var uid := int(thing("washing_line").uid)
	var pegs := Wardrobe.on_line(sim, uid)
	check(pegs.size() == 2, "two things hang on the line at first")
	var scarf: int = pegs.keys().filter(func(p: int) -> bool: return pegs[p].id == "scarf")[0]
	await tap_thing("washing_line", ObjectModels.peg(scarf) - Vector3(0, 0.3, 0))
	await touch_button("wear")
	await until(func() -> bool: return worn("neck") == "scarf", "Wear puts the scarf on")
	await picture("scarf")
	var shirt: int = pegs.keys().filter(func(p: int) -> bool: return pegs[p].id == "striped_shirt")[0]
	await tap_thing("washing_line", ObjectModels.peg(shirt) - Vector3(0, 0.3, 0))
	await touch_button("wear")
	await until(func() -> bool: return worn("body") == "striped_shirt", "and the shirt")
	check(Wardrobe.on_line(sim, uid).get(shirt, {}).get("id", "") == "yellow_coat", "the coat takes its peg")
	await tap_thing("washing_line", ObjectModels.peg(scarf) - Vector3(0, 0.3, 0))
	await until(func() -> bool: return Wardrobe.on_line(sim, uid).has(scarf), "an empty peg takes what was put on last")
	await wait(1.0)
	await picture("line")
	# With something in the basket, an empty peg asks what goes on it.
	var boots: Dictionary = Wardrobe.find(sim, "rain_boots", main.clock.now())
	var bow: Dictionary = Wardrobe.find(sim, "bow", main.clock.now())
	var free: int = range(Wardrobe.PEGS.washing_line).filter(func(p: int) -> bool: return not Wardrobe.on_line(sim, uid).has(p))[0]
	await tap_thing("washing_line", ObjectModels.peg(free) - Vector3(0, 0.3, 0))
	await until(func() -> bool: return main.hud.cloth.open and main.satchel.mode == "hang", "an empty peg shows what is in the basket")
	await wait(0.8)
	await picture("hang")
	await tap_on_cloth("garment", str(int(boots.uid)))
	await until(func() -> bool: return boots.at == "line" and int(boots.peg) == free, "a touch hangs it on that peg")
	await tap_on_cloth("garment", str(int(bow.uid)))
	await until(func() -> bool: return bow.at == "line" and not main.hud.cloth.open, "then the next, and the cloth rolls away")
	await wait(0.8)
	await picture("hung")
	for item: Dictionary in [boots, bow]:
		Wardrobe.take_off(sim, int(item.uid))
	main.home.refresh()
	# Or it is pulled out of the basket and let go at the line.
	var where := on_screen(main.home.things[uid].global_transform * (ObjectModels.peg(free) - Vector3(0, 0.32, 0)))
	main.dressing.drop_garment(int(boots.uid), where, where)
	check(boots.at == "line" and int(boots.peg) == free, "let go at a peg, it hangs there")
	Wardrobe.take_off(sim, int(boots.uid))
	main.home.refresh()


func basket() -> void:
	await tap_thing("sewing_basket", Vector3(0, 0.25, 0))
	await tap_on_cloth("sew", "patchwork_jacket")
	check(worn("body") != "patchwork_jacket" and main.hud.cloth.act.get("says") == main.words.satchel.sew, "a touch only says what it is, and offers to sew it")
	await tap_act()
	await until(func() -> bool: return worn("body") == "patchwork_jacket", "the jacket is sewn and on")
	await picture("jacket")
	await wait(4.0)
	check(main.view.zoom > 0.9, "the view goes back out after sewing (%.2f)" % main.view.zoom)
	if await pull_from("sewing_basket", "dye", "pigface"):
		await carry(main.hands.finger, on_screen(main.person.global_position + Vector3(0, 0.8, 0)))
		touch(on_screen(main.person.global_position + Vector3(0, 0.8, 0)), false)
		await wait(0.8)
		check(Wardrobe.items(sim).any(func(i: Dictionary) -> bool: return i.dye == "pigface"), "a flower let go over the player dyes something")
		await picture("dyed")
	await wait(3.0)
	await tap_thing("sewing_basket", Vector3(0, 0.25, 0))
	await tap_on_cloth("sew", "woolly_hat")
	await tap_act()
	await wait(4.0)
	check(worn("head") == "woolly_hat", "the hat is sewn and on")
	await tap_thing("sewing_basket", Vector3(0, 0.25, 0))
	var hat: Dictionary = Wardrobe.items(sim).filter(func(i: Dictionary) -> bool: return i.id == "rain_hat")[0]
	await tap_on_cloth("garment", str(int(hat.uid)))
	check(worn("head") == "rain_hat", "a tap on something in the basket puts it on")
	await close_cloth()
	await wait(3.0)


func pull_from(id: String, kind: String, what: String) -> bool:
	await tap_thing(id, Vector3(0, 0.25, 0))
	var cloth: Cloth = main.hud.cloth
	await until(func() -> bool: return cloth.open and cloth.out > 0.95, "the cloth rolls out")
	for i in cloth.things.size():
		if cloth.things[i].kind == kind and cloth.things[i].id == what:
			var at := cloth.middle_of(i)
			touch(at, true)
			for k in 6:
				await process_frame
				slide_to(at - Vector2(0, 10.0 * (k + 1)), at - Vector2(0, 10.0 * k))
			await process_frame
	check(main.hands.busy(), "pulling the %s up puts it in the hand" % what)
	return main.hands.busy()


func fire() -> void:
	await tap_thing("fire_ring", Vector3(0, 0.3, 0))
	await until(func() -> bool: return sim.is_on(thing("fire_ring")), "a tap lights the fire")
	await wait(1.0)
	await tap_thing("fire_ring", Vector3(0, 0.3, 0))
	await tap_on_cloth("food", "taro")
	await tap_on_cloth("food", "lilly_pilly")
	await tap_on_cloth("cook")
	check(main.cooking.busy(), "it is cooking")
	await picture("stir")
	await until(func() -> bool: return Kitchen.bowls(sim, "berry_cakes") == 2, "berry cakes come out")
	await wait(4.0)
	await tap_at(main.hud.satchel.get_global_rect().get_center())
	await tap_on_cloth("dish", "berry_cakes")
	await until(func() -> bool: return Kitchen.is_fed(sim, main.clock.now()), "a bowl is eaten", 30.0)
	await wait(1.0)
	check(Kitchen.bowls(sim, "berry_cakes") == 1, "one bowl is left")
	await picture("eaten")
	check(main.person.action != "eat", "the bowl is put down")


func table() -> void:
	await tap_thing("table", ObjectModels.PLATE)
	await tap_on_cloth("dish", "berry_cakes")
	await until(func() -> bool: return thing("table").get("holds") != null, "the bowl is on the table")
	await wait(1.5)
	await picture("table")
	await tap_at(Vector2(30, 200))
	await until(func() -> bool: return not main.close.has_view() and main.view.held == 0.0 and not main.hud.cloth.open, "a touch beside it goes back")
	sim.state.kitchen.fed_until_utc = null
	await tap_thing("table", ObjectModels.PLATE)
	await touch_button("eat")
	await until(func() -> bool: return thing("table").get("holds") == null and Kitchen.is_fed(sim, main.clock.now()), "it can be eaten from there", 30.0)
	await wait(1.0)


## Where on the screen a point on a thing is.
func spot_on(id: String, on: Vector3) -> Vector2:
	return on_screen(main.home.things[int(thing(id).uid)].global_transform * on)


## Rests a finger on something until it comes loose, and leaves it there.
func hold_at(at: Vector2) -> void:
	main.hands.finger = at
	touch(at, true)
	await until(func() -> bool: return main.hands.busy() or main.satchel.menu.is_on(), "it comes loose")
	if main.satchel.menu.is_on():  # In the satchel it is carried once the finger moves.
		slide_to(at - Vector2(0, 12), at)
		await until(func() -> bool: return main.hands.busy(), "and comes along")


## A touch on the shelf shows it from close by, with a ring in each free place.
func close_by() -> void:
	var bag: Array = sim.state.bag.keepsakes
	var before: Dictionary = main.view.kept()
	var cloth: Cloth = main.hud.cloth
	var shelf := func() -> Dictionary: return thing("keepsake_shelf")
	var over := func(place: int) -> Vector2: return spot_on("keepsake_shelf", Shelf.places(shelf.call())[place] + Vector3(0, 0.1, 0))
	await tap_thing("keepsake_shelf", Vector3(0, 0.8, 0))
	await until(func() -> bool: return main.shelf.is_on() and cloth.out > 0.95 and main.view.held == 0.0, "a touch shows the shelf from close by")
	check(main.close.has_view() and range(6).all(func(i: int) -> bool: return in_view(over.call(i)) and over.call(i).y < cloth.position.y - 20.0), "all its places can be seen over the tray: %s" % [range(6).map(over)])
	check(over.call(0).distance_to(over.call(1)) > 50.0 and over.call(0).distance_to(over.call(2)) > 50.0, "and touched one at a time")
	await picture("shelf")
	await tap_at(over.call(3))
	await tap_on_cloth("keepsake", "s_teapot")
	check(Shelf.at(shelf.call(), 3).get("id") == "s_teapot" and Shelf.at(shelf.call(), 1).is_empty(), "the teapot goes where the player says: %s %s" % [shelf.call().get("shows"), shelf.call().get("spots")])
	await tap_on_cloth("keepsake", "k_key")
	check(Shelf.at(shelf.call(), 1).get("id") == "k_key", "the next goes in the first place that is free")
	await picture("shelf_filled")
	await tap_at(over.call(0))
	await wait(1.0)
	check("s_sock" in bag and Shelf.at(shelf.call(), 0).is_empty() and Shelf.at(shelf.call(), 3).get("id") == "s_teapot", "a touch takes the needle back, and the others stay where they were")
	check(main.shelf.is_on(), "and the view stays")
	await tap_at(over.call(1))
	await wait(1.0)
	await tap_at(over.call(5))
	await tap_on_cloth("keepsake", "s_sock")
	check(Shelf.at(shelf.call(), 5).get("id") == "s_sock", "the lowest board takes a find as well: %s" % [shelf.call()])
	await tap_at(over.call(5))
	await wait(1.0)
	var vase := {"id": "clay_vase", "from_place": "long_sand", "skin": null, "look": Pottery.tidy({"rings": Pottery.form("pot"), "glaze": "white"})}
	sim.state.bag.stored_items.append(vase)
	main.satchel.fill()
	await wait(0.3)
	await tap_on_cloth("stored", "clay_vase")
	check(Shelf.at(shelf.call(), 5).get("id") == "clay_vase" and sim.stored_count("clay_vase") == 0, "a vase from the wheel stands on the shelf: %s" % [shelf.call()])
	await picture("shelf_vase")
	await tap_at(over.call(5))
	await wait(1.0)
	check(Shelf.at(shelf.call(), 5).is_empty() and sim.stored_count("clay_vase") == 1, "and comes back at a touch")
	sim.state.bag.stored_items.erase(vase)
	await tap_at(Vector2(30, 200))
	await until(func() -> bool: return not main.close.has_view() and main.view.held == 0.0 and not cloth.open, "a touch beside it goes back")
	check(main.view.shot == "home" and absf(main.view.zoom - before.zoom) < 0.02 and absf(main.view.turn - before.turn) < 0.02, "to the view there was")
	var again: Dictionary = JSON.parse_string(JSON.stringify(shelf.call()))
	check(Shelf.spots(again) == [3], "the place is saved")
	again.spots = [9.0]
	check(Shelf.spots(again) == [0], "and one that makes no sense is left out")
	await wait(1.5)
	bag.append("k_button")
	await tap_thing("table", Vector3(0, 0.4, 0))
	await until(func() -> bool: return main.shelf.is_on() and cloth.out > 0.95 and main.view.held == 0.0, "so does the table")
	for id: String in ["s_sock", "k_key", "k_button"]:
		await tap_on_cloth("keepsake", id)
	check(range(3).all(func(i: int) -> bool: return not Shelf.at(thing("table"), i).is_empty()), "three stand on it")
	await picture("table_full")
	await tap_at(Vector2(30, 200))
	await wait(3.0)
	await picture("back_home")
	sim.put_away(thing("table"))
	check(bag.size() == 3, "put away, it hands them all back: %s" % [bag])


## Whatever is put on a table or a shelf can be had back by touching it, by resting a finger on it and by its token, also
## while the table is being moved about. A find can be let go over a shelf, and the dresser says what it is for.
func finds() -> void:
	sim.state.bag.keepsakes = ["s_sock", "s_teapot", "k_key"]
	sim.state.home.items = sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "table")
	sim.state.home.plants = []
	sim.move_thing(thing("table"), Vector2i(2, 4), 0)
	for id: String in ["keepsake_shelf", "tea_dresser"]:
		sim.state.bag.stored_items.append({"id": id, "from_place": "long_sand", "skin": null})
		check(not sim.place_stored(id, Vector2i(1 if id == "tea_dresser" else 4, 2), 0, main.clock.now()).is_empty(), "there is room for the %s" % id)
	thing("table").erase("holds")
	main.home.refresh()
	await wait(1.0)
	var bag: Array = sim.state.bag.keepsakes
	var needle := ObjectModels.PLATE + Vector3(0, 0.1, 0)
	await recentre()
	check(main.uses.lay(thing("table"), "keepsake", "s_sock"), "the needle is on the table: %s" % [thing("table")])
	main.hands.keep_warm(int(thing("table").uid))
	var turn := int(thing("table").turn)
	await wait(1.0)
	await picture("take_off")
	check(main.arrange.tokens.any(func(t: Dictionary) -> bool: return t.kind == "take"), "there is a token to take it off")
	await tap_at(spot_on("table", needle))
	await until(func() -> bool: return main.shelf.is_on() and main.hud.cloth.out > 0.95 and main.view.held == 0.0, "a tap shows the table from close by, also just after it was moved")
	await picture("table_close")
	await tap_at(spot_on("table", needle))
	check("s_sock" in bag, "and another takes the needle off")
	await tap_at(Vector2(30, 200))
	await until(func() -> bool: return not main.close.has_view() and main.view.held == 0.0 and not main.hud.cloth.open, "a tap beside it goes back")
	await wait(1.5)
	check(int(thing("table").turn) == turn, "and the table isn't turned by it")
	main.uses.lay(thing("table"), "keepsake", "s_sock")
	await wait(1.0)
	await hold_at(spot_on("table", needle))
	check(main.hands.carrying.get("id") == "s_sock" and thing("table").get("holds") == null, "a finger resting on the needle lifts it, and not the table: %s" % main.hands.carrying.get("id"))
	await wait(1.5)  # The garden moves up out of the way.
	var over := spot_on("keepsake_shelf", Vector3(0, 0.8, 0))
	await carry(main.hands.finger, over)
	touch(over, false)
	await wait(0.8)
	check(Shelf.shows(thing("keepsake_shelf")) == ["s_sock"], "let go over the shelf, it stands there: %s, %s" % [Shelf.shows(thing("keepsake_shelf")), main.hud.toast_text()])
	await close_by()
	main.hands.finger = spot_on("tea_dresser", Vector3(0, 1.0, 0))
	main.hands.take_out("keepsake", "k_key")
	main.hands.let_go()
	check(main.hud.toast_text() == main.words.cups.not_here and "k_key" in bag, "the dresser says what it is for: %s" % main.hud.toast_text())
	await picture("dresser")


## Taps bare ground that shows, with nothing near enough to take the touch.
func tap_ground() -> void:
	for x in 6:
		for y in 6:
			var tile := Vector2i(x, y)
			var at := on_screen(main.home.global_transform * main.home.tile_middle(tile))
			if in_view(at) and main.open_at_home.call(tile) and main.hands.thing_at(at).is_empty() and not main.nipper.touched_by(at) and tile != main.walker.tile \
					and main.home.tile_under(main.view.project_ray_origin(at), main.view.project_ray_normal(at)) == tile:
				await tap_at(at)
				return
	check(false, "there is bare ground to tap")


func small_things() -> void:
	var on: bool = sim.is_on(thing("lantern"))
	await tap_thing("lantern", Vector3(0, 0.4, 0))
	await until(func() -> bool: return sim.is_on(thing("lantern")) != on, "the lantern goes on and off")
	await tap_thing("water_bowl", Vector3(0, 0.1, 0))
	await until(func() -> bool: return main.person.action == "splash", "the bowl is splashed")
	await until(func() -> bool: return main.person.action == "", "and that ends")
	for id: String in ["bench", "flat_stone", "tarp_shelter"]:
		await tap_thing(id, Vector3(0, 0.35 if id != "flat_stone" else 0.1, 0))
		await until(func() -> bool: return main.person.action in ["sit", "floor"], "sitting on the %s" % id)
		await wait(0.5)
		await picture("sat_" + id)
		await tap_ground()
		await until(func() -> bool: return main.person.action not in ["sit", "floor"] and not main.walker.is_walking(), "getting up from the %s" % id)
	var rug := thing("rug")
	await recentre()
	var found := false
	for i in 8:
		for cell: Vector2i in sim.cells("rug", Sim.tile_of(rug), int(rug.turn)):
			var at := on_screen(main.home.global_transform * main.home.tile_middle(cell))
			var there: Dictionary = main.hands.thing_at(at)
			if not found and in_view(at) and main.open_at_home.call(cell) and there.get("id") == "rug" and not main.nipper.touched_by(at, there):
				found = true
				await tap_at(at)
		if found:
			break
		await drag(Vector2(120, 380), Vector2(200, 380))
		await wait(0.8)
	await until(func() -> bool: return main.person.action in ["sit", "floor"], "sitting on the rug at %s" % [Sim.tile_of(rug)])
	await picture("sat_rug")


func iceberg() -> void:
	Berg.arrive(sim, main.clock.now())
	await until(func() -> bool: return main.shore == null and main.ashore.land() != null and main.ashore.land().berg != null, "the iceberg is by the beach")
	await wait(4.0)
	await picture("berg_from_home")
	main.hud.hush()
	for slot: String in Wardrobe.worn(sim):
		Wardrobe.take_off(sim, int(Wardrobe.worn(sim)[slot].uid))
	await go_ashore()
	sim.state.kitchen.hot_until_utc = null  # The fire at home had warmed them.
	await wait(0.5)
	for i in 3:
		var node := func() -> Vector2: return on_screen(main.shore.berg.finds[i].global_position + Vector3(0, 0.15, 0))
		if i == Berg.FOR_THE_WARM:
			check(not main.shore.berg.finds[i].visible, "the third thing waits for someone warm")
			await until(func() -> bool: return main.person.action == "hug", "someone cold hugs themselves", 40.0)
			await picture("cold")
			await until(func() -> bool: return main.person.action == "", "and hops")
			Kitchen.eaten(sim, main.clock.now())
			await until(func() -> bool: return main.shore.berg.finds[i].visible, "warm now, there is one more thing")
		await bring(node)
		await tap_at(node.call())
		await until(func() -> bool: return sim.state.berg.taken.any(func(t: Variant) -> bool: return int(t) == i), "picking up thing %d on the ice" % i)
		await wait(1.5)
	var seal := func() -> Vector2: return on_screen(main.shore.berg.seal.global_position + Vector3(0, 0.25, 0))
	await bring(seal)
	await tap_at(seal.call())
	await until(func() -> bool: return main.person.action == "floor", "sitting with the seal")
	await wait(3.0)
	check(main.hud.toast_text() == main.words.ice.leans, "the seal leans in")
	await picture("seal")
	check(main.crabs.shell != null and main.crabs._here.kind == "frost", "the frost crab comes to look")
	var shell := func() -> Vector2: return on_screen(main.crabs.shell.global_position + Vector3(0, 0.15, 0))
	await wait(1.0)
	await bring(shell)
	await tap_at(shell.call())
	await until(func() -> bool: return sim.crabs.data.book.has("frost"), "it is met on the ice", 40.0)
	await wait(2.0)
	await picture("frost")
	await until(func() -> bool: return buttons().size() > 0, "it asks to come along", 30.0)
	await picture("frost_card")
	await press("Bring it home")
	await wait(4.0)
	check(sim.crabs.mine().any(func(c: Dictionary) -> bool: return c.kind == "frost"), "and it comes home")
	await go_home()
