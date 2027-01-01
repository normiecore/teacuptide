extends "res://tests/faults.gd"
## Every sentence the game can say, built by the game itself from the words and the content as they are today, and read.

const Sentences := preload("res://tests/sentences.gd")

var _read := {}


## Reads one sentence, once.
func read(text: String, where: String, whole := true) -> void:
	if _read.has(text):
		return
	_read[text] = true
	var flaw := Sentences.flaw(text, sim.state.crab.name, whole)
	check(flaw == "", "%s in \"%s\" (%s)" % [flaw, text, where])


## Everything Nipper can say about the home as it stands: each idea, and what he mentions when it is quiet.
func read_nipper(where: String) -> void:
	var now: float = main.clock.now()
	for idea: Dictionary in Guide.ideas(sim, now):
		var lines: Dictionary = main.words.guide[idea.id]
		read(main.nipper._fill(lines.goal, idea) if lines.goal != "" else "Nothing", where, false)
		for how: String in ["say", "stuck"]:
			if lines.get(how, "") != "":
				read(main.nipper._fill(lines[how], idea), where)
	for c: Dictionary in Guide.chat(sim, now):
		read(main.nipper._fill(main.words.nipper.chat[c.id], c), where)


## A thing as it is saved in the satchel, and out in the garden since yesterday.
func stored(id: String) -> Dictionary:
	return {"id": id, "from_place": "green_pool", "skin": null, "memory": null}


func out(id: String) -> Dictionary:
	return stored(id).merged({"uid": 1, "tile": [0, 0], "turn": 0, "placed_utc": main.clock.now() - 90000.0, "placed_at": "sounding_caves"})


## Nipper offered "a arbour" and "a stone steps", and remembered "some lilly pilly tree". Every thing there is to make, as
## the one thing not made yet and then as what was made last, and every plant.
func case_everything_to_make_and_plant_has_the_right_little_word() -> void:
	await open_home(Homes.full(sim.content))
	var real: Dictionary = sim.state
	for id: String in sim.content.objects.keys() + sim.content.plants.keys():
		sim.state = real.duplicate(true)
		sim.state.bag.stored_items = sim.content.objects.keys().filter(func(o: String) -> bool: return o != id).map(stored)
		sim.state.home.items = []
		sim.state.home.plants = []
		read_nipper("%s not made yet" % id)
		if sim.content.objects.has(id):
			sim.state.home.items = [out(id)]
		else:
			sim._add_plant(id, Vector2i(0, 0), "green_pool", main.clock.now() - 90000.0)
		read_nipper("%s made last" % id)
		main.nipper._visit = 0
		sim.state.visit = {"started_utc": main.clock.now(), "number": 81, "creature_stepped": true}
		main.nipper._queue.clear()
		main.nipper._greet()
		for line: String in main.nipper._queue:
			read(main.nipper._fill(line, {}), "%s made last" % id)
		main.nipper._queue.clear()
	sim.state = real


## A crab nook is given and a big shell is picked up, but Nipper said "Last time you made a crab nook" to whoever had put
## one of them out.
func case_nobody_is_told_they_made_what_they_found() -> void:
	await open_home(Homes.full(sim.content))
	for id: String in sim.content.objects:
		if sim.content.objects[id].get("found", false):
			sim.state.home.items = [out(id)]
			sim.state.home.plants = []
			sim.state.visit.started_utc = main.clock.now()
			check(Guide.last_time(sim).made == "", "nobody made the %s" % id)
	await open_home()


## Somebody who left before the crab had a name, and gave it one on coming back the next day, was then greeted with
## "There you are! the giant crab and I have been keeping an eye on things."
func case_a_crab_named_late_is_greeted_by_its_name() -> void:
	var s := Homes.new_home(sim.content)
	s.steps_seen = ["water", "nipper", "turned", "sky", "dressed"]
	s.last_seen_utc -= 20.0 * 3600.0
	s.created_utc = s.last_seen_utc
	s.visit.started_utc = s.last_seen_utc
	s.home.plants[0].planted_utc = s.last_seen_utc
	await open_home(s)
	await until(func() -> bool: return button("You choose") != null, "Nipper asks for a name")
	press("You choose")
	await until(func() -> bool: return main.hud.toast_text().begins_with("There you are"), "he says hello", 30.0)
	read(main.hud.toast_text(), "after the naming")
	check(sim.state.crab.name in main.hud.toast_text(), "and calls it %s: %s" % [sim.state.crab.name, main.hud.toast_text()])


## With all the suggested names given out, "You choose" on the next small crab was a dead button and an error.
func case_a_small_crab_can_be_named_when_every_suggestion_is_taken() -> void:
	await open_home(Homes.full(sim.content))
	var names: Array = sim.crabs.more_names + sim.crabs.called.values().reduce(func(a: Array, b: Array) -> Array: return a + b, [])
	while sim.crabs.data.mine.size() <= names.size():
		sim.crabs.data.mine.append(sim.crabs.data.mine[0].duplicate(true).merged({"uid": 5000 + sim.crabs.data.mine.size(), "out": false}, true))
	for i in names.size():
		sim.crabs.data.mine[i].name = names[i]
	var last: Dictionary = sim.crabs.data.mine[names.size()]
	main.crabs.open_book("mine")
	main.crabs.book.show_crab(int(last.uid))
	await wait(0.4)
	press("Change its name")
	await wait(0.4)
	press("You choose")
	await wait(0.4)
	check(last.name != "", "it has a name")
	main.crabs.close_book()


## The words on whichever page or sheet is open. Only those that end with a stop are taken for sentences.
func read_page(from: Node, where: String) -> void:
	for l: Label in from.find_children("*", "Label", true, false):
		if l.text != "" and not l.is_queued_for_deletion():
			read(l.text.replace("\n", " "), where, false)


## A crab that had chosen a shell was said to "move in in about 8 hours".
func case_the_book_of_small_crabs_reads_well() -> void:
	await open_home(Homes.full(sim.content))
	main.crabs.open_book("mine")
	var book: CrabBook = main.crabs.book
	var crabs: Crabs = sim.crabs
	var met: Dictionary = crabs.data.book.duplicate(true)
	var places: Array = sim.content.places.keys() + ["iceberg", "friend"]
	for i in crabs.kinds.size():
		var id: String = crabs.kinds.keys()[i]
		read(book.hint(crabs.kinds[id]), id)
		var one: Dictionary = {"kind": id, "met_at": places[i % places.size()], "name": ["", "Toast"][i % 2], "age": "little", "shared": 9, "for_uid": 90}
		crabs.data.mine[0].merge(one.merged({"ready_utc": main.clock.now() + 3600.0 * [0.2, 1.0, 7.9, 24.0][i % 4]}), true)
		crabs.data.book[id].met_at = one.met_at
		book.show_kind(id)
		read_page(book, id)
		book.show_crab(int(crabs.data.mine[0].uid))
		read_page(book, id)
	crabs.data.mine[0].for_uid = -1
	crabs.data.book = met
	main.crabs.close_book()


## What the game has just said, if anything, and whatever is on an open sheet.
func read_screen(where: String) -> void:
	if main.hud.toast_text() != "":
		read(main.hud.toast_text(), where)
		main.hud.hush()
	if main.hud._sheet:
		read_page(main.hud._sheet, where)
		main.hud.close()


## A plant from the pool was "from The Green Pool". Every thing and plant is touched until it has said all it knows, and
## everything there is to give is given.
func case_every_thing_touched_and_given_reads_well() -> void:
	await open_home(Homes.full(sim.content))
	var doors: Array = sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id in ["hut", "cottage"])  # Last, because they lead out of the garden.
	for thing: Dictionary in sim.state.home.items.filter(func(i: Dictionary) -> bool: return i not in doors) + sim.state.home.plants + doors:
		thing.from_place = "green_pool"
		for i in 4:
			main._touch_thing(thing)
			read_screen("a touch on the %s" % thing.id)
	for id: String in Kitchen.dishes():
		main.tides._tell({"id": "crate", "first": true, "dish": id})
		read_screen("a crate of %s" % id)
	for i in 3:
		for id: String in sim.content.plants:
			sim.state.bag.gifts[id] = 1
			main.give(id)
			read_screen("giving %s" % id)
		for id: String in Kitchen.dishes():
			sim.state.kitchen.dishes[id] = 1
			main.give_dish(id)
			read_screen("giving %s" % id)
	await open_home()


## With one small crab, out in the garden, its page began "1 of up to six are out in the garden. The rest are in the nook".
func case_the_crabs_at_home_are_counted_truly() -> void:
	await open_home(Homes.full(sim.content))
	var all: Array = sim.crabs.data.mine
	main.crabs.open_book("mine")
	for many: int in [1, 2, 7]:
		for out_there: int in range(mini(many, 6) + 1):
			sim.crabs.data.mine = all.slice(0, many)
			for i in many:
				all[i].out = i < out_there
			main.crabs.book.show_mine()
			await process_frame
			read_page(main.crabs.book, "%d crabs, %d of them out" % [many, out_there])
			var says_nook: bool = main.crabs.book.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return "in the nook" in l.text)
			check(says_nook == (out_there < many), "%d crabs, %d of them out: somebody is in the nook, or not" % [many, out_there])
	main.crabs.close_book()
	await open_home()


## "Toast, a Ember crab", and "looks at the pink flowers, looks at you, and eats it". A small crab of every kind is petted
## and given something from every plant.
func case_what_is_said_of_a_small_crab_reads_well() -> void:
	await open_home(Homes.full(sim.content))
	await until(func() -> bool: return not main.crabs.at_home.pals.is_empty(), "the small crabs are out")
	var p: SmallCrabs.Pal = main.crabs.at_home.pals[0]
	var kind: String = p.c.kind
	for id: String in sim.crabs.kinds:
		for name: String in ["", "Toast"]:
			p.c.merge({"kind": id, "name": name}, true)
			main.crabs._greeted.clear()
			main.crabs.pet(p)
			read_screen("petting a %s" % id)
	p.c.kind = kind
	for id: String in sim.content.plants:
		for i in 6:
			sim.state.bag.gifts[id] = 1
			check(main.crabs.feed(main.crabs.at_home, p, id), "it takes %s" % id)  # Not by touch: in a full home another may sit in front of it.
			read_screen("feeding it %s" % id)
	await open_home()


## What makes more room, at every step of it and without a name for the giant crab: "0 of 0" and holes in the words are
## looked for on the way.
func case_what_more_room_takes_is_told_truly() -> void:
	Story.switch(false)  # With it more room comes with the story.
	await open_home(Homes.full(sim.content))
	var real: Dictionary = sim.state
	for open_now: int in [1, 2, 3, 4]:
		sim.state = real.duplicate(true)
		sim.state.home.terraces = Shell.FIRST.keys().slice(0, open_now)
		sim.state.ledge = Ledge.fresh(0)
		sim.state.crab.name = ""
		var beaches := 0
		for place: String in ["long_sand", "river_mouth", "grass_shoulder", "sounding_caves", "washing_cove"]:
			beaches += 1
			if beaches >= open_now:
				sim.state.places.erase(place)
		read_nipper("%d terraces, no name" % open_now)
		var said := {}
		for about: Dictionary in Guide.ideas(sim, main.clock.now()) + Guide.chat(sim, main.clock.now()):
			if about.id in ["terrace", "more_shell", "shell_walk"]:
				said[main.nipper._fill(main.words.nipper.chat[about.id] if not about.has("at") else main.words.guide[about.id].say, about)] = true
		check(said.size() == 2, "%d terraces: he can say it both ways: %s" % [open_now, said.keys()])
		for text: String in said:
			check(" 0 " not in text and not text.contains("{"), "it takes beaches, and says so: \"%s\"" % text)
	sim.state = real


## "This is your home as it was 23 November." An older copy may be of today, or of any day before it.
func case_an_older_home_says_when_it_was_played() -> void:
	await open_home(Homes.new_home(sim.content))
	var was: String = main.keeper._older
	main.save_file.went = SaveFile.Went.BACK
	for days: int in [0, 1, 4, 30]:
		var then: float = main.clock.now() - days * 86400.0 - SaveFile.OLD - 60.0
		main.keeper.opened({"last_seen_utc": then, "visit": {"started_utc": then}})
		read(main.keeper._older, "a home from %d days ago" % days)
	main.keeper._older = was
	main.save_file.went = SaveFile.Went.WELL


## Names anybody might type, and some only a tester would. Only "{have}" and its like are taken for a gap. Each has to come out as it went in, wherever it is said.
func case_any_name_at_all_is_said_as_it_was_typed() -> void:
	await open_home(Homes.full(sim.content))
	var nook: SmallCrabs.Pal = main.crabs.at_home.pals[0]
	for name: String in [" x ", "%", "100%", "%s", "%d", "{name}", "{crab}", "[b]x[/b]", "A&B", "\"Bo\"", "O'Neill", "a\nb", "🦀🦀", "سلطعون", "螃蟹", "Satchel", "Wwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwww"]:
		var shown := name.left(1).to_upper() + name.substr(1)
		sim.state.crab.name = name
		nook.c.name = name
		for id: String in main.words.guide:
			for how: String in ["goal", "say", "stuck"]:
				var text: String = main.words.guide[id].get(how, "")
				if "{crab}" not in text:
					continue
				main.nipper.say(main.nipper._fill(text, {"words": {"thing": "taro", "gift": "lime", "place": "Long Sand", "animals": "an animal", "when": "tomorrow", "moved": "an animal has", "who": "A gull", "wants": "a perch", "drop": "drops by", "where": "at the back"}, "have": 1, "need": 2}))
				var said: String = main.hud.toast_text()
				check((name in said or shown in said) and (name.contains("{") or not said.contains("{")), "\"%s\" is said in guide.%s.%s: \"%s\"" % [name, id, how, said])
		sim.state.bag.gifts["taro"] = 1
		main.give("taro")
		check(shown in main.hud.toast_text(), "\"%s\" is thanked for: \"%s\"" % [name, main.hud.toast_text()])
		main.crabs._greeted.clear()
		main.crabs.pet(nook)
		check(name in main.hud.toast_text() or shown in main.hud.toast_text(), "\"%s\" is petted: \"%s\"" % [name, main.hud.toast_text()])
		main.hud.close()  # What it says up close stays until it is read.
		for line: String in main.postcards._filled(["Meet {name}", "{name} says hello"], {"name": name}) + main.postcards._filled(["{crab} is waiting for me"], {"crab": name}):
			check(name in line or shown in line, "\"%s\" is on a postcard: \"%s\"" % [name, line])
	await open_home()


## "Lives around Long Sand or Washing Cove or the Green Pool", and "That needs limes and coconut and ginger" on a dish of three.
func case_three_of_anything_are_listed_with_a_comma() -> void:
	await open_home(Homes.full(sim.content))
	main.crabs.open_book("mine")
	var said := {}
	for id: String in sim.crabs.kinds:
		said[main.crabs.book.hint(sim.crabs.kinds[id])] = " or "
	main.crabs.close_book()
	sim.state.bag.gifts = {}
	for id: String in Kitchen.dishes():
		sim.state.kitchen.recipes_utc = {id: 1.0}
		for thing: Dictionary in main.cooking._recipes():
			said["That needs %s." % thing.short] = " and "
	check(said.size() > 50, "there is much to read: %d" % said.size())
	for text: String in said:
		for sentence: String in text.split(". "):  # Two short lists may stand side by side.
			check(sentence.count(said[text]) < 2, "a list of three in \"%s\"" % text)
		read(text, "lists")
	await open_home()


## "We've 3 of the 3 things they come for", he said while the flowers were still growing.
func case_nipper_does_not_count_what_is_all_there() -> void:
	await open_home(Homes.full(sim.content))
	var real: Dictionary = sim.state
	for id: String in sim.content.creatures:
		sim.state = real.duplicate(true)
		sim.state.creatures = {}
		sim.state.home.items = []
		sim.state.home.plants = []
		var planted := 0
		for want: Dictionary in sim.content.creatures[id].needs:
			for i in int(want.count):
				for thing: String in sim.content.plants.keys() + sim.content.objects.keys():
					if thing == want.get("plant", "") or want.get("tag", "none") in sim.content.plants.get(thing, sim.content.objects.get(thing, {})).get("tags", []):
						if sim.content.plants.has(thing):
							sim._add_plant(thing, Vector2i(planted, 0), "green_pool", main.clock.now())
							planted += 1
						else:
							sim.state.home.items.append(out(thing))
						break
		read_nipper("all that the %s wants, some of it still growing" % id)
	sim.state = real


## "Butterflies have come aboard and settled on the washing", over a garden with no line in it.
func case_butterflies_wait_for_a_washing_line() -> void:
	await open_home(Homes.full(sim.content))
	sim.by_night = false
	Tides.of(sim).merge({"now": "butterflies", "done": false}, true)
	check(Tides.waiting(sim) == "butterflies", "they come where there is washing")
	sim.state.home.items = sim.state.home.items.filter(func(i: Dictionary) -> bool: return Sizes.kind(i.id) != "washing_line")
	check(Tides.waiting(sim) == "", "and not where there is none")
	Tides.of(sim).now = "boot"
	check(range(40).all(func(i: int) -> bool: return Tides.draw(sim, main.clock.now() + i * 86400.0) != "butterflies"), "nor are they next")
	await open_home()
