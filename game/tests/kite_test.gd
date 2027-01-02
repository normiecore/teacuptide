extends "res://tests/home_base.gd"
## Up with the kite over Grass Shoulder, alone: to the post, off the hill, once round, and down again. All the way the view
## turns slowly, never tips, and keeps out of the ground.
##   godot --headless --path game -s res://tests/kite_test.gd

const Flight := preload("res://play/kite_flight.gd")


func play() -> void:
	_path()
	sim.state.people.get_or_add("holiday", {})["talks"] = 1
	Outings.did(sim, "kite", 1.0)
	sim.state.crab.place = "grass_shoulder"
	sim.mark_seen("shore")
	sim.state.places.get_or_add("grass_shoulder", {"spots": [], "refills_utc": 0.0}).visits = 1
	main.light_override = "day"
	await wait(0.5)
	main.ashore.go_down()
	await until(func() -> bool: return main.shore != null and main.mode == main.Mode.SHORE, "ashore", 30.0)
	main.hud.close()
	var k: Pastime = main.pastimes.named("kite")
	check(k.to_see().is_finite(), "its post stands on the beach")
	k.go_to()
	await until(func() -> bool: return k.on, "they sit on the swing", 30.0)
	check(k._mate != null, "somebody from the island comes along")
	check(k._roo == null and k._eagle == null, "no animal is there that hasn't been met")
	await wait(1.5)
	k.next_step().do.call()
	await _steady(k, 50.0, "going up")
	check(k._said > 0, "and says something")
	k.t = 120.0
	k._cut = true
	await wait(0.2)
	await _steady(k, 6.0, "going round")
	_seeds(k)
	k._cut = true
	await wait(0.2)
	k.next_step().do.call()
	await _steady(k, Flight.LANDS * k.SEEN_LANDING - 0.5, "coming down")
	await until(func() -> bool: return not k.on, "they are down", 15.0)
	await wait(0.5)
	check(main.person.global_position.y < 8.0, "on the ground")
	check(absf(main.person.global_basis.y.normalized().y - 1.0) < 0.01, "and upright")
	check(Outings.times(sim, "kite") == 2, "it counts as an outing once")
	check(Outings.pages(sim).size() == 1 and OutingPage.rows(sim)[0].id == "kite", "and leaves a page in the book")
	check(int(sim.state.bag.seeds.get(KiteSeeds.RARE, 0)) == 1 and int(sim.state.bag.seeds.get("paper_daisy", 0)) >= 9, "what was in the basket is in the satchel")
	k.start()
	await wait(0.5)
	k.leave()
	await wait(0.5)
	check(not is_instance_valid(k._root) and Outings.times(sim, "kite") == 2, "sitting down and getting off is nothing")


## Alone, whoever came along does the second half of a seed head. Ten fit in the basket, and all go home.
func _seeds(k: Pastime) -> void:
	var s: KiteSeeds = k.seeds
	var head := 95
	k.t = s._born(19) + 5.0
	s.step(0.0, k.t, Vector3.ZERO, false)
	check(KiteSeeds.is_head(head) and head in s.about(k.t), "a seed head drifts past")
	check(k._did("h", head, "me"), "one touch holds it")
	k.t += k.SHAKES + 0.1
	k._step_seeds(0.0)
	check(s._shaken.has(head), "and whoever is along shakes it")
	k.t += 0.5
	s.step(0.0, k.t, Vector3.ZERO, false)
	check(s.plant_of(head + 1) == KiteSeeds.RARE and k._did("c", head + 1, "me"), "there is a rare one in it, this far on")
	check(not k._did("c", head + 1, "me"), "which is caught once")
	for i in 20:
		s.basket.append("paper_daisy")
	s.basket = s.basket.slice(0, KiteSeeds.MOST)
	k._did("c", head + 2, "me")
	check(s.basket.size() == KiteSeeds.MOST, "no more go in than fit")


## Everywhere on the way it is high over whatever lies under it.
func _path() -> void:
	var low := INF
	var fast := 0.0
	for i in 400:
		var t := 8.0 + i * 0.5
		var p := Flight.at(t)
		low = minf(low, p.y - Flight.ground(p.x, p.z))
		fast = maxf(fast, p.distance_to(Flight.at(t + 0.5)) * 2.0)
	check(low > 2.5, "nothing is in its way: %.1f m" % low)
	check(fast < 4.5, "it is never fast: %.1f m a second" % fast)


## The view while `seconds` go by: how fast it turns, and whether the horizon stays level. The one melt isn't counted.
func _steady(k: Pastime, seconds: float, what: String) -> void:
	var turns := 0.0
	var when := 0.0
	var tips := 0.0
	var under := INF
	var was: Vector3 = -main.view.global_basis.z
	var passed := 0.0
	while passed < seconds and k.on:
		await process_frame
		var dt := root.get_process_delta_time()
		passed += dt
		var cam: Camera3D = main.view
		var now := -cam.global_basis.z
		var by := rad_to_deg(was.angle_to(now)) / maxf(dt, 0.001)
		if not (k.stage == k.FLY and k.t < k.LIFTED + 1.0):
			if by > turns:
				turns = by
				when = k.t
		was = now
		tips = maxf(tips, absf(cam.global_basis.x.y))
		under = minf(under, cam.global_position.y - Island.ground(cam.global_position.x, cam.global_position.z))
	check(turns < 7.0, "%s, the view turns slowly: %.1f degrees a second at %.1f" % [what, turns, when])
	check(tips < 0.01, "%s, the horizon is level: %.3f" % [what, tips])
	check(under > 1.0, "%s, the view is clear of the ground: %.1f m" % [what, under])
