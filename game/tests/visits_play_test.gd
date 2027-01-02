extends "res://tests/together_test.gd"
## Friends who are never on at the same time: two whole games on pretend phones, with a pretend iCloud between them where
## only whoever made a record can change it. Ben types Ann's code, goes over while she is out, and she finds what he left.
##   godot --headless --path game -s res://tests/visits_play_test.gd
## Takes the same extras as together_test.gd, except ONLY.


const PretendLock := preload("res://tests/pretend_lock.gd")
const PretendCloud := preload("res://tests/pretend_cloud.gd")


var shelf := PretendCloud.Records.new()


func _init() -> void:
	Story.switch(false)  # A new home that skips its first hour: with the story, that hour and the parts after it still hold back what this is about.


func new_apple() -> Pretend:
	var c := PretendCloud.Cloud.new()
	c.shelf = shelf
	return c


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	pictures = args[0] if args.size() else ""
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 7)
	await process_frame
	root.size = SIZE
	Engine.time_scale = 4.0
	Visits.switched_on = true
	Friends.switched_on = false
	root.add_child(wire)
	doorman.phones = phones
	root.add_child(doorman)
	root.add_child(shelf)
	shelf.clock = func() -> float: return phones.ann.main.clock.now()
	for who: String in ["ann", "ben"]:
		await turn_on(who)
		phones[who].main.nipper.body.visible = true
		Kin.of(phones[who].sim).came = true  # Or somebody small may turn up, and be told of, over what is read here.
	for step: Callable in [asking, a_code, knocking, news, going_over, their_beach, walking_home, found, shells, no_signal, cancelling, both, letting_go, postcard, new_home, stopping, after]:
		var before := failures.size()
		await step.call()
		print(("ok      " if failures.size() == before else "FAILED  ") + step.get_method())
		if failures.size() > 8:
			break
	for p: Phone in phones.values():
		DirAccess.remove_absolute(p.path)
	for f in failures:
		printerr("FAILED: " + f)
	print("Visits play test passed" if failures.is_empty() else "Visits play test failed")
	quit(0 if failures.is_empty() else 1)


func near(who: String) -> Neighbours:
	return phones[who].main.together.neighbours


func pal(who: String) -> Dictionary:
	return Visits.pals(phones[who].sim)[0]


func code(who: String) -> String:
	return Visits.of(phones[who].sim).code


func by(who: String) -> Array:
	return shelf.records.keys().filter(func(id: String) -> bool: return shelf.records[id].by == who)


func round_of(who: String) -> void:
	await until(func() -> bool: return not near(who)._busy, who + " is done with the last round")
	near(who)._kept_at = -INF
	near(who)._next = 0.0
	await until(func() -> bool: return near(who)._busy, who + " starts a round")
	await until(func() -> bool: return not near(who)._busy, who + "'s round ends", 60.0)


func toast(who: String) -> String:
	return phones[who].main.hud.toast_text()


## Closes whatever Nipper or a sheet has up.
func quiet(who: String) -> void:
	phones[who].main.hud.close()
	phones[who].main.hud.hush()
	await calm(who)


func type(who: String, text: String) -> void:
	phones[who].main.hud.find_children("*", "LineEdit", true, false).filter(func(l: Node) -> bool: return not l.is_queued_for_deletion())[-1].text = text


func read_page(who: String) -> String:
	var out := []
	for l: Label in phones[who].main.hud.find_children("*", "Label", true, false):
		if l.is_visible_in_tree() and not l.is_queued_for_deletion():
			out.append(l.text)
	return "\n".join(out)


## A picture of one thing, from beside it.
func close_up(who: String, at: Vector3, what: String) -> void:
	if pictures == "":
		return
	var cam := Camera3D.new()
	phones[who].main.look.stage.add_child(cam)
	cam.fov = 30.0
	cam.look_at_from_position(at + Vector3(1.2, 2.0, 2.6), at + Vector3(0, 0.2, 0))
	cam.make_current()
	await picture(who, what)
	phones[who].main.view.make_current()
	cam.queue_free()


# --- What happens -------------------------------------------------------------------------------------------------


func asking() -> void:
	await wait(8.0)
	check(shelf.records.is_empty(), "nothing is kept before anybody has said yes")
	for who: String in ["ann", "ben"]:
		await friends_page(who)
		await type_name(who, "Fern" if who == "ann" else "Pip")
		check(read_page(who).contains("iCloud"), "the page says where the copy goes")
		await picture(who, "ask")
		await fits(who, "the question")
		check(shelf.records.is_empty() or who == "ben", "still nothing")
		await press(who, "Let friends visit")
		check(button(who, "Add a friend") != null, "the next thing is to add somebody")
		await picture(who, "my_code")
		await fits(who, "my code")
		await until(func() -> bool: return shelf.records.has(Visits.home_record(code(who))), who + "'s home is kept")
		await press(who, "Close")
	for id: String in shelf.records:
		check(id.begins_with("home-") != JSON.parse_string(shelf.records[id].text).has("home"), "the home isn't kept under the code: " + id)
		var all: String = shelf.records[id].text + JSON.stringify(Party.unpack(JSON.parse_string(shelf.records[id].text).get("home", "")))
		for secret: String in ["Secret", "Private", "Real Name", "id-ann", "id-ben"]:
			check(secret not in all, secret + " never leaves a phone")


func a_code() -> void:
	await friends_page("ben")
	await press("ben", "Add a friend")
	await picture("ben", "type")
	await fits("ben", "typing a code")
	type("ben", "K7Q F2M")
	await press("ben", "Go")
	check(read_page("ben").contains("no whole code"), "a slip is pointed out")
	await fits("ben", "a slip")
	type("ben", code("ben"))
	await press("ben", "Go")
	check(read_page("ben").contains("That's your own"), "so is his own")
	type("ben", Visits.new_code())
	await press("ben", "Go")
	await until(func() -> bool: return button("ben", "Try again") != null, "nobody has that one")
	await fits("ben", "nobody there")
	await press("ben", "Try again")
	type("ben", Visits.written(code("ann")).to_lower())
	await press("ben", "Go")
	# Until she lets him in he reads a name off the list, not the one she typed.
	var listed := Friends.name_of(Friends.outside(phones.ann.sim))
	check(listed != "Fern", "the name she typed is held back")
	await until(func() -> bool: return read_page("ben").contains("knocked at " + listed), "Ben has knocked at Ann's")
	await picture("ben", "knocked")
	await fits("ben", "a knock")
	await press("ben", "Close")
	check(phones.ben.sim.stored_count(Visits.HALF) == 0, "nothing else has happened")
	await until(func() -> bool: return shelf.records.has(Visits.door_record(code("ann"), 0)), "his note is at Ann's door")
	var standing: String = shelf.records[Visits.door_record(code("ann"), 0)].text
	check(Visits.locked_in(standing) != "" and code("ben") not in standing and "shut" not in standing, "locked, so that only Ann's phone can read it")
	await round_of("ben")
	check(near("ben").copies.is_empty() and Visits.friends(phones.ben.sim).is_empty(), "he can't see her home")
	await friends_page("ben")
	await press("ben", listed)
	await picture("ben", "waiting")
	await fits("ben", "waiting")
	check(button("ben", "Visit") == null, "or go there")
	await press("ben", "Back")
	await press("ben", "Close")


## Ann hears of it once, leaves it, and nothing comes of that. Then she lets him in.
func knocking() -> void:
	await round_of("ann")
	var ann: Sim = phones.ann.sim
	check(Visits.pals(ann).is_empty() and Visits.knocks(ann).size() == 1 and ann.stored_count(Visits.HALF) == 0, "Ann has a knock and no friend yet")
	await until(func() -> bool:
		phones.ann.main.travel.untouched = 2.0  # While somebody rests, he keeps it for later.
		return toast("ann").contains("would like to visit"), "Nipper mentions it", 60.0)
	await picture("ann", "knock_new")
	await quiet("ann")
	await round_of("ann")
	check(not phones.ann.main.nipper.has_something_to_say() and near("ann")._heard.is_empty(), "once")
	await friends_page("ann")
	await picture("ann", "knock_page")
	await fits("ann", "somebody at the door")
	await press("ann", "Pip")
	check(read_page("ann").contains(Visits.written(code("ben"))), "she can check whose code it is")
	await picture("ann", "knock_ask")
	await fits("ann", "letting somebody in")
	await press("ann", "Leave it for now")
	await round_of("ann")
	await round_of("ben")
	check(near("ben").copies.is_empty() and "Fern" not in toast("ben"), "Ben hears nothing of that")
	await friends_page("ann")
	await press("ann", "Pip")
	await press("ann", "Let them in")
	await picture("ann", "pal_made")
	await fits("ann", "a new friend")
	check(ann.stored_count(Visits.HALF) == 1 and Visits.pals(ann).size() == 1 and Visits.knocks(ann).is_empty(), "Ann has a friend and half a shell")
	await press("ann", "Lovely")


func news() -> void:
	await round_of("ann")
	await round_of("ben")
	check(phones.ben.sim.stored_count(Visits.HALF) == 1 and Visits.friends(phones.ben.sim).size() == 1, "Ben has a friend and the other half")
	await until(func() -> bool:
		phones.ben.main.travel.untouched = 2.0
		return toast("ben").contains("Fern has let you in"), "Nipper says so", 40.0)
	await picture("ben", "pal_in")
	await round_of("ann")
	await round_of("ben")
	check(near("ben").copies.size() == 1 and near("ann").copies.size() == 1, "each knows the other's home")
	for who: String in ["ann", "ben"]:
		await round_of(who)
		check(JSON.parse_string(shelf.records[Visits.home_record(code(who))].text).yes.is_empty(), "and no key is left at " + who + "'s gate")
		for id: String in shelf.records:
			check(Visits.of(phones[who].sim).key not in shelf.records[id].text, "nor was it ever there to read: " + id)
	check(phones.ben.sim.shells_glow, "Ben's shell glows, because Ann was home")


func going_over() -> void:
	var main: Node = phones.ben.main
	await quiet("ben")
	var plant: Dictionary = phones.ann.sim.state.home.plants[0]
	plant.merge({"stage": 1, "cared_this_stage": false, "stage_ready_utc": null}, true)
	phones.ann.main.home.refresh()
	await round_of("ann")
	await round_of("ben")
	phones.ben.sim.state.bag.gifts["ginger"] = 3
	await until(func() -> bool: return near("ben")._far != null and near("ben")._far.visible, "Ann's home is out at sea")
	near("ben").look_out()
	await wait(3.0)
	await picture("ben", "looking")
	for i in 24:
		var at: Vector2 = on_screen("ben", near("ben").far_middle())
		if not main.view.is_position_behind(near("ben").far_middle()) and Rect2(20, 100, 350, 600).has_point(at):
			near("ben").tap_far(at)
			if main.hud.is_open():
				break
		main.view.turn += 0.25
		await wait(0.4)
	check(button("ben", "Visit") != null, "a touch on it asks whether to go")
	await picture("ben", "far")
	await fits("ben", "going over")
	await press("ben", "Not now")
	await picture("ben", "horizon")
	await calm("ben")
	await tap_at("ben", on_screen("ben", near("ben").far_middle()))
	await press("ben", "Visit")
	await until(func() -> bool: return main.mode == main.Mode.VISITING, "Ben is at Ann's")
	check(away("ben").home.things.size() == phones.ann.main.home.things.size() and not main.home.visible, "with her things about")
	check(toast("ben").contains("Fern"), "whose home it is: " + toast("ben"))
	await wait(1.0)
	await picture("ben", "over")
	await quiet("ben")
	var uid := int(plant.uid)
	check(away("ben").sim.can_care(away("ben").sim.by_uid(uid)), "something wants water")
	await tap_thing("ben", uid)
	await until(func() -> bool: return not away("ben").sim.can_care(away("ben").sim.by_uid(uid)), "Ben waters it")
	phones.ben.sim.state.bag.materials.driftwood = 9
	var page: GiftPage = main.together.giving.page
	page.begin()
	await wait(0.5)
	for t: GiftPage.Tile in page._tiles:
		if t.line.id in ["ginger", "driftwood"] and t.line.kind in ["gift", "material"]:
			page._put_in(t)
	page._change(4)
	await press("ben", "Give")
	check(int(phones.ben.sim.state.bag.gifts.ginger) == 2 and int(phones.ben.sim.state.bag.materials.driftwood) == 4, "he leaves a present of two things")
	check(away("ben").sim.state.home.items.any(func(i: Dictionary) -> bool: return i.id == "parcel"), "and it stands there")
	var uids: Array = (away("ben").sim.state.home.items + away("ben").sim.state.home.plants).map(func(t: Dictionary) -> int: return int(t.uid))
	check(uids.all(func(n: int) -> bool: return uids.count(n) == 1) and away("ben").home.things.size() == uids.size(), "beside all that stood there before: %s" % [uids])
	await wait(1.0)
	await picture("ben", "left_gift")
	await pull_out("ben", "gift", "ginger")
	await wait(1.0)
	check(int(phones.ben.sim.state.bag.gifts.ginger) == 2, "one at a time")
	page.begin()
	check(not page.is_up() and toast("ben").contains("parcel"), "nor does he wrap one for nothing: " + toast("ben"))
	await quiet("ben")
	check(phones.ann.sim.can_care(plant), "at Ann's nothing has changed yet")


func their_beach() -> void:
	var main: Node = phones.ben.main
	var mine: String = JSON.stringify(phones.ben.sim.crabs.data.waiting)
	await friends_page("ben")
	await picture("ben", "out_page")
	await fits("ben", "a friend's home")
	check(button("ben", "Down to the beach") != null, "the way down is on the page")
	await quiet("ben")
	main.view.recentre()
	await wait(1.5)
	away("ben").tap(on_screen("ben", away("ben").home.global_transform * (Home.LADDER + Vector3(0, 0.3, 0.4))), Vector3(0, 60, 0), Vector3.UP)
	await until(func() -> bool: return main.shore != null and main.mode == main.Mode.VISITING, "Ben is on Ann's beach")
	await wait(2.0)
	await picture("ben", "beach")
	check(main.person.get_parent() == main.shore, "he stands on it")
	var uid := Visits.BEACH + str(int(pal("ben").uid))
	await until(func() -> bool: return phones.ben.sim.crabs.data.waiting.has(uid), "somebody waits in a shell")
	await quiet("ben")
	var from: Vector2i = main.walker.tile
	for y in range(from.y - 3, from.y + 4):
		var to := Vector2i(from.x + 2, y)
		if main.shore.can_walk(to):
			main.walker.go([to] as Array[Vector2i], false)
			await until(func() -> bool: return not main.walker.is_walking(), "he walks")
			break
	check(main.walker.tile != from, "he can walk about: %s" % [main.walker.tile])
	var was: Dictionary = JSON.parse_string(mine)
	for place: String in was:
		check(JSON.parse_string(JSON.stringify(phones.ben.sim.crabs.data.waiting.get(place))) == was[place], "his own beach is as it was")
	await friends_page("ben")
	await press("ben", "Back up to the garden")
	await until(func() -> bool: return main.shore == null and main.mode == main.Mode.VISITING, "and back up")
	check(main.person.get_parent() == away("ben").home and phones.ben.sim.crabs.abroad.is_empty(), "in the garden")


func walking_home() -> void:
	var main: Node = phones.ben.main
	await friends_page("ben")
	await press("ben", "Walk home")
	await until(func() -> bool: return main.mode == main.Mode.HOME, "Ben is home")
	check(main.home.visible and main.person.get_parent() == main.home and not away("ben").on(), "at his own")
	check(toast("ben").contains("parcel"), "and hears that it will be found: " + toast("ben"))
	await round_of("ben")
	check(pal("ben").sent == pal("ben").n, "his note is sent")


func found() -> void:
	var ann: Sim = phones.ann.sim
	var plant: Dictionary = ann.state.home.plants[0]
	await round_of("ann")
	check(ann.state.home.items.any(func(i: Dictionary) -> bool: return i.id == "parcel" and i.from == "=Pip"), "Ann finds a parcel")
	check(not ann.can_care(plant), "and a watered plant")
	phones.ann.main.travel.touched()  # While somebody rests, he keeps it for later.
	await until(func() -> bool: return toast("ann").contains("came by while you were out"), "Nipper tells her", 40.0)
	await picture("ann", "came_by")
	await until(func() -> bool: return near("ann")._prints.size() == 1, "there are tracks")
	await quiet("ann")
	near("ann").tap_prints(on_screen("ann", near("ann")._prints[0][0].global_position))
	check(toast("ann").begins_with("Pip was here today"), "they say who and when: " + toast("ann"))
	await quiet("ann")
	var at: Vector3 = near("ann")._prints[0][0].global_position
	await close_up("ann", at, "tracks")
	check(at.y > 0.0, "on the ground")
	var parcel: Dictionary = ann.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "parcel")[0]
	var had := int(ann.state.bag.gifts.get("ginger", 0))
	await tap_thing("ann", int(parcel.uid))
	await until(func() -> bool: return button("ann", "Take all") != null, "she sees what is in it")
	await press("ann", "Take all")
	await until(func() -> bool: return int(ann.state.bag.gifts.get("ginger", 0)) == had + 1, "she opens it")
	await until(func() -> bool: return button("ann", "Give something back") != null, "and could give something back to him, who isn't here")
	await press("ann", "Close")
	await round_of("ann")
	await round_of("ben")
	check(Visits.can_leave_gift(pal("ben")), "Ben can leave another")
	var things: int = ann.state.home.items.size()
	await round_of("ann")
	check(ann.state.home.items.size() == things, "nothing comes twice")


func shells() -> void:
	var main: Node = phones.ben.main
	await quiet("ben")
	var tile: Variant = Friends.room_for(phones.ben.sim, Visits.HALF, Vector2i(3, 3), {main.walker.tile: true})
	check(tile != null, "there is room for the shell")
	if tile == null:
		return
	var half: Dictionary = phones.ben.sim.place_stored(Visits.HALF, tile, 0, main.clock.now())
	main.home.refresh()
	await wait(1.0)
	await close_up("ben", main.home.things[int(half.uid)].global_position, "shell_lit")
	await tap_thing("ben", int(half.uid))
	await until(func() -> bool: return toast("ben").contains("was home not long ago"), "the shell says who is home")
	var kept: Variant = pal("ben").seen_utc
	pal("ben").seen_utc = 5.0
	await wait(2.5)
	check(not phones.ben.sim.shells_glow, "it goes out when nobody is")
	await quiet("ben")
	main.view.ease_to({"tilt": 0.0}, 0.5)  # Down from the horizon again.
	await wait(1.0)
	await picture("ben", "shell_dark")
	await tap_thing("ben", int(half.uid))
	await until(func() -> bool: return toast("ben").contains("will turn up"), "and says so")
	check(not near("ben")._far.visible, "with nothing out at sea")
	pal("ben").seen_utc = kept
	await quiet("ben")


func no_signal() -> void:
	shelf.down = true
	await round_of("ben")
	check(not near("ben").copies.is_empty(), "Ann's home is still remembered")
	await friends_page("ben")
	await press("ben", "Add a friend")
	type("ben", Visits.new_code())
	await press("ben", "Go")
	await until(func() -> bool: return button("ben", "Try again") != null, "the code page gives up")
	check(read_page("ben").contains("isn't answering"), "and says why")
	await press("ben", "Close")
	await friends_page("ben")
	await press("ben", "Fern")
	await press("ben", "Visit")
	await until(func() -> bool: return phones.ben.main.mode == phones.ben.main.Mode.VISITING, "he can still go over")
	await friends_page("ben")
	await press("ben", "Walk home")
	await until(func() -> bool: return phones.ben.main.mode == phones.ben.main.Mode.HOME, "and home")
	check(int(pal("ben").sent) != int(pal("ben").n), "what he left waits")
	shelf.down = false
	await round_of("ben")
	check(int(pal("ben").sent) == int(pal("ben").n), "until there is a signal")


## The game goes to the pocket in the middle of a visit, on the beach. Nothing is lost.
func cancelling() -> void:
	var main: Node = phones.ben.main
	await quiet("ben")
	near("ben").go(pal("ben"))
	await until(func() -> bool: return main.mode == main.Mode.VISITING, "over again")
	var guests: GuestPages = main.together.guests
	check(guests.can_write(), "there is a guest book, though Ann is out")
	guests.write("moon", "")
	main.together.go_home()
	await until(func() -> bool: return main.mode == main.Mode.HOME, "home after writing", 40.0)
	await wait(1.0)
	near("ben").go(pal("ben"))
	await until(func() -> bool: return main.mode == main.Mode.VISITING, "and over once more", 40.0)
	guests.write("boat", "")
	check(GuestBook.left(phones.ben.sim).map(func(p: Dictionary) -> String: return p.stamp) == ["moon", "boat"], "each visit has a page of its own")
	main.together.away.go_down()
	await until(func() -> bool: return main.shore != null and main.mode == main.Mode.VISITING, "down to the beach")
	main.save()
	var kept := SaveFile.new(phones.ben.path).read()
	check(kept.crab.name == "Secret ben" and kept.home.items.size() == phones.ben.sim.state.home.items.size(), "it is Ben's own home that is saved")
	main._notification(NOTIFICATION_APPLICATION_PAUSED)
	await wait(1.0)
	main._notification(NOTIFICATION_APPLICATION_RESUMED)
	await wait(2.0)
	check(main.mode == main.Mode.VISITING, "he is still there")
	await friends_page("ben")
	await press("ben", "Walk home")
	await until(func() -> bool: return main.mode == main.Mode.HOME, "home from the beach")
	check(main.shore == null and main.person.get_parent() == main.home, "in his own garden")
	main.ashore.go_down()
	await until(func() -> bool: return main.mode == main.Mode.SHORE, "his own beach still works", 40.0)
	await wait(1.0)
	main.ashore.go_up()
	await until(func() -> bool: return main.mode == main.Mode.HOME, "and back", 40.0)


## With friends at home switched on as well, there is one page for both.
func both() -> void:
	Friends.switched_on = true
	await friends_page("ann")
	await picture("ann", "both")
	check(button("ann", "Open my home") == null and button("ann", "Add a friend") != null, "and nothing on it needs a friend to be playing now")
	await fits("ann", "the page for both")
	await press("ann", "Pip")
	await fits("ann", "a friend")
	await picture("ann", "friend")
	await press("ann", "Remove friend")
	check(Visits.pals(phones.ann.sim).size() == 1 and read_page("ann").contains("They aren't told"), "taking him off the list asks first")
	await fits("ann", "whether to remove a friend")
	await press("ann", "Keep them")
	await sent_from_home()
	Friends.switched_on = false


## Ann wraps something for Ben without going over. It isn't a visit, so his guest book says nothing of it.
func sent_from_home() -> void:
	var ann: Sim = phones.ann.sim
	var ben: Sim = phones.ben.sim
	var parcels := func() -> Array: return ben.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == Friends.PARCEL)
	var before: int = parcels.call().size()
	var pages := GuestBook.pages(ben).size()
	ann.state.bag.gifts["ginger"] = 2
	var pal: Dictionary = Visits.of(ann).pals[0]
	pal.fruit = "fig"
	await press("ann", "Back")
	await press("ann", "Pip")
	check(read_page("ann").contains("Figs grow there"), "the page says what fruit is at Pip's: " + read_page("ann"))
	await press("ann", "Send a gift")
	var page: GiftPage = phones.ann.main.together.giving.page
	check(page.is_up() and read_page("ann").contains("Pip"), "she chooses what to send him: " + read_page("ann"))
	await picture("ann", "send_gift")
	await fits("ann", "sending a gift")
	for t: GiftPage.Tile in page._tiles:
		if t.line.kind == "gift" and t.line.id == "ginger":
			t.pressed.emit()
	await press("ann", "Give")
	check(int(ann.state.bag.gifts.ginger) == 1 and toast("ann").contains("on its way to Pip"), "it has left her satchel: " + toast("ann"))
	await friends_page("ann")
	await press("ann", "Pip")
	await press("ann", "Send a gift")
	check(read_page("ann").contains("hasn't found your last parcel"), "the next one waits")
	await press("ann", "Back")
	await press("ann", "Back")
	await press("ann", "Close")
	await round_of("ann")
	await round_of("ben")
	check(parcels.call().size() == before + 1, "it stands in his garden")
	check(GuestBook.pages(ben).size() == pages, "and nobody has been to visit")


## Somebody else knocks, whom Ann doesn't know. Then she lets a friend go, and the copy moves to where only Ben finds it.
func letting_go() -> void:
	var ann: Sim = phones.ann.sim
	var lock := PretendLock.new_lock()
	var other := Visits.code_for(lock.shut)
	var id := Visits.door_record(code("ann"), 1)
	shelf.records[id] = {"by": "pip", "saved": 5.0, "text": JSON.stringify({"v": 1, "from": other, "shut": lock.shut, "name": "n_pip", "crab": "", "has": "", "acts": []})}
	await round_of("ann")
	await quiet("ann")
	await friends_page("ann")
	await press("ann", "Pip")
	await press("ann", "I don't know them")
	check(toast("ann").contains("won't be asked"), "that is all there is to it: " + toast("ann"))
	await round_of("ann")
	check(Visits.knocks(ann).is_empty() and JSON.parse_string(shelf.records[Visits.home_record(code("ann"))].text).yes.is_empty(), "and she isn't asked again")
	var old: String = Visits.of(ann).key
	Visits.let_go(ann, Visits.add_pal(ann, other, "n_pip", phones.ann.main.clock.now()))
	await round_of("ann")
	check(not shelf.records.has(Visits.copy_record(old)) and shelf.records.has(Visits.copy_record(Visits.of(ann).key)), "the copy is somewhere else")
	await round_of("ben")
	check(near("ben").copies.size() == 1, "and Ben still finds it")
	shelf.records.erase(id)


func postcard() -> void:
	await quiet("ann")
	var cards: Node = phones.ann.main.postcards
	cards.open()
	await until(func() -> bool: return cards.framing, "the frame is up")
	await wait(1.5)
	cards._do("take")
	await until(func() -> bool: return not cards.kept.is_empty(), "a picture is kept", 30.0)
	cards.close()
	cards.show_card(cards.kept, Callable())
	await wait(1.0)
	check(not JSON.stringify(cards.page.design).contains(Visits.written(code("ann"))), "a card never has the code on it")
	await picture("ann", "postcard")
	cards.close()
	await until(func() -> bool: return phones.ann.main.mode == phones.ann.main.Mode.HOME and cards.page == null, "and is put away")


## A new home on the same phone. The old one's records are taken away.
func new_home() -> void:
	var before := by("ben").filter(func(id: String) -> bool: return not id.begins_with("bell-"))
	check(before.size() == 3, "Ben has a gate, a home and a note in iCloud: %s" % [before])
	var old: Dictionary = phones.ben.sim.state
	var kept: Array = near("ben").left()
	phones.ben.sim.start_new(phones.ben.main.clock.now())
	near("ben").moved_in(kept)
	await round_of("ben")
	check(by("ben").is_empty(), "they are gone when he starts afresh: %s" % [by("ben")])
	kept = near("ben").left()
	phones.ben.sim.state = old
	phones.ben.main.home.refresh()
	near("ben").moved_in(kept)
	near("ben")._kept = 0
	await round_of("ben")
	check(by("ben").has(Visits.home_record(code("ben"))), "and back when the old home is")


func stopping() -> void:
	await quiet("ann")
	await friends_page("ann")
	await press("ann", "More")
	check(read_page("ann").contains(Visits.written(code("ann"))), "her code is under More")
	await fits("ann", "more")
	await press("ann", "Stop visits")
	await picture("ann", "stop")
	await fits("ann", "stopping")
	await press("ann", "Stop visits")
	await until(func() -> bool: return by("ann").is_empty(), "everything of Ann's is gone from iCloud")
	near("ben").copies.clear()
	await quiet("ben")
	near("ben").go(pal("ben"))
	await until(func() -> bool: return toast("ben").contains("isn't open"), "Ben hears that her home isn't open")
	check(phones.ben.main.mode == phones.ben.main.Mode.HOME, "and stays at home")


func after() -> void:
	for who: String in phones:
		var p: Phone = phones[who]
		p.main.save()
		var kept := SaveFile.new(p.path).read()
		check(kept.crab.name == "Secret " + who, who + "'s home is still theirs")
		var again := Sim.new(p.main.content)
		again.resume(kept, p.main.clock.now() + 86400.0)
		check(again.state.home.items.size() == p.sim.state.home.items.size(), "and opens again")
