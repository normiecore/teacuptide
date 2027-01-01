extends "res://tests/house_test.gd"
## What only shows after weeks: found by playing for months with tests/months.gd. Draws nothing.

const WEEK := 7.0 * 86400.0


func _init() -> void:
	Story.switch(false)  # The old beginning. With the story: story_hour_test.gd and story_test.gd.


func _initialize() -> void:
	for test: String in ["on_the_way", "clock_back", "plan_after_growing", "passenger", "letters", "last_stair", "turf", "never_gives", "where_they_are", "no_room", "no_friends"]:
		var before := failures
		call("test_" + test)
		print(("ok      " if failures == before else "FAILED  ") + test)
	quit(1 if failures else 0)


func opened(sim: Sim, now: float) -> void:
	sim.resume(SaveFile.decode(SaveFile.encode(sim.state)), now)


## An animal that has been seen settles, even if what it came for is packed away.
func test_on_the_way() -> void:
	var sim := rich()
	sim.state.creatures = {"tree_frog": {"step": "passing", "since_utc": START, "home_uid": null}}
	check(not sim.needs_met("tree_frog"), "nothing it likes is out")
	for day in range(1, 8):
		opened(sim, START + day * 86400.0)
	check(sim.creature_step("tree_frog") == "settled", "it settles all the same: %s" % sim.creature_step("tree_frog"))


func test_clock_back() -> void:
	var sim := rich()
	var id: String = Named.all().keys()[0]
	Named.ensure(sim)
	var one: Dictionary = Named.NEW.duplicate(true)
	one.told["first"] = START + 50.0
	Named.of(sim)[id] = one
	sim.state.cups_utc["any"] = START + 50.0
	sim._event("made", "bench", START + 50.0)
	sim.state.last_seen_utc = START + 100.0
	var now := START - 3.0 * WEEK
	opened(sim, now)
	check(float(Named.of(sim)[id].told.first) <= now, "the next chapter is no further off")
	check(float(sim.state.cups_utc.any) <= now and sim.state.events.all(func(e: Dictionary) -> bool: return e.t <= now), "nothing has happened in the future")


## The plan kept on coming back shows what has grown meanwhile.
func test_plan_after_growing() -> void:
	var sim := rich()
	var taro := grow(sim, "taro", Vector2i(2, 2))
	taro.stage = 0
	taro.stage_ready_utc = START + 3600.0
	sim.state.last_seen_utc = START
	opened(sim, START + 5.0 * WEEK)
	var plant := sim.plant_at(Vector2i(2, 2))
	var kept := Then.parts(sim.state.home_snapshots[-1]).filter(func(p: Array) -> bool: return p[0] == "taro" and p[1] == 2 and p[2] == 2)
	check(int(plant.stage) > 0 and kept.size() == 1 and kept[0][4] == int(plant.stage), "the plan has it as it is now: %s" % [kept])


## Somebody on board isn't carried past where they were going while the player is away for long.
func test_passenger() -> void:
	for seed_value in 12:
		var sim := Sim.new(content, seed_value + 1)
		sim.start_new(START)
		sim.state.visit.number = 9
		Folk.board(sim, "r_fitch")  # Anywhere will do.
		var walks := int(sim.state.crab.walks)
		opened(sim, START + 4.0 * WEEK)
		check(int(sim.state.crab.walks) == walks + 1, "it waits at the first landing: %d" % (int(sim.state.crab.walks) - walks))


## Somebody who comes once a week meets other things from the sea than letters.
func test_letters() -> void:
	var sim := rich()
	sim.state.visit.number = 9
	var got := []
	for week in range(1, 9):
		var now := START + week * WEEK
		opened(sim, now)
		if Tides.waiting(sim) != "":
			got.append(Tides.waiting(sim))
			Tides.meet(sim, now + 10.0)
	check("bottle" in got and got.any(func(id: String) -> bool: return id != "bottle"), "letters and something else: %s" % [got])
	for i in range(1, got.size()):
		check(got[i] != "bottle" or got[i - 1] != "bottle", "never two letters running: %s" % [got])


## Taking up a square never leaves the rest of an upper floor without stairs, where things stand on every other place for them.
func test_last_stair() -> void:
	var sim := rich(990, 990, 990)
	draw(sim, TIMBER, ROOM)
	draw(sim, TIMBER, ROOM.map(House.up))
	for t: Vector2i in ROOM:
		if sim.can_place("log_stool", t, 0):
			put(sim, "log_stool", t)
	var stair: Array = ROOM.map(House.up).filter(func(t: Vector2i) -> bool: return House.is_stair(sim, t))
	check(stair.size() == 1, "there are stairs: %s" % [stair])
	check(Groundwork.change(sim, House.REMOVE, stair[0], START) == "stairs" and not House.plan(sim).stairs.is_empty(), "the square they come up in stays")
	for t: Vector2i in ROOM.map(House.up).filter(func(t: Vector2i) -> bool: return t != stair[0]):
		check(Groundwork.change(sim, House.REMOVE, t, START) == "", "the others can go: %s" % t)
	check(Groundwork.change(sim, House.REMOVE, stair[0], START) == "" and House.floors(sim).is_empty(), "and it goes last")


func test_turf() -> void:
	var sim := rich()
	draw(sim, "boards", [Vector2i(6, 2)])
	put(sim, "grass_seed", Vector2i(6, 2))
	check(Land.at(sim, Vector2i(6, 2)).id == Land.LAWN, "turf goes on boards that were drawn")
	sim.put_away(Land.at(sim, Vector2i(6, 2)))
	check(sim.stored_count("grass_seed") == 1 and purse(sim) == [20, 20, 20], "and all of it comes back: %s" % [purse(sim)])


## Whoever never gives the crab a present isn't asked for one for ever, and can still hope for things.
func test_never_gives() -> void:
	var sim := rich()
	for step: String in ["made", "nudged", "shore", "planted", "picked"]:
		sim.mark_seen(step)
	sim.state.bag.gifts = {"taro": 1}
	var asked := func() -> Array: return Guide.ideas(sim, START).map(func(i: Dictionary) -> String: return i.id)
	sim.state.visit.number = 2
	check("give" in asked.call() and "choose" not in asked.call(), "at first it is")
	sim.state.visit.number = 12
	check("give" not in asked.call() and "choose" in asked.call(), "later there are other things: %s" % [asked.call()])


## What is In mind about somebody is under the place where they are, also once the story has moved them.
func test_where_they_are() -> void:
	var words: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/words.json"))
	var sim := rich()
	for place: String in content.places:
		sim.state.places.get_or_add(place, {"spots": [], "visits": 1, "refills_utc": 0.0, "last_utc": START})
	sim.state.crab.place = "washing_cove"
	sim.by_night = true
	var task := func(id: String) -> Dictionary:
		var found := Tasks.open(sim, words).filter(func(t: Dictionary) -> bool: return t.id == id)
		return {} if found.is_empty() else found[0]
	var told := func(id: String, until: String) -> void:
		sim.state.neighbours[id] = Named.NEW.duplicate(true)
		for c: Dictionary in Named.chapters(id):
			if c.id == until:
				return
			sim.state.neighbours[id].told[c.id] = START - 9.0 * WEEK
	told.call("doris", "digs")
	var digs: Dictionary = task.call("do_doris_digs")
	check(digs.get("place") == "burrows" and Tasks.landing(content, digs) == "grass_shoulder", "help is wanted where the earth is: %s" % [digs])
	Named.do(sim, "doris", "dug", START)
	Named.do(sim, "doris", "dug", START)
	Named.do(sim, "doris", "dug", START)
	Named.tell(sim, "doris", START)
	check(Named.place_of(sim, "doris") == "burrows", "and that is where she stays")
	told.call("doris", "sorry")
	told.call("sid", "stops")
	check(task.call("news_sid").get("place") == "washing_cove", "he has gone to the baker's step to say it: %s" % [task.call("news_sid")])
	check(Tasks.landing(content, {"place": "middle"}) == "long_sand", "the crab stops at the beach, however far in it is")


## With something growing on every tile, whoever lives here still has somewhere to be.
func test_no_room() -> void:
	var sim := rich()
	for id: String in ["walter", "pearl"]:
		sim.state.neighbours[id] = Named.NEW.merged({"at": PoolDays.HOME}, true).duplicate(true)
		for c: Dictionary in Named.chapters(id):
			sim.state.neighbours[id].told[c.id] = START - 9.0 * WEEK
	for x in range(-20, 21):
		for y in range(-20, 21):
			if PoolDays._is_free(sim, Vector2i(x, y)):
				sim.state.home.plants.append({"id": "beach_daisy", "tile": [x, y], "stage": 0 if x == 2 else 3})
	var at: Array = ["walter", "pearl"].map(func(id: String) -> Dictionary: return PoolDays.here(sim, PoolDays.HOME, "day").get(id, {}))
	check(at.all(func(h: Dictionary) -> bool: return not h.is_empty() and h.at.x == 2) and at[0].get("at") != at[1].get("at"), "each has a place, where least is grown: %s" % [at])


## Whoever has looked at the page for friends and has nobody to ask isn't told to for ever.
func test_no_friends() -> void:
	var sim := rich()
	for step: String in ["made", "nudged", "shore", "planted", "picked"]:
		sim.mark_seen(step)
	for i in 10:
		sim.state.home.items.append({"id": "flat_stone", "uid": sim._uid(), "tile": [i, 5], "turn": 0, "from_place": "long_sand"})
	var asked := func() -> bool: return Guide.ideas(sim, START).any(func(i: Dictionary) -> bool: return i.id == "friends")
	Friends.switched_on = true
	check(asked.call(), "at first it is said")
	sim.mark_seen("friends_page")
	check(not asked.call(), "and not once they have looked")
	Friends.switched_on = null
