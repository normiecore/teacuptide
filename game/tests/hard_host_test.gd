extends "res://tests/together_test.gd"
## Three whole games again, and somebody always vanishes, sleeps or goes elsewhere at the worst moment. Nobody may be left
## in a home that isn't theirs, stand still for ever, or lose or double a thing, and every ending is said once.
##   godot --headless --path game -s res://tests/hard_host_test.gd
## Takes the same extras as together_test.gd.
## In three parts, because on a slow machine two of them took as long as a test may.
## Also run with: HALF=2
## Also run with: HALF=3


## An Apple that can say things late, as the real one does.
class Late extends "res://tests/together_test.gd".Pretend:
	func say_later(e: Dictionary, late := 0.0) -> void:
		wire.post(who, e, late)

	## The player touches an invite outside the game. As in apple.m, their own search is called off first. Apple finds the
	## match a moment later, and only then is the one before let go.
	func accept(room: String, late := 0.4) -> void:
		wire.looking.erase(who)
		say_later({"e": "accepted", "name": "Real Name"})
		await get_tree().create_timer(late).timeout
		wire.part(who)
		wire.invited(who, room)


## Every line of words each phone has shown.
class Notes extends Node:
	var phones: Dictionary
	var said := {}
	var _last := {}

	func _process(_dt: float) -> void:
		for who: String in phones:
			var now: String = phones[who].main.hud.toast_text() if phones[who].main else ""
			if now != "" and now != _last.get(who, ""):
				said.get_or_add(who, []).append(now)
			_last[who] = now


var notes := Notes.new()


func new_apple() -> Pretend:
	return Late.new()


func _initialize() -> void:
	Party.away_for = 37.0  # Five minutes would be long to wait for. meet_anytime_test.gd has somebody away for longer than this.
	await set_up(["ann", "ben", "cat"])
	notes.phones = phones
	root.add_child(notes)
	match OS.get_environment("HALF"):
		"2":
			await play([meet, another_home, asleep_in_the_middle, invite_at_a_neighbours, host_elsewhere, arrives_in_the_middle])
		"3":
			await play([meet, both_asleep, closed_and_opened, nobody_there, invite_on_their_beach, brand_new, cut_short])
		_:
			await play([meet, locked_phone, short_nap, get_up_late, beach_and_site, saved_at_once, long_nap, parcel_and_goodnight, pot_and_goodnight,
					second_invite, invite_from_open_home, invite_on_the_way, late_match])
	finish("Hard host test")


## A locked phone: Apple tells the others at once that it has gone, and it hears so itself on waking.
func locked_phone() -> void:
	for who: String in ["ann", "cat"]:
		hush()
		sleep(who, true)
		wire.drop(who)
		await wait(10.0)
		check(["ben", "cat"].all(func(w: String) -> bool: return mode(w) == "VISITING"), "the visit waits for " + who)
		sleep(who, false)
		await until(func() -> bool: return is_at("ben", "ann") and is_at("cat", "ann") and wire.are_together("ben", "ann") and wire.are_together("cat", "ann") \
				and not together("ann").party.people.values().any(func(p: Dictionary) -> bool: return p.quiet), "everybody is together after %s looked away" % who, 30.0)
		for guest: String in ["ben", "cat"]:
			await can_walk(guest)


# --- Helpers ------------------------------------------------------------------------------------------------------


func mode(who: String) -> String:
	return phones[who].main.Mode.find_key(phones[who].main.mode)


func ginger(who: String) -> int:
	return int(phones[who].sim.state.bag.gifts.get("ginger", 0))


## Ginger in everybody's satchels and in the parcels that stand in their homes.
func all_ginger() -> int:
	var n := 0
	for who: String in phones:
		n += ginger(who) + phones[who].sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "parcel").size()
	return n


func together(who: String) -> Together:
	return phones[who].main.together


func open_home(who: String) -> void:
	together(who).door.open_home()
	await until(func() -> bool: return together(who).hosting(), who + "'s home is open")
	phones[who].main.hud.close()


## An invite of the host's is accepted, and the host lets them in.
func asked_over(who: String, host: String) -> void:
	phones[who].apple.accept(str(Gate.group_of(together(host).door.code)))
	await until(func() -> bool: return together(host).door.gate.is_waiting(who) or is_at(who, host), "%s is at %s's door" % [who, host])
	together(host).door.gate.open(who)


func visit(who: String, host: String) -> void:
	together(who).visit(together(host).door.code)
	await until(func() -> bool: return is_at(who, host), "%s is at %s's" % [who, host])


## A new visit with both of them, wherever they are now.
func both_at_anns() -> void:
	await open_home("ann")
	for who: String in ["ben", "cat"]:
		await visit(who, "ann")


## Properly there: each sees the other, and the guest stands in the host's home.
func is_at(who: String, host: String) -> bool:
	return mode(who) == "VISITING" and together(who).party != null and together(who).party.host == host and company(host).people.has(who) \
			and company(who).people.has(host) and away(who).sim.state.crab.name == "" and not together(who)._turning


func at_home(who: String) -> bool:
	var main: Node = phones[who].main
	return mode(who) == "HOME" and not together(who)._turning and not away(who).on() and main.home.visible and main.person.get_parent() == main.home \
			and main.person.is_visible_in_tree() and not main.hud.is_open()


## Home, on their feet, and told so once in calm words.
func is_home_and_well(who: String, words := "") -> void:
	await until(func() -> bool: return at_home(who), who + " is at home", 40.0)
	var main: Node = phones[who].main
	check(main.person.holding == null and company(who).people.is_empty(), who + " is by themselves")
	if words != "":
		await wait(0.3)
		var said: Array = notes.said.get(who, [])
		said = said.filter(func(t: String) -> bool: return not said.any(func(more: String) -> bool: return more != t and more.begins_with(t)))  # One that had something added.
		check(said.filter(func(t: String) -> bool: return t.contains(words)).size() == 1, "%s is told \"%s\" once: %s" % [who, words, said])
		check(not said.any(func(t: String) -> bool: return t.contains("has gone home") or t.contains("slipped out of reach")), "%s isn't told twice why: %s" % [who, said])
	await can_walk(who)


func can_walk(who: String) -> void:
	var main: Node = phones[who].main
	var from: Vector2i = main.walker.tile
	for t: Vector2i in [Vector2i(1, 5), Vector2i(5, 5), Vector2i(3, 6), Vector2i(1, 2), Vector2i(5, 2)]:
		if main.open_at_home(t) and t != from:
			main.walker.go([t] as Array[Vector2i], false)
			await until(func() -> bool: return main.walker.tile != from, who + " can walk")
			return


## Asleep for so many seconds by the clock on the wall, which goes on while the game stands still.
func nap(who: String, seconds: float, played := 1.0) -> void:
	var before: float = phones[who].main.clock.now()
	sleep(who, true)
	await wait(played)
	phones[who].main.clock.skipped += seconds - (phones[who].main.clock.now() - before)
	sleep(who, false)


func hush() -> void:
	notes.said.clear()
	for who: String in phones:
		phones[who].main.hud.hush()


# --- What happens -------------------------------------------------------------------------------------------------


## Five seconds and twenty, one of them, the host, and everybody but Cat. All of them are still there afterwards.
func short_nap() -> void:
	hush()
	await nap("ben", 5.0, 5.0)
	await nap("ann", 20.0, 18.0)
	sleep("ann", true)
	await nap("ben", 10.0, 4.0)  # Well short of Party.GONE since Ann was last heard, even if that word got lost.
	sleep("ann", false)
	await wait(1.5)
	for who: String in ["ben", "cat"]:
		check(is_at(who, "ann"), who + " is still at Ann's")
	check(not str(notes.said).contains("reach") and not str(notes.said).contains("lost sight"), "nobody was missed: %s" % [notes.said])
	await can_walk("ben")
	await until(func() -> bool: return company("ann").people.ben.walker.tile == phones.ben.main.walker.tile, "Ann sees where he goes")


## Ann lies down and gets up at another hour, frames a postcard, and changes the size of the words. She hasn't gone anywhere.
func get_up_late() -> void:
	hush()
	var ann: Node = phones.ann.main
	ann.light_override = ""
	await ann._get_up("day")
	await wait(0.5)
	check(not str(notes.said.get("ben", [])).contains("beach"), "nobody is told that Ann is on the beach: %s" % [notes.said.get("ben", [])])
	ann._on_settings("text")
	ann.hud.close()
	await wait(0.3)
	check(company("ann").people.ben.name.visible, "names are still over heads")
	ann._on_settings("text")
	ann._on_settings("text")
	ann.hud.close()
	check(is_at("ben", "ann"), "Ben is still there")


## Something is being built up in the garden, and Ann is on the beach. The ground there is hers to stand on.
func beach_and_site() -> void:
	var ann: Node = phones.ann.main
	ann.ashore.go_down()
	await until(func() -> bool: return mode("ann") == "SHORE" and not ann.walker.is_walking(), "Ann goes down to the beach", 40.0)
	var tile: Vector2i = ann.walker.tile
	together("ann").site = {"id": "sandcastle", "tile": [tile.x, tile.y], "turn": 0, "done": 0, "need": 6, "by": []}
	var errand: int = ann.walker.errand
	await wait(1.5)
	check(ann.walker.tile == tile and ann.walker.errand == errand, "nobody moves her on or calls her away: %s from %s" % [ann.walker.tile, tile])
	together("ann").site = {}
	await nap("ann", 10.0)
	await until(func() -> bool: return company("ben").people.ann.down, "and the others know where she is")
	ann.ashore.leave_now()
	ann.set_mode(ann.Mode.HOME)
	await until(func() -> bool: return not company("ben").people.ann.down, "until she is back")


## Phones are closed without a word. What has changed hands is in both files by then, or it would be lost or doubled.
func saved_at_once() -> void:
	phones.ben.sim.state.bag.gifts["ginger"] = 3
	phones.ben.main.save()
	phones.ann.main.save()
	var parcels: int = phones.ann.sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "parcel").size()
	await pull_out("ben", "gift", "ginger")
	await until(func() -> bool: return ginger("ben") == 2, "Ben's ginger has gone to Ann")
	var anns := SaveFile.new(phones.ann.path).read()
	var bens := SaveFile.new(phones.ben.path).read()
	check(anns.home.items.filter(func(i: Dictionary) -> bool: return i.id == "parcel").size() == parcels + 1, "the parcel is in Ann's file")
	check(int(bens.bag.gifts.ginger) == 2, "and out of Ben's")


## Ann holds something out to Ben, whose phone has just been put away for a minute, while Cat has him by the hand.
func long_nap() -> void:
	hush()
	phones.ann.sim.state.bag.gifts["ginger"] = 3
	company("ann").hands["ben"] = "me"
	company("ben").hands["me"] = "ann"
	var before := all_ginger()
	sleep("ben", true)
	together("ann")._give("ben", {"kind": "gift", "id": "ginger"}, {"why": "gift"}, true)
	await until(func() -> bool: return not company("ann").people.has("ben"), "Ann loses sight of him", 40.0)
	check(phones.ann.main.person.holding == null and company("ann").hands.is_empty(), "and holds nobody's hand")
	phones.ben.main.clock.skipped += 60.0
	sleep("ben", false)
	await is_home_and_well("ben", "lost sight of")
	check(all_ginger() == before, "the ginger is in one satchel: %d, not %d" % [all_ginger(), before])
	hush()
	# Now the host.
	await visit("ben", "ann")
	before = all_ginger()
	sleep("ann", true)
	together("ben")._give("ann", {"kind": "gift", "id": "ginger"}, {"why": "parcel", "tile": [3, 3]}, true)
	await is_home_and_well("ben", "lost sight of")
	await is_home_and_well("cat", "lost sight of")
	phones.ann.main.clock.skipped += 60.0
	sleep("ann", false)
	await wait(1.5)
	check(all_ginger() == before, "nothing is doubled after Ann wakes: %d, not %d" % [all_ginger(), before])
	check(company("ann").people.is_empty() and together("ann").hosting(), "Ann is by herself, and her home is still open")
	await can_walk("ann")


## The line is slow. Ann holds something out and says goodnight before anybody has answered.
func parcel_and_goodnight() -> void:
	await visit("ben", "ann")
	await visit("cat", "ann")
	for giver: String in ["ann", "ben"]:
		hush()
		var before := all_ginger()
		var had := ginger(giver)
		wire.lag = 0.8
		together(giver)._give("ben" if giver == "ann" else "ann", {"kind": "gift", "id": "ginger"}, {"why": "gift" if giver == "ann" else "parcel", "tile": [3, 3]}, true)
		if giver == "ann":
			together("ann").goodnight()
		else:
			together("ben").go_home()
		await wait(4.0)
		wire.lag = 0.1
		check(all_ginger() == before and ginger(giver) == had - 1, "%s's ginger arrived, once: %d, not %d" % [giver, all_ginger(), before])
		await is_home_and_well("ben", "said goodnight" if giver == "ann" else "Home again")
		if giver == "ben":
			check(not str(notes.said.ben).contains("didn't answer") and str(notes.said.ben).contains("You give Fern"), "and Ben is told that it arrived: %s" % [notes.said.ben])
		if giver == "ann":
			await is_home_and_well("cat", "said goodnight")
			await open_home("ann")
			await visit("ben", "ann")
			await visit("cat", "ann")


## Two have put something in the pot when Ann says goodnight. It is served first.
func pot_and_goodnight() -> void:
	await visit("ben", "ann")
	hush()
	for item: Dictionary in phones.ann.sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "parcel"):
		Friends.open_parcel(phones.ann.sim, item)
	var fire: Dictionary = put("fire_ring")
	if fire.is_empty():
		return
	fire.on = true
	phones.ann.main.home.refresh()
	var bowls := func(who: String) -> int: return phones[who].sim.state.kitchen.dishes.values().reduce(func(a: int, b: Variant) -> int: return a + int(b), 0)
	var had := {"ann": bowls.call("ann"), "ben": bowls.call("ben"), "cat": bowls.call("cat")}
	phones.ben.sim.state.bag.gifts["ginger"] = 1
	together("ben").act({"id": "ginger"})
	await until(func() -> bool: return phones.ann.main.cooking.pot.size() == 1, "Ben's ginger is in Ann's pot")
	together("ann").goodnight()
	await is_home_and_well("ben", "said goodnight")
	await is_home_and_well("cat", "said goodnight")
	await until(func() -> bool: return not phones.ann.main.cooking.busy(), "the pot is done")
	for who: String in had:
		check(bowls.call(who) == had[who] + 1, "%s has one bowl: %d after %d" % [who, bowls.call(who), had[who]])
	fire.on = false


## Ben is at Ann's when he accepts an invite of Cat's, and then she one of his while people are at hers.
func second_invite() -> void:
	await open_home("ann")
	await open_home("cat")
	await visit("ben", "ann")
	asked_over("ben", "cat")
	await until(func() -> bool: return is_at("ben", "cat"), "Ben is at Cat's", 30.0)
	await wait(3.0)
	check(is_at("ben", "cat"), "and stays there")
	check(not company("ann").people.has("ben"), "Ann doesn't see him any more")
	hush()
	asked_over("cat", "ann")
	await until(func() -> bool: return is_at("cat", "ann"), "Cat is at Ann's", 30.0)
	await is_home_and_well("ben", "said goodnight")
	await wait(2.0)
	check(is_at("cat", "ann"), "and stays there, too")


## Cat's home is open and nobody has come yet when she goes to Ann's by invite. Then Ben types the code she gave him.
func invite_from_open_home() -> void:
	together("cat").go_home()
	await is_home_and_well("cat")
	await open_home("cat")
	var code := together("cat").door.code
	await wait(1.0)
	asked_over("cat", "ann")
	await until(func() -> bool: return is_at("cat", "ann"), "Cat is at Ann's", 30.0)
	together("ben").visit(code)
	await wait(6.0)
	check(is_at("cat", "ann") and wire.are_together("cat", "ann"), "and is still there when somebody looks for her own home")
	together("ben").stop()
	phones.ben.main.hud.close()
	await is_home_and_well("ben")


## Ben is on his way to Ann's, with the page half turned, when he accepts another invite.
func invite_on_the_way() -> void:
	await open_home("ben")
	together("cat").go_home()
	await is_home_and_well("cat")
	together("cat").visit(together("ann").door.code)
	await until(func() -> bool: return together("cat")._turning, "Cat's page is turning")
	asked_over("cat", "ben")
	await until(func() -> bool: return is_at("cat", "ben"), "Cat is at Ben's", 30.0)
	check(away("cat").on() and company("cat").people.keys() == ["ben"], "with Ben and nobody else")
	together("ben").goodnight()
	await is_home_and_well("cat")


## Cat stops looking, and Apple finds somebody after all. Or tells her, once she is looking for somebody else, that the
## first search was called off.
func late_match() -> void:
	if together("cat").away.on():
		together("cat").go_home()
		await is_home_and_well("cat")
	hush()
	together("cat").visit("BBBBBBB2")
	await wait(0.5)
	await press("cat", "Stop looking")
	phones.cat.apple.say_later({"e": "joined", "id": "ann", "name": "Real Name"})
	phones.cat.apple.say_later({"e": "looking_failed", "domain": "GKErrorDomain", "code": 2, "why": ""})
	await wait(0.5)
	check(together("cat").party == null, "a stranger's hello doesn't open the door again")
	check(notes.said.get("cat", []).is_empty(), "and nothing more is said: %s" % [notes.said.get("cat", [])])
	together("cat").visit(together("ann").door.code)
	phones.cat.apple.say_later({"e": "looking_failed", "domain": "GKErrorDomain", "code": 2, "why": ""})
	await until(func() -> bool: return is_at("cat", "ann"), "Cat finds Ann all the same")
	phones.cat.apple.say_later({"e": "joined", "id": "ann", "name": "Real Name"})
	phones.ann.apple.say_later({"e": "joined", "id": "cat", "name": "Real Name"})
	phones.ann.apple.say_later({"e": "left", "id": "cat"}, 0.2)
	phones.ann.apple.say_later({"e": "left", "id": "cat"}, 0.3)
	await wait(4.0)
	check(is_at("cat", "ann"), "and is there however often Apple says so")
	await can_walk("cat")
	await until(func() -> bool: return company("ann").people.has("cat") and company("ann").people.cat.walker.tile == phones.cat.main.walker.tile, "Ann sees her walk")


## Ann opens another of her homes with Cat in this one, and then has her over there.
func another_home() -> void:
	hush()
	var ann: Node = phones.ann.main
	ann.save()
	await ann.swap_home(0.0)
	await is_home_and_well("cat", "said goodnight")
	await until(func() -> bool: return mode("ann") == "HOME", "Ann's other home opens")
	ann.hud.close()
	await can_walk("ann")
	check(together("ann").party == null, "nobody is asked over to it")
	await open_home("ann")
	await visit("cat", "ann")
	check(company("ann").people.cat.person.is_visible_in_tree(), "Ann sees Cat there")


## Ben's phone sleeps while he is at work on a sandcastle, then Cat's while her page is turning, long enough for Ann to
## give up on her. Then Ann says goodnight with the castle half built.
func asleep_in_the_middle() -> void:
	await visit("ben", "ann")
	var t := together("ann")
	t.start_building("sandcastle")
	await until(func() -> bool: return not together("ben").site.is_empty(), "there is something to build")
	together("ben")._lend_a_hand()
	await until(func() -> bool: return int(t.site.done) >= 1, "Ben starts on it")
	await nap("ben", 10.0, 6.0)
	await until(func() -> bool: return int(t.site.done) >= 2 and phones.ben.main.person.action != "", "and goes on after a nap")
	together("cat").go_home()
	await is_home_and_well("cat")
	hush()
	together("cat").visit(t.door.code)
	await until(func() -> bool: return together("cat")._turning, "Cat's page is turning")
	await nap("cat", 60.0, 2.0)
	await is_home_and_well("cat", "lost sight of")
	await visit("cat", "ann")
	hush()
	t.goodnight()
	await is_home_and_well("ann", "wasn't finished")
	await is_home_and_well("ben", "said goodnight")
	await is_home_and_well("cat", "said goodnight")
	check(phones.ben.sim.state.home.items.all(func(i: Dictionary) -> bool: return i.id != "sandcastle") and together("ben").site.is_empty(), "nothing of it follows Ben home")


## Cat is out at the home of a friend who is away, or just on the way there, when she accepts an invite.
func invite_at_a_neighbours() -> void:
	Visits.switched_on = true
	var near: Neighbours = together("cat").neighbours
	Visits.take_lock(phones.cat.sim, preload("res://tests/pretend_lock.gd").new_lock())
	var pal := Visits.add_pal(phones.cat.sim, Visits.new_code(), "n_wren", phones.cat.main.clock.now())
	near.copies[int(pal.uid)] = {"name": "n_wren", "tide": [], "read": "", "crabs": [], "state": Friends.tidy_visit(Friends.for_friends(phones.ben.sim.state), phones.cat.sim.content)}
	await open_home("ann")
	for late: bool in [false, true]:
		near.go(pal)
		await until(func() -> bool: return together("cat")._turning if not late else mode("cat") == "VISITING", "Cat goes over to a friend who is out")
		asked_over("cat", "ann")
		await until(func() -> bool: return is_at("cat", "ann"), "Cat is at Ann's", 30.0)
		check(away("cat").pal.is_empty(), "and nowhere else")
		together("cat").go_home()
		await is_home_and_well("cat")
	Visits.switched_on = false


## The host's phone runs out in the middle of building, hand in hand and at the table. Everybody gets home.
func cut_short() -> void:
	await both_at_anns()
	hush()
	var t := together("ann")
	t.start_building("sandcastle")
	await until(func() -> bool: return not together("ben").site.is_empty(), "there is something to build")
	together("ben")._lend_a_hand()
	company("cat").hands["me"] = "ann"
	await until(func() -> bool: return phones.ben.main.person.action != "", "Ben is at work")
	await press_words("cat")
	wire.cut["ann"] = true
	phones.ann.main.process_mode = Node.PROCESS_MODE_DISABLED
	wire.leave("ann")
	await is_home_and_well("ben", "lost sight of")
	await is_home_and_well("cat", "lost sight of")
	check(together("ben").site.is_empty() and phones.ben.main.person.action == "", "with their hands free")
	for who: String in phones:
		var again := Sim.new(phones.ann.main.content)
		again.resume(SaveFile.new(phones[who].path).read(), phones[who].main.clock.now())
		check(not again.state.home.items.is_empty() and again.state.crab.name == "Secret " + who, who + "'s home opens again")


## Ann is on the seat between the crab's eyes and sends it off, looks in her satchel and takes out the camera, all with people
## in her garden. Nobody is moved, and she isn't told that they left.
func host_elsewhere() -> void:
	await open_home("ann")
	await visit("ben", "ann")
	hush()
	var ann: Node = phones.ann.main
	ann.travel.go()
	await until(func() -> bool: return mode("ann") == "PROW", "Ann sits down in front")
	await wait(1.0)
	ann.sim.set_off(ann.clock.now())
	ann.postcards.open()
	check(ann.postcards.is_open(), "and takes out the camera")
	await wait(1.0)
	await can_walk("ben")
	ann.postcards.close()
	ann.travel.leave()
	check(mode("ann") == "HOME", "Ann gets up again")
	await open_satchel("ann")
	await nap("ann", 10.0)
	ann.hud.cloth.open = false
	check(is_at("ben", "ann"), "and Ben is still there: %s" % [notes.said])
	await can_walk("ann")
	await until(func() -> bool: return company("ben").people.ann.walker.tile == ann.walker.tile and not company("ben").people.ann.down, "and sees Ann where she is")


## A friend's home arrives while Cat is in the middle of something of her own: on the seat, on her beach, framing a
## postcard, with a thing in her hand, with the satchel open, fast asleep.
func arrives_in_the_middle() -> void:
	var cat: Node = phones.cat.main
	var things: int = cat.sim.state.home.items.size()
	for what: String in ["seat", "beach", "way down", "postcard", "hand", "satchel", "words"]:
		hush()
		match what:
			"seat":
				cat.travel.go()
				await until(func() -> bool: return mode("cat") == "PROW", "Cat sits down in front")
			"beach", "way down":
				cat.ashore.go_down()
				await until(func() -> bool: return mode("cat") == ("SHORE" if what == "beach" else "MOVING"), "Cat goes to her beach", 40.0)
			"postcard": cat.postcards.open()
			"hand":
				await calm("cat")
				var thing: Dictionary = cat.sim.state.home.items.filter(func(i: Dictionary) -> bool: return not cat.content.is_ground(i.id))[0]
				cat.hands.lift({"how": "move", "uid": int(thing.uid), "id": thing.id, "thing": thing, "plant": false, "turn": int(thing.turn)}, cat.home.things[int(thing.uid)])
				await wait(0.3)
				check(cat.hands.busy(), "Cat lifts something")
			"satchel": await open_satchel("cat")
			"words": cat._on_settings("text")
		together("cat").visit(together("ann").door.code)
		await until(func() -> bool: return is_at("cat", "ann"), "Cat gets to Ann's from the " + what, 40.0)
		check(not cat.postcards.is_open() and not cat.hands.busy() and not cat.hud.is_open() and not cat.hud.cloth.open and cat.shore == null, "with everything put down: " + what)
		await can_walk("cat")
		together("cat").go_home()
		await is_home_and_well("cat")
	check(cat.sim.state.home.items.size() == things, "nothing of hers is lost or doubled")
	cat._on_settings("text")
	cat._on_settings("text")
	cat.hud.close()


## Ben sits, then holds Cat's hand, then has the words open, and each time his phone sleeps. Then he and Ann both sleep
## for a minute, which nobody but Cat is awake for.
func both_asleep() -> void:
	await both_at_anns()
	var bench: Dictionary = put("bench")
	await until(func() -> bool: return not bench.is_empty() and away("ben").home.things.has(int(bench.uid)), "there is a bench")
	phones.ben.main.uses.sit(away("ben").sim.by_uid(int(bench.uid)))
	await until(func() -> bool: return phones.ben.main.person.action == "sit", "Ben sits down")
	await nap("ben", 20.0, 10.0)
	await wait(1.0)
	check(phones.ben.main.person.action == "sit" and company("cat").people.ben.person.action == "sit", "and is sitting there still")
	await can_walk("ben")
	company("ben").hands["me"] = "cat"
	together("ben")._tell_hands()
	await until(func() -> bool: return company("cat").hands.get("ben", "") == "me", "Cat has him by the hand")
	await nap("cat", 20.0, 10.0)
	await wait(1.0)
	check(company("cat").hands.get("ben", "") == "me" and company("ben").hands.get("me", "") == "cat", "and still has")
	hush()
	sleep("ann", true)
	sleep("ben", true)
	await is_home_and_well("cat", "lost sight of")
	for who: String in ["ann", "ben"]:
		phones[who].main.clock.skipped += 60.0
		sleep(who, false)
	await is_home_and_well("ben", "lost sight of")
	await wait(2.0)
	check(together("ann").hosting() and company("ann").people.is_empty(), "Ann is alone, with her home open")
	await visit("ben", "ann")


## The phone puts the game away for good while it is out of sight, and it is opened again afterwards.
func closed_and_opened() -> void:
	await both_at_anns()
	hush()
	var before := all_ginger()
	for who: String in ["ben", "ann"]:
		sleep(who, true)
		await reopen(who)
		check(together(who).party == null and at_home(who), who + " is in their own home")
		check(phones[who].sim.state.crab.name == "Secret " + who, "which is as it was")
		await can_walk(who)
		if who == "ben":
			await wait(1.0)
			check(is_at("cat", "ann"), "Cat and Ann go on without him")
			hush()
	await is_home_and_well("cat", "lost sight of")
	check(all_ginger() == before, "nothing is lost or doubled: %d, not %d" % [all_ginger(), before])
	await open_home("ann")
	await visit("ben", "ann")
	await visit("cat", "ann")


## The same phone and the same file, with the game started afresh. Apple tells the others.
func reopen(who: String) -> void:
	var p: Phone = phones[who]
	var skipped: float = p.main.clock.skipped
	p.main.queue_free()
	p.main = null
	wire.leave(who)
	wire.on_way = wire.on_way.filter(func(m: Array) -> bool: return m[1] != who)
	wire.asleep.erase(who)
	await process_frame
	await process_frame
	p.main = (load("res://main.tscn") as PackedScene).instantiate()
	p.main.save_file = SaveFile.new(p.path)
	p.apple = new_apple()
	p.apple.who = who
	p.apple.wire = wire
	wire.links[who] = p.apple
	p.main.backup.apple = p.apple
	p.view.add_child(p.main)
	p.main.clock.skipped = skipped
	await until(func() -> bool: return p.main.mode == p.main.Mode.HOME, who + "'s home opens")
	p.main.hud.close()
	await wait(1.0)
	p.main.hud.close()


## Ben and Cat have the same code, and nobody is at home there. They find each other and nothing else, and can stop. Then
## Ann types the code she has just been given herself.
func nobody_there() -> void:
	await both_at_anns()
	for who: String in ["ben", "cat"]:
		together(who).go_home()
		await is_home_and_well(who)
	hush()
	for who: String in ["ben", "cat"]:
		together(who).visit("BBBBBBB2")
	await wait(20.0)
	for who: String in ["ben", "cat"]:
		check(at_home(who) or mode(who) == "HOME", who + " is at home meanwhile")
		await press(who, "Stop looking")
	await wait(3.0)
	for who: String in ["ben", "cat"]:
		await is_home_and_well(who)
		var of_people: Array = notes.said.get(who, []).filter(func(t: String) -> bool: return t.contains("home") or t.contains("reach") or t.contains("sight"))  # The crab may have an idea of its own.
		check(of_people.is_empty(), "and nothing is said about people nobody asked for: %s" % [of_people])
	hush()
	var code: String = together("ann").door.code
	together("ann").visit(code)
	await wait(3.0)
	await press("ann", "Stop looking")
	await wait(1.0)
	check(together("ann").party == null and not together("ann").hosting(), "Ann's home is closed")
	await is_home_and_well("ann")


## Cat is on her way down to the beach of a friend who is out, or down there, or on her way up, when she is asked over.
func invite_on_their_beach() -> void:
	Visits.switched_on = true
	Visits.take_lock(phones.cat.sim, preload("res://tests/pretend_lock.gd").new_lock())
	Visits.add_pal(phones.cat.sim, Visits.new_code(), "n_wren", phones.cat.main.clock.now())
	Visits.switched_on = true
	var near: Neighbours = together("cat").neighbours
	var pal: Dictionary = Visits.pals(phones.cat.sim)[0]
	near.copies[int(pal.uid)] = {"name": "n_wren", "tide": [], "read": "", "crabs": [], "state": Friends.tidy_visit(Friends.for_friends(phones.ben.sim.state), phones.cat.sim.content)}
	await open_home("ann")
	for when: String in ["down", "there", "up"]:
		near.go(pal)
		await until(func() -> bool: return mode("cat") == "VISITING", "Cat is at a friend's who is out")
		away("cat").go_down()
		if when != "down":
			await until(func() -> bool: return phones.cat.main.shore != null and mode("cat") == "VISITING", "Cat is on their beach")
		if when == "up":
			away("cat").go_up()
		asked_over("cat", "ann")
		await until(func() -> bool: return is_at("cat", "ann"), "Cat is at Ann's from the beach, " + when, 30.0)
		check(phones.cat.main.shore == null and away("cat").pal.is_empty() and phones.cat.main.person.get_parent() == away("cat").home, "and stands in Ann's garden")
		await can_walk("cat")
		together("cat").go_home()
		await is_home_and_well("cat")
	Visits.switched_on = false


## Somebody who has never been here before isn't shown Apple's page out of nowhere. Once they look at Friends and say who
## they are, an invite they have already accepted is heard.
func brand_new() -> void:
	var cat: Node = phones.cat.main
	cat.sim.state.friends.name = ""
	for asked: String in ["called", "shown"]:
		cat.sim.state.friends.erase(asked)
	cat.save()
	sleep("cat", true)
	await reopen("cat")
	check(not "start" in phones.cat.apple.asked, "nobody is asked to sign in")
	together("cat").open_page()
	await type_name("cat", "Pip")
	await until(func() -> bool: return "start" in phones.cat.apple.asked, "until they have picked a name")
	asked_over("cat", "ann")
	await until(func() -> bool: return is_at("cat", "ann"), "Then the invite is heard", 30.0)
	check(company("ann").people.cat.name.text == "Pip", "and Ann reads their name")
	together("ann").goodnight()
	await is_home_and_well("cat", "said goodnight")
