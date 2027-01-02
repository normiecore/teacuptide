extends SceneTree
## The postbox: when it comes, what is in it, and what older homes make of it. The touches are in home_island_test.gd.
##   scripts/test.py post

const NOW := 1790000000.0

var failures: Array[String] = []
var content := Content.new()


func check(ok: bool, what: String) -> void:
	if not ok:
		failures.append(what)


func _initialize() -> void:
	Visits.switched_on = true
	for test: String in ["comes_once", "had_one", "a_friend_first", "flag", "plate", "cards", "mended"]:
		var before := failures.size()
		call("test_" + test)
		print(("ok      " if failures.size() == before else "FAILED  ") + test)
	for f in failures:
		printerr("FAILED: " + f)
	print("Post test passed" if failures.is_empty() else "Post test failed")
	quit(0 if failures.is_empty() else 1)


func home(visits := 3) -> Sim:
	var sim := Sim.new(content, 5)
	sim.start_new(NOW)
	sim.state.visit.number = visits
	return sim


func test_comes_once() -> void:
	var sim := home(1)
	Tides.of(sim).letters = 1
	check(not Post.bring(sim), "nothing on the very first visit")
	sim = home()
	check(not Post.bring(sim), "nor before there is any post")
	Tides.of(sim).letters = 1
	check(Post.bring(sim) and sim.stored_count(Post.ID) == 1, "the first letter brings it")
	check(not Post.bring(sim), "once")
	sim.state.bag.stored_items.clear()
	check(not Post.bring(sim), "and not again when it has been taken apart")


func test_had_one() -> void:
	var sim := home()
	sim.state.erase("post")
	sim.state.bag.stored_items.append({"id": Post.ID, "from_place": "long_sand", "skin": null, "memory": "given", "by": "postie"})
	Tides.of(sim).letters = 9
	check(not Post.bring(sim) and sim.stored_count(Post.ID) == 1, "whoever has one keeps it and gets no second")
	check(Post.of(sim).came, "and isn't asked about again")


func test_a_friend_first() -> void:
	var sim := home()
	Visits.add_pal(sim, Visits.new_code(), "n_wren", NOW)
	check(Post.bring(sim), "a friend brings it too")


func _standing(sim: Sim) -> Dictionary:
	var box := {"id": Post.ID, "uid": sim._uid(), "tile": [3, 3], "turn": 0, "from_place": "long_sand", "skin": null, "placed_utc": NOW, "placed_at": "long_sand", "memory": null}
	sim.state.home.items.append(box)
	return box


func test_flag() -> void:
	var sim := home()
	var box := _standing(sim)
	check(not Post.has_news(sim, box), "down with nothing in it")
	Tides.of(sim).letters = 1
	check(Post.has_news(sim, box), "up for a letter")
	box.look = {"read": 1}
	check(not Post.has_news(sim, box), "down once it is read")
	sim.lines_wait = true
	check(Post.has_news(sim, box), "up for a message")
	sim.lines_wait = false
	check(Post.foot(sim, Vector2i(9, 9)) == Vector2i(3, 3), "parcels go to the box")
	sim.state.home.items.erase(box)
	check(Post.foot(sim, Vector2i(9, 9)) == Vector2i(9, 9), "or where they always went")


func test_plate() -> void:
	var sim := home()
	check(not Post.has_plate(sim), "no plate at first")
	var got := Favours.finish(sim, Post.PLATE, NOW)
	check(got.has("plate") and Post.has_plate(sim) and sim.stored_count(Post.ID) == 0, "eight letters bring a plate, and no second box")


func test_cards() -> void:
	var sim := home()
	for i in Post.MOST + 5:
		Post.card_came(sim, str(i), "Wren")
	check(Post.cards(sim).size() == Post.MOST and Post.cards(sim)[0].p == "5", "the oldest go first")
	Post.card_seen(sim, "7")
	check(Post.cards(sim).size() == Post.MOST - 1, "one that was looked at goes")


func test_mended() -> void:
	for wrong: Variant in [3, [], {"came": 4}, {"cards": "x"}, {"came": true, "cards": [1, {"p": 3}, {"p": "1", "by": "Wren"}]}]:
		var sim := home()
		sim.state.post = wrong
		Mend.home(sim.state, content, NOW)
		var p := Post.of(sim)
		check(p.came is bool and p.cards is Array and p.cards.all(func(c: Variant) -> bool: return c is Dictionary and c.p is String), "mended: " + str(wrong))
