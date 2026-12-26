extends "res://tests/album_test.gd"
## Pictures of the album, for looking at: the button, the card, the page, and a picture beside the one drawn from its recipe.
## Not a test. Run it as tests/housemates_shot.gd says. ONLY=garden, room or beach for one of them.


func _init() -> void:
	OS.set_environment("ONLY", OS.get_environment("ONLY") if OS.get_environment("ONLY") else "garden,room,beach")


func shoot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0].path_join(name + ".png"))


func ready_to_draw() -> void:
	await until(func() -> bool: return main.mode == main.Mode.WAKING, "the game opens", 60.0)
	await wait(3.0)
	root.size = Vector2i(780, 1688)


## What was taken on the left, drawn from the recipe on the right.
func compare(name: String) -> void:
	if cards().is_empty():
		print(name, ": nothing kept")
		return
	var card: Dictionary = cards()[-1]
	print(name, ": ", card.what, " ", card.words, " ", card.again)
	var taken := Image.load_from_file(main.album.file_of(card))
	var from := Time.get_ticks_msec()
	var drawn := await AlbumView.draw(main, card)
	print("drawn again in ", Time.get_ticks_msec() - from, " ms")
	drawn.convert(taken.get_format())
	var both := Image.create_empty(taken.get_width() * 2 + 10, taken.get_height(), false, taken.get_format())
	both.blit_rect(taken, Rect2i(Vector2i.ZERO, taken.get_size()), Vector2i.ZERO)
	both.blit_rect(drawn, Rect2i(Vector2i.ZERO, drawn.get_size()), Vector2i(taken.get_width() + 10, 0))
	both.save_png(OS.get_cmdline_user_args()[0].path_join(name + "_both.png"))


func case_garden() -> void:
	await ready_to_draw()
	await yard("beach_ball", [["bench", 5, 1], ["clay_pot", 0, 1], ["lantern", 0, 4], ["water_bowl", 5, 3]])
	if not await begin("ball", 90.0):
		return
	await wait(1.0)
	var p: SmallCrabs.Pal = main.silly.now.pal
	await tap_at(on_screen(p.middle()))
	await until(func() -> bool: return not token("photo").is_empty(), "the button", 6.0)
	await wait(0.5)
	await shoot("garden_button")
	await touch_token("photo")
	await wait(12.0)
	await shoot("garden_card")
	await take_it()
	await shoot("garden_taken")
	await compare("garden")
	await press("Close")
	await wait(1.0)
	main.crabs.open_book("mine")
	main.crabs.book.show_crab(int(p.c.uid))
	await wait(1.5)
	for s: ScrollContainer in main.crabs.book.find_children("*", "ScrollContainer", true, false):
		s.scroll_vertical = 9999
	await wait(0.5)
	await shoot("garden_page")
	main.crabs.book.show_caught(int(cards()[0].uid), main.crabs.book.show_crab.bind(int(p.c.uid)))
	await wait(1.0)
	await shoot("garden_large")


func case_room() -> void:
	await ready_to_draw()
	await cottage([["rug", 2, 2], ["bookshelf", 0, 0], ["armchair", 4, 0]])
	if not await begin("share", 90.0):
		return
	await wait(3.0)
	main.album.open(main.silly.now.one.node)
	await wait(12.0)
	await shoot("room_card")
	await take_it()
	await compare("room")


func case_beach() -> void:
	await ready_to_draw()
	await quiet_home([], [], "long_sand")
	main.ashore.go_down()
	await until(func() -> bool: return main.shore != null and main.mode == main.Mode.SHORE, "at the beach", 60.0)
	await wait(3.0)
	for where: Critters in main.wildlife.ashore.values():
		if where.ones.is_empty():
			where.add_one({"id": "turnstone", "kind": 0, "spot": "sand"}, {}, false, "day")
	await wait(12.0)
	var best: Critters.One = null
	for where: Critters in main.wildlife.ashore.values():
		for one in where.ones:
			if one.spot != "air" and (best == null or one.node.global_position.distance_to(main.person.global_position) < best.node.global_position.distance_to(main.person.global_position)):
				best = one
	if best == null:
		print("nobody is here")
		return
	print("beach: ", best.id)
	best.node.get_parent()._do(best, "habit", 60.0)
	await wait(0.5)
	main.album.open(best.node)
	await wait(4.0)
	for i in 40:
		if main.album.everybody().any(func(s: Dictionary) -> bool: return s.node == best.node and s.what != ""):
			break
		await wait(0.5)
	await shoot("beach_card")
	await take_it()
	await shoot("beach_taken")
	await compare("beach")
