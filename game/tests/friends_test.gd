extends SceneTree
## Four phones in one room, without phones or Apple: hosting, visiting, gifts, bad lines, leaving and coming back.
##   godot --headless --path game -s res://tests/friends_test.gd

const Hostile := preload("res://tests/hard_hostile_test.gd")

var ears := Hostile.Ears.new()
var failures := PackedStringArray()
var phones := {}
var wire: Array = []  ## {at, from, to, text}
var now := 0.0
var lag := 0.12
var cut := {}  ## Phones nobody can hear, and who hear nobody.
var deaf := {}  ## "from>to" for each way in which nothing arrives.
var asleep := {}  ## Phones whose game is in the background. What is sent to them waits.
var rng := RandomNumberGenerator.new()


func _initialize() -> void:
	rng.seed = 5
	OS.add_logger(ears)
	for test: String in ["pack", "visit", "gifts_once", "too_many", "drop", "host_goes", "comes_back", "away", "away_too_long", "early_words", "other_version", "big_home",
			"told", "presents", "private", "tidy", "parcels", "together",
			"nap", "long_nap", "host_naps", "line_blinks", "goodnight_with_present", "late_words",
			"nonsense", "floods", "one_host", "a_fifth", "strange_homes", "strange_news", "strange_gifts",
			"missed", "missed_last", "out_of_order", "not_really_gone", "gone_for_good", "comes_and_goes", "pieces_mixed", "asked_again", "all_at_once", "on_its_way", "fullest_home", "newer_home"]:
		phones.clear()
		wire.clear()
		cut.clear()
		deaf.clear()
		asleep.clear()
		lag = 0.12
		var before := failures.size()
		call("test_" + test)
		check(ears.mistakes.is_empty(), "the game stumbles: " + ", ".join(ears.mistakes))
		ears.mistakes.clear()
		print(("ok      " if failures.size() == before else "FAILED  ") + test)
	for f in failures:
		printerr("FAILED: " + f)
	quit(0 if failures.is_empty() else 1)


func check(good: bool, what: String) -> void:
	if not good:
		failures.append(what)


func old_home() -> Dictionary:
	return SaveFile.decode(FileAccess.get_file_as_string("res://tests/home_20261222.json"))


func phone(id: String, hosting := false) -> Dictionary:
	var p := Party.new()
	var d := {"party": p, "came": [], "went": [], "over": "", "things": [], "kept": 0, "moves": {}, "said": []}
	phones[id] = d
	p.post = func(to: String, sure: bool, text: String) -> void:
		for other: String in (phones.keys() if to == "" else [to]):
			if other == id or (not sure and rng.randf() < 0.3):  # Three in ten of the unsure ones go missing.
				continue
			wire.append({"at": now + lag * rng.randf_range(0.5, 1.5) if not sure else now + lag, "from": id, "to": other, "text": text})
	p.person_came.connect(func(who: String) -> void: d.came.append(who))
	p.person_went.connect(func(who: String, why: String) -> void: d.went.append([who, why]))
	p.over.connect(func(why: String) -> void: d.over = why)
	p.thing_came.connect(func(thing: Dictionary, _f: String) -> void: d.things.append(int(thing.uid)))
	p.gift_kept.connect(func(_n: int) -> void: d.kept += 1)
	p.person_moved.connect(func(who: String, tile: Vector2i, _j: bool) -> void: d.moves[who] = tile)
	p.person_said.connect(func(who: String, line: int) -> void: d.said.append([who, line]))
	if hosting:
		p.open_home(old_home())
		p.place = func(what: String, tile: Vector2i) -> Dictionary:
			var uid := int(p.home.home.next_uid)
			p.home.home.next_uid = uid + 1
			var thing := {"id": what, "uid": uid, "tile": [tile.x, tile.y], "turn": 0, "placed_utc": 1766400000.0}
			p.home.home.items.append(thing)
			return thing
	return d


func meet(a: String, b: String) -> void:
	phones[a].party.met(b, b)
	phones[b].party.met(a, a)


func run(seconds: float) -> void:
	var end := now + seconds
	while now < end:
		now += 0.05
		var due := wire.filter(func(w: Dictionary) -> bool: return w.at <= now and not asleep.has(w.to))
		wire = wire.filter(func(w: Dictionary) -> bool: return w.at > now or asleep.has(w.to))
		for w: Dictionary in due:
			if phones.has(w.to) and not cut.has(w.to) and not cut.has(w.from) and not deaf.has(w.from + ">" + w.to):
				phones[w.to].party.hear(w.from, w.text)
		for id: String in phones:
			if not asleep.has(id):
				phones[id].party.step(0.05)


func things(id: String) -> int:
	return phones[id].party.home.home.items.size()


func test_pack() -> void:
	var home := old_home()
	check(SaveFile.encode(Party.unpack(Party.pack(home))) == SaveFile.encode(home), "a home is the same after the trip")
	check(Party.unpack("").is_empty() and Party.unpack("9:rubbish").is_empty() and Party.unpack("99999999:AAAA").is_empty(), "rubbish is refused")
	check(Party.for_friends(home).crab.name == "" and home.crab.name != "", "typed names stay at home")


func test_visit() -> void:
	phone("ann", true)
	for id: String in ["bob", "cat", "dan"]:
		phone(id)
	for pair: Array in [["ann", "bob"], ["ann", "cat"], ["bob", "cat"], ["ann", "dan"], ["bob", "dan"], ["cat", "dan"]]:
		meet(pair[0], pair[1])
	run(3.0)
	for id: String in ["bob", "cat", "dan"]:
		check(phones[id].party.home.get("home", {}).get("items", []).size() == things("ann"), id + " sees the home")
		check(phones[id].party.host == "ann" and phones[id].came.size() == 3, id + " sees three others")
	phones.bob.party.walk(Vector2i(3, 2))
	phones.cat.party.say(2)
	run(1.0)
	for id: String in ["ann", "cat", "dan"]:
		check(phones[id].moves.get("bob") == Vector2i(3, 2), id + " saw bob walk")
	check(phones.ann.said == [["cat", 2]], "ann heard cat")
	check(phones.ann.party.people.bob.trip >= 0.0, "the trip is timed")


func test_gifts_once() -> void:
	phone("ann", true)
	phone("bob")
	phone("cat")
	meet("ann", "bob")
	meet("ann", "cat")
	meet("bob", "cat")
	run(2.0)
	var before := things("ann")
	lag = 4.0  # Slower than the giver's patience, so every gift is sent more than once.
	phones.bob.party.give("lantern", Vector2i(1, 1))
	phones.cat.party.give("pot", Vector2i(2, 1))
	phones.ann.party.give("pot", Vector2i(3, 1))
	run(20.0)
	lag = 0.12
	run(10.0)
	for id: String in phones:
		check(things(id) == before + 3, "%s has %d new things, not 3" % [id, things(id) - before])
		check(phones[id].things.size() == 3 and phones[id].kept == 1, id + " was told once")
	check(phones.bob.party.gifts_waiting() == 0, "bob has his receipt")


func test_too_many() -> void:
	phone("ann", true)
	for id: String in ["bob", "cat", "dan", "eve"]:
		phone(id)
		meet("ann", id)
		run(1.0)
	check(phones.eve.over == "full", "the fifth is told the home is full")
	check(phones.dan.over == "" and phones.ann.came.size() == 3, "the others stay")


func test_drop() -> void:
	phone("ann", true)
	phone("bob")
	meet("ann", "bob")
	run(2.0)
	cut.bob = true
	run(6.0)
	check(phones.ann.party.is_quiet("bob") and phones.ann.went.is_empty(), "a short silence only looks far away")
	cut.clear()
	run(3.0)
	check(not phones.ann.party.is_quiet("bob") and phones.bob.over == "", "and it mends itself")
	phones.bob.party.give("pot", Vector2i(1, 1))
	cut.bob = true
	run(8.0)
	cut.clear()
	run(5.0)
	check(phones.bob.kept == 1 and phones.ann.things.size() == 1, "a gift sent into the silence still arrives")
	cut.bob = true
	run(27.0)
	check(phones.ann.went == [["bob", "dropped"]], "a long silence counts as leaving")
	check(phones.bob.over == "dropped" and things("bob") == things("ann"), "the guest keeps the copy")


func test_host_goes() -> void:
	phone("ann", true)
	phone("bob")
	phone("cat")
	meet("ann", "bob")
	meet("ann", "cat")
	meet("bob", "cat")
	run(2.0)
	phones.ann.party.leave()
	run(1.0)
	check(phones.bob.over == "left" and phones.cat.over == "left", "goodnight ends the visit for everyone")
	check(phones.bob.party.people.is_empty() and phones.bob.went.size() == 2, "and everyone goes")


func test_comes_back() -> void:
	phone("ann", true)
	phone("bob")
	meet("ann", "bob")
	run(2.0)
	phones.bob.party.give("pot", Vector2i(1, 1))
	run(2.0)
	phone("bob")  # The app was closed and opened again before anyone noticed.
	phones.bob.party.met("ann", "ann")
	run(3.0)
	check(phones.bob.party.home.get("home", {}).get("items", []).size() == things("ann"), "whoever comes back gets the home again")
	phones.bob.party.give("lantern", Vector2i(2, 1))
	run(2.0)
	check(phones.ann.things.size() == 2 and phones.bob.kept == 1, "and can give again")


func test_early_words() -> void:
	phone("ann", true)
	phone("bob")
	phones.ann.party.met("bob", "Bob")
	run(1.0)
	phones.bob.party.met("ann", "Ann")
	run(1.0)
	check(phones.bob.party.home.has("home") and phones.bob.party.people.ann.name == "Ann", "words that come before the meeting are not lost")


func test_other_version() -> void:
	phone("bob")
	phones.bob.party.met("ann", "Ann")
	phones.bob.party.hear("ann", JSON.stringify({"k": "hello", "v": 99, "host": true, "s": 1}))
	check(phones.bob.over == "version", "a home from a different version is turned down kindly")


func test_big_home() -> void:
	phone("ann", true)
	var home: Dictionary = phones.ann.party.home
	for i in 1500:
		home.home.items.append({"id": "pot", "uid": 1000 + i, "tile": [rng.randi() % 50, rng.randi() % 50], "turn": rng.randi() % 4, "placed_utc": 1766400000.0 + rng.randi() % 90000})
	phone("bob")
	meet("ann", "bob")
	run(2.0)
	check(things("bob") == things("ann"), "a very full home arrives whole")
	print("        %d things travel as %.0f KB" % [things("ann"), Party.pack(home).length() / 1024.0])


# --- What visits are made of --------------------------------------------------------------------------------------


func a_sim() -> Sim:
	var sim := Sim.new(Content.new())
	sim.resume(old_home(), 1766400000.0)
	return sim


## Anything the game passes on arrives once with each, or only with whoever it was for.
func test_told() -> void:
	phone("ann", true)
	phone("bob")
	phone("cat")
	var heard := {"ann": [], "bob": [], "cat": []}
	for id: String in phones:
		phones[id].party.told.connect(func(who: String, what: String, with: Dictionary) -> void: heard[id].append([who, what, with.get("id")]))
	phones.ann.party.me = {"name": "n_fern"}
	meet("ann", "bob")
	meet("ann", "cat")
	meet("bob", "cat")
	run(2.0)
	check(phones.bob.party.people.ann.me.get("name") == "n_fern", "the card comes with the hello")
	phones.bob.party.tell("gesture", {"id": "wave"})
	phones.cat.party.tell("hand", {"id": "x"}, "bob")
	phones.ann.party.change_me({"name": "n_wren"})
	run(1.0)
	check(heard.ann == [["bob", "gesture", "wave"]], "Ann hears one wave: %s" % [heard.ann])
	check(heard.bob == [["cat", "hand", "x"]], "a hand is offered to one person: %s" % [heard.bob])
	check(heard.cat == [["bob", "gesture", "wave"]], "Cat hears one wave: %s" % [heard.cat])
	check(phones.cat.party.people.ann.me.name == "n_wren", "a new name reaches everybody")
	for junk: String in ["", "[]", "{", "7", '{"k":"x"}', '{"k":"x","x":3,"w":[]}', '{"k":"present"}', '{"k":"present","n":1,"gift":"x"}', '{"k":"me","me":4}', '{"k":"got","n":99}', '{"k":"walk"}', '{"k":"walk","tile":[1]}']:
		phones.ann.party.hear("bob", junk)
	check(heard.ann.size() == 1 and phones.ann.party.people.size() == 2, "nonsense changes nothing")


## A present on a slow line is taken once, and the giver hears so once.
func test_presents() -> void:
	phone("ann", true)
	phone("bob")
	meet("ann", "bob")
	run(2.0)
	var taken := []
	var answers := []
	phones.ann.party.take = func(who: String, gift: Dictionary, _with: Dictionary) -> bool:
		taken.append([who, gift.id])
		return gift.id != "too_big"
	phones.bob.party.present_answered.connect(func(n: int, ok: bool) -> void: answers.append([n, ok]))
	lag = 4.0
	var first: int = phones.bob.party.present("ann", {"kind": "gift", "id": "ginger"})
	var second: int = phones.bob.party.present("ann", {"kind": "stored", "id": "too_big"})
	run(20.0)
	lag = 0.12
	run(10.0)
	check(taken == [["bob", "ginger"], ["bob", "too_big"]], "each is taken once: %s" % [taken])
	check(answers.size() == 2 and [first, true] in answers and [second, false] in answers, "and answered once: %s" % [answers])


## Nothing a player has typed is in the home friends get.
func test_private() -> void:
	var sim := a_sim()
	sim.state.crab.name = "Typed One"
	sim.state.save_id = "who-i-am"
	sim.state.bag.gifts["ginger"] = 4
	sim.crabs.data.mine.append({"uid": 1, "kind": "biscuit", "glaze": 0, "name": "Typed Two", "age": "little", "shell": "", "shared": 0, "out": true})
	var out := JSON.stringify(Friends.for_friends(sim.state))
	for secret: String in ["Typed One", "Typed Two", "who-i-am", "ginger\":4"]:
		check(not secret in out, secret + " stays at home")
	check(sim.state.crab.name == "Typed One" and int(sim.state.bag.gifts.ginger) == 4, "and the home itself is as it was")
	check(Friends.for_friends(sim.state).home.items.size() == sim.state.home.items.size(), "all that stands there can be seen")


## Cards from other phones hold only what this phone knows.
func test_tidy() -> void:
	var sim := a_sim()
	for bad: Variant in [null, 3, "x", [], {"worn": 4, "crab": []}, {"worn": {"head": {"id": "nothing"}, "body": 5}, "crab": {"kind": "dragon"}}]:
		var card := Friends.tidy_card(bad, sim)
		check(card.worn.is_empty() and card.crab.is_empty() and card.looks == HeadModels.USUAL, "%s is nobody in particular" % [bad])
	var looks: Dictionary = Friends.tidy_card({"looks": {"skin": 2, "hair": HeadModels.STYLES[1], "shade": "Rude Word", "eyes": [], "extras": ["Rude Word"], "say": "Rude Word"}}, sim).looks
	check(looks.skin == 2 and looks.hair == HeadModels.STYLES[1] and "Rude" not in str(looks), "a friend's face and hair are as they chose them, and nothing else comes along: %s" % looks)
	check(Friends.tidy_card({"name": "Rude Word"}, sim).name == "Rude Word" and Friends.name_of("Rude Word") != "Rude Word", "a name that isn't in the list is never shown")
	check(Friends.phrase("Rude Word") == "" and not Friends.is_gesture("Rude Word"), "nor words, nor gestures")
	check(Friends.tidy_names(["n_fern", "Rude Word", 4, "n_wren"]) == ["n_fern", "n_wren"], "nor names on what was built")
	check(Friends.tidy_crab({"kind": "moss", "age": "grand", "shell": "gold", "glaze": 99, "name": "Rude Word"}, sim).name == "", "nor a crab's name")
	var seat := Friends.tidy_thing({"id": "log_stool", "uid": 9, "tile": [3, 3], "skin": Wardrobe.dyes().keys()[0], "look": {"sand": 2, "lid": "Typed Words", "Bad Key": 1, "deep": {}, "dishes": ["Rude Word", 4]}}, sim.content)
	check(seat.skin == Wardrobe.dyes().keys()[0] and seat.look == {"sand": 2, "dishes": []}, "furniture keeps its colour and how it was left, and nothing typed: %s" % seat)
	var pot := Friends.tidy_thing({"id": "clay_pot", "uid": 9, "tile": [3, 3], "look": Pottery.tidy({}).merged({"glaze": "Rude Word"}, true)}, sim.content)
	check(pot.look == Pottery.tidy({}), "a pot keeps its shape")
	var rack := Friends.tidy_thing({"id": "drying_rack", "uid": 9, "tile": [3, 3], "look": {"on": [null, {"kind": "gift", "id": "ginger", "t": 5.0}, {"kind": "gift", "id": "Rude Word", "t": 5.0}, "Rude Word"]}}, sim.content)
	check(rack.look.on == [null, {"kind": "gift", "id": "ginger", "t": 5.0}, null, null], "what hangs on a rack is what the game knows: %s" % rack)
	var feeder := Friends.tidy_thing({"id": "feeder", "uid": 9, "tile": [3, 3], "look": {"of": "copper", "paint": "ginger", "mark": "Rude Word", "food": ["banana", "Rude Word", 4], "left": "Rude Word"}}, sim.content)
	check(feeder.look == {"of": "copper", "paint": "ginger", "mark": "", "food": ["banana"], "left": []}, "a feeder is as it was made: %s" % feeder)
	# A set that starts to keep something new has to say so in Friends._tidy_look, or friends will not see it.
	var said := FileAccess.get_file_as_string("res://core/friends.gd")
	var kept := RegEx.create_from_string("[\\s(]keep\\(\\w+, \"(\\w+)\"")
	for file: String in DirAccess.get_files_at("res://play/home"):
		for hit: RegExMatch in kept.search_all(FileAccess.get_file_as_string("res://play/home/" + file)) if file.ends_with(".gd") else []:
			check(hit.get_string(1) in ["painting", "shows"] or "\"%s\"" % hit.get_string(1) in said, "friends see the %s that %s keeps" % [hit.get_string(1), file])
	check(not Friends.tidy_thing({"id": "log_stool", "uid": 9, "tile": [3, 3], "skin": "Rude Word", "look": "Rude Word"}, sim.content).has("skin"), "and no colour that isn't one")
	var words: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/friends.json")).words
	var used := RegEx.create_from_string("[\\s.(]say\\(\"(\\w+)\"[,)]")
	for file: String in ["friends/together.gd", "friends/building_together.gd", "friends/giving.gd", "friends/meeting.gd", "friends/shared_pot.gd", "friends/visit_pages.gd", "friends/visiting_crabs.gd", "friends/away.gd", "friends/door.gd", "friends/neighbours.gd", "core/visits.gd", "play/satchel.gd"]:
		for hit: RegExMatch in used.search_all(FileAccess.get_file_as_string("res://" + file)):
			check(words.has(hit.get_string(1)), "%s says %s" % [file, hit.get_string(1)])
	for why: String in ["left", "dropped", "full", "version", "unreadable"]:
		check(words.has("over_" + why), "a visit that ends says why: " + why)
	check(Friends.gestures().size() == 10 and Friends.phrases().size() == 23 and Friends.builds().size() == 4, "ten gestures, twenty-three phrases, four things to build")


func test_parcels() -> void:
	var sim := a_sim()
	var gift := {"kind": "gift", "id": "ginger"}
	var had := Friends.held(sim, gift)
	var item := Friends.leave_parcel(sim, gift, Vector2i(3, 3), "n_wren", 1766400000.0)
	check(not item.is_empty() and Friends.held(sim, gift) == had, "a parcel waits to be opened")
	var state := SaveFile.decode(SaveFile.encode(sim.state))
	var later := Sim.new(Content.new())
	later.resume(state, 1766500000.0)
	item = later.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == Friends.PARCEL)[0]
	check(Friends.open_parcel(later, item).id == "ginger" and Friends.held(later, gift) == had + 1, "also after closing the game")
	check(Friends.open_parcel(later, item).is_empty() and Friends.held(later, gift) == had + 1, "and is opened once")
	for i in 40:
		Friends.leave_parcel(sim, gift, Vector2i(3, 3), "n_wren", 1766400000.0)
	check(sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == Friends.PARCEL).size() <= Friends.MOST_PARCELS, "a home is never buried in them")
	for bad: Variant in [null, {}, {"kind": "gift", "id": "gold"}, {"kind": "stored", "id": "parcel"}, {"kind": "coat", "id": "x"}, {"kind": "gift", "id": 4}]:
		check(not Friends.can_be_given(sim.content, bad), "%s is no present" % [bad])


func test_together() -> void:
	for b: Dictionary in Friends.builds():
		var sim := a_sim()
		var tile: Variant = Friends.room_for(sim, b.id, Vector2i(3, 3))
		check(tile != null, "an old home has room for a " + b.id)
		if tile == null:
			continue
		var site := Friends.new_site(b.id, tile)
		for i in 50:
			Friends.help(site, "ann")
		check(not Friends.is_done(site), b.id + " can't be finished alone")
		check(Friends.help(site, "bob") and Friends.is_done(site) and not Friends.help(site, "bob"), "a friend finishes it")
		var made := Friends.finish(sim, site, ["n_fern", "n_wren", "Rude Word"], 1766400000.0)
		check(made.by == ["n_fern", "n_wren"] and made in sim.state.home.items, b.id + " stands there with their names")
		var again := Sim.new(Content.new())
		again.resume(SaveFile.decode(SaveFile.encode(sim.state)), 1766500000.0)
		check(again.state.home.items.any(func(i: Dictionary) -> bool: return i.id == b.id and i.get("by", []).size() == 2), "also after closing the game")


# --- Vanishing, sleeping and leaving in the middle ----------------------------------------------------------------


## Gives everybody a satchel with one ginger in it, which goes from hand to hand as it does in the game.
func satchels() -> Dictionary:
	var has := {}
	for id: String in phones:
		has[id] = 1
		var p: Party = phones[id].party
		p.take = func(_from: String, _gift: Dictionary, _with: Dictionary) -> bool:
			has[id] += 1
			return true
		p.present_answered.connect(func(_n: int, ok: bool) -> void: has[id] -= int(ok))
		if p.has_signal("arrived_after_all"):
			p.connect("arrived_after_all", func(_to: String, _gift: Dictionary, _with: Dictionary) -> void: has[id] -= 1)
	return has


func three_at_anns() -> Dictionary:
	phone("ann", true)
	phone("bob")
	phone("cat")
	meet("ann", "bob")
	meet("ann", "cat")
	meet("bob", "cat")
	run(2.0)
	return satchels()


func see_each_other(who: Array) -> void:
	for a: String in who:
		for b: String in who:
			check(a == b or phones[a].party.people.has(b) and phones[a].party.people[b].greeted, "%s sees %s" % [a, b])


func nap(who: String, seconds: float, knows := true) -> void:
	asleep[who] = true
	run(seconds)
	asleep.erase(who)
	phones[who].party.woke.callv([seconds] if knows and phones[who].party.woke.get_argument_count() else [])


## A short sleep is a short silence, whoever it is and whatever was on its way.
func test_nap() -> void:
	for sleeper: String in ["bob", "ann"]:
		for seconds: float in [5.0, 20.0]:
			phones.clear()
			wire.clear()
			var has := three_at_anns()
			phones.ann.party.present("bob", {"kind": "gift", "id": "ginger"})
			phones.bob.party.present("ann", {"kind": "gift", "id": "ginger"})
			nap(sleeper, seconds)
			run(5.0)
			see_each_other(["ann", "bob", "cat"])
			check(has == {"ann": 1, "bob": 1, "cat": 1}, "each has the other's ginger after %s slept %d s: %s" % [sleeper, seconds, has])
			check(phones.bob.went.is_empty() and phones.bob.over == "" and phones.ann.went.is_empty(), "and nobody was thought to have gone")


## The others have let go of whoever sleeps for a minute. On waking they are either properly out or properly back in,
## never standing in a home where nobody can see them, and a present for them is in one satchel only.
func test_long_nap() -> void:
	for knows: bool in [true, false]:  # Whether their phone can tell how long it was.
		phones.clear()
		wire.clear()
		var has := three_at_anns()
		phones.ann.party.present("bob", {"kind": "gift", "id": "ginger"})
		nap("bob", 60.0, knows)
		run(8.0)
		check(has.ann + has.bob + has.cat == 3, "no ginger is lost or doubled: %s" % [has])
		if knows:
			check(phones.bob.over == "dropped", "Bob goes home at once")
			see_each_other(["ann", "cat"])
		else:
			see_each_other(["ann", "bob", "cat"])


## Bob has said that he is putting his phone away, as he does to answer a message. His place is kept, and he comes back to it
## by himself, whether the line held or not.
func test_away() -> void:
	for seconds: float in [10.0, 60.0, 240.0]:
		for held: bool in [true, false]:
			phones.clear()
			wire.clear()
			var has := three_at_anns()
			phones.ann.party.walk(Vector2i(2, 2))
			phones.bob.party.go_away()
			run(1.0)
			check(phones.ann.party.is_away("bob") and phones.cat.party.is_away("bob"), "the others know")
			phones.ann.party.present("bob", {"kind": "gift", "id": "ginger"})
			asleep["bob"] = true
			if not held:
				run(minf(seconds * 0.5, 30.0))
				for other: String in ["ann", "cat"]:
					phones[other].party.slip("bob")
			run(seconds)
			check(phones.ann.party.people.has("bob") and phones.cat.party.people.has("bob") and phones.ann.went.is_empty(), "nobody thinks he has gone after %d s" % seconds)
			asleep.erase("bob")
			phones.bob.party.woke(seconds)
			if not held:
				for other: String in ["ann", "cat"]:
					phones.bob.party.slip(other)
				run(8.0)
				for other: String in ["ann", "cat"]:
					meet("bob", other)
			run(8.0)
			see_each_other(["ann", "bob", "cat"])
			check(not phones.ann.party.is_away("bob") and not phones.cat.party.is_away("bob") and not phones.ann.party.is_quiet("bob"), "he is back after %d s" % seconds)
			check(phones.bob.over == "" and phones.ann.went.is_empty() and phones.cat.went.is_empty(), "and never left")
			check(has == {"ann": 0, "bob": 2, "cat": 1}, "the ginger for him came once: %s" % [has])


## Longer than anybody waits, and for the host, whose place isn't kept.
func test_away_too_long() -> void:
	var has := three_at_anns()
	phones.bob.party.go_away()
	run(1.0)
	phones.ann.party.present("bob", {"kind": "gift", "id": "ginger"})
	nap("bob", Party.AWAY + 20.0)
	run(8.0)
	check(phones.bob.over == "dropped" and has.ann + has.bob + has.cat == 3, "after five minutes he is out, and nothing is lost: %s" % [has])
	see_each_other(["ann", "cat"])
	phones.ann.party.go_away()
	run(1.0)
	nap("ann", 60.0)
	run(8.0)
	check(phones.cat.over == "dropped", "Cat doesn't wait five minutes for a home without anybody")


func test_host_naps() -> void:
	for seconds: float in [23.0, 60.0]:
		phones.clear()
		wire.clear()
		var has := three_at_anns()
		phones.bob.party.present("ann", {"kind": "gift", "id": "ginger"})
		phones.ann.party.present("cat", {"kind": "gift", "id": "ginger"})
		asleep.ann = true  # At once, so neither has been answered.
		nap("ann", seconds)
		run(8.0)
		check(has.ann + has.bob + has.cat == 3, "no ginger is lost or doubled while Ann sleeps %d s: %s" % [seconds, has])
		if seconds > 30.0:
			check(phones.bob.over == "dropped" and phones.cat.over == "dropped" and phones.ann.party.people.values().all(func(p: Dictionary) -> bool: return not p.greeted), "everybody is home, and Ann is by herself")
		else:
			see_each_other(["ann", "bob", "cat"])


## Apple says somebody left who never did, and then that they joined, or says so twice.
func test_line_blinks() -> void:
	three_at_anns()
	phones.ann.party.lost("bob")
	phones.cat.party.lost("bob")
	run(1.0)
	for i in 2:
		phones.ann.party.met("bob", "bob")
		phones.cat.party.met("bob", "bob")
	run(3.0)
	see_each_other(["ann", "bob", "cat"])
	phones.ann.party.lost("bob")  # And without ever saying that he joined again.
	run(8.0)  # Three in ten of his small words go missing, so three seconds can pass without one.
	see_each_other(["ann", "bob", "cat"])
	check(wire.size() < 40, "and they don't go on greeting each other for ever: %d on the way" % wire.size())
	phones.bob.party.leave()
	run(1.0)
	phones.ann.party.lost("bob")
	run(30.0)
	check(phones.ann.party.people.keys() == ["cat"] and phones.ann.went[-1] == ["bob", "left"], "whoever says goodbye has gone, once: %s" % [phones.ann.went])


## The last words overtake the answer to a present.
func test_goodnight_with_present() -> void:
	for giver: String in ["ann", "bob"]:
		phones.clear()
		wire.clear()
		var has := three_at_anns()
		lag = 0.5
		phones[giver].party.present("bob" if giver == "ann" else "ann", {"kind": "gift", "id": "ginger"})
		run(0.1)
		phones[giver].party.leave()
		run(3.0)
		lag = 0.12
		check(has.ann + has.bob + has.cat == 3, "no ginger is lost or doubled when %s leaves: %s" % [giver, has])


## Words that were still on their way when somebody left don't bring them back.
func test_late_words() -> void:
	three_at_anns()
	phones.ann.party.lost("bob")
	phones.ann.party.hear("bob", JSON.stringify({"k": "bye"}))
	phones.ann.party.hear("bob", JSON.stringify({"k": "here", "tile": [1, 1], "t": 0}))
	check(not phones.ann.party.people.has("bob"), "Bob said goodbye")
	phones.bob.party.lost("ann")
	check(phones.bob.over == "dropped" and phones.bob.went.size() == 2, "a guest who loses the host goes home")


# --- Somebody with a changed game ---------------------------------------------------------------------------------


func says(who: String, to: String, message: Variant) -> void:
	phones[to].party.hear(who, Hostile.Junk.text(message))


func hello(trip: int, host := false) -> Dictionary:
	return {"k": "hello", "v": Party.VERSION, "host": host, "s": trip, "me": {}}


## Three people at Ann's, and Eve, who is only a voice.
func with_eve() -> void:
	phone("ann", true)
	phone("bob")
	meet("ann", "bob")
	run(2.0)
	for id: String in phones:
		says("eve", id, hello(3))


## Every kind of message with something wrong in it, whoever it comes from.
func test_nonsense() -> void:
	var luck := RandomNumberGenerator.new()
	luck.seed = int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 21
	with_eve()
	var before: Array = phones.ann.party.home.home.items.duplicate(true)
	phones.ann.party.take = func(_who: String, _gift: Dictionary, _with: Dictionary) -> bool: return true
	var kinds := Hostile.said_by_guests() + Hostile.said_by_hosts()
	for i in 6000:
		var m := Hostile.Junk.spoil(kinds[luck.randi() % kinds.size()], luck)
		if m.get("k") is String and m.k == "gift":
			continue  # Ann would let her leave things.
		for id: String in phones:
			phones[id].party._paces.clear()
			says("eve", id, m)
		if i % 100 == 0:
			run(0.1)
	check(phones.bob.over == "" and phones.bob.party.host == "ann", "Bob is still at Ann's")
	check(phones.ann.party.home.home.items == before, "Ann's home is as it was")
	for w: Dictionary in wire:
		check(not Hostile.RUDE in w.text, "and nothing of Eve's is passed on: " + w.text.left(100))
	phones.erase("bob")
	phone("bob")
	says("ann", "bob", hello(1, true))
	says("ann", "bob", {"k": "home", "n": 0, "of": 1, "data": Party.pack(old_home())})
	for i in 4000:  # And from the host.
		phones.bob.party._paces.clear()
		var m := Hostile.Junk.spoil(kinds[luck.randi() % kinds.size()], luck)
		if m.get("k") is String and m.k not in ["hello", "full"]:
			says("ann", "bob", m)
	check(phones.bob.party.home.home.items.size() > 0, "Bob has the home he was given")


## Nobody can keep a phone busy, or fill it up.
func test_floods() -> void:
	with_eve()
	var ann: Party = phones.ann.party
	var taken := [0]
	var moved := [0]
	var homes := [0]
	ann.take = func(_who: String, _gift: Dictionary, _with: Dictionary) -> bool:
		taken[0] += 1
		return true
	ann.person_moved.connect(func(_id: String, _t: Vector2i, _j: bool) -> void: moved[0] += 1)
	ann.person_came.connect(func(_id: String) -> void: homes[0] += 1)
	for second in 30:
		for i in 300:
			says("eve", "ann", {"k": "walk", "tile": [i % 6, 1]})
			says("eve", "ann", {"k": "present", "n": second * 1000 + i, "gift": {"kind": "gift", "id": "ginger"}})
		for i in 100:
			says("eve", "ann", hello(second * 100 + i))
		run(1.0)
	check(moved[0] <= 30 + 30 * 7, "%d steps in half a minute" % moved[0])
	check(taken[0] <= 12 + 16 and ann._answers.size() <= taken[0], "%d presents in half a minute" % taken[0])
	check(homes[0] <= 8 + 7, "the home is sent %d times" % homes[0])
	check(not ann.is_quiet("bob") and phones.bob.over == "", "Bob notices nothing")
	for i in 5000:
		ann._paces.clear()
		says("eve", "ann", {"k": "present", "n": 100000 + i, "gift": {"kind": "gift", "id": "ginger"}})
	check(ann._answers.size() <= Party.MOST_PRESENTS, "nor will a whole evening of it: %d" % ann._answers.size())
	for i in 100:
		ann.hear("nobody%d" % i, JSON.stringify(hello(1)))
	check(ann.people.size() <= Party.MOST * 2, "strangers are not remembered")
	# A present on an honest slow line comes in late, but once.
	var bobs := {}
	phones.bob.party.present_answered.connect(func(n: int, ok: bool) -> void: bobs[n] = ok)
	for i in 20:
		phones.bob.party.present("ann", {"kind": "gift", "id": "ginger"})
	taken[0] = 0
	run(30.0)
	check(bobs.size() == 20 and not false in bobs.values() and taken[0] == 20, "twenty of Bob's at once all arrive: %d" % taken[0])


## The first to open their home is the host, whatever anybody says later.
func test_one_host() -> void:
	with_eve()
	var bob: Party = phones.bob.party
	for m: Dictionary in [hello(3, true), hello(4, true), {"k": "hello", "v": 99, "host": true, "s": 5}, {"k": "full"}, {"k": "home", "n": 0, "of": 1, "data": "9:RUDE"},
			{"k": "thing", "thing": {"id": "pot", "uid": 900, "tile": [1, 1]}, "from": "ann", "n": 1}]:
		says("eve", "bob", m)
		says("eve", "ann", m)
	check(bob.host == "ann" and phones.bob.over == "" and phones.ann.over == "", "Eve takes nobody's visit over")
	check(things("bob") == things("ann"), "and puts nothing in what Bob sees")
	for i in 3:  # The host can't send home after home, either.
		says("ann", "bob", {"k": "home", "n": 0, "of": 1, "data": "9:RUDE"})
	check(phones.bob.over == "", "one home is enough")


func test_a_fifth() -> void:
	phone("ann", true)
	for id: String in ["bob", "cat", "dan"]:
		phone(id)
	for pair: Array in [["ann", "bob"], ["ann", "cat"], ["bob", "cat"], ["ann", "dan"], ["bob", "dan"], ["cat", "dan"]]:
		meet(pair[0], pair[1])
	run(2.0)
	for id: String in phones:
		says("eve", id, hello(3))
		says("eve", id, {"k": "gift", "id": "pot", "tile": [1, 1], "n": 1})
		says("eve", id, {"k": "say", "line": 3})
		check(phones[id].came.size() == 3 and phones[id].said.is_empty(), "%s neither sees nor hears a fifth" % id)
	check(phones.ann.things.is_empty(), "who can leave nothing")
	says("dan", "bob", {"k": "bye"})
	check("eve" in phones.bob.came, "until somebody has gone")


## Homes with things missing, turned round or made up can still be stood in, or are turned down.
func test_strange_homes() -> void:
	var luck := RandomNumberGenerator.new()
	luck.seed = int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 21
	var content := Content.new()
	var whole := Friends.tidy_visit(Party.unpack(Party.pack(Friends.for_friends(old_home()))), content)
	check(whole.home.items.size() == old_home().home.items.size() and whole.home.plants.size() == old_home().home.plants.size(), "an honest home arrives whole")
	var opened := 0
	var base: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/home_20261222.json"))
	var news: Dictionary = Hostile.said_by_hosts()[2].w
	base.home.items.append_array(news.put)
	base.creatures = news.parts.creatures
	base.wardrobe = {"items": news.parts.clothes}
	for i in 500:
		var bad := base
		for j in 2:
			bad = Hostile.Junk.spoil(bad, luck)
			for part: String in ["home", "crab"]:
				if bad.get(part) is Dictionary and luck.randi() % 2:
					bad[part] = Hostile.Junk.spoil(bad[part], luck)
		var state := Party.unpack(Party.pack({"save_version": 1, "home": {}, "crab": {}}) if i == 0 else _pack_text(Hostile.Junk.text(bad)))
		if state.is_empty():
			continue
		state = Friends.tidy_visit(state, content)
		if state.is_empty():
			continue
		opened += 1
		_stand_in(state, content)
	check(opened > 100, "most can be opened: %d" % opened)
	var crowd := base.duplicate(true)
	for i in 5000:
		crowd.home.items.append({"id": "lantern", "uid": i + 100, "tile": [i % 6, 2], "turn": i})
	check(Friends.tidy_visit(crowd, content).home.items.size() <= Friends.MOST_THINGS, "a garden holds only so much")
	says_home("ann", _pack_text("{\"save_version\":1,\"home\":{\"items\":[%s1],\"plants\":[]},\"crab\":{}}" % "0,".repeat(1500000)))
	for deep in [20, 400, 5000]:
		check(Party.unpack(_pack_text("{\"save_version\":1,\"home\":{},\"crab\":" + "[".repeat(deep) + "]".repeat(deep) + "}")).is_empty(), "nor is it ever %d deep" % deep)


## A small message that unpacks to something huge would stop a phone for seconds.
func says_home(host: String, data: String) -> void:
	phone("bob")
	says(host, "bob", hello(1, true))
	says(host, "bob", {"k": "home", "n": 0, "of": 1, "data": data})
	check(data.length() < 12000 and phones.bob.over == "unreadable", "a home of three million letters is turned down")


func _pack_text(text: String) -> String:
	var bytes := text.to_utf8_buffer()
	return "%d:%s" % [bytes.size(), Marshalls.raw_to_base64(bytes.compress(FileAccess.COMPRESSION_GZIP))]


## Everything a visitor's phone asks of a home.
func _stand_in(state: Dictionary, content: Content) -> void:
	var sim := Sim.new(content)
	sim.state = state
	check(not Hostile.RUDE in JSON.stringify(state), "no words of theirs are in it")
	SaveFile.encode(state)
	var seen := {}
	for thing: Dictionary in state.home.items + state.home.plants:
		check(not seen.has(thing.uid) and thing.uid > 0 and Friends._in_garden(Sim.tile_of(thing)), "each is one thing, in the garden")
		seen[thing.uid] = true
		sim.is_on(thing)
		sim.can_care(thing)
		sim.item_at(Sim.tile_of(thing))
		sim.plant_at(Sim.tile_of(thing))
		Wardrobe.on_line(sim, thing.uid)
		for id: String in Shelf.shows(thing):
			check(id.begins_with("k_") or id.begins_with("s_"), "a keepsake is one we know: " + id)
	for id: String in content.creatures:
		sim.creature_step(id)
	var pose := Island.crab_pose(state.crab.place, state.crab.next_place if sim.is_walking() else "", sim.walk_progress(1766400000.0))
	check((pose[0] as Vector3).is_finite() and is_finite(pose[1]), "the giant crab is somewhere")


func test_strange_news() -> void:
	var luck := RandomNumberGenerator.new()
	luck.seed = int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 21
	var content := Content.new()
	var state := Friends.tidy_visit(Party.unpack(Party.pack(old_home())), content)
	var news: Dictionary = Hostile.said_by_hosts()[2].w
	for i in 1500:
		Mirror.apply(state, Friends.tidy_news(JSON.parse_string(JSON.stringify(Hostile.Junk.spoil(news, luck)).replace("\"@inf\"", "1e999")), content))
	_stand_in(state, content)
	for i in 1000:
		Mirror.apply(state, Friends.tidy_news({"put": [{"id": "pot", "uid": 1000 + i, "tile": [1, 1], "turn": 0}]}, content))
	check(state.home.items.size() + state.home.plants.size() <= Friends.MOST_THINGS, "nor can it be filled up bit by bit")


## What comes with a present can't spoil a save.
func test_strange_gifts() -> void:
	var sim := a_sim()
	for when: Variant in [1e18, -1e300, INF, NAN, "yesterday", [], null, {}]:
		Friends.receive(sim, {"kind": "stored", "id": "small_sandcastle", "by": ["n_fern", Hostile.RUDE, []], "built_utc": when})
		check(float(sim.state.bag.stored_items[-1].built_utc) <= Friends.LATEST and sim.stored_count("small_sandcastle") > 0, "%s is no day" % [when])
	Friends.leave_parcel(sim, {"kind": "gift", "id": "ginger"}, Vector2i(3, 3), Hostile.RUDE, 1766400000.0)
	check(not Hostile.RUDE in SaveFile.encode(sim.state), "nobody's own words are saved")


# --- Bad lines ----------------------------------------------------------------------------------------------------


func everybody(guests: Array) -> void:
	phone("ann", true)
	for id: String in guests:
		phone(id)
	for a: String in phones:
		for b: String in phones:
			if a < b:
				meet(a, b)
	run(3.0)


## Whether a guest's copy holds the same things as the home.
func same_things(id: String) -> bool:
	var uids := func(who: String) -> Array:
		var out: Array = phones[who].party.home.home.items.map(func(i: Dictionary) -> int: return int(i.uid))
		out.sort()
		return out
	return uids.call(id) == uids.call("ann")


## Words that fell out of the middle are noticed as soon as the next ones come.
func test_missed() -> void:
	everybody(["bob", "cat"])
	deaf["ann>bob"] = true
	phones.ann.party.give("pot", Vector2i(3, 1))
	phones.ann.party.walk(Vector2i(4, 4))
	phones.ann.party.change_me({"name": "n_wren"})
	run(5.0)
	check(not same_things("bob"), "Bob misses it")
	deaf.clear()
	phones.ann.party.say(1)
	run(3.0)
	check(same_things("bob") and same_things("cat"), "and then has it all the same")
	check(phones.bob.party.people.ann.me.get("name") == "n_wren" and phones.bob.party.people.ann.tile == Vector2i(4, 4), "and knows who Ann is, and where")
	check(phones.bob.came.size() == 2 and phones.bob.went.is_empty() and phones.ann.went.is_empty(), "nobody seems to have gone")


## The last thing said has nothing after it to show that it is missing.
func test_missed_last() -> void:
	everybody(["bob"])
	deaf["ann>bob"] = true
	phones.ann.party.give("pot", Vector2i(3, 1))
	run(1.0)
	deaf.clear()
	run(Party.LATE + 5.0)
	check(same_things("bob"), "Bob finds out")
	var before: int = phones.ann.party._homes
	run(60.0)
	check(phones.ann.party._homes == before, "and is content after that")


## Where somebody was a moment ago can arrive after where they are.
func test_out_of_order() -> void:
	everybody(["bob"])
	phones.bob.party.walk(Vector2i(2, 2))
	run(1.0)
	var c: int = phones.ann.party.people.bob.sure
	says("bob", "ann", {"k": "walk", "tile": [5, 5], "c": c + 1})
	says("bob", "ann", {"k": "here", "tile": [2, 2], "c": c})
	check(phones.ann.moves.bob == Vector2i(5, 5), "what is old changes nothing")
	says("bob", "ann", {"k": "here", "tile": [6, 6], "c": c + 2})
	check(phones.ann.moves.bob == Vector2i(5, 5), "and the walk itself is waited for")


## Bob hears everybody but is not heard, until Ann thinks he has gone. He never noticed.
func test_not_really_gone() -> void:
	everybody(["bob", "cat"])
	deaf["bob>ann"] = true
	run(Party.GONE + 3.0)
	check(phones.ann.went == [["bob", "dropped"]], "Ann thinks he has gone")
	phones.ann.party.give("pot", Vector2i(3, 1))
	run(2.0)
	deaf.clear()
	run(5.0)
	check(phones.ann.party.people.get("bob", {}).get("greeted", false), "and then finds him there")
	check(phones.bob.over == "" and same_things("bob"), "in the same home, with all that is new")
	check(phones.ann.came.count("bob") == 2 and phones.cat.came.count("bob") == 1, "Cat never missed him")


## Words still on their way from somebody who has gone don't bring them back, nor do answers sent after them do harm.
func test_gone_for_good() -> void:
	everybody(["bob", "cat"])
	lag = 3.0
	for i in 5:
		phones.bob.party.walk(Vector2i(i, 1))
	phones.ann.party.lost("bob")  # Apple says so at once.
	phones.erase("bob")
	run(20.0)
	check(not phones.ann.party.people.get("bob", {}).get("greeted", false) and phones.ann.came.count("bob") == 1, "Bob stays gone")
	check(same_things("cat") and phones.cat.over == "", "Cat stays")


func test_comes_and_goes() -> void:
	everybody(["bob", "cat"])
	for i in 12:
		lag = [0.05, 1.5, 4.0][i % 3]
		phones.ann.party.lost("bob")
		phones.cat.party.lost("bob")
		phone("bob")
		meet("ann", "bob")
		meet("bob", "cat")
		phones.ann.party.give("pot", Vector2i(i % 6, 1))
		run(rng.randf_range(0.5, 5.0))
	lag = 0.12
	run(Party.GONE)
	check(same_things("bob") and same_things("cat"), "after coming back twelve times Bob sees what Ann has")
	check(phones.ann.party.people.size() == 2 and phones.cat.party.people.size() == 2 and phones.bob.party.people.size() == 2, "and three are there")
	check(phones.ann.came.count("bob") - phones.ann.went.size() == 1, "each coming but the last has its going")


## A home that is sent again while the first is still coming is never put together from halves of both.
func test_pieces_mixed() -> void:
	phone("bob")
	var bob: Party = phones.bob.party
	says("ann", "bob", hello(1, true))
	var homes := []
	for name: String in ["lantern", "pot", "bench"]:
		var home := old_home()
		home.home.items.clear()
		for i in 900:
			home.home.items.append({"id": name, "uid": 1000 + i, "tile": [rng.randi() % 50, rng.randi() % 50], "turn": 0, "placed_utc": 1766400000.0 + rng.randi() % 90000})
		homes.append(Party.pack(home))
	var piece := func(which: int, n: int) -> void:
		says("ann", "bob", {"k": "home", "n": n, "of": ceili(homes[which].length() / float(Party.PIECE)), "id": which + 1, "data": homes[which].substr(n * Party.PIECE, Party.PIECE)})
	check(homes[0].length() > Party.PIECE, "the home comes in pieces")
	piece.call(0, 0)
	for n in 9:
		piece.call(1, n)
	check(bob.home.home.items.all(func(i: Dictionary) -> bool: return i.id == "pot") and phones.bob.over == "", "the later home, whole")
	for n in 9:
		piece.call(0, n)
	check(bob.home.home.items[0].id == "pot", "an older one changes nothing")
	for n in range(8, -1, -1):
		piece.call(2, n)
	check(bob.home.home.items[0].id == "bench", "a newer one does, in whatever order")
	says("ann", "bob", {"k": "home", "n": 0, "of": 1, "id": 9, "data": "9:RUDE"})
	check(bob.home.home.items[0].id == "bench" and phones.bob.over == "", "one that can't be read is left alone")


## Asking for everything over and over doesn't keep a phone sending its home.
func test_asked_again() -> void:
	with_eve()
	var before: int = phones.ann.party._homes
	for i in 30:
		for j in 20:
			says("eve", "ann", {"k": "again"})
			says("eve", "ann", hello(3).merged({"new": true}))
		run(1.0)
	check(phones.ann.party._homes - before <= 7, "the home is sent %d times in half a minute" % (phones.ann.party._homes - before))


## Four on a line of six seconds, who all set out at once while Ann puts things down.
func test_all_at_once() -> void:
	phone("ann", true)
	for id: String in ["bob", "cat", "dan"]:
		phone(id)
	lag = 6.0
	for a: String in phones:
		for b: String in phones:
			if a < b:
				meet(a, b)
	for i in 10:
		phones.ann.party.give("pot", Vector2i(i % 6, 1))
		run(2.0)
	run(20.0)
	for id: String in phones:
		check(same_things(id) and phones[id].came.size() == 3 and phones[id].went.is_empty() and phones[id].over == "", id + " has everything and everybody")
	check(phones.ann.party._homes == 3, "and the home was sent once to each: %d" % phones.ann.party._homes)


## A present on its way is out of the satchel, is saved, and comes back just as it was if nobody has it.
func test_on_its_way() -> void:
	var sim := a_sim()
	sim.state.bag.gifts["ginger"] = 1
	sim.state.bag.seeds["pigface"] = 1
	sim.state.bag.stored_items.append({"id": "small_sandcastle", "from_place": "long_sand", "skin": null, "by": ["n_fern", "n_wren"], "built_utc": 1766400000.0})
	Kitchen.give_bowl(sim, "pot_luck")
	for gift: Dictionary in [{"kind": "gift", "id": "ginger"}, {"kind": "seed", "id": "pigface"}, {"kind": "stored", "id": "small_sandcastle"}, {"kind": "dish", "id": "pot_luck"}]:
		var had := Friends.held(sim, gift)
		var sent := Friends.send_off(sim, gift)
		check(not sent.is_empty() and Friends.held(sim, gift) == had - 1, gift.id + " can't be used twice")
		Friends.settle(sim, sent, false)
		check(Friends.held(sim, gift) == had and not sim.state.friends.has("on_way"), gift.id + " comes back once")
		while Friends.held(sim, gift) > 0:
			Friends.settle(sim, Friends.send_off(sim, gift), true)
		check(Friends.send_off(sim, gift).is_empty() and not sim.state.friends.has("on_way"), "there is no more of " + gift.id)
	sim.state.bag.stored_items.append({"id": "small_sandcastle", "from_place": "long_sand", "skin": null, "by": ["n_fern", "n_wren"], "built_utc": 1766400000.0})
	Friends.send_off(sim, {"kind": "stored", "id": "small_sandcastle"})
	check(not Party.pack(sim.state).is_empty() and not Friends.for_friends(sim.state).has("friends"), "friends aren't told of it")
	var again := Sim.new(sim.content)
	again.resume(SaveFile.decode(SaveFile.encode(sim.state)), 1766400000.0)
	Friends.bring_all_back(again)
	Friends.bring_all_back(again)
	check(again.stored_count("small_sandcastle") == 1 and again.state.bag.stored_items[-1].by == ["n_fern", "n_wren"], "it is there after the game was closed, with the names of its builders")


## No honest home is too much for a friend's phone, also not after another terrace has been added to the game.
func test_fullest_home() -> void:
	var tiles := 0
	var state := old_home()
	state.home.merge({"terraces": Shell.FIRST.keys(), "items": [], "plants": []}, true)
	for r: Rect2i in Shell.FIRST.keys().map(func(id: String) -> Rect2i: return Content.TERRACE_RECTS[id]):
		for i in r.get_area():
			var tile := [r.position.x + i % r.size.x, r.position.y + i / r.size.x]
			tiles += 1
			for id: String in ["path", "keepsake_shelf"]:
				state.home.items.append({"id": id, "uid": state.home.items.size() + 1, "tile": tile, "turn": 0, "from_place": "sounding_caves", "skin": null, "placed_utc": 1766400000.123,
					"placed_at": "sounding_caves", "memory": "s_teapot", "by": ["n_fern", "n_wren", "n_fern", "n_wren"], "built_utc": 1766400000.123, "shows": ["s_teapot", "s_teapot"]})
			state.home.plants.append({"id": "ginger", "uid": 1000 + tiles, "tile": tile, "stage": 1, "cared_this_stage": false, "stage_ready_utc": null, "gift_ready_utc": 1766400000.123})
	for i in 5000:
		state.events.append({"t": 1766400000.0 + i, "type": "place", "id": "sounding_caves"})
	check(tiles * 3 < Friends.MOST_THINGS * 0.9, "%d things fit in a garden, which leaves room under the limit" % [tiles * 3])
	var text := Party.pack(Friends.for_friends(state))
	check(text.get_slice(":", 0).to_int() < Party.MOST_UNPACKED / 2 and text.length() < Party.PIECE * Party.MOST_PIECES / 2, "it is far from too long to send")
	var there := Friends.tidy_visit(Party.unpack(text, Party.MOST_UNPACKED), Content.new())
	check(there.home.items.size() == tiles * 2 and there.home.plants.size() == tiles, "all of it is there")


## A home from a game with more in it than this one.
func test_newer_home() -> void:
	var content := Content.new()
	var state := old_home()
	state.save_version = 99
	state.crab.merge({"place": "new_place", "next_place": "new_place"}, true)
	state.home.terraces.append("terrace_9")
	var known: int = state.home.items.size()
	state.home.items.append_array([{"id": "new_chair", "uid": 901, "tile": [4, 4], "turn": 0, "new_part": {"a": 1}}, {"id": "lantern", "uid": 902, "tile": [40, 40], "turn": 0}])
	state.home.plants.append({"id": "new_flower", "uid": 903, "tile": [5, 5], "stage": 9})
	state.creatures["new_bird"] = {"step": "settled", "since_utc": 0.0, "home_uid": null}
	var there := Friends.tidy_visit(Party.unpack(Party.pack(Friends.for_friends(state))), content)
	check(not there.is_empty() and there.crab.place in Island.ORDER, "it can be visited, and the crab is somewhere known")
	check(there.home.items.size() == known + 1 and content.name_of(there.home.items[-1].id) == "Covered crate", "the new chair is a covered crate, and what is on a new terrace isn't shown")
	check("new_" not in SaveFile.encode(there), "nothing new is left in it")
	for gift: Variant in [{"kind": "gift", "id": "new_fruit"}, {"kind": "new_kind", "id": "x"}, {"kind": "stored", "id": "new_chair"}]:
		check(Friends.is_too_new(content, gift), "%s is too new" % [gift])
	for gift: Variant in [null, 5, {}, {"kind": 5, "id": "x"}, {"kind": "gift", "id": ""}, {"kind": "gift", "id": 7}, {"kind": "gift", "id": "ginger"}, {"kind": "stored", "id": Friends.PARCEL}]:
		check(not Friends.is_too_new(content, gift), "%s isn't new, it is known or makes no sense" % [gift])
