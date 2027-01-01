extends "res://tests/play_test.gd"
## What the tests that keep old faults away share (tests/faults_*_test.gd). The game is opened once, and each case then
## starts in a home of its own, which takes a moment and not a whole start. Every function whose name begins with case_
## is run, in the order they are written. A fault in a script fails the case it happens in.
##   scripts/test.py faults_NAME        ONLY=this,that scripts/test.py faults_NAME runs only case_this and case_that

const Homes := preload("res://tests/homes.gd")

var ear := Ear.new()
var path := "user://faults_%d.json" % OS.get_process_id()


## Hears every error in a script or the engine. Without it a script's fault stops only the function it is in, unseen.
class Ear extends Logger:
	var heard := PackedStringArray()
	var _lock := Mutex.new()

	func _log_error(function: String, file: String, line: int, code: String, why: String, _notify: bool, type: int, traces: Array[ScriptBacktrace]) -> void:
		if type == Logger.ERROR_TYPE_WARNING:
			return
		_lock.lock()
		heard.append("%s (%s:%d in %s)%s" % [why if why != "" else code, file, line, function, "\n" + traces[0].format(4) if not traces.is_empty() else ""])
		_lock.unlock()

	func all() -> PackedStringArray:
		_lock.lock()
		var out := heard.duplicate()
		heard.clear()
		_lock.unlock()
		return out


func _initialize() -> void:
	InsideView.off = true  # inside_test.gd plays the closer view.
	Pastimes.unasked = false  # The basket of wool would land in the middle of a case. first_hours_test.gd has it come.
	OS.add_logger(ear)
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 7)
	var args := OS.get_cmdline_user_args()
	pictures = args[0] if args.size() else ""  # With a folder after --, and a screen, picture() saves there.
	await process_frame
	root.size = Vector2i(390, 844)
	Engine.time_scale = 6.0
	Engine.max_fps = 0
	main = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new(path)
	main.save_file.erase()
	root.add_child(main)
	sim = main.sim
	await until(func() -> bool: return main.mode == main.Mode.WAKING and main.together.neighbours != null, "the game opens", 300.0)  # On a screen it takes many more frames.
	var only := OS.get_environment("ONLY").split(",", false)
	var bad := 0
	var ran := 0
	for method: Dictionary in get_method_list():
		var name: String = method.name
		if not name.begins_with("case_") or not only.is_empty() and name.trim_prefix("case_") not in only:
			continue
		if only.is_empty() and not second_half().is_empty() and (name.trim_prefix("case_") in second_half()) != (OS.get_environment("HALF") == "2"):
			continue
		var before := failures.size()
		var from := Time.get_ticks_msec()
		var with_story := Story.on
		await call(name)
		if Story.on != with_story:  # It was about the game without it, or with it.
			Story.switch(with_story)
		for line in odd():
			failures.append("%s: afterwards, %s" % [name, line])
		for line in ear.all():
			failures.append("%s: %s" % [name, line])
		ran += 1
		bad += int(failures.size() > before)
		print("%s%s (%.1f s)" % ["ok      " if failures.size() == before else "FAILED  ", name.trim_prefix("case_").replace("_", " "), (Time.get_ticks_msec() - from) / 1000.0])
	main.save_file.erase()
	for f in failures:
		printerr("FAILED: " + f)
	print("%d of %d cases passed" % [ran - bad, ran])
	quit(1 if bad or ran == 0 else 0)


## The cases of a long test that are played by themselves, with HALF=2. It then says "Also run with: HALF=2" at its top.
func second_half() -> Array:
	return []


## What is wrong with the home as it stands, in words; nothing, if it is sound. Looked at after every case, whatever it was
## about. Call it sooner to find out when something went wrong.
func odd() -> PackedStringArray:
	var out := PackedStringArray()
	var s: Dictionary = sim.state
	if main.mode == main.Mode.LOADING or s.is_empty():
		return ["no home is open"]
	var uids := {}
	var filled := {}
	for item: Dictionary in s.home.items:
		var ground := sim.content.layer_of(item.id)  # One thing to a tile in each layer, and one piece of edging to a line.
		var level := sim.terrace_of(Sim.tile_of(item))
		if ground == Content.RIM:
			var line := Rims.line(Sim.tile_of(item), int(item.turn))
			if filled.has(line) or level == "":
				out.append("the %s at %s lies on another, or nowhere" % [item.id, item.tile])
			filled[line] = item.id
			continue
		if ground == Content.WALL:
			var place := [Sim.tile_of(item), int(item.turn), "wall"]  # Not to be taken for one of the layers.
			if filled.has(place) or Hanging.wall_at(sim, place[0], place[1]) != Hanging.wants(item.id):
				out.append("the %s at %s hangs on another, or on nothing" % [item.id, item.tile])
			filled[place] = item.id
			continue
		for cell in sim.cells(item.id, Sim.tile_of(item), int(item.turn)):
			if level == "" or sim.terrace_of(cell) != level:
				out.append("the %s at %s is not on one open terrace" % [item.id, item.tile])
			if filled.has([cell, ground]):
				out.append("the %s and the %s are both on %s" % [item.id, filled[[cell, ground]], cell])
			filled[[cell, ground]] = item.id
	for plant: Dictionary in s.home.plants:
		var tile := Sim.tile_of(plant)
		if sim.terrace_of(tile) == "":
			out.append("the %s at %s is not on an open terrace" % [plant.id, tile])
		if filled.has([tile, Content.SOLID]) and not sim.content.is_planter(filled[[tile, Content.SOLID]]) or not filled.has([tile, Content.SOLID]) and filled.has([tile, Content.GROUND]) or filled.has([tile, "plant", int(plant.get("spot", 0))]) or plant.has("spot") != GardenBed.is_one(sim.content, sim.item_at(tile).get("id", "")):
			out.append("the %s shares %s with the %s" % [plant.id, tile, filled.get([tile, Content.SOLID], filled.get([tile, Content.GROUND], filled.get([tile, "plant", int(plant.get("spot", 0))])))])
		filled[[tile, "plant", int(plant.get("spot", 0))]] = plant.id
	for thing: Dictionary in s.home.items + s.home.plants:
		if uids.has(int(thing.uid)) or int(thing.uid) >= int(s.home.next_uid):
			out.append("the %s has a number that is taken, or will be: %s" % [thing.id, thing.uid])
		uids[int(thing.uid)] = true
	for pocket: String in ["materials", "seeds", "gifts"]:
		for id: String in s.bag[pocket]:
			if int(s.bag[pocket][id]) < 0 or float(s.bag[pocket][id]) != floorf(s.bag[pocket][id]):
				out.append("the satchel holds %s of %s" % [s.bag[pocket][id], id])
	if not sim.content.places.has(s.crab.place) or s.crab.next_place not in sim.content.neighbours(s.crab.place):
		out.append("the crab is at %s and heading for %s" % [s.crab.place, s.crab.next_place])
	_whole(s, "the save", out)
	_kept(s, SaveFile.decode(SaveFile.encode(s)), "the save", out)
	if not main.person.global_position.is_finite() or not main.view.global_transform.is_finite():
		out.append("the person is at %s and the view at %s" % [main.person.global_position, main.view.global_position])
	if main.mode == main.Mode.HOME and is_instance_valid(main.home):
		if sim.terrace_of(main.walker.tile) == "" and not main.travel.seated:
			out.append("the person stands at %s, off the garden" % main.walker.tile)
		for uid: int in uids:
			if not is_instance_valid(main.home.things.get(uid)):
				out.append("nothing on the screen for the %s" % sim.by_uid(uid).id)
		for uid: int in main.home.things:
			if not uids.has(uid):
				out.append("something on the screen that is not in the home, number %d" % uid)
	return out


func _whole(part: Variant, where: String, out: PackedStringArray) -> void:
	if part is Dictionary:
		for key: Variant in part:
			if not (key is String or key is StringName):
				out.append("%s has a part named by %s, which can't be saved" % [where, key])
			_whole(part[key], "%s.%s" % [where, key], out)
	elif part is Array:
		for i: int in part.size():
			_whole(part[i], "%s[%d]" % [where, i], out)
	elif part is float and not is_finite(part):
		out.append("%s is %s" % [where, part])
	elif not (part == null or part is bool or part is int or part is float or part is String or part is StringName):
		out.append("%s is a %s, which can't be saved" % [where, type_string(typeof(part))])


## What is saved must read back the same, but for parts of a second and whether a whole number has a point.
func _kept(was: Variant, now: Variant, where: String, out: PackedStringArray) -> void:
	if was is Dictionary and now is Dictionary and was.size() == now.size():
		for key: Variant in was:
			_kept(was[key], now.get(key), "%s.%s" % [where, key], out)
	elif was is Array and now is Array and was.size() == now.size():
		for i: int in was.size():
			_kept(was[i], now[i], "%s[%d]" % [where, i], out)
	elif (was is float or was is int) and (now is float or now is int):
		if absf(was - now) > (1.0 if was > 1e9 else 1e-6 * maxf(1.0, absf(was))):
			out.append("%s is %s, and reads back as %s" % [where, was, now])
	elif str(was) != str(now):
		out.append("%s is %s, and reads back as %s" % [where, str(was).left(80), str(now).left(80)])


var knows_them := true  ## With the story on, whoever it shows at a first meeting has been met, and the news from the bay is old.


## Opens this home in place of the one on the screen, as if the game had just been started with it. Nothing opens a new one.
## With `at_once` it does not wait for the view to have shown what changed.
func open_home(state := {}, at_once := false) -> void:
	for id: int in [0, 1]:  # No finger from the last case is still down.
		touch(Vector2(195, 5), false, id)
	main.save_file.erase()
	if not state.is_empty():
		if knows_them and Story.on and state.has("steps_seen"):
			for step: String in Introduces.SHOWS.keys().map(func(who: String) -> String: return Introduces.SEEN + who) + [Bay.NEWS]:
				if step not in state.steps_seen:
					state.steps_seen.append(step)
		main.save_file.write(state)
	main.swap_home(float(state.get("test_skip_seconds", 0.0)))
	sim = main.sim
	check(state.is_empty() or sim.state.save_id == state.save_id, "the home that was asked for is the one that opens")
	await until(func() -> bool: return main.mode in [main.Mode.HOME, main.Mode.WAKING], "the home opens")
	await until(func() -> bool: return at_once or main._close_for <= 0.0, "the view has shown what changed")
	await wait(1.5)


## Closes the game and opens it again from what was saved, a while later if `hours` is given.
func close_and_open(hours := 0.0) -> void:
	main.save()
	var skipped: float = main.clock.skipped + hours * 3600.0
	main.swap_home(skipped)
	sim = main.sim
	await until(func() -> bool: return main.mode in [main.Mode.HOME, main.Mode.WAKING], "the home opens again")
	await until(func() -> bool: return main._close_for <= 0.0, "the view has shown what changed")
	await wait(1.5)


const OPENED := ["below", "pool_low", "bath", "told:bath", "boathouse_open", "boathouse", "told:boathouse", "hut_open", "hut", "told:hut", "shell_open", "old_house", "told:shell", "cupboard_open", "cup_found", "told:cup"]


## On the beach there with every way in and everything people have brought, by day.
func everything_open(place: String) -> void:
	await open_home(Homes.full(main.content))
	for each: String in main.content.places:
		if not sim.state.places.has(each):
			sim.state.places[each] = {"spots": [], "visits": 1, "refills_utc": 0.0, "last_utc": main.clock.now()}
	Revive.set_step(sim, "dunes", Revive.LAST, main.clock.now())
	var then: float = main.clock.now() - 40.0 * 86400.0
	for each: String in Fields.TILES:  # Every row ploughed and every bed grown.
		sim.state.fields.at[each] = {"rows": Fields.ROWS[each].size(), "beds": {}}
		for b in Fields.ploughed(sim, each):
			sim.state.fields.at[each].beds[b] = {"id": {"long_sand": "sea_daisy", "dunes": "taro"}.get(each, "banksia"), "t": then, "from": each, "cared": 2, "gift_utc": main.clock.now() - 60.0}
	sim.state.fields.plough = true
	for what: String in OPENED + Guide.OTHERS + [Hill.TAKEN]:
		sim.mark_seen(what)
	sim.state.crab.merge({"place": place, "next_place": main.content.neighbours(place)[0], "state": "resting", "leaves_utc": main.clock.now() + 48.0 * 3600.0}, true)
	await close_and_open(24.0)
	sim.state.crab.merge({"place": place, "next_place": main.content.neighbours(place)[0]}, true)
	main.ideas_on = false
	main.light_override = "day"
	await wait(0.5)
	await down()
	await wait(3.0)


## Puts the game away and brings it back, as a phone does.
func put_away(hours := 0.0) -> void:
	main.notification(MainLoop.NOTIFICATION_APPLICATION_PAUSED)
	main.notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
	main.clock.skipped += hours * 3600.0
	main.notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_IN)
	main.notification(MainLoop.NOTIFICATION_APPLICATION_RESUMED)
	await process_frame


## With four rooms in use, a fifth house is one that is only looked into: somebody goes in, and the garden stays.
func use_up_the_rooms() -> void:
	for i in range(1, Rooms.MOST + 1):
		sim.state.bag.stored_items.append({"id": "hut", "from_place": "long_sand", "skin": null, "room": i})
		sim.state.rooms[str(i)] = {"items": [], "plants": [], "terraces": ["room_hut"], "next_uid": 1, "style": 0}


## The first thing or plant of this kind in the home.
func thing(id: String) -> Dictionary:
	for t: Dictionary in sim.state.home.items + sim.state.home.plants:
		if t.id == id:
			return t
	return {}


## A few evenings in, with the crab at rest at this landing and in no hurry. `edit` changes the home before it opens.
func home_at(place: String, edit := Callable()) -> void:
	var s: Dictionary = Homes.early()
	var now := GameClock.time()
	s.crab.merge({"place": place, "state": "resting", "walk_started_utc": null, "arrived_utc": now - 2.0 * Homes.HOUR, "rest_until_utc": now - Homes.HOUR,
		"leaves_utc": now + 20.0 * Homes.HOUR, "next_place": main.content.neighbours(place)[0], "nudged_this_stop": false, "stay_asked_this_stop": false}, true)
	s.last_seen_utc = now - 60.0
	if edit.is_valid():
		edit.call(s)
	await open_home(s)
	main.hud.close()


func put_in_satchel(from: Vector2) -> void:
	var bag: Vector2 = main.hud.satchel.get_global_rect().get_center()
	await carry(from, bag)
	touch(bag, false)
	await wait(0.5)


## The phone takes every finger away, for a call or its own pages.
func take_fingers_away() -> void:
	var e := InputEventScreenTouch.new()
	e.index = 5
	e.position = Vector2(-1, -1)
	e.canceled = true
	Input.parse_input_event(e)
	Input.flush_buffered_events()


## Moves the phone's clock while the game is open, and lets the game notice.
func clock_moves(by: float) -> void:
	main.clock.skipped += by
	await wait(2.5)


func down() -> void:
	main.ashore.go_down()
	await until(func() -> bool: return main.mode == main.Mode.SHORE, "going ashore")


## A quiet home some weeks in, holding only these: things as [id, across, along], plants as [id, across, along, stage].
func quiet_home(items := [], plants := [], place := "") -> void:
	var now := GameClock.time()
	var s := Homes.new_home(sim.content)
	s.crab.merge({"name": "Biscuit", "arrived_utc": now - 4.0 * 3600.0, "leaves_utc": now + 20.0 * 3600.0, "rest_until_utc": now - 3600.0, "walks": 9}, true)
	if place == "" and Story.on:  # There a new home begins on its way.
		place = "long_sand"
	if place != "":
		s.crab.place = place
		s.crab.next_place = sim.content.neighbours(place)[0]
	s.merge({"created_utc": now - 20.0 * 86400.0, "last_seen_utc": now - 5.0}, true)
	s.visit = {"started_utc": now - 600.0, "number": 20, "creature_stepped": true, "wonder_rolled": true, "flowers_rolled": true}
	s.steps_seen = Homes.seen_all(sim.content) + ["rested"]
	s.wardrobe.items = s.wardrobe.items.filter(func(g: Dictionary) -> bool: return g.at == "worn")
	s.bag.stored_items = []
	s.home.items = []
	s.home.plants = []
	for i: Array in items:
		s.home.items.append({"id": i[0], "from_place": "long_sand", "skin": null, "uid": int(s.home.next_uid), "tile": [i[1], i[2]], "turn": 0, "placed_utc": now, "placed_at": "long_sand", "memory": null})
		s.home.next_uid = int(s.home.next_uid) + 1
	for p: Array in plants:
		s.home.plants.append({"uid": int(s.home.next_uid), "id": p[0], "tile": [p[1], p[2]], "planted_utc": now, "from_place": "long_sand", "stage": p[3],
			"stage_ready_utc": now + 9000.0, "cared_this_stage": true, "gift_ready_utc": null})
		s.home.next_uid = int(s.home.next_uid) + 1
	await open_home(s)
