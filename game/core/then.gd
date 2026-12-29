class_name Then
extends RefCounted
## The home as it stood on an earlier day, put together again from the plans of it kept in `home_snapshots`. A plan is
## {t, terraces, layout}. The layout is one line of text, "bench,2,3,1;taro,1,4,0,2;": what, where, which way round and,
## for a plant, how grown. One line is far quicker to save than many small lists. Plans from the first builds are lists
## of [id, x, y, turn], which don't say how grown a plant was.


## Keeps a plan of the home as it stands now.
static func keep(sim: Sim, now: float) -> void:
	var line := ""
	var home := Rooms.garden(sim)
	for thing: Dictionary in home.items:
		line += line_of(thing)
	for plant: Dictionary in home.plants:
		line += line_of(plant)
	var plans: Array = sim.state.home_snapshots
	var shell := Shell.for_picture(sim.state)
	if not plans.is_empty() and plans[-1].layout is String and plans[-1].layout == line and plans[-1].terraces.size() == home.terraces.size() and Shell.for_picture(plans[-1]).hash() == shell.hash():
		if now - float(plans[-1].t) < 3600.0:
			return  # Nothing has moved since.
	plans.append({"t": now, "terraces": home.terraces.duplicate(), "layout": line})
	if not shell.is_empty():  # And how high it all lay. A plan without this is of the first shell in its first colours.
		plans[-1].shell = shell
	sim.dirty = true


## One thing or plant of a plan.
static func line_of(thing: Dictionary) -> String:
	if thing.has("stage"):
		return "%s,%d,%d,0,%d;" % [thing.id, thing.tile[0], thing.tile[1], thing.stage]
	return "%s,%d,%d,%d;" % [House.ID + ":%s:%s" % [thing.wall, thing.roof] if House.is_house(thing) else thing.id, thing.tile[0], thing.tile[1], thing.get("turn", 0)]


## A plan as [id, x, y, turn] for each thing, with a fifth number for a plant whose growth was written down.
static func parts(plan: Dictionary) -> Array:
	if plan.layout is Array:
		return plan.layout
	var out := []
	for part: String in (plan.layout as String).split(";", false):
		var bits := part.split(",")
		if bits.size() >= 4:
			out.append([bits[0]] + Array(bits.slice(1)).map(func(b: String) -> int: return b.to_int()))
	return out


## The plan drawn nearest to a day. Empty if there are none.
static func plan_near(sim: Sim, at: float) -> Dictionary:
	var best := {}
	for plan: Dictionary in sim.state.home_snapshots:
		if best.is_empty() or absf(plan.t - at) < absf(best.t - at):
			best = plan
	return best


## How many things stand somewhere now where they didn't then, or the other way round.
static func difference(sim: Sim, plan: Dictionary) -> int:
	var then := {}
	for part: Array in parts(plan):
		if part[0].begins_with(House.ID + ":") or part[0] == House.ID:
			continue
		var key := "%s,%d,%d" % [part[0], part[1], part[2]]
		then[key] = int(then.get(key, 0)) + 1  # Two alike may share a tile of a garden bed.
	var changed := 0
	for thing: Dictionary in Rooms.garden(sim).items + Rooms.garden(sim).plants:
		if House.is_house(thing):  # Its walls are no thing that has moved.
			continue
		var key := "%s,%d,%d" % [thing.id, thing.tile[0], thing.tile[1]]
		if int(then.get(key, 0)) > 0:
			then[key] -= 1
		else:
			changed += 1
	return changed + then.values().reduce(func(sum: int, n: int) -> int: return sum + n, 0)


## Homes begun before plans were kept from the first minute get one for the day they moved in, which was the same for all.
static func ensure_first(sim: Sim) -> void:
	var began := float(sim.state.created_utc)
	var plans: Array = sim.state.home_snapshots
	if not plans.is_empty() and float(plans[0].t) - began < 60.0:
		return
	var mine: Array = sim.state.home.items + sim.state.home.plants + sim.state.bag.stored_items
	if sim.seen("packed") or not mine.any(func(t: Dictionary) -> bool: return t.get("memory") == "here_before"):
		return  # Begun before anything was left behind here.
	var line := "pigface,2,3,0,0;lilly_pilly,0,3,0,1;"
	for l: Array in Sim.LEFT_BEHIND:
		line += "%s,%d,%d,0;" % l
	plans.push_front({"t": began, "terraces": ["terrace_1"], "layout": line})


## That home, as rules of its own, for drawing. Null if no plan was kept.
static func home_at(sim: Sim, at: float) -> Sim:
	var plan := plan_near(sim, at)
	return null if plan.is_empty() else home_of(sim, plan)


## A home of its own from any plan.
static func home_of(sim: Sim, plan: Dictionary) -> Sim:
	var out := Sim.new(sim.content, 1)
	out.start_new(plan.t)
	var room := Rooms.step_out(sim)  # It is the garden that is looked back on, also from the dresser in a room.
	out.state.crab.name = sim.state.crab.name
	out.state.home.terraces = plan.terraces.duplicate()
	out.state.shell = Shell.tidy(plan.get("shell"))
	out.state.home.items.clear()
	out.state.home.plants.clear()
	out.state.home.next_uid = 1000000  # Clear of today's, some of which are used again below.
	for part: Array in parts(plan):
		var tile := [int(part[1]), int(part[2])]
		if sim.content.plants.has(part[0]):
			var stage := int(part[4]) if part.size() > 4 else _stage(sim, plan, part)
			var plant := out._add_plant(part[0], Vector2i(tile[0], tile[1]), "long_sand", plan.t)
			plant.merge({"stage": stage, "stage_ready_utc": null, "cared_this_stage": true}, true)
			for here: Dictionary in sim.plants_at(Vector2i(tile[0], tile[1])):
				if here.id == part[0] and out.by_uid(int(here.uid)).is_empty():  # The same one, so it faces the same way.
					plant.uid = here.uid
					break
		elif part[0].begins_with(House.ID + ":"):
			var made: PackedStringArray = part[0].split(":")
			var square := {"uid": out._uid(), "id": House.ID, "tile": tile, "turn": 0, "placed_utc": plan.t, "from_place": "long_sand", "placed_at": "long_sand", "skin": null, "memory": null, "wall": made[1], "roof": made[2] if made.size() > 2 else ""}
			House.mend(square)
			out.state.home.items.append(square)
		elif sim.content.objects.has(part[0]):
			var item := {"uid": out._uid(), "id": part[0], "tile": tile, "turn": int(part[3]), "from_place": "long_sand", "skin": null, "placed_utc": plan.t, "placed_at": "long_sand", "memory": null}
			out.state.home.items.append(item)
			if Sizes.kind(part[0]) == "washing_line":
				Wardrobe.line_placed(out, int(item.uid), plan.t)
	for event: Dictionary in sim.state.events:
		if event.type == "creature_settled" and event.t <= plan.t and sim.content.creatures.has(event.id):
			out.state.creatures[event.id] = {"step": "settled", "since_utc": event.t, "home_uid": null}
	Rooms.step_in(sim, room)
	return out


## How grown a plant was, for plans that don't say. One that is still there can be worked out from the day it was put
## in. Any other was young if this is the first plan with it, and grown if not.
static func _stage(sim: Sim, plan: Dictionary, part: Array) -> int:
	var whole := int(sim.content.rules.growth_stages)
	for here: Dictionary in sim.plants_at(Vector2i(int(part[1]), int(part[2]))):
		if here.get("id") != part[0] or not here.has("planted_utc") or here.planted_utc > plan.t:
			continue
		return clampi(int((plan.t - here.planted_utc) / sim._stage_seconds(part[0])), 0, int(here.stage))
	for other: Dictionary in sim.state.home_snapshots:
		if other.t < plan.t and parts(other).any(func(p: Array) -> bool: return p[0] == part[0] and int(p[1]) == int(part[1]) and int(p[2]) == int(part[2])):
			return whole
	return mini(1, whole)
