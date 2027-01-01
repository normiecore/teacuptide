extends SceneTree
## Plays the people of the island without a screen: that every word they wait for makes sense, that nothing is said twice
## while there is something new, that no favour can be missed or run out, and that the whole story can be reached by
## somebody who only looks in once a day and lets the crab go where it likes.
## Run: godot --headless --path game -s res://tests/folk_test.gd

const DAY := 86400.0
const H := 3600.0
const START := 1000000.0 * 60.0
var failed := 0
var content := everywhere()


func _initialize() -> void:
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 7)
	Story.switch(false)  # Months of looking in, with nobody doing what the story asks for by hand. With it: story_test.gd.
	test_data()
	test_cups()
	test_first_words()
	test_favour()
	test_parcel()
	test_ride()
	test_bartle_home_early()
	test_in_the_cove()
	test_nell_is_home()
	test_old_home()
	test_asks_first()
	test_the_far_end()
	test_story()
	print("%d problems" % failed)
	quit(mini(failed, 1))


## The places that are built and not open yet too, for whoever lives there.
func everywhere() -> Content:
	Content.early = Places.ALL
	return Content.new()


func check(ok: bool, what: String) -> void:
	if not ok:
		failed += 1
	if not ok or OS.has_environment("ALL"):
		print("%s  %s" % ["ok  " if ok else "FAIL", what])


func opening(s := 3) -> Sim:
	var sim := Sim.new(content, s)
	sim.start_new(START)
	sim.state.save_id = "test%d" % s
	return sim


func at(sim: Sim, place: String) -> void:
	sim.come_home(sim.state.last_seen_utc)
	sim.state.crab.place = place
	sim.go_ashore(sim.state.last_seen_utc)


## Another visit, on another day.
func again(sim: Sim, days := 1.0) -> void:
	sim.state.visit.number = int(sim.state.visit.number) + 1
	sim.state.last_seen_utc = float(sim.state.last_seen_utc) + days * DAY
	Folk.new_visit(sim, sim.state.last_seen_utc)


func say(sim: Sim, who: String, where := "beach") -> Dictionary:
	var what := Folk.next(sim, who, where)
	what.got = Folk.heard(sim, who, what, sim.state.last_seen_utc)
	return what


# --- The data -----------------------------------------------------------------------------------------------------------


func wants_in(o: Variant, out: Array) -> Array:
	if o is Dictionary:
		for k: String in o:
			if k in ["after", "want"]:
				out.append(o[k])
			else:
				wants_in(o[k], out)
	elif o is Array:
		for x: Variant in o:
			wants_in(x, out)
	return out


func ids_in(wants: Array, out: Array) -> Array:
	for w: Dictionary in wants:
		for joined: String in ["any", "not"]:
			if w.get(joined) is Array:
				ids_in(w[joined], out)
		for kind: String in ["told", "favour"]:
			if w.has(kind):
				out.append_array(w[kind] if w[kind] is Array else [w[kind]])
	return out


func lines_in(o: Variant, out: Array) -> Array:
	if o is String:
		out.append(o)
	elif o is Array:
		for x: Variant in o:
			lines_in(x, out)
	elif o is Dictionary:
		for k: String in o:
			if k not in ["id", "who", "to", "after", "want", "gives", "note", "at", "roams", "home", "where", "stays"]:
				lines_in(o[k], out)
	return out


func test_data() -> void:
	var folk: Dictionary = Folk._data
	var told := {}
	for m: Dictionary in folk.moments:
		check(not told.has(m.id), "%s is there once" % m.id)
		told[m.id] = true
		check(folk.people.has(m.who), "%s is somebody's" % m.id)
		check((m.get("where", "beach") if m.get("where", "beach") is Array else [m.get("where", "beach")]).all(func(w: String) -> bool: return w in ["beach", "cove", "aboard", "home", "town", "shell", "never"]), "%s happens somewhere" % m.id)
		for o: Dictionary in m.get("asks", {}).get("options", []):
			told["%s:%s" % [m.id, o.id]] = true
	for r: Dictionary in folk.rides:
		told[r.id] = true
		check(r.get("to", "washing_cove") in content.places and folk.people.has(r.who), "%s goes somewhere" % r.id)
		check(not r.has("stays") or Folk.moments().has(r.stays), "%s stays for something" % r.id)
	for f: Dictionary in Favours.all().values():
		told[f.id] = true
		check([f.who, f.get("to", f.who)].all(func(who: String) -> bool: return folk.people.has(who) or f.has("washed") and Named.all().has(who)), "%s is asked by somebody" % f.id)
		check(f.has("to") == f.has("take") and f.has("to") != f.has("want") and (f.get("gives", {}).size() == 1 or f.id == FerryHouse.ASKS), "%s asks for one thing and gives one thing" % f.id)  # Or what was made stays where it was made.
		check(f.has("to") or f.has("already"), "%s has words for being done already" % f.id)
	for wants: Array in wants_in([folk, Favours._data], []):
		check(Deeds.fault(content, wants) == "", "%s: %s" % [wants, Deeds.fault(content, wants)])
		for id: String in ids_in(wants, []):
			check(told.has(id), "%s waits for '%s', which there is" % [wants, id])
	for who: String in folk.people:
		var a: Dictionary = folk.people[who]
		check(content.people.has(who) and a.has("first") and a.enough.size() >= 3 and folk.lines.has(who), "%s has enough to say" % who)
		check(not a.has("home") or Folk.rides().has(a.home), "%s has a way home" % who)
		check(not a.has("home") or Passers.HOME.has(who), "%s has somewhere to stand" % who)
	for line: String in lines_in([folk, Favours._data], []):
		check(line.length() <= 112 and not "—" in line and line.strip_edges() == line, "fits: %s" % line)
	for given: Dictionary in folk.moments.map(func(m: Dictionary) -> Dictionary: return m.get("gives", {})) + folk.rides.map(func(r: Dictionary) -> Dictionary: return r.get("gives", {})) + Favours.all().values().map(func(f: Dictionary) -> Dictionary: return f.get("gives", {})):
		for kind: String in given:
			var there: Dictionary = {"garment": Wardrobe.garments(), "dish": Kitchen.dishes(), "seed": content.plants, "cup": Cups.all()}.get(kind, {given[kind]: true})
			check(there.has(given[kind]), "%s %s is a real thing" % [kind, given[kind]])
			if kind in ["thing", "pattern"] and not content.objects.has(given[kind]):
				print("     still to come from another thread: %s" % given[kind])


## Everybody's own cup is handed over once, goes straight onto the dresser, and is not lost if it was given too early.
func test_cups() -> void:
	var giving := {}
	for id: String in Folk.moments():
		var cup: String = Folk.moments()[id].get("gives", {}).get("cup", "")
		if cup != "":
			check(Cups.all()[cup].from == Folk.moments()[id].who, "%s is given by whose it was" % cup)
			check(not cup in giving.values(), "%s is given once" % cup)
			giving[id] = cup
	var theirs := Cups.all().keys().filter(func(id: String) -> bool: return Cups.all()[id].has("from"))
	check(theirs.size() == giving.size(), "every one of them is given by somebody")
	var sim := opening()
	var last := func() -> bool: return Folk._saying(sim, "moment", "m_p_cup", Folk.moments().m_p_cup.say).say.any(func(l: String) -> bool: return "all of them" in l)
	check(not last.call(), "P.'s cup is not called the last while others are out")
	for id: String in theirs.filter(func(c: String) -> bool: return c != "p"):
		sim.state.cups_utc[id] = START
	check(last.call(), "and is when it is")
	sim = opening()
	Folk.heard(sim, "baker", {"kind": "moment", "id": "m_cup_hetty"}, START)
	check(Cups.has(sim, "baker") and Cups.is_new(sim, "baker"), "it is on the dresser")
	check(not Then.plan_near(sim, START).is_empty(), "with the home as it was")
	check(Favours.hand_over(sim, {"cup": "baker"}, "baker", START).is_empty(), "and not twice")
	Favours.tell(sim, "m_cup_nell", START)
	sim.resume(JSON.parse_string(JSON.stringify(sim.state)), START + DAY)
	check(is_equal_approx(sim.state.cups_utc.get("nell", 0.0), START), "one given back too early turns up, with its day")


# --- One at a time ------------------------------------------------------------------------------------------------------


func test_first_words() -> void:
	var sim := opening()
	at(sim, "river_mouth")
	check(say(sim, "bartle").kind == "first", "Bartle says hello first")
	check(say(sim, "bartle").kind == "choice", "then asks about the lamp")
	check(say(sim, "bartle").kind == "line", "and doesn't press it")
	again(sim)
	check(say(sim, "bartle").kind == "choice", "but asks again another day")
	sim.choose("c_lamp", "lit", START)
	var heard := {}
	for visit in 14:
		again(sim, 0.0)
		for i in 5:
			var what := say(sim, "bartle")
			if what.kind == "line":
				check(not heard.has(what.id) or heard.size() >= 15, "nothing twice while there is something new: %s after %d" % [what.say, heard.size()])
				heard[what.id] = true
		check(int(Folk.of(sim).today.bartle) <= Folk.LINES, "no more than a few lines a visit")
	check(heard.size() >= 15, "he has plenty to say: %d" % heard.size())


func test_favour() -> void:
	var sim := opening()
	at(sim, "washing_cove")
	say(sim, "nell")
	sim.choose("c_boat", "leave", START)
	again(sim, 3.0)
	var what := say(sim, "nell")
	check(what.kind == "ask" and what.id == "f_line", "Nell asks for something: %s" % what.kind)
	check(Favours.open(sim).size() == 1 and Favours.open(sim)[0].need == 2 and Favours.open(sim)[0].place == "washing_cove", "it is on the page")
	check(say(sim, "nell").kind == "again", "she says it again if asked")
	check(say(sim, "nell").kind != "again", "once")
	again(sim, 60.0)
	check(Favours.is_open(sim, "f_line"), "two months later it is still open")
	# Two of one kind count as one, so she has to say so.
	for words: String in [Favours.all().f_line.line, Favours.all().f_line.again]:
		check("different" in words, "Nell says they are to be different: %s" % words)
	for i in 2:
		sim.state.bag.materials = {"driftwood": 50, "stone": 50, "fibre": 50}
		sim.state.bag.gifts = {"pigface": 9, "sea_spinach": 9, "sea_daisy": 9}
		var can: Array = Wardrobe.garments().keys().filter(func(id: String) -> bool: return Wardrobe.can_sew(sim, id) and not Wardrobe.has(sim, id))
		Wardrobe.sew(sim, can[0], START)
	what = say(sim, "nell")
	check(what.kind == "thanks" and (what.got.get("thing", "") == "peg_basket" or "peg_basket" in Favours.of(sim).owed), "she notices, and hands something over: %s" % what)
	check(Favours.open(sim).is_empty() and Favours.done(sim).has("f_line"), "and it is done")
	check(sim.state.events.any(func(e: Dictionary) -> bool: return e.type == "favour" and e.id == "f_line"), "and remembered")
	# Somebody who had already done it.
	sim = opening()
	at(sim, "washing_cove")
	say(sim, "nell")
	sim.choose("c_boat", "leave", START)
	sim.state.events.append({"t": START, "type": "sewed", "id": "shawl"})
	sim.state.events.append({"t": START, "type": "sewed", "id": "apron"})
	again(sim, 3.0)
	what = say(sim, "nell")
	check(what.kind == "thanks" and what.say == Favours.all().f_line.already and (what.got.has("thing") or "peg_basket" in Favours.of(sim).owed), "what was done before it was asked counts: %s" % what.kind)


func test_parcel() -> void:
	var sim := opening()
	Folk.of(sim)
	sim.state.people = {"bartle": {"talks": 3}, "nell": {"talks": 3}, "baker": {"talks": 1}}
	sim.state.choices.c_lamp = "lit"
	at(sim, "long_sand")
	sim.state.last_seen_utc = START + 9 * DAY
	again(sim)
	var what := {}
	for i in 5:
		what = say(sim, "baker")
		if what.kind == "ask":
			break
	check(what.kind == "ask" and what.id == "f_bun", "Hetty has a bun for Bartle: %s" % what.id)
	check(Favours.parcels(sim) == ["f_bun"], "it is in the satchel")
	at(sim, "river_mouth")
	what = say(sim, "bartle")
	check(what.kind == "parcel" and what.got.has("dish"), "he takes it, and gives something back: %s" % what.kind)
	check(Favours.parcels(sim).is_empty(), "and it is out of the satchel")


func test_ride() -> void:
	var sim := opening()
	sim.state.people = {"nell": {"talks": 3}, "baker": {"talks": 1}}
	at(sim, "long_sand")
	sim.state.visit.number = 6
	again(sim)
	var what := say(sim, "baker")
	check(what.kind == "ride" and what.id == "r_hetty", "Hetty would like a lift: %s" % what.kind)
	check(Folk._may_ride(sim, "r_low") and Folk._may_ride(sim, "r_high"), "either half of the choir may come along")
	for two: Array in [["r_low", "r_high"], ["r_high", "r_low"]]:  # They would sit side by side, looking for each other.
		Folk.board(sim, two[0])
		check(not Folk._may_ride(sim, two[1]), "and not with the other half on board: %s" % two[1])
		sim.state.folk.aboard.clear()
	Folk.board(sim, "r_hetty")
	sim.come_home(sim.state.last_seen_utc)
	check(Folk.is_aboard(sim, "baker") and "baker" not in Folk.guests_at(sim, "long_sand"), "she is on the crab, and not on the beach as well")
	check(say(sim, "baker", "aboard").id == "m_somebody", "she explains what Somebody is")
	check(say(sim, "baker", "aboard").kind == "line", "and passes the time")
	sim.state.crab.walks += 1
	sim.state.crab.place = "river_mouth"
	again(sim)
	check(say(sim, "baker", "aboard").kind != "off", "she stays on at the wrong beach")
	sim.state.crab.walks += 1
	sim.state.crab.place = "washing_cove"
	again(sim)
	what = say(sim, "baker", "aboard")
	check(what.kind == "off" and what.got.has("dish"), "she gets off at home, and leaves something: %s" % what.kind)
	check(Folk.windows(sim) == [0] and "baker" in Folk.guests_at(sim, "washing_cove"), "there is a light on, and she is at her door")
	# Nobody noticed, so they see themselves off.
	Folk.board(sim, "r_low")
	sim.state.crab.walks += 1
	again(sim)
	check(Folk.is_aboard(sim, "choir_low"), "a passenger waits a visit to be seen off")
	again(sim)
	check(not Folk.is_aboard(sim, "choir_low") and Folk.take_news(sim).size() == 1 and Folk.is_home(sim, "choir_low"), "then goes by themselves, and Nipper passes it on")
	check(Folk.take_news(sim).is_empty(), "once")
	sim.state.people.bartle = {"talks": 5}
	# Bartle, who loses his nerve, and won't be hurried.
	Folk.board(sim, "r_bartle")
	sim.state.crab.walks += 1
	again(sim)
	check(say(sim, "bartle", "aboard").id == "m_slippers" and Folk.is_aboard(sim, "bartle"), "he can't do it the first time")
	check(say(sim, "bartle", "aboard").kind != "off", "nor straight after")
	for i in 4:
		again(sim)
	check(Folk.is_aboard(sim, "bartle"), "and he doesn't slip away")
	sim.state.crab.walks += 1
	again(sim)
	check(say(sim, "bartle", "aboard").kind == "off" and Folk.usual_place(sim, "bartle") == "washing_cove", "the next time he gets off")


## Bartle got off without having been talked to on the way. He still says what he used to do, and who was waving.
func test_bartle_home_early() -> void:
	var sim := opening()
	sim.state.people.bartle = {"talks": 5}
	sim.state.choices.c_lamp = "lit"
	Favours.tell(sim, "r_bartle", START)
	sim.mark_seen("told:cup")
	at(sim, "washing_cove")
	var said := {}
	for visit in 8:
		again(sim)
		var what := say(sim, "bartle")
		said[what.id] = what.say
	check(said.has("m_used_to") and said.has("m_waving"), "he tells the rest on dry land: %s" % [said.keys()])
	check("this" not in said.get("m_used_to", ["this"])[0], "and doesn't talk as if he were still aboard")


## Who is on the sand in Washing Cove, of all who live there: whoever is looked for there, and both of any two who talk together.
func test_in_the_cove() -> void:
	var sim := opening()
	for who: String in Folk.people():
		sim.state.people[who] = {"talks": 5}
	sim.state.choices.merge({"c_boat": "leave", "c_lamp": "lit"})
	for id: String in ["r_hetty", "m_home_hetty", "r_low", "r_maud"]:
		Favours.tell(sim, id, START)
	at(sim, "washing_cove")
	# The lines of two are told with both there, and not before.
	again(sim)
	check(Folk._moment_for(sim, "choir_low", ["beach", "cove"]).get("id", "") != "m_scarf", "nobody says they are joined up again on their own")
	Favours.tell(sim, "r_high", START)
	var with_both := 0
	for visit in 12:
		again(sim, 0.0)
		var here := Folk.guests_at(sim, "washing_cove")
		if "choir_low" in here:
			with_both += int("choir_high" in here)
			check("choir_high" in here and Folk.next(sim, "choir_low").id == "m_scarf", "Mabel is there for the scarf: %s" % [here])
		for who: String in here:  # Whoever has been heard comes last the next time.
			Folk.of(sim).last[who] = int(sim.state.visit.number)
	check(with_both > 1, "and it does come round: %d" % with_both)
	Folk.of(sim).caller = {"who": "choir_high", "visit": Folk.of(sim).visit}
	Folk.of(sim).about = {}
	check(Folk.next(sim, "choir_low").id != "m_scarf", "it waits while she has tea")
	Folk.of(sim).caller = {}
	# Whoever has something to be told is there, and before them whoever has just got off.
	Favours.ask(sim, "f_boots", START)
	for i in 6:
		sim._event("grown", content.plants.keys()[i], START)
	check(Favours.ready_from(sim, "gardener") == "f_boots", "what Maud asked for is done")
	for visit in 6:
		again(sim, 0.0)
		Folk.of(sim).last.gardener = int(sim.state.visit.number)
		check("gardener" in Folk.guests_at(sim, "washing_cove"), "so she is there: %s" % [Folk.guests_at(sim, "washing_cove")])
	Folk.board(sim, "r_dot")
	Folk.of(sim).last.postie = int(sim.state.visit.number)
	Folk.get_off(sim, Folk.seat_of(sim, "postie"), START)
	check(Folk.guests_at(sim, "washing_cove").slice(0, 2) == ["postie", "gardener"], "whoever has just got off is there as well: %s" % [Folk.guests_at(sim, "washing_cove")])
	# One half of the choir doesn't wonder where the other is, underneath her.
	sim.state.favours.told.erase("r_low")
	sim.state.favours.told.erase("r_high")
	Folk.of(sim).last.merge({"choir_low": -1, "baker": 99, "gardener": 99, "mapmaker": 99, "postie": 99, "holiday": 99, "tam": 99}, true)
	again(sim, 9.0)
	check(Folk.guests_at(sim, "river_mouth") == ["choir_low"], "Cyril is at the river: %s" % [Folk.guests_at(sim, "river_mouth")])
	Folk.board(sim, "r_high")
	check(Folk.guests_at(sim, "river_mouth").is_empty(), "and not with Mabel up on the crab")
	again(sim, 0.0)
	check("choir_low" not in Folk.guests_at(sim, "river_mouth"), "nor the next time")


## Nell walks to Long Sand every third visit and drops in for tea, but not when Bartle or Hetty is about to find her at home.
func test_nell_is_home() -> void:
	var sim := opening()
	sim.state.people = {"nell": {"talks": 5}, "bartle": {"talks": 5}, "baker": {"talks": 5}}
	sim.state.choices.merge({"c_boat": "leave", "c_lamp": "lit"})
	for id: String in ["r_hetty", "m_home_hetty", "m_packed"]:
		Favours.tell(sim, id, START - DAY)
	sim.state.crab.place = "river_mouth"
	var where := func() -> Array:
		var out := []
		for visit in 3:
			again(sim)
			sim.state.visit.started_utc = sim.state.last_seen_utc
			Folk.of(sim).caller = {}
			out.append(Cove.nell_place(sim))
			Folk.of(sim).caller = {"who": "nell", "visit": Folk.of(sim).visit}
			out.append(Folk.caller(sim))
		return out
	check(where.call().count("long_sand") == 1 and where.call().count("nell") == 3, "Nell gets about: %s" % [where.call()])
	Folk.board(sim, "r_bartle")
	check(where.call().all(func(w: String) -> bool: return w in ["washing_cove", ""]), "and stays in with Bartle on his way: %s" % [where.call()])
	while int(sim.state.visit.number) % 3 != 1:
		again(sim)
	sim.state.visit.started_utc = sim.state.last_seen_utc
	Folk.of(sim).caller = {}
	Folk.get_off(sim, Folk.seat_of(sim, "bartle"), float(sim.state.last_seen_utc) + 60.0)
	check(Cove.nell_place(sim) == "washing_cove", "she is there to say hello when he comes down")
	check(where.call().count("long_sand") == 1, "and gets about again after that")
	sim.state.favours.told.erase("m_home_hetty")
	check(where.call().count("washing_cove") == 3 and Folk._is_in_cove(sim, "nell"), "Hetty finds her there too")


func test_old_home() -> void:
	var saved := SaveFile.decode(FileAccess.get_file_as_string("res://tests/home_20261222.json"))
	var sim := Sim.new(content, 2)
	sim.resume(saved, float(saved.last_seen_utc) + DAY)
	check(sim.state.has("folk") and sim.state.has("favours") and Favours.open(sim).is_empty(), "a home from before any of this opens")
	var again_: Dictionary = JSON.parse_string(JSON.stringify(sim.state))
	Folk.board(sim, "r_low")
	sim.resume(again_, float(again_.last_seen_utc) + DAY)
	check(sim.state.folk.aboard.is_empty(), "and is read back as it was saved")


# --- Two months ---------------------------------------------------------------------------------------------------------


## Somebody who looks in once a day, talks to whoever is on the beach the crab is at, and does most of what comes up.
## Something sad is asked first, can wait for another day, and comes once a day whoever tells it.
func test_asks_first() -> void:
	var sim := opening(61)
	var now: float = sim.state.last_seen_utc
	Folk.of(sim).last.olive = 1
	sim.talk("olive")
	for id: String in Folk.moments():
		if Folk.moments()[id].who == "olive" and id != "m_olive_eleventh":
			Favours.tell(sim, id, now - 3 * DAY)
	for who: Array in [["walter", "voice"], ["walter", "after"]]:
		Named.of(sim).get_or_add(who[0], {"told": {}, "said": {}, "did": {}}).told[who[1]] = now - 3 * DAY
	var what := Folk.next(sim, "olive")
	check(what.id == "m_olive_eleventh" and what.has("tender"), "Olive asks first: %s" % what)
	Folk.put_off(sim, "m_olive_eleventh")
	check(Folk.next(sim, "olive").id != "m_olive_eleventh", "another day is another day")
	again(sim)
	check(Folk.next(sim, "olive").id == "m_olive_eleventh", "and then she asks again")
	Folk.heard(sim, "olive", Folk.next(sim, "olive"), sim.state.last_seen_utc)
	check(Named.was_tender(sim, sim.state.last_seen_utc) and not Named.was_tender(sim, float(sim.state.last_seen_utc) + 2 * DAY), "nobody else tells something sad straight after")


func test_story() -> void:
	var spread := []
	for home in 12:  # With six, what came up at all hung on where the crab happened to walk.
		var teas := []
		var sim := opening(50 + home)
		if not sim.state.home.items.any(func(i: Dictionary) -> bool: return i.id == "table"):
			sim.state.home.items.append({"uid": 9000, "id": "table", "tile": [4, 4], "turn": 0, "skin": null, "from_place": "long_sand"})
		var r := RandomNumberGenerator.new()
		r.seed = 90 + home
		var told_on := {}
		var got := []
		for day in range(1, 151):
			var now := START + day * DAY + r.randf_range(-2.0, 2.0) * H
			var state: Dictionary = JSON.parse_string(JSON.stringify(sim.state))
			sim.by_night = day % 2 == 0
			sim.resume(state, now)
			_live(sim, day, now)
			_hear_the_animals(sim, now)
			var caller := Folk.caller(sim)
			if caller != "":
				check(teas.is_empty() or day - teas[-1][0] >= Folk.TEA, "nobody drops in too often")
				teas.append([day, caller])
				_chat(sim, caller, "home", now, got, day)
			for seat: Dictionary in Folk.of(sim).aboard.duplicate():
				_chat(sim, seat.who, "aboard", now, got, day)
			if not sim.is_walking() and r.randf() < 0.9 and sim.go_ashore(now):
				var place: String = sim.state.crab.place
				var there: Array = Folk.guests_at(sim, place) + ["bartle", "nell", "ines"].filter(func(who: String) -> bool: return Folk.usual_place(sim, who) == place) + (["olive"] if place == "river_mouth" and sim.been_to("green_pool") else [])
				var scene := Scenes.next(sim, place, func(_who: String) -> bool: return true)  # Which has brought its people, and plays once.
				if not scene.is_empty():
					Scenes.saw(sim, scene.id)
				for who: String in there:
					if who == "olive" or r.randf() < 0.8:
						var with: Array = Folk._others_in(Folk._moment_for(sim, who, Folk._around("beach", place)))
						check(with.all(func(other: String) -> bool: return other in there), "%s is there to have a word with %s, day %d" % [with, who, day])
						_chat(sim, who, "beach", now, got, day)
						if who == Lenses.FROM and Folk._said_today(sim, "lenses") and Lenses.open_list(sim) == "" and Folk.has_lenses(sim, who):
							Lenses.pick(sim, Lenses.to_pick(sim)[0], now)
				for animal: String in Lenses.wanted(sim).slice(0, 1):  # One of them on most visits.
					Lenses.shot(sim, [animal], now)
				if place == "washing_cove" and Hill.may_take(sim):  # Up the hill with the post.
					sim.mark_seen(Hill.TAKEN)
					for who: String in Folk.guests_at(sim, Folk.TOWN):
						_chat(sim, who, "beach", now, got, day)
					if Favours.open_ids(sim).has("f_nine_doors"):
						for i in 9:
							sim.mark_seen(Hill.POSTED % i)
				sim.come_home(now)
			if r.randf() < 0.5 and not sim.is_walking():
				var near: Array = content.neighbours(sim.state.crab.place)
				sim.go_to(near[r.randi() % near.size()], now + 200.0)
			sim.tick(now + 300.0)
			check(Favours.open_ids(sim).filter(Favours.takes_a_turn).size() <= Favours.MOST_OPEN, "never more than three things to do")
			for id: String in Favours.of(sim).told.keys() + Favours.of(sim).done.keys():
				if not told_on.has(id):
					told_on[id] = day
		spread.append(told_on)
		check(teas.size() >= 10 and teas.size() <= 36, "somebody drops in now and then: %d times" % teas.size())
		if OS.has_environment("DAYS"):
			var by_day := {}
			for id: String in told_on:
				by_day.get_or_add(told_on[id], []).append(id)
			print("  home %d teas: %s" % [home, teas])
			for day: int in by_day:
				print("  home %d day %d: %s" % [home, day, ", ".join(by_day[day])])
	var all: Array = Folk.moments().keys() + Folk.rides().keys() + Favours.all().keys().filter(func(id: String) -> bool: return not Favours.is_lost(id))  # Those lie in the old boat.
	for id: String in all:
		if Folk.moments().get(id, {}).get("after", []).any(func(w: Dictionary) -> bool: return w.has("story")):  # Only in the main story: tests/story_beside_1_test.gd.
			continue
		if Folk.moments().get(id, {}).get("passing", false):  # Whoever settles it soon never hears of it.
			continue
		var days: Array = spread.map(func(t: Dictionary) -> int: return t.get(id, 999))
		days.sort()
		if OS.has_environment("DAYS"):
			print("  %s: %s" % [id, days])
		# The ends of what goes on longest. Over 72 homes most of them come at about three months, some just before and some just after.
		var last: bool = id in ["m_dot_last", "m_chairs_two", "m_chairs_ink", "m_wet_3", "m_p_street", "m_fitch_blank", "m_tam_know"]
		check(days[7] < (150 if last else 90) or id in ["m_flour", "m_dropped", "m_from_somebody"], "%s comes up within %s months in two homes of three: %s" % [id, "five" if last else "three", days])


## The people talk about the animals with a name too, so somebody has to have listened to those. Whatever they need is done.
func _hear_the_animals(sim: Sim, now: float) -> void:
	for id: String in Named.all():
		for c: Dictionary in Named.chapters(id):
			for w: Dictionary in c.get("after", []):
				if w.has("did") and not Named.is_told(sim, id, c.id):
					Named.do(sim, w.did.get_slice(":", 0), w.did.get_slice(":", 1), now)
		sim.on_ice = Berg.has_word(sim, id, now)  # Out onto the ice, for what is told only there.
		var c := Named.ready(sim, id, now)
		if Named.manner(sim, id, now) == "news":
			Named.tell(sim, id, now, c.choice.options[0].id if c.has("choice") else "")
		sim.on_ice = false


## Two of them like the far end of Long Sand, but only with nothing to tell, and one of those only while the flat is dry.
func test_the_far_end() -> void:
	var far := {"choir_low": 0, "holiday": 0}
	for who: String in far:
		for i in 60:
			var sim := opening(i)
			sim.state.crab.place = "long_sand"
			sim.state.last_seen_utc = START + i * 3.1 * H
			sim.talk(who)
			Folk.of(sim).visit = i
			if i % 4 != 0:  # Everything they had to tell has been told.
				for m: String in Folk.moments().keys() + Folk.rides().keys():
					Favours.tell(sim, m, START)
				for f: String in Favours.all():
					Favours.finish(sim, f, START)
			Folk.of(sim).about = {"long_sand": [who], "far_sand": [who] if Folk._goes_far(sim, who) else []}
			var news := Folk.has_news(sim, who, "long_sand")
			var is_far := Folk.is_far(sim, who)
			far[who] += int(is_far)
			check(not (news and is_far), "%s is where they are looked for with something to tell" % who)
			if is_far and who == "choir_low":
				check(not FarSand.is_under(FarSand.HUMS, Wildlife.tide(sim.state.last_seen_utc)), "the flat is dry under %s" % who)
			var lines: Array = Folk._data.lines[who].filter(func(l: Variant) -> bool: return l is Dictionary and str(l.get("where", "")) == "far").map(func(l: Dictionary) -> String: return l.say)
			check(lines.size() == 3, "%s has something to say out there" % who)
			if is_far:
				check(Folk.next(sim, who).say[0] in lines, "%s talks about being there" % who)
			else:
				check(Folk.next(sim, who).say[0] not in lines, "%s doesn't, anywhere else" % who)
		check(far[who] > 5 and far[who] < 55, "%s is out there some of the time: %d of 60" % [who, far[who]])


func _chat(sim: Sim, who: String, where: String, now: float, got: Array, day: int) -> void:
	for i in 4:
		var what := Folk.next(sim, who, where)
		got.append([day, what.kind, what.id])
		Folk.heard(sim, who, what, now)
		match what.kind:
			"choice":
				sim.choose(what.asks.id, {"c_lamp": "lit", "c_boat": "leave", "c_stone": "push"}[what.asks.id], now)
			"ride":
				Folk.board(sim, what.id)
				return
			"moment":
				if what.has("asks"):
					Folk.answer(sim, what.id, what.asks.options[0], now)
			"off", "enough":
				return


## What goes on at home meanwhile, roughly as fast as it does for people who play like this.
func _live(sim: Sim, day: int, now: float) -> void:
	if day % 4 == 0:
		var dish: String = Kitchen.dishes().keys()[day / 4]
		sim.state.kitchen.recipes_utc[dish] = now
	if day in [6, 12, 20]:
		sim._event("sewed", ["shawl", "apron", "scarf"][[6, 12, 20].find(day)], now)
	if day % 5 == 0 and day <= 60:
		sim._event("grown", content.plants.keys()[day / 5 - 1], now)
	if day in [9, 18, 27, 40]:
		sim.state.creatures[["crablets", "gull", "tree_frog", "honeyeater"][[9, 18, 27, 40].find(day)]] = {"step": "settled", "since_utc": now, "home_uid": null}
	if day == 3:
		sim._event("made", "workbench", now)
	if day == 10:
		sim._event("made", "hammock", now)
	if day % 7 == 0 and Favours.is_open(sim, Deck.FAVOUR):
		sim.state.deck = {"up": true}
		sim.mark_seen("deck_up")
	if day % 4 == 1:
		Tides.of(sim).letters = mini(18, int(Tides.of(sim).letters) + 1)
	if day == 25 and sim.been_to("river_mouth"):
		sim.state.places.green_pool.visits = 1
	if day >= 16 and sim.been_to("sounding_caves"):
		sim.mark_seen("below")
	if day >= 27 and sim.been_to("river_mouth"):
		for what: String in ["pool_low", "bath", "told:bath", "boathouse_open", "boathouse", "told:boathouse", "hut_open", "hut", "told:hut"]:
			sim.mark_seen(what)
	if FerryHouse.is_open(sim) and sim.state.crab.place == "river_mouth":
		sim.state.bag.stored_items.append({"id": "bench", "from_place": "river_mouth", "skin": null})
		FerryHouse.put(sim, 0, now)
	if day >= 30 and sim.been_to("grass_shoulder"):
		for what: String in ["shell_open", "old_house", "told:shell"]:
			sim.mark_seen(what)
	if day >= 34:
		for what: String in Guide.OTHERS:
			sim.mark_seen(what)
	if day >= 55:  # After Nell has had time to say where to look.
		for what: String in ["cupboard_open", "cup_found", "told:cup"]:
			sim.mark_seen(what)
	if day == 38:
		sim.state.wonders.cave_song = now
	if day == 44:
		Tides.of(sim).seen_utc.paper_boats = now
	if day == 14:
		sim.state.secrets.append("s_hook")
	for item: Dictionary in sim.state.bag.stored_items:
		if item.id == "lighthouse":
			sim.state.home.items.append({"id": "lighthouse", "uid": 9999, "tile": [0, 0], "turn": 0, "placed_utc": now})
			sim.state.bag.stored_items.erase(item)
			break
