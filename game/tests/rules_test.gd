extends SceneTree
## Checks the game rules without drawing anything. Run with:
## godot --headless --path game -s res://tests/rules_test.gd

const H := 3600.0
const START := 1_798_000_000.0
var failures := 0
var content := Content.new()


func _init() -> void:
	Story.switch(false)  # The old beginning. With the story: story_hour_test.gd and story_test.gd.


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FAILED: " + what)


## A home exactly as a new player finds it.
func opening(seed_value := 5) -> Sim:
	var sim := Sim.new(content, seed_value)
	sim.start_new(START)
	return sim


## Bare ground with one seedling, after the quicker first visit, for testing one rule at a time.
func fresh(seed_value := 5) -> Sim:
	var sim := opening(seed_value)
	sim.state.home.items = []
	sim.state.home.plants.resize(1)
	sim.state.visit.number = 2
	return sim


func reopen(sim: Sim, now: float) -> void:
	sim.resume(SaveFile.decode(SaveFile.encode(sim.state)), now)


func grow(sim: Sim, id: String, tile: Vector2i, now: float) -> void:
	sim.state.bag.seeds[id] = 1
	check(not sim.plant_seed(id, tile, now).is_empty(), "plant %s at %s" % [id, tile])


func own(sim: Sim, id: String, tile: Vector2i, now: float, turn := 0) -> Dictionary:
	sim.state.bag.materials = {"driftwood": 99, "stone": 99, "fibre": 99}
	sim.make(id)
	var item := sim.place_stored(id, tile, turn, now)
	check(not item.is_empty(), "place %s at %s" % [id, tile])
	return item


func _initialize() -> void:
	for test: String in ["one_time_zone", "first_session", "guide", "older_home", "growth", "crab_choice", "where_things_are", "first_time_from_behind", "what_will_lie_there", "crab_away", "ashore", "placing", "creatures", "whale", "green_pool", "pool_creatures", "remembering", "wanted_and_skipped",
			"clock_backwards", "saving", "unknown_ids", "tales", "everything_said", "pieces", "seven_evenings"]:
		var before := failures
		call("test_" + test)
		print(("ok      " if failures == before else "FAILED  ") + test)
	quit(1 if failures else 0)


func test_first_session() -> void:
	var sim := opening()
	check(sim.state.home.items.size() == 4 and sim.state.home.plants.size() == 2, "a few belongings are there from the start")
	for item: Dictionary in sim.state.home.items:
		check(sim.terrace_of(Sim.tile_of(item)) != "" and sim.can_place(item.id, Sim.tile_of(item), 0, int(item.uid)), "%s stands properly" % item.id)
	var plant: Dictionary = sim.state.home.plants[0]
	sim.tick(START + 600)
	check(plant.stage == 0, "the first seedling waits to be watered")
	check(sim.care(plant, START + 600) and plant.stage == 1, "it lifts at once")
	sim.tick(START + 700)
	check(sim.is_grown(plant), "it flowers within two minutes")
	check(Residents.unmet(sim) == Residents.LINE and Residents.first_words(sim) == "new", "the four crablets come up")
	sim.go_ashore(START + 700)
	for i in sim.pickups("long_sand", START + 700).size():
		sim.take("long_sand", i)
	check(sim.can_make("bench") and sim.can_make("table") and sim.can_make("fence"), "a choice of things to make")
	var seeds := 0
	for n: int in sim.state.bag.seeds.values():
		seeds += n
	check(seeds == 2, "and two seeds")
	sim.come_home(START + 720)
	var other := "washing_cove" if sim.state.crab.next_place == "river_mouth" else "river_mouth"
	check(sim.go_to(other, START + 730), "the first suggestion is taken")
	sim.tick(START + 800)
	check(sim.is_walking(), "it sets off within a minute or so")
	sim.tick(START + 1000)
	check(sim.state.crab.place == other, "and gets there quickly the first time")
	grow(sim, "taro", Vector2i(1, 5), START + 1000)
	sim.tick(START + 1061)
	check(sim.plant_at(Vector2i(1, 5)).stage == 1, "a seed planted on the first visit is up within a minute")
	var river := opening()
	river.state.crab.place = "river_mouth"
	var lying := river.pickups("river_mouth", START).map(func(s: Dictionary) -> String: return s.kind)
	check(lying.count("stone") == 2 and "seed:taro" in lying and lying.size() == 7 and lying.size() + 2 < Shore.SPOTS.river_mouth.pickups.size(), "the river has what the frog wants: %s" % [lying])


func _top(sim: Sim, now: float) -> String:
	return Guide.ideas(sim, now)[0].id


## Does whatever comes first, as a player following Nipper would.
func test_guide() -> void:
	for run in 40:
		var sim := opening(run + 1)
		var now := START
		sim.care(sim.state.home.plants[0], now)
		var order := []
		for i in 400:
			var idea: Dictionary = Guide.ideas(sim, now)[0]
			if order.is_empty() or order[-1] != idea.id:
				order.append(idea.id)
			match idea.id:
				"look": sim.mark_seen("turned")
				"line_new", "line_late", "line_rest": Named.tell(sim, Residents.unmet(sim)[0], now)
				"sky": sim.mark_seen("sky")
				"wear":
					Wardrobe.wear(sim, int(Wardrobe.on_line(sim, idea.uid).values()[0].uid), now)
				"basket": _put_down(sim, "sewing_basket", now)
				"sew": Wardrobe.sew(sim, Wardrobe.garments().keys().filter(func(g: String) -> bool: return Wardrobe.can_sew(sim, g))[0], now)
				"cook": Kitchen.cook(sim, [Kitchen.larder(sim)[0]], now)
				"eat":
					Kitchen.take_bowl(sim, sim.state.kitchen.dishes.keys()[0])
					Kitchen.eaten(sim, now)
				"berg": sim.go_ashore(now)
				"ice": Berg.take(sim, Berg.lying(sim, false)[0], false)
				"ashore", "beach", "new_beach", "more", "pool_home", "burrows_home", "story_here": sim.go_ashore(now)
				"gather", "gather_in":
					var spots: Array = sim.state.places[sim.here()].spots
					check(idea.need < spots.size() or spots.size() <= 5, "nobody has to find every last thing")
					sim.take(sim.here(), range(spots.size()).filter(func(n: int) -> bool: return not spots[n].taken).pick_random())
				"one_more", "one_seed", "kin_find", "wanted" when not idea.at.begins_with("spot:"):
					var spots: Array = sim.state.places[sim.here()].spots
					var wanted := range(spots.size()).filter(func(n: int) -> bool: return not spots[n].taken and spots[n].kind.begins_with(idea.kind))
					check(not wanted.is_empty(), "what is still wanted (%s) lies here" % idea.kind)
					sim.take(sim.here(), wanted[0])
				"wanted": check(not Patches.take(sim, sim.here(), idea.at.trim_prefix("spot:"), now).is_empty(), "what grows here (%s) can be picked" % idea.kind)
				"climb", "back", "bare", "bare_up", "full", "full_up": sim.come_home(now)
				"put_down": Carry.unload(sim)
				"take_along": Carry.pack_wanted(sim)
				"pack": check(Carry.make(sim, Carry.offer(sim)), "the pack that is offered can be made")
				"listen", "wind", "plug": Calm.part(sim, Guide.FINDS[sim.here()][0]).seen = ["one"]
				"pool", "burrows": sim.walk_in(now)
				"middle": sim.walk_in(now, "middle")
				"earth": Named.do(sim, "doris", "dug", now)
				"fern": sim.find_secret("s_steps", now)
				"hook": sim.find_secret("s_hook", now)
				"bartle", "lamp":
					if sim.talk("bartle") > 1:
						sim.choose("c_lamp", "lit", now)
				"ring": sim.find_secret("s_teapot", now)
				"nell", "ines", "boat", "stone":
					var who: String = {"boat": "nell", "stone": "ines"}.get(idea.id, idea.id)
					if sim.talk(who) > 1:
						sim.choose("c_boat" if who == "nell" else "c_stone", "leave" if who == "nell" else "keep", now)
				"gap": sim.find_secret("s_old_shell", now)
				"garden": sim.choose("c_garden", "wild", now)
				"stones": sim.find_secret("s_marks", now)
				"below": sim.mark_seen("below")
				"olive": sim.talk("olive")
				"pool_again": sim.walk_in(now)
				"frogs": sim.mark_seen("pool_low")
				"bath": sim.mark_seen("bath")
				"lamps": sim.mark_seen("boathouse_open")
				"boathouse": sim.mark_seen("boathouse")
				"boathouse_in", "hut_in", "bath_in", "below_in": sim.mark_seen("told:" + idea.id.trim_suffix("_in"))
				"old_house_in": sim.mark_seen("told:shell")
				"vanes": sim.mark_seen("shell_open")
				"old_house": sim.mark_seen("old_house")
				"prints": sim.mark_seen("hut_open")
				"hut": sim.mark_seen("hut")
				"washing": sim.mark_seen("cupboard_open")
				"cupboard": sim.mark_seen("cup_found")
				"jetty": sim.mark_seen("told:cup")
				"socks": Tales.take_sock(sim)
				"sock": Tales.hang_sock(sim)
				"pair": Tales.find_pair(sim, now)
				"doorstep": sim.find_secret("s_doorway", now)
				"make", "make_new", "make_for":
					var id: String = content.objects.keys().filter(sim.can_make)[0] if idea.id == "make" else Guide.next_to_make(sim)
					sim.make(id)
					_put_down(sim, id, now)
				"plant": _plant_down(sim, sim.state.bag.seeds.keys()[0], now)
				"pick": sim.pick(sim.by_uid(idea.uid), now)
				"water", "water_some": sim.care(sim.by_uid(idea.uid), now)
				"give": sim.give_gift(sim.state.bag.gifts.keys()[0])
				"travel": sim.go_to("river_mouth", now)
				"choose": sim.mark_seen("hopes")
				"see_again": sim.go_to(content.neighbours(sim.state.crab.place).filter(func(p: String) -> bool: return content.place_in(p) == idea.words.place)[0], now)
				"see": sim.go_to(content.neighbours(sim.state.crab.place)[0], now)
				"lift": sim.mark_seen("lifted")
			now += 5.0
			sim.tick(now)
		var first := order.filter(func(id: String) -> bool: return id not in ["one_more", "one_seed"])  # Only now and then is something missing.
		check(first.slice(0, 4) == ["look", "ashore", "gather", "ring"], "the first steps: %s" % [order])
		for id: String in ["line_new", "line_rest", "sky", "wear", "make", "plant", "pick", "give", "travel", "ride", "bartle", "lamp", "ring"]:
			check(id in order, "%s comes up in the first half hour: %s" % [id, order])
		check(sim.state.places.size() >= 2, "a second beach is reached in the first half hour")
		check(Guide.ideas(sim, now)[-1].id == "rest", "there is always something to say")
		var words: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/words.json"))
		for id: String in order:
			check(words.guide.has(id), "there are words for %s" % id)
		if run == 0:
			print("        first half hour: ", ", ".join(PackedStringArray(order)))


## Walked to from River Mouth, with plants of its own that turn up elsewhere once it has been found.
func test_green_pool() -> void:
	check("green_pool" not in content.landings() and content.inland_of("river_mouth") == "green_pool" and content.inland_of("long_sand") == "dunes", "the pool is behind the river, not on the coast")
	var new_ones := ["seed:nest_fern", "seed:ginger", "seed:banana"]
	for run in 60:
		var sim := fresh(run + 1)
		check(not sim.walk_in(START), "nobody walks there from the crab")
		sim.state.crab.place = "river_mouth"
		sim.go_ashore(START)
		check(sim.here() == "river_mouth" and not sim.been_to("green_pool"), "it starts at the river")
		check(sim.state.places.river_mouth.spots.all(func(s: Dictionary) -> bool: return s.kind not in new_ones), "the new plants are not at the river yet")
		check(Guide.ideas(sim, START).any(func(i: Dictionary) -> bool: return i.id == "pool"), "Nipper points up the river")
		check(sim.walk_in(START) and not sim.walk_in(START), "the first time counts once")
		check(sim.here() == "green_pool" and sim.been_to("green_pool") and sim.state.crab.place == "river_mouth", "the player is at the pool and the crab is not")
		var lying: Array = sim.state.places.green_pool.spots
		check(lying.size() == 5 and lying.size() < Shore.SPOTS.green_pool.pickups.size(), "everything there has a spot")
		var seeds := lying.filter(func(s: Dictionary) -> bool: return s.kind.begins_with("seed:"))
		check(seeds.size() == 2 and seeds.all(func(s: Dictionary) -> bool: return s.kind in new_ones) and seeds[0].kind != seeds[1].kind, "two different new seeds: %s" % [seeds])
		for i in lying.size():
			sim.take("green_pool", i)
		check(not sim.state.wonders.has("rising_rain"), "no rain before there is a frog")
		sim.walk_out()
		check(sim.here() == "river_mouth", "and back again")
		sim.come_home(START)
		check(sim.plant_seed(seeds[0].kind.trim_prefix("seed:"), Vector2i(1, 1), START).from_place == "green_pool", "the seed remembers the pool")
		sim.state.creatures.tree_frog = {"step": "settled", "since_utc": START, "home_uid": null}
		var seen := []
		sim.happened.connect(func(kind: String, id: String) -> void: seen.append([kind, id]))
		sim.go_ashore(START + 100)
		sim.walk_in(START + 100)
		check(seen == [["wonder", "rising_rain"]] and sim.state.wonders.has("rising_rain"), "with a frog at home the rain goes up: %s" % [seen])
		check(sim.state.events.filter(func(e: Dictionary) -> bool: return e.id == "green_pool").size() == 1, "the place is remembered once")
		reopen(sim, START + 200)
		check(sim.here() == "river_mouth" and not sim.ashore, "opened again, the player is home")
	var later := {}
	for run in 60:
		var sim := fresh(run + 1)
		sim.state.places.green_pool = {"visits": 1, "spots": [], "refills_utc": START}
		sim.state.crab.place = "river_mouth"
		sim.state.bag.seeds = {"taro": 2, "moonflower": 2, "lilly_pilly": 2}  # Nobody is waiting for anything, and that would come first.
		for s: Dictionary in sim.pickups("river_mouth", START):
			later[s.kind] = true
	check(new_ones.all(func(k: String) -> bool: return later.has(k)), "once the pool has been found its plants turn up at the river: %s" % [later.keys()])


func test_pool_creatures() -> void:
	var sim := fresh()
	own(sim, "flat_stone", Vector2i(0, 0), START)
	own(sim, "water_bowl", Vector2i(1, 0), START)
	check(not sim.needs_met("water_dragon"), "one stone is not enough for a water dragon")
	own(sim, "flat_stone", Vector2i(2, 0), START)
	check(sim.needs_met("water_dragon"), "two stones and water are")
	own(sim, "washing_line", Vector2i(0, 1), START)
	grow(sim, "banana", Vector2i(4, 4), START)
	grow(sim, "banana", Vector2i(5, 4), START)
	check(not sim.needs_met("flying_fox"), "a flying fox waits for fruit")
	sim.tick(START + 130 * H)
	check(sim.needs_met("flying_fox"), "and comes for two bananas and a line")
	var words: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/words.json"))
	for id: String in content.creatures:
		for step: String in content.rules.creature_steps:
			check(words.creatures_home[id].has(step), "words for %s %s" % [id, step])
	for id: String in content.places:
		check(words.arrive.has(id), "words for arriving at %s" % id)
	for id: String in content.plants:
		check(words.plants.has(id), "words for %s" % id)
	for id: String in content.secrets:
		check(words.keepsakes.has(id), "words for %s" % id)


## What Nipper remembers of last time comes from the garden, and what he chats about always has words.
func test_remembering() -> void:
	var words: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/words.json"))
	var sim := opening(3)
	check(Guide.last_time(sim) == {"made": "", "planted": ""}, "things left behind by others are not remembered as the player's")
	sim.state.bag.materials = {"driftwood": 20, "stone": 20, "fibre": 20}
	sim.make("bench")
	_put_down(sim, "bench", START + 100.0)
	sim.state.bag.seeds["taro"] = 1
	_plant_down(sim, "taro", START + 200.0)
	sim.tick(START + 300.0)
	check(Guide.last_time(sim).made == "", "this visit is not last time")
	sim.resume(sim.state, START + 300.0 + 9.0 * 3600.0)
	check(Guide.last_time(sim) == {"made": "bench", "planted": "taro"}, "last time: %s" % Guide.last_time(sim))
	sim.tick(START + 9.5 * 3600.0)
	var later := Sim.new(sim.content, 3)
	later.resume(sim.state.duplicate(true), START + 40.0 * 3600.0)
	check(Guide.last_time(later) == {"made": "", "planted": ""}, "what was made the time before last was not made last time: %s" % Guide.last_time(later))
	sim.state.home.items.append({"uid": 9999, "id": "doorstep_shell", "tile": [0, 0], "turn": 0, "placed_utc": START + 250.0, "placed_at": "long_sand", "memory": null})
	check(Guide.last_time(sim).made == "bench", "what a crab left on the doorstep was not made by the player")
	sim.state.home.items.pop_back()
	var chat := Guide.chat(sim, START + 300.0 + 9.0 * 3600.0)
	check(not chat.is_empty(), "there is something to chat about")
	for c: Dictionary in chat:
		check(words.nipper.chat.has(c.id) and "{" not in (words.nipper.chat[c.id] as String).format(c.words.merged({"crab": "Biscuit"})), "words for chat %s" % c.id)


func _put_down(sim: Sim, id: String, now: float) -> void:
	for y in 6:
		for x in 6:
			if sim.can_place(id, Vector2i(x, y), 0):
				sim.place_stored(id, Vector2i(x, y), 0, now)
				return


func _plant_down(sim: Sim, id: String, now: float) -> void:
	for y in range(5, -1, -1):
		for x in 6:
			if sim.can_plant(Vector2i(x, y)) and sim.item_at(Vector2i(x, y)).is_empty():
				sim.plant_seed(id, Vector2i(x, y), now)
				return


## A home from the first TestFlight version, days old. Nothing in it changes, and nobody explains what is already known.
func test_older_home() -> void:
	var sim := Sim.new(content, 3)
	var saved := SaveFile.decode(FileAccess.get_file_as_string("res://tests/home_20261222.json"))
	check(not saved.is_empty(), "it opens")
	var before: String = JSON.stringify(saved.home)
	sim.resume(saved, saved.last_seen_utc + 60.0)
	check(JSON.stringify(sim.state.home) == before, "nothing in the garden has moved")
	var now: float = sim.state.last_seen_utc
	for idea: Dictionary in Guide.ideas(sim, now):
		check(idea.id not in ["ashore", "make", "travel"], "%s is not explained again" % idea.id)
	var had := int(sim.state.bag.stored_items.size())
	var given := sim.hand_over_belongings()
	check(given == 2 and sim.state.bag.stored_items.size() == had + 2, "it gets only what it lacks (%d)" % given)
	check(Guide.ideas(sim, now).any(func(i: Dictionary) -> bool: return i.id == "unpack"), "and is told to unpack")
	sim.place_stored("rug", Vector2i(2, 4), 0, now)
	check(sim.seen("unpacked"), "until something is unpacked")


func test_growth() -> void:
	var sim := fresh()
	grow(sim, "sea_spinach", Vector2i(0, 0), START)
	var plant := sim.plant_at(Vector2i(0, 0))
	sim.care(plant, START)
	check(is_equal_approx(plant.stage_ready_utc, START + 5 * H * 0.75), "care takes a quarter off the stage")
	check(not sim.care(plant, START + 60), "only once a stage")
	sim.tick(START + 9 * H)
	check(sim.is_grown(plant) and sim.has_gift(plant, START + 9 * H), "grown after two stages, bearing")
	var got := sim.pick(plant, START + 9 * H)
	check(got.seed and sim.state.bag.gifts.sea_spinach == 1, "picking gives a gift and a seed")
	check(not sim.has_gift(plant, START + 20 * H) and sim.has_gift(plant, START + 21 * H), "bears again in 12 hours")
	reopen(sim, START + 24 * 400 * H)
	check(sim.is_grown(sim.plant_at(Vector2i(0, 0))), "nothing dies in a year away")


func test_crab_choice() -> void:
	for i in 40:
		var sim := fresh(i + 1)
		var other := "washing_cove" if sim.state.crab.next_place == "river_mouth" else "river_mouth"
		sim.state.crab.rest_until_utc = START + 900
		check(sim.go_to(other, START) and sim.state.crab.next_place == other and sim.is_standing(START), "it goes where the player picks, at once, whatever it wanted")
		check(sim.can_go().size() == 2 and not sim.go_to("sounding_caves", START), "somewhere further along has to be seen first")
		sim.set_off(START + 1)
		check(sim.is_walking() and not sim.go_to(other, START + 1), "and it is on its way")
	var kept := fresh()  # It said yes, was then asked to stay, and is asked once more.
	kept.go_to("river_mouth", START)
	kept.ask_to_stay(START)
	check(not kept.is_standing(START), "it can still be asked to stay")
	check(kept.go_to("washing_cove", START) and kept.is_standing(START), "and to go after all, somewhere else")
	var far := fresh()  # Two places along, by the shorter way round.
	far.mark_seen("shadow")
	far.state.places.grass_shoulder = {"visits": 1, "spots": [], "refills_utc": START}
	far.state.places.sounding_caves = {"visits": 1, "spots": [], "refills_utc": START}
	check(far.go_to("grass_shoulder", START) and far.state.crab.next_place == "river_mouth" and far.bound_for() == "grass_shoulder", "further along goes by the next place")
	far.set_off(START + 1)
	check(far.walk_left(START + 1) > far.walk_seconds(), "which takes longer")
	far.tick(START + 1 + far.walk_seconds() + 1)
	check(far.state.crab.place == "river_mouth" and far.state.crab.next_place == "grass_shoulder" and not far.is_walking(), "it stops there a moment")
	far.go_ashore(START + 400)
	far.tick(START + 1000)
	check(not far.is_walking(), "and waits for whoever climbs down")
	far.come_home(START + 1000)
	far.tick(START + 1100)
	check(far.is_walking() and far.state.crab.next_place == "grass_shoulder", "then goes on")
	far.tick(START + 1400)
	check(far.state.crab.place == "grass_shoulder" and not far.state.crab.has("bound_for"), "and is there")
	check(content.way_to("long_sand", "sounding_caves") == "washing_cove" and content.way_to("long_sand", "grass_shoulder") == "river_mouth", "the shorter way round")
	far.state.places.long_sand = {"visits": 1, "spots": [], "refills_utc": START}
	far.go_to("long_sand", START + 1500)
	far.set_off(START + 1501)
	check(far.skip_walk(START + 1510), "both legs can be skipped")
	far.tick(START + 1530)
	check(far.state.crab.place == "long_sand", "in one go")
	var sat := fresh()
	sat.state.crab.rest_until_utc = START + 100
	sat.set_off(START)
	check(not sat.is_walking(), "it doesn't get up while it is resting")
	sat.go_ashore(START + 100)
	sat.set_off(START + 101)
	check(not sat.is_walking(), "or while you are ashore")
	sat.come_home(START + 102)
	sat.set_off(START + 103)
	check(sat.is_walking(), "with you on its back it leaves as soon as it has stood up")
	var stays := fresh()
	var leaves: float = stays.state.crab.leaves_utc
	stays.ask_to_stay(START)
	stays.ask_to_stay(START)
	check(is_equal_approx(stays.state.crab.leaves_utc, leaves + 24 * H), "it stays a day longer, and asking twice adds nothing")


## Somebody who needs a stone is told where the nearest one is.
func test_where_things_are() -> void:
	var sim := fresh()
	sim.state.crab.place = "grass_shoulder"
	sim.state.crab.next_place = "river_mouth"
	check(sim.where_is("stone", START).how == "here", "a beach nobody has been to has stones")
	sim.go_ashore(START)
	check(sim.where_is("stone", START).how == "down_here", "and down there they are down here")
	for i in sim.state.places.grass_shoulder.spots.size():
		sim.take("grass_shoulder", i)
	sim.come_home(START)
	var near := sim.where_is("stone", START)
	check(near.how == "near" and near.place in ["river_mouth", "sounding_caves"], "then the next place has some: %s" % near)
	check(sim.where_is("stone", START + 21 * H).how == "here", "and a day later this one does again")
	for place: String in ["river_mouth", "sounding_caves"]:
		for spot: Dictionary in sim.pickups(place, START + 60.0):
			spot.taken = true
	var later := sim.where_is("stone", START + 60.0)
	check(later.how == "later" and later.when != "", "with all of them empty it says when: %s" % later)
	sim.state.crab.place = "washing_cove"
	check(sim.where_is("stone", START + 60.0).place == "long_sand", "Washing Cove never has any, so it is not named")
	sim.state.crab.state = "walking"
	sim.state.crab.walk_started_utc = START + H
	sim.state.crab.next_place = "long_sand"
	check(sim.where_is("stone", START + H).how == "heading", "on the way, where it is heading")
	# What is found at one place only is told of from anywhere.
	sim = fresh()
	sim.mark_seen("made")
	sim.state.crab.place = "washing_cove"
	var clay := sim.where_is("clay", START)
	check(clay.how == "far" and clay.place == "green_pool", "clay is at the Green Pool, however far that is: %s" % clay)
	sim.state.places.green_pool = {"refills_utc": START, "spots": [], "visits": 1}
	check(int(Patches.take(sim, "green_pool", "patch_found", START).n) == 4 and "clay" in Materials.shown(sim) and "copper" not in Materials.shown(sim), "once it is found the satchel counts it")
	clay = sim.where_is("clay", START + 60.0)
	check(clay.how == "later" and clay.place == "green_pool" and clay.when != "", "and just after, when there is more: %s" % clay)
	check(sim.where_is("glass", START).how == "here", "sea glass is at Washing Cove, where the crab is")
	# The lizard wants two flat stones and water.
	sim.state.places.green_pool = {"refills_utc": START, "spots": [], "visits": 1}
	check(Guide.short_for(sim, "water_dragon") == ("" if int(sim.state.bag.materials.stone) >= 2 else "stone"), "what is missing for an animal is known")
	sim.state.bag.materials.stone = 0
	check(Guide.short_for(sim, "water_dragon") == "stone" and Guide.short_for(sim, "rest") == "", "and is only told where it is wanted")


## Somebody may get to a place from behind, through a door further in. It is as new to them as from the beach.
func test_first_time_from_behind() -> void:
	var sim := fresh()
	sim.state.crab.place = "long_sand"
	sim.go_ashore(START)
	check(sim.walk_in(START, "middle"), "the Middle is new")
	check(not sim.been_to("dunes") and sim.walk_in(START, "dunes") and sim.been_to("dunes"), "and so are the dunes, coming down into them")
	check(sim.state.events.any(func(e: Dictionary) -> bool: return e.type == "place" and e.id == "dunes"), "which is remembered")
	var visits := int(sim.state.places.dunes.visits)
	sim.walk_in(START, "middle")
	check(not sim.walk_in(START, "dunes") and int(sim.state.places.dunes.visits) == visits, "after that the way back is only the way back")


## A beach that has filled again since the player was there also holds what comes later. The satchel knows of it.
func test_what_will_lie_there() -> void:
	var now := START + 30.0 * H
	for place: String in content.places:
		for known: bool in [false, true]:
			for kind: String in ["driftwood", "stone", "fibre"]:
				var sim := fresh()
				sim.state.places.erase(place)
				if known:
					sim.pickups(place, START)
				var told := sim.has_lying(place, kind, now)
				var ready := Patches.giving(sim, place, kind) != "" and Patches.is_ready(sim, place, Patches.giving(sim, place, kind), now)
				var lies := ready or sim.pickups(place, now).any(func(s: Dictionary) -> bool: return s.kind == kind)
				if known or place not in ["long_sand", "river_mouth"]:  # The very first time holds more there, laid out by hand.
					check(told == lies, "%s, been there %s: whether there is %s is told as it will be found" % [place, known, kind])


func test_crab_away() -> void:
	for i in 40:
		var sim := opening(i + 1)
		reopen(sim, START + 60 * 24 * H)
		check(sim.state.crab.walks == 3, "three moves at most while away")
		check(sim.state.crab.leaves_utc > START + 60 * 24 * H + 60, "then it waits")
	var sim := opening()
	sim.state.crab.leaves_utc = START + 100
	reopen(sim, START + 145)
	check(sim.is_walking() and is_equal_approx(sim.walk_progress(START + 145), 0.5), "you come back mid-walk")


func test_ashore() -> void:
	var sim := fresh()
	sim.go_ashore(START)
	sim.state.crab.leaves_utc = START + 10
	for t in 200:
		sim.tick(START + t * 10)
	check(not sim.is_walking() and sim.state.crab.place == "long_sand", "it never leaves you behind")
	sim.come_home(START + 2000)
	sim.tick(START + 2030)
	check(not sim.is_walking(), "and gives you a moment once you are back")
	check(sim.take("long_sand", 0) != "" and sim.take("long_sand", 0) == "", "a thing is picked up once")
	check(not sim.pickups("long_sand", START + 21 * H)[0].taken, "and is back before long")
	check(sim.pickups("long_sand", START + 21 * H).size() == 8, "eight things after the first landing")


func test_placing() -> void:
	var sim := fresh()
	var rug := own(sim, "rug", Vector2i(3, 0), START)
	own(sim, "table", Vector2i(3, 0), START)
	check(not sim.can_place("bench", Vector2i(3, 0), 0), "one thing to a tile")
	check(not sim.can_place("rug", Vector2i(4, 1), 0), "rugs do not overlap")
	check(not sim.can_plant(Vector2i(4, 1)), "no planting through a rug")
	check(not sim.can_place("bench", Vector2i(5, 5), 0), "nothing hangs off the edge")
	check(not sim.can_place("lantern", Vector2i(0, -1), 0), "the second terrace is closed")
	var pot := own(sim, "pot", Vector2i(0, 5), START)
	grow(sim, "taro", Vector2i(0, 5), START)
	check(sim.move_thing(pot, Vector2i(1, 5), 0), "a full pot can move")
	check(not sim.plant_at(Vector2i(1, 5)).is_empty(), "and its plant goes too")
	sim.put_away(rug)
	check(sim.stored_count("rug") == 1 and sim.state.bag.stored_items[-1].from_place == "long_sand", "put away whole")
	var wood: int = sim.state.bag.materials.driftwood
	check(not sim.is_fresh("rug"), "a thing put away does not need making again")
	sim.make("bench")
	sim.unmake("bench")
	check(sim.state.bag.materials.driftwood == wood, "changing your mind is free")


func test_creatures() -> void:
	var sim := fresh()
	own(sim, "water_bowl", Vector2i(0, 0), START)
	grow(sim, "taro", Vector2i(1, 0), START)
	grow(sim, "taro", Vector2i(2, 0), START)
	check(not sim.needs_met("tree_frog"), "damp plants must be grown first")
	var now := START + 30 * H
	var steps := []
	for visit in 3:
		reopen(sim, now)
		sim.tick(now + 60)
		steps.append(sim.creature_step("tree_frog"))
		now += 24 * H
	check(steps == ["passing", "visiting", "settled"], "arrives over three visits: %s" % [steps])
	var others := fresh()
	others.care(others.state.home.plants[0], START)
	others.tick(START + 100)
	check(Residents.are_here(others) and Residents.first_words(others) == "here", "the crablets come all four at once")
	reopen(others, START + 5 * H)
	check(Residents.first_words(others) == "late", "and after a visit in which nobody asked, they say so")
	Named.tell(others, "pim", START + 5 * H)
	Named.share(others, "pim", START + 5 * H)
	check(others.state.neighbours.pim.days == 1, "a day counts once")
	Named.share(others, "pim", START + 30 * H)
	reopen(others, START + 31 * H)
	check(others.state.neighbours.pim.days == 2 and Residents.unmet(others) == ["bo", "dilly", "tuck"], "who has said hello is kept")
	var beach := fresh()
	beach.care(beach.state.home.plants[0], START)
	beach.go_ashore(START + 5)
	beach.tick(START + 100)
	check(not Residents.are_here(beach), "they wait until the player is home to see it")
	beach.come_home(START + 110)
	check(Residents.are_here(beach), "and then they come")


func test_whale() -> void:
	var sim := fresh()
	var seen := []
	sim.happened.connect(func(kind: String, id: String) -> void: seen.append([kind, id]))
	own(sim, "washing_line", Vector2i(0, 0), START)
	sim.tick(START + 47 * H)
	check(not ["wonder", "whale_over"] in seen, "not before two days")
	reopen(sim, START + 50 * H)
	sim.tick(START + 50 * H + 5)
	check(not ["wonder", "whale_over"] in seen, "lets you settle first")
	sim.tick(START + 50 * H + 30)
	check(["wonder", "whale_over"] in seen, "then it is certain")
	check(sim.state.home.items[0].memory == "first_whale", "the washing line remembers")


func test_clock_backwards() -> void:
	var sim := fresh()
	grow(sim, "taro", Vector2i(0, 0), START)
	var leaves: float = sim.state.crab.leaves_utc
	sim.tick(START + 2 * H)
	reopen(sim, START - 100 * H)
	var plant := sim.plant_at(Vector2i(0, 0))
	check(is_equal_approx(plant.stage_ready_utc - (START - 100 * H), 10 * H), "waits stay as long as they were")
	check(is_equal_approx(sim.state.crab.leaves_utc, leaves - 102 * H), "for the crab too")


func test_saving() -> void:
	var file := SaveFile.new("user://test_save.json")
	file.erase()
	var sim := fresh()
	own(sim, "washing_line", Vector2i(0, 0), START, 1)
	check(file.write(sim.state) and file.write(sim.state), "writes")
	var back := file.read()
	check(SaveFile.encode(back) == SaveFile.encode(sim.state), "reads back the same")
	check(back.created_utc == START, "times survive")
	var broken := FileAccess.open("user://test_save.json", FileAccess.WRITE)
	broken.store_string("{\"save_version\": 1, \"ho")
	broken.close()
	check(file.read().get("save_id") == sim.state.save_id, "a broken save falls back to the last good one")
	check(file.write(sim.state) and file.read().save_id == sim.state.save_id, "and is replaced")
	file.erase()
	check(not file.exists(), "erases")


func test_unknown_ids() -> void:
	var sim := fresh()
	sim.state.home.items.append({"uid": 90, "id": "glass_piano", "tile": [0, 0], "turn": 0, "skin": null,
		"placed_utc": START, "from_place": "moon", "memory": null})
	sim.state.home.plants.append({"uid": 91, "id": "moon_tree", "tile": [1, 0], "planted_utc": START, "stage": 1,
		"from_place": "moon", "stage_ready_utc": START, "cared_this_stage": false, "gift_ready_utc": null})
	reopen(sim, START + 100 * H)
	sim.tick(START + 101 * H)
	check(sim.by_uid(90).id == "glass_piano" and sim.by_uid(91).stage == 1, "things from a newer version are kept")
	check(content.name_of("glass_piano") == "Covered crate", "and shown as a crate")


## A tidy player at 9 pm for a week. Every evening should hold something new, and nothing should get stuck.
func test_seven_evenings() -> void:
	var quiet := 0
	var second_terrace := 0
	for run in 60:
		var sim := opening(run + 1)
		var now := START
		for evening in 7:
			var before: int = sim.state.events.size()
			if evening:
				reopen(sim, now)
			for step in 2:
				_play(sim, now)
				if step == 0:
					sim.go_to(content.neighbours(sim.state.crab.place)[0], now)
				for i in 30:
					now += 15
					sim.tick(now)
			if sim.state.events.size() == before:
				quiet += 1
			now = START + (evening + 1) * 24 * H
		second_terrace += int("terrace_2" in sim.state.home.terraces)
		check(sim.state.wonders.has("whale_over"), "whale seen within the week, run %d" % run)
		check(sim.state.home.plants.size() + sim.state.home.items.size() > 12, "a home worth looking at, run %d" % run)
	print("        evenings with nothing new: %d of 420, second terrace open by day 7: %d of 60" % [quiet, second_terrace])
	check(quiet < 60, "few evenings without something new")


func _play(sim: Sim, now: float) -> void:
	for plant: Dictionary in sim.state.home.plants:
		sim.pick(plant, now)
		sim.care(plant, now)
	if sim.go_ashore(now):
		for i in sim.pickups(sim.state.crab.place, now).size():
			sim.take(sim.state.crab.place, i)
		sim.come_home(now)
	var spots: Array[Vector2i] = []
	for y in range(-4, 6):
		for x in 7:
			spots.append(Vector2i(x, y))
	for id: String in sim.state.bag.seeds.keys():
		for tile in spots:
			if sim.can_plant(tile) and tile.x < 3 and sim.item_at(tile).is_empty():
				sim.plant_seed(id, tile, now)
				break
	for id: String in ["washing_line", "tarp_shelter", "lantern", "water_bowl", "bench", "table", "flat_stone", "fence"]:
		var have: bool = sim.state.home.items.any(func(i: Dictionary) -> bool: return i.id == id)
		if have or not sim.make(id):
			continue
		for tile in spots:
			if tile.x >= 3 and sim.can_place(id, tile, 0):
				sim.place_stored(id, tile, 0, now)
				break


## Every thing comes apart into pieces that add up to exactly the finished thing.
## The odd sock, the gull's bargains, the shelf and three rare sights.
func test_tales() -> void:
	var sim := fresh()
	var now := START
	check(not Tales.hang_sock(sim) and Tales.socks_at_home(sim) == 0, "no sock to begin with")
	check(Tales.take_sock(sim) and not Tales.take_sock(sim), "one sock is taken")
	check(Tales.hang_sock(sim) and Tales.socks_at_home(sim) == 1, "it hangs alone")
	check(not Tales.find_pair(sim, now), "nothing to find on the same day")
	now += 9.0 * H
	reopen(sim, now)
	check(Tales.socks_at_home(sim) == 2 and Tales.find_pair(sim, now) and "s_sock" in sim.state.secrets, "the other one is there on the next visit")
	reopen(sim, now + 9.0 * H)
	check(Tales.socks_at_home(sim) == 2 and not Tales.find_pair(sim, now), "and stays")
	var boots: Dictionary = Wardrobe.find(sim, "rain_boots", now)
	Wardrobe.wear(sim, int(boots.uid), now)
	check(Tales.wear_pair(sim, now) and Wardrobe.worn(sim).feet.id == "odd_socks" and boots.at == "basket", "the pair can be worn, and the boots are kept")
	check(Tales.socks_at_home(sim) == 0 and not Tales.wear_pair(sim, now), "once, and they are no longer on the line")

	# The gull takes one ripe fruit a visit, and leaves three odd things and after that something useful.
	sim = fresh()
	now = START
	grow(sim, "finger_lime", Vector2i(1, 1), now)
	sim.state.creatures.gull = {"step": "settled", "since_utc": now, "home_uid": null}
	var left := []
	for visit in 5:
		now += 240.0 * H
		reopen(sim, now)
		var news := Tales.gull_news(sim)
		check(news.get("took") == "finger_lime" and Tales.gull_news(sim).is_empty(), "the gull has been, and it is told once: %s" % [news])
		left.append(news.get("left"))
	check(left.slice(0, 3) == Tales.ODD and left[3] in ["driftwood", "stone", "fibre"], "what it left: %s" % [left])
	check(Tales.ODD.all(func(id: String) -> bool: return id in sim.state.bag.keepsakes), "its three finds are kept")

	var shelf := own(sim, "keepsake_shelf", Vector2i(3, 3), now)
	sim.state.bag.keepsakes.append_array(["s_marks", "s_doorway"])
	sim.state.bag.keepsakes.append_array(["s_teapot", "s_sock"])
	for id: String in ["k_spoon", "k_key", "k_button", "s_marks", "s_teapot", "s_sock"]:
		check(Shelf.put(sim, shelf, id), "%s goes on the shelf" % id)
	check(not Shelf.put(sim, shelf, "s_doorway") and Shelf.shows(shelf).size() == Shelf.places(shelf).size(), "two on each of three boards fit and no more")
	check(Berg.has_keepsake(sim, "k_key"), "on the shelf still counts as having it")
	reopen(sim, now)
	shelf = sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "keepsake_shelf")[0]
	check(Shelf.shows(shelf).size() == 6, "the shelf is saved as it was")
	shelf.id = "hung_keepsake_shelf"
	check(Shelf.fit_in(sim, shelf) == 2 and Shelf.shows(shelf).size() == 4 and sim.state.bag.keepsakes.size() == 3, "on a wall it has room for four, and the rest are in the satchel: %s" % [sim.state.bag.keepsakes])
	check(Shelf.fit_in(sim, shelf) == 0, "once")
	sim.put_away(shelf)
	check(sim.state.bag.keepsakes.size() == 7, "putting the shelf away loses nothing: %s" % [sim.state.bag.keepsakes])

	_pots_on_a_shelf(now)

	var seen := []
	sim = fresh()
	sim.happened.connect(func(kind: String, id: String) -> void: if kind == "wonder": seen.append(id))
	for i in 5:
		grow(sim, "moonflower", Vector2i(i, 0), START)
	now = START + 200.0 * H
	reopen(sim, now)
	sim.by_night = false
	Tales.step(sim, now + 60)
	check("answering_lights" not in seen, "no lights by day")
	sim.by_night = true
	Tales.step(sim, now + 1)
	check("answering_lights" not in seen, "nor in the first seconds")
	Tales.step(sim, now + 60)
	Tales.step(sim, now + 61)
	check(seen.count("answering_lights") == 1, "five moonflowers are answered once a night")
	own(sim, "shell_chime", Vector2i(2, 2), now)
	sim.state.crab.place = "sounding_caves"
	sim.state.crab.arrived_utc = now
	Tales.step(sim, now + 62)
	Tales.step(sim, now + 63)
	check(seen.count("cave_song") == 1, "the caves join in once a landing")
	for id: String in content.places:
		sim.state.places.get_or_add(id, {"visits": 0, "spots": [], "refills_utc": null}).visits = 1
	sim.state.crab.next_place = "grass_shoulder"
	sim.state.created_utc = now - 20.0 * 24.0 * H
	sim._depart(now + 60)
	for i in 100:
		Tales.step(sim, now + 60 + i * sim.walk_seconds() / 100.0)
	check(seen.count("other_shell") == 1, "the other shell passes once in a walk")


## Everything that can turn up has words for it.
func test_everything_said() -> void:
	var words: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/words.json"))
	content.give_words(words)
	for group: String in ["plants", "objects", "secrets"]:
		for id: String in content.get(group):
			check(words[group].has(id) or id == "s_teapot", "words for %s" % id)
	for id: String in content.creatures:
		check(words.creatures_ashore.has(id) and words.creatures_home.has(id), "words for %s" % id)
	for id: String in content.secrets.keys() + Tales.ODD:
		check(words.keepsakes.has(id), "words for keeping %s" % id)
	for id: String in Tales.ODD + ["driftwood", "stone", "fibre"]:
		check(words.tales.odd.has(id), "words for the gull leaving %s" % id)
	for id: String in Stories.CHOICES:
		check(words.choices[id].options.size() == 2 and words.choices[id].results.size() == 2, "words for %s" % id)
	for id: String in Guide.MET_AT:
		check(words.guide.has(id) and words.nipper.chat.has(id), "Nipper can talk about %s" % id)
	for id: String in ["gap", "garden", "ines", "stones", "stone", "nell", "boat", "socks", "sock", "pair", "doorstep"]:
		check(words.guide.has(id), "Nipper has an idea about %s" % id)
	var used := RegEx.create_from_string("(?:tales\\.|say\\(\")(\\w+)")
	for file: String in ["res://play/stories.gd", "res://play/uses.gd"]:
		for hit: RegExMatch in used.search_all(FileAccess.get_file_as_string(file)):
			if hit.get_string(1) not in ["say", "gd"] and not hit.get_string(1).ends_with("_"):
				check(words.tales.has(hit.get_string(1)), "%s says %s" % [file, hit.get_string(1)])


func test_pieces() -> void:
	var slowest := 0
	for id: String in content.objects:
		if content.objects[id].phase != "first":
			continue
		var whole: int = ObjectModels.whole(id).surface_get_array_index_len(0)
		var began := Time.get_ticks_usec()
		var pieces := ObjectModels.pieces(id)
		slowest = maxi(slowest, Time.get_ticks_usec() - began)
		var total := 0
		for p: Dictionary in pieces:
			total += p.mesh.surface_get_array_index_len(0)
			check(Chores.TAKES.has(p.how), "%s has a way to go in: %s" % [id, p.how])
		check(total == whole, "the %s adds up (%d of %d)" % [id, total, whole])
		var kinds := pieces.map(func(p: Dictionary) -> String: return p.how)
		var expect: Array = {"fence": ["post", "post", "rope"], "table": ["lay", "lay", "lay", "lay"], "bench": ["post", "post", "lay", "lay"],
			"tarp_shelter": ["post", "post", "lay", "drape", "rope", "light"], "path": ["set", "set", "set"]}.get(id, kinds)
		check(kinds == expect, "the %s goes together in order: %s" % [id, kinds])
	for id: String in content.plants:
		check(PlantModels.pieces(id).size() == 2, "%s is soil and a seedling" % id)
	print("        slowest to take apart: %.1f ms" % (slowest / 1000.0))


## A seedling an animal waits for turns up at the next place it grows, and a walk that is skipped ends where it would have.
func test_wanted_and_skipped() -> void:
	for run in 20:
		var sim := fresh(run + 1)
		sim.state.crab.place = "river_mouth"
		sim.go_ashore(START)
		sim.come_home(START)
		for id: String in ["taro", "nest_fern"]:
			sim.state.bag.seeds[id] = 3
		check(Guide.wanted_plants(sim) == ["moonflower"], "the moths wait for moonflowers: %s" % [Guide.wanted_plants(sim)])
		sim.state.places.river_mouth.spots = []
		check(sim.new_seed(["forest"], "river_mouth") == "seed:moonflower", "and one turns up")
		check("river_mouth" in sim.plant_places("moonflower"), "where he says")
		var now := START + 100.0 * 3600.0
		sim.state.crab.merge({"state": "walking", "next_place": "long_sand", "walk_started_utc": now, "walks": 3}, true)
		check(sim.skip_walk(now + 5.0) and not sim.skip_walk(now + 5.1), "once is enough")
		check(sim.is_walking(), "it still walks the last of it")
		sim.tick(now + 14.0)
		check(not sim.is_walking() and sim.state.crab.place == "long_sand", "and is there")


## The engine's own answer is an hour out where the zone is some hours and a half behind. The clock's is right everywhere.
func test_one_time_zone() -> void:
	var folders := ["res://"]
	while not folders.is_empty():
		var at: String = folders.pop_back()
		for folder in DirAccess.get_directories_at(at):
			if folder != "tests" and not folder.begins_with("."):
				folders.append(at.path_join(folder))
		for file in DirAccess.get_files_at(at):
			if file.ends_with(".gd"):
				check("get_time_zone_from_system" not in FileAccess.get_file_as_string(at.path_join(file)), "%s asks GameClock.zone() how far the phone is from UTC" % file)


## What somebody made on the wheel stands on a shelf just as it is, and always comes back.
func _pots_on_a_shelf(now: float) -> void:
	var sim := fresh()
	var shelf := own(sim, "keepsake_shelf", Vector2i(3, 3), now)
	var vase := {"id": "clay_vase", "from_place": "long_sand", "skin": null, "look": Pottery.tidy({"rings": Pottery.form("pot"), "glaze": "white", "bands": [[0.5, "white"]]})}
	var nest := {"id": "clay_nest", "from_place": "long_sand", "skin": null, "look": Pottery.tidy({"rings": Pottery.form("nest")}), "egg": true}
	var bag: Array = sim.state.bag.stored_items
	bag.clear()
	bag.append_array([vase.duplicate(true), nest.duplicate(true)])
	sim.state.bag.keepsakes = ["k_key", "k_button"]
	check(Shelf.pots_in_satchel(sim).size() == 1 and not Shelf.set_at(sim, shelf, 1, "stored", Sim.look_key(nest)), "a nest with an egg in it stays where it is")
	check(Shelf.set_at(sim, shelf, 5, "stored", Sim.look_key(vase)) and bag.size() == 1, "a vase goes on the lowest board")
	check(not Shelf.set_at(sim, shelf, 5, "keepsake", "k_key") and Shelf.set_at(sim, shelf, 0, "keepsake", "k_key"), "and has that place to itself")
	reopen(sim, now)
	shelf = sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "keepsake_shelf")[0]
	bag = sim.state.bag.stored_items
	var vases := func() -> int: return sim.stored_count("clay_vase")
	check(Pottery.tidy(Shelf.at(shelf, 5).get("thing", {}).get("look")) == vase.look, "it is saved with its look: %s" % [shelf])
	var told := Friends.tidy_thing(shelf.merged({"by": ["n_fern"]}), sim.content)
	check(Pottery.tidy(Shelf.at(told, 5).get("thing", {}).get("look")) == vase.look, "and friends see the same: %s" % [told])
	var older: Dictionary = shelf.duplicate(true)
	older.merge({"shows": ["k_key", "k_button"], "spots": [0, 5]}, true)
	check(Shelf.at(older, 5).id == "k_button" and Shelf.pots(older).is_empty(), "a find an older build put in its place is what shows")
	Shelf.clear(sim, older)
	check(vases.call() == 1, "and the vase isn't lost")
	bag.pop_back()
	sim.state.bag.keepsakes = []
	shelf.id = "hung_keepsake_shelf"
	check(Shelf.fit_in(sim, shelf) == 1 and not shelf.has("pots") and vases.call() == 1, "no place for it on a wall, so it is in the satchel")
	check(Shelf.set_at(sim, shelf, 3, "stored", Sim.look_key(bag[-1])), "and can go on another board")
	check(Shelf.take_at(sim, shelf, 3).get("kind") == "stored" and vases.call() == 1 and Shelf.at(shelf, 3).is_empty(), "a touch takes it back")
	check(Shelf.set_at(sim, shelf, 2, "stored", Sim.look_key(bag[-1])), "up again")
	sim.put_away(shelf)
	check(vases.call() == 1 and not bag[-1].has("pots") and sim.state.bag.keepsakes == ["k_key"], "put away, the shelf hands everything back: %s %s" % [bag, sim.state.bag.keepsakes])
