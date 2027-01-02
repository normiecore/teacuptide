class_name Wildlife
extends RefCounted
## The animals that can be met, who is about just now, and who has been met so far. data/wildlife.json has each kind: where
## and when it is really seen, how often, its colourings and its words. Nobody needs looking after, nothing is lost by not
## going, and whoever isn't met today comes round again. They are quiet company: those already known are about most days, and
## somebody new turns up only now and then, one at a time, and never while an animal with a name has news (core/named.gd).
## A larger one has "after" in the data, which is what a home has to have done (core/deeds.gd) before it first comes.
## Saved in state.wildlife as {met_utc: {id: first time}, last_utc: {id: latest}, gentle_utc: {id: first time it came close},
## kinds: {id: {colouring: times}}, lines: {id: which was said last}, dry: times in a row that nobody new was about}, and what
## has been photographed (core/field_journal.gd).

const OFTEN := {"common": 10.0, "sometimes": 5.0, "rare": 1.6}
const HOW_MANY := {"long_sand": 4, "river_mouth": 5, "green_pool": 5, "grass_shoulder": 5, "sounding_caves": 3, "washing_cove": 5, "iceberg": 2, "home": 2}
const ROOM := {"ground": 2, "sand": 2, "edge": 2, "shallows": 1, "afloat": 1, "air": 1, "flit": 2}  ## How many sorts share one kind of ground. Seats are counted.
const PUT_OUT := ["stool", "bath"]  ## What Outdoors.SEATS has.
const NEW := 0.3  ## How likely it is that somebody new is about, when there is anybody who could be.
const DRY := 5  ## After so many times with nobody new, somebody comes for certain, so that everybody is met in the end.
const PATIENT := DRY + 1  ## And after so many even while somebody with a name has news there, as whoever seldom stops to talk meets animals too.
const MOON := 24.0 * 3600.0 + 50.0 * 60.0  ## The tides come 50 minutes later each day, two of each.

static var _data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/wildlife.json"))
static var _all := {}


static func all() -> Dictionary:
	if _all.is_empty():
		for a: Dictionary in _data.animals:
			_all[a.id] = a
	return _all


static func ensure(sim: Sim) -> void:
	of(sim)


static func of(sim: Sim) -> Dictionary:
	if not sim.state.has("wildlife"):
		sim.state.wildlife = {}
	var w: Dictionary = sim.state.wildlife
	if w.size() < 6:
		w.merge({"met_utc": {}, "last_utc": {}, "gentle_utc": {}, "kinds": {}, "lines": {}, "dry": 0})
	if not w.has("shots"):
		FieldJournal.begin(w)
	return w


## The phone's clock went backwards. Only the latest meetings are used for waiting.
static func shift(sim: Sim, by: float) -> void:
	var w := of(sim)
	for id: String in w.last_utc:
		w.last_utc[id] = float(w.last_utc[id]) + by


## How high the water is: 0 at low water, 1 at high. It goes by the real clock, so that it changes from day to day.
static func tide(now: float) -> float:
	return 0.5 + 0.5 * cos(now / MOON * 2.0 * TAU)


## How many times the water has been at its highest, for telling one tide from the next.
static func tides_since(now: float) -> int:
	return floori(now / MOON * 2.0)


## When it is next at its highest.
static func next_tide(now: float) -> float:
	return (tides_since(now) + 1) * MOON / 2.0


# --- Who has been met ---------------------------------------------------------------------------------------------


static func has_met(sim: Sim, id: String) -> bool:
	return of(sim).met_utc.has(id)


## Those met so far, in the order of the book.
static func met(sim: Sim) -> Array:
	return all().keys().filter(func(id: String) -> bool: return has_met(sim, id))


static func is_friendly(sim: Sim, id: String) -> bool:
	return of(sim).gentle_utc.has(id)


## How often each colouring has been seen: {id: times}.
static func kinds_met(sim: Sim, id: String) -> Dictionary:
	return of(sim).kinds.get(id, {})


static func kind_id(id: String, kind: int) -> String:
	return all()[id].kinds[kind].id


## It has been seen from close by. Returns {first, new_kind}.
static func meet(sim: Sim, id: String, kind: int, now: float) -> Dictionary:
	var w := of(sim)
	var out := {"first": not w.met_utc.has(id), "new_kind": not kinds_met(sim, id).has(kind_id(id, kind))}
	if out.first:
		w.met_utc[id] = now
		sim._event("animal", id, now)
	if not w.kinds.has(id):
		w.kinds[id] = {}
	w.kinds[id][kind_id(id, kind)] = int(w.kinds[id].get(kind_id(id, kind), 0)) + 1
	w.last_utc[id] = now
	sim.dirty = true
	return out


## It came close of its own accord. Returns whether that was the first time.
static func befriend(sim: Sim, id: String, now: float) -> bool:
	var w := of(sim)
	if w.gentle_utc.has(id):
		return false
	w.gentle_utc[id] = now
	sim.dirty = true
	return true


## Where its meet, lines and gentle are. One that sleeps at some hours can have others under "awake", for when it is up.
## What is true of this kind alone wins over what is said of all of them.
static func words_for(id: String, light: String, kind := 0) -> Dictionary:
	var a: Dictionary = all()[id]
	var words: Dictionary = a.awake if a.has("awake") and light != "" and light not in a.get("asleep", []) else a
	return words.merged(kind_of(id, kind), true).merged({"name": a.name}, true)


static func kind_of(id: String, kind: int) -> Dictionary:
	var kinds: Array = all()[id].kinds
	return kinds[clampi(kind, 0, kinds.size() - 1)]


## Its number, from the word that homes keep for it.
static func number(id: String, called_: String) -> int:
	return maxi(0, all()[id].kinds.find_custom(func(k: Dictionary) -> bool: return k.id == called_))


## What most people would say on seeing it: "Fantail", "Hawk moth". This is what it is called at a touch and in what others say
## of it. Kinds that only differ by where they live, their colour, sex or age share one. Those that people know as different animals
## don't. Every kind has to have one. Whoever wants to know which of them it is looks through the camera, or in the Field Journal.
static func everyday(id: String, kind: int) -> String:
	return kind_of(id, kind).get("everyday", all()[id].name)


## Its own true name: "Grey fantail", "Superb lyrebird, female".
static func called(id: String, kind: int) -> String:
	return kind_of(id, kind).get("full", all()[id].name)


## The same without what comes after a comma, for where there is little room: "Superb lyrebird".
static func short(id: String, kind: int) -> String:
	return called(id, kind).get_slice(",", 0)


## The everyday one inside a sentence: "the fantail", "the Adélie penguin".
static func mention(id: String, kind: int) -> String:
	return "the " + inside(everyday(id, kind))


static func inside(name: String) -> String:
	return name if name.get_slice(" ", 0) in _data.proper else name.left(1).to_lower() + name.substr(1)


static func fact(id: String, kind: int) -> String:
	return kind_of(id, kind).get("fact", all()[id].fact)


## What is said on touching it: the words for the first time, then what is true of it, then each of the others in turn.
static func line(sim: Sim, id: String, light := "", kind := 0) -> String:
	var w := of(sim)
	var n := int(w.lines.get(id, -1)) + 1
	w.lines[id] = n
	sim.dirty = true
	var a := words_for(id, light, kind)
	var lines: Array = [fact(id, kind)] + a.lines
	return a.meet if n == 0 else lines[(n - 1) % lines.size()]


## The same for a talk up close. `says` in the data is what it says itself, one after another; everything else is about it.
static func talk(sim: Sim, id: String, light := "", kind := 0) -> Array:
	var says: Array = words_for(id, light, kind).get("says", [])
	var first := int(of(sim).lines.get(id, -1)) < 0
	var told := Sayings.TOLD + line(sim, id, light, kind)
	if says.is_empty():
		return [told]
	return [told, says[0]] if first else [says[int(of(sim).lines[id]) % says.size()]]


# --- Who is about -------------------------------------------------------------------------------------------------


## Whether this one is really seen in such a place, light and weather.
static func fits(where: Dictionary, place: String, light: String, weather := "clear") -> bool:
	return where.place == place and (not where.has("light") or light in where.light) and (not where.has("weather") or weather in where.weather)


## Everything that can be there, as {id: the entry in its `where` that fits}, a seat of the player's own (PUT_OUT) before any other. `seats` is {kind: how many} for this place.
## `has` is asked about each thing it likes, such as "banksia" or "lamp", and one of them is enough.
static func candidates(place: String, light: String, weather := "clear", seats := {}, has := Callable()) -> Dictionary:
	var out := {}
	for id: String in all():
		for where: Dictionary in all()[id].where:
			if out.has(id) and where.spot not in PUT_OUT or not fits(where, place, light, weather) or not (int(seats.get("flowers", 0)) > 0 if where.spot == "flit" else ROOM.has(where.spot) or int(seats.get(where.spot, 0)) > 0):
				continue
			if where.has("on") and not (has.is_valid() and has.call("on:" + where.on)):  # Only for a piece of ground that has been drawn.
				continue
			if not where.has("likes") or has.is_valid() and (where.likes as Array).any(func(what: String) -> bool: return has.call(what)):
				out[id] = where
	return out


## Whether it isn't time for this one yet. Whoever has been met always may come.
static func is_held_back(sim: Sim, id: String) -> bool:
	return not has_met(sim, id) and not Deeds.met(sim, all()[id].get("after", []))


## Whether an animal with a name has something to tell in this place, or could be met there for the first time. One new thing
## at a time.
static func has_news(sim: Sim, place: String) -> bool:
	var now := float(sim.state.last_seen_utc)
	return Named.all().keys().any(func(id: String) -> bool: return Named.place_of(sim, id) == place and Named.manner(sim, id, now) == "news" and (Named.is_met(sim, id) or Named.about(id).has("turn")))


## How many sorts may be about there at once: few at first, and more as things from there are grown at home.
static func room(sim: Sim, place: String) -> int:
	if place == "dunes":  # Empty until something grows there.
		return Revive.step(sim, place) + (2 if Swamp.is_up(sim) else 0)
	return Links.room(sim, place, HOW_MANY.get(place, 3))


## Who is about in a place: [{id, kind, spot, count}]. The same all through one visit in the same light, and different at the
## next. They are ones already known, except that now and then one of them is somebody new.
static func about(sim: Sim, place: String, light: String, weather := "clear", seats := {}, how_many := -1, has := Callable()) -> Array:
	var w := of(sim)
	var can := candidates(place, light, weather, seats, has)
	var r := RandomNumberGenerator.new()
	r.seed = hash("%s %s %d %s" % [sim.state.save_id, place, int(sim.state.visit.number), light])
	var most: int = how_many if how_many >= 0 else room(sim, place)
	var left := {}
	for spot: String in ROOM:
		left[spot] = ROOM[spot]
	left.merge(seats)
	var out := []
	var add := func(id: String) -> void:
		var spot: String = can[id].spot
		left[spot] = int(left[spot]) - 1
		out.append({"id": id, "kind": _kind(sim, id, r), "spot": spot, "on": can[id].get("on", ""), "count": r.randi_range(int(can[id].get("least", 1)), int(can[id].get("most", 1)))})
		can.erase(id)
	var pick := func(ids: Array, weight: Callable) -> String:
		var open := ids.filter(func(id: String) -> bool: return can.has(id) and int(left.get(can[id].spot, 0)) > 0)
		var total := 0.0
		for id: String in open:
			total += weight.call(id)
		var at := r.randf() * total
		for id: String in open:
			at -= weight.call(id)
			if at <= 0.0:
				return id
		return open[-1] if not open.is_empty() else ""
	var usual := func(id: String) -> float: return OFTEN[all()[id].often] * Season.favours(float(sim.state.last_seen_utc), all()[id])
	if place == "home":  # Whoever is to be photographed comes before anybody else (core/lenses.gd), new or not.
		while out.size() < most:
			var wanted: String = pick.call(Lenses.wanted(sim), usual)
			if wanted == "":
				break
			add.call(wanted)
	# Somebody new is chosen before the others, so that there is a seat for them. A rare one once the rest here are known.
	var fresh := can.keys().filter(func(id: String) -> bool: return not has_met(sim, id))
	var comes := r.randf() < NEW and int(w.dry) > 0 or int(w.dry) >= DRY  # Never twice running, so not on both parts of one beach.
	var somebody := false
	var waits := int(w.dry) < PATIENT and has_news(sim, place)  # One new thing at a time.
	if out.size() < most and comes and not waits:
		var ready := fresh.filter(func(id: String) -> bool: return not is_held_back(sim, id))
		var newcomer: String = pick.call(ready.filter(func(id: String) -> bool: return all()[id].often != "rare"), usual)
		if newcomer == "":
			newcomer = pick.call(ready, usual)
		if newcomer != "":
			add.call(newcomer)
			somebody = true
	# A shelter is an invitation, so whoever it is for needn't wait until anything else has happened.
	for id: String in fresh:
		if somebody or waits or can.has(id) and not can[id].spot.ends_with("_door"):
			can.erase(id)
	# Then whoever a full feeder or a shelter is for, who may have been here often.
	var guests := can.keys().filter(func(id: String) -> bool: return can[id].spot.ends_with("_door") or can[id].get("likes", []).any(func(l: String) -> bool: return l.begins_with("feeder:")))
	if out.size() < most and not guests.is_empty():
		var guest: String = pick.call(guests, usual)
		if guest != "":
			add.call(guest)
	# And whoever likes a seat or some water that the player has put out ashore.
	var invited := can.keys().filter(func(id: String) -> bool: return id not in fresh and can[id].spot in PUT_OUT)
	if out.size() < most and not invited.is_empty():
		add.call(pick.call(invited, usual))
	for id: String in fresh:
		can.erase(id)
	while out.size() < most:
		# The last place is anybody's, so that a rare one may turn up on any day.
		var next: String = pick.call(can.keys(), usual if out.size() < most - 1 else func(id: String) -> float: return sqrt(OFTEN[all()[id].often]))
		if next == "":
			break
		add.call(next)
	if not out.is_empty() and out[0].id in fresh:
		out.append(out.pop_front())
	return out


## Somebody who comes for a piece of ground that has just been drawn, as about() gives it, or {}. One already known, if there is any.
## The player asked for this one, so somebody new may come while others have news, but nobody who is still held back.
static func who_comes_for(sim: Sim, ground: String, light: String, weather: String, but: Array, seed_: int) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var can := []
	for id: String in all():
		for where: Dictionary in all()[id].where:
			if where.get("on") == ground and id not in but and fits(where, "home", light, weather) and not is_held_back(sim, id):
				can.append([(0.0 if all()[id].often == "rare" else 2.0 if has_met(sim, id) else 1.0) + 0.5 * r.randf(), id, where])
	if can.is_empty():
		return {}
	can.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	return {"id": can[0][1], "kind": _kind(sim, can[0][1], r), "spot": can[0][2].spot, "on": ground, "count": 1}


## Somebody who comes for crumbs in the garden, as about() gives it, or {}. One already known, if there is any that isn't here.
static func who_comes_for_crumbs(sim: Sim, light: String, weather: String, seats: Dictionary, has: Callable, but: Array, seed_: int) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var can := candidates("home", light, weather, seats, has)
	var best := ""
	var most := 0.0
	for id: String in can:
		if id in but or can[id].spot.ends_with("_door") or not has_met(sim, id) and (has_news(sim, "home") or is_held_back(sim, id) or all()[id].often == "rare"):
			continue
		var worth := (100.0 if has_met(sim, id) else 0.0) + float(OFTEN[all()[id].often]) * r.randf()
		if worth > most:
			most = worth
			best = id
	return {} if best == "" else {"id": best, "kind": _kind(sim, best, r), "spot": can[best].spot, "on": can[best].get("on", ""), "count": 1}


## Call each time after about() has been asked who is there: keeps count of how long nobody new has come.
static func landed(sim: Sim, here: Array) -> void:
	var w := of(sim)
	w.dry = 0 if here.any(func(a: Dictionary) -> bool: return not w.met_utc.has(a.id)) else int(w.dry) + 1
	sim.dirty = true


## Which colouring comes. Those not seen yet are likelier, and on the first meeting it is mostly the usual one.
static func _kind(sim: Sim, id: String, r: RandomNumberGenerator) -> int:
	var kinds: Array = all()[id].kinds
	if not has_met(sim, id) and r.randf() < 0.75:
		return 0
	var known := kinds_met(sim, id)
	var weights := kinds.map(func(k: Dictionary) -> float: return float(k.share) * (1.0 if known.has(k.id) else 2.6) + (0.0 if known.has(k.id) else 4.0))
	var at: float = r.randf() * weights.reduce(func(a: float, b: float) -> float: return a + b, 0.0)
	for i in kinds.size():
		at -= weights[i]
		if at <= 0.0:
			return i
	return 0
