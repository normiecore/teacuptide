extends "res://tests/evening_kit.gd"
## The penguins' cafe at River Mouth: going in, the menu, being served, what the regulars tell, and the recipes.
##   godot --headless --path game -s res://tests/cafe_test.gd


func cafe() -> Pastime:
	return pastime("cafe")


func case_the_rules() -> void:
	await quiet_home([], [], "river_mouth")
	var now: float = main.clock.now()
	for id: String in Cafe.drinks():
		check(not Kitchen.about(id).is_empty() and Kitchen.about(id).good == "drink", "%s is a drink that can be made at home" % id)
	var slate := {}
	for day in 366:
		slate[Cafe.special(Time.get_unix_time_from_datetime_string("2027-01-01T12:00:00") + day * 86400.0)] = true
	check(slate.size() == 4, "each season has its own: %s" % [slate.keys()])
	check(Cafe.special(Time.get_unix_time_from_datetime_string("2027-01-15T12:00:00")) == "cafe_summer", "January is summer here")
	check(Cafe.special(Time.get_unix_time_from_datetime_string("2027-07-15T12:00:00")) == "cafe_winter", "and July is winter")
	check(Cafe.regulars(sim, now).is_empty() or Cafe.regulars(sim, now).all(func(w: String) -> bool: return Folk.is_known(sim, w)), "nobody is in whom the player has not met")
	for who in ["postie", "holiday", "ines"]:
		sim.state.people[who] = {"talks": 2}
	var in_ := Cafe.regulars(sim, now)
	check(in_.size() == 2 and in_ == Cafe.regulars(sim, now), "two are in, and stay: %s" % [in_])
	check("bartle" not in in_, "nobody is in two places")
	# A tip, and what it leads to.
	var drink := "cafe_cold_brew"
	check(Cafe.says(sim, "postie", now, 0) == Cafe.data.regulars.postie.tip, "the postie says what to have")
	check(not Cafe.had(sim, drink, now, false), "one cup teaches nothing")
	check(Cafe.says(sim, "postie", now, 0) == Cafe.data.regulars.postie.pleased, "and has heard that it was tried")
	check(Cafe.says(sim, "postie", now, 0) in Cafe.data.regulars.postie.says, "once")
	check(not Cafe.had(sim, drink, now, false) and Cafe.had(sim, drink, now, false), "after the third cup it is written out")
	check(sim.state.kitchen.recipes_utc.has(drink) and not Cafe.had(sim, drink, now, false), "once")
	check(Cafe.had(sim, "cafe_matcha", now, true), "with a friend at the table the first is enough")
	check(not Cafe.had(sim, "nonsense", now, true), "only what is on the menu")
	# A damaged home.
	for bad: Variant in [null, 3, "x", [], {"had": 4, "tip": "x", "tried": 7}, {"had": {"cafe_matcha": "many"}, "tip": {"who": 3, "drink": []}}]:
		sim.state.quiet.cafe = bad
		Mend.home(sim.state, sim.content, now)
		for who: String in Cafe.data.regulars:
			check(Cafe.says(sim, who, now, 0) != "", "somebody speaks all the same")
		check(Cafe.cups(sim, "cafe_matcha") == 0, "%s is no cup" % [bad])
		Cafe.had(sim, "cafe_matcha", now, false)
		check(Cafe.cups(sim, "cafe_matcha") == 1, "and it can be had after %s" % [bad])
	sim.state.quiet.erase("cafe")
	sim.state.kitchen.recipes_utc = {}


func case_a_cup_by_the_window() -> void:
	await quiet_home([], [], "river_mouth")
	await go_ashore()
	for who in ["postie", "holiday", "ines"]:
		sim.state.people[who] = {"talks": 2}
	var at: Vector2 = main.view.unproject_position(cafe().to_see())
	check(cafe().gap_ashore(at) < 20.0, "the door can be touched")
	check(main.shore.can_walk(CafeModels.BY_DOOR), "there is somewhere to stand before it")
	cafe().go_to()
	await until(func() -> bool: return cafe().on, "they go in")
	check(main.person.visible == false, "and see it with their own eyes")
	await until(func() -> bool: return cafe().next_step().get("say", "") == Cafe.data.words.see, "the menu is there to ask for")
	check(cafe()._people.size() == 2, "two regulars are in")
	cafe().next_step().do.call()
	await wait(0.5)
	check(main.hud.is_open(), "the menu opens")
	cafe()._order("cafe_matcha")
	await until(func() -> bool: return cafe().seat == 0, "they sit down by the window")
	check(cafe().next_step().is_empty(), "nothing is asked while Keith is on his way")
	await until(func() -> bool: return cafe()._served, "the cup is set down")
	check(cafe().also().get("say", "") == TableGames.data.words.play, "alone there is nobody to clink with, but something to play")
	for i in cafe().SIPS:
		await until(func() -> bool: return cafe().next_step().get("say", "") == Cafe.data.words.sip, "sip %d" % i)
		cafe().next_step().do.call()
	await until(func() -> bool: return cafe().drink == "", "the cup is empty")
	check(Cafe.cups(sim, "cafe_matcha") == 1, "and counted")
	check(cafe()._cups.is_empty(), "and taken away")
	await until(func() -> bool: return cafe().next_step().get("say", "") == Cafe.data.words.see, "another can be had")
	cafe()._touch_regular(cafe()._people.keys()[0])
	await wait(0.5)
	check(main.hud.toast_text() != "", "a regular answers")
	cafe()._look_to.x = 9.0


func case_out_half_way() -> void:
	await quiet_home([], [], "river_mouth")
	await go_ashore()
	cafe().start()
	await wait(1.0)
	cafe()._order("cafe_coffee")
	await wait(3.0)  # Out while Keith is half way.
	cafe().back()
	await until(func() -> bool: return not cafe().on and main.mode == main.Mode.SHORE, "they are out on the beach again")
	check(main.person.visible and main.shore.can_walk(main.walker.tile), "on their feet")
	await wait(0.5)
	check(not is_instance_valid(cafe()._root), "and nothing of the room is left")
	cafe().start()
	await wait(0.5)
	cafe()._order("cafe_coffee")
	cafe().leave()  # At once, as when a call comes.
	await wait(4.0)
	check(not cafe().on and not is_instance_valid(cafe()._root) and cafe().seat == -1, "nothing that was under way goes on")


## Every chair, with its back and its feet, stands clear of the walls, of the sill and of the other chairs.
func case_no_chair_is_in_a_wall() -> void:
	var box := FurnitureModels.whole("dining_chair").get_aabb()
	var all: Array = CafeModels.CHAIRS.map(func(c: Array) -> Array: return [CafeModels.TABLE + (c[0] as Vector3), c[1]]) + CafeModels.OTHERS.map(func(c: Array) -> Array: return [CafeModels.FAR + (c[0] as Vector3), c[1]])
	var grounds: Array = []
	for c: Array in all:
		var around := Transform3D(Basis(Vector3.UP, c[1]), c[0]) * box
		check(around.position.x > -CafeModels.SILL and around.end.x < CafeModels.SILL, "the chair at %s is clear of the walls: %s" % [c[0], around])
		check(absf(around.position.z) < CafeModels.D and around.end.z < CafeModels.D, "and of the ends")
		for other: AABB in grounds:
			check(not around.grow(-0.06).intersects(other), "and not in another: %s and %s" % [around, other])
		grounds.append(around)
