extends "res://tests/home_base.gd"
## Every home that was ever saved for a test moves onto each shell with gardens of its own shape: nothing is lost, all of it
## stands where it may stand, as many gardens as said stay whole, and every piece of ground can be walked to.
##   scripts/test.py sharing_out

const CLIMBS := 0.8  ## Metres from one garden to the next on foot. Anything higher needs a ladder, and another way round.
const HOMES := "res://tests/homes/"


func play() -> void:
	var homes := ["res://tests/home_full.json"]
	for file in DirAccess.get_files_at(HOMES):
		if file.ends_with(".json"):
			homes.append(HOMES + file)
	for n: int in Shell.NEWER:
		if Shell.is_patched(n):
			is_sound(n)
			grows_with(n)
			for path: String in homes:
				moves(path, n)


## The first garden stays, no piece is tiny, and enough of it is garden.
func is_sound(n: int) -> void:
	var what: Dictionary = Shell.NEWER[n]
	var squares := 0
	var seen := {}
	for id: String in what.high:
		var tiles := Content.tiles_in(id)
		squares += tiles.size()
		check(tiles.size() >= 6, "%s: %s has room for something" % [what.name, id])
		for tile in tiles:
			check(not seen.has(tile), "%s: %s belongs to one garden" % [what.name, tile])
			seen[tile] = true
	var near := [Vector2i(0, 5)]
	var reached := {}
	while not near.is_empty():  # On foot from the ladder, with no step higher than somebody can take.
		var t: Vector2i = near.pop_back()
		if reached.has(t):
			continue
		reached[t] = true
		for way: Vector2i in Land.WAYS:
			if seen.has(t + way) and absf(high_of(what, t + way) - high_of(what, t)) <= CLIMBS + 0.01:
				near.append(t + way)
	check(reached.size() == squares, "%s: %s can't be walked to" % [what.name, seen.keys().filter(func(t: Vector2i) -> bool: return not reached.has(t))])
	var beside := 0
	for id: String in what.land:
		for tile in Content.land_rects(id, what.high.keys()).reduce(func(all: Array, r: Rect2i) -> Array: return all + _tiles(r), []):
			beside += 1
			check(not seen.has(tile), "%s: %s is not garden already" % [what.name, tile])
	check(squares >= 252 and beside <= Land.MOST, "%s: %d squares, and %d to lay" % [what.name, squares, beside])
	print("SHELL %s: %d squares, %d to lay" % [what.name, squares, beside])


func high_of(what: Dictionary, tile: Vector2i) -> float:
	for id: String in what.high:
		if Content.has_tile(id, tile):
			return what.high[id]
	return INF


func _tiles(r: Rect2i) -> Array:
	var out := []
	for y in r.size.y:
		for x in r.size.x:
			out.append(r.position + Vector2i(x, y))
	return out


func moves(path: String, n: int) -> void:
	var it := Sim.new(sim.content, 3)
	it.state = SaveFile.decode(FileAccess.get_file_as_string(path))
	Mend.home(it.state, sim.content, main.clock.now())
	Rooms.step_out(it)
	var name_ := "%s on %s" % [path.get_file(), Shell.NEWER[n].name]
	var before := count(it)
	var stood := {}
	for thing: Dictionary in it.state.home.items + it.state.home.plants:
		stood[int(thing.uid)] = Sim.tile_of(thing)
	var first := stood.keys().filter(func(uid: int) -> bool: return Content.has_tile(Shell.FIXED, stood[uid]))
	var since := Time.get_ticks_msec()
	var plan := SharingOut.plan(it, n)
	var took := Time.get_ticks_msec() - since
	var told := SharingOut.tells(it, n)
	check(told == {"gardens": plan.gardens, "whole": plan.whole, "away": plan.away.size()} and told.away == 0, "%s: what is said before it moves is what happens, and nothing has to wait" % name_)
	Moving._across(it, main.clock.now(), n)
	comes_with(it, n, name_)
	var after := count(it)
	for id: String in before:
		check(after.get(id, 0) >= before[id], "%s: %d of %d %s" % [name_, after.get(id, 0), before[id], id])
	check(first.all(func(uid: int) -> bool: return it.by_uid(uid).is_empty() or Sim.tile_of(it.by_uid(uid)) == stood[uid]), "%s: the first garden stays" % name_)
	check((it.state.home.items + it.state.home.plants).all(func(t: Dictionary) -> bool: return it.terrace_of(Sim.tile_of(t)) != ""), "%s: all of it has ground under it" % name_)
	var back := SaveFile.decode(SaveFile.encode(it.state))
	var said := Array(Mend.home(back, sim.content, main.clock.now()))
	check(said.is_empty(), "%s: all of it may stand there, but %s" % [name_, said])
	print("SHARED %s: %d of %d gardens whole, %d tiles moved, %d away, %d ms" % [name_, plan.whole, plan.gardens, plan.moves.size(), plan.away.size(), took])


## Its ladders and ropes are up, each where it was meant to be, and a second move leaves them behind.
func comes_with(it: Sim, n: int, name_: String) -> void:
	for way: Dictionary in ShellWays.all(n):
		for tile: Vector2i in way.tiles.slice(0, 1) if way.id == Ladders.ID else way.tiles:
			check(it.state.home.items.any(func(i: Dictionary) -> bool: return i.id == way.id and Sim.tile_of(i) == tile and i.look.has("came")), "%s: a %s stands at %s" % [name_, way.id, tile])
	check(RopePosts.ways(it).filter(func(w: Dictionary) -> bool: return w.a.look.has("came")).all(func(w: Dictionary) -> bool: return w.wrong.is_empty()), "%s: each rope has a free way" % name_)
	var later := Sim.new(it.content, 3)
	later.state = it.state.duplicate(true)
	ShellWays.leave(later)
	check(not (later.state.home.items + later.state.bag.stored_items).any(func(i: Dictionary) -> bool: return i.get("look") is Dictionary and i.look.has("came")), "%s: they stay with the shell" % name_)


## Grown a size at a time, each comes once.
func grows_with(n: int) -> void:
	var it := Sim.new(sim.content, 3)
	it.state = SaveFile.decode(FileAccess.get_file_as_string("res://tests/home_full.json"))
	it.state.home.items = it.state.home.items.filter(func(i: Dictionary) -> bool: return Content.has_tile(Shell.FIXED, Sim.tile_of(i)))
	it.state.home.plants = []
	Rooms.step_out(it)
	Moving._across(it, main.clock.now(), n, 1)
	for size in range(2, Shell.SIZES.size() + 1):
		Moving.grow_to(it, size, main.clock.now())
	var want: int = ShellWays.all(n).reduce(func(sum: int, w: Dictionary) -> int: return sum + (1 if w.id == Ladders.ID else w.tiles.size()), 0)
	var got: int = it.state.home.items.filter(func(i: Dictionary) -> bool: return i.get("look") is Dictionary and i.look.has("came")).size()
	check(got == want, "%s: %d of %d ladders and posts came as it grew" % [Shell.NEWER[n].name, got, want])


## Everything there is of each kind, at home and in the satchel. Materials as well, since a house is handed back as those.
func count(it: Sim) -> Dictionary:
	var out := {}
	var add := func(id: String, by: int) -> void: out[id] = int(out.get(id, 0)) + by
	for item: Dictionary in it.state.home.items + it.state.bag.stored_items:
		if item.id != Land.LAWN and item.id != Land.BOARDS and not Groundwork.is_drawn(item):
			add.call(Hanging.of(item.id), 1)
	for plant: Dictionary in it.state.home.plants + it.state.bag.get("potted", []):
		add.call(plant.id, 1)
	return out
