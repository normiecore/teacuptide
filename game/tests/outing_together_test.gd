extends "res://tests/alongside_test.gd"
## Going somewhere together (friends/outing.gd): somebody asks, whoever says yes is taken there, and nobody is moved who
## didn't. Ann lives here, Ben and Cat are over. The crab rests at River Mouth, and then at the beach before it.
##   godot --headless --path game -s res://tests/outing_together_test.gd


func _initialize() -> void:
	OS.set_environment("PLACE", "river_mouth")
	await set_up(["ann", "ben", "cat"])
	await play([start, from_the_garden, far_away, rubbish])
	finish("Outing together test")


func outing(who: String) -> Outing:
	return phones[who].main.together.outing


func from_the_garden() -> void:
	light("day", 12.0)
	var crab: Dictionary = phones.ann.sim.state.crab
	crab.place = "river_mouth"
	crab.next_place = ""
	phones.ann.sim.dirty = true
	await wait(6.0)
	for who in ["ann", "ben", "cat"]:
		hush(who)
	outing("ben").begin("cafe")
	await until(func() -> bool: return phones.ann.main.together.answers.words().contains("Come for a coffee?"), "Ann is asked: " + phones.ann.main.together.answers.words())
	await until(func() -> bool: return phones.cat.main.together.answers.words().contains("Come for a coffee?"), "and so is Cat")
	check(outing("ann").still_coming("cafe") == ["ben"], "Ben is on his way: %s" % [outing("ann").still_coming("cafe")])
	phones.ann.main.together.answers._pill.do.call()
	await until(func() -> bool: return outing("ben").still_coming("cafe").has("ann") or pastime("ann", "cafe").on, "Ben hears that Ann is coming")
	await until(func() -> bool: return pastime("ben", "cafe").on, "Ben is taken down and in", 60.0)
	await until(func() -> bool: return pastime("ann", "cafe").on, "and so is Ann", 60.0)
	await until(func() -> bool: return pastime("ann", "cafe")._friends.has("ben") and outing("ben").still_coming("cafe").is_empty(), "nobody is waited for any more")
	check(phones.cat.main.shore == null and not pastime("cat", "cafe").on, "Cat said nothing and is where she was")
	check(outing("ann").going == "" and outing("ben").going == "", "and nobody is on the way")


## The café again, with the crab a beach away. Picked from the list, and the ride is skipped once both have said so.
func far_away() -> void:
	for who in ["ann", "ben"]:
		pastime(who, "cafe").leave()
	await wait(2.0)
	phones.ann.main.ashore.go_up()
	away("ben").go_up()
	await until(func() -> bool: return phones.ann.main.shore == null and phones.ben.main.shore == null, "both are up again", 40.0)
	await wait(3.0)
	for place: String in ["river_mouth", "green_pool", "long_sand"]:
		phones.ann.sim.state.places[place].visits = 3
	phones.ann.sim.state.crab.place = "long_sand"
	phones.ann.sim.dirty = true
	await wait(6.0)
	hush("ann")
	hush("ben")
	hush("cat")
	outing("ann").pages.open()
	check(phones.ann.main.hud.is_open(), "there is a list of outings")
	outing("ann").pages.ask("cafe")
	var all: Array = phones.ann.main.hud.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text.begins_with("Ask ") and b.is_visible_in_tree())
	check(all.size() == 1, "where whoever is here can be asked")
	all[0].pressed.emit()
	await until(func() -> bool: return phones.ben.main.together.answers.words().contains("coffee"), "Ben is asked")
	phones.ben.main.together.answers._pill.do.call()
	await until(func() -> bool: return phones.ann.sim.is_walking(), "the crab sets off", 40.0)
	await until(func() -> bool: return outing("ann").may_skip() and outing("ben").may_skip(), "both may skip the ride", 20.0)
	check(phones.ben.main.crab_button._may(), "Ben has the button for it")
	var far: float = phones.ann.sim.walk_progress(phones.ann.main.clock.now())
	outing("ann").skip()
	await wait(2.0)
	check(phones.ann.sim.walk_progress(phones.ann.main.clock.now()) < far + 0.3 and not outing("ann").may_skip(), "one alone doesn't hurry the other")
	check(outing("ben").may_skip(), "who still has the choice")
	outing("ben").skip()
	await until(func() -> bool: return phones.ann.sim.walk_progress(phones.ann.main.clock.now()) > 0.85 or not phones.ann.sim.is_walking(), "with both it goes by", 5.0)
	await until(func() -> bool: return pastime("ann", "cafe").on and pastime("ben", "cafe").on, "and they are in the café", 90.0)
	check(phones.cat.main.shore == null, "Cat stayed up at home")


func rubbish() -> void:
	for bad: Variant in NONSENSE:
		for what in ["out_ask", "out_yes", "out_no", "out_skip", "out_skipped"]:
			outing("ann").told("ben", what, {"i": bad})
	check(outing("ann")._coming.is_empty(), "nonsense from another phone does nothing")
