extends "res://tests/faults.gd"
## Who is who, with the story switched on: a small teacup over whoever it is about now and dots over anybody else with news,
## everyday words that take nothing from the player, and The story so far in Books, which tells only what has happened.
##   scripts/test.py story_who      With a folder: a picture of each.


func _init() -> void:
	Story.switch(true)
	var args := OS.get_cmdline_user_args()
	pictures = args[0] if args.size() else ""


func _bare(s: Dictionary) -> void:
	s.visit.number = 9
	s.steps_seen = s.steps_seen.filter(func(what: String) -> bool: return not what.begins_with("told:") and not what.begins_with("story"))
	s.neighbours = {}
	s.people = {}
	s.crab.gifts = 0
	s.favours = {"asked": {}, "done": {}, "told": {}, "visit": 0, "owed": []}


func case_only_what_has_happened() -> void:
	await home_at("long_sand", _bare)
	sim.state.story = {"began": {"0": 0.0, "1": 5.0}, "ended": {"0": 0.0}}
	check(Story.so_far(sim).is_empty(), "nothing has happened, and there is no page: %s" % [Story.so_far(sim)])
	check(not main.satchel.shelf().any(func(b: Array) -> bool: return b[0] == "story"), "nor a tab")
	Named._kept(sim, "marram").told["met"] = 5.0
	var told := Story.so_far(sim)
	check(told.size() == 1 and told[0].people.map(func(o: Dictionary) -> String: return o.id) == ["marram"], "whoever has been met is there: %s" % [told])
	check("as well" in told[0].people[0].stands, "with how things stand")
	check(not "Pocket" in JSON.stringify(told) and not "Nettle" in JSON.stringify(told), "and nothing that is still to come")
	Named._kept(sim, "marram").told["short"] = 6.0
	check("Pocket" in Story.so_far(sim)[0].people[0].stands, "that changes as the story goes on")
	for part: Dictionary in Story.parts():  # Every line of it is a whole sentence, and every picture can be made.
		for page: Dictionary in part.get("pages", []):
			check(page.says.ends_with(".") and page.says.length() < 130, "two short sentences: " + page.says)
			if page.has("shows"):
				check(page.shows.kind == "thing" or Folk.people().has(page.shows.id) or Named.all().has(page.shows.id) or page.shows.id in Residents.LINE, "a picture: %s" % page.shows)
		for who: String in part.get("stands", {}):
			check(who in part.people and part.stands[who][0][0].is_empty(), "%s always has a line" % who)


## A first hour can be told again from it: whoever was met, what was given, and what was in the shell.
func case_the_first_hour() -> void:
	await home_at("long_sand", _bare)
	sim.state.story = {"began": {"0": 0.0}, "ended": {}}
	sim.state.crab.gifts = 1
	for who: String in ["pim", "tuck"]:
		Named._kept(sim, who).told["met"] = 5.0
	for what: String in ["tall_shell", "shell_moon"]:
		sim.mark_seen(what)
	var says: String = "\n".join(Story.so_far(sim)[0].pages.map(func(p: Dictionary) -> String: return p.says))
	check("Pim" in says and "something you had grown" in says and "moon was asleep" in says and not "Somebody lives in there" in says, "the four, the present and the moon are in it: " + says)


func case_the_page() -> void:
	await home_at("long_sand", _bare)
	sim.state.story = {"began": {"0": 0.0, "1": 5.0, "2": 9.0}, "ended": {"0": 0.0, "1": 8.0}}
	sim.state.steps_seen.append_array(["told:hut", "story:button", "story:waved"])
	for id: String in ["marram:met", "marram:short", "nettle:met", "nettle:hand", "button:met"]:
		Named._kept(sim, id.get_slice(":", 0)).told[id.get_slice(":", 1)] = 5.0
	sim.state.people["olive"] = {"talks": 1}
	await wait(0.5)
	main.satchel.open_shelf("story")
	await wait(2.5)
	check(main.crabs.book is StoryBook, "it opens")
	await picture("story_so_far")
	var said: Array = main.crabs.book.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	check(said.any(func(t: String) -> bool: return "no bigger than a button" in t) and "Marram" in said and "Olive" in said, "from the start, with the people: %s" % [said])
	await press_row("Marram")
	await wait(1.0)
	await picture("story_so_far_marram")
	await press("Back")
	await wait(1.0)
	check(main.crabs.book.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return "no bigger than a button" in l.text), "and back again")
	var again: Array = main.crabs.book.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.get_meta("scene", "") == "somebody_waves")
	check(again.size() == 1, "a scene can be watched again")
	main.crabs.book._slides.scroll_vertical = 60
	var before: String = JSON.stringify(sim.state)
	again[0].pressed.emit()
	await wait(1.5)
	check(main.scene_view.is_on() and main.scene_view.now.id == "somebody_waves" and main.crabs.book == null, "it is shown")
	main.scene_view.skip()
	await until(func() -> bool: return main.crabs.book is StoryBook, "and the book is back", 10.0)
	await wait(0.5)
	check(main.crabs.book._slides.scroll_vertical == 60, "where it was: %d" % main.crabs.book._slides.scroll_vertical)
	check(JSON.parse_string(before).steps_seen == JSON.parse_string(JSON.stringify(sim.state)).steps_seen, "nothing at home has changed")
	main.crabs.close_book()
	await wait(0.5)


func press_row(name: String) -> void:
	for b: Node in main.crabs.book.find_children("*", "Button", true, false):
		if b.get_meta("says", "") == name:
			b.pressed.emit()
			return
	check(false, "no row for " + name)


func case_cups_and_dots() -> void:
	await home_at("washing_cove", func(s: Dictionary) -> void:
		_bare(s)
		s.story = {"began": {"0": 0.0, "1": 0.0, "2": 0.0, "3": 0.0, "4": 0.0, "5": 9.0}, "ended": {"0": 0.0, "1": 0.0, "2": 0.0, "3": 0.0, "4": 0.0}})
	await down()
	main.arrivals.know_all()
	var nell: Node3D = main.shore.people.nell
	main.person.position = nell.position + Vector3(0.6, 0, 1.6)
	await until(func() -> bool: return main.beckon._here.any(func(e: Dictionary) -> bool: return e.who == "nell"), "she has something to say", 12.0)
	check(main.beckon._here.all(func(e: Dictionary) -> bool: return e.main == (e.get("who", "") in ["bartle", "nell"])), "a teacup over those two and nobody else: %s" % [main.beckon._here.map(func(e: Dictionary) -> Array: return [e.get("who"), e.main])])
	await wait(1.0)
	await picture("cup_over_nell")


func case_everyday_words() -> void:
	await home_at("washing_cove", func(s: Dictionary) -> void:
		_bare(s)
		s.story = {"began": {"0": 0.0, "1": 9.0}, "ended": {"0": 0.0}})
	await down()
	main.arrivals.know_all()
	sim.state.people["nell"] = {"talks": 3}
	var nell: Node3D = main.shore.people.nell
	main.person.position = nell.position + Vector3(0.6, 0, 1.6)
	await wait(0.5)
	for i in 12:  # Past whatever she has to tell, which isn't what this is about.
		var what := Folk.next(sim, "nell", "beach")
		if what.kind not in main.islanders.NEWS:
			break
		Folk.heard(sim, "olive", what, main.clock.now())
	var kind: String = Folk.next(sim, "nell", "beach").kind
	check(kind not in main.islanders.NEWS, "only company now: " + kind)
	var shot: String = main.view.shot
	main.islanders.talk("nell")
	await wait(1.0)
	check(main.hud.toast_text() != "" and not main.hud.is_open(), "she says something, and nothing has to be closed")
	check(not main.close.has_view() and main.view.shot == shot, "the view stays")
	await picture("everyday_words")
	await until(func() -> bool: return main.hud.toast_text() == "", "it goes by itself", 20.0)
