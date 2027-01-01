extends "res://tests/faults.gd"
## When Nipper may speak without being asked. The rule is at the top of play/nipper.gd: a thing is explained once in a home,
## he never says more than a few things in a row, and small news waits until he is touched. Anything new that he is given
## to say has to go through later() or sometime() there. tests/talk_count.gd counts how it comes out in real play.
##   scripts/test.py nipper_talk

var _heard: Array[String] = []
var _left := 0.0


func _hear() -> void:
	var left: float = main.hud._said_left
	if left > maxf(_left, 0.0) + 0.1 and main.hud._who.text == "Nipper":
		_heard.append(main.hud._said.text)
	_left = left


## What he says by himself in so many seconds.
func hear(seconds: float) -> Array[String]:
	_heard = []
	_left = main.hud._said_left
	process_frame.connect(_hear)
	main.travel.untouched = 5.0
	await wait(seconds)
	process_frame.disconnect(_hear)
	return _heard


## A home somebody has come back to a few times, with nothing said in it yet that is waiting.
func known_home(edit := Callable()) -> Nipper:
	await home_at("long_sand", func(s: Dictionary) -> void:
		s.visit.number = 8
		s.steps_seen.append_array(["rested", "asked_you"])  # Said once ever, and not what these are about.
		for spot: Dictionary in s.places.long_sand.spots:
			spot.taken = false
		if edit.is_valid():
			edit.call(s))
	await wait(1.0)
	var nipper: Nipper = main.nipper
	nipper._queue.clear()
	nipper._small_news.clear()
	nipper._only_at.clear()
	nipper._own.clear()
	main.arrivals.know_all()
	main.hud.hush()
	return nipper


func case_an_idea_is_explained_once_in_a_home() -> void:
	var nipper := await known_home()
	check(nipper._was_told(nipper._name_of(nipper.idea)), "what an older home had to do counts as heard: %s" % nipper.idea.id)
	sim.state.sayings.erase("told " + nipper._name_of(nipper.idea))
	if nipper.idea.id in Nipper.SILENT:
		nipper.idea = {"id": "lift", "at": "", "have": 0, "need": 0, "words": {}}
		sim.state.sayings.erase("told lift")
	var id: String = nipper.idea.id
	nipper._told = 0
	nipper._own_ends = -INF
	var said := await hear(20.0)
	check(said.size() <= 2, "one thing, or two with something that has just happened: %s" % [said])
	check(sim.state.sayings.has("told " + id) or nipper.idea.id != id, "%s has been explained" % id)
	var first := said.duplicate()
	nipper._told = 0
	nipper._own_ends = -INF
	said = await hear(20.0)
	check(not said.any(func(line: String) -> bool: return line in first), "and not again: %s" % [said])


func case_he_never_says_more_than_a_few_things_in_a_row() -> void:
	Story.switch(false)  # With it a touch on him asks what the story wants to know first.
	var nipper := await known_home()
	for i in 7:
		nipper.later("Remark number %d." % i)
	var said := await hear(100.0)
	check(said.size() == Nipper.MOST, "%d things, and then he keeps quiet: %s" % [Nipper.MOST, said])
	check(nipper.has_news(), "the rest waits")
	var left := nipper._small_news.size()
	check(left == 7 - Nipper.MOST, "all of it: %s" % [nipper._small_news])
	main.quiet.wake()
	main.hud.hushed = false
	nipper.ask()
	check(main.hud.toast_text() == "Remark number %d." % Nipper.MOST, "and is told when he is touched: %s" % main.hud.toast_text())
	check(nipper._small_news.size() == left - 1, "one at a time")


func case_small_news_waits_for_a_touch() -> void:
	Story.switch(false)  # The same.
	var nipper := await known_home()
	nipper.sometime("Somebody found a stone.")
	var said := await hear(60.0)
	check("Somebody found a stone." not in said, "he doesn't bring it up: %s" % [said])
	main.beckon._look_round()
	check(main.beckon.asks.any(func(ask: Callable) -> bool: return ask.call().any(func(who: Dictionary) -> bool: return who.node == nipper.body and who.new)), "but he has dots")
	main.quiet.wake()
	main.nipper._place(main.free_tile_near(Vector2i(3, 4)))
	await wait(1.0)
	var at := Vector2.INF
	for who: Dictionary in main.beckon._here:
		if who.node == nipper.body:
			at = main.beckon._spot(who)
	check(at != Vector2.INF and at.distance_to(on_screen(nipper.head())) < 90.0, "just over his head: %s, he is at %s" % [at, on_screen(nipper.head())])
	main.quiet.wake()
	main.hud.hushed = false
	nipper.ask()
	check(main.hud.toast_text() == "Somebody found a stone.", "and says so when asked")
	check("Somebody found a stone." not in nipper._small_news, "once")


## What a touch on the line did can be seen. The first time he says how as well.
func case_the_line_that_sets_off_needs_no_words() -> void:
	var nipper := await known_home()
	main.ashore.go_down()
	await until(func() -> bool: return main.mode == main.Mode.SHORE and not main.walker.is_walking(), "down they go", 60.0)
	nipper._rethink()
	var at: int = nipper._all.find_custom(func(i: Dictionary) -> bool: return i.at == "pickup")
	check(at >= 0, "there is something to pick up")
	if at < 0:
		return
	var key := nipper._key(nipper._all[at])
	nipper.knows(nipper._name_of(nipper._all[at]))
	main.hud.hush()
	nipper.choose(key)
	check(main.walker.is_walking(), "off they go")
	check(main.hud.toast_text() == "", "without a word: %s" % main.hud.toast_text())


func case_back_the_same_day_is_a_wave() -> void:
	await known_home()
	await put_away(5.0)
	main._tick_in = 0.0
	var said := await hear(8.0)
	check(not said.any(func(l: String) -> bool: return "back" in l or "There you are" in l), "no hello after five hours: %s" % [said])
