extends "res://tests/faults.gd"
## Five small crabs live at home. Played with taps: a sixth, and who goes back for it; the one that went, on its beach; asking
## it home from there and from the book; and a home that had more from before.


## `n` of them at home, at Long Sand with another one lying there.
func with(n: int, waiting := "moss", away := 0) -> Dictionary:
	var s := Homes.full(Content.new())
	s.crab.merge({"place": "long_sand", "next_place": "river_mouth"}, true)
	s.erase("berg")
	s.crabs.mine = s.crabs.mine.filter(func(c: Dictionary) -> bool: return c.kind != waiting).slice(0, n + away)
	for i in s.crabs.mine.size():
		s.crabs.mine[i].merge({"out": i < mini(n, 5), "met_at": "long_sand", "name": "Number %d" % i}, true)
		if i >= n:
			s.crabs.mine[i].away = true
	var now := GameClock.time()
	s.crabs.came_utc = now
	s.crabs.waiting = {"long_sand": {"kind": waiting, "glaze": 0, "from_utc": now, "met": false, "shell": ""}} if waiting != "" else {}
	return s


func shell_point() -> Vector3:
	return main.crabs.shell.global_position + Vector3(0, 0.15, 0)


func touch_ashore(tile: Vector2i, point: Callable, done: Callable, what: String) -> void:
	for d: Vector2i in [Vector2i(1, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(-1, -1), Vector2i(2, 0), Vector2i(0, 2)].filter(func(d: Vector2i) -> bool: return main.shore.can_walk(tile + d)):
		main.walker.enter(tile + d, main.shore.at, main.shore.can_walk)
		main.view.recentre()
		await wait(1.0)
		await bring(func() -> Vector2: return on_screen(point.call()))
		if not in_view(on_screen(point.call())):
			continue
		await tap_at(on_screen(point.call()))
		for n in 30:
			if done.call():
				return
			await wait(0.2)
	check(false, what)


## The one in the list with this name, pressed where it can be seen.
func choose(name: String) -> void:
	for l: Label in main.crabs.book.find_children("*", "Label", true, false):
		if l.text.begins_with(name + "\n"):
			main.crabs.book._slides.ensure_control_visible(l)
			await wait(0.3)
			await tap_at(l.get_global_rect().get_center())
			await wait(0.5)
			return
	check(false, "%s is in the list" % name)


func case_a_sixth_takes_the_place_of_one() -> void:
	await open_home(with(5))
	await go_ashore()
	await wait(1.0)
	await touch_ashore(main.crabs._shell_tile, shell_point, func() -> bool: return button("Not now") != null, "the moss crab comes out")
	await press("Bring it home")
	await until(func() -> bool: return main.crabs.book != null, "the book asks who goes")
	if main.crabs.book == null:
		return
	await picture("who_goes")
	check(sim.crabs.at_home().size() == 5 and sim.crabs.away().is_empty(), "nothing has happened yet")
	var send: Array = buttons(main.crabs.book).filter(func(b: Button) -> bool: return b.text == main.crabs.say("choose_one"))
	check(send.size() == 1 and send[0].disabled, "nobody can be sent by mistake")
	await choose("Number 2")
	await picture("who_goes_chosen")
	await wait(0.1)
	var goes: Array = buttons(main.crabs.book).filter(func(b: Button) -> bool: return b.text.begins_with("Send Number 2 back to"))
	check(goes.size() == 1, "the button says who goes, and where")
	if goes.is_empty():
		return
	await tap_at(goes[0].get_global_rect().get_center())
	await wait(1.0)
	check(main.crabs.book == null, "the book is closed")
	check(sim.crabs.at_home().size() == 5 and sim.crabs.at_home().any(func(c: Dictionary) -> bool: return c.kind == "moss" and c.out), "the new one comes home")
	check(sim.crabs.away().size() == 1 and sim.crabs.away()[0].name == "Number 2", "and the one chosen goes back")
	await picture("sixth_home")
	await wait(2.0)
	await go_home()
	check(main.crabs.at_home.pals.size() == 5, "five are in the garden: %d" % main.crabs.at_home.pals.size())


func case_not_now_sends_nobody_away() -> void:
	await open_home(with(5))
	await go_ashore()
	await wait(1.0)
	await touch_ashore(main.crabs._shell_tile, shell_point, func() -> bool: return button("Not now") != null, "the moss crab comes out")
	await press("Bring it home")
	await until(func() -> bool: return main.crabs.book != null, "the book asks who goes")
	await choose("Number 1")
	var no: Array = buttons(main.crabs.book).filter(func(b: Button) -> bool: return b.text == "Close")
	check(no.size() == 1, "there is a way out")
	await tap_at(no[0].get_global_rect().get_center())
	await wait(1.5)
	check(main.crabs.book == null and sim.crabs.at_home().size() == 5 and sim.crabs.away().is_empty(), "everybody is still at home")
	check(sim.crabs.data.waiting.long_sand.kind == "moss" and main.crabs.shell != null, "and the moss crab is in its shell")


func case_one_that_went_back_is_on_its_beach() -> void:
	await open_home(with(4, "", 2))
	await go_ashore()
	await wait(1.0)
	var there: CrabSettled = main.crabs.settled
	check(there.is_here(), "one of the two is about")
	if not there.is_here():
		return
	var c: Dictionary = there.pal.c
	check(main.crabs.ashore.pals.all(func(p: SmallCrabs.Pal) -> bool: return p.c != c), "and isn't the one that came along")
	await touch_ashore(there.tile, func() -> Vector3: return there.pal.middle(), func() -> bool: return button(main.crabs.say("ask")) != null, "a touch goes over to it")
	await picture("settled")
	await press(main.crabs.say("ask"))
	await wait(1.5)
	check(not Crabs.is_away(c) and sim.crabs.at_home().size() == 5, "it comes home")
	check(not there.is_here(), "and isn't on the beach any more")
	await wait(1.0)
	await go_home()
	check(main.crabs.at_home.pals.any(func(p: SmallCrabs.Pal) -> bool: return p.c == c), "but in the garden")


func case_the_book_sends_back_and_asks_home() -> void:
	await open_home(with(5, "", 1))
	main.crabs.open_book("mine")
	await wait(0.6)
	await picture("mine")
	var gone: Dictionary = sim.crabs.away()[0]
	main.crabs.book.show_crab(int(gone.uid))
	await wait(0.6)
	await picture("page_away")
	await tap_book(main.crabs.say("ask"))
	check(main.crabs.book != null and sim.crabs.away() == [gone], "full, so the book asks who goes")
	await choose("Number 0")
	await tap_book("Send Number 0 back to")
	check(not Crabs.is_away(gone) and sim.crabs.at_home().size() == 5, "they swap")
	check(main.crabs.book != null, "and the book stays open")
	await picture("page_home")
	await tap_book("Send it back to")
	check(Crabs.is_away(gone) and sim.crabs.at_home().size() == 4, "one can go without another coming")
	await tap_book(main.crabs.say("ask"))
	check(not Crabs.is_away(gone), "and with room there is no question")
	main.crabs.close_book()
	await wait(0.5)
	check(main.crabs.at_home.pals.size() == sim.crabs.out().size(), "what the garden shows is right")


func case_more_than_five_stay_until_the_player_chooses() -> void:
	await open_home(with(8, ""))
	check(sim.crabs.at_home().size() == 8, "updating sends nobody away")
	main.crabs.open_book("mine")
	await wait(0.6)
	await picture("too_many")
	await tap_book(main.crabs.say("keep"))
	for i in 6:
		await choose("Number %d" % i)
	await picture("who_stays")
	await tap_book("Keep ")
	check(sim.crabs.at_home().map(func(c: Dictionary) -> String: return c.name) == ["Number 0", "Number 1", "Number 2", "Number 3", "Number 4"], "the first five chosen stay")
	check(sim.crabs.away().size() == 3, "and three are on their beaches")
	main.crabs.close_book()


func tap_book(text: String) -> void:
	var all: Array = buttons(main.crabs.book).filter(func(b: Button) -> bool: return b.text.begins_with(text) and not b.disabled)
	check(not all.is_empty(), "there is a button: %s" % text)
	if all.is_empty():
		return
	var b: Button = all[0]
	if main.crabs.book._slides and main.crabs.book._slides.is_ancestor_of(b):
		main.crabs.book._slides.ensure_control_visible(b)
		await wait(0.3)
	await tap_at(b.get_global_rect().get_center())
	await wait(0.6)
