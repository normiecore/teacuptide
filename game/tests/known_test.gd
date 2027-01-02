extends "res://tests/faults.gd"
## Coming back after some days: everybody who has been met is on one page, with nothing on it that hasn't been heard, Nipper
## says where they had got to without a word about how long it was, and a walk to a known place can be cut short sooner.
##   scripts/test.py known


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	pictures = args[0] if args.size() else ""


func _half_way(ago: float, walks := 9) -> Dictionary:
	var then := GameClock.time() - ago
	var made := Sim.new(sim.content, 7)
	made.start_new(then - 6.0 * 86400.0)
	var s := made.state
	s.crab.name = "Biscuit"
	s.steps_seen = Homes.seen_all(sim.content)
	s.visit = {"started_utc": then - 600.0, "number": 9, "creature_stepped": true, "wonder_rolled": true, "flowers_rolled": true}
	s.last_seen_utc = then
	s.crab.merge({"place": "long_sand", "next_place": "river_mouth", "arrived_utc": then, "leaves_utc": then + 72000.0, "walks": walks}, true)
	for place: String in ["long_sand", "river_mouth", "washing_cove"]:
		s.places[place] = {"refills_utc": then + 7200.0, "visits": 2, "spots": []}
	s.people = {"bartle": {"talks": 3}, "nell": {"talks": 2}, "baker": {"talks": 1}}
	Favours.of(made).asked = {"f_line": then - 9000.0}
	return s


func case_only_who_has_been_met() -> void:
	var made := Sim.new(sim.content, 7)
	made.start_new(GameClock.time())
	check(Known.all(made, main.words).is_empty(), "a new home knows nobody")
	made.state = _half_way(0.0)
	var ids := Known.all(made, main.words).map(func(o: Dictionary) -> String: return o.id)
	check(ids == ["bartle", "nell", "baker"], "those who have been spoken to, and nobody else: %s" % [ids])
	check(Known.all(made, main.words)[0].place == "river_mouth" and Known.all(made, main.words)[2].place == "", "with a place for those who keep to one")
	var asks: Array = Known.all(made, main.words).filter(func(o: Dictionary) -> bool: return o.asks != "").map(func(o: Dictionary) -> String: return o.id)
	check(asks == [Favours.all().f_line.who], "and who asked for something")
	made.state.places.erase("river_mouth")
	check(Known.all(made, main.words)[0].place == "", "a place nobody has been to isn't named")


## Every story in the data, told a chapter at a time: what the page quotes has always been said by then.
func case_nothing_is_given_away() -> void:
	var made := Sim.new(sim.content, 7)
	made.start_new(GameClock.time())
	for id: String in Named.all():
		var heard := []
		var n := 0.0
		for c: Dictionary in Named.chapters(id):
			n += 1.0
			heard.append_array(Named.lines(made, c) + c.get("new", []) + c.get("late", []))
			Named._kept(made, id).told[c.id] = n
			var one: Dictionary = Known.all(made, main.words).filter(func(o: Dictionary) -> bool: return o.id == id)[0]
			check(one.said.size() <= Known.LINES and one.said.all(func(l: String) -> bool: return l in heard), "%s says only what they have said, at '%s'" % [id, c.id])
		made.state.neighbours.erase(id)
	for id: String in Folk.moments():
		var m: Dictionary = Folk.moments()[id]
		made.state.people = {m.who: {"talks": 1}}
		Favours.of(made).told = {id: 5.0}
		for l: String in Known.all(made, main.words)[0].said:
			var line := Known.line(made, Known.all(made, main.words)[0], l)
			check(line.words != "" and not line.words.begins_with(":") and not line.words.begins_with("~"), "'%s' can be read" % l)
			check(l in Folk._saying(made, "moment", id, m.say).say or l in Folk.about(m.who).first, "and was said")


## All the stories told in a different order each time, a day apart, with one answer or the other. What can be read again is
## what was said, word for word, and in that order.
func case_all_of_it_can_be_read_again() -> void:
	var rng := RandomNumberGenerator.new()
	for round in 6:
		rng.seed = round
		var made := Sim.new(sim.content, 7)
		var now := GameClock.time() - 400.0 * 86400.0
		made.start_new(now)
		var told := {}
		var all := []  # What is still to be told, in order, by who tells it.
		for id: String in Named.all():
			all.append(Named.chapters(id).map(func(c: Dictionary) -> Array: return ["named", id, c]))
		for who: String in Folk.people():
			made.state.people[who] = {"talks": 1}
			told[who] = Folk.about(who).first.duplicate()
			all.append(Folk.moments().values().filter(func(m: Dictionary) -> bool: return m.who == who).map(func(m: Dictionary) -> Array: return ["folk", who, m]))
		all = all.filter(func(list: Array) -> bool: return not list.is_empty())
		while not all.is_empty():
			var list: Array = all[rng.randi() % all.size()]
			var next: Array = list.pop_front()
			if list.is_empty():
				all.erase(list)
			now += 86400.0
			made.state.last_seen_utc = now
			var c: Dictionary = next[2]
			var says: Array = told.get_or_add(next[1], [])
			if next[0] == "named":
				says.append_array(Named.lines(made, c))
				var kept := Named._kept(made, next[1])
				kept.told[c.id] = now
				if c.has("choice"):
					var o: Dictionary = c.choice.options[rng.randi() % 2]
					kept.choice[c.choice.id] = o.id
					says.append_array(Named.lines(made, o))
			else:
				says.append_array(Folk._saying(made, "moment", c.id, c.say).say)
				if c.has("asks"):
					var o: Dictionary = c.asks.options[rng.randi() % 2]
					Folk.answer(made, c.id, o, now)
					says.append_array(o.reply)
				else:
					Folk.heard(made, next[1], {"kind": "moment", "id": c.id}, now)
		var unsure := []  # What was seen has no date, so of two ways to say it only the lines they share are told again.
		for m: Dictionary in Folk.moments().values():
			if m.say is Array and m.say[0] is Dictionary and m.say.any(func(v: Dictionary) -> bool: return v.get("after", []).any(func(w: Dictionary) -> bool: return w.has("seen"))):
				for v: Dictionary in m.say:
					unsure.append_array(v.say.filter(func(l: String) -> bool: return not m.say.all(func(other: Dictionary) -> bool: return l in other.say)))
		for id: String in Named.all():  # Nor has how often somebody was talked to.
			for c: Dictionary in Named.chapters(id):
				for o: Dictionary in c.get("choice", {}).get("options", []):
					unsure.append_array(o.get("says", []).filter(func(l: Variant) -> bool: return l is Dictionary and l.after.any(func(w: Dictionary) -> bool: return w.has("n"))).map(func(l: Dictionary) -> String: return l.say))
		for one: Dictionary in Known.all(made, main.words):
			var again := []
			for t: Dictionary in Retold.of(made, one, main.words):
				again.append_array(Retold.lines(t))
			var missing: Array = told[one.id].filter(func(l: String) -> bool: return l not in again and l not in unsure)
			check(again.all(func(l: String) -> bool: return l in told[one.id]), "nothing that %s never said: %s" % [one.id, again.filter(func(l: String) -> bool: return l not in told[one.id])])
			check(missing.is_empty() or one.id == "p", "and nothing of %s is left out: %s" % [one.id, missing])
			if missing.is_empty():
				var sure := func(l: String) -> bool: return l not in unsure
				check(again.filter(sure) == told[one.id].filter(sure), "in the order it was said, for " + one.id)


## A favour, a ride and a choice are part of it, and what is still ahead isn't.
func case_what_was_asked_can_be_read_again() -> void:
	var made := Sim.new(sim.content, 7)
	made.start_new(GameClock.time())
	made.state = _half_way(0.0)
	var bartle: Dictionary = Known.all(made, main.words)[0]
	check(not bartle.more and bartle.first, "Bartle has said hello and no more")
	var nell: Dictionary = Known.all(made, main.words)[1]
	var f: Dictionary = Favours.all().f_line
	var said := func() -> Array: return Retold.of(made, nell, main.words).map(func(t: Dictionary) -> Array: return t.says)
	check(said.call() == [Folk.about("nell").first, f.ask], "Nell has asked for something")
	Favours.finish(made, "f_line", GameClock.time())
	check(said.call()[-1] == f.thanks, "and was glad of it")
	Favours.of(made).asked.f_line = Favours.of(made).done.f_line
	check(said.call() == [Folk.about("nell").first, f.already], "or it was done before she asked")
	made.mark_seen("told:cup")
	check(main.words.jetty.gives[0] in said.call()[-1], "the cup comes after what came before it")


## Both pages of everybody, opened after each thing they can tell, ask or be answered, one after another. There are always words
## on them: their first ones, and whatever was asked and answered last.
func case_every_page_at_every_point() -> void:
	await open_home(_half_way(3600.0))
	main.satchel.open_shelf("neighbours")
	await wait(0.5)
	sim.state.people = {}
	sim.state.neighbours = {}
	sim.state.choices = {}
	var now := GameClock.time() - 300.0 * 86400.0
	for who: String in Folk.people():
		await process_frame
		for turn in 2:  # With one answer to everything, and then with the other.
			sim.state.people = {who: {"talks": 1}}
			sim.state.favours = {}
			sim.state.folk = {}
			sim.state.choices = {}
			Favours.ensure(sim)
			Folk.ensure(sim)
			_read_pages(who, "having met", [Folk.about(who).first[0]])
			var choice: Dictionary = Folk.about(who).get("choice", {})
			if not choice.is_empty():
				Folk.heard(sim, who, {"kind": "choice", "id": "choice " + who}, now)
				_read_pages(who, "being asked " + choice.id, choice.say)
				sim.choose(choice.id, sim.content.choices[choice.id][["a", "b"][turn]].id, now)
				var said: Dictionary = main.words.choices[choice.id]
				_read_pages(who, "answering " + choice.id, choice.say + [said.ask, said.options[turn]])
			for m: Dictionary in Folk.moments().values().filter(func(m: Dictionary) -> bool: return m.who == who):
				now += 86400.0
				if m.has("asks"):
					var o: Dictionary = m.asks.options[turn]
					Folk.answer(sim, m.id, o, now)
					_read_pages(who, m.id, [m.asks.question, o.label] + o.reply)
				else:
					Folk.heard(sim, who, {"kind": "moment", "id": m.id}, now)
					_read_pages(who, m.id, [])
			for id: String in Folk.rides():
				if Folk.rides()[id].who == who:
					now += 86400.0
					Favours.tell(sim, id, now)
					_read_pages(who, id, [Folk.rides()[id].question] if Folk.rides()[id].has("ask") else [])
			for id: String in Favours.all():
				var f: Dictionary = Favours.all()[id]
				if who in [f.who, f.get("to", "")]:
					now += 86400.0
					if turn == 0:
						Favours.ask(sim, id, now)
						_read_pages(who, "being asked " + id, [])
					Favours.finish(sim, id, now + 60.0)
					_read_pages(who, "doing " + id, [])
			if who == "nell":
				sim.mark_seen("told:cup")
				_read_pages(who, "the cup", main.words.jetty.gives)
	sim.state.people = {}
	for id: String in Named.all():
		await process_frame
		for turn in 2:
			sim.state.neighbours = {}
			for c: Dictionary in Named.chapters(id):
				now += 86400.0
				var kept := Named._kept(sim, id)
				kept.told[c.id] = now
				var o: Dictionary = c.get("choice", {}).get("options", [{}, {}])[turn]
				if not o.is_empty():
					kept.choice[c.choice.id] = o.id
				_read_pages(id, c.id, [c.choice.ask, o.label] + o.get("says", []).filter(func(l: Variant) -> bool: return l is String) if not o.is_empty() else [])


## Everybody's page and the one with all of it. `has` is what has to be there to read.
func _read_pages(id: String, after: String, has: Array) -> void:
	var met := Known.all(sim, main.words).filter(func(o: Dictionary) -> bool: return o.id == id)
	if met.is_empty():
		check(false, "%s is still somebody after %s" % [id, after])
		return
	var one: Dictionary = met[0]
	main.known.page.show_one(one)
	check(not one.said.is_empty() and _missing(one, one.said).is_empty(), "words on the page of %s after %s" % [id, after])
	main.known.page.show_told(one)
	var told := Retold.of(sim, one, main.words)
	var missing := _missing(one, has + (Retold.lines(told[0]) if not told.is_empty() else []))
	check(not told.is_empty() and missing.is_empty(), "all that %s told can be read after %s, but not %s" % [id, after, missing])


## Which of these can't be read on the page that is open. A page that was open before goes away with the frame, so it isn't counted.
func _missing(one: Dictionary, lines: Array) -> Array:
	var texts := []
	for part: Node in main.known.page._column.get_children():
		if not part.is_queued_for_deletion():
			texts.append_array(([part] + part.find_children("*", "Label", true, false)).filter(func(n: Node) -> bool: return n is Label).map(func(l: Label) -> String: return l.text))
	return lines.filter(func(l: String) -> bool:
		var words: String = Known.line(sim, one, l.format({"crab": main.crab_name(), "you": Friends.me(sim)})).words
		return not texts.any(func(t: String) -> bool: return words in t))


## Everybody on the page, from wherever the player is: a way that is offered leads to them, and otherwise it says why.
func case_going_to_somebody() -> void:
	var s := _half_way(3600.0)
	s.crab.merge({"place": "river_mouth", "next_place": "long_sand"}, true)
	s.options = {"ideas": false}
	await open_home(s)
	await wait(1.0)
	var one := func(id: String) -> Dictionary: return Known.all(sim, main.words).filter(func(o: Dictionary) -> bool: return o.id == id)[0]
	var how := func(id: String) -> String: return main.known.seek.way_to(one.call(id)).how
	check(how.call("nell") == "far", "Nell is at another landing: " + how.call("nell"))
	var baker: Dictionary = main.known.seek.way_to(one.call("baker"))
	check(baker.how == "down" or baker.how == "" and "gets about" in baker.says, "whoever gets about is only there if they are: %s" % baker)
	check(how.call("bartle") == "down", "Bartle is down on the beach: " + how.call("bartle"))
	main.satchel.open_shelf("neighbours")
	await wait(1.0)
	await picture("known_go")
	check(main.known.page.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.get_meta("says", "").begins_with("Go ")).size() >= 2, "each row says so")
	main.known.seek.go_to(one.call("bartle"))
	check(not main.hud.is_open(), "the book closes")
	await until(func() -> bool: return main.close.is_on(), "down to the beach, over to him, and into a talk", 60.0)
	check(main.shore != null and main.person.position.distance_to(main.shore.people.bartle.position) < 4.0, "beside him")
	main.close.finish()
	main.hud.close()
	await wait(0.5)
	check(how.call("bartle") == "here", "from the beach too: " + how.call("bartle"))
	check(how.call("nell") == "climb", "and Nell is a climb away: " + how.call("nell"))
	main.known.seek.go_to(one.call("nell"))
	await until(func() -> bool: return button(main.words.steps.set_off) != null, "up again, and the crab asks", 90.0)
	check(not sim.is_walking(), "it isn't sent off by one touch")
	await press(main.words.steps.set_off)
	await until(func() -> bool: return sim.is_walking(), "it goes when they say so", 60.0)
	check(how.call("nell") == "", "and on the way it says so: " + main.known.seek.way_to(one.call("nell")).says)


func case_going_to_somebody_at_home() -> void:
	var s := _half_way(3600.0)
	s.creatures.crablets = {"step": "settled", "since_utc": s.last_seen_utc - 9.0 * 86400.0, "home_uid": null}
	s.neighbours = {}
	for id: String in Residents.LINE + ["norris"]:
		s.neighbours[id] = Named.NEW.duplicate(true)
		s.neighbours[id].told = {"met": float(s.last_seen_utc) - 86400.0}
	await open_home(s)
	await wait(2.0)
	var bo: Dictionary = Known.all(sim, main.words).filter(func(o: Dictionary) -> bool: return o.id == "bo")[0]
	check(main.known.seek.way_to(bo).how == "here", "Bo is in the garden: %s" % main.known.seek.way_to(bo))
	main.known.seek.go_to(bo)
	await until(func() -> bool: return main.home.crablets().talking == "bo", "over to him, and into a talk", 30.0)
	main.close.finish()
	main.hud.close()
	await wait(0.5)
	main.walker.enter(Vector2i(5, 4), main.home.tile_middle, main.open_at_home)
	main.known.seek.go_to(bo)
	main.walker.go([main.free_tile_near(Vector2i(0, 5))] as Array[Vector2i], false)
	await wait(6.0)
	check(main.home.crablets().talking == "", "a touch elsewhere calls it off")


## Nobody is brought up close from the far end of the garden: whichever way somebody is touched, the player walks over first.
func case_nobody_is_talked_to_from_afar() -> void:
	var s := _half_way(3600.0)
	s.creatures.crablets = {"step": "settled", "since_utc": s.last_seen_utc - 9.0 * 86400.0, "home_uid": null}
	s.neighbours = {}
	await open_home(s)
	await wait(2.0)
	main.hud.close()
	var line: Crablets = main.home.crablets()
	var seek: Seeking = main.known.seek
	var pim := func() -> Node3D: return line.one("pim")
	var ways := {
		"the quest's button": func() -> void: main.nipper.go_to_it(main.nipper._key(main.nipper._all[main.nipper._all.find_custom(func(i: Dictionary) -> bool: return i.at == "line")])),
		"the dots over her": func() -> void: main.residents.about()[0].touch.call(),
		"a touch on her": func() -> void: main.residents._walk_to("pim", main.residents.talk.bind("pim")),
	}
	for way: String in ways:
		await until(func() -> bool: return not line.is_marching(), "they stand still", 60.0)
		var far := Vector2i.ZERO
		var most := 0.0
		for x in range(Content.GARDEN.position.x, Content.GARDEN.end.x):
			for y in range(Content.GARDEN.position.y, Content.GARDEN.end.y):
				if main.open_at_home(Vector2i(x, y)) and main.home.tile_middle(Vector2i(x, y)).distance_to(main.home.to_local(pim.call().global_position)) > most:
					far = Vector2i(x, y)
					most = main.home.tile_middle(far).distance_to(main.home.to_local(pim.call().global_position))
		main.walker.enter(far, main.home.tile_middle, main.open_at_home)
		main.nipper._rethink()
		await wait(0.2)
		check(not seek._is_near(pim.call()), "%s: she is a way off, %.1f m" % [way, most])
		ways[way].call()
		await wait(0.2)
		check(not main.close.is_on() and main.walker.is_walking(), "%s: they set off first" % way)
		await until(func() -> bool: return main.close.is_on(), "%s: and then they talk" % way, 40.0)
		check(seek._is_near(pim.call()), "%s: beside her" % way)
		main.close.finish()
		main.hud.close()
		await wait(0.5)


## Agnes only comes up the sand in the evening.
func case_somebody_who_is_not_about() -> void:
	var s := _half_way(3600.0)
	s.neighbours = {"ingrid": Named.NEW.duplicate(true)}
	s.neighbours.ingrid.told = {"hello": float(s.last_seen_utc) - 9.0 * 86400.0}
	s.berg = {}
	await open_home(s)
	var ingrid: Dictionary = Known.all(sim, main.words).filter(func(o: Dictionary) -> bool: return o.id == "ingrid")[0]
	var way: Dictionary = main.known.seek.way_to(ingrid)
	check(way.answer == "" and "on the ice" in way.says, "nobody is sent to an iceberg that isn't there: %s" % way)


func case_after_some_days() -> void:
	await open_home(_half_way(5.0 * 86400.0))
	var where: String = main.known.reminder()
	check(sim.content.place_in(sim.state.crab.place) in where or sim.is_walking(), "he says where they are: " + where)
	check(Favours.all().f_line.need in where, "and what somebody was hoping for")
	await until(func() -> bool: return Favours.all().f_line.need in main.hud.toast_text(), "it is said aloud", 60.0)
	await picture("known_hello")
	check("days" not in where and "away" not in where and "long" not in where.to_lower().replace("long sand", "").replace("along", ""), "and never how long it was")


## Whoever has news comes before a favour that can stay the same for weeks, with where to find them.
func case_somebody_has_news() -> void:
	Story.switch(false)  # With it the story says what is next.
	var s := _half_way(5.0 * 86400.0)
	s.neighbours = {}
	for id: String in ["button", "norris"]:
		s.neighbours[id] = Named.NEW.duplicate(true)
		s.neighbours[id].told = {"met": float(s.last_seen_utc) - (9000.0 if id == "button" else 99000.0)}
	s.places.green_pool = {"refills_utc": 0.0, "visits": 1, "spots": []}
	await open_home(s)
	var where: String = main.known.reminder()
	check("Button the possum has started a list, at the Green Pool." in where, "the one heard from last: " + where)
	Named.tell(sim, "button", main.clock.now())
	check("People keep asking Norris the penguin for the date, at the Sounding Caves." in main.known.reminder(), "then the other: " + main.known.reminder())


## Norris goes home to his box in the evening, if there is one in the garden, and he can always be found where he is said to be.
func case_norris_is_where_he_is_said_to_be() -> void:
	Story.switch(false)  # With it he waits for others first.
	var made := Sim.new(sim.content, 7)
	var now := GameClock.time()
	made.start_new(now - 9.0 * 86400.0)
	made.state.last_seen_utc = now
	made.state.places.sounding_caves = {"refills_utc": 0.0, "visits": 1, "spots": []}
	made.state.neighbours.norris = Named.NEW.duplicate(true)
	made.state.neighbours.norris.told = {"met": now - 5.0 * 86400.0}
	made.state.creatures.penguin = {"step": "settled", "since_utc": now, "home_uid": null}
	for box: bool in [true, false]:
		if box:
			made.state.home.items.append({"id": "burrow_box", "uid": 91, "tile": [1, 1], "turn": 0})
		else:
			made.state.home.items.pop_back()
		for light: String in ["day", "dusk", "night"]:
			made.by_dusk = light == "dusk"
			made.by_night = light == "night"
			made.state.crab.place = "sounding_caves"
			var news: Array = Tasks.open(made, main.words).filter(func(t: Dictionary) -> bool: return t.id == "news_norris")
			var at := "home" if box and light != "day" else "sounding_caves"
			check(news.size() == 1 and news[0].place == at, "with%s a box, by %s: %s" % ["" if box else "out", light, news])
			check(Tasks.Norris.here(made, "sounding_caves", light).has("norris") == (at != "home"), "and there he is")


## The phone was put away with the game open, and an animal has come nearer meanwhile. It used to be told twice in a row.
func case_news_is_told_once() -> void:
	var s := _half_way(3600.0)
	s.creatures.gull = {"step": "passing", "since_utc": float(s.last_seen_utc) - 5.0 * 86400.0, "home_uid": null}
	s.home.terraces = ["terrace_1", "terrace_2"]
	await open_home(s)
	await wait(2.0)
	var line: String = main.words.creatures_home.gull[sim.content.rules.creature_steps[sim.content.rules.creature_steps.find(sim.creature_step("gull")) + 1]]
	var heard := []
	await put_away(9.0 * 24.0)
	main._tick_in = 0.0
	for i in 160 * 12:
		await process_frame
		var said: String = main.hud.toast_text()
		if line in said and (heard.is_empty() or heard[-1] != said):
			heard.append(said)
	# Once the first hour is over he keeps it, with three dots over him, until somebody touches him.
	check(heard.is_empty() and main.nipper._small_news.filter(func(l: String) -> bool: return line in l).size() == 1, "he keeps it once: %s, %s" % [heard, main.nipper._small_news])
	for i in 6:
		await hear_out()  # What the story has for him comes first.
		main.nipper.ask()
		await wait(0.5)
		if line in main.hud.toast_text():
			heard.append(main.hud.toast_text())
	check(heard.size() == 1, "and tells it once: %s" % [heard])


func case_after_a_very_long_time() -> void:
	var s := _half_way(30.0 * 86400.0)
	s.steps_seen.append("neighbours")
	await open_home(s)
	check(main.known.names() != "", "where to look for names is said again")
	await open_home(_half_way(5.0 * 86400.0).merged({"steps_seen": s.steps_seen}, true))
	check(main.known.names() == "", "but not after a few days")


## Doris goes under the hill as soon as she has said what she would like, and says the next thing only once some of it is dug.
func case_whoever_has_gone_ahead_is_listed_there() -> void:
	var made := Sim.new(sim.content, 7)
	made.start_new(GameClock.time())
	for place: String in ["long_sand", "burrows"]:
		made.state.places[place] = {"refills_utc": 0.0, "visits": 1, "spots": []}
	var listed := func() -> String: return Known.all(made, main.words).filter(func(o: Dictionary) -> bool: return o.id == "doris")[0].place
	var told := {}
	for c: Dictionary in Named.chapters("doris"):
		if c.id == "digs":
			break
		if c.id == "wants":
			made.state.neighbours = {"doris": Named.NEW.duplicate(true).merged({"told": told.duplicate()}, true)}
			check(listed.call() == "long_sand", "Doris is at Long Sand to begin with")
		told[c.id] = made.state.last_seen_utc - 9.0 * 86400.0
	made.state.neighbours.doris.told = told
	check(listed.call() == "burrows", "and under the hill once she has said what she would like: " + listed.call())


## She has never set foot on the beach the ice lies at, so looking for her there would be no use.
func case_news_from_the_ice() -> void:
	var s := _half_way(5.0 * 86400.0)
	s.neighbours = {"ingrid": Named.NEW.duplicate(true)}
	s.neighbours.ingrid.told = {"met": float(s.last_seen_utc) - 9000.0}
	s.options = {"text": 1.45}
	await open_home(s)
	Berg.arrive(sim, main.clock.now(), "")
	var where: String = main.known.reminder()
	check("Ingrid the penguin has something to tell you, out on the ice at " in where, "he says so: " + where)
	await until(func() -> bool: return main.hud.toast_text() != "", "he says hello", 60.0)
	main.hud.say(where, 20.0)
	await wait(1.0)
	await picture("known_ice")


## A little one that has had its drink today still has a line on the page, and so has everything under it.
func case_in_mind_when_all_is_done_for_today() -> void:
	await open_home(_half_way(5.0 * 86400.0))
	Kin.of(sim).came = true
	var c := Kin._new(sim, "quokka", "alone", main.clock.now(), {"age": "little", "met": true, "who": "little_one"})
	c.name = "Pocket"
	c.made = {"bowl": {}, "nest": {}}
	c.cared = 1
	c.want = "water"
	c.pleased = true
	var open := Tasks.open(sim, main.words)
	var mine: Array = open.filter(func(t: Dictionary) -> bool: return t.id == "kin_%d" % int(c.uid))
	check(mine.size() == 1 and Tasks.next_step(mine[0]).is_empty(), "nothing more can be done for it today")
	main.hopes.open_page()
	await wait(1.0)
	var page: HopePage = main.hopes.page
	page._folds.places = true
	page._folds.done = true  # What is done for today lies there.
	page._unrolled = Quests.HOME
	var lines := []
	for side: String in [HopePage.STORY, Tasks.HOME]:
		page.side = side
		page._lay(false)
		lines.append_array(page.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return not b.get_parent().is_queued_for_deletion() and not b.is_queued_for_deletion()).map(func(b: Button) -> String: return b.get_meta("says", "")))
	check(open.all(func(t: Dictionary) -> bool: return t.title in lines), "everything in mind has a line: %s" % [lines])
	page.unroll(mine[0].id)
	var small := page.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == main.words.mind.for_today)
	check(small, "and it says that is all for today")
	await wait(0.5)
	await picture("mind_for_today")


func case_after_an_evening() -> void:
	await open_home(_half_way(20.0 * 3600.0))
	check(main.known.reminder() == "" and main.known.names() == "", "nobody needs reminding of yesterday")


func case_the_page() -> void:
	await open_home(_half_way(5.0 * 86400.0))
	await wait(1.0)
	main.satchel.open()
	await wait(0.6)
	check(main.hud.cloth.pages.any(func(p: Dictionary) -> bool: return p.id == "book") and main.satchel.shelf()[0][0] == "neighbours", "it is among the books in the satchel")
	await picture("known_satchel")
	main.satchel.open_shelf("neighbours")
	await wait(1.5)
	await picture("known_page")
	var page: NeighbourBook = main.known.page
	page.show_one(Known.all(sim, main.words)[0])
	await wait(1.5)
	await picture("known_bartle")
	page.show_told(Known.all(sim, main.words)[1])
	await wait(0.5)
	await picture("known_told")
	page.show_one(Known.all(sim, main.words)[0])
	await wait(0.2)
	await press("Back")
	await press("Close")
	await wait(0.3)
	check(not main.hud.is_open(), "and it closes")


func case_any_walk_can_be_skipped_at_once() -> void:
	for known: bool in [true, false]:
		var s := _half_way(3600.0)
		if not known:
			s.places.erase("river_mouth")
		await open_home(s)
		sim.go_to("river_mouth", main.clock.now())
		sim.state.crab.rest_until_utc = 0.0
		sim.set_off(main.clock.now())
		await wait(0.6)
		check(sim.is_walking() and main.crab_button._offers() == "skip_walk", "a walk %s can be skipped at once" % ("back somewhere" if known else "to somewhere new"))
