extends "res://tests/faults.gd"
## Small promises about what there is to do: the line at the top leads to whoever is waiting, and the page In mind says
## something true about each thing on it, wherever it is read.
##   scripts/test.py gaps_quests


func _task(id: String) -> Dictionary:
	for t: Dictionary in Tasks.all(sim, main.words):
		if t.id == id:
			return t
	return {}


## A home at a landing with these favours asked for, and one of them at the top.
func _with_favour(place: String, id: String, people: Dictionary, events := []) -> void:
	await home_at(place, func(s: Dictionary) -> void:
		s.people = people
		s.places.merge({"washing_cove": {"spots": [], "visits": 2, "refills_utc": 0.0}, "long_sand": {"spots": [], "visits": 2, "refills_utc": 0.0}}))
	for e: Array in events:
		sim._event(e[0], e[1], main.clock.now())
	Favours.ask(sim, id, main.clock.now())
	Hopes.pick(sim, "favour:" + id)
	main.arrivals.know_all()
	main.nipper._rethink()


## "Tell Nell" said what to do, and a touch on it did nothing.
func case_telling_somebody_leads_to_them() -> void:
	await _with_favour("washing_cove", "f_line", {"nell": {"talks": 4}}, [["sewed", "scarf"], ["sewed", "straw_hat"]])
	var key: String = main.nipper.key_of(["hope_tell"])
	check(key != "", "Nell is to be told")
	main.nipper.choose(key)
	await until(func() -> bool: return main.close.is_on() and main.close.talks_to == "Nell", "a touch on the line goes down to her and into the talk", 60.0)
	check(main.shore != null and sim.state.favours.asked.has("f_line"), "down on the beach: %s" % main.hud.toast_text())
	main.close.finish()
	main.hud.close()


## Somebody who gets about can't be gone to. The line used to say the same words again.
func case_somebody_who_gets_about() -> void:
	await _with_favour("washing_cove", "lost_hat", {"holiday": {"talks": 2}, "boat_child": {"talks": 1}})
	var lost: Dictionary = main.nipper._all.filter(func(i: Dictionary) -> bool: return i.id == "hope_lost")[0]
	check(main.hopes.way_of(lost).says == "", "whose it is isn't said")
	main.nipper.help("hope_lost", Quests.Help.TOLD)
	check(main.hopes.way_of(lost).says.contains("Long Sand"), "until it has been told, and then it says where to look: %s" % main.hopes.way_of(lost))


## "Tell Mr Dace, on holiday next time you meet."
func case_names_fit_in_a_sentence() -> void:
	for id: String in Favours.all():
		sim.state.favours.asked[id] = 1.0
	for t: Dictionary in Tasks.all(sim, main.words):
		if t.pin.begins_with("favour:"):
			for text: String in t.steps.map(func(s: Dictionary) -> String: return s.text) + [t.note]:
				check(not text.contains(", on holiday") and not text.contains(", low choir") and not text.contains(", high choir"), text)
	sim.state.favours.asked.clear()


## Washing Cove shows two or so of those who live there on a day. Whoever something is carried to is one of them.
func case_whoever_a_parcel_is_for_is_there() -> void:
	await home_at("washing_cove", func(s: Dictionary) -> void:
		s.created_utc = GameClock.time() - 90.0 * 86400.0
		for who: String in Folk.people():
			s.people[who] = {"talks": 3}
		s.places["washing_cove"] = {"spots": [], "visits": 2, "refills_utc": 0.0})
	for ride: String in Folk.rides():
		sim.state.favours.told[ride] = 1.0
	for who: String in ["bartle", "choir_low", "gardener", "boat_child"]:
		var f := Favours.of(sim)
		f.asked = {{"bartle": "f_bun", "choir_low": "lost_song", "gardener": "lost_boot", "boat_child": "lost_boat"}[who]: 1.0}
		f.done = {}
		for i in 12:  # Other days, with others at home.
			sim.state.folk.visit = i
			sim.state.folk.about = {}
			sim.state.folk.last = {who: 1000}  # And everybody else has waited longer.
			check(who in Folk.guests_at(sim, "washing_cove"), "%s is at the cove, day %d: %s" % [who, i, sim.state.folk.about])


## A tree of the home's own fruit is a tree.
func case_any_tree_is_a_tree() -> void:
	var trees: Array = Favours.all().f_tree.want[0].grown
	for id: String in main.content.plants:
		check(("tree" in main.content.plants[id].tags) == (id in trees), "%s counts as a tree for Maud" % id)


## From up at home Who's who said that Olive wasn't out today, with Olive at the pool behind this very beach.
func case_olive_is_at_the_pool() -> void:
	Story.switch(false)  # With it she speaks in passing.
	await home_at("river_mouth", func(s: Dictionary) -> void:
		s.people["olive"] = {"talks": 2}
		for place: String in ["river_mouth", "green_pool"]:
			s.places[place] = {"spots": [], "visits": 2, "refills_utc": 0.0})
	var way: Dictionary = main.known.seek.way_to(main.known.seek.one_of("olive"))
	check(way.how == "down", "the way is down and up the river: %s" % way)
	main.known.seek.go_to(main.known.seek.one_of("olive"))
	await until(func() -> bool: return main.close.is_on() and main.close.talks_to == "Olive", "and it ends in a talk", 90.0)
	main.close.finish()
	main.hud.close()


# --- What the page says can be done ---------------------------------------------------------------------------------


func _at_river(ashore := true, edit := Callable()) -> void:
	await home_at("river_mouth", func(s: Dictionary) -> void:
		for place: String in ["river_mouth", "green_pool", "grass_shoulder"]:
			s.places[place] = {"spots": [], "visits": 2, "refills_utc": 0.0}
		s.secrets = s.secrets.filter(func(id: String) -> bool: return id not in ["s_steps", "s_hook"])
		s.people["bartle"] = {"talks": 2}
		s.people["olive"] = {"talks": 2}
		if edit.is_valid():
			edit.call(s))
	if ashore:
		await down()
		await wait(1.0)
	main.arrivals.know_all()


## The pool is behind this very beach, and the page said that it would wait for us.
func case_what_is_up_the_path_is_walked_to() -> void:
	await _at_river()
	var pool := _task("pool")
	var way: Dictionary = main.hopes.way_to(pool)
	check(way.answer == main.words.mind.go.format({"place": main.content.place_in("green_pool")}), "it can be gone to: %s" % way)
	way.go.call()
	await until(func() -> bool: return sim.walked_in == "green_pool", "up the river", 90.0)
	await until(func() -> bool: return main.nipper.idea.get("id", "") == "fern", "and he shows what it was about", 30.0)
	var landing: Dictionary = main.hopes.way_to(_task("landing"))
	check(landing.answer != "", "what is on the beach can be gone back to: %s" % landing)
	landing.go.call()
	await until(func() -> bool: return sim.walked_in == "", "and down again", 90.0)
	check(main.shore != null, "still on the ground")


## Everything they want is there, so there is nothing to be shown and nowhere to go for it.
func case_an_animal_on_its_way_sends_nobody_anywhere() -> void:
	for ashore: bool in [false, true]:
		await _at_river(ashore, func(s: Dictionary) -> void: s.creatures["honeyeater"] = {"step": "visiting", "since_utc": GameClock.time() - 60.0, "home_uid": null})
		var task := {"id": "animal_honeyeater", "place": "grass_shoulder", "pin": "", "note": "", "steps": [{"text": "", "done": false, "idea": "rest"}]}
		var way: Dictionary = main.hopes.way_to(task)
		check(way.answer == "" and way.says == "", "ashore %s: %s" % [ashore, way])


## The tall tree is reached from the garden. On the beach the page said to have a look round there.
func case_the_lamp_is_hung_from_home() -> void:
	await _at_river()
	var hook := _task("hook")
	check(not hook.is_empty() and main.hopes.way_to(hook).says == main.words.mind.from_home, "it says from where: %s" % main.hopes.way_to(hook))
	await main.ashore.go_up()
	await wait(1.0)
	check(main.hopes.way_to(_task("hook")).answer == "", "up there it is theirs to work out")
	main.nipper.help("hook", Quests.Help.TOLD)
	check(main.hopes.way_to(_task("hook")).answer == main.words.quest.there, "and up there it can be shown: %s" % main.hopes.way_to(hook))


## Somebody in the garden with something to tell had no way to them on the page.
func case_news_at_home_is_gone_to() -> void:
	await _at_river(false, func(s: Dictionary) -> void:
		Homes.know_the_four(s)
		s.creatures["crablets"] = {"step": "settled", "since_utc": GameClock.time() - 9.0 * 86400.0, "home_uid": null}
		for id: String in Residents.LINE:
			s.get_or_add("neighbours", {})[id] = Named.NEW.duplicate(true).merged({"told": {Named.chapters(id)[0].id: GameClock.time() - 9.0 * 86400.0}}, true))
	var found := ""
	for id: String in Residents.LINE:
		for c: Dictionary in Named.chapters(id):  # On with the story, until one of them has something to tell just now.
			if found == "" and not _task("news_" + id).is_empty() and Named.place_of(sim, id) == Tasks.HOME:
				found = id
			if found == "":
				Named._kept(sim, id).told[c.id] = main.clock.now() - 5.0 * 86400.0
	var way: Dictionary = main.hopes.way_to(_task("news_" + found)) if found != "" else {}
	check(way.get("answer", "") != "", "%s has news, and can be gone to: %s" % [found, way])
	if way.get("answer", "") == "":
		return
	way.go.call()
	await until(func() -> bool: return main.close.is_on(), "it ends in a talk", 40.0)
	main.close.finish()
	main.hud.close()


## What is kept at the top was not at the top on the one beach where it could be done.
func case_kept_at_the_top_on_their_own_beach() -> void:
	await _at_river()
	Favours.ask(sim, "f_bun", main.clock.now())
	main.nipper._rethink()
	check(main.nipper.idea.id != "hope_favour", "not unless it is chosen")
	main.hopes.keep("favour:f_bun")
	main.nipper._since = 1000.0  # What was there before has had its time.
	main.nipper._rethink()
	check(main.nipper._all[0].id == "hope_favour", "it comes first where Bartle is: %s" % [main.nipper._all.map(func(i: Dictionary) -> String: return i.id)])
	main.nipper.choose(main.nipper.key_of(["hope_favour"]))
	await until(func() -> bool: return main.close.is_on() and main.close.talks_to == "Bartle", "and a touch goes over to him", 60.0)
	main.close.finish()
	main.hud.close()


## With ideas switched off there is no line at the top, and "Keep this at the top" did nothing that could be seen.
func case_without_a_line_nothing_is_kept_there() -> void:
	await _at_river()
	Favours.ask(sim, "f_bun", main.clock.now())
	main.ideas_on = false
	var way: Dictionary = main.hopes.way_to(_task("f_bun"))
	check(way.answer == main.words.quest.see.format({"who": "Bartle"}), "it leads to Bartle instead: %s" % way)
	check(main.hopes.way_to(_task("animal_tree_frog")).answer == "" or _task("animal_tree_frog").pin == "", "and an animal is only read about")
	main.ideas_on = true
	check(main.hopes.way_to(_task("f_bun")).beside.answer == main.words.mind.keep, "with ideas on it can be kept as well")
