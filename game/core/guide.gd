class_name Guide
extends RefCounted
## Works out what is worth doing now, most useful first, from nothing but the saved state. So a home that is weeks old
## is never told what it already knows, and there is always at least one idea. Words are in data/words.json.
## Each idea is {id, at, uid, have, need, words, names}: `at` is where Nipper goes to show it, `words` fills gaps in the
## text, and `names` says which of those words are a plant, a thing or an animal (core/names.gd).


const LAMPS_SHOW := [0, 1, 2]  ## The picture the water shows under each lamp on the old landing: the crab, the bucket and the boat,
const LAMPS_BEGIN := [1, 3, 0]  ## and what the lamps themselves show at first.
const HOLLOWS := [Vector2(3.1, 3.7), Vector2(1.2, 0.9), Vector2(-2.1, -0.35), Vector2(0.5, -2.05)]  ## Where the footprints on Long Sand lead, one after another.
const OTHERS := ["told:hut", "told:boathouse", "told:bath", "told:below", "told:shell"]  ## The stories that come before Nell's, in any order.
const WASHING := [1, 0, 4, 2, 3]  ## How the washing hangs in the old picture, from left to right, by its number in play/pastimes/washing.gd.
const ENOUGH := 5  ## Things to pick up on one beach.


static func ideas(sim: Sim, now: float) -> Array:
	var out := _ideas(sim, now)
	var left: Array = Tasks.left_to_story(sim) if Story.on else []
	return out.filter(func(i: Dictionary) -> bool: return i.id not in left) if not left.is_empty() else out


static func _ideas(sim: Sim, now: float) -> Array:
	var out := []
	var room := Rooms.step_out(sim)  # They are about the garden, also while the player is in a room.
	if sim.ashore:
		_ashore(sim, now, out)
		_story_first(sim, out, 0)
		if Hopes.waits_here(sim):
			Hopes.into(sim, out)
	else:
		var settled := int(sim.state.visit.number) > WAVED
		if not settled:
			_newcomers(sim, out)
		if may_hope(sim) and sim.seen("made") and sim.seen("nudged") and not sim.seen("hopes"):  # The first walk is a good time to choose what comes next.
			_add(out, "choose", "satchel")
		if sim.is_walking():
			_add(out, "ride", "sky", {"place": sim.content.place_in(sim.bound_for())})
		_first_things(sim, now, out)
		var first := out.size()
		_by_hand(sim, "home", out)
		_finds_at_home(sim, out)
		var rest := []
		_at_home(sim, now, rest)
		_later(sim, now, rest)
		Hopes.into(sim, rest)
		out.append_array(rest)
		if settled:
			_newcomers(sim, out)
		_something_now(sim, out)
		_story_first(sim, out, first)
	Rooms.step_in(sim, room)
	return out


## What the main story has to do here (core/story_jobs.gd). What is somewhere else is in the list, with the way to it.
static func _by_hand(sim: Sim, place: String, out: Array) -> void:
	if not Story.on:
		return
	var steps: Array = Story.about(Story.part(sim)).steps.filter(func(s: Dictionary) -> bool: return s.has("job")).map(func(s: Dictionary) -> String: return s.job)
	for it: Dictionary in Story.beside():
		if Deeds.met(sim, it.after):
			steps.append_array(it.steps.filter(func(s: Dictionary) -> bool: return s.has("job")).map(func(s: Dictionary) -> String: return s.job))
	for job: Dictionary in StoryJobs.all():  # Most of them are no step now, and that is the quickest to see.
		if job.id in steps and (job.place in [place, StoryJobs.ANY] or job.get("anywhere", false)) and StoryJobs.is_open(sim, job) and StoryJobs.is_ready(sim, job):
			_add(out, StoryJobs.IDEA + job.id, "spot:job" if place != "home" else "face" if job.get("who", "") == "crab" else "job")


## The next step of the main story goes to the front from `first` on, wherever it is, or the line at the top would leave the story each time
## something of it has just been done, for whatever lies about on any day.
static func _story_first(sim: Sim, out: Array, first: int) -> void:
	if not Story.on or not sim.seen("made") or Story.part(sim) < 1:
		return
	var here := [sim.here(), sim.content.inland_of(sim.here())] if sim.ashore else [Tasks.HOME]
	var left: Array = Story.task(sim).get("steps", []).filter(func(s: Dictionary) -> bool: return not s.done and s.idea != "")
	if left.is_empty():
		return
	var near := left.filter(func(s: Dictionary) -> bool: return s.at in here)  # What can be done without going anywhere comes first.
	var step: Dictionary = left[0] if near.is_empty() else near[0]
	var at: int = out.find_custom(func(i: Dictionary) -> bool: return i.id == step.idea)
	if at >= 0:
		if at > first:
			out.insert(first, out.pop_at(at))
		return
	var idea := []
	var stop: String = sim.content.landing_of(step.at) if sim.content.places.has(step.at) else ""
	if not near.is_empty():
		_add(idea, step.idea, "spot:job" if sim.ashore else "job")
	elif not sim.ashore and stop == sim.state.crab.place:
		_add(idea, step.idea, "beach")
	elif sim.ashore:
		_add(idea, step.idea, "crab")
	elif not sim.is_walking():
		_add(idea, step.idea, "face", {}, {"to": stop} if stop != "" else {})
	if not idea.is_empty():
		out.insert(mini(first, out.size()), idea[0])


## Somebody who has come to live here and hasn't said who they are. It comes first: they are waving.
static func _newcomers(sim: Sim, out: Array) -> void:
	var left := Residents.unmet(sim)
	if left.size() == Residents.LINE.size():
		_add(out, "line_late" if Residents.first_words(sim) == "late" else "line_new", "line")
	elif not left.is_empty():
		_add(out, "line_rest", "line", {}, {"have": Residents.LINE.size() - left.size(), "need": Residents.LINE.size()})


const WAVED := 12  ## Visits. Whoever has let them wave for so long has seen them, and something else may come first.
const GIVE_FOR := 3  ## Visits. Whoever hasn't given a present by then knows they can, and other things come first.
const TOP := 4  ## As many as the note at the top left ever shows.
const TENDING := ["pick", "water", "water_some"]
const NOT_NOW := ["wait", "rest", "terrace", "more_shell", "shell_walk", "lift", "ride"]  ## Nothing anybody could go and do.


## It is hung out while they are on their first beach, so that somebody who came to fish can on the first evening. "The next
## time you come back" used to mean another day, and everybody took it to mean back from the beach.
static func cup_is_out(sim: Sim) -> bool:
	return int(sim.state.visit.number) >= 2 or sim.seen("shore") or Story.on and sim.seen("story:waved")


## Among the few that are shown there is always one that can be done here and now, and is not only looking after plants.
## The cup is always there: whatever it brings up, somebody has got in.
static func _something_now(sim: Sim, out: Array) -> void:
	if not cup_is_out(sim):
		return
	if Story.on and sim.seen("story:waved") and not sim.seen("story:cup_tried"):  # The rest of the first walk.
		_add(out, "cup", "cup")
		if sim.is_walking():  # There, the beach comes first.
			out.push_front(out.pop_back())
		return
	if sim.seen("about_the_sea") and Calm.part(sim, "cup").get("seen", []).is_empty():  # They tried the sea and were told of it.
		_add(out, "cup", "cup")
		return
	if not sim.seen("made"):
		return
	var at := 0
	for idea: Dictionary in out.slice(0, TOP):
		if idea.id in TENDING:
			at += 1
		elif not (idea.id in NOT_NOW or MET_AT.has(idea.id) or idea.id.begins_with("hope_")):
			return
	_add(out, "cup", "cup")
	out.insert(mini(at, TOP - 1), out.pop_back())


## Hopes come with the first present, or by themselves to somebody who never gives one.
static func may_hope(sim: Sim) -> bool:
	return int(sim.state.crab.gifts) > 0 or int(sim.state.visit.number) > GIVE_FOR


static func _add(out: Array, id: String, at: String, words := {}, more := {}) -> void:
	var idea := {"id": id, "at": at, "uid": -1, "have": 0, "need": 0, "words": words, "names": {}}
	idea.merge(more, true)
	out.append(idea)


# --- On a beach -----------------------------------------------------------------------------------------------------


static func _ashore(sim: Sim, now: float, out: Array) -> void:
	var place := sim.here()
	var pool := sim.content.inland_of(place)
	var lying := left_lying(sim, place)
	var got: int = sim.state.places[place].spots.size() - lying
	var short := enough(sim, place) - got
	var asked := asks_for(sim, place)
	var gather := {"have": got, "need": asked}
	if short > 0 and not sim.seen("made"):
		if got < asked:
			_add_gather(sim, out, gather)
		elif got >= ENOUGH or still_wanted(sim, place) != "":  # Plenty, but one thing is still missing. Counting on would look like a line that never ends.
			var kind := still_wanted(sim, place)
			_add(out, "one_seed" if kind == "seed" else "one_more", "pickup", {}, {"kind": kind})
	# Whoever is waiting in a shell, unless there is still something to pick up for the first thing to make.
	var who: Dictionary = sim.crabs.data.waiting.get(place, {})
	if who.get("kind", "") != "" and not who.met:
		_add(out, "shell", "shell")
	if sim.walked_in == "" and Tides.waiting(sim, "find") != "":
		_add(out, "tide", "tide")
	if sim.walked_in == "" and SeaFinds.is_ashore(sim) and SeaFinds.whole(sim) < SeaFinds.GUIDED:
		_add(out, "lump", "lump")
	if place == "river_mouth":
		if not sim.state.people.has("bartle"):
			_add(out, "bartle", "bartle")
		elif not sim.state.choices.has("c_lamp"):
			_add(out, "lamp", "bartle")
		if sim.state.people.has("bartle") and sim.seen("made"):
			_ferry(sim, out)
	if sim.seen("made"):
		_for_the_wheel(sim, place, out)
		_wanted(sim, place, now, out)
	if short > 0 and sim.seen("made"):
		_add_gather(sim, out, gather)
	if place == "long_sand" and (short <= 0 or sim.seen("made")) and "s_teapot" not in sim.state.secrets:
		_add(out, "ring", "secret")
	_by_hand(sim, place, out)
	if pool != "":
		_by_hand(sim, pool, out)
	_stories(sim, place, out)
	if pool == "dunes":
		if not sim.been_to(pool) and sim.seen("made") and (not Story.on or StoryJobs.is_done(sim, "gap_clear")):
			_add(out, "dunes", "spot:way_in")
		elif sim.been_to(pool) and _can_plant_there(sim, pool):
			_add(out, "beds_back", "spot:way_in")
	elif pool == "burrows":
		if not sim.been_to(pool) and sim.seen("made") and Named.is_told(sim, "doris", "wants"):
			_add(out, "burrows", "spot:burrow_door")
	elif pool == "middle":
		if not sim.been_to(pool) and sim.seen("made"):
			_add(out, "middle", "spot:way_on")
	elif pool == "hill_path":
		if not sim.been_to(pool) and Deeds.met(sim, [{"heard": "m_dot_hill"}]):
			_add(out, "hill", "spot:way_on")
	elif pool != "" and not sim.been_to(pool):
		_add(out, "pool", "path")
	elif pool == "green_pool" and not sim.state.people.has("olive"):
		_add(out, "pool_again", "path")
	if place == "green_pool":
		_pool(sim, out)
	if place == "dunes" and _can_plant_there(sim, place):
		_add(out, "beds", "spot:" + _free_bed(sim, place))
	if place == "long_sand" and Unfold.knows(sim, "field") and Tasks.has_begun(sim, "field") and Fields.rows(sim, place) == 0:
		_add(out, "field", "spot:plough")
	if place == Rack.PLACE and Unfold.knows(sim, "rack") and Tasks.has_begun(sim, "rack") and not Rack.is_up(sim):
		_add(out, "rack", "spot:rack")
	if place == "dunes" and Unfold.knows(sim, "creek") and Fields.can_let_in(sim) and not sim.seen("creek_in"):
		_add(out, "creek", "spot:gate")
	if place == "burrows" and Named.is_told(sim, "doris", "wants") and Named.did(sim, "doris", "dug") < Burrows.DIGS.size():
		_add(out, "earth", "spot:" + Burrows.DIGS[Named.did(sim, "doris", "dug")])
	if Berg.is_at(sim, place) and not Berg.lying(sim, false).is_empty():
		_add(out, "ice_in" if sim.out_on_ice else "ice", "berg")
	if lying == 0 and got > 0:  # Nobody should go on looking for what isn't there.
		var when := in_words((float(sim.state.places[place].refills_utc) - now) / 3600.0, GameClock.hour_of(now))
		var next := sim.full_nearby(now) if sim.seen("nudged") else ""  # Nor wait for it, with a full beach round the corner.
		_add(out, "bare_up" if sim.walked_in != "" else "bare", "crab", {"when": when if next == "" else "%s, and there's plenty at %s already" % [when, sim.content.place_in(next)]})
	elif Carry.is_heavy(sim):
		_add(out, "full_up" if sim.walked_in != "" else "full", "crab")
	else:
		_add(out, "back" if sim.walked_in != "" else "climb", "crab")
	if short <= 0 and lying > 0 and not Carry.is_heavy(sim):
		_add(out, "extra", "pickup")


## Behind a beach things are counted afresh, so there it says where, or it looks as if what was found had been lost.
## What something is to be packed for, as it is called in the middle of a sentence.
static func _packed_for(sim: Sim) -> String:
	var what: String = sim.state.along.what
	return ("the " + (Wardrobe.about(what).get("name", what) if not sim.content.objects.has(what) else sim.content.name_of(what)) as String).to_lower()


static func _add_gather(sim: Sim, out: Array, count: Dictionary) -> void:
	if sim.walked_in == "":
		_add(out, "gather", "pickup", {}, count)
	else:
		_add(out, "gather_in", "pickup", {"place": sim.content.place_in(sim.walked_in)}, count)


## What is still missing for the potter's wheel, if some of it lies here: they came down for it.
static func _for_the_wheel(sim: Sim, place: String, out: Array) -> void:
	if Kin.wants_made(sim) == "" or sim.stored_count(Kin.WHEEL) > 0 or Rooms.items(sim).any(func(i: Dictionary) -> bool: return i.id == Kin.WHEEL):
		return
	var cost: Dictionary = sim.content.objects[Kin.WHEEL].cost
	for kind: String in cost:
		var have := mini(int(sim.state.bag.materials.get(kind, 0)), int(cost[kind]))
		if have < int(cost[kind]) and sim.state.places[place].spots.any(func(s: Dictionary) -> bool: return not s.taken and s.kind == kind):
			var parts: Array = Kin.wheel_parts(sim)  # All of it at once, so nobody comes home with the wood and without the stones.
			var short := cost.keys().filter(func(m: String) -> bool: return int(sim.state.bag.materials.get(m, 0)) < int(cost[m]))
			var names := short.map(func(m: String) -> String: return {"stone": "stones", "fibre": "long grass"}.get(m, m))
			_add(out, "kin_find", "pickup", {"what": Content.listed(names)}, {"kind": kind, "have": parts[0], "need": parts[1]})
			return


## Whether anybody has said a word about this animal yet. Asking for things for a frog nobody has heard of only puzzles.
static func _is_known(sim: Sim, id: String) -> bool:
	return not sim.seen("got") or sim.seen("got:animal_%s:%s" % [id, id])  # See play/arrivals.gd. Without it nothing has been kept count of.


static func _free_bed(sim: Sim, place: String) -> String:
	for spot: String in Dunes.PLOTS:
		if not Revive.planted(sim, place).has(spot):
			return spot
	return ""


## A bed is free there, and there is something in the satchel that would grow in it.
static func _can_plant_there(sim: Sim, place: String) -> bool:
	var bag: Dictionary = sim.state.bag
	return Revive.step(sim, place) < Revive.LAST and _free_bed(sim, place) != "" and sim.content.plants.keys().any(func(id: String) -> bool:
		return Revive.suits(sim, place, id) and (int(bag.seeds.get(id, 0)) > 0 or MakeSpace.potted(sim, id) > 0))


## The old landing at River Mouth: the first lamp that doesn't show what the water shows, then the door they open.
static func _ferry(sim: Sim, out: Array) -> void:
	if not sim.seen("boathouse_open"):
		var aims: Array = sim.state.get("quiet", {}).get("lamps", {}).get("aims", [])
		_add(out, "lamps", "spot:lamp_%d" % (_wrong_lamp(aims) + 1))
	elif not sim.seen("boathouse"):
		_add(out, "boathouse", "spot:ferry_door")
	elif not Story.has_looked(sim, "told:boathouse"):
		_add(out, "boathouse_in", "spot:ferry_door")


## The footprints on Long Sand can be seen once there is a teapot to wonder about, and not on somebody's first day.
static func prints_out(sim: Sim) -> bool:
	return "s_teapot" in sim.state.secrets and sim.seen("made") and (Deeds.holds(sim, {"visits": 2}) or Story.on and StoryJobs.is_done(sim, "slide"))  # Counted as in the list, or that would ask for prints nobody can see.


## The next hollow they lead away from, then the hut they lead to.
static func _prints(sim: Sim, out: Array) -> void:
	if not sim.seen("hut_open"):
		if prints_out(sim):
			_add(out, "prints", "spot:prints_%d" % clampi(int(sim.state.get("quiet", {}).get("prints", {}).get("at", 0)), 0, 3))
	elif not sim.seen("hut"):
		_add(out, "hut", "spot:hut")
	elif not Story.has_looked(sim, "told:hut"):
		_add(out, "hut_in", "spot:hut")


## Which of the three at River Mouth to look at next.
static func _wrong_lamp(aims: Array) -> int:
	for i in 3:
		if (int(aims[i]) if i < aims.size() else LAMPS_BEGIN[i]) != LAMPS_SHOW[i]:
			return i
	return 2


## Something lying here that an animal is waiting for.
static func _wanted(sim: Sim, place: String, now: float, out: Array) -> void:
	for id: String in MET_AT:
		if not _is_known(sim, id):
			continue
		var kinds := wanted_kinds(sim, id)
		for s: Dictionary in sim.state.places[place].spots:
			if not s.taken and s.kind in kinds:
				_add(out, "wanted", "pickup", {"who": sim.content.name_of(id).to_lower()}, {"kind": s.kind, "names": Names.called(sim.content, id)})
				return
		for patch: String in Patches.of(sim, place):  # Or growing here to be picked, which there always is again.
			var gives: String = Patches.of(sim, place)[patch]
			if Patches.is_ready(sim, place, patch, now) and (gives in kinds or "seed:" + gives in kinds):
				var found: String = sim.content.some_of(gives) if sim.content.plants.has(gives) else {"driftwood": "some driftwood", "fibre": "some long grass"}[gives]
				_add(out, "wanted", "spot:" + patch, {"who": sim.content.name_of(id).to_lower(), "found": found},
					{"kind": gives, "names": Names.called(sim.content, id).merged(Names.called(sim.content, gives) if sim.content.plants.has(gives) else {})})
				return


## What has to be picked up for an animal, or for all of them: "stone", "seed:moonflower".
static func wanted_kinds(sim: Sim, only := "") -> Array:
	var out := []
	for id: String in ([only] if only != "" else MET_AT.keys()):
		var short := short_for(sim, id)
		if short != "":
			out.append(short)
		for plant: String in wanted_plants(sim, id):
			out.append("seed:" + plant)
	return out


## The plants an animal that has been met is still waiting for, not counting seeds that are already in the satchel.
static func wanted_plants(sim: Sim, only := "") -> Array:
	var out := []
	for id: String in ([only] if only != "" else MET_AT.keys()):
		if not sim.content.creatures.has(id) or not met(sim, id) or sim.creature_step(id) != "" or sim.needs_met(id):
			continue
		for want: Dictionary in sim.content.creatures[id].needs:
			var fits := sim.content.plants.keys().filter(func(p: String) -> bool: return p == want.get("plant", "") or want.get("tag", "none") in sim.content.plants[p].tags)
			var have: int = sim.state.home.plants.filter(func(p: Dictionary) -> bool: return p.id in fits).size()
			for p: String in fits:
				have += int(sim.state.bag.seeds.get(p, 0))
			if have < int(want.count):
				out.append_array(fits)
	return out


## Whether there is something at a place that has been begun, or seen, and not done.
static func unfinished(sim: Sim, place: String) -> bool:
	return not left_there(sim, place).is_empty()


## What that is, as ideas, the first to do first.
static func left_there(sim: Sim, place: String) -> Array:
	if not sim.been_to(place):
		return []
	var out := []
	if place == "river_mouth" and not sim.state.people.has("bartle"):
		_add(out, "bartle", "bartle")
	elif place == "river_mouth" and not sim.state.choices.has("c_lamp"):
		_add(out, "lamp", "bartle")
	if place == "long_sand" and "s_teapot" not in sim.state.secrets:
		_add(out, "ring", "secret")
	_stories(sim, place, out)
	var pool := sim.content.inland_of(place)
	if pool == "green_pool" and sim.been_to(pool):
		_pool(sim, out)
	if place == "river_mouth":
		_ferry(sim, out)
	return out


const FINDS := {"long_sand": ["shell", "listen", Vector2i(9, 13)], "grass_shoulder": ["string", "wind", Vector2i(5, 10)], "washing_cove": ["plug", "plug", Vector2i(2, 12)]}


## The great shell, the string and the plug, until each has been tried once.
static func _find(sim: Sim, place: String, out: Array) -> void:
	var find: Array = FINDS.get(place, [])
	if not find.is_empty() and sim.seen("made") and (sim.state.get("quiet", {}).get(find[0], {}).get("seen", []) as Array).is_empty():
		_add(out, find[1], "tile", {}, {"tile": find[2]})


## The Green Pool: whoever has hung towels up, the fern, the four frogs, and what is there once the water is down.
static func _pool(sim: Sim, out: Array) -> void:
	if not sim.state.people.has("olive"):  # She says what is the matter with it, so she comes first.
		_add(out, "olive", "olive")
	elif "s_steps" not in sim.state.secrets:
		_add(out, "fern", "secret")
	if not sim.seen("pool_low"):
		if "s_steps" in sim.state.secrets:
			var aims: Array = sim.state.get("quiet", {}).get("frogs", {}).get("aims", [])
			var wet := 0  # The one the water has got to.
			while wet < mini(aims.size(), 3) and int(aims[wet]) == 2:
				wet += 1
			_add(out, "frogs", "spot:frog_%d" % (wet + 1))
	elif not sim.seen("bath"):
		_add(out, "bath", "spot:steps")
	elif not Story.has_looked(sim, "told:bath") and (not Story.on or Story.part(sim) != 2 or StoryJobs.is_done(sim, "wash")):
		_add(out, "bath_in", "spot:steps")


## What is going on at the headland and in the cove.
static func _stories(sim: Sim, place: String, out: Array) -> void:
	var chosen: Dictionary = sim.state.choices
	var found: Array = sim.state.secrets
	match place:
		"grass_shoulder":
			if "s_old_shell" not in found:
				_add(out, "gap", "secret")
			elif not chosen.has("c_garden"):
				_add(out, "garden", "secret")
			elif sim.seen("made"):
				_vanes(sim, out)
		"sounding_caves":
			if not sim.state.people.has("ines"):
				_add(out, "ines", "ines")
			if "s_marks" not in found:
				_add(out, "stones", "spot:stone_2")
			elif not sim.seen("below"):
				_add(out, "below", "spot:marks")
			elif not Story.has_looked(sim, "told:below"):
				_add(out, "below_in", "spot:marks")
			if sim.state.people.has("ines") and not chosen.has("c_stone"):
				_add(out, "stone", "ines")
			if sim.seen("made") and not sim.seen("flag") and int(sim.state.places[place].visits) > 1 and not Berg.is_at(sim, place):
				_add(out, "flag", "spot:stop")
		"washing_cove", "long_sand":
			if place == "washing_cove" and not sim.state.people.has("nell"):
				_add(out, "nell", "nell")
			elif place == "washing_cove" and not chosen.has("c_boat") and Cove.nell_place(sim) == place:
				_add(out, "boat", "nell")
			if place == "washing_cove" and Tales.of(sim).sock == "" and int(sim.state.places[place].visits) > 1:
				_add(out, "socks", "spot:socks")
			if place == "long_sand":
				_prints(sim, out)
	if place == "washing_cove" and Cove.is_waiting(sim):
		if not sim.seen("cupboard_open"):
			_add(out, "washing", "spot:line")
		elif not sim.seen("cup_found"):
			_add(out, "cupboard", "spot:cupboard")
		else:
			_add(out, "jetty", "nell")
	_find(sim, place, out)


## The weathervanes at Grass Shoulder: the first that doesn't mind the wind yet, then the door they show.
static func _vanes(sim: Sim, out: Array) -> void:
	if not sim.seen("shell_open"):
		var right: Array = sim.state.get("quiet", {}).get("vanes", {}).get("right", [])
		var i := 0
		while i < 2 and i < right.size() and bool(right[i]):
			i += 1
		_add(out, "vanes", "spot:vane_%d" % (i + 1))
	elif not sim.seen("old_house"):
		_add(out, "old_house", "spot:front_door")
	elif not Story.has_looked(sim, "told:shell"):
		_add(out, "old_house_in", "spot:front_door")


## How many things to pick up before going home is a good idea. Never all of them: hunting for the last one is a chore.
## The first time, there must also be something to make and something to plant.
static func enough(sim: Sim, place: String) -> int:
	var spots: Array = sim.state.places[place].spots
	var got := spots.size() - left_lying(sim, place)
	var need := asks_for(sim, place)
	if got >= need and got < spots.size() and not sim.seen("made"):
		if not sim.content.objects.keys().any(sim.can_make) or not sim.seen("planted") and sim.state.bag.seeds.is_empty():
			return got + 1
	return need


## How many the line at the top asks for. It stays the same while somebody picks, so the last one asked for is the last one.
## What was left there for whoever is fed or warm comes on top, and must not raise it.
static func asks_for(sim: Sim, place: String) -> int:
	var here: Dictionary = sim.state.places[place]
	return mini(ENOUGH, maxi(here.spots.size() - here.get("extras", []).size() - 1, 1))


## What would let them make something, or else plant something: "driftwood", "stone", "fibre" or "seed", if it lies here.
static func still_wanted(sim: Sim, place: String) -> String:
	var lying := {}
	for s: Dictionary in sim.state.places[place].spots:
		if not s.taken:
			lying[s.kind.get_slice(":", 0)] = true
	if sim.content.objects.keys().any(sim.can_make):
		return "seed" if lying.has("seed") else ""
	var best := ""
	var least := 99
	for id: String in sim.content.objects:
		var cost: Dictionary = sim.content.objects[id].cost
		var short := cost.keys().filter(func(m: String) -> bool: return int(sim.state.bag.materials.get(m, 0)) < int(cost[m]))
		if short.is_empty() or not short.all(func(m: String) -> bool: return lying.has(m)):
			continue
		var missing: int = short.reduce(func(sum: int, m: String) -> int: return sum + int(cost[m]) - int(sim.state.bag.materials.get(m, 0)), 0)
		if missing < least:
			least = missing
			best = short[0]
	if best == "" and lying.has("seed") and not sim.seen("planted") and sim.state.bag.seeds.is_empty():
		return "seed"
	return best


static func left_lying(sim: Sim, place: String) -> int:
	return sim.state.places.get(place, {}).get("spots", []).filter(func(s: Dictionary) -> bool: return not s.taken).size()


# --- The first visit, in order -----------------------------------------------------------------------------------------


static func _first_things(sim: Sim, now: float, out: Array) -> void:
	var walking := sim.is_walking()
	if not sim.seen("turned"):
		_add(out, "look", "player")
	if not sim.seen("shore") and not walking:  # What they came for. The sun and the washing fill the time until the crab gets there.
		_add(out, "ashore", "beach")
	if not sim.seen("shore"):
		_nice_to_try(sim, out)
	var old: Array = sim.state.bag.stored_items.filter(func(i: Dictionary) -> bool: return i.get("memory") == "here_before")
	if not sim.seen("unpacked") and sim.seen("packed") and not old.is_empty():
		_add(out, "unpack", "satchel", {}, {"show": old[0].id})
	if not sim.seen("made"):
		if sim.content.objects.keys().any(sim.can_make):
			_add(out, "make", "satchel", {}, {"show": sim.content.objects.keys().filter(sim.can_make)[0]})
		elif sim.seen("shore") and not walking:
			_add(out, "more", "beach")
	if not sim.seen("planted") and not sim.state.bag.seeds.is_empty():
		_add(out, "plant", "satchel", _seed_words(sim), {"show": _next_seed(sim), "names": Names.called(sim.content, _next_seed(sim))})
	if not sim.seen("picked"):
		_garden(sim, now, out)
	if int(sim.state.crab.gifts) == 0 and not sim.state.bag.gifts.is_empty() and int(sim.state.visit.number) <= GIVE_FOR:
		_add(out, "give", "face", {"gift": _picked(sim)}, {"show": sim.state.bag.gifts.keys()[0]})
	if not sim.seen("nudged") and sim.seen("shore") and not walking:
		_add(out, "travel", "face")


## What was picked and is still in the satchel, in words: the first of it.
static func _picked(sim: Sim) -> String:
	return sim.content.plants.get(sim.state.bag.gifts.keys()[0], {}).get("gift", "present")


## Another time of day, and something from the washing line.
static func _nice_to_try(sim: Sim, out: Array) -> void:
	if not sim.seen("sky"):
		_add(out, "sky", "sky")
	if not sim.seen("dressed"):
		for item: Dictionary in sim.state.home.items:
			var hung := Wardrobe.on_line(sim, int(item.uid)) if Sizes.kind(item.id) == "washing_line" else {}
			if not hung.is_empty():
				_add(out, "wear", "thing", {"thing": Wardrobe.about(hung.values()[0].id).name.to_lower()}, {"uid": int(item.uid)})
				break


static func _seed_words(sim: Sim, id := _next_seed(sim)) -> Dictionary:
	return {"thing": "%s %s" % [sim.content.name_of(id).to_lower(), Cuttings.seed_word(id)], "what": Cuttings.seed_word(id)}


## A seed to suggest: something not growing at home yet, if there is one.
static func _next_seed(sim: Sim) -> String:
	var pond: bool = sim.state.home.items.any(func(i: Dictionary) -> bool: return i.id == Groundwork.WATER)
	var seeds: Array = sim.state.bag.seeds.keys().filter(func(id: String) -> bool: return pond or id not in Cuttings.IN_WATER)
	for id: String in seeds:
		if not _grows_here(sim, id):
			return id
	return "" if seeds.is_empty() else seeds[0]


## A seed in the satchel that something waits for: an animal they have met, a favour they were asked, or a part of the game or a
## pattern that needs only this grown. "" if there is none. Any other seed stays quietly in the satchel, because the garden is
## theirs to fill. What is planted already counts, or the same would be asked for again while it grows.
static func seed_for_something(sim: Sim) -> String:
	var pond: bool = sim.state.home.items.any(func(i: Dictionary) -> bool: return i.id == Groundwork.WATER)
	var seeds: Array = sim.state.bag.seeds.keys().filter(func(id: String) -> bool:
		return int(sim.state.bag.seeds[id]) > 0 and sim.content.plants.has(id) and (pond or id not in Cuttings.IN_WATER))
	if seeds.is_empty():
		return ""
	for animal: String in MET_AT:
		if not sim.content.creatures.has(animal) or not met(sim, animal) or not _is_known(sim, animal) or sim.creature_step(animal) != "" or sim.needs_met(animal):
			continue
		for want: Dictionary in sim.content.creatures[animal].needs:
			if how_many(sim, want) < int(want.count):
				for id: String in seeds:
					if Names.fits(sim.content, id, want):
						return id
	for wants: Array in _waiting_for_a_plant(sim):
		var left := wants.filter(func(w: Dictionary) -> bool: return not Deeds.holds(sim, w))
		if left.size() != 1 or not left[0].has("grown"):  # Something else has to happen as well, so this can wait.
			continue
		for id: String in seeds:
			if _brings_nearer(sim, id, left[0]):
				return id
	return ""


## What a favour they were asked, a part of the game and every pattern still to come wait for.
static func _waiting_for_a_plant(sim: Sim) -> Array:
	var out: Array = Favours.open_ids(sim).map(func(id: String) -> Array: return Favours.all()[id].get("want", []))
	for part: String in Unfold.PARTS:
		if not Unfold.knows(sim, part):
			out.append(Unfold.PARTS[part].after)
	var all := Patterns.all(sim)
	for id: String in all:
		if not Patterns.knows(sim, id):
			out.append(all[id])
	return out.filter(func(wants: Array) -> bool: return wants.any(func(w: Dictionary) -> bool: return w.has("grown")))


## Whether this plant, once grown, is one more of what is asked for, and enough aren't growing yet.
static func _brings_nearer(sim: Sim, id: String, want: Dictionary) -> bool:
	var which: Variant = want.grown
	var suits := func(p: String) -> bool: return which is String and which in ["any", p] or which is Array and p in which or which is int or which is float
	if not suits.call(id) or _grows_here(sim, id) or Deeds.holds(sim, {"grown": id}):
		return false
	var coming := {}
	for plant: Dictionary in sim.state.home.plants:
		if suits.call(plant.id) and not sim.is_grown(plant) and not Deeds.holds(sim, {"grown": plant.id}):
			coming[plant.id] = true
	return Deeds.count(sim, want) + coming.size() < Deeds.need(want)


static func _grows_here(sim: Sim, id: String) -> bool:
	return sim.state.home.plants.any(func(p: Dictionary) -> bool: return p.id == id)


## The idea that leads to something kept in this house (Rooms.house_with): `inside` while the house stands in the garden, and
## "house_back" while it is in the satchel with all that is in it. `out` if there is no such house.
static func leads_to(house: Dictionary, inside: String, out: String) -> String:
	return out if house.is_empty() else inside if house.has("uid") else "house_back"


## The same as an idea. Returns whether there is such a house.
static func _behind_a_door(sim: Sim, out: Array, thing: String, inside: String, words: Dictionary) -> bool:
	var house := Rooms.house_with(sim, thing)
	if house.has("uid"):
		_add(out, inside, "thing", words, {"uid": int(house.uid)})
	elif not house.is_empty():
		_add(out, "house_back", "satchel", words.merged({"house": house.id}), {"show": house.id})
	return not house.is_empty()


## The old doorstep, and the sock that wants hanging up or has company.
static func _finds_at_home(sim: Sim, out: Array) -> void:
	if "terrace_3" in sim.state.home.terraces and "s_doorway" not in sim.state.secrets:
		_add(out, "doorstep", "doorstep")
	var sock: String = Tales.of(sim).sock
	if sock == "held" or sock == "hung" and Tales.socks_at_home(sim) == 2:
		var line := Tales.line_of(sim)
		if not line.is_empty():
			_add(out, "sock" if sock == "held" else "pair", "thing", {}, {"uid": int(line.uid)})
		elif not _behind_a_door(sim, out, "washing_line", "sock_inside", {"thing": "washing line"}) and Sizes.stored(sim, "washing_line") != "":
			_add(out, "sock_line", "satchel", {}, {"show": Sizes.stored(sim, "washing_line")})
	if wants_corner(sim):
		_add(out, "crab_corner", "satchel", {"count": sim.crabs.out().size()}, {"show": Crabs.NOOK})


## Two small crabs or more are about the garden, and their nook is still in the satchel.
static func wants_corner(sim: Sim) -> bool:
	return sim.stored_count(Crabs.NOOK) > 0 and sim.crabs.out().size() >= 2 and not Rooms.is_inside(sim)


# --- Any other time ---------------------------------------------------------------------------------------------------


static func _at_home(sim: Sim, now: float, out: Array) -> void:
	var place: String = sim.state.crab.place
	var walking := sim.is_walking()
	if Carry.wants(sim) and not Rooms.is_inside(sim) and not Carry.place(sim).is_empty():
		var by := Carry.place(sim)
		_add(out, "take_along", "thing", {"where": "storehouse" if by.id == Carry.STORE else "pile", "what": _packed_for(sim)}, {"uid": by.uid})
	if Carry.is_heavy(sim) and not Rooms.is_inside(sim) and not Carry.place(sim).is_empty():
		var to := Carry.place(sim)
		_add(out, "put_down", "thing", {"where": "storehouse" if to.id == Carry.STORE else "pile"}, {"uid": to.uid})
	if not walking and sim.seen("shore"):
		var here: Dictionary = sim.state.places.get(place, {})
		if Tides.waiting(sim, "find") != "":
			_add(out, "tide_home", "beach")
		if SeaFinds.is_ashore(sim) and SeaFinds.whole(sim) < SeaFinds.GUIDED:
			_add(out, "lump_home", "beach")
		if Berg.is_near(sim) and sim.state.berg.taken.is_empty():
			_add(out, "berg", "beach")
		if here.is_empty() or int(here.get("visits", 0)) == 0:
			_add(out, "new_beach", "beach", {"place": sim.content.place_in(place)})
		elif sim.content.inland_of(place) != "" and not sim.been_to(sim.content.inland_of(place)):
			match sim.content.inland_of(place):
				"dunes":
					if sim.seen("made"):
						_add(out, "dunes_home", "beach")
				"burrows":  # A door in a hill is found by whoever goes up there, until somebody has spoken of it.
					if sim.seen("made") and Named.is_told(sim, "doris", "wants"):
						_add(out, "burrows_home", "beach")
				_:
					_add(out, "pool_home", "beach")
		if place == "river_mouth" and sim.seen("made") and sim.content.secrets.has("s_hook") and "s_hook" not in sim.state.secrets and int(here.get("visits", 0)) > (0 if sim.seen("hook") else 1):
			_add(out, "hook", "hook")
	if SeaFinds.in_bag(sim) and SeaFinds.whole(sim) < SeaFinds.GUIDED:
		_lump(sim, out)
	if not sim.crabs.mine().is_empty() and not sim.seen("crab_book"):  # Once somebody small lives here, there is a book they are in.
		_add(out, "book", "satchel")
	_kin(sim, out)
	_family(sim, out)
	var seed := seed_for_something(sim) if sim.seen("planted") else ""
	if seed != "":
		_add(out, "plant", "satchel", _seed_words(sim, seed), {"show": seed, "names": Names.called(sim.content, seed)})
	var fresh := next_to_make(sim) if sim.seen("made") else ""
	var wanted := fresh in wanted_things(sim)
	if wanted:
		_add(out, "make_for", "satchel", {"thing": sim.content.some_of(fresh), "who": sim.content.name_of(_who_wants(sim, fresh)).to_lower(),
			"one": "another" if sim.state.home.items.any(func(i: Dictionary) -> bool: return i.id == fresh) else "one"},
			{"show": fresh, "names": Names.called(sim.content, fresh).merged(Names.called(sim.content, _who_wants(sim, fresh)))})
	if not walking and sim.seen("nudged") and not sim.is_standing(now):
		var ask: Array = sim.can_go()
		var fresh_place: Array = ask.filter(func(p: String) -> bool: return not sim.state.places.has(p) and p != Bay.PLACE)  # That one has a quest of its own.
		var half_seen: Array = ask.filter(func(p: String) -> bool: return unfinished(sim, p))
		if not fresh_place.is_empty():
			_add(out, "see", "face", {"place": sim.content.place_in(fresh_place[0])}, {"to": fresh_place[0]})
		elif not half_seen.is_empty() and sim.seen("made") and not unfinished(sim, place):
			_add(out, "see_again", "face", {"place": sim.content.place_in(half_seen[0])}, {"to": half_seen[0]})
	if not walking and sim.seen("shore") and sim.seen("made") and unfinished(sim, place):  # What somebody here has begun comes before more to make or gather.
		_add(out, "story_here", "beach", {"place": sim.content.place_in(place)})
	if sim.seen("made"):
		_nice_to_try(sim, out)
		_things_to_try(sim, out)
		var larger := Carry.offer(sim)
		if larger != "" and Carry.needs(sim, larger).is_empty() and not Rooms.is_inside(sim) and not Carry.place(sim).is_empty():
			var at := Carry.place(sim)
			_add(out, "pack", "thing", {"what": sim.content.said.yard["pack_" + larger].to_lower(), "where": "storehouse" if at.id == Carry.STORE else "pile"}, {"uid": at.uid})
	if not walking and sim.seen("shore"):
		var here: Dictionary = sim.state.places.get(place, {})
		if int(here.get("visits", 0)) > 0 and (here.spots.size() - left_lying(sim, place) < enough(sim, place) or now >= float(here.refills_utc)):
			_add(out, "beach", "beach", {"place": sim.content.place_in(place)})
	if sim.seen("picked"):
		_garden(sim, now, out)


## The lump in the satchel, over to a workbench: in the garden, in a house, or still to be put out.
static func _lump(sim: Sim, out: Array) -> void:
	var it := SeaFinds.lump(sim)
	for item: Dictionary in sim.state.home.items:
		if item.id == SeaFinds.BENCH:
			_add(out, "lump_mend" if SeaFinds.is_clean(it) else "lump_clean", "thing", {"thing": str(SeaFinds.all()[it.id].name).to_lower()}, {"uid": int(item.uid)})
			return
	if not _behind_a_door(sim, out, SeaFinds.BENCH, "lump_inside", {"thing": sim.content.name_of(SeaFinds.BENCH).to_lower()}):
		_add(out, "lump_bench", "satchel", {}, {"show": SeaFinds.BENCH})


const KIN := {"meet": "kin_meet", "bowl": "kin_bowl", "nest": "kin_nest", "water": "kin_water", "food": "kin_food", "stroke": "kin_stroke"}  ## By what it wishes for.


## What somebody who lives here would like (core/kin.gd), one thing at a time: to be met, a bowl made on a wheel, a nest, or what
## it asks for today.
static func _kin(sim: Sim, out: Array) -> void:
	for c: Dictionary in Kin.about(sim):
		var wish := Kin.wish(sim, c)
		if wish in ["", "name"]:  # It is asked for its name as soon as it has had a drink.
			continue
		if not Kin.HOUSE.has(wish):
			_add(out, KIN[wish], "kin", {"name": Kin.called(c)})
			return
		if Kin.stands(sim, wish):
			continue
		var made: String = Kin.HOUSE[wish]
		var wheels: Array = sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == Kin.WHEEL)
		if sim.stored_count(made) > 0:
			_add(out, "kin_put", "satchel", {"name": Kin.called(c), "thing": wish}, {"show": made})
		elif not Kin.upstairs(sim, made).is_empty():
			_add(out, "kin_down", "thing", {"name": Kin.called(c), "thing": wish}, {"uid": int(Kin.upstairs(sim, made).uid)})
		elif _behind_a_door(sim, out, made, "kin_inside", {"name": Kin.called(c), "thing": wish}):
			pass
		elif not wheels.is_empty():
			_add(out, KIN[wish], "thing", {"name": Kin.called(c)}, {"uid": int(wheels[0].uid)})
		elif _behind_a_door(sim, out, Kin.WHEEL, "kin_wheel_in", {"name": Kin.called(c), "thing": wish}):
			pass
		elif sim.stored_count(Kin.WHEEL) > 0 or sim.can_make(Kin.WHEEL):
			_add(out, "kin_wheel", "satchel", {"name": Kin.called(c)}, {"show": Kin.WHEEL})
		elif sim.seen("shore") and not sim.is_walking():
			var has: Array = Kin.wheel_parts(sim)
			_add(out, "kin_stuff", "beach", {"name": Kin.called(c)}, {"have": has[0], "need": has[1]})
		return


## Somebody who would have young if there were a nest for them, and an egg that wants a warm hand today, or its nest back.
static func _family(sim: Sim, out: Array) -> void:
	var egg := Young.egg(sim)
	var nest := Young.nest(sim)
	var parent := Young.parent(sim) if egg.is_empty() else Kin.by_uid(sim, int(egg.parent))
	if parent.is_empty():
		return
	if not egg.is_empty() and not nest.is_empty():
		if not egg.done:
			_add(out, "young_warm", "thing", {"name": Kin.called(parent)}, {"uid": int(nest.uid), "have": int(egg.days), "need": Young.HATCHES})
		return
	if Young.has_nest(sim):  # Also one that waits for them out in the garden.
		return
	if sim.stored_count(Kin.HOUSE.nest) > 0:
		_add(out, "young_put" if egg.is_empty() else "young_back", "satchel", {"name": Kin.called(parent)}, {"show": Kin.HOUSE.nest})
		return
	if not egg.is_empty() and _behind_a_door(sim, out, Kin.HOUSE.nest, "kin_inside", {"name": Kin.called(parent), "thing": "nest"}):
		return
	if not Kin.upstairs(sim, Kin.HOUSE.nest).is_empty():
		_add(out, "kin_down", "thing", {"name": Kin.called(parent), "thing": "nest"}, {"uid": int(Kin.upstairs(sim, Kin.HOUSE.nest).uid)})
		return
	for item: Dictionary in sim.state.home.items:
		if item.id == Kin.WHEEL:
			_add(out, "young_nest", "thing", {"name": Kin.called(parent)}, {"uid": int(item.uid)})
			return
	if _behind_a_door(sim, out, Kin.WHEEL, "kin_wheel_in", {"name": Kin.called(parent), "thing": "nest"}):
		return
	if sim.stored_count(Kin.WHEEL) > 0:  # Packed away to make room.
		_add(out, "young_wheel", "satchel", {"name": Kin.called(parent)}, {"show": Kin.WHEEL})


## Whether picking still has to be shown. Whoever has picked once knows they can, and whoever has left their flowers alone
## for some visits likes them where they are. After that nothing in the game asks for it.
static func shows_picking(sim: Sim) -> bool:
	return not sim.seen("picked") and int(sim.state.visit.number) <= GIVE_FOR


## What could do with water, and until it is known, what can be picked. Once that is familiar this comes after anything new,
## and the whole garden is one idea, so that a garden that grows never turns into a list of chores.
static func _garden(sim: Sim, now: float, out: Array) -> void:
	for what: String in ["pick", "water"] if shows_picking(sim) else ["water"]:
		var ready: Array = sim.state.home.plants.filter(func(p: Dictionary) -> bool:
			return sim.content.plants.has(p.id) and (sim.has_gift(p, now) if what == "pick" else sim.can_care(p)))
		if not ready.is_empty():
			var some := what == "water" and ready.size() > 1 and sim.seen("picked")
			_add(out, what + "_some" if some else what, "thing", {} if some else {"thing": sim.content.name_of(ready[0].id).to_lower(), "gift": sim.content.plants[ready[0].id].get("gift", "")}, {"uid": int(ready[0].uid), "names": {} if some else Names.called(sim.content, ready[0].id)})


## Sewing, cooking and eating, each until it has been done once and only when there is something to do it with.
static func _things_to_try(sim: Sim, out: Array) -> void:
	var placed := {}
	for item: Dictionary in sim.state.home.items:
		placed[item.id] = int(item.uid)
	if not sim.seen("sewed") and int(sim.state.bag.materials.get("fibre", 0)) >= 2:
		if placed.has("sewing_basket"):
			_add(out, "sew", "thing", {}, {"uid": placed.sewing_basket})
		elif sim.stored_count("sewing_basket") > 0:
			_add(out, "basket", "satchel", {}, {"show": "sewing_basket"})
	if sim.stored_count(Fleece.BASKET) > 0 and Knitted.total(Knitted.kept(sim)) == 0:  # There was no room to set it down.
		_add(out, "wool", "satchel", {}, {"show": Fleece.BASKET})
	if placed.has("fire_ring") and not sim.seen("cooked") and not Kitchen.larder(sim).is_empty():
		_add(out, "cook", "thing", {}, {"uid": placed.fire_ring})
	_at_the_bench(sim, placed, out)
	_side_by_side(sim, out)
	if placed.has("fire_ring") and sim.seen("cooked") and sim.seen("ate") and (sim.state.kitchen.recipes_utc.size() < DISHES or int(sim.state.visit.number) % 4 == 0):
		var mix := Kitchen.untried(sim)
		if not mix.is_empty():
			_add(out, "cook_new", "thing", {"thing": Content.listed(mix.map(func(id: String) -> String: return Kitchen.word_for(sim.content, id)))}, {"uid": placed.fire_ring})
	if sim.seen("cooked") and not sim.seen("ate") and not sim.state.kitchen.dishes.is_empty():
		_add(out, "eat", "satchel")
	var fresh := Patterns.fresh(sim).filter(func(id: String) -> bool: return sim.content.objects.has(id))
	if not fresh.is_empty() and sim.seen("made"):
		_add(out, "pattern", "satchel", {"thing": sim.content.name_of(fresh[0]).to_lower(), "some": sim.content.some_of(fresh[0]), "idea": sim.content.objects[fresh[0]].get("idea", "")}, {"show": fresh[0]})
	# One thing they have made and never tried.
	for id: String in placed:
		if sim.content.objects.get(id, {}).has("try") and not sim.seen("used:" + id) and not (id == "feeder" and Rooms.is_inside(sim)):
			_add(out, "use_" + id, "thing", {}, {"uid": placed[id]})
			break


const DISHES := 8  ## By then they know that anything may go in the pot, and it is only said now and then.


## Something the bench could make right now that somebody is waiting for. What nobody has asked for only has its daisy in the tray.
static func _at_the_bench(sim: Sim, placed: Dictionary, out: Array) -> void:
	if not placed.has("workbench"):
		return
	for job: String in Workshop.jobs(sim):
		for of: String in Workshop.materials(sim, job):
			var id := Workshop.thing_of(job, of)
			var who := _would_do_for(sim, id)
			if who != "" and Workshop.has_enough(sim, job, of) and not placed.has(id) and sim.stored_count(id) == 0:
				_add(out, "bench", "thing", {"thing": sim.content.some_of(id), "who": sim.content.name_of(who).to_lower()}, {"uid": placed.workbench, "job": job, "of": of, "names": Names.called(sim.content, id)})
				return


## Two flowers they have both grown, which would make a third if they stood together. One pair at a time: once two stand side
## by side nothing is asked until their flower has been grown.
static func _side_by_side(sim: Sim, out: Array) -> void:
	if Crosses.under_way(sim):
		return
	var id := Crosses.next(sim)
	var two: Array = Crosses.ALL[id].of if id != "" else []
	for plant: Dictionary in sim.state.home.plants:
		if plant.id in two:
			_add(out, "cross", "thing", {"one": sim.content.name_of(two[0]).to_lower(), "other": sim.content.name_of(two[1]).to_lower()}, {"uid": int(plant.uid),
				"names": Names.called(sim.content, two[0]).merged(Names.called(sim.content, two[1]))})
			return


## Something they could make now and never have. What an animal is waiting for comes first.
static func next_to_make(sim: Sim) -> String:
	for id: String in wanted_things(sim):
		if sim.can_make(id):
			return id
	var had := {}
	for thing: Dictionary in Rooms.items(sim) + sim.state.bag.stored_items:
		had[thing.id] = true
	# Only as many are looked at as it takes, because this is asked twice a second.
	var new_here := func(id: String) -> bool: return not had.has(id) and sim.can_make(id)
	for use: String in ["water", "fire", "rest", "table"]:  # Things that do something come before fences and paths.
		for id: String in sim.content.objects:
			if use in sim.content.objects[id].tags and new_here.call(id):
				return id
	for id: String in sim.content.objects:
		if new_here.call(id):
			return id
	return ""


## Where each animal is first met, so nobody hears about one they have never seen.
const MET_AT := {"tree_frog": "river_mouth", "hawk_moths": "river_mouth", "water_dragon": "green_pool", "flying_fox": "green_pool", "penguin": "sounding_caves",
	"gull": "washing_cove", "honeyeater": "grass_shoulder"}


static func met(sim: Sim, id: String) -> bool:
	return sim.been_to(MET_AT.get(id, "")) or id == "tree_frog" and sim.seen("nudged") or id == "hawk_moths" and sim.state.places.has("river_mouth")


## What to make for the animals already met that have not come yet, one thing of each kind that is missing.
static func wanted_things(sim: Sim, only := "") -> Array:
	var out := []
	for id: String in ([only] if only != "" else MET_AT.keys()):
		if not sim.content.creatures.has(id) or not met(sim, id) or sim.creature_step(id) != "" or sim.needs_met(id):
			continue
		for want: Dictionary in sim.content.creatures[id].needs:
			if not want.has("tag") or sim.content.plants.values().any(func(p: Dictionary) -> bool: return want.tag in p.tags):
				continue
			var have: int = sim.state.home.items.filter(func(i: Dictionary) -> bool: return want.tag in sim.content.objects.get(i.id, {}).get("tags", [])).size()
			for thing: String in sim.content.objects:
				if want.tag in sim.content.objects[thing].tags:
					if have + sim.stored_count(thing) < int(want.count):
						out.append(thing)
					break
	return out


## Which material has run out for something this animal wants, or "" if there is enough, or it wants only plants.
static func short_for(sim: Sim, id: String) -> String:
	for thing: String in (wanted_things(sim, id) if MET_AT.has(id) else []):
		var cost := Either.price(sim, thing)
		for kind: String in cost:
			if int(sim.state.bag.materials.get(kind, 0)) < int(cost[kind]):
				return kind
	return ""


## The first animal they have met that still lacks something of the kind this is, such as any lamp, or "".
static func _would_do_for(sim: Sim, thing: String) -> String:
	for id: String in MET_AT:
		if not sim.content.creatures.has(id) or not met(sim, id) or sim.creature_step(id) != "" or sim.needs_met(id):
			continue
		for want: Dictionary in sim.content.creatures[id].needs:
			if want.has("tag") and want.tag in sim.content.objects.get(thing, {}).get("tags", []) and Rooms.garden(sim).items.filter(func(i: Dictionary) -> bool: return want.tag in sim.content.objects.get(i.id, {}).get("tags", [])).size() < int(want.count):
				return id
	return ""


## The first animal that is waiting for this thing.
static func _who_wants(sim: Sim, thing: String) -> String:
	for id: String in MET_AT:
		if thing in wanted_things(sim, id):
			return id
	return ""


static func _later(sim: Sim, now: float, out: Array) -> void:
	for id: String in MET_AT:
		if sim.creature_step(id) == "" and not sim.needs_met(id) and met(sim, id):
			var got := creature_parts(sim, id)
			if got[0] < got[1]:  # Or it is all here and still growing.
				_add(out, id, "player", {}, {"have": got[0], "need": got[1]})
	# Somebody has outgrown their shell, and there is a bigger one in the satchel.
	if sim.state.bag.stored_items.any(func(i: Dictionary) -> bool: return i.id in Crabs.SHELLS):
		for c: Dictionary in sim.crabs.out():
			if sim.crabs.wants_shell(c) and int(c.for_uid) < 0:
				_add(out, "big_shell", "satchel", {"thing": sim.crabs.name_of(c)})
				break
	if sim.stored_count(Cups.DRESSER) > 0 and not sim.seen("dresser"):
		_add(out, "dresser", "satchel", {}, {"show": Cups.DRESSER})
	if sim.seen("made") and OldCrust.is_loose(sim, OldCrust.next(sim)):
		_add(out, "crust", "crust", {"where": sim.content.terraces[OldCrust.next(sim)].where}, {"level": OldCrust.next(sim)})
	elif Ledge.is_budding(sim.state) and not Ledge.sides(sim).is_empty():
		_add(out, "new_shell", "crust", {}, {"level": Ledge.sides(sim)[0]})
	if sim.seen("made") and not sim.seen("postcard") and sim.things_placed() >= 8:
		_add(out, "postcard", "satchel")
	if not sim.seen("friends_page") and (Friends.on() or Visits.on() and Visits.pals(sim).is_empty()) and sim.things_placed() >= 10 and int(sim.state.friends.visits) + int(sim.state.friends.hosted) == 0:
		_add(out, "friends", "satchel")
	if sim.seen("made") and not sim.seen("lifted"):
		_add(out, "lift", "player")
	if sim.seen("made") and not sim.seen("dug"):
		var plant := _in_the_way(sim, now)
		if not plant.is_empty():
			_add(out, "dig", "thing", {}, {"uid": int(plant.uid)})
	if Groundwork.is_known(sim) and not sim.seen("ground_drawn"):
		_add(out, "build", "build")
	elif Groundwork.is_known(sim) and not sim.seen("house_drawn") and sim.things_placed() >= 9:
		_add(out, "room", "build")
	var room := more_room(sim)
	if room.get("need", 0) > 0 and sim.seen("made"):
		_add(out, room.id, "player", room, {"have": room.have, "need": room.need, "where": room.where})
	var next := next_event(sim, now)
	if not next.is_empty():
		_add(out, "wait", "player", next, {"names": Names.called(sim.content, next.id)})
	_add(out, "rest", "player")


const LEAFY := 10  ## Plants, and
const TIGHT := 6  ## free tiles, from which plants are taking up the garden.


## Where plants are taking up the garden: one of them that wants nothing just now, so that a touch offers to dig it up.
static func _in_the_way(sim: Sim, now: float) -> Dictionary:
	if sim.state.home.plants.size() < LEAFY or Land.free_tiles(sim) > TIGHT:
		return {}
	for plant: Dictionary in sim.state.home.plants:
		if sim.content.plants.has(plant.id) and not sim.has_gift(plant, now) and not sim.can_care(plant):
			return plant
	return {}


## What more room at home still takes: {id, have, need, where}, or nothing while it is there to be had, or there is no more.
## `have` and `need` are beaches. New shell may be on any side, so that says no `where`. Once enough beaches have been seen
## it only wants the crab to walk again, and `need` is 0.
static func more_room(sim: Sim) -> Dictionary:
	if Growths.on():
		return {"id": "growth", "have": 0, "need": 0, "where": ""} if Growths.waits_for(sim) >= 0 else {}
	var crust := OldCrust.next(sim)
	if crust != "":
		var got := OldCrust.parts(sim, crust)
		return {} if got[0] >= got[1] else {"id": "terrace", "have": got[0], "need": got[1], "where": sim.content.terraces[crust].where}
	if Ledge.at(sim.state) != "" or Ledge.is_budding(sim.state) or Ledge.about(sim).is_empty():
		return {}
	var parts := OldCrust.beaches(sim, Ledge.about(sim).after)
	if parts[0] >= parts[1]:
		return {"id": "shell_walk", "have": 0, "need": 0, "where": ""}
	return {"id": "more_shell", "have": parts[0], "need": parts[1], "where": ""}


## With the story on: what the next ground waits for, in Nipper's words. Only the question that is open already is named.
static func says_of_room(sim: Sim, words: Dictionary) -> String:
	var crab: String = sim.state.crab.name if sim.state.crab.name != "" else "The giant crab"
	var it := Story.about(Growths.waits_for(sim)) if Growths.waits_for(sim) == Story.part(sim) else {}
	return words.growth["first" if not it.is_empty() else "later"].format({"crab": crab, "question": it.get("question", "")})


## How much of what an animal wants is already here: [have, need].
static func creature_parts(sim: Sim, id: String) -> Array:
	var have := 0
	var need := 0
	for want: Dictionary in sim.content.creatures[id].needs:
		have += mini(how_many(sim, want), int(want.count))
		need += int(want.count)
	return [have, need]


## How many things and plants at home are of the kind an animal wants.
static func how_many(sim: Sim, want: Dictionary) -> int:
	var good := sim.content.that_suit(want)
	return (Rooms.garden(sim).items + Rooms.garden(sim).plants).filter(func(thing: Dictionary) -> bool: return good.has(thing.id)).size()


## The next thing that will happen by itself, so there is something to look forward to.
static func next_event(sim: Sim, now: float) -> Dictionary:
	var best := {}
	var soonest := INF
	for plant: Dictionary in sim.state.home.plants:
		if not sim.content.plants.has(plant.id):
			continue
		var at: Variant = plant.gift_ready_utc if sim.is_grown(plant) else plant.stage_ready_utc
		if at != null and at > now and at < soonest:
			soonest = at
			best = {"id": plant.id, "thing": sim.content.name_of(plant.id).to_lower(), "when": in_words((at - now) / 3600.0, GameClock.hour_of(now))}
	return best


## When something will have happened, the way people say it. `hour` is what the clock says now. Never a count of hours:
## that is a timer, and nobody should feel they have to be back for it.
static func in_words(hours: float, hour: float) -> String:
	if hours < 0.25:
		return "very soon"
	if hours < 0.75:
		return "in half an hour or so"
	if hours < 1.5:
		return "in an hour or so"
	var at := hour + hours
	if at < 24.0:
		return "later this morning" if at < 12.0 else ("this afternoon" if at < 17.0 else ("this evening" if at < 21.0 else "tonight"))
	if at < 28.0 and hour < 20.0:
		return "tonight"
	if at < 34.0:
		return "by the morning"
	if at < 48.0:
		return "tomorrow"
	return "the day after tomorrow" if at < 72.0 else "in about %d days" % roundi(hours / 24.0)


## How long a meal still does good, loosely.
static func meal_lasts(hours: float, hour: float) -> String:
	if hours < 0.75:
		return "for a little while yet"
	var at := fposmod(hour + hours, 24.0)
	return "until " + ("the morning" if at < 9.0 else "midday" if at < 13.0 else "this afternoon" if at < 17.0 else "this evening" if at < 21.0 else "late tonight")


# --- Remembering and chatting ----------------------------------------------------------------------------------------


## What the player last made and planted before this visit: {made, planted}, each an id or "". Read from the garden
## itself, so it works for homes of any age.
static func last_time(sim: Sim) -> Dictionary:
	var out := {"made": "", "planted": ""}
	var newest := {"made": 0.0, "planted": 0.0}
	for thing: Dictionary in sim.state.home.items + sim.state.home.plants:
		var what := "planted" if thing.has("stage") else "made"
		var at: Variant = thing.get("planted_utc" if what == "planted" else "placed_utc")
		var found: bool = sim.content.objects.get(thing.id, {}).get("found", false)  # Come upon or given, not made.
		if at == null or found or thing.get("memory") == "here_before" or at <= sim.state.created_utc or at < sim.last_came_utc or at >= sim.state.visit.started_utc:
			continue
		if what == "made" and sim.content.objects.get(thing.id, {"found": true}).get("found", false):  # Come upon, or given.
			continue
		if what == "made" and sim.content.objects.get(thing.id, {}).get("found", false):  # Left on the doorstep, or picked up somewhere.
			continue
		if at > newest[what]:
			newest[what] = at
			out[what] = thing.id
	# Only things from the same sitting belong in one sentence.
	if out.made != "" and out.planted != "" and absf(newest.made - newest.planted) > 4.0 * 3600.0:
		out["made" if newest.made < newest.planted else "planted"] = ""
	return out


## Small true things to mention when all is quiet: what is still to do, and what to look forward to. {id, words}.
static func chat(sim: Sim, now: float) -> Array:
	var out := []
	if not sim.seen("made"):
		return out
	if sim.been_to("river_mouth") and not sim.been_to("green_pool"):
		out.append({"id": "pool", "words": {}})
	elif sim.creature_step("tree_frog") == "settled" and not sim.state.wonders.has("rising_rain"):
		out.append({"id": "rain", "words": {}})
	for id: String in MET_AT:
		if sim.creature_step(id) == "" and not sim.needs_met(id) and (id in ["tree_frog", "hawk_moths"] or met(sim, id)):
			var got := creature_parts(sim, id)
			if got[0] > 0 and got[0] < got[1]:  # Or it is all here and still growing.
				out.append({"id": id, "words": {"have": got[0], "need": got[1]}})
	var room := more_room(sim)
	if room.get("need", 0) > 0:
		out.append({"id": room.id, "words": room})
	for c: Dictionary in sim.crabs.out():
		if sim.crabs.wants_shell(c) and int(c.for_uid) < 0:
			out.append({"id": "outgrown", "words": {"thing": sim.crabs.name_of(c)}})
			break
	if not sim.state.bag.gifts.is_empty() and (int(sim.state.crab.gifts) > 0 or int(sim.state.visit.number) > GIVE_FOR):
		out.append({"id": "gift", "words": {"gift": _picked(sim)}})
	var next := next_event(sim, now)
	if not next.is_empty():
		out.append({"id": "next", "words": next})
	for to: String in sim.content.neighbours(sim.state.crab.place):
		if not sim.state.places.has(to) and to != sim.state.crab.get("next_place"):
			out.append({"id": "unseen", "words": {"place": sim.content.place_in(to)}})
			break
	for item: Dictionary in sim.state.home.items:
		if item.get("memory") == null and item.get("placed_at") != null and item.placed_at != sim.state.crab.place:
			out.append({"id": "made_at", "words": {"thing": sim.content.name_of(item.id).to_lower(), "place": sim.content.place_in(item.placed_at)}})
			break
	return out
