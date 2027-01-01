class_name CrabHelp
extends RefCounted
## What the small crabs who live here do about the place, and how each gets better at it: watering, bringing something
## home, and sawing. A fourth job, minding the wood rack at Long Sand ("mind" in its skill), is in core/rack.gd. How it looks
## is in play/crab_helping.gd. What a kind likes to do (`helps`), which of that it takes to quickest (`best`) and how it
## learns (`learns`) is in data/crabs.json: a bold one tries at once, a shy one watches the player first, one that likes
## company watches another crab, and the rest just begin.
## What counts is what was done together, never days, and nothing here ever goes down.
##
## Saved on each crab as `skill`, {job: times, "seen": times}, only once there is some, and as `rests_from_jobs` when the
## player asked it to stop. When somebody last did a job here is `watered_utc`, `brought_utc` and `sawn_utc` in state.crabs.

const JOBS := ["water", "bring", "saw"]
const TIMES := ["watered_utc", "brought_utc", "sawn_utc"]
const WATER := [3, 8, 16]  ## How often it has watered before it sees to one plant by itself, to three, and to a whole row.
const CAN := [1, 1, 3, 6]  ## And how many that is. The first is done with the player.
const BRING := [4, 14]  ## How often it has brought something small before it brings what the player is short of, and then two.
const SAW := [4, 12]  ## How often it has helped at the saw before it does so unasked, and then faster still.
const TAKES_OFF := [0.25, 0.5, 0.75]  ## And how much of what is left to wait for a load that saves.
const WORTH := 45.0  ## Seconds there have to be left for it to start.
const KNOWS := {"water": 2, "bring": 1, "saw": 1}  ## How well it has to know the player before it thinks of it (Crabs.closeness).
const WATCHES := {"shy": 3, "company": 2}  ## How often those look on before they try.
const BETWEEN := 600.0  ## Seconds between two crabs doing the same job, so that it stays a small help.
const SMALL := 12  ## Nothing small is brought while there is this much of it,
const ENOUGH := 10  ## nor wood or stone.


static func helps(sim: Sim, c: Dictionary, job: String) -> bool:
	return job in sim.crabs.kinds.get(c.kind, {}).get("helps", [])


## Whether it takes to this job quicker than to any other. Each time counts for one more.
static func is_best(sim: Sim, c: Dictionary, job: String) -> bool:
	return sim.crabs.kinds.get(c.kind, {}).get("best", "") == job


static func learns(sim: Sim, c: Dictionary) -> String:
	return sim.crabs.kinds.get(c.kind, {}).get("learns", "")


static func times(c: Dictionary, what: String) -> int:
	var skill: Variant = c.get("skill")
	return maxi(0, int(skill[what])) if skill is Dictionary and Mend.is_number(skill.get(what)) else 0


static func more(sim: Sim, c: Dictionary, what: String, by := 1) -> void:
	if not c.get("skill") is Dictionary:
		c.skill = {}
	c.skill[what] = mini(times(c, what) + by, 999)
	sim.dirty = true


## How good it is at a job, from 0.
static func level(c: Dictionary, job: String) -> int:
	return ({"water": WATER, "saw": SAW}.get(job, BRING) as Array).filter(func(n: int) -> bool: return times(c, job) >= n).size()


static func rests(c: Dictionary) -> bool:
	return c.get("rests_from_jobs") is bool and c.rests_from_jobs


static func let_rest(sim: Sim, c: Dictionary, on: bool) -> void:
	if on:
		c.rests_from_jobs = true
	else:
		c.erase("rests_from_jobs")
	sim.dirty = true


## Whether it would do this job at all, and knows the player well enough.
static func would(sim: Sim, c: Dictionary, job: String) -> bool:
	return helps(sim, c, job) and not rests(c) and sim.crabs.closeness(c) >= int(KNOWS[job])


## Whether it has seen enough to try watering.
static func dares(sim: Sim, c: Dictionary) -> bool:
	return times(c, "water") > 0 or times(c, "seen") >= int(WATCHES.get(learns(sim, c), 0))


static func is_due(sim: Sim, job: String, now: float) -> bool:
	var at: Variant = sim.crabs.data.get(TIMES[JOBS.find(job)])
	return not Mend.is_number(at) or absf(now - at) >= BETWEEN


# --- Watering -----------------------------------------------------------------------------------------------------


## An animal who lives here and waters already has that job.
static func is_taken(sim: Sim) -> bool:
	return Kin.about(sim).any(func(k: Dictionary) -> bool: return k.job == "water" and Jobs.has_time(k))


## Up to `n` plants on the ground that want water, each the nearest to the one before. `but` has numbers of plants to leave.
static func thirsty(sim: Sim, from: Vector2i, n: int, but := {}) -> Array:
	var left: Array = sim.state.home.plants.filter(func(p: Dictionary) -> bool:
		return sim.can_care(p) and p.stage_ready_utc != null and not House.is_up(Sim.tile_of(p)) and not but.has(int(p.uid)))
	var out := []
	while out.size() < n and not left.is_empty():
		var next: Dictionary = left.reduce(func(a: Dictionary, b: Dictionary) -> Dictionary: return b if (Sim.tile_of(b) - from).length_squared() < (Sim.tile_of(a) - from).length_squared() else a)
		left.erase(next)
		out.append(next)
		from = Sim.tile_of(next)
	return out


## It has watered. `praised` when the player stopped to pet it for that. Returns the level it has just reached, or 0.
static func did_water(sim: Sim, c: Dictionary, now: float, praised := false) -> int:
	var was := level(c, "water")
	if times(c, "water") == 0 and WATCHES.has(learns(sim, c)):  # It knows how it goes from looking on.
		more(sim, c, "water", WATER[0] - 1)
	more(sim, c, "water", (2 if learns(sim, c) == "bold" else 1) + int(praised) + int(is_best(sim, c, "water")))
	sim.crabs.data.watered_utc = now
	return level(c, "water") if level(c, "water") > was else 0


## It has looked on while somebody watered: the player, or with `crab` one of the others.
static func looked_on(sim: Sim, c: Dictionary, crab := false) -> void:
	if times(c, "water") == 0:
		more(sim, c, "seen")
	elif crab:
		more(sim, c, "water")


## Whether it learns by looking on just now, and from whom: "you", "crab", or "" for not at all.
static func looks_on(sim: Sim, c: Dictionary) -> String:
	if not would(sim, c, "water") or dares(sim, c):
		return ""
	if learns(sim, c) == "company" and sim.crabs.out().any(func(o: Dictionary) -> bool: return o != c and would(sim, o, "water") and level(o, "water") >= 1):
		return "crab"
	return "you"


# --- Bringing something home --------------------------------------------------------------------------------------


## What it would bring next, {what, n}, or {} when nothing is needed. Something small from the shore it came from at first,
## which the player has found before, and later the wood or stone there is less of.
static func load_of(sim: Sim, c: Dictionary) -> Dictionary:
	var full := Rack.to_carry(sim)
	if not full.is_empty() and int(Rack.minder(sim).uid) == int(c.uid):
		return full
	if not would(sim, c, "bring"):
		return {}
	var have := func(what: String) -> int: return int(sim.state.bag.materials.get(what, 0))
	var good := mini(level(c, "bring"), sim.crabs.closeness(c) - 1)
	if good <= 0:
		for what: String in Materials.FOUND:
			if Materials.home_of(what) == c.met_at and sim.state.bag.material_sources.has(what) and have.call(what) < SMALL:
				return {"what": what, "n": 2}
	var few := "stone" if have.call("stone") < have.call("driftwood") else "driftwood"
	return {"what": few, "n": maxi(1, good)} if have.call(few) < ENOUGH else {}


## The player has it now. Returns the level it has just reached, or 0.
static func did_bring(sim: Sim, c: Dictionary, load_: Dictionary, now: float, praised := false) -> int:
	if load_.has("rack"):
		Rack.carried(sim, int(load_.n))
		sim.crabs.data.brought_utc = now
		return 0
	var was := level(c, "bring")
	sim.state.bag.materials[load_.what] = int(sim.state.bag.materials.get(load_.what, 0)) + int(load_.n)
	if not sim.state.bag.material_sources.has(load_.what):
		sim.state.bag.material_sources[load_.what] = sim.state.crab.place
	more(sim, c, "bring", 1 + int(praised) + int(is_best(sim, c, "bring")))
	sim.crabs.data.brought_utc = now
	return level(c, "bring") if level(c, "bring") > was else 0


# --- Sawing -------------------------------------------------------------------------------------------------------


## The saw in the garden that has a load in it and a while to go, or {}. Only what was put in is sawn, so no wood goes that
## the player meant to keep.
static func saw_at_work(sim: Sim, now: float) -> Dictionary:
	for item: Dictionary in sim.state.home.items:
		if item.id == "saw_bench" and not House.is_up(Sim.tile_of(item)) and Refine.is_working(sim, item, now) and float(item.look.done_utc) - now >= WORTH:
			return item
	return {}


## How well it saws: by practice, and no better than it knows the player.
static func sawing(sim: Sim, c: Dictionary) -> int:
	return clampi(mini(level(c, "saw"), sim.crabs.closeness(c) - 1), 0, TAKES_OFF.size() - 1)


## It has helped with the load in the saw, which is done sooner now. Returns the level it has just reached, or 0.
static func did_saw(sim: Sim, c: Dictionary, bench: Dictionary, now: float, praised := false) -> int:
	var was := level(c, "saw")
	bench.look.done_utc = now + maxf(0.0, float(bench.look.done_utc) - now) * (1.0 - float(TAKES_OFF[sawing(sim, c)]))
	more(sim, c, "saw", 1 + int(praised) + int(is_best(sim, c, "saw")))
	sim.crabs.data.sawn_utc = now
	return level(c, "saw") if level(c, "saw") > was else 0


# --- Saving -------------------------------------------------------------------------------------------------------


static func shift(data: Dictionary, by: float) -> void:
	for key: String in TIMES:
		if data.has(key):
			data[key] += by


static func mend_times(data: Dictionary, said: PackedStringArray) -> void:
	for key: String in TIMES:
		if data.has(key) and not Mend.is_number(data[key]):
			said.append("crabs." + key)
			data.erase(key)


static func mend(c: Dictionary, said: PackedStringArray) -> void:
	if c.has("rests_from_jobs") and not c.rests_from_jobs is bool:
		said.append("crabs.mine.rests_from_jobs")
		c.erase("rests_from_jobs")
	if not c.has("skill"):
		return
	if not c.skill is Dictionary:
		said.append("crabs.mine.skill")
		c.erase("skill")
		return
	for what: Variant in c.skill.keys():
		if not Mend.is_number(c.skill[what]):
			said.append("crabs.mine.skill.%s" % what)
			c.skill.erase(what)
