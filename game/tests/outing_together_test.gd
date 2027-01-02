extends "res://tests/alongside_test.gd"
## Going somewhere together (friends/outing.gd): somebody asks, whoever says yes is taken there, and nobody is moved who
## didn't. Ann lives here, Ben and Cat are over. The crab rests at River Mouth, and then at the beach before it.
##   godot --headless --path game -s res://tests/outing_together_test.gd


func _initialize() -> void:
	OS.set_environment("PLACE", "river_mouth")
	await set_up(["ann", "ben", "cat"])
	await play([start, from_the_garden, rubbish])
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


func rubbish() -> void:
	for bad: Variant in NONSENSE:
		for what in ["out_ask", "out_yes", "out_no"]:
			outing("ann").told("ben", what, {"i": bad})
	check(outing("ann")._coming.is_empty(), "nonsense from another phone does nothing")
