extends "res://tests/faults.gd"
## What Settings says is what happens, wherever it is opened, and what is chosen there is told apart from silence.


func answers() -> Array:
	return main.hud.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.is_visible_in_tree() and not b.is_queued_for_deletion()).map(func(b: Button) -> String: return b.text)


func lines() -> String:
	return "\n".join(main.hud.find_children("*", "Label", true, false).filter(func(l: Label) -> bool: return l.is_visible_in_tree() and not l.is_queued_for_deletion()).map(func(l: Label) -> String: return l.text))


func choose(says: String) -> void:
	for b: Button in main.hud.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and not b.is_queued_for_deletion() and b.text == says:
			b.pressed.emit()
			await wait(0.6)
			return
	check(false, "there is a button that says " + says)


## One to keep at the top, from the page of what is in mind.
func keep_one() -> void:
	main.hopes.open_page(true)
	await wait(0.6)
	main.hopes.keep(Hopes.offers(sim)[-1])  # Something large to build.
	await wait(1.5)


func case_kept_at_the_top_can_be_seen() -> void:
	var s := Homes.early()
	s.options = {"tucked": true}
	s.hope = ""
	await open_home(s)
	await keep_one()
	check(not main.hud.note.tucked and not main.option("tucked", false), "a line that was put away comes back for what was kept there")
	s = Homes.early()
	s.options = {"ideas": false}
	s.hope = ""
	await open_home(s)
	await keep_one()
	check(is_instance_valid(main.hopes.page) and main.words.hopes.chosen in lines(), "with no line at the top, the page stays open and shows that it is kept")
	check(main.words.mind.keep not in lines(), "and nothing says that it is at the top")
	main.crabs.close_book()


func case_light_where_none_comes_in() -> void:
	await open_home(Homes.full(main.content))
	main.open_settings()
	await wait(0.3)
	check("Other animals" not in lines() and "outside" not in lines(), "as it is")
	main.pastimes.now = main.pastimes.named("hut")
	main.set_light("night")
	check(main.words.lights.inside in main.light_says(), "in the hut it says that the light is outside")
	main.pastimes.now = null
	check(main.words.lights.inside not in main.light_says(), "and out here it doesn't")
	main.set_light("day")
	main.hud.close()


func case_music_waits_and_says_so() -> void:
	await open_home(Homes.full(main.content))
	main.open_volume()
	await wait(0.3)
	check("Music waits" not in lines(), "alone, nothing is said")
	main.sound.others = true
	main.open_volume()
	await wait(0.3)
	check("Music waits" in lines(), "with the news on, it says why Music is quiet")
	main._keep_option("text", 1.45)
	main.apply_wishes()
	main.open_volume()
	await wait(0.5)
	var screen := Rect2(Vector2.ZERO, root.get_visible_rect().size)
	for part: Control in main.hud._sheet.get_children():
		check(screen.encloses(part.get_global_rect()), "in the largest words it still fits: %s" % part.get_global_rect())
	main._keep_option("text", 1.0)
	main.apply_wishes()
	main.sound.others = false
	main.hud.close()


func case_how_you_look_goes_back_to_settings() -> void:
	await open_home(Homes.full(main.content))
	main.open_settings(true)
	await wait(0.3)
	await choose("How you look")
	check("Back" in answers() and "Close" in answers(), "opened from Settings it has both ways out")
	await choose("Back")
	check("How you look" in answers(), "and Back is Settings again")
	main.hud.close()
	main.dressing.open_looks()
	await wait(0.5)
	check("Back" not in answers(), "opened from the basket there is nothing to go back to")
	main.crabs.close_book()


func case_a_new_name_is_heard() -> void:
	await open_home(Homes.full(main.content))
	main.hud.hush()
	main.open_settings(true)
	await wait(0.3)
	await choose("Rename the crab")
	var chosen: String = answers().filter(func(b: String) -> bool: return b in main.words.crab_names)[0]
	await choose(chosen)
	check(sim.state.crab.name == chosen and chosen in main.hud.toast_text(), "the new name is said: " + main.hud.toast_text())


## Every choice, once each way: closed and opened again, all of them are as they were left.
func case_all_of_it_is_kept() -> void:
	await open_home(Homes.early())
	for n in 2:
		for what: String in ["sound", "touch", "labels", "ideas", "text", "still", "zoom", "hand", "quests_low", "tucked", "rate"]:
			main.choices._on_settings(what)
			await wait(0.1)
		for part: String in Sound.PARTS:
			main.choices._on_volume(part, 0.3 + 0.4 * n)
		for kind: String in Bells.KINDS:
			main.together.neighbours.bells._choose(kind, n == 0 or kind == "gift")
		main.hud.close()
		var left: Dictionary = JSON.parse_string(JSON.stringify(sim.state.options))
		var now := _as_it_is()
		check(left.size() > 13, "all of them are written down: %s" % left.size())
		await close_and_open()
		check(JSON.parse_string(JSON.stringify(sim.state.options)) == left, "the home has them all: %s and not %s" % [sim.state.options, left])
		check(_as_it_is() == now, "and so has the game: %s and not %s" % [_as_it_is(), now])


func _as_it_is() -> Array:
	return [main.sound.on, main.sound.music_on, main.sound.loudness.duplicate(), main.feel.on, main.hud.labels_on, main.ideas_on, main.text_size(), main.less_motion(),
		main.talks_by_zoom(), main.hud.left_hand, main.hud.note.low, main.hud.note.tucked, main.look.is_halved(), Bells.KINDS.map(main.together.neighbours.bells.is_on)]
