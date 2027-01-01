extends "res://tests/home_base.gd"
## The larger shell (core/shell.gd): its rules, what is saved and sent of it, that it is drawn where the ground is, and that every
## square of it can be walked to however it is raised.
##   scripts/test.py shell_test


func _init() -> void:
	Story.switch(false)  # About what the story replaced. With it: story_part_N_test.gd.


func play() -> void:
	heights()
	paints()
	is_mended()
	is_saved()
	friends_see_it()
	drawn_where_it_is()
	bands()
	it_moves()
	await walked()


func second() -> Sim:
	var out := Sim.new(sim.content, 3)
	out.start_new(main.clock.now() - 9000000.0)
	out.state.shell.nth = 2
	out.state.home.terraces = Shell.SECOND.keys()
	return out


func heights() -> void:
	var it := Sim.new(sim.content, 3)
	it.start_new(main.clock.now())
	check(not Shell.is_second(it.state) and Shell.FIRST.keys().all(func(id: String) -> bool: return Shell.top(it.state, id) == Shell.FIRST[id]), "the first shell is as it always was")
	check(not Shell.step(it, "terrace_1", 1) and not Shell.step(it, "terrace_2", 1), "and nothing goes up or down on it")
	it = second()
	check(is_equal_approx(Shell.top(it.state, "above_terrace_3"), Shell.SECOND.terrace_3 + Shell.STOREY), "a floor lies over its ground")
	check(not Shell.can_step(it.state, Shell.FIXED, 1) and not Shell.can_step(it.state, "terrace_77", 1), "the front stays, and what isn't there can't move")
	for id: String in Shell.SECOND:
		if id == Shell.FIXED:
			continue
		check(Shell.step(it, id, 1) and Shell.step(it, id, 1) and not Shell.step(it, id, 1) and is_equal_approx(Shell.top(it.state, id), Shell.SECOND[id] + 1.2), "%s: up twice" % id)
		for i in 4:
			check(Shell.step(it, id, -1), "%s: and down" % id)
		check(not Shell.step(it, id, -1), "%s: as far as it goes" % id)
	it.state.home.terraces.erase("terrace_5")
	check(not Shell.can_step(it.state, "terrace_5", 1), "only what is open")
	check(Grown.of(it.state.home.terraces, it.state) == 3, "the island makes room for it")


func paints() -> void:
	var it := second()
	check(Shell.paint(it.state) == Shell.CAME_WITH[2] and it.state.shell.paint.is_empty(), "it has the colours it came with")
	check(Shell.set_paint(it, 1, "plum") and Shell.paint(it.state) == ["sea", "plum"] and not Shell.set_paint(it, 1, "plum"), "one band at a time")
	check(not Shell.set_paint(it, 3, "sun") and not Shell.set_paint(it, 0, "mud"), "and only what there is")
	check(not Shell.set_paint(it, Shell.ITSELF, "") and Shell.set_paint(it, Shell.ITSELF, "taro") and Shell.paint(it.state) == ["sea", "plum", "taro"] and Shell.part(it.state, Shell.ITSELF) == "taro", "then the shell itself")
	check(Shell.tidy(it.state.shell).paint == ["sea", "plum", "taro"] and SaveFile.version_of(it.state) == 11, "which an older build leaves alone")
	check(Shell.set_paint(it, Shell.ITSELF, "") and Shell.paint(it.state) == ["sea", "plum"] and SaveFile.version_of(it.state) < 11, "cream again is as if nothing had been done")
	check(Shell.set_paint(it, 0, "pigface") and SaveFile.version_of(it.state) == 11 and Shell.set_paint(it, 0, "") and Shell.paint(it.state) == ["sea", "plum"], "a band has its first colour back")
	check(Shell.set_paint(it, 1, "deep") and it.state.shell.paint.is_empty(), "back to the first colours is back to nothing kept")


func is_mended() -> void:
	for wrong: Variant in [null, 4, "x", [], {}, {"nth": "2"}, {"nth": 7}, {"nth": 2, "steps": [1]}, {"nth": 2, "steps": {"terrace_2": 9e30, "terrace_1": 1, "x": 1, "terrace_3": INF}}, {"nth": 2, "paint": ["sun"]}, {"paint": ["mud", "sun"]}, {"paint": ["sun", "sun", 4]}, {"paint": ["sun", "sun", ""]}, {"paint": ["sun", "sun", "sun", "sun"]}]:
		var right := Shell.tidy(wrong)
		check(right.nth in [1, 2] and right.steps.values().all(func(n: int) -> bool: return absi(n) <= Shell.MOST) and right.steps.keys().all(func(id: String) -> bool: return id in Shell.SECOND and id != Shell.FIXED) and right.paint.size() in [0, 2], "%s comes out whole: %s" % [wrong, right])
	var it := second()
	it.state.shell = {"nth": 1, "later": 5}
	Mend.home(it.state, sim.content, main.clock.now())
	check(it.state.shell.nth == 2 and it.state.shell.later == 5, "ground that only the larger shell has says which it is, and what a later build put there stays")


func is_saved() -> void:
	var it := second()
	check(SaveFile.version_of(it.state) == 10 and SaveFile.CAN_READ >= 10, "an older build leaves this home alone")
	Shell.step(it, "terrace_4", -1)
	var back: Dictionary = JSON.parse_string(SaveFile.encode(it.state))
	Mend.home(back, sim.content, main.clock.now())
	check(Shell.steps(back, "terrace_4") == -1 and is_equal_approx(Shell.top(back, "terrace_4"), Shell.top(it.state, "terrace_4")), "and it comes back as it was")
	it.state.shell = Shell.fresh()
	it.state.home.terraces = Shell.FIRST.keys()
	Shell.set_paint(it, 0, "plum")
	check(SaveFile.version_of(it.state) < 10, "paint alone needs nothing of an older build")


func friends_see_it() -> void:
	var it := second()
	Shell.step(it, "terrace_2", 1)
	Shell.set_paint(it, 0, "sun")
	var sent := Friends.tidy_visit(JSON.parse_string(JSON.stringify(Friends.for_friends(it.state))), sim.content)
	check(Shell.is_second(sent) and Shell.steps(sent, "terrace_2") == 1 and Shell.paint(sent) == ["sun", "deep"] and sent.home.terraces.size() == 10, "a friend sees the shell as it is")


## The kiln has the ground written down for itself, since it can't ask the game.
func drawn_where_it_is() -> void:
	var text := FileAccess.get_file_as_string("res://tools/kiln/sculpts/shell_two.py")
	if text != "":  # Not in the game itself.
		for id: String in Shell.SECOND:
			var n := id.trim_prefix("terrace_")
			var r: Rect2i = Content.TERRACE_RECTS[id]
			check("%s: (%d, %d, %d, %d)" % [n, r.position.x, r.position.y, r.size.x, r.size.y] in text, "%s is where the kiln thinks" % id)
			check("%s: %.1f" % [n, Shell.SECOND[id]] in text, "%s is as high" % id)
			if Content.LAND_RECTS.has(id):
				check("%s: [%s]" % [n, ", ".join(Content.LAND_RECTS[id].map(func(l: Rect2i) -> String: return "(%d, %d, %d, %d)" % [l.position.x, l.position.y, l.size.x, l.size.y]))] in text, "%s: and what can be laid beside it" % id)
	for id: String in Shell.SECOND:
		var low := 0.0
		for p: Vector3 in Better.parts_of(Sculpt.mesh(HomeGround.piece_of(id)))[0][Mesh.ARRAY_VERTEX]:
			low = minf(low, p.y)
		check(Shell.SECOND[id] + low + Shell.STEP * Shell.MOST < 7.6, "%s: raised all the way it still reaches into the body: %.1f" % [id, Shell.SECOND[id] + low + Shell.STEP * Shell.MOST])
	for way: Array in Shell.WAYS:
		var ends := way.map(func(t: Vector2i) -> String: return Content.land_level(t) if Shell.SECOND.keys().all(func(id: String) -> bool: return not Content.TERRACE_RECTS[id].has_point(t)) else Shell.SECOND.keys().filter(func(id: String) -> bool: return Content.TERRACE_RECTS[id].has_point(t))[0])
		check(ends[0] != ends[1] and absi(way[0].x - way[1].x) + absi(way[0].y - way[1].y) == 1, "%s: steps go from one ground to the next" % [way])


## Everything stands where it stood, the shell it left is remembered, and nothing on the way loses anything.
func it_moves() -> void:
	var was: Dictionary = Moving.data
	Moving.data = was.duplicate(true)
	Moving.data.open = true
	var now: float = main.clock.now()
	var it := Sim.new(sim.content, 3)
	it.start_new(now)
	check(not Moving.is_time(it) and not Moving.look_out(it) and not Moving.move(it, now), "a new home hears nothing of it")
	it.state.home.terraces.append_array(["terrace_6", "terrace_4"])  # In the order that this player opened them.
	it.state.created_utc = Time.get_unix_time_from_datetime_string("2027-02-01T00:00:00")
	check(not Moving.is_time(it), "nor does one that has only grown")
	it.state.created_utc = Time.get_unix_time_from_datetime_string("2026-12-20T00:00:00")
	check(not Moving.is_time(it), "nor one that was begun when there was a second shell already, whatever the date")
	it.state.erase(Moving.IN_TIME)
	check(Moving.look_out(it) and not Moving.look_out(it) and Moving.is_there(it), "it turns up once, for a home from before")
	Shell.set_paint(it, 0, "plum")
	it.state.ledge.merge({"id": "terrace_5", "since_utc": now, "given": {"wood": 3}}, true)
	it.state.bag.materials.wood = 2
	var things: Array = (it.state.home.items + it.state.home.plants).map(func(t: Dictionary) -> Dictionary: return t.duplicate(true))
	var before := JSON.stringify(it.state)
	var seen := Moving.preview(it)
	check(JSON.stringify(it.state) == before and Shell.is_second(seen.state) and seen.state.home.terraces.size() == 10 and not Shell.is_second(it.state), "a look at it changes nothing")
	check(Moving.move(it, now) and not Moving.move(it, now) and not Moving.is_there(it) and it.seen(Moving.MOVED), "it moves once")
	check(things == it.state.home.items + it.state.home.plants, "everything stands where it stood")
	check(int(it.state.bag.materials.wood) == 5 and Ledge.at(it.state) == "" and Ledge.about(it).is_empty(), "what lay on a ledge that wasn't finished comes back, and no more buds")
	check(Shell.paint(it.state) == Shell.CAME_WITH[2] and Shell.old(it.state).paint[0] == "plum" and Shell.old(it.state).terraces.has("terrace_4") and not Shell.old(it.state).terraces.has("terrace_5"), "the old shell is as it was left")
	var back: Dictionary = JSON.parse_string(SaveFile.encode(it.state))
	Mend.home(back, sim.content, now)
	var put_right := Array(Mend.home(SaveFile.decode(SaveFile.encode(it.state)), sim.content, now)).filter(func(line: String) -> bool: return line.begins_with("shell"))
	check(put_right.is_empty(), "nothing of it needs mending, not %s" % [put_right])
	check(Shell.old(back) == Shell.old(it.state) and is_equal_approx(float(SaveFile.decode(SaveFile.encode(it.state)).shell.moved_utc), now), "and stays so")
	for wrong: Variant in [null, 3, {}, {"paint": ["mud", 1], "terraces": 4}, {"paint": [1], "terraces": ["terrace_4", "terrace_9", 7]}]:
		back.shell.old = wrong
		check(Shell.old(back).paint.size() == 2 and "terrace_1" in Shell.old(back).terraces and "terrace_9" not in Shell.old(back).terraces and Shell.tidy(back.shell).old == Shell.old(back), "%s comes out whole" % [wrong])
	check(not Shell.for_picture(it.state).has("old"), "a kept picture needs none of it")
	who_moves_in(it)
	var file := SaveFile.new("user://moving_test.json")
	file.write(it.state)
	file.keep_before_moving()
	check(file.kept().size() == 1 and SaveFile.decode(FileAccess.get_file_as_string(file.kept()[0])).home.items.size() == it.state.home.items.size(), "a home is put by whole")
	DirAccess.remove_absolute(file.kept()[0])
	file.erase()
	Moving.data = was


func bands() -> void:
	var plain := ShellLook.painted("shell_two_4", Shell.CAME_WITH[1])
	var other := ShellLook.painted("shell_two_4", ["plum", "sun"])
	check(other != plain and Better.parts_of(Sculpt.mesh("shell_two_4"))[0][Mesh.ARRAY_COLOR] == Better.parts_of(plain)[0][Mesh.ARRAY_COLOR], "the stored one is left as it is")
	check(ShellLook.painted("shell_two_4", ["plum", "sun"]) == other, "each paint is mixed once")
	var was: PackedColorArray = Better.parts_of(plain)[0][Mesh.ARRAY_COLOR]
	var now: PackedColorArray = Better.parts_of(other)[0][Mesh.ARRAY_COLOR]
	var changed := range(was.size()).filter(func(i: int) -> bool: return was[i] != now[i]).size() / float(was.size())
	check(changed > 0.15 and changed < 0.85, "the bands change and the rest doesn't: %.2f" % changed)
	var over: PackedColorArray = Better.parts_of(ShellLook.painted("shell_two_4", Shell.CAME_WITH[1] + ["sky_daisy"]))[0][Mesh.ARRAY_COLOR]
	var also := range(was.size()).filter(func(i: int) -> bool: return was[i] != over[i]).size() / float(was.size())
	check(also > 0.3 and Shell.CAME_WITH[1].size() == 2, "and the rest does when the shell itself is painted: %.2f" % also)
	for id: String in Wardrobe.dyes():
		check(ShellTools.NAMES.has(id) and ShellTools.NAMES.values().count(ShellTools.NAMES[id]) == 1, "%s has a name of its own on the tray" % id)


## From the front of the garden to a corner of every piece of ground, as it comes, and at its steepest.
func walked() -> void:
	for steps: Dictionary in [{}, {"terrace_2": -2, "terrace_3": 2, "terrace_4": 2, "terrace_5": -2, "terrace_6": 2, "terrace_7": -2, "terrace_8": -2, "terrace_9": 2, "terrace_10": 2}]:
		sim.state.shell = {"nth": 2, "moved_utc": null, "paint": [], "steps": steps}
		sim.state.home.terraces = Shell.SECOND.keys()
		sim.state.home.items = []
		sim.state.home.plants = []
		main._build_home()
		for id: String in Shell.SECOND:
			var r: Rect2i = Content.TERRACE_RECTS[id]
			var to: Vector2i = r.end - Vector2i.ONE
			main.walker.enter(Vector2i(2, 4), main.home.tile_middle, main.open_at_home)
			main.walker.go([to] as Array[Vector2i], false)
			await until(func() -> bool: return not main.walker.is_walking(), "they get to %s" % id, 60.0)
			check(main.walker.tile == to and absf(main.person.position.y - Shell.top(sim.state, id)) < 0.2, "%s: somebody climbs from the front to %s, not %s" % [id, to, main.walker.tile])
	var node: Node3D = main.home._grounds.terrace_3
	main.sim.state.shell = Shell.fresh()
	main.sim.state.home.terraces = Shell.FIRST.keys()
	check(not main.home.is_on_its_shell(), "another shell")
	main.home.refresh()
	check(main.home._grounds.size() == 8 and main.home._grounds.terrace_3 != node and main.home.ground._pieces.is_empty() and is_equal_approx(main.home.tile_middle(Vector2i(0, -8)).y, Shell.FIRST.terrace_3), "a home that is on show goes from one shell to the other")
	main.sim.state.shell.nth = 2
	main.sim.state.home.terraces = Shell.SECOND.keys()
	main.home.refresh()
	await wait(0.5)
	check(main.home.ground._pieces.size() == 10 and main.home._grounds.size() == 10, "and back")
	check(main.crab.grown == 3, "it is the larger shell that is drawn")


## One at a time, each on another day at Long Sand, and only whoever the player has met.
func who_moves_in(it: Sim) -> void:
	var lands := func(place: String, at: float) -> String:
		it.state.crab.place = place
		it.state.crab.arrived_utc = at
		return Lodgers.look_out(it)
	it.state.people.erase("mapmaker")
	it.state.people.erase("holiday")
	check(lands.call("long_sand", 1.0) == "" and lands.call("long_sand", 2.0) == "", "nobody moves in who hasn't been met")
	it.state.people.holiday = {"talks": 1}
	it.state.people.mapmaker = {"talks": 1}
	check(lands.call("long_sand", 2.0) == "" and lands.call("river_mouth", 3.0) == "", "nor on the same day, nor anywhere else")
	check(lands.call("long_sand", 4.0) == "mapmaker" and Lodgers.look_out(it) == "" and Lodgers.all(it) == ["mapmaker"], "then one")
	check(lands.call("long_sand", 5.0) == "holiday" and Lodgers.all(it) == Lodgers.WHO and lands.call("long_sand", 6.0) == "", "and the other, and that is all")
	check(Shell.old(JSON.parse_string(SaveFile.encode(it.state)))["in"] == Lodgers.WHO and Shell.tidy({"nth": 2, "old": {"in": ["nell", 3, "holiday"]}}).old["in"] == ["holiday"], "it is kept, and nothing else is")
	Folk.of(it).about.long_sand = ["holiday"]
	check(Lodgers.at_home(it) == ["mapmaker"], "whoever is out on the beach isn't in")
