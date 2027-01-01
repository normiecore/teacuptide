extends "res://tests/faults.gd"
## What the tests that play a part of the main story by hand have in common: story_part_1_test.gd and the others.

const StoryPath := preload("res://tests/story_path.gd")


func _init() -> void:
	Story.switch(true)
	var args := OS.get_cmdline_user_args()
	pictures = args[0] if args.size() else ""
	process_frame.connect(_goes_on)


## What takes the view has tests of its own (scene_view_test, story_met_test). Here it is put away as soon as it comes.
func _goes_on() -> void:
	if not is_instance_valid(main) or not main.is_node_ready():
		return
	if main.scene_view.is_on() and not main.scene_view._then.is_valid():
		main.scene_view.skip()
	if main.story_play.introduces.is_on():
		main.story_play.introduces._end()


func area(place: String) -> Shore:
	return main.shore.parts().filter(func(s: Shore) -> bool: return s.place == place)[0]


func goes_to(place: String, tile: Vector2i) -> void:
	main.walker.enter(tile + area(place)._origin, main.shore.at, main.shore.can_walk)
	await wait(0.6)


## Every spot of a job, on foot, with the button pressed where there is one.
func does(id: String) -> void:
	var job := StoryJobs.by_id(id)
	check(StoryJobs.is_open(sim, job), id + " can be done")
	if main.scene_view.is_on():  # One that took the view before this.
		main.scene_view.skip()
		await until(func() -> bool: return not main.scene_view.is_on(), "the scene before it is over", 10.0)
		await through()
	for round in 8:
		if StoryJobs.is_done(sim, id):
			break
		var left := StoryJobs.left_in(sim, job)
		if left.is_empty():
			break
		var n := StoryJobs.count(sim, id)
		main.story_play._go_to(job, left[0], area(job.place))
		for i in 50:
			await wait(0.4)
			if StoryJobs.count(sim, id) > n:
				break
			var kind: String = job.get("button", "")
			if kind != "" and button_spot(kind) != Vector2.INF:
				await wait(0.4)
				if button_spot(kind) != Vector2.INF:
					await tap_at(button_spot(kind))
		check(StoryJobs.count(sim, id) == n + 1, "%s, spot %s: %s" % [id, job.spots[left[0]], main.hud.toast_text()])
		if StoryJobs.count(sim, id) == n:
			return
	await wait(0.8)


## Whatever is being said is touched on, and this answer given when it comes.
func through(answer := "") -> void:
	for i in 60:
		await wait(0.35)
		if answer != "" and button(answer) != null:
			await press(answer)
			return
		if main.hud.has_bubble():
			main.hud._outside.call()
		elif i > 4 and answer == "" and not main.close.is_on():
			return
	check(answer == "", "nobody offered: " + answer)


func asks(who: String, id: String) -> void:
	var job := StoryJobs.by_id(id)
	var node: Node3D = main.story_play.node_of(who)
	check(node != null, who + " is here")
	check(main.story_play.waits(who), who + " waits with " + id)
	if node == null:
		return
	check(main.story_play.talk(who, node), who + " has something for the story")
	await through(job.get("verb", ""))
	await until(func() -> bool: return StoryJobs.is_done(sim, id), id + " is done", 15.0)
	await through()


## A chapter of somebody's own, as it is told up close.
func tells(who: String, chapter: String) -> void:
	main.whereabouts.begin()
	await wait(1.0)
	var spots: NeighbourSpots = null
	for s: NeighbourSpots in main.whereabouts.spots.values():
		if s.has(who):
			spots = s
	check(spots != null, who + " is out")
	check(Named.ready(sim, who, main.clock.now()).get("id", "") == chapter, "%s has %s to tell, not %s" % [who, chapter, Named.ready(sim, who, main.clock.now()).get("id", "nothing")])
	if spots == null:
		return
	check(main.neighbours.talk(who, spots.ones[who].node), who + " can be talked to")
	for i in 80:
		if Named.is_told(sim, who, chapter) and not main.hud.is_open() and not main.close.is_on() and not main.scene_view.is_on():
			break
		await wait(0.35)
		if main.scene_view.is_on():  # Her words lead into one that takes the view.
			main.scene_view.skip()
		var first := buttons(main.hud).filter(func(b: Button) -> bool: return b.text in ["Yes", "All right", "Go on", "It can have two homes"])
		if not first.is_empty():
			await press(first[0].text)
		elif main.hud.has_bubble():
			await tap_at(Vector2(195, 780))
	check(Named.is_told(sim, who, chapter), "%s:%s has been told" % [who, chapter])
	await until(func() -> bool: return not main.close.is_on(), "the view is back", 20.0)


## On a screen only the moments of a picture are drawn. It needs --fixed-fps.
func picture(what: String) -> void:
	if pictures == "":
		return
	RenderingServer.render_loop_enabled = true
	await super(what)
	RenderingServer.render_loop_enabled = false
