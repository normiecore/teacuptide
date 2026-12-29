class_name Rack
extends RefCounted
## The wood rack at Long Sand: two rows of posts that the tide washes driftwood into. An old one lies there broken from the
## start, and can be put up from the workbench on. One of the small crabs may offer to mind it, and then it catches more.
## The better that crab gets at it the more it catches, and one that is good at it carries a full rack home. Once there are
## planks it can be made wider.
##
## What is in it waits as long as anybody likes, and there is never more than HOLDS. What it catches is by the clock, and a
## little each time the giant crab has walked, so that somebody who plays all day has a reason to come by as well.
##
## Kept in state.rack as {"up": whether it stands, "wide": bool, "wood": pieces, with fractions, "t": until when that was
## counted, "uid": the number of the crab that minds it}. How good that crab is, is in its `skill` as "mind" (core/crab_help.gd).
## play/rack.gd is what a touch does, and world/rack_view.gd draws it.

const PLACE := "long_sand"
const COST := {"driftwood": 4, "fibre": 4}
const WIDER := {"planks": 3, "fibre": 4}
const FIRST := 2  ## So many pieces come in with the first wave.
const A_DAY := [2.0, 4.0, 6.0, 6.0]  ## Pieces: by itself, and with a crab that is new to it, knows it or is good at it.
const WIDE := 1.5  ## Times that.
const HOLDS := [6, 8]  ## As it was, and wider.
const WALK := 1.0 / 12.0  ## Of a day's worth, for each walk of the giant crab.
const MINDED := [3, 8]  ## How often it has been emptied before a crab knows it, and before it is good at it.


static func of(sim: Sim) -> Dictionary:
	var it: Variant = sim.state.get("rack")
	return it if it is Dictionary else {}


static func is_up(sim: Sim) -> bool:
	return bool(of(sim).get("up", false))


static func is_wide(sim: Sim) -> bool:
	return bool(of(sim).get("wide", false))


## Whether it means anything yet. Before the workbench the broken one is only old wood on a beach.
static func is_open(sim: Sim) -> bool:
	return is_up(sim) or Deeds.holds(sim, {"made": "workbench"})


static func wood(sim: Sim) -> int:
	return clampi(int(of(sim).get("wood", 0.0)), 0, holds(sim))


static func holds(sim: Sim) -> int:
	return HOLDS[int(is_wide(sim))]


static func is_full(sim: Sim) -> bool:
	return is_up(sim) and wood(sim) >= holds(sim)


# --- Putting it up ------------------------------------------------------------------------------------------------


static func _can_pay(sim: Sim, cost: Dictionary) -> bool:
	return cost.keys().all(func(m: String) -> bool: return Carry.at_hand(sim, m) >= int(cost[m]))


static func _pay(sim: Sim, cost: Dictionary) -> void:
	for m: String in cost:
		sim.state.bag.materials[m] = int(sim.state.bag.materials[m]) - int(cost[m])


static func can_put_up(sim: Sim) -> bool:
	return is_open(sim) and not is_up(sim) and _can_pay(sim, COST)


static func put_up(sim: Sim, now: float) -> bool:
	if not can_put_up(sim):
		return false
	_pay(sim, COST)
	sim.state.rack = of(sim).merged({"up": true, "wood": float(FIRST), "t": now}, true)
	sim.mark_seen("rack_up")
	sim.dirty = true
	return true


## Whether anybody has thought of it: a crab knows it by now, and there have been planks.
static func may_widen(sim: Sim) -> bool:
	return is_up(sim) and not is_wide(sim) and sim.seen("made:planks") and skill(sim, minder(sim)) >= 2


static func can_widen(sim: Sim) -> bool:
	return may_widen(sim) and _can_pay(sim, WIDER)


static func widen(sim: Sim, now: float) -> bool:
	if not can_widen(sim):
		return false
	look_after(sim, now)
	_pay(sim, WIDER)
	of(sim).wide = true
	sim.dirty = true
	return true


# --- What comes in ------------------------------------------------------------------------------------------------


static func a_day(sim: Sim) -> float:
	return float(A_DAY[skill(sim, minder(sim))]) * (WIDE if is_wide(sim) else 1.0)


static func look_after(sim: Sim, now: float) -> void:
	if not is_up(sim):
		return
	var it := of(sim)
	var since := now - float(it.get("t", now))
	it.t = now
	if since > 0.0:
		_catch(sim, since / 86400.0)


static func _catch(sim: Sim, days: float) -> void:
	var it := of(sim)
	it.wood = clampf(maxf(float(it.get("wood", 0.0)), 0.0) + days * a_day(sim), 0.0, float(holds(sim)))


## The giant crab has come to another beach.
static func landed(sim: Sim) -> void:
	if is_up(sim):
		_catch(sim, WALK)


## Everything that lies in it. Returns how many pieces.
static func take(sim: Sim, now: float) -> int:
	look_after(sim, now)
	var n := wood(sim)
	if n > 0:
		sim.state.bag.materials.driftwood = int(sim.state.bag.materials.get("driftwood", 0)) + n
		if not sim.state.bag.material_sources.has("driftwood"):
			sim.state.bag.material_sources.driftwood = PLACE
		_empty(sim, n)
	return n


## What was taken out, by the player or by whoever minds it, who has learnt something from it.
static func _empty(sim: Sim, n: int) -> void:
	of(sim).wood = maxf(0.0, float(of(sim).wood) - n)
	var c := minder(sim)
	if not c.is_empty():
		CrabHelp.more(sim, c, "mind")
	sim.dirty = true


# --- Whoever minds it ---------------------------------------------------------------------------------------------


## The crab that does, or {}. One that was asked to rest, or moved out, does it no more.
static func minder(sim: Sim) -> Dictionary:
	var uid: Variant = of(sim).get("uid")
	if not is_up(sim) or not Mend.is_number(uid):
		return {}
	for c: Dictionary in sim.crabs.out():
		if int(c.uid) == int(uid) and not CrabHelp.rests(c):
			return c
	return {}


## 0 without one, and 1 to 3 for how well it does. One that comes from this beach knows where things wash up.
static func skill(sim: Sim, c: Dictionary) -> int:
	if c.is_empty():
		return 0
	var good: int = 1 + MINDED.filter(func(n: int) -> bool: return CrabHelp.times(c, "mind") >= n).size()
	return maxi(good, 2) if c.get("met_at", "") == PLACE and sim.crabs.kinds.has(c.kind) else good


## Who would offer, or {}: one from this beach before any other, then whoever is closest to the player.
static func offers(sim: Sim) -> Dictionary:
	if not is_up(sim) or not minder(sim).is_empty():
		return {}
	var could: Array = sim.crabs.out().filter(func(c: Dictionary) -> bool:
		return not CrabHelp.rests(c) and (CrabHelp.would(sim, c, "bring") or c.get("met_at", "") == PLACE and sim.crabs.closeness(c) >= 1))
	var worth := func(c: Dictionary) -> int: return 100 * int(c.get("met_at", "") == PLACE) + int(c.get("shared", 0))
	return could.reduce(func(a: Dictionary, b: Dictionary) -> Dictionary: return b if worth.call(b) > worth.call(a) else a, could[0]) if not could.is_empty() else {}


static func ask(sim: Sim, c: Dictionary, now: float) -> void:
	look_after(sim, now)
	of(sim).uid = int(c.uid)
	sim.dirty = true


## What it would carry home now, {what, n}, or {}: a full rack, and only while there is little wood at home.
static func to_carry(sim: Sim) -> Dictionary:
	if not is_full(sim) or skill(sim, minder(sim)) < 3 or int(sim.state.bag.materials.get("driftwood", 0)) >= CrabHelp.ENOUGH:
		return {}
	return {"what": "driftwood", "n": wood(sim), "rack": true}


## The player has that now.
static func carried(sim: Sim, n: int) -> void:
	sim.state.bag.materials.driftwood = int(sim.state.bag.materials.get("driftwood", 0)) + n
	_empty(sim, n)


# --- Saving -------------------------------------------------------------------------------------------------------


static func shift(sim: Sim, by: float) -> void:
	if of(sim).has("t"):
		of(sim).t += by


static func mend(state: Dictionary, said: PackedStringArray) -> void:
	var it: Dictionary = state.rack
	for key: String in ["up", "wide"]:
		if it.has(key) and not it[key] is bool:
			said.append("rack." + key)
			it[key] = key == "up"  # Something was kept there, so it stood.
	for key: String in ["wood", "t", "uid"]:
		if it.has(key) and not Mend.is_number(it[key]):
			said.append("rack." + key)
			it.erase(key)
