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
	check(kept.postcards.paper == "shells", "the paper last picked is kept with the home")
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
	var ahead: Vector3 = -main.view.global_basis.z
	await drag(WHERE, WHERE + Vector2(120, 0))
	await wait(0.5)
	check((-main.view.global_basis.z).angle_to(ahead) > 0.15, "a finger turns the view behind the card")
	var long: float = main.view.fov
	await two_fingers(WHERE + Vector2(-40, 0), WHERE + Vector2(40, 0), WHERE + Vector2(-90, 0), WHERE + Vector2(90, 0))
	await wait(0.5)
	check(main.view.fov < long - 5.0, "two fingers come closer")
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
	main.postcards.camera.close_note()
	main.postcards.slide_to("length", 35.0)
	await press("Get in the picture")
	await wait(1.5)
	await tap_at(main.view.unproject_position(main.person.global_position + Vector3(0, 0.9, 0)))
	await wait(1.2)
	check(main.person.action == "wave", "they turn round and wave (doing \"%s\")" % main.person.action)
	var light: String = main.light_now()
	await tap_at(main.hud.dial.get_global_rect().get_center())
	await wait(3.0)
	check(main.light_now() != light, "the light can be changed while framing")
	await press("Take the picture")
	await wait(1.0)
	check(main.pictures.all().size() == 1 and cards.framing, "the picture is taken and kept, and the camera stays up")
	check(cards.camera.hint().ends_with(main.words.pictures.kept), "where it went is said the first time: " + cards.camera.hint())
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
	check(cards.is_open() and not cards.framing and cards.page.card.picture != null and cards.page.design.paper == "instant" and not book.visible, "or put on a card")
	await design_one()
	await press("Keep")
	await wait(0.4)
	check(main.pictures.cards().size() == 1 and main.pictures.all().size() == 3 and cards.page.kept, "the card is kept among the pictures, and the picture stays")
	var made: Dictionary = main.pictures.cards()[0]
	await press("Send or save")
	check(cards.sent.is_absolute_path() and cards.sent == main.pictures.path_of(made), "sending hands over the card (%s)" % cards.sent)
	await press("Back")
	await wait(0.3)
	check(cards.is_open() and not cards.page.kept, "Back from there is the card, to change it more")
	await press("Back")
	await wait(0.3)
	check(not cards.is_open() and book.visible, "and Back again the picture")
	await press("Delete")
	check(main.pictures.all().size() == 2 and main.pictures.cards().size() == 1, "it can be deleted, and the card made of it stays")
	await press("Put it back")
	check(main.pictures.all().size() == 3, "and put back")
	await press("Delete")
	book.show_one(made)
	await wait(0.3)
	await press("Change it")
	await wait(0.4)
	check(cards.is_open() and cards.page.design.items.size() == made.card.items.size() and cards.page.card.picture != null, "a card can be changed later, also without its picture")
	await press("Back")
	await wait(0.3)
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


## Paper, words, a sticker and a line, all by touch.
func design_one() -> void:
	var page := cards.page
	await tap_at(middle_of(page.find_child("waves", true, false)))
	check(page.design.paper == "waves", "a touch on a paper picks it")
	await press("Undo")
	check(page.design.paper == "instant" and not page.can_undo(), "Undo brings the last one back")
	var rope: Control = page.find_child("rope", true, false)
	(rope.get_parent().get_parent() as ScrollContainer).ensure_control_visible(rope)
	await wait(0.2)
	await tap_at(middle_of(rope))
	check(page.design.paper == "rope", "another")
	var many: int = page.design.items.size()
	await press("Words")
	await wait(0.2)
	await tap_at(middle_of(page._field))
	page._field.text = "Tea at four"
	page._field.text_changed.emit("Tea at four")
	page._field.release_focus()
	await wait(0.2)
	check(page.design.items.size() == many + 1 and page.item().text == "Tea at four", "what is written is on the card: %s" % [page.design.items])
	page.choose(-1)
	await press("Stickers")
	await wait(0.2)
	await tap_at(middle_of(page.find_child("shape_heart", true, false)))
	check(page.design.items.size() == many + 2 and page.item().k == "shape", "a sticker goes on")
	var was := CardDesign.at_of(page.item())
	var on: Vector2 = page._desk.get_global_transform() * page.on_desk(was)
	await drag(on, on + Vector2(40, 30))
	check(CardDesign.at_of(page.item()).distance_to(was) > 15.0, "a finger moves it")
	var corner: Vector2 = page._desk.get_global_transform() * page.corners()[2]
	var size: float = page.item().size
	await drag(corner, corner + Vector2(30, 34))
	check(page.item().size > size * 1.2, "its corner makes it larger (%s)" % page.item().size)
	await tap_at(page._desk.get_global_transform() * page.corners()[0])
	check(page.design.items.size() == many + 1, "the cross takes it off")
	await press("Undo")
	check(page.design.items.size() == many + 2, "and Undo puts it back")
	await press("Draw")
	await wait(0.2)
	var from: Vector2 = page._desk.get_global_transform() * page.on_desk(Vector2(60, 60))
	await drag(from, from + Vector2(120, 40))
	check(page.design.items[-1].k == "line" and page.design.items[-1].points.size() >= 4, "a finger draws")
	await press("Rub out")
	await tap_at(from)
	check(page.design.items.all(func(i: Dictionary) -> bool: return i.k != "line"), "and rubs out")
	await press("Undo")
	check(page.design.items[-1].k == "line", "which can be undone")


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
	var many: int = main.pictures.all().size()
	cards.page.choose_paper("shells")
	await press("Back")
	await wait(0.3)
	await press("Send a postcard")
	await wait(0.3)
	check(cards.page.design.paper == "shells", "one put away half done is there again")
	await press("Keep")
	await wait(0.3)
	check(main.pictures.all().size() == many + 1 and cards.page.kept, "the crab's card is kept, too")
	await press("Back")
	await press("Back")
	await wait(0.3)
	check(not cards.is_open() and book.visible and main.hud.is_open(), "Back goes to the book")
	await press("Back")
	await press("Close")
	await wait(0.5)
	check(not main.hud.is_open() and main.hud.satchel_shown(), "and the book closes")
