extends "res://tests/play_test.gd"
## The line for what is at hand, by touch: tucked away, brought back, and the list it opens. Also that every
## idea has a kind, and so a sign of its own.


func _initialize() -> void:
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 7)
	await process_frame
	root.size = Vector2i(390, 844)
	Engine.time_scale = 6.0
	var path := "user://guide_test_%d.json" % OS.get_process_id()
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(FileAccess.get_file_as_string("res://tests/home_20261222.json"))
	file.close()
	await open(path)
	kinds()
	if failures.is_empty():
		await tuck(path)
	if failures.is_empty():
		await everything()
		await large()
		await light()
	for f in failures:
		printerr("FAILED: " + f)
	print("Guide test passed" if failures.is_empty() else "Guide test failed")
	quit(0 if failures.is_empty() else 1)


func open(path: String) -> void:
	main = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new(path)
	root.add_child(main)
	sim = main.sim
	await until(func() -> bool: return main.mode == main.Mode.HOME, "the home opens")
	for i in 80:  # An older home meets Nipper first.
		if main.hud.note.there >= 1.0:
			break
		if main.hud._sheet:
			await tap_at(Vector2(195, 300))
		await wait(1.0)
	await until(func() -> bool: return main.hud.note.at(main.hud.note.middle()) == "button" and main.hud._goal.modulate.a >= 1.0, "the sign and the line are there", 60.0)


func kinds() -> void:
	for id: String in main.words.guide:
		var kind := IdeaKinds.known(id)
		check(kind != "", "%s has no kind in core/idea_kinds.gd" % id)
		check(kind == "" or kind in SignModels.KINDS and main.words.note.has(kind), "%s has a sign and a name" % kind)


func on_line() -> Vector2:
	return main.hud._goal.position + Vector2(24, main.hud._goal.get_line_height() * 0.5)


## A touch on the picture or the line beside it opens the list.
func open_the_list(at: Vector2) -> HopePage:
	await tap_at(at)
	await wait(1.0)
	check(main.crabs.book is HopePage, "a touch on it opens the list")
	return main.hopes.page


func line(says: String) -> Button:
	for b: Button in main.hopes.page.find_children("*", "Button", true, false):
		if not b.is_queued_for_deletion() and (b.text == says or b.get_meta("says", "") == says):
			return b
	return null


func touch_line(says: String) -> void:
	var b := line(says)
	check(b != null, "%s is on it" % says)
	if b == null:
		return
	(main.hopes.page._list.get_parent() as ScrollContainer).ensure_control_visible(b)
	await wait(0.5)
	await tap_at(b.get_global_rect().get_center())
	await wait(1.0)


func tuck(path: String) -> void:
	var note: GuideNote = main.hud.note
	var said: String = main.hud.goal_text()
	check(said != "" and not note.tucked, "an older home opens with the line showing")
	sim.mark_seen("made")
	main.choices._on_settings("tucked")
	main.hud.close()
	await wait(1.0)
	check(note.tucked and note.line_shows() == 0.0 and note.visible, "Settings tucks the line behind its picture")
	check(note.at(on_line()) == "", "and where it was, the world can be touched")
	main.save()
	main.queue_free()
	await wait(1.0)
	await open(path)
	check(main.hud.note.tucked, "it is still tucked away the next time")
	await open_the_list(main.hud.note.middle())
	main.crabs.close_book()
	main.choices._on_settings("tucked")
	main.hud.close()
	await wait(1.0)
	check(not main.hud.note.tucked and main.hud.note.line_shows() == 1.0, "and the same choice brings it back")


## All of it: the steps of one under a touch, one kept in view, and the world behind it to close it.
func everything() -> void:
	var note: GuideNote = main.hud.note
	sim.state.places.get_or_add("sounding_caves", {"spots": [], "visits": 0, "refills_utc": 0.0}).visits = 1
	sim.state.creatures.erase("penguin")
	var turned: float = main.view.turn
	var stood: Vector2i = main.walker.tile
	var page: HopePage = await open_the_list(on_line())
	check(not main.look.covered and main.hud.is_open(), "the world goes on behind it")
	await tap_at(Vector2(195, 800))
	await wait(1.0)
	check(not main.hud.is_open() and main.walker.tile == stood and main.view.turn == turned, "a touch on the world only closes it")
	page = await open_the_list(on_line())
	page.side = HopePage.STORY
	page._folds.places = true
	page._lay(false)
	await wait(0.5)
	await touch_line(main.words.guide.penguin.goal)
	check(page._unrolled == "animal_penguin", "a touch shows its steps")
	await touch_line(main.words.mind.keep)
	await wait(2.0)
	check(not main.hud.is_open() and sim.state.hope == "animal:penguin", "kept, the list closes: %s" % sim.state.hope)
	Hopes.pick(sim, "")
	await until(func() -> bool: return note.there >= 1.0 and main.hud._goal.modulate.a >= 1.0, "back in the garden")


## Wherever the line is and however large its words are, it keeps clear of what stands round it.
func large() -> void:
	var note: GuideNote = main.hud.note
	var row := {"key": "a", "text": "a", "head": "Bartle has forgotten what hot food smells like", "names": [], "kind": "meet", "have": 1, "need": 3, "here": "Home, at The Sounding Caves", "short": "At home", "list": true, "next": "Next: cook three different things, at River Mouth", "face": ""}
	for low: bool in [false, true]:
		for left: bool in [false, true]:
			for size: float in Paper.SIZES:
				sim.state.options.merge({"text": size, "quests_low": low, "hand": left}, true)
				main.apply_wishes()
				for i in 40:
					main.hud.set_goal("a", row)
					main.nipper._think = 1.0
					main.travel.untouched = 0.0  # Or they sit down for a rest, and the line goes.
					await wait(0.1)
				var called := "%s, %s, size %s: %s" % ["low" if low else "top", "left" if left else "right", size, note.covers()]
				check(note.goal.text == row.head and note.there >= 1.0, "it shows, %s, %.1f \"%s\" %s" % [called, note.there, note.goal.text, main.hud._sheet])
				check(note.covers().position.x >= 0.0 and note.covers().end.x <= 390.0 and note.covers().position.y >= 0.0 and note.covers().end.y <= 844.0, "it is on the screen, %s" % called)
				check(not note.covers().intersects(main.hud.cog.get_rect()), "clear of the cog, %s" % called)
				check(not note.covers().intersects(Rect2(main.hud.satchel.position, main.hud.satchel.size)), "and of the satchel, %s" % called)
	sim.state.options.merge({"text": 1.0, "quests_low": false, "hand": false}, true)
	main.apply_wishes()


## Nipper's idea of another time of day leads to where the four of them are.
func light() -> void:
	sim.state.steps_seen.erase("sky")
	main.nipper._rethink()
	var sky: Array = main.nipper._all.filter(func(i: Dictionary) -> bool: return i.id == "sky").map(main.nipper.row_of)
	check(sky.size() == 1 and sky[0].kind == "try", "he suggests it")
	main.nipper.choose(sky[0].key)
	await wait(1.0)
	check(main.hud._sheet is SettingsFold, "picking it folds Settings out")
	await press("night")
	check(main.light_now() == "night" and sim.seen("sky") and main.hud.is_open(), "night is one touch")
	check(main.hud._sheet._caption.text.begins_with("Night"), "and it says which it is")
	await tap_at(main.hud.cog.get_global_rect().get_center())
	check(not main.hud.is_open(), "the cog folds it away again")
	main.light_override = ""
