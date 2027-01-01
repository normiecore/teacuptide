extends SceneTree
## Things that are asked about many times a second must stay quick, and say the same as the long way round does.

const Homes := preload("res://tests/homes.gd")

var content := Content.new()
var words: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/words.json"))
var fails := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		printerr("FAILED: " + what)
	fails += int(not ok)


func _initialize() -> void:
	content.give_words(words)
	sizes()
	ways()
	var new := Sim.new(content, 7)
	new.start_new(1782000000.0)
	rules(new, "a new home")
	for n in 3:
		var sim := Sim.new(content, n)
		var home: Dictionary = Homes.full(content, n + 5)
		sim.resume(home, float(home.last_seen_utc) + 60.0)
		rules(sim, "full home %d" % n)
	print("Asked once test %s" % ("passed" if fails == 0 else "failed"))
	quit(int(fails > 0))


func sizes() -> void:
	for list: Array in Sizes.ALL:
		for size: Dictionary in list:
			check(Sizes.of(size.id) == list, "%s is found among its sizes" % size.id)
	check(Sizes.of("lantern").is_empty() and Sizes.kind("lantern") == "lantern", "a lantern comes in one size")


func rules(sim: Sim, where: String) -> void:
	check(Tasks.has_any(sim, words) == not Tasks.all(sim, words).is_empty(), "whether there is anything to read, in " + where)
	var wants := Patterns.all(sim)
	check(Deeds.met_of(sim, wants) == wants.keys().filter(func(id: String) -> bool: return Deeds.met(sim, wants[id])), "what can be learnt, in " + where)
	check(Deeds._lists.is_empty() and not Deeds._keeps, "and no list is kept after that, in " + where)
	if Guide.wanted_things(sim).any(sim.can_make):
		return
	var had: Array = (Rooms.items(sim) + sim.state.bag.stored_items).map(func(i: Dictionary) -> String: return i.id)
	var can: Array = sim.content.objects.keys().filter(func(id: String) -> bool: return id not in had and sim.can_make(id))
	var first: Array = can.slice(0, 1)
	for use: String in ["table", "rest", "fire", "water"]:
		var of := can.filter(func(id: String) -> bool: return use in sim.content.objects[id].tags)
		first = of if not of.is_empty() else first
	check(Guide.next_to_make(sim) == ("" if first.is_empty() else first[0]), "what to make next, in " + where)


## On ground with things about, the way is as short as it can be, and nobody asks over and over whether a tile is open.
func ways() -> void:
	var dice := RandomNumberGenerator.new()
	for n in 12:
		dice.seed = n
		var shut := {}
		for i in 110:
			shut[Vector2i(dice.randi() % 20, dice.randi() % 20)] = true
		shut.erase(Vector2i.ZERO)
		var asked := {}
		var open := func(t: Vector2i) -> bool: return Rect2i(0, 0, 20, 20).has_point(t) and not shut.has(t)
		var walker := Walker.new(null)
		walker._middle = func(t: Vector2i) -> Vector3: return Vector3(t.x, 0, t.y)
		walker._open = func(t: Vector2i) -> bool:
			asked[t] = int(asked.get(t, 0)) + 1
			return open.call(t)
		var steps := {Vector2i.ZERO: 0}
		var queue: Array[Vector2i] = [Vector2i.ZERO]
		for here: Vector2i in queue:
			for x in range(-1, 2):
				for y in range(-1, 2):
					var t: Vector2i = here + Vector2i(x, y)
					if not steps.has(t) and open.call(t) and open.call(here + Vector2i(x, 0)) and open.call(here + Vector2i(0, y)):
						steps[t] = steps[here] + 1
						queue.append(t)
		var came := {}
		walker.find_path(Vector2i.ZERO, {}, {}, came)
		check(came.size() == steps.size(), "all of the ground that can be reached is, %d" % n)
		check(asked.values().max() <= 2, "no tile is asked about over and over, %d: %d" % [n, asked.values().max()])
		var end: Vector2i = queue[-1]
		check(walker.find_path(Vector2i.ZERO, {end: true}).size() == steps[end], "the shortest way, %d" % n)
