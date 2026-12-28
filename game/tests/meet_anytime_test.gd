extends "res://tests/visits_play_test.gd"
## Friends who come over whenever they like: an invitation that is used while Ann is out, and then she comes home while Ben
## is in her garden. Pretend phones with a pretend iCloud and a pretend Game Center between them.
##   scripts/test.py meet_anytime


func _initialize() -> void:
	Visits.switched_on = true
	root.add_child(shelf)
	shelf.clock = func() -> float: return phones.values()[0].main.clock.now()
	await set_up(["ann", "ben"])
	await play([inviting, coming_in, ann_comes_home, side_by_side, she_goes, and_back, cut_short, a_message, her_house, sent_home, in_a_room, gone_for_good, two_guests, left_open])
	finish("Meet any time test")


func meeting(who: String) -> Meeting:
	return phones[who].main.together.meeting


func party(who: String) -> Party:
	return phones[who].main.together.party


## Puts Ann's phone in her pocket for as long as she likes, or takes it out.
func out(who: String, on := true) -> void:
	if on:
		wire.drop(who)
	sleep(who, on)
	phones[who].main.together._slept_at = phones[who].main.clock.now() - 3600.0


func names_of(who: String) -> Array:
	return company(who).people.keys()


func shared() -> String:
	return phones.ann.apple.said


## As the iPhone tells it when somebody touches the button on the page behind an invitation.
func open_by(who: String, url: String) -> void:
	phones[who].apple.happened.emit({"e": "opened", "url": url})


func let_visit(who: String, name: String) -> void:
	await friends_page(who)
	await type_name(who, name)
	await press(who, "Let friends visit")


func use(who: String, text: String) -> void:
	await friends_page(who)
	await press(who, "Add a friend")
	type(who, text)
	await press(who, "Go")


func inviting() -> void:
	await let_visit("ann", "Fern")
	await picture("ann", "page_alone")
	await fits("ann", "the page before there are friends")
	check(button("ann", "Open my home") == null, "nothing on it needs a friend to be there")
	shelf.down = true
	await press("ann", "Add a friend")
	await press("ann", "Send an invitation")
	await until(func() -> bool: return button("ann", "Try again") != null, "without a signal nothing goes out")
	check(shared() == "", "that wouldn't work")
	shelf.down = false
	await press("ann", "Try again")
	await until(func() -> bool: return shared() != "", "the message is ready", 40.0)
	var code := Visits.find_code(shared())
	check(code.length() == Visits.INVITE_LONG and shelf.records.has(Visits.invite_record(code)), "and what it leads to is there: " + shared())
	check(phones.ann.sim.state.friends.away.key in shelf.records[Visits.invite_record(code)].text, "with the way in")
	await press("ann", "Close")
	await friends_page("ann")
	check(read_page("ann").contains("Your invitation is out"), "her page says so: " + read_page("ann"))
	await press("ann", "Close")


## Ann's phone is in her pocket from before Ben has read his message.
func coming_in() -> void:
	out("ann")
	await let_visit("ben", "Pip")
	await press("ben", "Close")
	await use("ben", "K7QF 2MWT XHBB")
	check(read_page("ben").contains("isn't quite a code"), "a slip is pointed out")
	await press("ben", "Back")
	await press("ben", "Close")
	await use("ben", shared())
	await until(func() -> bool: return button("ben", "Visit") != null, "he is in", 40.0)
	check(read_page("ben").contains("Fern"), "and hears whose friend he is: " + read_page("ben"))
	await picture("ben", "invite_in")
	await fits("ben", "coming in by an invitation")
	await press("ben", "Visit")
	await until(func() -> bool: return phones.ben.main.mode == phones.ben.main.Mode.VISITING, "Ben is at Ann's while she is out", 40.0)
	check(away("ben").pal.code == code("ann") and party("ben") == null, "in the kept copy")
	phones.ben.sim.state.bag.gifts["ginger"] = 3
	await quiet("ben")
	await pull_out("ben", "gift", "ginger")
	await until(func() -> bool: return away("ben").sim.state.home.items.any(func(i: Dictionary) -> bool: return i.id == "parcel"), "he leaves a present")
	await until(func() -> bool: return int(pal("ben").sent) == int(pal("ben").n), "which is at her door before he goes home", 40.0)
	phones.ben.main.together.guests.write("moon", "")
	await wait(6.0)
	check(phones.ben.main.mode == phones.ben.main.Mode.VISITING and toast("ben").find("sign") == -1, "he looks round for a while")


func ann_comes_home() -> void:
	var main: Node = phones.ben.main
	var spot: Vector2i = main.walker.tile
	out("ann", false)
	near("ann")._next = 0.0
	check(Visits.pals(phones.ann.sim).is_empty(), "Ann knows nothing of him yet")
	await until(func() -> bool: return Visits.friends(phones.ann.sim).size() == 1, "she has a friend, and wasn't asked", 60.0)
	check(Visits.knocks(phones.ann.sim).is_empty(), "nobody knocks")
	await until(func() -> bool: return "ben" in names_of("ann") and "ann" in names_of("ben"), "and they see each other", 90.0)
	check(main.mode == main.Mode.VISITING and away("ben").pal.is_empty() and Vector2(main.walker.tile - spot).length() < 2.0, "Ben stands where he stood, or a step aside: %s, was %s" % [main.walker.tile, spot])
	check(phones.ann.main.mode == phones.ann.main.Mode.HOME and button("ann", "Say goodnight") == null and button("ann", "Let them in") == null, "nothing is asked of Ann")
	await until(func() -> bool: return phones.ann.sim.state.home.items.any(func(i: Dictionary) -> bool: return i.id == "parcel"), "his present stands there")
	await until(func() -> bool: return away("ben").sim.state.home.items.any(func(i: Dictionary) -> bool: return i.id == "parcel"), "for both of them")
	await until(func() -> bool: return GuestBook.pages(phones.ann.sim).any(func(p: Dictionary) -> bool: return p.stamp == "moon"), "with what he wrote", 40.0)
	check(GuestBook.pages(phones.ann.sim).size() == 1, "one visit, one page: %s" % [GuestBook.pages(phones.ann.sim)])
	check(int(phones.ben.sim.state.bag.gifts.ginger) == 2, "it left his satchel once")
	await wait(2.0)
	await picture("ben", "together_guest")
	await picture("ann", "together_host")


func side_by_side() -> void:
	await quiet("ben")
	await quiet("ann")
	var main: Node = phones.ben.main
	var to: Vector2i = main.free_tile_near(Vector2i(1, 5))
	main.walker.go([to] as Array[Vector2i], false)
	await until(func() -> bool: return company("ann").people.ben.walker.tile == main.walker.tile and not main.walker.is_walking(), "Ann sees him walk")
	var bench := put("bench")
	await until(func() -> bool: return away("ben").home.things.has(int(bench.uid)), "Ben sees what she puts out")
	var sand: Vector3 = main.ashore.land().transform * Vector3(0, 0, -5) * Vector3(1, 0, 1) + Vector3(0, 60, 0)
	check(main.ashore.beach_under(sand, Vector3.DOWN), "there is a beach")
	away("ben").tap(Vector2(-900, -900), sand, Vector3.DOWN)
	await until(func() -> bool: return main.shore != null and not main.crabs.busy(), "a touch on it takes him down, with her at home")
	away("ben").go_up()
	await until(func() -> bool: return main.shore == null and not main.crabs.busy(), "and he comes up again")
	await quiet("ben")
	await friends_page("ann")
	await picture("ann", "page_with_guest")
	await fits("ann", "the page with a guest")
	check(button("ann", "Say goodnight") == null and not read_page("ann").contains("Share"), "she has nothing to close")
	check(buttons("ann").filter(func(b: Button) -> bool: return b.text == "Pip").size() == 1 and "Here with you now" in read_page("ann"), "and he is there once")
	var card: Dictionary = party("ann").people.ben.me
	var known_as: String = card.name
	card.name = "=Otter"
	await friends_page_again("ann")
	check(button("ann", "Otter") != null and button("ann", "Pip") == null, "also once he calls himself something else")
	card.name = known_as
	await friends_page_again("ann")
	await press("ann", "Pip")
	await picture("ann", "guest_card")
	await fits("ann", "a guest")
	check(button("ann", "Send them home") != null and button("ann", "Give a gift") != null and button("ann", "Visit") == null, "she can give him something or send him home")
	await press("ann", "More")
	check(button("ann", "Remove friend") != null, "the rest is behind More")
	await press("ann", "Back")
	check(button("ann", "Send them home") != null, "and back from there she is with him again")
	await press("ann", "Back")
	await press("ann", "Close")


func friends_page_again(who: String) -> void:
	await press(who, "Close")
	await friends_page(who)


## She puts the phone away in the middle of it.
func she_goes() -> void:
	var main: Node = phones.ben.main
	out("ann")
	await until(func() -> bool: return not away("ben").pal.is_empty(), "Ann has gone", 90.0)
	check(main.mode == main.Mode.VISITING and names_of("ben").is_empty(), "and Ben is still in her garden")
	await until(func() -> bool: return toast("ben").contains("Fern has gone out"), "he hears so: " + toast("ben"))
	await picture("ben", "stays")
	check(away("ben").has_beach(), "her beach is there too")
	away("ben").go_down()
	await until(func() -> bool: return main.shore != null and main.mode == main.Mode.VISITING, "he goes down to it")


## He is on the beach when she is back. It becomes her real one under his feet, and he comes up when he likes.
func and_back() -> void:
	var main: Node = phones.ben.main
	await quiet("ben")
	out("ann", false)
	await until(func() -> bool: return "ben" in names_of("ann") and away("ben").pal.is_empty(), "Ben is with her again", 90.0)
	check(main.shore != null and main.person.visible, "and is left where he is")
	await until(func() -> bool: return company("ann").people.ben.place == Together.BEACH, "her phone knows where")
	await picture("ben", "home_up")
	await quiet("ben")
	away("ben").go_up()
	await until(func() -> bool: return "ann" in names_of("ben") and company("ann").people.ben.place != Together.BEACH, "up in the garden they see each other", 60.0)
	check(main.shore == null, "with no beach in the way")
	check(GuestBook.pages(phones.ann.sim).size() == 1, "still one page: %s" % [GuestBook.pages(phones.ann.sim).size()])
	await wait(2.0)


## Ann's line goes just as the two have found each other.
func cut_short() -> void:
	var main: Node = phones.ben.main
	out("ann")
	await until(func() -> bool: return not away("ben").pal.is_empty() and party("ben") == null, "Ann has gone", 90.0)
	out("ann", false)
	await until(func() -> bool: return party("ben") != null, "they find each other", 90.0)
	check(not away("ben").pal.is_empty(), "though her home hasn't come yet")
	out("ann")
	await until(func() -> bool: return party("ben") == null, "that comes to nothing", 90.0)
	check(main.mode == main.Mode.VISITING and not away("ben").pal.is_empty() and "lost" not in toast("ben"), "and Ben never knew: " + toast("ben"))
	out("ann", false)
	await until(func() -> bool: return "ben" in names_of("ann") and "ann" in names_of("ben"), "the next time it does", 120.0)
	await wait(2.0)


## Ben puts the game away to answer somebody, for longer than iOS leaves it running, and comes back.
func a_message() -> void:
	var main: Node = phones.ben.main
	phones.ann.main.hud.hush()
	await put_away("ben", 70.0)
	check("ben" in names_of("ann") and party("ann").is_away("ben") and company("ann").people.ben.person.visible, "Ann still sees Ben after a minute")
	check(company("ann").people.ben.name.text.contains("back in a moment"), "and that he isn't looking: " + company("ann").people.ben.name.text)
	take_out("ben", 70.0)
	await until(func() -> bool: return "ben" in names_of("ann") and not party("ann").is_away("ben") and not party("ann").has_slipped("ben"), "he is back by himself", 60.0)
	await wait(1.0)
	check(main.mode == main.Mode.VISITING and away("ben").pal.is_empty() and "ann" in names_of("ben"), "at the home itself, and sees Ann")
	check(not toast("ann").contains("reach"), "nobody was missed: " + toast("ann"))
	await wait(2.0)


## Ann goes into her own house with Ben there, and again while he has put his phone away. A tester's friend had gone, and she
## still couldn't.
func her_house() -> void:
	var ann: Node = phones.ann.main
	var hut: Dictionary = put("hut")
	await until(func() -> bool: return not hut.is_empty() and ann.home.things.has(int(hut.uid)), "Ann has a hut")
	await quiet("ann")
	ann.stories.go_in(hut)
	await until(func() -> bool: return ann.rooms.on() and ann.mode == ann.Mode.HOME, "she goes in with Ben there", 30.0)
	await until(func() -> bool: return company("ben").people.ann.place == ann.rooms.number() and not company("ben").people.ann.person.visible, "he sees that she is indoors")
	check(phones.ben.main.mode == phones.ben.main.Mode.VISITING and "ben" in names_of("ann"), "and stays")
	await put_away("ben", 70.0)
	check("ben" in names_of("ann") and ann.rooms.on(), "he puts his phone away, and she is still in")
	take_out("ben", 70.0)
	await until(func() -> bool: return "ben" in names_of("ann") and not party("ann").is_away("ben") and not party("ann").has_slipped("ben"), "Ben is back", 150.0)
	await until(func() -> bool: return company("ben").people.has("ann") and company("ben").people.ann.place == ann.rooms.number(), "and knows that she is indoors", 30.0)
	check(ann.rooms.on(), "and she isn't pulled out")
	ann.rooms.leave()
	await until(func() -> bool: return company("ben").people.ann.person.visible and company("ann").people.ben.person.visible, "outside they see each other", 60.0)
	await wait(2.0)


## The phone in a pocket for so long, the line gone after half a minute. `take_out` says how long it was.
func put_away(who: String, seconds: float) -> void:
	sleep(who, true)
	await wait(minf(seconds, 30.0))
	if seconds > 30.0:
		wire.drop(who)
		await wait(seconds - 30.0)


func take_out(who: String, seconds: float) -> void:
	phones[who].main.together._slept_at = phones[who].main.clock.now() - seconds
	sleep(who, false)


func sent_home() -> void:
	var main: Node = phones.ben.main
	phones.ann.main.together.send_home("ben")
	await until(func() -> bool: return main.mode == main.Mode.HOME, "Ben is sent home, and goes", 40.0)
	await until(func() -> bool: return party("ann") == null, "her home is her own again", 40.0)
	await wait(12.0)
	near("ben").go(pal("ben"))
	await until(func() -> bool: return main.mode == main.Mode.VISITING, "he can still look round the copy", 40.0)
	await wait(20.0)
	check(party("ann") == null and not away("ben").pal.is_empty(), "but doesn't walk in on her")
	meeting("ann")._sent_away.clear()
	main.together.go_home()
	await until(func() -> bool: return main.mode == main.Mode.HOME, "and home", 40.0)


## Ann is indoors when he comes. She isn't pulled out.
func in_a_room() -> void:
	var ann: Node = phones.ann.main
	await quiet("ann")
	ann.postcards.open()
	await until(func() -> bool: return ann.postcards.is_open(), "Ann is making a postcard")
	near("ben").go(pal("ben"))
	await until(func() -> bool: return ann.together._knocks.has("ben"), "Ben is by her door", 120.0)
	await wait(8.0)
	check(party("ann") == null and ann.postcards.is_open(), "she finishes what she is doing")
	ann.postcards.close()
	await until(func() -> bool: return "ben" in names_of("ann") and "ann" in names_of("ben"), "then they see each other", 60.0)
	phones.ben.main.together.go_home()
	await until(func() -> bool: return phones.ben.main.mode == phones.ben.main.Mode.HOME and party("ann") == null, "and he goes home by himself", 60.0)
	check(phones.ann.main.mode == phones.ann.main.Mode.HOME, "nothing changes for her")


## Now she goes to see him, though he is in.
func gone_for_good() -> void:
	await round_of("ben")
	await round_of("ann")
	await quiet("ann")
	near("ann").go(pal("ann"))
	await until(func() -> bool: return "ben" in names_of("ann") and "ann" in names_of("ben"), "Ann is at Ben's, and he is there", 120.0)
	check(phones.ben.main.together.hosting(), "in his garden this time")
	await friends_page("ben")
	await press("ben", "Fern")
	await press("ben", "More")
	await press("ben", "Remove friend")
	await press("ben", "Remove friend")
	await press("ben", "Close")
	await until(func() -> bool: return phones.ann.main.mode == phones.ann.main.Mode.HOME, "she is no friend of his any more, and finds herself at home", 40.0)
	await wait(25.0)
	check(party("ben") == null and party("ann") == null, "they don't meet again")


## A second friend by the same message, and both wait in the garden.
func two_guests() -> void:
	await turn_on("cat")
	Visits.let_go(phones.ann.sim, Visits.pals(phones.ann.sim)[0])
	await round_of("ann")
	phones.ann.apple.said = ""
	await friends_page("ann")
	await press("ann", "Add a friend")
	await press("ann", "Send an invitation")
	await until(func() -> bool: return shared() != "", "Ann has a new message", 40.0)
	await press("ann", "Close")
	out("ann")
	await quiet("cat")
	for bad: String in ["teacuptide://visit/", "teacuptide://visit/K7QF2MWTXHBB", "teacuptide://visit/" + code("ann"), "teacuptide://x"]:
		open_by("cat", bad)
		await wait(0.5)
		check(phones.cat.main.backup.link == "" and not phones.cat.main.hud.is_open(), "nothing comes of " + bad)
	var link := "teacuptide://visit/" + Visits.find_code(shared())
	open_by("cat", link)
	await until(func() -> bool: return button("cat", "Say yes") != null, "the link in the message opens the game with a question")
	await picture("cat", "link")
	await fits("cat", "the question a link brings")
	await press("cat", "Not now")
	check(Visits.pals(phones.cat.sim).is_empty() and Friends.shown(phones.cat.sim) == "", "no is an answer")
	await phones.cat.main.together.open_page()
	open_by("cat", link)
	await press("cat", "Say yes")
	await type_name("cat", "Teal")
	await press("cat", "Let friends visit")
	for who: String in ["ben", "cat"]:
		if who == "ben":
			await use(who, shared())
		await until(func() -> bool: return button(who, "Visit") != null, who + " is in", 40.0)
		await press(who, "Visit")
		await until(func() -> bool: return phones[who].main.mode == phones[who].main.Mode.VISITING, who + " is at Ann's", 40.0)
	await wait(40.0)
	check(party("ben") == null and party("cat") == null, "nobody is home")
	out("ann", false)
	await until(func() -> bool: return names_of("ann").size() == 2 and names_of("ben").size() == 2 and names_of("cat").size() == 2, "Ann comes home, and all three are there", 200.0)
	await wait(2.0)
	await picture("ann", "three")
	open_by("ann", link)
	await until(func() -> bool: return read_page("ann").contains("That's your own"), "her own invitation is no use to her")
	await press("ann", "Close")
	near("ann").go(Visits.pals(phones.ann.sim)[0])
	await until(func() -> bool: return phones.ann.main.mode == phones.ann.main.Mode.VISITING, "Ann goes out to see one of them", 60.0)
	await until(func() -> bool: return not away("ben").pal.is_empty() and not away("cat").pal.is_empty(), "and leaves them in her garden", 60.0)


## Whatever is going on, a save is the player's own home.
func left_open() -> void:
	for who: String in phones:
		phones[who].main.save()
		var kept := SaveFile.new(phones[who].path).read()
		check(kept.crab.name == "Secret " + who, who + "'s home is still theirs")
		phones[who].main.together.go_home()
	await until(func() -> bool: return phones.values().all(func(p: Phone) -> bool: return p.main.mode == p.main.Mode.HOME), "everybody goes home", 60.0)
	for text: String in wire.log:
		for secret: String in ["Secret", "Private", "Real Name", "id-ann", "id-ben"]:
			if secret in text:
				check(false, "\"%s\" must never leave a phone: %s" % [secret, text.left(120)])
				return
