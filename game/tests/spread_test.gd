extends SceneTree
## Large pieces of work are spread over frames, so that the picture never stops for them: the animals that could pass by,
## laying out a beach before somebody steps down to it, and the credits.

var failures: Array[String] = []


func check(ok: bool, what: String) -> void:
	if not ok:
		failures.append(what)


func _initialize() -> void:
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 7)
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://spread.json")
	main.save_file.write(SaveFile.decode(FileAccess.get_file_as_string("res://tests/home_full.json")))
	root.add_child(main)
	while main.mode == main.Mode.LOADING:
		await process_frame

	var dunes: Shore = main.ashore.shores.long_sand.parts().filter(func(s: Shore) -> bool: return s.place == Dunes.PLACE)[0]
	check(dunes.still_to_grow() > 0, "the dunes are not made while the game loads")
	main.sim.state.crab.place = "long_sand"
	for i in 60:
		var had := dunes.still_to_grow()
		await process_frame
		check(had - dunes.still_to_grow() <= 1, "one sheet of the dunes is made in one frame, not %d" % (had - dunes.still_to_grow()))
	check(dunes.still_to_grow() == 0 and main.ashore.is_dressed() and dunes.extras.has("step"), "and soon all of them are there")

	var read := Animal._codes.size()
	check(main.wildlife.going_by.able().size() > 5, "several animals could pass by")
	check(Animal._codes.size() == read, "asking who could pass by reads nobody's file")

	for id: String in Wildlife.all():  # So that the beach is as full as it can be.
		Wildlife.meet(main.sim, id, 0, main.clock.now())
	main.crabs.cancel()
	main.ashore.go_down()
	check(main.mode == main.Mode.MOVING, "the player is on the way down")
	var placed := 0
	var dressed: int = main.ashore._to_dress.size()
	check(dressed > 0, "the beach is still to be laid out")
	for i in 1200:
		read = Animal._codes.size()
		await process_frame
		var now := 0
		for c: Critters in main.wildlife.ashore.values():
			now += c.ones.size() + c._coming.size()
		check(now - placed <= 1, "no more than one animal finds a place in one frame, not %d" % (now - placed))
		check(Animal._codes.size() - read <= 2, "hardly any animal's file is read in one frame, not %d" % (Animal._codes.size() - read))
		check(dressed - main.ashore._to_dress.size() <= 1, "one part of the beach is laid out in one frame")
		placed = now
		dressed = main.ashore._to_dress.size()
		if main.mode == main.Mode.SHORE:
			break
	check(main.mode == main.Mode.SHORE, "the player is ashore")
	check(dressed == 0 and main.crabs.ashore != null and main.wildlife.ashore.values().all(func(c: Critters) -> bool: return c.all_here()), "everything is there before they step down")
	check(placed > 0, "and somebody is about")

	main.ashore.leave_now()
	main.set_mode(main.Mode.HOME)
	main.hud.open_credits(func() -> void: pass)
	var credits: Credits = main.hud._reading
	var had := 0
	for i in 600:
		await process_frame
		var letters := 0
		for l: Label in credits._text.get_children():
			letters += l.text.length()
		check(letters - had < Credits.A_FRAME * 3, "the credits are laid out bit by bit, not %d letters at once" % (letters - had))
		had = letters
		if credits._to_come.is_empty():
			break
	check(credits._to_come.is_empty(), "the credits are all there within ten seconds")
	var text := "\n".join(credits._text.get_children().map(func(l: Label) -> String: return l.text))
	for part: String in ["Permission is hereby granted, free of charge", "SIL OPEN FONT LICENSE", "Versilian Community Sample Library", "The licences in full"] + Array(Engine.get_license_info().keys()):
		check(part in text, "the credits still say \"%s\"" % part)

	main.save_file.erase()
	for f in failures:
		printerr("FAILED: " + f)
	print("Spread test %s" % ("passed" if failures.is_empty() else "failed"))
	quit(1 if failures.size() else 0)
