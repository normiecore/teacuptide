extends "res://tests/shot.gd"
## Makes postcards of a furnished home and saves both the screen and the card that would be sent.
## VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json xvfb-run -a godot --path game --rendering-driver vulkan --rendering-method mobile
##   --resolution 390x844 -s res://tests/postcard_shot.gd -- OUT_FOLDER STATE:BORDER...
## STATE is one from shot.gd, such as home_day or beach_ashore_dusk, or crab_KIND.


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://postcard_shot_%d.json" % OS.get_process_id())
	main.save_file.erase()
	root.add_child(main)
	while main.mode == main.Mode.LOADING:
		await process_frame
	for job: String in args.slice(1):
		var state := job.get_slice(":", 0)
		var border := job.get_slice(":", 1)
		await _set_up(main, state if not state.begins_with("crab") else "home_day")
		var cards: Postcards = main.postcards
		if state.begins_with("crab"):
			main.crabs.open_book()
			var c := {"kind": state.trim_prefix("crab_"), "age": "grown", "glaze": 1}
			main.crabs.book._postcard(main.crabs.book._job(c.kind, "grown", 1), "Pickle" if border == "stars" else "", "%s, %s" % [main.crabs.rules.kinds[c.kind].name, main.crabs.rules.rarity_names[main.crabs.rules.kinds[c.kind].rarity].to_lower()])
		else:
			main.satchel.fill()
			cards.open()
		for i in 25:
			await process_frame
		if not state.begins_with("crab"):
			await cards._take()
			cards.close()
			cards.show_card(cards.kept, Callable())
		cards.page.card.border = border
		if border == "waves":
			cards.page.card.friend_code = "Friend code K7F2"
		for i in 20:
			await process_frame
		await save(root.get_texture().get_image(), "%s/%s_taken.png" % [args[0], state])
		(await cards.compose()).save_jpg("%s/%s_card.jpg" % [args[0], state], 0.92)
		cards.close()
		main.crabs.close_book()
	quit()


func save(picture: Image, path: String) -> void:
	picture.save_png(path)
