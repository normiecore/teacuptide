extends "res://tests/home_base.gd"
## Reads, plays, opens, sits on and writes in everything the island gives, by touch alone.
## godot --headless --path game --fixed-fps 160 -s res://tests/home_island_test.gd


func play() -> void:
	for part: String in OS.get_environment("ONLY").split(",") if OS.has_environment("ONLY") else ["signs", "music", "post", "case", "map", "pegs", "notebook", "boots"]:
		sim.state.home.items = []
		main.home.refresh()
		await call(part)


func says(what: String) -> Callable:
	return func() -> bool: return what in main.hud.toast_text()


func signs() -> void:
	put("teacup_sign", Vector2i(2, 1))
	put("somebody_sign", Vector2i(1, 3))
	await tap_thing("teacup_sign", Vector3(0, 1.0, 0))
	await until(says("Sails with the tide"), "the old board is read")
	await picture("teacup")
	await tap_thing("somebody_sign", Vector3(0, 1.0, 0))
	await until(says("SOMEBODY LIVES HERE"), "and the new one")
	check(main.crab.happy > 0.0, "the crab looks up")
	await wait(0.5)
	await picture("somebody")


func music() -> void:
	put("music_stand", Vector2i(2, 2))
	await tap_thing("music_stand", Vector3(0, 0.95, 0))
	await until(func() -> bool: return main.crabs._notes.size() > 0, "a phrase begins")
	await until(func() -> bool: return main.crabs._notes.is_empty(), "and ends")
	await tap_thing("music_stand", Vector3(0, 0.95, 0))
	var stand := thing("music_stand")
	await until(func() -> bool: return not main.home.part_of(int(stand.uid), "page").basis.is_equal_approx(Basis.IDENTITY), "the page turns")
	await picture("music")
	for i in 6:
		await tap_thing("music_stand", Vector3(0, 0.95, 0))
		await wait(1.6)
	check(says("last page").call(), "eight phrases to the end")


func post() -> void:
	put("postbox", Vector2i(2, 2))
	Tides.of(sim).letters = 0
	main.home.refresh()
	await tap_thing("postbox", Vector3(0, 1.0, 0))
	await until(says("Empty so far"), "no letters yet")
	Tides.of(sim).letters = 2
	main.home.refresh()
	var flag := func() -> float: return main.home.part_of(int(thing("postbox").uid), "flag").rotation.x
	check(absf(flag.call()) < 0.1, "the flag goes up for a letter")
	await wait(0.6)
	await picture("post")
	await tap_thing("postbox", Vector3(0, 1.0, 0))
	await until(func() -> bool: return main.tides.page != null and is_instance_valid(main.tides.page) and main.hud.is_open(), "the letters are laid out")
	await picture("letters")
	main.crabs.close_book()
	main.home.refresh()
	check(flag.call() > 1.0, "and the flag is down once they are read")
	await wait(0.5)
	await _post_from_friends(flag)


## A friend, and something of each kind that has come.
func _post_from_friends(flag: Callable) -> void:
	Visits.switched_on = true
	var pal := Visits.add_pal(sim, Visits.new_code(), "n_wren", main.clock.now())
	check(not pal.is_empty(), "there is a friend")
	var parcel := Friends.leave_parcel(sim, {"kind": "material", "id": "driftwood", "n": 2}, Post.foot(sim, Vector2i(6, 6)), "n_wren", main.clock.now())
	var far := Vector2(Sim.tile_of(parcel) - Vector2i(2, 2))
	check(not parcel.is_empty() and far.length() <= 2.3, "a parcel stands at the foot of the box")
	var card: Dictionary = main.pictures.keep_given("{}", {}, "Wren")
	Post.card_came(sim, card.id, "Wren")
	Post.card_came(sim, "12", "Wren")  # One that isn't on this phone.
	await until(func() -> bool: return absf(flag.call()) < 0.1, "the flag goes up by itself")
	await tap_thing("postbox", Vector3(0, 1.0, 0))
	await until(func() -> bool: return main.hud.is_open(), "the post is laid out")
	await wait(0.4)
	await picture("post_list")
	check(main.furniture.sets.island._post_rows(thing("postbox")).size() == 3, "a row for the parcel, the picture and the letters")
	check(Post.cards(sim).size() == 1, "and a card that isn't here is let go")
	Post.card_seen(sim, card.id)
	main.hud.close()
	sim.state.home.items.erase(sim.by_uid(int(parcel.uid)))
	main.home.refresh()
	await until(func() -> bool: return flag.call() > 1.0, "and it goes down again")
	Favours.finish(sim, "f_post", main.clock.now())
	main.home.refresh()
	await wait(0.4)
	await picture("post_plate")


func case() -> void:
	sim.state.bag.keepsakes = ["k_glass_float", "s_teapot"]
	put("old_case", Vector2i(2, 2))
	await tap_thing("old_case", Vector3(-0.2, 0.35, 0))
	await until(func() -> bool: return main.person.action == "sit", "the suitcase is sat on")
	await wait(0.6)
	await picture("case_seat")
	await tap_thing("old_case", Vector3(-0.2, 0.35, 0))
	await tap_on_cloth("keepsake", "k_glass_float")
	await tap_on_cloth("keepsake", "s_teapot")
	await until(func() -> bool: return Shelf.shows(thing("old_case")).size() == 2, "it holds keepsakes")
	check(thing("old_case").look.open and main.person.action == "", "and stands open, with nobody on it")
	check(Berg.has_keepsake(sim, "k_glass_float"), "which the home still counts as its own")
	await wait(1.0)
	await picture("case_open")
	var again := SaveFile.decode(SaveFile.encode(sim.state))
	check(Shelf.shows(again.home.items[0]).size() == 2, "it is saved")
	await tap_thing("old_case", Vector3(-0.25, 0.22, -0.10))
	await until(func() -> bool: return "k_glass_float" in sim.state.bag.keepsakes, "a touch takes one out")
	main.walker.go([Vector2i(5, 5)] as Array[Vector2i], false)
	await until(func() -> bool: return thing("old_case").get("look") == null, "it shuts when they have gone")
	main.furniture.put_away(thing("old_case"))
	sim.put_away(thing("old_case"))
	main.home.refresh()
	check("s_teapot" in sim.state.bag.keepsakes, "putting it away gives back what was in it")


func map() -> void:
	put("map_table", Vector2i(2, 2))
	sim.state.crab.nudged_this_stop = false
	sim.pickups(sim.state.crab.place, main.clock.now())
	sim.state.places[sim.state.crab.place].visits = 1  # Or it asks first whether they mean to leave without a look.
	await tap_thing("map_table", Vector3(-0.2, 0.75, 0))
	await until(says("is at"), "it says where the crab is")
	await wait(0.6)
	await picture("map")
	var to: String = main.travel.ring()[0]
	main.furniture.sets.island._touch_map(thing("map_table"), on_screen(main.home.things[int(thing("map_table").uid)].global_transform * (load("res://look/models/home/island.gd").PLACES[to] + Vector3(0, 0.05, 0))))
	await until(func() -> bool: return main.travel.seated, "and a touch on the next place goes to ask", 30.0)
	await until(func() -> bool: return sim.state.crab.nudged_this_stop, "the crab is asked", 30.0)
	await until(func() -> bool: return not main.travel.busy, "and answers", 30.0)
	main.travel.leave()
	await wait(1.0)
	main.hud.close()  # What the crab said about it.
	await wait(1.0)


func pegs() -> void:
	put("peg_basket", Vector2i(2, 2))
	Wardrobe.find(sim, "straw_hat", main.clock.now())
	var hat: Dictionary = Wardrobe.items(sim).filter(func(i: Dictionary) -> bool: return i.id == "straw_hat")[0]
	await tap_thing("peg_basket", Vector3(0, 0.26, 0))
	await picture("pegs")
	await tap_on_cloth("garment", str(int(hat.uid)))
	await until(func() -> bool: return worn("head") == "straw_hat", "a hat out of the basket goes on")
	await close_cloth()


func notebook() -> void:
	put("writing_box", Vector2i(2, 2))
	sim._event("cooked", "green_soup", main.clock.now() - 90000.0)
	sim._event("place", "washing_cove", main.clock.now())
	await tap_thing("writing_box", Vector3(0, 0.49, 0))
	await until(says("Washing Cove"), "it remembers the last place")
	check(says("Green soup").call() and main.hud.toast_text().count("\n") == 2, "and the two things before that: %s" % main.hud.toast_text())
	await picture("notebook")
	for e: String in ["made", "grown", "cooked", "sewed", "place", "tide", "wonder", "nonsense"]:
		sim._event(e, "no_such_thing", main.clock.now())
	check(main.furniture.sets.island.remembered(3).size() == 3, "what it doesn't know it leaves out")


func boots() -> void:
	put("flower_boots", Vector2i(2, 2))
	await tap_thing("flower_boots", Vector3(0.02, 0.3, 0))
	for id: String in ["pigface", "beach_glory", "pigface"]:
		await tap_on_cloth("gift", id)
	await until(func() -> bool: return Holds.count(thing("flower_boots")) == 3, "a flower in every boot")
	await wait(1.0)
	await picture("boots")
	await tap_thing("flower_boots", Vector3(-0.26, 0.3, 0))
	await touch_button("take")
	await until(func() -> bool: return Holds.count(thing("flower_boots")) == 2, "and one comes out again")
