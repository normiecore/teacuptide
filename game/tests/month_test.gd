extends SceneTree
## Plays two months of five-minute visits by the game's own rules, one a day, and counts how many of them met something
## new. Also checks the tide calendar's rules. Draws nothing. Run with:
## godot --headless --path game -s res://tests/month_test.gd
## Also run with: VISITS=1

const H := 3600.0
const DAY := 86400.0
const START := 1_798_000_000.0
const DAYS := 60
var failures := 0
var content := Content.new()
var words: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/words.json"))


func _init() -> void:
	Story.switch(false)  # A new home that skips its first hour: with the story, that hour and the parts after it still hold back what this is about.


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FAILED: " + what)


func _initialize() -> void:
	if OS.has_environment("VISITS"):  # As it is once friends can visit: half a shell washes up, too.
		Visits.switched_on = true
	for test: String in ["words", "one_a_day", "nothing_missed", "asked_for", "letters", "gives", "older_home", "clock_backwards", "month"]:
		var before := failures
		call("test_" + test)
		print(("ok      " if failures == before else "FAILED  ") + test)
	quit(1 if failures else 0)


func opening(seed_value := 5) -> Sim:
	var sim := Sim.new(content, seed_value)
	sim.start_new(START)
	sim.state.save_id = "test%d" % seed_value
	sim.mark_seen("water")
	sim.care(sim.state.home.plants[0], START)
	return sim


## The pieces of pottery only come to somebody with a wheel.
func add_wheel(sim: Sim) -> void:
	sim.state.home.items.append({"uid": 9001, "id": "potters_wheel", "tile": [6, 6], "turn": 0, "placed_utc": START})


func reopen(sim: Sim, now: float, night := false) -> void:
	sim.by_night = night
	sim.resume(SaveFile.decode(SaveFile.encode(sim.state)), now)


func meet(sim: Sim, now: float) -> Dictionary:
	return Tides.meet(sim, now)


# --- The tide ---------------------------------------------------------------------------------------------------------


func test_words() -> void:
	var t: Dictionary = words.tides
	check(int(Tides._data.letters) == t.letters.size(), "as many letters as the calendar expects")
	for id: String in Tides.all():
		check(t.has(id) and t[id].first.size() > 0 and t[id].again.size() > 0, "%s has words" % id)
		check(Tides.kind_of(id) in ["find", "sea", "home"], "%s has a kind" % id)
		check(t[id].has("nipper") == (Tides.kind_of(id) != "find"), "Nipper points out %s, if it is not on a beach" % id)
		if Tides.kind_of(id) == "find":
			check(id in TideModels.FINDS + Wares.pieces(), "%s has a model" % id)
		if Tides.all()[id].has("keepsake"):
			check(words.keepsakes.has(Tides.all()[id].keepsake), "%s's keepsake has words" % id)


func test_one_a_day() -> void:
	var sim := opening()
	check(Tides.waiting(sim) == "", "nothing on the first visit, which has enough in it")
	reopen(sim, START + 3 * H)
	var first := Tides.waiting(sim)
	check(first == "bottle", "the first is a letter")
	meet(sim, START + 3 * H)
	check(Tides.waiting(sim) == "", "met once")
	check(meet(sim, START + 3 * H).is_empty(), "and only once")
	reopen(sim, START + 8 * H)
	check(Tides.waiting(sim) == "", "a second visit the same day brings no more")
	reopen(sim, START + 27 * H)
	check(Tides.waiting(sim) not in ["", "bottle"], "another the next day")


## Whoever stays away, or never looks, loses nothing: everything still comes, and nothing piles up.
func test_nothing_missed() -> void:
	var there := Tides.all().keys().filter(func(id: String) -> bool: return not Tides.all()[id].has("thing") or content.objects.has(Tides.all()[id].thing))
	var keen := opening(3)
	var lazy := opening(3)
	add_wheel(keen)
	add_wheel(lazy)
	for day in range(1, 91):
		reopen(keen, START + day * DAY, day % 2 == 0)
		meet(keen, START + day * DAY)
	check(Tides.met(keen).size() == there.size(), "everything comes in ninety visits, by day and by night (%d of %d)" % [Tides.met(keen).size(), there.size()])
	for day in range(1, 31):
		reopen(lazy, START + day * DAY, day % 2 == 0)  # Never looks at any of it.
	check(Tides.met(lazy).is_empty() and lazy.state.tides.seen_utc.is_empty(), "nothing is marked as seen that was not")
	for day in range(1, 91):  # Then back after half a year, and a visit a week.
		var now := START + (200 + 7 * day) * DAY
		reopen(lazy, now, day % 2 == 0)
		meet(lazy, now)
	check(Tides.met(lazy).size() == there.size(), "all of it still comes round for somebody who was away (%d)" % Tides.met(lazy).size())


## Somebody has asked about the paper boats. They go past the next time it is dark, on the same day too.
func test_asked_for() -> void:
	var sim := opening(3)
	reopen(sim, START + DAY)
	Tides.of(sim).merge({"now": "bottle", "drawn_utc": START + DAY, "done": false}, true)
	Favours.ask(sim, "f_boats", START + DAY)
	Tides.send_for(sim, START + DAY + H)
	check(Tides.waiting(sim) == "bottle", "what lies on the beach stays")
	meet(sim, START + DAY + H)
	Tides.send_for(sim, START + DAY + H)
	check(Tides.waiting(sim) == "", "no candles by day")
	sim.by_night = true
	Tides.send_for(sim, START + DAY + 2 * H)
	check(Tides.waiting(sim) == "paper_boats", "but as soon as it is dark")
	meet(sim, START + DAY + 2 * H)
	check(Favours.ready_from(sim, "boat_child") == "f_boats", "and that is what was asked for")
	Tides.send_for(sim, START + DAY + 2 * H)
	check(Tides.waiting(sim) == "", "once")
	var other := opening(3)
	other.by_night = true
	Tides.send_for(other, START + H)
	check(Tides.waiting(other) == "", "nobody asked, and nothing comes")


func test_letters() -> void:
	for n: String in Tides._replies:
		check(int(n) < int(Tides._data.letters) - 1 and Tides.replies(int(n)).size() == 2, "letter %s can be answered, and P. has another in which to say so" % n)
		for o: Array in Tides.replies(int(n)):
			check(o[0].length() <= 32 and o[1].length() <= 170, "a short note and a short answer: %s" % o[0])
	var pal := opening(8)
	Tides.reply(pal, 2, 0)
	reopen(pal, START + H)
	check(Tides.answer_to(pal, 2) == Tides.replies(2)[0] and Tides.answer_to(pal, 1).is_empty(), "what was written is kept, and only that")
	var sim := opening(9)
	var read := []
	var days := []
	for day in range(1, 110):
		var now := START + day * DAY
		reopen(sim, now, true)
		var got := meet(sim, now)
		if got.has("letter"):
			read.append(int(got.letter))
			days.append(day)
	check(read.slice(0, 18) == range(18), "letters come in order: %s" % [read])
	check(days[17] < 95, "and all of them within about three months: day %d" % days[17])
	check(range(1, 18).all(func(i: int) -> bool: return days[i] - days[i - 1] >= 3), "with some days between")


func test_gives() -> void:
	var sim := opening(4)
	sim.state.created_utc = START - 60.0 * DAY  # Half a shell only comes to a home that has been lived in.
	sim.state.last_seen_utc = START + 8.0 * DAY  # Long enough after any piece of pottery for the next.
	add_wheel(sim)
	for id: String in Tides.all():
		for time in (3 if id != Visits.HALF else 1):  # And only once.
			sim.by_night = Tides.all()[id].get("when", "") == "night"
			sim.state.tides.merge({"now": id, "done": false}, true)
			if Tides.all()[id].has("thing") and not content.objects.has(Tides.all()[id].thing):
				continue  # Still to come from another part of the game.
			var got := meet(sim, START + time)
			check(got.id == id and got.first == (time == 0) and got.time == time, "%s met, time %d" % [id, time])
			check(not Tides.all()[id].has("thing") or time > 0 or got.has("thing"), "%s leaves its thing" % id)
			if got.has("dish"):
				check(Kitchen.bowls(sim, got.dish) > 0, "the crate's lunch is in the satchel")
			if got.has("seed"):
				check(content.plants.has(got.seed) and sim.state.bag.seeds[got.seed] > 0, "the boot's seed is a real one")
			if got.has("keepsake"):
				check(time == 0 and got.keepsake in sim.state.bag.keepsakes, "%s kept once" % got.keepsake)
	check(Wardrobe.items(sim).filter(func(i: Dictionary) -> bool: return i.id == "shell_hat").size() == 1, "one shell hat, however often it comes")
	check(not Wardrobe.can_sew(sim, "shell_hat"), "which cannot be sewn")


func test_older_home() -> void:
	var saved := SaveFile.decode(FileAccess.get_file_as_string("res://tests/home_20261222.json"))
	var things: int = saved.home.items.size() + saved.home.plants.size()
	var sim := Sim.new(content, 2)
	var now: float = float(saved.last_seen_utc) + DAY
	sim.resume(saved, now)
	check(sim.state.home.items.size() + sim.state.home.plants.size() == things, "an older home keeps everything in it")
	check(Tides.waiting(sim) != "" or sim.is_walking(), "and the tide reaches it")
	meet(sim, now)
	reopen(sim, now + DAY)
	check(sim.state.tides.seen_utc.size() == 1, "what was seen is saved")


func test_clock_backwards() -> void:
	var sim := opening()
	reopen(sim, START + 40 * DAY)
	meet(sim, START + 40 * DAY)
	reopen(sim, START + 2 * DAY)
	reopen(sim, START + 3 * DAY)
	check(Tides.waiting(sim) != "", "a clock put back does not stop the tide")


# --- Two months of evenings ---------------------------------------------------------------------------------------------


## Everything this home has ever met, as one flat list of names.
func known(sim: Sim, log: Dictionary) -> void:
	var s: Dictionary = sim.state
	for id: String in s.places:
		if int(s.places[id].visits) > 0:
			log["place " + id] = true
	for list: Array in [["person", s.people], ["wonder", s.wonders], ["choice", s.choices], ["dish", s.kitchen.recipes_utc], ["tide", s.tides.seen_utc]]:
		for id: String in list[1]:
			log["%s %s" % [list[0], id]] = true
	for id: String in s.favours.told:
		log["story " + id] = true
	for id: String in s.favours.done:
		log["favour " + id] = true
	for i in int(s.tides.letters):
		log["letter %d" % i] = true
	for id: String in s.secrets + s.bag.keepsakes:
		log["kept " + id] = true
	for id: String in s.home.terraces:
		log["room " + id] = true
	for id: String in s.creatures:
		log["animal %s %s" % [id, s.creatures[id].step]] = true
	for item: Dictionary in Wardrobe.items(sim):
		log["clothes " + item.id] = true
	for p: Dictionary in s.home.plants:
		log["plant %s %s" % [p.id, "grown" if sim.is_grown(p) else "sown"]] = true
	for i: Dictionary in s.home.items:
		if Sites.is_site(i.id):  # String and pegs, then half of it.
			log["build %s %d" % [Sites.of(i.id), int(Sites.share(sim.content, i) * 2.0)]] = true
		elif i.id != Bond.SHELL:
			log["thing " + i.id] = true
	for id: String in Cups.all():
		if Cups.has(sim, id):
			log["cup " + id] = true
	for days: int in [Bond.LOOKS, Bond.LEAVES, Bond.LIFTS]:
		if Bond.days(sim) >= days:
			log["closer %d" % days] = true
	for id: String in s.crabs.book:
		log["crab " + id] = true
		for stamp: String in s.crabs.book[id].stamps:
			if stamp != "little":
				log["crab %s %s" % [id, stamp]] = true
	if s.berg.place != null:
		log["iceberg"] = true


## Five unhurried minutes: about ten small things, chosen without much thought, and never the best of everything.
func visit(sim: Sim, now: float, r: RandomNumberGenerator, night: bool) -> void:
	sim.by_night = night
	sim.tick(now + 30.0)
	var picked := 0
	var garden: Array = sim.state.home.plants.duplicate()
	for i in range(garden.size() - 1, 0, -1):  # Whatever catches the eye, not always the same bed.
		var j := r.randi_range(0, i)
		var other: Dictionary = garden[i]
		garden[i] = garden[j]
		garden[j] = other
	for p: Dictionary in garden:
		if picked < 5 and sim.has_gift(p, now):
			sim.pick(p, now)
			picked += 1
		elif sim.can_care(p) and r.randf() < 0.6:
			sim.care(p, now)
	if Tides.kind_of(Tides.waiting(sim)) in ["sea", "home"]:
		meet(sim, now + 40.0)
	# One job at home.
	var mix := Kitchen.untried(sim)
	var clothes: Array = Wardrobe.garments().keys().filter(func(id: String) -> bool: return Wardrobe.can_sew(sim, id) and not Wardrobe.has(sim, id))
	var fire: bool = sim.state.home.items.any(func(i: Dictionary) -> bool: return i.id == "fire_ring")
	if not mix.is_empty() and fire and r.randf() < 0.45:
		Kitchen.cook(sim, mix, now)
	elif not clothes.is_empty() and r.randf() < 0.3:
		Wardrobe.sew(sim, clothes[r.randi() % clothes.size()], now)
	if not sim.crabs.out().is_empty():
		sim.crabs.be_kind(sim.crabs.out()[r.randi() % sim.crabs.out().size()], now)
	for seat: Dictionary in Folk.of(sim).aboard.duplicate():
		chat(sim, seat.who, "aboard", now)
	# The giant crab, and whatever they have in mind.
	if r.randf() < 0.5:
		sim.scratch()
	for left: Dictionary in sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == Bond.SHELL):
		Bond.take(sim, left)
	if sim.state.hope == "" and r.randf() < 0.5 and not Hopes.offers(sim).is_empty():
		Hopes.pick(sim, Hopes.offers(sim)[r.randi() % Hopes.offers(sim).size()])
	if Hopes.kind_of(sim.state.hope) == "build":
		if Sites.can_begin(sim, Sites.MARK + Hopes.id_of(sim.state.hope)):
			sim.state.bag.stored_items.push_front({"id": Sites.MARK + Hopes.id_of(sim.state.hope), "from_place": sim.state.crab.place, "skin": null})
	if not Sites.standing(sim).is_empty():
		Sites.put_in(sim, Sites.standing(sim), now)
	# Down to the beach.
	if not sim.is_walking() and r.randf() < 0.9:
		sim.go_ashore(now + 60.0)
		ashore(sim, sim.state.crab.place, now + 90.0, r, night)
		if r.randf() < 0.6 and sim.walk_in(now + 120.0) or sim.walked_in != "":
			ashore(sim, sim.walked_in, now + 150.0, r, night)
		if Tides.waiting(sim, "find") != "" and r.randf() < 0.9:
			meet(sim, now + 160.0)
		sim.come_home(now + 180.0)
	# Something to make and something to plant.
	var made := r.randi_range(0, 2)
	var can: Array = content.objects.keys().filter(sim.can_make)
	can.sort_custom(func(a: String, b: String) -> bool: return sim.stored_count(a) + here_count(sim, a) < sim.stored_count(b) + here_count(sim, b))
	var want := Guide.next_to_make(sim)
	if want != "":
		can.push_front(want)
	for id: String in can.slice(0, made + 4):  # With no room for one thing, people make another.
		if made > 0 and sim.can_make(id) and place(sim, id, now, r, false):
			made -= 1
	for item: Dictionary in sim.state.bag.stored_items.duplicate().slice(0, 2):
		place(sim, item.id, now, r, true)
	var seeds: Array = sim.state.bag.seeds.keys()
	seeds.sort_custom(func(a: String, b: String) -> bool: return grown_count(sim, a) < grown_count(sim, b))
	for id: String in seeds.slice(0, 2):
		plant(sim, id, now, r)
	if r.randf() < 0.5 and not sim.is_walking():
		var near: Array = content.neighbours(sim.state.crab.place)
		sim.go_to(near[r.randi() % near.size()], now + 280.0)
	sim.tick(now + 300.0)


## A few words with somebody, for as long as they have something new. There is usually room for whoever asks.
func chat(sim: Sim, who: String, where: String, now: float) -> void:
	for i in 3:
		var what := Folk.next(sim, who, where)
		if what.kind == "enough":
			return
		Folk.heard(sim, who, what, now)
		match what.kind:
			"choice":
				sim.choose(what.asks.id, {"c_lamp": "lit", "c_stone": "push", "c_boat": "move"}[what.asks.id], now)
			"moment":
				if what.has("asks"):
					Folk.answer(sim, what.id, what.asks.options[0], now)
			"ride":
				Folk.board(sim, what.id)
				return
			"off":
				return


func here_count(sim: Sim, id: String) -> int:
	return sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == id).size()


func grown_count(sim: Sim, id: String) -> int:
	return sim.state.home.plants.filter(func(p: Dictionary) -> bool: return p.id == id).size()


func ashore(sim: Sim, at: String, now: float, r: RandomNumberGenerator, night: bool) -> void:
	var took := 0
	for i in sim.state.places[at].spots.size():
		if took < 6 and r.randf() < 0.75 and sim.take(at, i, now) != "":
			took += 1
	for id: String in Patches.at_tide(sim, at, now):
		if r.randf() < 0.5:
			Patches.take(sim, at, id, now)
	sim.crabs.waiting_at(at, now, "night" if night else "day")
	if r.randf() < 0.85 and not sim.crabs.meet(at, now).is_empty():
		sim.crabs.bring_home(at, now, sim.crabs.at_home()[r.randi() % sim.crabs.at_home().size()] if sim.crabs.is_full() else {})
	sim.crabs.take_shell(at)
	if Shore.SECRETS.has(at) and r.randf() < 0.45:
		sim.find_secret(Shore.SECRETS[at], now)
	var scene := Scenes.next(sim, at, func(_who: String) -> bool: return true)  # Which has brought its people, and plays once.
	if not scene.is_empty():
		Scenes.saw(sim, scene.id)
	for who: String in Folk.guests_at(sim, at) + ["bartle", "ines", "nell", "olive"].filter(func(w: String) -> bool: return Folk.usual_place(sim, w) in [at, Shore.INLAND.get(at, "") if sim.been_to("green_pool") else at]):
		if r.randf() < 0.6:
			chat(sim, who, "beach", now)
	if Berg.is_at(sim, at):
		for i: int in Berg.lying(sim, Wardrobe.is_warm(sim)):
			Berg.take(sim, i, true)


## Somewhere there is room. With none, somebody who wants a thing puts away what they have the most of, or what has
## stood there longest, as people do.
func place(sim: Sim, id: String, now: float, r: RandomNumberGenerator, stored: bool) -> bool:
	for go in 1 if stored else 4:
		if sim.state.home.items.size() <= 40:
			for look in 60:
				var tile := Vector2i(r.randi_range(0, 9), r.randi_range(-12, 5))
				if sim.can_place(id, tile, 0) or MakeSpace.is_large(sim, id) and MakeSpace.would_fit(sim, id, tile, 0):
					if not stored:
						sim.make(id)
					MakeSpace.clear(sim, id, tile, 0, now)
					sim.place_stored(id, tile, 0, now)
					return true
		var most := {}
		for item: Dictionary in sim.state.home.items:
			if not Sites.is_site(item.id) and (most.is_empty() or here_count(sim, item.id) > here_count(sim, most.id)):
				most = item
		if most.is_empty() or here_count(sim, most.id) < 2 and here_count(sim, id) > 0:  # Something new may take the place of anything.
			return false
		sim.put_away(most)
	return false


func plant(sim: Sim, id: String, now: float, r: RandomNumberGenerator) -> void:
	if grown_count(sim, id) > 3:
		return
	for go in 30:
		var tile := Vector2i(r.randi_range(0, 9), r.randi_range(-12, 5))
		if sim.can_plant(tile):
			sim.plant_seed(id, tile, now)
			return


func test_month() -> void:
	for who: Array in [["night", 21.0, true], ["lunch", 12.0, false]]:
		var month := []
		var later := []
		var kinds := {}
		var dull := 0
		for home in 8:
			var sim := opening(100 + home)
			var r := RandomNumberGenerator.new()
			r.seed = 40 + home
			var log := {}
			visit(sim, START, r, who[2])
			known(sim, log)
			var fresh := []
			var quiet := 0
			for day in range(1, DAYS + 1):
				var now := START + day * DAY + r.randf_range(-1.0, 1.0) * H
				reopen(sim, now, who[2])
				var before := log.duplicate()
				visit(sim, now, r, who[2])
				known(sim, log)
				var new: Array = log.keys().filter(func(k: String) -> bool: return not before.has(k))
				fresh.append(0.0 if new.is_empty() else 1.0)
				quiet = quiet + 1 if new.is_empty() else 0
				dull = maxi(dull, quiet)
				for k: String in new:
					var kind := k.get_slice(" ", 0)
					kinds[kind] = kinds.get(kind, 0) + 1
				if OS.has_environment("DAYS") and home == 0:
					print("  day %d: %s" % [day, ", ".join(new)])
			month.append(mean(fresh.slice(0, 30)))
			later.append(mean(fresh.slice(30)))
		print("  %s: something new on %d in 100 visits for 30 days (least %d), then %d in 100 to day 60 (least %d). Longest gap %d visits." % [
				who[0], roundi(mean(month) * 100), roundi(month.min() * 100), roundi(mean(later) * 100), roundi(later.min() * 100), dull])
		print("  per home: ", kinds.keys().map(func(k: String) -> String: return "%s %.1f" % [k, kinds[k] / 8.0]))
		check(month.min() >= 0.8, "something new on 4 visits in 5 for 30 days, %s" % who[0])
		check(mean(later) >= 0.7, "something new on 7 visits in 10 to day 60, %s" % who[0])


static func mean(of: Array) -> float:
	return of.reduce(func(a: float, b: float) -> float: return a + b, 0.0) / of.size()
