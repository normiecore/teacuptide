extends "res://tests/meet_anytime_test.gd"
## Ann comes home while Ben is in the middle of something in her garden, and goes again, over and over. Nobody may be stuck
## between the kept copy and the home itself, lose what they were making, or be shown where they aren't.
##   scripts/test.py break_meeting


func _initialize() -> void:
	Visits.switched_on = true
	root.add_child(shelf)
	shelf.clock = func() -> float: return phones.values()[0].main.clock.now()
	await set_up(["ann", "ben"])
	await inviting()
	await coming_in()
	if OS.has_environment("ALL"):
		await play([on_her_beach, beach_games, turn_cut, card_kept, seated, much_changed, upstairs, somewhere_else, busy_host, left_waiting, framing, both_out, over_and_over, not_signed_in])
	else:  # What once went wrong. The rest has always held, and takes longer.
		await play([on_her_beach, beach_games, card_kept, left_waiting, framing, not_signed_in])
	finish("Break meeting test")


## Ben is in the kept copy of Ann's home, and she is out.
func apart() -> void:
	if not wire.asleep.has("ann"):
		out("ann")
	var ben: Node = phones.ben.main
	await until(func() -> bool: return party("ben") == null and not ben.together._turning, "Ben is by himself", 90.0)
	if ben.mode != ben.Mode.VISITING:
		await until(func() -> bool: return ben.mode == ben.Mode.HOME, "Ben is home")
		await quiet("ben")
		near("ben").go(pal("ben"))
		await until(func() -> bool: return ben.mode == ben.Mode.VISITING, "Ben is at Ann's", 60.0)
	await quiet("ben")
	check(not away("ben").pal.is_empty(), "in the kept copy")


func see_each_other() -> bool:
	return "ben" in names_of("ann") and "ann" in names_of("ben") and away("ben").on() and away("ben").pal.is_empty()


## He is down on the beach of the copy when she opens the game, and stays there.
func on_her_beach() -> void:
	await apart()
	var ben: Node = phones.ben.main
	away("ben").go_down()
	await until(func() -> bool: return ben.shore != null and ben.mode == ben.Mode.VISITING, "he goes down to the beach")
	out("ann", false)
	await until(func() -> bool: return "ben" in names_of("ann"), "Ann hears of him", 90.0)
	await wait(4.0)
	check(company("ann").people.ben.down, "she doesn't see somebody in the garden who is on the beach")
	await quiet("ben")
	out("ann")
	await until(func() -> bool: return toast("ben").contains("gone out"), "Ben was told she is up there, so he hears that she has gone again", 90.0)
	await quiet("ben")
	out("ann", false)
	await until(func() -> bool: return toast("ben").contains("Fern is home"), "and that she is back", 90.0)
	await until(func() -> bool: return "ben" in names_of("ann") and company("ann").people.ben.down, "she knows where he is")
	await quiet("ben")
	away("ben").go_up()
	await until(see_each_other, "up in the garden they see each other", 60.0)
	await until(func() -> bool: return not company("ann").people.ben.down, "and she sees him")


## Ann is on the beach when he comes. What there is to do there is still there.
func beach_games() -> void:
	await apart()
	out("ann", false)
	var ann: Node = phones.ann.main
	await wait(1.0)
	await quiet("ann")
	ann.ashore.go_down()
	await until(func() -> bool: return ann.mode == ann.Mode.SHORE, "Ann goes to the beach", 30.0)
	await until(func() -> bool: return "ben" in names_of("ann") and names_of("ben").has("ann"), "he is there", 90.0)
	check(ann.mode == ann.Mode.SHORE, "she stays where she is")
	await until(func() -> bool: return company("ben").people.ann.down, "and he knows that")
	var at := Vector2.INF
	for turn in 14:
		for x in range(20, 380, 12):
			for y in range(130, 700, 12):
				if ann.pastimes.all.any(func(p: Pastime) -> bool: return p.gap_ashore(Vector2(x, y)) < 12.0):
					at = Vector2(x, y)
		if at != Vector2.INF:
			break
		ann.view.turn += 0.45
		await wait(0.5)
	check(at != Vector2.INF, "there is something to do on this beach")
	await quiet("ann")
	check(ann.pastimes.tap_ashore(at, Vector3.ZERO, Vector3.DOWN) and toast("ann").contains("company"), "what can't be done now says so: " + toast("ann"))
	ann.ashore.go_up()
	await until(func() -> bool: return ann.mode == ann.Mode.HOME, "she comes up", 30.0)
	await quiet("ann")
	var cup: Pastime = ann.pastimes.named("cup")
	at = Vector2.INF
	for turn in 14:
		for x in range(20, 380, 12):
			for y in range(130, 700, 12):
				if cup.gap_to(Vector2(x, y)) < 0.5:
					at = Vector2(x, y)
		if at != Vector2.INF:
			break
		ann.view.turn += 0.45
		await wait(0.5)
	if at == Vector2.INF:
		print("no cup here")
		return
	check(ann.pastimes.tap_home(at, Vector3.ZERO, Vector3.UP) and toast("ann").contains("company"), "nor in silence at home: " + toast("ann"))



## Her crab has walked on since, so the page is turned. She goes again at that moment.
func turn_cut() -> void:
	for when: String in ["before", "after", "sent home"]:
		await apart()
		var ben: Node = phones.ben.main
		move_crab()
		out("ann", false)
		await until(func() -> bool: return ben.together._turning, "the page turns", 90.0)
		if when != "before":
			await until(func() -> bool: return away("ben").pal.is_empty(), "and her home is up")
		party("ben").lost("ann", "sent" if when == "sent home" else "left")
		out("ann")
		if when == "sent home":
			await until(func() -> bool: return ben.mode == ben.Mode.HOME and not away("ben").on(), "Ben is walked home", 30.0)
			continue
		await wait(6.0)
		check(party("ben") == null and not away("ben").pal.is_empty(), when + ": Ben is in the copy again: party %s, pal %s, turning %s" % [party("ben"), away("ben").pal.keys(), ben.together._turning])
		if away("ben").pal.is_empty():
			return
		out("ann", false)
		await until(see_each_other, when + ": and the next time they see each other", 120.0)


func move_crab() -> void:
	var crab: Dictionary = phones.ann.sim.state.crab
	crab.place = "tide_pools" if crab.place != "tide_pools" and "tide_pools" in Island.ORDER else Island.ORDER[(Island.ORDER.find(crab.place) + 1) % Island.ORDER.size()]


## He is wrapping something, or framing a picture, and her crab stands somewhere else than in the copy.
func card_kept() -> void:
	var ben: Node = phones.ben.main
	for what: String in ["wrap", "frame", "book"]:
		await apart()
		phones.ben.sim.state.bag.gifts["ginger"] = 3
		pal("ben").gift = null if pal("ben").has("gift") else pal("ben").get("gift")
		match what:
			"wrap": ben.together.giving.page._wrap_for("")
			"frame": ben.postcards.open()
			"book": ben.together.guests.ask()
		await wait(0.5)
		var open := func() -> bool: return ben.postcards.is_open() if what == "frame" else ben.hud.is_open()
		check(open.call(), what + " is open")
		move_crab()
		out("ann", false)
		await until(func() -> bool: return "ben" in names_of("ann"), "Ann is home", 90.0)
		await wait(6.0)
		check(open.call(), what + ": what he was doing isn't taken away")
		ben.postcards.close()
		ben.hud.close()
		await until(see_each_other, what + ": then they see each other", 60.0)


func seated() -> void:
	await apart()
	var ben: Node = phones.ben.main
	var seat: Array = away("ben").sim.state.home.items.filter(func(i: Dictionary) -> bool: return ObjectModels.is_seat(i.id) and not ben.uses._by_tile(i.id))
	print("seats ", seat.map(func(i: Dictionary) -> String: return i.id))
	if seat.is_empty():
		return
	ben.uses.sit(seat[0])
	await until(func() -> bool: return ben.person.action in Company.SITS, "Ben sits")
	var at: Vector3 = ben.person.position
	out("ann", false)
	await until(see_each_other, "Ann is home", 90.0)
	await wait(2.0)
	check(ben.person.action in Company.SITS, "he is still sitting")
	print("sat ", at, " now ", ben.person.position, " ", ben.walker.tile, " ann sees ", company("ann").people.ben.person.position, company("ann").people.ben.stance, company("ann").people.ben.walker.tile)
	await wait(4.0)
	print("sat ", at, " now ", ben.person.position, " ", ben.walker.tile, " ann sees ", company("ann").people.ben.person.position, company("ann").people.ben.stance, company("ann").people.ben.walker.tile)
	check(company("ann").people.ben.person.action in Company.SITS, "and she sees it")
	out("ann")
	await until(func() -> bool: return not away("ben").pal.is_empty(), "Ann goes", 90.0)
	check(ben.person.action in Company.SITS, "and still")
	# The bench is put away while she is by herself.
	out("ann", false)
	await until(see_each_other, "Ann is home", 90.0)


## She has built all over it since.
func much_changed() -> void:
	await apart()
	var ben: Node = phones.ben.main
	var ann: Sim = phones.ann.sim
	var kept: Array = ann.state.home.items.duplicate(true)
	ann.state.home.items = ann.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == GuestBook.BOOK)
	for i in 3:
		var at: Vector2i = ben.walker.tile + Vector2i(i - 1, 0)
		ann.state.bag.stored_items.append({"id": "hut" if i == 1 else "bench", "from_place": "long_sand", "skin": null})
		print(ann.place_stored("hut" if i == 1 else "bench", at, 0, 0.0).get("id"))
	phones.ann.main.home.refresh()
	out("ann", false)
	await until(see_each_other, "they see each other", 90.0)
	await wait(1.0)
	check(ben.can_stand_at_home(ben.walker.tile), "he stands somewhere free: %s" % ben.walker.tile)
	print(ben.walker.tile, ben.walker.is_walking(), company("ann").people.ben.walker.tile, company("ann").people.ben.goal, company("ann").people.ben.wants)
	await wait(4.0)
	print(ben.walker.tile, ben.walker.is_walking(), company("ann").people.ben.walker.tile, company("ann").people.ben.goal, company("ann").people.ben.wants)
	check(company("ann").people.ben.walker.tile == ben.walker.tile, "in the same place for both")
	ann.state.home.items = kept
	phones.ann.main.home.refresh()


## In each of these she isn't pulled away, hears once that he is there, and sees him when she is back.
func busy_host() -> void:
	for what: String in ["room", "build"]:
		await apart()
		out("ann", false)
		var ann: Node = phones.ann.main
		await until(func() -> bool: return party("ann") == null, "nobody is with her")
		await quiet("ann")
		match what:
			"satchel": ann.satchel.open()
			"book": ann.together.guests.open_page()
			"build": ann.build.open()
			"room":
				var hut := put("hut")
				ann.rooms.enter(hut)
				await until(func() -> bool: return ann.rooms.on() and ann.mode == ann.Mode.HOME, "she is in her hut", 30.0)
		await until(func() -> bool: return ann.together._knocks.has("ben"), what + ": he is by the door", 120.0)
		var said := []
		for i in 20:
			await wait(0.5)
			if toast("ann") != "" and (said.is_empty() or said[-1] != toast("ann")):
				said.append(toast("ann"))
		print(what, " ann hears ", said, " ben hears ", toast("ben"))
		check(party("ann") == null, what + ": she goes on with it")
		match what:
			"satchel": ann.hud.cloth.open = false
			"build": ann.build.close()
			"room": ann.rooms.leave()
		ann.hud.close()
		await until(see_each_other, what + ": then they see each other", 60.0)


## Each goes to see the other at the same moment.
func both_out() -> void:
	await apart()
	out("ann", false)
	await until(see_each_other, "they see each other", 90.0)
	phones.ben.main.together.go_home()
	await until(func() -> bool: return phones.ben.main.mode == phones.ben.main.Mode.HOME and party("ann") == null, "Ben goes home", 60.0)
	await round_of("ben")
	await round_of("ann")
	await quiet("ann")
	await quiet("ben")
	near("ann").go(pal("ann"))
	near("ben").go(pal("ben"))
	await until(func() -> bool: return phones.values().all(func(p: Phone) -> bool: return p.main.mode == p.main.Mode.VISITING), "both are out", 60.0)
	await wait(12.0)
	check(party("ann") == null and party("ben") == null, "neither is home")
	phones.ann.main.together.go_home()
	await until(see_each_other, "Ann goes home and he is there", 90.0)


func nodes(who: String) -> int:
	return phones[who].view.find_children("*", "", true, false).size()


func over_and_over() -> void:
	await apart()
	var counts := []
	for i in 10:
		out("ann", false)
		await until(see_each_other, "round %d" % i, 120.0)
		var ann: Node = phones.ann.main
		await quiet("ann")
		if i % 2 == 0:
			ann.ashore.go_down()
			await until(func() -> bool: return ann.mode == ann.Mode.SHORE, "Ann goes to the beach", 30.0)
			await until(func() -> bool: return company("ben").people.ann.down, "Ben sees her go")
			if i % 4 == 0:
				ann.ashore.go_up()
				await until(func() -> bool: return ann.mode == ann.Mode.HOME, "and come back", 30.0)
				await until(func() -> bool: return not company("ben").people.ann.down, "Ben sees her")
		await wait(1.0)
		check(GuestBook.pages(phones.ann.sim).size() <= 2, "pages %d" % GuestBook.pages(phones.ann.sim).size())
		check(company("ann").people.size() == 1 and company("ben").people.size() == 1, "one of each")
		check(ann.crabs.at_home.pals.filter(func(p: SmallCrabs.Pal) -> bool: return p.c.has("by")).size() <= 1, "one crab of his")
		counts.append([nodes("ann"), nodes("ben")])
		out("ann")
		await until(func() -> bool: return not away("ben").pal.is_empty() and party("ben") == null, "she goes %d" % i, 90.0)
	print("nodes ", counts)


## He is on the upper floor of her house when she comes home. She has taken it down since the copy was made.
func upstairs() -> void:
	await apart()
	var ben: Node = phones.ben.main
	var there: Sim = away("ben").sim
	there.state.bag.materials = {"driftwood": 90, "stone": 90, "fibre": 90}
	for item: Dictionary in there.state.home.items.duplicate():
		if item.id != GuestBook.BOOK:
			there.state.home.items.erase(item)
	there.state.home.plants = []
	var hall: Array = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]
	for t: Vector2i in hall:
		Groundwork.change(there, "wall_timber+tile", t, ben.clock.now())
	for t: Vector2i in hall:
		Groundwork.change(there, "wall_lime+tile", House.up(t), ben.clock.now())
	House.settle(there)
	check(House.floors(there).size() == 4, "a house of two floors")
	away("ben").home.refresh()
	var up: Vector2i = House.up(hall.filter(func(t: Vector2i) -> bool: return not House.is_stair(there, t))[0])
	ben.walker.enter(up, away("ben").home.tile_middle, ben.open_at_home)
	await wait(1.0)
	check(House.is_up(ben.walker.tile), "Ben is upstairs")
	out("ann", false)
	await until(see_each_other, "Ann is home", 90.0)
	await wait(4.0)
	check(not House.is_up(ben.walker.tile) and ben.can_stand_at_home(ben.walker.tile), "he is on the ground: %s" % ben.walker.tile)
	check(absf(ben.person.position.y - away("ben").home.tile_middle(ben.walker.tile).y) < 0.3, "and not in the air")
	check(company("ann").people.ben.walker.tile == ben.walker.tile, "also for her")


## Her crab has walked on. When the page has turned he sees the garden there, and not the way to it.
func somewhere_else() -> void:
	await apart()
	var ben: Node = phones.ben.main
	move_crab()
	out("ann", false)
	await until(func() -> bool: return ben.together._turning, "the page turns", 90.0)
	await until(func() -> bool: return away("ben").pal.is_empty(), "and her home is up")
	for i in 4:
		await process_frame
	var first: float = ben.view.global_position.distance_to(ben.crab.position)
	var yaw: float = ben.view.global_rotation.y
	await until(see_each_other, "they see each other", 60.0)
	await wait(6.0)
	print("view ", first, " then ", ben.view.global_position.distance_to(ben.crab.position), " yaw ", yaw, " ", ben.view.global_rotation.y)
	check(absf(first - ben.view.global_position.distance_to(ben.crab.position)) < 4.0, "the view is there at once")


## Somebody who isn't signed in to Game Center isn't asked again each time they go out or come home, and if they do sign in
## after all, the search begins.
func not_signed_in() -> void:
	var asked := []
	var door := Door.new()
	door.apple = Asked.new()
	door.apple.asked = asked
	door.quietly(true, "one")
	door._on_apple({"e": "sign_in_failed"})
	for i in 3:
		door.quietly(false, "two")
		door.quietly(true, "one")
	check(asked.count("start") == 1, "asked once: %d" % asked.count("start"))
	door._on_apple({"e": "signed_in", "id": "x", "allowed": true})
	check(asked.has("code"), "signed in late, and looking")
	door.apple.free()


class Asked extends Node:
	var asked: Array

	func ask(what: String, _with := {}) -> bool:
		asked.append(what)
		return true


## She heard that he is there, and he goes home before she is done.
func left_waiting() -> void:
	await apart()
	out("ann", false)
	var ann: Node = phones.ann.main
	await wait(0.6)
	await quiet("ann")
	ann.build.open()
	await until(func() -> bool: return toast("ann").contains("A friend is at your home"), "she hears of him", 120.0)
	phones.ben.main.together.go_home()
	await until(func() -> bool: return phones.ben.main.mode == phones.ben.main.Mode.HOME, "he goes home", 60.0)
	await wait(8.0)
	check(not toast("ann").contains("gone again"), "not while she is busy")
	ann.build.close()
	await until(func() -> bool: return toast("ann").contains("gone again"), "back in the garden she hears that he isn't there", 30.0)
	await wait(8.0)
	check(toast("ann") == "", "once")


## Somebody is framing a picture when the other one goes. They stay where they are, and so does the picture.
func framing() -> void:
	await apart()
	var ben: Node = phones.ben.main
	var ann: Node = phones.ann.main
	out("ann", false)
	await until(see_each_other, "they see each other", 90.0)
	await quiet("ben")
	ben.postcards.open()
	await wait(1.0)
	check(ben.postcards.framing, "Ben frames a picture")
	out("ann")
	await until(func() -> bool: return not away("ben").pal.is_empty() and party("ben") == null, "Ann goes", 90.0)
	await wait(1.0)
	check(ben.postcards.framing, "and he still does")
	var says: String = ben.postcards.under(ben.postcards.lens_of(ben.postcards.camera.window())) if ben.postcards.framing else ""
	check("Pip" not in says, "with nobody's name under it who isn't there: " + says)
	check("Fern" in says, "but whose home it is")
	ben.postcards.close()
	check(not ben.postcards.is_open(), "and he can put it away")
	out("ann", false)
	await until(see_each_other, "Ann is back", 90.0)
	await quiet("ann")
	ann.postcards.open()
	await wait(1.0)
	check(ann.postcards.framing, "now Ann frames one")
	ben.together.go_home()
	await until(func() -> bool: return party("ann") == null, "Ben goes home", 60.0)
	await wait(1.0)
	check(ann.postcards.framing, "and hers is still there")
	ann.postcards.close()
