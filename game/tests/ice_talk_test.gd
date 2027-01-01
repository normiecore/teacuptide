extends "res://tests/pastime_kit.gd"
## Somebody comes across to the ice when they have something to tell there, stands beside whoever lives on it, says it, and stays
## for the rest of the visit. Played with made-up words, so that it holds whatever is written in data/neighbours.json.


func _init() -> void:
	Story.switch(false)  # A new home that skips its first hour: with the story, that hour and the parts after it still hold back what this is about.


func play() -> void:
	var real := Named._data
	Named._data = {"ties": {}, "neighbours": {
		"norris": {"name": "Somebody", "at": "sounding_caves", "animal": "little_penguin", "lines": ["Hm."], "chapters": [
			{"id": "met", "says": ["Hello."]}, {"id": "ice", "after": [{"berg": "on"}], "says": ["Here we are.", "ingrid: Who's this?"]}, {"id": "low", "after": [{"at": "washing_cove"}], "says": ["Well."]}]},
		"ingrid": {"name": "Another", "at": "iceberg", "animal": "adelie", "before": ["~ She counts her pebbles."], "chapters": [{"id": "met", "after": [{"chapter": "norris:ice"}], "says": ["Oh."]}]}}}
	var now: float = main.clock.now()
	sim.state.neighbours = {"norris": {"told": {"met": now - 3.0 * 86400.0}, "days": 1, "last_day": "", "choice": {}, "at": "", "said": {}}}
	light("day")
	sim.state.crab.place = "sounding_caves"
	Berg.arrive(sim, now, Berg.STOP)
	main.chill.place()
	await stand_on("sounding_caves")
	await wait(3.0)
	var spots: NeighbourSpots = main.whereabouts.spots["sounding_caves"]
	check(spots.has("ingrid") and spots.has("norris"), "both are on the ice")
	for id: String in ["ingrid", "norris"]:
		check(Iceberg.has(Vector2i(floori(spots.ones[id].node.position.x + 8.0), floori(spots.ones[id].node.position.z + 8.0))), "%s stands on it" % id)
	check(spots.ones.ingrid.manner == "not_yet", "she isn't to be talked to yet")
	main.walker.enter(Vector2i(-2, 13), main.shore.at, main.shore.can_walk)
	main.view.recentre()
	await wait(2.5)
	check(sim.on_ice and spots.ones.norris.manner == "news", "on the ice there is something to tell")
	await picture("both")
	main.whereabouts.talk("norris")
	await wait(2.5)
	check(main.close.has_view(), "up close")
	await picture("talk")
	for i in 4:
		if main.hud.is_open():
			await tap_at(Vector2(195, 420))
			await wait(1.0)
	check(Named.is_told(sim, "norris", "ice"), "it has been told")
	await wait(3.0)
	check(spots.has("norris") and Berg.has_norris(sim, main.clock.now()), "and nobody vanishes afterwards")
	Named._data = real
	sim.came_across.clear()
	var told := {}
	for c: Dictionary in Named.chapters("norris"):
		told[c.id] = now - 86400.0
	sim.state.neighbours.norris.told = told
	var thursday := now
	while not Berg.is_card_day(sim, thursday):
		thursday += 86400.0
	check(thursday - now < 7.0 * 86400.0 and not Berg.is_card_day(sim, thursday + 86400.0), "one day a week is for cards")
	sim.came_across.norris = true
	spots.take_away("norris")
	main.whereabouts.begin()
	main.chill.place()
	main.walker.enter(Vector2i(-2, 14), main.shore.at, main.shore.can_walk)
	await wait(4.0)
	check(main.shore.berg._cards.is_visible_in_tree() and not Iceberg.can_walk(Iceberg.CHAIR), "a chair is out for a guest, with cards")
	check(spots.ones.norris.node.position.distance_to(Iceberg.at(Iceberg.CHAIR)) < 0.4, "and the guest is in it")
	await picture("cards")
	var far := Vector2i(-2, 14)
	for x in range(-8, 3):
		for y in range(6, 20):
			var t := Vector2i(x, y)
			if Iceberg.has(t) and main.shore.can_walk(t) and t.distance_squared_to(Vector2i(-2, 14)) > far.distance_squared_to(Vector2i(-2, 14)):
				far = t
	main.walker.go([far] as Array[Vector2i], false)
	var walked := 0
	var strayed := 0
	for i in 400:
		await process_frame
		if main.walker.is_walking() and Iceberg.has(main.walker.tile):
			walked += 1
			strayed += int(main.sound.nature.place != "iceberg")
	check(walked > 20 and strayed < 3, "walking about on the ice, it still sounds of ice (%d of %d frames didn't)" % [strayed, walked])
