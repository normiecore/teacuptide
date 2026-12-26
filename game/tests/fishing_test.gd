extends "res://tests/pastime_kit.gd"
## Fishing, from the rod coming off its foot to somebody new in the crab's shell. See play/pastimes/fishing.gd.

const PLACES := ["long_sand", "river_mouth", "green_pool", "washing_cove", "grass_shoulder", "sounding_caves"]


## Nothing is drawn between two pictures, which takes most of the time. Needs --fixed-fps.
func picture(what: String) -> void:
	if pictures == "":
		return
	RenderingServer.render_loop_enabled = true
	for i in 5:
		await process_frame
	await super(what)
	RenderingServer.render_loop_enabled = false


func play() -> void:
	RenderingServer.render_loop_enabled = pictures == ""
	sim.state.crab.leaves_utc = main.clock.now() + 9e6
	Calm.part(sim, "cup").told = true
	if wants("rod"):
		await _rod_comes_along()
	Unfold.met_alone(sim, Fishing.PART, main.clock.now())
	Fishing.of(sim).told = {"open": true, "taken": true, "cast": true}
	if wants("spots"):
		await _every_spot()
	if wants("trip"):
		await _a_trip()
	if wants("home"):
		await _home_again()
	if wants("pail"):
		await _a_larger_one()
	if wants("gear"):
		await _further_and_smaller()
	if wants("sea"):
		await _open_sea()
	if wants("giant"):
		await _a_giant()
	if wants("chance"):
		_chances()


func _rod_comes_along() -> void:
	var cup := pastime("cup")
	cup.start()
	await wait(1.0)
	check(cup.also().is_empty(), "nobody is told of the rod before its turn")
	Unfold.met_alone(sim, Fishing.PART, main.clock.now())
	await wait(1.0)
	check(not cup.also().is_empty(), "then it can be taken along")
	await picture("rod_1_offer")
	cup.also().do.call()
	await wait(0.3)
	check(Fishing.is_along(sim) and not cup.on, "it is in the bag")
	await wait(1.4)
	await picture("rod_2_gone")
	main.satchel.open()
	await wait(0.8)
	check(main.hud.cloth.things.any(func(t: Dictionary) -> bool: return t.kind == "rod"), "and lies in the satchel")
	await picture("rod_3_satchel")
	main.hud.close()
	main.hud.cloth.open = false
	await through_file()
	check(cup.is_away(), "it is still along after closing the game")
	cup.start()
	await wait(0.6)
	check(not Fishing.is_along(sim) and cup._rod.visible, "whoever comes for the cup puts it back")
	cup.leave()
	await wait(0.4)


## Each has somewhere to stand, water under it, and a view of the float with nothing in front.
func _every_spot() -> void:
	Fishing.take_along(sim)
	Fishing.of(sim).merge({"net": true, "far": true}, true)
	var fishing := pastime("fishing")
	for landing: String in ["long_sand", "river_mouth", "washing_cove", "grass_shoulder", "sounding_caves"].filter(func(l: String) -> bool: return only.size() < 2 or l in only):
		light("day")
		await stand_on(landing)
		await wait(0.5)
		check(fishing._marks.size() >= 3, "rings are out at %s: %d" % [landing, fishing._marks.size()])
		await picture("spots_%s" % landing)
		for place: String in fishing.SPOTS:
			if Shore.landing_of(place) != landing:
				continue
			for i: int in fishing.SPOTS[place].size():
				var s: Dictionary = fishing.SPOTS[place][i]
				var name := "%s %d" % [place, i]
				var tile := Vector2i(s.from[0], s.from[1])
				check(main.shore.can_walk(tile), "%s has somewhere to stand" % name)
				var at := Vector3(s.at[0], s.get("up", fishing._level(place)), s.at[1])
				check(s.get("with", "") == "net" or main.shore.floor_at(at.x, at.z) < at.y - 0.02, "%s is water: %.2f" % [name, main.shore.floor_at(at.x, at.z)])
				if not main.shore.can_walk(tile):
					continue
				if place != landing:
					sim.walked_in = place
				main.walker.enter(tile, main.shore.at, main.shore.can_walk)
				main.person.position = main.shore.at(tile)
				if s.has("secret"):  # Found by a touch on the water there, with nothing else in the way of it.
					light("night" if s.secret == "jetty" else "day")
					await wait(3.0)  # The view comes to rest.
					if s.secret == "jetty":
						check(fishing._watchers.size() > 0, "somebody comes out to stare at night")
					await picture("found_%s" % s.secret)
					var open := []  # Fingers land all round it, and somebody may be standing before a part of it.
					for k in 17:
						var there: Vector3 = main.shore.global_transform * (at + Vector3(0.45 * (k % 2 + 1), 0, 0).rotated(Vector3.UP, k * TAU / 8.0) * minf(k, 1.0))
						var finger: Vector2 = main.view.unproject_position(there)
						var origin: Vector3 = main.view.project_ray_origin(finger)
						var ray: Vector3 = main.view.project_ray_normal(finger)
						var first: Callable = main.ashore._under_finger(finger, origin, ray).filter(func(o: Array) -> bool: return o[2].get_method() != "tap_passing")[0][2]
						if first.get_object() == main.pastimes and fishing._any_water(origin, ray).get("secret", "") == s.secret:
							open.append([finger, origin, ray])
					check(open.size() >= 5, "enough touches on the water at %s are for it (%d of 17)" % [s.secret, open.size()])
					print("%s: %d of 17 touches" % [s.secret, open.size()])
					if open.is_empty():
						continue
					main.ashore.tap(open[0][0], open[0][1], open[0][2])
					await until(func() -> bool: return fishing.on, "a touch finding %s" % s.secret, 20.0)
					check(fishing.spot.get("secret", "") == s.secret, "a touch on the water finds %s" % s.secret)
					fishing.leave()
					await wait(0.4)
					main.walker.enter(tile, main.shore.at, main.shore.can_walk)
					main.person.position = main.shore.at(tile)
				fishing.spot = fishing._spot(place, i)
				fishing.start()
				await wait(2.6)
				check(fishing.stage == fishing.OUT, "%s can be cast at" % name)
				var float_at: Vector3 = fishing._float.global_position
				var ray: Vector3 = main.view.global_position.direction_to(float_at)
				var clear := func() -> bool: return main.ashore.crab_along(main.view.global_position, ray) > main.view.global_position.distance_to(float_at)
				if not clear.call():
					print("%s: crab %.2f near" % [name, main.ashore.near])
				check(clear.call(), "the crab is not before %s" % name)
				await picture("spot_%s_%d" % [place, i])
				fishing.leave()
				sim.walked_in = ""
				await wait(0.3)
		main.ashore.go_up()
		await quickly(func() -> bool: return main.mode == main.Mode.HOME, "getting home from %s" % landing)


func _a_trip() -> void:
	Fishing.take_along(sim)
	light("dusk")
	await stand_on("long_sand")
	await wait(0.5)
	var fishing := pastime("fishing")
	var mark: Dictionary = fishing._marks[0]
	fishing._go(mark.spot)
	await until(func() -> bool: return fishing.on, "walking up to a ring", 30.0)
	await until(func() -> bool: return fishing._hooked, "somebody pulling", 40.0)
	check(fishing.next_step().get("say") == main.words.what_next.fishing.pull, "it says when to pull")
	await picture("trip_1_pull")
	await wait(6.0)
	check(fishing.stage == fishing.OUT and fishing._hooked, "whoever looked away still has them on the line")
	fishing._pull()
	await wait(0.4)
	await picture("trip_2_up")
	await until(func() -> bool: return fishing.stage == fishing.HELD, "holding it up", 10.0)
	await wait(1.6)
	await picture("trip_3_held")
	check(Wildlife.has_met(sim, fishing.held.id) and Fishing.of(sim).best.has(fishing.held.id), "it is in the book")
	fishing.next_step().do.call()
	await wait(1.6)
	await picture("trip_4_bucket")
	var full := [["sand_whiting", 31.0], ["swallowtail_dart", 40.0], ["mulloway", 84.0], ["mulloway", 128.0]]
	sim.state.fishing.bucket = []
	for f: Array in full.slice(0, 2):
		check(Fishing.keep(sim, {"id": f[0], "cm": f[1], "place": "long_sand", "light": "dusk"}, 1.0), "%s fits" % f[0])
	fishing.held = {"id": "mulloway", "cm": 84.0, "place": "long_sand", "light": "dusk"}
	check(not Fishing.has_room(sim, fishing.held), "a large one takes two places")
	fishing._fish = Animal.make(main.look, "mulloway")
	fishing._fish.scale = Vector3.ONE * 0.84 / FishKit.UNIT
	fishing._root.add_child(fishing._fish)
	fishing._hold_up()
	fishing._look_at_catch()
	await wait(1.6)
	await picture("trip_5_large")
	fishing._into_bucket()
	await wait(0.6)
	check(main.hud.is_open(), "with a full bucket it asks who goes back")
	await picture("trip_6_who")
	fishing._swap(0)
	await wait(0.4)
	check(Fishing.bucket(sim).size() == 2 and Fishing.filled(sim) == 3, "and somebody makes room")
	check(not Fishing.can_go_in({"id": "mulloway", "cm": 128.0}) and Fishing.can_go_in({"id": "longfin_eel", "cm": 128.0}), "the longest stay in the sea, but an eel curls up")
	fishing.leave()
	await wait(0.5)
	main.satchel.open()
	await wait(0.8)
	await picture("trip_7_satchel")
	main.hud.cloth.open = false
	main.ashore.go_up()
	await quickly(func() -> bool: return main.mode == main.Mode.HOME, "getting home")


func _home_again() -> void:
	light("day")
	sim.state.fishing.bucket = [{"id": "sand_whiting", "cm": 31.0, "place": "long_sand", "light": "day", "t": 1.0}, {"id": "yellowfin_bream", "cm": 36.0, "place": "river_mouth", "light": "day", "t": 1.0},
		{"id": "rainbowfish", "cm": 9.0, "place": "green_pool", "light": "dawn", "t": 1.0}, {"id": "from_a_newer_build", "cm": 9.0, "place": "green_pool", "light": "dawn", "t": 1.0}]
	Fishing.take_along(sim)
	await wait(0.6)
	var bucket := pastime("fish_bucket")
	var cup := pastime("cup")
	cup.start()
	await wait(1.5)
	await picture("home_0_beside")
	cup.leave()
	await wait(0.3)
	bucket.start()
	await wait(3.0)
	check(bucket.on and SeaLife.who(sim).get("yellowfin_bream") == null, "a touch on the bucket tips nobody out")
	await picture("home_1_ask")
	bucket.leave()
	await wait(0.4)
	check(Fishing.bucket(sim).size() == 4, "and they stay in it if nobody wants to")
	bucket.start()
	await wait(1.5)
	bucket.next_step().do.call()
	await wait(1.7)
	await picture("home_1_tipping")
	await until(func() -> bool: return not bucket.on, "all of them going in", 20.0)
	check(SeaLife.who(sim).has("yellowfin_bream") and SeaLife.who(sim).rainbowfish.place == "green_pool", "they live in the shell now")
	check(Fishing.bucket(sim).size() == 1, "and whoever this build doesn't know waits in the bucket")
	for id: String in Fishing.all():
		SeaLife.let_in(sim, id, "river_mouth", "day")
	await wait(1.0)
	await picture("home_2_after")
	var room := pastime("sea_room")
	room.enter()
	await until(func() -> bool: return room.on, "going down", 20.0)
	await wait(5.0)
	await picture("home_3_room")
	check(room.says("rainbowfish").contains("Green Pool"), "it says where they came from: %s" % room.says("rainbowfish"))
	room.leave()
	await wait(0.5)
	AnimalBook.tab = "fish"
	for id: String in ["sand_whiting", "mulloway", "old_wife", "rainbowfish"]:
		Fishing.caught(sim, {"id": id, "cm": 30.0, "place": "long_sand", "light": "day"}, main.clock.now())
	KinBook._chosen = true  # Else it opens at those who live here.
	main.wildlife.open_page()
	await wait(1.5)
	await picture("home_4_book")
	main.crabs.close_book()
	for id: String in Fishing.all():
		Wildlife.meet(sim, id, 0, main.clock.now())
	for size: float in Paper.SIZES:
		Paper.text = size
		var wide: float = 336.0 / (3 if size < 1.1 else 2)
		for id: String in Fishing.all():
			var lines := Paper.font("Alegreya", 700).get_multiline_string_size(Wildlife.all()[id].name, HORIZONTAL_ALIGNMENT_LEFT, wide, Paper.pt(15))
			var one := Paper.font("Alegreya", 700).get_height(Paper.pt(15))
			check(lines.x <= wide and lines.y <= one * 2.1, "%s fits under its picture at %s: %s" % [id, size, lines])
		main.wildlife.open_page()
		await wait(0.6)
		await picture("home_5_book_%d" % int(size * 100))
		main.crabs.close_book()
		await wait(0.3)
	Paper.text = Paper.NORMAL
	await wait(0.4)


## A ring further out and a stir in a rock pool say what is missing. It is made at home, and then they can be reached.
func _further_and_smaller() -> void:
	light("day")
	Fishing.take_along(sim)
	Fishing.of(sim).merge({"net": false, "far": false, "pail": true, "n": 2, "bucket": []}, true)
	Fishing.of(sim).told.erase("small")
	Fishing.of(sim).told.erase("far")
	sim.state.bag.materials.merge({"planks": 1, "rope": 0, "driftwood": 2, "fibre": 6}, true)
	await stand_on("long_sand")
	await wait(0.6)
	var fishing := pastime("fishing")
	check(not fishing._marks.any(func(m: Dictionary) -> bool: return m.spot.has("with")), "nothing asks for more at first")
	Fishing.of(sim).n = 8
	await wait(0.6)
	for gear: String in ["net", "far"]:
		var marks: Array = fishing._marks.filter(func(m: Dictionary) -> bool: return m.spot.get("with", "") == gear)
		check(marks.size() == 1, "one ring asks for the %s" % gear)
		fishing._go(marks[0].spot)
		await wait(0.4)
		check(not fishing.on and Fishing.is_wanted(sim, gear), "it can't be fished yet, and says why")
		await picture("gear_%s_not_yet" % gear)
	check(fishing.go_to_nearest(), "the satchel still finds a ring the rod reaches")
	await until(func() -> bool: return fishing.on, "walking there", 30.0)
	check(not fishing.spot.has("with"), "and not one it doesn't")
	fishing.leave()
	main.ashore.go_up()
	await quickly(func() -> bool: return main.mode == main.Mode.HOME, "getting home")
	var bucket := pastime("fish_bucket")
	bucket.start()
	await wait(1.4)
	check(bucket.next_step().get("say", "") == main.words.fishing.gear.net.make, "what there is enough for comes first")
	await picture("gear_make_net")
	bucket.next_step().do.call()
	await wait(0.8)
	check(Fishing.has(sim, "net") and sim.state.bag.materials.fibre == 0, "a net")
	check(bucket.next_step().get("say", "") == main.words.fishing.gear.far.make, "then the rod")
	bucket.next_step().do.call()
	await wait(0.5)
	check(not Fishing.has(sim, "far"), "not without a rope")
	await picture("gear_make_rod")
	sim.state.bag.materials.merge({"planks": 2, "rope": 1}, true)
	bucket.next_step().do.call()
	await wait(0.8)
	check(Fishing.has(sim, "far") and not bucket.on, "a longer rod")
	await through_file()
	check(Fishing.has(sim, "far") and Fishing.has(sim, "net"), "both are kept")
	await stand_on("long_sand")
	await wait(0.6)
	for gear: String in ["net", "far"]:
		var spot: Dictionary = fishing._marks.filter(func(m: Dictionary) -> bool: return m.spot.get("with", "") == gear)[0].spot
		if gear == "net":
			check(fishing.has_pool(fishing._point(spot)), "a touch on that pool is for the net")
		fishing._go(spot)
		await until(func() -> bool: return fishing.on, "walking up to it", 30.0)
		await until(func() -> bool: return fishing._hooked, "somebody coming to the %s" % gear, 60.0)
		await picture("gear_%s_pull" % gear)
		fishing._pull()
		await until(func() -> bool: return fishing.stage == fishing.HELD, "holding it up", 10.0)
		await wait(1.4)
		await picture("gear_%s_held" % gear)
		check(Fishing.fits(fishing.held.id, "long_sand", "day", gear), "%s came to the %s" % [fishing.held.id, gear])
		fishing.leave()
		await wait(0.4)
	main.ashore.go_up()
	await quickly(func() -> bool: return main.mode == main.Mode.HOME, "getting home")


## Once the bucket has been full, a pail for six can be made of planks, and whoever was in the one is in the other.
func _a_larger_one() -> void:
	light("day")
	Fishing.take_along(sim)
	var in_it := []
	for i in 3:
		in_it.append({"id": "sand_whiting", "cm": 30.0, "place": "long_sand", "light": "day", "t": 1.0})
	sim.state.fishing.bucket = in_it
	sim.state.fishing.told.erase("full")
	sim.state.fishing.pail = false
	sim.state.bag.materials.planks = 1
	await wait(0.6)
	var bucket := pastime("fish_bucket")
	bucket.start()
	await wait(1.5)
	check(bucket.also().is_empty(), "nobody is offered a pail before the bucket was too small")
	sim.state.fishing.told.full = true
	await wait(0.6)
	check(bucket.also().get("say", "") == main.words.fishing.gear.pail.make, "then it is offered")
	bucket.also().do.call()
	await wait(0.4)
	check(not Fishing.has(sim, "pail") and sim.state.bag.materials.planks == 1, "not without the planks")

	await picture("pail_1_short")
	sim.state.bag.materials.planks = 4
	bucket.also().do.call()
	await wait(1.2)
	check(Fishing.has(sim, "pail") and sim.state.bag.materials.planks == 1 and Fishing.bucket(sim).size() == 3, "three planks, and everybody is still in it")
	check(bucket.also().is_empty(), "one is enough")
	await picture("pail_2_made")
	bucket.leave()
	await wait(0.5)
	for i in 3:
		check(Fishing.keep(sim, {"id": "luderick", "cm": 40.0, "place": "grass_shoulder", "light": "day"}, 2.0), "there is room for six")
	check(not Fishing.keep(sim, {"id": "luderick", "cm": 40.0, "place": "grass_shoulder", "light": "day"}, 2.0), "and not for seven")
	var ashore := pastime("fishing")
	ashore.held = {"id": "silver_trevally", "cm": 41.0, "place": "grass_shoulder", "light": "day"}
	for large: float in [1.0, 1.45]:
		sim.state.options.text = large
		main.apply_wishes()
		ashore._ask_who_goes()
		await wait(0.8)
		await picture("pail_who_%d" % int(large * 100))
		check(main.hud.is_open(), "it asks who goes, with six in it")
		main.hud.close()
		await wait(0.4)
	sim.state.options.text = 1.0
	main.apply_wishes()
	ashore.held = {}
	await through_file()
	check(Fishing.has(sim, "pail") and Fishing.bucket(sim).size() == 6, "it is still a pail after closing the game")
	main.satchel.open()
	await wait(0.8)
	await picture("pail_3_satchel")
	main.hud.close()
	main.hud.cloth.open = false
	bucket.start()
	await wait(1.5)
	await picture("pail_4_six")
	bucket.next_step().do.call()
	await until(func() -> bool: return not bucket.on, "all six going in", 25.0)
	sim.state.fishing.pail = false
	sim.state.bag.materials.planks = 3
	bucket.start()
	await wait(1.0)
	check(bucket.next_step().get("say", "") == main.words.fishing.gear.pail.make, "an empty one can be made larger too")
	bucket.next_step().do.call()
	await wait(0.8)
	check(Fishing.has(sim, "pail") and not bucket.on, "and then there is nothing left to do there")


## With the strong rod, out over the deep water from the garden, while the crab walks.
func _open_sea() -> void:
	light("day")
	var sea := pastime("open_sea")
	SeaLife.who(sim).erase("sailfish")
	var bucket := pastime("fish_bucket")
	Fishing.take_along(sim)
	Fishing.of(sim).merge({"pail": true, "far": true, "net": true, "tub": false, "strong": false, "bucket": []}, true)
	Fishing.of(sim).told.merge({"full_pail": true, "heavy": true}, true)
	sim.state.bag.materials.merge({"planks": 6, "rope": 1, "copper": 5}, true)
	await wait(0.6)
	bucket.start()
	await wait(1.4)
	for gear: String in ["tub", "strong"]:
		check(bucket.next_step().get("say", "") == main.words.fishing.gear[gear].make, "%s can be made: %s" % [gear, bucket.next_step()])
		bucket.next_step().do.call()
		await wait(0.9)
		check(Fishing.has(sim, gear), "and it is: %s" % gear)
		await picture("sea_made_%s" % gear)
	check(Fishing.room(sim) == 10, "ten go in a tub")
	bucket.leave()
	Fishing.take_along(sim, false)
	pastime("cup").on_foot()
	await wait(0.5)
	check(not sea.is_open(), "there is no deep water beside a beach")
	sim.state.crab.leaves_utc = main.clock.now() - 1.0
	await until(func() -> bool: return main.crab_is_moving(), "the crab setting off", 60.0)
	await wait(4.0)
	sim.state.crab.walk_started_utc = main.clock.now()
	pastime("cup").start()
	await wait(1.5)
	check(pastime("cup").also().get("say", "") == main.words.fishing.sea, "the cup says so")
	pastime("cup").also().do.call()
	for id: String in ["flying_fish", "dolphinfish", "sailfish"]:
		sim.state.crab.walk_started_utc = main.clock.now()
		await until(func() -> bool: return sea.stage == sea.OUT, "the float going out")
		if id == "flying_fish":
			await wait(2.5)
			await picture("sea_out")
		sea._who = {"id": id, "cm": Wildlife.all()[id].caught.cm[0] + 12.0}
		await until(func() -> bool: return sea._hooked, "somebody pulling", 60.0)
		sea._bite._since = 9.0  # Not a quick one, which may turn out to be somebody else.
		sea._pull()
		await until(func() -> bool: return sea._shown_up, "%s coming out of the water" % id, 10.0)
		await picture("sea_%s" % id)
		await wait(1.6)
		await picture("sea_%s_along" % id)
		check(Wildlife.has_met(sim, id), "%s is in the book" % id)
		check(sea.next_step().get("say", "") == (main.words.what_next.open_sea.free if id == "sailfish" else main.words.fishing.sea_bring), "what can be done with it")
		sea.next_step().do.call()
		if id != "sailfish":
			await wait(0.9)
			await picture("sea_%s_up" % id)
			await until(func() -> bool: return sea.stage == sea.READY, "%s going in" % id, 5.0)
			check(SeaLife.who(sim).has(id), "%s lives in the shell" % id)
		if id != "sailfish":
			sea.next_step().do.call()
	await wait(1.0)
	sim.state.crab.walk_started_utc = 0.0
	await until(func() -> bool: return not sea.on, "it being over at the shore", 60.0)
	check(pastime("cup")._rod.visible and not SeaLife.who(sim).has("sailfish"), "the cup hangs on its rod again, and nobody that long is in the shell")
	sim.state.crab.leaves_utc = main.clock.now() + 9e6


## Too long for any bucket: home in both arms, or back in the water, and never lost.
func _a_giant() -> void:
	light("dusk")
	Fishing.take_along(sim)
	Fishing.of(sim).merge({"bucket": [], "giant": {}, "hauled": {}, "strong": true}, true)
	SeaLife.who(sim).erase("mulloway")
	await stand_on("long_sand")
	await wait(0.8)
	var fishing := pastime("fishing")
	var giant := pastime("giant")
	for again: bool in [false, true]:
		fishing.go_to_nearest()
		await until(func() -> bool: return fishing.on and fishing.stage == fishing.OUT, "a cast", 30.0)
		fishing.spot.fish = {"id": "mulloway", "cm": 128.0}
		await until(func() -> bool: return fishing._hooked, "somebody pulling", 60.0)
		fishing._bite._since = 9.0
		fishing._pull()
		await until(func() -> bool: return fishing.stage == fishing.HELD, "it being held up")
		check(fishing.next_step().get("say", "") == main.words.fishing.giant_carry and fishing.also().get("say", "") == main.words.what_next.fishing.free, "it can be carried, or let go")
		await picture("giant_1_held")
		fishing.next_step().do.call()
		await wait(0.8)
		check(not fishing.on and Fishing.giant(sim).get("cm", 0.0) == 128.0 and is_instance_valid(giant._fish), "it is in their arms")
		check(main.hud.toast_text() != "", "and something is said of it")
		await picture("giant_2_arms")
		if not again:
			main.walker.go([main.shore.spot("entry")] as Array[Vector2i], false)
			await wait(1.2)
			await picture("giant_3_walks")
			await until(func() -> bool: return not main.walker.is_walking(), "getting there", 30.0)
			fishing.go_to_nearest()
			await until(func() -> bool: return fishing.on and fishing.stage == fishing.OUT, "another cast", 30.0)
			await wait(0.6)
			check(giant._down == 1.0, "it lies beside them while they fish")
			await picture("giant_4_lies")
			check(not Fishing.can_carry(sim, {"id": "mulloway", "cm": 130.0, "place": "long_sand"}), "one at a time")
			fishing.leave()
			await wait(1.0)
			check(giant.tap_ashore(main.view.unproject_position(giant._fish.global_position), Vector3.ZERO, Vector3.DOWN) and not Fishing.giant(sim).is_empty(), "a touch only asks")
			await wait(0.6)
			await picture("giant_5_asks")
			check(main.wild.tokens.size() == 1, "with one button")
			main.wild.tokens[0].do.call()
			await until(func() -> bool: return Fishing.giant(sim).is_empty(), "it going back in", 30.0)
			await wait(0.4)
			check(not is_instance_valid(giant._fish) and not main.person.laden, "their arms are empty")
			main.wild.leave()
	await wait(0.2)
	check(is_equal_approx(main.walker.pace, Carry.WITH_GIANT), "with that in their arms they walk slower")
	main.ashore.walk_home()
	await until(func() -> bool: return giant.on, "being home with it", 60.0)
	await until(func() -> bool: return not giant.next_step().is_empty(), "standing at the barnacle", 20.0)
	await wait(0.8)
	await picture("giant_6_home")
	giant.next_step().do.call()
	check(SeaLife.who(sim).has("mulloway") and Fishing.giant(sim).is_empty(), "it counts as home at once")
	await wait(0.7)
	await picture("giant_7_down")
	await until(func() -> bool: return not giant.on, "it being over", 10.0)
	await wait(0.5)
	check(Fishing.of(sim).hauled.get("mulloway", 0.0) == 128.0 and main.hud.toast_text() != "", "that is remembered, and said")
	await picture("giant_8_after")
	# Called away halfway, it gets there just the same.
	Fishing.carry(sim, {"id": "yellowtail_kingfish", "cm": 120.0, "place": "grass_shoulder", "light": "day"}, main.clock.now())
	await until(func() -> bool: return giant.on, "taking the next one there", 20.0)
	giant.leave()
	check(SeaLife.who(sim).has("yellowtail_kingfish") and Fishing.giant(sim).is_empty(), "leaving loses nobody")
	var state := {"fishing": {"giant": {"id": 7}, "hauled": {"mulloway": "long"}}}
	Fishing.mend(state, PackedStringArray())
	check(state.fishing.giant == {} and state.fishing.hauled == {}, "damaged ones are mended")


## Everybody can be met by whoever goes on, and what is unusual stays unusual.
func _chances() -> void:
	var now: float = main.clock.now()
	for place: String in PLACES:
		for light_: String in ["dawn", "day", "dusk", "night"]:
			check(not Fishing.plan(sim, place, 0, light_, now, 1).is_empty(), "somebody lives at %s at %s" % [place, light_])
	sim.state.wildlife.met_utc = {}
	Fishing.of(sim).merge({"n": 0, "dry": 0}, true)
	var seen := {}
	var casts := 0
	while seen.size() < 24 and casts < 600:
		var place: String = PLACES[casts % PLACES.size()]
		var light_: String = ["dawn", "day", "dusk", "night"][(casts / PLACES.size()) % 4]
		var fish := Fishing.plan(sim, place, casts % 4, light_, now, casts)
		check(fish.cm >= Wildlife.all()[fish.id].caught.cm[0] and fish.cm <= Fishing.longest(fish.id), "%s is a size it can be" % fish.id)
		fish.merge({"place": place, "light": light_})
		Fishing.caught(sim, fish, now)
		seen[fish.id] = int(seen.get(fish.id, 0)) + 1
		casts += 1
	check(seen.size() == 24, "all twenty-four were met: %d in %d casts" % [seen.size(), casts])
	print("met all in %d casts: %s" % [casts, seen])
	check(not seen.has("old_wife"), "and one that is only somewhere else wasn't")
	for id: String in Fishing.all():
		var c: Dictionary = Wildlife.all()[id].caught
		if c.has("with"):
			check(not seen.has(id), "%s isn't at the end of the short rod" % id)
			var w: Dictionary = c.where[0]
			var met := range(200).any(func(n: int) -> bool: return Fishing.plan(sim, w.place, 5, w.light[0], now, n, c["with"]).get("id", "") == id)
			check(met, "%s can be met with the %s" % [id, c["with"]])
	for n in 40:
		check(Fishing.plan(sim, "long_sand", 7, "day", now, n, "net").get("id", "") in ["frillgoby", "jumping_blenny"], "only small ones are in a rock pool")
	check(range(30).all(func(n: int) -> bool: return Fishing.plan(sim, "washing_cove", 5, "day", now, n, "jetty").get("id", "") != "dumpling_squid"), "who sleeps by day isn't met by day")
	var fishing := pastime("fishing")
	for place: String in fishing.SPOTS:
		for s: Dictionary in fishing.SPOTS[place]:
			if s.has("secret"):
				check(Fishing.all().any(func(id: String) -> bool: return Fishing.fits(id, place, "night", s.secret) and Wildlife.all()[id].caught.has("secret")), "somebody lives in %s" % s.secret)
				check(fishing.WATCHERS.any(func(w: Dictionary) -> bool: return Vector2(w.to[0], w.to[1]).distance_to(Vector2(s.at[0], s.at[1])) < fishing.FOUND), "and somebody stares at it")
	var hidden := 0
	for n in 60:
		hidden += int(Fishing.plan(sim, "river_mouth", 4, "day", now, n, "walkway").id == "old_wife")
	check(hidden > 35, "it is there most of the time: %d of 60" % hidden)
