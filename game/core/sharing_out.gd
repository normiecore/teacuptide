class_name SharingOut
extends RefCounted
## When a home moves onto a shell whose gardens have other shapes (data/shells.json, "parts"). The first garden stays as it
## is, square for square. Every other garden is carried over as it was arranged, if there is a place where all that stands
## in it fits. Otherwise it comes apart into what stood side by side, and if need be into single things, each as near to the
## rest as it can. What is left over waits in the satchel. Nothing is lost, and the ground is never shut off by it.
##
## All of it is worked out first (`plan`), so that the player can be told before they choose how much fits whole.

const NEAR := 1.0  ## A garden may lie across ground whose height differs by this much in metres, next to each other.


## {"moves": {tile: where it goes}, "away": {tile: true}, "gardens": how many had something in them, the first one too,
## "whole": how many of those stay as they are arranged, "open": the gardens there are then}. Tiles are on the ground floor.
static func plan(sim: Sim, n: int, size := 0) -> Dictionary:
	var out := _work_out(sim, n, size, false)
	if out.away.is_empty():
		return out
	var other := _work_out(sim, n, size, true)  # A cottage may only find room if nothing smaller has gone before it.
	return other if other.away.size() < out.away.size() else out


## What to tell somebody before they choose this shell: how many gardens they have things in, how many of those stay just as
## they are, and how many squares' worth of things would wait in the satchel.
static func tells(sim: Sim, n: int, size := 0) -> Dictionary:
	var out := Sim.new(sim.content, 1)
	out.state = sim.state.duplicate(true)
	Rooms.step_out(out)
	if not Shell.is_patched(n):
		return {"gardens": out.state.home.terraces.size(), "whole": out.state.home.terraces.size(), "away": 0}
	var found := plan(out, n, size)
	return {"gardens": found.gardens, "whole": found.whole, "away": found.away.size()}


static func _work_out(sim: Sim, n: int, size: int, large_first: bool) -> Dictionary:
	var high: Dictionary = Shell.high_at(n, size if size > 0 else Shell.SIZES.size())
	var open: Array = [Shell.FIXED] + high.keys().filter(func(id: String) -> bool: return id != Shell.FIXED)
	var ground := {}
	for id: String in open:
		for tile: Vector2i in Content.tiles_in(id):
			ground[tile] = id
	var out := {"moves": {}, "away": {}, "gardens": 1, "whole": 1, "open": open}
	var paper := {"ground": ground, "high": high, "taken": {}, "stops": {}, "under": ShellWays.rooms_under(n, high, ground), "tall": {}}
	for thing: Array in RopePosts.stand_up(sim) if not paper.under.is_empty() else []:
		var on := _down(thing[0])
		paper.tall[on] = maxf(paper.tall.get(on, 0.0), thing[1])
	for tile: Vector2i in ShellWays.squares(n):  # Its own ladders and ropes go up there.
		paper.taken[tile] = true
	var stops := _stops(sim)
	var by_garden := {}
	for bundle: Array in _bundles(sim):
		if bundle.all(func(t: Vector2i) -> bool: return Content.has_tile(Shell.FIXED, t)):
			_put(paper, out, bundle, Vector2i.ZERO, stops)
			continue
		var home := sim.terrace_of(bundle.filter(func(t: Vector2i) -> bool: return not Content.has_tile(Shell.FIXED, t))[0])
		by_garden.get_or_add(home, []).append(bundle)
	var gardens := by_garden.keys()
	var count := func(id: String) -> int: return by_garden[id].reduce(func(sum: int, b: Array) -> int: return sum + b.size(), 0)
	gardens.sort_custom(func(a: String, b: String) -> bool: return count.call(a) > count.call(b) or count.call(a) == count.call(b) and a < b)
	var apart := []
	var gone := {}  # Garden to how far its first large thing went.
	if large_first:
		var large := []
		for id: String in gardens:
			for bundle: Array in by_garden[id]:
				if bundle.size() >= MakeSpace.LARGE:
					large.append([bundle, id])
		large.sort_custom(func(a: Array, b: Array) -> bool: return a[0].size() > b[0].size() or a[0].size() == b[0].size() and a[0][0] < b[0][0])
		for one: Array in large:
			var by: Variant = _place(paper, [one[0]], gone.get(one[1], Vector2i.ZERO), stops)
			if by != null:
				gone.get_or_add(one[1], by)
				_put(paper, out, one[0], by, stops)
				by_garden[one[1]].erase(one[0])
	for id: String in gardens:  # The fullest first, while there is the most room.
		out.gardens += 1
		if gone.has(id):
			apart.append(id)
			continue
		var by: Variant = _place(paper, by_garden[id], Vector2i.ZERO, stops)
		if by == null:
			apart.append(id)
			continue
		out.whole += 1
		for bundle: Array in by_garden[id]:
			_put(paper, out, bundle, by, stops)
	for id: String in apart:
		var beside: Vector2i = gone.get(id, Vector2i.ZERO)
		for group: Array in _groups(by_garden[id]):
			var by: Variant = _place(paper, group, beside, stops)
			if by != null:
				beside = by
				for bundle: Array in group:
					_put(paper, out, bundle, by, stops)
				continue
			var left := group.duplicate()
			left.sort_custom(func(a: Array, b: Array) -> bool: return a.size() > b.size() or a.size() == b.size() and a[0] < b[0])
			for bundle: Array in left:
				by = _place(paper, [bundle], beside, stops)
				if by == null:
					for tile: Vector2i in bundle:
						out.away[tile] = true
				else:
					_put(paper, out, bundle, by, stops)
	return out


## Does what was planned, with everything of the home still on the old ground. What was laid beside the gardens is handed back.
static func carry_out(sim: Sim, plan_: Dictionary, now: float) -> void:
	var home: Dictionary = sim.state.home
	var is_away := func(thing: Dictionary) -> bool: return plan_.away.has(_down(Sim.tile_of(thing)))
	for plant: Dictionary in home.plants.filter(is_away):
		MakeSpace.lift_out(sim, plant, now)
	var away: Array = home.items.filter(func(i: Dictionary) -> bool: return sim.content.layer_of(i.id) != Content.LAND and is_away.call(i))
	var last := func(i: Dictionary) -> int: return 2 if House.is_house(i) else 1 if Groundwork.is_drawn(i) else 0
	away.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return last.call(a) < last.call(b) or last.call(a) == last.call(b) and int(a.uid) < int(b.uid))
	for item: Dictionary in away:
		sim.put_away(item)
	var laid: Array = home.items.filter(func(i: Dictionary) -> bool: return sim.content.layer_of(i.id) == Content.LAND)
	home.items = home.items.filter(func(i: Dictionary) -> bool: return sim.content.layer_of(i.id) != Content.LAND)
	for square: Dictionary in laid:
		if square.get("from_place") != Moving.PLACE or not square.get("back", {"": 1}).is_empty():  # Grass that came with a shell cost nothing.
			Groundwork.hand_back(sim.state, square)
	for thing: Dictionary in home.items + home.plants:
		thing.tile = _moved(plan_, Sim.tile_of(thing))
	home.terraces.assign(plan_.open)
	Land.forget()
	House.forget()
	GardenBed.settle(sim)
	sim.dirty = true


static func _moved(plan_: Dictionary, tile: Vector2i) -> Array:
	var low := _down(tile)
	var to: Vector2i = plan_.moves.get(low, low) + tile - low
	return [to.x, to.y]


static func _down(tile: Vector2i) -> Vector2i:
	return House.down(tile) if House.is_up(tile) else tile


## What can only go together, as lists of tiles: a thing with all of its feet, and a house with all that is in it.
static func _bundles(sim: Sim) -> Array:
	var with := {}  # Tile to another of its bundle, or to itself.
	var of := func(t: Vector2i) -> Vector2i:
		while with[t] != t:
			t = with[t]
		return t
	var join := func(cells: Array) -> void:
		for cell: Vector2i in cells:
			if not with.has(cell):
				with[cell] = cell
			with[of.call(cell)] = of.call(cells[0])
	for item: Dictionary in sim.state.home.items:
		if sim.content.layer_of(item.id) != Content.LAND:
			join.call(Groups.cells(sim, item).map(_down))
	for plant: Dictionary in sim.state.home.plants:
		join.call([_down(Sim.tile_of(plant))])
	for item: Dictionary in sim.state.home.items:
		var tile := _down(Sim.tile_of(item))
		if House.is_house(item):
			for way: Vector2i in Land.WAYS:
				if not House.at(sim, tile + way).is_empty() and sim.terrace_of(tile + way) == sim.terrace_of(tile):
					join.call([tile, tile + way])
		elif sim.content.layer_of(item.id) == Content.WALL:  # It hangs on what stands beyond.
			var beyond: Vector2i = tile + Rims.SIDES[posmod(int(item.turn), 4)]
			if with.has(beyond):
				join.call([tile, beyond])
	var out := {}
	for tile: Vector2i in with:
		out.get_or_add(of.call(tile), []).append(tile)
	return out.values()


## Bundles that stand side by side, the largest group first.
static func _groups(bundles: Array) -> Array:
	var on := {}
	for i in bundles.size():
		for tile: Vector2i in bundles[i]:
			on[tile] = i
	var out := []
	var seen := {}
	for i in bundles.size():
		if seen.has(i):
			continue
		seen[i] = true
		var group := [i]
		for j: int in group:  # It grows while it is gone through.
			for tile: Vector2i in bundles[j]:
				for way: Vector2i in Land.WAYS:
					var k: int = on.get(tile + way, -1)
					if k >= 0 and not seen.has(k):
						seen[k] = true
						group.append(k)
		out.append(group.map(func(j: int) -> Array: return bundles[j]))
	var squares := func(g: Array) -> int: return g.reduce(func(sum: int, b: Array) -> int: return sum + b.size(), 0)
	out.sort_custom(func(a: Array, b: Array) -> bool: return squares.call(a) > squares.call(b) or squares.call(a) == squares.call(b) and a[0][0] < b[0][0])
	return out


## Tiles that nobody walks over: rooms and what stands on the ground. People get past plants.
static func _stops(sim: Sim) -> Dictionary:
	var out := {}
	for item: Dictionary in sim.state.home.items:
		if sim.content.layer_of(item.id) in [Content.SOLID, Content.HOUSE]:
			for cell in Groups.cells(sim, item):
				if not House.is_up(cell):
					out[cell] = true
	return out


## How far these bundles go, all by the same, to the free ground nearest to having gone by `beside`. Null if nowhere has them.
static func _place(paper: Dictionary, bundles: Array, beside: Vector2i, stops: Dictionary) -> Variant:
	var first: Vector2i = bundles[0][0]
	var ways := []
	for tile: Vector2i in paper.ground:
		if not paper.taken.has(tile):
			ways.append(tile - first)
	ways.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var by := (a - beside).length_squared() - (b - beside).length_squared()
		return by < 0 or by == 0 and a < b)
	for by: Vector2i in ways:
		if _fits(paper, bundles, by) and _leaves_ways(paper, bundles, by, stops):
			return by
	return null


static func _fits(paper: Dictionary, bundles: Array, by: Vector2i) -> bool:
	var low := INF
	var top := -INF
	for bundle: Array in bundles:
		var level: String = paper.ground.get(bundle[0] + by, "")
		for tile: Vector2i in bundle:
			if level == "" or paper.ground.get(tile + by, "") != level or paper.taken.has(tile + by) or paper.tall.get(tile, 0.0) > paper.under.get(tile + by, INF):
				return false
		low = minf(low, paper.high[level])
		top = maxf(top, paper.high[level])
	return top - low <= NEAR


## Whether every piece of ground that could be walked to still can be.
static func _leaves_ways(paper: Dictionary, bundles: Array, by: Vector2i, stops: Dictionary) -> bool:
	var new := {}
	for bundle: Array in bundles:
		for tile: Vector2i in bundle:
			if stops.has(tile):
				new[tile + by] = true
	if new.is_empty():
		return true
	return _reached(paper, new).size() >= _reached(paper, {}).size()


static func _reached(paper: Dictionary, more: Dictionary) -> Dictionary:
	var out := {}
	var seen := {}
	var next := []
	for x in range(0, 6):  # In front, where the ladder is.
		next.append(Vector2i(x, 5))
	while not next.is_empty():
		var tile: Vector2i = next.pop_back()
		if seen.has(tile) or not paper.ground.has(tile) or paper.stops.has(tile) or more.has(tile):
			continue
		seen[tile] = true
		out[paper.ground[tile]] = true
		for way: Vector2i in Land.WAYS:
			next.append(tile + way)
	return out


static func _put(paper: Dictionary, out: Dictionary, bundle: Array, by: Vector2i, stops: Dictionary) -> void:
	for tile: Vector2i in bundle:
		out.moves[tile] = tile + by
		paper.taken[tile + by] = true
		if stops.has(tile):
			paper.stops[tile + by] = true
