class_name Wheel
extends RefCounted
## The water wheel. It makes nothing: the giant crab's walking turns it, and it sees to it that water gets where the player
## wants it. It is built in stages (core/stages.gd, data/home/yard.json), and each of them does one thing more:
##   1  it waters whatever grows right beside it, and channels run from it as from a barrel (core/workshop.gd)
##   2  small buckets on a rope carry water to the nearest channel on every other terrace, and it runs on from there
##   3  and to the pots and planters everywhere outside, on balconies as well
##   4  a belt works the saw (core/refine.gd), which then takes its own wood. It leaves SPARE of that and stops at PLENTY planks
## What it waters is as good as watered by hand, and never better. A belt that was taken off is `belt: 0` in its look.
## world/wheel_lines.gd draws the ropes, and goes by landings() as the water does. So water is only where a rope is seen to go.

const ID := "water_wheel"
const TERRACES := 2  ## So many stages, and it does that.
const POTS := 3
const BELT := 4
const SPARE := 20  ## Pieces of wood that stay for other things.
const PLENTY := 20  ## Planks, and the saw rests.
const LOAD := 4  ## How many times over the saw is filled.
const HIGH := ["hut", "cottage"]  ## No rope goes through these, a drawn house or a large glasshouse, if there is another way.


## The one that does the most, of those that stand outside. The ropes are of that one.
static func standing(sim: Sim) -> Dictionary:
	var best := {}
	for item: Dictionary in sim.state.home.items:
		if item.id == ID and not Rooms.is_inside(sim) and (best.is_empty() or Stages.built(item) > Stages.built(best)):
			best = item
	return best


static func _cells(sim: Sim, thing: Dictionary) -> Array[Vector2i]:
	return sim.cells(thing.id, Sim.tile_of(thing), int(thing.turn))


## Nothing on a rope gets out through a roof.
static func is_covered(sim: Sim, wheel: Dictionary) -> bool:
	return _cells(sim, wheel).any(func(cell: Vector2i) -> bool: return House.has_roof(sim, cell))


## The squares with something on them that is too high for a rope to go over: {tile: true}.
static func walls(sim: Sim) -> Dictionary:
	var out := {}
	for item: Dictionary in sim.state.home.items:
		if item.id in HIGH or House.is_house(item) or UnderGlass.built(item) >= UnderGlass.FRAME:
			for cell in _cells(sim, item):
				out[House.down(cell)] = true
	return out


## Every place a rope with buckets goes to: [{tile, level, to: "channel" | "pot"}], one for a level: its nearest channel, or else
## its nearest pot. Somebody is taken to tip a bucket into the other pots there.
static func landings(sim: Sim) -> Array:
	var wheel := standing(sim)
	if wheel.is_empty() or Stages.built(wheel) < TERRACES or is_covered(sim, wheel):
		return []
	var from := Vector2(Sim.tile_of(wheel)) + Vector2(0.5, 0.5)
	var home := sim.terrace_of(Sim.tile_of(wheel))
	var near := {}  # Level to [how far, tile, level, what].
	var high := walls(sim)
	for item: Dictionary in sim.state.home.items:
		var what := "channel" if Workshop.is_channel(item.id) else "pot" if Stages.built(wheel) >= POTS and sim.content.is_planter(item.id) and item.id != "glasshouse" and UnderGlass.built(item) < UnderGlass.FRAME else ""
		if what == "":
			continue
		for cell in _cells(sim, item):
			var level := sim.terrace_of(cell)
			if level == "" or what == "channel" and level == home:
				continue
			var far := from.distance_to(House.down(cell)) + (0.0 if what == "channel" else 1000.0) + (100.0 if not House.is_up(cell) and is_in_the_way(high, from, House.down(cell)) else 0.0)
			if not near.has(level) or far < near[level][0]:
				near[level] = [far, cell, level, what]
	return near.values().map(func(one: Array) -> Dictionary: return {"tile": one[1], "level": one[2], "to": one[3]})


static func is_in_the_way(high: Dictionary, from: Vector2, to: Vector2) -> bool:
	if high.is_empty():
		return false
	var steps := ceili(from.distance_to(to) * 3.0)
	for i in range(1, steps):
		if high.has(Vector2i(from.lerp(to, i / float(steps)).round())):
			return true
	return false


## The channels it fills on other terraces, as tiles. On its own it is a source like a barrel.
static func fills(sim: Sim) -> Array:
	return landings(sim).filter(func(l: Dictionary) -> bool: return l.to == "channel").map(func(l: Dictionary) -> Vector2i: return l.tile)


## The squares it waters without a channel: {tile: true}.
static func wets(sim: Sim) -> Dictionary:
	var out := {}
	if standing(sim).is_empty():
		return out
	for item: Dictionary in sim.state.home.items:
		if item.id != ID:
			continue
		for cell in _cells(sim, item):
			for x in [-1, 0, 1]:
				for y in [-1, 0, 1]:
					if sim.terrace_of(cell + Vector2i(x, y)) == sim.terrace_of(cell):
						out[cell + Vector2i(x, y)] = true
	var reached := landings(sim).map(func(l: Dictionary) -> String: return l.level)
	if Stages.built(standing(sim)) >= POTS and not reached.is_empty():
		for item: Dictionary in sim.state.home.items:
			if sim.content.is_planter(item.id):
				for cell in _cells(sim, item):
					if sim.terrace_of(cell) in reached:
						out[cell] = true
	return out


# --- The belt ---------------------------------------------------------------------------------------------------------


static func has_belt(wheel: Dictionary) -> bool:
	return wheel.get("id", "") == ID and Stages.built(wheel) >= BELT


static func is_belt_on(wheel: Dictionary) -> bool:
	var look: Variant = wheel.get("look")
	return has_belt(wheel) and not (look is Dictionary and Mend.is_number(look.get("belt")) and int(look.belt) == 0)


static func turn_belt(sim: Sim, wheel: Dictionary) -> void:
	if not has_belt(wheel):
		return
	if is_belt_on(wheel):
		if not wheel.get("look") is Dictionary:
			wheel.look = {}
		wheel.look.belt = 0
	else:
		wheel.look.erase("belt")
		if wheel.look.is_empty():
			wheel.erase("look")
	sim.dirty = true


## The saw the belt goes to, or {}.
static func saw(sim: Sim) -> Dictionary:
	if not is_belt_on(standing(sim)):
		return {}
	var at: int = sim.state.home.items.find_custom(func(i: Dictionary) -> bool: return i.id == "saw_bench")
	return {} if at < 0 else sim.state.home.items[at]


## Takes what the saw has done and gives it more, as long as there is wood to spare. Asked about once a second while the
## garden is on the screen, so nothing is used up while nobody is there but the load that was in it. Returns how many planks came of it.
static func work_saw(sim: Sim, now: float) -> int:
	var bench := saw(sim)
	if bench.is_empty() or Refine.is_working(sim, bench, now):
		return 0
	var made := Refine.collect(sim, bench, now)
	var bag: Dictionary = sim.state.bag.materials
	var wood := int(bag.get("driftwood", 0)) - SPARE
	var room := PLENTY - int(bag.get("planks", 0))
	Refine.fill(sim, bench, mini(LOAD, mini(wood / int(Refine.MACHINES.saw_bench.takes), room)), now)
	return made


# --- What comes from elsewhere ----------------------------------------------------------------------------------------


static func tidy(look: Dictionary) -> Dictionary:
	return {"belt": 0} if Friends.is_number(look.get("belt")) and Friends.whole(look.belt) == 0 else {}


static func mend(item: Dictionary, said: PackedStringArray) -> void:
	if item.get("id", "") == ID and item.get("look") is Dictionary and item.look.has("belt") and not Mend.is_number(item.look.belt):
		said.append("water_wheel.look.belt")
		item.look.erase("belt")
