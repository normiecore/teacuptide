extends "res://tests/meet_anytime_test.gd"
## Two phones that differ: in the game they have, in what their clocks say, and in what iCloud kept of them.
##   scripts/test.py break_versions

const VISITS_IN_A_ROW := 9


func _initialize() -> void:
	Visits.switched_on = true
	root.add_child(shelf)
	shelf.clock = GameClock.time
	await set_up(["ann", "ben"])
	if OS.has_environment("ALL"):
		await play([old_code, inviting, coming_in, ann_comes_home, apart_by_version, clocks_apart, clock_changed, hours_away, newer, damaged, slow_line, many_visits])
	else:  # What once went wrong. The rest has always held, and takes longer.
		await play([old_code, inviting, coming_in, ann_comes_home, apart_by_version, newer, damaged])
	finish("Break versions test")


func jump(who: String, hours: float) -> void:
	phones[who].main.clock.skipped += hours * 3600.0


func together_now() -> bool:
	return "ben" in names_of("ann") and "ann" in names_of("ben")


func meet_up(what: String, limit := 150.0) -> void:
	await until(together_now, what, limit)


## Somebody whose game is from before visits at any time still sends a code of eight letters.
func old_code() -> void:
	await let_visit("ben", "Pip")
	await press("ben", "Close")
	await use("ben", Friends.say("share", {"code": Gate.written(Gate.new_code())}))
	check(read_page("ben").contains("older"), "Ben hears that his friend's game is older: " + read_page("ben"))
	await fits("ben", "a code from an older game")
	await press("ben", "Back")
	await press("ben", "Close")
	Visits.stop(phones.ben.sim)
	phones.ben.sim.state.friends.erase("called")
	phones.ben.sim.state.friends.erase("shown")
	phones.ben.sim.state.friends.name = ""
	await round_of("ben")


## One of them has yesterday's game and the other today's. Both hear it once, and leave each other be.
func apart_by_version() -> void:
	var main: Node = phones.ben.main
	await ben_home()
	wire.differ.ben = true
	var opened := [0, 0]
	var said := {"ann": [], "ben": []}
	var was := {"ann": "", "ben": ""}
	var count := func(_dt := 0.0) -> void:
		if (party("ann") != null) != (opened[1] == 1):
			opened[1] = 1 - opened[1]
			opened[0] += opened[1]
		for who: String in phones:
			phones[who].main.travel.untouched = 0.0  # Or the screen clears itself.
			var words := toast(who)
			if words != was[who] and words.contains("different versions"):
				said[who].append(words)
			was[who] = words
	process_frame.connect(count)
	near("ben").go(pal("ben"))
	await until(func() -> bool: return said.ben.size() == 1, "Ben hears that they are apart by version", 90.0)
	check(said.ben[0].contains("Fern"), "and whose game it is about: " + str(said.ben))
	await until(func() -> bool: return said.ann.size() == 1, "and so does Ann", 10.0)
	await wait(90.0)
	check(main.mode == main.Mode.VISITING and away("ben").pal.code == code("ann"), "Ben can still look round")
	check(opened[0] == 1 and party("ann") == null, "Ann's home has opened once: %d" % opened[0])
	check(not wire.looking.has("ben"), "Ben's phone looks for nobody meanwhile")
	for who: String in phones:
		await quiet(who)
		phones[who].main.together.open_page()
		await wait(1.0)
		check(read_page(who).contains("different versions"), who + "'s page of friends says why: " + read_page(who))
		await fits(who, "the page of friends apart by version")
		phones[who].main.hud.close()
	for i in 3:  # A game from before this keeps on trying.
		meeting("ben")._host_differs = 0.0
		await wait(20.0)
	check(opened[0] == 1 and said.ann.size() == 1, "whoever keeps trying doesn't open it again, and Ann isn't told twice: %d, %s" % [opened[0], said.ann])
	process_frame.disconnect(count)
	wire.differ.clear()
	await ben_home()
	near("ben").go(pal("ben"))
	await meet_up("once both are up to date they meet at once")
	check(meeting("ann")._differ.is_empty() or not meeting("ann").is_apart_by_version(), "and the page no longer says otherwise")


## Ben is nine hours ahead, then a day behind. What he does counts in Ann's time.
func clocks_apart() -> void:
	var main: Node = phones.ben.main
	for hours: float in [9.0, -33.0]:
		jump("ben", hours)
		await wait(12.0)
		check(together_now() and main.mode == main.Mode.VISITING, "%s hours: they are still together" % hours)
		check(absf(away("ben").now() - phones.ann.main.clock.now()) < 3.0, "and it is Ann's time in her garden: %s" % (away("ben").now() - phones.ann.main.clock.now()))
	var plant: Dictionary = phones.ann.sim.state.home.plants[0]
	plant.merge({"stage": 1, "cared_this_stage": false, "stage_ready_utc": null}, true)
	phones.ann.main.home.refresh()
	await wait(2.0)
	main.together.ask_host("water", {"uid": int(plant.uid)})
	await until(func() -> bool: return plant.cared_this_stage, "he waters")
	check(plant.stage_ready_utc == null or absf(float(plant.stage_ready_utc) - phones.ann.main.clock.now()) < 10.0 * 86400.0, "and it is ready in Ann's time")
	var own: Dictionary = phones.ben.sim.state.home.plants[0]
	own.merge({"stage": 1, "cared_this_stage": true, "stage_ready_utc": main.clock.now() + 33.0 * 3600.0 + 7200.0, "gift_ready_utc": null}, true)
	phones.ben.sim.state.last_seen_utc = main.clock.now() + 33.0 * 3600.0
	main.together.go_home()
	await until(func() -> bool: return main.mode == main.Mode.HOME, "Ben goes home", 60.0)
	await wait(2.0)
	check(float(own.stage_ready_utc) - main.clock.now() < 7300.0, "what grew at his own home waits no longer than it did: %.1f h" % ((float(own.stage_ready_utc) - main.clock.now()) / 3600.0))
	near("ben").go(pal("ben"))
	await until(func() -> bool: return main.mode == main.Mode.VISITING, "he can go over with a clock that is a day behind", 60.0)
	await meet_up("and they find each other")


## Ann's clock jumps while Ben is there: over midnight, over a month's end, and back.
func clock_changed() -> void:
	for hours: float in [16.0, 24.0 * 9, -24.0 * 9]:
		jump("ann", hours)
		await wait(15.0)
		await meet_up("%s hours later on Ann's phone they are together" % hours)
		check(not phones.ann.main.hud.is_open(), "no page is in the way: " + read_page("ann"))
		var bench := put("bench")
		await until(func() -> bool: return away("ben").home.things.has(int(bench.uid)), "%s: Ben sees what she puts out" % hours)
		phones.ann.sim.state.home.items.erase(bench)
		phones.ann.main.home.refresh()


## Both put their phones away for the night, in the middle of a visit.
func hours_away() -> void:
	var own: Dictionary = phones.ben.sim.state.home.plants[0]
	own.merge({"stage": 1, "cared_this_stage": true, "stage_ready_utc": phones.ben.main.clock.now() + 3600.0, "gift_ready_utc": null}, true)
	var hers: Dictionary = phones.ann.sim.state.home.plants[0]
	hers.merge({"stage": 1, "cared_this_stage": true, "stage_ready_utc": phones.ann.main.clock.now() + 3600.0, "gift_ready_utc": null}, true)
	out("ann")
	out("ben")
	for who: String in phones:
		jump(who, 9.0)
	await wait(4.0)
	out("ben", false)
	out("ann", false)
	await until(func() -> bool: return int(hers.stage) == 2, "Ann's plant has grown")
	await wait(3.0)
	check(phones.ben.main.mode in [phones.ben.main.Mode.HOME, phones.ben.main.Mode.VISITING], "Ben is somewhere")
	if phones.ben.main.mode == phones.ben.main.Mode.VISITING:
		await meet_up("in the morning they see each other")
		await until(func() -> bool: return int(away("ben").sim.by_uid(int(hers.uid)).get("stage", 0)) == 2, "and Ben sees how it has grown")
		phones.ben.main.together.go_home()
		await until(func() -> bool: return phones.ben.main.mode == phones.ben.main.Mode.HOME, "Ben goes home", 60.0)
	await until(func() -> bool: return int(own.stage) == 2, "his own has grown too")


## Ann's game is one that this one can't read yet. Ben hears that it is his that has to be brought up to date.
func newer() -> void:
	await ben_home()
	out("ann")
	var good: Dictionary = shelf.records.duplicate(true)
	var had: int = phones.ben.sim.state.home.items.size()
	for id: String in [Visits.home_record(code("ann")), Visits.copy_record(Visits.of(phones.ann.sim).key)]:
		shelf.records = good.duplicate(true)
		var said: Dictionary = JSON.parse_string(shelf.records[id].text)
		said.v = 9
		shelf.records[id].text = JSON.stringify(said)
		near("ben").copies.clear()
		near("ben").go(pal("ben"))
		await until(func() -> bool: return toast("ben") != "" and not toast("ben").contains("Looking"), "Ben hears something", 40.0)
		check(toast("ben").contains("newer than yours"), "and it is true: " + toast("ben"))
		await quiet("ben")
	shelf.records = good.duplicate(true)
	var invitation := Visits.new_code(Visits.INVITE_LONG)
	shelf.records[Visits.invite_record(invitation)] = {"by": "ann", "text": JSON.stringify({"v": 2, "code": code("ann")}), "saved": 0.0}
	await use("ben", Visits.written(invitation))
	await until(func() -> bool: return button("ben", "Try again") != null, "an invitation from a newer game is answered", 40.0)
	check(read_page("ben").contains("newer than yours"), "with the truth: " + read_page("ben"))
	await fits("ben", "a newer game's invitation")
	await press("ben", "Close")
	var after: int = Visits.of(phones.ben.sim).door.values().reduce(func(most: int, d: Dictionary) -> int: return maxi(most, int(d.n)), int(phones.ben.main.clock.now()))
	var note: String = JSON.stringify({"v": 1, "from": code("ann"), "name": "=Fern", "crab": "", "has": "", "shut": Visits.of(phones.ann.sim).lock.shut, "inv": "",
		"acts": [{"n": after + 900, "do": "gift", "gift": {"kind": "from_next_year", "id": "x"}, "tile": [2, 4]}]})
	var slot := int(pal("ann").slot)
	var at := Visits.door_record(code("ben"), slot if slot >= 0 else 0)
	shelf.records[at] = {"by": "ann", "text": note, "saved": 0.0}
	phones.ben.main.nipper._queue.clear()  # What else he has to say after a night away.
	await round_of("ben")
	check(phones.ben.sim.state.home.items.size() == had, "a parcel he can't open stays at the door")
	phones.ben.main.nipper.body.visible = true
	await until(func() -> bool:
		phones.ben.main.travel.untouched = 2.0
		return toast("ben").contains("up to date"), "and Nipper says why", 60.0)
	await quiet("ben")
	await round_of("ben")
	check(near("ben")._told_newer.size() == 1 and not phones.ben.main.nipper.has_something_to_say(), "once")
	shelf.records = good
	out("ann", false)


## Everything of Ann's in iCloud is gone or makes no sense, one at a time.
func damaged() -> void:
	var main: Node = phones.ben.main
	await ben_home()
	out("ann")
	var good: Dictionary = shelf.records.duplicate(true)
	var gate := Visits.home_record(code("ann"))
	var copy := Visits.copy_record(Visits.of(phones.ann.sim).key)
	for id: String in [gate, copy]:
		for text: String in ["", "{\"v\":1}", "{\"v\":2,\"read\":7,\"yes\":[],\"shut\":3}", "GONE", good[id].text.left(good[id].text.length() / 2)]:
			shelf.records = good.duplicate(true)
			if text == "GONE":
				shelf.records.erase(id)
			else:
				shelf.records[id].text = text
			near("ben").copies.clear()
			near("ben").go(pal("ben"))
			await until(func() -> bool: return toast("ben") != "" and not toast("ben").contains("Looking"), "%s as '%s' is answered" % [id.left(5), text.left(12)], 40.0)
			check(main.mode == main.Mode.HOME and Visits.pals(phones.ben.sim).size() == 1, "Ben is at home and they are still friends")
			main.hud.close()
			main.hud.hush()
	shelf.records = good.duplicate(true)
	shelf.records[gate].text = "{"
	shelf.records.erase(copy)
	out("ann", false)
	await quiet("ann")
	await round_of("ann")
	await round_of("ann")
	near("ann").put_away()
	await until(func() -> bool: return not near("ann")._busy, "her phone puts it right")
	await round_of("ben")
	check(near("ben").copies.size() == 1, "after Ann has been home Ben can go there again")
	near("ben").go(pal("ben"))
	await until(func() -> bool: return main.mode == main.Mode.VISITING, "and does", 60.0)
	await meet_up("and meets her")
	main.together.go_home()
	await until(func() -> bool: return main.mode == main.Mode.HOME and party("ann") == null, "home", 60.0)


## The fullest home there is, over a line so slow that things change while it is on its way.
func slow_line() -> void:
	await ben_home()
	var sim: Sim = phones.ann.sim
	fill(sim)
	phones.ann.main.home.refresh()
	await round_of("ann")
	var text := Visits.copy_of(sim)
	print("        %d things. The copy in iCloud has %d letters, the home as sent %d" % [sim.state.home.items.size() + sim.state.home.plants.size(), text.length(), Party.pack(Friends.for_friends(sim.state)).length()])
	check(text.length() < 300000, "well under what iCloud takes")
	await round_of("ben")
	wire.lag = 1.5
	wire.stall = 3.0
	wire.log.clear()
	near("ben").go(pal("ben"))
	await until(func() -> bool: return party("ann") != null and party("ann").people.has("ben"), "Ben is by her door", 200.0)
	var lamps: Array = sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "lantern")
	for i in 20:
		await wait(0.4)
		if i % 2 == 0 and not sim.state.home.items.is_empty():
			sim.state.home.items.erase(sim.state.home.items[-1])
	phones.ann.main.home.refresh()
	await meet_up("they see each other", 200.0)
	await until(func() -> bool: return away("ben").sim.state.home.items.size() == sim.state.home.items.size() and away("ben").sim.state.home.plants.size() == sim.state.home.plants.size(), "and Ben has the very same home, however it changed", 90.0)
	var longest: int = wire.log.map(func(t: String) -> int: return t.length()).max()
	print("        the longest message had %d letters" % longest)
	check(longest < 20000, "no message is too long for Apple")
	wire.lag = 0.1
	wire.stall = 0.0
	phones.ben.main.together.go_home()
	await until(func() -> bool: return phones.ben.main.mode == phones.ben.main.Mode.HOME and party("ann") == null, "home", 60.0)


func fill(sim: Sim) -> void:
	var ids: Array = sim.content.objects.keys().filter(func(id: String) -> bool: return not sim.content.is_ground(id) and id not in [Friends.PARCEL, "painting"])
	sim.state.home.terraces = Content.TERRACE_RECTS.keys()
	for level: String in ["terrace_2", "terrace_3"]:
		phones.ann.main.home.open_terrace(level)
	var n := 0
	for level: String in sim.state.home.terraces:
		var r: Rect2i = Content.TERRACE_RECTS[level]
		for x in range(r.position.x, r.end.x):
			for y in range(r.position.y, r.end.y):
				for k in ids.size():
					var id: String = ids[(n + k) % ids.size()]
					if Vector2i(x, y) != phones.ann.main.walker.tile and (x + y) % 3 != 0 and sim.can_place(id, Vector2i(x, y), 0):
						n += 1
						sim.state.home.items.append({"id": id, "uid": sim._uid(), "tile": [x, y], "turn": 0, "from_place": "long_sand", "skin": null, "placed_utc": 1766400000.0, "placed_at": "long_sand", "memory": null})
						break
				if sim.can_place("path", Vector2i(x, y), 0):
					sim.state.home.items.append({"id": "path", "uid": sim._uid(), "tile": [x, y], "turn": n % 4, "from_place": "long_sand", "skin": null, "placed_utc": 1766400000.0 + n, "placed_at": "long_sand", "memory": null})


func ben_home() -> void:
	var main: Node = phones.ben.main
	if main.mode == main.Mode.VISITING:
		main.together.go_home()
	await until(func() -> bool: return main.mode == main.Mode.HOME and party("ann") == null, "Ben is at home and Ann alone", 60.0)
	await wait(3.0)


## Over and home again, many times. Nothing is left behind. Played with fifty on 26 December: the count stood still.
func many_visits() -> void:
	var main: Node = phones.ben.main
	await ben_home()
	phones.ann.sim.state.home.items = phones.ann.sim.state.home.items.slice(0, 12)
	phones.ann.main.home.refresh()
	var nodes := []
	var objects := []
	for i in VISITS_IN_A_ROW:
		near("ben").go(pal("ben"))
		await until(func() -> bool: return main.mode == main.Mode.VISITING, "over, time %d" % i, 60.0)
		await meet_up("together, time %d" % i)
		main.together.go_home()
		await until(func() -> bool: return main.mode == main.Mode.HOME and party("ann") == null, "home, time %d" % i, 60.0)
		await wait(1.0)
		if i % 2 == 0:
			nodes.append(int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))
			objects.append(int(Performance.get_monitor(Performance.OBJECT_COUNT)))
		if not failures.is_empty() and failures.size() > 6:
			break
	print("        nodes %s, objects %s" % [nodes, objects])
	check(nodes[-1] - nodes[1] < 30, "nothing is left behind: %s" % [nodes])
	check(objects[-1] - objects[1] < 400, "nor anything unseen: %s" % [objects])
