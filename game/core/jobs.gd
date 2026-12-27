class_name Jobs
extends RefCounted
## Small jobs that animals who go about the garden take over: picking what is ripe, watering what is thirsty, and carrying
## between the storehouse and the machines (core/refine.gd). Nobody is
## told to. Whoever sees the player do one of them often enough by hand wants to try it, and the young learn watering from the
## others here. Picking waits until the player says yes to it, because some would rather look at their flowers. Each does one job, a few times a day, while somebody is at home, and leaves the rest. Which one can be changed on its page.
##
## Saved on each of state.kin.mine as `job`, "" for none, `can`, those it has learnt, `seen`, {job: times}, and `did`, how many today.

const ALL := ["pick", "water", "carry"]
const A_DAY := {"pick": 3, "water": 4, "carry": 4}
const WATCHES := {"pick": 8, "water": 8, "carry": 4}  ## Times. A machine is filled or emptied far less often than a plant is watered.
const DAILY := 5  ## Of which so many count on one day.
const LOAD := 4  ## A machine is filled so many times over at most,
const KEEPS := 20  ## only while this much is left of what it takes,
const PLENTY := 30  ## and not once there is this much of what it makes.


static func can(c: Dictionary) -> Array:
	return c.can.filter(func(job: Variant) -> bool: return job in ALL)


static func is_old_enough(c: Dictionary) -> bool:
	return c.met and c.name != "" and c.age != "little"


## The player has done one by hand. Returns whoever has just learnt it by that, or {}. Only one at a time does.
static func watched(sim: Sim, job: String) -> Dictionary:
	var all := Kin.about(sim)
	if job == "carry":  # Whoever has nothing to do yet comes first.
		all = all.filter(func(c: Dictionary) -> bool: return c.job == "") + all.filter(func(c: Dictionary) -> bool: return c.job != "")
	for c: Dictionary in all:
		if not is_old_enough(c) or job in can(c) or int(c.seen.get("today", 0)) >= DAILY:
			continue
		c.seen[job] = int(c.seen.get(job, 0)) + 1
		c.seen.today = int(c.seen.get("today", 0)) + 1
		sim.dirty = true
		if int(c.seen[job]) >= int(WATCHES[job]):
			learn(sim, c, job, float(sim.state.last_seen_utc))
			return c
		return {}
	return {}


static func learn(sim: Sim, c: Dictionary, job: String, now: float) -> void:
	if job in can(c):
		return
	c.can.append(job)
	if job != "pick" and (job != "carry" or c.job == ""):  # Nobody gives up what they do already, and flowers stay where they are until the player says so on its page.
		c.job = job
	Kin._note(c, "job", now, job)
	sim.dirty = true


static func choose(sim: Sim, c: Dictionary, job: String) -> void:
	c.job = job if job in can(c) else ""
	sim.dirty = true


## A new day for one of them. Half grown or older, it picks up what somebody here already does and the fewest do.
static func new_day(sim: Sim, c: Dictionary, now: float) -> void:
	c.did = 0
	c.seen.erase("today")
	if c.from != "born" or not is_old_enough(c) or not can(c).is_empty():
		return
	var others := Kin.about(sim).filter(func(o: Dictionary) -> bool: return int(o.uid) != int(c.uid))
	var known := ALL.filter(func(job: String) -> bool: return others.any(func(o: Dictionary) -> bool: return job != "pick" and job in can(o)))
	if known.is_empty():
		return
	var doing := func(job: String) -> int: return others.filter(func(o: Dictionary) -> bool: return o.job == job).size()
	known.sort_custom(func(a: String, b: String) -> bool: return doing.call(a) < doing.call(b))
	learn(sim, c, known[0], now)
	var from: Array = others.filter(func(o: Dictionary) -> bool: return known[0] in can(o))
	Kin._tell(sim, c, "job_from", str(int(from[0].uid)))


static func has_time(c: Dictionary) -> bool:
	return c.job in ALL and is_old_enough(c) and int(c.did) < int(A_DAY[c.job])


## What it would carry next, or {}: {machine, way, of, n}. `way` is "out" for what a machine has done, and "in" for what an
## empty one could be given, `n` times over. The first of anything a machine makes is for the player to take, and nothing goes
## in that might be wanted for something else. `but` as in next().
static func next_load(sim: Sim, c: Dictionary, now: float, but := {}) -> Dictionary:
	if c.job != "carry" or not has_time(c):
		return {}
	var fill := {}
	var driven := int(Wheel.saw(sim).get("uid", -1))  # A belt sees to that one.
	for item: Dictionary in sim.state.home.items:
		if int(item.uid) == driven or not Refine.is_machine(item.id) or House.is_up(Sim.tile_of(item)) or but.has(int(item.uid)):
			continue
		var about: Dictionary = Refine.MACHINES[item.id]
		if not sim.seen("made:" + str(about.to)):
			continue
		if Refine.is_done(sim, item, now):
			return {"machine": item, "way": "out", "of": about.to, "n": Refine.load_of(item)}
		if fill.is_empty() and spare(sim, item) > 0 and not storehouse(sim, but).is_empty():
			fill = {"machine": item, "way": "in", "of": about.from, "n": spare(sim, item)}
	return fill


## How many times over an empty machine could be filled with what nobody would miss.
static func spare(sim: Sim, machine: Dictionary) -> int:
	var about: Dictionary = Refine.MACHINES[machine.id]
	var there: Dictionary = sim.state.bag.materials
	if Refine.load_of(machine) > 0 or int(there.get(about.to, 0)) >= PLENTY:
		return 0
	return clampi((int(there.get(about.from, 0)) - KEEPS) / int(about.takes), 0, mini(LOAD, Refine.could_take(sim, machine.id, Stages.built(machine))))


## One that animals can get to, or {}.
static func storehouse(sim: Sim, but := {}) -> Dictionary:
	for item: Dictionary in sim.state.home.items:
		if item.id == Refine.FIRST and not House.is_up(Sim.tile_of(item)) and not but.has(int(item.uid)):
			return item
	return {}


## The plant it would see to next, or {}. A bloom in a new colour is for the player to find. Nobody climbs stairs, and `but`
## are the numbers of those it could not get to.
static func next(sim: Sim, c: Dictionary, now: float, but := {}) -> Dictionary:
	if c.job not in ["pick", "water"] or not has_time(c):
		return {}
	for plant: Dictionary in sim.state.home.plants:
		if not sim.content.plants.has(plant.id) or House.is_up(Sim.tile_of(plant)) or but.has(int(plant.uid)):
			continue
		if c.job == "water" and sim.can_care(plant) and plant.stage_ready_utc != null or c.job == "pick" and sim.has_gift(plant, now) and Crosses.on(sim, plant, now) == "":
			return plant
	return {}


static func did(sim: Sim, c: Dictionary) -> void:
	c.did = int(c.did) + 1
	sim.dirty = true
