extends "res://tests/radio_test.gd"
## Ann makes a card of a picture and gives it to Ben in the game, and he finds it among his own. Then one that is taken back, a
## friend with the radio off, reporting, and copies. Pretend phones and a pretend iCloud, as in tests/radio_test.gd.
##   scripts/test.py cards_between


func _initialize() -> void:
	Visits.switched_on = true
	Chat.switched_on = true
	root.add_child(shelf)
	shelf.clock = func() -> float: return phones.values()[0].main.clock.now()
	await set_up(["ann", "ben"])
	await play([friends_first, a_picture, radio_off, his_is_off, a_card, he_finds_it, his_copies, report, taken_back, a_plain_one, no_signal])
	finish("Cards between friends test")


func kept(who: String) -> Pictures:
	return phones[who].main.pictures


func quiet(who: String) -> void:
	phones[who].main.crabs.close_book()
	await super(who)


func look_at(who: String, p: Dictionary) -> void:
	await quiet(who)
	kept(who).open_page()
	phones[who].main.crabs.book.show_one(p)
	await wait(0.5)


func given() -> Array:
	return kept("ben").all().filter(func(p: Dictionary) -> bool: return p.by != "")


func a_picture() -> void:
	var main: Node = phones.ann.main
	main.postcards.open()
	await wait(0.6)
	await press("ann", "Take the picture")
	await wait(1.0)
	await press("ann", "Close")
	await quiet("ann")
	check(kept("ann").all().size() == 1 and kept("ann").all()[0].again != "", "Ann has a picture")
	var p: Dictionary = kept("ann").all()[0]
	var design := CardDesign.fresh("kraft", p.under)
	design.items.append(CardDesign.words("Your chair is still out", "pencil", CardDesign.INKS[2], CardDesign.FIRST))
	design.items.append(CardDesign.sticker("me", Vector2(80, 90)))
	kept("ann").keep_card(await main.postcards.paint(design, kept("ann").large(p)), design, Postcards._of_picture(p), {}, p)
	await wait(0.5)
	check(kept("ann").all().filter(Pictures.is_card).size() == 1, "and a card of it")


## The same card on both phones, for looking at beside each other.
func both_cards(theirs: Dictionary) -> void:
	if pictures == "":
		return
	var a := Image.load_from_file(kept("ann")._file(ann_card().id, ".jpg"))
	var b := Image.load_from_file(kept("ben")._file(theirs.id, ".jpg"))
	var both := Image.create_empty(a.get_width() * 2 + 20, a.get_height(), false, a.get_format())
	both.blit_rect(a, Rect2i(Vector2i.ZERO, a.get_size()), Vector2i.ZERO)
	both.blit_rect(b, Rect2i(Vector2i.ZERO, b.get_size()), Vector2i(a.get_width() + 20, 0))
	both.save_png(pictures + "/both.png")


func ann_card() -> Dictionary:
	return kept("ann").all().filter(Pictures.is_card)[0]


func radio_off() -> void:
	await look_at("ann", ann_card())
	check(button("ann", "Give to a friend") == null, "without a radio nothing is offered")
	SeaFinds.bring_whole(phones.ann.sim, SeaFinds.RADIO, phones.ann.main.clock.now())
	await stand_radio("ann")
	await look_at("ann", ann_card())
	await press("ann", "Give to a friend")
	check(read_page("ann").contains("yours is off") and button("ann", "Pip") == null, "she reads why not: " + read_page("ann"))
	await picture("ann", "own_off")
	await fits("ann", "her radio is off")
	await press("ann", "Turn on the pager")
	await press("ann", "Turn it on")
	await press("ann", "I agree")
	check(radio("ann").is_turned_on(), "and turns it on from there")


func his_is_off() -> void:
	await look_at("ann", ann_card())
	await press("ann", "Give to a friend")
	check(button("ann", "Pip") == null and read_page("ann").contains("Pip's pager is off"), "Ben's isn't yet: " + read_page("ann"))
	await picture("ann", "his_off")
	await fits("ann", "his radio is off")
	await quiet("ann")
	SeaFinds.bring_whole(phones.ben.sim, SeaFinds.RADIO, phones.ben.main.clock.now())
	await stand_radio("ben")
	await touch_radio("ben")
	await press("ben", "Turn it on")
	await press("ben", "I agree")
	await quiet("ben")
	await to_and_fro()


func give(p: Dictionary) -> void:
	await look_at("ann", p)
	await press("ann", "Give to a friend")
	await press("ann", "Pip")
	await until(func() -> bool: return read_page("ann").contains("will find it in Pictures") or read_page("ann").contains("didn't reach"), "it goes: " + read_page("ann"), 30.0)


func a_card() -> void:
	await look_at("ann", ann_card())
	await picture("ann", "card")
	await fits("ann", "a card")
	await press("ann", "Give to a friend")
	await picture("ann", "to_whom")
	await fits("ann", "whom to give it to")
	await quiet("ann")
	await give(ann_card())
	await picture("ann", "given")
	await fits("ann", "given")
	check(pal("ann").get("cards", []).size() == 1 and ann_card().by == "", "she keeps hers")
	await quiet("ann")
	await round_of("ann")
	for id: String in shelf.records:
		check(not shelf.records[id].text.contains("chair") and not JSON.stringify(shelf.records[id].text).contains("kraft"), "nobody can read it in iCloud: " + id)


func he_finds_it() -> void:
	await round_of("ben")
	await until(func() -> bool: return given().size() == 1, "Ben has it", 60.0)
	if given().is_empty():
		return
	var p: Dictionary = given()[0]
	check(p.by == "Fern" and Pictures.is_card(p) and p.under.begins_with("From Fern, "), "from Fern: %s" % [p])
	check(p.card.items.any(func(i: Dictionary) -> bool: return i.get("text") == "Your chair is still out"), "with her words")
	await until(func() -> bool: return phones.ben.main.nipper._queue.any(func(q: String) -> bool: return "given you a card" in q) or "given you a card" in toast("ben"), "Nipper says so")
	await quiet("ben")
	kept("ben").open_page()
	await until(func() -> bool: return kept("ben").is_here(p), "it is drawn when he looks", 30.0)
	both_cards(p)
	check(p in kept("ben").with_friends(), "it is among those with friends")
	await look_at("ben", p)
	check(button("ben", "Give to a friend") == null and button("ben", "Change the card") == null and button("ben", "Make a card") == null, "it can't be changed or passed on")
	check(button("ben", "Send or save") != null and button("ben", "Report") != null and read_page("ben").contains("From Fern"), "he can keep, send or report it: " + read_page("ben"))
	await picture("ben", "found")
	await fits("ben", "a card from a friend")
	var r: String = pal("ann").cards[0].r
	check(shelf.records.values().any(func(it: Dictionary) -> bool: return it.get("id", "") == r) or shelf.records.has(r), "it still lies in iCloud")
	await to_and_fro()
	check(not pal("ann").has("cards") and not shelf.records.has(r), "and goes once he has it: %s" % [pal("ann").get("cards")])
	check(given().size() == 1, "he isn't given it twice")


## A new phone draws it again from his own copy.
func his_copies() -> void:
	var lines: String = kept("ben").as_lines(200000)
	kept("ben").remove(given()[0])
	check(given().is_empty(), "deleted is deleted")
	DirAccess.remove_absolute(kept("ben").folder() + "/brought.json")
	kept("ben")._gone = {}
	kept("ben").bring_lines(lines)
	check(given().size() == 1 and given()[0].by == "Fern" and Pictures.is_card(given()[0]), "it comes back from his own copy")


func report() -> void:
	await look_at("ben", given()[0])
	await press("ben", "Report")
	check(read_page("ben").contains("Report what Fern wrote"), "he is asked: " + read_page("ben"))
	await picture("ben", "report")
	await fits("ben", "reporting a card")
	await press("ben", "Back")
	check(not bool(pal("ben").get("mute", false)), "back changes nothing")
	await press("ben", "Report")
	await press("ben", "Only stop hearing from Fern")
	check(bool(pal("ben").get("mute", false)), "and he hears no more of her")
	await quiet("ben")
	await give(ann_card())
	await quiet("ann")
	await to_and_fro()
	check(given().size() == 1, "nothing of hers comes")
	radio("ben").set_mute(pal("ben"), false)
	await to_and_fro()
	await until(func() -> bool: return given().size() == 2, "until he wants to again", 60.0)
	await to_and_fro()


func taken_back() -> void:
	await give(ann_card())
	await quiet("ann")
	radio("ann").pages.open_friend(pal("ann"))
	await wait(0.5)
	check(read_page("ann").contains("A card or picture you gave"), "it waits on the radio's page: " + read_page("ann"))
	await picture("ann", "waits")
	await fits("ann", "a card that waits")
	await press("ann", "Undo")
	check(not pal("ann").has("cards"), "taken back")
	await quiet("ann")
	await to_and_fro()
	check(given().size() == 2, "he never sees it")
	check(not shelf.records.keys().any(func(id: String) -> bool: return id.begins_with("card-")), "nothing is left in iCloud")


func a_plain_one() -> void:
	await give(kept("ann").all().filter(func(p: Dictionary) -> bool: return not Pictures.is_card(p))[0])
	await quiet("ann")
	await to_and_fro()
	await until(func() -> bool: return given().size() == 3, "a picture comes too", 60.0)
	check(not Pictures.is_card(given()[0]) and given()[0].again != "", "as a picture")
	await look_at("ben", given()[0])
	check(button("ben", "Report") == null, "with nothing written on it there is nothing to report")
	await quiet("ben")


func no_signal() -> void:
	await to_and_fro()
	shelf.down = true
	await give(ann_card())
	check(read_page("ann").contains("didn't reach Pip") and not pal("ann").has("cards"), "she is told: " + read_page("ann"))
	await picture("ann", "failed")
	await fits("ann", "it didn't go")
	shelf.down = false
	await quiet("ann")
	await to_and_fro()
	check(given().size() == 3 and not shelf.records.keys().any(func(id: String) -> bool: return id.begins_with("card-")), "and nothing of it is left behind")
