extends "res://tests/home_base.gd"
## Makes a pot, plants it, fills a vase, paints a picture and weaves a rug, by touch alone.
## godot --headless --path game --fixed-fps 160 -s res://tests/home_craft_test.gd


func play() -> void:
	for part: String in OS.get_environment("ONLY").split(",") if OS.has_environment("ONLY") else ["bench", "wheel", "makes", "locked", "kinds", "vase", "easel", "loom", "large"]:
		await call(part)


func page() -> Potting:
	return main.furniture.sets.craft.potting


func stored(id: String) -> Array:
	return sim.state.bag.stored_items.filter(func(i: Dictionary) -> bool: return i.id == id)


func clear() -> void:
	sim.state.home.items = []
	sim.state.home.plants = []
	main.home.refresh()
	main.walker.enter(Vector2i(5, 5), main.home.tile_middle, main.open_at_home)
	await wait(1.5)


## Everything is as it was before something had the screen to itself.
func back_to_normal(after: String) -> void:
	await wait(1.6)
	check(not main.hud.is_open() and not main.hud.framing and main.hud.satchel_shown(), "%s: the game goes on" % after)
	check(absf(main.view.zoom - 1.0) < 0.02 and main.view.slide.length() < 0.05, "%s: the view goes back (%.2f, %s)" % [after, main.view.zoom, main.view.slide])
	check(main.person.action == "", "%s: standing again, not %s" % [after, main.person.action])


func bench() -> void:
	put("workbench", Vector2i(2, 2))
	await tap_thing("workbench", Vector3(-0.5, 0.8, 0))
	await until(func() -> bool: return main.furniture.sets.craft.picking != null, "the bench is worked at")
	await tap_at(Vector2(195, 90))
	await back_to_normal("the bench")
	await clear()


func sit_at_wheel() -> void:
	await tap_thing("potters_wheel", Vector3(-0.66, 0.4, 0))
	await until(func() -> bool: return page() != null and main.person.action == "sit", "sitting at the wheel")
	await wait(1.6)


func clay_at(y: float, side := 0.0) -> Vector2:
	var rings := page().rings
	return page().place.call(y * Pottery.height(rings)) + Vector2(side * Pottery.wide_at(Pottery.outline(rings, 24), y * Pottery.height(rings)) / page().scale_to, 0)


## Where a kind of pottery is on the screen, once its row is slid to it.
func kind_at(id: String) -> Vector2:
	page().bring(page()._kind_at(id))
	return page().pick_middle(page()._kind_at(id))


## Goes to the shapes, if they aren't up, and touches one.
func pick_shape(i: int) -> void:
	if not page().picking:
		await tap_at(page().back_box().get_center())
		check(page().picking, "Back leads to the shapes")
		await wait(0.2)
	await tap_at(page().make_box(i).get_center())
	check(not page().picking, "a touch on a shape opens the tray for it")


func ware_at(id: String) -> Vector2:
	return page().colour_middle(page().choices().find(id))


func wheel() -> void:
	var it := put("potters_wheel", Vector2i(2, 2))
	put("bench", Vector2i(2, 4))  # Between the camera and the wheel.
	var stone: int = sim.state.bag.materials.stone
	await picture("wheel")
	await sit_at_wheel()
	check(page().help != "", "one line of help the first time")
	check(in_view(clay_at(0.0)) and in_view(clay_at(1.0)), "the clay is on the screen")
	await picture("lump")
	var before: Array = page().rings.duplicate(true)
	await drag(clay_at(0.9, 0.8), clay_at(0.9, 0.8) - Vector2(0, 70))
	check(Pottery.height(page().rings) > Pottery.height(before) + 0.05, "sliding up makes it taller (%.3f, was %.3f)" % [Pottery.height(page().rings), Pottery.height(before)])
	await wait(0.6)
	await picture("taller")
	before = page().rings.duplicate(true)
	var wide := Pottery.widest(before)
	await drag(clay_at(0.45, -0.9), clay_at(0.45, -0.9) - Vector2(40, 0))
	check(Pottery.widest(page().rings) > wide + 0.015, "sliding out makes it wider (%.3f, was %.3f)" % [Pottery.widest(page().rings), wide])
	check(page().help == "", "the help goes once it isn't needed")
	await picture("wider")
	await drag(clay_at(0.92, 0.95), clay_at(0.92, 0.95) - Vector2(50, 0))
	await drag(clay_at(0.92, 0.95), clay_at(0.92, 0.95) - Vector2(0, 60))
	await wait(0.4)
	await picture("neck")
	check(page().kinds.map(func(k: Dictionary) -> String: return k.id) == ["", "japan"] and page().shown == "japan", "plain glazes and Japan are there from the start, and Japan is laid out: %s" % [page().kinds])
	check(page().ware == "", "nothing is on the clay before it is chosen")
	await tap_at(kind_at(""))
	await wait(0.6)
	check(page().glaze == Pottery.WHITE, "a touch on plain makes it white")
	var colour := page().colours.find("taro")
	check(colour > 1, "a flower that was picked is a glaze: %s" % [page().colours])
	await tap_at(page().colour_middle(colour))
	await wait(0.2)
	await picture("pouring")
	await wait(0.6)
	check(page().glaze == "taro" and page().poured == 1.0, "a touch on a colour glazes it")
	check(page().ware == Wares.PLAIN and page().bands.is_empty(), "with nothing painted on it")
	var was := page().clay()
	await tap_at(Vector2(60, 60))
	await until(func() -> bool: return page() == null, "a touch elsewhere gets up")
	await back_to_normal("after leaving the clay")
	check(sim.state.bag.materials.stone == stone and str(it.look.clay) == str(was), "the clay is as it was, and nothing was taken")
	await picture("left")
	check(main.home.things.values().all(func(n: Node3D) -> bool: return n.visible), "what was in the way is back")
	await reload_craft()
	check(str(Pottery.tidy(thing("potters_wheel").look.clay)) == str(was), "and still so after closing and opening the game")
	await sit_at_wheel()
	check(str(page().clay()) == str(was), "it goes on from there")
	await tap_at(page().keep_box().get_center())
	await until(func() -> bool: return page() == null, "it is kept")
	await picture("kept")
	await back_to_normal("after keeping it")
	check(int(sim.state.bag.materials.stone) == stone and stored("clay_vase").size() == 1, "one vase, of the clay that came with the wheel: %s" % [sim.state.bag.stored_items])
	check(not thing("potters_wheel").look.has("clay"), "the wheel is empty again")
	sim.state.bag.materials.stone = 0
	await tap_thing("potters_wheel", Vector3(-0.66, 0.4, 0))
	await wait(1.0)
	check(page() == null and "stone" in main.hud.toast_text(), "without clay it says where to find some")
	sim.state.bag.materials.stone = 9
	# A wide one, which is something to plant in.
	await sit_at_wheel()
	for i in 3:
		await drag(clay_at(0.95, 0.9), clay_at(0.95, 0.9) + Vector2(35, 0))
	await picture("bowl")
	await tap_at(page().keep_box().get_center())
	await back_to_normal("after the second")
	check(stored("clay_pot").size() == 1, "a wide one is a pot: %s" % [sim.state.bag.stored_items])
	# Put away in the middle of it.
	await sit_at_wheel()
	main._come_back(main.clock.now() + 200.0)
	await wait(0.5)
	check(page() == null and not main.hud.framing, "coming back after a while finds nobody stuck at the wheel")
	await wait(1.6)  # The game looks up first, and on a busy computer a touch before that is lost.
	await sit_at_wheel()
	main.furniture.put_away(thing("potters_wheel"))
	sim.put_away(thing("potters_wheel"))
	main.home.refresh()
	await back_to_normal("with the wheel gone")
	await clear()


## A touch on what it is for shapes the clay, and what was made before comes back.
func makes() -> void:
	var little: Dictionary = Kin.USUAL.duplicate(true)
	little.merge({"uid": 1, "met": true, "made": {"bowl": {}, "nest": {}}}, true)
	sim.state.kin.mine = [little]
	put("potters_wheel", Vector2i(2, 2))
	await sit_at_wheel()
	check(page().could.size() == 4, "there is a choice")
	var lump: Array = page().clay().rings
	await pick_shape(0)
	await wait(0.8)
	check(str(page().rings) != str(lump), "a touch on a pot makes a pot of the lump")
	await picture("a_pot")
	await drag(clay_at(0.9, 0.8), clay_at(0.9, 0.8) - Vector2(0, 70))
	var pot: Array = page().clay().rings
	await pick_shape(1)
	await wait(0.2)
	var halfway := Pottery.height(page().rings)
	await wait(0.6)
	var bowl: Array = page().clay().rings
	check(page().makes == "bowl" and Pottery.height(bowl) < Pottery.height(pot) - 0.08 and halfway > Pottery.height(bowl), "the pot is drawn down into a bowl (%.3f, %.3f, %.3f)" % [Pottery.height(pot), halfway, Pottery.height(bowl)])
	await picture("a_bowl")
	await pick_shape(3)
	await wait(0.8)
	check(str(page().clay().rings) != str(bowl), "a nest is another shape again")
	await picture("a_nest")
	await tap_at(Vector2(60, 60))
	await until(func() -> bool: return page() == null, "they get up")
	await back_to_normal("after choosing")
	await reload_craft()
	await sit_at_wheel()
	check(page().makes == "nest", "it is still a nest after closing the game, not a %s" % page().makes)
	await pick_shape(0)
	await wait(0.8)
	check(Pottery.alike(page().clay().rings, pot), "and the pot is as it was left")
	await tap_at(page().keep_box().get_center())
	await until(func() -> bool: return page() == null, "it is kept")
	check(thing("potters_wheel").look.keys().all(func(k: String) -> bool: return k not in ["clay", "makes", "shapes"]), "the wheel is empty again")
	await back_to_normal("after keeping it")
	sim.state.kin.mine = []
	sim.state.bag.stored_items = []
	await clear()


## What can't be made yet lies among the shapes with a padlock, and a touch says what opens it.
func locked() -> void:
	sim.state.bag.materials.stone = 9
	put("potters_wheel", Vector2i(2, 2))
	sim.state.pottery.lumps = 3
	await sit_at_wheel()
	check(page().picking and page().shapes_shown() == ["pot", "bowl", "plate", "cup", "tiles"], "the shapes come first, with the next two among them: %s" % [page().shapes_shown()])
	var lump: Dictionary = page().clay()
	await tap_at(page().make_box(3).get_center())
	check(page().picking and "17 more" in page().help and page().makes == "pot" and str(page().clay()) == str(lump), "a cup says how much clay it takes to learn: %s" % page().help)
	check(page().tray_top() > 660.0, "one row of shapes leaves the wheel in view")
	await tap_at(clay_at(0.5))
	check(page() != null and page().picking, "a touch on the clay changes nothing")
	await pick_shape(1)
	await wait(0.8)
	var top := page().tray_top()
	check(top > 640.0, "nor is the second tray high: %s" % top)
	page().bring(page().kinds.size())
	await tap_at(page().pick_middle(page().kinds.size()))
	check("5 more" in page().help and page().ware == "" and page().shown == "japan", "mixing says the same, and nothing else happens: %s" % page().help)
	page().lumps = 7
	page()._say_when(Firing.MIX)
	check("1 more lump of" in page().help, "one lump is one: %s" % page().help)
	await tap_at(kind_at("japan"))
	check(page().help != "", "a pattern says what it is")
	await wait(8.0)
	check(page().help == "", "and the words go again")
	var costs := page().price
	page().price = func(_look: Dictionary, _what: String) -> Dictionary: return {"stone": 1, "copper": 1}
	check(page().lacking() == "1 more copper", "the button says what is short: %s" % page().lacking())
	page().price = costs
	check(page().lacking() == "", "and otherwise keeps it")
	await tap_at(Vector2(60, 60))
	await back_to_normal("after looking at what is locked")
	await sit_at_wheel()
	check(not page().picking and page().makes == "bowl", "a bowl that was begun is gone on with")
	await tap_at(Vector2(60, 60))
	await back_to_normal("after the bowl")
	sim.state.pottery.lumps = 0
	await clear()


## Every kind goes on the clay with a shape of its own, unless the clay has been shaped by hand.
func kinds() -> void:
	sim.state.bag.materials.stone = 9
	put("potters_wheel", Vector2i(2, 2))
	for kind: Dictionary in Wares.kinds():
		if kind.has("piece"):
			Tides.of(sim).seen_utc[kind.piece] = 1.0
	sim.mark_seen("made:bricks")
	await sit_at_wheel()
	check(page().could == ["pot", "bowl", "plate"] and page().kinds.size() == Wares.kinds().size() + 1, "every kind that was found is there, and nobody needs a nest")
	await pick_shape(0)
	await wait(0.8)
	await picture("all_kinds")
	var forms := {}
	for kind: Dictionary in Wares.kinds():
		await tap_at(kind_at(kind.id))
		await wait(0.8)
		check(page().shown == kind.id and page().ware == kind.wares[0].id and page().help != "", "%s goes on" % kind.name)
		forms[str(page().clay().rings)] = true
		for ware: Dictionary in kind.wares:
			await tap_at(ware_at(ware.id))
			await wait(0.6)
			check(page().ware == ware.id and page().is_chosen(ware.id), "%s goes on" % ware.name)
			await picture("kind_" + ware.id)
	check(forms.size() == Wares.kinds().size(), "each kind has a shape of its own")
	await pick_shape(1)
	await wait(0.8)
	await picture("kind_bowl")
	await pick_shape(2)
	await wait(1.2)
	check(page().makes == "plate" and Pottery.height(page().drawn()) < 0.08, "a plate lies flat")
	await picture("kind_plate")
	var wide := Pottery.widest(page().rings)
	await drag(clay_at(0.9, 0.9), clay_at(0.9, 0.9) - Vector2(30, 0))
	check(Pottery.widest(page().rings) < wide - 0.01, "a slide makes it smaller")
	var shape := str(page().clay().rings)
	await tap_at(kind_at("japan"))
	await wait(0.8)
	check(str(page().clay().rings) == shape and page().ware == Wares.kind("japan").wares.back().id, "another kind leaves alone what a hand has shaped")
	await picture("kind_shaped")
	var was := page().clay()
	await tap_at(Vector2(60, 60))
	await until(func() -> bool: return page() == null, "they get up")
	await back_to_normal("after choosing a kind")
	await reload_craft()
	await sit_at_wheel()
	check(Pottery.alike(page().clay().rings, was.rings) and page().ware == was.ware and page().shown == "japan" and page().makes == "plate", "all of it is there after closing the game")
	await tap_at(page().keep_box().get_center())
	await until(func() -> bool: return page() == null, "it is kept")
	await back_to_normal("after keeping the plate")
	check(stored("clay_plate").size() == 1 and stored("clay_plate")[0].look.ware == was.ware, "a plate, with its pattern")
	sim.pick_stored(Sim.look_key(stored("clay_plate")[0]))
	var plate := sim.place_stored("clay_plate", Vector2i(4, 4), 0, main.clock.now())
	main.home.refresh()
	await wait(0.6)
	await picture("plate")
	await tap_thing("clay_plate", Vector3(0, 0.06, 0))
	await wait(1.6)
	check(thing("clay_plate").turn == plate.turn, "a touch spins it, and it ends as it was")
	sim.state.bag.stored_items = []
	await clear()


func reload_craft() -> void:
	main.save()
	var path: SaveFile = main.save_file
	main.queue_free()
	await process_frame
	await process_frame
	main = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = path
	root.add_child(main)
	sim = main.sim
	await until(func() -> bool: return main.mode == main.Mode.HOME, "the saved home opens")
	main.ideas_on = false
	main.nipper.body.visible = false
	await wait(3.0)


func vase() -> void:
	var it := put("clay_vase", Vector2i(3, 3))
	it.look = Pottery.tidy(FurnitureModels.SETS.craft.SOME_VASE)
	main.home.refresh()
	sim.state.bag.gifts = {"pigface": 2, "taro": 1}
	await tap_thing("clay_vase", Vector3(0, 0.3, 0))
	await tap_on_cloth("gift", "pigface")
	await until(func() -> bool: return it.look.get("flower") == "pigface", "the flower is in the vase")
	check(int(sim.state.bag.gifts.pigface) == 1, "and out of the satchel")
	check(not main.furniture.given(it, "gift", "taro"), "a root is not a flower")
	await wait(1.0)
	await picture("vase")
	await tap_thing("clay_vase", Vector3(0, 0.3, 0))
	await touch_button("take")
	await until(func() -> bool: return not it.look.has("flower") and int(sim.state.bag.gifts.pigface) == 2, "it can be taken out again")
	check(main.furniture.given(it, "gift", "pigface"), "one let go over it goes in")
	main.furniture.put_away(it)
	sim.put_away(it)
	main.home.refresh()
	check(int(sim.state.bag.gifts.pigface) == 2 and not stored("clay_vase")[-1].look.has("flower"), "put away, the flower goes back first")
	var pot := put("clay_pot", Vector2i(2, 3))
	pot.look = Pottery.tidy({"glaze": "taro"})
	var grown := plant("pigface", Vector2i(2, 3))
	main.home.refresh()
	var node: Node3D = main.home.things[int(grown.uid)]
	check(absf(node.position.y - main.home.tile_middle(Vector2i(2, 3)).y - Pottery.room(pot.look).x) < 0.01, "a plant stands in its earth")
	check(node.get_child(0).scale.x < 0.95, "and is small enough for it")
	await wait(1.0)
	await picture("planted")
	await clear()


func easel() -> void:
	var it := put("easel", Vector2i(3, 2))
	await tap_thing("easel", Vector3(0, 0.8, 0))
	await until(func() -> bool: return it.get("look") != null and it.look.has("painting"), "a picture is begun")
	await wait(0.6)
	await picture("painting")
	await until(func() -> bool: return main.furniture.sets.craft._easel_t <= 0.0, "it is done in a moment", 3.0)
	check(not Paintings.by_id(sim, it.look.painting).is_empty(), "and saved")
	await wait(0.6)
	await picture("painted")
	await tap_thing("easel", Vector3(0, 0.8, 0))
	await until(func() -> bool: return stored("painting").size() == 1, "a touch takes it down")
	check(not it.look.has("painting"), "the easel is empty")
	await tap_thing("easel", Vector3(0, 0.8, 0))
	await until(func() -> bool: return it.look.has("painting"), "and another paints again")
	main.furniture.put_away(it)
	sim.put_away(it)  # In the middle of it.
	main.home.refresh()
	await wait(1.0)
	check(stored("easel")[-1].look.has("painting"), "put away half done, the picture is whole")
	sim.pick_stored(Sim.look_key(stored("painting")[0]))
	var hung := sim.place_stored("painting", Vector2i(3, 3), 0, main.clock.now())
	main.home.refresh()
	await wait(0.8)
	await picture("stands")
	await tap_thing("painting", Vector3(0, 0.45, 0))
	await until(func() -> bool: return hung.look.get("hung", false), "a touch hangs it up")
	await picture("hung")
	await clear()


func loom() -> void:
	var it := put("loom", Vector2i(2, 2))
	sim.state.bag.materials.fibre = 3
	await tap_thing("loom", Vector3(-0.4, 0.8, 0))
	await until(func() -> bool: return main.hud.cloth.open, "the wool is laid out")
	await picture("loom")
	for id: String in ["pigface", "white", "sea_spinach"]:
		await tap_on_cloth("stripe", id)
		if id == "white":
			await picture("weaving")
	check(it.look.stripes == ["pigface", "white", "sea_spinach"], "three stripes: %s" % [it.look.stripes])
	await tap_on_cloth("unpick")
	check(it.look.stripes.size() == 2, "the last can be unpicked")
	for id: String in ["moonflower", "taro", "pigface"]:
		await tap_on_cloth("stripe", id)
	check(it.look.stripes.size() == 5 and main.hud.cloth.things.all(func(t: Dictionary) -> bool: return t.kind != "stripe"), "five is as many as fit")
	await wait(1.0)
	await picture("woven")
	await tap_on_cloth("take")
	await until(func() -> bool: return stored("woven_rug").size() == 1, "the rug comes off")
	check(int(sim.state.bag.materials.fibre) == 1 and not it.look.has("stripes"), "for two fibre, and the loom is empty")
	await back_to_normal("after weaving")
	await tap_thing("loom", Vector3(-0.4, 0.8, 0))
	await tap_on_cloth("stripe", "taro")
	check(main.hud.cloth.things[0].get("short", "") == "1 grass more", "it says what is missing")
	sim.state.bag.materials.fibre = 4
	await tap_on_cloth("stripe", "pigface")
	await wait(1.0)
	await picture("keep_cloth")
	await tap_on_cloth("cloth")
	await until(func() -> bool: return int(sim.state.bag.materials.get("cloth", 0)) == 2, "two stripes come off as two pieces of cloth")
	check(int(sim.state.bag.materials.fibre) == 0 and not it.look.has("stripes") and sim.state.cloth == ["taro", "pigface"], "for four grass, and it keeps its colours: %s" % [sim.state.cloth])
	await back_to_normal("after keeping the cloth")
	var rug := sim.place_stored("woven_rug", Vector2i(2, 4), 0, main.clock.now())
	main.home.refresh()
	await wait(1.0)
	await picture("rug")
	await tap_at(on_screen(main.home.global_transform * main.home.tile_middle(Vector2i(2, 5))))
	await until(func() -> bool: return main.person.action == "floor", "the rug is sat on")
	check(rug.look.stripes.size() == 5, "it keeps its stripes")
	main.walker.stop()
	await clear()


## With the largest words, everything on the page still has its own place on the screen.
func large() -> void:
	Paper.text = 1.45
	main.hud.resize_words()
	put("potters_wheel", Vector2i(2, 2))
	sim.state.erase("potted")
	await sit_at_wheel()
	page().help = main.furniture.sets.craft.line("shape")
	await wait(0.4)
	await picture("large")
	var screen := Rect2(0, 0, 390, 844)
	for box: Rect2 in [page().keep_box(), page().back_box(), page().picks_box(), page().colours_box()]:
		check(screen.encloses(box), "%s is on the screen" % box)
	check(not page().keep_box().intersects(page().picks_box()), "the button leaves the pots alone")
	check(clay_at(0.0).y < page().picks_box().position.y - 40.0, "the clay stands clear of them")
	await tap_at(Vector2(60, 60))
	await back_to_normal("with large words")
	Paper.text = 1.0
	main.hud.resize_words()
	await clear()
