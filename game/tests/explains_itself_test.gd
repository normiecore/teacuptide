extends "res://tests/faults.gd"
## What somebody who has never seen a thing needs: its name, a word about it, and where to go instead when it says no.
## Quick rules for every pull request. tests/stranger.gd tries every single thing by touch, before a build.

const SMALL := [["gift", "pigface"], ["gift", "taro"], ["gift", "sea_spinach"], ["keepsake", "k_key"]]


func has(how: String, id: String) -> int:
	match how:
		"gift":
			return int(sim.state.bag.gifts.get(id, 0))
		"dish":
			return int(sim.state.kitchen.dishes.get(id, 0))
	return sim.state.bag.keepsakes.count(id)


func fill_satchel(dish: String) -> void:
	sim.state.bag.gifts = {"taro": 3, "pigface": 3, "sea_spinach": 3}
	sim.state.bag.keepsakes = ["k_key"]
	sim.state.kitchen.dishes = {dish: 3}


func on_it(id: String) -> Vector2:
	return on_screen(main.home.things[int(thing(id).uid)].global_transform * ObjectModels.touch_points(id)[0])


func named(id: String) -> bool:
	return main.hud.label_rect(main.content.name_of(id)).has_area()


## Lets go of something small over a thing, the way a finger would, and says what was said.
func drop_on(id: String, how: String, what: String) -> String:
	main.hud.hush()
	check(main.hands.take_out(how, what), "%s comes out of the satchel" % what)
	for i in 14:  # The view comes up towards the crab's face meanwhile.
		main.hands.finger = on_it(id) + Vector2(0, Hands.ABOVE * 0.6)  # What is held hangs above the finger.
		await wait(0.1)
	main.hands.let_go()
	await wait(0.3)
	return main.hud.toast_text()


func case_everything_has_a_name_and_a_word_about_it() -> void:
	var seen := {}
	for id: String in main.content.objects:
		var name: String = main.content.name_of(id)
		check(name.strip_edges() != "" and not seen.has(name) or main.content.objects[id].get("found", false), "%s has a name of its own: \"%s\"" % [id, name])
		seen[name] = true
		check(str(main.words.objects.get(id, "")) != "", "%s says something about itself when it is touched" % id)
	for id: String in main.content.plants:
		check(main.content.name_of(id) != "" and str(main.words.plants.get(id, "")) != "", "%s has a name and a word about it" % id)
	for kind: String in sim.state.bag.materials:
		check(main.words.home.stuff.has(kind) and main.words.home.stuff_where.what.has(kind), "%s says what it is for" % kind)


## Whoever is sent somewhere by HomeSet.takes must find it taken there, and nothing that takes something may be left out.
func case_what_is_said_to_take_something_does() -> void:
	var dish: String = Kitchen.dishes().keys()[0]
	var ids: Array = main.content.objects.keys().filter(func(id: String) -> bool: return main.content.layer_of(id) == Content.SOLID and not Sites.is_site(id))
	ids.erase(Carry.PILE)
	ids.append(Carry.PILE)  # Not in the same garden as a storehouse, which takes it in.
	var left_out := []
	var groups := range(0, ids.size(), 4).map(func(from: int) -> Array: return ids.slice(from, from + 4))
	for some: Array in groups:
		await quiet_home(range(some.size()).map(func(i: int) -> Array: return [some[i], i % 2 * 3, i / 2 * 3]))
		for id: String in some:
			var it := thing(id)
			if it.is_empty():
				if some.size() > 1:
					groups.append([id])  # Something wide stood in its place. It gets a garden to itself.
				else:
					left_out.append(id)
				continue
			for each: Array in SMALL + [["dish", dish]]:
				fill_satchel(dish)
				it = thing(id)
				var says: bool = main.uses.takes(it, each[0], each[1])
				var had := has(each[0], each[1])
				if it.id in Shelf.TABLES and each[0] == "gift":
					main.uses.lay(it, each[0], each[1])
				elif not main.uses.given(it, each[0], each[1]):
					main.furniture.given(it, each[0], each[1])
				await process_frame
				check(says == (has(each[0], each[1]) < had), "%s %s %s, as it says" % [id, "takes" if says else "doesn't take", each[1]])
				main.walker.stop()
	check(left_out.size() < 5, "nearly everything was tried, not %s" % [left_out])


## A workbench was built and touched, and it only went round: for some seconds after something had been set down a touch
## turned it, and every turn started the seconds again. A touch does what a thing is for, always.
func case_what_was_just_put_down_is_used_by_a_touch() -> void:
	await quiet_home([])
	main.nipper.body.visible = false
	sim.mark_seen("made")
	sim.state.bag.materials = {"driftwood": 40, "stone": 40, "fibre": 40}
	main.hands.finger = on_screen(main.home.to_global(main.home.tile_middle(Vector2i(2, 2)))) + Vector2(0, Hands.ABOVE)
	sim.state.patterns_utc.workbench = main.clock.now()
	check(main.hands.take_out("made", "workbench"), "a workbench can be made")
	await wait(0.5)
	main.hands.let_go()
	await until(func() -> bool: return not main.chores.busy() and main.hud._does != null and main.hud._does.visible, "it is put together, and says what a touch does")
	check(main.hud._does.text == "Touch to make things" and named("workbench"), "in words, under its name: %s" % main.hud._does.text)
	await until(func() -> bool: return main.arrange._out >= 1.0, "what else can be done lies beside it")
	await wait(1.0)
	await picture("just_built")
	var turn := int(thing("workbench").turn)
	await tap_at(on_it("workbench"))
	await until(func() -> bool: return main.furniture.sets.craft.picking != null, "one touch opens it")
	check(int(thing("workbench").turn) == turn, "and it stands as it stood")


## The words "Touch to make things" hung in front of a lantern, and a touch on them put the lantern out.
func case_the_words_can_be_touched_themselves() -> void:
	for low: bool in [false, true]:
		await quiet_home([["workbench", 2, 2], ["lantern", 2, 0]])
		main.nipper.body.visible = false
		main.introduce(thing("workbench"))
		await until(func() -> bool: return main.hud._does != null and main.hud._does.visible, "it says what a touch does")
		var words: Rect2 = main.hud._does.get_global_rect() if low else main.hud._labels[sim.content.name_of("workbench")].get_global_rect()
		await tap_at(words.get_center())
		await until(func() -> bool: return main.furniture.sets.craft.picking != null, "a touch on the %s opens it" % ("words" if low else "name"))


## Whatever a touch uses says so when it is put down, and whatever it doesn't has its tokens laid out by a touch.
func case_everything_says_what_a_touch_does() -> void:
	for id: String in main.words.touches:
		check(main.content.objects.has(id), "%s, which says what a touch does, is a thing" % id)
	var idle := ["steps", "path", "fence", "picket_fence", "hedge", "sandcastle", "driftwood_arch", "small_sandcastle", "small_driftwood_arch", "small_feast_table",
		"half_shell", "patchwork_cushion", "burrow_box", "parcel", "doorstep_shell", "deck", "checker_tile", "clay_tile", "brick_path"]  # They have a word to say, and no more.
	for id: String in main.content.objects:
		if main.content.layer_of(id) in [Content.SOLID, Content.GROUND] and not Sites.is_site(id) and not Workshop.is_channel(id):
			check(main.words.touches.has(id) != (id in idle), "%s says what a touch does, or is known to do nothing" % id)
	await quiet_home([["fence", 2, 2]])
	main.nipper.body.visible = false
	sim.mark_seen("made")
	var turn := int(thing("fence").turn)
	for i in 2:
		await tap_at(on_it("fence"))
		await wait(0.6)
	check(int(thing("fence").turn) == turn, "touches don't turn a fence")
	check(main.arrange.tokens.any(func(t: Dictionary) -> bool: return t.kind == "turn") and main.arrange._out > 0.9, "but what does lies beside it")


func case_what_is_touched_says_its_name() -> void:
	for id: String in ["lantern", "water_bowl", "bunting", "parasol", "pot", "fence"]:
		await quiet_home([[id, 2, 2]])
		main.nipper.body.visible = false
		check(not named(id), "%s isn't named before it is touched" % id)
		await tap_at(on_it(id))
		await wait(0.2)
		check(named(id), "a touched %s has its name over it" % id)
		await wait(main.NAMED + 0.5)
		check(not named(id), "and it goes by itself")


## A path, a rug and edging lie where somebody only wants to walk, so they are left out most easily.
func case_what_lies_on_the_ground_says_its_name() -> void:
	for id: String in ["path", "rug", "patchwork", "log_edging"]:
		await quiet_home([[id, 2, 2]])
		main.nipper.body.visible = false
		await tap_at(on_it(id))
		await wait(0.2)
		check(named(id), "a touched %s has its name over it" % id)
	await wait(main.NAMED + 0.5)
	await tap_at(on_it("log_edging"))
	await wait(0.2)
	check(named("log_edging") and main.hud.toast_text() != "", "beside the edging, another touch says something about it")
	await quiet_home([["path", 2, 2]])
	main.nipper.body.visible = false
	sim.mark_seen("named:path")
	await tap_at(on_it("path"))
	await wait(0.2)
	check(not named("path"), "but a path that is known is only walked on")


func case_what_is_touched_indoors_says_its_name() -> void:
	await quiet_home([["hut", 2, 2]])
	main.rooms.enter(thing("hut"))
	await until(func() -> bool: return main.rooms.on() and main.mode == main.Mode.HOME, "in through the door")
	for id: String in ["lantern", "bench"]:
		sim.state.bag.stored_items.append({"id": id, "from_place": "river_mouth", "skin": null})
		for tile: Vector2i in sim.tiles_of("room_hut"):
			if thing(id).is_empty() and main.walker.tile not in sim.cells(id, tile, 0) and sim.can_place(id, tile, 0):
				sim.place_stored(id, tile, 0, main.clock.now())
	main.home.refresh()
	await wait(1.0)
	main.hud.hush()
	for id: String in ["lantern", "bench"]:
		check(not named(id), "%s isn't named before it is touched" % id)
		await tap_at(on_it(id))
		await wait(0.2)
		check(named(id), "a touched %s has its name over it in a room" % id)
	main.rooms.out_now()
	await wait(0.3)
	check(not named("bench"), "and the name stays behind the door")


func case_what_is_refused_says_where_it_goes() -> void:
	var dish: String = Kitchen.dishes().keys()[0]
	await quiet_home([["lantern", 2, 2], ["table", 0, 3], ["flower_stand", 4, 3], ["feeder", 5, 0]])
	main.nipper.body.visible = false
	fill_satchel(dish)
	var said := await drop_on("lantern", "gift", "pigface")
	check(has("gift", "pigface") == 3, "a lantern has no use for flowers")
	check("table" in said and "flower stand" in said and "Biscuit" in said, "it says where flowers go: %s" % said)
	said = await drop_on("lantern", "dish", dish)
	check(has("dish", dish) == 3 and "yourself" in said and "table" in said, "and where a meal goes: %s" % said)
	await quiet_home([["lantern", 2, 2]])
	main.nipper.body.visible = false
	fill_satchel(dish)
	said = await drop_on("lantern", "gift", "taro")
	check("Biscuit" in said and "table" not in said, "only what is really at home is named: %s" % said)


## However full a thing is, resting a finger on it lifts it. Only what lies on a table can be taken up by itself.
func case_what_is_full_can_still_be_moved() -> void:
	for id: String in ["keepsake_shelf", "cabinet", "table"]:
		await quiet_home([[id, 2, 2]])
		main.nipper.body.visible = false
		sim.state.bag.keepsakes = ["k_key", "s_sock", "s_teapot", "s_shell", "k_a", "k_b", "k_c", "k_d"].slice(0, Shelf.places(thing(id)).size())
		var many: int = sim.state.bag.keepsakes.size()
		for what: String in sim.state.bag.keepsakes.duplicate():
			check(main.uses.lay(thing(id), "keepsake", what), "%s stands on the %s" % [what, id])
		await wait(1.0)
		for up: float in [0.2, 0.5, 0.8] if id != "table" else [0.1]:  # By its front, below what lies on it.
			var at := on_screen(main.home.things[int(thing(id).uid)].global_transform * Vector3(0, ObjectModels.height(id) * up, 0.35 if id == "table" else 0.0))
			main.hud.hush()
			touch(at, true)
			await until(func() -> bool: return main.hands.busy(), "the %s comes loose" % id, 3.0)
			check(main.hands.carrying.get("id") == id, "a full %s is lifted, and not %s" % [id, main.hands.carrying.get("id")])
			touch(at, false)
			await wait(1.0)
		check(many == range(Shelf.places(thing(id)).size()).filter(func(i: int) -> bool: return not Shelf.at(thing(id), i).is_empty()).size(), "and all of it is still there")


func case_an_empty_bed_says_it_can_be_planted_in() -> void:
	for id: String in ["trough", "clay_pot"]:
		await quiet_home([[id, 2, 2]])
		main.nipper.body.visible = false
		sim.state.bag.seeds = {}
		await tap_at(on_it(id))
		await wait(0.5)
		check("plant in it" in main.hud.toast_text(), "without a seed %s says what it is for: %s" % [id, main.hud.toast_text()])
		await wait(5.0)
		sim.state.bag.seeds = {"taro": 1}
		await tap_at(on_it(id))
		await wait(0.8)
		check(main.hud.cloth.open, "with one, the seeds are laid out for %s" % id)
		main.hud.cloth.open = false
		await wait(1.0)
		sim.state.bag.seeds = {}
		sim.state.bag.potted = [{"id": "taro", "planted_utc": 1.0, "from_place": "river_mouth", "stage": 1, "stage_ready_utc": 900.0, "cared_this_stage": false, "gift_ready_utc": null}]
		await tap_at(on_it(id))
		await wait(0.8)
		check(main.hud.cloth.open and "or a plant" in main.hud.toast_text(), "and so is a plant that was dug up, for %s: %s" % [id, main.hud.toast_text()])


## Whatever comes with time says roughly when, or it looks broken to whoever is waiting for it.
func case_what_takes_time_says_when() -> void:
	const WHEN := ["day", "days", "hours", "tomorrow", "dark"]
	var says_when := func(what: String, said: String) -> void:
		check(WHEN.any(func(word: String) -> bool: return RegEx.create_from_string("\\b%s\\b" % word).search(said) != null), "%s says when: \"%s\"" % [what, said])
	var touched := func(id: String) -> String:
		main.nipper.body.visible = false
		main.ideas_on = false
		main.hud.hush()
		await tap_at(on_it(id))
		await until(func() -> bool: return main.hud.toast_text() != "", "%s says something" % id, 8.0)
		return main.hud.toast_text()
	for id: String in ["reed_nest", "bark_hollow", "sandstone_bank"]:
		says_when.call("an empty " + id, main.furniture.sets.workshop.line("to_let_" + id))
	await quiet_home([["bark_hollow", 2, 2]])  # By day, when nobody who lives in one is up.
	says_when.call("a touched one", await touched.call("bark_hollow"))
	await quiet_home([["beehive", 2, 2]], [["pigface", 1, 2, 2], ["pigface", 3, 2, 2]])
	says_when.call("a hive the bees have just found", await touched.call("beehive"))
	says_when.call("and one whose jar is taken", await touched.call("beehive"))
	await quiet_home([["feeder", 2, 2]])
	fill_satchel(Kitchen.dishes().keys()[0])
	sim.state.bag.gifts.taro = 9
	main.furniture.given(thing("feeder"), "gift", "taro")
	says_when.call("a feeder that was just filled", main.hud.toast_text())
	while Workshop.fill(sim, thing("feeder"), "taro") > 0:
		pass
	says_when.call("a full feeder", await touched.call("feeder"))
	says_when.call("a flower that isn't dry yet", main.furniture.sets.kitchen.line("rack_wet"))
	says_when.call("the page about painted cups", main.words.cups.about)
	says_when.call("the page about animals that would come", main.words.mind.animal)


## Nipper says what to look at ashore, and also how: "bring some sea with you" left somebody looking for a bucket.
func case_what_he_points_out_ashore_says_how() -> void:
	var how := RegEx.create_from_string("(?i)\\b(touch|slide|pull|push|turn)")
	for id: String in ["gather", "one_seed", "one_more", "shell", "tide", "lump", "bartle", "lamp", "lamps", "boathouse", "prints", "hut", "gap", "garden", "vanes", "old_house", "ines", "stones", "below", "stone", "flag", "nell", "boat",
			"socks", "washing", "cupboard", "jetty", "fern", "olive", "frogs", "bath", "ring", "dunes", "middle", "beds", "beds_back", "burrows", "pool", "pool_again", "earth", "ice", "ice_in", "listen", "wind", "plug", "climb", "back", "bare", "bare_up", "full", "full_up", "extra", "hook", "wanted"]:
		for part: String in ["say", "stuck"] if not Quests.is_one(main.words, id) else ["plain"]:  # A quest is there to be worked out, and says how on its page.
			var line: String = main.words.guide[id].get(part, "")
			check(line == "" or how.search(line) != null or id in ["gather", "one_seed", "one_more"] and part == "stuck", "%s says what to do: \"%s\"" % [id, line])


## In an activity what comes next is on a button or a line, the way out says that it is one, and neither is where the other is.
func case_what_comes_next_is_on_show() -> void:
	sim.state.visit.number = 4
	var cup: Pastime = main.pastimes.named("cup")
	cup.kept().merge({"at": "rod", "scene": ""}, true)
	cup.begin()
	cup.start()
	for want: String in ["down", "up", "tip", "down"]:
		var says: String = main.words.what_next.cup[want]
		await until(func() -> bool: return main.pastimes._step.get("say", "") == says and main.pastimes._next.modulate.a >= 1.0, "the cup offers \"%s\"" % says, 60.0)
		check(not main.pastimes._next.get_rect().intersects(main.pastimes._button.get_rect().grow(8.0)), "the way out is not beside a thumb on \"%s\"" % says)
		await tap_at(main.pastimes._next.get_rect().get_center())
		check(cup.on, "\"%s\" doesn't end it" % says)
	await until(func() -> bool: return cup.low == 1.0, "it is down in the sea", 60.0)
	await tap_at(main.pastimes._button.get_rect().get_center())
	check(not cup.on, "the way out does")
	await wait(2.0)
	await tap_at(on_screen(cup._rod.global_transform * (SeaCupModels.LINE[1] as Vector3)))
	await until(func() -> bool: return cup.on, "a touch on the rod begins again", 5.0)
	cup.leave()


## Every way of saying it fits beside the way out.
func case_every_step_has_words_that_fit() -> void:
	var bold: Font = Paper.font("Alegreya", 700)
	for id: String in main.words.what_next:
		if main.words.what_next[id] is Dictionary:
			check(main.pastimes.named(id) != null, "%s is something to do" % id)
			for step: String in main.words.what_next[id]:
				var says: String = main.words.what_next[id][step]
				check(bold.get_string_size(says, HORIZONTAL_ALIGNMENT_LEFT, -1, 15 if step == "out" else 20).x <= (90.0 if step == "out" else 174.0), "\"%s\" is short enough" % says)


## Two parts of the words with the same name: the second hides the first
## without an error, and whoever asks for the first one's words stops there.
func case_no_part_of_the_words_hides_another() -> void:
	var seen := {}
	for line: String in FileAccess.get_file_as_string("res://data/words.json").split("\n"):
		if line.begins_with(" \""):
			var part := line.get_slice("\"", 1)
			check(not seen.has(part), "the words have only one part called %s" % part)
			seen[part] = true
	check(seen.size() > 40, "the parts of the words were found")


## A star means "touch this, it's yours to take". Whoever gives it to something else teaches people to touch for nothing,
## as the bottle crab did. Anything new on this list must be there to be had, or be what the guide is asking for.
const WITH_A_STAR := ["play/ashore.gd", "play/crabs.gd", "play/links.gd", "play/pastimes/sand.gd", "play/pastimes/sea_room.gd", "play/plate_finds.gd", "play/sea_lumps.gd", "play/story/beside_6.gd", "play/story/part_4.gd", "play/tides.gd", "world/shore.gd", "world/shore_life.gd"]


func case_a_star_only_shines_on_what_can_be_had() -> void:
	var with := []
	var folders := ["res://"]
	while not folders.is_empty():
		var folder: String = folders.pop_back()
		for sub: String in DirAccess.get_directories_at(folder):
			if sub not in ["tests", "tools", ".godot"]:
				folders.append(folder.path_join(sub))
		for file: String in DirAccess.get_files_at(folder):
			var path := folder.path_join(file)
			if file.ends_with(".gd") and (FileAccess.get_file_as_string(path).contains("Shore._star") or path.ends_with("world/shore.gd")):
				with.append(path.trim_prefix("res://"))
	with.sort()
	check(with == WITH_A_STAR, "only what can be had has a star, not %s" % [with.filter(func(p: String) -> bool: return p not in WITH_A_STAR)])


## Boats, crystals, toadstools and the rest look as if they were for something. A touch on them says what they are.
func case_what_only_stands_there_says_so() -> void:
	var words: Dictionary = main.words.steps.look_at
	var tried := {}
	for place: String in ["river_mouth", "washing_cove", "sounding_caves", "grass_shoulder", "long_sand"]:
		await home_at(place)
		main.ideas_on = false
		await down()
		for area: Shore in main.shore.grounds():
			for tile: Vector2i in area.kinds:
				check(words.has(area.kinds[tile]) or HelpYourself.USED.has(area.kinds[tile]), "%s: there is a word about a %s" % [area.place, area.kinds[tile]])
			for sight: Array in area.sights:
				check(words.has(sight[0]) or HelpYourself.USED.has(sight[0]), "%s: there is a word about %s" % [area.place, sight[0]])
				if tried.has(sight[0]):
					continue
				var from: Variant = main.ashore._seen_from(area.global_transform * (sight[1] as Vector3))
				if from == null or main.ashore.is_hidden(area):
					continue
				var middle: Vector3 = area.global_transform * ((sight[1] as Vector3).lerp(sight[2], 0.5))
				main.walker.enter(from, main.shore.at, main.shore.can_walk)
				main.view.recentre()
				await wait(1.0)
				main.view.turn = randf() * TAU if main.view.is_position_behind(middle) else 0.0
				var at := on_screen(middle)
				var ray: Vector3 = main.view.project_ray_normal(at)
				var eye: Vector3 = main.view.project_ray_origin(at)
				if not Rect2(20, 110, 350, 600).has_point(at) or main.screen_gap(main.person.global_position + Vector3(0, 0.8, 0), at) < 40.0 or main.ashore._under_finger(at, eye, ray)[0][0] < INF:
					continue  # Something else is nearer to the finger from here.
				var hit: Array = main.ashore._tile_under(eye, ray)
				if main.ashore.on_crab(eye, ray, hit[1]) or main.ashore._sight_under(at, hit[1], eye).slice(0, 1) != [sight[0]]:
					continue
				main.hud.hush()
				await tap_at(at)
				for i in 40:
					await wait(0.2)
					if main.hud.toast_text() in words[sight[0]]:
						break
					main.hud.hush()  # Being cold comes first.
				check(main.hud.toast_text() in words[sight[0]], "from %s %s at %s: a touched %s says what it is, not \"%s\"" % [area.place, from, at, sight[0], main.hud.toast_text()])
				tried[sight[0]] = true
	check(tried.size() >= 10, "enough of them were touched: %s" % [tried.keys()])
