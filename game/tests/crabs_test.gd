extends SceneTree
## Checks the rules of the small crabs without drawing anything:
## godot --headless --path game -s res://tests/crabs_test.gd

const H := 3600.0
const START := 1_798_000_000.0
var failures := 0
var content := Content.new()


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FAILED: " + what)


func home(seed_value := 5, with := content) -> Sim:
	var sim := Sim.new(with, seed_value)
	sim.start_new(START)
	return sim


func reopen(sim: Sim, now: float) -> void:
	sim.resume(SaveFile.decode(SaveFile.encode(sim.state)), now)


func put(sim: Sim, id: String, tile: Vector2i, now := START) -> Dictionary:
	sim.state.bag.stored_items.append({"id": id, "from_place": "long_sand", "skin": null})
	var item := sim.place_stored(id, tile, 0, now)
	check(not item.is_empty(), "put %s at %s" % [id, tile])
	return item


## A crab at home without looking for it.
func crab(sim: Sim, kind := "biscuit", now := START, shared := -1) -> Dictionary:
	sim.crabs.data.waiting.long_sand = {"kind": kind, "glaze": 0, "from_utc": now, "met": false, "shell": ""}
	sim.crabs.meet("long_sand", now)
	var c := sim.crabs.bring_home("long_sand", now)
	if shared >= 0:
		c.shared = shared
	return c


func _initialize() -> void:
	for test: String in ["odds", "not_at_first", "beaches", "sure_ways", "bringing_home", "days", "growing", "line", "changing", "old_home", "clock", "watering", "watching", "bringing", "helping_saved", "saving"]:
		var before := failures
		call("test_" + test)
		print(("ok      " if failures == before else "FAILED  ") + test)
	quit(1 if failures else 0)


## Ten thousand meetings, going round the coast with a new shell each time.
func test_odds() -> void:
	for run: Array in [["the whole island", content, ["long_sand", "river_mouth", "green_pool", "grass_shoulder", "sounding_caves", "washing_cove"]]]:
		var sim := home(11, run[1])
		sim.crabs.kinds = sim.crabs.kinds.duplicate(true)
		for k: Dictionary in sim.crabs.kinds.values():
			k.erase("sure_way")
		var count := {}
		var gap := {"uncommon": 0, "rare": 0, "once_in_a_tide": 0}
		var worst := gap.duplicate()
		var now := START
		for i in 10000:
			now += 20.0 * H
			var place: String = run[2][i % run[2].size()]
			check(sim.crabs.waiting_at(place, now).kind != "", "there is always somebody")
			if i % 7 == 3:  # Another beach is looked at before this one's shell is touched.
				sim.crabs.waiting_at(run[2][(i + 1) % run[2].size()], now)
			var got: Dictionary = sim.crabs.meet(place, now)
			var rarity: String = sim.crabs.kinds[got.kind].rarity
			check(place in sim.crabs.kinds[got.kind].where, "%s lives at %s" % [got.kind, place])
			count[rarity] = int(count.get(rarity, 0)) + 1
			for r: String in gap:
				gap[r] = 0 if Crabs.ORDER.find(rarity) >= Crabs.ORDER.find(r) else gap[r] + 1
				worst[r] = maxi(worst[r], gap[r])
			sim.crabs.wave_off(place, now)
		for r: String in gap:
			# Where nobody that rare lives, it waits for the next beach.
			check(worst[r] < int(sim.crabs.rules.at_least[r]) + 2, "never more than %d without %s or better: %d" % [sim.crabs.rules.at_least[r], r, worst[r]])
		# The guarantees lift the rarer ones a little above their plain chance.
		check(count.common in range(5000, 6400) and count.uncommon in range(2500, 3700) and count.rare in range(700, 1500) and count.once_in_a_tide in range(180, 620), "%s: %s" % [run[0], count])
		print("        %s: %s, longest without: %s" % [run[0], count, worst])


## Nobody has the rarest of all on their first beach.
func test_not_at_first() -> void:
	for s in 300:
		var sim := home(s + 1)
		for i in 8:
			sim.crabs.waiting_at("long_sand", START + i * 21.0 * H)
			var got: Dictionary = sim.crabs.meet("long_sand", START + i * 21.0 * H)
			sim.crabs.wave_off("long_sand", START + i * 21.0 * H)
			check(int(sim.crabs.rules.not_before.get(sim.crabs.kinds[got.kind].rarity, 0)) < sim.crabs.data.book.size(), "%s came as number %d" % [got.kind, i + 1])


func test_beaches() -> void:
	for s in 60:
		var sim := home(s + 1)
		sim.go_ashore(START)
		var here := sim.crabs.waiting_at("long_sand", START)
		check(sim.crabs.kinds.has(here.kind), "the first beach has somebody")
		check(sim.crabs.waiting_at("long_sand", START + 19 * H) == here, "the same one for a while")
		var got := sim.crabs.meet("long_sand", START + 60)
		check(got.new and sim.crabs.data.book.has(got.kind) and sim.crabs.data.meetings == 1, "met, and in the book")
		sim.crabs.meet("long_sand", START + 90)
		check(sim.crabs.data.meetings == 1, "meeting the same one again does not count")
		check(sim.crabs.waiting_at("long_sand", START + 60).kind == got.kind, "not now leaves it there")
		var rare: bool = Crabs.ORDER.find(sim.crabs.kinds[got.kind].rarity) >= 2
		sim.crabs.waiting_at("long_sand", START + 21 * H)
		check(not rare or sim.crabs.data.waiting.long_sand.kind == got.kind, "a rare one waits")
		sim.crabs.bring_home("long_sand", START + 22 * H)
		check(sim.crabs.waiting_at("long_sand", START + 22 * H).kind == "", "then the beach is empty")
		check(sim.crabs.waiting_at("long_sand", START + 43 * H).kind != "", "until the next day")
	var sim := home(3)
	var found := 0
	for i in 400:
		found += int(sim.crabs.waiting_at("long_sand", START + i * 20 * H).shell != "")
		sim.crabs.take_shell("long_sand")
	check(found in range(160, 240), "a bigger shell on half the beaches: %d of 400" % found)
	check(sim.stored_count("shell_smooth") + sim.stored_count("shell_ridged") == found, "and they go in the satchel")


func test_sure_ways() -> void:
	var ways := {
		"garden": ["green_pool", func(sim: Sim) -> void:
			for i in 10:
				_grown(sim, "taro", i)],
		"ember": ["river_mouth", func(sim: Sim) -> void:
			for i in 7:
				sim.crabs.saw("dishes", "dish_%d" % (i % 5))],
		"frost": ["iceberg", func(sim: Sim) -> void: sim.crabs.saw("iceberg_warm")],
		"musicbox": ["sounding_caves", func(sim: Sim) -> void: put(sim, "shell_chime", Vector2i(5, 5))],
		"moonmilk": ["long_sand", func(sim: Sim) -> void:
			for i in 4:
				_grown(sim, "moonflower", i)],
		"stargazer": ["long_sand", func(sim: Sim) -> void:
			for i in 2:
				sim.crabs.saw("whale_over")],
		"lantern_keeper": ["river_mouth", func(sim: Sim) -> void:
			sim.choose("c_lamp", "dark", START)
			for i in 4:  # The fifth is already there.
				put(sim, "lantern", Vector2i(1 + i, 5))],
		"little_giant": ["washing_cove", func(sim: Sim) -> void: sim.state.wonders.other_shell = START],
	}
	for id: String in home().crabs.kinds:
		var kind: Dictionary = home().crabs.kinds[id]
		check(kind.has("sure_way") == (kind.rarity in ["rare", "once_in_a_tide"]), "%s has a sure way if it is rare" % id)
		check(kind.has("sure_way") == ways.has(id), "%s is tested" % id)
	for id: String in ways:
		var sim := home(9, content)
		var place: String = ways[id][0]
		check(not sim.crabs.is_earned(id, "night"), "%s is not earned at first" % id)
		sim.crabs.waiting_at(place, START)
		ways[id][1].call(sim)
		check(sim.crabs.is_earned(id, "night"), "%s is earned" % id)
		check(sim.crabs.waiting_at(place, START + 60, "night").kind == id, "%s is waiting at %s" % [id, place])
		sim.crabs.meet(place, START + 60)
		check(sim.crabs.data.book.has(id) and sim.crabs.earned_at(place, "night") == "", "%s comes this way once" % id)
	var sim := home(9, content)
	sim.state.rooms = {"1": {"items": [{"id": "shell_chime", "uid": 900, "tile": [20, 0], "turn": 0}], "plants": [], "terraces": ["room_hut"], "next_uid": 901}}
	check(sim.crabs.is_earned("musicbox") and Tales.has_chime(sim), "a chime in a hut is a chime at home")
	sim.state.rooms = {}
	for i in 4:
		_grown(sim, "moonflower", i)
	check(sim.crabs.earned_at("long_sand", "day") == "" and sim.crabs.earned_at("long_sand", "dusk") == "moonmilk", "moonmilk only by dark light")
	sim.state.wonders.whale_over = START
	sim.crabs.saw("whale_over")
	check(sim.crabs.is_earned("stargazer"), "an old home that saw the whale needs to see it once more")


func _grown(sim: Sim, id: String, i: int) -> void:
	var plant := sim._add_plant(id, Vector2i(i % 6, 4 + i / 6), "river_mouth", START)
	plant.stage = 2


func test_bringing_home() -> void:
	var sim := home()
	for i in 8:
		var c := crab(sim, sim.crabs.kinds.keys()[i])
		check(c.out == (i < 6), "six are out, the rest are in the nook")
	check(sim.stored_count("crab_nook") == 1, "one nook, once")
	check(not sim.crabs.set_out(sim.crabs.by_uid(7), true), "no room for a seventh")
	check(sim.crabs.set_out(sim.crabs.by_uid(1), false) and sim.crabs.set_out(sim.crabs.by_uid(7), true), "but they can swap")
	check(sim.crabs.companion().is_empty(), "nobody comes along on the first day")
	sim.crabs.by_uid(2).shared = 5
	check(int(sim.crabs.companion().uid) == 2, "the one who knows you best does")
	sim.crabs.data.walking_uid = 3
	check(int(sim.crabs.companion().uid) == 3, "or whoever you ask")
	sim.crabs.data.walking_uid = -1
	check(sim.crabs.companion().is_empty(), "or nobody")
	check(not sim.can_make("crab_nook") and not sim.can_make("shell_smooth"), "these can only be found")


func test_days() -> void:
	var sim := home()
	var c := crab(sim)
	sim.tick(START + 10)
	check(c.shared == 1, "the first day counts once")
	for i in 5:
		sim.crabs.be_kind(c, START + 20 + i)
	check(c.shared == 2, "and twice with kindness, however much")
	sim.tick(START + 24 * H)
	check(c.shared == 3, "another day")
	reopen(sim, START + 24 * 40 * H)
	check(sim.crabs.mine()[0].shared == 4, "weeks away cost nothing and count as nothing")
	sim.crabs.set_out(sim.crabs.mine()[0], false)
	sim.tick(START + 24 * 44 * H)
	check(sim.crabs.mine()[0].shared == 4, "a day in the nook is not shared")


func test_growing() -> void:
	var sim := home()
	var c := crab(sim)
	var shell := put(sim, "shell_smooth", Vector2i(5, 5))
	sim.tick(START + 10)
	check(c.ready_utc == null, "a new one has no need of it")
	c.shared = 3
	sim.tick(START + 20)
	check(sim.crabs.wants_shell(c) and c.for_uid == shell.uid, "it has its eye on the shell")
	check(sim.crabs.ready_shell(START + 7 * H) == -1 and sim.crabs.swap(int(shell.uid), START + 7 * H).is_empty(), "but takes its time")
	sim.put_away(shell)
	sim.tick(START + 7 * H)
	check(c.ready_utc == null, "taking the shell away calls it off")
	shell = sim.place_stored("shell_smooth", Vector2i(5, 5), 0, START + 8 * H)
	sim.tick(START + 8 * H)
	reopen(sim, START + 17 * H)
	c = sim.crabs.mine()[0]
	var uid := sim.crabs.ready_shell(START + 17 * H)
	check(uid == int(shell.uid), "ready after eight hours")
	check(sim.crabs.swap(uid, START + 17 * H).size() == 1 and c.age == "grown" and c.shell == "", "grown")
	check(not sim.state.home.items.any(func(i: Dictionary) -> bool: return i.id == "shell_smooth"), "the shell is in use")
	check(sim.crabs.data.book.biscuit.stamps == ["little", "grown"], "two stamps")
	c.shared = 400
	for i in 30:
		sim.tick(START + (20 + 24 * i) * H)
	check(c.age == "grown", "without a shell it stays as it is")


func test_line() -> void:
	var sim := home()
	var a := crab(sim, "biscuit", START, 4)
	var b := crab(sim, "pebble", START, 12)
	var d := crab(sim, "dapple", START, 12)
	d.age = "grown"
	var not_yet := crab(sim, "teacup", START, 0)
	put(sim, "shell_ridged", Vector2i(5, 5))
	sim.tick(START + 1)
	var uid := sim.crabs.ready_shell(START + 9 * H)
	var line := sim.crabs.swap(uid, START + 9 * H)
	check(line == [d, a, b], "biggest first")
	check(d.age == "grand" and d.shell == "ridged" and a.age == "grown" and b.age == "grown" and not_yet.age == "little", "one shell moves the whole line")


func test_changing() -> void:
	var sim := home()
	var c := crab(sim, "biscuit", START, 20)
	c.age = "grand"
	c.shell = "smooth"
	put(sim, "shell_smooth", Vector2i(5, 5))
	sim.tick(START + 1)
	check(c.for_uid == -1, "it has that shape already")
	var other := put(sim, "shell_ridged", Vector2i(4, 5))
	var small := crab(sim, "pebble")
	sim.tick(START + 2)
	check(c.for_uid == -1, "and leaves the other for somebody smaller")
	sim.crabs.set_out(small, false)
	sim.tick(START + 3)
	check(c.for_uid == other.uid, "unless nobody is")
	sim.crabs.swap(int(other.uid), START + 9 * H)
	check(c.shell == "ridged" and c.age == "grand", "then it changes")


func test_old_home() -> void:
	var saved := SaveFile.decode(FileAccess.get_file_as_string("res://tests/home_20261222.json"))
	check(not saved.is_empty() and not saved.has("crabs"), "a home from before there were crabs")
	var sim := Sim.new(content, 2)
	var now: float = saved.last_seen_utc + 30 * H
	sim.resume(saved, now)
	sim.tick(now + 1)
	check(sim.crabs.mine().is_empty(), "opens with an empty book")
	var place: String = sim.state.crab.place
	sim.go_ashore(now + 2)
	check(sim.crabs.kinds.has(sim.crabs.waiting_at(place, now + 2).kind), "and its first beach has somebody")
	sim.crabs.meet(place, now + 3)
	check(not sim.crabs.bring_home(place, now + 4).is_empty(), "who comes home")


func test_clock() -> void:
	var sim := home()
	var c := crab(sim, "biscuit", START, 3)
	put(sim, "shell_smooth", Vector2i(5, 5))
	sim.tick(START + 10)
	sim.crabs.waiting_at("river_mouth", START + 10)
	var had: int = c.shared
	sim.tick(START - 100 * H)
	check(c.shared >= had, "a clock moved back takes no day away")
	check(c.ready_utc < START - 91 * H and sim.crabs.data.waiting.river_mouth.from_utc < START - 99 * H, "and no wait gets longer")


## Plants in a row that want water.
func thirsty_home(n: int) -> Sim:
	var sim := home()
	sim.state.home.plants.clear()
	for item: Dictionary in sim.state.home.items.duplicate():
		if Sim.tile_of(item).y in [4, 5]:
			sim.state.home.items.erase(item)
	for x in n:
		sim.state.bag.seeds.taro = 1
		check(not sim.plant_seed("taro", Vector2i(x, 4), START).is_empty(), "planted at %d" % x)
	return sim


func test_watering() -> void:
	var sim := thirsty_home(6)
	var plain := crab(sim, "moss", START, 0)
	check(not CrabHelp.would(sim, plain, "water"), "a crab that has only just come doesn't think of it")
	plain.shared = 4
	check(CrabHelp.would(sim, plain, "water") and CrabHelp.dares(sim, plain) and not CrabHelp.would(sim, plain, "bring"), "one that knows the player does what its kind likes, and nothing else")
	check(CrabHelp.level(plain, "water") == 0, "and still has to learn it")
	var levels := []
	for i in 16:
		var reached := CrabHelp.did_water(sim, plain, START + i)
		if reached > 0:
			levels.append([i + 1, reached])
	check(levels == [[3, 1], [8, 2], [16, 3]], "it gets better three times: %s" % [levels])
	var bold := crab(sim, "mudpie", START, 4)
	for i in 2:
		CrabHelp.did_water(sim, bold, START)
	check(CrabHelp.level(bold, "water") == 1, "a bold one needs fewer")
	check(CrabHelp.thirsty(sim, Vector2i(0, 5), CrabHelp.CAN[3]).size() == 6 and CrabHelp.thirsty(sim, Vector2i(0, 5), 3).map(func(p: Dictionary) -> int: return Sim.tile_of(p).x) == [0, 1, 2], "along the row, the nearest first")
	check(not CrabHelp.is_due(sim, "water", START + 60.0) and CrabHelp.is_due(sim, "water", START + 700.0), "not one after another")
	CrabHelp.let_rest(sim, plain, true)
	check(not CrabHelp.would(sim, plain, "water") and CrabHelp.level(plain, "water") == 3, "asked to stop it stops, and forgets nothing")
	CrabHelp.let_rest(sim, plain, false)
	check(CrabHelp.would(sim, plain, "water"), "and can be asked again")
	for id: String in sim.crabs.kinds:
		var kind: Dictionary = sim.crabs.kinds[id]
		check(not kind.helps.is_empty() and kind.helps.all(func(job: String) -> bool: return job in CrabHelp.JOBS) and kind.get("learns", "") in ["", "bold", "shy", "company"], "the %s crab likes something" % id)
	for place: String in ["long_sand", "river_mouth", "green_pool"]:
		for job: String in CrabHelp.JOBS:
			check(sim.crabs.kinds.values().any(func(k: Dictionary) -> bool: return place in k.where and k.rarity == "common" and job in k.helps), "somebody common at %s likes to %s" % [place, job])


func test_watching() -> void:
	var sim := thirsty_home(2)
	var shy := crab(sim, "pebble", START, 4)
	check(not CrabHelp.dares(sim, shy) and CrabHelp.looks_on(sim, shy) == "you", "a shy one watches first")
	for i in 3:
		CrabHelp.looked_on(sim, shy)
	check(CrabHelp.dares(sim, shy) and CrabHelp.looks_on(sim, shy) == "", "three times, and then it dares")
	check(CrabHelp.did_water(sim, shy, START) == 1, "and can do it at once")
	var likes_company := crab(sim, "straw", START, 4)
	check(CrabHelp.looks_on(sim, likes_company) == "crab", "one that likes company watches another crab")
	shy.out = false
	check(CrabHelp.looks_on(sim, likes_company) == "you", "or the player when nobody else can")
	for i in 2:
		CrabHelp.looked_on(sim, likes_company, true)
	check(CrabHelp.dares(sim, likes_company), "and dares sooner")


func test_bringing() -> void:
	var sim := home()
	var bag: Dictionary = sim.state.bag.materials
	var c := crab(sim, "button", START, 0)
	check(CrabHelp.load_of(sim, c).is_empty(), "nothing from somebody who has only just come")
	c.shared = 2
	bag.merge({"driftwood": 0, "stone": 5}, true)
	check(CrabHelp.load_of(sim, c) == {"what": "driftwood", "n": 1}, "nothing the player hasn't found yet: %s" % CrabHelp.load_of(sim, c))
	sim.state.bag.material_sources.shells = "long_sand"
	check(CrabHelp.load_of(sim, c) == {"what": "shells", "n": 2}, "something small from its own shore")
	for i in 4:
		CrabHelp.did_bring(sim, c, CrabHelp.load_of(sim, c), START)
	check(int(bag.shells) == 8 and CrabHelp.level(c, "bring") == 1, "which the player has then")
	check(CrabHelp.load_of(sim, c).what == "shells", "practice isn't enough without knowing the player")
	c.shared = 4
	check(CrabHelp.load_of(sim, c) == {"what": "driftwood", "n": 1}, "then what there is less of")
	bag.driftwood = 8
	check(CrabHelp.load_of(sim, c) == {"what": "stone", "n": 1}, "whichever that is")
	for i in 10:
		CrabHelp.did_bring(sim, c, {"what": "stone", "n": 0}, START)
	c.shared = 8
	check(CrabHelp.load_of(sim, c) == {"what": "stone", "n": 2}, "and in the end two")
	bag.merge({"driftwood": 10, "stone": 11}, true)
	check(CrabHelp.load_of(sim, c).is_empty(), "and nothing while there is enough")


func test_helping_saved() -> void:
	var sim := home()
	var c := crab(sim, "mudpie", START, 4)
	CrabHelp.did_water(sim, c, START)
	CrabHelp.did_bring(sim, c, {"what": "stone", "n": 1}, START)
	CrabHelp.let_rest(sim, c, true)
	reopen(sim, START + 60)
	c = sim.crabs.mine()[0]
	check(CrabHelp.times(c, "water") == 2 and CrabHelp.times(c, "bring") == 1 and CrabHelp.rests(c), "what it has learnt is kept")
	check(not CrabHelp.is_due(sim, "water", START + 60), "and when it last did it")
	sim.tick(START - 100 * H)
	check(CrabHelp.is_due(sim, "water", START - 100 * H + 700.0), "a clock moved back makes nobody wait longer")
	c.skill = {"water": "often", "bring": 5, "from_a_later_version": 2}
	c.rests_from_jobs = 3
	sim.crabs.data.watered_utc = "noon"
	var said := Mend.home(sim.state, content, START)
	check(c.skill == {"bring": 5, "from_a_later_version": 2} and not c.has("rests_from_jobs") and not sim.crabs.data.has("watered_utc") and said.size() == 3, "what is broken is dropped, and nothing else: %s" % [said])
	c.skill = [1]
	Mend.home(sim.state, content, START)
	check(not c.has("skill"), "whatever it is")


func test_saving() -> void:
	var sim := home()
	var c := crab(sim, "teacup", START, 3)
	c.name = "Handle"
	put(sim, "shell_smooth", Vector2i(5, 5))
	sim.tick(START + 10)
	sim.crabs.waiting_at("river_mouth", START + 10)
	sim.crabs.saw("dishes", "jam")
	sim.state.crabs.mine.append({"uid": 99, "kind": "from_a_later_version", "out": true})
	var text := SaveFile.encode(sim.state)
	check(SaveFile.encode(SaveFile.decode(text)) == text, "the same after saving and opening")
	check(text.contains('"ready_utc": "20'), "times are text")
	reopen(sim, START + 60)
	check(sim.crabs.mine().size() == 1 and sim.crabs.data.mine.size() == 2, "a later kind is kept and left alone")
	check(sim.crabs.name_of(sim.crabs.mine()[0]) == "Handle", "names are kept")
