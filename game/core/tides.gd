class_name Tides
extends RefCounted
## The tide calendar: one small thing a day, on the beach, out at sea or come aboard. It is drawn when the player comes
## back, never while they are away, so no day can be missed. What was not seen goes back in and comes round again, and
## what was seen returns with something a little different.
## Saved in state.tides as {now, drawn_utc, done, seen_utc: {id: first time}, last_utc: {id: latest time}, times: {id: n}, letters}.

const HOUR := 3600.0

static var _data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/tides.json"))
static var _replies: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/replies.json"))
static var _all := {}


static func all() -> Dictionary:
	if _all.is_empty():
		for t: Dictionary in _data.tides:
			if t.get("needs", "") != "visits" or Visits.on():
				_all[t.id] = t
	return _all


static func ensure(sim: Sim) -> void:
	of(sim)


static func of(sim: Sim) -> Dictionary:
	if not sim.state.has("tides"):
		sim.state.tides = {}
	var t: Dictionary = sim.state.tides
	if t.size() < 7:
		t.merge({"now": "", "drawn_utc": null, "done": true, "seen_utc": {}, "last_utc": {}, "times": {}, "letters": 0})
	return t


static func kind_of(id: String) -> String:
	return all().get(id, {}).get("kind", "")


## What is waiting to be met now, or "". Give a kind to ask only about that.
static func waiting(sim: Sim, kind := "") -> String:
	var t := of(sim)
	return t.now if not t.done and all().has(t.now) and kind in ["", kind_of(t.now)] and fits(sim, t.now) else ""


## Whether it makes sense at this time of day. Half a shell is found once, some days in, by whoever has none from a friend.
## The butterflies come for the washing.
static func fits(sim: Sim, id: String) -> bool:
	if id == Visits.HALF and (sim.state.last_seen_utc - float(sim.state.created_utc) < _data.half_shell_after_days * 24.0 * HOUR or Visits.has_half(sim)):
		return false
	if all()[id].has("needs_out") and not sim.state.home.items.any(func(i: Dictionary) -> bool: return Sizes.kind(i.id) == all()[id].needs_out):
		return false  # Butterflies come to the washing, so there has to be a line for it.
	if id == "bottle" and Story.on and not of(sim).seen_utc.has(id):
		return false  # The first lies on a shore: core/shore_letters.gd.
	if Wares.opened_by(id) != "" and not of(sim).seen_utc.has(id) and _too_soon(sim):
		return false
	if Story.on and not Deeds.met(sim, all()[id].get("story_after", [])):  # Nobody sees it before the story has brought it.
		return false
	if not Deeds.met(sim, all()[id].get("after", [])) or all()[id].has("thing") and not sim.content.objects.has(all()[id].thing):
		return false
	return all()[id].get("when", "") in ["", "night" if sim.by_night and not sim.by_dusk else "day"]


## Whether the kind of pottery that was opened last is still new.
static func _too_soon(sim: Sim) -> bool:
	var last := Wares.newest(sim)
	var days: float = (sim.state.last_seen_utc - float(of(sim).seen_utc.get(Wares.kind(last).get("piece", ""), 0.0))) / 24.0 / HOUR
	return days < _data.days_between_pieces or days < _data.days_for_a_kind and not Wares.is_tried(sim, last)


## Once at the start of a visit. Nothing on the very first one, which has enough in it.
static func new_visit(sim: Sim, now: float) -> void:
	var t := of(sim)
	if sim.is_first_visit() or t.drawn_utc != null and now - float(t.drawn_utc) < _data.hours_between * HOUR:
		return
	var next := draw(sim, now)
	if next == "":
		return
	t.now = next
	t.drawn_utc = now
	t.done = false
	sim.dirty = true


## Something never seen if there is any that fits, not the same sort of thing twice running if that can be helped, and in
## an order of this home's own. Otherwise whatever has been away longest. After something was left lying on the beach
## comes something seen from home, or whoever stays there for weeks would meet nothing.
static func draw(sim: Sim, now: float) -> String:
	var t := of(sim)
	if asked_for(sim) != "":
		return asked_for(sim)
	var left: bool = not t.done and kind_of(t.now) == "find"
	if _next_letter(sim, now) and not left and t.now != "bottle":  # Whoever comes once a week would meet nothing but letters.
		return "bottle"
	var can: Array = all().keys().filter(func(id: String) -> bool:
		return fits(sim, id) and id != t.now and not (kind_of(id) == "find" and (left or sim.is_walking())))
	var fresh := can.filter(func(id: String) -> bool: return not t.seen_utc.has(id))
	if fresh.is_empty():
		can.sort_custom(func(a: String, b: String) -> bool: return float(t.last_utc.get(a, 0.0)) < float(t.last_utc.get(b, 0.0)))
		return can[0] if not can.is_empty() else ""
	var last := kind_of(t.now)
	fresh.sort_custom(func(a: String, b: String) -> bool: return _place(sim, a, last) < _place(sim, b, last))
	return fresh[0]


## The letters are one long story, so the next comes every few days until they are all read.
static func _next_letter(sim: Sim, now: float) -> bool:
	return _has_letters(sim) and now - float(of(sim).last_utc.bottle) > (24.0 * _data.days_between_letters - 6.0) * HOUR


static func _has_letters(sim: Sim) -> bool:
	return of(sim).last_utc.has("bottle") and int(of(sim).letters) < int(_data.letters) and not sim.is_walking() and not ShoreLetters.lies_on(sim, sim.state.crab.place)


## The giant crab has come to another beach while the player was here, and once they have met what the day brought, the next
## letter can be lying on it. So whoever plays on needn't wait for it. Nothing that is still to be met makes way for one.
static func landed(sim: Sim, now: float) -> void:
	var t := of(sim)
	if t.done and _has_letters(sim) and not Story.on:
		t.merge({"now": "bottle", "drawn_utc": now, "done": false}, true)


## What somebody would like to hear about (data/favours.json), if it hasn't been seen and could go past now, or "".
static func asked_for(sim: Sim) -> String:
	for id: String in Favours.open_ids(sim):
		for want: Dictionary in Favours.all()[id].get("want", []):
			var tide := str(want.get("tide", ""))
			if all().has(tide) and not of(sim).seen_utc.has(tide) and fits(sim, tide):
				return tide
	return ""


## Once somebody has asked, it goes past the next time it can, and nobody waits for another day's tide. Nothing that can
## still be met now makes way for it.
static func send_for(sim: Sim, now: float) -> void:
	if waiting(sim) == "" and asked_for(sim) != "":
		of(sim).merge({"now": asked_for(sim), "drawn_utc": now, "done": false}, true)
		sim.dirty = true


static func _place(sim: Sim, id: String, last: String) -> float:
	var first: int = _data.first.find(id)
	if first >= 0:
		return first
	if Wares.opened_by(id) != "":  # Somebody with a wheel is waiting for something new to do on it.
		return 5.0 + (100.0 if kind_of(id) == last else 0.0)
	return 10.0 + (hash("%s %s" % [sim.state.save_id, id]) % 1000) / 100.0 + (100.0 if kind_of(id) == last else 0.0)


## It has been met. Returns {id, first, time} with whatever it left behind: letter, garment, keepsake, materials, dish or seed.
static func meet(sim: Sim, now: float) -> Dictionary:
	var id := waiting(sim)
	if id == "":
		return {}
	var t := of(sim)
	var out := {"id": id, "first": not t.seen_utc.has(id), "time": int(t.times.get(id, 0))}
	t.done = true
	t.times[id] = int(out.time) + 1
	t.last_utc[id] = now
	if out.first:
		t.seen_utc[id] = now
		sim._event("tide", id, now)
	var about: Dictionary = all()[id]
	if about.has("garment") and not Wardrobe.has(sim, about.garment):
		out.garment = about.garment
		out.garment_uid = Wardrobe.find(sim, about.garment, now).uid
	elif about.has("keepsake") and not Berg.has_keepsake(sim, about.keepsake):
		out.keepsake = about.keepsake
		sim.state.bag.keepsakes.append(about.keepsake)
	elif about.has("thing") and out.first:
		out.thing = about.thing
		Favours.hand_over(sim, {"thing": about.thing}, "", now)
	elif about.has("gives"):
		_give(sim, out, about.gives)
	else:
		match id:
			"bottle":
				out.letter = int(t.letters)
				t.letters = int(t.letters) + 1
			"crate":
				_give(sim, out, {"driftwood": 3, "fibre": 2})
				out.dish = _lunch(sim)
				Kitchen.give_bowl(sim, out.dish)
			"boot":
				out.seed = sim.new_seed(["beach", "forest", "headland"]).trim_prefix("seed:")
				sim.state.bag.seeds[out.seed] = int(sim.state.bag.seeds.get(out.seed, 0)) + 1
				sim.state.bag.seed_sources[out.seed] = sim.here()
			"shell_hat":
				_give(sim, out, {"stone": 2})
			"sea_glass":
				_give(sim, out, {"stone": 2})
			"kite":
				_give(sim, out, {"fibre": 2})
			"half_shell":
				sim.state.bag.stored_items.append({"id": Visits.HALF, "from_place": sim.here(), "skin": null})
	sim.dirty = true
	return out


## A letter that lay where the story left it (core/shore_letters.gd). What the day brought stays as it is. Returns what meet() does.
static func reads(sim: Sim, now: float) -> Dictionary:
	var t := of(sim)
	var out := {"id": "bottle", "first": not t.seen_utc.has("bottle"), "time": int(t.times.get("bottle", 0)), "letter": int(t.letters)}
	t.letters = int(t.letters) + 1
	t.times.bottle = int(out.time) + 1
	t.last_utc.bottle = now
	if out.first:
		t.seen_utc.bottle = now
		sim._event("tide", "bottle", now)
	if t.now == "bottle":  # One at a time: the next of them comes another day.
		t.done = true
	sim.dirty = true
	return out


## What could be written back to a letter: [what to write, what P. says to it next time]. Some letters want no answer.
static func replies(letter: int) -> Array:
	return _replies.get(str(letter), [])


## A note goes back in the same bottle. Its answer comes with the next letter.
static func reply(sim: Sim, letter: int, option: int) -> void:
	of(sim).get_or_add("replies", {})[str(letter)] = option
	sim.dirty = true


## [what the player wrote, what P. said to it] for one letter, or nothing.
static func answer_to(sim: Sim, letter: int) -> Array:
	var wrote: Dictionary = of(sim).get("replies", {})
	return replies(letter)[int(wrote[str(letter)])] if wrote.has(str(letter)) and int(wrote[str(letter)]) < replies(letter).size() else []


static func _give(sim: Sim, out: Dictionary, what: Dictionary) -> void:
	out.materials = what
	for m: String in what:
		sim.state.bag.materials[m] = int(sim.state.bag.materials.get(m, 0)) + int(what[m])
		sim.state.bag.material_sources[m] = sim.here()


## A dish they have never made, so a crate is also an idea.
static func _lunch(sim: Sim) -> String:
	var known: Dictionary = sim.state.kitchen.recipes_utc
	var ids: Array = Kitchen.dishes().keys().filter(func(d: String) -> bool: return d != "pot_luck" and Kitchen.about(d).from.size() == 2 and not Kitchen.about(d).from.any(func(f: String) -> bool: return f in Materials.SEA) and not Kitchen.about(d).get("oven", false))
	var fresh := ids.filter(func(d: String) -> bool: return not known.has(d))
	var from: Array = ids if fresh.is_empty() else fresh
	return from[sim.rng.randi() % from.size()]


## Everything met so far, newest first.
static func met(sim: Sim) -> Array:
	var t := of(sim)
	var ids: Array = t.last_utc.keys().filter(func(id: String) -> bool: return all().has(id))
	ids.sort_custom(func(a: String, b: String) -> bool: return float(t.last_utc[a]) > float(t.last_utc[b]))
	return ids


static func shift(sim: Sim, by: float) -> void:
	var t := of(sim)
	if t.drawn_utc != null:
		t.drawn_utc = float(t.drawn_utc) + by
