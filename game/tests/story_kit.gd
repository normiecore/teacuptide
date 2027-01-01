extends "res://tests/faults.gd"
## For the side stories beside the main path: a home in its last part, ashore at Washing Cove, and people to talk to.

const StoryPath := preload("res://tests/story_path.gd")


func _init() -> void:
	Story.switch(true)
	var args := OS.get_cmdline_user_args()
	pictures = args[0] if args.size() else ""


## At Washing Cove on a day in the last part, with the letters for the nine houses still in their boxes.
func begins(edit := Callable(), which := 5) -> void:
	var at := StoryPath.at_part(main.content, which)
	var state: Dictionary = at.state.duplicate(true)
	var now: float = main.clock.now()
	for place: String in state.places.keys() + ["long_sand", "washing_cove"]:
		state.places[place] = {"spots": [], "visits": 3, "refills_utc": floorf(now) + 50000.0}
	state.crab.merge({"place": "washing_cove", "next_place": "long_sand", "state": "resting", "walk_started_utc": null, "arrived_utc": now - 100.0, "leaves_utc": now + 40.0 * 3600.0}, true)
	state.crab.name = "Pebble"
	state.crab.walks = 9
	state.visit.number = 9
	state.last_seen_utc = now - 5.0
	if edit.is_valid():
		edit.call(state)
	await open_home(state)
	main._approach = 0.0
	main.ideas_on = false
	main.light_override = "day"
	await wait(0.5)
	await down()
	await wait(1.0)


func area(place: String) -> Shore:
	return main.shore.parts().filter(func(s: Shore) -> bool: return s.place == place)[0]


func goes_to(place: String, tile: Vector2i) -> void:
	main.walker.enter(tile + area(place)._origin, main.shore.at, main.shore.can_walk)
	await wait(0.8)


func through(answer := "") -> void:
	for i in 60:
		await wait(0.35)
		if main.scene_view.is_on():  # Scenes that take the view have a test of their own.
			main.scene_view.skip()
			continue
		if answer != "" and button(answer) != null:
			await press(answer)
			return
		if main.hud.has_bubble():
			main.hud._outside.call()
		elif i > 12 and answer == "" and not main.close.is_on() and not main.hud.is_open():
			return
	check(answer == "", "nobody offered: " + answer)


## Somebody is talked to, and what they have to tell is heard to its end.
func hears(who: String, moment: String, answer := "") -> void:
	await until(func() -> bool: return not main.close.is_on() and not main.story_play._busy, "nobody is talking", 20.0)
	main.islanders.talk(who)
	await through(answer)
	await through()
	check(Favours.is_told(sim, moment), "%s has told %s, and not %s" % [who, moment, Favours.of(sim).told.keys().slice(-3)])


func starts(who: String, id: String) -> void:
	await until(func() -> bool: return not main.close.is_on(), "nobody is talking", 20.0)
	check(main.story_play.talk(who, main.story_play.node_of(who)), who + " has something for the story")
	await through(StoryJobs.by_id(id).get("verb", ""))


func job(id: String, seconds := 40.0) -> void:
	await until(func() -> bool: return StoryJobs.is_done(sim, id), id + " is done", seconds)
	await through()


## Without a graphics card most of the time goes into frames nobody keeps, so with pictures only now and then one is drawn. Needs
## --fixed-fps, and no GPU particles in the game.
var _frames := 0
var _keeps := false


func _process(_dt: float) -> bool:
	_frames += 1
	if pictures != "" and DisplayServer.get_name() != "headless":
		RenderingServer.render_loop_enabled = _keeps or _frames % 20 == 0
	return false


func picture(what: String) -> void:
	if pictures == "":
		return
	_keeps = true
	for i in 4:
		await process_frame
	await super(what)
	_keeps = false
