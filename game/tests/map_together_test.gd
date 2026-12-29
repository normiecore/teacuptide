extends "res://tests/together_test.gd"
## Friends on the map of the island: Ann sees where the others are and it follows them while it is open, and Ben, who is
## visiting, has it with the beaches he has found himself.
##   godot --headless --path game -s res://tests/map_together_test.gd


func _initialize() -> void:
	await set_up(["ann", "ben", "cat", "dee"])
	await play([start, all_at_home, somebody_goes_down, from_a_visit, further_in, only_the_host_asks, somebody_leaves])
	finish("Map together test")


func start() -> void:
	for who: String in phones:
		for p: String in ["long_sand", "dunes", "river_mouth"] if who != "ann" else ["long_sand", "dunes", "middle", "washing_cove"]:
			phones[who].sim.state.places[p] = {"refills_utc": 0.0, "spots": [], "visits": 3}
	phones.ann.sim.state.crab.merge({"place": "long_sand", "next_place": ""}, true)
	await wait(6.0)
	await gather(["ben", "cat", "dee"])


func map(who: String) -> MapView:
	var all: Array = phones[who].main.hud.find_children("*", "Control", true, false).filter(func(c: Control) -> bool: return c is MapView and not c.is_queued_for_deletion())
	return all[-1] if not all.is_empty() else null


## The place somebody is shown at, or "".
func place_on(who: String, whom: String) -> String:
	for n: Dictionary in map(who)._names:
		if n.friends.any(func(f: Dictionary) -> bool: return f.id == whom):
			return n.place
	return ""


func well_laid(who: String) -> void:
	var m := map(who)
	for n: Dictionary in m._names:
		check(Rect2(Vector2(-MapView.SPILL, 0), m.size + Vector2(MapView.SPILL * 2.0, 0)).grow(1.0).encloses(n.box), "%s is on %s's map: %s in %s" % [n.place, who, n.box, m.size])
		check(not m._stands().any(func(r: Rect2) -> bool: return r.grow(-8.0).intersects(n.box)), "%s doesn't lie on the player or the crab on %s's map" % [n.place, who])
		for o: Dictionary in m._names:
			if str([n.place, n.new]) < str([o.place, o.new]):
				check(not n.box.grow(-1.5).intersects(o.box.grow(-1.5)), "%s and %s lie apart on %s's map" % [n.place, o.place, who])


func boxes(who: String, but: Array) -> Array:
	return map(who)._names.filter(func(n: Dictionary) -> bool: return n.place not in but).map(func(n: Dictionary) -> Rect2: return n.box)


func all_at_home() -> void:
	phones.ann.main.travel.open_map()
	check(["ben", "cat", "dee"].all(func(w: String) -> bool: return place_on("ann", w) == MapView.UP), "the others are on Ann's map, up at home")
	well_laid("ann")
	await wait(1.5)
	await picture("ann", "map_home")


func somebody_goes_down() -> void:
	var before := boxes("ann", ["long_sand", MapView.UP])
	away("ben").go_down()
	await until(func() -> bool: return phones.ben.main.shore != null and place_on("ann", "ben") == "long_sand", "Ben goes down, and Ann's open map shows it", 40.0)
	check(Paper.text > 1.1 or boxes("ann", ["long_sand", MapView.UP]) == before, "and no other name has slipped away")
	well_laid("ann")
	await wait(1.0)
	await picture("ann", "map_one_down")
	phones.ann.main.hud.close()


func from_a_visit() -> void:
	var ben: Node = phones.ben.main
	await wait(1.0)
	ben.together.open_page()
	await fits("ben", "the page of a visit")
	await picture("ben", "visit_page")
	await press("ben", "Map")
	check(map("ben") != null, "Ben has a map too")
	var places: Array = map("ben")._names.map(func(n: Dictionary) -> String: return n.place)
	check("river_mouth" in places and "washing_cove" not in places and "middle" not in places, "with what he has found, and not what Ann has: %s" % [places])
	check(not map("ben")._names.any(func(n: Dictionary) -> bool: return n.new or n.who != ""), "no new beach to go to, and nobody waiting for him")
	check(place_on("ben", "ann") == MapView.UP, "Ann is up at home")
	check(map("ben")._me != Vector2.ZERO and map("ben")._here == away("ben").beach().place, "he stands on the beach")
	well_laid("ben")
	await wait(1.0)
	await picture("ben", "map_guest")


## From the map he walks on, to a place behind this beach.
func further_in() -> void:
	var ben: Node = phones.ben.main
	check(away("ben").beach().place == "long_sand", "the crab is at Long Sand")
	map("ben").chosen.emit("dunes")
	await until(func() -> bool: return ben.shore != null and Shore.part_at(ben.shore.place, ben.walker.tile.y) == "dunes" and not ben.walker.is_walking(), "Ben walks to the Dunes from the map", 90.0)
	ben.travel.open_map()
	check(map("ben")._here == "dunes", "the map says so")
	phones.ann.main.travel.open_map()
	await until(func() -> bool: return place_on("ann", "ben") == "dunes", "and Ann finds him there", 10.0)
	well_laid("ann")
	await wait(1.0)
	await picture("ann", "map_dunes")


func only_the_host_asks() -> void:
	map("ben").chosen.emit("river_mouth")
	await wait(0.3)
	check(phones.ben.main.hud.toast_text().begins_with("Only "), "Ben reads who asks the crab: " + phones.ben.main.hud.toast_text())
	check(phones.ben.main.shore != null and not phones.ann.sim.is_walking(), "and nobody goes anywhere")
	await picture("ben", "only_host")
	check(not phones.ben.sim.state.places.has("washing_cove") and phones.ben.sim.state.places.dunes.visits == 3, "nothing of it is in his own home")
	check(phones.cat.main.travel.can_map(), "Cat, up in the garden, can have it too")
	phones.cat.main.travel.open_map()
	well_laid("cat")
	map("cat").chosen.emit("dunes")
	await until(func() -> bool: return phones.cat.main.shore != null and Shore.part_at("long_sand", phones.cat.main.walker.tile.y) == "dunes" and not phones.cat.main.walker.is_walking(), "a touch takes Cat down and on to the Dunes", 90.0)
	await until(func() -> bool: return place_on("ann", "cat") == "dunes", "Ann sees both there", 10.0)
	well_laid("ann")
	await wait(1.0)
	await picture("ann", "map_two_dunes")


func somebody_leaves() -> void:
	phones.dee.main.together.go_home()
	await until(func() -> bool: return map("ann") != null and place_on("ann", "dee") == "", "Dee goes home, and is off the map", 40.0)
	check(place_on("ann", "ben") == "dunes" and not map("ann")._names.any(func(n: Dictionary) -> bool: return n.place == MapView.UP), "and nobody is up at home but Ann")
