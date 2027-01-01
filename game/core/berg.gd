class_name Berg
extends RefCounted
## The rules for cold places and the iceberg that visits. Being warm finds one thing more. Being cold costs nothing.
## Saved in state.berg as {place, since_utc, until_utc, next_utc, taken: [], finds: [], asked, waits}. No place means it is
## not here. It turns up by itself every so many days, at whichever beach the player comes back to. And it stops on request:
## `asked` is the flag on the post at the Sounding Caves. The ice then comes in there, unseen, by the next time the player is
## back, and `waits` for them however long they are, so nobody can miss it.

const DAY := 86400.0
const STAYS := 2.0 * DAY
const EVERY := 10.0 * DAY
const FIRST_BY := 2.9 * DAY  ## It comes by now even for someone with nothing warm. A day after the whale can.
const KEEPSAKES := ["k_glass_float", "k_ice_bell", "k_blue_feather", "k_old_mitten"]
const ICE := "iceberg"  ## Where those who live on it are, in data/neighbours.json. It isn't a place on the island.
const STOP := "sounding_caves"  ## Where the post with the flag is.
const FOR_THE_WARM := 2  ## The find that only turns up for someone who is warm.


static func ensure(sim: Sim) -> void:
	sim.state.get_or_add("berg", {}).merge({"place": null, "since_utc": null, "until_utc": null, "next_utc": null, "taken": [], "finds": [], "asked": false, "waits": false})


static func is_at(sim: Sim, place: String) -> bool:
	return sim.state.get("berg", {}).get("place") == place


## Whether it can be seen and felt from home.
static func is_near(sim: Sim) -> bool:
	return not sim.is_walking() and is_at(sim, sim.state.crab.place)


## It arrives only while nobody can see it: at the start of a visit, or at the caves as the crab sets off for them. It never
## leaves with somebody standing on it, or while the crab is still walking away from it.
static func step(sim: Sim, now: float, new_visit: bool) -> void:
	var b: Dictionary = sim.state.berg
	var unseen: bool = new_visit or not sim.is_walking() and not is_near(sim)
	if b.place != null:
		if b.get("waits", false) or is_wanted(sim, now):
			b.until_utc = maxf(float(b.until_utc), now + STAYS)
		var leaves: bool = now >= float(b.until_utc)
		# Asked for at the caves while it lies at another beach: it goes round, and waits there. So whoever has something to
		# tell on it misses nothing.
		var goes_round: bool = b.get("asked", false) and b.place != STOP and _can_come_in(sim, new_visit)
		if (leaves or goes_round) and not sim.ashore and unseen:
			b.next_utc = float(b.since_utc) + EVERY
			b.place = null
			sim.dirty = true
		else:
			return
	if b.get("asked", false):
		if _can_come_in(sim, new_visit):
			arrive(sim, now, STOP)
		return
	if not new_visit:
		return
	var due: bool = now >= float(b.next_utc) if b.next_utc != null else (Wardrobe.has_made_warm(sim) or now - float(sim.state.created_utc) >= FIRST_BY)
	if due:
		arrive(sim, now)


## Whether it could come in at the caves without being seen to appear.
static func _can_come_in(sim: Sim, new_visit: bool) -> bool:
	return not sim.ashore and (new_visit or sim.state.crab.place != STOP)


# --- The request stop ---------------------------------------------------------------------------------------------


## Puts the flag up, or takes it down again.
static func ask(sim: Sim, yes := true) -> void:
	sim.state.berg.asked = yes
	sim.dirty = true


## The flag is up, and the ice is on its way.
static func calls(sim: Sim, _now := 0.0) -> bool:
	return sim.state.get("berg", {}).get("asked", false)


## Somebody has stepped onto it. It has been met, so from now on it stays only as long as it usually does.
static func stood(sim: Sim, now: float) -> void:
	sim.mark_seen("ice")
	if sim.state.berg.get("waits", false):
		sim.state.berg.waits = false
		sim.state.berg.since_utc = now
		sim.state.berg.until_utc = now + STAYS
		sim.dirty = true


static func has_been(sim: Sim) -> bool:
	return sim.seen("ice") or sim.crabs.times_seen("iceberg_warm") > 0


# --- Who is on it -------------------------------------------------------------------------------------------------


## Whether somebody has a chapter to tell that can only be told on the ice, and is only waiting for the player to stand there.
static func has_word(sim: Sim, id: String, now: float) -> bool:
	for c: Dictionary in Named.chapters(id):
		if Named.is_told(sim, id, c.id):
			continue
		var on := func(w: Dictionary) -> bool: return w.get("berg") == "on"
		if c.get("after", []).any(on):
			var rest: Dictionary = c.duplicate()
			rest.after = c.after.filter(func(w: Dictionary) -> bool: return not on.call(w) and w.get("berg") != "near" and w.get("at") != STOP)
			if Named._fits(sim, id, rest, now):
				return true
		if not c.get("aside", false):
			break
	return false


## The ice doesn't go while a chapter waits to be told on it.
static func is_wanted(sim: Sim, now: float) -> bool:
	return Named.all().keys().any(func(id: String) -> bool: return Named.is_met(sim, id) and has_word(sim, id, now))


## Norris has come across on it, or will step on as soon as the player does. Whoever draws him ashore leaves him out.
static func has_norris(sim: Sim, now: float) -> bool:
	return is_near(sim) and (sim.came_across.has("norris") or Named.is_met(sim, "norris") and has_word(sim, "norris", now) or is_card_day(sim, now) or NorrisWay.has_cards_waiting(sim))


## How ready it is for a guest: 1 with a chair put out, 2 with cards to play.
static func guests(sim: Sim) -> int:
	return 2 if Named.is_told(sim, "norris", "after") else 1 if Named.is_told(sim, "norris", "told") else 0


## Thursday where the player is, once that has come to mean something.
static func is_card_day(sim: Sim, now: float) -> bool:
	var zone: float = GameClock.zone()
	return guests(sim) == 2 and Time.get_datetime_dict_from_unix_time(int(now + zone)).weekday == Time.WEEKDAY_THURSDAY


static func arrive(sim: Sim, now: float, where := "") -> void:
	var at: String = where if where != "" else sim.state.crab.next_place if sim.is_walking() else sim.state.crab.place
	var kept: Variant = KEEPSAKES.filter(func(id: String) -> bool: return not has_keepsake(sim, id)).pop_front()
	sim.state.berg = {"place": at, "since_utc": now, "until_utc": now + STAYS, "next_utc": null, "taken": [], "told": false, "asked": false, "waits": where != "", "said_in": where == "",
		"finds": ["fibre", sim.new_seed(["beach", "forest"]), kept if kept != null else "driftwood"]}
	if not sim.state.events.any(func(e: Dictionary) -> bool: return e.type == "berg"):
		sim._event("berg", at, now)
	sim.dirty = true


## In the satchel, or out on a table.
static func has_keepsake(sim: Sim, id: String) -> bool:
	return id in sim.state.bag.keepsakes or (Rooms.items(sim) + Outdoors.all(sim)).any(func(i: Dictionary) -> bool:
		return i.get("holds") != null and i.holds.id == id or id in Shelf.shows(i)) or Arranging.holds(sim, id)


## What is lying on it for this player now, by number.
static func lying(sim: Sim, warm: bool) -> Array:
	var b: Dictionary = sim.state.berg
	return range(b.finds.size()).filter(func(i: int) -> bool:
		return (warm or i != FOR_THE_WARM) and not b.taken.any(func(t: Variant) -> bool: return int(t) == i))


## Picks one up. Returns what it was.
static func take(sim: Sim, i: int, warm: bool) -> String:
	if i not in lying(sim, warm):
		return ""
	var kind: String = sim.state.berg.finds[i]
	sim.state.berg.taken.append(i)
	if kind in KEEPSAKES:
		sim.state.bag.keepsakes.append(kind)
		sim._event("found", kind, sim.state.last_seen_utc)
	elif kind.begins_with("seed:"):
		var id := kind.trim_prefix("seed:")
		sim.state.bag.seeds[id] = int(sim.state.bag.seeds.get(id, 0)) + 1
		sim.state.bag.seed_sources[id] = sim.state.berg.place
	else:
		sim.state.bag.materials[kind] = int(sim.state.bag.materials.get(kind, 0)) + 3  # A bundle.
		sim.state.bag.material_sources[kind] = sim.state.berg.place
	sim.dirty = true
	return kind


const WINDY := ["washing_cove", "grass_shoulder"]  ## Cold at night.


## Somewhere to be glad of a jacket: beside the iceberg, in the caves, or somewhere open to the wind at night.
static func is_cold(sim: Sim, place: String, night: bool) -> bool:
	return is_at(sim, place) or place == "sounding_caves" or place in WINDY and night


static func shift(sim: Sim, by: float) -> void:
	for key: String in ["since_utc", "until_utc", "next_utc"]:
		if sim.state.get("berg", {}).get(key) != null:
			sim.state.berg[key] += by
