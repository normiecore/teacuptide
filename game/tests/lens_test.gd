extends "res://tests/close_test.gd"
## The camera's lenses, touching somebody in the frame, and the aperture and shutter by hand (play/glass.gd, play/spotting.gd).
##   scripts/test.py lens


func _init() -> void:
	if OS.get_environment("ONLY") == "":
		OS.set_environment("ONLY", ",".join(["light", "blur", "plain", "a_bird", "gone", "its_page", "by_hand", "lines", "slow_phone", "fits_large"]))


func camera() -> CameraPage:
	return main.postcards.camera


func lens_now() -> Dictionary:
	return main.postcards.lens_of(camera().window())


func bird() -> Dictionary:
	var all: Array = main.postcards.spotting.everybody().filter(func(w: Dictionary) -> bool: return w.get("id", "") == "wagtail")
	return all[0] if not all.is_empty() else {}


func ashore_with_a_bird() -> void:
	main.postcards.close()
	Glass.by_hand = false
	Glass.chosen = false
	Postcards._spared = false
	main.look.rate = func() -> int: return 60
	if main.mode != main.Mode.SHORE or bird().is_empty():
		await calm_home()
		await go_out("washing_cove", "", "wagtail")
	main.postcards.open()
	await wait(0.6)
	check(not bird().is_empty(), "there is a wagtail on the beach")


## Every light has a pair that is right, and a stop is a stop whichever of the two gives it.
func case_light() -> void:
	Glass.by_hand = true
	for light: String in Glass.NEEDS:
		Glass.settle(light)
		check(Glass.off_by(light) == 0.0, "%s: f/%s and 1/%s are right" % [light, Glass.STOPS[Glass.stop], Glass.TIMES[Glass.time]])
	Glass.settle("day")
	Glass.stop += 1
	check(Glass.off_by("day") == -1.0, "a smaller opening is a stop darker")
	Glass.time += 1
	check(Glass.off_by("day") == 0.0, "and a slower shutter makes up for it")
	Glass.by_hand = false
	check(Glass.off_by("night") == 0.0, "left to itself it is always right")


func case_blur() -> void:
	var open := Glass.blur_of(300.0, 2.8, 10.0)
	check(open > Glass.blur_of(300.0, 16.0, 10.0) * 4.0, "a wide aperture blurs more than a small one")
	check(open > Glass.blur_of(28.0, 2.8, 10.0) * 2.0, "a long lens more than a wide one")
	check(Glass.blur_of(300.0, 2.8, 20.0) < open, "and somebody near more than somebody far")
	check(Glass.blur_of(300.0, 2.8, 0.0) <= Glass.SOFTEST, "never so much that nothing is left")


## Whoever touches none of it has the camera they always had.
func case_plain() -> void:
	await calm_home()
	main.look.rate = func() -> int: return 60  # A busy computer would do without the blur.
	var fov: float = main.view.fov
	main.postcards.open()
	await wait(1.0)
	check(is_equal_approx(main.view.fov, fov) and main.view.attributes == null and not lens_now().has("glass"), "the view is as it was, with nothing blurred")
	check("glass" not in DrawnAgain.read(DrawnAgain.line(main, lens_now())), "and its line says nothing of a lens")
	await press("Wide")
	await wait(1.5)
	check(absf(Glass.length_of(lens_now().high) - Glass.WIDE) < 0.5, "a wide one sees what 35 mm sees: %.1f" % Glass.length_of(lens_now().high))
	await press("Long")
	await wait(1.5)
	check(absf(Glass.length_of(lens_now().high) - Glass.LONG) < 6.0, "a long one what 300 mm sees: %.1f" % Glass.length_of(lens_now().high))
	check(main.view.attributes != null, "and what lies behind is soft")
	await press("Close")
	await wait(1.5)
	check(absf(main.view.fov - fov) < 0.1 and main.view.attributes == null and not main.view.onto.is_valid() and main.view.environment.tonemap_exposure == 1.0, "put away, all of it is off (%.2f, %.2f)" % [main.view.fov, fov])


## A touch on somebody says who it is, and the long lens stays on them.
func case_a_bird() -> void:
	await ashore_with_a_bird()
	var at: Vector2 = main.view.unproject_position(Spotting.middle(bird()))
	if not camera().window().has_point(at):
		main.postcards.put_lens("long")
		main.postcards.look_at_them(bird())
		await wait(2.0)
		camera().close_note()
		at = main.view.unproject_position(Spotting.middle(bird()))
	var tile: Vector2i = main.walker.tile
	sim.state.wildlife.met_utc.erase("wagtail")
	await tap_at(at)
	await wait(0.3)
	check(camera().note.get("id", "") == "wagtail" and "agtail" in camera().note.name and camera().note.fact != "", "its name and a fact: %s" % [camera().note])
	check(Wildlife.has_met(sim, "wagtail"), "it is in the book")
	check(main.walker.tile == tile and not main.walker.is_walking(), "nobody walks anywhere")
	main.postcards.put_lens("long")
	await wait(2.0)
	var on := Portrait._across(lens_now(), Spotting.middle(main.postcards.subject))
	check(absf(on.x - 0.5) < 0.1 and on.y > 0.55 and on.y < 0.75, "with the long lens it is in the middle, over its note: %s" % on)
	camera().close_note()
	await wait(1.5)
	on = Portrait._across(lens_now(), Spotting.middle(main.postcards.subject))
	check(on.distance_to(Vector2(0.5, 0.5)) < 0.12, "and without one in the very middle: %s" % on)
	check(absf(main.postcards.glass.sharp_at - main.view.global_position.distance_to(Spotting.middle(main.postcards.subject))) < 0.6, "and sharp")
	await wait(CameraPage.READ + 1.0)
	check(camera().note.is_empty(), "the note goes by itself")


## It is taken away, as when it flies off for good: the view stays where it was.
func case_gone() -> void:
	await ashore_with_a_bird()
	main.postcards.put_lens("long")
	main.postcards.look_at_them(bird())
	await wait(1.5)
	var was: Vector3 = main.view.middle()
	for c: Critters in main.wildlife.ashore.values():
		for one: Critters.One in c.ones.duplicate():
			c.ones.erase(one)
			one.node.queue_free()
	await wait(1.0)
	check(main.view.middle().distance_to(was) < 1.5, "the view stays there")
	main.postcards.put_lens("normal")
	await wait(1.5)
	check(main.view.middle().distance_to(main.person.global_position) < 3.0, "and the normal lens is back with the player")
	main.wildlife.begin()


func case_its_page() -> void:
	await ashore_with_a_bird()
	main.postcards.put_lens("long")
	main.postcards.look_at_them(bird())
	await wait(0.5)
	await press("Read more")
	await wait(0.5)
	check(main.crabs.book is SpottedPage and not main.postcards.is_open(), "its page is open")
	await press("Back")
	await wait(0.5)
	check(main.postcards.framing and main.postcards.glass.lens == "long" and main.postcards.subject.get("id", "") == "wagtail", "Back leads to the camera, still on it")
	await press("Close")
	check(not main.postcards.is_open() and not main.hud.is_open(), "and Close to the world")


func case_by_hand() -> void:
	await ashore_with_a_bird()
	check(not camera()._steps.stop[0].visible, "nobody sees it who doesn't ask for it")
	await press("By hand")
	check(camera()._steps.stop[0].visible and camera()._steps.time[1].visible, "aperture and shutter are there")
	check(not lens_now().has("glass") or lens_now().glass.light == 0.0, "and right for the light to begin with")
	var was: float = main.view.environment.tonemap_exposure
	await tap_at(camera()._steps.stop[1].get_global_rect().get_center())
	await wait(0.2)
	check(main.view.environment.tonemap_exposure < was * 0.6, "a smaller aperture is darker on the screen already")
	await tap_at(camera()._steps.time[1].get_global_rect().get_center())
	await wait(0.2)
	check(is_equal_approx(main.view.environment.tonemap_exposure, was), "and a slower shutter lighter")
	var many: int = main.pictures.all().size()
	Glass.time = Glass.TIMES.size() - 1
	await press("Take the picture")
	await wait(1.0)
	check(main.pictures.all().size() == many + 1, "a picture is kept")
	main.postcards.close()
	main.postcards.open()
	await wait(0.3)
	check(Glass.by_hand and Glass.time == Glass.TIMES.size() - 1, "they stay as they were set")
	main.postcards.close()
	Glass.by_hand = false


## What is written of the lens is read again, also by a friend's phone, and nonsense does nothing.
func case_lines() -> void:
	await ashore_with_a_bird()
	main.postcards.put_lens("long")
	main.postcards.look_at_them(bird())
	Glass.by_hand = true
	Glass.stop = 0
	await wait(1.5)
	var lens := lens_now()
	var line := DrawnAgain.line(main, lens)
	var back := DrawnAgain.lens_of(DrawnAgain.read(line), main.ashore.part())
	check(back.has("glass") and absf(back.glass.blur - lens.glass.blur) < 0.001 and absf(back.glass.at - lens.glass.at) < 0.02 and back.glass.light == lens.glass.light, "it is drawn again as it was: %s, %s" % [lens.glass, back.get("glass")])
	check(absf(back.high - lens.high) < 0.001, "from as near")
	var given := GivenCards.clean_line(line, sim.content, main.clock.now())
	check(DrawnAgain.lens_of(DrawnAgain.read(given), main.ashore.part()).get("glass") == back.glass, "and at a friend's too")
	for odd_one: Variant in [null, 3, "x", [], [1, 2], ["a", 1, 1], [1, 2, 3, 4], {}]:
		var it: Dictionary = JSON.parse_string(line)
		it.glass = odd_one
		check(not DrawnAgain.lens_of(DrawnAgain.read(JSON.stringify(it)), main.ashore.part()).has("glass"), "%s is no lens" % [odd_one])
	check(Glass.read([1e9, 50, -90]) == {"at": 400.0, "blur": Glass.SOFTEST, "light": -Glass.MOST, "for": 0.0}, "too much of it is brought back")
	Glass.by_hand = false


## Blur is left off the screen of a phone that can't keep up, and is in the picture.
func case_slow_phone() -> void:
	await ashore_with_a_bird()
	main.postcards.put_lens("long")
	main.postcards.look_at_them(bird())
	await wait(1.5)
	check(main.view.attributes != null, "a quick phone shows it")
	main.look.rate = func() -> int: return 31
	await wait(3.0)
	check(main.view.attributes == null and lens_now().glass.blur > 0.0, "a slow one doesn't, and the picture has it")
	main.look.rate = Engine.get_frames_per_second
	Postcards._spared = false


## With the largest words everything is on the screen, and the note doesn't reach out of the frame.
func case_fits_large() -> void:
	await ashore_with_a_bird()
	sim.state.get_or_add("options", {}).text = Paper.SIZES[-1]
	main.apply_wishes()
	main.postcards.close()
	main.postcards.open()
	await wait(0.5)
	Glass.by_hand = true
	main.postcards.look_at_them(bird())
	await wait(0.5)
	for b: Button in camera().find_children("*", "Button", true, false):
		if b.is_visible_in_tree():
			check(Rect2(0, 0, 390, 844).encloses(b.get_global_rect()) and b.size.y >= 44.0, "%s fits: %s" % [b.text, b.get_global_rect()])
	check(camera().window().encloses(camera()._card.get_global_rect()), "so does the note: %s in %s" % [camera()._card.get_global_rect(), camera().window()])
	sim.state.options.text = 1.0
	main.apply_wishes()
	Glass.by_hand = false
	main.postcards.close()
