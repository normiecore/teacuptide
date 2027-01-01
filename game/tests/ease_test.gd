extends "res://tests/play_test.gd"
## Larger text, less movement, no sound, a phone that gets hot, and the page a tester sends, on a home saved before
## any of them, using only taps and a pretend phone.
##   godot --headless --path game -s res://tests/ease_test.gd


const Page := preload("res://tests/pretend_page.gd")


class Pretend extends Node:
	signal happened(event: Dictionary)
	var says := {"e": "phone", "heat": 0, "saving": false, "battery": 0.8, "charging": false, "model": "iPhone16,1", "system": "20.1", "used": 812.0, "room": 1240.0,
		"other_sound": false, "less_motion": false, "text": 1.0}
	var shared := []
	var touched := []

	func ask(what: String, with := {}) -> bool:
		if what == "phone":
			tell.call_deferred()
		elif what == "share":
			shared.append(with)
		elif what == "touch":
			touched.append(with.hard)
		return true

	func tell() -> void:
		happened.emit(says.duplicate())


var phone: Pretend
var path := "user://ease_test_%d.json" % OS.get_process_id()


func _initialize() -> void:
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 7)
	await process_frame
	root.size = Vector2i(390, 844)
	Engine.time_scale = 6.0
	ProjectSettings.set_setting("shellbound/test_version", true)
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(FileAccess.get_file_as_string("res://tests/home_20261222.json"))
	file.close()
	await open()
	if failures.is_empty():
		await words()
		await movement()
		await one_thumb()
		await quiet()
		await in_the_hand()
		await hot()
		await shared_out()
		await steady_light()
		await numbers()
		went_by_itself()
		stood_still()
		await again()
	for f in failures:
		printerr("FAILED: " + f)
	print("Ease test passed" if failures.is_empty() else "Ease test failed")
	quit(0 if failures.is_empty() else 1)


func open(wishes := {}) -> void:
	main = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new(path)
	phone = Pretend.new()
	phone.says.merge(wishes, true)
	main.backup.apple = phone
	main.gauge.ticks = func() -> int: return Engine.get_process_frames() * 1000000 / 60
	root.add_child(main)
	sim = main.sim
	await until(func() -> bool: return main.mode == main.Mode.HOME, "the home opens")
	await wait(3.0)


## Every button and line of the open page is on the screen, and no word is cut at its sides.
func fits(what: String) -> void:
	await wait(0.4)
	var screen := Rect2(-1, -1, 392, 846)
	for c: Control in main.hud.find_children("*", "Control", true, false):
		if (c is Button or c is Label) and c.is_visible_in_tree() and c.text != "" and not c.is_queued_for_deletion() and not in_scroll(c):
			check(screen.encloses(c.get_global_rect()), "%s: \"%s\" fits the screen at size %s (%s)" % [what, c.text.left(30), Paper.text, c.get_global_rect()])


func reads(what: String) -> bool:
	return main.hud.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return what in l.text and l.is_visible_in_tree())


func in_scroll(c: Node) -> bool:
	while c:
		if c is ScrollContainer:
			return true
		c = c.get_parent()
	return false


func settings(first: String) -> void:
	main.open_settings()
	await fits("settings")
	await press(first)


## Behind Settings the world is drawn in every other frame. See main._is_background.
func drawn_soon() -> bool:
	for i in 4:
		if main.look.stage.render_target_update_mode in [SubViewport.UPDATE_ONCE, SubViewport.UPDATE_ALWAYS]:
			return true
		await process_frame
	return false


func words() -> void:
	check(Paper.text == Paper.NORMAL, "an older home opens with normal text")
	check(sim.state.get("options", {}).get("text") == null, "and nothing is chosen yet")
	await settings("Text: normal")
	check(is_equal_approx(Paper.text, 1.02), "one touch makes the text large")
	await press("Text: large")
	check(is_equal_approx(Paper.text, 1.22), "a second makes it larger")
	await fits("larger settings")
	await press("Text: larger")
	check(is_equal_approx(Paper.text, 1.45), "a third makes it largest")
	await fits("largest settings")
	await press("Text: largest")
	check(is_equal_approx(Paper.text, 0.74) and Paper.pt(12) == 11, "then small, with no letter under 11 points")
	await fits("small settings")
	await press("Text: small")
	sim.state.options.text = 1.0
	check(main.text_size() == Paper.NORMAL, "whoever chose normal before has the normal there is now")
	sim.state.options.text = 1.45
	main.apply_wishes()
	main.open_settings()
	main.open_testing()
	await fits("testing")
	await press("Back")
	check(button("Credits") != null, "back from testing is the page it is on")
	for file: String in ["licences/instruments", "licences/cereal", "licences/shaders", "audio/earshot-LICENSE", "audio/soundfont-LICENSE", "fonts/Alegreya-OFL", "fonts/Nunito-OFL"]:
		check(not Credits._file("res://%s.txt" % file).is_empty(), "the credits page has the notice in " + file)
	check(Engine.get_license_info().has("Apache-2.0"), "and the licence MoltenVK is under")
	await press("Credits")
	check(main.look.stage.render_target_update_mode == SubViewport.UPDATE_DISABLED, "the world rests behind the credits")
	await press("Back")
	check(not main.look.covered and await drawn_soon(), "and is drawn again after them")
	await press("Privacy")
	await fits("privacy")
	var shown := "\n".join(main.hud.find_children("*", "Label", true, false).filter(func(l: Label) -> bool: return l.is_visible_in_tree()).map(func(l: Label) -> String: return l.text))
	check(("keeps nothing about you" if Visits.on() else "doesn't collect") in shown and "Copies in your iCloud" in shown and "hello@teacuptide.com" in shown, "the privacy page says what the game does")
	check("Visits with friends" in shown and ("Visits while you are out" in shown) == Visits.on() and ("If you send an invitation" in shown) == Visits.on(), "of friends too, and of nothing that is switched off")
	await press("Back")
	Friends.switched_on = false
	check(not Privacy.pieces(false).any(func(p: Array) -> bool: return p[0] == "Visits with friends"), "switching friends off takes their words away")
	check(not Privacy.pieces(false).any(func(p: Array) -> bool: return "Homes" in p[0]), "without Homes in Settings, nothing points there")
	Friends.switched_on = null
	var words := func() -> String: return "\n".join(Privacy.pieces(true).map(func(p: Array) -> String: return p[0]))
	check("Our server for friends" not in words.call() and Visits.on() == ("through Apple's Game Center" in words.call()), "friends meet by way of Apple's, and the page says so")
	ProjectSettings.set_setting("shellbound/friends_server", "http://127.0.0.1:1")
	check(not Visits.on() or "Our server for friends" in words.call() and "We don't receive any of this" not in words.call() and words.call().count("Visits while you are out\n") == 1, "with our own server its words take their place")
	ProjectSettings.set_setting("shellbound/friends_server", "")
	main.hud.close()
	(load("res://tests/crab_film.gd") as Script).fill(main, ["garden", "teacup"])
	for page: String in ["kinds", "mine"]:
		main.crabs.open_book(page)
		await fits("the book, " + page)
		main.crabs.close_book()
	await pages()
	main.crabs.open_book("mine")
	main.crabs.book.show_crab(int(sim.crabs.mine()[0].uid))
	await fits("one crab")
	main.crabs.close_book()
	for id: String in ["bottle", "rainbow"]:
		Tides.of(sim).seen_utc[id] = 1_798_000_000.0
		Tides.of(sim).last_utc[id] = 1_799_000_000.0
		Tides.of(sim).times[id] = 4
	Tides.of(sim).letters = 18
	main.tides.open_page()
	await fits("the tide")
	main.tides.page.show_mine()
	await fits("the letters")
	main.tides.page.show_one("bottle")
	await fits("one thing the tide brought")
	main.crabs.close_book()
	for id: String in Cups.all():
		sim.state.cups_utc[id] = float(sim.state.created_utc)
	sim.state.home_snapshots = [{"t": sim.state.created_utc, "terraces": ["terrace_1"], "layout": "bench,1,1,0;pigface,2,3,0,1;lantern,4,4,0;"}]
	sim.state.crab.gifts = 1
	main.hopes.open_page()
	await fits("things in mind")
	Hopes.pick(sim, Hopes.offers(sim)[0])
	main.hopes.page.show_kinds()
	await fits("one in mind")
	Hopes.pick(sim, "")
	main.crabs.close_book()
	main.cups.open_page()
	await fits("the cups")
	var longest: String = Cups.all().keys().reduce(func(a: String, b: String) -> String: return a if Cups.all()[a].says.length() > Cups.all()[b].says.length() else b)
	main.cups.page.show_one(longest)
	await fits("one cup")
	var here := JSON.stringify(sim.state.home)
	main.cups.page.look_back("moved_in")
	await wait(1.5)
	await fits("home as it was")
	main.cups.page.come_home()
	await wait(4.0)
	check(main.crabs.book == null and main.look.stage.render_target_update_mode == SubViewport.UPDATE_ALWAYS, "looking back ends at home, drawn again")
	check(JSON.stringify(sim.state.home) == here, "and nothing there has moved")
	main.cups.open_page("moved_in")
	main.cups.page.look_back("moved_in")
	await wait(0.3)
	main.crabs.cancel()
	await wait(0.3)
	check(main.crabs.book == null and main.look.stage.render_target_update_mode == SubViewport.UPDATE_ALWAYS, "looking back stops when something else happens")
	var letters: Array = main.words.tides.letters.duplicate()
	letters.sort_custom(func(a: String, b: String) -> bool: return a.length() > b.length())
	main.hud.open_talk("A letter in a bottle", [letters[0]], main.hud.close)
	await fits("the longest letter")
	main.hud.close()
	main.postcards.open()
	await fits("the camera")
	main.postcards.close()
	main.postcards.show_card(main.pictures.keep(Image.create_empty(8, 10, false, Image.FORMAT_RGB8), {"with": ["Marigold", "Teal"], "under": "Marigold, Teal, Hazel and Fern\n28 December 2026"}), Callable())
	await fits("a postcard")
	main.postcards.close()
	main.pictures.open_page()
	await fits("all the pictures")
	main.crabs.book.show_one(main.pictures.all()[0])
	await fits("one of them")
	main.crabs.close_book()
	await wait(0.5)


## However full the satchel is and however large the words, one touch opens it and a second opens any page.
func pages() -> void:
	var cloth: Cloth = main.hud.cloth
	var packed: Array = sim.state.bag.stored_items.duplicate()
	for id: String in sim.content.objects:
		sim.state.bag.stored_items.append({"id": id})
	sim.mark_seen("made")
	Wildlife.meet(sim, "quokka", 0, main.clock.now())
	sim.state.people.bartle = {"talks": 1}
	for id: String in Tides.all():
		sim.state.tides.last_utc[id] = main.clock.now()
		break
	main.hud.close()
	for size: float in Paper.SIZES:
		sim.state.options.text = size
		main.apply_wishes()
		for id: String in ["make", "hopes", "friends", "book", "postcard"]:
			await until(func() -> bool: return main.hud.satchel_shown(), "the satchel is there before " + id)
			for i in 3:  # On a slow computer the last page may still be there, and would take the touch.
				await process_frame
			await wait(0.5)
			await tap_at(main.hud.satchel.get_global_rect().get_center())
			await until(func() -> bool: return cloth.open and cloth.out > 0.95, "the cloth rolls out")
			var at := cloth.pages.map(func(p: Dictionary) -> String: return p.id).find(id)
			check(at >= 0, "%s is on the cloth" % id)
			check(cloth.widest_pages() == 0.0, "all the pages fit at size %s" % size)
			await tap_at(cloth.middle_of_page(at))
			await until(func() -> bool: return main.satchel.mode == "making" if id == "make" else main.postcards.is_open() if id == "postcard" else main.hud.is_open(), "%s opens at size %s" % [id, size])
			if id == "make":
				await wait(0.3)
				await tap_at(cloth.middle_of_page(0))
				check(main.satchel.mode == "" and cloth.open, "and there is a way back to the satchel")
			if id == "book":
				check(main.satchel.shelf().size() == 5, "all five books are there")
				for other: Array in main.satchel.shelf():
					await press(other[1])
					check(main.satchel._read == other[0] and main.hud.is_open(), "%s is one touch from the other books" % other[1])
				await fits("five books at size %s" % size)
			main.crabs.close_book()
			main.postcards.close()
			main.hud.close()
	main.satchel.open()
	var stored := cloth.things.filter(func(t: Dictionary) -> bool: return t.kind == "stored")
	check(stored.size() > 40, "the satchel really was full")
	var last: String = stored[-1].id
	main.satchel.open("", last)
	await wait(0.8)
	var there := cloth.things.find_custom(func(t: Dictionary) -> bool: return t.id == last and t.kind == "stored")
	check(cloth.chosen == there and Rect2(0, 0, 390, 844).has_point(cloth.middle_of(there)), "asked for something, it lies there chosen: %s" % cloth.middle_of(there))
	cloth.open = false
	sim.state.bag.stored_items = packed
	await wait(1.0)
	await tap_at(main.hud.cog.get_global_rect().get_center())
	await until(func() -> bool: return button("More") != null, "the cog opens settings in one touch")
	await fits("the fold at the largest size")
	main.hud.close()
	await wait(1.0)


func movement() -> void:
	await settings("Movement: full")
	main.hud.close()
	check(main.view.still, "movement is less")
	main.shake(2.0)
	main.knock(1.0)
	check(main._shake == 0.0 and main._knock == 0.0, "nothing shakes the view")
	var from: Vector3 = main.view.position
	main.set_mode(main.Mode.LOOKING)
	var most := 0.0
	var jumps := 0
	for i in 400:
		main.travel.touched()  # Or they would settle down to rest, and the view with them.
		await process_frame
		most = maxf(most, main.view.held)
		check(main.view.veil == 0.0, "and never goes dark")
		if main.view.position.distance_to(from) > 0.6:
			jumps += 1
			check(main.view.held > 0.8, "the view only changes place behind the old picture (held %.2f)" % main.view.held)
		from = main.view.position
	check(jumps == 1 and most > 0.8 and main.view.held == 0.0, "the old picture melts once into the new view (%d changes, %.2f, %.2f)" % [jumps, most, main.view.held])
	main.set_mode(main.Mode.HOME)
	await wait(2.0)


## The satchel at either thumb, zooming without a pinch, and no wide quick sweep for anybody.
func one_thumb() -> void:
	await settings("More")
	await press("Satchel: right")
	check(button("Satchel: left") != null, "the satchel can be at the left thumb")
	await fits("settings for the left hand")
	main.hud.close()
	await wait(1.0)
	check(main.hud.satchel.get_global_rect().get_center().x < 195.0, "it moves to the left")
	check(main.build.middle().x > main.hud.satchel.get_global_rect().end.x, "and Build is on its inner side")
	await tap_at(main.hud.satchel.get_global_rect().get_center())
	await until(func() -> bool: return main.hud.cloth.open, "it opens there")
	await wait(0.6)
	check(main.hud._closer.visible and main.hud._closer.position.x < 60.0, "and closes at the same thumb")
	main.hud.cloth.open = false
	await settings("More")
	await press("Satchel: left")
	await settings("Movement: less")
	main.hud.close()
	await wait(1.5)
	var view: View = main.view
	view.recentre()
	await wait(1.0)
	var was := view.zoom
	var turned := view.turn
	main._tapped = main._time
	main._tapped_at = Vector2(200, 300)
	slide(Vector2(200, 300), 100.0)
	check(view.zoom < was * 0.7 and is_equal_approx(view.turn, turned), "a tap and a slide down comes closer without turning (%.2f)" % view.zoom)
	main._tapped = -9.0
	slide(Vector2(200, 300), 100.0)
	check(view.zoom < was * 0.7 and view.tilt != 0.0, "a slide by itself still looks round")
	view.recentre()
	await wait(1.0)
	view.swing(view.turn + 2.6, 0.9)
	await process_frame
	await process_frame
	check(view.held == 1.0, "a wide quick sweep melts for everybody")
	await wait(2.0)
	view.recentre()
	await wait(1.0)
	view.swing(view.turn + 0.6, 0.9)
	await process_frame
	await process_frame
	check(view.held == 0.0, "a small turn is still a turn")
	await wait(1.0)
	view.recentre()
	await wait(1.0)
	await settings("Movement: full")
	main.hud.close()
	await wait(1.0)


func slide(from: Vector2, down: float) -> void:
	for i in 12:
		var e: InputEvent
		if i in [0, 11]:
			e = InputEventScreenTouch.new()
			e.pressed = i == 0
		else:
			e = InputEventScreenDrag.new()
			e.relative = Vector2(0, down / 10.0)
		e.position = from + Vector2(0, down * clampf(i / 10.0, 0.0, 1.0))
		main._unhandled_input(e)


func quiet() -> void:
	await settings("Sound: on")
	main.hud.close()
	await wait(3.0)
	check(main.sound.find_children("*", "AudioStreamPlayer", true, false).all(func(p: AudioStreamPlayer) -> bool: return not p.playing or p == main.sound.music._clock), "with sound off nothing goes on playing")
	main.hud.hush()
	await until(func() -> bool: return main.hud.toast_text() == "", "the last words go")
	main.caption("whale")
	check("singing" in main.hud.toast_text(), "the whale's song is put into words")
	await settings("Sound: off")
	await press("Volume")
	await fits("volume")
	var nature: Loudness = main.hud._sheet.get_node("Nature")
	await tap_at(nature.global_position + Vector2(lerpf(nature.groove().x, nature.groove().y, 0.5), nature.size.y * 0.5))
	check(absf(main.sound.loudness.Nature - 0.5) < 0.04 and main.sound.loudness.Music == 1.0, "a touch on the groove sets how loud nature is (%.2f), and nothing else" % main.sound.loudness.Nature)
	check(absf(float(sim.state.options.get("loud_nature", 1.0)) - 0.5) < 0.04, "and it is kept with the home")
	(main.hud._sheet.get_node("Music") as Loudness).value = 0.0
	check(not main.sound.music.on and sim.state.options.music == false, "music all the way down is off, for older builds too")
	(main.hud._sheet.get_node("Music") as Loudness).value = 1.0
	nature.value = 1.0
	await press("Back")
	check(button("Sound: on") != null, "Back leads to Settings")
	main.hud.close()
	check(ProjectSettings.get_setting("audio/general/ios/session_category") == 3 and ProjectSettings.get_setting("audio/general/ios/mix_with_others") == true,
		"the iPhone is asked to play our sound on silent too, and to leave other sound playing")
	phone.says.other_sound = true
	phone.tell()
	await wait(8.0)
	check(not main.sound.tune_playing(), "our music waits while the phone plays something else")
	phone.says.other_sound = false
	phone.tell()


## Taps for the hand: a switch where there is something to feel, none for a rattle, and softer when many come at once.
func in_the_hand() -> void:
	main.open_settings()
	await wait(0.4)
	check(button("Vibration: on") == null, "no switch where nothing can be felt")
	main.hud.close()
	main.buzz(0.5)
	check(phone.touched.is_empty(), "and nothing is sent there")
	main.feel.here = true
	await wait(3.0)
	main.buzz(0.5)
	main.buzz(0.4)
	check(phone.touched == [0.5], "two at the same moment are one: %s" % [phone.touched])
	for i in 12:
		await wait(0.15)
		main.buzz(0.5)
	check(phone.touched[-1] < 0.4 and phone.touched[-1] >= 0.25, "many in a row grow softer, down to half: %s" % [phone.touched])
	await wait(4.0)
	main.buzz(0.5)
	check(phone.touched[-1] == 0.5, "and are whole again after a rest")
	await settings("Vibration: on")
	check(is_equal_approx(Paper.text, 1.45), "with the largest words, %.2f" % Paper.text)
	await fits("Settings with vibration")
	main.hud.close()
	var many := phone.touched.size()
	await wait(1.0)
	main.buzz(0.9)
	check(phone.touched.size() == many and sim.state.options.touch == false, "off is off, and is kept")
	await settings("Vibration: off")
	check(phone.touched.size() == many + 1, "switching it on can be felt")
	main.hud.close()
	main.feel.here = false


func hot() -> void:
	main.look._sharp = 0  # A busy computer may have made it step down already.
	main.look._settle = 1000.0
	var full: float = main.look.sharpness()
	for step: Array in [[2, 0], [3, 30], [0, 0]]:
		phone.says.heat = step[0]
		phone.tell()
		check(Engine.max_fps == step[1], "%d frames a second at heat %d" % [step[1], step[0]])
		check(main.look.sharpness() < full if step[0] else main.look.sharpness() == full, "sharpness follows heat %d" % step[0])


## A trial of what a phone can do counts what a picture costs the graphics chip and the rest.
func shared_out() -> void:
	main.look.full = true
	main.gauge.data.erase("work")
	await until(func() -> bool: return main.gauge.data.get("work", {}).get("home", [0])[0] > 100, "what pictures cost is counted")
	check("each picture: graphics" in main.gauge.report(), "and said: %s" % main.gauge.report())
	check("First opening: " in main.gauge.report() and "the beaches" in main.gauge.report(), "the opening is told step by step")
	main.gauge.data.erase("worst")
	main.gauge._second = {}
	main.gauge._lately = "saving"
	main.gauge._lately_at = main.gauge.data.played
	for i in 20:
		main.gauge._share_out("home")
		main.gauge._by_the_second("home", 0.06)
	check(main.gauge.data.worst.size() == 1 and "17 a second, At home after saving" in main.gauge.report(), "a slow second is kept with its cause: %s" % main.gauge.report())
	main.look.full = false
	check("First opening" not in main.gauge.report(), "outside a trial the opening isn't in the report")
	main.gauge.data.erase("worst")
	main.gauge.data.erase("work")
	main.gauge.save()


## Nothing ashore may gain or lose its shadows, or change lights, while somebody walks about.
func steady_light() -> void:
	sim.state.crab.place = "river_mouth"
	sim.state.crab.whims = {}
	sim._choose_heading(main.clock.now())
	var pose: Array = main.crab_pose()
	main.crab.jump_to(pose[0], pose[1])
	await wait(1.0)
	main.ashore.go_down()
	await until(func() -> bool: return main.mode == main.Mode.SHORE, "ashore at the river")
	await wait(3.0)
	var first := {}
	for y: int in [8, 5, 4, 1, -1, -3, -4, -7, 5]:
		main.walker.enter(Vector2i(3, y), main.shore.at, main.shore.can_walk)
		await wait(1.5)
		for node: GeometryInstance3D in main.shore.find_children("*", "GeometryInstance3D", true, false):
			var lit := [node.layers, node.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF]
			check(first.get_or_add(node.get_instance_id(), lit) == lit, "%s is lit the same from row %d" % [node.get_path(), y])
	main.ashore.leave_now()
	main.set_mode(main.Mode.HOME)
	await wait(2.0)


func numbers() -> void:
	main.gauge.data.played = 800.0
	main.gauge.data.asked = false  # An earlier run on this computer has answered already.
	main.gauge.data.heat = [600.0, 200.0, 0.0, 0.0]
	main.gauge.data.places = {"home": [36000, 600.0, 36, 0.05, "opening the satchel"], "long_sand": [36000, 600.0, 36, 0.05]}
	main.hud.close()
	main.hud.hush()
	main.travel.untouched = 5.0
	await until(func() -> bool: return button("Show me") != null, "a tester is asked once at a calm moment", 60.0)
	await fits("the question")
	await press("Show me")
	await fits("the numbers")
	var report: String = main.gauge.report()
	for part: String in ["At home: 60", "longest 50 ms after opening the satchel", "Long Sand: 60", "0.1% of frames slow", "a little warm for 3 minutes", "iPhone16,1", "Battery: 80%"]:
		check(part in report, "the numbers say \"%s\": %s" % [part, report])
	main.gauge.data.memory = [905.0, 1147.0, "long_sand"]
	report = main.gauge.report()
	check("Memory: 812 MB now, 905 MB at most (Long Sand), with 1147 MB to spare" in report, "and the memory: %s" % report)
	check(not "Closed by itself" in report, "a game that was put away has not closed by itself")
	check(not "Biscuit" in report and not main.crab_name() in report, "and nothing about the home")
	var page := Page.new("{}")
	root.add_child(page)
	ReportPost.to = page.at("report")
	await press("Send it")
	await until(func() -> bool: return reads("Sent. Thank you!"), "one touch sends them and says thank you", 60.0)
	await fits("the thank you")
	check(phone.shared.is_empty(), "without a share sheet")
	check(page.body() is Dictionary and page.body().keys() == ["report"] and page.body().report.begins_with("How Teacup Tide runs"), "what they read is all that goes: %s" % [page.sent])
	ReportPost.to = ReportPost.SITE
	page.queue_free()
	await press("Close")
	check(main.gauge.data.asked, "and it isn't asked again")


## The phone closes a game that goes wrong without a word to it. The next start finds that it was never put away.
func went_by_itself() -> void:
	var was: Dictionary = main.gauge.data.duplicate(true)
	main.gauge.save()
	var made: Array[Gauge] = []
	var next := func() -> Gauge:
		var g := Gauge.new(main)
		made.append(g)
		g._ready()
		return g
	main.gauge._mark("long_sand")
	main.gauge._lately = "leaving"
	main.gauge._lately_at = main.gauge.data.played
	main.gauge._mark("long_sand")
	main.gauge.save()
	var after: Gauge = next.call()
	check("Closed by itself (Long Sand) after leaving, 13 minutes in, with 812 MB in use" in after.report(), "the report says where: %s" % after.report())
	after.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	var again: Gauge = next.call()
	check(again.data.closed.size() == 1, "put away and started again, it has not closed by itself once more")
	for i in 9:
		again = next.call()
	check(again.data.closed.size() == Gauge.CLOSED_KEPT and " while opening" in again.report(), "it remembers the last few, also those while opening")
	for g in made:
		g.free()
	main.gauge.data = was
	main.gauge.save()


## A pause of seconds is the worst there is, so it has to be in the numbers. Time spent in another app is not a pause.
func stood_still() -> void:
	var g := Gauge.new(main)
	var at := [1000000]
	g.ticks = func() -> int: return at[0]
	g._ready()
	g.data.places = {}
	var pass_by := func(ms: int) -> void:
		at[0] += ms * 1000
		g._process(0.0)
	for i in 40:
		pass_by.call(16)
	g.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	for i in 40:  # Still drawn for a moment under the phone's own pages.
		pass_by.call(16)
	g.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	pass_by.call(60000)
	for i in 40:
		pass_by.call(16)
	var here: String = g._here()
	check(g.data.places[here][3] < 0.1, "a minute in another app isn't counted as a pause: %s" % [g.data.places])
	pass_by.call(3000)
	check("longest 3000 ms" in g.report(), "three seconds of standing still are: %s" % g.report())
	g.free()
	main.gauge.save()


## What was chosen is kept, and until something is chosen the phone's own settings count.
func again() -> void:
	main.save()
	main.queue_free()
	await wait(0.5)
	await open({"text": 1.0, "less_motion": false})
	check(is_equal_approx(Paper.text, 1.45) and main.view.still, "text and movement are kept over the phone's")
	sim.state.options.erase("text")
	sim.state.options.erase("still")
	main.save()
	main.gauge.data["tired"] = 1
	main.queue_free()
	await wait(0.5)
	await open({"text": 1.22, "less_motion": true})
	check(not main.look.is_tired(), "one bad opening doesn't leave a phone at 30")
	check(is_equal_approx(Paper.text, 1.22) and main.view.still, "with nothing chosen, the phone's settings are used")
	main.look.start_tired()
	await wait(0.5)
	check(main.gauge.data.tired == 2, "a second time is counted once")
	main.queue_free()
	await wait(0.5)
	await open({"text": 1.22, "less_motion": true})
	check(main.look.is_tired() and Engine.max_fps == 30, "after two, the next begins at 30")
	main.look.want(60)
	check(not main.look.is_tired(), "unless somebody wants 60")
	main.look.want(0)
	main.gauge.data.erase("tired")
	main.gauge.save()
