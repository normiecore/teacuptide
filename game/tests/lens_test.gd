extends "res://tests/close_test.gd"
## The camera's lenses, touching somebody in the frame, and the aperture and shutter by hand (play/glass.gd, play/spotting.gd).
##   scripts/test.py lens


func _init() -> void:
	if OS.get_environment("ONLY") == "":
		OS.set_environment("ONLY", ",".join(["light", "blur", "plain", "slider", "pinch", "swaps", "a_bird", "gone", "its_page", "auto", "lines", "slow_phone", "fits_large"]))


func camera() -> CameraPage:
	return main.postcards.camera


func lens_now() -> Dictionary:
	return main.postcards.lens_of(camera().window())


func bird() -> Dictionary:
	var all: Array = main.postcards.spotting.everybody().filter(func(w: Dictionary) -> bool: return w.get("id", "") == "wagtail")
	return all[0] if not all.is_empty() else {}


func ashore_with_a_bird() -> void:
	main.postcards.close()
	Postcards._spared = false
	main.look.rate = func() -> int: return 60
	if main.mode != main.Mode.SHORE or bird().is_empty():
		await calm_home()
		await go_out("washing_cove", "", "wagtail")
	all_lenses()
	main.postcards.open()
	await wait(0.6)
	check(not bird().is_empty(), "there is a wagtail on the beach")


func all_lenses() -> void:
	Lenses.of(sim).have = Glass.LENSES.keys().slice(1)


## Every light has a pair that is right, and a stop is a stop whichever of the two gives it.
func case_light() -> void:
	for lens: String in Glass.LENSES:
		for light: String in Glass.NEEDS:
			for somebody: bool in [false, true]:
				var g := Glass.new()
				g.put(lens)
				g.on_somebody = somebody
				var auto: Dictionary = g.pair(light)
				check(auto.off == 0.0 and auto.aperture >= Glass.LENSES[lens].wide, "%s, %s: f/%s and 1/%s are right" % [lens, light, auto.aperture, auto.time])
				g.set_auto(false, light)
				check(not g.is_auto() and g.pair(light) == auto, "switched off, both stay as they stand")
	var glass := Glass.new()
	glass.aperture = 4.0
	check(glass.pair("day").time == 1000.0 and glass.pair("day").off == 0.0, "the shutter goes after the aperture: %s" % glass.pair("day"))
	glass.time = 500.0
	check(absf(glass.pair("day").off - 1.0) < 0.1, "a slower shutter is a stop lighter: %s" % glass.pair("day"))
	glass.aperture = 5.6
	check(glass.pair("day").off == 0.0, "and a smaller opening makes up for it")
	glass.aperture = 0.0
	glass.time = 125.0
	check(glass.pair("day").aperture == 11.0, "the aperture goes after the shutter: %s" % glass.pair("day"))
	glass.set_auto(true, "day")
	check(glass.is_auto() and glass.aperture == 0.0 and glass.time == 0.0, "one touch and both look after themselves")
	glass.aperture = 1.2
	glass.put("long")
	check(glass.aperture == 5.6, "a lens that doesn't open so wide has its own widest")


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
	check(camera()._lens.disabled, "with one lens there is nothing to choose")
	await press("Close")
	await wait(1.5)
	check(absf(main.view.fov - fov) < 0.1 and main.view.attributes == null and not main.view.onto.is_valid() and main.view.environment.tonemap_exposure == 1.0, "put away, all of it is off (%.2f, %.2f)" % [main.view.fov, fov])


func on_slider(to: float) -> Vector2:
	return camera()._slider.get_global_transform() * camera()._slider.place_of(to)


## A touch on a stop goes there, for the length, the aperture and the shutter.
func case_slider() -> void:
	await ashore_with_a_bird()
	main.postcards._look_at_player()
	for mm: float in [24.0, 105.0, 50.0]:
		await tap_at(on_slider(mm))
		await wait(1.5)
		check(main.postcards.glass.slid == mm and absf(Glass.length_of(lens_now().high) - mm) < 0.02 * mm, "%d mm sees what it sees: %.1f" % [mm, Glass.length_of(lens_now().high)])
	check(camera()._row.length.text == "50 mm", "and says so")
	check(main.postcards.glass.is_auto() and not lens_now().has("glass"), "a view is sharp all through")
	await tap_at(camera()._row.aperture.get_global_rect().get_center())
	await wait(0.1)
	await tap_at(on_slider(4.0))
	await wait(0.2)
	check(main.postcards.glass.aperture == 4.0 and main.postcards.glass.slid == 50.0 and lens_now().glass.blur > 0.0, "the same slider sets the aperture")
	check(lens_now().glass.light == 0.0 and camera().pair.time == 1000.0, "and the shutter follows")
	await tap_at(camera()._row.time.get_global_rect().get_center())
	await wait(0.1)
	var was: float = main.view.environment.tonemap_exposure
	await tap_at(on_slider(8000.0))
	await wait(0.2)
	check(main.view.environment.tonemap_exposure < was * 0.6, "both set, it can be darker on the screen already")
	main.postcards.close()


## Two fingers slide the lens, and past its end the camera comes nearer.
func case_pinch() -> void:
	await ashore_with_a_bird()
	main.postcards._look_at_player()
	var near: float = main.view.zoom
	main.postcards.slide_to("length", 50.0)
	await wait(0.2)
	main._zoom(0.5)
	check(absf(main.postcards.glass.slid - 100.0) < 0.1 and is_equal_approx(main.view.zoom, near), "the lens first")
	main._zoom(0.5)
	check(main.postcards.glass.slid == 105.0 and main.view.zoom < near * 0.6, "and then it comes nearer: %.2f" % main.view.zoom)
	main._zoom(10.0)
	check(main.postcards.glass.slid == 24.0, "and back to its other end")
	main.postcards.close()
	await wait(0.2)
	check(main.view.zoom <= main.view.limits()[1], "put away, the view is where it may be")


## The lenses are behind the name of the one that is on.
func case_swaps() -> void:
	await ashore_with_a_bird()
	check(not camera()._others.visible, "they are out of the way")
	for which: String in ["long", "macro", "wide", "night", "kit"]:
		await tap_at(camera()._lens.get_global_rect().get_center())
		await wait(0.2)
		check(camera()._others.visible and camera().window().encloses(camera()._others.get_global_rect()), "they lie over the picture")
		var b: Button = camera()._others.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.get_meta("lens") == which)[0]
		await tap_at(b.get_global_rect().get_center())
		await wait(1.5)
		check(main.postcards.glass.lens == which and not camera()._others.visible and camera()._lens.text == Glass.LENSES[which].name, "%s is on" % which)
		if which in ["long", "macro"]:
			check(main.postcards.subject.has("node"), "and has somebody in it")
	main.postcards.close()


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
	main.postcards.put_lens("kit")
	await wait(1.5)
	check(main.view.middle().distance_to(main.person.global_position) < 3.0, "and the first lens is back with the player")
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


## Auto is a switch.
func case_auto() -> void:
	await ashore_with_a_bird()
	check(main.postcards.glass.is_auto(), "it is on to begin with")
	await press("Auto")
	check(not main.postcards.glass.is_auto() and camera().pair.off == 0.0, "off, the two stay as they stand")
	main.postcards.slide_to("time", 8.0)
	await wait(0.2)
	check(main.view.environment.tonemap_exposure > 1.5, "a slow shutter is lighter")
	var many: int = main.pictures.all().size()
	await press("Take the picture")
	await wait(1.0)
	check(main.pictures.all().size() == many + 1, "a picture is kept")
	await press("Auto")
	await wait(0.2)
	check(main.postcards.glass.is_auto() and main.view.environment.tonemap_exposure == 1.0, "on again, the light is right")
	main.postcards.slide_to("time", 8.0)
	main.postcards.close()
	main.postcards.open()
	await wait(0.3)
	check(main.postcards.glass.is_auto(), "and the next time the camera looks after itself")
	main.postcards.close()


## What is written of the lens is read again, also by a friend's phone, and nonsense does nothing.
func case_lines() -> void:
	await ashore_with_a_bird()
	main.postcards.put_lens("long")
	main.postcards.look_at_them(bird())
	main.postcards.slide_to("aperture", 5.6)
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
	main.postcards.set_auto(false)
	main.postcards.look_at_them(bird())
	await wait(0.5)
	for b: Button in camera().find_children("*", "Button", true, false):
		if b.is_visible_in_tree():
			check(Rect2(0, 0, 390, 844).encloses(b.get_global_rect()) and b.size.y >= 44.0, "%s fits: %s" % [b.text, b.get_global_rect()])
	check(camera().window().encloses(camera()._card.get_global_rect()), "so does the note: %s in %s" % [camera()._card.get_global_rect(), camera().window()])
	sim.state.options.text = 1.0
	main.apply_wishes()
	main.postcards.close()
