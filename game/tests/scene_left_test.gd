extends "res://tests/scene_together_test.gd"
## What a scene leaves lying about on a beach, and what is said by somebody without a body, for a friend who is down there too.
##   godot --headless --path game -s res://tests/scene_left_test.gd

const CAVES := "sounding_caves"


func _initialize() -> void:
	await set_up(["ann", "ben"])
	await play([to_the_caves, the_walls_answer, left_behind, only_what_is_known])
	finish("Scene left test")


func lying() -> Array:
	return folk()._lies.get(CAVES, [[], null])[0].map(func(t: Dictionary) -> String: return t.id)


func to_the_caves() -> void:
	var sim: Sim = phones.ann.sim
	sim.state.crab.place = CAVES
	sim.state.folk.about = {CAVES: ["ines"]}
	for s: Dictionary in Scenes.all():
		if s.id != "cv_hello":
			Scenes.saw(sim, s.id)
	sim.mark_seen("scene:cv_hello")
	await gather(["ben"])
	phones.ann.main.ashore.go_down()
	await until(func() -> bool: return phones.ann.main.shore != null, "Ann goes down", 40.0)
	phones.ben.main.together.away.go_down()
	await until(func() -> bool: return phones.ben.main.shore != null, "Ben goes down", 40.0)
	await until(func() -> bool: return lying() == ["cv_pages"], "Ben sees the pages a scene left", 20.0)
	check(folk()._node_of("wall") != null, "and there is somewhere for the caves to answer from")
	check(not phones.ben.main.shore.laid.is_empty(), "nobody walks through them")
	await wait(3.0)


func the_walls_answer() -> void:
	var s := {"id": "cv_hello", "place": CAVES, "with": ["wall"], "steps": [{"who": "wall", "says": "Hello?"}, {"wait": 6.0}]}
	var was: Dictionary = Scenes.by_id("cv_hello")
	Scenes.data.scenes[Scenes.data.scenes.find(was)] = s
	phones.ann.main.scenes.begin(s, 0, false)
	await until(func() -> bool: return phones.ben.main.hud.toast_text() == "Hello?", "Ben reads what the caves say", 20.0)
	check(phones.ben.main.hud._who.text == "The caves", "and who it was")
	await picture("ben", "caves")
	phones.ann.main.scenes.stop()
	Scenes.data.scenes[Scenes.data.scenes.find(s)] = was


func left_behind() -> void:
	phones.ann.sim.state.steps_seen.erase("scene:cv_hello")
	await until(func() -> bool: return lying().is_empty(), "what is no longer there goes for Ben too", 20.0)
	check(phones.ben.main.shore.laid.is_empty(), "and its tile is free again")
	phones.ann.main.scenes.stop()


func only_what_is_known() -> void:
	folk().hear({"at": CAVES, "who": [["wall", CAVES, 0, 0, 0, 0, "", ""]], "lie": [["wall", CAVES, NAN, 0, 0]], "left": [3, ["x", CAVES], ["cv_pages", "nowhere"], ["cv_pages"], [CAVES, 3]]})
	check(folk()._who.is_empty() and folk()._lie.is_empty() and folk()._left.is_empty(), "nonsense lies nowhere")
