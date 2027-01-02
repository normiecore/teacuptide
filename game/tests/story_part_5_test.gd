extends "res://tests/faults.gd"
## The last part of the main story, from its first day, in the places where it happens: everybody's way home, Bartle's luggage, a cup,
## a wet day, and what was made for the player.
##   scripts/test.py story_part_5      With a folder: a picture of each.

const Path := preload("res://tests/story_path.gd")

var _states := {}


func _init() -> void:
	Story.switch(true)
	var args := OS.get_cmdline_user_args()
	pictures = args[0] if args.size() else ""


## A home that has gone along part 5 until this holds, with the crab at rest in a place.
func _begin(place: String, done: Array, edit := Callable()) -> void:
	var going: Sim = Path.at_part(main.content, 5)
	var now := float(going.state.last_seen_utc)
	for turn in 300:
		if Deeds.met(going, done):
			break
		now += 120.0
		going.state.last_seen_utc = now
		if not Path.does_something(going, now):
			now += 86400.0
	check(Deeds.met(going, done), "it gets so far: %s" % [done])
	going.state.people.merge({"nell": {"talks": 3}})
	var s: Dictionary = JSON.parse_string(JSON.stringify(going.state))
	# The days that have gone by are set back from today.
	var by := GameClock.time() - 60.0 - now
	for id: String in s.favours.told:
		s.favours.told[id] = float(s.favours.told[id]) + by
	for key: String in ["began", "ended"]:
		for which: String in s.story[key]:
			s.story[key][which] = float(s.story[key][which]) + by
	s.crab.name = "Pebble"
	await home_at(place, func(own: Dictionary) -> void:
		s.crab.merge(own.crab, true)
		for key: String in own:
			if not s.has(key) or key in ["visit", "last_seen_utc", "created_utc", "steps_seen"]:
				s[key] = own[key] if key != "steps_seen" else own.steps_seen + s.steps_seen
		own.clear()
		own.merge(s)
		own.stats = own.get("stats", {})
		if edit.is_valid():
			edit.call(own))
	check(Story.part(sim) == 5 and Story.is_about(sim, "nell"), "the story is about Nell now")


## A scene that takes the view is passed over: what follows from it is what is tried here.
func wait(seconds: float) -> void:
	await super(seconds)
	if main and main.scene_view.is_on():
		main.scene_view.skip()
		await super(0.5)


func _gathers() -> void:
	for kind: String in ["stone", "clay", "driftwood"]:
		sim.state.bag.materials[kind] = int(sim.state.bag.materials.get(kind, 0)) + 5


func _ashore() -> void:
	main.ashore.go_down()
	await until(func() -> bool: return main.mode == main.Mode.SHORE, "down on the sand", 60.0)
	await wait(1.5)


## Whatever is being said is touched on, and this answer given when it comes.
func _through(answer := "") -> void:
	for i in 60:
		await wait(0.35)
		if answer != "" and button(answer) != null:
			await press(answer)
			return
		if main.hud.has_bubble():
			main.hud._outside.call()
		elif i > 3 and answer == "":
			return
	check(answer == "", "nobody offered: " + answer)


## All the spots of a job, by going to each.
func _spots(id: String) -> void:
	var job := StoryJobs.by_id(id)
	check(StoryJobs.is_open(sim, job), "%s can be done" % id)
	var on: Node3D = main.home
	for area: Shore in main.shore.parts() if main.shore else []:
		if area.place == job.place:
			on = area
	for i: int in StoryJobs.left_in(sim, job):
		var before := StoryJobs.count(sim, id)
		main.story_play._go_to(job, i, on)
		for turn in 120:
			await wait(0.25)
			if StoryJobs.count(sim, id) > before:
				break
			if job.has("verb") and button_spot(job.button) != Vector2.INF:
				await touch_button(job.button)
		check(StoryJobs.count(sim, id) > before, "%s: spot %d can be reached. At %s: %s, %s" % [id, i, main.walker.tile, main.hud.toast_text(), StoryJobs.short(sim, job)])
	check(StoryJobs.is_done(sim, id), "%s is done" % id)


func _with(id: String) -> void:
	var job := StoryJobs.by_id(id)
	check(StoryJobs.is_open(sim, job), "%s can be done" % id)
	var node: Node3D = main.story_play.node_of(job.who)
	check(node != null, "%s is there for %s" % [job.who, id])
	if node == null:
		return
	check(main.story_play.talk(job.who, node), "%s has something to say" % job.who)
	await _through(job.get("verb", ""))
	await until(func() -> bool: return StoryJobs.is_done(sim, id), "%s is done" % id, 15.0)
	await _through()


func _talks(who: String, where := "beach") -> void:
	await until(func() -> bool: return not main.hud.has_bubble() and not main.close.is_on(), "%s's turn" % who, 20.0)
	main.islanders.talk(who, where)
	await _through()


func case_all_of_it_by_its_rules() -> void:
	check(StoryJobs.fault(main.content) == "", "every job can be done: " + StoryJobs.fault(main.content))
	var s: Sim = Path.at_part(main.content, 5)
	check(Story.part(s) == 5 and not Story.has_ended(s, 5), "it can be begun without the others")
	Path.go(s, Story.LAST + 1, func(_now: float) -> void: pass)
	check(Story.is_over(s), "and comes to its end: %s" % [Story.task(s).get("steps", []).filter(func(x: Dictionary) -> bool: return not x.done)])
	check(Story.finished(s)[-1].note == "That was chapter 1.", "and says so")
	check(Story.so_far(s)[-1].pages.size() == 8, "with all its pages")


## A name that no scene has is passed over without a word, so it has to be looked for.
func case_every_scene_is_there() -> void:
	var read: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/story/part_5.json"))
	var ids := ["first_crossing", "teacup", "sign", "label"]  # Called from the code.
	for page: Dictionary in read.part.pages:
		ids.append(page.scene)
	for wait_for: Dictionary in read.waits.values():
		var film: Variant = wait_for.get("film", "")
		ids.append_array(film.map(func(f: Dictionary) -> String: return f.id) if film is Array else [film])
	for job: Dictionary in StoryJobs.all():
		if int(job.get("part", 0)) == 5:
			ids.append(job.get("scene", ""))
	for id: String in ids:
		check(id == "" or not SceneView.by_id(id).is_empty(), "there is a scene called " + id)


func case_nobody_is_in() -> void:
	await _begin("washing_cove", [{"story": 5}])
	check(Folk.windows(sim).is_empty(), "there isn't a light in it")
	await _ashore()
	await _spots("doors")
	await picture("five_doors")
	check("hands you a peg" in main.hud.toast_text() or not main.story_play._lines.is_empty(), "Nell hands over a peg")


func case_the_first_window() -> void:
	await _begin("washing_cove", [{"told": "r_hetty"}])
	check(Folk.windows(sim).is_empty(), "Hetty is home, and her oven is cold")
	await _ashore()
	_gathers()
	await picture("five_oven_broken")
	await _spots("stove")
	await picture("five_oven")
	await _with("stove_lit")
	check(Folk.windows(sim) == [0], "a window is lit")
	check(sim.seen("story:stove"), "and the story goes on")
	var panes: MeshInstance3D = main.shore.extras.get("windows")
	check(panes != null and panes.material_override == main.look.tall, "the light gets out of the way with its house")
	await wait(3.0)
	var sid: NeighbourSpots.One = main.whereabouts.spots.washing_cove.ones.get("sid")
	print("PROBE ", Named.ready(sim, "sid", main.clock.now()).get("id"), " ", Named.of(sim).sid.told.keys(), " ", sid != null, " ", sid.minds.get("at") if sid else 0, main.talking_now() if main.has_method("talking_now") else "", main.close.is_on(), main.whereabouts.talking_to())
	check(Hoard.is_stopping(sim) and sid != null and is_same(sid.minds.get("at"), Strand.STEP_TILE), "Sid is at her step by the time the list says so")
	await picture("five_window")


func case_a_letterbox() -> void:
	await _begin("washing_cove", [{"told": "r_dot"}])
	await _ashore()
	_gathers()
	await _with("dot_asks")
	await _spots("letterbox")
	await picture("five_letterbox")


func case_bartle_on_the_beach() -> void:
	await _begin("river_mouth", [{"seen": "story:stove"}, {"told": ["r_low", "r_high"]}], func(s: Dictionary) -> void:
		s.favours.told.erase("m_label")
		s.story.get("jobs", {}).erase("bartle_bench")
		for id: String in ["m_boathouse", "m_used_to", "m_case", "m_wave", "m_name", "r_bartle", "m_slippers"]:
			s.favours.told.erase(id)
		for id: String in ["socks", "socks_paired", "shoes", "bartle_asks"]:
			s.story.get("jobs", {}).erase(id)
		s.steps_seen = s.steps_seen.filter(func(x: String) -> bool: return x not in ["told:boathouse", "told:cup", "cup_found", "cupboard_open"])
		s.bag.stored_items.append({"id": "bench", "from_place": "", "skin": null}))
	await _ashore()
	await _spots("bartle_bench")
	await picture("five_bench")
	await _talks("bartle")
	for i in 4:
		if Favours.is_told(sim, "m_label"):
			break
		await _talks("bartle")
	check(Favours.is_told(sim, "m_label"), "the label is seen")
	sim.mark_seen("boathouse")
	sim.mark_seen("told:boathouse")
	await _talks("bartle")
	for i in 3:
		if Favours.is_told(sim, "m_used_to"):
			break
		await _talks("bartle")
	check(Favours.is_told(sim, "m_boathouse") and Favours.is_told(sim, "m_used_to"), "he owns up straight after his last fib")
	await _with("bartle_asks")
	await _talks("bartle")
	check(Favours.is_told(sim, "m_case"), "the case springs open")
	main.story_play.refresh()
	await picture("five_socks")
	await _spots("socks")


func case_socks_and_a_name() -> void:
	await _begin("washing_cove", [{"job": "socks"}])
	await _ashore()
	for i in 4:
		if not Favours.is_told(sim, "m_wave"):
			await _talks("nell")
	check(Favours.is_told(sim, "m_wave"), "she says who waved")
	await _with("socks_paired")
	main.islanders.talk("nell")
	await _through("Say nothing")
	await _through()
	check(Favours.is_told(sim, "m_name:quiet"), "and he has a name")


## Somebody stood beside Bartle on "Bartle asked if you take luggage", and the list and Nipper said only that again.
func case_the_lift_says_what_is_next() -> void:
	await _begin("river_mouth", [{"told": "m_name"}], func(s: Dictionary) -> void:
		s.favours.told.erase("r_bartle")
		s.favours.told.erase("m_slippers")
		s.choices.c_lamp = "lit"
		s.folk.aboard = [])
	var step: Dictionary = Story.about(5).steps.filter(func(s: Dictionary) -> bool: return s.get("done", []) == [{"told": "r_bartle"}])[0]
	var how := func() -> String: return Story.how(sim, step, main.content.name_of)
	check("Bartle" in how.call() and "There's room" in how.call() and "River Mouth" not in how.call(), "a place nobody has been to isn't named: " + how.call())
	for place: String in ["river_mouth", "washing_cove"]:
		sim.state.places[place] = sim.state.places.get(place, {}).merged({"visits": 1}, true)
	check("Bartle" in how.call() and "River Mouth" not in how.call() and "There's room" in how.call(), "who and the answer, and not where to whoever is there: " + how.call())
	sim.state.crab.place = "long_sand"
	check("River Mouth" in how.call(), "from somewhere else, where he is: " + how.call())
	sim.state.crab.place = "river_mouth"
	main.hopes.open_page()
	await until(func() -> bool: return main.crabs.book is HopePage, "the list opens", 5.0)
	var book: HopePage = main.crabs.book
	book.side = HopePage.STORY
	book.unroll(Story.task(sim).id)
	book._lay(false)
	await wait(1.0)
	var said := func() -> Array: return book._list.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	check(step.text in said.call() and how.call() not in said.call(), "the step stands there, and nothing is said before anybody asks")
	check(button("Show me how") != null, "with a button for how, for the first of them")
	book._show_how(step.idea)
	await wait(0.6)
	check(how.call() in said.call(), "a touch says how: %s" % [said.call().slice(0, 12)])
	await picture("five_lift_how")
	main.crabs.close_book()
	await wait(0.5)
	await _ashore()
	for i in 8:
		if button("Another day") != null:
			break
		main.islanders.talk("bartle")
		await _through("")
		await wait(0.4)
	main.islanders.talk("bartle")
	await _through("Another day")
	await wait(1.0)
	check(not Folk.is_aboard(sim, "bartle") and Folk._ride_for(sim, "bartle") == "r_bartle", "after “Another day” he asks again at the next touch")
	Folk.of(sim).aboard = [{"id": "r_hetty", "who": "baker", "walks": 0, "visit": 0}, {"id": "r_dot", "who": Folk.rides().r_dot.who, "walks": 0, "visit": 0}]
	check("seats" in how.call(), "with the crab full it says so: " + how.call())
	Folk.of(sim).aboard = []
	Folk.board(sim, "r_bartle")
	check("Washing Cove" in how.call(), "aboard, where he gets off: " + how.call())
	Favours.tell(sim, "m_slippers", GameClock.time())
	check("cases" in how.call(), "in his slippers, where his shoes are: " + how.call())


func case_his_shoes() -> void:
	await _begin("washing_cove", [{"told": "m_name"}], func(s: Dictionary) -> void:
		s.favours.told.erase("r_bartle")
		s.favours.told.erase("m_slippers")
		s.folk.aboard = [{"id": "r_bartle", "who": "bartle", "walks": int(s.crab.get("walks", 0)) - 1, "visit": 0}])
	await wait(3.0)
	check(Folk.is_aboard(sim, "bartle") and is_instance_valid(main.story_play.parts[5]._cases), "his cases came up with him")
	await picture("five_cases")
	main.islanders.talk("bartle", "aboard")
	await _through()
	check(StoryJobs.is_done(sim, "bartle_aboard"), "he shows how it is steered")
	await _talks("bartle", "aboard")
	check(Favours.is_told(sim, "m_slippers") and Folk.is_aboard(sim, "bartle"), "he sits down again")
	await _talks("bartle", "aboard")
	check(Folk.is_aboard(sim, "bartle"), "and stays until he has shoes")
	await _spots("shoes")
	await picture("five_shoes")
	await wait(8.0)
	await _talks("bartle", "aboard")
	check(Favours.is_told(sim, "r_bartle"), "then he goes down")


## The film, and all that comes after it. Then once more without it, as for whoever can't be shown one.
func case_the_teacup() -> void:
	for film: bool in [true, false]:
		await _begin("washing_cove", [{"seen": "cup_found"}], func(s: Dictionary) -> void:
			s.steps_seen = s.steps_seen.filter(func(x: String) -> bool: return x != "told:cup")
			s.bag.stored_items = s.bag.stored_items.filter(func(t: Dictionary) -> bool: return t.id != "first_cup"))
		await _ashore()
		var jetty: Pastime = main.pastimes.named("jetty")
		check(jetty.is_next(), "she waits at the end of the jetty")
		if not film:
			SceneView._all = SceneView.all().filter(func(one: Dictionary) -> bool: return one.id != "teacup")
		var said := []
		var hears := func(line: String) -> void: said.append(line)
		main.close.said.connect(hears)
		jetty.meet()
		check(jetty.on, "she is gone to")
		if film:
			check(main.scene_view.is_on(), "the film runs")
		for i in 160:
			await wait(0.35)
			check(not main.hud.is_open() or main.hud.has_bubble(), "she says it herself, in a bubble")
			if main.hud.has_bubble():
				main.hud._outside.call()
			if not jetty.on:
				break
		check(not jetty.on, "it ends by itself")
		for line: String in main.words.jetty.reason:
			check(line in said, "she gives her reason: %s" % [said])
		check("You take this home. It'll want it somewhere it can see it." in said, "and gives the cup away")
		check(sim.seen("told:cup") and sim.stored_count("first_cup") == 1, "one cup is in the satchel")
		check(jetty._cup == null, "and none in her hands")
	SceneView._all = []


func case_a_cup_for_the_hook() -> void:
	await _begin("washing_cove", [{"seen": "told:cup"}])
	sim.state.bag.stored_items = sim.state.bag.stored_items.filter(func(t: Dictionary) -> bool: return t.id != "clay_cup")
	await _ashore()
	var nell: Node3D = main.story_play.node_of("nell")
	main.story_play.talk("nell", nell)
	await _through()
	check(not StoryJobs.is_done(sim, "nell_cup") and "potter" in main.hud.toast_text(), "it is said where a cup comes from: " + main.hud.toast_text())
	sim.state.bag.stored_items.append({"id": "clay_cup", "from_place": "", "skin": null})
	main.story_play.talk("nell", nell)
	await _through("Give it to her")
	await until(func() -> bool: return StoryJobs.is_done(sim, "nell_cup"), "she has a cup", 15.0)
	check(sim.stored_count("clay_cup") == 0, "the one that was made")


func case_a_wet_day() -> void:
	await _begin("washing_cove", [{"heard": "pim:place"}, {"told": "r_bartle"}], func(s: Dictionary) -> void:
		for id: String in ["m_pairs", "m_wet_1", "m_wet_2", "m_board"]:
			s.favours.told.erase(id)
		s.story.get("jobs", {}).erase("wet_washing"))
	await _ashore()
	await _talks("bartle")
	for i in 4:
		if Favours.is_told(sim, "m_pairs"):
			break
		await _talks("bartle")
	check(Favours.is_told(sim, "m_pairs"), "the washing matches")
	await wait(2.0)
	check(main.weather.kind == "shower", "and it comes on to rain")
	for i in 30:  # Seconds of weather, which pass more slowly where pictures are drawn by hand.
		main.weather.step(1.0)
	check(main.weather.rain > 0.6, "within half a minute, over somebody who is ashore")
	await wait(1.0)
	await picture("five_rain")
	await _spots("wet_washing")
	await until(func() -> bool: return main.pastimes.named("washing")._hung.filter(func(n: Node3D) -> bool: return n.visible).size() == 1, "one thing is left on the line")
	await picture("five_taken_in")
	await _talks("bartle")
	check(Favours.is_told(sim, "m_wet_1") and Favours.is_told(sim, "m_wet_2"), "he says what he saw, and what he doesn't know")


func case_what_everybody_made() -> void:
	await _begin("washing_cove", [{"told": "m_wet_1"}, {"told": ["r_hetty", "r_dot", "r_low", "r_high", "r_maud"]}], func(s: Dictionary) -> void:
		s.favours.told.erase("m_board")
		s.favours.told.m_wet_1 = GameClock.time() - 50.0
		s.steps_seen.append("cup_twice"))
	await wait(3.0)
	check(not Favours.is_told(sim, "m_board"), "not before a night has gone by")
	sim.state.favours.told.m_wet_1 = GameClock.time() - 2.0 * 86400.0
	await until(func() -> bool: return Favours.is_told(sim, "m_board"), "somebody is on the ladder", 20.0)
	check(main.home.sim.state.home.items.any(func(i: Dictionary) -> bool: return i.id == "somebody_sign") or sim.stored_count("somebody_sign") == 1, "there is a sign")
	await wait(3.0)
	check(main.story_play.parts[5]._here.size() >= 3, "and they have all stayed: %s" % [main.story_play.parts[5]._here.keys()])
	await picture("five_sign")
	await _with("nell_free")
	await until(func() -> bool: return main.story_play._lines.is_empty() and main.hud.toast_text() == "", "all is said", 60.0)
	var cup: Pastime = main.pastimes.named("cup")
	cup.go_to()
	await wait(4.0)
	cup.goal = 1.0
	await until(func() -> bool: return cup.low > 0.99, "the cup goes down", 25.0)
	cup.goal = 0.0
	await until(func() -> bool: return cup.low < 0.1, "and comes up", 25.0)
	await picture("five_label")
	await until(func() -> bool: return sim.seen("story:label"), "with something tied to it", 25.0)
	check("k_label" in sim.state.bag.keepsakes, "which is kept")
	await until(func() -> bool: return Story.is_over(sim), "and that was all", 10.0)
