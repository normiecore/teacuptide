extends "res://tests/faults.gd"
## The third part of the main story, played in the real game from where it begins (StoryPath.at_part): soap, a bow, a swimming
## lesson, two benches and a walk, a bell, and a seat on a slope. Each case starts just before what it plays, so that one that fails
## says where. The rules of it alone are in story_test.gd.
##   scripts/test.py story_part_3      With a folder: a picture of each.

const StoryPath := preload("res://tests/story_path.gd")

var began := {}
var skipped := ""


func _init() -> void:
	Story.switch(true)
	var args := OS.get_cmdline_user_args()
	pictures = args[0] if args.size() else ""
	process_frame.connect(func() -> void:  # What leads into a scene goes on after it. The scenes themselves have a test of their own.
		if main == null or not main.scene_view.is_on():
			skipped = ""
		elif main.scene_view.shot >= 0 and skipped != main.scene_view.now.id:  # Once, as by a finger.
			skipped = main.scene_view.now.id
			main.scene_view.skip())


func picture(what: String) -> void:
	if pictures == "":
		return
	RenderingServer.render_loop_enabled = true  # Nothing is drawn in between. It needs --fixed-fps.
	for i in 5:
		await process_frame
	await super(what)
	RenderingServer.render_loop_enabled = false


## The same from close by, with somebody in the middle.
func _close_by(what: String, node: Node3D, far := 2.6, from := Vector3.ZERO) -> void:
	if pictures == "" or not is_instance_valid(node):
		return
	var was: Camera3D = main.look.stage.get_camera_3d()
	var near := Camera3D.new()
	main.look.stage.add_child(near)
	near.fov = 34.0
	var at := node.global_position + Vector3(0, 0.35, 0)
	near.look_at_from_position(at + (from if from != Vector3.ZERO else was.global_position - at).normalized() * far, at)
	near.current = true
	main.hud.visible = false
	await picture(what)
	main.hud.visible = true
	was.current = true
	near.queue_free()


## A home that has just begun this part, at this place, where these have been heard and done already.
func _at(place: String, heard := [], done := [], more := Callable()) -> void:
	RenderingServer.render_loop_enabled = pictures == ""
	if began.is_empty():
		began = StoryPath.at_part(main.content, 3).state
	var from := began.duplicate(true)
	await home_at(place, func(s: Dictionary) -> void:
		for key: String in ["neighbours", "story", "people", "favours", "secrets", "choices"]:
			s[key] = from[key]
		s.visit = {"started_utc": GameClock.time() - 600.0, "number": 20, "creature_stepped": true, "wonder_rolled": true, "flowers_rolled": true}
		s.steps_seen = from.steps_seen.duplicate()
		for step: String in Homes.seen_all(main.content):
			if not step.get_slice(":", 0) in ["told", "story", "kept"] and step not in s.steps_seen:
				s.steps_seen.append(step)
		for who: String in ["walter", "pearl"]:
			s.neighbours.erase(who))
	var now: float = main.clock.now() - 90000.0
	for which: String in heard:
		var kept := Named._kept(sim, which.get_slice(":", 0))
		kept.told[which.get_slice(":", 1)] = now
	for job: String in done:
		var it := StoryJobs.by_id(job)
		StoryJobs._kept(sim, job).n = StoryJobs.need(it)
		if it.has("did_for"):
			Named.do(sim, it.did_for[0], it.did_for[1], now)
		if it.has("of"):
			StoryJobs._kept(sim, job).spots = [0, 2]
	if more.is_valid():
		more.call()
	main.light_override = "day"
	check(Story.part(sim) == 3 and not Story.has_ended(sim, 3), "the third part is going on")
	if place != "home" and not main.shore:
		await down()
		await wait(1.0)
	main.hud.hush()


func _stand(tile: Vector2i) -> void:
	main.walker.enter(tile, main.shore.at, main.shore.can_walk)
	main.whereabouts.begin()
	await wait(1.6)
	main.hud.hush()


const POOL := Vector2i(9, -4)


## Touches somebody, listens to the end, and takes this answer if it is offered.
func _talk(who: String, answer := "") -> void:
	var node: Node3D = main.story_play.node_of(who)
	check(node != null, who + " is there")
	if node == null:
		return
	if Folk.people().has(who):
		main.islanders.talk(who, node)
	else:
		main.whereabouts.talk(who)
	await _through(answer)


func _through(answer := "") -> void:
	for i in 50:
		await wait(0.3)
		if answer != "" and button(answer) != null:
			await press(answer)
			return
		if main.hud.has_bubble():
			main.hud._outside.call()
		elif i > 4 and answer == "" and not main.hud.is_open():
			return
	check(answer == "", "nobody offered: " + answer)


func _finished(job: String, seconds := 20.0) -> void:
	await until(func() -> bool: return StoryJobs.is_done(sim, job), job + " is done", seconds)


func _steps() -> Array:
	return Story.task(sim).steps.filter(func(s: Dictionary) -> bool: return not s.done).map(func(s: Dictionary) -> String: return s.text)


func case_the_bath() -> void:
	await _at("river_mouth", ["walter:met"])
	check(StoryJobs.fault(main.content) == "", "every job can be done: " + StoryJobs.fault(main.content))
	check(Story.task(sim).title == "Who is singing in the pipe?", "the first question: " + Story.task(sim).title)
	await _stand(POOL)
	check(main.story_play.waits("walter"), "Walter wants something")
	await _talk("walter")  # What is in the list comes before what is only said in passing.
	check(StoryJobs.of(sim, "walter_soap").get("asked", false), "he says what is missing")
	await _through()
	await _talk("walter", "Pass it")
	await picture("p3_flannel")
	await _through("Pass it")
	await _through("Pass it")
	await _finished("walter_flannels")
	await _through()
	check("Walter came for a bath, and has no soap" in _steps(), "it is in the list: %s" % [_steps()])
	sim.state.bag.stored_items.append({"id": "soap", "from_place": "long_sand", "skin": null, "look": {"scent": "", "left": 4}})
	await _talk("walter", "Give it to him")
	await _finished("walter_soap")
	await _through()
	check(sim.stored_count("soap") == 0 and Named.did(sim, "walter", "soap") == 1, "he has it")
	check(Named.ready(sim, "walter", main.clock.now()).is_empty(), "and the water isn't warm yet")
	check(not Tasks.open(sim, main.words).any(func(t: Dictionary) -> bool: return t.id == "do_walter_bath"), "it is in the list once")
	check(main.hopes.way_to(Story.task(sim)).answer == StoryJobs.words().go, "there is a button: %s" % main.hopes.way_to(Story.task(sim)))
	check(main.story_play.node_of("jug") == main.shore.extras.jug, "and it leads to the jug")
	await picture("p3_jug")
	await _close_by("p3_close_jug", main.shore.extras.jug, 4.0)
	var river: Shore = main.shore
	var pipe: Vector3 = river.extras.spring.global_transform * (SpringModels.MOUTH + Vector3(-0.10, 0.06, -0.16))
	check(main.pastimes.named("warm").tap_ashore(on_screen(pipe), Vector3.ZERO, Vector3.DOWN), "a touch on the cold pipe")
	await until(func() -> bool: return Named.did(sim, "walter", "warm") > 0, "pours the jug as well", 12.0)
	await wait(1.1)
	await picture("p3_pours")
	await _close_by("p3_close_pours", main.shore.extras.jug, 4.0)
	await until(func() -> bool: return main.hud.has_bubble(), "and he says what he hears without being asked", 12.0)
	await _through()
	check(Named.is_told(sim, "walter", "bath"), "the singing in the pipe")
	await _on_to_the_caves()


## A step somewhere nobody has been has a button that leads there, and the place isn't named.
func _on_to_the_caves() -> void:
	sim.state.places.erase("sounding_caves")
	var task := Story.task(sim)
	check(Tasks.next_step(task).at == Tasks.FAR, "the next step is somewhere new: %s" % [Tasks.next_step(task)])
	for at: String in main.content.landings():
		sim.state.crab.place = at
		if "sounding_caves" in sim.can_go():
			check(main.hopes.way_to(task).answer == main.words.quest.there, "from %s it can be gone to: %s" % [at, main.hopes.way_to(task)])
		else:
			print("no way yet from ", at)
	sim.state.crab.place = "river_mouth"


func case_a_bow_and_two_feet() -> void:
	await _at("river_mouth", ["walter:met", "walter:bath", "pearl:met", "walter:message", "pearl:answer", "walter:reply"], ["walter_flannels", "walter_soap", "pearl_slab"])
	check(Story.task(sim).title == "Will Walter get out of the bath?", "the question now: " + Story.task(sim).title)
	await _stand(POOL)
	await _talk("walter")
	check("bow" in main.hud.toast_text(), "what he would like: " + main.hud.toast_text())
	var bow := Wardrobe._add(sim, "bow", 0.0)
	Wardrobe.wear(sim, int(bow.uid), main.clock.now())  # As anything that was only just sewn is.
	main.dressing.refresh()
	check("\"bow\"" in str(main.dressing._shown), "the player has it on")
	await _talk("walter", "Do it up")
	await _finished("walter_tie")
	await _through()
	check(StoryJobs._clothes(sim, "bow").is_empty() and not "\"bow\"" in str(main.dressing._shown), "the bow is his, and off the player: %s" % [main.dressing._shown])
	await wait(0.6)
	check(main.story_play.node_of("walter").get_meta("worn", {}).has("tie"), "and he has it on")
	await picture("p3_bow")
	await _close_by("p3_close_bow", main.story_play.node_of("walter"), 2.6, Vector3(-1, 0.5, 0.35))
	check(Named.ready(sim, "pearl", main.clock.now()).get("id") == "knows", "Pearl has seen it")
	var now: float = main.clock.now()
	Named._kept(sim, "pearl").told["knows"] = now
	Named._kept(sim, "walter").told["june"] = now
	await _talk("walter", "Shoes off")
	await _finished("walter_feet")
	check(main.person.action == "sit", "the player sits on the edge: " + main.person.action)
	await _through()
	await wait(1.0)
	await picture("p3_feet")
	await _close_by("p3_close_feet", main.person, 3.5, Vector3(-1, 0.35, 0.15))


func case_the_swimming_lesson() -> void:
	await _at("river_mouth", ["walter:met", "walter:bath", "pearl:met", "walter:message", "pearl:answer", "walter:reply", "pearl:knows", "walter:june"],
			["walter_flannels", "walter_soap", "pearl_slab", "walter_tie", "walter_feet"], func() -> void:
				var now: float = main.clock.now()
				Named._kept(sim, "walter").told["june"] = now - 60.0
				Named._kept(sim, "walter").told["quiet"] = now - 30.0)
	await _stand(POOL)
	check(Named.ready(sim, "pearl", main.clock.now()).is_empty(), "Pearl doesn't ask straight after that")
	check("Button has a swimming lesson" in _steps(), "the lesson is in the list: %s" % [_steps()])
	await _talk("walter", "Scrub his back")
	await picture("p3_back")
	await _finished("walter_back")
	await _through()
	check(main.story_play.waits("button"), "Button has his lesson")
	await picture("p3_button")
	await _close_by("p3_close_button", main.story_play.node_of("button"), 4.5)
	await _talk("button", "Hold him up")
	await wait(1.0)
	await picture("p3_chin")
	await _close_by("p3_close_chin", main.story_play.node_of("button"), 4.0)
	await _through("Hold him up")
	await _through("Hold him up")
	await _finished("button_swim")
	await _through()
	await picture("p3_laughs")
	check(Named.ready(sim, "pearl", main.clock.now()).get("id") == "brings", "one light thing is enough, and Pearl may ask: %s" % [Named.was_tender(sim, main.clock.now())])


const HEARD := ["walter:met", "walter:bath", "pearl:met", "walter:message", "pearl:answer", "walter:reply", "pearl:knows", "walter:june", "walter:quiet"]
const DONE := ["walter_flannels", "walter_soap", "pearl_slab", "ines_leaning", "walter_tie", "walter_feet", "walter_back", "button_swim"]


func _with_an_answer(which: String) -> Callable:
	return func() -> void:
		Named._kept(sim, "pearl").choice = {"tell": which}


func _reach(spot: int) -> void:
	var job := StoryJobs.by_id("benches")
	var was := StoryJobs.count(sim, "benches")
	main.story_play._go_to(job, spot, main.shore)
	for i in 60:
		await wait(0.25)
		if button_spot("put") != Vector2.INF:
			await touch_button("put")
		if StoryJobs.count(sim, "benches") > was or "sit-down" in main.hud.toast_text() or "For three" in main.hud.toast_text():
			return


func case_two_benches() -> void:
	await _at("sounding_caves", HEARD + ["pearl:brings"], DONE, _with_an_answer("bring"))
	await _stand(Vector2i(11, 13))
	check("Walter can't walk as far as the caves" in _steps(), "in the list: %s" % [_steps()])
	await picture("p3_marks")
	await _close_by("p3_close_marks", main.person, 6.0)
	await _reach(0)
	check(StoryJobs.count(sim, "benches") == 0 and "For three" in main.hud.toast_text(), "a long bench is needed: " + main.hud.toast_text())
	for i in 2:
		sim.state.bag.stored_items.append({"id": "long_bench", "from_place": "long_sand", "skin": null})
	main.hud.hush()
	await _reach(0)
	check(StoryJobs.count(sim, "benches") == 1, "one stands at the foot of the path")
	await wait(1.0)
	check(main.story_play.node_of("button") != null, "Button tries it")
	check(not main.shore.can_walk(Vector2i(12, 12)), "nobody walks through it")
	await picture("p3_bench_one")
	await _close_by("p3_close_bench_one", main.story_play.node_of("button"), 4.0)
	await wait(12.0)
	main.hud.hush()
	await _reach(1)
	check(StoryJobs.count(sim, "benches") == 1, "another right beside it won't do")
	await until(func() -> bool: return "sit-down" in main.hud.toast_text(), "Button says so", 10.0)
	check(sim.stored_count("long_bench") == 1, "and it is still in the satchel")
	main.hud.hush()
	await _reach(2)
	check(StoryJobs.is_done(sim, "benches"), "halfway is right")
	await wait(1.0)
	await picture("p3_bench_two")
	var seat: Vector3 = main.shore.to_global(WalterOut.seat(sim, 1, 1.0))
	main.story_play.parts[3].tap(on_screen(seat))
	await until(func() -> bool: return main.person.action == "sit", "a bench is for anybody to sit on", 20.0)
	check(main.shore.has_way(Vector2i(12, 5)) if main.shore.has_method("has_way") else main.walker.has_way([Vector2i(12, 5)] as Array[Vector2i]), "and there is still a way up")


func case_out_of_the_bath() -> void:
	await _at("river_mouth", HEARD + ["pearl:brings"], DONE + ["benches"], _with_an_answer("first"))
	await _stand(POOL)
	await _talk("walter")
	check(StoryJobs.is_done(sim, "walter_far"), "how far he can walk")
	await _talk("walter")
	check("cloth" in main.hud.toast_text(), "a blanket is wanted: " + main.hud.toast_text())
	sim.state.bag.materials.cloth = 2
	sim.state.cloth = ["pigface", "moonflower"]
	await _talk("walter", "Sew it")
	await _finished("walter_blanket")
	await _through()
	await wait(0.6)
	check(StoryJobs.of(sim, "walter_blanket").colours == ["pigface", "moonflower"] and main.story_play.node_of("walter").get_meta("worn", {}).has("wrap"), "he has it on, in the colours it was woven")
	await picture("p3_blanket")
	await _close_by("p3_close_blanket", main.story_play.node_of("walter"), 2.6, Vector3(-1, 0.5, 0.35))
	await _talk("walter", "Hold out a hand")
	await _finished("walter_out")
	await _through()
	await wait(2.0)
	check(PoolDays.here(sim, "green_pool", "day").get("walter") == null, "he isn't in the bath any more")
	check(PoolDays.here(sim, "sounding_caves", "day").has("walter"), "he is on his way")


func case_the_walk() -> void:
	await _at("sounding_caves", HEARD + ["pearl:brings"], DONE + ["benches", "walter_far", "walter_blanket", "walter_out", "ines_order"], _with_an_answer("first"))
	await _stand(Vector2i(10, 13))
	await picture("p3_foot")
	await _talk("walter", "Go with him")
	await until(func() -> bool: return StoryJobs.count(sim, "walter_walk") == 1, "he gets to the first bench", 60.0)
	await wait(1.5)
	await picture("p3_sits")
	await _close_by("p3_close_sits", main.story_play.node_of("walter"), 3.5)
	var node: Node3D = main.story_play.node_of("walter")
	check(node.position.distance_to(WalterOut.seat(sim, 0, 1.0)) < 0.3, "he sits on it: %s" % node.position)
	await wait(6.0)
	await _talk("walter", "Go with him")
	await wait(6.0)
	await picture("p3_walks")
	await _through("Tell her about June")
	await _through()
	await _finished("walter_walk", 30.0)
	await _through()
	check(Named.did(sim, "walter", "walked") == 1, "he has walked all the way")
	await wait(1.0)
	await picture("p3_second")
	await _close_by("p3_close_second", main.story_play.node_of("walter"), 4.0)
	await until(func() -> bool: return "s_marks" in sim.state.secrets, "the slab moves over", 30.0)
	await _through()
	check("Pearl is singing somewhere under the caves" in _steps(), "what is next: %s" % [_steps()])


const OUT := ["benches", "walter_far", "walter_blanket", "walter_out", "ines_order", "walter_walk"]


func case_the_bell() -> void:
	await _at("sounding_caves", HEARD + ["pearl:brings"], DONE + OUT, func() -> void:
		Named._kept(sim, "pearl").choice = {"tell": "first"}
		sim.state.secrets.append("s_marks"))
	await _stand(Vector2i(11, 4))
	var chamber: Pastime = main.pastimes.named("chamber")
	chamber.enter(main.shore)
	await until(func() -> bool: return chamber.on, "down the steps")
	await wait(1.0)
	for i in 3:
		chamber._strike()
		await until(func() -> bool: return not chamber._busy, "it rings", 20.0)
		await wait(1.0)
	await until(func() -> bool: return chamber._answered(), "the crab has heard it", 30.0)
	chamber.leave()
	await until(func() -> bool: return sim.seen("told:below"), "what the room remembers is known", 20.0)
	await until(func() -> bool: return main.mode == main.Mode.SHORE, "up again")
	await _stand(Vector2i(11, 6))
	await picture("p3_top")
	check(main.story_play.waits("pearl"), "Pearl is waiting at the top")
	await _talk("pearl")
	check(StoryJobs.is_done(sim, "pearl_waits"), "she can't go out there by herself")
	sim.state.bag.materials.stone = 2
	main.story_play._go_to(StoryJobs.by_id("third_step"), 0, main.shore)
	for i in 30:
		await wait(0.3)
		if button_spot("put") != Vector2.INF:
			await touch_button("put")
			break
	await _finished("third_step")
	check(Named.ready(sim, "walter", main.clock.now()).get("id") == "voice", "and the wall has something to say")
	await _stand(Vector2i(10, 7))
	await _talk("walter", "Go on")
	await _through()
	await until(func() -> bool: return Named.is_told(sim, "walter", "voice"), "June buys the tickets", 20.0)
	await wait(2.0)
	await _talk("pearl")
	check(StoryJobs.is_done(sim, "pearl_bench"), "Pearl sits down outside")
	await picture("p3_pearl_bench")
	await _close_by("p3_close_pearl_bench", main.story_play.node_of("pearl"), 3.5)


func _moves(to: String) -> void:
	var at_home := to == "crab"
	await _at("river_mouth", HEARD + ["pearl:brings", "walter:voice"], DONE + OUT + ["pearl_waits", "third_step", "pearl_bench"], func() -> void:
		Named._kept(sim, "pearl").choice = {"tell": "first"}
		for what: String in ["told:below", "story:walked_back"]:
			sim.mark_seen(what))
	await _stand(POOL)
	await picture("p3_out")
	check(Named.ready(sim, "walter", main.clock.now()).get("id") == "after", "where they will live, the same day")
	await _talk("walter", "Here on the crab" if at_home else "By the warm water")
	await _through()
	check(sim.state.neighbours.walter.choice.get("home") == to, "chosen: %s" % [sim.state.neighbours.walter.choice])
	if at_home:
		main.ashore.leave_now()
		main.set_mode(main.Mode.HOME)
		await wait(3.0)
	main.whereabouts.begin()
	await wait(1.5)
	await _talk("walter", "Hang them up")
	await _finished("moved_home" if at_home else "moved_pool")
	await _through()
	await wait(1.5)
	check(is_instance_valid(main.story_play.parts[3]._hung), "two tickets hang there")
	await picture("p3_tickets_" + to)
	await _close_by("p3_close_tickets_" + to, main.story_play.parts[3]._hung, 2.4)


func case_by_the_warm_water() -> void:
	await _moves("bath_house")


func case_on_the_crab() -> void:
	await _moves("crab")
	if main.mode != main.Mode.HOME:
		return
	sim.state.home.items = sim.state.home.items.filter(func(i: Dictionary) -> bool: return not "seat" in main.content.objects[i.id].get("tags", []))
	sim.state.home.terraces = ["terrace_1", "terrace_2", "terrace_3", "terrace_4", "terrace_5"]  # The sides that came with the parts before this one.
	await until(func() -> bool: return Ledge.is_budding(sim.state) or Ledge.bud(sim, main.clock.now()), "a third side is due", 20.0)
	check(Growths.of_side(sim) == Growths.SLOPE and not sim.seen("story:slope"), "and it is the one that slopes")
	main.ledge._choose(Ledge.sides(sim)[0])
	check(sim.seen("story:slope"), "it is seen to come as soon as it is picked")
	check(WalterOut.slope_seat(sim).is_empty() and not WalterOut.has_slope(sim), "nothing can stand on it before it is raked over")
	Ledge.give(sim, main.clock.now())
	check(WalterOut.has_slope(sim), "then it is garden")
	var slope := Content.rect_of(Growths.ground_of(sim, Growths.SLOPE))
	main.whereabouts.begin()
	await wait(4.0)
	await _talk("walter")
	check(StoryJobs.is_done(sim, "slope_look"), "Walter has come to see it")
	check("The crab has been lying on one side" in _steps(), "in the list: %s" % [_steps()])
	sim.state.bag.stored_items.append({"id": "bench", "from_place": "long_sand", "skin": null})
	for x in slope.size.x:
		for y in slope.size.y:
			if WalterOut.slope_seat(sim).is_empty():
				sim.place_stored("bench", slope.position + Vector2i(x, y), 0, main.clock.now())
	await until(func() -> bool: return sim.seen("story:seat_tips"), "a bench is put down on it", 10.0)
	sim.state.bag.materials.stone = 1
	await _talk("walter", "Put a stone under it")
	await _finished("slope_seat")
	await _through()
	await picture("p3_slope")
	await _close_by("p3_close_slope", main.story_play.node_of("walter"), 4.0)
	await until(func() -> bool: return Story.has_ended(sim, 3), "the part is over", 10.0)


## One of the newer shells never gets a slope, so nothing may wait for one.
func case_a_newer_shell() -> void:
	await _moves("bath_house")
	check(not Story.has_ended(sim, 3) and "The crab has been lying on one side" in _steps(), "on the first shell the slope is still to come")
	sim.state.shell = Shell.fresh().merged({"nth": 3}, true)
	await until(func() -> bool: return Story.has_ended(sim, 3), "without a slope the part is over once Walter has moved", 10.0)
	var told: Array = Story.finished(sim).filter(func(t: Dictionary) -> bool: return t.id == "story_3")[0].steps.map(func(t: Dictionary) -> String: return t.text)
	check(not told.any(func(t: String) -> bool: return "slope" in t or "lying on one side" in t), "and what is told of it has no slope: %s" % [told])


func case_an_older_home() -> void:
	await _at("sounding_caves", HEARD + ["pearl:brings", "walter:voice"], [], func() -> void:
		sim.state.story.jobs = {}
		sim.state.neighbours.walter.did = {"warm": [5.0]}
		sim.state.neighbours.pearl.did = {"song": [5.0]}
		Named._kept(sim, "button").did.erase("swum"))
	for job: String in ["walter_soap", "walter_tie", "benches", "walter_blanket", "walter_walk", "button_swim"]:
		check(StoryJobs.is_done(sim, job), job + " was before this")
	check(Story.question(sim, 3) == "Will Walter get out of the bath?", "the question")
	await _stand(Vector2i(11, 12))
	check(main.shore.can_walk(Vector2i(13, 13)), "the beach is as it was")
	sim.mark_seen("told:below")
	check(StoryJobs.with(sim, "pearl", "sounding_caves").get("id", "") == "pearl_mud" or PoolDays.here(sim, "sounding_caves", "day").get("pearl") == null, "Pearl sees the mud")
	await until(func() -> bool: return Story.has_ended(sim, 3), "and that is all of this part", 10.0)
