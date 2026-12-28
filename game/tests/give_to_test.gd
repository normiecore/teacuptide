extends "res://tests/faults_nextstep_test.gd"
## Give, for something picked: with animals or small crabs about it asks who should have it, in the garden and in a house. With
## nobody else there the giant crab gets it at once.
##   scripts/test.py give_to


func _init() -> void:
	if OS.get_environment("ONLY") == "":
		OS.set_environment("ONLY", ",".join(["who_it_is_for", "one_that_does_not_eat_it", "in_a_house", "nobody_else"]))


## A small quokka who would like something to eat, a dragon that has settled and one small crab.
func company() -> void:
	sim.state.kin = {"mine": [], "next_uid": 1, "news": [], "came": true}
	var c := Kin.arrive(sim, main.clock.now())
	c.merge({"met": true, "name": "Pocket", "age": "young", "cared": 8, "shared": 8, "made": {"bowl": {}, "nest": {}}, "want": "food", "favourite": "banana"}, true)
	sim.state.creatures["water_dragon"] = {"step": "settled", "since_utc": main.clock.now() - 90000.0, "home_uid": null}
	Kin.step(sim, main.clock.now())
	c.merge({"want": "food", "pleased": false, "done": false}, true)
	sim.crabs.data.mine = Homes.full(main.content).crabs.mine.filter(func(k: Dictionary) -> bool: return k.out).slice(0, 1)
	main.home.refresh()
	main.home.show_animals()
	main.kin.begin()
	main.crabs._show_home()
	main.light_override = "day"
	main.ideas_on = false
	await wait(2.0)


func pocket() -> Dictionary:
	return Kin.about(sim)[0]


func who() -> Array:
	return cloth().things.map(func(t: Dictionary) -> String: return t.name)


func left(id: String) -> int:
	return int(sim.state.bag.gifts.get(id, 0))


func pick_who(name: String) -> void:
	var at: int = who().find(name)
	check(at >= 0, "%s is on the tray (%s)" % [name, who()])
	if at >= 0:
		cloth().slide = clampf(cloth().slide + cloth().middle_of(at).x - 195.0, 0.0, cloth().widest())
		await wait(0.3)
		await tap_at(cloth().middle_of(at))


func ask(id: String) -> void:
	await satchel()
	await choose("gift", id)
	check(says() == "Give it", "the button asks: " + says())
	await tap_act()
	await wait(1.0)
	check(cloth().open and main.satchel.mode == GiveTo.MODE, "it asks who for")


func case_who_it_is_for() -> void:
	await quiet_home([["flat_stone", 3, 3]])
	await company()
	sim.state.bag.gifts = {"lilly_pilly": 3}
	await ask("lilly_pilly")
	check(who().size() == 4 and who()[0] == "Pocket" and "Biscuit" in who(), "whoever is hungry first, then the rest: %s" % [who()])
	if OS.get_cmdline_user_args().size() > 0:
		await wait(3.0)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0] + "/giving.png")
	await pick_who("Pocket")
	await until(func() -> bool: return left("lilly_pilly") == 2, "Pocket is given it", 20.0)
	check(pocket().done, "and that was a kindness")
	for name: String in who_else():
		await wait(5.0)
		main.hud.hush()
		var had := left("lilly_pilly")
		await ask("lilly_pilly")
		await pick_who(name)
		await until(func() -> bool: return left("lilly_pilly") == had - 1, "%s is given it" % name, 20.0)


func who_else() -> Array:
	return ["Biscuit", Sayings.capital(main.crabs.rules.name_of(sim.crabs.data.mine[0]))]


func case_one_that_does_not_eat_it() -> void:
	await quiet_home([], [])
	await company()
	sim.state.bag.gifts = {"coconut": 1, "banana": 1}
	await ask("coconut")
	check("Pocket" in who(), "whoever is hungry is there, even so: %s" % [who()])
	await pick_who("Pocket")
	await wait(0.5)
	check(left("coconut") == 1 and "Pocket" in main.hud.toast_text(), "it says so, and it is kept: " + main.hud.toast_text())
	check(cloth().open, "and somebody else can be chosen")
	check(cloth().things.all(func(t: Dictionary) -> bool: return "favourite" not in str(t)), "nothing tells what anybody loves best")


func case_in_a_house() -> void:
	await quiet_home([["cottage", 1, 1]])
	await company()
	main.stories.go_in(thing("cottage"))
	await until(func() -> bool: return main.rooms.on() and main.mode == main.Mode.HOME and main._page <= 0.05, "into the cottage", 40.0)
	sim.state.bag.gifts = {"lilly_pilly": 2}
	await until(func() -> bool:
		main.housemates._next = 0.0
		return main.satchel.giving._animals().size() + main.satchel.giving._crabs().size() > 1, "somebody comes in", 60.0)
	await wait(6.0)
	await ask("lilly_pilly")
	check("Biscuit" not in who() and not who().is_empty(), "only those who are in here: %s" % [who()])
	await pick_who(who()[0])
	await until(func() -> bool: return left("lilly_pilly") == 1, "it is given", 20.0)
	await wait(4.0)
	main.rooms.leave()
	await until(func() -> bool: return not main.rooms.on() and main.mode == main.Mode.HOME and main._page <= 0.05, "out again", 20.0)


func case_nobody_else() -> void:
	await calm()
	sim.state.bag.gifts = {"lilly_pilly": 1}
	await satchel()
	await choose("gift", "lilly_pilly")
	check(says() == "Give to Biscuit", "no question with only one to give it to: " + says())
	await tap_act()
	await until(func() -> bool: return left("lilly_pilly") == 0, "it is given", 8.0)
