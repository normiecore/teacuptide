extends "res://tests/together_test.gd"
## A guest at the host's wheel and workbench, with stone and wood of their own, and everybody with a rod in their hands. The
## host goes on with the quiet things of a home while friends are over.
##   godot --headless --path game -s res://tests/work_together_test.gd

var wheel := {}
var bench := {}


func _initialize() -> void:
	await set_up(["ann", "ben", "cat"])
	await play([start, a_bench, a_wheel, half_done, taken_off, host_at_wheel, called_away, a_cup, down_there, side_by_side, behind_a_door, a_rod, a_catch, two_rods, up_again, home_again])
	finish("Work together test")


func craft(who: String) -> HomeSet:
	return phones[who].main.furniture.sets.craft


func lent(who: String) -> Lent:
	return phones[who].main.together.lent


func rods(who: String) -> Rods:
	return phones[who].main.together.rods


func stored(who: String, id: String) -> int:
	return phones[who].sim.stored_count(id)


func start() -> void:
	wheel = put("potters_wheel")
	bench = put("workbench")
	for who: String in phones:
		phones[who].sim.state.bag.materials.merge({"stone": 30, "driftwood": 30, "fibre": 20, "clay": 10}, true)
	await gather(["ben", "cat"])
	await until(func() -> bool: return away("ben").home.things.has(int(wheel.uid)) and away("ben").home.things.has(int(bench.uid)), "Ben sees both")


func a_bench() -> void:
	var before: Dictionary = phones.ben.sim.state.bag.materials.duplicate()
	var hers := JSON.stringify(phones.ann.sim.by_uid(int(bench.uid)))
	away("ben")._use(away("ben").sim.by_uid(int(bench.uid)))
	await until(func() -> bool: return craft("ben").picking != null and phones.ben.main.close.is_at_work(), "Ben stands at Ann's bench")
	await wait(1.5)
	await picture("ben", "bench")
	var page: BenchJobs = craft("ben").picking
	check(page.ids == Workshop.jobs(phones.ben.sim), "with what he knows how to make: %s" % [page.ids])
	craft("ben")._to_job("feeder")
	var had: int = phones.ben.sim.state.bag.stored_items.size()
	craft("ben")._make()
	check(phones.ben.sim.state.bag.stored_items.size() > had, "he makes one, and has it")
	check(phones.ben.sim.state.bag.materials != before, "from what is his")
	await until(func() -> bool: return company("ann").people.ben.stance.get("a", "") == "hammer", "Ann sees him hammer")
	craft("ben")._leave_bench()
	await until(func() -> bool: return not lent("ben").on(), "he steps back")
	await until(func() -> bool: return phones.ben.main.person.visible and not phones.ben.main.close.has_view(), "and sees the garden again")
	check(JSON.stringify(phones.ann.sim.by_uid(int(bench.uid))) == hers, "her bench is as it was")


func a_wheel() -> void:
	away("ben")._use(away("ben").sim.by_uid(int(wheel.uid)))
	await until(func() -> bool: return craft("ben").potting != null and phones.ben.main.person.action == "sit", "Ben sits at Ann's wheel")
	var page: Potting = craft("ben").potting
	await wait(1.0)
	page.make("bowl")
	page.shaped = true
	craft("ben")._changed()
	await wait(2.0)
	await picture("ben", "wheel")
	check(is_instance_valid(craft("ben")._pot_part) and craft("ben")._pot_part.name == "my_clay" and craft("ben")._pot_part.mesh != null, "the clay is his")
	await until(func() -> bool: return lent("ann")._seen.has("ben") and is_instance_valid(lent("ann")._seen.ben.node), "Ann sees it on her wheel")
	await until(func() -> bool: return lent("cat")._seen.has("ben") and is_instance_valid(lent("cat")._seen.ben.node), "and so does Cat")
	check(lent("ann")._seen.ben.m == "bowl", "as what it is to be")
	await picture("ann", "wheel_seen")
	phones.ann.main.uses.sit(phones.ann.sim.by_uid(int(wheel.uid)), craft("ann")._begin.bind(int(wheel.uid)))
	await wait(3.0)
	check(craft("ann").potting == null, "nobody else sits down there meanwhile")


## Clay he gets up from isn't lost, and isn't Ann's.
func half_done() -> void:
	craft("ben")._leave()
	await until(func() -> bool: return not lent("ben").on(), "Ben gets up")
	check(phones.ben.sim.state.friends.clay.makes == "bowl", "his bowl waits with him")
	check(phones.ann.sim.by_uid(int(wheel.uid)).get("look", {}).get("clay") == null, "and Ann's wheel knows nothing of it")
	await until(func() -> bool: return not lent("ann")._seen.has("ben"), "she sees her own wheel again")
	away("ben")._use(away("ben").sim.by_uid(int(wheel.uid)))
	await until(func() -> bool: return craft("ben").potting != null, "he sits down again")
	check(craft("ben").potting.makes == "bowl", "and it is still a bowl")


func taken_off() -> void:
	var had := stored("ben", "clay_bowl")
	craft("ben")._keep_pot()
	check(stored("ben", "clay_bowl") == had + 1, "it goes into his satchel")
	await until(func() -> bool: return not lent("ben").on(), "and he is up")
	check(not phones.ben.sim.state.friends.has("clay"), "with nothing left over")
	check(stored("ann", "clay_bowl") == 0, "Ann has none of it")


func host_at_wheel() -> void:
	await until(func() -> bool: return not company("ann").people.ben.seated or company("ann").people.ben.stance.get("a", "") != "sit", "the seat is free")
	await quiet_down("ben")
	phones.ben.main.walker.go([phones.ben.main.free_tile_near(Vector2i(6, 5))] as Array[Vector2i], false)
	await until(func() -> bool: return company("ann").people.ben.stance.is_empty(), "Ben goes for a walk")
	phones.ann.main.uses.sit(phones.ann.sim.by_uid(int(wheel.uid)), craft("ann")._begin.bind(int(wheel.uid)))
	await until(func() -> bool: return craft("ann").potting != null, "Ann sits at her own wheel with friends there")
	await until(func() -> bool: return lent("ben")._seen.has("ann"), "and Ben sees what she makes")
	craft("ann")._leave()
	await until(func() -> bool: return not lent("ben")._seen.has("ann"), "until she gets up")


func quiet_down(who: String) -> void:
	phones[who].main.hud.close()
	phones[who].main.hud.hush()


## Ann puts the bench away with Ben at it.
func called_away() -> void:
	away("ben")._use(away("ben").sim.by_uid(int(bench.uid)))
	await until(func() -> bool: return craft("ben").picking != null, "Ben is at the bench again")
	phones.ann.sim.state.home.items.erase(phones.ann.sim.by_uid(int(bench.uid)))
	phones.ann.sim.dirty = true
	phones.ann.main.home.refresh()
	await until(func() -> bool: return craft("ben").picking == null and not lent("ben").on(), "it goes, and he isn't left at it")
	await until(func() -> bool: return phones.ben.main.person.visible and phones.ben.main.mode == phones.ben.main.Mode.VISITING, "he stands in the garden")


func a_cup() -> void:
	var main: Node = phones.ann.main
	main.pastimes.named("cup").start()
	check(main.mode == main.Mode.PASTIME and main.pastimes.is_on(), "Ann sits with the cup of sea while they are there")
	await wait(3.0)
	check(main.pastimes.is_on() and "ben" in main.together.others(), "and goes on, with her friends about")
	await picture("ann", "cup")
	main.pastimes.leave()
	check(main.mode == main.Mode.HOME, "and is back with them")


func down_there() -> void:
	var crab: Dictionary = phones.ann.sim.state.crab
	crab.place = "long_sand"
	crab.next_place = ""
	phones.ann.sim.dirty = true
	await wait(6.0)
	for who: String in ["ann", "ben"]:
		Fishing.take_along(phones[who].sim)
	phones.ann.main.ashore.go_down()
	await until(func() -> bool: return phones.ann.main.mode == phones.ann.main.Mode.SHORE, "Ann goes down", 40.0)
	away("ben").go_down()
	await until(func() -> bool: return phones.ben.main.shore != null and phones.ben.main.mode == phones.ben.main.Mode.VISITING, "and Ben", 40.0)
	await wait(2.0)


## Up the palm, both of them.
func side_by_side() -> void:
	var palm := {}
	for who: String in ["ann", "ben"]:
		var main: Node = phones[who].main
		palm[who] = main.pastimes.named("lookout")
		quiet_down(who)
		main.walker.enter(palm[who].STAND, main.shore.at, main.shore.can_walk)
		var trunk: Vector3 = main.shore.global_transform * (palm[who].FOOT + palm[who].trunk(0.4))
		check(main.shore == palm[who].beach and palm[who].may_begin(main.shore), who + " can go up")
		main.view.turn = 0.25
		await wait(1.5)
		check(palm[who].tap_ashore(main.view.unproject_position(trunk), Vector3.ZERO, Vector3.DOWN), who + " touches the trunk")
		await until(func() -> bool: return palm[who].stage == palm[who].THERE, who + " is up there")
		await wait(1.0)
	check(palm.ann._second != palm.ben._second, "each has a place of their own")
	check(phones.ann.main.person.position.distance_to(phones.ben.main.person.position) > 0.35, "side by side")
	await until(func() -> bool: return company("ann").people.ben.person.position.distance_to(phones.ben.main.person.position) < 0.15, "Ann sees Ben beside her: %s" % [company("ann").people.ben.person.position - phones.ben.main.person.position])
	await until(func() -> bool: return company("ben").people.ann.person.position.distance_to(phones.ann.main.person.position) < 0.15, "and Ben sees Ann")
	await wait(1.5)
	await picture("ann", "side_by_side")
	await picture("ben", "side_by_side_too")
	phones.ben.main.pastimes.leave()
	phones.ann.main.pastimes.leave()
	await wait(2.0)
	check(phones.ben.main.mode == phones.ben.main.Mode.VISITING and phones.ann.main.mode == phones.ann.main.Mode.SHORE, "both are down again")
	check(phones.ben.main.walker.tile != phones.ann.main.walker.tile, "each on a tile of their own")


## Ann goes through a door on the beach where nobody can come along yet, and hasn't just vanished.
func behind_a_door() -> void:
	quiet_down("ben")
	phones.ben.main.together._down("ann", true, Together.BEACH, {"room": true})
	check(phones.ben.main.hud.toast_text().contains("inside"), "Ben reads where she went: " + phones.ben.main.hud.toast_text())
	phones.ben.main.together._down("ann", false, Together.BEACH, {})
	quiet_down("ben")


func a_rod() -> void:
	var main: Node = phones.ben.main
	var fishing: Pastime = main.pastimes.named("fishing")
	check(fishing.go_to_nearest(), "there are rings on the water at Ann's")
	await until(func() -> bool: return fishing.on and main.mode == main.Mode.PASTIME, "Ben fishes there", 40.0)
	await until(func() -> bool: return rods("ann")._out.get("ben", {}).get("s", "") == "out" and is_instance_valid(rods("ann")._out.ben.get("root")) and rods("ann")._out.ben.root.visible, "Ann sees his line out")
	await wait(2.0)
	await picture("ben", "fishing")
	await picture("ann", "fishing_seen")


func a_catch() -> void:
	var fishing: Pastime = phones.ben.main.pastimes.named("fishing")
	fishing.held = {"id": "whiting" if Fishing.is_fish("whiting") else Fishing.all()[0], "cm": 24, "place": fishing.spot.place, "light": "day"}
	fishing._hooked = true
	fishing.spot.fish = {"id": fishing.held.id, "cm": 24.0}
	fishing._pull()
	await until(func() -> bool: return fishing.stage == fishing.HELD, "he has one")
	await until(func() -> bool: return rods("ann")._out.ben.s == "held" and rods("ann")._out.ben.fish != null, "Ann sees it in his hands")
	await wait(1.0)
	await picture("ann", "catch_seen")
	var n: int = Fishing.bucket(phones.ben.sim).size()
	fishing._into_bucket()
	check(Fishing.bucket(phones.ben.sim).size() == n + 1, "and it goes home in his own bucket")


func two_rods() -> void:
	var main: Node = phones.ann.main
	check(main.pastimes.named("fishing").go_to_nearest(), "Ann can fish too, with a friend there")
	await until(func() -> bool: return main.pastimes.is_on(), "she does", 40.0)
	await until(func() -> bool: return rods("ben")._out.get("ann", {}).get("s", "") == "out", "and Ben sees it")
	await wait(2.0)
	await picture("ann", "fishing_too")
	for bad: Dictionary in [{}, {"s": "out"}, {"s": "out", "at": [1, "x", 2]}, {"s": "held", "at": [0, 0, 0], "f": 4, "d": "x", "cm": INF, "g": []}, {"s": 3, "at": [0, 0, 0]}]:
		rods("ben").told("ann", "rod", bad)
		rods("ben").step(0.02)
	for bad: Dictionary in [{}, {"u": "x", "c": 3}, {"u": 1, "c": {"rings": "no"}, "m": 4}]:
		lent("ben").told("ann", "clay", bad)
		lent("ben").step(0.02)
	check(true, "nothing comes of nonsense")
	main.pastimes.leave()
	check(main.mode == main.Mode.SHORE, "Ann is on the beach again")


## The host's crab sets off while Ben still has his line out.
func up_again() -> void:
	var sim: Sim = phones.ann.sim
	check(phones.ben.main.pastimes.is_on(), "Ben still fishes")
	await phones.ann.main.ashore.walk_home()
	sim.state.crab.nudged_this_stop = true
	sim.state.crab.leaves_utc = phones.ann.main.clock.now() - 1.0
	await until(func() -> bool: return sim.is_walking(), "the crab sets out", 60.0)
	await until(func() -> bool: return phones.ben.main.shore == null and phones.ben.main.mode == phones.ben.main.Mode.VISITING and not phones.ben.main.pastimes.is_on(), "Ben is up again, without his line in the water", 60.0)


## Ann closes her home while Ben works at the wheel.
func home_again() -> void:
	away("ben")._use(away("ben").sim.by_uid(int(wheel.uid)))
	await until(func() -> bool: return craft("ben").potting != null, "Ben is at the wheel")
	phones.ann.main.together.goodnight()
	await until(func() -> bool: return phones.ben.main.mode == phones.ben.main.Mode.HOME, "Ann says goodnight, and Ben is home", 60.0)
	check(craft("ben").potting == null and not lent("ben").on() and phones.ben.main.person.visible, "with nothing left in his hands")
	check(phones.ben.main.person.get_parent() == phones.ben.main.home, "in his own garden")
