extends "res://tests/evening_kit.gd"
## A cup to take away from the penguins' café, and a drink in the hand on any seat.
##   godot --headless --path game -s res://tests/take_away_test.gd


func case_two_at_most() -> void:
	await quiet_home([], [], "river_mouth")
	await go_ashore()
	var c := pastime("cafe")
	c.go_to()
	await until(func() -> bool: return c.on, "they go in", 60.0)
	await wait(1.0)
	var id: String = Cafe.drinks()[0]
	c._open_away()
	await wait(0.3)
	check(main.hud.is_open(), "there is a list to choose from")
	for i in 4:
		c._take_away(id)
	check(Cafe.carried(sim) == Cafe.CARRIES, "two at most: %d" % Cafe.carried(sim))
	main.hud.close()
	c.leave()
	await wait(2.0)
	check(main.cooking.may_sip() and main.cooking.to_drink() == id, "it is in the satchel")


func case_on_a_bench() -> void:
	await quiet_home([], [], "sounding_caves")
	Kitchen.give_bowl(sim, Cafe.drinks()[0])
	await go_ashore()
	var it := pastime("benches")
	var one: Dictionary = it.data.benches.filter(func(b: Dictionary) -> bool: return b.place == "sounding_caves")[0]
	it.sit_on(one)
	await until(func() -> bool: return it.on, "they sit down", 60.0)
	await until(func() -> bool: return main.pastimes._also.visible and main.pastimes._other.get("say", "") == main.words.steps.drink_button, "a drink is offered", 10.0)
	await wait(0.5)
	main.pastimes._other.do.call()
	await wait(1.0)
	check(main.person.sipping and main.person._bowl != null and main.cooking.in_hand() != "", "the cup is in the hand")
	check(Cafe.carried(sim) == 0 and not main.cooking.may_sip(), "and gone from the satchel")
	await wait(10.0)
	check(main.person.sipping and main.person.action == "sit", "it lasts, and they stay where they sit")
	await wait(0.5)
	await picture("cup_on_a_bench")
	it.leave()
	await wait(1.5)
	check(not main.person.sipping and main.person._bowl == null and main.cooking.in_hand() == "", "getting up puts it away")


func case_it_runs_out() -> void:
	await quiet_home([], [], "river_mouth")
	Kitchen.give_bowl(sim, Cafe.drinks()[0])
	await go_ashore()
	main.uses.sit_here(0.0)
	await until(func() -> bool: return main.crab_button._what == "drink_button" and main.crab_button.visible, "offered on the ground too", 10.0)
	main.crab_button.tap()
	await wait(1.0)
	check(main.person.sipping, "they sip")
	main.cooking._cup_left = 0.2
	await wait(1.0)
	check(not main.person.sipping and main.person._bowl == null, "an empty cup is put away")
	check(main.person.action in PersonModel.SITS, "and they still sit")
