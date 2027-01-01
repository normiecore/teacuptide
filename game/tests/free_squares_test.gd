extends "res://tests/faults.gd"
## What is carried goes to the square that is seen under it, also from the side and from behind, where a higher part of the
## garden lies near. The free squares have a line round them meanwhile. Where nothing fits, or no ground can be laid, it says why.
##   scripts/test.py free_squares


func bare(items: Array) -> void:
	var s: Dictionary = Homes.full(main.content)
	s.home.items = []
	s.home.plants = []
	s.home.next_uid = 1
	for i: Array in items:
		s.home.items.append({"id": i[0], "from_place": "long_sand", "skin": null, "uid": int(s.home.next_uid), "tile": [i[1], i[2]], "turn": 0, "placed_utc": 0.0, "placed_at": "long_sand", "memory": null})
		s.home.next_uid = int(s.home.next_uid) + 1
	await open_home(s)


func lift(uid: int) -> void:
	var one: Dictionary = sim.by_uid(uid)
	main.hands.lift({"id": one.id, "how": "move", "thing": one, "plant": false, "turn": 0, "uid": uid}, main.home.things[uid])


func seen_at(t: Vector2i, up := 0.0) -> Vector2:
	return main.view.unproject_position(main.home.to_global(main.home.tile_middle(t) + Vector3(0, up, 0)))


func under(at: Vector2) -> Variant:
	return main.home.tile_under(main.view.project_ray_origin(at), main.view.project_ray_normal(at))


func _level_under(at: Vector2) -> String:
	var t: Variant = under(at)
	return sim.terrace_of(t) if t != null else ""


## No row that is in sight is passed over for the ground above it (a tester couldn't use one, 30 December).
func case_every_square_in_sight() -> void:
	await bare([["stool", 3, 2]])
	for turn: float in [0.0, PI * 0.5, PI, -PI * 0.5]:
		main.view.turn = turn
		main.view.zoom = main.view.limits()[1]
		await wait(2.0)
		lift(1)
		var tried := 0
		var wrong := {}
		for level: String in sim.state.home.terraces:
			for t: Vector2i in sim.tiles_of(level):
				var at := seen_at(t, 0.85)
				if not Rect2(10, 60, 370, 660).has_point(at) or not [-12.0, 0.0, 12.0].all(func(by: float) -> bool: return _level_under(seen_at(t) + Vector2(0, by)) == level):  # Well in sight, not through a gap.
					continue
				main.hands.finger = at + Vector2(0, Hands.ABOVE)
				main.hands.carrying.merge({"moved": 200.0, "settles": 0.0}, true)
				var was: Dictionary = main.view.kept()
				main.hands._carry(0.0)
				main.view.slide = was.slide
				tried += 1
				if main.hands.carrying.tile != t:
					wrong[t] = main.hands.carrying.tile
		main.hands.cancel()
		print("  from %.1f: %d squares, %d went elsewhere %s" % [turn, tried, wrong.size(), wrong])
		check(tried > 30 and wrong.is_empty(), "each takes what is over it, seen from %.1f: %s" % [turn, wrong])


func case_the_free_ones_show() -> void:
	await bare([["stool", 3, 2], ["bench", 0, 0], ["storehouse", 3, 4]])
	var at := seen_at(Vector2i(3, 2), 0.3)
	touch(at, true)
	await wait(Hands.HOLD + 0.2)
	await carry(at, seen_at(Vector2i(2, 2), 0.85) + Vector2(0, Hands.ABOVE))
	check(main.hands.busy(), "the stool is in the hand")
	var n: int = main.hands.free.count()
	check(n == 36 - sim.cells("bench", Vector2i(0, 0), 0).size() - 4, "a line round every free square of that part: %d" % n)
	await picture("free")
	touch(seen_at(Vector2i(2, 2), 0.85) + Vector2(0, Hands.ABOVE), false)
	await wait(1.0)
	check(main.hands.free.count() == 0, "and gone with the hand empty")


## Free squares, but never enough side by side.
func case_it_says_what_it_needs() -> void:
	var items := []
	await bare([])
	for level: String in sim.state.home.terraces:
		for t: Vector2i in sim.tiles_of(level):
			if (t.x + t.y) % 2 == 0:
				items.append(["stool", t.x, t.y])
	await bare(items)
	var why: String = main.hands._why_not({"id": "storehouse", "plant": false, "turn": 0})
	check(why.contains("2 by 2 squares"), "how much room it needs: %s" % why)
	why = main.hands._why_not({"id": "stool", "plant": false, "turn": 0})
	check(not why.contains("squares,"), "one that is small hears nothing of that: %s" % why)


## The only gap lies the other way round. What comes out of the satchel turns itself to fit.
func case_it_turns_to_fit() -> void:
	await bare([])
	var items := []
	for level: String in sim.state.home.terraces:
		for t: Vector2i in sim.tiles_of(level):
			if t not in [Vector2i(2, 2), Vector2i(2, 3)]:
				items.append(["stool", t.x, t.y])
	await bare(items)
	check(main.content.size_of("bench", 0) == Vector2i(2, 1), "a bench is wider than deep")
	sim.state.bag.stored_items.append({"id": "bench", "from_place": "long_sand", "skin": null, "memory": null})
	main.hands.finger = seen_at(Vector2i(2, 2))
	main.hands.take_out("stored", "bench")
	check(main.hands.carrying.get("fits", []) == [Vector2i(2, 2)], "it has found the gap: %s, turned %s" % [main.hands.carrying.get("fits"), main.hands.carrying.get("turn")])
	main.hands.cancel()


## The highest parts can't be made larger. Drawing there says so, and where the garden can go on.
func case_where_the_garden_ends() -> void:
	await bare([["storehouse", 11, -1]])
	sim.mark_seen("drew_ground")
	main.build.open()
	await wait(2.0)
	main.build.tab = 0
	main.build.what = "grass"
	main.build._mark_out()
	await wait(1.0)
	var lower := seen_at(Vector2i(10, 1))
	check(main.build.ends_at(lower), "the garden at the side has no more room")
	check(not main.build.ends_at(seen_at(Vector2i(5, 3))), "and the first one has")
	check(not main.build.ends_at(seen_at(Vector2i(2, 2))), "nor is there an edge in the middle")
	await picture("ends")
