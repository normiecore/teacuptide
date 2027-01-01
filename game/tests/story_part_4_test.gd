extends "res://tests/faults.gd"
## The fourth part of the story, played by itself in a home that has just come to it: a lid that is gone, a gull followed home, whose plates
## they are, a wall of bricks, three holes on the way to a door, and a crab that needs a larger house.
##   scripts/test.py story_part_4      With a folder: a picture of each.

const StoryPath := preload("res://tests/story_path.gd")
const Cast := preload("res://world/neighbours/part_4.gd")


func _init() -> void:
	Story.switch(true)
	var args := OS.get_cmdline_user_args()
	pictures = args[0] if args.size() else ""


func case_the_list_is_sound() -> void:
	check(StoryJobs.fault(main.content) == "", "every job can be done: " + StoryJobs.fault(main.content))
	for job: Dictionary in StoryJobs.all().filter(func(j: Dictionary) -> bool: return int(j.get("part", -1)) == 4 and j.has("runs")):
		check(main.story_play.parts[4].has_method(job.runs), "the part can do " + job.runs)


## A home at part 4 in which all of these have been done already.
## Scenes that take the view are somebody else's to test. Here each is skipped as soon as it runs.
func _skips() -> void:
	if is_instance_valid(main) and main.scene_view and main.scene_view.is_on():
		main.scene_view.skip()


func _home(place: String, heard: Array, jobs: Array, seen := [], did := {}) -> void:
	if not process_frame.is_connected(_skips):
		process_frame.connect(_skips)
	await home_at(place, func(s: Dictionary) -> void:
		s.story = {"began": {"0": 5.0, "1": 5.0, "2": 5.0, "3": 5.0, "4": 9.0}, "ended": {"0": 6.0, "1": 6.0, "2": 6.0, "3": 6.0}, "jobs": {}}
		s.neighbours = {"sid": {"told": {}, "did": {}}, "doris": {"told": {}, "did": {}}}
		s.neighbours = {}
		s.steps_seen = Homes.seen_all(main.content).filter(func(step: String) -> bool: return not step.begins_with("shell_") and not step in ["told:shell", "story:lid", "told:cup"]) + [Story.NEW] + seen
		for id: String in jobs:
			s.story.jobs[id] = {"n": StoryJobs.need(StoryJobs.by_id(id)), "asked": true}
		for each: String in main.content.places:
			s.places[each] = {"spots": [], "visits": 1, "refills_utc": 0.0, "last_utc": GameClock.time()}
		for id: String in heard + ["button:met", "walter:met", "marram:met", "nettle:met"]:
			var one: Dictionary = s.neighbours.get_or_add(id.get_slice(":", 0), Named.NEW.duplicate(true))
			one.told[id.get_slice(":", 1)] = 7.0
		for id: String in did:
			var one: Dictionary = s.neighbours.get_or_add(id.get_slice(":", 0), Named.NEW.duplicate(true))
			one.did[id.get_slice(":", 1)] = range(did[id]).map(func(_i: int) -> float: return 8.0)
		for who: String in ["olive", "baker"]:
			s.people[who] = {"talks": 5})
	check(Story.part(sim) == 4 and not Story.has_ended(sim, 4), "it is part 4")
	main.ideas_on = false


## Ashore at a landing, or in the place behind it.
func _ashore(inland := "") -> void:
	await down()
	await wait(1.5)
	if inland != "":
		main.walker.go(main.hopes._tiles_of(inland), false, Callable())
		await until(func() -> bool: return sim.here() == inland, "walking in to " + inland, 60.0)
	await wait(1.5)


## Something on a spot is walked to and done.
func _spot(id: String, kind := "") -> void:
	var job := StoryJobs.by_id(id)
	check(StoryJobs.is_open(sim, job), id + " can be done now")
	var area: Node3D = main.home
	for part: Shore in main.shore.parts() if main.shore else []:
		if part.place == job.place:
			area = part
	for i: int in StoryJobs.left_in(sim, job) if job.spots.size() > 1 else range(StoryJobs.need(job)):
		var n := StoryJobs.count(sim, id)
		main.hud.close()
		main.story_play._go_to(job, i if job.spots.size() > 1 else 0, area)
		if kind != "" and i == 0:
			await touch_button(kind)
		await until(func() -> bool: return StoryJobs.count(sim, id) > n, "%s is done once more (%d)" % [id, n], 25.0)
		await wait(0.8)


## Somebody who should be here is touched, and answered.
func _with(id: String, answer := "") -> void:
	var job := StoryJobs.by_id(id)
	await until(func() -> bool: return main.story_play.node_of(job.who) != null, "%s is here for %s" % [job.who, id], 12.0)
	var node: Node3D = main.story_play.node_of(job.who)
	if node == null:
		return
	check(main.story_play.waits(job.who), "%s has something to say: %s" % [job.who, id])
	main.story_play.talk(job.who, node)
	await _through(answer)
	if job.get("runs", "") == "" and job.get("times", 1) == 1:
		await until(func() -> bool: return StoryJobs.is_done(sim, id), id + " is done", 15.0)
		await _through()


func _hears(who: String, chapter: String) -> void:
	await until(func() -> bool: return Named.ready(sim, who, main.clock.now()).get("id", "") == chapter, "%s has %s to tell, and not %s" % [who, chapter, Named.ready(sim, who, main.clock.now()).get("id", "")], 5.0)
	await until(func() -> bool: return main.neighbours.node_of(who) != null, who + " is here", 12.0)
	main.neighbours.talk(who, main.neighbours.node_of(who))
	await _through("Go on" if Named.ready(sim, who, main.clock.now()).has("tender") else "")
	await _through()
	await until(func() -> bool: return Named.is_told(sim, who, chapter), "%s told %s" % [who, chapter], 10.0)


## Whatever is being said is touched on, and this answer given when it comes.
func _through(answer := "") -> void:
	var still := 0
	for i in 60:
		await wait(0.35)
		if answer != "" and button(answer) != null:
			await press(answer)
			return
		if main.hud.has_bubble():
			still = 0
			main.hud._outside.call()
		else:
			still += 1
			if still > 5 and answer == "":
				return
	check(answer == "", "nobody offered: " + answer)


const MET := ["sid:met", "sid:rude"]
const KNOWN := MET + ["sid:shrug"]
const DUG := {"doris:dug": 3, "sid:reason": 3}


func case_the_lid() -> void:
	await _home("river_mouth", ["button:wants"], [])
	check(Story.task(sim).title == "Who took your lid?", "the question: %s" % [Story.task(sim).title])
	main.story_play.refresh()
	await picture("p4_lid")
	await _spot("lid")
	check(sim.seen("story:lid"), "it is known that it's gone")
	await wait(2.0)
	await _ashore()
	await _hears("sid", "met")
	await _hears("sid", "rude")
	check(Story.task(sim).title == "What happened to Sid's wing?", "then another: %s" % [Story.task(sim).title])
	await _with("what_lid")


## It was once behind a teapot, in a home without a fire, and nobody could find it.
func case_the_feather_can_be_found() -> void:
	for fire: bool in [true, false]:
		await _home("river_mouth", ["button:wants"], [])
		sim.state.home.items = sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id != "fire_ring")
		if fire:
			var on: Vector2i = main.free_tile_near(Vector2i(3, 4))
			sim.state.home.items.append({"id": "fire_ring", "tile": [on.x, on.y], "turn": 0, "uid": sim._uid()})
			main.home.refresh()
		sim.state.story.jobs.erase("lid")
		var part: StoryPart = main.story_play.parts[4]
		await until(func() -> bool: return is_instance_valid(part._star) and part._star.visible, "a star shows where it is", 4.0)
		await wait(1.0)
		check((is_instance_valid(part._pot) and part._pot.visible) != fire, "there is a pot, over a fire or on the ground")
		var at: Array = part.where(StoryJobs.by_id("lid"), 0)
		var yaw: float = View.SHOTS.home.yaw
		check(not part._is_behind(Vector2i(at[0], at[1]), Vector2(sin(yaw), cos(yaw))), "nothing tall is before it")
		await picture("p4_feather_%s" % fire)
	await _spot("lid")
	check(main.story_play.parts[4]._pot.get_meta("plate"), "then a plate lies on it")


func case_three_reasons() -> void:
	await _home("river_mouth", MET, ["lid", "what_lid"], ["story:lid"])
	await _ashore("green_pool")
	for id: String in ["reason_olive", "reason_button", "reason_walter"]:
		await _with(id)
	check(Named.did(sim, "sid", "reason") == 3, "three reasons")
	check(StoryJobs.is_open(sim, StoryJobs.by_id("good_evening")), "and a good evening to take to him")
	check(Named.ready(sim, "sid", main.clock.now()).get("id", "") == "shrug", "he has something to say about them")


func case_follow_him_home() -> void:
	await _home("river_mouth", KNOWN, ["lid", "what_lid", "reason_olive", "reason_button", "reason_walter", "good_evening"], ["story:lid"], {"sid:reason": 3})
	await _ashore()
	await _with("follow", "Follow him")
	for i in Cast.STOPS.size():
		await until(func() -> bool: return Cast.stop == i, "he is at stop %d" % i, 30.0)
		await wait(3.0)
		await picture("p4_follow_%d" % i)
		main.walker.go([Cast.STOPS[i] + Vector2i(1, 1), Cast.STOPS[i] + Vector2i(1, 0), Cast.STOPS[i] + Vector2i(0, 1)] as Array[Vector2i], false, Callable())
	await until(func() -> bool: return sim.here() == "grass_shoulder" and main.mode == main.Mode.SHORE, "and it ends on Grass Shoulder", 40.0)
	await until(func() -> bool: return Named.did(sim, "sid", "followed") == 1 and StoryJobs.is_done(sim, "follow"), "he was followed", 5.0)
	check(main.light_now() == "dusk", "it is dusk")
	await wait(5.0)
	await picture("p4_door")
	await _hears("sid", "burrow")
	check(Story.task(sim).title == "Who looked after Sid?", "now there is a question: %s" % [Story.task(sim).title])
	await _spot("borrow_plate")
	check(StoryJobs.shown(sim, StoryJobs.by_id("borrow_plate"), 0) == "round_door_10", "one plate fewer")
	main.ashore.leave_now()
	main.set_mode(main.Mode.HOME)
	await wait(2.0)
	check(main.light_override == "", "at home the light is the clock's again")
	await _with("plate_own")


func case_left_on_the_way() -> void:
	await _home("river_mouth", KNOWN, ["lid", "what_lid", "good_evening"], ["story:lid"], {"sid:reason": 3})
	await _ashore()
	await _with("follow", "Follow him")
	await until(func() -> bool: return Cast.stop == 0, "he sets off", 20.0)
	main.ashore.leave_now()
	main.set_mode(main.Mode.HOME)
	await until(func() -> bool: return Cast.stop == -1, "whoever goes home isn't following", 10.0)
	await wait(1.0)
	check(StoryJobs.is_open(sim, StoryJobs.by_id("follow")) and not main.story_play._busy, "and can follow him another time")


func case_under_the_hill() -> void:
	var before := KNOWN + ["sid:burrow", "doris:met", "doris:wants"]
	await _home("grass_shoulder", before, ["lid", "what_lid", "good_evening", "follow", "borrow_plate"], ["story:lid"], DUG.merged({"sid:followed": 1, "sid:plate": 3}))
	await _ashore("burrows")
	await _with("scone")
	await picture("p4_scone")
	await _spot("scone_plate")
	await _hears("doris", "digs")
	await _with("wall_ask")
	sim.state.bag.materials.bricks = 6  # Just made, and brought.
	await _spot("wall", "build")
	check(int(sim.state.bag.materials.get("bricks", 0)) == 0, "six bricks went in")
	await wait(1.0)
	await picture("p4_wall")
	await _hears("doris", "ninth")
	await _with("plates_fit", "He thinks it was meant for somebody else.")
	check(int(StoryJobs.of(sim, "plates_fit").get("chose", 0)) == 1, "what was said is kept")
	await _with("basket", "Carry it")
	await until(func() -> bool: return Cast.where(sim, "doris") == "grass_shoulder", "and she goes", 5.0)


func case_knock() -> void:
	await _home("grass_shoulder", KNOWN + ["sid:burrow", "doris:met", "doris:wants", "doris:digs", "doris:ninth"], ["lid", "what_lid", "good_evening", "follow", "borrow_plate", "scone", "scone_plate", "wall_ask", "wall", "plates_fit", "basket"], ["story:lid"],
		DUG.merged({"sid:followed": 1, "sid:plate": 3, "doris:wall": 1, "doris:scone": 1}))
	await _ashore()
	for n in [1, 2, 3]:
		await wait(1.5)
		await picture("p4_hole_%d" % n)
		await _spot("hole_%d" % n)
	await wait(2.0)
	await _with_choice("knock", "Knock for her")
	await until(func() -> bool: return Named.is_told(sim, "doris", "hers"), "the rest is theirs, by itself", 30.0)
	await _through()
	await picture("p4_after")
	main.story_play.talk("sid", main.story_play.node_of("sid"))
	for i in 4:
		await _through("Keep" if i % 2 else "Not yours")
	await until(func() -> bool: return StoryJobs.is_done(sim, "tidy"), "his place is tidy", 15.0)
	check(Named.did(sim, "sid", "tidied") == 1, "and he knows it")


## One that leads straight on into something else.
func _with_choice(id: String, answer: String) -> void:
	var who: String = StoryJobs.by_id(id).who
	await until(func() -> bool: return main.story_play.node_of(who) != null, who + " is here", 12.0)
	main.story_play.talk(who, main.story_play.node_of(who))
	await _through(answer)
	await until(func() -> bool: return StoryJobs.is_done(sim, id), id + " is done", 10.0)
	await _through()


const TO_HERS := KNOWN + ["sid:burrow", "doris:met", "doris:wants", "doris:digs", "doris:ninth", "doris:hers"]


func case_a_larger_house() -> void:
	await _home("grass_shoulder", TO_HERS, [], ["story:lid", "told:shell"])
	check(StoryJobs.is_done(sim, "basket") and not StoryJobs.is_open(sim, StoryJobs.by_id("lid")), "whoever has heard them both begins with the crab")
	await _ashore()
	await wait(8.0)
	await picture("p4_restless")
	await _spot("restless")
	check(sim.seen("story:restless"), "it is known what is wrong")
	main.ashore.leave_now()
	main.set_mode(main.Mode.HOME)
	await wait(2.0)
	var node: Node3D = main.story_play.node_of("nettle")
	check(node != null, "Nettle is at home")
	main.story_play.talk("nettle", node)
	await _through()
	check("rope walk" in main.hud.toast_text(), "she says what it takes: " + main.hud.toast_text())
	for item: Dictionary in sim.state.home.items:  # What they have is made into one, where it can stand.
		if not House.is_house(item) and main.content.objects[item.id].get("size", [1, 1]) != [1, 1]:
			item.merge({"id": "rope_walk", "built": 1}, true)
			break
	check(Stages.most(sim, "rope_walk") == 1, "there is a rope walk")
	sim.state.bag.materials.rope = 4
	await _with("rope_1", "Twist it")
	await _with("rope_2", "Twist it")
	check(Named.did(sim, "nettle", "ropes") == 2 and not Moving.is_there(sim), "two ropes, and no shell yet")
	check(sim.seen("moving_day"), "and the bay knows that the shell may be brought")
	check(Tasks.next_step(Story.task(sim)).get("idea", "") == "job_tow", "it is to be fetched next: %s" % [Tasks.next_step(Story.task(sim))])


func case_bring_it_in_and_move() -> void:
	await _home("long_sand", TO_HERS, ["restless", "rope_1", "rope_2"], ["story:lid", "told:shell", "story:restless", "moving_day"], {"nettle:ropes": 2})
	check(not Moving.is_there(sim), "the shell isn't there by itself")
	check(Tasks.next_step(Story.task(sim)).get("idea", "") == "job_tow", "it is to be fetched from the bay: %s" % [Tasks.next_step(Story.task(sim))])
	sim.state.bay.merge({"mine": 4, "size": Raising.BY_THEN}, true)
	check(Raising.tow(sim), "the crab may take it")
	await _ashore()
	await until(func() -> bool: return StoryJobs.is_done(sim, "tow"), "it is there", 20.0)
	await wait(3.0)
	check(Moving.is_there(sim) and main.new_shell.is_out(), "and lies in the shallows")
	await _with("tow_sid")
	await picture("p4_towed")
	check(Tasks.next_step(Story.task(sim)).get("idea", "") == "job_look_on", "next it is to be looked at: %s" % [Tasks.next_step(Story.task(sim))])
	sim.mark_seen("shell_looked")
	main.ashore.leave_now()
	main.set_mode(main.Mode.HOME)
	await wait(2.0)
	await picture("p4_packing")
	main.story_play._go_to(StoryJobs.by_id("packing"), 0, main.home)
	await until(func() -> bool: return main.hud.is_open(), "it asks what to carry", 20.0)
	main.hud.close()  # Android's own way back, or another page in its place: nobody will answer any more.
	await until(func() -> bool: return not main.story_play.is_busy(), "the story doesn't wait for that answer for ever", 5.0)
	check(StoryJobs.count(sim, "packing") == 0, "and nothing was packed")
	for n in 3:
		main.story_play._go_to(StoryJobs.by_id("packing"), 0, main.home)
		await until(func() -> bool: return main.hud.is_open() or StoryJobs.count(sim, "packing") > n, "something is chosen", 20.0)
		if main.hud.is_open():
			await wait(0.5)
			await tap_at(main.hud._sheet.find_children("*", "Button", true, false)[0].get_global_rect().get_center())
		await until(func() -> bool: return StoryJobs.count(sim, "packing") > n, "packed %d" % n, 15.0)
		await wait(1.0)
	check(sim.seen("story:packed") and StoryJobs.of(sim, "packing").get("mine", []).size() == mini(3, sim.state.home.items.size()), "packed, and three things to carry: %s" % [StoryJobs.of(sim, "packing")])
	await wait(3.0)
	await picture("p4_packed")
	main.moving_day.begin()
	await until(func() -> bool: return sim.seen("shell_moved"), "moving day", 20.0)
	await until(func() -> bool: return main.mode == main.Mode.HOME, "and they carry", 40.0)
	await _with("sid_towel", "Hand him a towel")
	Story.step(sim, main.clock.now())
	check(Story.has_ended(sim, 4), "the part is over")


func case_bricks_come_along() -> void:
	await _home("grass_shoulder", KNOWN + ["doris:met", "doris:wants", "doris:digs"], ["lid", "wall_ask"], ["story:lid"], DUG)
	sim.state.bag.materials.bricks = 9
	await down()
	check(Carry.at_hand(sim, "bricks") == 6, "what the wall takes comes along, and no more: %d" % Carry.at_hand(sim, "bricks"))


func case_homes_from_before() -> void:
	await _home("grass_shoulder", TO_HERS, [], ["shell_moved", "shell_found"])
	check(StoryJobs.is_done(sim, "restless") and StoryJobs.is_done(sim, "packing"), "nobody who has moved packs again")
	check(Story.task(sim).steps.filter(func(s: Dictionary) -> bool: return not s.done).size() == 1, "one thing is left: %s" % [Story.task(sim).steps.filter(func(s: Dictionary) -> bool: return not s.done)])
	await _home("river_mouth", KNOWN + ["sid:burrow", "doris:met", "doris:wants", "doris:digs"], [], [], {"doris:dug": 3})
	check(StoryJobs.is_done(sim, "lid"), "whoever heard about his burrow in the old order has no lid to look for")
	check(StoryJobs.is_open(sim, StoryJobs.by_id("follow")), "and can still go there with him")


## Whoever leaves his door before he has spoken finds him again: the list says Grass Shoulder from then on, and not the river mouth.
func case_his_door_can_be_found_again() -> void:
	await _home("river_mouth", KNOWN, ["lid", "what_lid", "good_evening", "follow"], ["story:lid"], {"sid:reason": 3, "sid:followed": 1})
	var step: Dictionary = Tasks.next_step(Story.task(sim))
	check(step.at == "grass_shoulder" and step.with == "sid", "the next step is at his door: %s" % [step])
	check(not StoryJobs.is_open(sim, StoryJobs.by_id("follow")), "and nobody is asked to follow him again")
	await _home("grass_shoulder", KNOWN, ["lid", "what_lid", "good_evening", "follow"], ["story:lid"], {"sid:reason": 3, "sid:followed": 1})
	await _ashore()
	await until(func() -> bool: return main.neighbours.node_of("sid") != null, "he is there", 12.0)
	check(main.neighbours.manner("sid") == "news", "with something to say")
	await _hears("sid", "burrow")
	check(Tasks.next_step(Story.task(sim)).idea == "job_borrow_plate", "and then the plates are next")


## An animal's word in somebody else's talk is said by the animal.
func case_button_speaks_for_himself() -> void:
	var line := "button: I think we'd know about a cat."
	check(line in StoryJobs.by_id("reason_olive").ask, "he has a word to put in")
	check(main.islanders._speaker("olive", line) == "button", "and it is his")
	check(main.islanders.who_says("button").name == "Button", "under his name")
	check(main.islanders._speaker("olive", "It was a cat, love.") == "olive", "and hers stay hers")


## Who wants a plate touches the plates, which stand beside the door, and not its middle. From wherever one looks.
func case_the_plates_answer_a_touch() -> void:
	await _home("grass_shoulder", KNOWN + ["sid:burrow"], ["lid", "what_lid", "good_evening", "follow"], ["story:lid"], {"sid:reason": 3, "sid:followed": 1})
	await _ashore()
	var on: Shore
	for part: Shore in main.shore.parts():
		if part.place == "grass_shoulder":
			on = part
	var job := StoryJobs.by_id("borrow_plate")
	var door: Vector3 = main.story_play._at(on, [18, 1.5])
	var foot := door + Vector3(-1.1, 0, 0.3)
	foot.y = on.floor_at(foot.x, foot.z)
	for turn: float in [-0.5, -0.2, 0.0, 0.2, 0.5]:
		main.walker.enter(Vector2i(17, 4) + on._origin, main.shore.at, main.shore.can_walk)
		main.view.recentre()
		await wait(0.5)
		main.view.turn += turn
		await wait(0.8)
		for up: float in [0.05, 0.2, 0.4]:
			var at: Vector2 = main.view.unproject_position(on.to_global(foot + Vector3(0, up, 0)))
			var under: Array = main.story_play._under(at)
			check(under[1].get("id", "") == "borrow_plate" and under[0] < 16.0, "the plates are there to be touched, %.1f up with the view at %.1f: %.0f away" % [up, turn, under[0]])
	await tap_at(main.view.unproject_position(on.to_global(foot + Vector3(0, 0.3, 0))))
	await until(func() -> bool: return StoryJobs.is_done(sim, "borrow_plate"), "a touch on them borrows one", 25.0)
	await _through()
	var open: Array = Story.task(sim).steps.filter(func(s: Dictionary) -> bool: return not s.done and s.idea.begins_with("job_plate_")).map(func(s: Dictionary) -> String: return s.at)
	check(open == ["green_pool", "dunes", "home"], "the list names everybody who has plates, each where they are: %s" % [open])
	StoryJobs.ask(sim, "plate_olive")
	StoryJobs.do(sim, "plate_olive", -1, main.clock.now())
	check(Tasks.next_step(Story.task(sim)).at == "dunes", "and after Olive it goes on to the next: %s" % [Tasks.next_step(Story.task(sim))])


## What the film has said isn't said again.
func case_sid_says_it_once() -> void:
	var view: Dictionary = Named.chapters("sid").filter(func(c: Dictionary) -> bool: return c.id == "burrow")[0].view
	var says: Array = Named.chapters("sid").filter(func(c: Dictionary) -> bool: return c.id == "burrow")[0].says
	check(says.slice(int(view.to)) == ["I never saw who. I thought it was meant for somebody else."], "only what the film leaves out is left: %s" % [says.slice(int(view.to))])


## What a touch is meant for can be seen from where "Go there" leads: on the screen, clear of its edges, and with no earth between.
const TO_TOUCH := ["borrow_plate", "wall", "hole_1", "hole_2", "hole_3", "restless"]
const ALL_DONE := ["lid", "what_lid", "good_evening", "follow", "borrow_plate", "plate_olive", "plate_marram", "plate_own", "scone", "scone_plate", "wall_ask", "wall", "plates_fit", "basket", "hole_1", "hole_2", "hole_3", "knock", "tidy"]


func case_go_there_shows_it() -> void:
	for id: String in TO_TOUCH:
		var job := StoryJobs.by_id(id)
		var heard := KNOWN + ["sid:burrow", "doris:met", "doris:wants"] + (["doris:digs"] if id != "borrow_plate" else []) + (["doris:ninth"] if id.begins_with("hole") or id == "restless" else []) + (["doris:hers"] if id == "restless" else [])
		var did := {"sid:reason": 3, "sid:followed": 1, "sid:plate": 3, "doris:dug": 3}
		await _home("grass_shoulder", heard, ALL_DONE.slice(0, ALL_DONE.find(id)) if id != "restless" else ALL_DONE, ["story:lid"] + (["told:shell"] if id == "restless" else []), did)
		sim.state.bag.materials.bricks = 6
		await _ashore()
		check(StoryJobs.is_open(sim, job), id + " can be done")
		for i in 2 if job.place != sim.here() else 1:  # To the place, and then to the thing itself.
			var way: Dictionary = main.hopes.way_to(Story.task(sim))
			if way.go.is_valid():
				way.go.call()
			await wait(2.0)
			main.hud.close()
			for k in 120:
				if main.mode == main.Mode.SHORE and not main.walker.is_walking():
					break
				await wait(0.5)
			await wait(2.5)
		_sees(job)
		await picture("see_" + id)


func _sees(job: Dictionary) -> void:
	for area: Shore in main.shore.parts():
		if area.place != job.place:
			continue
		var at := area.to_global(main.story_play._at(area, job.spots[0]) + Vector3(0, float(job.high), 0))
		var on: Vector2 = main.view.unproject_position(at)
		check(Rect2(20, 100, 350, 600).has_point(on), "%s is on the screen: %s" % [job.id, on])
		var eye: Vector3 = main.view.global_position
		for k in range(1, 40):
			var p := area.to_local(at.lerp(eye, k / 80.0))
			if area.inside(p.x, p.z) and p.y < area.floor_at(p.x, p.z) - 0.05:
				check(false, "%s lies behind the ground at %s" % [job.id, p])
				return
		check(main.story_play._under(on)[1].get("id", "") == job.id, "a touch there is for %s" % job.id)
		return
	check(false, job.id + " is in another place")
