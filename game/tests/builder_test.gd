extends SceneTree
## Somebody who builds for three hours without a break, by the game's own rules: down to the beach, everything picked up,
## as much made as there is wood for, and on to the next place. There must be something to take on every beach for whoever
## goes round the island. A beach picked bare stays bare for half an hour, and then the next one along is full. Also what grows back (core/patches.gd). Draws nothing. Run with:
## godot --headless --path game -s res://tests/builder_test.gd

const START := 1_798_000_000.0
const MIN := 60.0
var failures := 0
var content := Content.new()


func _init() -> void:
	Story.switch(false)  # The old beginning. With the story: story_hour_test.gd and story_test.gd.


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FAILED: " + what)


func _initialize() -> void:
	for test: String in ["round_the_island", "one_beach", "last_thing", "patches", "older_home"]:
		var before := failures
		call("test_" + test)
		print(("ok      " if failures == before else "FAILED  ") + test)
	quit(1 if failures else 0)


func home() -> Sim:
	var sim := Sim.new(content, 5)
	sim.start_new(START)
	for step: String in ["water", "shore", "made", "planted", "nudged"]:
		sim.mark_seen(step)
	sim.state.visit.number = 2
	return sim


## Everything that is there, down to the last stone. Returns how many things that was.
func gather(sim: Sim, now: float) -> int:
	var place := sim.here()
	var took := 0
	for i in sim.pickups(place, now).size():
		took += int(sim.take(place, i, now) != "")
	for id: String in Patches.of(sim, place):
		took += int(not Patches.take(sim, place, id, now).is_empty())
	return took


## The dearest they can, over and over, and put straight away: this is about wood, not about room.
func build(sim: Sim) -> int:
	var made := 0
	while made < 200:
		var can: Array = content.objects.keys().filter(sim.can_make)
		if can.is_empty():
			return made
		can.sort_custom(func(a: String, b: String) -> bool: return cost(a) > cost(b))
		sim.make(can[0])
		made += 1
	return made


func cost(id: String) -> int:
	return content.objects[id].cost.values().reduce(func(sum: int, n: int) -> int: return sum + n, 0)


func test_round_the_island() -> void:
	var sim := home()
	var now := START
	var least := 99
	var stops := 0
	var made := 0
	var idle := 0
	var got := {"driftwood": 0, "stone": 0, "fibre": 0}
	var came := {}
	while now < START + 180 * MIN:
		sim.tick(now)
		check(sim.go_ashore(now), "the crab has stopped")
		var took := gather(sim, now + MIN)
		if sim.content.inland_of(sim.state.crab.place) != "":
			sim.walk_in(now + MIN)
			took += gather(sim, now + 2 * MIN)
		sim.come_home(now + 3 * MIN)
		for kind: String in got:
			got[kind] += int(sim.state.bag.materials.get(kind, 0))
		least = mini(least, took)
		stops += 1
		var some := build(sim)
		made += some
		for kind: String in got:
			got[kind] -= int(sim.state.bag.materials.get(kind, 0))
		idle += int(some == 0)
		came[sim.state.crab.place] = now
		var near: Array = content.neighbours(sim.state.crab.place)
		near.sort_custom(func(a: String, b: String) -> bool: return came.get(a, 0.0) < came.get(b, 0.0))
		check(sim.full_nearby(now + 4 * MIN) == near[0], "Nipper names the way they are going: %s" % near[0])
		check(sim.go_to(near[0], now + 4 * MIN), "off to the next place")
		now += 4 * MIN
		for i in 200:
			if sim.state.crab.place == near[0] and not sim.is_walking():
				break
			now += 5.0
			sim.tick(now)
	print("        %d stops, at least %d things at each, %d things made of %s" % [stops, least, made, got])
	check(stops >= 20, "three hours of it (%d stops)" % stops)
	check(least >= 4, "no beach is ever empty (%d)" % least)
	check(idle <= 1, "there is something to make after nearly every stop (%d without)" % idle)


## Staying put isn't rewarded with a beach that fills up as fast as it is emptied, and there is always somewhere better to be.
func test_one_beach() -> void:
	var wait: float = content.rules.gathering.beach_back_minutes
	check(wait >= 25.0 and wait <= 35.0, "about half an hour, as was asked for")
	for place: String in content.landings():
		var sim := home()
		sim.state.crab.place = place
		sim.state.crab.leaves_utc = START + 99 * 3600.0
		var last := START
		var fills := 0
		for minute in 180:
			var now := START + minute * MIN
			sim.go_ashore(now)
			if gather(sim, now) > 0:
				check(minute == 0 or now - last >= wait * MIN - 1.0, "%s isn't full again after %d minutes" % [place, (now - last) / MIN])
				last = now
				fills += 1
			else:
				check(now - last < wait * MIN, "%s is full again after half an hour" % place)
				var line: Array = Guide.ideas(sim, now).filter(func(i: Dictionary) -> bool: return i.id == "bare")
				check(line.size() == 1 and "plenty at" in line[0].words.when, "and until then Nipper says where there is more: %s" % [line])
			sim.come_home(now)
			sim.state.crab.leaves_utc = START + 99 * 3600.0
		check(fills == 6, "%s filled up %d times in three hours" % [place, fills])


## One thing taken puts it off, whatever is left, and somebody who only looks finds it as it was.
func test_last_thing() -> void:
	var sim := home()
	sim.go_ashore(START)
	var first := float(sim.state.places.long_sand.refills_utc)
	sim.take("long_sand", 0, START + 10 * MIN)
	check(is_equal_approx(float(sim.state.places.long_sand.refills_utc), first + 10 * MIN), "the wait is counted from the last thing taken")
	check(sim.take("long_sand", 0, START + 20 * MIN) == "" and is_equal_approx(float(sim.state.places.long_sand.refills_utc), first + 10 * MIN), "and not from a touch that takes nothing")
	sim.pickups("long_sand", first + 5 * MIN)
	check(sim.state.places.long_sand.spots[0].taken, "so it isn't laid out afresh before then")
	sim.pickups("long_sand", first + 10 * MIN)
	check(not sim.state.places.long_sand.spots[0].taken, "but it is then")


func test_patches() -> void:
	var sim := home()
	sim.go_ashore(START)
	var wood := int(sim.state.bag.materials.driftwood)
	check(Patches.take(sim, "long_sand", "patch_wood", START).n == int(content.rules.gathering.patch_gives.driftwood) and int(sim.state.bag.materials.driftwood) == wood + int(content.rules.gathering.patch_gives.driftwood), "an armful of wood")
	check(Patches.take(sim, "long_sand", "patch_wood", START + 5.0).is_empty(), "and then it has to grow back")
	sim.pickups("long_sand", START + 40 * MIN)
	check(sim.state.places.long_sand.picked.has("patch_wood"), "a new tide doesn't change that")
	check(Patches.is_ready(sim, "long_sand", "patch_wood", START + Patches.back(sim)), "which it does")
	sim.tick(START + 60 * MIN)
	Patches.take(sim, "long_sand", "patch_wood", START + 60 * MIN)
	sim.tick(START - 24 * 60 * MIN)
	check(Patches.is_ready(sim, "long_sand", "patch_wood", START - 24 * 60 * MIN + Patches.back(sim)), "also when the phone's clock goes back")
	# The moths' flower: known, in one place, and there as often as it is wanted.
	sim = home()
	sim.state.crab.place = "river_mouth"
	sim.go_ashore(START)
	check(Patches.places_of(sim, "moonflower") == ["river_mouth"] and Names.known(sim, "moonflower"), "moonflower has a place of its own")
	for spot: Dictionary in sim.state.places.river_mouth.spots:
		spot.taken = true
	var idea: Array = Guide.ideas(sim, START).filter(func(i: Dictionary) -> bool: return i.id == "wanted")
	check(not idea.is_empty(), "and Nipper points to what grows there for whoever waits for it")
	for i in 5:
		check(not Patches.take(sim, "river_mouth", "patch_flower", START + i * Patches.back(sim)).is_empty(), "moonflower, time %d" % i)
	check(int(sim.state.bag.gifts.moonflower) == 5 and int(sim.state.bag.seeds.moonflower) == 3, "five flowers, and seeds until there are three")
	# The first evening is as it was.
	sim = Sim.new(content, 5)
	sim.start_new(START)
	sim.go_ashore(START)
	check(Patches.of(sim, "long_sand").is_empty() and sim.state.places.long_sand.spots.size() == 9, "nothing extra before the first thing is made")


func test_older_home() -> void:
	for file: String in ["home_20261222", "home_full"]:
		var saved := SaveFile.decode(FileAccess.get_file_as_string("res://tests/%s.json" % file))
		var now := float(saved.last_seen_utc) + 60.0
		var sim := Sim.new(content, 2)
		sim.resume(saved, now)
		sim.mark_seen("made")
		for place: String in sim.state.places.keys():
			for id: String in Patches.of(sim, place):
				check(Patches.is_ready(sim, place, id, now), "%s at %s is ready in an older home" % [id, place])
				check(not Patches.take(sim, place, id, now).is_empty(), "and can be taken")
		sim.state.places.long_sand.refills_utc = now + 12 * 60 * MIN
		sim.pickups("long_sand", now)
		sim.pickups("long_sand", now + 31 * MIN)
		check(Guide.left_lying(sim, "long_sand") >= 8 and float(sim.state.places.long_sand.refills_utc) > now + 60 * MIN, "a beach an early build left bare for half a day is full in half an hour")
		sim.resume(SaveFile.decode(SaveFile.encode(sim.state)), now + 10.0)
		check(sim.state.places.keys().all(func(p: String) -> bool: return Patches.of(sim, p).keys().all(func(id: String) -> bool: return not Patches.is_ready(sim, p, id, now + 10.0))), "what was picked is saved")
