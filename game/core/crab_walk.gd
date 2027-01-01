class_name CrabWalk
extends RefCounted
## Where the big crab goes, when it sets off and when it rests, also while nobody is there. Asked through Sim, which has a
## short way to each. The order in which it asks chance for something decides every walk after it, so keep it.

const RIDE_WAITS := 5 * Sim.DAY  ## Away for longer than this, and the crab waits where somebody it carried has to get off.
const NEARLY := 0.96  ## How far along a walk is once the rest of it has been skipped.


static func _own_stay(sim: Sim) -> float:
	var hours: Array = sim.content.rules.crab_own_stay_hours
	return sim.rng.randf_range(hours[0], hours[1]) * Sim.HOUR


static func _score(sim: Sim, place: String, now: float) -> float:
	var crab: Dictionary = sim.state.crab
	var points: Dictionary = sim.content.rules.crab_choice_points
	var score: float = crab.whims.get(place, 0.0) + Folk.wish_for(sim, place)
	if crab.last_visit_utc.has(place):
		score += clampf((now - crab.last_visit_utc[place]) / Sim.DAY, 0.0, points.days_cap) * points.per_day_since_last_there
	else:
		score += points.days_cap + points.never_visited
	if sim.content.places[place].area == crab.favourite_area:
		score += points.favourite_area
	return score


## Works out where the crab would like to go next. Its body turns that way, so the player can see it.
static func _choose_heading(sim: Sim, now: float) -> void:
	var crab: Dictionary = sim.state.crab
	var best := ""
	for place: String in sim.content.neighbours(crab.place):
		if not crab.whims.has(place):
			crab.whims[place] = sim.rng.randf() * sim.content.rules.crab_choice_points.whim_max
		if best == "" or _score(sim, place, now) > _score(sim, best, now):
			best = place
	crab.next_place = best
	sim.dirty = true


static func walk_seconds(sim: Sim) -> float:
	if Bay.is_first_trip(sim):
		return Bay.FIRST_MINUTES * 60.0
	return (sim.content.rules.first_visit.walk_minutes if sim.is_first_visit() and int(sim.state.crab.walks) <= int(Story.on) else sim.content.rules.crab_walk_minutes) * 60.0


## The rest of a walk goes by at once, but for the last few seconds, and so do any stops on the way.
static func skip_walk(sim: Sim, now: float) -> bool:
	if not sim.is_walking() or sim.walk_progress(now) >= NEARLY:
		return false
	var to := bound_for(sim)
	while sim.state.crab.next_place != to:
		var way := sim.content.way_to(sim.state.crab.next_place, to)
		sim.state.crab.place = sim.state.crab.next_place
		sim.state.crab.next_place = way
	sim.state.crab.walk_started_utc = now - walk_seconds(sim) * NEARLY
	sim.dirty = true
	return true


## Back to the last place it was at, for whoever didn't mean to set off. That goes by at once as well, but for the end of it.
static func turn_back(sim: Sim, now: float) -> bool:
	if not sim.is_walking() or sim.walk_progress(now) >= NEARLY or sim.state.crab.place == Bay.PLACE and Raising.is_towed(sim):  # Not with a shell behind it.
		return false
	var crab: Dictionary = sim.state.crab
	var ahead: String = crab.next_place
	crab.next_place = crab.place
	crab.place = ahead
	crab.erase("bound_for")
	crab.walk_started_utc = now - walk_seconds(sim) * NEARLY
	sim.dirty = true
	return true


## Where it was asked to go, which can be further than the next place, or else just the next place.
static func bound_for(sim: Sim) -> String:
	var to: Variant = sim.state.crab.get("bound_for")
	return to if to is String and to != "" else str(sim.state.crab.next_place)


## How long until it is where it was asked to go, in seconds.
static func walk_left(sim: Sim, now: float) -> float:
	var left := walk_seconds(sim) * (1.0 - sim.walk_progress(now))
	var at: String = sim.state.crab.next_place
	while at != bound_for(sim):
		at = sim.content.way_to(at, bound_for(sim))
		left += walk_seconds(sim) + Sim.PASSING
	return left


## The places next to this one, and the bay from where it is reached once it is open.
static func beside(sim: Sim) -> Array:
	return sim.content.ways_from(sim.state.crab.place).filter(func(p: String) -> bool: return p != Bay.PLACE or Bay.is_open(sim))


## The places the player can ask for from here: those next to this one, and any other that has been seen.
static func can_go(sim: Sim) -> Array:
	var near := beside(sim)
	return near + sim.content.landings().filter(func(p: String) -> bool: return p != sim.state.crab.place and p not in near and (Bay.is_open(sim) if p == Bay.PLACE else sim.state.places.has(p)))


## The player picks a place and it goes, whatever it had in mind and however long it has rested. Left alone, it goes where
## it likes. Returns whether that was somewhere it can go.
static func go_to(sim: Sim, place: String, now: float) -> bool:
	var crab: Dictionary = sim.state.crab
	if sim.is_walking() or place not in can_go(sim):
		return false
	crab.nudged_this_stop = true
	sim.mark_seen("nudged")
	crab.bound_for = place
	crab.next_place = sim.content.way_to(crab.place, place)
	crab.asked_to_stay_until_utc = null
	crab.rest_until_utc = minf(crab.rest_until_utc, now)
	crab.leaves_utc = minf(crab.leaves_utc, now + Sim.STAND_UP)
	sim._standing_told = false
	sim.dirty = true
	return true


## The player is on its back and has watched it get up, so there is nobody to wait for.
static func set_off(sim: Sim, now: float) -> void:
	if sim.is_walking() or sim.ashore or now < sim.state.crab.rest_until_utc:
		return
	sim.state.crab.leaves_utc = now
	sim._standing_told = true
	_advance_crab(sim, now, false)


## Ask it to stay another day. It does.
static func ask_to_stay(sim: Sim, now: float) -> void:
	var crab: Dictionary = sim.state.crab
	if sim.is_walking():
		return
	crab.erase("bound_for")
	var day: float = sim.content.rules.crab_stay_adds_hours * Sim.HOUR
	crab.leaves_utc = maxf(crab.leaves_utc, now + day) if crab.stay_asked_this_stop else maxf(crab.leaves_utc, now) + day  # Asking over and over adds nothing.
	crab.stay_asked_this_stop = true
	crab.asked_to_stay_until_utc = crab.leaves_utc
	sim._standing_told = false
	sim.dirty = true


static func scratch(sim: Sim) -> void:
	sim.state.crab.scratches += 1
	sim.dirty = true


static func mood(sim: Sim, now: float, light: String) -> String:
	if sim.is_standing(now) or sim.is_walking():
		return "curious"
	if now < sim.state.crab.rest_until_utc or light == "night":
		return "sleepy"
	return "content"


## Whether a passenger is where they wanted to go. They get off when the player is back to see it.
static func _somebody_got_there(sim: Sim) -> bool:
	return Folk.seats(sim).any(func(seat: Dictionary) -> bool: return Folk.has_landed(sim, seat))


static func _depart(sim: Sim, at: float) -> void:
	var crab: Dictionary = sim.state.crab
	if crab.next_place == null or crab.next_place not in sim.content.ways_from(crab.place):
		_choose_heading(sim, at)
	crab.state = "walking"
	crab.walk_started_utc = at
	sim.dirty = true


static func _arrive(sim: Sim, at: float) -> void:
	var crab: Dictionary = sim.state.crab
	if crab.last_visit_utc.has(crab.place):  # It hasn't, if it turned back on the way there.
		crab.last_visit_utc[crab.place] = crab.walk_started_utc
	crab.place = crab.next_place
	crab.nudges.erase(crab.place)
	crab.merge({
		"state": "resting", "arrived_utc": at, "leaves_utc": at + _own_stay(sim), "walk_started_utc": null,
		"rest_until_utc": at + (sim.content.rules.first_visit.rest_minutes if sim.is_first_visit() else sim.content.rules.crab_rest_minutes) * 60.0, "asked_to_stay_until_utc": null,
		"nudged_this_stop": false, "stay_asked_this_stop": false, "whims": {},
	}, true)
	crab.last_visit_utc[crab.place] = at
	var on: String = bound_for(sim) if crab.get("bound_for") != null else crab.place
	crab.walks = int(crab.walks) + 1
	sim._standing_told = false
	Folk.landed(sim)
	Favours.landed(sim)
	Rack.landed(sim)
	Tales.landed(sim)
	_choose_heading(sim, at)
	if on == crab.place:
		crab.erase("bound_for")
	else:  # Only passing through. There is time to climb down, and then it waits.
		crab.next_place = sim.content.way_to(crab.place, on)
		crab.leaves_utc = at + Sim.PASSING
		crab.rest_until_utc = at
	if not sim.state.events.any(func(e: Dictionary) -> bool: return e.type == "place" and e.id == crab.place):
		sim._event("place", crab.place, at)


static func _advance_crab(sim: Sim, now: float, was_away: bool) -> void:
	var crab: Dictionary = sim.state.crab
	var moves := 0
	while true:
		if sim.is_walking():
			var due: float = crab.walk_started_utc + walk_seconds(sim)
			if now < due:
				return
			_arrive(sim, due)
			moves += 1
			if not was_away:
				Tides.landed(sim, due)
				sim.happened.emit("arrived", crab.place)
		if sim.ashore or sim.others_ashore and not crab.nudged_this_stop:  # Asked to go, it takes up whoever is down there: friends/away.gd.
			# It never leaves without you, and gives you time to get settled once you are back.
			if crab.leaves_utc < now + Sim.STAND_UP + 30.0:
				crab.leaves_utc = now + Sim.STAND_UP + 30.0
				sim._standing_told = false
			return
		if now < crab.leaves_utc:
			if sim.is_standing(now) and not sim._standing_told and not was_away:
				sim._standing_told = true
				sim.happened.emit("standing", crab.next_place)
			return
		if was_away and (moves >= sim.content.rules.crab_moves_while_away_max or moves > 0 and now - sim.state.last_seen_utc > RIDE_WAITS and _somebody_got_there(sim)):
			crab.leaves_utc = now + _own_stay(sim) * 0.5
			return
		_depart(sim, crab.leaves_utc)
		if not was_away:
			sim.happened.emit("left", crab.next_place)
