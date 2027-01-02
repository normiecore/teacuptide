extends "res://tests/stories_test.gd"
## Scenes that take the view (play/scene_view.gd): that each can be shown as it is written, that skipping at any shot leaves the
## same home as watching, and that everything is as it was afterwards.
## godot --headless --path game -s res://tests/scene_view_test.gd


func parts() -> Array:
	return ["written", "skipped", "less_movement", "apart", "from_afar", "told_first", "watched", "asked_meanwhile"]


func written() -> void:
	var ids := {}
	for s: Dictionary in SceneView.all():
		check(not ids.has(s.id), "%s is there once" % s.id)
		ids[s.id] = true
		for shot: Dictionary in s.shots:
			check(shot.frame in SceneView.FRAMES, "%s is a way to look" % shot.frame)
			check(shot.get("join", "cut") in ["cut", "melt"], "nothing sweeps or goes dark in %s" % s.id)
			check(shot.on.all(func(who: String) -> bool: return s.cast.has(who)) and (not shot.has("who") or s.cast.has(shot.who)), "everybody in a shot of %s is in its cast" % s.id)
			check(shot.frame != "over" or s.cast.has(shot.get("past", "")), "it is somebody's shoulder")
			check(shot.get("says", "").length() <= 110, "%s fits its bubble" % shot.get("says", ""))
			for a: Dictionary in shot.get("acts", []):
				check(s.cast.has(a.who), "%s is in the cast" % a.who)
				check(Face.MOODS.has(a.get("mood", "")), "%s is a mood" % a.get("mood", ""))
	for n: int in [0, 1, 2, 3]:  # A name that isn't there is passed over, and nobody would notice.
		for which in ["part", "jobs"]:
			var text := FileAccess.get_file_as_string("res://data/story/%s_%d.json" % [which, n])
			for found in RegEx.create_from_string('"(?:room_)?scene": *"([^"]+)"').search_all(text):
				check(ids.has(found.get_string(1)), "the scene %s of %s %d is there" % [found.get_string(1), which, n])


func _go() -> void:
	main.scene_view.skip()
	if main.shore and main.ashore.part().place == "dunes":
		return
	if main.shore and sim.state.crab.place != "long_sand":
		await home_again()
	if main.shore == null:
		await land_at("long_sand")
	main.walker.enter(Vector2i(7, -6), main.shore.at, main.shore.can_walk)
	await wait(0.3)


## What a scene could have changed. Time goes on meanwhile, and what comes with it.
func _home() -> String:
	return JSON.stringify([sim.state.steps_seen, Named.of(sim), sim.state.bag, sim.state.home.items.size(), sim.state.choices])


func skipped() -> void:
	await _go()
	var before := _home()
	var was: String = main.view.shot
	for s: Dictionary in SceneView.all().filter(func(v: Dictionary) -> bool: return v.place == "dunes" or SceneSets.has(v.place)):
		for at in s.shots.size() + 1:  # The last time it is watched to its end.
			var over := [0]
			check(main.scene_view.begin(s.id, func() -> void: over[0] += 1), "%s begins" % s.id)
			check(not main.hud.visible, "nothing else lies over it")
			await _opened()
			for i in at:
				main.scene_view._next()
			await wait(0.3)
			main.scene_view.skip()
			main.scene_view.skip()
			await wait(0.2)
			check(over[0] == 1 and not main.scene_view.is_on(), "it is over once after shot %d" % at)
			check(_home() == before, "the home is the same after shot %d" % at)
			check(main.view.shot == was and main.hud.visible and main.person.visible, "and so is the view after shot %d" % at)


## Its first shot is there. The picture before it is kept first.
func _opened() -> void:
	while main.scene_view.is_on() and main.scene_view.shot < 0:
		await process_frame
	check(main.scene_view.actors.size() == main.scene_view.now.get("cast", {}).size() and is_instance_valid(main.scene_view._stage), "everybody is there")


func less_movement() -> void:
	await _go()
	var was: bool = main.view.still
	main.view.still = true
	for id: String in ["whose_hand", "button", "teapot", "the_bath", "the_bell", "neighbours_lift", "the_slope", "moving_day", "teacup", "sign"]:
		await _stays_still(id)
	main.view.still = was


func _stays_still(id: String) -> void:
	main.scene_view.begin(id)
	await _opened()
	await wait(0.4)
	for shot: Dictionary in main.scene_view.now.shots:
		var stood: Array = main.scene_view.actors.values().map(func(a: Node3D) -> Transform3D: return a.global_transform)
		var eye: Transform3D = main.view.global_transform
		await wait(0.5)
		check(stood == main.scene_view.actors.values().map(func(a: Node3D) -> Transform3D: return a.global_transform) and main.view.global_transform.is_equal_approx(eye), "nothing moves in a %s shot" % shot.frame)
		main.scene_view._next()
		await wait(0.4)
	check(not main.scene_view.is_on(), "%s comes to its end" % id)


## Nobody's head or body goes into anybody else's at any moment of any shot, and no face is over another.
func apart() -> void:
	await _go()
	for s: Dictionary in SceneView.all():
		if s.place == "dunes":
			await _go()
		elif not SceneSets.has(s.place) and (main.shore == null or main.ashore.land().place != Shore.landing_of(s.place)):
			await home_again()
			await land_at(Shore.landing_of(s.place))  # What lies further in is there as soon as its beach is.
			if Shore.OUTER.has(s.place):
				main.walker.enter(Vector2i(7, -6), main.shore.at, main.shore.can_walk)
				await wait(0.3)
		check(main.scene_view.begin(s.id), "%s begins" % s.id)
		await _opened()
		var said := {}
		var late := [0]
		var look_up := func(_id: String, at: int) -> void:
			if at > 0 and not main.view.is_leaving() and main.view.position.distance_to(main.scene_view._eye) > 0.01:
				late[0] += 1
		main.scene_view.shown.connect(look_up)
		while main.scene_view.is_on():
			for fault in SceneGaps.faults(main.scene_view) if main.scene_view.shot >= 0 and not main.view.is_leaving() else []:
				said["shot %d of %s: %s" % [main.scene_view.shot, s.id, fault.rstrip("0123456789. m")]] = true
			for i in 4:
				await process_frame
		check(said.is_empty(), "; ".join(said.keys()))
		main.scene_view.shown.disconnect(look_up)
		check(late[0] == 0, "the view of %s is there as soon as they are, at every cut" % s.id)


## Watched from home, it plays where it was, and the crab is back afterwards. Only the first time leaves a picture.
func from_afar() -> void:
	if main.shore:
		await home_again()
	await land_at("long_sand")
	await home_again()
	for again in [false, true]:
		var had := _of_hooks()
		var at: Vector3 = main.crab.position
		check(main.scene_view.begin("hooks", Callable(), again), "a scene ashore can be shown from home")
		await _opened()
		check(main.scene_view.seen_ashore() == "washing_cove" and main.crab.position.distance_to(at) > 20.0, "the crab waits off that beach")
		while main.scene_view.is_on():
			main.scene_view.clock += 0.3
			await process_frame
		await wait(0.3)
		check(main.crab.position.distance_to(at) < 1.0 and main.shore == null and main.ashore.shores.washing_cove.is_far, "and is where it was")
		check(_of_hooks() == had + int(not again), "one picture of it is kept")


func _of_hooks() -> int:
	return main.pictures.all().filter(func(p: Dictionary) -> bool: return p.get("scene", "") == "hooks").size()


## Whoever has been told something in a scene has heard it from the scene's first moment.
func told_first() -> void:
	await _go()
	Story.switch(false)
	check(not SceneView.may_show("whose_hand"), "the words are only words until the new story is in")
	Story.switch(true)
	var chapter: Dictionary = Named.chapters("nettle").filter(func(c: Dictionary) -> bool: return c.id == "hand")[0]
	check(chapter.get("view", {}).get("scene", "") == "whose_hand", "with it, her words lead into the scene: %s" % [chapter.get("view")])
	main.neighbours._tell("nettle", main.person, chapter)
	check(main.scene_view.is_on(), "she takes you up the hill")
	check(Named.is_told(sim, "nettle", "hand"), "and it counts as heard already")
	main.scene_view.skip()
	Story.switch(false)


## Whoever watches touches nothing for a minute. Nobody rests meanwhile, and the eyes never shut over the picture: that made it all blue.
func watched() -> void:
	await _go()
	await home_again()  # Where Nettle may have begun to talk, and nobody rests meanwhile.
	main.close.finish()
	main.hud.close()
	for what: String in ["water", "nudged", "rested"]:
		sim.mark_seen(what)
	if sim.state.crab.name == "":
		sim.state.crab.name = "Pebble"
	main.uses.sit_here(0.0)
	await wait(0.5)
	main.quiet._hold = 0.0
	for at: int in [0, 1]:  # Once rested before it began, and once only while it was on.
		if at == 0:
			main.nipper._queue.clear()
			await until(func() -> bool:
				main.travel.untouched = 400.0
				return main.quiet.resting(), "somebody who sits there untouched rests")
			main.quiet._shut = 0.5
			await wait(0.2)
			check(main.quiet.veil > 0.0, "and shuts their eyes")
		check(main.scene_view.begin("teacup"), "a scene begins")
		check(main.quiet.veil == 0.0, "nothing lies over it from the start")
		await _opened()
		for shot: Dictionary in main.scene_view.now.shots:
			main.travel.untouched = 400.0
			await wait(0.6)
			check(not main.quiet.resting() and main.quiet.veil == 0.0 and main.view.veil == 0.0, "nobody rests in shot %d, and nothing lies over it" % main.scene_view.shot)
			main.scene_view._next()
		await wait(0.3)
		check(not main.scene_view.is_on() and main.travel.untouched < 5.0 and not main.quiet.resting(), "and not the moment it is over")


## Nothing is measured while it is hidden. A question that came up during a scene was left with tiny words on a tray as high as the
## screen once the scene was over. (A player's picture, 2 January 2027.)
func asked_meanwhile() -> void:
	await _go()
	await home_again()  # Where Nettle may have begun to talk, which would close a question.
	var said := []
	var words := "%s\n\n%s" % ["Some words that take two or three lines, as most questions do.".repeat(2), "And some more under them."]
	var open := func() -> void: main.hud.open_note(words, [["Yes", func() -> void: said.append("yes")], ["Not now", main.hud.close]])
	main.close.finish()
	main.hud.close()
	await wait(0.3)
	open.call()
	await wait(0.5)
	var usual: Rect2 = main.hud._sheet.get_global_rect()
	main.hud.close()
	await wait(0.2)
	check(main.scene_view.begin("whose_hand"), "a scene begins")
	await _opened()
	main.travel.untouched = 10.0
	check(not main.hud.may_ask(), "nothing asks by itself during a scene")
	open.call()
	await wait(0.5)
	for to: Vector2 in [Vector2(200, 700), Vector2(200, 830)]:
		if to.y < 800.0:
			_finger(to, true)
		else:
			var drag := InputEventScreenDrag.new()
			drag.position = to
			root.push_input(drag, true)
			_finger(to, false)
	await wait(0.1)
	check(main.hud._sheet != null, "a finger pulled down over the scene is no answer")
	main.scene_view.skip()
	await until(func() -> bool: return not main.scene_view.is_on(), "the scene ends")  # It takes a few frames, and they can be long ones.
	await wait(0.5)
	var now: Rect2 = main.hud._sheet.get_global_rect()
	check(main.hud._sheet.scale == Vector2.ONE and now.is_equal_approx(usual), "a question from during a scene looks as ever after it: %s, and not %s" % [now, usual])
	var yes: Button = main.hud._sheet.find_children("*", "Button", true, false)[0]
	for down in [true, false]:
		_finger(yes.get_global_rect().get_center(), down, true)
		await wait(0.1)
	check(said == ["yes"], "and its button answers: %s" % [said])
	main.hud.close()
	await wait(0.2)
	# A list decides by its height whether it slides.
	main.hud.visible = false
	main.hud.open_list(main.hud._line("Where to?"), ["Long Sand", "The Green Pool", "Not now"].map(func(to: String) -> Button: return main.hud._answer(to, main.hud.close)))
	await wait(0.3)
	main.hud.visible = true
	await wait(0.3)
	check(main.hud._sheet.find_children("*", "ScrollContainer", true, false).is_empty() and main.hud._sheet.size.y > 150.0, "a short list doesn't slide after a scene either: %s" % main.hud._sheet.size)
	main.hud.close()
	await wait(0.2)


func _finger(at: Vector2, down: bool, clicks := false) -> void:
	var touch := InputEventScreenTouch.new()
	touch.position = at
	touch.pressed = down
	root.push_input(touch, true)
	if clicks:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = at
		click.pressed = down
		root.push_input(click, true)
