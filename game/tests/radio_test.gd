extends "res://tests/meet_anytime_test.gd"
## The small radio: Ann has one, Ben hears it ring and gets one, and they write to each other from their own homes. Then lines
## that wait until the other plays, and whatever can come between. Pretend phones, a pretend iCloud and a pretend Game Center.
##   scripts/test.py radio


func _initialize() -> void:
	Visits.switched_on = true
	Chat.switched_on = true
	root.add_child(shelf)
	shelf.clock = func() -> float: return phones.values()[0].main.clock.now()
	await set_up(["ann", "ben"])
	await play([friends_first, turning_it_on, he_answers, writing, wrong_words, over_to_hers, she_hangs_up, leaving, he_reads, asked_along, taking_back, nobody_there, instead_a_line, busy, same_thought, put_away_on_a_call, line_lost, other_version, stops_reading, three_on_it, off_again])
	finish("Radio test")


func radio(who: String) -> Radio:
	return phones[who].main.together.radio


func pal_named(who: String, name: String) -> Dictionary:
	return Visits.friends(phones[who].sim).filter(func(p: Dictionary) -> bool: return Visits.called(phones[who].sim, p) == name)[0]


func names_on(who: String) -> Array:
	return radio(who).others().map(radio(who).name_of)


func lines_of(who: String) -> Array:
	return radio(who).lines.map(func(l: Dictionary) -> String: return l.text)


func is_on_the_phone(who: String) -> bool:
	return radio(who).is_on_call() and not radio(who).others().is_empty()


func field(who: String) -> LineEdit:
	var all: Array = phones[who].main.hud.find_children("*", "LineEdit", true, false).filter(func(l: Node) -> bool: return not l.is_queued_for_deletion() and l.is_visible_in_tree())
	return all[-1] if not all.is_empty() else null


func write(who: String, text: String, does := "Say") -> void:
	await until(func() -> bool: return field(who) != null, who + " has somewhere to write")
	if field(who) == null:
		return
	field(who).text = text
	field(who).text_changed.emit(text)
	await press(who, does)


## The radio at home, touched.
func touch_radio(who: String) -> void:
	await quiet(who)
	var all: Array = phones[who].sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == SeaFinds.RADIO)
	check(not all.is_empty(), who + " has a radio standing at home")
	if not all.is_empty():
		for i in 5:
			await tap_thing(who, int(all[0].uid))
			await wait(0.8)
			if phones[who].main.hud.is_open() and (radio(who).pages.is_up() or not radio(who).is_turned_on()):
				break
			print("The radio was missed once")  # It bobs with the home, and on a busy computer a touch now and then lands on the sea or on whoever walks by.
			await until(func() -> bool: return not phones[who].main.walker.is_walking(), who + " has got to what was touched instead")
			await wait(0.5)
			phones[who].main.crabs.close_book()  # The guest book lies beside it, and its page stays until it is closed.
			phones[who].main.view.turn += 0.9
			await quiet(who)
			await wait(4.0 if aloud else 0.0)


func stand_radio(who: String) -> void:
	var main: Node = phones[who].main
	var tile: Vector2i = main.free_tile_near(Vector2i(2, 5))
	check(not phones[who].sim.place_stored(SeaFinds.RADIO, tile, 0, main.clock.now()).is_empty(), who + " puts the radio down")
	main.home.refresh()
	await wait(0.4)


## Both have been to iCloud and back twice, so that whatever one did has reached the other and the answer is back.
func to_and_fro() -> void:
	for i in 2:
		for who: String in ["ann", "ben"]:
			await round_of(who)


func call_up(who: String, name: String) -> void:
	await touch_radio(who)
	await press(who, name)
	await press(who, "Call")


func befriend(who: String, name: String) -> void:
	await let_visit(who, name)
	await press(who, "Close")
	phones.ann.apple.said = ""
	near("ann").invite()
	await until(func() -> bool: return shared() != "", "Ann's invitation is ready", 40.0)
	await quiet("ann")
	await use(who, shared())
	await until(func() -> bool: return button(who, "Visit") != null, who + " is Ann's friend", 40.0)
	await quiet(who)


func friends_first() -> void:
	await let_visit("ann", "Fern")
	await press("ann", "Close")
	await befriend("ben", "Pip")
	await to_and_fro()
	check(pal("ann").get("key", "") != "" and pal("ben").get("key", "") != "", "each has the other's key")
	await quiet("ann")
	radio("ann").pages.open()
	check(not radio("ann").is_turned_on(), "it starts off")
	await quiet("ann")


func turning_it_on() -> void:
	SeaFinds.bring_whole(phones.ann.sim, SeaFinds.RADIO, phones.ann.main.clock.now())
	await stand_radio("ann")
	await touch_radio("ann")
	check(read_page("ann").contains("Write to friends from your own home?"), "she reads what it is: " + read_page("ann"))
	await picture("ann", "about")
	await fits("ann", "what the radio is")
	await press("ann", "Not now")
	check(not radio("ann").is_turned_on(), "no is no")
	await touch_radio("ann")
	await press("ann", "Turn it on")
	check(not radio("ann").is_turned_on() and read_page("ann").contains("agree to these rules"), "the rules come first: " + read_page("ann"))
	await picture("ann", "rules")
	await fits("ann", "the rules")
	await press("ann", "I agree")
	check(radio("ann").is_turned_on() and phones.ann.main.together.chat.is_turned_on(), "it is on")
	await until(func() -> bool: return button("ann", "Pip") != null, "and she sees her friend")
	await picture("ann", "list")
	await fits("ann", "the friends on the radio")
	await press("ann", "Pip")
	check(field("ann") == null and read_page("ann").contains("once their pager is on"), "nothing can be left yet: " + read_page("ann"))
	await picture("ann", "friend_off")
	await fits("ann", "a friend whose radio is off")
	await quiet("ann")


func he_answers() -> void:
	await call_up("ann", "Pip")
	check(read_page("ann").contains("Calling Pip") or read_page("ann").contains("ringing at Pip's"), "it says so: " + read_page("ann"))
	await picture("ann", "calling")
	await fits("ann", "calling")
	await until(func() -> bool: return button("ben", "Turn it on and answer") != null, "Ben hears it, and is asked first", 60.0)
	check(phones.ben.main.mode == phones.ben.main.Mode.HOME and party("ben") == null, "nobody is in his garden")
	await until(func() -> bool: return read_page("ann").contains("ringing at Pip's"), "Ann sees that it rings: " + read_page("ann"))
	await picture("ben", "rings_new")
	await fits("ben", "the first call")
	await press("ben", "Turn it on and answer")
	check(read_page("ben").contains("agree to these rules") and party("ben") == null, "the rules come first for him too")
	await press("ben", "I agree")
	await until(func() -> bool: return is_on_the_phone("ann") and is_on_the_phone("ben"), "they are on the radio", 30.0)
	check(names_on("ann") == ["Pip"] and names_on("ben") == ["Fern"], "each knows whom with: %s, %s" % [names_on("ann"), names_on("ben")])
	check(phones.ann.main.mode == phones.ann.main.Mode.HOME and phones.ben.main.mode == phones.ben.main.Mode.HOME and party("ann") == null and party("ben") == null, "both are at home, alone")
	check(phones.ben.sim.stored_count(SeaFinds.RADIO) == 1, "Ben has a radio now")


func writing() -> void:
	var before := wire.log.size()
	await write("ann", "Is the kettle on?")
	await until(func() -> bool: return "Is the kettle on?" in lines_of("ben"), "Ben reads her")
	check(read_page("ann").contains("You: Is the kettle on?") and field("ann").text == "", "she sees what she wrote")
	await until(func() -> bool: return button("ben", "Fern: Is the kettle on?") != null, "it stands on his page")
	await write("ben", "Nearly. Bring a cup")
	await until(func() -> bool: return "Nearly. Bring a cup" in lines_of("ann"), "Ann reads him")
	await picture("ann", "call")
	await picture("ben", "call")
	await fits("ann", "a call")
	check(field("ben").has_focus(), "he can go on writing")  # Only one of the phones here can have the keyboard, and his page came last.
	for text: String in wire.log.slice(before):
		check(not text.contains("\"key\":\"" + phones.ann.sim.state.friends.away.key) and text.length() < 3000, "no home and no key goes along: " + text.left(80))
	for who: String in ["ann", "ben"]:
		check(not JSON.stringify(phones[who].sim.state).contains("Bring a cup"), "nothing of it is saved")
	await quiet("ann")
	check(radio("ann").is_on_call() and toast("ann") == "" or toast("ann").contains("still on"), "putting the page away doesn't hang up")
	await quiet("ann")
	await write("ben", "Hello?")
	await until(func() -> bool: return toast("ann").contains("Hello?"), "she reads it at the bottom: " + toast("ann"))
	await picture("ann", "heard_at_the_bottom")
	phones.ann.main.hud.hush()
	await calm("ann")
	await until(func() -> bool: return radio("ann").pages._button.modulate.a > 0.9, "the round button is there")
	await picture("ann", "button")
	await tap_at("ann", radio("ann").pages._button.position + radio("ann").pages._button.size * 0.5)
	await until(func() -> bool: return field("ann") != null and button("ann", "Hang up") != null, "and opens the call")


func wrong_words() -> void:
	var before: int = lines_of("ben").size()
	await write("ann", "see www.example.com")
	await wait(1.0)
	check(lines_of("ben").size() == before and field("ann").text != "", "a link stays with her: " + read_page("ann"))
	await write("ann", "never mind")
	await until(func() -> bool: return "never mind" in lines_of("ben"), "anything else goes")
	radio("ben").heard("nobody", "{\"k\":\"x\"}")
	for about: Variant in [{}, {"t": 4}, {"t": ""}, {"t": "a".repeat(4000)}]:
		radio("ben")._told("ann", "line", about)
	check("never mind" == lines_of("ben")[-1] or lines_of("ben")[-1].length() <= 200, "nonsense is dropped")


func over_to_hers() -> void:
	await quiet("ann")
	radio("ann").pages.open()
	await press("ann", "Ask them over")
	await until(func() -> bool: return button("ben", "Go over") != null, "Ben is asked over", 30.0)
	await picture("ben", "asked_over")
	await press("ben", "Go over")
	await until(func() -> bool: return "ben" in names_of("ann") and "ann" in names_of("ben"), "and is in her garden", 120.0)
	check(not radio("ann").is_on_call() and not radio("ben").is_on_call(), "the call is over")
	await quiet("ann")
	radio("ann").pages.open_friend(pal("ann"))
	await wait(0.5)
	check(radio("ann").why_not() == "busy", "she can't call while he is here")
	await quiet("ann")
	phones.ben.main.together.go_home()
	await until(func() -> bool: return phones.ben.main.mode == phones.ben.main.Mode.HOME and party("ann") == null, "he goes home", 60.0)
	await quiet("ben")


func talk(from: String, to: String, name: String) -> void:
	await call_up(from, name)
	await until(func() -> bool: return button(to, "Answer") != null, to + " hears it ring", 60.0)
	await press(to, "Answer")
	await until(func() -> bool: return is_on_the_phone(from) and is_on_the_phone(to), "they are on the radio", 30.0)


func she_hangs_up() -> void:
	await stand_radio("ben")
	await call_up("ann", "Pip")
	await until(func() -> bool: return button("ben", "Answer") != null, "it rings", 60.0)
	check(radio("ben").is_lit(), "its light is on")
	await picture("ben", "rings")
	await fits("ben", "a call")
	await press("ben", "Not now")
	await until(func() -> bool: return not radio("ann").calling.size() > 0, "Ann isn't left ringing", 30.0)
	check(read_page("ann").contains("isn't answering"), "she only hears that there is no answer: " + read_page("ann"))
	await picture("ann", "no_answer")
	await fits("ann", "no answer")
	await quiet("ann")
	await wait(3.0)
	await talk("ben", "ann", "Fern")
	await press("ann", "Hang up")
	await until(func() -> bool: return not radio("ann").is_on_call() and not radio("ben").is_on_call(), "it is over for both", 20.0)
	check(toast("ben").contains("Fern has hung up"), "he hears so: " + toast("ben"))
	await quiet("ben")


## Ben's phone is in his pocket.
func leaving() -> void:
	await to_and_fro()
	out("ben")
	await touch_radio("ann")
	await press("ann", "Pip")
	await write("ann", "The figs are ripe", "Leave line")
	await until(func() -> bool: return read_page("ann").contains("left for Pip"), "it is left: " + read_page("ann"))
	radio("ann").pages.look_again()  # As when a look at all friends ends just then.
	check(read_page("ann").contains("left for Pip"), "and still says so: " + read_page("ann"))
	await write("ann", "Take as many as you like", "Leave line")
	await until(func() -> bool: return pal("ann").get("lines", []).size() == 2, "and another")
	await picture("ann", "left")
	await fits("ann", "lines that wait")
	await quiet("ann")
	await round_of("ann")
	for id: String in shelf.records:
		check(not shelf.records[id].text.contains("figs") and not shelf.records[id].text.contains("RmlncyBhcmU"), "nobody can read it in iCloud: " + id)
	check(not JSON.stringify(phones.ann.sim.state).contains("figs"), "her home doesn't keep it either")


func he_reads() -> void:
	out("ben", false)
	var told := [false]  # He may say it, and be done, before both lines are there.
	var listen := func() -> void:
		told[0] = told[0] or phones.ben.main.nipper._queue.any(func(q: String) -> bool: return "left you a line" in q) or "left you a line" in toast("ben")
	process_frame.connect(listen)
	await round_of("ben")
	await until(func() -> bool: return radio("ben").unread(pal("ben")).size() == 2, "Ben's radio has two lines", 60.0)
	check(radio("ben").is_lit(), "its light is on")
	await until(func() -> bool: return told[0], "Nipper has it for him")
	process_frame.disconnect(listen)
	await quiet("ben")
	var light: Node3D = phones.ben.main.home.things.values().filter(func(n: Node) -> bool: return n.find_child("light", true, false) != null and n.has_node("light"))[0].get_node("light")
	await until(func() -> bool: return light.visible, "and sees it")
	await close_up("ben", light.global_position, "light")
	await touch_radio("ben")
	check(read_page("ben").contains("Has left you a line"), "his page says from whom: " + read_page("ben"))
	await picture("ben", "list_with_a_line")
	await press("ben", "Fern")
	check(button("ben", "Fern: The figs are ripe") != null and button("ben", "Fern: Take as many as you like") != null, "he reads both")
	await picture("ben", "reads")
	await fits("ben", "what was left")
	await quiet("ben")
	check(not radio("ben").is_lit(), "the light goes out")
	check(not JSON.stringify(phones.ben.sim.state).contains("figs"), "and his home doesn't keep them")
	await round_of("ben")
	await round_of("ann")
	check(not pal("ann").has("lines"), "they are gone from her phone once he has read them")
	await round_of("ann")
	check(not shelf.records.values().any(func(r: Dictionary) -> bool: return "\"lines\":[{" in r.text), "and from iCloud")


## Ann would like company on an outing, and Ben is at his own home. The line on the pager is all that goes to him.
func asked_along() -> void:
	var outing: Outing = phones.ann.main.together.outing
	check(outing.pages.may_ask(), "friends who aren't here can be asked")
	outing.pages._ask_pal("cafe", pal("ann"))
	await until(func() -> bool: return pal("ann").get("lines", []).size() == 1, "she has asked him")
	check(outing.hopes_for.get("i", "") == "cafe", "and hopes for him")
	await round_of("ann")
	await round_of("ben")
	await until(func() -> bool: return radio("ben").unread(pal("ben")).size() == 1, "it waits on his pager", 60.0)
	check("Come for a coffee?" in radio("ben").unread(pal("ben"))[0].text, "and says what to: %s" % [radio("ben").unread(pal("ben"))])
	radio("ben").mark_read(pal("ben"))
	await round_of("ben")
	await round_of("ann")
	outing.hopes_for = {}
	await quiet("ann")
	await quiet("ben")


func taking_back() -> void:
	await touch_radio("ann")
	await press("ann", "Pip")
	await write("ann", "Wrong friend, sorry", "Leave line")
	await until(func() -> bool: return button("ann", "Undo") != null, "it can be taken back")
	await press("ann", "Undo")
	check(not pal("ann").has("lines") and button("ann", "Undo") == null, "and is gone")
	await quiet("ann")
	await round_of("ann")
	await round_of("ben")
	check(radio("ben").unread(pal("ben")).is_empty(), "Ben never sees it")


## With his phone away a call finds nobody.
func nobody_there() -> void:
	out("ben")
	await wait(3.0)
	await call_up("ann", "Pip")
	await quiet("ann")
	check(not radio("ann").calling.is_empty(), "she can go about while it looks for him")
	await until(func() -> bool: return radio("ann").calling.is_empty(), "after a while it gives up", 120.0)
	phones.ann.main.quiet.wake()  # She has rested meanwhile, and words wait until she stirs.
	await until(func() -> bool: return toast("ann").contains("isn't answering"), "and says so")
	await quiet("ann")


func instead_a_line() -> void:
	await call_up("ann", "Pip")
	await press("ann", "Leave a line instead")
	check(radio("ann").calling.is_empty() and field("ann") != null, "she can leave a line instead")
	await quiet("ann")
	out("ben", false)
	await wait(4.0)


## Somebody whose page is open isn't disturbed. They hear it when they are done.
func busy() -> void:
	await quiet("ben")
	phones.ben.main.postcards.open()
	await until(func() -> bool: return phones.ben.main.postcards.is_open(), "Ben has the camera up")
	await call_up("ann", "Pip")
	await until(func() -> bool: return not radio("ben").ringing.is_empty(), "it rings at his home", 60.0)
	await wait(2.0)
	check(button("ben", "Answer") == null, "no page comes over what he does")
	phones.ben.main.postcards.close()
	await until(func() -> bool: return button("ben", "Answer") != null, "then he is asked", 20.0)
	await press("ann", "Stop calling")
	await until(func() -> bool: return button("ben", "Answer") == null, "she gives up, and his page goes", 30.0)
	check(toast("ben").contains("was calling"), "he hears who it was: " + toast("ben"))
	await quiet("ben")
	await wait(3.0)


## Both call each other at the same moment.
func same_thought() -> void:
	await touch_radio("ann")
	await press("ann", "Pip")
	await touch_radio("ben")
	await press("ben", "Fern")
	radio("ann").call_friend(pal("ann"))
	radio("ben").call_friend(pal("ben"))
	await until(func() -> bool: return is_on_the_phone("ann") and is_on_the_phone("ben"), "they find each other, and nobody has to answer", 90.0)


func put_away_on_a_call() -> void:
	sleep("ben", true)
	await wait(6.0)
	check(is_on_the_phone("ann"), "a moment away doesn't end it")
	await write("ann", "Still there?")
	check(read_page("ann").contains("Nobody on the call"), "she hears that he can't read it: " + read_page("ann"))
	phones.ben.main.together._slept_at = phones.ben.main.clock.now() - 6.0
	sleep("ben", false)
	await until(func() -> bool: return not radio("ann").party.is_away("ben"), "he is back", 30.0)
	await write("ann", "There you are")
	await until(func() -> bool: return "There you are" in lines_of("ben"), "and reads on")


func line_lost() -> void:
	wire.cut["ben"] = true
	await until(func() -> bool: return not radio("ann").is_on_call() and not radio("ben").is_on_call(), "without a signal it ends for both", 150.0)
	wire.cut.erase("ben")
	check(toast("ann").contains("lost Pip"), "and says so: " + toast("ann"))
	await quiet("ann")
	await quiet("ben")
	await wait(4.0)


func other_version() -> void:
	wire.differ["ben"] = true
	await call_up("ann", "Pip")
	await until(func() -> bool: return radio("ann").calling.is_empty(), "nothing comes of it", 60.0)
	check(read_page("ann").contains("different versions"), "she hears why: " + read_page("ann"))
	await wait(4.0)
	check(party("ben") == null and button("ben", "Answer") == null, "and nobody walks in on Ben")
	wire.differ.erase("ben")
	await quiet("ann")
	await quiet("ben")


func stops_reading() -> void:
	await talk("ann", "ben", "Pip")
	await write("ann", "Something unkind")
	await until(func() -> bool: return button("ben", "Fern: Something unkind") != null, "Ben reads it")
	await press("ben", "Fern: Something unkind")
	await picture("ben", "report")
	await fits("ben", "what he can do about it")
	await press("ben", "Only stop reading Fern")
	check(is_same(pal("ben").get("mute"), true), "he doesn't want to read her any more")
	await quiet("ann")
	radio("ann").pages.open()
	await write("ann", "Hello??")
	await wait(1.0)
	check("Hello??" not in lines_of("ben"), "and doesn't")
	radio("ben").hang_up()
	await until(func() -> bool: return not radio("ann").is_on_call(), "the call ends", 20.0)
	await quiet("ann")
	await quiet("ben")
	await to_and_fro()
	check(not RadioLines.can_leave(pal("ann")), "she can't leave him anything")
	await call_up("ann", "Pip")
	await until(func() -> bool: return radio("ann").calling.is_empty(), "a call isn't answered", 120.0)
	check(radio("ben").ringing.is_empty() and "calling" not in toast("ben"), "and he never hears it")
	await quiet("ann")
	await touch_radio("ben")
	await press("ben", "Fern")
	await picture("ben", "not_read")
	await press("ben", "Read Fern again")
	check(not pal("ben").has("mute"), "until he changes his mind")
	await quiet("ben")
	await to_and_fro()


## Cat is a friend of Ann's, and of nobody else here.
func three_on_it() -> void:
	await turn_on("cat")
	await befriend("cat", "Teal")
	for i in 2:
		await round_of("ann")
		await round_of("cat")
	await quiet("ann")
	phones.cat.main.together.chat.agree()
	radio("cat").turn_on()
	await talk("ben", "ann", "Fern")
	radio("cat").call_friend(pal("cat"))
	await until(func() -> bool: return button("ann", "Answer") != null, "Cat rings while they talk", 60.0)
	check(read_page("ann").contains("calling too"), "Ann is asked: " + read_page("ann"))
	await picture("ann", "a_third")
	await press("ann", "Answer")
	await until(func() -> bool: return radio("ann").others().size() == 2 and radio("ben").others().size() == 2 and radio("cat").others().size() == 2, "all three are on it", 40.0)
	await write("cat", "Hello both")
	await until(func() -> bool: return "Hello both" in lines_of("ann") and "Hello both" in lines_of("ben"), "and everybody reads everybody")
	check(radio("ben").can_come().size() == 1, "Ben can only ask over who is a friend of his")
	await picture("ben", "three")
	await fits("ben", "three on a call")
	radio("cat").hang_up()
	await until(func() -> bool: return radio("ann").others().size() == 1 and radio("ben").others().size() == 1, "one leaves, and the others go on", 30.0)
	check(radio("ann").is_on_call(), "still")
	radio("ann").hang_up()
	await until(func() -> bool: return not radio("ben").is_on_call(), "until the last", 20.0)
	for who: String in phones:
		await quiet(who)


func off_again() -> void:
	await touch_radio("ben")
	await press("ben", "Turn off")
	await picture("ben", "turning_off")
	await press("ben", "Turn off")
	check(not radio("ben").is_turned_on() and phones.ben.main.together.chat.is_turned_on(), "it is off, and writing on a visit stays as it was")
	await to_and_fro()
	check(not RadioLines.can_leave(pal_named("ann", "Pip")), "nothing can be left for him")
	Visits.stop(phones.ann.sim)
	check(not JSON.stringify(phones.ann.sim.state.friends.away.pals).contains("\"lines\""), "and with Stop visits hers are gone")
