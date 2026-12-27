extends "res://tests/faults.gd"
## Nothing big stays between the player and the eye, wherever they stop and whichever way the view has been turned.
##   scripts/test.py clear_view


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	pictures = args[0] if args.size() else ""


## Turns the view to one of twelve sides and lets it settle.
func look_from(side: int) -> Vector3:
	main.view.recentre()
	main.view.turn = wrapf(side * TAU / 12.0, -PI, PI)
	for i in 3:
		main.view.cut()
		await process_frame
	return main.view.global_position


## Which of the big things that never move aside hides the player from here, hat and middle.
func hidden_by(eye: Vector3) -> String:
	var shore: Shore = main.shore
	var from := shore.to_local(eye)
	for part in shore.drawn():
		for big: Array in part._big:
			if not big[0].is_visible_in_tree():
				continue
			var hidden := 0
			for up: float in [0.5, 1.3]:
				var to := shore.to_local(main.person.global_position + Vector3(0, up, 0))
				var hit: Dictionary = big[1].intersect_segment(from, to)
				hidden += int(not hit.is_empty() and hit.position.distance_to(to) > 0.5)
			if hidden == 2:
				return big[0].name
	return ""


## The turf over the burrows filled the picture for whoever stood on the steps beside it and looked out to sea.
func case_no_roof_or_rock_in_front() -> void:
	for place: String in ["grass_shoulder", "sounding_caves"]:
		await everything_open(place)
		var stops := 0
		var hidden := []
		for y in 14:
			for x in 16:
				var t := Vector2i(x, y)
				if not main.shore.can_walk(t) or (x + y) % 2 and y > 3:
					continue
				main.walker.enter(t, main.shore.at, main.shore.can_walk)
				for side in 12:
					var what := hidden_by(await look_from(side))
					stops += 1
					if what != "":
						hidden.append([what, t, side])
		print("%s: hidden from %d of %d sides: %s" % [place, hidden.size(), stops, hidden])
		check(stops > 400 and hidden.size() <= stops / 100, "%s: the player is hidden from %d of %d sides: %s" % [place, hidden.size(), stops, hidden])


## By the signpost at the Caves the hill behind showed no more of somebody than a hat.
func case_a_hill_shows_more_than_a_hat() -> void:
	await everything_open("sounding_caves")
	for t: Vector2i in [Vector2i(2, 12), Vector2i(3, 12), Vector2i(3, 13)]:
		main.walker.enter(t, main.shore.at, main.shore.can_walk)
		for side in 12:
			var eye := await look_from(side)
			var to: Vector3 = main.person.global_position + Vector3(0, 0.6, 0)
			var shut := 0.0
			for i in range(8, 60):
				var p := to.lerp(eye, i / 60.0)
				shut = maxf(shut, main._floor_under(p) - p.y)
			check(shut <= 0.0, "at %s from side %d the ground is %.2f m in the way" % [t, side, shut])


## The great stone rolled away behind whoever had asked for it.
func case_the_stone_is_seen_to_roll() -> void:
	await home_at("sounding_caves")
	await down()
	for turned: float in [0.0, PI]:
		main.shore.extras.boulder.position = Headland.boulder_at(false)
		main.walker.enter(Vector2i(11, 10), main.shore.at, main.shore.can_walk)
		main.view.recentre()
		main.view.turn = turned
		main.view.cut()
		await wait(0.5)
		main.stories._roll(main.shore)
		await until(func() -> bool: return main.shore.extras.boulder.position.distance_to(Headland.boulder_at(false)) > 1.0, "it rolls", 10.0)
		var at: Vector3 = main.shore.extras.boulder.global_position
		check(not main.view.is_position_behind(at) and Rect2(0, 60, 390, 640).has_point(main.view.unproject_position(at)), "from %.1f it is in the picture as it goes: %s" % [turned, main.view.unproject_position(at)])
		await picture("rolls_%d" % int(turned))
		await wait(4.0)
