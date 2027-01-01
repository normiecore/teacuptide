extends "res://tests/close_test.gd"
## Every odd sock on the line in Washing Cove answers a touch, however many hang there and from wherever they are looked at.
## Only one spot on the line did, and somebody who touched any other sock thought that none could be had.
##   scripts/test.py socks


func _init() -> void:
	OS.set_environment("ONLY", "every_sock_answers")
	OS.set_environment("HALF", "")


func case_every_sock_answers() -> void:
	await calm_home()
	sim.state.places["washing_cove"] = {"visits": 5, "spots": [], "refills_utc": main.clock.now() + 99999.0}
	await go_out("washing_cove")
	var shore: Shore = main.shore
	sim.state.places.washing_cove.visits = 6
	Cove._socks(shore, sim)
	check(Cove.sock_places(shore, sim).size() == 6, "six of them hang there")
	var touched := 0
	for turn: float in [0.0, 0.3, -0.3]:
		for i in 6:
			sim.state.tales.sock = ""
			Cove._socks(shore, sim)
			for off: Vector2 in [Vector2.ZERO, Vector2(7, 8), Vector2(-7, -8)]:
				main.hud.hush()
				main.walker.go([Vector2i(6, 9)] as Array[Vector2i], false)
				await until(func() -> bool: return not main.walker.is_walking(), "walking there")
				main.view.recentre()
				main.view.turn = turn
				await wait(1.2)
				var at := on_screen(shore.global_transform * (Cove.sock_places(shore, sim)[i] - Vector3(0, 0.15, 0))) + off
				if not Rect2(20, 110, 350, 560).has_point(at):
					continue
				sim.state.tales.sock = ""
				await tap_at(at)
				await until(func() -> bool: return Tales.of(sim).sock == "held", "sock %d is taken, turned %.1f, %s beside its middle" % [i, turn, off], 12.0)
				touched += 1
				sim.state.tales.sock = ""
				Cove._socks(shore, sim)
				await wait(0.3)
	print("%d touches" % touched)
	check(touched > 25, "most of them were in the picture: %d" % touched)
	await picture("socks")
	sim.state.tales.sock = "held"
	Cove._socks(shore, sim)
	check(Cove.sock_places(shore, sim).size() == 5, "one fewer hangs there afterwards")
	check(main.stories.points(shore).filter(func(p: Array) -> bool: return p[0] == "socks").size() == 15, "and only what hangs there answers")
