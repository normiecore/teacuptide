extends "res://tests/home_base.gd"
## Something is put down where an animal stands, with more things all round it. Whoever has no wings gets out on foot: no
## faster than it walks or hops, past what stands there and not through it, and never through a wall. The same for the
## player's small crabs, and for somebody who lives here and gets up from a bed.


const Homes := preload("res://tests/homes.gd")
const LOOK := 0.1  ## Seconds between looks.
const SWIFT := 1.25  ## Metres in one look that nobody covers. One hop over the edge of a tile is the quickest there is.
const ROUND := 2  ## Tiles of things on each side.

var _middle := Vector2i(3, 2)


func play() -> void:
	main.walker.enter(Vector2i(-2, 5), main.home.tile_middle, main.open_at_home)
	var ids: Array = Wildlife.all().keys().filter(func(id: String) -> bool: return _walks(id))
	check(ids.size() > 12, "there are many who walk: %d" % ids.size())
	var only := OS.get_environment("ONLY")  # Some of them: "0/3" is the first of three shares.
	for i in ids.size():
		if only != "" and i % int(only.get_slice("/", 1)) != int(only.get_slice("/", 0)):
			continue
		await shut_in(ids[i], ["clay_pot", "", "log_stool"][i % 3], ["", "table", "clay_pot"][i % 3])
	if only == "" or only.begins_with("0"):
		await small_crabs()
		await shut_in_for_good()


static func _walks(id: String) -> bool:
	var about: Dictionary = Animal.code(id).ABOUT
	return not about.has("flap") and not about.get("only_flies", false) and not about.get("hangs", false) and not about.get("swims", false) and about.get("gait", "walk") != "swim" and id != "glider"


func clear() -> void:
	sim.state.home.items = []
	sim.state.home.plants = []
	main.home.refresh()


## Things on every tile round the middle, and `on` last, where the animal is.
func fill(round_it: String, on: String) -> void:
	for x in range(-ROUND, ROUND + 1):
		for y in range(-ROUND, ROUND + 1):
			var t := _middle + Vector2i(x, y)
			if t == main.walker.tile or t == _middle:
				continue
			if round_it == "":
				if sim.can_plant(t):
					plant(["sea_daisy", "taro", "silver_grass"][posmod(x + y, 3)], t)
			elif sim.can_place(round_it, t, 0):
				quietly_put(round_it, t)
	if on == "":
		plant("taro", _middle)
	elif sim.can_place(on, _middle, 0):
		quietly_put(on, _middle)
	else:
		quietly_put("clay_pot", _middle)
	main.home.refresh()


func quietly_put(id: String, tile: Vector2i) -> void:
	sim.state.bag.stored_items.append({"id": id, "from_place": "long_sand", "skin": null})
	sim.place_stored(id, tile, 0, main.clock.now())


func shut_in(id: String, round_it: String, on: String, for_good := false) -> void:
	clear()
	var there: Critters = main.wildlife.at_home
	for o in there.ones:
		o.node.queue_free()
	there.ones.clear()
	there._due.clear()
	there._coming.clear()
	there.shut.clear()
	there.others.clear()
	there._opens.clear()
	var one := there._one({"id": id, "kind": 0, "spot": "ground", "count": 1}, 0, "day", true)
	one.tile = _middle
	one.size = float(Animal.code(id).ABOUT.size)
	one.speed = float(Animal.code(id).ABOUT.get("speed", 1.0))
	one.node = Animal.make(main.look, id, one.kind)
	there.add_child(one.node)
	there._settle(one)
	one.range_ = there._reach(one, {})
	one.wait = 30.0
	there.ones.append(one)
	await wait(0.3)
	if for_good:
		there._open = func(_t: Vector2i) -> bool: return false
	fill(round_it, on)
	if for_good:
		await wait(6.0)
		var off: Vector3 = one.node.position - main.home.tile_middle(_middle)
		check(one.tile == _middle and one.flight.is_empty() and Vector2(off.x, off.z).length() > 0.3 and Vector2(off.x, off.z).length() < 0.6, "with no room anywhere it waits beside it: %s" % off)
		there._open = main.open_at_home
		there._opens.clear()
	var was := one.node.position
	var what := "%s among %s, under %s" % [id, "plants" if round_it == "" else round_it, "a plant" if on == "" else on]
	var flew := false
	var most := 0.0
	var through := INF
	var left := ceili(5.0 / (one.speed * 1.6) / LOOK) + 40
	var whole := left
	var out := false
	var shown := false
	while left > 0 and not out:
		left -= 1
		await wait(LOOK)
		var now := one.node.position
		most = maxf(most, Vector2(now.x - was.x, now.z - was.z).length())
		was = now
		flew = flew or not one.flight.is_empty()
		var tile: Vector2i = main.home.tile_at(now)
		if tile != _middle:
			through = minf(through, _nearest(now))
			if pictures and not shown:
				shown = true
				await picture(id)
		one.wait = maxf(one.wait, 5.0)
		out = tile != _middle and one.path.is_empty() and one.on_step.is_empty() and main.open_at_home(one.tile)
	if OS.get_environment("ONLY") != "":
		print("%s: %s, %.2f m, %.2f near, flew %s, %d looks, path %s past %s at %s" % [what, out, most, through, flew, whole - left, one.path, one.past, one.tile])
	check(out, "%s: it gets out (%s)" % [what, one.tile])
	check(not flew, "%s: on foot" % what)
	check(most < SWIFT * maxf(1.0, one.speed * 1.6 * LOOK), "%s: and no faster than it goes, %.2f m in a tenth of a second" % [what, most])
	check(through > 0.2, "%s: nor through anything (%.2f)" % [what, through])


## How near it comes to the middle of anything that stands on one tile.
func _nearest(at: Vector3) -> float:
	var least := INF
	for thing: Dictionary in sim.state.home.items + sim.state.home.plants:
		if sim.content.size_of(thing.id, 0) != Vector2i.ONE if thing.has("turn") else false:
			continue
		var off: Vector3 = at - main.home.tile_middle(Sim.tile_of(thing))
		if absf(off.y) < 0.6:
			least = minf(least, Vector2(off.x, off.z).length())
	return least


## Each in turn where things are put on it and all round it.
func small_crabs() -> void:
	clear()
	for o in main.wildlife.at_home.ones:
		o.node.queue_free()
	main.wildlife.at_home.ones.clear()
	sim.crabs.data.mine = Homes.full(main.content).crabs.mine.filter(func(k: Dictionary) -> bool: return k.out).slice(0, 1)
	main.crabs._show_home()
	var group: SmallCrabs = main.crabs.at_home
	for round_it: String in ["clay_pot", "", "log_stool"]:
		clear()
		await wait(1.0)
		var p := group.pals[0]
		p.path.clear()
		p.next = {}
		p.hop = {}
		p.perch = {}
		p.past = {}
		p.tile = _middle
		p.node.position = main.home.tile_middle(_middle)
		p.wait = 30.0
		await wait(0.2)
		fill(round_it, "")
		var was := p.node.position
		var most := 0.0
		var through := INF
		var out := false
		for look in 200:
			await wait(LOOK)
			var now := p.node.position
			most = maxf(most, Vector2(now.x - was.x, now.z - was.z).length())
			was = now
			p.wait = maxf(p.wait, 5.0)
			if main.home.tile_at(now) != _middle:
				through = minf(through, _nearest(now))
			out = p.path.is_empty() and p.hop.is_empty() and main.open_at_home(p.tile)
			if out:
				break
		var what := "a small crab among " + ("plants" if round_it == "" else round_it)
		check(out and p.perch.is_empty(), "%s gets out (%s)" % [what, p.tile])
		check(most < 0.5, "%s: on its own legs, %.2f m in a tenth of a second" % [what, most])
		check(through > 0.2, "%s: and through nothing (%.2f)" % [what, through])


## With nothing free anywhere it waits beside what was put there, and sets off once there is room.
func shut_in_for_good() -> void:
	await shut_in("wombat", "clay_pot", "", true)


