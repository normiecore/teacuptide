extends "res://tests/together_test.gd"
## Friends who write to each other: who can, who is read, what stays out, and that it is forgotten.
##   scripts/test.py chat


func _initialize() -> void:
	Chat.switched_on = true
	wire.children = ["dee"]
	await set_up(["ann", "ben", "cat", "dee"])
	await play([off_at_first, turning_on, writing, emotes, name_stays_clear, phrases_too, wrong, away_a_while, a_child, not_read, at_the_front, nonsense, off_again, forgotten])
	finish("Chat test")


func chat(who: String) -> Chat:
	return phones[who].main.together.chat


## The page of all phrases, also from the line to write in.
func press_words(who: String) -> void:
	await speech_button(who)
	if field(who):
		await to_phrases(who)



## The phrases lie under the emotes, on the one page.
func to_phrases(who: String) -> void:
	await press_small(who, "Emotes")


## Whether it lies where it can be touched, and not further down a list that slides.
func in_sight(b: Control) -> bool:
	var p := b.get_parent()
	while p != null and not p is ScrollContainer:
		p = p.get_parent()
	return p == null or (p as Control).get_global_rect().grow(1.0).encloses(b.get_global_rect())


func field(who: String) -> LineEdit:
	var all: Array = phones[who].main.hud.find_children("*", "LineEdit", true, false).filter(func(l: Node) -> bool: return not l.is_queued_for_deletion())
	return all[-1] if not all.is_empty() else null


func speech_button(who: String) -> void:
	await calm(who)
	var t: Together = phones[who].main.together
	await until(func() -> bool: return t._button.modulate.a > 0.9, "the speech button shows")
	await tap_at(who, t._button.position + t._button.size * 0.5)
	await wait(0.4)


## The keyboard a phone would show, as much of the screen as on an iPhone.
func with_keys(who: String) -> void:
	phones[who].main.hud.keyboard = func() -> float: return 291.0 if is_instance_valid(field(who)) and field(who).has_focus() else 0.0


func type(who: String, text: String) -> void:
	if field(who) == null:
		check(false, who + " has nowhere to type: %s" % [buttons(who).map(func(b: Button) -> String: return b.text)])
		return
	field(who).text = text
	field(who).text_changed.emit(text)
	await press(who, "Say")


func sees(who: String, from: String, text: String) -> bool:
	return company(who).is_speaking(from) and company(who).people[from].words.text == text


func sent(text: String) -> int:
	return wire.log.filter(func(t: String) -> bool: return text in t).size()


func off_at_first() -> void:
	await gather(["ben", "cat"])
	for who: String in ["ann", "ben", "cat"]:
		with_keys(who)
	await speech_button("ben")
	check(field("ben") == null and button("ben", "Write to each other") != null, "phrases come first, and writing is offered")
	await picture("ben", "off")
	await fits("ben", "the phrases and emotes")
	check(small("ben", "Wave") != null and button("ben", "It's lovely here") != null, "with the emotes over them, on one page")
	check(chat("ben").write("hello there") == "nobody" and sent("hello there") == 0, "nothing can be written yet")
	await press("ben", "Write to each other")
	await picture("ben", "ask")
	await fits("ben", "the question")
	await press("ben", "Not now")
	check(not chat("ben").is_turned_on(), "no is no")


func turning_on() -> void:
	await speech_button("ben")
	await press("ben", "Write to each other")
	await press("ben", "Turn it on")
	check(not chat("ben").is_turned_on() and button("ben", "I agree") != null, "the rules come first")
	await picture("ben", "rules")
	await fits("ben", "the rules")
	await press("ben", "Keep writing off")
	check(not chat("ben").is_turned_on(), "without a yes to them it stays off")
	await speech_button("ben")
	await press("ben", "Write to each other")
	await press("ben", "Turn it on")
	await press("ben", "I agree")
	check(phones.ben.main.hud.toast_text().contains("once"), "Ben hears that it takes two: " + phones.ben.main.hud.toast_text())
	check(field("ben") == null, "and has nowhere to write yet")
	await until(func() -> bool: return phones.ann.main.hud.toast_text().contains("Pip can write"), "Ann hears that he can: " + phones.ann.main.hud.toast_text())
	await speech_button("ann")
	await press("ann", "Write to each other")
	await press("ann", "Turn it on")
	await press("ann", "I agree")
	await until(func() -> bool: return field("ann") != null, "Ann can write at once")
	await until(func() -> bool: return chat("ben").can_write(), "and so can Ben")


func writing() -> void:
	await wait(0.6)
	check(field("ann").has_focus(), "the keyboard is up")
	await fits("ann", "the line to write in")
	await type("ann", "Is that hat new?")
	await until(func() -> bool: return sees("ben", "ann", "Is that hat new?"), "Ben reads it over her head")
	check(sees("cat", "ann", "Is that hat new?") == false and wire.log.filter(func(t: String) -> bool: return "hat new" in t).size() == 1, "it went to Ben and to nobody else")
	check(company("ann").is_speaking("me") and field("ann") != null and field("ann").text == "" and field("ann").has_focus(), "she can go on writing")
	check(chat("ann")._note.text.contains("Only Pip"), "and knows that only Ben reads her: " + chat("ann")._note.text)
	await picture("ann", "wrote")
	check(phones.ben.main.together.answers.words() == "Answer Fern", "Ben can answer with one touch: " + phones.ben.main.together.answers.words())
	await picture("ben", "read")
	await speech_button("ben")
	await wait(0.6)
	var body: Vector2 = on_screen("ben", phones.ben.main.person.global_position + Vector3(0, 0.6, 0))
	check(body.y < phones.ben.main.hud._sheet.get_global_rect().position.y, "Ben stays in view over it: %s" % body)
	await type("ben", "I made it yesterday, out of the blue wool we found at the river. Would you like one like it?")
	await until(func() -> bool: return sees("ann", "ben", "I made it yesterday, out of the blue wool we found at the river. Would you like one like it?"), "a long line arrives whole")
	await picture("ann", "long")
	await fits("ann", "a long line")


## They take the keyboard's place as pictures, and it comes back once one is done.
func emotes() -> void:
	var ids := Friends.gestures().map(func(g: Array) -> String: return g[0])
	check(ids.all(func(id: String) -> bool: return EmoteIcons.POSES.has(id)) and EmoteIcons.POSES.size() == ids.size(), "each has a picture")
	field("ben").text_changed.emit("half a")
	for what: String in ["Dance", "Clap"]:
		await press_small("ben", "Emotes")
		check(field("ben") == null and small("ben", "Stretch") != null, "they come up, and the keyboard goes")
		check(button("ben", "half a") != null, "what was begun is still on show")
		check(ids.size() == buttons("ben").filter(func(b: Button) -> bool: return b.text == "" and b.get_meta("says", "") in Friends.gestures().map(func(g: Array) -> String: return g[1])).size(), "all of them, without words")
		await fits("ben", "the emotes")
		for b: Button in buttons("ben").filter(in_sight):
			check(Rect2(0, 0, 390, 844).encloses(b.get_global_rect()) and b.size.x >= 44.0 and b.size.y >= 44.0, "%s can be touched: %s" % [b.get_meta("says", b.text), b.get_global_rect()])
		var top: float = phones.ben.main.hud._sheet.get_global_rect().position.y
		var body: Vector2 = on_screen("ben", phones.ben.main.person.global_position + Vector3(0, 0.6, 0))
		check(body.y < top and body.y > 70.0, "Ben is in view: %s over %s" % [body, top])
		if what == "Dance":
			await picture("ben", "emotes")
		await press_small("ben", what)
		check(phones.ben.main.person.gesture == what.to_lower(), "Ben does it: %s" % phones.ben.main.person.gesture)
		check(field("ben") == null, "and is seen doing it first")
		await until(func() -> bool: return company("ann").people.ben.person.gesture == what.to_lower(), "and Ann sees it")
		await until(func() -> bool: return field("ben") != null and field("ben").has_focus(), "then the keyboard comes back", 4.0)
		check(field("ben").text == "half a" and field("ben").caret_column == 6, "with what was begun")
	await press_small("ben", "Emotes")
	await press_small("ben", "Bow")
	phones.ben.main.hud.close()
	await wait(3.0)
	check(field("ben") == null, "it doesn't come back once the player has put it all away")
	await speech_button("ben")
	chat("ben").draft = ""


## At the top of the screen there is no room over the name.
func name_stays_clear() -> void:
	var c: Company = company("ben")
	var g: Company.Guest = c.people.ann
	var main: Node = phones.ben.main
	main.hud.close()
	await until(func() -> bool: return chat("ann").write("ahhhhhh") == "", "Ann writes")
	await until(func() -> bool: return sees("ben", "ann", "ahhhhhh") and g.words.visible, "Ben sees it")
	var safe: Vector2 = main.hud._safe
	for down: float in [0.0, 60.0, 120.0]:  # As if the screen began lower, until the head is close under its edge.
		main.hud._safe.x = main.view.unproject_position(g.person.global_transform * Vector3(0, 1.72, 0)).y - 100.0 + down * 0.5
		c._place_words()
		check(not Rect2(g.words.position, g.words.size + Vector2(0, Company.TAIL - 3.0)).intersects(Rect2(g.name.position + Vector2(0, 5), g.name.size - Vector2(0, 10))), "the bubble and its tail leave the name alone, %s: %s %s" % [down, g.words.get_rect(), g.name.get_rect()])
	main.hud._safe = safe
	await speech_button("ben")


func phrases_too() -> void:
	await to_phrases("ben")
	check(field("ben") == null and small("ben", "Wave") != null and button("ben", "It's lovely here") != null and button("ben", "Goodnight, sleep well") != null, "the phrases take the keyboard's place, all of them, under the emotes")
	var high: float = phones.ben.main.hud._sheet.get_global_rect().position.y
	await wait(0.4)
	await picture("ben", "phrases")
	await fits("ben", "the phrases")
	await press("ben", "It's lovely here")
	for who: String in ["ann", "cat"]:
		await until(func() -> bool: return sees(who, "ben", "It's lovely here"), "a phrase reaches everybody")
	await speech_button("ben")
	field("ben").text_changed.emit("half a")
	await to_phrases("ben")
	await press_small("ben", "Keyboard")
	await wait(0.3)
	var top: float = phones.ben.main.hud._sheet.get_global_rect().position.y
	check(absf(top - high) < 12.0, "the keyboard and what takes its place are one height: %s, %s" % [top, high])
	check(field("ben") != null and field("ben").text == "half a", "what was begun is still there")
	chat("ben").draft = ""
	phones.ben.main.hud.close()


func small(who: String, says: String) -> Button:
	for b: Button in buttons(who):
		if b.get_meta("says", "") == says:
			return b
	return null


func press_small(who: String, says: String) -> void:
	await wait(0.4)
	var b := small(who, says)
	check(b != null, "%s has no small button %s" % [who, says])
	if b:
		await tap_at(who, b.get_global_rect().get_center())
		await wait(0.4)


func wrong() -> void:
	await speech_button("ben")
	await type("ben", "call 0412 345 678")
	check(sent("0412 345") == 0 and chat("ben")._note.text.contains("can't be sent"), "a phone number stays on the phone")
	check(field("ben").text == "call 0412 345 678", "and can be mended")
	await picture("ben", "unfit")
	await fits("ben", "why not")
	chat("ben").draft = ""
	phones.ben.main.hud.close()
	phones.ben.main.together.party.tell("line", {"t": "see example.com"}, "ann")
	await wait(1.0)
	check(not company("ann").is_speaking("ben") or company("ann").people.ben.words.text != "see example.com", "a changed game can't show one either")


func away_a_while() -> void:
	await sleep("ann", true)
	await until(func() -> bool: return phones.ben.main.together.party.is_away("ann") or phones.ben.main.together.party.has_slipped("ann"), "Ann has put her phone away")
	check(chat("ben").readers().is_empty() and chat("ben").write("are you there") == "nobody" and sent("are you there") == 0, "nothing piles up for her")
	await sleep("ann", false)
	await until(func() -> bool: return chat("ben").readers() == ["ann"], "and she reads again once she is back")


func a_child() -> void:
	phones.dee.main.together.visit(phones.ann.main.together.door.code)
	await until(func() -> bool: return phones.dee.main.mode == phones.dee.main.Mode.VISITING and company("ann").people.size() == 3, "Dee comes too", 40.0)
	await wait(2.0)
	phones.dee.sim.state.friends.writes = true
	phones.dee.main.together.chat.agree()
	check(not chat("dee").is_allowed() and not chat("dee").is_turned_on(), "Apple doesn't let her write, whatever her home says")
	await speech_button("dee")
	check(field("dee") == null and button("dee", "Write to each other") == null, "nothing speaks of it")
	check(button("dee", "Turn writing off") == null, "there neither")
	phones.dee.main.hud.close()
	check("dee" not in chat("ann").readers(), "and nobody writes to her")
	chat("ann")._about_line({"id": "gone", "name": "Kit", "text": "Hm"})
	await press("ann", "Only stop reading Kit")
	check(chat("ann").is_unread("gone"), "somebody who has left can be stopped as well")
	phones.ann.main.together.party.tell("line", {"t": "psst"}, "dee")
	await wait(1.0)
	check(not company("dee").is_speaking("ann"), "nor is she shown it")


## What was written on this visit lies folded over the line to write in, and is nowhere else.
func folded() -> void:
	await speech_button("ben")
	var note: Label = chat("ben")._note
	check(note.text == "Fern: One more for the list", "her line lies over the field at first: %s" % note.text)
	await until(func() -> bool: return not chat("ben")._note.text.begins_with("Fern:"), "and makes room again after a few seconds", 12.0)
	note = chat("ben")._note
	await tap_at("ben", note.get_global_rect().get_center())
	await wait(0.5)
	check(chat("ben")._unfolded and button("ben", "Fern: One more for the list") != null and field("ben") != null, "a touch unfolds the last lines, with the field still there")
	await picture("ben", "unfolded")
	await fits("ben", "the last lines")
	var body: Vector2 = on_screen("ben", phones.ben.main.person.global_position + Vector3(0, 0.6, 0))
	check(body.y > 70.0, "Ben is still in view: %s" % body)
	await tap_at("ben", chat("ben")._note.get_global_rect().get_center())
	await wait(0.5)
	check(not chat("ben")._unfolded and button("ben", "Fern: One more for the list") == null, "and another folds them away")
	check(not JSON.stringify(phones.ben.sim.state).contains("One more for the list"), "none of it is in the home")
	phones.ben.main.hud.close()


func not_read() -> void:
	await until(func() -> bool: return chat("ann").write("One more for the list") == "", "Ann writes")
	await until(func() -> bool: return sees("ben", "ann", "One more for the list"), "Ben reads")
	await folded()
	await press_words("ben")
	await press("ben", "What was said")
	await picture("ben", "said")
	await fits("ben", "what was said")
	await press("ben", "Fern: One more for the list")
	await picture("ben", "report")
	await fits("ben", "reporting")
	await press("ben", "Only stop reading Fern")
	await until(func() -> bool: return "ben" not in chat("ann").readers(), "Ann no longer writes to him, and isn't told why")
	check(not JSON.stringify(phones.ben.sim.state.friends).contains("\"ann\""), "what Ben's home keeps doesn't say who")
	phones.ann.main.together.party.tell("line", {"t": "psst"}, "ben")
	await wait(1.0)
	check(not company("ben").is_speaking("ann") or company("ben").people.ann.words.text != "psst", "a changed game can't get through")
	await press_words("ben")
	await press("ben", "Read Fern again")
	await until(func() -> bool: return "ben" in chat("ann").readers(), "until he wants to read her again")


## Somebody who stands where the keyboard comes.
func at_the_front() -> void:
	var main: Node = phones.ben.main
	var to: Vector2i = main.free_tile_near(Vector2i(2, 0))
	for y in 6:
		for t: Vector2i in [Vector2i(2, y), Vector2i(3, y), Vector2i(1, y)]:
			if on_screen("ben", main.here_home().tile_middle(t)).y > on_screen("ben", main.here_home().tile_middle(to)).y and main.free_tile_near(t) == t:
				to = t
	main.walker.go([to] as Array[Vector2i], false)
	await wait(4.0)
	await speech_button("ben")
	await wait(1.5)
	var top: float = main.hud._sheet.get_global_rect().position.y
	var body: Vector2 = on_screen("ben", main.person.global_position + Vector3(0, 0.6, 0))
	check(body.y < top, "Ben at the front stays in view: %s over %s" % [body, top])
	await picture("ben", "front")
	main.hud.close()


func nonsense() -> void:
	var party: Party = phones.ben.main.together.party
	for with: Dictionary in [{}, {"t": 7}, {"t": null}, {"t": []}, {"t": ""}, {"t": "x".repeat(3000)}, {"t": "[b]hi[/b] {name} %s"}]:
		party.tell("line", with, "ann")
	for with: Dictionary in [{}, {"on": "yes"}, {"on": []}, {"on": true, "a": {}}]:
		party.tell("writes", with, "ann")
	for i in 60:
		party.tell("line", {"t": "again %d" % i}, "ann")
	await wait(3.0)
	check(chat("ann").lines.size() <= Chat.MOST_LINES and chat("ann").lines.all(func(l: Dictionary) -> bool: return l.text.length() <= FitName.LINE), "lines have an end, and so has the list")
	check(chat("ann").lines.filter(func(l: Dictionary) -> bool: return l.text.begins_with("again")).size() < 15, "nobody can flood a phone")
	chat("ben")._tell("ann")
	await until(func() -> bool: return "ben" in chat("ann").readers(), "and they still write to each other")


func off_again() -> void:
	phones.ann.main.hud.close()
	await press_words("ben")
	await press("ben", "Turn writing off")
	await until(func() -> bool: return not chat("ann").can_write(), "Ann has nobody to write to")
	await speech_button("ann")
	check(field("ann") == null and small("ann", "Wave") != null and button("ann", "It's lovely here") != null, "so phrases come first again")
	phones.ann.main.hud.close()
	chat("ben").turn(true)
	await until(func() -> bool: return chat("ann").can_write(), "until he turns it on again")


func forgotten() -> void:
	check(not chat("ann").lines.is_empty(), "there is something to forget")
	phones.ann.main.save()
	for who: String in ["ann", "ben"]:
		var kept := JSON.stringify(phones[who].sim.state)
		for text: String in ["hat new", "blue wool", "One more for the list", "again 1"]:
			check(not text in kept, "a home never keeps what was written")
	phones.ann.main.together.goodnight()
	await until(func() -> bool: return phones.ben.main.mode == phones.ben.main.Mode.HOME, "everybody goes home", 40.0)
	await wait(2.0)
	for who: String in ["ann", "ben"]:
		check(chat(who).lines.is_empty() and chat(who).draft == "" and chat(who).writers().is_empty(), "and it is forgotten")
	check(chat("ben").is_turned_on(), "Ben needn't turn it on again")
