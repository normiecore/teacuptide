extends "res://tests/faults.gd"
## Touches that did something other than what was under the finger, and pages whose words or answers could not be read or
## reached. ONLY=a_case scripts/test.py faults_taps runs one.


## Types with a real keyboard into whatever has been touched.
func type(text: String) -> void:
	for letter in text:
		for down: bool in [true, false]:
			var e := InputEventKey.new()
			e.unicode = letter.unicode_at(0)
			e.keycode = OS.find_keycode_from_string(letter.to_upper())
			e.pressed = down
			Input.parse_input_event(e)
		Input.flush_buffered_events()
	await process_frame


func field() -> LineEdit:
	return main.hud._sheet.find_children("*", "LineEdit", true, false)[0]


func large_words(size: float) -> void:
	sim.state.get_or_add("options", {}).text = size
	main.apply_wishes()


## "Use this name" came up as soon as something was typed, and pushed "You choose" off the bottom of the screen.
func case_typing_a_name_leaves_every_answer_on_the_screen() -> void:
	await open_home(Homes.early())
	main.ask_name(func() -> void: pass)
	await wait(0.4)
	await tap_at(field().get_global_rect().get_center())
	await type("Mo")
	await wait(0.4)
	check(field().text == "Mo", "the letters arrive")
	for words: String in ["Use this name", "Keep " + sim.state.crab.name]:
		check(Rect2(0, 0, 390, 844).encloses(button(words).get_global_rect()), "\"%s\" is on the screen, at %s" % [words, button(words).get_global_rect()])
	await press("Use this name")
	check(sim.state.crab.name == "Mo", "and the name is used")


## With the largest words, a name and a kind took four lines in a row made for two, and lay over the crabs above and below.
func case_large_words_in_the_list_of_crabs_keep_to_their_row() -> void:
	var state := Homes.full(sim.content)
	for c: Dictionary in state.crabs.mine:
		c.name = "Strawberry Jam"
	await open_home(state)
	large_words(1.45)
	main.crabs.open_book("mine")
	await wait(0.5)
	var rows := buttons(main.crabs.book).filter(func(b: Button) -> bool: return b.get_child_count() > 0)
	check(rows.size() == sim.crabs.mine().size(), "every crab has a row")
	for row: Button in rows:
		var l: Label = row.find_children("*", "Label", true, false)[0]
		check(l.get_line_count() * l.get_line_height() <= row.size.y, "\"%s\" takes %d of the %d points its row has" % [l.text.replace("\n", ", "), l.get_line_count() * l.get_line_height(), row.size.y])
	large_words(1.0)
	main.crabs.close_book()


## "Change its name" had no way back: the name it had was not among those to choose from, so looking cost it that name.
func case_looking_at_names_for_a_small_crab_can_leave_it_the_one_it_has() -> void:
	var state := Homes.full(sim.content)
	state.crabs.mine[0].name = "Plumtree"
	await open_home(state)
	main.crabs.open_book("mine")
	main.crabs.book.show_crab(int(sim.crabs.mine()[0].uid))
	await press("Change its name")
	await press("Keep Plumtree")
	check(sim.crabs.mine()[0].name == "Plumtree" and main.crabs.book.visible, "it is still Plumtree, and its page is back")
	main.crabs.close_book()


## With labels on, a touch on the word "Satchel" sent the player to the seat between the crab's eyes.
func case_the_word_satchel_opens_the_satchel() -> void:
	var state := Homes.early()
	state.get_or_add("options", {}).labels = true
	state.steps_seen.append("nipper")  # Who would introduce himself just then.
	await open_home(state)
	await until(func() -> bool: return main.hud._labels.has("Satchel") and main.hud._labels.Satchel.is_visible_in_tree(), "the satchel has its name over it")
	await tap_at(main.hud._labels.Satchel.get_global_rect().position + Vector2(20, 4))
	await wait(0.5)
	check(main.hud.cloth.open, "the satchel opens")
	await wait(2.0)
	check(main.mode == main.Mode.HOME, "and nobody goes anywhere")
	main.hud.close()


## The word "Build" did the same.
func case_the_word_build_opens_the_tray() -> void:
	var state := Homes.full(sim.content)
	state.get_or_add("options", {}).labels = true
	await open_home(state)
	await until(func() -> bool: return main.hud._labels.has("Build") and main.hud._labels.Build.is_visible_in_tree(), "the button has its name over it")
	var word: Rect2 = main.hud._labels.Build.get_global_rect()
	await tap_at(word.get_center() - Vector2(0, 4))
	await wait(0.5)
	check(main.build.on and not main.travel.busy and not main.travel.seated, "the tray opens, and nobody goes anywhere")
	main.build.close()


## Each touch on "Resting" added the same line again, until they had pushed the list of crabs off the page.
func case_six_are_out_is_said_once() -> void:
	await open_home(Homes.full(sim.content))
	main.crabs.open_book("mine")
	await wait(0.5)
	var resting := buttons(main.crabs.book).filter(func(b: Button) -> bool: return b.text == "Resting")
	main.crabs.book._slides.ensure_control_visible(resting[0])  # With five books or more along the top it begins below the edge.
	await wait(0.2)
	for i in 4:
		await tap_at(resting[0].get_global_rect().get_center())
		await wait(0.2)
	var said: Array = main.crabs.book.find_children("*", "Label", true, false).filter(func(l: Label) -> bool: return l.text == main.crabs.say("six"))
	check(said.size() == 1, "the page says once that six are out, not %d times" % said.size())
	await wait(3.0)
	main.crabs.close_book()


## The full home without the many things that came later, which leave nothing else to be seen.
func roomy() -> Dictionary:
	var state := Homes.full(sim.content)
	state.home.items = state.home.items.filter(func(i: Dictionary) -> bool: return not Groundwork.is_drawn(i) and not sim.content.objects[i.id].has("set"))
	return state


## Whether the first thing of the garden's that this point on the screen shows is this one, by the shape it really has.
func shows(at: Vector2, uid: int) -> bool:
	var first := -1
	var least := INF
	for other: int in main.home.things:
		for part: MeshInstance3D in main.home.things[other].find_children("*", "MeshInstance3D", true, false):
			if part.mesh == null or part.mesh.get_surface_count() == 0:  # Nothing is drawn there yet, such as the gold on a broken plate.
				continue
			var back := part.global_transform.affine_inverse()
			var hit := part.mesh.generate_triangle_mesh().intersect_ray(back * main.view.project_ray_origin(at), (back.basis * main.view.project_ray_normal(at)).normalized())
			if not hit.is_empty() and (part.global_transform * hit.position).distance_to(main.view.global_position) < least:
				least = (part.global_transform * hit.position).distance_to(main.view.global_position)
				first = other
	return first == uid


## Only the middle of a thing, or the ground it stands on, could be touched. A touch on the wall of a house met whatever was
## behind it: a doorstep, a shell, something ready to pick, or the sea.
func case_a_touch_on_a_house_is_not_for_what_is_behind_it() -> void:
	var state := roomy()
	var front: int = state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "cottage")[0].tile[1]
	for all: String in ["items", "plants"]:  # What stands in front of it in a full garden is up to chance.
		state.home[all] = state.home[all].filter(func(i: Dictionary) -> bool: return i.get("id") == "cottage" or i.tile[1] < front)
	for turn: float in [0.39, 0.0, -0.4]:
		await open_home(state.duplicate(true))
		var house: Dictionary = sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "cottage")[0]
		main.walker.enter(main.free_tile_near(Vector2i(3, -7)), main.home.tile_middle, main.open_at_home)
		main.view.recentre()
		main.view.turn = turn
		main.view.cut()
		await wait(0.3)
		var wall: Array[Vector2] = []
		var middle := Vector2.ZERO
		for x in range(20, 380, 12):
			for y in range(120, 700, 12):
				if not main.hud.goal_has(Vector2(x, y)) and shows(Vector2(x, y), int(house.uid)):
					wall.append(Vector2(x, y))
					middle += Vector2(x, y)
		check(wall.size() > 20, "the cottage can be seen (%d places)" % wall.size())
		wall.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_to(middle / wall.size()) < b.distance_to(middle / wall.size()))
		main.hud.hush()
		await tap_at(wall[0])
		await until(func() -> bool: return main.stories.inside == int(house.uid) or main.view.shot == "room_cottage", "a touch at %s goes to the door, with the view turned by %s" % [wall[0], turn], 6.0)


## With two plants ready to pick, a touch on the one in front went to the one whose tile lay behind its leaves.
func case_a_touch_on_a_ripe_plant_picks_that_one() -> void:
	var state := roomy()
	state.home.items = state.home.items.filter(func(i: Dictionary) -> bool: return i.tile[1] < -3)
	while state.home.plants.size() < 6:  # How many found room in a full garden is up to chance.
		var more: Dictionary = state.home.plants[state.home.plants.size() % 3].duplicate(true)
		more.uid = 90000 + state.home.plants.size()
		state.home.plants.append(more)
	for plant: Dictionary in state.home.plants:
		plant.tile = [1 + state.home.plants.find(plant) % 3, 1 + state.home.plants.find(plant) / 3]  # A bed of them.
		plant.gift_ready_utc = GameClock.time() - 60.0
	await open_home(state)
	for i in 16:
		main.view.recentre()
		main.view.turn = i * 0.4
		main.view.cut()
		await wait(0.2)
		for plant: Dictionary in sim.state.home.plants:
			var node: Node3D = main.home.things[int(plant.uid)]
			var at := on_screen(node.global_position + Vector3(0, PlantModels.height(plant.id, int(plant.stage)) * 0.6, 0))
			var behind: Variant = main.home.tile_under(main.view.project_ray_origin(at), main.view.project_ray_normal(at))
			if not in_view(at) or main.hud.goal_has(at) or not shows(at, int(plant.uid)) or behind == null or sim.plant_at(behind).get("uid", plant.uid) == plant.uid:
				continue
			var other := sim.plant_at(behind)
			if main.hands.thing_at(at) != plant or main.hands.hides(main.home.things[int(other.uid)].global_position + Vector3(0, PlantModels.height(other.id, int(other.stage)) * 0.5, 0)):
				continue
			main.chores.jobs.clear()
			await tap_at(at)
			check(main.arrange.is_asking(int(plant.uid)), "the %s that was touched is asked about, and not the %s behind it" % [plant.id, other.id])
			await touch_button("pick")
			var asked: Array = main.chores.jobs.map(func(job: Dictionary) -> int: return job.uid)
			check(asked == [int(plant.uid)] or not sim.has_gift(plant, main.clock.now()) and sim.has_gift(other, main.clock.now()), "and that one is picked: %s" % [asked])
			return
	check(false, "one ripe plant can be seen in front of another")


## Close to the front edge the crab's eyes answered from 66 points away, even to somebody touching themselves.
func case_a_touch_on_yourself_beside_the_crabs_eyes_is_for_you() -> void:
	await open_home(Homes.early())
	await until(func() -> bool: return main.hud.is_open(), "Nipper says who he is")
	main.hud.close()
	await wait(0.8)
	for tile: Vector2i in [Vector2i(2, 5), Vector2i(3, 5)]:
		for i in 12:
			main.walker.enter(tile, main.home.tile_middle, main.open_at_home)
			main.view.recentre()
			main.view.turn = 0.3 + i * 0.5
			main.view.cut()
			await wait(0.2)
			var at := on_screen(main.person.global_position + Vector3(0, 0.9, 0))
			if in_view(at) and main.travel.eye_gap(at) > 24.0 and main.travel.eye_gap(at) < 60.0 and main.hands.thing_at(at).is_empty() and not main.nipper.touched_by(at) and main.crabs._pal_at(at) == null:
				await tap_at(at)
				await wait(2.5)
				check(main.mode == main.Mode.HOME and main.view.turn == 0.0, "the view goes back and nobody sits down, at %s turned by %s" % [tile, 0.3 + i * 0.5])
				return
	check(false, "the crab's eyes come near somebody at the front edge")


## At the Green Pool every touch on the woods and hills round it splashed, as if they were the pool, and nobody walked.
func case_a_touch_on_the_woods_round_the_pool_walks_that_way() -> void:
	var state := Homes.early()
	state.crab.place = "river_mouth"
	state.steps_seen.append_array(["nipper", "shore"])
	await open_home(state)
	main.ashore.go_down()
	await until(func() -> bool: return main.mode == main.Mode.SHORE, "ashore at River Mouth")
	main.walker.enter(Vector2i(2, -6), main.shore.at, main.shore.can_walk)
	await until(func() -> bool: return sim.walked_in == "green_pool", "at the Green Pool")
	main.hud.close()
	await wait(1.0)
	main.view.recentre()
	main.view.cut()
	await wait(0.2)
	var hills: Array[Vector2] = []
	for x in range(40, 360, 40):
		for y in range(180, 400, 20):
			var origin: Vector3 = main.view.project_ray_origin(Vector2(x, y))
			var ray: Vector3 = main.view.project_ray_normal(Vector2(x, y))
			if main.ashore.land_under(origin, ray) != null and main.ashore._tile_under(origin, ray)[0] == null and main.hud.label_at(Vector2(x, y)) == "":
				hills.append(Vector2(x, y))
	check(not hills.is_empty(), "there are woods beyond the pool")
	if hills.is_empty():
		return
	await tap_at(hills[0])
	await wait(0.3)
	check(main.walker.is_walking(), "a touch at %s goes that way" % hills[0])


## The phone's keyboard came up over the name being typed and over "Use this name".
func case_a_name_can_be_seen_over_the_keyboard() -> void:
	await open_home(Homes.early())
	var real: Callable = main.hud.keyboard
	main.ask_name(func() -> void: pass)
	await wait(0.4)
	await tap_at(field().get_global_rect().get_center())
	main.hud.keyboard = func() -> float: return 844 * 0.4
	await type("Mo")
	await wait(0.4)
	check(field().get_global_rect().end.y < 844 * 0.6 and button("Use this name").get_global_rect().end.y < 844 * 0.6, "the name and its answer are above the keyboard")
	check(main.hud._sheet.global_position.y >= 0.0, "and the question is still on the screen")
	# Touching an answer can put the keyboard away, and the answer must not slip out from under the finger.
	var at := button("Use this name").get_global_rect().get_center()
	touch(at, true)
	main.hud.keyboard = func() -> float: return 0.0
	await wait(0.2)
	slide_to(at + Vector2(1, 1), at)
	await wait(0.1)
	touch(at, false)
	await wait(0.3)
	check(sim.state.crab.name == "Mo", "the name is used at the first touch")
	main.hud.keyboard = real


## "Close" and then "Take the picture" before the page had gone left the next one with no button that did anything.
func case_the_camera_can_always_be_put_away() -> void:
	await open_home(Homes.full(sim.content))
	main.postcards.open()
	await wait(0.6)
	var places := ["Close", "Take the picture"].map(func(text: String) -> Vector2: return button(text).get_global_rect().get_center())
	for at: Vector2 in places:  # Both in one frame, as when the phone is slow.
		touch(at, true)
		touch(at, false)
	await wait(0.6)
	check(not main.postcards.is_open(), "the camera is put away")
	main.postcards.open()
	await wait(0.6)
	await press("Close")
	await wait(0.6)
	check(not main.postcards.is_open(), "and so is the next one")
	main.postcards._busy = false
	main.postcards.close()


## A thumb resting on the garden while something in the satchel was touched pulled that thing out, into the hand of the thumb.
func case_a_resting_thumb_does_not_empty_the_satchel() -> void:
	await open_home(Homes.full(sim.content))
	main.satchel.open()
	await wait(1.0)
	var cloth: Cloth = main.hud.cloth
	var index: int = range(cloth.things.size()).filter(func(i: int) -> bool: return cloth.things[i].kind == "gift")[0]
	cloth.slide = clampf((index - 2) * cloth.each(), 0.0, cloth.widest())
	var thing: Dictionary = cloth.things[index]
	var at := cloth.middle_of(index)
	touch(at - Vector2(0, 200), true, 1)
	await wait(0.2)
	touch(at, true)
	slide_to(at - Vector2(0, 199), at - Vector2(0, 200), 1)
	await wait(0.1)
	check(not main.hands.busy(), "the %s stays in the satchel" % thing.get("id", thing.kind))
	touch(at, false)
	await wait(0.2)
	check(cloth.open and main.hud.toast_text() != "", "and it is said what it is")
	touch(at - Vector2(0, 199), false, 1)
	await wait(0.2)
	check(cloth.open, "lifting the thumb does nothing")
	main.hands.cancel()
	main.hud.close()


## When somebody began to talk while a finger was on the satchel, its lifting was never heard, and the next touch was lost.
func case_words_over_a_finger_on_the_satchel_lose_no_touch() -> void:
	await open_home(Homes.full(sim.content))
	var at: Vector2 = main.hud.satchel.get_global_rect().get_center()
	touch(at, true)
	await wait(0.1)
	main.hud.cloth.open = false
	main.hud.open_choice("Well?", [["Yes", func() -> void: pass]])
	await wait(0.3)
	touch(at, false)
	await wait(0.3)
	main.hud.close()
	await wait(1.0)
	check(not main.satchel._touching, "the satchel knows the finger is gone")
	touch(Vector2(200, 300), true)
	check(main.fingers_down() == 1, "and the next touch is heard")
	touch(Vector2(200, 300), false)


## What is nearest the finger is meant, whatever it is: a loose find took every touch within reach of it.
func case_a_find_beside_a_bell_stone_does_not_answer_for_it() -> void:
	await quiet_home([], [], "sounding_caves")
	main.ideas_on = false
	await down()
	var shore: Shore = main.shore
	main.walker.enter(shore.spot("stone_2") + Vector2i(0, 4), shore.at, shore.can_walk)
	main.view.recentre()
	await wait(2.0)
	var stone: Vector3 = main.stories.points(shore).filter(func(p: Array) -> bool: return p[0] == "stone_2")[0][1]
	var find: Node3D = shore.pickup_nodes[0]
	check(find.visible, "something lies about")
	find.global_position = stone + main.view.global_basis.x * 0.25 - Vector3(0, 0.15, 0)
	var apart := on_screen(stone).distance_to(on_screen(find.global_position + Vector3(0, 0.15, 0)))
	check(apart > 6.0 and apart < 30.0, "both are within reach of one finger, %.0f apart" % apart)
	for each: Array in [[stone, main.stories], [find.global_position + Vector3(0, 0.15, 0), main.ashore]]:
		await tap_at(on_screen(each[0]))
		check(main.walker._then.is_valid() and main.walker._then.get_object() == each[1], "a touch on it is for it, and not for its neighbour")
		main.walker.stop()
		await wait(1.0)


## A plant in front of the old doorstep on the third terrace couldn't be tended: the doorstep took every touch near it.
func case_a_plant_in_front_of_the_doorstep_is_touched_itself() -> void:
	var state := Homes.full(sim.content)
	if "terrace_3" not in state.home.terraces:
		state.home.terraces.append("terrace_3")
	state.secrets.erase("s_doorway")
	state.home.items = []
	state.home.plants = [state.home.plants[0]]
	state.home.plants[0].tile = [1, -10]
	await open_home(state)
	await until(func() -> bool: return is_instance_valid(main.stories._doorstep), "the doorstep lies under its crust")
	var step_: Vector3 = main.home.global_transform * (main.stories.step_at() + Vector3(0, 0.1, 0))
	var plant: Dictionary = sim.state.home.plants[0]
	var at := on_screen(main.home.things[int(plant.uid)].global_position + Vector3(0, PlantModels.height(plant.id, int(plant.stage)) * 0.5, 0))
	check(main.screen_gap(step_, at) < main.REACH, "the doorstep is within reach of that touch: %.0f points away" % main.screen_gap(step_, at))
	check(main.hands.thing_at(at).get("uid") == plant.uid, "the plant is under the finger")
	check(not main.stories.tap_home(at), "and the touch is for the plant")
	at = on_screen(step_ + main.home.global_basis * Vector3(-0.4, 0, 0))
	main.hands.thing_at(at)
	check(main.stories.tap_home(at), "a touch on the doorstep itself is still for the doorstep")
