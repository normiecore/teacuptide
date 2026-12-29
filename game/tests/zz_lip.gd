extends "res://tests/pastime_kit.gd"
func play() -> void:
	light("day"); main.weather.want = "clear"
	await stand_on("river_mouth")
	var pool: Shore = pastime("kayak")._part()
	main.walker.enter(pool.spot("rope") + Vector2i(3, 1), main.shore.at, main.shore.can_walk)
	await wait(2.5)
	await picture("shore")
	main.hud.visible = false
	main.set_process(false)
	var land := Island.landing(River.PLACE)
	var n := 0
	for v: Array in [[Vector3(0,4,-10), Vector3(0,5,-23)], [Vector3(9,8,-14), Vector3(0,5,-23)], [Vector3(-7,9,-14), Vector3(0,5,-23)], [Vector3(0,16,-14), Vector3(0,5,-26)], [Vector3(-12,6,-6), Vector3(-7,3,-14)]]:
		main.view.position = land * v[0]
		main.view.look_at(land * v[1])
		main.view.fov = 60
		await wait(0.2)
		await picture("v%d" % n)
		n += 1
