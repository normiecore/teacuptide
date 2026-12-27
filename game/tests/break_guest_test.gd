extends "res://tests/meet_anytime_test.gd"
## Ben is at Ann's, and his phone goes into his pocket in the middle of everything: for a moment, for a call, for the
## evening, or for good. Whatever happens he can go on or go home, and his own home stays his.
##   scripts/test.py break_guest

const NAPS := [5.0, 30.0, 180.0, 600.0, 18000.0]

var own := ""  ## Ben's home as it was when he set out.


func _initialize() -> void:
	Visits.switched_on = true
	root.add_child(shelf)
	shelf.clock = func() -> float: return phones.values()[0].main.clock.now()
	await set_up(["ann", "ben"])
	if OS.has_environment("ALL"):
		await play([link_later, befriend, on_the_way, in_the_copy, in_company, turning, turning_for_long, restarted, leaving, call_comes, on_a_seat])
	else:  # What once went wrong. The rest has always held, and takes longer.
		await play([befriend, in_the_copy])
	finish("Guest interrupted test")


## Both have a name and visits, and Ann has sent a message.
func invited() -> void:
	if shared() != "":
		return
	await let_visit("ann", "Fern")
	await press("ann", "Add a friend")
	await press("ann", "Send an invitation")
	await until(func() -> bool: return shared() != "", "the message is ready", 40.0)
	await press("ann", "Close")
	await let_visit("ben", "Pip")
	await press("ben", "Close")
	await quiet("ben")


func befriend() -> void:
	if not Visits.pals(phones.ben.sim).is_empty():
		return
	await invited()
	near("ben").use_code(Visits.find_code(shared()))
	await until(func() -> bool: return button("ben", "Visit") != null, "Ben has used it", 40.0)
	await press("ben", "Later")
	await round_of("ben")
	await round_of("ann")
	await quiet("ann")


## The phone was in a pocket this long. Everybody's clock goes on. After half a minute iOS has cut the line.
func nap(who: String, seconds: float, others := true) -> void:
	if seconds >= 30.0:
		wire.drop(who)
	sleep(who, true)
	own_home(who)
	var played := minf(seconds, 70.0 if others else 3.0)  # Long enough for Ann's phone to give him up. The rest is skipped.
	await wait(played)
	if seconds > played:
		for p: Phone in phones.values():
			if others or p.who == who:
				p.main.clock.skipped += seconds - played
	sleep(who, false)
	await wait(1.5)


func shape(home: Dictionary, bag: Dictionary) -> String:
	return str([home.items.map(func(i: Dictionary) -> Array: return [int(i.uid), i.id, int(i.tile[0]), int(i.tile[1])]), home.plants.map(func(i: Dictionary) -> Array: return [int(i.uid), i.id]),
		bag.gifts.keys().map(func(k: String) -> Array: return [k, int(bag.gifts[k])]), bag.stored_items.size()])


## What is on the disk is his, and what he had.
func own_home(who := "ben") -> void:
	var kept := SaveFile.new(phones[who].path).read()
	check(kept.crab.name == "Secret " + who and kept.save_id == "id-" + who, who + "'s save is theirs")
	if own != "" and who == "ben":
		var now := shape(kept.home, kept.bag)
		check(now == own, "nothing in it has changed: %s, was %s" % [now, own])


func remember() -> void:
	phones.ben.main.save()
	var kept := SaveFile.new(phones.ben.path).read()
	own = shape(kept.home, kept.bag)


## Home by what can be touched: up from the beach, and then the same button in the garden.
func home_by_button(what: String) -> void:
	var main: Node = phones.ben.main
	main.hud.close()
	if main.shore:
		await until(func() -> bool: return main.hud.way_home.modulate.a > 0.8, what + ": the way up shows", 10.0)
		await tap_at("ben", main.hud.way_home.covers().get_center())
		await until(func() -> bool: return main.shore == null and main.mode == main.Mode.VISITING, what + ": he comes up")
	if main.mode == main.Mode.VISITING:
		await until(func() -> bool: return main.hud.way_home.modulate.a > 0.8, what + ": the way home shows", 10.0)
		await tap_at("ben", main.hud.way_home.covers().get_center())
		await press("ben", "Walk home")
	await until(func() -> bool: return main.mode == main.Mode.HOME and not main.together.away.on() and main.home.visible, what + ": Ben gets home", 20.0)
	check(main.here_sim() == main.sim and not main.together._turning, what + ": and it is his")
	check(main.clock.now() - main.sim.state.last_seen_utc < 5.0, what + ": which is up to date")


func go_there() -> void:
	near("ben").go(pal("ben"))
	await until(func() -> bool: return phones.ben.main.mode == phones.ben.main.Mode.VISITING, "Ben is at Ann's", 60.0)
	await quiet("ben")


func meet_there() -> void:
	await until(func() -> bool: return "ben" in names_of("ann") and "ann" in names_of("ben") and away("ben").pal.is_empty(), "they see each other", 150.0)


## A phone that has had the game in the background since this morning, and a touch on the invitation.
func link_later() -> void:
	await invited()
	await wait(2.0)
	sleep("ben", true)
	phones.ben.main.clock.skipped += 600.0
	phones.ann.main.clock.skipped += 600.0
	await wait(1.0)
	sleep("ben", false)
	open_by("ben", "teacuptide://visit/" + Visits.find_code(shared()))
	await until(func() -> bool: return button("ben", "Say yes") != null, "the question comes", 10.0)
	await wait(4.0)
	check(button("ben", "Say yes") != null, "and is still there: \"%s\" link \"%s\"" % [toast("ben"), phones.ben.main.backup.link])
	if button("ben", "Say yes"):
		await press("ben", "Say yes")
		await until(func() -> bool: return button("ben", "Visit") != null, "he is in", 40.0)
		await press("ben", "Later")
		await round_of("ben")
		await round_of("ann")
		await quiet("ann")


func on_the_way() -> void:
	out("ann")
	remember()
	for seconds: float in NAPS:
		await quiet("ben")
		near("ben").copies.clear()
		near("ben").go(pal("ben"))
		await nap("ben", seconds, false)
		await wait(4.0)
		print("  looking, %d: mode %d" % [seconds, phones.ben.main.mode])
		if phones.ben.main.mode != phones.ben.main.Mode.VISITING:
			await go_there()
		await home_by_button("looking %d" % seconds)
	for seconds: float in NAPS:
		await quiet("ben")
		near("ben").go(pal("ben"))
		await until(func() -> bool: return phones.ben.main.mode == phones.ben.main.Mode.MOVING, "the page turns")
		await nap("ben", seconds, false)
		await wait(4.0)
		print("  page, %d: mode %d" % [seconds, phones.ben.main.mode])
		check(phones.ben.main.mode == phones.ben.main.Mode.VISITING, "he gets there")
		await home_by_button("page %d" % seconds)


func things_to_do() -> Dictionary:
	var main: Node = phones.ben.main
	return {
		"standing": func() -> void: await wait(0.1),
		"stairs": func() -> void:
			main.walker.go([main.free_tile_near(Vector2i(2, 9))] as Array[Vector2i], false)
			await wait(0.6),
		"sitting": func() -> void:
			main.person.action = "floor"
			await wait(0.5),
		"wrapping": func() -> void:
			main.together.giving.page.begin()
			await wait(0.5)
			check(main.hud.is_open(), "the wrapping is up"),
		"book": func() -> void:
			main.together.guests.ask()
			await wait(0.5)
			check(main.hud.is_open(), "the book is up"),
	}


func in_the_copy() -> void:
	out("ann")  # At home her phone may answer meanwhile, and then this is a visit and no copy.
	var main: Node = phones.ben.main
	phones.ben.sim.state.bag.gifts["ginger"] = 3
	remember()
	await go_there()
	for what: String in things_to_do():
		for seconds: float in [30.0, 18000.0]:
			await things_to_do()[what].call()
			await nap("ben", seconds, false)
			check(main.mode == main.Mode.VISITING and not away("ben").pal.is_empty(), "%s %d: he is still there" % [what, seconds])
			main.hud.close()
	await wait(6.0)
	check(absf(wrapf(away("ben").hour - main.clock.light_hour(), -12.0, 12.0)) < 0.5, "it is as late there as it is: %.1f, not %.1f" % [away("ben").hour, main.clock.light_hour()])
	await quiet("ben")
	await picture("ben", "way_home")
	away("ben").go_down()
	await nap("ben", 18000.0, false)
	await until(func() -> bool: return main.shore != null and main.mode == main.Mode.VISITING, "he gets to the beach")
	await nap("ben", 600.0, false)
	check(main.shore != null and main.mode == main.Mode.VISITING, "and is still there")
	await home_by_button("beach")
	main.together.go_home()
	await until(func() -> bool: return main.mode == main.Mode.HOME, "home")


func in_company() -> void:
	var main: Node = phones.ben.main
	remember()
	out("ann", false)
	await go_there()
	await meet_there()
	for what: String in things_to_do():
		for seconds: float in ([5.0, 180.0] if what != "standing" else NAPS):
			await things_to_do()[what].call()
			await nap("ben", seconds)
			check(main.mode == main.Mode.VISITING, "%s %d: he is there" % [what, seconds])
			main.hud.close()
			var t0: float = main.time()
			await meet_there()
			print("  %s, %d: together after %.0f s" % [what, seconds, main.time() - t0])
	await home_by_button("company")
	await until(func() -> bool: return party("ann") == null, "Ann is alone again", 90.0)


## The giant crab has walked on since the copy was kept, so a page turns when Ann comes home, and she goes just then.
func turning() -> void:
	await _turned(func() -> void: party("ben").lost("ann", "left"))


func turning_for_long() -> void:
	await _turned(func() -> void: await nap("ben", 60.0))


func _turned(what: Callable) -> void:
	var main: Node = phones.ben.main
	out("ann")
	await go_there()
	away("ben").sim.state.crab.place = main.content.landings().filter(func(p: String) -> bool: return p != away("ben").sim.state.crab.place)[0]
	out("ann", false)
	await until(func() -> bool: return main.together._turning, "the page turns when she comes home", 150.0)
	await what.call()
	await wait(3.0)
	print("  turned: mode %d pal %s party %s" % [main.mode, not away("ben").pal.is_empty(), party("ben") != null])
	await home_by_button("a page that turned for nothing")
	await until(func() -> bool: return party("ann") == null, "Ann is alone again", 90.0)


## iOS ends the game while it is in the background, and Ben opens it again.
func reopen(who: String) -> void:
	var p: Phone = phones[who]
	wire.drop(who)
	sleep(who, true)
	own_home(who)
	var gone := p.main  # Only stopped, because the phones here share a few models. Nothing it does later reaches the disk.
	gone.save_file = SaveFile.new(p.path + ".gone")
	await wait(1.0)
	wire.asleep.erase(who)
	p.view = SubViewport.new()
	p.view.size = SIZE
	p.view.own_world_3d = true
	p.view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(p.view)
	p.apple = new_apple()
	p.apple.who = who
	p.apple.wire = wire
	wire.links[who] = p.apple
	p.main = (load("res://main.tscn") as PackedScene).instantiate()
	p.main.save_file = SaveFile.new(p.path)
	p.main.backup.apple = p.apple
	p.view.add_child(p.main)
	await until(func() -> bool: return p.main.mode == p.main.Mode.HOME, who + "'s home opens")
	show_screen(p, false)
	await wait(1.0)


func restarted() -> void:
	phones.ben.sim.state.bag.gifts["ginger"] = 3
	remember()
	for there: String in ["copy", "company", "beach"]:
		out("ann", there != "company")
		await go_there()
		if there == "company":
			await meet_there()
		if there == "beach":
			away("ben").go_down()
			await wait(3.0)
		await reopen("ben")
		check(phones.ben.main.home.visible and not away("ben").on(), there + ": he wakes at home")
		own_home()
	out("ann", false)
	await go_there()
	await meet_there()
	await home_by_button("after a restart")


func leaving() -> void:
	remember()
	for seconds: float in NAPS:
		await go_there()
		phones.ben.main.together.go_home()
		await wait(0.2)
		await nap("ben", seconds, false)
		await wait(3.0)
		check(phones.ben.main.mode == phones.ben.main.Mode.HOME and not away("ben").on(), "he is home after %d" % seconds)
		own_home()


## A call that covers the game: it stands still, and nothing says that it was put away.
func call_comes() -> void:
	var main: Node = phones.ben.main
	await go_there()
	await meet_there()
	for seconds: float in [5.0, 30.0, 70.0]:
		main.notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
		main.process_mode = Node.PROCESS_MODE_DISABLED
		wire.asleep.ben = true
		own_home()
		await wait(seconds)
		wire.asleep.erase("ben")
		main.process_mode = Node.PROCESS_MODE_INHERIT
		main.notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_IN)
		await wait(2.0)
		var t0: float = main.time()
		await meet_there()
		print("  call of %d: together after %.0f s" % [seconds, main.time() - t0])
	await home_by_button("after a call")


## On Ann's bench.
func on_a_seat() -> void:
	var main: Node = phones.ben.main
	remember()
	await go_there()
	await meet_there()
	var bench := put("bench")
	await until(func() -> bool: return away("ben").home.things.has(int(bench.uid)), "Ben sees the bench")
	main.uses.sit(away("ben").sim.by_uid(int(bench.uid)))
	await until(func() -> bool: return main.person.action == "sit", "he sits")
	for seconds: float in [5.0, 180.0]:
		await nap("ben", seconds)
		await meet_there()
		check(main.mode == main.Mode.VISITING and not main.together._turning, "on a bench %d: he is there" % seconds)
	await home_by_button("a seat")
