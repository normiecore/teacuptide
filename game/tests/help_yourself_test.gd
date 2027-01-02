extends "res://tests/faults.gd"
## What asks to be used in somebody's home can be used: the coat in the burrow goes on and stays there, a cup is drunk and the
## stove warms the hands.
##   scripts/test.py help_yourself              # with a folder behind it: pictures


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	pictures = args[0] if args.size() else ""


func shot(called: String) -> void:
	if pictures != "":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s.png" % [pictures, called])


func burrows() -> Shore:
	for part: Shore in main.shore.parts():
		if part.place == Burrows.PLACE:
			return part
	return null


func in_the_hall(edit := Callable()) -> void:
	await home_at("grass_shoulder", edit)
	await down()
	main.walker.enter(Vector2i(8, -6), main.shore.at, main.shore.can_walk)
	await wait(0.5)
	main.view.recentre()
	await wait(3.0)
	main.hud.close()
	main.hud.hush()
	check(sim.here() == "burrows", "they are in the burrow")


func coat_at() -> Vector2:
	return on_screen(burrows().to_global(Vector3(1.56, 1.65 + 1.25, -15.46)))


func touch_and_wait(at: Vector2) -> void:
	main.hud.hush()
	await tap_at(at)
	await wait(0.3)
	await until(func() -> bool: return not main.walker.is_walking(), "getting there")
	await wait(0.4)


func case_the_coat_goes_on_and_back() -> void:
	await in_the_hall()
	var own: String = str(main.dressing.seen_on())
	check(burrows().extras.coat.visible, "the coat is on its peg")
	await shot("before")
	await touch_and_wait(coat_at())
	check(main.help_yourself.lent == "coat" and main.dressing.worn_now().has("lent"), "a touch puts it on: \"%s\"" % main.hud.toast_text())
	check(not burrows().extras.coat.visible, "and the peg is empty")
	check(main.hud.toast_text() in main.words.help_yourself.coat.told, "with a word about it: \"%s\"" % main.hud.toast_text())
	check(str(main.dressing.seen_on()) == own, "their own clothes are still theirs")
	await wait(1.0)
	await shot("on")
	await touch_and_wait(coat_at())
	check(main.help_yourself.lent == "" and burrows().extras.coat.visible, "another touch hangs it up")


func case_it_stays_in_the_burrow() -> void:
	await in_the_hall()
	await touch_and_wait(coat_at())
	check(main.help_yourself.lent == "coat", "it is on")
	main.save()
	check(not str(sim.state.wardrobe).contains("coat\", \"lent"), "nothing of it is saved")
	main.hud.hush()
	main.walker.enter(Vector2i(3, 3), main.shore.at, main.shore.can_walk)
	await until(func() -> bool: return sim.here() != "burrows", "going out")
	await wait(0.3)
	check(main.help_yourself.lent == "" and not main.dressing.worn_now().has("lent"), "outside they have their own clothes on")
	check(burrows().extras.coat.visible, "and it is back on its peg")


func case_she_says_something() -> void:
	await in_the_hall(func(s: Dictionary) -> void:
		s.neighbours.doris = Named.NEW.duplicate(true)
		s.neighbours.doris.told.merge({"met": 1.0, "wants": 2.0}))
	var her: Node3D = main.neighbours.node_of("doris")
	check(her != null, "Doris is in")
	if her == null:
		return
	her.global_position = main.person.global_position + Vector3(1.0, 0, 1.0)
	await touch_and_wait(coat_at())
	check(main.help_yourself.lent == "coat" and main.hud._who.text == "Doris" and main.hud.toast_text() in main.words.help_yourself.coat.doris, "she says something: \"%s\" %s" % [main.hud.toast_text(), main.hud._who.text])
	await shot("doris")


func case_a_cup_and_the_stove() -> void:
	await in_the_hall()
	await touch_and_wait(on_screen(burrows().to_global(Vector3(-1.5, 1.65 + 0.5, -13.5))))
	check(main.person.cup, "a cup in the hand: \"%s\"" % main.hud.toast_text())
	await wait(3.0)
	await shot("cup")
	await wait(4.5)
	check(not main.person.cup, "and put down again")
	await touch_and_wait(on_screen(burrows().to_global(Vector3(-0.5, 1.65 + 0.5, -15.1))))
	check(main.hud.toast_text() in main.words.help_yourself.stove.told and main.person._habit == "hands", "the stove warms them: \"%s\" %s" % [main.hud.toast_text(), main.person._habit])
	await wait(1.0)
	await shot("stove")
