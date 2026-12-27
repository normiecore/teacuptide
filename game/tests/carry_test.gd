extends "res://tests/home_base.gd"
## An animal that has learnt to carry: what it takes and what it leaves, then there and back in the garden.
## godot --headless --path game --fixed-fps 160 -s res://tests/carry_test.gd

const T0 := 1782000000.0

var dot := {}


func play() -> void:
	learns()
	leaves_enough()
	await there_and_back()
	await along_the_rope_walk()
	await without_a_storehouse()
	await cut_short()
	if pictures:
		await on_every_head()


func fresh() -> Sim:
	var s := Sim.new(main.content, 7)
	s.start_new(T0)
	s.state.home.items = []
	s.state.home.plants = []
	s.state.bag.materials = {"driftwood": 60, "clay": 60}
	return s


func helper(s: Sim, now: float) -> Dictionary:
	var c := Kin.arrive(s, now)
	Kin.meet(s, c, now)
	c.merge({"name": "Dot", "age": "grown", "made": {"bowl": Pottery.tidy({}), "nest": Pottery.tidy({})}}, true)
	return c


func lay(s: Sim, id: String) -> Dictionary:
	var item := {"id": id, "from_place": "long_sand", "skin": null, "uid": 5000 + s.state.home.items.size(), "tile": [1 + s.state.home.items.size() * 2, 1], "turn": 0}
	s.state.home.items.append(item)
	return item


func has(s: Sim, what: String) -> int:
	return int(s.state.bag.materials.get(what, 0))


func learns() -> void:
	var s := fresh()
	var c := helper(s, T0)
	for i in Jobs.WATCHES.carry - 1:
		check(Jobs.watched(s, "carry").is_empty(), "nobody has learnt it yet")
	check(Jobs.watched(s, "carry") == c and c.job == "carry", "it learns by watching, and begins by itself")
	var busy := fresh()
	var b := helper(busy, T0)
	Jobs.learn(busy, b, "water", T0)
	for i in Jobs.WATCHES.carry:
		Jobs.watched(busy, "carry")
	check(b.job == "water" and "carry" in Jobs.can(b), "somebody who waters goes on watering, and could carry")
	Jobs.choose(s, c, "")
	lay(s, "storehouse")
	lay(s, "saw_bench")
	s.mark_seen("made:planks")
	check(Jobs.next_load(s, c, T0).is_empty(), "not if the player would rather it didn't")
	Jobs.choose(s, c, "carry")
	check(not Jobs.next_load(s, c, T0).is_empty() and Jobs.next(s, c, T0).is_empty(), "and it carries again when asked")
	var again := Sim.new(main.content, 7)
	again.resume(SaveFile.decode(SaveFile.encode(s.state)), T0)
	check(Kin.about(again)[0].job == "carry", "that is kept")


func leaves_enough() -> void:
	var s := fresh()
	var c := helper(s, T0)
	Jobs.learn(s, c, "carry", T0)
	var saw := lay(s, "saw_bench")
	check(Jobs.next_load(s, c, T0).is_empty(), "the first planks are for the player")
	s.mark_seen("made:planks")
	check(Jobs.next_load(s, c, T0).is_empty(), "with no storehouse there is nothing to fetch wood from")
	lay(s, "storehouse")
	var what := Jobs.next_load(s, c, T0)
	check(what.get("way") == "in" and what.n == Jobs.LOAD, "then it sees to an empty saw")
	s.state.bag.materials.driftwood = Jobs.KEEPS + 3
	check(Jobs.spare(s, saw) == 1, "as far as there is wood to spare")
	s.state.bag.materials.driftwood = Jobs.KEEPS + 1
	check(Jobs.next_load(s, c, T0).is_empty(), "and not a piece more")
	s.state.bag.materials.driftwood = 60
	s.state.bag.materials.planks = Jobs.PLENTY
	check(Jobs.next_load(s, c, T0).is_empty(), "nor when there are planks enough")
	Refine.fill(s, saw, 2, T0)
	check(Jobs.next_load(s, c, T0).is_empty(), "what is being sawn stays there")
	check(Jobs.next_load(s, c, T0 + 9999.0).get("way") == "out", "and what is done is brought out")
	check(Jobs.next_load(s, c, T0 + 9999.0, {int(saw.uid): true}).is_empty(), "unless somebody else is at it")
	var wheel := lay(s, "water_wheel")
	wheel.built = Wheel.BELT
	check(Jobs.next_load(s, c, T0 + 9999.0).is_empty(), "nor does it touch the saw while the water wheel's belt works that")
	Wheel.turn_belt(s, wheel)
	check(Jobs.next_load(s, c, T0 + 9999.0).get("way") == "out", "but it does with the belt off")
	c.did = Jobs.A_DAY.carry
	check(Jobs.next_load(s, c, T0 + 9999.0).is_empty(), "a few times a day is enough")


func one() -> Critters.One:
	return main.kin._one_of(int(dot.uid))


func loaded() -> bool:
	return main.kin._loads.has(int(dot.uid))


## Nobody waits for its nap, or for it to feel like it.
func at_once() -> void:
	dot.did = 0
	main.kin._rests = 0.0
	main.kin._shut_off.clear()
	if one() != null and one().spot == "nest":
		main.kin._get_up(one())


func there_and_back() -> void:
	var now: float = main.clock.now()
	dot = helper(sim, now)
	Jobs.learn(sim, dot, "carry", now)
	sim.mark_seen("made:planks")
	for i in 4:
		sim.mark_seen("kin_hint_%d" % i)
	put("storehouse", Vector2i(0, 1))
	put("saw_bench", Vector2i(4, 2))
	main.walker.enter(Vector2i(3, 5), main.home.tile_middle, main.open_at_home)
	main.kin.begin()
	await until(func() -> bool: return one() != null, "Dot is there")
	var wood := has(sim, "driftwood")
	await until(loaded, "it goes to the storehouse for wood", 60.0)
	check(has(sim, "driftwood") == wood, "which is the player's until it is in the saw")
	if pictures:
		await until(func() -> bool: return KinPlay._moves(one()), "it walks")
		await wait(0.35)
		await close_up("carry_wood")
	var stroked: bool = dot.done
	main.kin._touch(one())
	check(loaded() and (dot.done or stroked), "a touch on the way is a kindness and doesn't stop it")
	await until(func() -> bool: return Refine.load_of(thing("saw_bench")) == Jobs.LOAD, "the wood goes into the saw", 60.0)
	check(has(sim, "driftwood") == wood - Jobs.LOAD * 2 and not loaded() and sim.seen("told:carries_in"), "and its head is free again")
	await wait(1.0)
	await picture("carry_sawing")
	thing("saw_bench").look.done_utc = main.clock.now() - 1.0
	var planks := has(sim, "planks")
	at_once()
	await until(func() -> bool: return loaded() and has(sim, "planks") > planks, "it comes for the planks", 60.0)
	check(has(sim, "planks") == planks + Jobs.LOAD, "all of them")
	if pictures:
		await until(func() -> bool: return KinPlay._moves(one()), "it walks")
		await wait(0.35)
		await close_up("carry_planks")
	await until(func() -> bool: return not loaded(), "and takes them to the storehouse", 60.0)
	check(sim.seen("told:carries_out"), "which is said once")


## It is three squares long, and holds less while only its first stage is built.
func along_the_rope_walk() -> void:
	sim.state.bag.materials.merge({"fibre": 60, "rope": 0, "driftwood": 0}, true)
	sim.mark_seen("made:rope")
	var walk := put("rope_walk", Vector2i(1, 4))
	at_once()
	await until(func() -> bool: return Refine.load_of(walk) == 2, "long grass goes to the rope walk, as much as it holds", 60.0)
	check(has(sim, "fibre") == 54, "three for each coil")
	walk.look.done_utc = main.clock.now() - 1.0
	at_once()
	await until(func() -> bool: return loaded() and has(sim, "rope") == 2, "and the rope comes back", 60.0)
	if pictures:
		await close_up("carry_rope")
	await until(func() -> bool: return not loaded(), "to the storehouse", 60.0)
	sim.state.home.items.erase(walk)
	sim.state.bag.materials.driftwood = 60
	main.home.refresh()


func without_a_storehouse() -> void:
	sim.put_away(thing("storehouse"))
	main.home.refresh()
	Refine.fill(sim, thing("saw_bench"), 2, main.clock.now() - 99999.0)
	at_once()
	await until(loaded, "with no storehouse it still comes for them", 60.0)
	await until(func() -> bool: return sim.seen("told:carries_you"), "and brings them to the player", 60.0)
	check(not loaded(), "who has them now")


## For looking at: each kind that may carry, with each sort of load, dressed or not.
func on_every_head() -> void:
	put("saw_bench", Vector2i(4, 2))
	for id: String in ["tree_frog", "water_dragon", "honeyeater"]:
		var c := Kin._new(sim, id, "born", main.clock.now(), {"creature": id, "age": "grown", "name": "Tad", "met": true, "day": Crabs.day_of(main.clock.now())})
		await until(func() -> bool: return main.kin._one_of(int(c.uid)) != null, "the %s is there" % id)
		dot = c
		for of: String in ["planks", "driftwood", "bricks", "clay", "fibre"]:
			main.kin._errand[int(c.uid)] = {"what": "bring", "uid": int(thing("saw_bench").uid), "machine": int(thing("saw_bench").uid), "to": -1, "way": "in", "of": of, "n": 0, "tile": Vector2i(-99, 0), "tries": 0, "t": 50.0}
			main.kin._load_up(one(), of)
			await close_up("%s_%s" % [id, of])
			main.kin._errand.erase(int(c.uid))
			await wait(0.1)


func cut_short() -> void:
	put("storehouse", Vector2i(0, 1))
	sim.state.bag.materials.planks = 0
	var wood := has(sim, "driftwood")
	at_once()
	await until(loaded, "it sets off once more", 60.0)
	sim.put_away(thing("saw_bench"))
	main.home.refresh()
	await until(func() -> bool: return not loaded(), "with the saw gone it puts the wood down", 60.0)
	check(has(sim, "driftwood") == wood, "and none is lost")


func close_up(what: String) -> void:
	main.view.zoom = 0.35 if one().id == "quokka" else 0.2
	main.person.visible = one().id == "quokka"
	for i in 6:
		main.view.slide += one().node.global_position - main.view.slide - main.view._focus
		await wait(0.05)
	await picture(what)
	print(what, " size ", one().size, " scale ", one().node.scale, " spot ", one().node.position)
	main.view.zoom = 1.0
	main.view.slide = Vector3.ZERO
