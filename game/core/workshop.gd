class_name Workshop
extends RefCounted
## What is made at the workbench: something chosen by what it does, what it is made of, and how the player finishes it.
## What it is made of also changes what it does, so no material is only a dearer one.
##   A feeder holds spare harvest. Who comes to it depends on what it is made of (FED), and now and then a guest leaves
##   something in the dish. An empty one is only empty: nobody goes hungry and nobody asks.
##   A shelter is for one sort of guest, and what it is made of decides which: they sit at its door.
##   A lamp of wax brings moths to the flowers of the night (core/links.gd). A bell calls everybody who lives here.
##   A glasshouse has four beds, where everything takes half as long.
##   Soap also takes a coconut and, if they like, a flower (core/soap.gd).
##   Channels carry water from a barrel or a pond to the beds beside them, for as far as they are laid.
## A feeder keeps {of, paint, mark, food, eats_utc, n, left} in its look. Everything else is a plain thing, one id for each
## material (MADE), coloured like anything else that a flower can dye.

const JOBS := ["feeder", "channel", "shelter", "lamp", "bell", "glasshouse", Soap.ID]
const SUITS := {"feeder": OF, "channel": OF, "shelter": ["reeds", "bark", "sandstone"], "lamp": ["wax"], "bell": ["copper"], "glasshouse": ["glass"], Soap.ID: ["driftwood"]}
const OF := ["driftwood", "clay", "copper"]
const COST := {"feeder": 3, "channel": 2, "shelter": 8, "lamp": 6, "bell": 10, "glasshouse": 12}"glasshouse": 24, Soap.ID: 1}
const GIVES := {"channel": 3, Soap.ID: Soap.GIVES}
const MARKS := ["", "bands", "dots", "waves"]
const HOLDS := 6
const EATS := 4.0 * 3600.0  ## Seconds between one helping and the next.
const LEAVES := 2  ## After so many helpings somebody leaves something.
const DISH := 3  ## And no more than this lies in it at once.
const REACH := {"driftwood": 1, "clay": 1, "copper": 2}  ## How many squares to either side a channel waters.
const SOURCES := ["rain_barrel", "small_pond", Wheel.ID]
const AROUND: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]


const MADE := {"reeds": "reed_nest", "bark": "bark_hollow", "sandstone": "sandstone_bank", "wax": "wax_lamp", "glass": "glasshouse"}
const UNDER_GLASS := 0.5  ## Of the time anything takes elsewhere.


## The materials there are to choose from for this: those that have been found.
static func materials(sim: Sim, job := "feeder") -> Array:
	return Materials.shown(sim).filter(func(m: String) -> bool: return m in SUITS[job])


## What can be made with what has been found. The rest isn't shown until then.
static func jobs(sim: Sim) -> Array:
	return JOBS.filter(func(job: String) -> bool: return not materials(sim, job).is_empty() and (job != Soap.ID or Unfold.knows(sim, Soap.PART)))


## Which thing comes of it.
static func thing_of(job: String, of: String) -> String:
	return {"feeder": "feeder", "channel": "channel_" + of, "bell": "copper_bell", Soap.ID: Soap.ID}.get(job, MADE.get(of, ""))


static func has_enough(sim: Sim, job: String, of: String) -> bool:
	return int(sim.state.bag.materials.get(of, 0)) >= int(COST[job]) and (job != Soap.ID or Soap.has_coconut(sim))


## Only what there is, whatever it came from.
static func tidy(look: Variant, job := "feeder") -> Dictionary:
	var from: Dictionary = look if look is Dictionary else {}
	return {"of": from.of if from.get("of") in SUITS[job] else SUITS[job][0], "paint": Pottery._known(from.get("paint")) if job != Soap.ID or Wardrobe.dyes().has(from.get("paint")) else "", "mark": from.mark if from.get("mark") in MARKS else ""}


## Makes it, into the satchel. Returns what was put there, or nothing without the material for it.
static func make(sim: Sim, job: String, look: Dictionary) -> Array:
	if job not in JOBS:
		return []
	var with := tidy(look, job)
	if not has_enough(sim, job, with.of):
		return []
	sim.state.bag.materials[with.of] = int(sim.state.bag.materials[with.of]) - int(COST[job])
	if job == Soap.ID:
		var bars := Soap.make(sim, with.paint, sim.state.bag.material_sources.get(with.of, sim.state.crab.place))
		sim.state.bag.stored_items.append_array(bars)
		sim.dirty = true
		return bars
	var out := []
	for i in int(GIVES.get(job, 1)):
		var item := {"id": thing_of(job, with.of), "from_place": sim.state.bag.material_sources.get(with.of, sim.state.crab.place), "skin": null}
		if job == "feeder":
			item.look = with.duplicate()
		elif Wardrobe.dyes().has(with.paint):
			item.skin = with.paint
		sim.state.bag.stored_items.append(item)
		out.append(item)
	sim.dirty = true
	return out


## Takes back what has just been made and is still in the satchel: `made` is what make() returned. It gives back exactly
## what that took. Returns whether it did.
static func unmake(sim: Sim, job: String, of: String, made: Array) -> bool:
	var stored: Array = sim.state.bag.stored_items
	var at := made.map(func(item: Dictionary) -> int: return stored.find_custom(func(i: Dictionary) -> bool: return is_same(i, item)))
	if made.is_empty() or -1 in at:
		return false
	if job == Soap.ID:
		Soap.give_back(sim, made[0])
	at.sort()
	at.reverse()
	for i: int in at:
		stored.remove_at(i)
	sim.state.bag.materials[of] = int(sim.state.bag.materials.get(of, 0)) + int(COST[job])
	sim.dirty = true
	return true


# --- Glass ------------------------------------------------------------------------------------------------------------


## How long something takes on this square, of what it takes in the open: where the player is, or where this `plant` grows.
## Every room has the same squares, so a plant is looked for in each. `id` is for one that isn't there yet. Glass and the
## shade of a tree fern (core/cuttings.gd) don't add up.
static func haste(sim: Sim, tile: Vector2i, plant := {}, id := "") -> float:
	var home: Dictionary = sim.state.home
	if not plant.is_empty():
		for each: Dictionary in [Rooms.garden(sim)] + Rooms.all(sim).values():
			if each.plants.any(func(p: Dictionary) -> bool: return is_same(p, plant)):
				home = each
	for item: Dictionary in home.items:
		if (item.id == "glasshouse" or UnderGlass.built(item) >= UnderGlass.GLASS) and tile in sim.cells(item.id, Sim.tile_of(item), int(item.turn)):
			return UNDER_GLASS
	return Cuttings.SHADE if Cuttings.is_shaded(sim, home.plants, tile, plant.get("id", id)) else 1.0


# --- Feeders ----------------------------------------------------------------------------------------------------------


static func feeders(sim: Sim) -> Array:
	return Rooms.garden(sim).items.filter(func(i: Dictionary) -> bool: return i.id == "feeder")


static func _look(feeder: Dictionary) -> Dictionary:
	if not feeder.get("look") is Dictionary:
		feeder.look = tidy({})
	var l: Dictionary = feeder.look
	for part: String in ["food", "left"]:
		if not l.get(part) is Array:
			l[part] = []
	return l


static func food(feeder: Dictionary) -> int:
	return _look(feeder).food.size()


static func left(feeder: Dictionary) -> Array:
	return _look(feeder).left


## Puts in as much of something picked as there is room for. Returns how many went in.
static func fill(sim: Sim, feeder: Dictionary, id: String) -> int:
	if not Kitchen.is_edible(sim.content, id):
		return 0
	var l := _look(feeder)
	var n := mini(int(sim.state.bag.gifts.get(id, 0)), HOLDS - l.food.size())
	for i in n:
		sim.give_away(id)
		l.food.append(id)
	sim.dirty = sim.dirty or n > 0
	return n


## Takes what guests have left. Returns the seeds.
static func collect(sim: Sim, feeder: Dictionary) -> Array:
	var got := left(feeder).filter(func(id: Variant) -> bool: return id is String and sim.content.plants.has(id))
	for id: String in got:
		sim.state.bag.seeds[id] = int(sim.state.bag.seeds.get(id, 0)) + 1
		sim.state.bag.seed_sources.get_or_add(id, sim.state.crab.place)
	feeder.look.left = []
	sim.dirty = true
	return got


## Whether there is something in a feeder of this material, for whoever comes for it (data/wildlife.json).
static func is_fed(sim: Sim, of: String) -> bool:
	return feeders(sim).any(func(f: Dictionary) -> bool: return food(f) > 0 and tidy(f.look).of == of)


## Call about once a second, and when the game opens. Returns whether anything was eaten.
static func step(sim: Sim, now: float) -> bool:
	var eaten := false
	for f: Dictionary in feeders(sim):
		var l := _look(f)
		if l.food.is_empty():
			l.eats_utc = null
			continue
		if not Mend.is_number(l.get("eats_utc")):
			l.eats_utc = now + EATS
			sim.dirty = true
		while not l.food.is_empty() and float(l.eats_utc) <= now:
			l.food.pop_front()
			l.eats_utc = float(l.eats_utc) + EATS
			l.n = (int(l.n) if Mend.is_number(l.get("n")) else 0) + 1
			if int(l.n) % LEAVES == 0 and l.left.size() < DISH:
				var seed_id := Links._choose(sim)
				if seed_id != "":
					l.left.append(seed_id)
			eaten = true
			sim.dirty = true
		if l.food.is_empty():
			l.eats_utc = null  # Or whatever is put in next would be eaten at once.
	return eaten


static func shift(sim: Sim, by: float) -> void:
	for f: Dictionary in sim.state.home.items + sim.outdoors.get("items", []) + sim.state.bag.stored_items:
		if f.id == "feeder" and f.get("look") is Dictionary and Mend.is_number(f.look.get("eats_utc")):
			f.look.eats_utc = float(f.look.eats_utc) + by


# --- Channels ---------------------------------------------------------------------------------------------------------


static func is_channel(id: String) -> bool:
	return id.begins_with("channel_") and id.trim_prefix("channel_") in OF


## Every square that has a channel with water in it: {tile: material}. Water runs from a barrel, a pond or a water wheel into the
## channel beside it, and on through all that touch it on the same level. Only asked of the garden.
static func running(sim: Sim) -> Dictionary:
	var laid := {}
	var from: Array[Vector2i] = []
	for item: Dictionary in sim.state.home.items:
		if is_channel(item.id):
			laid[Sim.tile_of(item)] = item.id.trim_prefix("channel_")
	if laid.is_empty() or Rooms.is_inside(sim):
		return {}
	for item: Dictionary in sim.state.home.items:
		if item.id in SOURCES:
			from.append_array(sim.cells(item.id, Sim.tile_of(item), int(item.turn)))
		elif item.id == "ground_water":
			from.append(Sim.tile_of(item))
	var out := {}
	for tile: Vector2i in Wheel.fills(sim):  # Brought up in buckets.
		out[tile] = laid[tile]
		from.append(tile)
	var head := 0
	while head < from.size():
		var at := from[head]
		head += 1
		for way in AROUND:
			var next := at + way
			if laid.has(next) and not out.has(next) and sim.terrace_of(next) == sim.terrace_of(at):
				out[next] = laid[next]
				from.append(next)
	return out


## The squares those water, the gutters of a large glasshouse, and what a water wheel does by itself: {tile: true}.
static func watered(sim: Sim) -> Dictionary:
	var out := UnderGlass.watered(sim)
	out.merge(Wheel.wets(sim))
	var water := running(sim)
	for tile: Vector2i in water:
		var r: int = REACH[water[tile]]
		for x in range(-r, r + 1):
			for y in range(-r, r + 1):
				if sim.terrace_of(tile + Vector2i(x, y)) == sim.terrace_of(tile):
					out[tile + Vector2i(x, y)] = true
	return out


## What a watering by hand would have done, at the moment `at`. The very first seedling waits for a hand.
static func soak(sim: Sim, plant: Dictionary, at: float) -> void:
	if plant.cared_this_stage or plant.stage_ready_utc == null or sim.is_grown(plant):
		return
	plant.cared_this_stage = true
	plant.stage_ready_utc = at + maxf(0.0, float(plant.stage_ready_utc) - at) * (1.0 - float(sim.content.rules.care_cuts_remaining_stage_by))
	sim.dirty = true
