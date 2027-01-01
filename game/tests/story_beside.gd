extends "res://tests/faults.gd"
## What the tests of the side stories share (tests/story_beside_N_test.gd): a home that has just begun a part of the main story, with somebody at hand.

const StoryPath := preload("res://tests/story_path.gd")
const CAVES := "sounding_caves"

var began := {}


func _init() -> void:
	Story.switch(true)
	var args := OS.get_cmdline_user_args()
	pictures = args[0] if args.size() else ""


func picture(what: String) -> void:
	if pictures == "":
		return
	RenderingServer.render_loop_enabled = true  # Nothing is drawn in between. It needs --fixed-fps.
	for i in 5:
		await process_frame
	await super(what)
	RenderingServer.render_loop_enabled = false


## A home that has just begun part `part` with the crab at this place, where these have been heard and done already.
func _at(place: String, heard := [], done := [], more := Callable(), part := 3) -> void:
	RenderingServer.render_loop_enabled = pictures == ""
	if not began.has(part):
		began[part] = StoryPath.at_part(main.content, part).state
	main.light_override = "day"
	var from: Dictionary = began[part].duplicate(true)
	await home_at(place if place != "home" else "river_mouth", func(s: Dictionary) -> void:
		for key: String in ["neighbours", "story", "people", "favours", "secrets", "choices"]:
			s[key] = from[key]
		s.steps_seen = from.steps_seen.duplicate()
		s.neighbours.erase("norris")
		s.neighbours.erase("ingrid")
		for who: String in ["nell", "ines", "bartle", "baker", "choir_low"]:
			s.people[who] = {"talks": 3}
		s.choices.c_stone = "keep"
		s.choices.c_boat = "move"
		for other: String in ["river_mouth", "washing_cove", CAVES, "grass_shoulder"]:
			s.places.get_or_add(other, {"spots": [], "visits": 2, "refills_utc": floorf(GameClock.time())})
		for seen: String in ["scene:cv_hello", "scene:cv_twice", "story:front_door"]:  # Or they begin one of those.
			s.steps_seen.append(seen))
	main._approach = 0.0  # It has long walked in.
	var now: float = main.clock.now() - 90000.0
	for which: String in heard:
		if ":" in which:
			Named._kept(sim, which.get_slice(":", 0)).told[which.get_slice(":", 1)] = now
		else:
			Favours.of(sim).told[which] = now
	for job: String in done:
		_has_done(job, now)
	if more.is_valid():
		more.call()
	if place != "home" and not main.shore:
		await down()
		await wait(1.0)
	main.hud.hush()
	main.nipper._queue.clear()


func _has_done(job: String, now: float) -> void:
	var it := StoryJobs.by_id(job)
	StoryJobs._kept(sim, job).n = StoryJobs.need(it)
	if it.has("did_for"):
		Named.do(sim, it.did_for[0], it.did_for[1], now)
	if job == "n3_scarf":
		Named.do(sim, "norris", "pile", now)


const TO_ICE := ["norris:met", "norris:wants", "norris:presents"]
const PILED := ["n3_wool", "n3_scarf", "n3_blanket", "n3_put_blanket", "n3_cake", "n3_put_cake"]
const TO_LOW := ["norris:met", "norris:wants", "norris:presents", "norris:ice", "ingrid:hello", "ingrid:met"]


func _stand(tile: Vector2i) -> void:
	main.walker.enter(tile, main.shore.at, main.shore.can_walk)
	main.whereabouts.begin()
	await wait(1.6)
	main.nipper._queue.clear()
	main.hud.hush()


## Touches somebody, listens to the end, and takes this answer if it is offered.
func _talk(who: String, answer := "") -> void:
	await until(func() -> bool: return main.story_play.node_of(who) != null, who + " is there", 60.0)  # Norris may be out for a swim.
	var node: Node3D = main.story_play.node_of(who)
	check(node != null, who + " is there")
	if node == null:
		return
	if Folk.people().has(who):
		main.islanders.talk(who)
	else:
		main.neighbours.talk(who, node)
	await _through(answer)


func _through(answer := "") -> void:
	for i in 80:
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


func _steps(id: String) -> Array:
	var all := Tasks.all(sim, main.words).filter(func(t: Dictionary) -> bool: return t.id == id)
	return all[0].steps.filter(func(s: Dictionary) -> bool: return not s.done).map(func(s: Dictionary) -> String: return s.text) if not all.is_empty() else []


func _did(what: String) -> int:
	return Named.did(sim, what.get_slice(":", 0), what.get_slice(":", 1))


## Hetty is on this beach.
func _hetty_comes() -> void:
	Folk.of(sim).about[sim.state.crab.place] = ["baker"]
	Passers.life(main.ashore.land(), sim)


func _watched() -> void:
	await wait(0.5)
	if main.scene_view.is_on():
		main.scene_view.skip()
	await wait(1.5)
