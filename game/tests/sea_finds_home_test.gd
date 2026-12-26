extends "res://tests/home_base.gd"
## What the mended finds do at home, by touch: each is put down, touched, does its job, is moved, put away and opened again.
## godot --headless --path game --fixed-fps 160 -s res://tests/sea_finds_home_test.gd

const AT := Vector2i(3, 3)


func play() -> void:
	main.light_override = "day"
	for part: String in OS.get_environment("ONLY").split(",") if OS.has_environment("ONLY") else ["flowers", "tin", "lights", "helmet", "kettle", "toy", "followed", "globe", "tunes", "readings", "large", "shelves", "moved", "nothing_lost"]:
		await call(part)


func set_() -> Node:
	return main.furniture.sets.finds


func clear() -> void:
	sim.state.home.items = []
	sim.state.home.plants = []
	sim.state.bag.stored_items = []
	main.home.refresh()
	main.walker.enter(Vector2i(5, 5), main.home.tile_middle, main.open_at_home)
	main.hud.hush()
	await wait(1.2)


## Mended with the first material there is for each part, so that none is of the usual kind.
func look_of(id: String) -> Dictionary:
	var out := {}
	for part: Dictionary in SeaFinds.parts(id):
		out[part.part] = part.of.keys()[0]
	return out


func stand(id: String, tile := AT) -> Dictionary:
	sim.state.bag.stored_items.append({"id": id, "from_place": "long_sand", "skin": null, "look": look_of(id)})
	var item := sim.place_stored(id, tile, 0, main.clock.now())
	check(not item.is_empty(), "there is room for %s" % id)
	main.home.refresh()
	await wait(0.3)
	return item


func standing(id: String) -> Dictionary:
	var all: Array = sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == id)
	return {} if all.is_empty() else all[0]


func said(key: String) -> bool:
	return main.hud.toast_text().begins_with(set_().line(key).get_slice("{", 0)) and main.hud.toast_text() != ""


func gifts(id: String) -> int:
	return int(sim.state.bag.gifts.get(id, 0))


func flowers() -> void:
	for id: String in ["washed_bottle", "diver_boots"]:
		await clear()
		var it := await stand(id)
		var many: int = Holds.ROOM[id]
		var had := gifts("pigface")
		await tap_thing(id, Vector3(0, 0.2, 0))
		await until(func() -> bool: return main.hud.cloth.open, "%s lays out the flowers" % id)
		for i in many:
			await tap_on_cloth("gift", "pigface")
		await until(func() -> bool: return Holds.count(it) == many, "%s holds %d" % [id, many])
		await wait(1.0)
		await picture(id)
		check(it.look.has(SeaFinds.parts(id)[0].part), "and what it was mended with is still known")
		await tap_thing(id, Vector3(0, 0.2, 0))
		await touch_button("take")
		await until(func() -> bool: return Holds.count(it) == many - 1, "one can be taken off")
		check(set_().takes(it, "gift", "beach_glory") and not set_().takes(it, "dish", "roast_taro"), "it takes a flower and no dinner")
		check(set_().given(it, "gift", "beach_glory") and Holds.count(it) == many, "a flower let go over it goes in")
		main.furniture.put_away(it)
		check(gifts("pigface") + gifts("beach_glory") == had + 3, "put away, it hands back all of them")


func tin() -> void:
	await clear()
	var it := await stand("washed_tin")
	sim.state.bag.keepsakes = ["k_sea_glass"]
	await tap_thing("washed_tin", Vector3(0, 0.12, 0))
	await tap_on_cloth("keepsake", "k_sea_glass")
	await until(func() -> bool: return Holds.count(it) == 1, "the tin keeps a find")
	check("k_sea_glass" not in sim.state.bag.keepsakes, "which is in one place only")
	await wait(1.0)
	await picture("tin")
	await tap_thing("washed_tin", Vector3(0, 0.12, 0))
	await touch_button("take")
	await until(func() -> bool: return "k_sea_glass" in sim.state.bag.keepsakes, "and gives it back")
	set_().given(it, "keepsake", "k_sea_glass")
	Placing.put_away(sim, it, sim.state.home)
	check(sim.state.bag.keepsakes == ["k_sea_glass"], "put away with something in it, nothing is lost: %s" % [sim.state.bag.keepsakes])


func lights() -> void:
	for id: String in ["washed_jar", "ship_lamp"]:
		await clear()
		var it := await stand(id)
		check(not sim.is_on(it) and main.home.lamps().is_empty(), "%s isn't lit until somebody lights it" % id)
		await tap_thing(id, Vector3(0, 0.15, 0))
		await until(func() -> bool: return sim.is_on(it), "%s is lit" % id)
		check(main.home.lamps().size() == 1, "and gives light")
		await wait(1.0)
		await picture(id)
		await tap_thing(id, Vector3(0, 0.15, 0))
		await until(func() -> bool: return not sim.is_on(it), "%s is put out" % id)


func helmet() -> void:
	await clear()
	var it := await stand("diver_helmet")
	await tap_thing("diver_helmet", Vector3(0, 0.25, 0))
	await until(func() -> bool: return it.look.get("water", false), "it is filled")
	check(said("filled"), "and it says so: %s" % main.hud.toast_text())
	await wait(2.5)
	await tap_thing("diver_helmet", Vector3(0, 0.25, 0))
	await until(func() -> bool: return said("waits"), "nobody is in yet")
	set_()._filled[int(it.uid)] = set_().MOVES_IN + 1.0
	await wait(2.5)
	check(not it.look.get("frog", false), "nobody moves in while it is looked at")
	sim.state.visit.number = int(sim.state.visit.number) + 1
	await until(func() -> bool: return it.look.get("frog", false), "by the next visit a frog has")
	await wait(1.0)
	await picture("helmet")
	await tap_thing("diver_helmet", Vector3(0, 0.25, 0))
	await until(func() -> bool: return set_().part_of(it, "frog").get_child(0).glad > 0.0, "it answers")
	check(it.look.water and it.look.window == "glass", "the water and the window stay")
	main.furniture.put_away(it)
	check(not it.look.has("water") and not it.look.has("since") and it.look.frog, "the water stays here, and the frog knows the way back")


func kettle() -> void:
	await clear()
	var it := await stand("copper_kettle")
	await tap_thing("copper_kettle", Vector3(0, 0.15, 0))
	await until(func() -> bool: return said("kettle_cold"), "far from a fire it says what it wants")
	var fire := put("fire_ring", AT + Vector2i(-2, 0))
	await wait(0.5)
	fire.on = true
	main.home.refresh()
	await wait(1.0)
	await tap_thing("copper_kettle", Vector3(0, 0.15, 0))
	await until(func() -> bool: return not set_()._boil.is_empty(), "near one it is put on")
	await until(func() -> bool: return set_()._boil.get("t", 0.0) > set_().BOILS + 0.6, "it boils")
	await picture("kettle")
	await until(func() -> bool: return set_()._boil.is_empty(), "and has poured")
	await until(func() -> bool: return main.person.sipping, "and somebody drinks it")
	var node: Node3D = main.home.things[int(it.uid)]
	check(node.transform.is_equal_approx(main.home.rest_of(it)), "it stands as it stood")
	await until(func() -> bool: return not main.person.sipping, "to the last drop", 30.0)


func toy() -> void:
	await clear()
	var it := await stand("clockwork_crab")
	var node: Node3D = main.home.things[int(it.uid)]
	var stood := node.transform
	await tap_thing("clockwork_crab", Vector3(0, 0.1, 0))
	await until(func() -> bool: return not set_()._walk.is_empty(), "it is wound up")
	var far := [0.0]
	await until(func() -> bool:
		far[0] = maxf(far[0], node.position.distance_to(stood.origin))
		return set_()._walk.get("t", 0.0) > 3.0, "it goes")
	await picture("toy")
	check(far[0] > 0.5, "round and about (%.2f)" % far[0])
	await until(func() -> bool: return set_()._walk.is_empty(), "it runs down", 20.0)
	check(node.transform.is_equal_approx(stood), "where it stood")
	await tap_thing("clockwork_crab", Vector3(0, 0.1, 0))
	await until(func() -> bool: return set_()._walk.get("t", 0.0) > 1.0, "again")
	var where := Sim.tile_of(it)
	main.furniture.put_away(it)
	Placing.put_away(sim, it, sim.state.home)
	main.home.refresh()
	check(set_()._walk.is_empty() and where == AT and sim.stored_count("clockwork_crab") == 1, "put away on the go")
	await wait(0.5)


## Small crabs that are near go along behind it, and stop to look when it has run down.
func followed() -> void:
	await clear()
	var it := await stand("clockwork_crab")
	for i in 2:
		sim.state.crabs.mine.append({"uid": 900 + i, "kind": ["biscuit", "berry"][i], "glaze": 0, "name": "", "met_utc": main.clock.now(), "met_at": "long_sand", "age": "little", "shell": "", "shared": 0, "last_day": "", "extra_day": "",
			"out": true, "ready_utc": null, "for_uid": -1, "keeps": []})
	main.crabs._show_home()
	await until(func() -> bool: return main.crabs.at_home.pals.size() >= 2, "two small crabs live here")
	for p: SmallCrabs.Pal in main.crabs.at_home.pals:
		p.path.clear()
		p.perch = {}
		p.hop = {}
		main.crabs.at_home.set_pose(p, "peer", 1.0)
	set_()._wind(it)
	var pals: Array = set_()._walk.pals
	check(pals.size() >= 1, "somebody comes along: %d" % pals.size())
	if pals.is_empty():
		return
	var gone := [0.0, pals[0].node.position]
	await until(func() -> bool:
		gone[0] += gone[1].distance_to(pals[0].node.position)
		gone[1] = pals[0].node.position
		return set_()._walk.is_empty(), "it runs down with them behind it", 25.0)
	await picture("followed")
	check(gone[0] > 1.0, "and they went round after it (%.1f m)" % gone[0])
	check(pals[0].node.position.distance_to(main.home.things[int(it.uid)].position) < 2.5, "and are near where it stopped")
	sim.state.crabs.mine = sim.state.crabs.mine.filter(func(c: Dictionary) -> bool: return int(c.uid) < 900)
	main.crabs._show_home()


## Moved with something in it, put away by its button and brought back by Undo, each is as it was.
func moved() -> void:
	for id: String in ["washed_bottle", "diver_boots", "washed_tin", "washed_jar", "diver_helmet"]:
		await clear()
		sim.state.bag.keepsakes = ["k_button"]
		var it := await stand(id)
		match id:
			"washed_tin": set_().given(it, "keepsake", "k_button")
			"washed_jar": sim.switch(it)
			"diver_helmet": it.look.merge({"water": true, "since": 1, "frog": true})
			_: set_().given(it, "gift", "pigface")
		var had := JSON.stringify([it.look, it.get("on"), sim.state.bag.gifts, sim.state.bag.keepsakes], "", true)
		check(Placing.move_thing(sim, it, AT + Vector2i(0, 1), 1), "%s can be moved" % id)
		main.home.refresh()
		await wait(0.5)
		check(JSON.stringify([it.look, it.get("on"), sim.state.bag.gifts, sim.state.bag.keepsakes], "", true) == had, "%s keeps what is in it" % id)
		main.arrange.put_away([it])
		await wait(0.6)
		check(standing(id).is_empty() and sim.stored_count(id) == 1, "%s goes into the satchel" % id)
		main.arrange._bring_out()
		await wait(0.6)
		var back := standing(id)
		check(not back.is_empty() and sim.stored_count(id) == 0, "Undo brings %s back" % id)
		check(not back.is_empty() and JSON.stringify([back.look, back.get("on"), sim.state.bag.gifts, sim.state.bag.keepsakes], "", true) == had, "%s is as it was: %s, %s" % [id, had, back])


func globe() -> void:
	await clear()
	var it := await stand("sea_globe")
	var stood: Transform3D = main.home.things[int(it.uid)].transform
	await tap_thing("sea_globe", Vector3(0, 0.15, 0))
	await until(func() -> bool: return set_()._snow.has(int(it.uid)), "it snows")
	await until(func() -> bool: return set_()._turning.is_empty(), "it stands again")
	check(main.home.things[int(it.uid)].transform.is_equal_approx(stood), "as it stood")
	await wait(1.0)
	await picture("globe")
	await until(func() -> bool: return set_()._snow.is_empty(), "until it has all come down", 30.0)


func tunes() -> void:
	for id: String in ["musical_box", "concertina"]:
		await clear()
		var it := await stand(id)
		var player: Node = main.furniture.sets.play
		await tap_thing(id, Vector3(0, 0.12, 0))
		await until(func() -> bool: return player.playing() == int(it.uid), "%s plays" % id)
		await wait(3.0)
		await picture(id)
		await tap_thing(id, Vector3(0, 0.12, 0))
		await until(func() -> bool: return player.playing() == -1, "and a touch ends it")
		await tap_thing(id, Vector3(0, 0.12, 0))
		await until(func() -> bool: return player.playing() == int(it.uid), "once more")
		await until(func() -> bool: return player.playing() == -1, "it comes to its own end", 60.0)


func readings() -> void:
	await clear()
	var it := await stand("weather_glass")
	sim.state.created_utc = main.clock.now() - 30.0 * 86400.0
	Weather.want = ""
	main.weather.begin()
	var next: Array = set_().ahead()
	check(main.weather.next_kind(next[1] * 60.0 + 1.0) == next[0], "what it says is what comes: %s" % [next])
	for kind: String in Weather.KINDS:
		check(set_().line("glass_" + kind) != "" and set_().line("glass_same_" + kind) != "", "it has words for %s" % kind)
	await tap_thing("weather_glass", Vector3(0, 0.18, 0))
	await until(func() -> bool: return said(("glass_same_" if next[1] == 0.0 else "glass_") + next[0]), "it is read out: %s" % main.hud.toast_text())
	await wait(1.0)
	await picture("weather_glass")
	await clear()
	await stand("ship_compass")
	await tap_thing("ship_compass", Vector3(0, 0.1, 0))
	await until(func() -> bool: return sim.content.place_in(main.travel.wish()) in main.hud.toast_text(), "the compass says where: %s" % main.hud.toast_text())
	await wait(1.0)
	await picture("ship_compass")


## The two that were hauled home stand by themselves. One rings, and the small crabs look up at the other.
func large() -> void:
	await clear()
	await stand("ship_anchor")
	await stand("figurehead", Vector2i(5, 3))
	await picture("large")
	check("ship_anchor" not in Shelf.FINDS and "figurehead" not in Shelf.FINDS, "neither goes on a shelf")
	await tap_thing("ship_anchor", Vector3(0, 0.5, 0))
	await until(func() -> bool: return said("anchor"), "the anchor rings")
	main.hud.hush()
	await tap_thing("figurehead", Vector3(0, 0.8, 0))
	await until(func() -> bool: return said("figurehead") or said("figurehead_met"), "the figurehead is looked at")
	await wait(3.0)
	await picture("large_met")
	var look := Friends._tidy_look(standing("ship_anchor"))
	check(look.get("ring") == "copper", "friends see what it is made of")
	await clear()


## All of them stand on a shelf as pots do, and come back out of it.
func shelves() -> void:
	await clear()
	var shelf := put("wide_shelf", AT)
	for id: String in Shelf.FINDS.slice(0, 12):
		sim.state.bag.stored_items.append({"id": id, "from_place": "long_sand", "skin": null, "look": look_of(id)})
	await tap_thing("wide_shelf", Vector3(0, 0.6, 0))
	await until(func() -> bool: return main.shelf.is_on(), "the shelf is seen from close by")
	await tap_on_cloth("stored", "washed_bottle")
	await until(func() -> bool: return Shelf.pots(shelf).size() == 1, "a bottle stands on it")
	main.shelf.finish()
	await wait(1.5)
	for pot: Array in Shelf.pots_in_satchel(sim):
		check(Shelf.set_at(sim, shelf, Shelf.first_free(shelf, "stored"), "stored", pot[0]), "%s goes up" % pot[1].id)
	main.home.refresh()
	await wait(1.0)
	await picture("shelf")
	check(Shelf.pots(shelf).size() == 12, "twelve stand there")
	var node: Node3D = main.home.things[int(shelf.uid)]
	check(node.get_child_count() >= 13, "and are drawn")
	main.furniture.put_away(shelf)
	Placing.put_away(sim, shelf, sim.state.home)
	main.home.refresh()
	check(Shelf.FINDS.slice(0, 12).all(func(id: String) -> bool: return sim.stored_count(id) == 1), "and all are handed back")
	await clear()


## Every one with something in it, saved, mended and opened again, as it was.
func nothing_lost() -> void:
	await clear()
	var i := 0
	for id: String in Shelf.FINDS:
		await stand(id, Vector2i(i % 5, 1 + i / 5 * 2))
		i += 1
	sim.state.bag.keepsakes = ["k_button"]
	set_().given(thing("washed_bottle"), "gift", "pigface")
	set_().given(thing("diver_boots"), "gift", "pigface")
	set_().given(thing("washed_tin"), "keepsake", "k_button")
	thing("ship_lamp").on = true
	thing("diver_helmet").look.merge({"water": true, "since": 1, "frog": true})
	await wait(1.0)
	await picture("all")
	var before := kept()
	check(Mend.home(JSON.parse_string(JSON.stringify(sim.state)), sim.content, main.clock.now()).is_empty(), "there is nothing to mend")
	await reopen()
	check(kept() == before, "opened again, everything is in it:\n%s\n%s" % [before, kept()])
	check(set_().part_of(thing("diver_helmet"), "frog") != null and main.home.lamps().size() == 1, "the frog and the light too")
	for item: Dictionary in sim.state.home.items.duplicate():
		main.furniture.put_away(item)
		Placing.put_away(sim, item, sim.state.home)
	check(Shelf.FINDS.all(func(id: String) -> bool: return sim.stored_count(id) == 1), "each goes into the satchel")
	check(sim.state.bag.keepsakes == ["k_button"], "and what was in the tin")
	for item: Dictionary in sim.state.bag.stored_items:
		check(look_of(item.id).keys().all(func(part: String) -> bool: return item.look.get(part) == look_of(item.id)[part]), "%s is still made of the same" % item.id)


## What each is made of and has in it. The time is kept to the second only.
func kept() -> String:
	return str(sim.state.home.items.map(func(i: Dictionary) -> Array:
		var look: Dictionary = JSON.parse_string(JSON.stringify(i.look))
		for each: Variant in look.get("on", []):
			if each != null:
				each.t = floorf(each.t)
		return [i.id, i.get("on"), JSON.stringify(look)]))


func reopen() -> void:
	main.save()
	var path: SaveFile = main.save_file
	main.queue_free()
	await process_frame
	await process_frame
	main = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = path
	root.add_child(main)
	sim = main.sim
	await until(func() -> bool: return main.mode == main.Mode.HOME, "the saved home opens")
	main.ideas_on = false
	await wait(3.0)
