class_name Ledge
extends RefCounted
## How there comes to be more ground on a crab that is full. The giant crab grows a ledge of bare shell by itself, a little
## at a time, while it walks or while nobody is here. Nobody announces it. Then it is for the player: planks, bricks and
## better things laid on it make garden of it, a few now and the rest whenever they have them, and it stays bare for as long
## as they like.
##
## The ledges come in the order of core/grown.gd, one at a time: the next only when the one before has been laid, there is
## enough in the garden, the crab has walked since, and nothing else new came just now (core/unfold.gd). When that is and what
## each takes is all in one table, "terraces" in data/content.json.
##
## Friends don't get to see a bare ledge, only the ground once it is laid: what goes to them is decided elsewhere.
## Kept in state.ledge as {"id": the terrace it will be or "", "since_utc": when it began to grow, "given": {material: how
## many}, "seen": whether it has been touched, "walks": how many the crab had made when the last was laid}.

const GROWS := 75.0  ## Seconds. Slow enough that somebody notices it rather than watches it.


static func ensure(sim: Sim) -> void:
	if not sim.state.get("ledge") is Dictionary:  # A garden that was full long before this waits for a walk as well.
		sim.state.ledge = fresh(int(sim.state.crab.walks))
	elif at(sim.state) in Rooms.garden(sim).terraces:
		sim.state.ledge = fresh(int(sim.state.crab.walks))


static func fresh(walks: int) -> Dictionary:
	return {"id": "", "since_utc": null, "given": {}, "seen": false, "walks": walks}


## The terrace that is a bare ledge now, or "".
static func at(state: Dictionary) -> String:
	var it: Variant = state.get("ledge")
	return it.id if it is Dictionary and it.get("id") in Grown.GROUND else ""


## How far it has come, from 0 to 1.
static func extent(state: Dictionary, now: float) -> float:
	if at(state) == "":
		return 0.0
	var since: Variant = state.ledge.get("since_utc")
	return smoothstep(0.0, 1.0, (now - float(since)) / GROWS) if Mend.is_number(since) else 1.0


## The next that will come, or "".
static func next(sim: Sim) -> String:
	for id: String in Grown.GROUND:
		if id not in Rooms.garden(sim).terraces:
			return id
	return ""


## Whether the boards there are room for lie already, or nearly all: a few squares may be out of anybody's mind. Somebody who
## never thought of boards and has the terraces full to the edges needs the room as much.
static func has_laid_all(sim: Sim, id: String) -> bool:
	var opens: Dictionary = sim.content.terraces[id].opens
	return not opens.has("boards") or Land.map(sim).size() >= int(opens.boards) or Placing.things_placed(sim) >= int(opens.full)


static func is_due(sim: Sim, now: float) -> bool:
	var id := next(sim)
	if id == "" or at(sim.state) != "" or "terrace_3" not in Rooms.garden(sim).terraces:
		return false
	var opens: Dictionary = sim.content.terraces[id].opens
	if not has_laid_all(sim, id):
		return false
	return int(sim.state.crab.walks) != int(sim.state.ledge.walks) and Placing.things_placed(sim) >= int(opens.things_placed) and Unfold.has_room(sim, now)


## Call after everything else has been brought up to date. `away` is that nobody was here to see it, so it is all there.
static func step(sim: Sim, now: float, away: bool) -> void:
	if Mend.is_number(sim.state.ledge.since_utc) and sim.state.ledge.since_utc > now:  # The phone's clock was ahead, and an older build put it right without knowing of ledges.
		sim.state.ledge.since_utc = now
		sim.dirty = true
	if not is_same(sim.state.home, Rooms.garden(sim)) or not (sim.is_walking() or away) or not is_due(sim, now):
		return
	sim.state.ledge.merge({"id": next(sim), "since_utc": now - (GROWS if away else 0.0), "given": {}, "seen": false}, true)
	Unfold.came(sim, now)
	sim.dirty = true


## What it still takes, as {material: how many}.
static func wants(sim: Sim) -> Dictionary:
	var out := {}
	var id := at(sim.state)
	var all: Dictionary = sim.content.terraces[id].opens.wants if id != "" else {}
	for m: String in all:
		var left := int(all[m]) - int(sim.state.ledge.given.get(m, 0))
		if left > 0:
			out[m] = left
	return out


## How much of it lies there, from 0 to 1.
static func share(state: Dictionary, content: Content) -> float:
	var id := at(state)
	if id == "":
		return 0.0
	var all: Dictionary = content.terraces[id].opens.wants
	var whole := 0
	var got := 0
	for m: String in all:
		whole += int(all[m])
		got += mini(int(all[m]), int(state.ledge.get("given", {}).get(m, 0)))
	return got / maxf(1.0, whole)


## Whether the satchel holds anything that it takes.
static func can_give(sim: Sim) -> bool:
	return wants(sim).keys().any(func(m: String) -> bool: return int(sim.state.bag.materials.get(m, 0)) > 0)


## Lays whatever the satchel has that it still takes. Returns what went in. With the last of it, it is garden.
static func give(sim: Sim, now: float) -> Dictionary:
	var went := {}
	var still := wants(sim)
	var id := at(sim.state)
	for m: String in still:
		var n := mini(int(still[m]), int(sim.state.bag.materials.get(m, 0)))
		if n > 0:
			went[m] = n
			sim.state.bag.materials[m] = int(sim.state.bag.materials[m]) - n
			sim.state.ledge.given[m] = int(sim.state.ledge.given.get(m, 0)) + n
	if not went.is_empty():
		sim.dirty = true
	if id != "" and wants(sim).is_empty():
		sim.state.ledge = fresh(int(sim.state.crab.walks))
		Rooms.garden(sim).terraces.append(id)
		sim._event("terrace", id, now)
		sim.happened.emit("terrace", id)
	return went


## Takes those up again, for whoever wanted them for something else.
static func take_back(sim: Sim, went: Dictionary) -> void:
	if at(sim.state) == "":
		return
	for m: String in went:
		var n := mini(int(went[m]), int(sim.state.ledge.given.get(m, 0)))
		sim.state.ledge.given[m] = int(sim.state.ledge.given.get(m, 0)) - n
		sim.state.bag.materials[m] = int(sim.state.bag.materials.get(m, 0)) + n
	sim.dirty = true


## The phone's clock went backwards.
static func shift(sim: Sim, by: float) -> void:
	var it: Dictionary = sim.state.get("ledge", {})
	if Mend.is_number(it.get("since_utc")):
		it.since_utc = float(it.since_utc) + by


## Wrong pieces are made as in a new home. A ledge nobody knows stays: it comes from a newer build.
static func mend(state: Dictionary, said: PackedStringArray) -> void:
	var it: Dictionary = state.ledge
	var right := fresh(0)
	for key: String in right:
		var fits: bool = it.has(key)
		match key:
			"id": fits = it.get(key) is String
			"since_utc": fits = fits and (it[key] == null or Mend.is_number(it[key]))
			"given": fits = it.get(key) is Dictionary
			"seen": fits = it.get(key) is bool
			"walks": fits = Mend.is_number(it.get(key))
		if not fits:
			said.append("ledge." + key)
			it[key] = right[key]
	for m: Variant in it.given.keys():
		if not Mend.is_number(it.given[m]) or float(it.given[m]) < 0.0:
			said.append("ledge.given.%s" % m)
			it.given.erase(m)
