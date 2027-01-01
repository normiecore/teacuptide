extends "res://tests/faults.gd"
## Talking to somebody: by touch, for animals, islanders and two at once, with the largest words, and the small bubbles over whoever has something new to say.
## scripts/test.py close
## Also run with: HALF=2


func _init() -> void:
	Story.switch(false)  # A new home that skips its first hour: with the story, that hour and the parts after it still hold back what this is about.


## All of it together came close to the longest a test may take on GitHub.
func second_half() -> Array:
	return ["somebody_has_something_new", "two_talk_among_themselves", "a_choice_belongs_to_the_talk", "everybody_has_a_voice", "nipper_has_his_voice_from_the_first",
		"the_view_melts", "the_zoom_can_be_chosen", "the_longest_words_fit", "who_is_not_in_sight_is_only_heard", "the_name_the_player_gave_is_said"]


func garden() -> Dictionary:
	return Homes.full(main.content)


func calm_home() -> void:
	await open_home(garden())
	main.light_override = "day"
	main.nipper._queue.clear()
	await wait(1.0)
	while main.hud.is_open():
		main.hud.close()
		await wait(0.3)
	main.hud.hush()


func go_out(place: String, who := "", animal := "") -> void:
	sim.state.crab.place = place
	sim.state.crab.next_place = sim.content.neighbours(place)[0]
	var pose: Array = main.crab_pose()
	main.crab.jump_to(pose[0], pose[1])
	if who != "":
		for p: String in Folk.of(sim).about:
			Folk.of(sim).about[p].erase(who)
		Folk.of(sim).about[place] = [who]
	if animal != "":
		var spot: String = Wildlife.all()[animal].where.filter(func(w: Dictionary) -> bool: return w.place == place)[0].spot
		main.wildlife._drawn["%s %d day" % [place, int(sim.state.visit.number)]] = [{"id": animal, "kind": 0, "spot": spot, "count": 1}]
	await wait(0.5)
	main.ashore.go_down()
	await until(func() -> bool: return main.mode == main.Mode.SHORE, "ashore on %s" % place, 40.0)
	await wait(2.0)
	main.nipper._queue.clear()
	main.hud.hush()


func view_now() -> Array:
	var v: View = main.view
	return [v.shot, v.turn, v.tilt, v.zoom, v.slide]


func same(a: Array, b: Array) -> bool:
	return a[0] == b[0] and absf(wrapf(a[1] - b[1], -PI, PI)) < 0.001 and is_equal_approx(a[2], b[2]) and is_equal_approx(a[3], b[3])


func next_line() -> void:
	await wait(0.35)
	await tap_at(Vector2(200, 800))
	await wait(0.1)


## A regular of the garden, talked to where the player had turned the view on purpose. It comes back just so.
func case_the_view_goes_back_as_it_was() -> void:
	await calm_home()
	var crab_: SmallCrabs.Pal = main.crabs.at_home.pals[0] if not main.crabs.at_home.pals.is_empty() else null
	check(crab_ != null, "a small crab lives here")
	if crab_ == null:
		return
	main.view.turn = 0.4
	main.view.zoom = 0.8
	main.view.tilt = 0.1
	await wait(1.5)
	var was := view_now()
	var stood: Vector3 = main.view.position
	main.crabs.pet(crab_)
	await wait(2.0)
	check(main.close.is_on() and main.hud.has_bubble(), "it answers")
	check(not main.close.has_view() and same(view_now(), was), "the view only comes in to those who speak")
	var words: String = main.hud.toast_text()
	main.hud.touched_at = main.close._on_screen(crab_.node.global_position)
	main.hud._outside.call()
	await wait(0.2)
	check(main.hud.has_bubble() and main.hud.toast_text() != words, "touched again, it has something else")
	await next_line()
	await wait(3.0)
	check(not main.hud.is_open() and not main.close.is_on(), "a touch beside it ends it")
	check(same(view_now(), was), "the view is as it was: %s, %s" % [view_now(), was])
	check(main.view.position.distance_to(stood) < 0.6, "and in the same place: %.2f m off" % main.view.position.distance_to(stood))
	check(not crab_.stay, "it may go about again")
	main.close.talk(crab_.node, "Somebody", ["Hello."])
	await wait(2.0)
	check(main.close.has_view() and main.view.shot == "framed", "up close to somebody who speaks")
	await next_line()
	await wait(3.0)
	check(same(view_now(), was), "and back as it was: %s, %s" % [view_now(), was])
	check(main.view.position.distance_to(stood) < 0.6, "from the same place: %.2f m off" % main.view.position.distance_to(stood))


## Those who speak are met up close, on a beach and in the garden, where Bartle has a seat of his own.
func case_all_who_speak_are_met_up_close() -> void:
	await calm_home()
	sim.state.visit.number = 32
	sim.state.choices.c_lamp = "dark"
	if main.home.bartle == null:
		main.home.bartle = FolkModels.make(main.look, "bartle")
		main.home.add_child(main.home.bartle)
		main.home.bartle.position = Vector3(-2.2, 9.35, Home.FRONT + 0.3)
	main.islanders.talk("bartle", "home")
	await wait(2.0)
	check(main.close.has_view() and main.close.node == main.home.bartle, "Bartle, at home")
	main.hud.close()
	await wait(2.0)
	for each: Array in [["bartle", "river_mouth"], ["ines", "sounding_caves"], ["baker", "long_sand"]]:
		var who: String = each[0]
		var where: String = each[1]
		await calm_home()
		await go_out(where, who if who == "baker" else "")
		main.ashore.go_and_talk(who)
		await until(func() -> bool: return main.close.is_on(), "%s says something" % who, 30.0)
		await wait(0.5)
		check(main.close.has_view(), "%s, on %s" % [who, where])
		main.hud.close()
		await wait(1.0)


## Whichever way the player had turned the view and wherever they stand, whoever speaks looks into it with nothing in between. A
## tester saw a penguin from the side, behind a wall of ice.
func case_they_look_at_you() -> void:
	for each: Array in [["baker", "long_sand"], ["ines", "sounding_caves"], ["ingrid", Berg.STOP]]:
		await calm_home()
		if each[0] == "ingrid":
			Berg.arrive(sim, main.clock.now(), Berg.STOP)
			main.chill.place()
		await go_out(each[1], each[0] if each[0] == "baker" else "")
		for side in 4:
			main.view.recentre()
			main.view.turn = wrapf(side * TAU / 4.0, -PI, PI)
			await wait(1.0)
			var node: Node3D
			if each[0] == "ingrid":
				node = main.whereabouts.node_of("ingrid")
				main.neighbours.answers.ingrid = ["Hello."]
				main.whereabouts.spots[Berg.STOP].ones.ingrid.manner = "talks"
				main.whereabouts.talk("ingrid")
			else:
				node = main.shore.people[each[0]]
				main.islanders.talks_to(each[0], node, "Somebody", ["Hello."], func() -> void: pass)
			await wait(3.0)
			check(main.close.has_view(), "%s is met up close" % each[0])
			var at: Vector3 = node.global_position + main.close._middle
			var to: Vector3 = main.view.global_position - at
			var off := absf(angle_difference(node.global_rotation.y, atan2(to.x, to.z)))
			check(off < 0.35, "%s looks at you, not %d degrees past you (side %d)" % [each[0], rad_to_deg(off), side])
			check(node.gaze.distance_to(main.view.global_position) < 0.1, "and with their eyes too")
			var near: Array = main.close._clear._shapes_near(at, [node])
			check(not main.close._clear._is_shut(main.view.global_position, at, near), "nothing stands in between: %s, side %d" % [each[0], side])
			main.hud.close()
			await wait(2.5)
			check(node.gaze == Vector3.INF, "and afterwards they look where they like")


func case_an_animal_waits_and_goes_on() -> void:
	await calm_home()
	await go_out("grass_shoulder", "", "quokka")
	var group: Critters = main.wildlife.ashore[main.ashore.part()]
	await until(func() -> bool: return not group.ones.is_empty(), "somebody is about")
	var one: Critters.One = group.ones[0]
	main.wildlife._touch(one, group)
	await wait(1.0)
	check(main.close.is_on() and one.held, "it stays to be talked to")
	check(main.hud._sheet.told, "words about it have no tail")
	check(not main.close.has_view() and main.view.shot != "framed", "the view stays as it was, because it doesn't speak")
	main.hud.close()  # Something else shut it.
	await wait(0.5)
	check(not main.close.is_on() and not one.held and main.view.shot != "framed", "it is let go however it ends")


## Another one stands right in front of the view. It is left out of the picture, comes back afterwards, and nobody else walks in.
func case_nobody_stands_in_front() -> void:
	for zoom: bool in [false, true]:
		await calm_home()
		sim.state.options = {"still": false, "zoom": zoom}
		await go_out("grass_shoulder", "", "quokka")
		var group: Critters = main.wildlife.ashore[main.ashore.part()]
		await until(func() -> bool: return not group.ones.is_empty() and group.all_here(), "somebody is about")
		var one: Critters.One = group.ones[0]
		one.held = true
		main.close.talk(one.node, "Quokka", ["Hello."])
		await wait(2.5)
		var eye: Vector3 = main.view.global_position
		var from := one.node.global_position
		var way := Vector3(eye.x - from.x, 0, eye.z - from.z).normalized()
		var before := from + way * 0.15
		for far: float in [0.3, 0.5]:  # The more steeply it looks down, the nearer somebody has to be to hide them.
			before = from + way * far if main.close.is_in_front(from + way * far) else before
		check(main.close.is_in_front(before), "that is in front")
		check(not main.close.is_in_front(from * 2.0 - before), "and behind them isn't")
		check(not main.close.is_in_front(from + way.rotated(Vector3.UP, PI / 2.0)), "nor beside them")
		main.hud.close()
		await wait(2.5)
		var also := group._one({"id": "quokka", "kind": 0, "spot": "ground"}, 0, "", true)
		also.node = Regulars.make(main.look, "quokka")
		group.add_child(also.node)
		also.tile = Vector2i(99, 99)
		also.held = true
		also.spot = "bough"  # So that it keeps still where it is put.
		also.node.global_position = before
		group.ones.append(also)
		main.close.talk(one.node, "Quokka", ["Hello."])
		check(also.node.visible, "nobody vanishes while the old view is there")
		await wait(2.5)
		check(not also.node.visible and one.node.visible, "it is left out while they talk")
		main.hud.close()
		await wait(2.5)
		check(also.node.visible, "and is there again afterwards")


## The dots are over whoever has something new, a touch on them is a touch on that person, and they go once it is heard.
func case_somebody_has_something_new() -> void:
	await calm_home()
	sim.state.people.erase("baker")
	await go_out("long_sand", "baker")
	await until(func() -> bool: return main.beckon._here.any(func(e: Dictionary) -> bool: return e.node == main.shore.people.baker), "she has something to say", 8.0)
	var her: Array = main.beckon._here.filter(func(e: Dictionary) -> bool: return e.node == main.shore.people.baker)
	if her.is_empty():
		return
	for i in 12:  # She may be behind.
		if in_view(main.beckon._spot(her[0]) + BeckonMarks.MIDDLE):
			break
		main.view.turn += 0.5
		await wait(0.6)
	await bring(func() -> Vector2: return main.beckon._spot(her[0]) + BeckonMarks.MIDDLE)
	await tap_at(main.beckon._spot(her[0]) + BeckonMarks.MIDDLE)
	await until(func() -> bool: return main.hud.has_bubble(), "a touch on the dots goes to her", 15.0)
	check(main.close.node == main.shore.people.baker and not main.hud._sheet.told, "she says it herself")
	for i in 12:
		if not main.hud.is_open():
			break
		await next_line()
	check(Folk.is_known(sim, "baker"), "she has been met")
	await wait(2.5)
	check(main.mode == main.Mode.SHORE and main.view.shot != "framed", "back on the beach")


func case_two_talk_among_themselves() -> void:
	await calm_home()
	var a: Node3D = main.nipper.body
	var b := CreatureModels.nipper(main.look)
	main.home.add_child(b)
	b.position = a.position + Vector3(1.2, 0, 0)
	var ended := [0]
	main.close.talk(a, "One", ["Is it yours?", "b: It was.", "~ They look at each other."], func() -> void: ended[0] += 1,
		{"cast": func(id: String) -> Dictionary: return {"node": b, "name": "Two"} if id == "b" else {}})
	await wait(2.0)
	var first: Vector2 = main.close._head_on_screen()
	check(main.hud._sheet._who.text == "One" and first != Vector2.INF, "the first one speaks")
	await next_line()
	check(main.hud._sheet._who.text == "Two" and main.hud.toast_text() == "It was.", "then the other: %s" % main.hud.toast_text())
	var second: Vector2 = main.close._head_on_screen()
	check(second != Vector2.INF and second.distance_to(first) > 20.0, "both are in the picture: %s %s" % [first, second])
	await next_line()
	check(main.hud._sheet.told, "and what they do is told")
	await next_line()
	await wait(0.5)
	check(ended[0] == 1 and not main.close.is_on(), "it ends once")
	b.queue_free()


## A question after the last line is the same talk, and so is what is said to the answer.
func case_a_choice_belongs_to_the_talk() -> void:
	await calm_home()
	var body: Node3D = main.nipper.body
	main.close.talk(body, "Nipper", ["Well?"], func() -> void:
		main.hud.open_choice("Well?", [["Yes", func() -> void: main.close.talk(body, "Nipper", ["Good."])], ["No", main.hud.close]]))
	await wait(1.0)
	await next_line()
	await wait(1.0)
	check(main.hud.is_open() and main.close.is_on(), "still talking while it asks")
	main.close.talk(body, "Nipper", ["Good."])
	await wait(0.5)
	check(main.close.is_on() and main.hud.toast_text() == "Good.", "and while it is answered")
	await next_line()
	await wait(1.0)
	check(not main.close.is_on() and main.view.shot == "home", "then back")


## Each line begins with the voice of whoever says it, and what they only do has none.
func case_everybody_has_a_voice() -> void:
	await calm_home()
	await wait(1.0)
	var heard := []
	var note := func(what: String, _file: String, _pitch: float, _db: float) -> void:
		if what.begins_with("voice_"):
			heard.append(what)
	main.sound.small.started.connect(note)
	main.close.talk(main.nipper.body, "Olive", ["Hello.", "~ She counts a towel.", "bartle: Is it?"], Callable(),
			{"who": "olive", "cast": func(id: String) -> Dictionary: return {"node": null, "name": "Bartle"} if id == "bartle" else {}})
	for i in 3:
		await wait(1.0)
		await next_line()
	await wait(0.5)
	main.sound.small.started.disconnect(note)
	check(heard == ["voice_olive", "voice_bartle_ask"], "who is heard: %s" % [heard])


## Also when he turns up in a home that was begun without him.
func case_nipper_has_his_voice_from_the_first() -> void:
	await calm_home()
	var heard := []
	var note := func(what: String, _file: String, _pitch: float, _db: float) -> void: heard.append(what)
	main.sound.small.started.connect(note)
	sim.state.steps_seen.erase("nipper")
	main._meet_nipper()
	await until(func() -> bool: return main.hud.has_bubble(), "he says hello", 20.0)
	await wait(0.5)
	main.sound.small.started.disconnect(note)
	check(heard.any(func(what: String) -> bool: return what.begins_with("voice_nipper")), "in his own voice: %s" % [heard])
	while main.hud.is_open():
		main.hud.close()
		await wait(0.3)


## Talks from start to finish and returns {travelled, longest, jumps, close, turned, dim, off}: metres the view moved in front of the
## player's eyes, the most in one frame, how often it leapt behind the old picture, whether it was close and how far it had
## turned, how dark it got, and how far from where it began it ended.
func _watch_a_talk() -> Dictionary:
	var body: Node3D = main.nipper.body
	var other: Node3D = main.crabs.at_home.pals[0].node
	await wait(4.0)
	main.travel.touched()  # A finger does this. Whoever stands about untouched goes and sits down, and the view with them.
	var view: View = main.view
	var was := view.global_position
	var last := was
	var out := {"travelled": 0.0, "dim": 0.0, "jumps": 0, "close": false, "turned": 0.0, "longest": 0.0}
	var yaw := view.global_rotation.y
	main.close.talk(body, "Nipper", ["Hello.", "two: Mine.", "And mine."], Callable(),
			{"cast": func(id: String) -> Dictionary: return {"node": other, "name": "Two"} if id == "two" else {}})
	for i in 720:
		if i in [240, 300, 360]:
			main.hud.touched_at = Vector2.ZERO
			main.travel.touched()
			main.hud._outside.call()
		await process_frame
		var step := view.global_position.distance_to(last)
		last = view.global_position
		if step > 0.8 and view.held > 0.9:
			out.jumps += 1  # Behind the old picture.
		else:
			out.travelled += step
			out.longest = maxf(out.longest, step)
		out.dim = maxf(out.dim, view.veil)
		if i == 230:
			out.close = main.close.has_view() and view.shot == "framed"
			out.turned = absf(wrapf(view.global_rotation.y - yaw, -PI, PI))
	out.off = view.global_position.distance_to(was)
	check(not main.close.is_on() and not main.close.has_view(), "it is over")
	return out


## Unless the player asks for the zoom, the view never travels: it melts there, holds still, and melts back.
func case_the_view_melts() -> void:
	await calm_home()
	for less: bool in [false, true]:
		sim.state.options = {"still": less, "zoom": less}  # With less movement it melts whatever was chosen.
		main.apply_wishes()
		var seen := await _watch_a_talk()
		check(seen.close and seen.jumps == 2, "it is close, and back: %s" % seen)
		check(seen.longest < 0.05 and seen.dim == 0.0, "it doesn't travel or go dark: %s" % seen)
		check(seen.off < 0.6, "it ends where it was: %s" % seen)
	sim.state.options = {}
	main.apply_wishes()


func case_the_zoom_can_be_chosen() -> void:
	await calm_home()
	check(not main.talks_by_zoom(), "it melts for everybody until they choose")
	main._on_settings("zoom")
	check(main.talks_by_zoom(), "chosen in Settings")
	main.hud.close()
	var seen := await _watch_a_talk()
	check(seen.close and seen.jumps == 0 and seen.travelled > 4.0 and seen.dim == 0.0, "it flies all the way: %s" % seen)
	check(seen.longest < seen.travelled * 0.1, "and never leaps: %s" % seen)
	check(seen.off < 0.6, "it ends where it was: %s" % seen)
	main._on_settings("zoom")
	check(not main.talks_by_zoom(), "and back again")
	main.hud.close()


## Every line there is, in the largest letters: inside the screen, whole, and not over the head.
func case_the_longest_words_fit() -> void:
	await calm_home()
	var all := []
	for id: String in Wildlife.all():
		var a: Dictionary = Wildlife.all()[id]
		all.append_array([a.meet] + a.lines)
	for kind: Dictionary in sim.crabs.kinds.values():
		all.append_array([kind.habit, kind.look])
	for who: String in Folk.people():
		_lines(Folk.about(who), all)
	all.sort_custom(func(a: String, b: String) -> bool: return a.length() > b.length())
	for size: float in Paper.SIZES:
		sim.state.options = {"text": size}
		main.apply_wishes()
		for line: String in all.slice(0, 6):
			main.close.talk(main.nipper.body, "Somebody", [line])
			await wait(1.2)
			var b: Bubble = main.hud._sheet
			var box := Rect2(b.position - Bubble.PAD * b.scale, (b.size + Bubble.PAD * 2.0) * b.scale)
			check(main.get_viewport().get_visible_rect().encloses(box), "at %.2f it is on the screen: %s" % [size, box])
			check(b.scale.x > 0.99, "at %.2f it isn't made smaller: %s" % [size, line])
			check(box.end.y < main.close._head_on_screen().y + 4.0, "at %.2f it leaves the head free: %s, %s" % [size, box, main.close._head_on_screen()])
			main.hud.close()
			await wait(0.2)
	sim.state.options = {}
	main.apply_wishes()


## Somebody who isn't in sight has their own name over what they say, and their id is never read out: every line there is.
func case_who_is_not_in_sight_is_only_heard() -> void:
	await calm_home()
	var body: Node3D = main.nipper.body
	body.visible = false  # Then nobody is in sight at all.
	var bubble: Bubble = main.hud.open_bubble("", func() -> Vector2: return Vector2.INF)
	var heard := {}
	for file: String in ["folk", "neighbours"]:
		var all := []
		_lines(JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % file)), all)
		for line: String in all:
			var end := line.find(": ")
			if end <= 0 or line.left(end) != line.left(end).to_lower() or " " in line.left(end):
				continue
			var id := line.left(end)
			var who: Dictionary = main.neighbours._who(id) if file == "neighbours" else main.islanders.who_says(id)
			var named: String = "Nipper" if id == "nipper" else Named.about(id).name if Named.all().has(id) else Folk.name_of(id, sim)
			main.close._say(bubble, line, null, "Somebody else", {"cast": func(_id: String) -> Dictionary: return who})
			check(bubble._who.text == named and (bubble.told or who.node != null) and not bubble.said.text.begins_with(id + ":"), "%s is %s: %s, %s" % [id, named, bubble._who.text, bubble.said.text])
			heard[id] = true
	check(heard.has("nell") and heard.has("ines") and heard.has("nipper") and heard.has("pearl"), "those were all of them: %s" % [heard.keys()])
	main.hud.close()
	body.visible = true


## What the player is called is said as they said it, by everybody who uses it.
func case_the_name_the_player_gave_is_said() -> void:
	await calm_home()
	Friends.call_me(sim, "Marigold")
	var body: Node3D = main.nipper.body
	var names := 0
	for id: String in Named.all():
		var all := []
		_lines(Named.about(id), all)
		for line: String in all.filter(func(l: String) -> bool: return "{" in l):
			main.neighbours._say(id, body, ["Hello.", line], Callable(), func() -> String: return line)
			for i in 2:
				await wait(0.3)
				main.hud.touched_at = main.close._on_screen(body.global_position + main.close._middle)
				main.hud._outside.call()
				await wait(0.1)
				check("Marigold" in main.hud.toast_text() and "{" not in main.hud.toast_text(), "%s says it: %s" % [id, main.hud.toast_text()])
			main.hud.close()
			await wait(0.1)
			names += 1
	check(names >= 5, "%d lines have a name in them" % names)


## Whatever the player was on the way to is given up for a talk, or it would end in the middle of it.
func case_an_errand_doesnt_end_a_talk() -> void:
	await calm_home()
	main.walker.enter(main.free_tile_near(Vector2i(5, 5)), main.home.tile_middle, main.open_at_home)
	main._touch_thing(thing("hammock"))
	await wait(0.3)
	check(main.walker.is_walking(), "off to the hammock")
	main.close.talk(main.nipper.body, "Nipper", ["Hello.", "Well."])
	await wait(6.0)
	check(main.hud.has_bubble() and main.hud.toast_text() == "Hello." and main.person.action == "", "still talking, and on their feet: %s" % main.person.action)
	main.hud.close()
	await wait(1.0)


## The view is theirs until they have finished, also when the player walks over an edge meanwhile.
func case_the_view_stays_over_an_edge() -> void:
	await calm_home()
	await go_out("river_mouth")
	var who := ""
	for id: String in ["button", "walter", "monty"]:
		who = id if who == "" and main.whereabouts.node_of(id) else who
	check(who != "", "somebody is at the pool")
	if who == "":
		return
	for y in range(8, -20, -1):  # At the back of the beach.
		var t := Vector2i(int(main.walker.tile.x), y)
		if main.shore.can_walk(t) and Shore.part_at("river_mouth", y) == "river_mouth":
			main.walker.enter(t, main.shore.at, main.shore.can_walk)
	await wait(1.5)
	check(sim.here() == "river_mouth", "the player is on the beach")
	main.whereabouts.talk(who)
	await wait(10.0)
	check(main.hud.has_bubble() and main.close.has_view() and main.view.shot == "framed", "over there, and still up close: %s" % main.view.shot)
	main.hud.close()
	await wait(1.5)
	check(main.view.shot == "pool" and sim.here() == "green_pool", "then the pool is looked at: %s, %s" % [main.view.shot, sim.here()])


## The game opens on somebody who has moved in, and they are touched at once.
func case_a_touch_as_the_game_opens() -> void:
	await calm_home()
	var node: Node3D = main.home.animals.penguin
	main._close_on = main.home.to_local(main.home.animal_middle("penguin"))
	main._close_for = 4.0
	main.set_mode(main.Mode.HOME)
	main.view.cut()
	await wait(0.5)
	check(main.view.shot == "close", "it opens on the penguin")
	main.close.talk(node, "Somebody", ["Hello."])
	main._open_out.call_deferred(3.0)  # As the same touch does.
	await wait(2.0)
	check(main.close.has_view() and main.view.shot == "framed", "the view comes in to them: %s" % main.view.shot)
	main.hud.close()
	await wait(2.0)
	check(main.view.shot == "home" and not main.view.moved(), "and goes back to the whole garden: %s" % main.view.shot)


## What is said meanwhile can be read once the talk is over.
func case_words_wait_for_a_talk() -> void:
	await calm_home()
	main.close.talk(main.nipper.body, "Nipper", ["Hello."])
	await wait(0.5)
	main._on_happened("terrace", "terrace_3")
	await wait(9.0)
	check(main.hud._said.modulate.a == 0.0, "not under the talk")
	main.hud.close()
	await wait(1.0)
	check("More garden" in main.hud.toast_text() and main.hud._said.modulate.a == 1.0, "afterwards: %s" % main.hud.toast_text())
	await wait(9.0)
	check("crust" not in main.hud.toast_text(), "and not for ever")


## With less movement it always melts, so there is nothing to choose, and what was chosen before is kept.
func case_less_movement_keeps_the_choice() -> void:
	await calm_home()
	for still: bool in [true, false]:
		sim.state.options = {"still": still, "zoom": true}
		main.apply_wishes()
		main.open_settings(true)
		var there: bool = main.hud._sheet.find_children("*", "Button", true, false).any(func(b: Button) -> bool: return b.text.begins_with("Talking"))
		check(there != still, "asked only where it does something")
		main.hud.close()
		await wait(0.3)
	sim.state.options = {}
	main.apply_wishes()


func _lines(of: Variant, into: Array) -> void:
	if of is String and " " in of:
		into.append(of)
	elif of is Dictionary:
		for key: String in of:
			if key not in ["note", "name", "where", "after"]:
				_lines(of[key], into)
	elif of is Array:
		for each: Variant in of:
			_lines(each, into)
