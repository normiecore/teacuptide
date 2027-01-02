extends "res://tests/pastime_kit.gd"
## Doris's shop in the real game: the sign, the three pieces in her hall, swapping one by touch, the stone, what she says when
## there is too little, and the pieces used at home. The rules alone are in tests/shop_test.gd.

const PLENTY := {"driftwood": 4, "stone": 3, "fibre": 22, "shells": 35, "reeds": 27, "wax": 15, "glass": 10}


func play() -> void:
	light("day")
	main.nipper.body.visible = false
	sim.mark_seen("made")
	var now: float = main.clock.now()
	sim.state.neighbours.doris = Named.NEW.duplicate(true)
	sim.state.neighbours.doris.told = {"met": now - 9e5, "wants": now - 8e5, "digs": now - 7e5}
	sim.state.neighbours.doris.did = {"dug": [now, now, now]}
	if wants("home"):
		await home()
	Shop.went_ashore(sim)
	await stand_on("grass_shoulder")
	for step: String in ["sign", "room", "swaps", "stone", "too_little", "walls"]:
		if not wants(step) and (step != "room" or only == PackedStringArray(["sign"]) or only == PackedStringArray(["home"])):
			continue
		var before := failures.size()
		await call(step)
		print(("ok      " if failures.size() == before else "FAILED  ") + step)


func view() -> ShopView:
	return main.shop.view()


func hold(stuff: Dictionary) -> void:
	sim.state.bag.materials = stuff.duplicate()
	sim.state.pack = stuff.duplicate()
	sim.had = stuff.duplicate()


## A button on the tray by its words.
func button(text: String) -> Button:
	for b: Node in main.hud.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and (b.text == text or b is GiftPage.Tile and b.name_text == text):
			return b
	return null


func press(text: String) -> void:
	await until(func() -> bool: return button(text) != null, "there is a button that says %s" % text, 20.0)
	if button(text):
		await wait(0.5)
		await tap_at(button(text).get_global_rect().get_center())
		await wait(0.2)


func touch_piece(i: int) -> void:
	var where := func() -> Vector3: return view().pieces[i].to_global(Vector3(0, 0.45, 0)) if i >= 0 else view().stones.to_global(Vector3(0, 0.2, 0))
	var at := func() -> Vector2: return main.view.unproject_position(where.call())
	await bring(at)
	await tap_at(at.call())


func sign() -> void:
	check(is_instance_valid(main.shore.extras.get("shop_sign")), "her sign is up")
	var it: Node3D = main.shore.extras.shop_sign
	main.walker.enter(Vector2i(3, 3), main.shore.at, main.shore.can_walk)
	main.view.recentre()
	await wait(1.5)
	await picture("sign")
	var at := func() -> Vector2: return main.view.unproject_position(it.to_global(Vector3(0.55, 1.24, 0)))
	await bring(at)
	await tap_at(at.call())
	await until(func() -> bool: return "Doris's shop" in main.hud.toast_text(), "and says what it is: " + main.hud.toast_text(), 10.0)


func room() -> void:
	hold(PLENTY)
	main.ashore._walk_in("burrows")
	main.walker.enter(Vector2i(8, 10 - 16), main.shore.at, main.shore.can_walk)
	main.view.recentre()
	await until(func() -> bool: return view() != null and view().pieces.all(func(p: Variant) -> bool: return is_instance_valid(p)), "three pieces stand in the hall", 20.0)
	await wait(1.5)
	main.hud.hush()
	await picture("room")


func swaps() -> void:
	await touch_piece(0)
	await until(func() -> bool: return button("Swap") != null, "a touch on the chair opens the tray", 25.0)
	await wait(1.5)
	await picture("choose")
	check(button("Swap").disabled, "nothing is swapped before they choose")
	await press("Shells")
	check("6 shells" in main.shop._says.text and "29 left" in main.shop._says.text, "it says what she wants: " + main.shop._says.text)
	await picture("chosen")
	await press("Swap")
	await until(func() -> bool: return sim.stored_count("hoop_chair") == 1, "the chair goes into the satchel", 10.0)
	check(int(sim.state.bag.materials.shells) == 29, "for six shells")
	await until(func() -> bool: return not main.close.has_view(), "and the view goes back", 10.0)
	await wait(1.5)
	check(view().pieces[0] == null and view()._pressed != null, "its place is empty, and the shells are in the wall")
	await picture("after")
	await touch_piece(1)
	await until(func() -> bool: return button("Swap") != null, "the next opens too", 25.0)
	await wait(1.4)
	await tap_at(Vector2(200, 160))
	await until(func() -> bool: return not main.close.has_view() and not main.hud.is_open(), "a touch on the world leaves it", 10.0)
	check(Shop.left(sim) == 1, "and nothing is swapped")


func stone() -> void:
	await touch_piece(-1)
	await press("Reeds")
	await picture("stone")
	await press("Swap")
	await until(func() -> bool: return int(sim.state.bag.materials.stone) == 5, "two stone for reeds", 10.0)
	await wait(2.0)
	await touch_piece(1)
	await until(func() -> bool: return "has to dry" in main.hud.toast_text(), "after two she waits, and says until when: " + main.hud.toast_text(), 25.0)


func too_little() -> void:
	Shop.of(sim).left = 2
	hold({"shells": 5})
	await wait(1.0)
	await touch_piece(1)
	await until(func() -> bool: return "10 shells or 10 reeds" in main.hud.toast_text(), "short of everything, she says what she'd like: " + main.hud.toast_text(), 25.0)
	sim.state.bag.materials.shells = 40
	sim.had = {"shells": 40}
	await wait(1.0)
	await touch_piece(1)
	await until(func() -> bool: return "not all of it" in main.hud.toast_text(), "or that it is at home: " + main.hud.toast_text(), 25.0)


## Everything she has, after a good while.
func walls() -> void:
	sim.state.neighbours.doris.told.hers = main.clock.now()
	sim.state.shop = {"stand": ["button_couch", "letter_desk", "shell_wardrobe"], "left": 4, "back": false, "had": {}, "walls": [["shells", 24], ["reeds", 18], ["wax", 9], ["glass", 14], ["fibre", 8], ["shells", 20]]}
	await wait(1.5)
	main.view.recentre()
	await wait(1.5)
	main.hud.hush()
	await picture("later")
	check(main.shore.can_walk(Vector2i(10, 9 - 16)) and not main.shore._cut_off.has(Vector2i(10, 9 - 16)), "nothing stands in the way of the inner door: %s %s" % [main.shore.can_walk(Vector2i(10, 9 - 16)), main.shore._cut_off.has(Vector2i(10, 9 - 16))])


## Each of them does something in the garden, at a touch.
func home() -> void:
	sim.state.home.items = []
	main.home.refresh()
	for id: String in ["hoop_chair", "frilled_lamp", "painted_drawers", "oval_mirror", "letter_desk"]:
		var stands := false
		for i in 36:
			if not stands and sim.can_place(id, Vector2i(i % 6, 1 + i / 6), 0):
				put(id, Vector2i(i % 6, 1 + i / 6))
				stands = true
		check(stands, id + " stands in the garden")
	await wait(1.0)
	main.hud.hush()
	await picture("home")
	main.uses.touch(thing("hoop_chair"), Vector2(195, 400))
	await until(func() -> bool: return main.person.action == "sit", "somebody sits down in the chair")
	var lit: bool = sim.is_on(thing("frilled_lamp"))
	main.uses.touch(thing("frilled_lamp"), Vector2(195, 400))
	await until(func() -> bool: return sim.is_on(thing("frilled_lamp")) != lit, "the lamp goes on and off")
	main.uses.touch(thing("painted_drawers"), Vector2(195, 400))
	await until(func() -> bool: return main.hud.cloth.open, "the clothes come out at the drawers")
	await wait(1.0)
	await tap_at(Vector2(195, 250))
	await until(func() -> bool: return not main.hud.cloth.open, "and go back")
	await wait(0.6)
	main.uses.touch(thing("oval_mirror"), Vector2(195, 400))
	await until(func() -> bool: return is_instance_valid(main.crabs.book) and main.crabs.book is LooksPage, "the mirror shows how you look")
	await wait(0.5)
	await press("Close")
	await until(func() -> bool: return not main.hud.is_open(), "and goes away")
	await wait(0.6)
	main.uses.touch(thing("letter_desk"), Vector2(195, 400))
	await until(func() -> bool: return main.hud.toast_text() == main.content.said.dug.no_letters, "no letters in the desk yet: " + main.hud.toast_text())


func thing(id: String) -> Dictionary:
	return sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == id)[0]
