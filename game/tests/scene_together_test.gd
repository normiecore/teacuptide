extends "res://tests/together_test.gd"
## A small scene on the beach while a friend is there too: they see who stands about, hear what is said unless it speaks of
## something they haven't come to at home, and nothing of it is noted in their own home.
##   godot --headless --path game -s res://tests/scene_together_test.gd


func _initialize() -> void:
	await set_up(["ann", "ben"])
	await play([down, plays, not_yet, nonsense])
	finish("Scene together test")


func shore(who: String) -> bool:
	return phones[who].main.shore != null and phones[who].main.shore.place == "river_mouth"


func folk() -> ShoreFolk:
	return phones.ben.main.together.shore_folk


func down() -> void:
	var sim: Sim = phones.ann.sim
	sim.state.crab.place = "river_mouth"
	sim.state.folk.about = {"river_mouth": []}
	for s: Dictionary in Scenes.all():
		Scenes.saw(sim, s.id)  # None until Ben is there too.
	await gather(["ben"])
	phones.ann.main.ashore.go_down()
	await until(func() -> bool: return shore("ann"), "Ann goes down", 40.0)
	phones.ben.main.together.away.go_down()
	await until(func() -> bool: return shore("ben"), "Ben goes down", 40.0)
	await until(func() -> bool: return folk()._node_of("queue_1") != null and folk()._node_of("queue_2") != null and folk()._node_of("bartle") != null, "Ben sees the queue, and Bartle", 20.0)
	check(is_instance_valid(folk()._laid.get("river_mouth", [[], null])[1]), "and what they have brought")


func plays() -> void:
	var sim: Sim = phones.ann.sim
	sim.state.steps_seen.erase("scene:rm_queue")
	await until(func() -> bool: return phones.ann.main.scenes.now.get("id") == "rm_queue", "somebody pushes in", 20.0)
	await until(func() -> bool: return folk()._scene.get("id") == "rm_queue", "Ben's phone hears of it")
	var from: Vector3 = folk()._node_of("queue_2").position
	await until(func() -> bool: return phones.ben.main.hud.toast_text().begins_with("Oh. No"), "and Ben reads what Bartle says", 20.0)
	await picture("ben", "scene")
	check(folk()._node_of("queue_2").position.distance_to(from) > 0.3, "the one who pushed in has walked for Ben too")
	await until(func() -> bool: return sim.seen("scene:rm_queue"), "Ann has seen it", 60.0)
	await until(func() -> bool: return folk()._scene.is_empty(), "it is over for Ben")
	check(not phones.ben.sim.seen("scene:rm_queue"), "and his own is still to come")


## Ben hasn't come to what the next one speaks of.
func not_yet() -> void:
	check(not Scenes.tells_nothing(phones.ben.sim, Scenes.by_id("rm_sandwich")), "the next one would tell Ben something")
	phones.ann.main.scenes.begin(Scenes.by_id("rm_sandwich"), 0, false)
	await until(func() -> bool: return phones.ann.main.hud.toast_text().begins_with("It's cheese"), "Ann hears it", 30.0)
	await wait(1.0)
	check(folk()._scene.get("id") == "rm_sandwich" and not phones.ben.main.hud.toast_text().begins_with("It's cheese"), "Ben sees it, and hears nothing")
	phones.ann.main.scenes.stop()
	await until(func() -> bool: return folk()._scene.is_empty(), "Ann's scene is given up, and Ben's with it")


func nonsense() -> void:
	for bad: Variant in [{}, {"id": 3, "step": 0}, {"id": "nobody", "step": 0}, {"id": "rm_queue", "step": 99}, {"id": "rm_queue", "step": "x"}, {"id": "rm_queue", "step": INF}]:
		folk().play_step(bad)
		check(folk()._scene.is_empty(), "nonsense begins nothing: %s" % [bad])
	folk().hear({"at": "river_mouth", "who": [["queue_1", "nowhere", 0, 0, 0, 0, "", ""], ["queue_9", "river_mouth", 0, 0, 0, 0, "", ""]], "lie": [3, ["queue_1", "river_mouth", NAN, 0, 0], ["x", "river_mouth", 0, 0, 0]]})
	check(folk()._who.is_empty() and folk()._lie.is_empty(), "nor does it put anybody there")
