class_name Ledge
extends RefCounted
## How there comes to be more ground on the crab than it came with. Once both terraces under the old crust are open and
## another beach has been seen, new shell buds on every side where there could be ground next to what there is. It is there
## when they come back, and nobody announces it. The player says which side, the crab grows it while they watch, and wood,
## stone and later better things laid on it make garden of it, a few now and the rest whenever they have them.
##
## One at a time: the next buds only when the one before has been laid, the crab has walked since, and nothing else new came
## just now (core/unfold.gd). How full the garden is has no part in it. What each asks for goes by how many there have been,
## whichever sides they are on: "ledges" in data/content.json.
##
## With the story on (core/growths.gd) a part that is over brings each, it buds while somebody is at home to see it, and it
## asks for nothing: it comes up with sand and weed on it, and is raked over.
##
## Friends don't get to see a bare ledge, only the ground once it is laid: what goes to them is decided elsewhere.
## Kept in state.ledge as {"id": the terrace it will be or "", "since_utc": when it began to grow, "given": {material: how
## many}, "seen": whether it has been touched, "walks": how many the crab had made when the last was laid, "buds": whether
## it waits to hear which side}.

const GROWS := 14.0  ## Seconds. They have just asked for it, and stay to watch.


static func ensure(sim: Sim) -> void:
	if not sim.state.get("ledge") is Dictionary:  # A garden that was full long before this waits for a walk as well.
		sim.state.ledge = fresh(int(sim.state.crab.walks))
	elif at(sim.state) in Rooms.garden(sim).terraces:
		sim.state.ledge = fresh(int(sim.state.crab.walks))
	elif at(sim.state) != "":
		sim.state.ledge.buds = false  # An older build may have grown one meanwhile.
		_hand_back(sim)


## What was laid on it before it asked for something else is in the satchel again.
static func _hand_back(sim: Sim) -> void:
	var all := price(sim)
	for m: String in sim.state.ledge.get("given", {}).keys():
		var over := int(sim.state.ledge.given[m]) - int(all.get(m, 0))
		if over > 0:
			sim.state.bag.materials[m] = int(sim.state.bag.materials.get(m, 0)) + over
			sim.state.ledge.given[m] = int(all.get(m, 0))
			sim.dirty = true


static func fresh(walks: int) -> Dictionary:
	return {"id": "", "since_utc": null, "given": {}, "seen": false, "walks": walks, "buds": false}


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


## Whether new shell has budded and waits to hear which side it is to be.
static func is_budding(state: Dictionary) -> bool:
	var it: Variant = state.get("ledge")
	return it is Dictionary and at(state) == "" and it.get("buds") == true


## Which one this is, or the next will be: how many have been laid.
static func nth(sim: Sim) -> int:
	return Rooms.garden(sim).terraces.filter(func(id: String) -> bool: return id in Grown.GROUND).size()


## The line in the data about it, or {} once there is no more, and on a shell whose gardens have shapes of their own.
static func about(sim: Sim) -> Dictionary:
	if Shell.is_patched(Shell.nth(sim.state)):
		return {}
	var n := nth(sim)
	return sim.content.rules.ledges[n] if n < Grown.GROUND.size() else {}


## All that it takes, as {material: how many}.
static func price(sim: Sim) -> Dictionary:
	return about(sim).get("wants", {}) if not Growths.on() else {}


## Where there could be more: next to ground or boards that somebody can stand on, so that there is a way over.
static func sides(sim: Sim) -> Array[String]:
	var out: Array[String] = []
	if Shell.is_patched(Shell.nth(sim.state)):
		return out
	var open: Array = Rooms.garden(sim).terraces
	var land := Land.map(sim)
	for id: String in Grown.GROUND:
		if id not in open and _edge(Content.TERRACE_RECTS[id]).any(func(t: Vector2i) -> bool:
				return land.has(t) or open.any(func(level: String) -> bool: return Content.rect_of(level).has_point(t))):
			out.append(id)
	return out


## The squares along the outside of these.
static func _edge(r: Rect2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for x in r.size.x:
		out.append(Vector2i(r.position.x + x, r.position.y - 1))
		out.append(Vector2i(r.position.x + x, r.end.y))
	for y in r.size.y:
		out.append(Vector2i(r.position.x - 1, r.position.y + y))
		out.append(Vector2i(r.end.x, r.position.y + y))
	return out


static func is_due(sim: Sim, now: float) -> bool:
	if Growths.on():
		return Growths.is_side_due(sim)
	if at(sim.state) != "" or is_budding(sim.state) or OldCrust.next(sim) != "" or about(sim).is_empty():
		return false
	return int(sim.state.crab.walks) != int(sim.state.ledge.walks) and Deeds.met(sim, about(sim).after) and Unfold.has_room(sim, now)


## Call after everything else has been brought up to date. It buds while nobody is looking: `away`, on a walk or on a beach.
static func step(sim: Sim, now: float, away: bool) -> void:
	if Mend.is_number(sim.state.ledge.since_utc) and sim.state.ledge.since_utc > now:  # The phone's clock was ahead, and an older build put it right without knowing of ledges.
		sim.state.ledge.since_utc = now
		sim.dirty = true
	if Growths.on() or not is_same(sim.state.home, Rooms.garden(sim)) or not (sim.is_walking() or away or sim.ashore) or not is_due(sim, now):
		return
	bud(sim, now)


static func bud(sim: Sim, now: float) -> bool:
	if not is_due(sim, now):
		return false
	sim.state.ledge.merge({"id": "", "since_utc": null, "given": {}, "seen": false, "buds": true}, true)
	Unfold.came(sim, now)
	sim.dirty = true
	return true


## This side, then. It begins to grow.
static func choose(sim: Sim, id: String, now: float) -> bool:
	if not is_budding(sim.state) or id not in sides(sim):
		return false
	sim.state.ledge.merge({"id": id, "since_utc": now, "given": {}, "seen": false, "buds": false}, true)
	sim.dirty = true
	return true


## What it still takes, as {material: how many}.
static func wants(sim: Sim) -> Dictionary:
	var out := {}
	var all := price(sim) if at(sim.state) != "" else {}
	for m: String in all:
		var left := int(all[m]) - int(sim.state.ledge.given.get(m, 0))
		if left > 0:
			out[m] = left
	return out


## How much of it lies there, from 0 to 1.
static func share(sim: Sim) -> float:
	if at(sim.state) == "":
		return 0.0
	var all := price(sim)
	var whole := 0
	var got := 0
	for m: String in all:
		whole += int(all[m])
		got += mini(int(all[m]), int(sim.state.ledge.get("given", {}).get(m, 0)))
	return got / maxf(1.0, whole)


## Whether the satchel holds anything that it takes, or it takes nothing but a pair of hands.
static func can_give(sim: Sim) -> bool:
	if Growths.on():
		return at(sim.state) != ""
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
		if Growths.on() and Growths.of_side(sim) == Growths.SLOPE:
			Slope.raise(sim, id)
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
			"buds": fits = it.get(key, false) is bool  # A ledge from before there were sides has none.
			"walks": fits = Mend.is_number(it.get(key))
		if not fits:
			said.append("ledge." + key)
			it[key] = right[key]
	for m: Variant in it.given.keys():
		if not Mend.is_number(it.given[m]) or float(it.given[m]) < 0.0:
			said.append("ledge.given.%s" % m)
			it.given.erase(m)
