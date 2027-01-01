extends "res://tests/faults.gd"
## Talking to the animals with a name: news and the small bubble, something sad that can wait, a question, small talk, and
## somebody who won't talk yet. With made-up animals, so that the real ones can change.
## scripts/test.py neighbours

const MADE_UP := {
	"test_one": {"name": "One", "chapters": [
		{"id": "met", "says": ["Hello.", "test_two: Mine.", "test_away: Over here."]},
		{"id": "sad", "nights": 0, "tender": "~ They look at the sea.", "says": ["It was long ago."], "choice": {"id": "stay", "ask": "Stay?", "options": [{"id": "yes", "label": "Yes", "says": ["Good."]}, {"id": "no", "label": "No"}]}}],
		"lines": ["A dry day.", "A wet day."]},
	"test_two": {"name": "Two", "before": ["~ They turn away.", "~ They look at a stone."], "chapters": [{"id": "met", "after": [{"seen": "never_in_a_test"}], "says": ["Fine."]}]},
	"test_away": {"name": "Away", "chapters": []},
}


func ready_home() -> Array:
	Named.all().merge(MADE_UP.duplicate(true), true)
	await open_home(Homes.full(main.content))
	main.light_override = "day"
	main.nipper._queue.clear()
	await wait(1.0)
	while main.hud.is_open():
		main.hud.close()
		await wait(0.3)
	main.hud.hush()
	var pals: Array = main.crabs.at_home.pals
	var here := {"test_one": pals[0].node, "test_two": pals[1].node}
	main.neighbours.cast.assign([func(id: String) -> Node3D: return here[id] if is_instance_valid(here.get(id)) else null])
	return [here.test_one, here.test_two]


func on() -> void:
	await wait(0.35)
	await tap_at(Vector2(200, 800))
	await wait(0.15)


func press(label: String) -> void:
	await wait(0.4)
	for b: Button in main.hud._root.find_children("*", "Button", true, false):
		if b.text == label and b.is_visible_in_tree():
			b.pressed.emit()
			await wait(0.2)
			return
	check(false, "there is a button '%s'" % label)


func news(id: String) -> bool:
	return Named.manner(sim, id, main.clock.now()) == "news"


func case_a_story_from_start_to_small_talk() -> void:
	Story.switch(false)  # With it small talk is said in passing, and another day is soon.
	var who: Node3D = (await ready_home())[0]
	check(news("test_one") and main.neighbours.about().any(func(e: Dictionary) -> bool: return e.node == who and e.new), "One has news")
	main.neighbours.talk("test_one", who)
	await wait(0.2)
	check(main.hud.toast_text().contains("Hello."), "One says hello")
	check(main.neighbours.talking_to == "test_one", "One stays")
	await on()
	check(main.hud.toast_text().contains("Mine.") and main.close._speaks != who, "Two chimes in")
	await on()
	check(main.hud.toast_text().contains("Over here.") and main.hud._sheet.told, "somebody out of sight is only heard")
	check(not Named.is_met(sim, "test_one"), "it counts once all of it was heard")
	await on()
	await wait(1.0)
	check(Named.is_met(sim, "test_one") and not main.close.is_on() and main.neighbours.talking_to == "", "it is over")

	main.neighbours.talk("test_one", who)
	await wait(0.2)
	check(main.hud.toast_text().contains("look at the sea"), "the sad thing is announced")
	await on()
	await press("Another day")
	await wait(1.0)
	check(news("test_one") and not main.close.is_on(), "another day leaves it as it was")
	check(main.neighbours.manner("test_one") == "talks", "and until then One only talks as usual")
	var in_mind := {"id": "news_test_one", "pin": "", "note": "", "place": "long_sand", "steps": []}
	check(main.hopes.way_to(in_mind).says == main.words.mind.named.later, "the page In mind remembers that as well")
	main.neighbours.talk("test_one", who)
	await wait(0.2)
	check(not main.hud.toast_text().contains("look at the sea"), "without asking again")
	await on()
	await wait(1.0)
	main.neighbours._another_day.test_one -= 86400.0
	check(main.hopes.way_to(in_mind).says != main.words.mind.named.later, "for that day only")
	main.neighbours.talk("test_one", who)
	await on()
	await press("Go on")
	check(main.hud.toast_text().contains("long ago"), "then it is told")
	await on()
	check(news("test_one"), "it waits for the answer")
	await press("Yes")
	check(Named.chosen(sim, "test_one", "stay") == "yes" and main.hud.toast_text().contains("Good."), "the answer is kept and answered")
	await on()
	await wait(1.0)
	check(not main.close.is_on() and not news("test_one"), "no more news")

	main.neighbours.talk("test_one", who)
	await wait(0.2)
	var first: String = main.hud.toast_text()
	await wait(0.4)
	main.hud.touched_at = main.close._on_screen(who.global_position)  # Now, because the view was still on its way to them.
	main.hud._outside.call()
	await wait(0.2)
	check(main.hud.has_bubble() and main.hud.toast_text() != first, "touched again, One says something else")


func case_somebody_who_wont_talk_yet() -> void:
	var who: Node3D = (await ready_home())[1]
	check(not main.neighbours.about().any(func(e: Dictionary) -> bool: return e.node == who and e.new), "no small bubble over Two")
	check(main.neighbours.talk("test_two", who), "Two notices")
	await wait(0.2)
	var first: String = main.hud.toast_text()
	check(first.contains("turn away") and main.hud._sheet.told, "Two turns away, without a tail")
	await on()
	await wait(1.0)
	main.neighbours.talk("test_two", who)
	await wait(0.2)
	check(main.hud.toast_text() != first and not Named.is_met(sim, "test_two"), "and does something else the next time")


## Somebody who can be seen to be hurt has no small talk while they wait. They ask again.
func case_put_off_with_something_to_see() -> void:
	var who: Node3D = (await ready_home())[0]
	Named._kept(sim, "test_one").told.met = main.clock.now() - 86400.0
	Named.about("test_one").chapters[1].scene = true
	for i in 2:
		main.neighbours.talk("test_one", who)
		await wait(0.2)
		check(main.hud.toast_text().contains("look at the sea"), "asked %d times, it is the same question" % (i + 1))
		await on()
		await press("Another day")
		await wait(1.0)
	check(main.neighbours.manner("test_one") == "talks", "but nobody is beckoned over for it")
	sim.state.save_id = "another"
	check(main.neighbours.manner("test_one") == "news", "in another home nobody has been asked to wait")
