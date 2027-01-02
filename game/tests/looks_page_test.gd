extends "res://tests/play_test.gd"
## Opens a home from the first TestFlight builds, which knows nothing of looks, and chooses some by touch: from the sewing
## basket, from yourself and from Settings. Whatever is touched is worn at once, kept with the home, and there again the next time.
##   godot --headless --path game -s res://tests/looks_page_test.gd


func _initialize() -> void:
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 7)
	await process_frame
	root.size = Vector2i(390, 844)
	Engine.time_scale = 8.0
	Engine.max_fps = 0
	var path := "user://looks_page_test_%d.json" % OS.get_process_id()
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(FileAccess.get_file_as_string("res://tests/home_20261222.json"))
	file.close()
	main = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new(path)
	root.add_child(main)
	sim = main.sim
	await until(func() -> bool: return main.mode == main.Mode.HOME, "the home opens")
	sim.mark_seen("nipper")
	await wait(2.0)
	check(not sim.state.has("looks") and main.person.looks == HeadModels.USUAL, "an old home shows the usual person")
	main.satchel.open("sewing")
	await wait(0.8)
	await tap_at(main.hud.cloth.middle_of_page(0))
	await wait(0.5)
	check(page() != null and not main.hud.cloth.open, "the mirror by the sewing opens the page")
	if page() == null:
		return finish()
	await everything()
	await turning()
	await press("Clothes")
	await wait(0.8)
	check(page() == null and main.hud.cloth.open and main.satchel.mode == "sewing", "the last tab lays out the clothes")
	await tap_at(main.hud.cloth.middle_of_page(0))
	await wait(0.5)
	await press("Close")
	await wait(1.4)
	check(not main.hud.is_open() and main.person.looks == sim.state.looks, "back in the garden they look as chosen")
	check(HeadModels.tidy(SaveFile.decode(SaveFile.encode(sim.state)).looks) == sim.state.looks, "it is kept with the home")
	await yourself()
	main.open_settings()
	await wait(0.3)
	await press("More")
	await press("How you look")
	await wait(0.3)
	check(page() != null and page()._looks == sim.state.looks, "Settings opens it too, as it was left")
	main.skip(5.0)
	await wait(2.0)
	check(not main.hud.is_open() and main.mode == main.Mode.HOME, "coming back hours later opens at home")
	sim.state.looks = {"skin": "x", "hair": 7, "extras": "hat"}
	main.dressing.refresh()
	check(main.person.looks == HeadModels.USUAL, "nonsense in a saved home shows the usual person")
	finish()


func finish() -> void:
	for f in failures:
		printerr("FAILED: " + f)
	print("Looks page test passed" if failures.is_empty() else "Looks page test failed")
	quit(0 if failures.is_empty() else 1)


func page() -> LooksPage:
	return main.crabs.book as LooksPage if is_instance_valid(main.crabs.book) else null


## Every single thing on the page is on the screen, wide enough for a finger, and does what it shows.
func everything() -> void:
	var seen := []
	for tab: String in ["Face", "Hair", "Extras"]:
		await press(tab)
		await all_on_it()
		seen.append_array(page()._picks.map(func(b: Button) -> Array: return b.get_meta("pick")))
	for id: String in HeadModels.EXTRAS:
		check(["extras", id] in seen, "%s lies on one of the tabs" % id)
	for of: Array in HeadModels.ONE_OF:
		check(sim.state.looks.extras.filter(func(id: String) -> bool: return id in of).size() <= 1, "one of %s at most" % [of])


func all_on_it() -> void:
	var screen := Rect2(Vector2.ZERO, root.get_visible_rect().size)
	for b: Button in page()._picks.duplicate():
		var pick: Array = b.get_meta("pick")
		var room := b.get_global_rect()
		check(screen.encloses(room) and room.size.x > 34.0 and room.size.y > 44.0, "%s has room for a finger: %s" % [pick, room])
		await tap_at(room.get_center())
		var now: Variant = sim.state.get("looks", HeadModels.USUAL)[pick[0]]
		check(pick[1] in now if pick[0] == "extras" else now == pick[1], "a touch on %s chooses it" % [pick])
		check(page().person.looks == sim.state.get("looks", HeadModels.USUAL), "and it is worn at once")
	var last: Button = page()._picks[-1]
	if last.get_meta("pick")[0] != "extras":
		return
	await tap_at(last.get_global_rect().get_center())
	check(last.get_meta("pick")[1] not in sim.state.looks.extras, "a second touch takes an extra off")


func turning() -> void:
	var from: float = page()._stand.rotation.y
	await drag(Vector2(195, 300), Vector2(295, 300))
	check(page()._stand.rotation.y > from + 0.5, "a finger turns them round")
	await wait(3.0)
	check(page()._to_draw.is_empty(), "the small pictures are up to date")


## A touch on yourself still waves, and the way to both lies beside it. Nipper tells of it once, and not if it was found.
func yourself() -> void:
	sim.mark_seen("made")
	sim.mark_seen("planted")
	main.view.recentre()
	await wait(1.5)
	var at: Vector2 = main.view.unproject_position(main.person.face())
	await tap_at(at)
	await wait(0.8)
	var beside: Array = main.arrange.tokens.map(func(t: Dictionary) -> String: return t.kind)
	check(beside == ["looks", "clothes"], "a touch on your head brings up both: %s" % [beside])
	if beside.is_empty():
		return
	await tap_at(main.arrange.tokens[0].at)
	await wait(0.5)
	check(page() != null, "Your look opens the page")
	await press("Close")
	await wait(1.0)
	check(sim.seen("looks_told") and not main.nipper._may_tell_looks(), "Nipper needn't say where it is")
	sim.state.steps_seen.erase("looks_told")
	var kept: Dictionary = sim.state.looks
	sim.state.erase("looks")
	sim.mark_seen("asked_you")
	main.hud.hush()
	main.nipper._queue.clear()
	main.nipper.body.visible = true  # He was met only after this home had opened.
	await until(func() -> bool:
		main.travel.untouched = minf(main.travel.untouched, 5.0)  # Somebody who plays on, and doesn't sit down to look at the sea.
		main.quiet.wake(false)
		return sim.seen("looks_told"), "he says it to whoever hasn't", 90.0)
	check(main.arrange.tokens.any(func(t: Dictionary) -> bool: return t.kind == "looks") or main.arrange._beside.get("key") == "me", "with the buttons out")
	sim.state.looks = kept
	main.dressing.refresh()
	var newer := HeadModels.tidy({"skin": 2, "extras": ["full_beard", "nose_ring", "moustache", "glasses", "half_moons"]})
	check(newer.extras == ["glasses", "moustache"], "what a newer game has is left out, and two beards are one: %s" % [newer.extras])
	check(Friends.tidy_worn({"feet": {"id": "sandals"}, "side": {"id": "small_bag"}, "body": {"id": "small_bag"}}, Wardrobe.SLOTS).keys() == ["feet", "side"], "friends see shoes and a bag where they belong")
	check(Friends.tidy_worn({"feet": {"id": "clogs_from_later"}}, Wardrobe.SLOTS).is_empty(), "and nothing this game doesn't know")
