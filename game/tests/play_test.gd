extends SceneTree
## Plays the first visit and six more evenings using only taps and drags on the screen, as a player would.
##   godot --headless --path game -s res://tests/play_test.gd
## Add `-- FOLDER` (and a real display) to save a picture after each step.

var main: Node
var sim: Sim
var failures := PackedStringArray()
var pictures := ""
var _shots := 0
var _quiet := 0
var _done := {}  ## Ways of playing already tried once, such as turning a thing.


func _initialize() -> void:
	if get_script().resource_path == "res://tests/play_test.gd":  # The first visit as it was without the main story. With it: story_hour_test.gd.
		Story.switch(false)
	InsideView.off = true  # inside_test.gd plays the closer view.
	var args := OS.get_cmdline_user_args()
	pictures = args[0] if args.size() else ""
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 7)
	await process_frame
	root.size = Vector2i(390, 844)
	Engine.time_scale = 2.0 if pictures else 12.0
	Engine.max_fps = 0
	main = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://play_test_%d.json" % OS.get_process_id())
	main.save_file.erase()
	root.add_child(main)
	sim = main.sim
	await until(func() -> bool: return main.mode == main.Mode.WAKING and main._page <= 0.05, "the first scene opens")
	if failures.size():
		printerr(failures[0])
		quit(1)
		return
	if not main.version_text().contains(ProjectSettings.get_setting("application/config/version")):
		failures.append("version label is wrong")
	print("Screen ", root.get_visible_rect().size, " window ", root.size)
	await first_visit()
	for evening in range(2, 8):
		if failures.size() > 6:
			break
		await later_visit(evening)
	await reload()
	check(_done.has("pool") and _done.has("queue") and _done.has("help") and _done.has("sown"), "every way of working by hand came up: %s" % _done)
	for f in failures:
		printerr("FAILED: " + f)
	print("Play test passed" if failures.is_empty() else "Play test failed")
	quit(0 if failures.is_empty() else 1)


# --- What the player does ---------------------------------------------------------------------------------------


func first_visit() -> void:
	await picture("wake")
	await tap_at(Vector2(200, 250))
	await until(func() -> bool: return main._woken and main.person.action == "", "the first touch wakes you")
	await wait(1.0)
	var plant: Dictionary = sim.state.home.plants[0]
	await tap_at(on_screen(main.home.things[int(plant.uid)].global_position))
	await tap_at(on_screen(main.home.things[int(plant.uid)].global_position))  # An eager second tap must do no harm.
	await until(func() -> bool: return sim.seen("water"), "the seedling is watered")
	await until(func() -> bool: return button("You choose") != null, "the crab asks for a name")
	await picture("name")
	var picked := ""
	for b in buttons():
		if b.text in main.words.crab_names:
			picked = b.text
	await press(picked)
	check(sim.state.crab.name == picked, "the crab is called what was tapped")
	await until(func() -> bool: return main._approach <= 0.0, "the crab walks in to the beach", 90.0)
	await wait(2.0)
	await picture("landed")
	await camera_moves()
	await light_dial()
	await go_ashore()
	check(main.nipper.body.get_parent() == main.shore, "Nipper comes ashore too")
	await until(func() -> bool: return main.hud.toast_text().contains("over here, by me"), "Nipper looks in on someone who is not finding anything", 40.0)
	await until(func() -> bool: return main.shore.pickup_nodes.any(func(n: Node3D) -> bool: return n.get_node("star").visible), "things left lying glimmer", 20.0)
	await gather()
	await go_home()
	await make_one()
	await plant_all()
	await water_in_a_row()
	await visit_crab(true)
	print("After visit 1: ", summary())


## The four times of day lie in Settings, one touch from the garden, and the world stays in view. Nipper gives an idea when touched.
func light_dial() -> void:
	var seen := {}
	await tap_at(main.hud.cog.get_global_rect().get_center())
	await wait(1.0)
	await picture("settings")
	for light: String in SkyDial.LIGHTS:
		await press(light)
		await wait(2.8)
		seen[main.light_now()] = true
		check(main.light_now() == light and main.hud.is_open(), "%s is one touch, and Settings stays out" % light)
	check(seen.size() == 4, "all four times of day are there: %s" % [seen.keys()])
	await tap_at(Vector2(40, 300))
	check(not main.hud.is_open(), "a touch beside it folds it away")
	await wait(0.5)
	main.light_override = ""
	main.hud.hush()
	await wait(1.0)
	check(main.hud.goal_text() != "", "there is something to do at the top")
	await tap_at(on_screen(main.nipper.head()))
	await wait(0.3)
	check(main.hud.toast_text() != "" and main.hud._who.text == "Nipper", "Nipper answers a touch")
	await wait(1.5)
	await recentre()


## Turns, zooms, twists and slides the camera with one and two fingers, and checks it always comes back.
func camera_moves() -> void:
	var v: View = main.view
	var where: Vector2i = main.walker.tile
	await drag(Vector2(120, 380), Vector2(270, 380))
	check(v.turn < -0.8, "one finger dragged right turns the view (%.2f)" % v.turn)
	await recentre()
	check(absf(v.turn) < 0.02, "tapping yourself puts the view back (%.2f)" % v.turn)
	await two_fingers(Vector2(150, 420), Vector2(240, 420), Vector2(110, 420), Vector2(280, 420))
	check(v.zoom < 0.65, "fingers apart comes closer (%.2f)" % v.zoom)
	check(absf(v.turn) < 0.02, "a straight pinch does not turn the view")
	await two_fingers(Vector2(135, 420), Vector2(255, 420), Vector2(195, 360), Vector2(195, 480))
	check(v.turn > 1.2, "twisting clockwise turns the scene clockwise (%.2f)" % v.turn)
	await recentre()
	await two_fingers(Vector2(150, 380), Vector2(240, 380), Vector2(150, 480), Vector2(240, 480))
	check(v.slide.length() > 1.5 and absf(v.zoom - 1.0) < 0.02 and absf(v.turn) < 0.02, "two fingers together slide the view and nothing else (%s)" % v.slide)
	await recentre()
	for i in 3:
		await two_fingers(Vector2(80, 420), Vector2(310, 420), Vector2(180, 420), Vector2(210, 420))
	check(main.mode == main.Mode.LOOKING, "pinching right in steps back to see the whole crab")
	await wait(1.0)
	await picture("look")
	for i in 3:
		await two_fingers(Vector2(180, 420), Vector2(210, 420), Vector2(80, 420), Vector2(310, 420))
	check(main.mode == main.Mode.HOME, "fingers apart comes back to the garden")
	check(main.walker.tile == where, "none of that made the player walk")
	await wait(1.0)
	await recentre()


## A tap on yourself puts the view back.
func recentre() -> void:
	await hear_out()
	var v: View = main.view
	await let_pass()
	await until(func() -> bool: return main.hands._faced_from == INF and main.hands.lift_view() == 0.0 or main.mode != main.Mode.HOME or main.hud.cloth.open, "the view has gone back")
	for i in 3:
		await wait(0.8)
		if v.turn == 0.0 and v.slide.length() == 0.0 and v.zoom == 1.0:
			return
		var at := on_screen(main.person.global_position + Vector3(0, 0.9, 0))
		if not Rect2(0, 0, 390, 844).has_point(at):
			v.recentre()
			continue
		await tap_at(at)
		await hear_out()
	await wait(0.8)
	if main.mode == main.Mode.HOME and v.zoom != 1.0:  # Something stood in front of them each time. What follows needs the whole garden in view.
		v.recentre()
		await wait(0.8)


## A touch may have been for somebody who stood in front, and then the view is close to them. Whoever plays hears them out
## before going on, and by then the view is back.
func hear_out() -> void:
	if main.mode == main.Mode.PASTIME:  # Or for the cup on its string, where they stood at the edge. The button under it ends that.
		await until(func() -> bool: return main.mode != main.Mode.PASTIME or main.pastimes._has_button(main.pastimes._middle()), "there is a way out")
		await tap_at(main.pastimes._middle())
		await until(func() -> bool: return main.mode != main.Mode.PASTIME, "and it leads home")
	for i in 20:
		if not main.close.is_on():
			break
		await wait(0.4)
		if main.hud.has_bubble():
			await tap_at(Vector2(195, 800))
		elif main.hud.is_open():
			main.hud.close()
	if main.view.held > 0.0 or main.view.is_leaving():
		await until(func() -> bool: return main.view.held == 0.0 and not main.view.is_leaving(), "the view is back after a talk")


func later_visit(evening: int) -> void:
	var before := news_marks()
	await pick_from_cloth("settings", "settings")
	await press("More")
	await press("For testing")
	await press("Jump ahead a day: Plants grow, and the crab may move on")
	await until(func() -> bool: return main.mode == main.Mode.HOME and not main.hud.is_open(), "evening %d opens at home" % evening)
	await wait(2.5)
	await picture("evening_%d" % evening)
	await whale_passes()
	await greet_the_four()
	await tend_all()
	await go_ashore()
	if main.shore:
		await look_round()
		await gather()
		await walk_to_pool()
		await go_home()
		await touch_hook()
	await whale_passes()
	for i in 3:
		await make_one()
	await plant_all()
	await water_in_a_row()
	await visit_crab(evening % 2 == 0 or not _done.has("pool"))
	if news_marks() == before:
		_quiet += 1  # The rules allow a rare quiet evening, about 1 in 200, but not a run of them.
		check(_quiet < 2, "evening %d had nothing new, and neither did an earlier one" % evening)
	print("After visit %d: " % evening, summary())


func reload() -> void:
	main.save()
	var kept := SaveFile.encode(sim.state)
	main.queue_free()
	await process_frame
	await process_frame
	main = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://play_test_%d.json" % OS.get_process_id())
	root.add_child(main)
	sim = main.sim
	await until(func() -> bool: return main.mode == main.Mode.HOME, "the saved home opens")
	var before := SaveFile.decode(kept)
	for part: String in ["home", "crab", "choices", "secrets"]:
		var after: Variant = SaveFile.decode(SaveFile.encode(sim.state))[part]
		if part == "home":  # Opening a home puts its squares of ground first.
			for of: Dictionary in [before.home, after]:
				of.items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.uid) < int(b.uid))
		check(str(before[part]) == str(after), "%s is the same after closing and opening:\n%s\n%s" % [part, before[part], sim.state[part]])


## Whoever has begun to talk is heard out, and a whale is watched, before anything else is touched. A player would, too.
func let_pass() -> void:
	await whale_passes()
	await hear_out()


func whale_passes() -> void:
	if main._whale_t >= 0.0:
		await until(func() -> bool: return main._whale_t > 18.0 or main._whale_t < 0.0, "the whale comes over", 60.0)
		await picture("whale")
		await until(func() -> bool: return main._whale_t < 0.0, "the whale goes by", 60.0)
		await wait(1.0)


## Says hello to the four small crabs once they have come, as anybody would: until then they wave, and answer the touches near them.
func greet_the_four() -> void:
	for i in 4:
		if main.home.crablets() == null or Residents.unmet(sim).is_empty() or main.mode != main.Mode.HOME:
			return
		await until(func() -> bool: return not main.home.crablets().is_marching(), "the four stand still")
		main.residents.talk_next()
		await wait(0.5)
		await hear_out()


## Whether a touch there would be for one of the four.
func is_for_the_four(at: Vector2) -> bool:
	var line: Crablets = main.home.crablets()
	return line != null and main.residents._touched(line, at, main.residents.NEAR) != ""


func go_ashore() -> void:
	if sim.is_walking():
		return
	await greet_the_four()
	await recentre()
	await until(func() -> bool: return main.mode == main.Mode.HOME and main.ashore.can_go(), "the crab is resting by a beach")
	var at := on_screen(main.ashore.beach_middle())
	for i in 42:  # Look round until the beach shows, as a player would. The second and third time round in smaller steps.
		if in_view(at) and touches_beach(at):
			break
		await let_pass()
		await drag(Vector2(120, 380), Vector2(200 if i < 14 else 165, 380))
		await wait(0.8)
		at = on_screen(main.ashore.beach_middle())
		for up: float in [0.0, -60.0, -120.0, 60.0]:
			if in_view(at + Vector2(0, up)) and touches_beach(at + Vector2(0, up)):
				at.y += up
				break
	if not (in_view(at) and touches_beach(at)):  # Its middle is behind something all the way round. Any sand will do.
		at = await find_beach(at)
	await let_pass()
	await until(func() -> bool: return main.time() - main._turned_at > main.TURNING, "a touch counts as one, and not as more turning")
	var hidden := hides_beach(at)
	await tap_at(at)
	hidden += ", " + _last_tap
	for more: Vector2 in [Vector2(-80, 0), Vector2(80, 0), Vector2(0, -80), Vector2(0, 80)]:  # A visitor in the garden may have been in front of it.
		await wait(0.5)
		await hear_out()
		if main.mode != main.Mode.HOME:
			break
		if in_view(at + more) and touches_beach(at + more):
			await tap_at(at + more)
	await until(func() -> bool: return main.mode == main.Mode.SHORE, "tapping the beach goes ashore at %s, tapped %s (%s)" % [sim.state.crab.place, at, hidden], 40.0)
	await wait(1.5)
	await picture("ashore_" + str(sim.state.crab.place))


## Any sand that shows and has nothing in front of it, turning to look for it.
func find_beach(or_else: Vector2) -> Vector2:
	for turned in 28:  # In steps narrower than the view, or a strip of sand between two of them is never seen.
		for y in range(140, 720, 40):
			for x in range(40, 360, 40):
				if touches_beach(Vector2(x, y)):
					return Vector2(x, y)
		await let_pass()
		await drag(Vector2(120, 380), Vector2(165, 380))
		await wait(0.8)
	return or_else


func touches_beach(at: Vector2) -> bool:
	var o: Vector3 = main.view.project_ray_origin(at)
	var d: Vector3 = main.view.project_ray_normal(at)
	return main.ashore.beach_under(o, d) and main.hud.label_at(at) == "" and not is_for_the_four(at) and main.home.tile_under(o, d) == null and main.home.crust_under(o, d) == "" and main.hands.thing_at(at).is_empty() and main.travel.eye_gap(at) > 70.0 and not main.nipper.touched_by(at) \
			and not main.home.animals.keys().any(func(id: String) -> bool: return main.screen_gap(main.home.animal_middle(id), at) < 40.0) \
			and not (is_instance_valid(main.tides._pelican) and main.screen_gap(main.tides._pelican.global_position + Vector3(0, 0.75, 0), at) < main.REACH + 10.0)


## What keeps a touch there from being for the beach, for whoever reads why it failed.
func hides_beach(at: Vector2) -> String:
	var o: Vector3 = main.view.project_ray_origin(at)
	var d: Vector3 = main.view.project_ray_normal(at)
	return "in view %s, beach %s, four %s, tile %s, thing %s, eye %.0f, nipper %s, animals %s, turn %.2f, zoom %.2f, shot %s" % [in_view(at), main.ashore.beach_under(o, d), is_for_the_four(at), main.home.tile_under(o, d), main.hands.thing_at(at).get("id", ""),
			main.travel.eye_gap(at), main.nipper.touched_by(at), main.home.animals.keys(), main.view.turn, main.view.zoom, main.view.shot]


## Back onto the crab by tapping whatever part of it shows.
func go_home() -> void:
	await until(func() -> bool: return not main.walker.is_walking(), "standing still")
	await recentre()
	var sea := Vector2(20, 760)  # A tap on the water looks round to the crab.
	var eye: Vector3 = main.view.project_ray_origin(sea)
	var ray: Vector3 = main.view.project_ray_normal(sea)
	var back: Transform3D = main.shore.global_transform.affine_inverse()
	var on_shell: bool = main.shore.place == "grass_shoulder" and Headland.shell_along(back * eye, (back.basis * ray).normalized()) < INF
	if main.ashore._tile_under(eye, ray)[0] == null and not touches_crab(sea) and not on_shell and not main.ashore.land_under(eye, ray) != null:
		await tap_at(sea)
		await wait(1.2)
		await picture("crab_waits")
		_done.sea = true
	await meet_on_the_way()  # One of the touches so far may have landed on a rocking shell, and whoever is in it waits for an answer.
	await end_talk("what somebody standing by had to say")
	if main.mode == main.Mode.PASTIME:  # Or it began a drawing in the wet sand, or went to the big shell.
		main.pastimes.leave()
		await until(func() -> bool: return main.mode == main.Mode.SHORE, "the drawing is left")
		await wait(1.0)  # The view goes back first.
	# An animal that comes past, or a shell that rocks, takes a touch meant for the crab behind it. Then a player touches the
	# crab somewhere else, and that has to be enough.
	var leant := false
	var tried: Array[Vector2] = []
	while main.mode == main.Mode.SHORE and tried.size() < 8:
		var found := await find_crab(tried)
		check(found != Vector2.ZERO, "some of the crab can be seen from the beach at %s" % main.shore.place)
		if found == Vector2.ZERO:
			break
		tried.append(found)
		await tap_at(found)
		if main.mode == main.Mode.PASTIME:  # That touch began something too. They leave it, and touch the crab elsewhere.
			main.pastimes.leave()
			await until(func() -> bool: return main.mode == main.Mode.SHORE, "what the touch began is left")
			await wait(1.0)
		if main.mode == main.Mode.SHORE and main.time() - main.ashore._patted < 1.0:  # One stray touch does not end a visit.
			leant = true
			check(main.hud.toast_text() == main.words.steps.leans_in.format({"crab": main.crab_name()}), "a touch is only a pat: %s" % main.hud.toast_text())
			await until(func() -> bool: return main.wild._out >= 1.0 and not main.wild.tokens.is_empty() and main.wild.tokens[0].kind == "home", "with the way home beside it", 4.0)
			if not main.wild.tokens.is_empty():
				await tap_at(main.wild.tokens[0].at)
		if main.mode == main.Mode.SHORE:
			await until(func() -> bool: return not main.walker.is_walking(), "standing still after a touch that was not for the crab")
			await meet_on_the_way()
			await end_talk("what the touch began")
	check(leant or main.mode != main.Mode.SHORE, "the crab answers one of %d touches at %s" % [tried.size(), main.shore.place if main.shore else ""])
	await until(func() -> bool: return main.mode == main.Mode.HOME, "coming back up", 40.0)
	await wait(1.5)
	check(sim.ashore == false and main.shore == null and main.person.get_parent() == main.home, "back in the garden")


## Somewhere on the screen that shows the crab and is well away from the touches that did not reach it, turning to look for it.
func find_crab(tried: Array[Vector2]) -> Vector2:
	for turned in 10:
		for y in range(140, 720, 40):
			for x in range(20, 380, 40):
				var at := Vector2(x, y)
				if touches_crab(at) and tried.all(func(was: Vector2) -> bool: return was.distance_to(at) > 70.0):
					return at
		await meet_on_the_way()  # Its page may open only now, and nobody can look round until it is answered.
		await drag(Vector2(120, 380), Vector2(200, 380))
		await wait(0.8)
	return Vector2.ZERO


func touches_crab(at: Vector2) -> bool:
	for node: Node3D in main.shore.pickup_nodes:
		if node.visible and on_screen(node.global_position).distance_to(at) < 60.0:
			return false
	for node: Node3D in main.shore.inland.pickup_nodes if main.shore.inland else []:
		if node.visible and on_screen(node.global_position).distance_to(at) < 60.0:
			return false
	for who: String in main.shore.people:
		if on_screen(main.shore.people[who].global_position + Vector3(0, 0.8, 0)).distance_to(at) < 70.0:
			return false
	for area: Shore in main.shore.parts():
		for id: String in area.animals:
			if on_screen(area.animal_middle(id)).distance_to(at) < 90.0:
				return false
	if main.shore.place == "long_sand" and main.pastimes.named("shell").gap_to(at) <= 1.0:  # The big shell stands in front of it there.
		return false
	if main.shore.place == "river_mouth" and main.ashore.hook_gap(at) < 60.0:
		return false
	var o: Vector3 = main.view.project_ray_origin(at)
	var d: Vector3 = main.view.project_ray_normal(at)
	return main.ashore.on_crab(o, d, main.ashore._tile_under(o, d)[1])


func gather() -> void:
	var area: Shore = main.ashore.part()
	var spots: Array = sim.state.places[area.place].spots
	for i in spots.size():
		if spots[i].taken:
			continue
		var at := func() -> Vector2: return on_screen(area.pickup_nodes[i].global_position + Vector3(0, 0.15, 0))
		await bring(at)
		for step in 5:  # The view only slides so far from where somebody stands. The rest is walked, as a player would.
			if in_view(at.call()):
				break
			await tap_at(at.call().clamp(Vector2(40, 200), Vector2(350, 640)))
			await wait(0.4)
			await until(func() -> bool: return not main.walker.is_walking(), "walking towards %s at %s" % [spots[i].kind, area.place], 30.0)
			await meet_on_the_way()
			await bring(at)
		await until(func() -> bool: return not main.view.is_on_its_way(), "the view has come to rest ashore", 20.0)
		await tap_at(at.call())
		await until(func() -> bool: return spots[i].taken, "picking up %s at %s %s" % [spots[i].kind, area.place, area.pickup_tile(i)], 30.0)
		await wait(0.6)


## Talk to whoever is there, look at the animals, and dig at the shells.
func look_round() -> void:
	var place: String = main.shore.place
	if place == "river_mouth" and main.shore.people.has("bartle"):
		var him := func() -> Vector2: return on_screen(main.shore.people.bartle.global_position + Vector3(0, 0.8, 0))
		await bring(him)
		await tap_at(him.call())
		await until(func() -> bool: return main.hud.is_open(), "Bartle talks", 20.0)
		await wait(0.3)  # Nobody taps in the very frame the words open: a single line would close and the same tap reach the crab.
		await picture("bartle")
		for i in 12:
			if not main.hud.is_open():
				break
			if not button("Leave it dark"):
				await tap_at(Vector2(195, 300))
				await wait(0.3)
			else:
				await picture("choice")
				await press("Light it")
				check(sim.state.choices.get("c_lamp") == "lit", "the lamp choice is kept")
		await wait(1.0)
	if place == "long_sand" and "s_teapot" not in sim.state.secrets:
		var spot: Vector2i = main.shore.spot("secret")
		var at := func() -> Vector2: return on_screen(main.shore.transform * main.shore.at(spot))
		await bring(at)
		await tap_at(at.call())
		await until(func() -> bool: return "s_teapot" in sim.state.secrets, "digging up the teapot", 25.0)
		await picture("teapot")
		for i in 10:
			if not main.hud.is_open():
				break
			await tap_at(Vector2(195, 300))
			await wait(0.3)
		check(not main.hud.is_open(), "the teapot story ends")
		await wait(1.0)


## Up the flat stones beside the river, a few steps at a time, and round the Green Pool.
func walk_to_pool() -> void:
	if main.shore.place != "river_mouth":
		return
	for to: Vector2i in [Vector2i(5, 3), Vector2i(5, -1), Vector2i(4, -4), Vector2i(3, -6)]:
		var near: Array = [to]  # Where to touch: there, or beside it when an animal stands in front.
		for by: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if main.shore.can_walk(to + by):
				near.append(to + by)
		var aim := [0]
		var at := func() -> Vector2: return on_screen(main.shore.transform * main.shore.at(near[aim[0] % near.size()]))
		var tries := 0
		for i in 12:
			if main.walker.tile.distance_to(to) < 1.5 or tries == 4:
				break
			await bring(at)
			await tap_at(at.call())
			await until(func() -> bool: return not main.walker.is_walking(), "walking to %s" % to, 25.0)
			await wait(1.5)
			await meet_on_the_way()
			if main.hud.is_open():  # The animal answered instead. It is heard out, and the ground beside it touched.
				await end_talk("what they had to say")
				aim[0] += 1
			else:
				tries += 1
		check(main.walker.tile.distance_to(to) < 1.5, "the way up the river is open at %s, stopped at %s, panel \"%s\", %s" % [to, main.walker.tile, on_panel(), _last_tap])
	check(sim.here() == "green_pool" and main.view.shot == "pool", "the Green Pool is reached on foot")
	if sim.here() != "green_pool":
		return
	_done.pool = true
	await wait(4.0)
	await picture("pool")
	if sim.creature_step("tree_frog") == "settled" and sim.state.wonders.get("rising_rain", 0.0) > sim.state.visit.started_utc:
		await until(func() -> bool: return main.shore.inland.is_raining(), "the rain goes up", 15.0)
		await wait(8.0)
		await picture("rain")
	if "s_steps" not in sim.state.secrets:
		var fern := func() -> Vector2: return on_screen(main.shore.transform * main.shore.at(main.shore.inland.spot("secret")) + Vector3(0, 0.3, 0))
		await bring(fern)
		await tap_at(fern.call())
		await until(func() -> bool: return "s_steps" in sim.state.secrets, "looking behind the fern", 25.0)
		await end_talk("the story of the steps")
	await gather()


## A touch that landed on a rocking shell instead: whoever is in it comes along.
func meet_on_the_way() -> void:
	if main.crabs.busy() or button("Bring it home") != null:
		await until(func() -> bool: return button("Bring it home") != null, "the small crab on the way comes out", 30.0)
		await press("Bring it home")
		await wait(3.0)


func end_talk(what: String) -> void:
	await wait(0.3)
	for i in 10:
		if not main.hud.is_open():
			break
		await tap_at(Vector2(195, 300))
		await wait(0.3)
	check(not main.hud.is_open(), what + " ends")
	await wait(1.0)


## From the garden, the lamp hook on the dead tree is in reach.
func touch_hook() -> void:
	if sim.state.crab.place != "river_mouth" or "s_hook" in sim.state.secrets or main.crab_is_moving():
		return
	await wait(3.0)
	var at := func() -> Vector2: return on_screen(main.ashore.shores.river_mouth.transform * Shore.HOOK)
	var look_round := func() -> void:
		for i in 10:
			if in_view(at.call()) and not main.view.is_position_behind(main.ashore.shores.river_mouth.transform * Shore.HOOK) and not is_for_the_four(at.call()):  # The four may stand in front of it.
				break
			await drag(Vector2(120, 380), Vector2(200, 380))
			await wait(0.8)
	await look_round.call()
	await tap_at(at.call())
	# Somebody small may be standing in front of it. Hear them out, then touch
	# it again, as anybody would.
	for i in 5:
		await wait(1.5)
		if not main.hud.is_open() or "s_hook" in sim.state.secrets:
			break
		await end_talk("what somebody in front of the hook had to say")
		await until(func() -> bool: return not main.close.is_on(), "the view is back")
		if "s_hook" in sim.state.secrets:
			break
		await look_round.call()  # After a talk the view may be back where it began, with the hook out of sight.
		await tap_at(at.call())
	await until(func() -> bool: return "s_hook" in sim.state.secrets, "reaching the lamp hook from the garden", 25.0)
	await end_talk("the story of the hook")
	await picture("hook")
	await recentre()


## Several plants can be asked for one after another, without waiting for each.
func water_in_a_row() -> void:
	if _done.has("queue"):
		return
	await recentre()
	var spot := func(p: Dictionary) -> Vector2: return on_screen(main.home.global_transform * main.home.tile_middle(Sim.tile_of(p)) + Vector3(0, 0.1, 0))
	var dry: Array = sim.state.home.plants.filter(func(p: Dictionary) -> bool:
		var at: Vector2 = spot.call(p)
		return sim.can_care(p) and in_view(at) and main.home.tile_under(main.view.project_ray_origin(at), main.view.project_ray_normal(at)) == Sim.tile_of(p)).slice(0, 3)
	if dry.size() < 2:
		return
	_done.queue = true
	for p: Dictionary in dry:
		for again in 4:
			await tap_at(spot.call(p))
			if not main.close.is_on():
				break
			await hear_out()  # Somebody stood there. It is touched again once they have gone on.
			await wait(4.0)
	await until(func() -> bool: return not dry.any(sim.can_care), "%d plants asked for in a row are all watered" % dry.size(), 25.0)
	await until(func() -> bool: return not main.chores.busy(), "the jobs come to an end")
	await wait(1.0)


## One of the buttons that a touch lays out beside a thing, at home or ashore. See play/arrange.gd, `ask`.
func button_spot(kind: String) -> Vector2:
	for from: Node in [main.arrange, main.wild]:
		for token: Dictionary in from.tokens:
			if from._out >= 0.95 and token.kind == kind and token.at != Vector2.INF:
				return token.at
	return Vector2.INF


func touch_button(kind: String) -> void:
	await until(func() -> bool: return button_spot(kind) != Vector2.INF, "%s lies beside it" % kind, 12.0)
	await wait(0.4)
	# They may fade for a blink while the view follows the walk over, and are touched once they are back.
	await until(func() -> bool: return button_spot(kind) != Vector2.INF, "%s stays beside it" % kind, 3.0)
	if button_spot(kind) != Vector2.INF:
		await tap_at(button_spot(kind))


func tend_all() -> void:
	# The four small crabs stand among the plants until each has said hello, and a touch near them is theirs until then.
	for i in 4:
		if main.residents.line() == null or main.residents._waiting().is_empty():
			break
		main.residents.talk_next()
		await end_talk("a small crab's hello")
	var hemmed := []  # Whatever has nothing of it to touch, not even from close by. Nobody can pick that.
	for plant: Dictionary in sim.state.home.plants.duplicate():
		var now: float = main.clock.now()
		var gift := sim.has_gift(plant, now)
		if not gift and not sim.can_care(plant):
			continue
		await hear_out()  # The touch before this one may have been for somebody who stood there, and they are still talking.
		var spot := await sight_of(plant)
		if spot == Vector2.INF:
			if not _somebody_there:
				hemmed.append("the %s at %s" % [plant.id, Sim.tile_of(plant)])
			continue
		# The buttons beside the plant before this one can lie right in front of it. They are seen, so they are waited out.
		if main.arrange.token_at(spot) >= 0:
			await until(func() -> bool: return main.arrange.token_at(spot) < 0, "the buttons in front of the %s go away" % plant.id, 20.0)
			spot = await sight_of(plant)
			if spot == Vector2.INF:
				if not _somebody_there:
					hemmed.append("the %s at %s" % [plant.id, Sim.tile_of(plant)])
				continue
		var aim := "aimed at %s, tile there %s, touches %s" % [spot.round(), main.home.tile_under(main.view.project_ray_origin(spot), main.view.project_ray_normal(spot)), main._touches]
		var done := func() -> bool: return not sim.has_gift(plant, now) if gift else not sim.can_care(plant)
		var asks := func() -> bool: return gift and main.arrange.is_asking(int(plant.uid))
		main.hud.hush()
		await tap_at(spot)
		for f in 60:
			if done.call() or asks.call() or main.chores.busy() or main.hud.toast_text() != "":
				break
			await process_frame
		# Somebody standing in front may have answered instead, or another plant. Then it is touched again once they have gone,
		# as a player would. A touch that nothing answered is never tried again, because that is what this looks for.
		for again in 4:
			if done.call() or asks.call() or main.chores.busy() or main.hud.toast_text() == "":
				break
			print("the %s at %s was not reached: \"%s\"" % [plant.id, Sim.tile_of(plant), main.hud.toast_text()])
			await hear_out()  # They stay as long as they are talked to, and go on afterwards.
			main.hud.hush()
			await wait(5.0)
			spot = await sight_of(plant)
			if spot == Vector2.INF:
				break
			await tap_at(spot)
			await wait(1.0)
		if gift and not done.call():  # The touch only walked over and said its name. Held and let go, it brings the buttons.
			await until(func() -> bool: return not main.walker.is_walking(), "they stand beside the %s" % plant.id)
			main.hud.hush()
			spot = await sight_of(plant)
			if spot == Vector2.INF:
				if not _somebody_there:
					hemmed.append("the %s at %s" % [plant.id, Sim.tile_of(plant)])
				continue
			await hold_at(spot)
			await touch_button("pick")
		await until(done, "tending the %s at %s, %s" % [plant.id, Sim.tile_of(plant), aim], 15.0)
		await wait(0.8)
	check(hemmed.is_empty(), "every plant can be touched from somewhere, and these can't: %s" % [hemmed])


## Where a touch is on this plant, once the view has been turned until nothing stands in front of it. One that is hemmed in by
## others shows too little of itself from as far as this, so the second time round is seen from close by, as a player would.
## INF if nothing of it shows from there either. A small crab that sits on it isn't the garden's doing: then _somebody_there says so,
## and the plant is left for the next visit.
var _somebody_there := false


func sight_of(plant: Dictionary) -> Vector2:
	_somebody_there = false
	await hear_out()
	var spot := Vector2.ZERO
	var ways: Array[Vector2] = []
	for off: float in [1.0, 2.0, 4.0]:  # Close by as well: between the leaves of one plant a table may show for a point or two.
		ways.append_array([Vector2(off, 0), Vector2(-off, 0), Vector2(0, off), Vector2(0, -off)] as Array[Vector2])
	for i in 21:  # Three times round. A small crab with news may stand in front of it from every side, and goes on after a while.
		if i > 0:
			await drag(Vector2(140, 300), Vector2(240, 300))
			await wait(0.8)
		if i in [7, 14]:
			await wait(4.0)
			await hear_out()
		if i == 7:
			await two_fingers(Vector2(150, 420), Vector2(240, 420), Vector2(85, 420), Vector2(305, 420))
			await wait(1.0)
		await show_tile(Sim.tile_of(plant))
		for n in 15 if i < 7 else 35:  # Up the middle of it first, then beside that: with a table in front, only some of its leaves can be touched.
			spot = on_screen(main.home.things[int(plant.uid)].global_position + Vector3(0, PlantModels.height(plant.id, int(plant.stage)) * [0.1, 0.5, 0.9, 0.3, 0.7][n % (3 if i < 7 else 5)], 0))
			spot = (spot + Vector2([0, -7, 7, -14, 14, -21, 21][n / (3 if i < 7 else 5)], 0)).round()  # A finger is told in whole points.
			if is_instance_valid(main.tides._pelican) and main.screen_gap(main.tides._pelican.global_position + Vector3(0, 0.75, 0), spot) < main.REACH + 10.0:
				continue  # A touch there is for the visitor.
			if is_for_the_four(spot):
				_somebody_there = true
				continue
			if is_instance_valid(main.stories._doorstep) and main.screen_gap(main.home.global_transform * (main.stories.step_at() + Vector3(0, 0.1, 0)), spot) < main.REACH + 10.0:
				continue  # The old doorstep lies behind it here, and the nearer of the two would answer.
			if main.beckon._may_show() and main.beckon._here.any(func(who: Dictionary) -> bool: return main.beckon._spot(who) != Vector2.INF and spot.distance_to(main.beckon._spot(who) + BeckonMarks.MIDDLE) < Beckon.REACH + 10.0):
				continue  # And there it is for whoever has something to say.
			if main.hands.thing_at(spot) in [plant, sim.item_at(Sim.tile_of(plant))] and (main.hands.gap_to_thing < 15.0 or i % 7 == 6):  # Not one that only just counts.
				if (i % 7 < 6 or n < (14 if i < 7 else 28)) and ways.any(func(way: Vector2) -> bool: return main.hands.thing_at(spot + way).get("id") not in [plant.id, sim.item_at(Sim.tile_of(plant)).get("id")]):
					continue  # Nor one where the wind may blow the next flower under the finger.
				return spot
	print("nowhere to touch the %s at %s, from any side%s" % [plant.id, Sim.tile_of(plant), ", because a small crab sits there" if _somebody_there else ""])
	return Vector2.INF


## Makes the first thing there is not one of yet: pulls it up out of the satchel, carries it over the garden and lets go.
func make_one() -> void:
	var wanted := ""
	for id: String in sim.content.objects:
		var have: bool = sim.stored_count(id) > 0 or sim.state.home.items.any(func(i: Dictionary) -> bool: return i.id == id)
		if not have and sim.can_make(id):
			wanted = id
			break
	if wanted == "":
		return
	var count: int = sim.state.home.items.size()
	var before: Dictionary = sim.state.bag.materials.duplicate()
	if not await pick_from_cloth("made", wanted):
		return
	if main.hands.carrying.fits.is_empty():  # Too big for what is left of the garden. It says so, and nothing is used up.
		await set_down(Vector2(180, 470))
		check(sim.state.home.items.size() == count and sim.state.bag.materials == before, "with no room for the %s, the materials are kept" % wanted)
		return
	await set_down(Vector2(180, 470))
	if wanted == Land.SEED:  # It makes lawn of boards that lie there, and is no thing of its own.
		check(sim.state.home.items.any(func(i: Dictionary) -> bool: return i.id == Land.LAWN), "the seed is sown")
		return
	check(sim.state.home.items.any(func(i: Dictionary) -> bool: return i.id == wanted), "%s is placed" % wanted)  # Others may have gone into the satchel to make way.
	await put_together(sim.state.home.items[-1], wanted)
	await picture("placed_" + wanted)
	if sim.state.home.items.size() == count + 1:
		await try_with(sim.state.home.items[-1])


## A made thing goes together by itself. Once it is hurried by touching it, once left to itself, once lifted half done.
func put_together(item: Dictionary, id: String) -> void:
	var uid := int(item.uid)
	await until(func() -> bool: return main.chores.has(uid), "the %s starts as a heap of materials" % id, 3.0)
	if not main.chores.has(uid):
		return
	await picture("heap_" + id)
	var node: Node3D = main.home.things[uid]
	if not _done.has("help"):
		_done.help = true
		for i in 30:
			var at := on_screen(node.global_position + Vector3(0, 0.15, 0))
			if not main.chores.has(uid) or not in_view(at):
				break
			await tap_at(at)
			await wait(0.15)
		check(sim.seen("helped"), "touching the %s helps" % id)
	elif not _done.has("left"):
		_done.left = true
		main.walker.go([main.free_tile_near(Vector2i(0, 0))] as Array[Vector2i], false)
		await wait(0.3)
		check(main.chores._job(uid).get("alone", true), "the %s goes on without anyone" % id)
	elif not _done.has("lifted"):
		var at := on_screen(node.global_position + Vector3(0, 0.15, 0))
		if in_view(at) and int(main.hands.thing_at(at).get("uid", -1)) == uid and main.crabs._pal_at(at) == null:  # A small crab sitting on it would be lifted instead.
			_done.lifted = true
			touch(at, true)
			await until(func() -> bool: return main.hands.busy(), "an unfinished %s can be lifted" % id, 3.0)
			check(not main.chores.has(uid), "lifting the %s finishes it" % id)
			touch(at, false)
			await wait(0.6)
			node = main.home.things[uid]  # A piece of fence or path is drawn anew when it is set down, to join what is beside it.
	await until(func() -> bool: return not main.chores.has(uid), "the %s is finished" % id, 15.0)
	check(node == main.home.things[uid] and node.visible and node.get_children().all(func(c: Node) -> bool: return c.is_queued_for_deletion() or (c is Node3D and c.visible)), "the finished %s is whole" % id)
	check(not main.home.rising.has(uid), "the %s is an ordinary thing now" % id)


## Turns the thing just put down, moves it, and once puts it away and takes it out again.
func try_with(item: Dictionary) -> void:
	var uid := int(item.uid)
	var turned := int(item.turn)
	var at := func() -> Vector2: return on_screen(main.home.things[uid].global_position + Vector3(0, 0.15, 0))
	if not _done.has("turn"):
		await turn_by_token()
		await wait(0.6)
		if int(item.turn) != turned:
			_done.turn = true
	if _done.size() > 1 and _done.has("move") and _done.has("stow"):
		return
	await wait(8.0)  # Until its buttons have gone.
	var start: Vector2 = at.call()
	if not in_view(start) or main.hands.thing_at(start).get("uid", -1) != item.uid:
		return
	touch(start, true)
	await until(func() -> bool: return main.hands.busy(), "holding the %s lifts it" % item.id, 3.0)
	if not main.hands.busy():
		touch(start, false)
		return
	if not _done.has("move"):
		var was := Sim.tile_of(item)
		await carry(start, start + Vector2(-90, 60))
		var to: Variant = main.hands.carrying.tile
		touch(start + Vector2(-90, 60), false)
		await wait(1.0)
		check(to != null and Sim.tile_of(item) == to, "the %s lands where the patch showed (%s, %s)" % [item.id, to, Sim.tile_of(item)])
		_done.move = Sim.tile_of(item) != was
	else:
		var stored: int = sim.stored_count(item.id)
		var bag: Vector2 = main.hud.satchel.get_global_rect().get_center()
		await carry(start, bag)
		await picture("stow")
		touch(bag, false)
		await wait(1.0)
		check(sim.stored_count(item.id) == stored + 1, "the %s goes into the satchel" % item.id)
		var count: int = sim.state.home.items.size()
		if await pick_from_cloth("stored", item.id):
			await set_down(Vector2(180, 470))
			check(sim.state.home.items.size() == count + 1 and sim.stored_count(item.id) == stored, "the %s comes out again" % item.id)
		_done.stow = true


func carry(from: Vector2, to: Vector2) -> void:
	for i in 10:
		slide_to(from.lerp(to, (i + 1) / 10.0), from.lerp(to, i / 10.0))
		await process_frame
	await wait(0.8)


## With something in the hand, moves to a point and lets go.
func set_down(at: Vector2) -> void:
	await carry(main.hands.finger, at)
	if not _done.has("carry"):
		_done.carry = true
		await picture("carry")
	touch(at, false)
	await wait(0.6)
	check(not main.hands.busy(), "letting go leaves the hand empty")


## Only a few things to make lie in the satchel itself. The rest are behind "Make", each kind in its pocket.
func find_pocket(id: String) -> void:
	var cloth: Cloth = main.hud.cloth
	for page: String in ["make", main.satchel._pocket_of(id)]:
		var at := cloth.pages.find_custom(func(p: Dictionary) -> bool: return p.id == page)
		check(at >= 0, "%s is along the top" % page)
		if at < 0:
			return
		cloth.show_page(at)
		await process_frame
		await tap_at(cloth.middle_of_page(at))
		await wait(0.3)


## In a full satchel, the kinds of things lie along the top, and one of them leaves less to slide past.
func open_shelf(kind: String) -> void:
	var cloth: Cloth = main.hud.cloth
	var shelf := Shelves.of(kind)
	if not cloth.chips.all.any(func(c: Dictionary) -> bool: return c.id == shelf):
		return
	cloth.chips.on = shelf
	cloth.show_chip()
	await tap_at(cloth.middle_of_chip(shelf))
	await wait(0.3)
	check(main.satchel.only == shelf, "only that kind is laid out")


## After planting it is still there for the next seed. The round button over its corner puts it away.
func put_tray_away() -> void:
	var cloth: Cloth = main.hud.cloth
	if cloth.open and main.satchel.mode == "":
		await tap_at(cloth.position + Tray.closer_at(cloth.size.x, 0.0))
		await until(func() -> bool: return not cloth.open and cloth.out < 0.05, "the tray is put away")


## Opens the satchel, slides along the cloth to a thing, and either pulls it up or, for settings, taps it.
func pick_from_cloth(kind: String, id: String) -> bool:
	var cloth: Cloth = main.hud.cloth
	if kind == "settings":  # Not in the satchel: the cog is always there.
		await until(func() -> bool: return main.hud.cog_has(main.hud.cog.get_global_rect().get_center()), "the cog is there")
		await tap_at(main.hud.cog.get_global_rect().get_center())
		await until(func() -> bool: return main.hud.is_open(), "Settings open")
		return true
	await put_tray_away()
	await until(func() -> bool: return main.hud.satchel_shown() and main.mode in [main.Mode.HOME, main.Mode.PROW, main.Mode.SHORE], "the satchel is there")
	await wait(0.6)
	if not cloth.open:
		await tap_at(main.hud.satchel.get_global_rect().get_center())
	await until(func() -> bool: return cloth.open and cloth.out > 0.95 or main.view.shot == "whale", "the cloth rolls out")
	if main.view.shot == "whale":  # It came over just then, and the cloth rolled up to let them watch.
		await whale_passes()
		return await pick_from_cloth(kind, id)
	if not _done.has("cloth"):
		_done.cloth = true
		await picture("cloth")
	for i in cloth.pages.size():
		if cloth.pages[i].kind == kind:
			cloth.show_page(i)  # There are more than fit once everything has turned up.
			await tap_at(cloth.middle_of_page(i))
			await until(func() -> bool: return main.hud.is_open(), "%s opens" % kind)
			return true
	await open_shelf(kind)
	if kind == "made" and not cloth.things.any(func(t: Dictionary) -> bool: return t.id == id and t.kind == kind):
		await find_pocket(id)
	var index := -1
	for i in cloth.things.size():
		if cloth.things[i].kind == kind and cloth.things[i].id == id:
			index = i
	check(index >= 0, "%s %s is on the cloth" % [kind, id])
	if index < 0:
		await tap_at(Vector2(195, 300))
		return false
	for i in 24:  # A full satchel is a long cloth.
		var x := cloth.middle_of(index).x
		if x > 50.0 and x < 340.0:
			break
		var by := clampf(195.0 - x, -250.0, 250.0)
		await drag(Vector2(195 - by * 0.5, cloth.middle_of(index).y), Vector2(195 + by * 0.5, cloth.middle_of(index).y))
		await until(func() -> bool: return cloth.glide == 0.0, "the cloth stops sliding")
	if main.view.shot == "whale":
		await whale_passes()
		return await pick_from_cloth(kind, id)
	var at := cloth.middle_of(index)
	touch(at, true)
	await process_frame
	for i in 6:
		slide_to(at - Vector2(0, 10.0 * (i + 1)), at - Vector2(0, 10.0 * i))
		await process_frame
	check(main.hands.busy(), "pulling %s up puts it in the hand" % id)
	if not main.hands.busy():
		touch(at - Vector2(0, 60), false)
	return main.hands.busy()


## The button that does something with what has been chosen in the satchel.
func tap_act() -> void:
	var cloth: Cloth = main.hud.cloth
	check(not cloth.act.is_empty(), "there is a button to do it with")
	if not cloth.act.is_empty():
		await tap_at(cloth.position + cloth.act_box().get_center())
		await wait(0.4)


func plant_all() -> void:
	for id: String in sim.state.bag.seeds.keys():
		if int(sim.state.bag.seeds.get(id, 0)) <= 0 or sim.state.home.plants.size() > 20:
			continue
		var count: int = sim.state.home.plants.size()
		if not await pick_from_cloth("seed", id):
			continue
		var room: int = main.hands.carrying.fits.size()
		if room == 0:  # A full garden. It says so, and the seed goes back in the satchel.
			var had := int(sim.state.bag.seeds[id])
			await set_down(Vector2(200, 440))
			check(int(sim.state.bag.seeds.get(id, 0)) == had, "with no room the %s seed is kept" % id)
			continue
		await set_down(Vector2(200 + randf_range(-90, 60), 440 + randf_range(-60, 60)))
		check(sim.state.home.plants.size() == count + 1, "%s is planted (%d places left, view %s %.2f %s, person %s)" % [id, room, main.view.shot, main.view.zoom, main.view.slide, main.walker.tile])
		if sim.state.home.plants.size() == count + 1:
			var uid := int(sim.state.home.plants[-1].uid)
			if not _done.has("sown"):
				await until(func() -> bool: return main.chores.has(uid), "the %s is waiting for its hole" % id, 3.0)
				await until(func() -> bool: return not main.chores.has(uid), "the %s is in the ground" % id, 15.0)
				_done.sown = true


## Sits by its eye, shows it a place, gives it something, scratches it and stands up again.
func visit_crab(suggest: bool) -> void:
	await recentre()
	await put_tray_away()
	await until(func() -> bool: return not main.view.is_on_its_way(), "the view has come to rest", 20.0)  # A touch before that only hurries it.
	var eye := Vector2.ZERO
	var near := 30.0  # The middle of it: they look about, and an edge has moved on before the finger lands.
	for i in 14:
		for y in range(130, 720, 10):
			for x in range(20, 380, 10):
				if main.travel.eye_gap(Vector2(x, y)) < near and not main.nipper.touched_by(Vector2(x, y)) and not main._is_button(Vector2(x, y)) and not main.hud.satchel_has(Vector2(x, y)) and main.arrange.token_at(Vector2(x, y)) < 0 and not is_for_the_four(Vector2(x, y)):  # Somebody may stand in front of one, or a sign, a button or the bowl of a meal lie over it.
					eye = Vector2(x, y)
					near = main.travel.eye_gap(eye)
		if eye != Vector2.ZERO:
			break
		await let_pass()
		await drag(Vector2(120, 380), Vector2(200, 380))
		await wait(0.6)
	check(eye != Vector2.ZERO, "one of its eyes can be found from the garden")
	if main.hud.words_have(eye):  # The first touch only puts the words away.
		await tap_at(eye)
		await wait(0.3)
	await tap_at(eye)
	await wait(1.0)
	var sit: Button = null
	for b: Button in main.hud.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and b.text == main.words.steps.present.sit:
			sit = b
	if sit:  # With a present asked for and one in the satchel, it asks which was meant.
		await tap_at(sit.get_global_rect().get_center())
	await until(func() -> bool: return main.travel.seated, "tapping its eye sits you beside it", 20.0)
	await wait(4.0)
	await picture("prow")
	if main.travel.going() == "":
		for side: float in [-1.0, 1.0]:  # To both ends, which must hold.
			for i in 8:
				await drag(Vector2(195 - 120 * side, 300), Vector2(195 + 120 * side, 300))
			await wait(1.0)
			await picture("prow_end")
	if suggest and main.travel.going() == "" and not sim.state.crab.nudged_this_stop:
		var p: String = main.travel.wish()
		if randf() < 0.5:
			p = main.travel._other(p)
		if not _done.has("pool") and "river_mouth" in [main.travel.wish(), main.travel._other(main.travel.wish())]:
			p = "river_mouth"  # Or some weeks would never get to the Green Pool.
		var at := func() -> Vector2: return on_screen(main.travel.spot(p, 12.0))
		for i in 20:
			if in_view(at.call()) and not main.view.is_position_behind(main.travel.spot(p, 12.0)):
				break
			var way := clampf(wrapf(main.travel.bearing(p) - main.view.turn, -PI, PI) / 0.0085, -120.0, 120.0)
			await drag(Vector2(195 + way * 0.5, 300), Vector2(195 - way * 0.5, 300))
			await wait(0.4)
		await tap_at(at.call())
		await wait(1.0)
		check(main.travel.busy, "a tap on %s shows it to the crab (at %s)" % [p, at.call()])
		await picture("show_" + p)
		await until(func() -> bool: return not main.travel.busy, "it gives an answer")
		check(sim.state.crab.nudged_this_stop or sim.state.crab.stay_asked_this_stop or sim.is_walking(), "the crab was asked about %s" % p)
		await picture("answer")
	var gifts: Array = sim.state.bag.gifts.keys().filter(func(g: String) -> bool: return int(sim.state.bag.gifts[g]) > 0)
	if gifts.size() and main.travel.seated:
		var had := int(sim.state.bag.gifts[gifts[0]])
		var was := INF
		for i in 20:  # Once it sets off the view swings round by itself, and an eye that is in sight now is not in a moment.
			if absf(wrapf(main.view.turn - was, -PI, PI)) < 0.02:
				break
			was = main.view.turn
			await wait(0.5)
		for i in 12:  # Look round until one of its eyes can be reached.
			if range(2).any(func(n: int) -> bool: return in_view(on_screen(main.crab.eye(n)))):
				break
			var way := clampf(-wrapf(main.view.turn, -PI, PI) / 0.0085, -120.0, 120.0)
			await drag(Vector2(195 + way * 0.5, 300), Vector2(195 - way * 0.5, 300))
			await wait(0.4)
		if await pick_from_cloth("gift", gifts[0]):
			if main.travel.going() != "":  # Looking back at its face, with something for it in the hand.
				main.view.turn = 0.3
				await wait(3.0)
				check(absf(main.view.turn - 0.3) < 0.05 or main.travel.going() == "", "the view stays on its face while something is held out (turned %.2f)" % main.view.turn)
			var face := Vector2.ZERO
			var to_eye := func(at: Vector2) -> float: return minf(at.distance_to(on_screen(main.crab.eye(0))), at.distance_to(on_screen(main.crab.eye(1))))
			for again in 6:  # The crab looks at what is held out, so its eyes move.
				face = Vector2.ZERO
				for y in range(130, 700, 20):
					for x in range(20, 370, 20):
						var here := Vector2(x, y)  # As near an eye as can be: at the very edge a small movement of the head is enough to miss.
						if main.hands.near_face(here) and not main.hud.satchel_has(here) and (face == Vector2.ZERO or to_eye.call(here) < to_eye.call(face)):
							face = here
				if face != Vector2.ZERO:
					await carry(main.hands.finger, face)
				if main.hands.carrying.get("face", false):
					break
				await wait(0.5)
			await picture("give")
			check(main.hands.carrying.get("face", false), "the %s can be held up to its face at %s, turned %.2f, going \"%s\", eyes %s %s" % [gifts[0], face, main.view.turn, main.travel.going(), on_screen(main.crab.eye(0)), on_screen(main.crab.eye(1))])
			touch(face, false)
			await wait(1.0)
			check(int(sim.state.bag.gifts.get(gifts[0], 0)) == had - 1, "the crab takes the %s, given at %s" % [gifts[0], face])
	if main.travel.seated:
		for i in 3:
			if not main.travel.seated:
				break
			await two_fingers(Vector2(80, 420), Vector2(310, 420), Vector2(180, 420), Vector2(210, 420))
	check(main.mode == main.Mode.HOME, "one pinch out does not go past the garden (mode %d)" % main.mode)
	await until(func() -> bool: return main.mode == main.Mode.HOME and not main.travel.seated, "pinching stands you up again")
	await wait(1.5)


func show_tile(tile: Vector2i) -> void:
	await bring(func() -> Vector2: return on_screen(main.home.global_transform * main.home.tile_middle(tile)))


# --- Fingers ----------------------------------------------------------------------------------------------------


func in_view(at: Vector2) -> bool:
	return Rect2(20, 110, 350, 610).has_point(at) and not main.hud.satchel_has(at)


## Slides the view with two fingers until a thing can be reached.
func bring(at: Callable, middle := Vector2(195, 460)) -> void:
	await hear_out()
	for i in 12:
		if in_view(at.call()):
			return
		var way: Vector2 = (middle - at.call()).limit_length(180)
		var side := Vector2(40, 0)
		await two_fingers(middle - way * 0.5 - side, middle - way * 0.5 + side, middle + way * 0.5 - side, middle + way * 0.5 + side)
		await wait(1.0)


func on_screen(world: Vector3) -> Vector2:
	return main.view.unproject_position(world)


func touch(at: Vector2, down: bool, finger := 0) -> void:
	var e := InputEventScreenTouch.new()
	e.index = finger + 5  # Safari does not number touches from 0.
	e.position = root.get_final_transform() * at
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()


var _last_tap := ""  ## For the message when something was waited for in vain.


func tap_at(at: Vector2) -> void:
	if not Rect2(0, 0, 390, 844).has_point(at):
		var asked := Engine.capture_script_backtraces()
		var by := asked[0].format().replace("\n", " ") if not asked.is_empty() else "somebody unknown"
		check(false, "a tap at %s is on the screen (mode %s, view %s, slide %s, person %s), asked for by %s" % [at.round(), main.mode, main.view.shot, main.view.slide, main.walker.tile, by])
	var from := Time.get_ticks_msec()
	touch(at, true)
	var hurried: bool = main._hurrying >= 0
	await process_frame
	touch(at, false)
	_last_tap = "last tap at %s took %d ms%s and said \"%s\"" % [at.round(), Time.get_ticks_msec() - from, ", only hurried the view" if hurried else "", main.hud.toast_text()]
	await process_frame


## A finger rests on something, trembles a little, and lets go where it was. Its buttons come up.
func hold_at(at: Vector2) -> void:
	touch(at, true)
	# Until it comes loose, as a player would. Now and then no buttons came up afterwards (December 2026), and this says
	# whether the hold was missed or the buttons were.
	await until(main.hands.busy, "holding at %s lifts something" % at, 3.0)
	slide_to(at + Vector2(7, 5), at)
	await wait(0.1)
	touch(at + Vector2(7, 5), false)
	await process_frame


func slide_to(at: Vector2, from: Vector2, finger := 0) -> void:
	var e := InputEventScreenDrag.new()
	e.index = finger + 5  # Safari does not number touches from 0.
	e.position = root.get_final_transform() * at
	e.relative = root.get_final_transform().basis_xform(at - from)
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func drag(from: Vector2, to: Vector2) -> void:
	touch(from, true)
	for i in 6:
		await process_frame
		slide_to(from.lerp(to, (i + 1) / 6.0), from.lerp(to, i / 6.0))
	touch(to, false)
	await process_frame


func two_fingers(from_a: Vector2, from_b: Vector2, to_a: Vector2, to_b: Vector2) -> void:
	touch(from_a, true, 0)
	await process_frame
	touch(from_b, true, 1)
	await process_frame
	slide_to(from_a, from_a, 0)
	for i in 12:
		await process_frame
		slide_to(from_a.lerp(to_a, (i + 1) / 12.0), from_a.lerp(to_a, i / 12.0), 0)
		slide_to(from_b.lerp(to_b, (i + 1) / 12.0), from_b.lerp(to_b, i / 12.0), 1)
	touch(to_b, false, 1)
	await process_frame
	touch(to_a, false, 0)
	await wait(0.4)


func buttons(from: Node = main.hud) -> Array[Button]:
	var out: Array[Button] = []
	for node in from.find_children("*", "Button", true, false):
		if node.is_visible_in_tree() and not node.is_queued_for_deletion():
			out.append(node)
	return out


func button(text: String) -> Button:
	for b in buttons():
		if b.text == text:
			return b
	return null


func press(text: String) -> void:
	await wait(0.3)
	var b := button(text)
	if b == null:
		failures.append("there is no \"%s\" button (mode %d)" % [text, main.mode])
		return
	await tap_at(b.get_global_rect().get_center())
	await wait(0.3)





# --- Checking ---------------------------------------------------------------------------------------------------


func check(ok: bool, what: String) -> void:
	if not ok:
		failures.append(what)


func wait(seconds: float) -> void:
	await create_timer(seconds).timeout


## The words on the open page, for messages.
func on_panel() -> String:
	if not main.hud.is_open():
		return ""
	return " / ".join(main.hud._sheet.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text.left(40)))


func until(done: Callable, what: String, limit := 20.0) -> void:
	var left := limit
	while left > 0.0:
		if done.call():
			return
		await process_frame
		left -= root.get_process_delta_time()
	failures.append(what + " (gave up after %d seconds, toast: %s, mode %s, view %s, panel \"%s\", at %s doing \"%s\", walking %s, whale %.1f, %s)" % [limit, main.hud.toast_text(), main.mode, main.view.shot, on_panel(), main.walker.tile, main.person.action, main.walker.is_moving() if main.walker.has_method("is_moving") else "?", main._whale_t, _last_tap])


func news_marks() -> Array:
	var s: Dictionary = sim.state
	return [s.crab.place, s.home.terraces.size(), s.creatures.values().map(func(c: Dictionary) -> String: return c.step), s.secrets.size(), s.choices.size(), s.wonders.size(),
		s.home.plants.map(func(p: Dictionary) -> int: return int(p.stage)), s.home.items.size()]


func summary() -> String:
	var s: Dictionary = sim.state
	return "%s, %d plants, %d things, terraces %d, creatures %s, bag %s" % [s.crab.place, s.home.plants.size(), s.home.items.size(), s.home.terraces.size(),
		s.creatures.keys().map(func(k: String) -> String: return k + " " + s.creatures[k].step), s.bag.materials]


## The small button beside what was just put down that turns it.
func turn_by_token() -> void:
	var is_there := func() -> Array: return main.arrange.tokens.filter(func(t: Dictionary) -> bool: return main.arrange._out > 0.95 and t.kind == "turn" and t.at != Vector2.INF and t.age > 0.5)
	await until(func() -> bool: return not is_there.call().is_empty(), "there is a button that turns it", 6.0)
	if not is_there.call().is_empty():
		await tap_at(is_there.call()[0].at)


func picture(what: String) -> void:
	if pictures == "":
		return
	await wait(0.4)
	await RenderingServer.frame_post_draw
	_shots += 1
	root.get_texture().get_image().save_png("%s/play_%02d_%s.png" % [pictures, _shots, what])
