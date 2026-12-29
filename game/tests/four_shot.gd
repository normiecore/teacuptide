extends "res://tests/together_test.gd"
## What four people together cost to draw, on the host's phone, with everybody dressed, three lines out and as much as can
## be going on: in the garden, and at each landing and what lies behind it. Counted all the way round.
##   xvfb-run godot --rendering-driver opengl3 --rendering-method gl_compatibility --fixed-fps 60 --path game -s res://tests/four_shot.gd -- OUT

const WAYS := 8

var most := [0, 0]


func _initialize() -> void:
	await set_up(["ann", "ben", "cat", "dee"])
	await play([together, garden, beaches])
	print("MOST %d draws, %d triangles" % most)
	finish("Four shot")


func together() -> void:
	put("potters_wheel")
	put("workbench")
	for who: String in phones:
		phones[who].sim.state.bag.materials.merge({"stone": 30, "driftwood": 30, "fibre": 20, "clay": 10}, true)
		Fishing.take_along(phones[who].sim)
	await gather(["ben", "cat", "dee"])


func count(what: String) -> void:
	var main: Node = phones.ann.main
	var worst := [0, 0]
	var alone := [0, 0]
	var heavy := 0
	for i in WAYS:
		main.view.turn = i * TAU / WAYS
		await wait(1.2)
		var with := await _drawn()
		var friends: Array = company("ann").people.values().map(func(g: Company.Guest) -> PersonModel: return g.person)
		for p: PersonModel in friends:
			p.scale = Vector3.ONE * 0.0001
			p.process_mode = Node.PROCESS_MODE_DISABLED
			p.position.y -= 50.0
		var without := await _drawn()
		for p: PersonModel in friends:
			p.scale = Vector3.ONE * 0.95
			p.process_mode = Node.PROCESS_MODE_INHERIT
			p.position.y += 50.0
		if with[1] > worst[1]:
			heavy = i
		for k in 2:
			worst[k] = maxi(worst[k], with[k])
			alone[k] = maxi(alone[k], without[k])
			most[k] = maxi(most[k], with[k])
	main.view.turn = heavy * TAU / WAYS  # As on a phone, where look/budget.gd sees every picture.
	show_screen(phones.ann, true)
	await wait(5.0)
	var kept := await _drawn()
	main.view.turn = 0.0
	print("COST %-26s %4d draws %7d triangles   without friends %4d %7d   once the budget has seen it %4d %7d" % [what, worst[0], worst[1], alone[0], alone[1], kept[0], kept[1]])
	await wait(1.0)
	await picture("ann", what)


func _drawn() -> Array:
	show_screen(phones.ann, true)
	for i in 3:
		await RenderingServer.frame_post_draw
	var out := [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)]
	show_screen(phones.ann, false)
	return out


func garden() -> void:
	await count("garden")


func beaches() -> void:
	var ann: Node = phones.ann.main
	var guests := ["ben", "cat", "dee"]
	for place: String in ann.ashore.shores:
		var crab: Dictionary = phones.ann.sim.state.crab
		if ann.shore:
			ann.ashore.go_up()
			await until(func() -> bool: return ann.mode == ann.Mode.HOME, "up", 40.0)
			for who: String in guests:
				if phones[who].main.shore:
					away(who).go_up()
		crab.place = place
		crab.next_place = ""
		phones.ann.sim.dirty = true
		await wait(6.0)
		ann.ashore.go_down()
		await until(func() -> bool: return ann.mode == ann.Mode.SHORE, "Ann is down at " + place, 40.0)
		for who: String in guests:
			away(who).go_down()
		await until(func() -> bool: return guests.all(func(w: String) -> bool: return phones[w].main.shore != null and phones[w].main.mode == phones[w].main.Mode.VISITING), "all down", 60.0)
		for who: String in guests:
			phones[who].main.pastimes.named("fishing").go_to_nearest()
		await wait(8.0)
		await count(place)
		for part: Shore in ann.shore.parts().slice(1):
			var origin: Vector2i = Shore.ORIGIN[part.place]
			var tile := origin + Vector2i(8, 8)
			for r in 8:
				var ring := []
				for x in range(-r, r + 1):
					for y in range(-r, r + 1):
						if ann.shore.can_walk(tile + Vector2i(x, y)):
							ring.append(tile + Vector2i(x, y))
				if not ring.is_empty():
					tile = ring[0]
					break
			for who: String in guests:
				if phones[who].main.pastimes.is_on():
					phones[who].main.pastimes.leave()
			for n in 4:
				var who: String = ["ann", "ben", "cat", "dee"][n]
				var at := tile + [Vector2i.ZERO, Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)][n] as Vector2i
				var m: Node = phones[who].main
				m.walker.enter(at if m.shore.can_walk(at) else tile, m.shore.at, m.shore.can_walk)
			await wait(4.0)
			await count(part.place)
