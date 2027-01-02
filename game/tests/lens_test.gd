extends "res://tests/close_test.gd"
## The camera's lenses, touching somebody in the frame, and the aperture and shutter by hand (play/glass.gd, play/spotting.gd).
##   scripts/test.py lens


func _init() -> void:
	if OS.get_environment("ONLY") == "":
		OS.set_environment("ONLY", ",".join(["light", "blur", "angles", "eyes", "walks", "before", "walks_up", "plain", "slider", "pinch", "swaps", "a_bird", "gone", "its_page", "as_left", "auto", "lines", "slow_phone", "fits_large"]))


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
	var open := Glass.blur_of(105.0, 4.0, 5.0)
	check(absf(open - 105.0 * 105.0 / (4.0 * 5000.0 * Glass.FILM)) < 0.0001, "as in a real lens: %s" % open)
	check(open > Glass.blur_of(105.0, 16.0, 5.0) * 3.9, "a wide aperture blurs more than a small one")
	check(open > Glass.blur_of(24.0, 4.0, 5.0) * 15.0, "a long lens much more than a wide one")
	check(Glass.blur_of(105.0, 4.0, 10.0) < open, "and somebody near more than somebody far")
	check(Glass.blur_of(300.0, 2.8, 0.0) <= Glass.SOFTEST, "never so much that nothing is left")


## From corner to corner each length sees what it does on a full-frame camera.
func case_angles() -> void:
	var wide := Postcard.WINDOW.size.x / Postcard.WINDOW.size.y
	for real: Array in [[16.0, 107.0], [24.0, 84.1], [35.0, 63.4], [50.0, 46.8], [85.0, 28.6], [105.0, 23.3], [400.0, 6.2]]:
		var across := rad_to_deg(2.0 * atan(Glass.high_of(real[0]) * sqrt(1.0 + wide * wide) * 0.5))
		check(absf(across - real[1]) < 0.3, "%d mm sees %.1f degrees: %.1f" % [real[0], real[1], across])


func eyes() -> OwnEyes:
	return main.postcards.eyes


## The picture is taken from the player's eyes, they aren't in it, and a finger turns it as far as the picture moves.
func case_eyes() -> void:
	await calm_home()
	var turn: float = main.view.turn
	var zoom: float = main.view.zoom
	main.postcards.open()
	await wait(1.0)
	check(main.view.global_position.distance_to(main.person.global_position + Vector3(0, 1.25, 0)) < 0.25, "it is at their eyes: %s over %s" % [main.view.global_position, main.person.global_position])
	check(not main.person.visible and not DrawnAgain.read(DrawnAgain.line(main, lens_now())).has("me"), "and they aren't in the picture")
	var turned := []
	for mm: float in [24.0, 105.0]:
		main.postcards.slide_to("length", mm)
		await wait(1.5)
		var was := eyes().way()
		main.postcards.turned(Vector2(40, 0))
		await wait(0.6)
		turned.append(was.angle_to(eyes().way()))
	check(absf(turned[0] / turned[1] - 105.0 / 24.0) < 0.3, "the longer the lens, the less a finger turns it: %s" % [turned])
	for i in 60:
		main.postcards.turned(Vector2(0, 300))
	await wait(0.5)
	check(eyes().way().y < 0.98, "it doesn't tip over: %s" % eyes().way())
	await press("Close")
	await wait(1.5)
	check(main.person.visible and is_equal_approx(main.view.near, 0.5) and is_equal_approx(main.view.turn, turn) and is_equal_approx(main.view.zoom, zoom), "put away, all is as it was")


## A touch on the ground walks there, and the eyes go along.
func case_walks() -> void:
	await ashore_with_a_bird()
	main.postcards._look_ahead()
	main.postcards.slide_to("length", 35.0)
	eyes()._pitch = -0.5
	await wait(1.0)
	var from: Vector3 = main.view.global_position
	for i in 8:
		var at: Vector2 = camera().window().get_center()
		if main.postcards.spotting.at(at).is_empty():
			main.postcards.tap(at)
			if main.walker.is_walking():
				break
		main.postcards.turned(Vector2(300, 0))
		await wait(0.7)
	check(main.walker.is_walking(), "they set off")
	await until(func() -> bool: return not main.walker.is_walking(), "they get there", 20.0)
	await wait(1.0)
	check(main.view.global_position.distance_to(from) > 0.7 and main.view.global_position.distance_to(eyes().eye()) < 0.05, "and see from there")
	main.postcards.close()


## The camera stands in front of them for a picture with them in it.
func case_before() -> void:
	await calm_home()
	main.postcards.open()
	await wait(0.6)
	await press("Get in the picture")
	await wait(1.5)
	var on := Portrait._across(lens_now(), main.person.face())
	check(main.person.visible and Rect2(0.1, 0.05, 0.8, 0.8).has_point(on), "they are in the picture: %s" % on)
	check(DrawnAgain.read(DrawnAgain.line(main, lens_now())).has("me"), "and in its line")
	await until(func() -> bool: return main.person.action == "wave", "and wave", 3.0)
	var off: float = eyes().far
	main.postcards.slide_to("length", 24.0)
	main._zoom(1.5)
	check(eyes().far > off, "two fingers bring it further off")
	await press("Step out of shot")
	await wait(1.0)
	check(not main.person.visible and main.view.global_position.distance_to(eyes().eye()) < 0.05, "and it is in their hands again")
	main.postcards.open()
	main.postcards.close()
	await wait(0.5)
	check(main.person.visible, "put away, they can be seen")


## Photograph on somebody far off: the player walks nearer until they are large enough.
func case_walks_up() -> void:
	await ashore_with_a_bird()
	main.postcards.close()
	Lenses.of(sim).have = []
	await wait(0.5)
	check(main.postcards.open_at(bird().node), "the camera is up")
	await wait(0.5)
	await until(func() -> bool: return not main.walker.is_walking(), "they are there", 25.0)
	await wait(1.5)
	var who := bird()
	var part: float = float(who.high) / Spotting.middle(who).distance_to(main.view.global_position) / lens_now().high
	check(part > 0.15 and part < 0.5, "it is %.2f of the picture" % part)
	check(Portrait._across(lens_now(), Spotting.middle(who)).distance_to(Vector2(0.5, 0.5)) < 0.3, "and in it: %s" % Portrait._across(lens_now(), Spotting.middle(who)))
	main.postcards.close()


## Whoever touches none of it has the camera they always had.
func case_plain() -> void:
	await calm_home()
	main.look.rate = func() -> int: return 60  # A busy computer would do without the blur.
	var fov: float = main.view.fov
	main.postcards.open()
	await wait(1.0)
	check(main.view.attributes == null and not lens_now().has("glass"), "nothing is blurred")
	check("glass" not in DrawnAgain.read(DrawnAgain.line(main, lens_now())), "and its line says nothing of a lens")
	check(camera()._lens.disabled, "with one lens there is nothing to choose")
	await press("Close")
	await wait(1.5)
	check(absf(main.view.fov - fov) < 0.1 and main.view.attributes == null and not eyes().on and main.view.environment.tonemap_exposure == 1.0, "put away, all of it is off (%.2f, %.2f)" % [main.view.fov, fov])


func on_slider(to: float) -> Vector2:
	return camera()._slider.get_global_transform() * camera()._slider.place_of(to)


## A touch on a stop goes there, for the length, the aperture and the shutter.
func case_slider() -> void:
	await ashore_with_a_bird()
	main.postcards._look_ahead()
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
	check(main.postcards.glass.aperture == 4.0 and main.postcards.glass.slid == 50.0, "the same slider sets the aperture")
	check(lens_now().get("glass", {"light": 0.0}).light == 0.0 and camera().pair.time == 1000.0, "and the shutter follows")
	await tap_at(camera()._row.time.get_global_rect().get_center())
	await wait(0.1)
	var was: float = main.view.environment.tonemap_exposure
	await tap_at(on_slider(8000.0))
	await wait(0.2)
	check(main.view.environment.tonemap_exposure < was * 0.6, "both set, it can be darker on the screen already")
	main.postcards.close()


## Two fingers slide the lens, and nothing else: the camera stays in the player's hands.
func case_pinch() -> void:
	await ashore_with_a_bird()
	main.postcards._look_ahead()
	main.postcards.slide_to("length", 50.0)
	await wait(0.2)
	main._zoom(0.5)
	check(absf(main.postcards.glass.slid - 100.0) < 0.1, "twice as far apart, twice as long")
	main._zoom(0.5)
	check(main.postcards.glass.slid == 105.0, "to its end")
	main._zoom(10.0)
	check(main.postcards.glass.slid == 24.0, "and back to its other end")
	check(main.view.global_position.distance_to(eyes().eye()) < 0.05, "from where they stand")
	main.postcards.close()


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
	if not camera().window().has_point(at) or main.view.is_position_behind(Spotting.middle(bird())):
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
	var was := eyes().way()
	for c: Critters in main.wildlife.ashore.values():
		for one: Critters.One in c.ones.duplicate():
			c.ones.erase(one)
			one.node.queue_free()
	await wait(1.0)
	check(eyes().way().angle_to(was) < 0.1, "the view stays there")
	main.postcards.put_lens("kit")
	await wait(1.5)
	check(not eyes().toward.is_valid(), "and the first lens looks where it is turned")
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


## The camera comes up as it was left, with each lens as long as it was. What one shot needed isn't remembered.
func case_as_left() -> void:
	await ashore_with_a_bird()
	main.postcards.put_lens("kit")
	main.postcards.slide_to("length", 50.0)
	main.postcards.put_lens("long")
	main.postcards.slide_to("length", 210.0)
	main.postcards.close()
	await wait(0.5)
	var state: Dictionary = JSON.parse_string(JSON.stringify(sim.state.lenses))
	sim.state.lenses = state
	main.postcards.open()
	await wait(0.5)
	check(main.postcards.glass.lens == "long" and main.postcards.glass.slid == 210.0, "the lens that was on, as long as it was: %s %s" % [main.postcards.glass.lens, main.postcards.glass.slid])
	main.postcards.put_lens("kit")
	check(main.postcards.glass.slid == 50.0, "and the other as it was")
	main.postcards.stand_before(true)
	main.postcards.slide_to("length", 24.0)
	main.postcards.stand_before(false)
	check(main.postcards.glass.slid == 50.0, "a picture with the player in it changes nothing")
	main.postcards.close()
	await wait(0.5)
	main.postcards.open_at(bird().node)
	await wait(1.5)
	main.postcards.close()
	check(Lenses.last_on(sim) == "kit" and sim.state.lenses.at.kit == 50.0, "nor does what one shot needed")
	sim.state.lenses.have = []
	sim.state.lenses.on = "long"
	main.postcards.open()
	check(main.postcards.glass.lens == "kit", "a lens that isn't there is not put on")
	all_lenses()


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
