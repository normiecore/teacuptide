extends "res://tests/faults.gd"
## With the story switched on, its one question stands at the top of the list, at home and ashore, and the rest is under it.
##   scripts/test.py story_list      With a folder: a picture of each.


func _init() -> void:
	Story.switch(true)


func _in_part(which: int) -> void:
	await home_at("long_sand", func(s: Dictionary) -> void:
		s.visit.number = 9
		s.steps_seen = s.steps_seen.filter(func(what: String) -> bool: return not what.begins_with("told:") and not what.begins_with("story"))
		s.erase("story")
		s.neighbours = {}
		s.favours = {"asked": {}, "done": {}, "told": {}, "visit": 0, "owed": []}
		if "s_teapot" not in s.secrets:
			s.secrets.append("s_teapot")
		if which == 2:
			s.story = {"began": {"0": 0.0, "1": 0.0, "2": GameClock.time()}, "ended": {"0": 0.0, "1": 0.0}})
	await wait(0.5)
	main.arrivals.know_all()


func _list(question: String, name: String) -> void:
	main.hopes.open_page()
	await until(func() -> bool: return main.crabs.book is HopePage, "the list opens", 5.0)
	var book: HopePage = main.crabs.book
	book.side = HopePage.STORY
	book.unroll(Story.task(sim).id)
	book._lay(false)
	await wait(1.0)
	var said := book._list.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	check(not said.is_empty() and question in said[0], "the question comes first: %s" % [said.slice(0, 6)])
	check(said.filter(func(t: String) -> bool: return question in t).size() == 1, "and stands there once")
	await picture(name)
	main.crabs.close_book()
	await wait(0.5)


func case_the_first_part() -> void:
	await _in_part(1)
	check(Story.part(sim) == 1, "a home that has found the teapot is in part 1: %d" % Story.part(sim))
	await _list("Who was the girl with the teapot?", "story_part_1")


func case_the_second_part() -> void:
	await _in_part(2)
	check(Story.part(sim) == 2, "in part 2: %d" % Story.part(sim))
	await _list("Where do you put a crab that's too big for a teapot?", "story_part_2")
