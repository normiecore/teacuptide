extends SceneTree
## The shell that is raised at the bay (core/raising.gd): choosing by planting, growing, and that nothing on it is lost. Draws nothing.
##   scripts/test.py raising

var failures := 0
var now := GameClock.time()


func _initialize() -> void:
	var sim := Sim.new(Content.new(), 7)
	sim.start_new(now)
	sim.state.bag.seeds = {"pigface": 90}
	var here := Vector2i(1, 2)
	check(Raising.mine(sim) == 0 and Raising.size(sim) == 1 and not Raising.grow(sim, 5, now), "nobody raises one at first, and none grows")
	check(not Raising.plant(sim, 3, Vector2i(40, 40), "seed", "pigface", now) and not Raising.plant(sim, 99, here, "seed", "pigface", now), "only its gardens can be planted")
	check(Raising.mine(sim) == 0 and sim.state.bag.seeds.pigface == 90, "and trying chooses nothing and costs nothing")
	check(Raising.plant(sim, 3, here, "seed", "pigface", now) and Raising.mine(sim) == 3 and sim.state.bag.seeds.pigface == 89, "the first plant makes it theirs")
	check(not Raising.plant(sim, 3, here, "seed", "pigface", now), "one on each square")
	var half := Raising._half(sim, "pigface")
	check(Raising.water(sim, 3, here, now) and not Raising.water(sim, 3, here, now), "it can be watered once")
	check(Raising.stage(sim, Raising.plant_on(sim, 3, here), now + half * 0.76) == 1, "and comes up sooner for it")
	# It grows one size at a time, up to what the story allows.
	check(Raising.grow(sim, 3, now) and Raising.size(sim) == 2 and Raising.grow(sim, 3, now) and not Raising.grow(sim, 3, now) and Raising.size(sim) == 3, "one size each time, as far as the story is")
	check(Raising.has_ground(sim, 3, here) and not Raising.plant_on(sim, 3, here).is_empty(), "what stood there still stands there")
	_grass()
	_picking()
	_moving()
	# Another one instead.
	check(Raising.plant(sim, 5, here, "seed", "pigface", now) and Raising.mine(sim) == 5 and Raising.size(sim) == 3, "planting on another chooses that one, as large as the first was")
	check(not Raising.plant_on(sim, 3, here).is_empty(), "and the first keeps its plants")
	# Dug up and put back, it is as old as it was.
	var later := now + half * 2.5
	check(Raising.dig_up(sim, 3, here, later) and sim.state.bag.potted[-1].stage == 2 and Raising.plant_on(sim, 3, here).is_empty(), "it can be dug up")
	check(Raising.plant(sim, 3, here, "potted", "pigface", later) and Raising.stage(sim, Raising.plant_on(sim, 3, here), later) == 2, "and is as grown where it goes next")
	# Away for a month, with the clock moved back, and through a file.
	sim.state.bay.later = "something from a newer build"
	sim.state.bay.at["77"] = {"1_1": {"id": "moon_tree", "t": now}}
	var said := Mend.home(sim.state, sim.content, now)
	check(said.is_empty() and sim.state.bay.has("later") and sim.state.bay.at.has("77"), "what a newer build left is kept: %s" % said)
	var again := Sim.new(Content.new(), 7)
	again.resume(SaveFile.decode(SaveFile.encode(sim.state)), now + 30.0 * 86400.0)
	check(Raising.mine(again) == 3 and Raising.size(again) == 3 and Raising.stage(again, Raising.plant_on(again, 5, here), now + 30.0 * 86400.0) == 2, "a month away costs nothing")
	var old := Raising.stage(again, Raising.plant_on(again, 5, here), now)
	again.resume(again.state, now)
	check(Raising.stage(again, Raising.plant_on(again, 5, here), now) >= old, "and a clock set back takes nothing away")
	# There is an end to it, and it says so by refusing, never by dropping one.
	var put := 0
	for id: String in Shell.high_at(4, 3):
		for tile: Vector2i in Content.tiles_in(id):
			put += int(Raising.plant(sim, 4, tile, "seed", "pigface", now))
	check(put == Raising.MOST and Raising.is_full(sim, 4) and sim.state.bag.seeds.pigface == 88 - put, "%d on one shell" % put)
	quit(1 if failures else 0)


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
	print(("ok      " if ok else "FAILED: ") + what)


## It goes out from the first thing planted, stays when that is dug up, and reaches new ground last.
func _grass() -> void:
	var sim := Sim.new(Content.new(), 7)
	sim.start_new(now)
	sim.state.bag.seeds = {"pigface": 9}
	var here := Vector2i(1, 2)
	var near := Vector2(here) + Vector2(1.0, 0.5)
	var far := Vector2(here) + Vector2(4.5, 0.5)
	check(Raising.grass(sim, 3, now).call(near) < 0.0, "the shells are bare at first")
	Raising.plant(sim, 3, here, "seed", "pigface", now)
	check(Raising.grass(sim, 3, now).call(near) > 0.0 and Raising.grass(sim, 3, now).call(far) < 0.0, "grass comes up round the first plant")
	check(Raising.grass(sim, 3, now + 48 * 3600.0).call(far) > 0.0, "and goes on from there by itself")
	Raising.dig_up(sim, 3, here, now)
	check(Raising.grass(sim, 3, now).call(near) > 0.0, "it stays when that is dug up")
	var later := now + 240 * 3600.0
	Raising.grow(sim, 2, later)
	var old: Array = Shell.high_at(3, 1).keys()
	var tile: Vector2i = Content.tiles_in(Shell.high_at(3, 2).keys().filter(func(id: String) -> bool: return id not in old)[0])[0]
	var fresh := Vector2(tile) + Vector2(0.5, 0.5)
	check(Raising.grass(sim, 3, later).call(fresh) < 0.0 and Raising.grass(sim, 3, later).call(far) > 0.0, "new ground is bare, and what was there stays green")
	check(Raising.grass(sim, 3, later + 72 * 3600.0).call(fresh) > 0.0, "and grass comes over it too")
	Raising.shift(sim, 50.0)
	check(is_equal_approx(sim.state.bay.first["3"].t, now + 50.0) and is_equal_approx(sim.state.bay.grown_utc, later + 50.0), "its times move with the clock")


func _picking() -> void:
	var sim := Sim.new(Content.new(), 7)
	sim.start_new(now)
	sim.state.bag.seeds = {"pigface": 1}
	var here := Vector2i(1, 2)
	Raising.plant(sim, 3, here, "seed", "pigface", now)
	check(Raising.pick(sim, 3, here, now).is_empty(), "a seedling has nothing to pick")
	var grown := now + 200 * 3600.0
	check(Raising.pick(sim, 3, here, grown).gift == "pigface" and int(sim.state.bag.gifts.pigface) == 1, "a grown one has")
	check(Raising.pick(sim, 3, here, grown).is_empty() and Raising.has_gift(sim, 3, here, grown + 13 * 3600.0), "and again after a while")


## The shell that a home leaves lies in the bay with what has seeded itself, and can be lived on again.
func _parked(sim: Sim, from: int) -> void:
	check(Raising.lies_there(sim, 2) == (from == 2), "today's larger one lies there once it was left")
	var left := Shell.nth(sim.state)
	sim.state.shell.paint = ["rust", "slate"]
	var next := 3 if left != 3 else 4
	sim.state.bag.seeds.pigface = 5
	check(Raising.size_of(sim, next) == 1, "one that nobody has raised is small")
	check(Raising.plant(sim, next, Vector2i(1, 2), "seed", "pigface", now) and Raising.size(sim) == 4, "the next starts as large as the last had grown")
	var had := {}
	for p: Dictionary in sim.state.home.plants:
		if sim.item_at(Sim.tile_of(p)).is_empty():
			had[Raising.square(Sim.tile_of(p))] = p.id
	var many: int = sim.state.home.plants.size() + sim.state.bag.potted.size()
	check(Raising.tow(sim) and Moving.move(sim, now) and Shell.nth(sim.state) == next, "a home can move again")
	check(sim.state.home.plants.size() + sim.state.bag.potted.size() == many + 1, "and everything comes along")
	check(Raising.lies_there(sim, left) and Raising.size_of(sim, left) == 4 and Raising.paint_of(sim, left) == ["rust", "slate"], "the one it left lies in the bay, as large as it was and in its colours")
	var there := Raising.plants(sim, left)
	check(there.size() > 10 and there.size() <= Raising.MOST and there.keys().all(func(at: String) -> bool: return had.get(at, "") == there[at].id), "with its plants: %d of %d" % [there.size(), had.size()])
	check(Raising.grass(sim, left, now).call(Vector2(2.5, 2.5)) > 0.0, "and green")
	var said := PackedStringArray()
	Raising.mend(sim.state, said)
	check(said.is_empty(), "nothing there has to be mended: %s" % [said])
	check(Raising.plant(sim, left, Vector2i(Raising.tile_of(_free_on(sim, left))), "seed", "pigface", now) and Raising.tow(sim) and Moving.move(sim, now) and Shell.nth(sim.state) == left, "and they can move back onto it")


func _free_on(sim: Sim, n: int) -> String:
	for id: String in Raising.gardens(sim, n):
		for tile: Vector2i in Content.tiles_in(id):
			if Raising.can_plant(sim, n, tile, "pigface"):
				return Raising.square(tile)
	return "0_0"


## The home moves onto it, and what was planted there comes along.
func _moving() -> void:
	for from: int in [1, 2]:
		for n: int in Shell.NEWER:
			var sim := Sim.new(Content.new(), 7)
			sim.start_new(now)
			if from == 2:
				sim.mark_seen(Moving.FOUND)
				check(Moving.move(sim, now), "it moves onto today's larger one first")
			var old: Dictionary = Shell.old(sim.state).duplicate(true)
			sim.state.bag.seeds = {"pigface": 90}
			check(not Raising.can_be_towed(sim), "nothing to tow before one is raised")
			sim.mark_seen(Moving.DAY)
			for tile: Vector2i in Content.tiles_in(Shell.FIXED):
				Raising.plant(sim, n, tile, "seed", "pigface", now)
			var many := Raising.plants(sim, n).size()
			check(many > 10 and not Raising.can_be_towed(sim), "it has to have grown first")
			while Raising.grow(sim, Raising.due(sim), now):
				pass
			check(Raising.size(sim) == 4 and Raising.tow(sim) and Moving.which(sim) == [n, 4], "then it can be taken along")
			check(not Raising.lies_there(sim, n) and not Raising.can_plant(sim, n, Vector2i(1, 2), "pigface") and Moving.is_there(sim), "and its bank is empty")
			var things: int = sim.state.home.items.size()
			var plants: int = sim.state.home.plants.size() + sim.state.bag.potted.size()
			check(Moving.move(sim, now) and Shell.nth(sim.state) == n and Shell.size(sim.state) == 4, "the home moves onto it")
			check(sim.state.home.plants.size() + sim.state.bag.potted.size() == plants + many, "with every plant from there and from home")
			check(sim.state.home.items.size() >= things, "and every thing")
			var at := {}
			for p: Dictionary in sim.state.home.plants:
				check(not at.has(Sim.tile_of(p)) and sim.terrace_of(Sim.tile_of(p)) != "", "each on ground of its own")
				at[Sim.tile_of(p)] = true
			check(Raising.mine(sim) == 0 and Raising.size(sim) == 4 and Raising.plants(sim, n).is_empty() and not Moving.is_there(sim), "and nothing is raised any more")
			if from == 2:
				check(Shell.old(sim.state) == old, "the first shell stays as it was left")
			_parked(sim, from)
