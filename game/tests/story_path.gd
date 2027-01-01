extends RefCounted
## Goes along the main path of the story by its rules alone, for tests: somebody who talks to nobody but the people of a part, and does
## what they ask. StoryPath.at_part(content, 3) is a home that has just begun part 3, with all before it done.

const DAY := 86400.0


## A home in which part `which` has only just begun. Switch the story on first. Its state is sim.state.
static func at_part(content: Content, which: int) -> Sim:
	var sim := Sim.new(content, 7)
	sim.start_new(GameClock.time() - 30.0 * DAY)
	go(sim, which, func(_now: float) -> void: pass)
	return sim


## On until part `which` begins, or to the end with Story.LAST + 1. Returns when that was. `looks` is called each time there should be something to do.
static func go(sim: Sim, which: int, looks: Callable) -> float:
	var now := float(sim.state.last_seen_utc)
	sim.state.choices.merge({"c_lamp": "light", "c_boat": "leave"})
	var idle := 0
	for turn in 600:
		now += 120.0
		for happens: String in ["story:waved", "story:pocket", "story:towels_stop"] + (["story:round_long_sand", "story:round_grass_shoulder", "story:round_washing_cove"] if Favours.is_told(sim, "m_olive_bag") else []) + (["pool_low", "bath"] if StoryJobs.is_done(sim, "towels_in") else []) + (["story:lifted"] if sim.seen("story:lifts_pim") else []):
			sim.mark_seen(happens)
		sim.state.last_seen_utc = now
		Story.step(sim, now)
		if Story.is_over(sim) or Story.part(sim) >= which:
			break
		if not Story.is_resting(sim):
			looks.call(now)
		if does_something(sim, now):
			idle = 0
			continue
		idle += 1
		if idle > 3:  # The longest anybody's own words need: a leg that heals.
			break
		now += DAY  # A night, which sleeping brings.
	return now


static func does_something(sim: Sim, now: float) -> bool:
	if Story.is_resting(sim):
		return true
	var it := Story.about(Story.part(sim))
	for job: Dictionary in StoryJobs.open(sim):
		for what: String in job.get("takes", {}):  # Everything for it is to be had.
			match what.get_slice(":", 0):
				"gift":
					sim.state.bag.gifts[what.get_slice(":", 1)] = 9
				"fruit":
					sim.state.bag.gifts.coconut = 9
				"wear":
					Wardrobe._add(sim, what.get_slice(":", 1), now)
				"dish":
					sim.state.kitchen.dishes[what.get_slice(":", 1) if ":" in what else "broth"] = 9
				"thing":
					sim.state.bag.stored_items.append({"id": what.get_slice(":", 1), "from_place": "", "skin": null})
				_:
					sim.state.bag.materials[what] = 40
		for want: Dictionary in job.get("needs", []):  # So is what it is done with.
			if want.has("built") and not Deeds.holds(sim, want):
				sim.state.home.items.append({"uid": 91000, "id": want.built, "x": 90, "y": 90, "built": want.n, "placed_utc": now})
				return true
		if job.id == "tow":  # The page of the shells in the bay (play/bank_shells.gd).
			sim.mark_seen("story:towed")
			return true
		if job.get("runs", "") == "at_the_shell":  # Its own page does the rest (play/new_shell.gd).
			sim.mark_seen("shell_looked" if job.id == "look_on" else "shell_moved")
			return true
		if StoryJobs.is_ready(sim, job) and not StoryJobs.do(sim, job.id, (StoryJobs.left_in(sim, job) + [-1])[0], now).is_empty():
			return true
	if "s_teapot" not in sim.state.secrets and Story.part(sim) == 1:
		sim.state.secrets.append("s_teapot")
		return true
	if it.has("room") and not sim.seen(it.room):
		sim.mark_seen(it.room)
		return true
	for who: String in it.get("people", []):
		if Named.all().has(who):
			var next := Named.ready(sim, who, now)
			if not next.is_empty():
				Named.tell(sim, who, now, next.choice.options[0].id if next.has("choice") else "", next)
				return true
			for want: Dictionary in Named.chapters(who).filter(func(c: Dictionary) -> bool: return not Named.is_told(sim, who, c.id) and not c.get("aside", false)).slice(0, 1).map(func(c: Dictionary) -> Array: return c.get("after", [])).reduce(func(a: Array, b: Array) -> Array: return a + b, []):
				if want.has("been") and not Deeds.holds(sim, want):
					sim.state.places[want.been] = {"spots": [], "visits": 1, "refills_utc": 0.0}
					return true
				if want.has("did") and not Deeds.holds(sim, want):
					var kept: Dictionary = Named.of(sim).get_or_add(want.did.get_slice(":", 0), Named.NEW.duplicate(true))
					kept.did.get_or_add(want.did.get_slice(":", 1), []).append(now)
					return true
		else:
			if int(sim.state.people.get(who, {}).get("talks", 0)) < 5:
				sim.state.people[who] = {"talks": 5}
				return true
			for id: String in Folk.moments().keys() + Folk.rides().keys():
				var m: Dictionary = Folk.moments().get(id, Folk.rides().get(id, {}))
				if m.who == who and not Favours.is_told(sim, id) and (id in Story._data.waits or id == "r_bartle") and Deeds.met(sim, m.get("after", [])):
					Favours.of(sim).told[id] = now
					return true
	if Story.part(sim) == Story.LAST:
		for who: String in ["pim"]:  # Somebody of another part who has the next of it to tell.
			var next := Named.ready(sim, who, now)
			if not next.is_empty() and not next.get("aside", false):
				Named.tell(sim, who, now, next.choice.options[0].id if next.has("choice") else "", next)
				return true
		for id: String in Story._data.waits:
			var m: Dictionary = Folk.moments().get(id, Folk.rides().get(id, {}))
			if m.is_empty() or Favours.is_told(sim, id) or not Deeds.met(sim, m.get("after", [])):
				continue
			if not Folk.is_known(sim, m.who):
				sim.state.people[m.who] = {"talks": 1}
				return true
			if m.has("stays") and not Favours.is_told(sim, m.stays):
				Favours.of(sim).told[m.stays] = now
				return true
			if Deeds.met(sim, m.get("until", [])):
				Favours.of(sim).told[id] = now
				return true
		if Favours.is_told(sim, "m_board") and not sim.seen("story:label"):
			sim.mark_seen("story:label")
			return true
	if Named.is_told(sim, "marram", "room") and not sim.seen("story:bowl"):
		sim.mark_seen("story:bowl")
		return true
	if Named.did(sim, "walter", "moved") > 0 and not sim.seen("story:seat_tips"):  # The crab has a slope by then, and a bench goes on it.
		sim.mark_seen("story:slope")
		sim.mark_seen("story:seat_tips")
		return true
	if Cove.is_waiting(sim):
		for step: String in ["cupboard_open", "cup_found", "told:cup"]:
			sim.mark_seen(step)
		return true
	return false
