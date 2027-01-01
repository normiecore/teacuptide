extends "res://tests/silly_test.gd"
## Kept pictures (play/pictures.gd): every one stays until the player deletes it, whatever the phone, the home or a damaged
## file does. And how far the camera can go, and what it leaves as it was.
##   scripts/test.py pictures


func _init() -> void:
	if OS.get_environment("ONLY") == "":
		OS.set_environment("ONLY", ",".join(["kept", "deleted", "damaged", "no_room", "from_the_album", "many", "with_friends", "further", "busy", "drawn_again", "nonsense", "copied", "cards", "designs", "full_card"]))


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


func small_card(p: Dictionary, was := {}, words := "Tea at four") -> Dictionary:
	var design := CardDesign.fresh("kraft", "Long Sand")
	design.items.append(CardDesign.words(words, "pencil", CardDesign.INKS[2], CardDesign.FIRST))
	return main.pictures.keep_card(image(0.8), design, {"under": p.get("under", "x")}, was, p)


## A card is kept beside its picture, can be changed, and stays when the picture goes.
func case_cards() -> void:
	await empty()
	var p: Dictionary = main.pictures.keep(image(), {"t": 1000.0, "under": "Long Sand"}, image(0.1))
	var card := small_card(p)
	check(again().size() == 2 and main.pictures.cards().size() == 1, "a card is one more picture")
	card = main.pictures.cards()[0]
	p = main.pictures.all().filter(func(q: Dictionary) -> bool: return not Pictures.is_card(q))[0]
	check(CardDesign.tidy(card.card).items[1].text == "Tea at four" and CardDesign.tidy(card.card).paper == "kraft", "and what is on it is known after the game was closed: %s" % [card])
	check(main.pictures.from(card).get_size() == Vector2(1106, 1330) and main.pictures.before(card) != null, "with what it was made of")
	main.pictures.remove(p)
	main.pictures.forget_gone()
	check(main.pictures.from(card) != null, "also once that picture is deleted")
	small_card({}, card, "Tea at five")
	check(again().size() == 1 and main.pictures.cards()[0].card.items[1].text == "Tea at five", "changed, it is still one card")
	card = main.pictures.cards()[0]
	main.pictures.remove(card)
	main.pictures.undo()
	check(main.pictures.from(main.pictures.cards()[0]) != null and main.pictures.cards()[0].card.items.size() == 2, "deleted and put back, it is whole")
	# Begun and put away: it is there again, and nothing is in Pictures.
	await empty()
	p = main.pictures.keep(image(), {"t": 1000.0, "under": "Long Sand"})
	main.postcards.show_card(p, Callable())
	main.postcards.page._write("Half done")
	main.postcards._do("close")
	again()
	check(main.pictures.all().size() == 1, "one that wasn't kept isn't in Pictures")
	main.postcards.show_card(main.pictures.all()[0], Callable())
	check(main.postcards.page.design.items.any(func(i: Dictionary) -> bool: return i.get("text") == "Half done"), "and is there again the next time: %s" % [main.postcards.page.design])
	check(main.postcards.page.can_undo(), "from where Undo still takes it off")
	await main.postcards._do("keep")
	check(main.pictures.cards().size() == 1 and not main.pictures.all().any(func(q: Dictionary) -> bool: return q.has("draft")), "once kept, the next one begins empty")
	main.postcards._do("close")
	for text: String in ["3", "[]", "{}", "{\"items\":4}", "{\"items\":[null,3,{}]}"]:  # One that can't be read is still a picture.
		card = main.pictures.cards()[0] if not main.pictures.cards().is_empty() else {}
		if card.is_empty():
			break
		card.card = JSON.parse_string(text)
		main.pictures.open_page()
		main.crabs.book.show_one(card)
		main.postcards.change_card(card, Callable())
		if main.postcards.is_open():
			main.postcards._do("close")
		else:
			main.crabs.close_book()
		check(FileAccess.file_exists(main.pictures.path_of(card)), "its picture is still there with: " + text)


## What is read from the phone is mended or left out, and what a newer build wrote stays.
func case_designs() -> void:
	for bad: Variant in [null, 3, "x", [], {}, {"items": 4}]:
		check(CardDesign.tidy(bad).is_empty(), "no card: %s" % [bad])
	var place := [180.0, 240.0]
	var out := CardDesign.tidy({"v": 9, "paper": "gold", "then": "x", "glitter": 1, "items": [null, 3, {}, {"k": 4},
		{"k": "words"}, {"k": "words", "text": "Hi", "at": place}, {"k": "words", "text": "Hi", "at": ["x", 2]}, {"k": "words", "text": "a".repeat(900), "at": [9999, -50], "size": 90, "turn": "x", "ink": "no", "hand": "claw"},
		{"k": "sticker", "at": place}, {"k": "sticker", "id": "nobody:knows", "at": place, "size": -4}, {"k": "shape", "id": "anvil", "at": place}, {"k": "shape", "id": "star", "at": place, "turn": 90},
		{"k": "line"}, {"k": "line", "points": [1]}, {"k": "line", "points": [1, "x"]}, {"k": "line", "points": [1, 2, 3], "wide": 900}, {"k": "foil", "of": "later"}]})
	check(out.v == 9 and out.glitter == 1 and out.paper == "plain" and out.then == false, "the card itself: %s" % [out])
	check(out.items.map(func(i: Dictionary) -> String: return i.k) == ["words", "words", "sticker", "shape", "line", "foil"], "what can be shown stays, and what isn't known: %s" % [out.items])
	var long: Dictionary = out.items[1]
	check(long.text.length() == CardDesign.LETTERS and Rect2(Vector2.ZERO, CardDesign.SIZE).has_point(CardDesign.at_of(long)) and long.size == CardDesign.LARGEST and long.hand == "marker", "words that are too much: %s" % [long])
	var once := JSON.stringify(CardDesign.tidy(JSON.parse_string(JSON.stringify(out))))
	check(once == JSON.stringify(CardDesign.tidy(JSON.parse_string(once))) and once.contains("\"glitter\""), "written and read, it stays the same: " + once)
	var card := Postcard.new()
	card.design = out
	main.hud._root.add_child(card)
	await wait(0.2)
	card.queue_free()
	var wild := PackedVector2Array()
	for i in 5000:
		wild.append(Vector2(180 + 170 * sin(i * 0.37), 240 + 230 * cos(i * 0.91)))
	check(CardDesign.simplify(wild).size() <= CardDesign.POINTS * 2, "a scribble is never longer than it may be")


## With as much on it as fits, the next thing is refused with a word, and nothing is lost.
func case_full_card() -> void:
	await empty()
	main.postcards.show_card(main.pictures.keep(image(), {"under": "Long Sand"}), Callable())
	var page: CardPage = main.postcards.page
	for i in CardDesign.MOST + 5:
		page.stick("shape:star")
	check(page.design.items.size() == CardDesign.MOST and page.hint() == main.words.own_cards.full, "%d things: %s" % [page.design.items.size(), page.hint()])
	page.take_off()
	page.stick("shape:moon")
	check(page.design.items.size() == CardDesign.MOST and page.design.items[-1].id == "moon", "one off, and there is room")
	main.postcards._do("close")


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
	check(up[1] > was[1] * 1.2 and up[2] < was[2] and up[0] < was[0], "the camera goes further back, nearer and lower: %s, %s" % [was, up])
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


## While something is being done the camera lies across from the way out, and what is being done goes on.
func case_busy() -> void:
	await empty()
	var stars: Pastime = main.pastimes.named("stars")
	var had: bool = sim.seen("postcard")
	stars.start()
	await wait(1.5)
	check(main.pastimes._camera.visible == had, "somebody who has never had it out doesn't see it")
	sim.mark_seen("postcard")
	await wait(1.5)
	var button: Control = main.pastimes._camera
	var out: Control = main.pastimes._button
	var wide: float = button.get_viewport_rect().size.x
	check(button.visible and button.size.x >= 44.0 and absf(button.position.x + button.size.x * 0.5 - (wide - out.position.x - out.size.x * 0.5)) < 1.0, "the camera lies across from the way out")
	var at: Vector2 = button.position + button.size * 0.5
	for down: bool in [true, false]:
		var event := InputEventScreenTouch.new()
		event.position = at
		event.pressed = down
		check(main.pastimes.takes(event), "it takes the touch")
	await wait(0.5)
	check(main.pictures.all().size() == 1 and again()[0].again == "", "a picture is kept")
	check(main.pastimes.now == stars and main.mode == main.Mode.PASTIME and main.pastimes._new != null, "and the stars go on")
	await wait(2.5)
	check(main.pastimes._new == null, "it goes from the screen by itself")
	stars.leave()
	await wait(1.0)
	check(not button.visible, "and the camera with the rest")


## Only the lines are left of what was taken, as on a new phone.
func only_lines() -> void:
	for f: String in files():
		if f.ends_with(".jpg"):
			DirAccess.remove_absolute(main.pictures.folder() + "/" + f)


func case_drawn_again() -> void:
	await empty()
	await yard("", [["bench", 4, 1], ["washing_line", 1, 1], ["lantern", 2, 4]])
	Wardrobe._add(sim, "scarf", main.clock.now()).merge({"at": "line", "line_uid": int(sim.item_at(Vector2i(1, 1)).uid), "peg": 1, "hung_utc": main.clock.now()}, true)
	main.home.refresh()
	main.postcards.open()
	await wait(0.6)
	await press("Take the picture")
	await wait(1.0)
	await press("Close")
	var p: Dictionary = main.pictures.all()[0]
	var it := DrawnAgain.read(p.again)
	check(not it.is_empty() and it.has("me") and it.has("crab"), "a picture has its line (%d letters)" % p.again.length())
	var then := DrawnAgain.home_of(main, it)
	var where := func(of: Sim) -> Array:
		var out: Array = (of.state.home.items + of.state.home.plants).map(func(t: Dictionary) -> String: return "%s %d %d %d" % [t.id, t.tile[0], t.tile[1], int(t.get("turn", 0))])
		out.sort()
		return out
	var all: Array = where.call(sim)
	check(where.call(then).size() > 2 and where.call(then).all(func(t: String) -> bool: return t in all), "what stood there stands there again: %s" % [where.call(then)])
	check(Wardrobe.items(then).size() == Wardrobe.items(sim).filter(func(g: Dictionary) -> bool: return g.at == "line").size() and not Wardrobe.items(then).is_empty(), "and the washing hangs")
	only_lines()
	var before := JSON.stringify(sim.state.home)
	var children: int = main.get_child_count()
	check(again().size() == 1 and main.pictures.small(p) == null, "as a line only it is still among them")
	main.pictures.open_page()
	await wait(3.0)
	check(main.pictures.is_here(p) and main.pictures.small(p) != null, "looked at, it is drawn again")
	main.crabs.book.show_one(main.pictures.all()[0])
	await wait(0.3)
	var says: Array = main.crabs.book.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	check(main.words.pictures.drawn in says and again()[0].drawn == true, "and says so: %s" % [says])
	main.crabs.close_book()
	await wait(0.5)
	check(JSON.stringify(sim.state.home) == before and main.get_child_count() == children and main.person.visible and main.crab.visible, "nothing here has changed")
	only_lines()
	main.pictures.open_page()
	main.crabs.close_book()
	await wait(1.0)
	check(not main.pictures.is_here(p), "nothing is drawn once the page is closed")
	main.pictures.open_page()
	main.pictures.remove(main.pictures.all()[0])
	await wait(1.0)
	check(files().filter(func(f: String) -> bool: return f.ends_with(".jpg")).is_empty(), "nor one that was deleted while it waited: %s" % [files()])
	main.crabs.close_book()


## A line may be damaged, or be from another build. It is drawn as far as it can be, or not at all, and does no harm.
func case_nonsense() -> void:
	await empty()
	await yard("", [["bench", 4, 1]])
	main.postcards.open()
	await wait(0.6)
	var line := DrawnAgain.line(main, main.postcards.lens_of(main.postcards.camera.window()))
	await press("Close")
	var whole: Dictionary = JSON.parse_string(line)
	for text: String in ["", "[]", "{}", line.left(200), "x".repeat(9000)]:
		check(DrawnAgain.read(text).is_empty() and await DrawnAgain.draw(main, text) == null, "no use: " + text.left(20))
	var odd := [null, 7, "x", [], [1, "x"], {}, {"id": 4}, [[null, 1, 2, 3, 4], ["nothing_we_know", 1, 1, 0, 9], ["bench", 1e9, -4, 77, 9, {"holds": 3, "look": 5, "tile": "x"}], ["bench", 1, 1, 0, 9, {"turn": "x", "id": 5}]]]
	for key: String in whole:
		for what: Variant in odd:
			var it := whole.duplicate(true)
			it[key] = what
			await DrawnAgain.draw(main, JSON.stringify(it))
	for each: String in ["act", "looks", "on", "at", "rosy"]:
		for what: Variant in odd + [{"head": {"id": "nothing", "dye": ""}}, {"body": {"id": "yellow_coat", "dye": 4}}, {"head": 3}]:
			var it := whole.duplicate(true)
			it.me[each] = what
			it.friends = [it.me.duplicate(true), 3]
			await DrawnAgain.draw(main, JSON.stringify(it))
	await wait(0.3)
	check(main.person.visible and main.crab.visible, "the world is as it was")


class Cloud extends Node:
	signal happened(event: Dictionary)
	var has := {}

	func ask(what: String, with := {}) -> bool:
		if what == "keep":
			has[with.key] = with.text
		elif what == "forget":
			has.erase(with.key)
		return true


## From one phone to another, by way of iCloud.
func case_copied() -> void:
	await empty()
	await yard("", [["bench", 4, 1]])
	main.postcards.open()
	await wait(0.6)
	for i in 3:
		await press("Take the picture")
		await wait(0.6)
	await press("Close")
	main.pictures.keep(image(), {"t": 5.0, "under": "no line"})
	var backup: Backup = main.backup
	var was := backup.apple
	var cloud := Cloud.new()
	backup.apple = cloud
	backup._looked = true
	backup.on = false
	backup._keep_pictures()
	check(cloud.has.is_empty(), "nothing leaves the phone while copies are off")
	backup.on = true
	backup._keep_pictures()
	check(cloud.has.size() == 1 and cloud.has.keys()[0].begins_with(Backup.PICTURES) and HomeCopies.read(cloud.has.values()[0]).is_empty(), "with them on there is one copy, and nobody takes it for a home")
	backup._keep_pictures()
	var there: Array = main.pictures.all().filter(func(p: Dictionary) -> bool: return p.again != "")
	await empty()
	backup.on = true  # Opening a home reads the notes again.
	backup._looked = true
	backup._notes.pictures = "another"
	backup._on_apple({"e": "all_kept", "all": cloud.has.duplicate()})
	check(again().map(func(p: Dictionary) -> String: return p.id) == there.map(func(p: Dictionary) -> String: return p.id) and there.size() == 3, "another phone has them all, as lines: %d" % again().size())
	main.pictures.remove(main.pictures.all()[0])
	backup._on_apple({"e": "all_kept", "all": cloud.has.duplicate()})
	main.pictures.begin()
	backup._on_apple({"e": "all_kept", "all": cloud.has.duplicate()})
	check(again().size() == 2, "one that is deleted there doesn't come back: %d" % again().size())
	backup._keep_pictures()
	check(cloud.has.size() == 2, "each phone has a copy of its own")
	for text: String in ["", "x", "5|", "5|9:zzz=", "5|99999999999:AAAA", cloud.has.values()[0].left(300)]:
		backup._on_apple({"e": "all_kept", "all": {Backup.PICTURES + "bad": text}})
	check(again().size() == 2, "a damaged copy does no harm")
	backup._on_apple({"e": "all_kept", "all": cloud.has.duplicate()})
	for p: Dictionary in main.pictures.all().duplicate():
		main.pictures.remove(p)
	backup._keep_pictures()
	check(not cloud.has.has(Backup.PICTURES + "another"), "with no picture left there is no copy left")
	for i in 260:  # Each as long as one with a lot in it.
		var p: Dictionary = there[i % 3].duplicate(true)
		main.pictures.keep(image().get_region(Rect2i(0, 0, 8, 10)), {"t": 1000.0 + i, "under": str(i), "again": (p.again as String).replace("\"hour\":", "\"n%d\":%d,\"hour\":" % [i, i * 7919])})
	var text: String = main.pictures.as_lines(Backup.PICTURES_ROOM)
	check(Pictures._unpacked(text).pictures.size() == Pictures.MOST_LINES and Pictures._unpacked(text).pictures[0].under == "259", "the newest 200 fit: %d letters" % text.length())
	check(Pictures._unpacked(main.pictures.as_lines(3000)).pictures.size() < 200 and main.pictures.as_lines(3000).length() <= 3000, "with less room, fewer of them")
	backup.apple = was
	backup.on = false
	backup._notes.erase("pictures")
	cloud.free()
	await empty()
