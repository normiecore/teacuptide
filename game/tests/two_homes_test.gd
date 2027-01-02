extends "res://tests/visits_play_test.gd"
## Ann has two homes and Ben is her friend: whole games on pretend phones. She begins a second home and goes back, and he finds
## her at whichever she played last. Then her first home is open on a tablet while the second is on her phone.
##   scripts/test.py two_homes

var _first := {}  ## Her first home as it is on her phone, for the tablet.


func _initialize() -> void:
	Visits.switched_on = true
	root.add_child(shelf)
	shelf.clock = func() -> float: return phones.values()[0].main.clock.now()
	await set_up(["ann", "ben"])
	await play([friends_first, a_second_home, ben_comes_by, back_to_the_first, on_two_phones])
	finish("Two homes test")


func home_for(who: String) -> Dictionary:
	return _first if who == "pad" else super(who)


func turn_on(who: String) -> void:
	await super(who)
	if who == "pad":
		phones.pad.apple.account = "ann"


func parcels(who: String) -> int:
	return Rooms.items(phones[who].sim).filter(func(i: Dictionary) -> bool: return i.id == Friends.PARCEL).size()


## What Ben would see at her place.
func seen_by_ben() -> String:
	await round_of("ben")
	return near("ben").copies.values()[0].mark if near("ben").copies.size() == 1 else ""


func mark(who: String) -> String:
	return Along.mark_of(phones[who].sim.state)


func give(who: String, by_hand: bool) -> void:
	var sim: Sim = phones[who].sim
	sim.state.bag.gifts["ginger"] = 1
	check(Visits.leave_gift(sim, pal(who), {"kind": "gift", "id": "ginger"}, Vector2i(3, 4), phones[who].main.clock.now(), not by_hand, near(who).copies.values()[0].mark), who + " leaves a present")


func friends_first() -> void:
	for who: String in ["ann", "ben"]:
		await friends_page(who)
		await type_name(who, "Fern" if who == "ann" else "Pip")
		await press(who, "Let friends visit")
		await press(who, "Close")
	await friends_page("ann")
	await press("ann", "Add a friend")
	await press("ann", "Send an invitation")
	await until(func() -> bool: return phones.ann.apple.said != "", "Ann has an invitation", 40.0)
	await press("ann", "Close")
	near("ben").use_code(Visits.find_code(phones.ann.apple.said))
	await until(func() -> bool: return button("ben", "Visit") != null, "Ben has used it", 40.0)
	await press("ben", "Later")
	await round_of("ben")
	await round_of("ann")
	check(Visits.pals(phones.ann.sim).size() == 1 and await seen_by_ben() == mark("ann"), "they are friends, and he can go to her home")
	phones.ann.sim.state[PlayerId.PART] = {"key": "a".repeat(64)}


func a_second_home() -> void:
	var was := mark("ann")
	var mine := code("ann")
	give("ben", true)  # Before he can know.
	await round_of("ben")
	phones.ann.main.start_again()
	await until(func() -> bool: return mark("ann") != was and phones.ann.main.mode != phones.ann.main.Mode.LOADING, "a second home is open", 60.0)
	phones.ann.sim.mark_seen("water")  # Past the first minutes, in which nobody calls.
	phones.ann.main.save()
	phones.ann.main.swap_home(0.0)
	await until(func() -> bool: return phones.ann.main.mode == phones.ann.main.Mode.HOME, "she is up", 60.0)
	check(code("ann") == mine and Visits.pals(phones.ann.sim).size() == 1 and Friends.me(phones.ann.sim) == "Fern", "Ben has come along, and nobody asks who she is")
	check(near("ann").is_open(), "and visits are on")
	await round_of("ann")
	check(parcels("ann") == 1, "what he left at the first waits at the second")
	check(await seen_by_ben() == mark("ann"), "he sees the second")
	check(by("ann").filter(func(id: String) -> bool: return id.begins_with("copy-")).size() == 1, "and there is one copy for him, as ever: %s" % [by("ann")])
	phones.ann.main.save()
	_first = phones.ann.main.backup.spares().map(HomeCopies.open)[-1]
	check(_first.get("save_id") != phones.ann.sim.state.save_id, "the first is put by")


func ben_comes_by() -> void:
	check(Visits.can_leave_gift(pal("ben")), "Ben knows that his present was found")
	give("ben", false)
	await round_of("ben")
	await round_of("ann")
	check(parcels("ann") == 2, "the next comes too")


func back_to_the_first() -> void:
	var was := mark("ann")
	var main: Node = phones.ann.main
	main.backup.take(main.backup.spares()[-1])
	await until(func() -> bool: return mark("ann") != was and main.mode != main.Mode.LOADING, "the first home is open again", 60.0)
	await round_of("ann")
	check(parcels("ann") == 0 and Visits.pals(phones.ann.sim).size() == 1, "nothing he left at the second is here as well")
	check(await seen_by_ben() == mark("ann") and mark("ann") == Along.mark_of(_first), "and he sees the first")


## Her phone goes to the second home again, and the first goes on where it was on a tablet.
func on_two_phones() -> void:
	var main: Node = phones.ann.main
	var was := mark("ann")
	_first = SaveFile.decode(SaveFile.encode(phones.ann.sim.state))
	main.backup.take(main.backup.spares().filter(func(c: Dictionary) -> bool: return c.home != phones.ann.sim.state.save_id)[-1])
	await until(func() -> bool: return mark("ann") != was and main.mode != main.Mode.LOADING, "the second is open on her phone", 60.0)
	await turn_on("pad")
	check(mark("pad") != mark("ann") and code("pad") == code("ann"), "the first is open on the tablet")
	var had := parcels("ann")
	await round_of("pad")
	await round_of("ann")
	check(await seen_by_ben() == mark("ann"), "Ben sees the one that was played last")
	await round_of("pad")
	check(await seen_by_ben() == mark("pad"), "also when that is the tablet")
	give("ben", true)
	await round_of("ben")
	await round_of("ann")
	await round_of("pad")
	await round_of("ann")
	check(parcels("ann") == had + 1 and parcels("pad") == 0, "a present comes to one of them: %d and %d" % [parcels("ann") - had, parcels("pad")])
	await round_of("ben")
	check(Visits.can_leave_gift(pal("ben")), "Ben hears that it was found")
	# While an invitation is out a phone looks at its door once a minute by itself. If that falls in the tablet's round, both
	# read the door before either gate says so, and the present is at both: two phones at the same second, which this isn't about.
	near("ann")._next_door = Neighbours.DOOR_EVERY
	give("ben", true)
	await round_of("ben")
	await round_of("pad")
	await round_of("ann")
	check(parcels("ann") == had + 1 and parcels("pad") == 1, "the next to the other: %d and %d" % [parcels("ann") - had, parcels("pad")])
	Visits.let_go(phones.pad.sim, pal("pad"))
	await round_of("pad")
	await round_of("ann")
	check(Visits.pals(phones.ann.sim).is_empty() and Visits.of(phones.ann.sim).key == Visits.of(phones.pad.sim).key, "and whoever is let go on one is gone from both")
