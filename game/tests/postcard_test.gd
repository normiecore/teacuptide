extends "res://tests/play_test.gd"
## Opens a home from the first TestFlight builds and uses the camera with only taps and drags: in the garden and on a
## beach, and makes postcards of a picture and of a small crab. Checks that framing never uses, picks or moves anything, and that putting the phone away
## in the middle does no harm.
##   godot --headless --path game -s res://tests/postcard_test.gd

const WHERE := Vector2(195, 330)  ## Somewhere inside the window of the card.

var cards: Postcards


func _initialize() -> void:
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 7)
	await process_frame
	root.size = Vector2i(390, 844)
	Engine.time_scale = 8.0
	Engine.max_fps = 0
	var path := "user://postcard_test_%d.json" % OS.get_process_id()
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(FileAccess.get_file_as_string("res://tests/home_20261222.json"))
	file.close()
	main = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new(path)
	root.add_child(main)
	sim = main.sim
	cards = main.postcards
	await until(func() -> bool: return main.mode == main.Mode.HOME, "the home opens")
	sim.mark_seen("nipper")  # He would introduce himself otherwise, and that has a test of its own.
	await wait(3.0)
	sim.mark_seen("made")
	await garden()
	await interrupted()
	await beach()
	await small_crab()
	var kept := SaveFile.decode(SaveFile.encode(sim.state))
	check(kept.postcards.border == "rope", "the edge last picked is kept with the home")
	for f in failures:
		printerr("FAILED: " + f)
	print("Postcard test passed" if failures.is_empty() else "Postcard test failed")
	quit(0 if failures.is_empty() else 1)


func open() -> void:
	await pick_from_cloth("postcard", "postcard")
	await wait(0.6)
	check(cards.is_open() and cards.framing and not main.hud.cloth.open, "a touch on the camera opens it")


## What the rules know, apart from the clock and the postcard itself.
func world() -> String:
	return str([sim.state.home, sim.state.bag, sim.state.places, sim.state.crab.place, sim.state.crab.next_place, main.mode])


func garden() -> void:
	await open()
	if not cards.is_open():
		return
	var was := world()
	var turned: float = main.view.turn
	await drag(WHERE, WHERE + Vector2(120, 0))
	check(absf(main.view.turn - turned) > 0.5, "a finger turns the garden behind the card")
	var zoom: float = main.view.zoom
	await two_fingers(WHERE + Vector2(-40, 0), WHERE + Vector2(40, 0), WHERE + Vector2(-90, 0), WHERE + Vector2(90, 0))
	check(main.view.zoom < zoom - 0.1, "two fingers come closer")
	for y in range(200, 540, 40):  # Everywhere in the window: nothing answers as it would in the garden.
		for x in range(60, 340, 40):
			await tap_at(Vector2(x, y))
	touch(WHERE, true)  # Nor is anything lifted.
	await wait(0.9)
	check(not main.hands.busy(), "holding a finger lifts nothing")
	touch(WHERE, false)
	await wait(1.0)
	check(world() == was and cards.is_open() and main.hud._sheet == null, "nothing in the garden was used")
	await until(func() -> bool: return not main.walker.is_walking(), "they stand where they were asked to")
	await wait(1.2)
	check(main.person.action == "wave", "they turn round and wave (doing \"%s\")" % main.person.action)
	var light: String = main.light_now()
	await tap_at(main.hud.dial.get_global_rect().get_center())
	await wait(3.0)
	check(main.light_now() != light, "the light can be changed while framing")
	await press("Take the picture")
	await wait(1.0)
	check(main.pictures.all().size() == 1 and cards.framing, "the picture is taken and kept, and the camera stays up")
	check(cards.camera.hint() == main.words.pictures.kept, "where it went is said the first time: " + cards.camera.hint())
	await press("Take the picture")
	await wait(1.0)
	check(main.pictures.all().size() == 2, "and so is another")
	await press("Pictures")
	await wait(0.5)
	var book: PicturesPage = main.crabs.book
	check(not cards.is_open() and book != null, "the corner opens all of them")
	var first: Dictionary = main.pictures.all()[0]
	book.show_one(first)
	await wait(0.4)
	await press("Send or save")
	check(cards.sent == main.pictures.path_of(first), "one can be sent as it is (%s)" % cards.sent)
	await press("Make a card")
	await wait(0.4)
	check(cards.is_open() and not cards.framing and cards.page.card.picture != null and not book.visible, "or put on a card")
	await tap_at(middle_of(cards.page._swatches.waves[0]))
	check(cards.page.card.border == "waves", "a touch on an edge picks it")
	var words: String = cards.page.card.words
	await tap_at(middle_of(cards.page._words))
	check(cards.page.card.words != words and cards.page.card.words != "", "a touch on the words changes them")
	await tap_at(middle_of(cards.page._swatches.rope[0]))
	await press("Send or save")
	check(cards.sent.is_absolute_path() and cards.sent != main.pictures.path_of(first), "sending hands over a file (%s)" % cards.sent)
	await press("Back")
	await wait(0.3)
	check(not cards.is_open() and book.visible, "Back goes to the picture")
	await press("Delete")
	check(main.pictures.all().size() == 1, "it can be deleted")
	await press("Put it back")
	check(main.pictures.all().size() == 2, "and put back")
	await press("Delete")
	await press("Back")
	await press("Back")
	await wait(0.5)
	check(cards.framing, "and Back from all of them is the camera")
	await press("Close")
	await wait(1.0)
	check(not cards.is_open() and not main.hud.is_open() and main.hud.satchel_shown(), "the garden is back")
	check(world() == was, "and just as it was")
	var turn: float = main.view.turn
	await drag(WHERE, WHERE + Vector2(120, 0))
	check(main.view.turn != turn, "touches work as before")


func middle_of(c: Control) -> Vector2:
	return c.get_global_transform() * (c.size * 0.5)


## The phone is put away for some hours with the camera up.
func interrupted() -> void:
	await open()
	main.skip(5.0)
	await wait(2.0)
	check(not cards.is_open() and not main.hud.framing and main.mode == main.Mode.HOME, "coming back hours later opens at home")
	check(main.hud.satchel_shown(), "with the satchel there")


func beach() -> void:
	check(not main.crab_is_moving(), "the crab is at a beach")
	if main.crab_is_moving():
		return
	await go_ashore()
	if main.shore == null:
		return
	await wait(2.0)
	var spots := str(sim.state.places)
	await open()
	for y in range(200, 540, 40):
		for x in range(60, 340, 40):
			await tap_at(Vector2(x, y))
	await wait(4.0)
	check(main.mode == main.Mode.SHORE and str(sim.state.places) == spots, "nothing on the beach is picked up")
	var says := cards.under(cards.lens_of(cards.camera.window()))
	check(says.begins_with(sim.content.name_of(main.shore.place)), "the picture says where it is: %s" % says)
	await press("Close")
	check(not cards.is_open(), "Close puts it away")
	await go_home()


func small_crab() -> void:
	sim.crabs.data.book.stargazer = {"met_utc": main.clock.now(), "met_at": "long_sand", "stamps": ["grown"], "glazes": [1]}
	main.crabs.open_book()
	await wait(0.4)
	var book: CrabBook = main.crabs.book
	book.show_kind("stargazer")
	await press("Send a postcard")
	await wait(0.5)
	check(cards.is_open() and not cards.framing and not book.visible, "a crab in the book can go on a postcard")
	if not cards.is_open():
		return
	var model: Node3D = book._views[-1].get_child(-1)
	var was: float = model.rotation.y
	await drag(WHERE, WHERE + Vector2(80, 0))
	check(model.rotation.y > was + 0.3, "a finger turns the crab")
	await press("Send or save")
	await press("Back")
	await wait(0.3)
	check(not cards.is_open() and book.visible and main.hud.is_open(), "Back goes to the book")
	await press("Back")
	await press("Close")
	await wait(0.5)
	check(not main.hud.is_open() and main.hud.satchel_shown(), "and the book closes")
