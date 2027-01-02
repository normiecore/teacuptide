extends "res://tests/faults.gd"
## The counts of how far people get: nothing is sent before a yes, a no throws everything away, and a message holds three things
## and no more.
##   scripts/test.py counts

const AT := "user://counts_test.json"


func begin() -> void:
	Counts.asks = true
	ReportPost.counts_to = "http://127.0.0.1:9/count"  # Nobody is there.
	main.counts.file = AT
	main.counts.data = {"answer": "", "homes": {}, "waiting": []}


func case_only_homes_from_now_on_count_first_times() -> void:
	begin()
	await open_home(Homes.full(main.content))
	main.counts.look()
	check(main.counts.data.waiting.is_empty(), "a home from before says nothing: %s" % [main.counts.data.waiting])
	main.counts.visit("visit_met")
	check(main.counts.data.waiting == ["visit_met"], "but a visit counts, and not as a first one: %s" % [main.counts.data.waiting])


func case_first_times_wait_for_a_yes() -> void:
	begin()
	await open_home()
	main.counts.data.homes = {}
	main.counts.look()
	check(main.counts.data.waiting.is_empty(), "a new home has done nothing yet: %s" % [main.counts.data.waiting])
	sim.mark_seen("picked")
	sim.mark_seen("made")
	main.counts.look()
	main.counts.look()
	check(main.counts.data.waiting == ["picked", "made"], "each once: %s" % [main.counts.data.waiting])
	check(main.counts._post._ask == null, "nothing is sent before a yes")
	var here: Dictionary = main.counts.data.homes[sim.state.save_id]
	here.day = "2026-01-01"
	main.counts.look()
	check(main.counts.data.waiting[-1] == "day_2", "a second day")
	main.counts.visit("visit_met")
	check(main.counts.data.waiting.slice(-2) == ["visit_met", "visit"], "a visit, and the first")
	main.counts.visit("somebody's name")
	check("somebody's name" not in main.counts.data.waiting, "nothing else can get in")
	main.counts.answer(false)
	check(main.counts.data.waiting.is_empty() and not main.counts.data.homes[sim.state.save_id].new, "a no throws it all away")
	main.counts.visit("visit_met")
	check(main.counts.data.waiting.is_empty(), "and nothing is kept after it")


func case_it_asks_once_on_the_first_beach() -> void:
	begin()
	await home_at("long_sand", func(s: Dictionary) -> void: s.visit.number = 2)
	main.hud.close()
	var asked := func() -> bool: return buttons().any(func(b: Button) -> bool: return b.text == main.words.counts.no)
	await until(asked, "it asks the second time the game is opened", 60.0)
	var yes := button(main.words.counts.yes)
	var no := button(main.words.counts.no)
	check(yes.size.is_equal_approx(no.size), "both answers are as large")
	await picture("counts_ask")
	await press(main.words.counts.read)
	await wait(0.5)
	check("seventh or thirtieth day" in Privacy.about_counts(), "the words are the policy's")
	await picture("counts_words")
	await press(main.words.counts.back)
	await wait(0.5)
	await press(main.words.counts.yes)
	check(main.counts.is_counting() and not main.hud.is_open(), "a yes is kept, and the page goes")
	main.counts.data = {"answer": "", "homes": {}, "waiting": []}
	main.counts.read()
	check(main.counts.is_counting(), "also the next time")
	main.choices.open_testing()
	await wait(0.5)
	await picture("counts_settings")
	main.hud.close()
	DirAccess.remove_absolute(AT)
	Counts.asks = false
