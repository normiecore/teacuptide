extends "res://tests/shot.gd"
## Makes cards of a furnished home and saves the screen where they are made, on each of its tabs, and the cards themselves.
## VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json xvfb-run -a godot --path game --rendering-driver vulkan --rendering-method mobile
##   --resolution 390x844 -s res://tests/postcard_shot.gd -- OUT_FOLDER STATE...
## STATE is one from shot.gd, such as home_day or beach_ashore_dusk, or crab_KIND. With SCALE=2 twice as sharp, and TEXT is
## how large words are.

var out := ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://postcard_shot_%d.json" % OS.get_process_id())
	main.save_file.erase()
	root.add_child(main)
	while main.mode == main.Mode.LOADING:
		await process_frame
	if OS.has_environment("TEXT"):
		main._on_settings("text")
		main.hud.close()
		main.sim.state.options.text = float(OS.get_environment("TEXT"))
		main.apply_wishes()
	if OS.has_environment("SCALE"):
		root.size = Vector2i(390, 844) * int(OS.get_environment("SCALE"))
	out = args[0]
	for state: String in args.slice(1):
		await _set_up(main, state if not state.begins_with("crab") else "home_day")
		var cards: Postcards = main.postcards
		if state.begins_with("crab"):
			main.crabs.open_book()
			var kind := state.trim_prefix("crab_")
			main.crabs.book._postcard(main.crabs.book._job(kind, "grown", 1), "Pickle", "Pickle, 29 December 2026")
		else:
			main.satchel.fill()
			cards.open()
			await frames(25)
			await cards._take()
			cards.close()
			main.pictures.open_page()
			cards.show_card(cards.kept, Callable())
		await frames(30)
		var page := cards.page
		await save(state + "_paper")
		print("%s: %d draws on the page at rest" % [state, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
		await _white(main, page)
		await save(state + "_held")
		page.show_tab("stickers")
		await frames(120)
		await save(state + "_stickers")
		page.show_tab("words")
		await frames(12)
		await save(state + "_words")
		page.show_tab("draw")
		await frames(12)
		await save(state + "_draw")
		(await page.compose()).save_jpg("%s/%s_white.jpg" % [out, state], 0.92)
		for paper: String in CardDesign.PAPERS:
			page.design = CardDesign.fresh(paper, "Long Sand, 29 December 2026")
			_decorate(page, paper)
			(await page.compose()).save_jpg("%s/%s_%s.jpg" % [out, state, paper], 0.92)
		await cards._do("keep")
		await frames(12)
		await save(state + "_kept")
		cards.close()
		if not state.begins_with("crab"):
			PicturesPage.side = "cards"
			main.crabs.book.show_kinds()
			await frames(12)
			await save(state + "_pictures")
			main.crabs.book.show_one(main.pictures.cards()[0])
			await frames(12)
			await save(state + "_one")
		main.crabs.close_book()
	quit()


func _white(main: Node, page: CardPage) -> void:
	page.show_tab("words")
	page._write("The new kitchen is open!")
	page.item().turn = -0.03
	page.item().size = 0.8
	page.choose(-1)
	page.show_tab("stickers")
	var ids: Array = main.postcards.stickers.all().found + main.postcards.stickers.all().made
	page.stick(ids[0])
	CardDesign.put(page.item(), Vector2(300, 70))
	page.stick("shape:heart")
	CardDesign.put(page.item(), Vector2(330, 440))
	page.item().size = 0.7
	page.choose(page.held - 1)
	page.refresh()
	await frames(60)


func _decorate(page: CardPage, paper: String) -> void:
	var i := CardDesign.PAPERS.find(paper)
	var hands := CardDesign.HANDS.keys()
	page.design.items.append(CardDesign.words(["Wish you were here", "All quiet here"][i % 2], hands[i % hands.size()], CardDesign.INKS[1 if i % 2 else 5], Vector2(180, 120)))
	page.design.items[-1].size = 1.5
	for k in 3:
		page.design.items.append(CardDesign.shape(CardDesign.SHAPES[(i + k * 3) % 8], CardDesign.INKS[(i + k + 2) % 8], Vector2(70 + k * 100, 330), 0.2 * (k - 1)))
	var all := page._stickers.all()
	var n := 0
	for kind: String in all:
		if all[kind].size() > i:
			page.design.items.append(CardDesign.sticker(all[kind][i], Vector2(60 + n * 80, 240), 0.1 * (n - 1)))
			n += 1
	var wave := CardDesign.line(CardDesign.INKS[2], CardDesign.WIDES[i % 3])
	var points := PackedVector2Array()
	for k in 60:
		points.append(Vector2(60 + k * 4.0, 60 + 14.0 * sin(k * 0.35)))
	wave.points = CardDesign.simplify(points)
	page.design.items.append(wave)


func frames(many: int) -> void:
	for i in many:
		await process_frame


func save(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])
