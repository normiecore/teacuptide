extends "res://tests/silly_test.gd"
## Kept pictures (play/pictures.gd): every one stays until the player deletes it, whatever the phone, the home or a damaged
## file does. And how far the camera can go, and what it leaves as it was.
##   scripts/test.py pictures


func _init() -> void:
	if OS.get_environment("ONLY") == "":
		OS.set_environment("ONLY", ",".join(["kept", "deleted", "damaged", "no_room", "from_the_album", "many", "with_friends", "further"]))


func image(shade := 0.5) -> Image:
	var out := Image.create_empty(1106, 1330, false, Image.FORMAT_RGB8)
	out.fill(Color(shade, 0.4, 0.3))
	return out


func files() -> Array:
	var there := DirAccess.get_files_at(main.pictures.folder()) if DirAccess.dir_exists_absolute(main.pictures.folder()) else PackedStringArray()
	return Array(there).filter(func(f: String) -> bool: return f != "brought.json")


func empty() -> void:
	await quiet_home([])
	for f: String in files():
		DirAccess.remove_absolute(main.pictures.folder() + "/" + f)
	DirAccess.remove_absolute(main.pictures.folder() + "/brought.json")
	main.pictures._read = false
	main.pictures._gone = {}


## As after the game was closed and opened.
func again() -> Array:
	main.pictures._read = false
	return main.pictures.all()


func case_kept() -> void:
	await empty()
	var one: Dictionary = main.pictures.keep(image(), {"t": 1000.5, "place": "home", "under": "Long Sand", "lines": ["Hello"], "with": ["Fern"], "home": "", "moment": ""})
	var two: Dictionary = main.pictures.keep(image(0.9), {"t": 1000.5, "under": "The same moment"}, image(0.1))
	check(one.id != two.id and files().size() == 7, "two of the same moment are two pictures: %s" % [files()])
	var back := again()
	check(back.size() == 2 and back.all(func(p: Dictionary) -> bool: return p.under != "") and back.any(func(p: Dictionary) -> bool: return p.with == ["Fern"] and p.lines == ["Hello"] and p.t == 1000.5), "all that is known of them is there after the game was closed: %s" % [back])
	check(main.pictures.large(two).get_size() == Vector2(1106, 1330) and main.pictures.small(two).get_size() == Vector2(Pictures.SMALL), "large and small")
	check(main.pictures.before(two) != null and main.pictures.before(one) == null, "and how it was before, where there is that")
	DirAccess.remove_absolute(main.pictures._file(one.id, "_small.jpg"))
	check(main.pictures.small(one) != null and FileAccess.file_exists(main.pictures._file(one.id, "_small.jpg")), "a small one that is missing is made again")
	sim.start_new(main.clock.now())
	main.pictures.begin()
	main.album.begin()
	await wait(1.0)
	check(again().size() == 2, "a new home on this phone doesn't take them away")


func case_deleted() -> void:
	await empty()
	var one: Dictionary = main.pictures.keep(image(), {"t": 1000.0})
	var two: Dictionary = main.pictures.keep(image(), {"t": 2000.0}, image())
	main.pictures.remove(two)
	check(again() == [one], "it is gone")
	main.pictures.undo()
	check(main.pictures.all().size() == 2 and main.pictures.before(main.pictures.all()[0]) != null, "and all of it is back")
	main.pictures.remove(main.pictures.all()[0])
	main.pictures.remove(main.pictures.all()[0])
	main.pictures.undo()
	check(main.pictures.all().size() == 1 and main.pictures.all()[0].id == one.id, "only the last one can be had back")
	main.pictures.remove(main.pictures.all()[0])
	main.pictures.begin()
	check(files().is_empty(), "and nothing of any lies about once the game has opened again: %s" % [files()])


func case_damaged() -> void:
	await empty()
	var p: Dictionary = main.pictures.keep(image(), {"t": 1766000000.0, "under": "x", "later": {"new": 1}})
	check(again()[0].get("later") == {"new": 1.0}, "what a newer build wrote stays")
	for text: String in ["", "[", "null", "[]", "{\"t\":\"x\",\"under\":4,\"with\":{},\"lines\":[3,null],\"home\":[]}", "{\"with\":[1,{}],\"moment\":7}"]:
		var f := FileAccess.open(main.pictures._file(p.id, ".json"), FileAccess.WRITE)
		f.store_string(text)
		f.close()
		var it := again()
		check(it.size() == 1 and it[0].t == 1766000000.0 and it[0].under != "" and it[0].lines == [] and it[0].with == [], "the picture is still there with: " + text)
		main.pictures.open_page()
		main.crabs.book.show_one(it[0])
		main.crabs.close_book()
	DirAccess.remove_absolute(main.pictures._file(p.id, ".json"))
	check(again().size() == 1, "and with nothing at all")
	for name: String in ["holiday.jpg", "brought.json"]:
		var f := FileAccess.open(main.pictures.folder() + "/" + name, FileAccess.WRITE)
		f.store_string("[1")
		f.close()
	main.pictures.open_page()
	await wait(0.3)
	check(main.crabs.book != null, "a file that is no picture does no harm")
	main.crabs.close_book()
	main.pictures.begin()


## A folder that can't be written to stands in for a phone that is full.
func case_no_room() -> void:
	await empty()
	var folder: String = main.pictures.folder()
	if DirAccess.dir_exists_absolute(folder):
		DirAccess.remove_absolute(folder)
	var f := FileAccess.open(folder, FileAccess.WRITE)
	f.store_string("in the way")
	f.close()
	main.pictures._read = false
	main.postcards.open()
	await wait(0.5)
	await press("Take the picture")
	await wait(1.0)
	check(main.postcards.camera.hint() == main.words.pictures.no_room and main.pictures.all().is_empty(), "it is said that there is no room: " + main.postcards.camera.hint())
	check(main.postcards.camera.last == null, "and nothing goes to the corner")
	DirAccess.remove_absolute(folder)
	await press("Take the picture")
	await wait(1.0)
	check(main.pictures.all().size() == 1, "with room again it is kept")
	await press("Close")


## Pictures of funny moments from before there was a place for all of them.
func case_from_the_album() -> void:
	await empty()
	sim.state.album = {"next": 1, "cards": []}
	for i in 3:
		var c := Album.add(sim, "habit", ["crab:70"], "Any crumbs?", "long_sand", "", 1766000000.0 + i)
		main.album._store(c, image())
	main.pictures.begin()
	await wait(1.0)
	check(again().size() == 3 and main.pictures.all()[0].lines == ["Any crumbs?"] and main.pictures.all()[0].under.begins_with(sim.content.name_of("long_sand")), "they come in with their words: %s" % [main.pictures.all()])
	main.pictures.remove(main.pictures.all()[0])
	main.pictures.begin()
	await wait(1.0)
	check(again().size() == 2, "one that was deleted doesn't come back")
	check(FileAccess.file_exists(main.album.file_of(Album.cards(sim)[2])), "and is still on the animal's page")


## There used to be an end at 400 files.
func case_many() -> void:
	await empty()
	var small := Image.create_empty(11, 13, false, Image.FORMAT_RGB8)
	for i in 450:
		main.pictures.keep(small, {"t": 1766000000.0 + i * 40000.0, "under": str(i)})
	main.album.begin()
	main.pictures.begin()
	await wait(1.0)
	check(again().size() == 450 and main.pictures.all()[0].under == "449", "all of them are kept, the newest first")
	main.pictures.open_page()
	await wait(0.5)
	var book: PicturesPage = main.crabs.book
	var shown := func() -> int: return book.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.has_meta("picture")).size()
	check(shown.call() < 100, "a page doesn't read them all at once (%d)" % shown.call())
	for i in 40:
		book._slides.scroll_vertical = 999999
		await process_frame
		await process_frame
	check(shown.call() == 450, "and all can be reached (%d)" % shown.call())
	main.crabs.close_book()


func case_with_friends() -> void:
	await empty()
	main.pictures.keep(image(), {"t": 1000.0, "under": "a"})
	main.pictures.keep(image(), {"t": 2000.0, "under": "b", "with": ["Fern", "Teal"]})
	main.pictures.keep(image(), {"t": 3000.0, "under": "c", "with": ["Pip"], "home": "Pip"})
	check(main.pictures.with_friends().map(func(p: Dictionary) -> String: return p.under) == ["c", "b"], "those with friends")
	main.pictures.open_page()
	await wait(0.3)
	await press("With friends")
	await wait(0.3)
	var book: PicturesPage = main.crabs.book
	var says: Array = book.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	check(says.any(func(s: String) -> bool: return s.ends_with(", with Pip, Fern and Teal")), "the day says who was there, each once: %s" % [says])
	book.show_one(main.pictures.with_friends()[0])
	await wait(0.2)
	check(book.find_child("left", true, false).disabled and not book.find_child("right", true, false).disabled, "the arrows go through those only")
	PicturesPage.side = "all"
	main.crabs.close_book()


func case_further() -> void:
	await yard("", [["bench", 4, 1]])
	var was: Array = main.view.limits().duplicate()
	main.postcards.open()
	await wait(0.5)
	var up: Array = main.view.limits().duplicate()
	check(up[1] > was[1] * 1.2 and up[2] < was[2] and up[0] == was[0], "the camera goes further back and lower: %s, %s" % [was, up])
	var tower := MeshInstance3D.new()  # As tall as a home may one day be.
	tower.mesh = BoxMesh.new()
	(tower.mesh as BoxMesh).size = Vector3(2, 18, 2)
	tower.position.y = 9.0
	(main.home.things.values()[0] as Node3D).add_child(tower)
	await press("Close")
	await wait(1.0)
	check(main.view.limits() == was, "put away, the view is as it was")
	main.postcards.open()
	await wait(0.5)
	main.view.zoom = main.view.limits()[1]
	main.view.tilt = main.view.limits()[2] - main.view.want().pitch
	await wait(2.0)
	var top: Vector3 = tower.global_transform * Vector3(0, 9, 0)
	check(main.view.limits()[1] > up[1], "with something tall it goes further still: %s" % [main.view.limits()])
	var at := Portrait._across(main.postcards.lens_of(main.postcards.camera.window()), top)
	check(at.y > 0.0 and at.y < 1.0, "and a tower fits: %s" % at)
	tower.queue_free()
	await press("Close")
	await wait(1.0)
	check(main.view.zoom <= was[1] + 0.01 and main.view.tilt + main.view.want().pitch >= was[2] - 0.01, "and comes back (%s, %s)" % [main.view.zoom, main.view.tilt])
