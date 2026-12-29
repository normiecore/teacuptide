extends "res://tests/together_test.gd"
## Answering with one touch: the strip of cloth between the speech button and the satchel, on four phones.
##   scripts/test.py answers


func _initialize() -> void:
	await set_up(["ann", "ben", "cat", "dee"])
	await play([arriving, wave, dance, hand, hands_first, asks, sits, cooks, sets_out, untouched, covered, rubbish, fits_in, leaving])
	finish("Answers test")


func answers(who: String) -> Answers:
	return phones[who].main.together.answers


## Everybody free of the last step, with nothing waiting.
func fresh() -> void:
	await wait(0.6)
	for who: String in phones:
		phones[who].main.hud.close()
		var a := answers(who)
		a._pill = {}
		a._did.clear()
	await wait(0.6)


func offered(who: String, text: String) -> void:
	await until(func() -> bool: return answers(who).words() == text and answers(who)._cloth.modulate.a > 0.9 and answers(who)._cloth.visible,
			"%s is offered \"%s\", not \"%s\"" % [who, text, answers(who).words()], 6.0)


func touch_pill(who: String) -> void:
	var cloth := answers(who)._cloth
	var at := cloth.position + cloth.size * 0.5
	touch(who, at, true)
	await process_frame
	check(phones[who].main.hands._pressed.is_empty() if "_pressed" in phones[who].main.hands else true, "nothing behind it is picked up")
	touch(who, at, false)
	await process_frame


func says(who: String, text: String) -> void:
	await press_words(who)
	await press(who, text)


func told_of(what: String) -> int:
	return wire.log.filter(func(t: String) -> bool: return "\"x\":\"%s\"" % what in t).size()


func arriving() -> void:
	await gather(["ben", "cat", "dee"])
	await offered("ann", "Wave to Hazel")
	await offered("ben", "Wave to Hazel")
	await offered("dee", "Wave to Fern")
	await picture("ann", "arrived")
	await picture("dee", "arriving")
	await touch_pill("dee")
	await until(func() -> bool: return phones.dee.main.person.gesture == "wave", "Dee waves, once she stands still")
	await until(func() -> bool: return company("ann").people.dee.person.gesture == "wave", "and Ann sees it")
	await offered("ann", "Wave back")
	check(answers("ben").words() == "Wave to Hazel", "a wave to Ann isn't Ben's to answer")
	check(answers("dee").words() == "", "and Dee's words are gone")


func wave() -> void:
	await fresh()
	await says("ben", "Wave")
	for who: String in ["ann", "cat", "dee"]:
		await offered(who, "Wave back")
	await touch_pill("cat")
	check(phones.cat.main.person.gesture == "wave" and answers("cat").words() == "", "Cat waves back with one touch")
	for who: String in ["ann", "ben", "dee"]:
		await until(func() -> bool: return company(who).people.cat.person.gesture == "wave", who + " sees Cat wave")
	await wait(0.8)
	for who: String in ["ann", "ben", "dee"]:
		check(faces(who, "cat", "ben"), "%s sees Cat turned to Ben" % who)
	phones.ben.main.together.party.tell("gesture", {"id": "clap", "with": "cat"}, "dee")
	company("dee").people.ben.walker.go([company("dee").free_near(Vector2i(2, 5))] as Array[Vector2i], false)
	await until(func() -> bool: return company("dee").people.ben.person.gesture == "clap" and not company("dee").people.ben.walker.is_walking(), "a gesture that overtakes the walking is seen after it")
	check(answers("ben").words() == "", "an answer isn't answered again")
	check(answers("ann").words() == "Wave back", "Ann may still answer Ben")


func faces(who: String, a: String, b: String) -> bool:
	var one: PersonModel = company(who).body("me" if a == who else a)
	var two: PersonModel = company(who).body("me" if b == who else b)
	var way := one.get_parent().to_local(two.global_position) as Vector3 - one.position
	return absf(angle_difference(one.rotation.y, atan2(way.x, way.z))) < 0.25


func dance() -> void:
	for late: bool in [false, true]:
		await fresh()
		await says("ben", "Dance")
		await offered("cat", "Dance too")
		if late:
			await until(func() -> bool: return company("cat").people.ben.person.gesture == "", "Ben has stopped by himself")
		await touch_pill("cat")
		await wait(1.7)
		for who: String in phones:
			var ben: PersonModel = company(who).body("me" if who == "ben" else "ben")
			var cat: PersonModel = company(who).body("me" if who == "cat" else "cat")
			check(ben.gesture == "dance" and cat.gesture == "dance", "%s sees both dance%s" % [who, " again" if late else ""])
			var apart := fposmod(ben._gesture_t - cat._gesture_t + 0.5 * Answers.BEAT, Answers.BEAT) - 0.5 * Answers.BEAT
			check(absf(apart) < 0.15, "%s sees them in step (%.2f)" % [who, apart])
		await picture("dee", "dancing")


func hand() -> void:
	await fresh()
	var t: Together = phones.ben.main.together
	t.party.tell("hand", {"do": "offer"}, "ann")
	await offered("ann", "Take Pip's hand")
	await picture("ann", "hand")
	await says("cat", "Wave")
	await wait(0.8)
	check(answers("ann").words() == "Take Pip's hand", "a wave doesn't push a hand away")
	check(answers("dee").words() == "Wave back", "though others can answer it")
	await touch_pill("ann")
	await until(func() -> bool: return company("ann").hands.get("me", "") == "ben" and company("ben").hands.get("ann", "") == "me", "Ann takes Ben's hand")
	phones.ann.main.together._let_go()


## "This way" does the same without a hand held out first.
func hands_first() -> void:
	await fresh()
	await says("cat", "This way")
	await offered("dee", "Go with Teal")
	await touch_pill("dee")
	await until(func() -> bool: return company("dee").hands.get("me", "") == "cat" and company("ann").hands.get("dee", "") == "cat", "Dee goes with Cat")
	check(phones.dee.main.together.company.partner("me") == "cat", "hand in hand")
	await says("cat", "This way")
	await wait(0.6)
	check(answers("dee").words() == "", "and isn't asked twice")
	phones.dee.main.together._let_go()


func asks() -> void:
	await fresh()
	await says("ben", "Shall we build something?")
	await offered("ann", "Choose what to build")
	check(answers("ann").is_up() and not phones.ann.main.build.is_shown(), "Build makes way for the answer")
	await picture("ann", "build")
	check(answers("cat").words() == "", "only the host is asked to build")
	await touch_pill("ann")
	await until(func() -> bool: return button("ann", "Sandcastle") != null, "Ann can choose")
	await press("ann", "Not now")
	await fresh()
	phones.ann.sim.mark_seen("deeper")
	await until(func() -> bool: return phones.ann.main.build.is_shown() or not Groundwork.is_known(phones.ann.sim), "and comes back after it")
	await says("cat", "Can I help?")
	await offered("ben", "Yes, please")
	await touch_pill("ben")
	await until(func() -> bool: return company("cat").is_speaking("ben") and company("cat").people.ben.words.text == "Yes, please", "Ben says so")
	await fresh()
	await says("cat", "Thank you")
	await offered("ben", "You're welcome")
	await fresh()
	await says("cat", "I have to go soon")
	await offered("ben", "Wave goodbye")
	await fresh()
	for quiet: String in ["I'm just resting", "It's lovely here", "Come and look at this"]:
		await says("dee", quiet)
	await wait(0.5)
	check(answers("ann").words() == "", "resting asks for nothing, nor does pointing at nothing")


func sits() -> void:
	await fresh()
	await says("cat", "Shall we sit down?")
	await offered("ben", "Sit with Teal")
	await touch_pill("ben")
	await until(func() -> bool: return phones.ben.main.person.action in Company.SITS, "Ben sits down")
	await until(func() -> bool: return company("ann").people.ben.person.action in Company.SITS, "and Ann sees it")
	check(company("ben").body("cat").global_position.distance_to(phones.ben.main.person.global_position) < 2.6, "beside Cat")
	await picture("cat", "sitting")
	phones.ben.main.walker.stop()


func cooks() -> void:
	await fresh()
	var ann: Node = phones.ann.main
	await says("cat", "Shall we cook something?")
	await wait(0.6)
	check(answers("ann").words() == "", "there is nothing to go to without a fire")
	var fire := put("fire_ring")
	if ann.sim.is_on(fire):
		ann.sim.switch(fire)
	await wait(1.5)
	await says("cat", "Shall we cook something?")
	await offered("ann", "To the fire")
	await wait(0.4)
	check(answers("ben").words() == "", "a cold fire is only for the host")
	await touch_pill("ann")
	await until(func() -> bool: return ann.sim.is_on(fire), "Ann lights it")
	await until(func() -> bool: return not answers("ben")._fire().is_empty(), "Ben sees it lit")
	ann.hud.close()
	await says("cat", "Shall we cook something?")
	await offered("ben", "To the fire")
	phones.ben.sim.state.bag.gifts["ginger"] = 2
	await touch_pill("ben")
	await until(func() -> bool: return phones.ben.main.hud.cloth.open and phones.ben.main.satchel.mode == "pot", "Ben is at the pot")
	check(not answers("ben")._cloth.visible or answers("ben")._cloth.modulate.a < 0.9, "nothing lies on the open satchel")
	phones.ben.main.hud.cloth.open = false


func sets_out() -> void:
	await fresh()
	phones.ann.main.together.start_building("sandcastle")
	for who: String in ["ann", "ben", "dee"]:
		await offered(who, "Lend a hand")
	await picture("ben", "lend")
	await touch_pill("dee")
	await until(func() -> bool: return phones.dee.main.person.action in Answers.WORKS, "Dee sets to work")
	phones.ann.main.together._set_site({})
	phones.ann.main.together.party.tell("site", {})
	await until(func() -> bool: return answers("ben").words() == "", "with nothing to build, nobody is asked")
	phones.dee.main.walker.stop()


func untouched() -> void:
	await fresh()
	await says("ben", "Hello!")
	await offered("ann", "Wave back")
	var at: Vector2i = phones.ann.main.walker.tile
	var sent := [told_of("gesture"), told_of("say")]
	await wait(13.5)
	check(answers("ann").words() == "" and not answers("ann")._cloth.visible, "an untouched answer goes by itself")
	check(sent == [told_of("gesture"), told_of("say")] and phones.ann.main.walker.tile == at, "and nothing comes of it")


func covered() -> void:
	await fresh()
	await press_words("ann")
	await says("ben", "Clap")
	await wait(6.0)
	check(answers("ann").words() == "Clap too" and not answers("ann")._cloth.visible, "it waits under a page")
	phones.ann.main.hud.close()
	await offered("ann", "Clap too")
	# Something else comes in while the finger is down.
	var cloth := answers("ann")._cloth
	touch("ann", cloth.position + cloth.size * 0.5, true)
	answers("ann").offer("ben", "Something else", func() -> void: check(false, "a touch never does what it wasn't meant for"))
	await wait(0.1)
	touch("ann", cloth.position + cloth.size * 0.5, false)
	await wait(0.1)
	check(answers("ann").words() == "Something else" and phones.ann.main.person.gesture == "", "a change under the finger does nothing")
	answers("ann").offer("ben", "An invitation", func() -> void: pass, 12.0, true)
	answers("ann").offer("ben", "A greeting", func() -> void: pass)
	check(answers("ann").words() == "An invitation", "a greeting doesn't push out an invitation")
	answers("ann").offer("ben", "Another", func() -> void: pass, 60.0, true)
	check(answers("ann").words() == "Another", "but a newer one does")
	await wait(14.0)
	check(answers("ann").words() == "Another", "and one asked to stay a minute stays")
	answers("ann").offer("nobody", "Lost", func() -> void: pass, 12.0, true)
	check(answers("ann").words() == "Another", "nothing is offered about somebody who isn't here")


func rubbish() -> void:
	await fresh()
	var party: Party = phones.dee.main.together.party
	for odd: Variant in [null, 7, -1.5, "you", "me", "dee", "cat", [], ["you"], {"id": "wave"}, "x".repeat(500), true]:
		party.tell("gesture", {"id": odd, "with": odd})
		party.tell("gesture", {"id": "dance", "with": odd})
		party.tell("say", {"id": odd})
		party.tell("hand", {"do": odd})
		party.tell("hand", {"do": "offer", "with": odd})
		party.tell("site", {"id": odd, "tile": odd})
	await wait(1.5)
	for who: String in ["ann", "ben", "cat"]:
		check(answers(who).words() in ["", "Dance too", "Take Hazel's hand"], "%s is only ever offered our own words, not \"%s\"" % [who, answers(who).words()])
		check(phones[who].main.together.site.is_empty(), "and nothing is set out by a guest")
	check(phones.ann.main.person.gesture == "", "nobody can make Ann dance")


## Every answer, with the longest names, at each size of words.
func fits_in() -> void:
	await fresh()
	var was := Paper.text
	var ann := answers("ann")
	var hud: Hud = phones.ann.main.hud
	var button: Control = phones.ann.main.together._button
	for left: bool in [false, true]:
		if left:
			phones.ann.main._on_settings("hand")
			hud.close()
			await wait(0.6)
		check(not Rect2(button.position, button.size).intersects(Rect2(hud.satchel.position, hud.satchel.size)) and Rect2(0, 0, 390, 844).encloses(Rect2(button.position, button.size)), "the speech button isn't behind the satchel")
		for size: float in Paper.SIZES:
			Paper.text = size
			for key: String in Friends._data.answers:
				for name: Array in Friends.names():
					ann._pill = {}
					ann.offer("ben", Friends.say_in("answers", key, {"name": "the other " + name[1]}), func() -> void: pass)
					var box := Rect2(ann._cloth.position, ann._cloth.size)
					var what := "\"%s\" at %.2f" % [ann.words(), size]
					check(ann._wide() <= box.size.x - 20.0 and ann._lines.size() * ann._letters * 1.1 <= box.size.y - 16.0, what + " is inside the cloth")
					check(not box.intersects(Rect2(button.position, button.size).grow(10)) and not box.intersects(Rect2(hud.satchel.position, hud.satchel.size).grow(8)), what + " leaves the buttons clear")
					check(box.position.y > 844.0 - hud._safe.y - 99.0 and box.end.y < 840.0, "%s is under the messages (%s)" % [what, box])
					check(ann._letters >= Paper.pt(16.5), "%s is large enough to read (%d)" % [what, ann._letters])
	ann._pill = {}
	ann.offer("ben", "Wave back", func() -> void: pass)
	await press_words("ann")
	check(button("ann", "Wave") != null, "with the satchel at the left, the words still open")
	await picture("ann", "left_words")
	hud.close()
	await wait(0.4)
	await picture("ann", "left")
	phones.ann.main._on_settings("hand")
	hud.close()
	await wait(0.6)
	check(ann._cloth.position.x < hud.satchel.position.x and ann._cloth.size.x > 60.0, "and the strip moves over with it")
	hud.say("Fern, Pip and Teal are building a little something together. Give them a hand whenever you like.", 8.0)
	await wait(0.8)
	ann._pill = {}
	ann.offer("ben", "Take the other Skipper's hand", func() -> void: pass)
	hud.resize_words()
	await picture("ann", "largest")
	Paper.text = was
	hud.resize_words()
	hud.hush()


func leaving() -> void:
	await fresh()
	await says("dee", "Hello!")
	await offered("cat", "Wave back")
	phones.dee.main.together.go_home()
	await until(func() -> bool: return answers("cat").words() == "", "when Dee goes, so do the words")
	check(answers("dee").words() == "" and not answers("dee")._cloth.visible, "and hers")
	# The host is down at the beach.
	phones.cat.main.together.company.people.ann.place = Together.BEACH
	await says("ben", "Hello!")
	await offered("cat", "Wave back")
	answers("cat")._pill = {}
	answers("cat").offer("ann", "Wave to Fern", func() -> void: pass)
	check(answers("cat").words() == "", "nobody at the beach can be answered")
	phones.cat.main.together.company.people.ann.place = 0
	await says("ben", "Hello!")
	await offered("ann", "Wave back")
	phones.ann.main.together.goodnight()
	await wait(0.2)
	for who: String in ["ann", "ben", "cat"]:
		await until(func() -> bool: return answers(who).words() == "" and not answers(who)._cloth.visible, "nothing waits when the visit is over")
	await until(func() -> bool: return phones.ben.main.mode == phones.ben.main.Mode.HOME and phones.cat.main.mode == phones.cat.main.Mode.HOME, "everybody is home")
