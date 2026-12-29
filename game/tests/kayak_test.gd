extends "res://tests/pastime_kit.gd"
## The ride up from the Green Pool and the river back down (play/pastimes/kayak.gd): pulled down, ridden, steered with a thumb
## and left alone, with what lies on the way, and out again at any moment.
## godot --headless --path game -s res://tests/kayak_test.gd


func play() -> void:
	light("day")
	alone_on_the_water()
	Wildlife.meet(sim, "platypus", 0, main.clock.now())
	await stand_on("river_mouth")
	var k: Pastime = pastime("kayak")
	var pool: Shore = k._part()
	var spot := pool.spot("rope")
	main.walker.enter(spot + Vector2i(1, 0), main.shore.at, main.shore.can_walk)
	await until(func() -> bool: return sim.here() == "green_pool", "at the Green Pool")
	await wait(1.0)
	main.hud.hush()

	# The basket hangs up the rope, for anybody, and three touches bring it down.
	check(not Ways.is_open(sim, "rope"), "long before anybody tells of the rope")
	check(is_instance_valid(k._idle_basket) and k._idle_basket.visible, "the basket can be seen")
	for n in Ways.PULLS:
		k.go_to()
		await until(func() -> bool: return Ways.pulled(sim) == n + 1, "pull %d" % (n + 1), 30.0)
		check(not k.on, "it isn't here yet")
		await wait(1.3)
	await until(func() -> bool: return absf(k._idle_far - k.FIRST) < 0.01, "it comes to the post")
	check(not Ways.can_go(sim, "rope"), "and the way over to the Middle still waits for its story")
	k.go_to()
	await until(func() -> bool: return k.on and k.stage == k.BASKET, "they sit in it")
	check(main.pastimes.now.also().is_empty(), "with nothing said of the Middle")
	await wait(2.0)
	check(k.stage == k.BASKET, "nobody goes up who hasn't asked to")

	# Up, and as long as they like at the top.
	k.next_step().do.call()
	check(k.stage == k.UP, "up it goes")
	await quickly(func() -> bool: return k.stage == k.LANDING, "at the landing")
	check(main.person.global_position.y > 30.0, "high over the pool: %.1f" % main.person.global_position.y)
	await wait(1.2)
	var had: int = int(sim.state.bag.materials.get("clay", 0))
	k.also().do.call()
	check(int(sim.state.bag.materials.clay) == had + 2, "clay and stones lie there")
	check(k.also().is_empty(), "once a tide")
	Shore.pool_down = 1.0
	k.next_step().do.call()
	check(k.stage == k.LANDING, "nobody goes over the fall while the pool is empty")
	Shore.pool_down = 0.0
	k.back()
	check(k.stage == k.BASKET, "they can go back down as they came")
	k._go_up()
	await wait(2.0)
	k.back()
	check(k.stage == k.BASKET, "and from halfway")
	k._go_up()
	k._be_there()
	check(k.stage == k.LANDING, "somebody who knows the ride can skip it")

	# Down the river with a thumb.
	await wait(1.2)
	k.next_step().do.call()
	check(k.stage == k.RUN and k._guide != null, "off, with the platypus ahead")
	await wait(1.0)
	var size: Vector2 = root.get_visible_rect().size
	var was: float = k.boat.u
	await stroke([size * Vector2(0.4, 0.7), size * Vector2(0.75, 0.7)], 0.3, false)
	await wait(0.8)
	check(k.boat.u > was + 0.4, "a thumb held to the right goes right: %.2f to %.2f" % [was, k.boat.u])
	check(k.boat.push > 0.9, "and paddles")
	touch(size * Vector2(0.75, 0.7), false)
	await wait(0.2)
	check(not is_finite(k._pull), "let go, and the river has them")
	await quickly(func() -> bool: return k.stage == k.POOL, "over the fall and in the pool", 150.0)
	check(int(k.kept().runs) == 1, "it is counted")
	await quickly(func() -> bool: return k._t > k.DRIFTS + 0.5, "at the bank")
	k.next_step().do.call()
	check(k.stage == k.BASKET, "up again, straight away")
	k._go_up()
	k._be_there()
	await wait(1.1)
	k._push_off()
	await wait(1.0)
	k.leave()
	await process_frame
	check(main.mode == main.Mode.SHORE and main.shore.can_walk(main.walker.tile) and sim.here() == "green_pool", "and out in the middle of it, on ground that can be stood on")
	check(main.person.grip.is_empty() and main.person.action == "" and absf(main.person.scale.x - 0.95) < 0.001, "with nothing in their hands")
	check(main.island.stream.visible, "the river from afar is back")
	await wait(0.5)
	check(not is_instance_valid(k._root), "and nothing of the other is left")

	# With the story told, the same basket goes on over the hill.
	Ways.early = ["rope"]
	sim.state.places.middle = {"visits": 1, "last_utc": main.clock.now(), "spots": [], "refills_utc": 0.0}
	k.start()
	await wait(0.5)
	main.hud.hush()
	k.also().do.call()
	await until(func() -> bool: return sim.here() == "middle" and main.mode == main.Mode.SHORE, "over the hill", 60.0)
	Ways.early = []
	await through_file()
	check(int(pastime("kayak").kept().runs) == 1 and bool(pastime("kayak").kept().up), "kept with the home")


## Without a picture: the river carries anybody down, whatever they do.
func alone_on_the_water() -> void:
	var on := Node3D.new()
	root.add_child(on)
	for how: String in ["alone", "left", "right", "to and fro", "straight"]:
		var boat := KayakBoat.new(main.look, on, 0)
		boat.put(3.1, -1.75)
		var t := 0.0
		var slowest := 9.0
		var hits := 0
		var in_stone := 0
		while boat.s < River.long() - 0.5 and t < 300.0:
			var pull := INF
			match how:
				"left": pull = -1.0
				"right": pull = 1.0
				"to and fro": pull = signf(sin(t * 0.8))
				"straight": pull = 0.0
			var before := boat.s
			boat.go(1.0 / 60.0, pull)
			boat.step(1.0 / 60.0)
			t += 1.0 / 60.0
			if t > 3.0:
				slowest = minf(slowest, (boat.s - before) * 60.0)
			hits += int(boat.bumped != "")
			if boat.bumped != "" and how == "alone":
				print("%s at %.1f, %.2f aside" % [boat.bumped, boat.s, boat.u])
			for r: Array in River.STONES:
				in_stone += int(Vector2(boat.u - r[1], boat.s - r[0]).length() < r[2] * 0.6)
			if absf(boat.u) > River.wide(boat.s) - 0.2:
				check(false, "%s: on the bank at %.1f" % [how, boat.s])
				break
		print("%s: %.0f s, slowest %.2f m/s, %d bumps" % [how, t, slowest, hits])
		check(t < 240.0 and slowest > 0.25, "%s: gets there (%.0f s, slowest %.2f)" % [how, t, slowest])
		check(in_stone < 30, "%s: goes round the stones (%d)" % [how, in_stone])
		if how == "alone":
			check(hits == 0, "left alone it touches nothing (%d)" % hits)
		boat.free_it()
	on.queue_free()
