extends "res://tests/pastime_kit.gd"
## The creek and the swamp in the circle of the dunes: when they come, that they are found on arriving, that every bed and way
## can still be reached, and shutting the gate again.

const PLACE := "dunes"
const BESIDE: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

var land: Shore


func _init() -> void:
	Story.switch(false)  # A new home that skips its first hour: with the story, that hour and the parts after it still hold back what this is about.


func play() -> void:
	if wants("rules"):
		the_rules()
	light("day")
	await stand_on("long_sand")
	land = main.shore.inland
	sim.state.places.dunes.visits = 1
	if wants("ground"):
		await the_ground()
	if wants("gate"):
		await the_gate()
	if wants("life"):
		await the_life()


func plant(s: Sim, ids: Array, now: float) -> void:
	Revive.ensure(s, PLACE)
	Revive.set_step(s, PLACE, Revive.LAST, now)
	for i in ids.size():
		s.state.bag.seeds[ids[i]] = 1
		check(Fields.put_in(s, PLACE, "0_%d" % i, "seed", ids[i], now - 9.0e6), "%s goes in" % ids[i])


func the_rules() -> void:
	var now := 1_798_000_000.0
	var s := Sim.new(Content.new(), 5)
	s.start_new(now)
	plant(s, ["taro", "pigface"], now)
	check(not Swamp.settle(s) and Swamp.look(s) == 0, "without a creek it stays dry")
	Fields.let_in(s, now)
	check(Swamp.look(s) == 0, "nothing changes while somebody looks on")
	Swamp.came(s, now)
	check(int(s.state.swamp.visits) == 0, "and it doesn't count before the pool has filled")
	check(Swamp.settle(s) and Swamp.look(s) == 1, "the pool has filled by the next time")
	var dry := s.state.duplicate(true)
	for i in Swamp.VISITS - 1:
		Swamp.came(s, now + i * 1000.0)
	check(not Swamp.settle(s), "with one plant that likes it wet it takes a while")
	Swamp.came(s, now + 90000.0)
	check(Swamp.settle(s) and Swamp.is_up(s), "and comes all the same")
	s.state = dry
	s.state.bag.seeds.nest_fern = 1
	Fields.put_in(s, PLACE, "0_2", "seed", "nest_fern", now - 9.0e6)
	Swamp.came(s, now)
	Swamp.came(s, now + 60.0)
	check(int(s.state.swamp.visits) == Swamp.QUICKER, "in and out again counts once")
	Swamp.shift(s, -5000.0)
	check(s.state.swamp.last_utc == now - 5000.0, "a clock put back takes the time along")
	check(not Swamp.settle(s), "with two of them once isn't enough")
	Swamp.came(s, now + 2000.0)
	check(Swamp.look(s) == 1, "the second time it is still a pool")
	check(Swamp.settle(s) and Swamp.is_up(s), "and by the next it is a swamp")
	s.state.swamp = JSON.parse_string(JSON.stringify(s.state.swamp))
	check(Swamp.is_up(s) and not Swamp.settle(s), "it comes back from the save as it was")
	var stood := Fields.beds(s, PLACE).size()
	check(Fields.shut_out(s, now + 3000.0) and Swamp.is_up(s), "with the gate shut the water stands until they leave")
	check(Fields.stage(s, PLACE, "0_0", now + 3000.0) == 2 and Fields.beds(s, PLACE).size() == stood, "every plant stays as it was")
	check(Swamp.settle(s) and Swamp.look(s) == 0, "then it is dry")
	check(Revive.step(s, PLACE) == Revive.LAST, "and as green as before")
	check(Fields.let_in(s, now + 4000.0) and Swamp.settle(s) and Swamp.is_up(s), "opened again, the swamp is back without waiting")
	var before := Wildlife.room(s, PLACE)
	var likes := func(what: String) -> bool: return what == "swamp"
	check(Wildlife.candidates(PLACE, "dusk", "clear", {"pad": 3}, likes).has("tree_frog") and not Wildlife.candidates(PLACE, "dusk", "clear", {"pad": 3}).has("tree_frog"), "frogs come for the swamp only")
	s.state.swamp.look = 0
	check(Wildlife.room(s, PLACE) == before - 2, "and there is room for more of them")


## The sand under it, seen and walked.
func the_ground() -> void:
	var now: float = main.clock.now()
	plant(sim, ["taro", "ginger", "nest_fern"], now)
	sim.state.fields.plough = true
	while Fields.plough(sim, PLACE) >= 0:
		pass
	Fields.let_in(sim, now)
	for look in [1, 2, 0]:
		if look == 2:
			sim.state.swamp.visits = Swamp.VISITS
		if look == 0:
			Fields.shut_out(sim, now)
		main.ashore.dress()
		check(Swamp.look(sim) == look and SwampView.look(land) == look, "look %d is laid out" % look)
		check(land.extras.has("swamp_node") == (look > 0), "and drawn at look %d" % look)
		var pool: Array = land.extras.sheets.filter(func(s: Array) -> bool: return s[4] == "pool" and s[2].visible)
		check(pool.is_empty() == (look == 2), "the small pool is there unless the swamp is")
		check(main.shore.can_walk(land._origin + Vector2i(7, 9)) == (look != 2), "nobody walks through it at look %d" % look)
		var gone := 0
		for y in range(-Shore.SIZE, 0):
			for x in Shore.SIZE:
				gone += int(main.shore.is_cut_off(Vector2i(x, y)))
		check(gone == 0, "all the rest can be reached, but for %d tiles" % gone)
		for b: String in Fields.ploughed(sim, PLACE):
			var at := Field.tile(PLACE, b)
			check(BESIDE.any(func(d: Vector2i) -> bool: return main.shore.can_walk(at + d)), "somebody can stand beside bed %s" % b)
		for id: String in Dunes.PLOTS:
			check(BESIDE.any(func(d: Vector2i) -> bool: return main.shore.can_walk(land.spot(id) + d)), "and beside %s" % id)
		for light_: String in ["dawn", "day", "dusk", "night"]:
			Named.do(sim, "marram", "way", now)
			var family: Dictionary = load("res://world/neighbours/quokkas.gd").here(sim, PLACE, light_)
			for id: String in family:
				check(main.shore.can_walk(family[id].at), "%s has somewhere dry to stand, %s, look %d" % [id, light_, look])
		var reeds: Array = Haunts.of(land).filter(func(s: Dictionary) -> bool: return s.kind == "reeds")
		check(reeds.size() == (3 if look == 2 else 1), "reeds to sit on at look %d" % look)
		check(Haunts.water(land)[0].is_empty() == (look != 2), "and a water's edge only at the swamp")
	Dunes.as_found(land, true)
	check(not land.get_node("field").visible, "a picture of then has no beds in it")
	Dunes.as_found(land, false)
	check(land.get_node("field").visible, "and they are back after")


func the_gate() -> void:
	var now: float = main.clock.now()
	if not Fields.has_creek(sim):
		Revive.set_step(sim, PLACE, Revive.LAST, now)
		Fields.let_in(sim, now)
	sim.state.swamp.been = true
	main.ashore.dress()
	main.walker.enter(Vector2i(5, -13), main.shore.at, main.shore.can_walk)
	sim.walk_in(now)
	await wait(2.0)
	check(sim.seen("swamp"), "Nipper has seen it, once")
	var f: Field = main.field.view(PLACE)
	var gate := func() -> Vector2: return main.view.unproject_position(f.part.to_global(f.gate.position + Vector3(0, 0.4, 0)))
	await bring(gate)
	await tap_at(gate.call())
	await until(func() -> bool: return main.hud.is_open(), "a touch on the open gate asks first", 25.0)
	await picture("shut_the_gate")
	main.field._shut_gate(PLACE)
	await wait(1.5)
	check(not Fields.has_creek(sim) and f.creek == null, "the creek stops")
	check(SwampView.look(land) == 2, "and the swamp stands until the next time")
	check(not Guide.ideas(sim, main.clock.now()).any(func(i: Dictionary) -> bool: return i.id == "creek"), "and nobody asks for it to be opened again")
	await bring(gate)
	await tap_at(gate.call())
	await until(func() -> bool: return Fields.has_creek(sim), "a touch opens it again", 25.0)
	await wait(1.5)
	check(main.sound.nature.also == "swamp" and main.sound.nature.alive.has("frogs_far"), "everybody in it can be heard")


## Who lives there, by day and as the light goes.
func the_life() -> void:
	var now: float = main.clock.now()
	Revive.set_step(sim, PLACE, Revive.LAST, now)
	Fields.let_in(sim, now)
	sim.state.swamp.been = true
	for id: String in ["tree_frog", "dragonfly", "swamphen", "pool_turtle", "water_rat"]:
		Wildlife.meet(sim, id, 0, now)
	var seen := {}
	for light_: String in ["day", "dusk", "day", "dusk"]:  # Nobody comes or goes while somebody looks on, so they arrive each time.
		main.ashore.go_up()
		await quickly(func() -> bool: return main.mode == main.Mode.HOME, "going home")
		await wait(1.0)
		light(light_)
		sim.state.visit.number = int(sim.state.visit.number) + 1
		await stand_on("long_sand")
		land = main.shore.inland
		check(Swamp.is_up(sim), "it is there on coming back")
		main.walker.enter(Vector2i(5, -3), main.shore.at, main.shore.can_walk)
		sim.walk_in(main.clock.now())
		await wait(4.0)
		for one: Critters.One in (main.wildlife.ashore[land] as Critters).ones:
			seen["%s %s" % [one.id, light_]] = true
			if one.spot in ["edge", "ground"]:
				check(main.shore.can_walk(one.tile), "the %s stands on the bank, not at %s" % [one.id, one.tile - land._origin])
	print("  about: ", ", ".join(seen.keys()))
	check(seen.has("tree_frog dusk") and seen.has("dragonfly day"), "frogs at dusk and dragonflies by day")
	await picture("life")
