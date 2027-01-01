extends "res://tests/faults.gd"
## Where the animals with a name are, and what their days are like: Norris at the Sounding Caves at each time of day.
## His words here are made up, so that the real ones can change.
## scripts/test.py whereabouts
## Also run with: HALF=2


## All of it together came close to the longest a test may take on GitHub.
func second_half() -> Array:
	return ["a_touch_talks_to_him", "there_is_only_one_of_him", "a_stranger_is_still_a_penguin", "he_sees_wren_home",
		"he_shows_how_he_is", "his_story_can_be_heard", "he_can_have_a_hat"]


const BESIDE_WREN := preload("res://world/neighbours/norris.gd").BESIDE_WREN
var his_own: Dictionary = Named.all().norris


func _init() -> void:
	Story.switch(false)  # With it he waits for others, in beside_6.
	his_own = Named.all().norris
	Named._data.neighbours.norris = {"name": "Norris", "they": "he", "animal": "little_penguin", "at": "sounding_caves",
		"chapters": [{"id": "met", "says": ["Hello."]}, {"id": "presents", "says": ["These."]}, {"id": "ice", "says": ["Oh."]}, {"id": "told", "says": ["Well."]}], "lines": ["Late again."]}


func go_out(place: String, light: String) -> void:
	await open_home(Homes.full(main.content))
	main.light_override = light
	main.nipper._queue.clear()
	for scene: Dictionary in Scenes.all():  # One of them would take up the start of his round.
		Scenes.saw(sim, scene.id)
	sim.state.crab.place = place
	sim.state.crab.next_place = sim.content.neighbours(place)[0]
	var pose: Array = main.crab_pose()
	main.crab.jump_to(pose[0], pose[1])
	main.whereabouts.begin()
	await wait(0.5)
	main.ashore.go_down()
	await until(func() -> bool: return main.mode == main.Mode.SHORE, "ashore on %s" % place, 40.0)
	await wait(2.0)
	main.nipper._queue.clear()
	main.hud.hush()


## He has moved into the garden.
func with_box() -> void:
	sim.state.creatures.penguin = {"step": "settled", "since_utc": main.clock.now()}
	sim.state.bag.stored_items.append({"id": "burrow_box", "from_place": "", "skin": null})
	for i in 64:
		if sim.can_place("burrow_box", Vector2i(i % 8, i / 8), 0):
			sim.place_stored("burrow_box", Vector2i(i % 8, i / 8), 0, main.clock.now())
			break
	main.home.refresh()
	main.home.show_animals()
	check(main.home._has("burrow"), "his box stands in the garden")


## Somebody with news waits to be asked, so he has told all of it.
func _hear_him_out() -> void:
	for chapter: Dictionary in Named.all().norris.chapters:
		Named.tell(sim, "norris", main.clock.now())


func norris() -> NeighbourSpots.One:
	return main.whereabouts.spots.sounding_caves.ones.get("norris")


## A stool of the player's own in the dunes, where a flower was (core/outdoors.gd).
func case_a_seat_of_the_players_own() -> void:
	await go_out("long_sand", "day")
	for id: String in ["marram", "nettle"]:  # They are back, and have nothing new to say.
		sim.state.neighbours[id] = Named.NEW.duplicate(true)
		for chapter: Dictionary in Named.all()[id].chapters:
			sim.state.neighbours[id].told[chapter.id] = main.clock.now() - 9e5
	var w: Whereabouts = main.whereabouts
	var area: Shore = null
	for part: Shore in main.shore.parts() + main.shore.drawn():
		area = part if part.place == "dunes" else area
	check(area != null, "the dunes are there")
	if area == null:
		return
	var told := {"nettle": {"at": Vector2i(3, 3), "yaw": 0.0, "acts": [["tumble", 5.0]]}}
	w._offer_seat(area, told)
	check(told.nettle.at is Vector2i, "without a seat she keeps to her own places")
	var id: String = area.patches.keys()[0]
	sim.state.wild.get_or_add("dunes", {})[id] = {"t": main.clock.now(), "grows_utc": null, "thing": {"id": "log_stool", "from_place": "dunes", "skin": null, "turn": 0}}
	main.ashore._lay_out(area)
	var came := []
	for visit in 4:
		sim.state.visit.number = 50 + visit
		var now := told.duplicate(true)
		w._offer_seat(area, now)
		came.append(now.nettle.at is Vector3)
	check(came == [true, false, true, false], "she sits on it every other visit: %s" % [came])
	if came[0]:
		sim.state.visit.number = 50
		w._asked.clear()
		w.spots.dunes.take_away("nettle")
		await wait(1.0)
		check(w.spots.dunes.ones.has("nettle") and main.wild.outdoors.is_taken(area, id), "and is there")


func case_he_gets_about_by_day() -> void:
	sim.state.creatures.erase("penguin")
	await go_out("sounding_caves", "day")
	sim.state.creatures.erase("penguin")
	main.whereabouts.begin()
	await wait(2.0)
	check(norris() != null, "he is at the caves")
	if norris() == null:
		return
	_hear_him_out()
	main.walker.enter(Vector2i(8, 8), main.shore.at, main.shore.can_walk)
	var been := {}
	for i in 90:
		await wait(2.0)
		been[norris().tile] = true
		check(norris().node.visible, "by day he can be seen")
	for tile: Vector2i in [Vector2i(4, 13), Vector2i(11, 10), Vector2i(2, 11)]:
		check(been.has(tile), "he has been to %s" % tile)


func case_he_comes_back_from_the_sea() -> void:
	for light: String in ["dusk", "dawn"]:
		await go_out("sounding_caves", light)
		sim.state.creatures.erase("penguin")
		main.whereabouts.begin()
		var gone := 0.0
		var seen := 0.0
		for i in 60:
			await wait(1.5)
			if norris() == null:
				continue
			gone += float(not norris().node.visible)
			seen += float(norris().node.visible)
		check(seen > gone, "at %s he is there more than he is away: %d to %d" % [light, seen, gone])
		check(gone > 0.0, "and he does commute")


func case_a_touch_talks_to_him() -> void:
	await go_out("sounding_caves", "night")
	sim.state.creatures.erase("penguin")
	main.whereabouts.begin()
	await wait(3.0)
	main.whereabouts.talk("norris")
	await wait(1.0)
	check(main.neighbours.talking_to == "norris" and norris().held, "he stops for a talk")
	check(main.close.is_on(), "and says something")
	var at := norris().node.position
	await wait(2.0)
	check(norris().node.position.distance_to(at) < 0.01, "and stays")
	while main.hud.is_open():
		main.hud.close()
		await wait(0.3)
	await wait(1.5)
	check(not norris().held, "then he goes on with his night")


## The plain penguin of the caves is only a stand-in for him, so it is never seen beside him, nor while he is somewhere else.
func case_there_is_only_one_of_him() -> void:
	await go_out("sounding_caves", "day")  # Seen from home first, and dressed again on the way down.
	check(norris() != null and not main.shore.animals.penguin.visible, "no second penguin stands in his burrow")
	Berg.arrive(sim, main.clock.now(), "sounding_caves")
	sim.came_across.norris = true
	sim.state.crab.next_place = "washing_cove"
	main.shore.show_life(sim)
	await wait(2.5)
	check(Berg.has_norris(sim, main.clock.now()) and norris().tile != Vector2i(2, 11), "he is out on the ice")
	check(not main.shore.animals.penguin.visible, "and not in his burrow as well")
	sim.state.berg.place = ""
	sim.came_across.erase("norris")
	with_box()
	main.light_override = "night"
	main.shore.show_life(sim)
	await wait(2.5)
	check(load("res://world/neighbours/norris.gd").sleeps_at_home(sim), "he has gone home for the night")
	check(not main.shore.animals.penguin.visible, "and nobody is left standing in the burrow")


## Before it is his turn to be met, a touch on him says what one on the plain penguin says.
func case_a_stranger_is_still_a_penguin() -> void:
	var made_up: Dictionary = Named._data.neighbours.norris
	Named._data.neighbours.norris = his_own.duplicate()
	await go_out("sounding_caves", "day")
	sim.state.neighbours = {}
	Named._kept(sim, "button").told.met = main.clock.now()  # Somebody else has only just been met, and he has to wait.
	sim.state.creatures.erase("penguin")
	main.whereabouts.begin()
	await wait(2.0)
	check(main.neighbours.manner("norris") == "", "it isn't his turn yet")
	var said := []
	var hear := func(line: String) -> void: said.append(line)
	main.close.said.connect(hear)
	check(main.whereabouts.talk("norris"), "a touch on him is answered")
	await wait(1.0)
	check(main.close.is_on() and main.close.node == norris().node, "over his own head")
	check(said.size() == 1 and main.words.creatures_ashore.penguin.any(func(l: String) -> bool: return said[0].ends_with(l)), "in the words there are for a penguin: %s" % [said])
	check(not Named.is_met(sim, "norris"), "and he hasn't been met by that")
	main.close.said.disconnect(hear)
	Named._data.neighbours.norris = made_up


func case_he_sees_wren_home() -> void:
	await open_home(Homes.full(main.content))
	with_box()
	_hear_him_out()
	Favours.tell(sim, "r_maud", main.clock.now())
	main.light_override = "dusk"
	sim.state.crab.place = "washing_cove"
	sim.state.crab.next_place = sim.content.neighbours("washing_cove")[0]
	Folk.of(sim).about.washing_cove = ["boat_child"]
	var pose: Array = main.crab_pose()
	main.crab.jump_to(pose[0], pose[1])
	main.whereabouts.begin()
	await wait(0.5)
	main.ashore.go_down()
	await until(func() -> bool: return main.mode == main.Mode.SHORE, "ashore in the cove", 40.0)
	await wait(1.5)
	var s: NeighbourSpots = main.whereabouts.spots.washing_cove
	check(s.has("norris"), "he is beside Wren")
	if not s.has("norris"):
		return
	check(not main.home.animals.has("penguin") or not main.home.animals.penguin.visible, "and not at home in the garden as well")
	await wait(15.0)
	check(s.ones.norris.tile != BESIDE_WREN or s.ones.norris.is_busy(), "he goes along")
	await wait(15.0)
	check(main.shore.people.boat_child.position.distance_to(main.shore.at(Vector2i(12, 8))) < 0.3, "Wren gets to the door")
	await wait(45.0)
	check(s.ones.norris.tile == BESIDE_WREN, "then he goes back to the water: %s" % s.ones.norris.tile)


func case_he_shows_how_he_is() -> void:
	await go_out("sounding_caves", "day")
	var now: float = main.clock.now()
	var story := {"": "ines", "presents": "carries", "ice": "quiet", "told": ""}
	Named.tell(sim, "norris", now - 9 * 86400.0)
	var ago := 8
	for chapter: String in story:
		if chapter != "":
			Named.tell(sim, "norris", now - ago * 86400.0)
			ago -= 2
		check(chapter == "" or Named.is_told(sim, "norris", chapter), "%s is told" % chapter)
		main.whereabouts.begin()
		await wait(3.0)
		check(load("res://world/neighbours/norris.gd").state(sim) == story[chapter], "after '%s' he is '%s'" % [chapter, story[chapter]])
		check((norris().mood == "sad") == (story[chapter] == "quiet"), "and it shows")


## With his real words: each part of his story can be heard where he is, and the one that Ines chimes in on is told beside her.
func case_his_story_can_be_heard() -> void:
	var made_up: Dictionary = Named._data.neighbours.norris
	Named._data.neighbours.norris = his_own.duplicate()
	Named.all().norris.erase("turn")  # As if everybody before him had been met.
	await go_out("sounding_caves", "day")
	sim.state.creatures.erase("penguin")
	sim.state.neighbours.erase("norris")
	sim.state.places.get_or_add("sounding_caves", {}).visits = 1
	main.whereabouts.begin()
	await wait(2.0)
	for part: Dictionary in his_own.chapters.slice(0, 5):
		if part.id == "ice":  # That one is out on the ice.
			sim.state.neighbours.norris.told.ice = main.clock.now()
			main.whereabouts.begin()
			await wait(1.5)
			check(norris().mood == "sad", "it has got to him")
		else:
			await until(func() -> bool: return norris().manner == "news", "he has something to say: %s" % part.id, 10.0)
			if part.id == "wants":
				await until(func() -> bool: return norris().tile == Vector2i(11, 10) and not norris().is_busy(), "he goes over to Ines to say it", 60.0)
			main.whereabouts.talk("norris")
			await hear_out()
			check(Named.is_told(sim, "norris", part.id), "he has told %s" % part.id)
		for each: String in sim.state.neighbours.norris.told:
			sim.state.neighbours.norris.told[each] -= 4 * 86400.0
		main.whereabouts.begin()
	check(Named.chosen(sim, "norris", "right") != "", "and he was answered")
	Named._data.neighbours.norris = made_up


## Taps on through a talk, and gives the first answer to a question.
func hear_out() -> void:
	for i in 60:
		await wait(0.4)
		if main.neighbours.talking_to == "" and not main.hud.is_open():
			return
		var answers: Array = main.hud._root.find_children("*", "Button", true, false).filter(func(b: Button) -> bool:
			return b.is_visible_in_tree() and b.text in ["Go on", "Take the presents back"])
		if answers.is_empty():
			await tap_at(Vector2(200, 800))
		else:
			answers[0].pressed.emit()
	check(false, "the talk comes to an end")


## Something to wear, from the end of a talk, out on the rocks where he lives.
func case_he_can_have_a_hat() -> void:
	await go_out("sounding_caves", "day")
	sim.state.creatures.erase("penguin")
	main.whereabouts.begin()
	await wait(2.0)
	Named.tell(sim, "norris", main.clock.now())
	var hat := Wardrobe.find(sim, "woolly_hat", main.clock.now())
	hat.dye = "silver_grass"
	main.dressing._asked.clear()  # He was in one of the others.
	var offered: Array = main.dressing.offer({"who": "norris"})
	check(offered.size() == 2, "after a talk he is offered something to wear")
	if offered.is_empty():
		return
	offered[1].call()
	await until(func() -> bool: return main.hud.cloth.out > 0.95, "what he could wear is laid out")
	main.satchel._choose(main.hud.cloth.things.filter(func(t: Dictionary) -> bool: return t.id == str(int(hat.uid)))[0], 0)
	await wait(0.5)
	check(norris().node.get_meta("worn", {}).has("head"), "and has it on")
	main.hud.close()
	main.whereabouts.begin()
	await wait(1.0)
	check(norris().node.get_meta("worn", {}).has("head"), "and still does the next time he is put out")
