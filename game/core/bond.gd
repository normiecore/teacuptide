class_name Bond
extends RefCounted
## How well the giant crab knows the player. It grows by the different days on which they did any ordinary thing for it,
## once a day at most, and never goes back. Nobody is shown a number: it looks for them when they come home, then leaves
## something on the doorstep now and then, then holds out its claw to lift them up to see.
## Saved in state.bond as {days, last: the day last counted, sum: what had been done by then, left_utc}.

const LOOKS := 2  ## Days together before each.
const LEAVES := 5
const LIFTS := 10
const BETWEEN := 3.0 * 86400.0  ## Between things left on the doorstep. One waits until it is taken.
const SHELL := "doorstep_shell"


static func ensure(sim: Sim) -> void:
	if sim.state.has("bond"):
		return
	# A home from before this: the days on which anything was written down, if the crab was ever scratched or given something.
	var days := {}
	for e: Dictionary in sim.state.events:
		days[day_of(float(e.t))] = true
	sim.state.bond = {"days": mini(days.size(), _sum(sim)), "last": -1, "sum": _sum(sim), "left_utc": null}


## The day it is where the player lives, so an evening and the next morning are two.
static func day_of(now: float) -> int:
	return floori((now + GameClock.zone()) / 86400.0)


static func _sum(sim: Sim) -> int:
	return int(sim.state.crab.get("gifts", 0)) + int(sim.state.crab.get("scratches", 0))


static func days(sim: Sim) -> int:
	return int(sim.state.get("bond", {}).get("days", 0))


## Call about once a second.
static func step(sim: Sim, now: float) -> void:
	var b: Dictionary = sim.state.bond
	var sum := _sum(sim)
	if sum == int(b.sum):
		return
	b.sum = sum
	var today := day_of(now)
	if today > int(b.last) or int(b.last) > today + 1:  # A day the clock has gone back over is not another one.
		b.last = today
		b.days = int(b.days) + 1
	sim.dirty = true


## Once at the start of a visit. Returns what it has left, or {}.
static func new_visit(sim: Sim, now: float, avoid := {}) -> Dictionary:
	var b: Dictionary = sim.state.bond
	if days(sim) < LEAVES or b.left_utc != null and now - float(b.left_utc) < BETWEEN or sim.state.home.items.any(func(i: Dictionary) -> bool: return i.id == SHELL):
		return {}
	var tile: Variant = Friends.room_for(sim, SHELL, Vector2i(1, 5), avoid)
	if tile == null:
		return {}
	b.left_utc = now
	var item := {"id": SHELL, "from_place": sim.state.crab.place, "skin": null, "uid": sim._uid(), "tile": [tile.x, tile.y], "turn": 0,
		"placed_utc": now, "placed_at": sim.state.crab.place, "memory": null, "brought": _choose(sim)}
	sim.state.home.items.append(item)
	sim.dirty = true
	return item


## A seed that isn't growing here yet, from somewhere they have been. After that, whatever there is least of.
static func _choose(sim: Sim) -> Dictionary:
	var areas := {}
	for place: String in sim.content.places:
		if sim.been_to(place):
			areas[sim.content.places[place].area] = true
	for id: String in sim.content.plants:
		var plant: Dictionary = sim.content.plants[id]
		if Fleece.grows(sim, id) and areas.has(plant.area) and (not plant.has("first_at") or sim.been_to(plant.first_at)) and int(sim.state.bag.seeds.get(id, 0)) == 0 and not Rooms.plants(sim).any(func(p: Dictionary) -> bool: return p.id == id):
			return {"kind": "seed", "id": id, "n": 1}
	var least: String = ["driftwood", "stone", "fibre"].reduce(func(a: String, m: String) -> String: return a if int(sim.state.bag.materials.get(a, 0)) <= int(sim.state.bag.materials.get(m, 0)) else m)
	return {"kind": "material", "id": least, "n": 3}


## Takes it into the satchel. Returns {kind, id, n}, or {} if this isn't one.
static func take(sim: Sim, item: Dictionary) -> Dictionary:
	if item.get("id") != SHELL:
		return {}
	sim.state.home.items.erase(item)
	sim.dirty = true
	var what: Dictionary = item.get("brought", {})
	if what.get("kind") == "seed" and sim.content.plants.has(what.get("id")):
		sim.state.bag.seeds[what.id] = int(sim.state.bag.seeds.get(what.id, 0)) + int(what.n)
	elif what.get("kind") == "material" and what.get("id") in ["driftwood", "stone", "fibre"]:
		sim.state.bag.materials[what.id] = int(sim.state.bag.materials.get(what.id, 0)) + int(what.n)
	else:
		return {}
	return what


static func shift(sim: Sim, by: float) -> void:
	if sim.state.get("bond", {}).get("left_utc") != null:
		sim.state.bond.left_utc += by
