class_name Raising
extends RefCounted
## The shell that somebody raises out at the bay (core/bay.gd). The first thing planted on one makes it theirs, and planting on
## another changes their mind. What stands on the first stays there. How large they are goes by the story and never by what was
## planted, and is the same for whichever is chosen, so nothing is lost by choosing another. Being away costs nothing there.
##
## Kept in state.bay as {"mine": number of the shell, left out until one is chosen, "size": how far it has grown, from 1, "at":
## {number as text: {SQUARE: {"id", "t", "from", "cared", "gift_utc"}}}}. A square is "X_Y", counted as at home, so that it is
## the same one once the shell is lived on. The plants are kept as in core/fields.gd. "first" is {number as text: {"on": SQUARE,
## "t"}}, where and when the first thing ever went in there, and "grown_utc" when it last grew. "kept" is {number: {"size", "paint"}}
## for those that aren't raised any more and stay as they had grown: the home lived there, or another was chosen since.

const WATERED := 0.25  ## Of what is left of a stage, as at home.
const MOST := 60  ## Plants on one shell, and on all of them together twice that. All copies of a home share little room.
const BY_THEN := 4  ## The size that it has on moving day.
const STARTS := 1.4  ## Squares of grass round the first thing planted, at once.
const SPREADS := 0.25  ## Squares further in an hour, so that the whole of it is green in two days.
const ROUND := 1.1  ## and round any other.


static func ensure(sim: Sim) -> void:
	if not sim.state.get("bay") is Dictionary:
		sim.state.bay = {"size": 1, "at": {}}


# --- The shell --------------------------------------------------------------------------------------------------------


## The number of the one they raise, or 0.
static func mine(sim: Sim) -> int:
	var n := int(sim.state.get("bay", {}).get("mine", 0))
	return n if Shell.NEWER.has(n) else 0


static func size(sim: Sim) -> int:
	return clampi(int(sim.state.get("bay", {}).get("size", 1)), 1, Shell.SIZES.size())


## How far any of them has grown. Those that nobody has touched are small.
static func size_of(sim: Sim, n: int) -> int:
	return size(sim) if n == mine(sim) else clampi(int(_kept(sim, n).get("size", 1)), 1, Shell.SIZES.size())


static func _kept(sim: Sim, n: int) -> Dictionary:
	return sim.state.get("bay", {}).get("kept", {}).get(str(n), {})


## Its colours, as the home left it, or [] for those that it comes with.
static func paint_of(sim: Sim, n: int) -> Array:
	return _kept(sim, n).get("paint", [])


## The gardens that one of them has now. Today's larger shell lies there too once a home has left it.
static func gardens(sim: Sim, n: int) -> Array:
	return Shell.SECOND.keys() if n == 2 else Shell.high_at(n, size_of(sim, n)).keys() if Shell.NEWER.has(n) else []


static func _keep(sim: Sim, n: int, grown: int, paint: Array) -> void:
	sim.state.bay.get_or_add("kept", {})[str(n)] = {"size": grown, "paint": paint.duplicate()}


## The home is about to leave its shell, which goes back to the bay. Everything of theirs comes along, so what stays is what has seeded
## itself: the same plants on the same squares, but for those that stood in something, were crossed by hand or grow in water.
## The first shell stays at Long Sand instead (core/lodgers.gd).
static func park(sim: Sim, now: float) -> void:
	var n := Shell.nth(sim.state)
	if n == 1:
		return
	ensure(sim)
	_keep(sim, n, Shell.size(sim.state), Shell.paint(sim.state))
	var on := {}
	var room := mini(MOST, MOST * 2 - sim.state.bay.at.values().reduce(func(all: int, those: Dictionary) -> int: return all + those.size(), 0))
	for plant: Dictionary in Rooms.garden(sim).plants:
		var tile := Sim.tile_of(plant)
		if on.size() < room and not House.is_up(tile) and sim.item_at(tile).is_empty() and not Crosses.is_one(plant.id) and plant.id not in Cuttings.IN_WATER and sim.content.plants.has(plant.id) and has_ground(sim, n, tile):
			on[square(tile)] = {"id": plant.id, "t": now - _half(sim, plant.id) * int(plant.stage), "from": plant.get("from_place", Bay.PLACE)}
	sim.state.bay.at[str(n)] = on
	sim.state.bay.get_or_add("first", {})[str(n)] = {"on": "0_0", "t": now - 90.0 * 86400.0}  # Green all over.


## How large it may be by now: one size for each part of the story that is over, from the second on (core/story.gd).
static func due(sim: Sim) -> int:
	var parts := range(2, Story.LAST + 1).filter(func(part: int) -> bool: return Story.has_ended(sim, part)).size()
	return 1 + maxi(parts, BY_THEN - 1 if sim.seen(Moving.DAY) else 0)


## One size up, if the story has come far enough for `most`. Whoever is further on than their shell sees one after another.
## Returns whether it grew.
static func grow(sim: Sim, most: int, now: float) -> bool:
	ensure(sim)
	if mine(sim) == 0 or size(sim) >= mini(most, Shell.SIZES.size()):
		return false
	sim.state.bay.size = size(sim) + 1
	sim.state.bay.grown_utc = now
	sim.dirty = true
	return true


## The size in which one of them is shown with the home on it: as it will be on moving day, or larger once it is.
static func shown_at(sim: Sim, n: int) -> int:
	return maxi(BY_THEN, size(sim) if mine(sim) == n else 0)


## Whether the day has come for it to be taken to Long Sand, where the home moves onto it (core/moving.gd). It waits as long as they like.
static func can_be_towed(sim: Sim) -> bool:
	return mine(sim) != 0 and mine(sim) != Shell.nth(sim.state) and not is_towed(sim) and size(sim) >= mini(due(sim), Shell.SIZES.size()) and (sim.seen(Moving.DAY) or Story.has_ended(sim, 4))


## Whether it has left the bay, behind the crab or at Long Sand.
static func is_towed(sim: Sim) -> bool:
	return sim.state.get("bay", {}).get("towed", false) and mine(sim) != 0


static func tow(sim: Sim) -> bool:
	if not can_be_towed(sim):
		return false
	sim.state.bay.towed = true
	sim.dirty = true
	return true


## Whether a shell lies on its bank. The home is on it, or it is on its way there, and then the bank is empty.
static func lies_there(sim: Sim, n: int) -> bool:
	return n != Shell.nth(sim.state) and (n != 2 or not _kept(sim, n).is_empty()) and not (is_towed(sim) and mine(sim) == n)


## What stands on it goes along into the home that has just moved there: on its own square if nothing from home is there, or the
## nearest that is free, or else into the satchel.
static func bring_plants(sim: Sim, n: int, now: float) -> void:
	var home := Rooms.garden(sim)
	var free := {}
	var ways := ShellWays.squares(n)
	for id: String in Shell.heights(sim.state):
		for tile: Vector2i in Content.tiles_in(id):
			if tile not in ways and sim.can_plant(tile) and sim.item_at(tile).is_empty():
				free[tile] = true
	var all := as_at_home(sim, n, now)
	all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(free.has(Sim.tile_of(a))) > int(free.has(Sim.tile_of(b))))  # Those that can stay first.
	for plant: Dictionary in all:
		var was := Sim.tile_of(plant)
		plant.uid = sim._uid()
		home.plants.append(plant)
		if not free.erase(was):
			var best: Variant = null
			for tile: Vector2i in free:
				if best == null or (tile - was).length_squared() < (best - was).length_squared():
					best = tile
			if best == null:
				MakeSpace.lift_out(sim, plant, now)
				continue
			free.erase(best)
			plant.tile = [best.x, best.y]
	sim.dirty = true


## The home is on it now, so nothing is raised until something is planted on another, which starts as large as this had grown.
static func moved_onto(sim: Sim, n: int) -> void:
	if mine(sim) == n:
		for key: String in ["mine", "towed"]:
			sim.state.bay.erase(key)
		for of: String in ["at", "first", "kept"]:
			sim.state.bay.get(of, {}).erase(str(n))


# --- What stands on it ------------------------------------------------------------------------------------------------


static func square(tile: Vector2i) -> String:
	return "%d_%d" % [tile.x, tile.y]


static func tile_of(at: String) -> Vector2i:
	return Vector2i(int(at.get_slice("_", 0)), int(at.get_slice("_", 1)))


static func plants(sim: Sim, n: int) -> Dictionary:
	return sim.state.get("bay", {}).get("at", {}).get(str(n), {})


## What stands on a square, if this build knows it. A newer one may have put in more, and that is left alone.
static func plant_on(sim: Sim, n: int, tile: Vector2i) -> Dictionary:
	var p: Dictionary = plants(sim, n).get(square(tile), {})
	return p if sim.content.plants.has(p.get("id", "")) else {}


## Whether a square is one of its gardens now.
static func has_ground(sim: Sim, n: int, tile: Vector2i) -> bool:
	return gardens(sim, n).any(func(id: String) -> bool: return Content.has_tile(id, tile))


## What stands there as the garden of a home has it, each with a number of its own.
static func as_at_home(sim: Sim, n: int, now: float) -> Array:
	var out := []
	for at: String in plants(sim, n):
		var tile := tile_of(at)
		var p := plant_on(sim, n, tile)
		if p.is_empty() or not has_ground(sim, n, tile):
			continue
		var stands := stage(sim, p, now)
		out.append({"id": p.id, "uid": (tile.x + 50) * 100 + tile.y + 50, "tile": [tile.x, tile.y], "planted_utc": float(p.t), "from_place": p.get("from", Bay.PLACE), "stage": stands, "cared_this_stage": int(p.get("cared", -1)) >= stands,
			"stage_ready_utc": null if stands >= 2 else float(p.t) + _half(sim, p.id) * (stands + 1), "gift_ready_utc": float(p.get("gift_utc", now)) if stands >= 2 else null})
	return out


## Whether nothing more goes on that shell, or with 0 on any of them.
static func is_full(sim: Sim, n := 0) -> bool:
	return plants(sim, n).size() >= MOST or sim.state.bay.at.values().reduce(func(all: int, on: Dictionary) -> int: return all + on.size(), 0) >= MOST * 2


static func can_plant(sim: Sim, n: int, tile: Vector2i, id: String) -> bool:
	ensure(sim)
	return not is_towed(sim) and sim.content.plants.has(id) and id not in Cuttings.IN_WATER and has_ground(sim, n, tile) and not plants(sim, n).has(square(tile)) and not is_full(sim, n)


## Puts in a seed, or a plant that was dug up and is in the satchel. It makes that shell the one they raise.
static func plant(sim: Sim, n: int, tile: Vector2i, kind: String, id: String, now: float) -> bool:
	if not can_plant(sim, n, tile, id):
		return false
	var bag: Dictionary = sim.state.bag
	var here := {"id": id, "t": now, "from": bag.seed_sources.get(id, Bay.PLACE)}
	if kind == "seed":
		if int(bag.seeds.get(id, 0)) < 1:
			return false
		bag.seeds[id] = int(bag.seeds[id]) - 1
		if bag.seeds[id] == 0:
			bag.seeds.erase(id)
	else:
		var was := MakeSpace.next_potted(sim, id)
		if was.is_empty():
			return false
		bag.potted.remove_at(bag.potted.find_custom(func(p: Dictionary) -> bool: return is_same(p, was)))
		var half := _half(sim, id)
		var at := mini(int(was.stage), 2)
		var left: float = half if was.get("stage_ready_utc") == null else clampf(float(was.stage_ready_utc), 0.0, half)
		here = {"id": id, "t": now - half * at - (half - left if at < 2 else 0.0), "from": was.get("from_place", Bay.PLACE)}
		if was.get("cared_this_stage", false):
			here.cared = at
		if was.get("gift_ready_utc") != null:
			here.gift_utc = now + float(was.gift_ready_utc)
	sim.state.bay.at.get_or_add(str(n), {})[square(tile)] = here
	if mine(sim) not in [0, n]:
		_keep(sim, mine(sim), size(sim), paint_of(sim, mine(sim)))
	if mine(sim) != n:
		sim.state.bay.size = maxi(size(sim), size_of(sim, n))
	sim.state.bay.mine = n
	var first: Dictionary = sim.state.bay.get_or_add("first", {})
	if not first.has(str(n)):
		first[str(n)] = {"on": square(tile), "t": now}
	sim.dirty = true
	return true


## Back into the satchel as it is. It stays their shell, also with nothing on it.
static func dig_up(sim: Sim, n: int, tile: Vector2i, now: float) -> bool:
	var p := plant_on(sim, n, tile)
	if p.is_empty():
		return false
	var at := stage(sim, p, now)
	sim.state.bag.potted.append({"id": p.id, "planted_utc": float(p.t), "from_place": p.get("from", Bay.PLACE), "stage": at, "cared_this_stage": int(p.get("cared", -1)) >= at,
		"stage_ready_utc": null if at >= 2 else roundf(maxf(0.0, _half(sim, p.id) * (at + 1) - (now - float(p.t)))),
		"gift_ready_utc": roundf(maxf(0.0, float(p.get("gift_utc", 0.0)) - now)) if at >= 2 else null})
	plants(sim, n).erase(square(tile))
	sim.dirty = true
	return true


## Seconds in each of its two stages, as at home.
static func _half(sim: Sim, id: String) -> float:
	return float(sim.content.plants[id].grow_hours) * 1800.0


## 0 seedling, 1 young, 2 grown.
static func stage(sim: Sim, p: Dictionary, now: float) -> int:
	return clampi(floori((now - float(p.t)) / _half(sim, p.id)), 0, 2)


## Works once in each stage.
static func water(sim: Sim, n: int, tile: Vector2i, now: float) -> bool:
	var p := plant_on(sim, n, tile)
	if p.is_empty():
		return false
	var at := stage(sim, p, now)
	if at >= 2 or int(p.get("cared", -1)) >= at:
		return false
	p.t = float(p.t) - WATERED * maxf(0.0, _half(sim, p.id) * (at + 1) - (now - float(p.t)))
	p.cared = at
	sim.dirty = true
	return true


static func has_gift(sim: Sim, n: int, tile: Vector2i, now: float) -> bool:
	var p := plant_on(sim, n, tile)
	return not p.is_empty() and stage(sim, p, now) == 2 and now >= float(p.get("gift_utc", 0.0))


## Picks what a grown one offers, as at home. Returns {gift, seed, n} or nothing.
static func pick(sim: Sim, n: int, tile: Vector2i, now: float) -> Dictionary:
	if not has_gift(sim, n, tile, now):
		return {}
	var p := plant_on(sim, n, tile)
	var bag: Dictionary = sim.state.bag
	bag.gifts[p.id] = int(bag.gifts.get(p.id, 0)) + 1
	var with_seed: bool = int(bag.seeds.get(p.id, 0)) < sim.content.rules.harvest_seed_only_if_holding_fewer_than
	if with_seed:
		bag.seeds[p.id] = int(bag.seeds.get(p.id, 0)) + 1
		bag.seed_sources[p.id] = Bay.PLACE
	Colours.learn(sim, p.id)
	p.gift_utc = now + float(sim.content.plants[p.id].bear_hours) * 3600.0
	sim.dirty = true
	return {"gift": p.id, "seed": with_seed, "n": 1}


# --- The grass --------------------------------------------------------------------------------------------------------


## How far inside the grass a point is, in squares, and below 0 on bare earth: a function of the point. It goes out from the first
## thing that was planted, and doesn't go back when that is dug up. Ground that came with the last growth is bare at first, and
## takes it from what lies beside it.
static func grass(sim: Sim, n: int, now: float) -> Callable:
	var first: Dictionary = sim.state.get("bay", {}).get("first", {}).get(str(n), {})
	var others: Array[Vector2] = []
	for at: String in plants(sim, n):
		others.append(Vector2(tile_of(at)) + Vector2(0.5, 0.5))
	var reach := STARTS + SPREADS * maxf(0.0, now - float(first.get("t", now))) / 3600.0
	var from := Vector2(tile_of(first.get("on", "0_0"))) + Vector2(0.5, 0.5)
	var young := {}  # Squares of new ground: how far each is from what was there before.
	var since := SPREADS * maxf(0.0, now - float(sim.state.get("bay", {}).get("grown_utc", 0.0))) / 3600.0
	if n == mine(sim) and size(sim) > 1 and since < 30.0:
		var had := []
		for id: String in Shell.high_at(n, size(sim) - 1):
			had.append_array(Content.tiles_in(id))
		for id: String in Shell.high_at(n, size(sim)):
			for tile: Vector2i in Content.tiles_in(id):
				if tile not in had:
					young[tile] = had.reduce(func(best: float, t: Vector2i) -> float: return minf(best, Vector2(t).distance_to(Vector2(tile))), INF)
	return func(p: Vector2) -> float:
		var out := -INF if first.is_empty() else reach - from.distance_to(p)
		var tile := Vector2i(p.floor())
		if young.has(tile):
			out = minf(out, since - young[tile])
		for o in others:
			out = maxf(out, ROUND - o.distance_to(p))
		return out


## What that depends on, as text that changes when it has to be drawn again.
static func how_green(sim: Sim, n: int, now: float) -> String:
	var bay: Dictionary = sim.state.get("bay", {})
	var first: Dictionary = bay.get("first", {}).get(str(n), {})
	return "%s %s %d %d %d" % [first.get("on", ""), plants(sim, n).keys(), size_of(sim, n), mini(60, floori((now - float(first.get("t", now))) / 1800.0)), mini(60, floori((now - float(bay.get("grown_utc", now))) / 1800.0))]


# --- Keeping ----------------------------------------------------------------------------------------------------------


static func shift(sim: Sim, by: float) -> void:
	for on: Dictionary in sim.state.get("bay", {}).get("at", {}).values():
		for p: Dictionary in on.values():
			p.t += by
			if p.has("gift_utc"):
				p.gift_utc += by
	for first: Dictionary in sim.state.get("bay", {}).get("first", {}).values():
		first.t += by
	if sim.state.get("bay", {}).has("grown_utc"):
		sim.state.bay.grown_utc += by


## Fills in what is missing and takes out what can't be read. Shells and plants from a newer build stay.
static func mend(state: Dictionary, said: PackedStringArray) -> void:
	var it: Dictionary = state.bay
	if not it.get("at") is Dictionary:
		said.append("bay.at")
		it.at = {}
	if not Mend.is_number(it.get("size")) or it.size < 1:
		said.append("bay.size")
		it.size = 1
	if it.has("kept") and not it.kept is Dictionary:
		said.append("bay.kept")
		it.erase("kept")
	for n: String in it.get("kept", {}).keys():
		var one: Variant = it.kept[n]
		if not (one is Dictionary and Mend.is_number(one.get("size")) and one.get("paint") is Array):
			said.append("bay.kept." + n)
			it.kept[n] = {"size": Shell.SIZES.size(), "paint": []}
		elif not one.paint.is_empty() and not Shell._is_paint(one.paint):
			said.append("bay.kept.%s.paint" % n)
			one.paint = []
	if it.has("towed") and not it.towed is bool:
		said.append("bay.towed")
		it.erase("towed")
	if it.has("grown_utc") and not Mend.is_number(it.grown_utc):
		said.append("bay.grown_utc")
		it.erase("grown_utc")
	if it.has("first") and not it.first is Dictionary:
		said.append("bay.first")
		it.erase("first")
	for n: String in it.get("first", {}).keys():
		var first: Variant = it.first[n]
		if not (first is Dictionary and first.get("on") is String and Mend.is_number(first.get("t"))):
			said.append("bay.first." + n)
			it.first.erase(n)
	for n: String in it.at.keys():
		if not it.at[n] is Dictionary:
			said.append("bay." + n)
			it.at.erase(n)
			continue
		for at: String in it.at[n].keys():
			var p: Variant = it.at[n][at]
			if not (p is Dictionary and p.get("id") is String and Mend.is_number(p.get("t"))):
				said.append("bay.%s.%s" % [n, at])
				it.at[n].erase(at)
				continue
			for key: String in ["gift_utc", "cared"]:
				if p.has(key) and not Mend.is_number(p[key]):
					said.append("bay.%s.%s.%s" % [n, at, key])
					p.erase(key)
			if p.has("from") and not p.from is String:
				said.append("bay.%s.%s.from" % [n, at])
				p.erase("from")
	if it.has("mine") and not (Mend.is_number(it.mine) and it.mine >= 1):  # Whichever has most on it was theirs.
		said.append("bay.mine")
		it.erase("mine")
		var most := 0
		for n: String in it.at:
			if it.at[n].size() > most and int(n) > 0:
				most = it.at[n].size()
				it.mine = int(n)
