extends "res://tests/home_base.gd"
## Pictures out of the album in frames: hung, changed, taken off, taken off their page, given away and saved, the large
## frame, and coming closer with a postcard.

const AT := Vector3(0, 0.76, 0.05)

var _seen: Image


func play() -> void:
	if pictures:  # Only what is saved is drawn, which needs --fixed-fps 60. Take this out if the game gets GPU particles.
		_seen = main.look.stage.get_texture().get_image()
		RenderingServer.render_loop_enabled = false
	if wants("rules"):
		rules()
	if wants("frame"):
		await frame()
	if wants("own"):
		await own_ones()
	if wants("missing"):
		await missing()
	if wants("away"):
		away()
	if wants("large"):
		await large()
	if wants("closer"):
		await closer()
	if wants("wall"):
		await wall()


## ONLY="frame wall" plays just those.
func wants(part: String) -> bool:
	return not OS.has_environment("ONLY") or part in OS.get_environment("ONLY").split(" ")


func picture(what: String) -> void:
	RenderingServer.render_loop_enabled = true
	if pictures:
		for i in 6:
			await RenderingServer.frame_post_draw
	await super(what)
	RenderingServer.render_loop_enabled = pictures == ""


func clear() -> void:
	main.hud.hush()
	sim.state.home.items = []
	main.home.refresh()
	await wait(0.5)


## So many different moments, each with its picture on this phone.
func album(many: int, drawn := true) -> Array:
	sim.state.album = {"next": 1, "cards": []}
	var out := []
	for i in many:
		var card := Album.add(sim, "habit" if i % 2 else "ride", ["crab:%d" % (i / 2 + 1) if i else "wild:quokka"], ["The best seat", "Hello, slowly", "Quite comfortable, thanks"][i % 3], "long_sand", "", 1766000000.0 + i * 86400.0)
		out.append(card)
		var file: String = main.album.file_of(card)
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(file.get_base_dir()))
		if drawn:
			_shot(i).save_jpg(file, 0.85)
		elif FileAccess.file_exists(file):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	PhotoModels._there.clear()
	PhotoModels._photos.clear()
	PhotoModels._made.clear()
	main.furniture.sets.show.new_home()
	return out


## A picture that can be told from the next: what is on the screen if there is one, with a coloured corner.
func _shot(i: int) -> Image:
	var out := Image.create_empty(632, 760, false, Image.FORMAT_RGB8)
	out.fill(Color.from_hsv(fmod(i * 0.17, 1.0), 0.5, 0.8))
	if pictures:
		var seen := _seen.duplicate() as Image
		seen.convert(Image.FORMAT_RGB8)
		var high := seen.get_width() * 760 / 632
		seen = seen.get_region(Rect2i(0, clampi(120 + 25 * i, 0, maxi(0, seen.get_height() - high)), seen.get_width(), high))
		seen.resize(632, 760)
		out = seen
		out.fill_rect(Rect2i(0, 0, 90, 90), Color.from_hsv(fmod(i * 0.17, 1.0), 0.6, 0.9))
	return out


func look(item: Dictionary) -> Dictionary:
	return item.look if item.get("look") is Dictionary else {}


func has_photo(item: Dictionary) -> bool:
	return main.home.things[int(item.uid)].get_children().any(func(c: Node) -> bool: return c is MeshInstance3D and c.mesh and c.mesh.has_meta("paint"))


func ids(kind: String) -> Array:
	return main.hud.cloth.things.filter(func(t: Dictionary) -> bool: return t.kind == kind).map(func(t: Dictionary) -> String: return t.id)


func undo() -> void:
	var back := func() -> Array: return main.arrange.tokens.filter(func(t: Dictionary) -> bool: return t.kind == "back" and t.age > 0.5)
	await until(func() -> bool: return not back.call().is_empty(), "Undo lies beside it", 5.0)
	if not back.call().is_empty():
		await tap_at(back.call()[0].at)
		await wait(0.4)


func rules() -> void:
	# Damaged, it is dropped, and the rest of the frame stays. One nobody has is no fault.
	for each: Array in [["x", false], [[1], false], [null, false], [{}, false], [4, true], [4.0, true], [999, true]]:
		var item := {"id": "picture_frame", "look": {"shows": "p1", "card": each[0]}}
		var said := PackedStringArray()
		Mend._thing(item, said)
		check(item.look.has("card") == each[1] and item.look.shows == "p1" and said.is_empty() == each[1], "card %s: %s %s" % [each[0], item, said])
	for each: Array in [[4, false], [["1"], false], ["../x", false], ["", false], ["1".repeat(40), false], ["1766000000123", true]]:
		var item := {"id": "picture_frame", "look": {"shows": "p1", "photo": each[0]}}
		Mend._thing(item, PackedStringArray())
		check(item.look.has("photo") == each[1] and item.look.shows == "p1", "photo %s: %s" % [each[0], item])
	# What hangs in a frame is never let go to make room.
	album(0)
	var first := Album.add(sim, "ride", ["crab:1"], "Up", "long_sand", "", 1.0)
	var second := Album.add(sim, "ride", ["crab:1"], "Up", "long_sand", "", 2.0)
	sim.state.bag.stored_items.append({"id": "picture_frame", "from_place": "long_sand", "skin": null, "look": {"card": float(first.uid)}})
	for i in Album.MOST:
		Album.add(sim, "ride", ["crab:1"], "Up", "long_sand", "", 3.0 + i)
	check(Album.cards(sim).size() == Album.MOST and not Album.by_uid(sim, int(first.uid)).is_empty() and Album.by_uid(sim, int(second.uid)).is_empty(), "the one in a frame stays, the next goes")
	sim.state.bag.stored_items.clear()
	# The large frame.
	album(44, false)
	check(Sizes.open(sim, "picture_frame").is_empty() and Sizes.open(sim, "hung_picture_frame").is_empty(), "no sizes for a frame at 44")
	check(Sizes.open(sim, "rug").size() == 3, "others are as they were")
	check(Sizes.open(sim, "large_picture_frame").size() == 2, "a large one can always be made small again")
	album(45, false)
	check(Sizes.open(sim, "picture_frame").size() == 2 and Sizes.open(sim, "hung_picture_frame").size() == 2, "two at 45")
	album(0)


func frame() -> void:
	var item := put("picture_frame", Vector2i(2, 2))
	album(5)
	await tap_thing("picture_frame", AT)
	await until(func() -> bool: return look(item).get("shows", "") == "p1", "with five moments a touch keeps the view, as ever")
	check(not main.hud.cloth.open, "and asks nothing")
	var cards := album(6)
	await wait(1.0)
	await tap_thing("picture_frame", AT)
	await until(func() -> bool: return main.hud.cloth.out > 0.95, "with six it asks which one")
	check(ids("card") == ["6", "5", "4", "3", "2", "1"], "the newest first: %s" % [ids("card")])
	check(ids("view").size() == 1 and ids("before").is_empty(), "and the view from here")
	var show_: Node = main.furniture.sets.show
	await until(func() -> bool: return cards.all(func(c: Dictionary) -> bool: return show_._small.has(int(c.uid))), "each gets its small picture")
	await wait(1.0)
	await picture("tray")
	await tap_on_cloth("card", "6")
	await until(func() -> bool: return look(item).get("card") == 6, "it is in the frame")
	check(look(item).shows == "p1" and has_photo(item), "with the picture itself, and the painting is still behind it: %s" % [look(item)])
	await wait(2.5)
	await picture("frame")
	# Another, and back.
	await tap_thing("picture_frame", AT)
	await tap_on_cloth("card", "5")
	await until(func() -> bool: return look(item).get("card") == 5, "another takes its place")
	await undo()
	check(look(item).get("card") == 6 and has_photo(item), "Undo brings the first back: %s" % [look(item)])
	# Off its page, and back on it.
	var card := Album.by_uid(sim, 6)
	Album.remove(sim, card)
	main.home.refresh()
	check(not has_photo(item) and look(item).shows == "p1", "taken off its page, the frame shows what it did before")
	Album.put_back(sim, card)
	main.home.refresh()
	check(has_photo(item), "put back, it hangs there again")
	# Saved and opened again.
	var again := Sim.new(sim.content, 3)
	again.resume(SaveFile.decode(SaveFile.encode(sim.state)), main.clock.now())
	var there: Dictionary = again.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "picture_frame")[0]
	check(int(PhotoModels.card_of(again, there).uid) == 6, "it is saved as it was: %s" % [there])
	var older: Dictionary = SaveFile.decode(SaveFile.encode(sim.state))
	older.erase("album")
	again.resume(older, main.clock.now())
	check(PhotoModels.card_of(again, again.state.home.items[0]).is_empty() and PhotoModels.state(again.state.home.items[0], again) == "", "a home with no album shows the painting")
	# Off again.
	await wait(1.0)
	await tap_thing("picture_frame", AT)
	await tap_on_cloth("before")
	await until(func() -> bool: return not look(item).has("card"), "what was there before comes back")
	check(look(item).shows == "p1" and not has_photo(item), "the painting is there")
	await undo()
	check(look(item).get("card") == 6, "and Undo hangs the picture up again")
	# The view, which must not lose the painting before Undo.
	await tap_thing("picture_frame", AT)
	await tap_on_cloth("view")
	await until(func() -> bool: return look(item).get("shows") == "p2" and not look(item).has("card"), "the view goes in")
	await undo()
	check(look(item).get("card") == 6 and look(item).shows == "p1" and Paintings.ids(sim) == ["p1"], "and Undo has both back: %s %s" % [look(item), Paintings.ids(sim)])
	await clear()


## A card of the player's own hangs in a frame, changes with it, and comes off by itself when it is deleted.
func own_ones() -> void:
	album(0)
	var design := CardDesign.fresh("kraft", "Long Sand")
	var card: Dictionary = main.pictures.keep_card(_shot(2), design, {"under": "Long Sand"}, {}, {}, _shot(1))
	check(not card.is_empty() and main.pictures.cards() == [card], "a card is kept")
	var item := put("picture_frame", Vector2i(2, 2))
	item.look = {"shows": "p1"}
	main.home.refresh()
	await wait(0.5)
	await tap_thing("picture_frame", AT)
	await until(func() -> bool: return main.hud.cloth.out > 0.95, "with one card a frame asks what to show")
	await wait(0.6)
	await picture("own_tray")
	await tap_on_cloth("photo", card.id)
	await until(func() -> bool: return look(item).get("photo") == card.id, "it goes in")
	await wait(0.5)
	check(has_photo(item) and look(item).shows == "p1", "and hangs there, with the painting kept underneath")
	await picture("own_hung")
	check(not Friends.thing_for(item).look.has("photo") and item.look.photo == card.id, "friends who visit don't get it")
	var gift := Presents.tidy(sim.content, {"kind": "stored", "id": "picture_frame", "look": {"photo": card.id}})
	check(not JSON.stringify(gift).contains("photo"), "nor whoever is given the frame: %s" % [gift])
	var was := PhotoModels.state(item, sim)
	main.pictures.keep_card(_shot(4), design, {}, card)
	check(PhotoModels.state(item, sim) != was, "changed, it is drawn again")
	main.pictures.remove(card)
	main.home.refresh()
	check(not has_photo(item), "deleted, the frame has its painting again")
	main.pictures.undo()
	main.home.refresh()
	check(has_photo(item), "and put back, it hangs there again")
	await undo()
	check(not look(item).has("photo") and look(item).shows == "p1", "Undo beside the frame takes it out: %s" % [look(item)])
	for p: Dictionary in main.pictures.all().duplicate():
		main.pictures.remove(p)
	main.pictures.forget_gone()
	await clear()


## On a new phone the pictures are drawn again.
func missing() -> void:
	album(7, false)
	var item := put("picture_frame", Vector2i(2, 2))
	item.look = {"card": 3}
	main.home.refresh()
	check(not has_photo(item), "no picture yet, so the frame has its own painting")
	await wait(0.5)
	var card := Album.by_uid(sim, 3)
	PhotoModels.keep(card, ImageTexture.create_from_image(_shot(3)))
	main.home.refresh()
	check(has_photo(item), "once it is drawn it hangs there")
	await tap_thing("picture_frame", AT)
	await until(func() -> bool: return main.hud.cloth.out > 0.95, "the others can be chosen without a picture")
	await wait(1.0)
	await picture("tray_missing")
	await tap_on_cloth("card", "7")
	await until(func() -> bool: return look(item).get("card") == 7, "and hang")
	check(not has_photo(item), "with the painting until theirs is there")
	await clear()


## Nobody else ever gets the number of a picture: on their phone it would be another one.
func away() -> void:
	album(6)
	var item := {"id": "picture_frame", "uid": 5, "tile": [1, 1], "turn": 0, "from_place": "long_sand", "skin": null, "by": [], "look": {"shows": "p1", "card": 6}}
	check(not Friends.thing_for(item).look.has("card") and item.look.card == 6, "friends who visit don't get it")
	check(not Friends.story_of(item).get("look", {}).has("card"), "nor whoever is given the frame")
	sim.state.bag.stored_items.append({"id": "picture_frame", "from_place": "long_sand", "skin": null, "look": {"card": 6}})
	var line: Array = Presents.in_satchel(sim).filter(func(l: Dictionary) -> bool: return l.id == "picture_frame")
	check(line.size() == 1 and line[0].why == "", "it can be given: %s" % [line])
	var gift := Presents.tidy(sim.content, {"kind": "stored", "id": "picture_frame", "look": {"card": 6}})
	check(not JSON.stringify(gift).contains("card"), "as an ordinary frame: %s" % [gift])
	var before: int = sim.state.bag.stored_items.size()
	Friends.receive(sim, {"kind": "stored", "id": "picture_frame", "look": {"card": 6}})
	check(sim.state.bag.stored_items.size() == before + 1 and not JSON.stringify(sim.state.bag.stored_items[-1]).contains("card"), "and one that comes with a number loses it: %s" % [sim.state.bag.stored_items[-1]])
	sim.state.bag.stored_items.clear()


func wall() -> void:
	album(6)
	put("cottage", Vector2i(1, 1))
	main.uses.touch(thing("cottage"), Vector2(195, 400))
	await until(func() -> bool: return main.rooms.on() and main.mode == main.Mode.HOME and main._page <= 0.05, "into the cottage", 40.0)
	await wait(1.0)
	var places: Array = Hanging.places(sim).filter(func(p: Array) -> bool: return main.home.wall_shows(p[0], p[1]))
	var on := []
	for i in 2:
		sim.state.bag.stored_items.append({"id": "picture_frame", "from_place": "long_sand", "skin": null, "look": {"card": 5 + i}})
		on.append(sim.place_stored("hung_picture_frame", places[i][0], places[i][1], main.clock.now()))
	main.home.refresh()
	check(on.all(func(i: Dictionary) -> bool: return i.get("id") == "hung_picture_frame" and has_photo(i)), "both hang on the wall with their pictures: %s" % [on])
	if on[1].get("id") == "hung_picture_frame":
		album(45)
		var was := Sizes.change(sim, on[1], "hung_large_picture_frame")
		check(not was.is_empty() and look(on[1]).card == 6, "one is made large where it hangs, and keeps its picture")
		main.home.refresh()
		check(has_photo(on[1]), "and shows it")
	await wait(1.0)
	await picture("wall")


func large() -> void:
	album(45)
	await clear()
	var item := put("picture_frame", Vector2i(2, 2))
	put("picture_frame", Vector2i(4, 2)).look = {"shows": "p1"}
	item.look = {"card": 45}
	main.home.refresh()
	var wood := int(sim.state.bag.materials.driftwood)
	main.arrange.resize(item, "large_picture_frame")
	check(item.id == "large_picture_frame" and has_photo(item) and int(sim.state.bag.materials.driftwood) == wood - 2, "it is large, for two more pieces of driftwood")
	main.arrange.resize(sim.state.home.items[1], "large_picture_frame")
	await wait(2.0)
	await picture("large")
	put("picture_frame", Vector2i(3, 4)).look = {"card": 44}
	sim.state.home.items[1].look = {"card": 43}
	main.home.refresh()
	main.walker.enter(Vector2i(6, 6), main.home.tile_middle, main.open_at_home)
	main.view.slide = Vector3.ZERO
	await wait(2.0)
	main.view.zoom = main.view.limits()[0]
	main.view.slide = main.home.things[int(item.uid)].global_position + Vector3(-0.2, 0, 0.9) - main.view._focus
	main.view.slide.y = 0.0
	await wait(3.0)
	await picture("large_near")
	main.view.zoom = 1.0
	main.view.slide = Vector3.ZERO
	main.arrange.resize(sim.state.home.items[1], "picture_frame")
	check(sim.state.home.items[1].id == "picture_frame", "it can be small again")
	await undo()
	check(sim.state.home.items[1].id == "large_picture_frame", "and Undo takes that back")
	await clear()


func closer() -> void:
	album(19, false)
	var usual: float = main.view.limits()[0]
	main.postcards.open()
	await wait(0.5)
	check(main.view.limits()[0] == usual, "at 19 it is held as near as ever")
	main.postcards._do("back")
	await wait(0.5)
	album(20, false)
	main.postcards.open()
	await wait(0.5)
	check(is_equal_approx(main.view.limits()[0], usual * 0.5), "at 20 it can be twice as near")
	check(main.postcards.camera.hint() == main.words.postcards.fresh.closer, "which is said once")
	main.view.zoom = usual
	await wait(2.0)
	await picture("near_before")
	main.view.pinch(0.1)
	await wait(2.0)
	check(is_equal_approx(main.view.zoom, usual * 0.5), "and no nearer than that")
	await picture("near")
	main.postcards._do("back")
	await wait(1.0)
	check(is_equal_approx(main.view.zoom, usual) and main.view.limits()[0] == usual, "put away, the view is as near as it may be: %s" % main.view.zoom)
	main.postcards.open()
	await wait(0.5)
	check(main.postcards.camera.hint() != main.words.postcards.fresh.closer, "and it isn't said again")
	main.postcards._do("back")
	await wait(0.3)
