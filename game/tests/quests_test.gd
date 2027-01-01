extends "res://tests/faults.gd"
## A quest is there to be worked out: its line and what Nipper does give nothing away, and help comes when it is asked for or
## after some minutes of getting nowhere.
##   scripts/test.py quests


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	pictures = args[0] if args.size() else ""


## Up at the pool, with Olive met and nothing else done there.
func at_the_pool(edit := Callable()) -> void:
	await home_at("river_mouth", func(s: Dictionary) -> void:
		s.visit.number = 5
		s.steps_seen = s.steps_seen.filter(func(what: String) -> bool: return what not in ["pool_low", "bath", "told:bath", "read"])
		s.steps_seen.append("got")
		s.secrets = s.secrets.filter(func(id: String) -> bool: return id != "s_steps")
		s.people["olive"] = {"talks": 2}
		s.people["bartle"] = {"talks": 3}
		s.places["green_pool"] = {"spots": [], "visits": 2, "refills_utc": 0.0}
		if edit.is_valid():
			edit.call(s))
	await down()
	await wait(0.5)
	main.arrivals.know_all()
	await until(func() -> bool: return not main.walker.is_walking() and not main.hud.is_open(), "down")
	main.walker.go(main.hopes._tiles_of("green_pool"), false)
	await until(func() -> bool: return sim.walked_in == "green_pool" and not main.walker.is_walking(), "up at the pool", 90.0)
	main.arrivals.know_all()
	main.nipper._rethink()


func take(id: String) -> void:
	var at: int = main.nipper._all.find_custom(func(i: Dictionary) -> bool: return i.id == id)
	check(at >= 0, "%s is an idea: %s" % [id, main.nipper._all.map(func(i: Dictionary) -> String: return i.id)])
	if at >= 0:
		main.nipper._take_up(at)
		main.nipper._rethink()


func button(says: String) -> Button:
	for b: Button in main.hopes.page.find_children("*", "Button", true, false) if is_instance_valid(main.hopes.page) else []:
		if b.get_meta("says", b.text) == says and not b.is_queued_for_deletion() and not b.get_parent().is_queued_for_deletion():
			return b
	return null


func page_says(text: String) -> bool:
	return main.hopes.page.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return not l.is_queued_for_deletion() and l.is_visible_in_tree() and l.text == text)


## No line of a quest says what to touch, and each has all of its parts.
func case_the_lines_give_nothing_away() -> void:
	var how := RegEx.create_from_string("(?i)\\b(touch|slide|pull|push|(?<!their )turn|tap)\\b")
	var some := 0
	for id: String in main.words.guide:
		var q := Quests.about(main.words, id)
		if q.is_empty():
			continue
		some += 1
		for part: String in ["goal", "why", "say", "stuck"]:
			check((q.get(part, "") != "" or part == "why") and how.search(q[part]) == null, "%s, %s: %s" % [id, part, q.get(part, "")])
		check(q.plain != "" and (how.search(q.plain) != null or id.begins_with("hope_")), "%s says how in the end: %s" % [id, q.plain])
	check(some >= 7, "there are quests")


func case_a_touch_on_the_line_opens_the_page() -> void:
	await at_the_pool()
	take("fern")
	var goal: Vector2i = main.ashore.part().spot("secret")
	check(main.nipper.keeps_it_to_himself() and main.nipper._goal_tile() != goal, "he doesn't stand by the answer")
	main.nipper.touched(main.nipper.key_now())
	await wait(0.4)
	check(is_instance_valid(main.hopes.page) and not main.walker.is_walking(), "the page opens, and nobody walks off")
	await picture("quest")
	check(page_says(main.words.quest.part.format({"n": 3, "of": 6})), "it says which part this is")
	check(page_says("Nobody has needed one of Olive's towels for years"), "and what has been found out")
	check(not page_says(main.words.guide.fern.stuck) and not page_says(main.words.guide.fern.plain) and button(main.words.quest.there) == null, "and not how")
	button(main.words.quest.hint).pressed.emit()
	await wait(0.2)
	check(page_says(main.words.guide.fern.stuck) and not page_says(main.words.guide.fern.plain), "first a hint")
	await picture("hint")
	button(main.words.quest.how).pressed.emit()
	await wait(0.2)
	check(page_says(main.words.guide.fern.plain) and button(main.words.quest.how) == null, "then how")
	await picture("how")
	button(main.words.quest.there).pressed.emit()
	await wait(0.4)
	check(main.crabs.book == null and main.walker.is_walking(), "and off they go")
	await until(func() -> bool: return not main.walker.is_walking(), "there", 30.0)
	check(main.nipper._goal_tile() == goal, "now he points it out")


## Most hints stand in the list from the start. Only one that would be the answer waits until it is asked for, and what a crab
## is waiting for is no secret at all.
func case_what_the_list_says_from_the_start() -> void:
	await at_the_pool()
	for id: String in ["jetty", "hope_stargazer"]:
		main.nipper._helped.clear()
		var idea := {"id": id, "at": "player", "uid": -1, "have": 0, "need": 0, "words": {}, "names": {}}
		var open: bool = id == "hope_stargazer"
		main.hopes.open_list({"id": HopePage.NOW, "idea": idea, "title": main.words.guide[id].goal, "place": "green_pool", "who": "", "kind": "make", "note": "", "steps": [], "when": 0.0, "pin": "", "done": false})
		await wait(0.4)
		check(page_says(main.words.guide[id].plain if open else main.words.guide[id].stuck), "%s: it is there at once" % id)
		check(button(main.words.quest.hint) == null and (button(main.words.quest.how) == null) == open, "%s: no hint to ask for" % id)
		await picture("start_" + id)
		main.crabs.close_book()
		await wait(0.4)


## Somebody who gets nowhere has a hint after some minutes, and later he goes and stands by it.
## The old rack and the plough at Long Sand were on the list one day, from nobody.
func case_somebody_begins_a_quest() -> void:
	await home_at("long_sand", func(s: Dictionary) -> void:
		s.visit.number = 5
		s.steps_seen = s.steps_seen.filter(func(what: String) -> bool: return not what.get_slice(":", 1) in ["rack", "field"] and what not in ["rack_up", "ploughed", "sown_row"])
		s.steps_seen.append("got")
		s.unfold = {"walks": 0, "last_utc": null, "known": {"rack": {"t": 1.0}, "field": {"t": 1.0}}}
		s.erase("rack")
		s.erase("fields")
		s.people["holiday"] = {"talks": 2, "gifts": 0}
		s.places["river_mouth"] = {"spots": [], "visits": 1, "refills_utc": 0.0}
		s.erase("folk")
		s.get("favours", {}).get("told", {}).erase("m_rack")
		s.get("favours", {}).get("told", {}).erase("m_plough"))
	var of := func(id: String) -> Dictionary:
		var them := Tasks.open(sim, main.words).filter(func(t: Dictionary) -> bool: return t.id == id)
		return {} if them.is_empty() else them[0]
	var idea := func(id: String) -> bool: return Guide.ideas(sim, main.clock.now()).any(func(i: Dictionary) -> bool: return i.id == id)
	check(of.call("rack").is_empty() and of.call("field").is_empty() and not idea.call("rack"), "neither is there before anybody has spoken of it")
	var here := Folk.guests_at(sim, "long_sand")
	check(Folk.has_news(sim, "holiday", "long_sand") and Folk._worth(sim, "holiday", "long_sand") == 2 and ("holiday" in here or not Scenes.brings(sim, "long_sand", ["holiday"]).has("holiday") and here.size() > 0), "Mr Dace has something to say, and comes before others who only have news: %s" % [here])
	for id: String in ["field", "rack"]:
		var says := Folk.next(sim, "holiday")
		check(says.kind == "moment" and Folk.moments()[says.id].get("starts", "") == id, "he speaks of the %s: %s" % [id, says])
		Folk.heard(sim, "holiday", says, main.clock.now())
		var task: Dictionary = of.call(id)
		check(task.get("who", "") == "folk:holiday" and Quests.face(sim, task) == "folk:holiday" and "Mr Dace" in task.note and Quests.from_whom(sim, task) == "Mr Dace", "and it is his from then on: %s" % [task])
	check(int(Folk.of(sim).today.get("moment holiday", 0)) == 0, "his own story doesn't wait for it")
	main.hopes.open_list(of.call("rack"))
	await wait(1.0)
	main.hopes.page.unroll("rack")
	await wait(1.5)
	check(page_says("From Mr Dace"), "the page says whose it is")
	await picture("rack_from")
	main.hud.close()
	await wait(0.5)
	Folk.of(sim)
	sim.state.favours.told.erase("m_rack")
	sim.state.steps_seen = sim.state.steps_seen.filter(func(what: String) -> bool: return not what.ends_with(":rack"))
	check(of.call("rack").is_empty(), "not said, not there")
	Tasks.found(sim, "rack")
	check(of.call("rack").get("who", "x") == "" and idea.call("rack") == Guide.ideas(sim, main.clock.now()).any(func(i: Dictionary) -> bool: return i.id == "rack"), "whoever touches the old posts first has it from nobody")


func case_help_comes_after_some_minutes() -> void:
	await at_the_pool()
	take("fern")
	main.nipper._told = 1
	var goal: Vector2i = main.ashore.part().spot("secret")
	for i in 100:
		await wait(1.0)
		main.travel.untouched = 5.0
	check(main.nipper.help_with("fern") == Quests.Help.NONE, "nothing for the first minutes")
	for i in 110:
		await wait(1.0)
		main.travel.untouched = 5.0
		if main.nipper.help_with("fern") > 0:
			break
	check(main.nipper.help_with("fern") == Quests.Help.HINT and main.hud.toast_text() == main.words.guide.fern.stuck, "then the hint: %s" % main.hud.toast_text())
	for i in 330:
		await wait(1.0)
		main.travel.untouched = 5.0
		if main.nipper.help_with("fern") > 1:
			break
	check(main.nipper.help_with("fern") == Quests.Help.SHOWN and main.nipper._goal_tile() == goal, "then he goes there")


func case_what_comes_after_olive() -> void:
	await at_the_pool(func(s: Dictionary) -> void: s.people.erase("olive"))
	var ids: Array = main.nipper._all.map(func(i: Dictionary) -> String: return i.id)
	check("olive" in ids and "fern" not in ids, "nobody hears that something is wrong before she has said so: %s" % [ids])
	check(Tasks.story_of(sim, "olive").n == 2 and Tasks.story_of(sim, "pool_again").n == 2, "part two")
	check(Tasks.open(sim, main.words).all(func(t: Dictionary) -> bool: return t.id != "pool"), "nor is it in mind")
	sim.state.people["olive"] = {"talks": 1}
	sim.state.secrets.append("s_steps")
	check(Tasks.story_of(sim, "frogs").n == 4 and Tasks.story_of(sim, "frogs").did.size() == 3, "part four, with three found out: %s" % [Tasks.story_of(sim, "frogs")])


## One that is not at hand unrolls where it stands, among the others of its place.
func case_from_the_list() -> void:
	await at_the_pool()
	main.hopes.open_list()
	await wait(0.4)
	if main.hopes.page._unrolled != "pool":  # It may be what is at hand, and then it is unrolled already.
		button(str(Tasks.open(sim, main.words).filter(func(t: Dictionary) -> bool: return t.id == "pool")[0].title)).pressed.emit()
		await wait(0.4)
	check(main.crabs.book is HopePage and main.hopes.page._unrolled == "pool", "its steps are under it")
	check(page_says(main.words.guide.fern.why) and button(main.words.quest.hint) != null, "and why, with a hint for whoever wants one")


## Somebody's need that takes some making has every step on its page, what was done before is ticked, and a step leads to the thing.
func case_a_need_with_its_steps() -> void:
	await home_at("river_mouth", func(s: Dictionary) -> void:
		s.home.items = s.home.items.filter(func(i: Dictionary) -> bool: return i.id not in ["fire_ring", "stove", "bread_oven", "potters_wheel"])
		s.people["bartle"] = {"talks": 3}
		s.favours = {"asked": {"f_sandwich": 1.0}, "done": {}, "told": {}, "visit": 1, "owed": []}
		s.kitchen = {"dishes": {}, "recipes_utc": {}, "fed_until_utc": null, "hot_until_utc": null}
		s.hope = "favour:f_sandwich")
	var about: Dictionary = Favours.all().f_sandwich
	main.nipper._rethink()
	take("hope_favour")
	check(main.nipper._row(main.nipper.idea).head == about.need and main.nipper._row(main.nipper.idea).face == "folk:bartle", "the line at the top says whose trouble it is: %s" % main.nipper._row(main.nipper.idea))
	check(main.nipper._row(main.nipper.idea).next == "Next: make a fire ring", "and what comes next: %s" % main.nipper._row(main.nipper.idea).next)
	main.nipper.touched(main.nipper.key_now())
	await wait(0.4)
	check(is_instance_valid(main.hopes.page) and page_says(about.need) and page_says(about.why), "a touch on it opens the list, the need at the top")
	for step: Dictionary in about.steps:
		check(page_says(step.words) and (page_says(step["for"]) or page_says("%s. %s" % [main.words.quest.if_you_like, step["for"]])), "with %s, and what it is for" % step.words)
	button("Make a fire ring").pressed.emit()
	await wait(0.4)
	check(not is_instance_valid(main.hopes.page) or main.hopes.page.is_queued_for_deletion(), "a step opens the thing itself")
	var make: Button = null
	var back: Button = null
	for b: Button in main.hud._sheet.find_children("*", "Button", true, false):
		if b.text == main.words.quest.make:
			make = b
		if b.text == main.words.cards.back:
			back = b
	check(make != null and back != null, "which can be made from there")
	back.pressed.emit()
	await wait(0.4)
	check(is_instance_valid(main.hopes.page) and page_says(about.need), "and Back is to the quest")
	button("Make a fire ring").pressed.emit()
	await wait(0.4)
	for b: Button in main.hud._sheet.find_children("*", "Button", true, false):
		if b.text == main.words.quest.make:
			b.pressed.emit()
			break
	await wait(0.4)
	check(main.satchel.mode == "making" and main.satchel._chosen == "made:fire_ring", "Make it opens the thing, ready: %s %s" % [main.satchel.mode, main.satchel._chosen])
	main.hud.close()
	sim.state.kitchen.recipes_utc = {"broth": 1.0}
	sim._event("made", "fire_ring", 1.0)
	var steps := Quests.steps(sim, "f_sandwich")
	check(steps[0].done and not steps[1].done and steps[1].have == 1 and steps[1].need == 3, "what was done is ticked, and the rest is counted: %s" % [steps])
	var task: Dictionary = Tasks.open(sim, main.words).filter(func(t: Dictionary) -> bool: return t.id == "f_sandwich")[0]
	check(task.title == about.need and task.steps.filter(func(t: Dictionary) -> bool: return not t.get("optional", false)).size() == 3, "in mind it has the same name, and nothing that isn't asked for: %s" % [task])
	sim.state.kitchen.recipes_utc = {"broth": 1.0, "ginger_tea": 1.0, "fruit_punch": 1.0}
	check(Favours.is_met(sim, "f_sandwich"), "nothing waits for a step that is only if they like")


## The need of anybody opens nothing and shuts nothing: each step names something real, and what settles it is still what was asked.
func case_the_steps_of_a_need_are_sound() -> void:
	for id: String in Favours.all():
		var f: Dictionary = Favours.all()[id]
		var lost := Favours.is_lost(id)
		if Favours.is_washed(id):  # Whoever it belongs to has told the player themselves.
			continue
		check(f.has("need") != lost and f.has("why") != lost, "%s says whose trouble it is, or that nobody knows yet" % id)
		check(f.has("steps") or f.has("to") or lost, "%s says what it takes" % id)
		for step: Dictionary in f.get("steps", []):
			check(step.words != "" and not step.done.is_empty(), "%s: %s" % [id, step.words])
			check(step.get("card", "") == "" or main.content.objects.has(step.card) or main.content.plants.has(step.card), "%s is about something: %s" % [id, step.get("card", "")])


## Wherever the player has it, the line keeps clear of the satchel, and the list opens from the same side.
func case_at_the_foot_of_the_screen() -> void:
	await home_at("long_sand", func(s: Dictionary) -> void: s.hope = "craft:hammock")
	main.arrivals.know_all()
	main.nipper._rethink()
	take("hope_craft" if not sim.can_make("hammock") else "hope_make")
	main._on_settings("quests_low")
	main.hud.close()
	await wait(2.0)
	var note: GuideNote = main.hud.note
	var tall: float = root.get_viewport().get_visible_rect().size.y
	check(note.low and note.there > 0.9 and note.covers().position.y > tall * 0.6, "it is at the foot of the screen: %s" % note.covers())
	check(not note.covers().intersects(Rect2(main.hud.satchel.position, main.hud.satchel.size)), "beside the satchel")
	main._tap(note.covers().get_center())
	await wait(0.5)
	check(main.crabs.book is HopePage, "a touch on it opens the list")
	check(main.hopes.page.side == Tasks.HOME and main.hopes.page._unrolled == Quests.HOME, "at home, where what they picked is: %s %s" % [main.hopes.page.side, main.hopes.page._unrolled])
	check(main.hopes.page.is_world(Vector2(100, 30)) and not main.hopes.page.is_world(Vector2(100, tall - 60.0)), "and the world is over it")
	check(main.option("quests_low", false), "it is kept")


## A quest from one place that is done at another says so on the line, on its step and on the button, from wherever they are.
func case_a_quest_between_places_says_where_next() -> void:
	await home_at("washing_cove", func(s: Dictionary) -> void:
		for place: String in ["river_mouth", "washing_cove", "grass_shoulder", "long_sand"]:
			s.places[place] = {"spots": [], "visits": 2, "refills_utc": 0.0}
		for who: String in ["bartle", "baker", "mapmaker"]:
			s.people[who] = {"talks": 3})
	sim.state.favours.done.erase("f_bun")
	Favours.ask(sim, "f_bun", main.clock.now())
	main.arrivals.know_all()
	main.nipper._rethink()
	var task: Dictionary = Tasks.open(sim, main.words).filter(func(t: Dictionary) -> bool: return t.id == "f_bun")[0]
	var to := Tasks.leads_to(sim, task)
	check(to.place == "river_mouth" and not to.home and to.who != "", "it leads to River Mouth, for somebody: %s" % to)
	main.hopes.open_at("f_bun")
	await wait(0.6)
	check(page_says(Favours.all().f_bun.need), "whose trouble it is stands at the top")
	var way: Dictionary = main.hopes.page._way(task)
	check(way.answer != "" and way.go.is_valid() or way.says != "", "and it can be gone to, or says why not: %s" % way)
	await picture("between")
	main.crabs.close_book()
	await down()
	await until(func() -> bool: return not main.walker.is_walking() and not main.hud.is_open(), "down")
	way = main.hopes._way_there("river_mouth", task)
	check("river_mouth" in sim.can_go() and way.answer != "" and way.go.is_valid(), "from another beach too: %s" % way)
	check(not main.hopes._way_there("iceberg", task).go.is_valid(), "but not where the crab can't go")
	way.go.call()
	await until(func() -> bool: return main.travel.seated and main.hud.is_open(), "and up on the crab it asks once more", 90.0)


## The list opened from another page takes that one's place. It used to stay under it for good.
func case_a_page_is_never_left_under_another() -> void:
	await home_at("long_sand", func(_s: Dictionary) -> void: pass)
	main.hopes.open_page()
	var first: Control = main.crabs.book
	main.hopes.open_page()
	await wait(0.2)
	check(not is_instance_valid(first) and is_instance_valid(main.crabs.book), "only one is left")
	main.crabs.close_book()


## Whatever is done for today, or comes by itself, is crossed out and lies in the fold at the bottom until there is something to
## do again. One of each kind of quest that can be like that, and then everything else in the list of a home with much in it.
func case_done_for_today_goes_to_the_bottom() -> void:
	await home_at("long_sand", func(s: Dictionary) -> void:
		s.visit.number = 5
		s.steps_seen.append("got")
		s.places["dunes"] = {"spots": [], "visits": 2, "refills_utc": 0.0}
		s.terraces = ["terrace_1", "terrace_2"]
		s.erase("kin"))
	var now: float = main.clock.now()
	var c := Kin._new(sim, "water_dragon", "alone", now, {"met": true, "name": "Pocket", "cared": 1, "pleased": true, "made": {"bowl": true, "nest": true}, "age": "little"})
	await lies("kin_%d" % int(c.uid), true, "somebody small who has had all it wants")
	c.pleased = false
	c.want = "stroke"
	await lies("kin_%d" % int(c.uid), false, "and the next day, when it would like something")
	# An egg that has had today's warm hand.
	sim.state.home.items.append({"id": "clay_nest", "uid": int(sim.state.home.next_uid), "tile": [5, 5], "turn": 0, "from_place": "long_sand", "skin": null, "egg": true, "look": {"rings": Pottery.low(Pottery.lump()), "glaze": "", "bands": []}})
	sim.state.home.next_uid = int(sim.state.home.next_uid) + 1
	Kin.of(sim).egg = {"parent": int(c.uid), "kind": c.kind, "nature": c.nature, "t": now, "days": 0, "day": Crabs.day_of(now), "done": false, "told": true}
	main.home.refresh()
	var egg := "young_%d_0" % int(c.uid)
	await lies(egg, false, "an egg that wants a warm hand")
	check(Young.warm(sim), "a hand on it")
	await lies(egg, true, "an egg that has had one")
	# An animal with all it likes here, before it moves in.
	sim.state.creatures["penguin"] = {"step": "coming", "since_utc": now}
	await lies("animal_penguin", true, "an animal that comes by itself")
	# A sock on the line, before there is another.
	sim.state.home.items.append({"id": "washing_line", "uid": int(sim.state.home.next_uid), "tile": [0, 5], "turn": 0, "from_place": "long_sand", "skin": null})
	Tales.of(sim).merge({"sock": "hung", "sock_visit": int(sim.state.visit.number), "sock_line": int(sim.state.home.next_uid)}, true)
	sim.state.home.next_uid = int(sim.state.home.next_uid) + 1
	main.home.refresh()
	await lies("sock", true, "a sock that nothing has happened to yet")
	sim.state.visit.number = int(sim.state.visit.number) + 1
	await lies("sock", false, "and once it has company")
	# The dunes, with enough planted that only has to grow.
	Revive.set_step(sim, "dunes", 0, now)
	sim.state.revive.dunes.planted = {}
	await lies("dunes", false, "the dunes with nothing planted")
	for i in 6:
		Revive.plant(sim, "dunes", Dunes.PLOTS[i], ["pigface", "beach_glory", "silver_grass"][i % 3], now)
	await lies("dunes", true, "the dunes while it grows")
	main.hopes.page.show_mine()
	await wait(0.6)
	await picture("fold")
	for task: Dictionary in Tasks.all(sim, main.words):
		check(task.done or not task.steps.all(func(s: Dictionary) -> bool: return s.done) or Tasks.rests(task), "nothing with every step done stays among what is to do: %s" % task.id)


## Where one lies in the list, as the player sees it: crossed out in the fold at the end, or among the others.
func lies(id: String, at_the_bottom: bool, what: String) -> void:
	var task: Dictionary = (Tasks.all(sim, main.words).filter(func(t: Dictionary) -> bool: return t.id == id) + [{}])[0]
	check(not task.is_empty() and not task.done, "%s is on the page and isn't over" % what)
	if task.is_empty():
		return
	check(Tasks.rests(task) == at_the_bottom, "%s %s: %s" % [what, "rests" if at_the_bottom else "is to be done", task.steps])
	main.crabs.close_book()
	main.hopes.open_list()
	var page: HopePage = main.hopes.page
	page.side = Tasks.HOME if task.place == Tasks.HOME else HopePage.STORY
	page._folds = {"places": true}
	page._unrolled = ""
	page.show_kinds()
	await wait(0.3)
	check((button(task.title) == null) == at_the_bottom, "%s: %s among what is to do" % [what, "not" if at_the_bottom else "it is"])
	if at_the_bottom:
		page.show_mine()
		await wait(0.3)
		var row := button(task.title)
		check(row != null and row.get_parent().find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == task.title and l.get_theme_color("font_color").a < 0.8 and l.get_child_count() + int(l.draw.get_connections().size()) > 0), "%s is faded and crossed out in the fold" % what)
