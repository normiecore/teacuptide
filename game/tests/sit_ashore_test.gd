extends "res://tests/faults.gd"
## Sitting down on the sand with something set out (play/sit_ashore.gd): a person comes too, and goes back to where they
## were. Nothing is lost when the game is put away in the middle of it.
##   scripts/test.py sit_ashore


func _init() -> void:
	Story.switch(false)  # The old beginning. With the story: story_hour_test.gd and story_test.gd.


func case_a_person_sits_down_too() -> void:
	await _with_bartle(false)
	await _with_bartle(true)


func _with_bartle(has_news: bool) -> void:
	await home_at("river_mouth", func(s: Dictionary) -> void:
		s.visit.number = 31
		s.choices.c_lamp = "dark"
		s.people.bartle = {"talks": 9}
		s.creatures = {})
	if not has_news:  # He has asked for something this visit already, and told everything else.
		Favours.of(sim).visit = int(sim.state.visit.number)
		for id: String in Folk.moments().keys().filter(func(one: String) -> bool: return one != Folk.about("bartle").home):
			Favours.of(sim).told[id] = main.clock.now()
		for id: String in Folk.rides():  # Nor does he ask to come along: that was asked today too.
			Folk.of(sim).today[id] = 1
	await down()
	var there: PersonModel = main.shore.people.get("bartle")
	check(there != null, "Bartle is on his beach")
	if there == null:
		return
	var was := there.position
	var close := Vector2i.MAX  # As near to him as anybody can stand with room to sit down.
	var from: Vector2i = main.shore.spot("bartle")
	for r in range(2, 6):
		for way: Vector2i in [Vector2i(0, r), Vector2i(r, 0), Vector2i(-r, 0), Vector2i(0, -r), Vector2i(r, r), Vector2i(-r, r)]:
			if close == Vector2i.MAX and main.shore.can_walk(from + way):
				close = from + way
	main.walker.enter(close, main.shore.at, main.shore.can_walk)
	await wait(0.3)
	var sits := SitAshore.of(main)
	var ended := [0]
	check(Folk.has_news(sim, "bartle", Folk.usual_place(sim, "bartle")) == has_news, "news: %s" % has_news)
	sits.begin(Node3D.new(), {"joined": "{name} came"}, func() -> void: ended[0] += 1)
	check(sits.on, "there is room to sit down")
	if has_news:
		await wait(6.0)
		check(sits.guest == "" and there.position.is_equal_approx(was), "with news he stays where he is")
	else:
		await until(func() -> bool: return sits.guest != "", "he comes", 25.0)
		await wait(0.6)
		check(there.position.distance_to(was) > 0.3 and there.action == "floor", "and sits down on the sand: " + there.action)
		sits.guest_sips()
		sits.talk()
		await picture("person")
	sits.back()
	await wait(1.0)
	check(ended[0] == 1 and not sits.on, "it ends once")
	await until(func() -> bool: return there.position.distance_to(was) < 0.05, "he goes back to where he was", 25.0)
	check(there.action == "", "and stands: " + there.action)


func case_put_away_in_the_middle() -> void:
	await home_at("long_sand", func(s: Dictionary) -> void: s.creatures = {})
	await down()
	var box := {"id": "tea_box", "from_place": "long_sand", "skin": null, "look": {"blend": "ginger"}, "parts": []}
	sim.state.bag.stored_items.append(box)
	main.furniture.sets.boxes.ashore(box)
	check(SitAshore.of(main).on, "they sit down")
	await wait(1.0)
	await put_away(3.0)
	await wait(1.5)
	check(sim.stored_count("tea_box") == 1, "the box is still in the satchel")
	SitAshore.of(main).back()
	await wait(1.0)
	check(not SitAshore.of(main).on, "and nobody is stuck on the sand")


func case_the_crab_walks_on() -> void:
	await home_at("long_sand", func(s: Dictionary) -> void: s.creatures = {})
	await down()
	var ended := [0]
	SitAshore.of(main).begin(Node3D.new(), {}, func() -> void: ended[0] += 1)
	await wait(1.0)
	main.ashore.leave_now()
	await wait(2.0)
	check(ended[0] == 1 and not SitAshore.of(main).on and main.mode != main.Mode.PASTIME, "it is over, once")
