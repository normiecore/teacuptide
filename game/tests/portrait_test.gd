extends "res://tests/together_test.gd"
## A picture of everybody. Ben takes it, some step in, and each of them keeps a copy of their own.
##   scripts/test.py portrait
## With a folder and a display it also writes the pictures themselves, and a card made of one.


func _initialize() -> void:
	await set_up(["ann", "ben", "cat", "dee"])
	await play([alone, framing, taking, sending, by_host, nonsense, line_slips, walking_off, caught, last_minute, on_the_beach, ending])
	finish("Portrait test")


func cards(who: String) -> Postcards:
	return phones[who].main.postcards


func part(who: String) -> Portrait:
	return phones[who].main.together.portrait


## What the line under a picture taken now would be.
func under(who: String) -> String:
	return cards(who).under(cards(who).lens_of(cards(who).camera.window()))


## Everything this phone has kept.
func kept(who: String) -> Array:
	return phones[who].main.pictures.all()


func page_of(who: String) -> PicturesPage:
	return phones[who].main.crabs.book as PicturesPage


## What the words by the satchel offer.
func asked(who: String) -> String:
	return phones[who].main.together.answers.words()


func answer(who: String) -> void:
	var answers: Answers = phones[who].main.together.answers
	await until(func() -> bool: return answers._cloth.visible and answers._shown > 0.9, "the words can be touched by " + who)
	await tap_at(who, answers._cloth.position + answers._cloth.size * 0.5)


## Whether a person on one phone looks to where the camera is.
func faces(who: String, other: String, eye: Vector3) -> bool:
	var person: PersonModel = company(who).body(other) if other != who else phones[who].main.person
	var d := eye - person.position
	return absf(angle_difference(person.rotation.y, atan2(d.x, d.z))) < 0.35


func open_postcard(who: String) -> void:
	await open_satchel(who)
	var cloth: Cloth = phones[who].main.hud.cloth
	var i := cloth.pages.find_custom(func(p: Dictionary) -> bool: return p.id == "postcard")
	check(i >= 0, who + " has the camera in the satchel")
	await tap_at(who, cloth.middle_of_page(i))
	await until(func() -> bool: return cards(who).framing, who + " looks through the camera")


func write_card(who: String, name: String) -> void:
	if pictures == "":
		return
	if cards(who).page == null:
		DirAccess.copy_absolute(phones[who].main.pictures.path_of(kept(who)[0]), "%s/picture_%s.jpg" % [pictures, name])
		return
	var card: Image = await cards(who).page.compose()
	card.save_png("%s/card_%s.png" % [pictures, name])


# --- What happens -------------------------------------------------------------------------------------------------


func alone() -> void:
	for who: String in phones:
		phones[who].main.sim.mark_seen("made")
	cards("ann").open()
	check("\n" not in under("ann"), "alone, a picture says where and when: " + under("ann"))
	cards("ann").close()
	await gather(["ben", "cat", "dee"])


func framing() -> void:
	await open_postcard("ben")
	await wait(0.5)
	check(not phones.ben.main.hud._dial_on, "there is no dial at a friend's")
	check(cards("ben").camera.hint().contains("Everybody"), "it says that everybody gets a copy")
	await until(func() -> bool: return ["ann", "cat", "dee"].all(func(who: String) -> bool: return asked(who) == "Get in the picture"), "everybody else is asked in")
	check(phones.ann.main.hud.toast_text().contains("keep a picture"), "Ann hears once that friends can keep one: " + phones.ann.main.hud.toast_text())
	await picture("ann", "asked")
	await press_words("cat")
	await fits("cat", "the page of words")
	await picture("cat", "words")
	await press("cat", "Get in the picture")
	await answer("ann")
	var spot := func(who: String) -> Vector2i: return company(who).tile_of("me")
	await until(func() -> bool: return ["ann", "cat"].all(func(who: String) -> bool: return not phones[who].main.walker.is_walking()), "they walk over")
	await wait(1.0)
	for who: String in ["ann", "cat"]:
		var gap: Vector2i = (spot.call(who) - spot.call("ben")).abs()
		check(maxi(gap.x, gap.y) in [1, 2, 3, 4], "%s stands by Ben, not on him: %s and %s" % [who, spot.call(who), spot.call("ben")])
	check(spot.call("ann") != spot.call("cat"), "each has a tile of their own")
	var eye: Vector3 = part("ben")._eye()
	for who: String in phones:  # Ben has it before his eyes, so he looks where it looks.
		for other: String in ["ann", "cat"]:
			await until(func() -> bool: return faces(who, other, eye), "on %s's phone, %s looks at the camera" % [who, other], 5.0)
	for who: String in ["ben", "dee", "ann"]:
		check(company(who).body("cat").gesture == "wave", "Cat waves on %s's phone" % who)
	for who: String in ["ann", "cat"]:
		var seen := Portrait._across(cards("ben").lens_of(cards("ben").camera.window()), company("ben").body(who).global_transform * Portrait.HEAD)
		check(Rect2(0, 0, 1, 1).has_point(seen), "%s stands where Ben sees them: %s" % [who, seen])
	check(not phones.ben.main.person.visible and not under("ben").contains("Pip"), "Ben isn't in what he sees: " + under("ben"))
	await frame("ben", ["ann", "cat"])
	var turned := absf(angle_difference(phones.ann.main.here_home().global_rotation.y, phones.ben.main.here_home().global_rotation.y))
	check(turned < 0.04, "the same coast lies behind the garden on both phones: %.2f" % turned)
	eye = part("ben")._eye()
	for other: String in ["ann", "cat"]:
		await until(func() -> bool: return faces("dee", other, eye), "%s turns when the camera goes round" % other, 6.0)


## The camera goes to the front of whoever holds it, and further back and round them until all of these are in the picture, them too.
func frame(who: String, them: Array) -> void:
	if not cards(who).eyes.before:
		await press(who, "Get in the picture")
	var eyes: OwnEyes = cards(who).eyes
	eyes.far = 3.5
	for i in 20:
		await wait(0.6)
		var lens: Dictionary = cards(who).lens_of(cards(who).camera.window())
		var least := 1.0
		for other: String in them + [who]:
			var body: PersonModel = phones[who].main.person if other == who else company(who).body(other)
			for high: float in [0.1, 1.5]:
				var at: Vector2 = Portrait._across(lens, body.global_transform * Vector3(0, high, 0))
				least = minf(least, minf(minf(at.x, 1.0 - at.x), minf(at.y, 1.0 - at.y)))
		if least > 0.04:
			return
		eyes.far = minf(eyes.far * 1.12, OwnEyes.FURTHEST)
		if eyes.far == OwnEyes.FURTHEST:
			eyes._yaw += 0.4


func taking() -> void:
	await wait(1.5)
	await until(func() -> bool: return under("ben").contains("Teal"), "the names of whoever is in it are under it")
	await picture("ben", "framing")
	await fits("ben", "framing in company")
	var dee: PersonModel = company("ben").body("dee")
	var seen: bool = Rect2(0, 0, 1, 1).has_point(Portrait._across(cards("ben").lens_of(cards("ben").camera.window()), dee.global_transform * Portrait.HEAD))
	await press("ben", "Take the picture")
	await until(func() -> bool: return kept("ben").size() == 1, "it is taken, and kept")
	check(cards("ben").framing, "and the camera is still up for another")
	for who: String in ["ann", "cat"]:
		await until(func() -> bool: return asked(who) == "See the picture", who + " can see it")
	await wait(1.0)
	check(kept("dee").size() == int(seen), "Dee, who did not step in, has one only if she is in it all the same (%s)" % seen)
	var names: String = kept("ben")[0].under
	for name: String in ["Fern", "Pip", "Teal"]:
		check(names.contains(name), "%s is named under it: %s" % [name, names])
	check(names.ends_with("\n" + Postcards._date(kept("ben")[0].t)), "and the day: " + names)
	check(kept("ben")[0].with.has("Fern") and kept("ben")[0].with.has("Teal") and not kept("ben")[0].with.has("Pip") and kept("ben")[0].home == "Fern", "and who the others are, and whose home it is: %s" % [kept("ben")[0]])
	for who: String in ["ann", "cat"]:
		check(kept(who).size() == 1 and kept(who)[0].under == names, "%s has kept a copy already: %s" % [who, kept(who)])
	await wait(1.0)
	await picture("ben", "taken")
	await write_card("ben", "ben")
	if OS.has_environment("MORE"):  # A page with a few on it, to look at. What is counted after this no longer fits.
		for by: float in [0.5, 0.6, -2.0]:
			phones.ben.main.view.turn += by
			await wait(2.0)
			await press("ben", "Take the picture")
			await wait(3.0)
	await press("ben", "Pictures")
	await wait(0.6)
	check(page_of("ben") != null and button("ben", "With friends") != null, "all of them are behind the corner")
	await press("ben", "With friends")
	await wait(0.4)
	await picture("ben", "with_friends")
	await fits("ben", "pictures with friends")
	await press("ben", "Back")
	await until(func() -> bool: return cards("ben").framing, "and Back is the camera again")
	await press("ben", "Close")
	await until(func() -> bool: return part("cat")._in == "" and not part("cat")._eyes.has("ben"), "nobody poses any longer")
	await wait(0.6)
	check(phones.ben.main.mode == phones.ben.main.Mode.VISITING and not cards("ben").is_open() and phones.ben.main.hud.satchel_shown(), "and Ben is back in Ann's garden")
	check(not phones.ben.main.hud._dial_on, "still without a dial")


func sending() -> void:
	phones.ann.main.sim.state.postcards = {"paper": "waves", "told": []}
	await press_words("ann")  # By the satchel she may be asked into the next one by now.
	await press("ann", "See the picture")
	await wait(1.0)
	check(page_of("ann") != null and not cards("ann").is_open(), "Ann sees her copy, large")
	await picture("ann", "own_copy")
	await fits("ann", "her own copy")
	await press("ann", "Send or save")
	check("share" in phones.ann.apple.asked, "she can send it as it is")
	phones.ann.apple.asked.clear()
	await press("ann", "Make a card")
	await wait(0.6)
	check(cards("ann").is_open() and cards("ann").page.design.paper == "waves", "Ann's card is on the paper she used last")
	check(cards("ann").page.design.items[0].text.contains("Pip"), "and has the names: " + cards("ann").page.design.items[0].text)
	await picture("ann", "own_card")
	await fits("ann", "her own card")
	await write_card("ann", "ann")
	await press("ann", "Keep")
	await wait(0.4)
	await press("ann", "Send or save")
	check("share" in phones.ann.apple.asked, "she can send that, too")
	await press("ann", "Back")
	await press("ann", "Back")
	await press("ann", "Close")
	check(phones.ann.main.hud._dial_on and not cards("ann").is_open(), "and has her garden and her dial back")
	await wait(5.0)
	await press_words("cat")  # The words by the satchel may have gone by now.
	await press("cat", "See the picture")
	await press("cat", "Make a card")
	await wait(0.4)
	await tap_at("cat", cards("cat").page.find_child("waves", true, false).get_global_rect().get_center())
	await wait(0.6)
	check(cards("cat").page.design.paper == "waves", "Cat picks another paper")
	await write_card("cat", "cat")
	await press("cat", "Back")
	await press("cat", "Close")
	check(part("cat")._mine.is_empty() and kept("cat").size() == 1, "and it is still among her pictures")


## Somebody sitting stays where they are.
func by_host() -> void:
	var bench := put("bench")
	if bench.is_empty():
		return
	await until(func() -> bool: return away("dee").home.things.has(int(bench.uid)), "there is a bench")
	await tap_thing("dee", int(bench.uid))
	await until(func() -> bool: return phones.dee.main.person.action == "sit", "Dee sits")
	await wait(1.0)
	await press_words("ann")
	await press("ann", "A picture of us")
	await until(func() -> bool: return cards("ann").framing and asked("dee") == "Get in the picture", "Ann takes one")
	await answer("dee")
	await until(func() -> bool: return company("ann").people.dee.person.gesture == "wave", "Dee waves")
	check(phones.dee.main.person.action == "sit" and company("ann").people.dee.person.action == "sit", "from the bench")
	await answer("ben")
	await wait(1.0)
	await picture("ann", "bench")
	await press("ann", "Close")
	await until(func() -> bool: return part("dee")._in == "" and part("ben")._in == "", "Ann puts it away, and nobody waits")
	await until(func() -> bool: return asked("cat") != "Get in the picture", "and the invitation goes, too")
	part("cat").join("ann")
	check(phones.cat.main.hud.toast_text().contains("put the picture away"), "touched at the last moment it says so: " + phones.cat.main.hud.toast_text())


## Another phone can say anything at all.
func nonsense() -> void:
	var t: Together = phones.ann.main.together
	var odd := [null, true, "x", 5, -1e300, NAN, INF, [], {}, [1, 2], [1, "a", 2], ["a", {}, []], [NAN, 0, 0], [1e300, -1e300, 1e300], [0, 0, 0, 0], [1e9, 1, 1, 1]]
	for on: Variant in [true, "true", 1, null, []]:
		for bad: Variant in odd:
			for what: String in ["picture", "pose"]:
				t._told("ben", what, {"on": on, "eye": bad})
	check(part("ann")._eyes.size() <= 1 and part("ann")._framers.size() <= 1, "nothing piles up")
	part("ann")._framers["ben"] = true
	part("ann")._eyes["ben"] = Vector3(0, 5, 9)
	part("ann").join("ben")
	check(part("ann")._in == "ben", "Ann is in a picture")
	for bad: Variant in odd:
		part("ben").told("ann", "leans", {"by": bad, "up": bad})
		check(absf(part("ben").lean) <= 0.5, "the crab only turns so far")
		part("ann")._lens({"at": bad, "q": bad, "high": bad, "off": bad})
		part("ann")._lens({"at": [0, 5, 9], "q": bad, "high": 1, "off": [0, 0]})
		var lens := part("ann")._lens({"at": [0, 5, 9], "q": [0, 0, 0, 1], "high": bad, "off": [0, 0]})
		check(lens.high >= 0.05 and lens.high <= 3.0, "the size of a picture is always sensible")
		for q: String in ["at", "q", "high", "off"]:
			t._told("ben", "snap", {"at": [0, 5, 9], "q": [0, 0, 0, 1], "high": 0.6, "off": [0, 0]}.merged({q: bad}, true))
	t._told("ben", "snap", {})
	await wait(1.0)
	t._told("cat", "snap", {"at": [0, 5, 9], "q": [0, 0, 0, 1], "high": 0.6, "off": [0, 0]})
	t._told("ben", "picture", {})
	check(part("ann")._in == "" and part("ann")._eyes.is_empty(), "and it ends as it should")
	part("ann")._forget()
	await wait(4.0)


## What is put away while somebody is out of reach is put away for everybody once they are back.
func line_slips() -> void:
	cards("ben").open()
	await until(func() -> bool: return ["ann", "cat", "dee"].all(func(who: String) -> bool: return part(who)._framers.has("ben")), "Ben frames a picture")
	part("cat").join("ben")
	part("dee").join("ben")
	await until(func() -> bool: return part("ann")._eyes.has("cat") and part("ann")._eyes.has("dee"), "Cat and Dee step in")
	await out_of_reach("dee", func() -> void: part("dee")._leave_picture())
	for who: String in ["ann", "ben", "cat"]:
		check(not part(who)._eyes.has("dee"), "on %s's phone Dee has left the picture" % who)
	check(part("dee")._framers.has("ben") and part("cat")._in == "ben" and part("ann")._eyes.has("cat"), "Ben still frames it, and Cat is still in it")
	await out_of_reach("ben", func() -> void: cards("ben").close())
	for who: String in ["ann", "cat", "dee"]:
		check(part(who)._framers.is_empty() and part(who)._eyes.is_empty() and part(who)._in == "", "%s's phone knows that Ben has put it away" % who)


func walking_off() -> void:
	phones.ann.main.together.answers._pill = {}
	await open_postcard("cat")
	await until(func() -> bool: return asked("ann") == "Get in the picture", "Cat asks Ann in")
	await answer("ann")
	await until(func() -> bool: return part("ben")._eyes.has("ann"), "she is in it")
	var main: Node = phones.ann.main
	await until(func() -> bool: return not main.walker.is_walking() and main.walker._hop.is_empty(), "and has got there")
	var from: Vector2i = part("ann")._spot
	var far := from
	for x in range(0, 6):
		for y in range(0, 6):
			if main.open_at_home(Vector2i(x, y)) and (Vector2i(x, y) - from).length() > (far - from).length():
				far = Vector2i(x, y)
	main.walker.go([far] as Array[Vector2i], false)
	await until(func() -> bool: return part("ann")._in == "" and not part("ben")._eyes.has("ann"), "and walks off, which is all right")
	wire.cut["cat"] = true  # Her line goes while she is framing, and doesn't come back.
	wire.drop("cat")
	await until(func() -> bool: return phones.cat.main.mode == phones.cat.main.Mode.HOME and not cards("cat").is_open() and not phones.cat.main.hud.framing, "Cat is at home without the card", Party.HOLD + 10.0)
	await until(func() -> bool: return part("ann")._framers.is_empty() and part("dee")._framers.is_empty(), "and nobody waits for her")
	wire.cut.clear()


## Whoever is in a picture has a copy of it, also when they were busy with something else and never stepped in.
func caught() -> void:
	await wait(4.0)
	var dee: Node = phones.dee.main
	var had := kept("dee").size()
	var before: Vector3 = dee.person.position
	var facing: float = dee.person.rotation.y
	var at := Portrait._short(before + Vector3(0, 1.4, 4.0))
	dee.together._told("ben", "snap", {"in": "home", "at": at, "q": [0, 1, 0, 0], "high": 0.8, "off": [0, 0]})
	await wait(1.0)
	check(kept("dee").size() == had, "one that looks the other way isn't hers")
	dee.together._told("ben", "snap", {"in": "long_sand", "at": at, "q": [0, 0, 0, 1], "high": 0.8, "off": [0, 0]})
	await wait(1.0)
	check(kept("dee").size() == had, "nor one from another place")
	dee.together._told("ben", "snap", {"in": "home", "at": at, "q": [0, 0, 0, 1], "high": 0.8, "off": [0, 0]})
	await until(func() -> bool: return kept("dee").size() == had + 1, "one that she is in is")
	check(part("dee")._in == "" and dee.person.position.distance_to(before) < 0.05 and is_equal_approx(dee.person.rotation.y, facing) and dee.person.gesture != "wave", "and she went on with what she was doing")
	part("dee")._forget()


## A picture taken while people say goodnight.
func last_minute() -> void:
	await wait(3.0)
	await press_words("ben")
	await press("ben", "A picture of us")
	await until(func() -> bool: return asked("dee") == "Get in the picture", "Ben takes a last one")
	await answer("dee")
	await wait(2.0)
	await press("ben", "Take the picture")
	await until(func() -> bool: return not part("dee")._mine.is_empty() and kept("ben").size() == 2, "it is taken")
	phones.ann.main.together.goodnight()
	for who: String in ["ben", "dee"]:
		await until(func() -> bool: return phones[who].main.mode == phones[who].main.Mode.HOME, who + " is at home")
		await wait(0.6)
		check(not cards(who).is_open() and phones[who].main.hud._dial_on, who + " has nothing in hand")
		check(not kept(who).is_empty() and kept(who)[0].home == "Fern", "and has the picture: %s" % [kept(who)])
	check(phones.dee.main.hud.toast_text().contains("goodnight"), "then she reads what happened: " + phones.dee.main.hud.toast_text())


## The same with sand under their feet.
func on_the_beach() -> void:
	await gather(["ben"])
	phones.ann.main.ashore.go_down()
	await until(func() -> bool: return phones.ann.main.mode == phones.ann.main.Mode.SHORE, "Ann goes down", 40.0)
	check(not part("ann").in_company(), "by herself so far")
	away("ben").go_down()
	await until(func() -> bool: return phones.ben.main.shore != null and phones.ben.main.mode == phones.ben.main.Mode.VISITING, "and Ben", 40.0)
	await wait(4.0)
	var had := kept("ann").size()
	for who: String in ["ann", "ben"]:
		phones[who].main.hud.close()
		phones[who].main.hud.hush()
	cards("ben").open()
	await until(func() -> bool: return cards("ben").framing and part("ann")._framers.has("ben"), "Ann hears that he takes a picture down here")
	part("ann").join("ben")
	await until(func() -> bool: return part("ben")._eyes.has("ann"), "she steps in")
	await until(func() -> bool: return not phones.ann.main.walker.is_walking() and part("ann")._in == "ben", "and stands there")
	await wait(1.5)
	await frame("ben", ["ann"])
	await picture("ben", "beach")
	await press("ben", "Take the picture")
	await until(func() -> bool: return kept("ann").size() == had + 1, "her phone keeps a copy")
	check(kept("ann")[0].under == kept("ben")[0].under and kept("ben")[0].under.contains("Fern"), "with both names: " + kept("ben")[0].under)
	cards("ben").close()
	await until(func() -> bool: return part("ann")._in == "", "he puts it away")
	part("ann")._forget()
	phones.ann.main.ashore.go_up()
	away("ben").go_up()
	await until(func() -> bool: return phones.ann.main.mode == phones.ann.main.Mode.HOME and phones.ben.main.shore == null and phones.ben.main.mode == phones.ben.main.Mode.VISITING, "both are up again", 40.0)


## Ann says goodnight while Ben is framing.
func ending() -> void:
	if phones.ben.main.together.party == null:
		await gather(["ben"])
	await open_postcard("ben")
	await wait(1.0)
	phones.ann.main.together.goodnight()
	await until(func() -> bool: return phones.ben.main.mode == phones.ben.main.Mode.HOME, "Ben is at home")
	check(not cards("ben").is_open() and not phones.ben.main.hud.framing and phones.ben.main.hud._dial_on, "with nothing in his hands")
	cards("ben").open()
	check(cards("ben").framing and "\n" not in under("ben"), "and can take one of his own home")
	cards("ben").close()
