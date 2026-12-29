extends "res://tests/faults.gd"
## A player that presses at random, by touch only, and says so when the game goes wrong. Every choice comes from the seed,
## so a run goes the same way each time. On a fault it prints the seed, how many touches in it was, and the last of them.
##   SECONDS=600 SEED=12 scripts/test.py monkey      ten minutes of play (of the computer's time), in each home in turn
## HOME_KIND=new, early or full stays with one kind. SLOW=1 plays on a phone that manages 15 frames a second. LOG=1 prints
## every touch as it is made. HOME_FILE=x.json plays in that home, such as one that tests/months.gd has lived in (HOME_OUT there). Seeds count up from SEED, one for each home.

const KINDS := ["new", "early", "full"]
const NAMES := ["  ", "%s", "{name}", "Ünïcødé", "O'Brien", "海の子", "<b>x</b>", "aaaaaaaaaaaaaaaaaaaaaaaa", "\\n", "12", "Shelly 🐚", "."]
const EACH := 140  ## Touches in one home.
const HOME_IN := 30.0  ## Seconds in which anybody can be back in the garden with everything closed.

var rng := RandomNumberGenerator.new()
var said := PackedStringArray()  ## The last things it did.
var touches := 0  ## In this home.
var all := 0
var playing := ""
var tried := {}  ## How often each thing was done, and each place seen.
var _most := {}  ## What this home has, which never gets less.
var _things := []
var _looks := 0
var _same := 0  ## Taps in a row that changed nothing at all.
var _nodes := {}


func _initialize() -> void:
	if get_method_list().any(func(m: Dictionary) -> bool: return m.name.begins_with("case_")):  # faults_monkey_test.gd
		await super()
		return
	OS.add_logger(ear)
	await process_frame
	root.size = Vector2i(390, 844)
	Engine.time_scale = 16.0 if OS.has_environment("SLOW") else 6.0
	main = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new(path)
	main.save_file.erase()
	await start_game()
	var first := int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 7
	await play(first)
	main.save_file.erase()
	print("Done: %s" % tried)
	for f in failures:
		printerr("FAILED: " + f)
	print("Monkey %s after %d touches" % ["passed" if failures.is_empty() else "found %d faults" % failures.size(), all])
	quit(1 if failures.size() else 0)


## Which homes, and for how long. The short run in faults_monkey_test.gd has its own.
func play(first: int) -> void:
	var stop := Time.get_ticks_msec() + 1000.0 * float(OS.get_environment("SECONDS") if OS.has_environment("SECONDS") else "20")
	var n := first
	while Time.get_ticks_msec() < stop and failures.size() < 12:
		var kind: String = OS.get_environment("HOME_KIND") if OS.has_environment("HOME_KIND") else KINDS[n % 3]
		await one(n, kind, EACH)
		n += 1


## One home, one seed.
func one(number: int, kind: String, count: int) -> void:
	touches = 0
	seed(number)
	rng.seed = number
	playing = "SEED=%d in a home that is %s" % [number, kind]
	said.clear()
	_most.clear()
	_same = 0
	var state := lived_in(OS.get_environment("HOME_FILE")) if OS.has_environment("HOME_FILE") else {} if kind == "new" else Homes.early() if kind == "early" else Homes.full(sim.content, number)
	if main.get_parent():
		root.remove_child(main)
	main.save_file.erase()
	if not state.is_empty():
		if OS.has_environment("PLACE"):  # Where the crab rests, to see more of one beach.
			state.crab.place = OS.get_environment("PLACE")
			state.crab.merge({"next_place": (sim.content.neighbours(state.crab.place) + ["long_sand"])[0], "state": "resting", "leaves_utc": GameClock.time() + 2.0 * Sim.DAY}, true)
		if state.crab.place == "sounding_caves" and "s_marks" not in state.secrets:
			state.secrets.append("s_marks")
		main.save_file.write(state)
	await start_game()
	var from := Time.get_ticks_msec()
	var before := failures.size()
	for i in count:
		await act()
		touches += 1
		all += 1
		look_over(i % 6 == 0)
		if failures.size() > before:
			break
		if i % 35 == 34:
			await come_back()
			if failures.size() > before:
				break
	_nodes[number] = root.get_tree().get_node_count()
	print("%s: %s, %.1f s, %d nodes, %d tweens" % [playing, "ok" if failures.size() == before else "FAILED", (Time.get_ticks_msec() - from) / 1000.0, _nodes[number], get_processed_tweens().size()])
	if failures.size() > before:
		print("The last touches:\n  " + "\n  ".join(said))


## A home from a file, with all its days moved so that it was left a day ago.
func lived_in(file: String) -> Dictionary:
	var state := SaveFile.decode(FileAccess.get_file_as_string(file))
	return _moved(state, "", GameClock.time() - Sim.DAY - float(state.last_seen_utc))


func _moved(value: Variant, key: String, by: float) -> Variant:
	if value is Dictionary:
		var out := {}
		for k: String in value:
			out[k] = _moved(value[k], "_utc" if SaveFile._is_time(key) or key == "wonders" else k, by)
		return out
	if value is Array:
		return value.map(func(v: Variant) -> Variant: return _moved(v, "", by))
	return value + by if SaveFile._is_time(key) and (value is float or value is int) and value > 0.0 else value


func fault(what: String) -> void:
	var line := "%s, touch %d: %s" % [playing, touches, what]
	if line not in failures:
		failures.append(line)


func note(what: String) -> void:
	said.append("%d %s   [%s]" % [touches, what, where()])
	if said.size() > 40:
		said.remove_at(0)
	if OS.has_environment("LOG"):
		print(said[-1])


func where() -> String:
	var s := "%s %s at %s %s" % [main.Mode.find_key(main.mode), main.view.shot, main.shore.place if main.shore else sim.state.crab.place, main.walker.tile]
	if main.hud.is_open():
		s += ", open"
	if main.hud.cloth.open:
		s += ", cloth %s" % main.satchel.mode
	if main.hands.busy():
		s += ", holding %s" % main.hands.carrying.id
	if main.person.action != "":
		s += ", " + main.person.action
	return s


# --- What it does ---------------------------------------------------------------------------------------------------


func pick(from: Array) -> Variant:
	return from[rng.randi() % from.size()]


func anywhere() -> Vector2:
	return Vector2(rng.randf_range(2, 388), rng.randf_range(2, 842))


func did(what: String) -> void:
	tried[what] = int(tried.get(what, 0)) + 1


## One thing a hand might do, chosen by chance but leaning towards what leads somewhere.
func act() -> void:
	did(where().get_slice(" at ", 0) + (" at %s" % main.shore.place if main.shore else ""))
	var fields: Array = main.hud.find_children("*", "LineEdit", true, false).filter(func(f: LineEdit) -> bool: return f.is_visible_in_tree() and not f.is_queued_for_deletion())
	var answers := answers_shown()
	if not fields.is_empty() and rng.randf() < 0.3:
		await type(fields[-1])
	elif not answers.is_empty() and rng.randf() < 0.75:
		var b: Button = pick(answers)
		if (b.text == "Start a new home" or b.text.begins_with("Jump ahead a day")) and rng.randf() < 0.8:
			b = pick(answers)
		var at := b.get_global_rect().get_center()
		note("press \"%s\" at %s" % [b.text if b.text != "" else "picture %d" % answers.find(b), at.round()])
		did("button " + (b.text if b.text != "" else "picture").left(24))
		await poke(at)
	elif main.hud._catch.visible and rng.randf() < 0.7:
		await poke_at("the page", Vector2(rng.randf_range(20, 370), rng.randf_range(60, 500)))
	elif main.hud.cloth.open and rng.randf() < 0.8:
		await from_cloth()
	else:
		await outdoors()
	await wait(pick([0.02, 0.1, 0.4, 0.4, 1.0, 1.0, 2.5, 5.0]))


func outdoors() -> void:
	var n := rng.randf()
	if main.mode == main.Mode.PASTIME and rng.randf() < 0.6:
		await in_a_pastime()
	elif n < 0.36:
		await a_thing()
	elif n < 0.44:
		await poke_at("anywhere", anywhere())
	elif n < 0.52 and main.hud.satchel_shown():
		await poke_at("the satchel", main.hud.satchel.get_global_rect().get_center())
	elif n < 0.60:
		var from := anywhere()
		var to := anywhere()
		note("drag %s to %s" % [from.round(), to.round()])
		await drag(from, to)
	elif n < 0.67:
		await two()
	elif n < 0.73:
		await hold()
	elif n < 0.77:
		var at := thing_at_random()
		note("twice, very quickly, %s" % at.round())
		touch(at, true)
		touch(at, false)
		touch(at + Vector2(2, 1), true)
		touch(at + Vector2(2, 1), false)
	elif n < 0.80:
		await second_finger()
	elif n < 0.82:
		var from := anywhere()
		note("drag from %s off the screen" % from.round())
		touch(from, true)
		await process_frame
		slide_to(Vector2(-20, from.y), from)
		await process_frame
		touch(Vector2(-20, from.y), false)
	elif n < 0.90:
		await leading_somewhere()
	elif n < 0.915:
		var hours: float = pick([0.0, 0.0, 0.001, 0.02, 0.5, 3.0, 9.0, 30.0, 200.0])
		note("put away for %s hours" % hours)
		await put_away(hours)
	elif n < 0.925:
		var hours: float = pick([0.0, 0.0, 0.2, 5.0, 24.0, 100.0])
		note("close, and open %s hours later" % hours)
		await reopen(hours)
	elif n < 0.94:
		note("half a minute goes by")
		await wait(30.0)
	elif n < 0.95:
		var by: float = pick([30.0, 90.0, 110.0])
		note("%d seconds of the clock go by at once" % by)
		main.clock.skipped += by
	elif main.mode != main.Mode.WAKING:
		await poke_at("a corner", pick([main.hud.note.middle(), Vector2(90, 90), main.hud.cog.get_global_rect().get_center(), Vector2(90, 40), Vector2(20, 30)]))


func poke(at: Vector2) -> void:
	var was := fingerprint()
	touch(at, true)
	for i in rng.randi_range(1, 4):
		await process_frame
	touch(at, false)
	await process_frame
	await process_frame
	var now := fingerprint()
	_same = _same + 1 if was == now else 0
	if _same > 14:
		fault("%d taps in a row did nothing at all (%s)" % [_same, where()])


func poke_at(what: String, at: Vector2) -> void:
	note("tap %s at %s" % [what, at.round()])
	did("tap " + what.get_slice(" ", 0) if what != "the satchel" else "satchel")
	await poke(at)


## Everything a tap can change that a player would notice. While anything moves by itself this differs anyway.
func fingerprint() -> Array:
	return [main.mode, main.hud.toast_text(), main.hud._sheet, main.hud._page, panel(), main.hud.cloth.open, main.walker.errand, main.person.position.snappedf(0.01), main.person.action, main.crab.happy > 0.0,
		snappedf(main.view.turn, 0.01), main.view.zoom, main.light_override, [main.postcards.page, main.postcards.camera], main.sound.small._last.duplicate(),
		main.travel.busy, main.travel._sweep > 0.0, main._page > 0.0, main.hud._root.get_child_count(), main.hud._page.find_children("*", "Control", true, false).size() if main.hud._page else 0, main.sim.state.hash()]


## Where the things a player would aim at are on the screen, as [name, point].
func things() -> Array:
	var out := []
	var add := func(what: String, at: Vector3) -> void:
		if not main.view.is_position_behind(at):
			var p := on_screen(at)
			if Rect2(5, 5, 380, 834).has_point(p):
				out.append([what, p])
	for i in 2:
		add.call("its eye", main.crab.eye(i))
	add.call("its face", main.crab.face())
	add.call("the person", main.person.global_position + Vector3(0, 0.9, 0))
	if main.nipper.body.visible:
		add.call("Nipper", main.nipper.head())
	var shore: Shore = main.shore
	var group: SmallCrabs = main.crabs.ashore if shore else main.crabs.at_home
	if group and is_instance_valid(group):
		for p in group.pals:
			add.call("a small crab", p.middle())
	if shore:
		add.call("the big crab", main.crab.position + Vector3(0, 6, 0))
		for part: Shore in shore.parts():
			for node: Node3D in part.pickup_nodes:
				if node.visible:
					add.call("something lying about", node.global_position + Vector3(0, 0.15, 0))
			for id: String in part.animals:
				add.call("animal " + id, part.animal_middle(id))
			if Shore.SECRETS.has(part.place):
				add.call("secret " + part.place, part.global_transform * (part.at(part.spot("secret")) + Vector3(0, 0.3, 0)))
		for who: String in shore.people:
			add.call(who, shore.people[who].global_position + Vector3(0, 0.8, 0))
			add.call(who, shore.people[who].global_position + Vector3(0, 0.8, 0))
		for p: Array in main.stories.points(shore):
			add.call("story " + p[0], p[1])
		match shore.place:
			"long_sand": add.call("the listening shell", main.pastimes.named("shell")._mouth())
			"grass_shoulder": add.call("the string", shore.to_global(main.pastimes.named("string")._foot() + Vector3(0, 0.6, 0)))
			"washing_cove": add.call("the plug", shore.to_global(main.pastimes.named("plug").POOL))
		for lying: Variant in [main.crabs.shell, main.crabs.spare, main.tides._find]:
			if is_instance_valid(lying):
				add.call("a shell or a find", lying.global_position)
		if shore.berg:
			add.call("the seal", shore.berg.seal.global_position)
			for find: Node3D in shore.berg.finds:
				if find.visible:
					add.call("something in the ice", find.global_position)
		for i in 6:
			var t := Vector2i(rng.randi_range(0, 15), rng.randi_range(-15 if shore.inland else 0, 15))
			if shore.can_walk(t):
				add.call("the ground", shore.global_transform * shore.at(t))
	elif main.mode in [main.Mode.HOME, main.Mode.WAKING, main.Mode.LOOKING]:
		for uid: int in main.home.things:
			var node: Node3D = main.home.things[uid]
			if is_instance_valid(node) and node.visible:
				add.call(sim.by_uid(uid).get("id", "?"), node.global_position + Vector3(0, 0.25, 0))
		for id: String in main.home.animals:
			add.call("animal " + id, main.home.animal_middle(id))
		if main.home.bartle:
			add.call("Bartle", main.home.bartle.global_position + Vector3(0, 0.7, 0))
		add.call("the beach", main.ashore.beach_middle())
		add.call("the hook", main.ashore.shores.river_mouth.transform * Shore.HOOK)
		if is_instance_valid(main.stories._doorstep):
			add.call("the doorstep", main.home.global_transform * main.stories.step_at())
		for i in 4:
			var level: String = pick(sim.state.home.terraces)
			var r: Rect2i = Content.rect_of(level)
			add.call("the ground", main.home.global_transform * main.home.tile_middle(Vector2i(rng.randi_range(r.position.x, r.end.x - 1), rng.randi_range(r.position.y, r.end.y - 1))))
	if main.mode in [main.Mode.HOME, main.Mode.PROW]:
		for p: String in main.travel.ring():
			add.call("the place " + p, main.travel.spot(p, 6.0))
	return out


func thing_at_random() -> Vector2:
	var all := things()
	return pick(all)[1] if not all.is_empty() else anywhere()


func a_thing() -> void:
	var all := things()
	if all.is_empty():
		await poke_at("nothing much", anywhere())
		return
	# By name first, or the hundred things of a full garden would leave no taps for a small crab.
	var names := {}
	for t: Array in all:
		names[t[0]] = names.get(t[0], []) + [t]
	var chosen: Array = pick(names[pick(names.keys())])
	did("touch " + chosen[0])
	await poke_at(chosen[0], (chosen[1] + Vector2(rng.randf_range(-6, 6), rng.randf_range(-6, 6))).clamp(Vector2(2, 2), Vector2(388, 842)))


## The ways to somewhere else, which a random finger would seldom find: ashore, inland, the front seat, back up.
func leading_somewhere() -> void:
	if main.mode == main.Mode.SHORE:
		var shore: Shore = main.shore
		if not main.hud.is_open() and rng.randf() < 0.5:
			var spots := func() -> Array: return things().filter(func(t: Array) -> bool: return t[0] in ["the listening shell", "the string", "the plug", "story marks"])
			for i in 8:
				if not spots.call().is_empty():
					var spot: Array = spots.call()[0]
					did("off to " + spot[0])
					await poke_at(spot[0], spot[1])
					await wait(rng.randf_range(0.5, 8.0))
					return
				await drag(Vector2(120, 380), Vector2(210, 380))
				await wait(0.3)
		var far := []
		for y in range(-15 if shore.inland else 0, 16):
			for x in 16:
				var t := Vector2i(x, y)
				if shore.can_walk(t) and t.distance_to(main.walker.tile) > 4.0:
					var at := on_screen(shore.global_transform * shore.at(t))
					if not main.view.is_position_behind(shore.global_transform * shore.at(t)) and in_view(at):
						far.append(at)
		if not far.is_empty():
			await poke_at("some way off", pick(far))
	elif main.mode == main.Mode.HOME:
		for i in 10:
			var at := on_screen(main.ashore.beach_middle())
			if main.ashore.can_go() and in_view(at) and touches_beach(at):
				await poke_at("the beach to go ashore", at)
				break
			await drag(Vector2(120, 380), Vector2(200, 380))
			await wait(0.5)
		if rng.randf() < 0.6:  # To see the trip through.
			await wait(9.0)
	elif main.mode == main.Mode.PROW:
		await poke_at("the sky ahead", Vector2(rng.randf_range(100, 290), 300))


## What most of them ask for: long strokes one way, to get further in, or a touch in the middle.
func in_a_pastime() -> void:
	var what: String = main.pastimes.now.id if main.pastimes.now else "nothing"
	did("within " + what)
	if rng.randf() < 0.4:
		await poke_at("the middle of " + what, Vector2(rng.randf_range(80, 310), rng.randf_range(200, 640)))
		return
	var way: float = pick([-300.0, -300.0, 300.0])
	if what == "string":
		way = -way
	var from := Vector2(rng.randf_range(120, 270), 420.0 - way / 2.0)
	var times := rng.randi_range(1, 10)
	note("%d long strokes by %d in %s" % [times, way, what])
	for i in times:
		await drag(from, from + Vector2(0, way))


func two() -> void:
	var middle := Vector2(rng.randf_range(100, 290), rng.randf_range(200, 640))
	var a := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(30, 150)
	var b := a
	var by := Vector2.ZERO
	var what: String = pick(["pinch", "pinch", "twist", "slide"])
	match what:
		"pinch": b = a * rng.randf_range(0.15, 5.0)
		"twist": b = a.rotated(rng.randf_range(-3, 3))
		"slide": by = Vector2(rng.randf_range(-200, 200), rng.randf_range(-200, 200))
	note("%s about %s, %s to %s, by %s" % [what, middle.round(), a.round(), b.round(), by.round()])
	did(what)
	await two_fingers(middle + a, middle - a, middle + b + by, middle - b + by)


## Rests a finger on something, and carries off whatever comes loose.
func hold() -> void:
	var at := thing_at_random()
	var to := anywhere() if rng.randf() < 0.75 else main.hud.satchel.get_global_rect().get_center() as Vector2
	note("hold %s, then carry to %s" % [at.round(), to.round()])
	touch(at, true)
	await wait(rng.randf_range(0.2, 1.2))
	if main.hands.busy():
		did("lifted " + str(main.hands.carrying.id))
	await carry_on(at, to)


func carry_on(from: Vector2, to: Vector2) -> void:
	for i in 6:
		slide_to(from.lerp(to, (i + 1) / 6.0), from.lerp(to, i / 6.0))
		await process_frame
	if rng.randf() < 0.5:
		await wait(rng.randf_range(0.0, 0.8))
	if rng.randf() < 0.08:
		note("...the phone is put away with it in the hand")
		await put_away(pick([0.0, 0.0, 1.0, 30.0]))
	touch(to, false)
	await process_frame


func second_finger() -> void:
	var a := thing_at_random()
	var b := thing_at_random()
	var last: int = rng.randi() % 2
	note("a finger at %s, another at %s, finger %d up first" % [a.round(), b.round(), 1 - last])
	touch(a, true, 0)
	await wait(pick([0.0, 0.1, 0.5]))
	touch(b, true, 1)
	await wait(pick([0.0, 0.1, 0.5]))
	touch(a if last == 1 else b, false, 1 - last)
	await wait(pick([0.0, 0.1, 0.5]))
	touch(b if last == 1 else a, false, last)


## Something off the cloth: a page or a thing tapped, a thing pulled up and carried anywhere, or the cloth slid along.
func from_cloth() -> void:
	var cloth: Cloth = main.hud.cloth
	var n := rng.randf()
	if n < 0.18 and not cloth.pages.is_empty():
		var i := rng.randi() % cloth.pages.size()
		did("page " + cloth.pages[i].id)
		await poke_at("the page " + cloth.pages[i].id, cloth.middle_of_page(i))
	elif n < 0.28 or cloth.things.is_empty():
		await poke_at("above the cloth", Vector2(rng.randf_range(20, 370), rng.randf_range(100, 500)))
	else:
		var i := rng.randi() % cloth.things.size()
		cloth.slide = clampf((i - 1) * Cloth.each(), 0.0, cloth.widest())  # Sliding there by finger takes most of the time and finds nothing.
		cloth.glide = 0.0
		var thing: Dictionary = cloth.things[i]
		var at := cloth.middle_of(i)
		if n < 0.55 or main.satchel.mode != "" and n < 0.85:
			did("cloth %s" % thing.kind)
			await poke_at("the %s %s on the cloth" % [thing.kind, thing.id], at)
			return
		var to: Vector2 = thing_at_random() if rng.randf() < 0.6 else anywhere()
		note("pull up the %s %s and carry it to %s" % [thing.kind, thing.id, to.round()])
		touch(at, true)
		await process_frame
		for step in 5:
			slide_to(at - Vector2(0, 10.0 * (step + 1)), at - Vector2(0, 10.0 * step))
			await process_frame
		did(("carried " if main.hands.busy() else "refused ") + thing.kind)
		await carry_on(at - Vector2(0, 50), to)


func type(field: LineEdit) -> void:
	var name_: String = pick(NAMES)
	note("type \"%s\"" % name_)
	did("typed")
	await poke(field.get_global_rect().get_center())
	if not is_instance_valid(field) or field.is_queued_for_deletion():
		return
	for i in name_.length():
		var e := InputEventKey.new()
		e.unicode = name_.unicode_at(i)
		e.pressed = true
		Input.parse_input_event(e)
	Input.flush_buffered_events()
	await process_frame
	if rng.randf() < 0.5:
		var e := InputEventKey.new()
		e.keycode = KEY_ENTER
		e.pressed = true
		Input.parse_input_event(e)
		Input.flush_buffered_events()


## As close_and_open does, and nothing may be lost by it.
func reopen(hours: float) -> void:
	main.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	await start_game(main.clock.skipped + hours * 3600.0)


## The game itself closed and started afresh, with nothing left of the one before but the save.
func start_game(skipped := 0.0) -> void:
	for id: int in [0, 1]:
		touch(Vector2(195, 5), false, id)
	if is_instance_valid(main):
		var kept: Dictionary = main.save_file.read()
		if not kept.is_empty():  # The clock is moved on by what is saved, as the test menu does it.
			kept.test_skip_seconds = skipped
			main.save_file.write(kept)
		if main.get_parent():
			root.remove_child(main)
		main.queue_free()
	Paper.text = 1.0
	main = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new(path)
	root.add_child(main)
	sim = main.sim
	await until(func() -> bool: return main.mode in [main.Mode.HOME, main.Mode.WAKING], "the game opens")
	await wait(rng.randf_range(0.0, 3.0))


## What can be pressed: only what is on top, if one page lies over the rest.
func answers_shown() -> Array[Button]:
	var top: Node = main.hud
	for c: Node in main.hud._root.get_children():
		if (c == main.hud._sheet or is_page(c)) and c.visible and not c.is_queued_for_deletion():
			top = c
	return buttons(top)


func is_page(c: Node) -> bool:
	return c is Credits or c is CrabBook or c is CardPage


func panel() -> String:
	return on_panel() if main.hud._sheet else ""


# --- What it watches for --------------------------------------------------------------------------------------------


func look_over(closely: bool) -> void:
	for line in ear.all():
		fault(line)
	if main.mode == main.Mode.LOADING:
		return
	if main.sim != sim:
		sim = main.sim
	var person: Node3D = main.person
	var hud: Hud = main.hud
	if (main.shore != null) != (main.mode == main.Mode.SHORE) and not main.mode in [main.Mode.MOVING, main.Mode.PASTIME]:
		fault("the player is %s but the game is at %s" % ["ashore" if main.shore else "at home", where()])
	if main.travel.seated != (main.mode == main.Mode.PROW) and main.mode != main.Mode.MOVING:
		fault("seated is %s but the game is at %s" % [main.travel.seated, where()])
	if not person.is_visible_in_tree() and main.stories.inside < 0 and person not in main.close._left_out:  # Work up close is seen with their own eyes.
		fault("the person can't be seen (%s)" % where())
	if hud.is_open() and hud.cloth.open:
		fault("a page and the satchel are open at once: %s" % panel())
	if hud._sheet and hud._page and is_instance_valid(hud._page) and hud._page.visible and not hud._page.is_queued_for_deletion():
		fault("words lie over a page: %s" % panel())
	if hud._catch.visible and hud._sheet == null:
		fault("touches are caught by a sheet that is not there")
	if hud._sheet and panel() == "" and buttons(hud._sheet).is_empty():
		fault("an empty sheet is open")
	var craft: Node = main.furniture.sets.craft  # The wheel and the bench clear the screen the same way.
	if hud.framing != (main.postcards.framing or craft.potting != null or craft.making != null or craft.picking != null or craft.cleaning != null or craft.flowers.page != null or main.furniture.sets.yard.page != null):
		fault("words wait for a postcard that is not there")
	var eye: Vector3 = main.view.global_position
	var ground: float = main.island.height(eye.x, eye.z)
	if eye.y < ground - 0.2:
		fault("the view is %.1f m under the ground (%s)" % [ground - eye.y, where()])
	var elsewhere: bool = main.pastimes.now and main.pastimes.now.id in ["shell", "string", "plug", "chamber"]  # Their insides lie far from any beach.
	if eye.distance_to(person.global_position) > 90.0 and not elsewhere:
		fault("the view is %d m from the person (%s)" % [eye.distance_to(person.global_position), where()])
	if person.global_position.y < -0.6 and main.mode != main.Mode.MOVING:
		fault("the person is under the sea at %s (%s)" % [person.global_position, where()])
	if main.mode == main.Mode.HOME and main.stories.inside < 0 and not main.walker.is_walking() and person.action == "" and main.walker._hop.is_empty():
		var off: float = person.position.distance_to(main.home.tile_middle(main.walker.tile))
		var up: float = absf(person.position.y - main.home.tile_middle(main.walker.tile).y)
		if off > 1.6 or up > 0.2:
			fault("the person hangs %.1f m from where they stand, %.1f m of it up or down (%s)" % [off, up, where()])
	if not closely:
		return
	var small_print: bool = hud._root.get_children().any(func(c: Node) -> bool: return c is Credits)  # Licences have their own ways.
	for l: Control in [] if small_print else hud.find_children("*", "Label", true, false) + hud.find_children("*", "Button", true, false):
		if l.is_visible_in_tree() and not l.is_queued_for_deletion():
			words_are_whole(l.text)
	for t: Dictionary in hud.cloth.things + hud.cloth.pages:
		words_are_whole(t.name + " " + t.get("under", ""))
	words_are_whole(hud.goal_text())
	words_are_whole(hud.toast_text())
	for line in odd():
		fault(line)
	nothing_lost()


func words_are_whole(text: String) -> void:
	for typed: String in NAMES:  # What the player called something is theirs.
		text = text.replace(typed.left(16), "")
	for left: String in ["%s", "%d", "{", "}", "<null>", "null ", "\u2014"]:
		if text.contains(left):
			fault("words are left unfinished: \"%s\"" % text)
			return


## Nothing a player has made, found or been told is ever taken away.
func nothing_lost() -> void:
	var s: Dictionary = sim.state
	var id := "%s %d" % [s.save_id, main.homes]  # An older copy opened from Settings has less, and should.
	if _most.get("id") != id:
		_most = {"id": id}
	var out: Array = Rooms.items(sim)  # The garden and every room, wherever the player is.
	if main.build.on:  # Undo there takes back what was drawn, and hands back what went into it.
		_most.erase("squares")
	var have: Array = (out.filter(func(i: Dictionary) -> bool: return not Groundwork.is_drawn(i)) + s.bag.stored_items + out.reduce(func(on: Array, i: Dictionary) -> Array: return on + Shelf.pots(i).values().map(func(p: Dictionary) -> Dictionary: return p if p.has("id") else p.thing), [])).map(func(i: Dictionary) -> String: return i.id).filter(func(id: String) -> bool: return not id.begins_with("shell_") and id != Bond.SHELL and not Sites.is_site(id))  # A small crab moves into those, a present is opened, and something only begun comes back as what went into it.
	var now := {"things": have.size(), "squares": out.filter(Groundwork.is_drawn).size(), "plants": Rooms.plants(sim).size() + s.bag.get("potted", []).size(), "secrets": s.secrets.size(), "choices": s.choices.size(), "terraces": Rooms.garden(sim).terraces.size(),
		"small crabs": sim.crabs.data.mine.size(), "recipes": s.kitchen.recipes_utc.size(), "tides": s.tides.seen_utc.size(), "wonders": s.wonders.size(), "animals": s.creatures.size(),
		"keepsakes": s.bag.keepsakes.size() + out.reduce(func(n: int, i: Dictionary) -> int: return n + Shelf.shows(i).size() + int(i.get("holds") != null and i.holds.kind == "keepsake"), 0)
			+ s.bag.stored_items.reduce(func(n: int, i: Dictionary) -> int: return n + (i.shows.size() if i.has("shows") else 0), 0)}
	for what: String in now:
		if now[what] < int(_most.get(what, 0)):
			fault("there were %d %s and now there are %d%s" % [_most[what], what, now[what], ", without %s" % str(gone(_things, have)) if what == "things" else ""])
		_most[what] = now[what]
	_things = have


func gone(before: Array, now: Array) -> Array:
	var left := before.duplicate()
	for id: String in now:
		left.erase(id)
	return left


# --- Whether anyone could get home from here ------------------------------------------------------------------------


func is_back() -> bool:
	return main.mode == main.Mode.HOME and main.shore == null and not main.hud.is_open() and not main.hud.cloth.open and not main.hands.busy() and not main.postcards.is_open() \
			and not main.travel.seated and main.person.visible and main._page < 0.05 and main.view.shot in ["home", "close"] + InsideView.SHOTS and answers_shown().is_empty()


## By visible buttons and ordinary touches alone, as anybody who has had enough would.
func come_back() -> void:
	for id: int in [0, 1]:
		touch(Vector2(195, 5), false, id)
	note("now to get back to the garden")
	var from: float = main.time()
	var steps := PackedStringArray()
	var pressed := {}
	while not is_back():
		if main.time() - from > HOME_IN + 40.0 * float(main._whale_t >= 0.0):
			fault("no way back to the garden in %d seconds: %s, panel \"%s\", buttons %s, tried %s" % [HOME_IN, where(), panel(), answers_shown().map(func(b: Button) -> String: return b.text), ", ".join(steps.slice(-12))])
			return
		var step := ""
		var answers := answers_shown().filter(func(b: Button) -> bool: return Rect2(0, 0, 390, 844).has_point(b.get_global_rect().get_center()))
		if not answers.is_empty():
			var best: Button
			for want: String in ["Back", "Close", "Done", "Keep this home", "Come out", "Decide another day", "You choose", "Not now", "Now"]:
				for b: Button in answers:
					if best == null and b.text == want and int(pressed.get(want, 0)) < 5:
						best = b
			if best == null and main.hud._outside.is_valid() and main.hud._sheet:
				step = "beside the sheet"
				await tap_at(Vector2(195, maxf(30.0, main.hud._sheet.position.y - 60.0)))
			else:
				if best == null:
					best = answers[-1]
				step = best.text
				pressed[step] = int(pressed.get(step, 0)) + 1
				await tap_at(best.get_global_rect().get_center())
		elif main.hud._catch.visible:
			step = "the talk"
			await tap_at(Vector2(195, 300))
		elif main.hud.cloth.open:
			step = "above the cloth"
			await tap_at(Vector2(195, 250))
		else:
			match main.mode:
				main.Mode.LOOKING:
					step = "the crab, to go home"
					await tap_at(Vector2(195, 420))
				main.Mode.PROW:
					if main.quiet.resting():
						step = "a touch to wake"
						await tap_at(Vector2(195, 420))
						await wait(1.5)
					step = "pinch out"
					await two_fingers(Vector2(80, 420), Vector2(310, 420), Vector2(180, 420), Vector2(210, 420))
				main.Mode.SHORE:
					step = await towards_crab()
				main.Mode.WAKING:
					step = "the seedling"
					var seedling := func() -> Vector2: return on_screen(main.home.things[int(sim.state.home.plants[0].uid)].global_position + Vector3(0, 0.3, 0))
					if main._woken:
						await bring(seedling)
					await tap_at(seedling.call().clamp(Vector2(5, 5), Vector2(385, 839)))
				main.Mode.PASTIME:
					step = "the button that ends it"
					await tap_at(main.pastimes._button.get_global_rect().get_center())
				main.Mode.HOME:
					if main.hud.is_open():
						step = "the home as it was"  # It says to touch it to come back.
						await tap_at(Vector2(195, 420))
					elif main.quiet.resting():
						step = "a touch to wake"
						await tap_at(Vector2(195, 420))
					elif main.rooms.on():
						step = "the way out of the room"
						await two_fingers(Vector2(80, 420), Vector2(310, 420), Vector2(180, 420), Vector2(210, 420))
					elif not main.person.visible:
						step = "the garden, to come out"
						await tap_at(Vector2(195, 420))
		if step != "" and (steps.is_empty() or steps[-1] != step):
			steps.append(step)
		await wait(0.7)
	did("got back")


## Whatever of the big crab shows, or a look round for it.
func towards_crab() -> String:
	if main.crabs.busy():
		await tap_at(Vector2(195, 300))
		return "a small crab, to hurry it"
	for y in range(130, 700, 30):
		for x in range(20, 380, 30):
			if touches_crab(Vector2(x, y)) and not main.hud.cog_has(Vector2(x, y)) and not main.hud.goal_has(Vector2(x, y)) and not main.hud.dial_has(Vector2(x, y)):
				await tap_at(Vector2(x, y))
				return "the big crab"
	if _looks % 8 == 7:  # Nothing but rock, so back the way they came: the furthest ground in sight on the crab's side.
		var best := Vector2.INF
		var least := INF
		for y in range(130, 700, 30):
			for x in range(20, 380, 30):
				var at := Vector2(x, y)
				var tile: Variant = main.ashore._tile_under(main.view.project_ray_origin(at), main.view.project_ray_normal(at))[0]
				if tile != null:
					var far: float = main.shore.to_global(Vector3(tile.x - 7.5, 0, tile.y - 7.5)).distance_to(main.crab.position)
					if far < least:
						least = far
						best = at
		if best != Vector2.INF:
			await tap_at(best)
			_looks += 1
			await wait(2.0)
			return "the ground, to walk back"
	if _looks % 6 == 5:  # As anyone would who sees only sand: further out, and up from the ground.
		await two_fingers(Vector2(80, 420), Vector2(310, 420), Vector2(180, 420), Vector2(210, 420))
		await drag(Vector2(195, 600), Vector2(195, 420))
	else:
		await drag(Vector2(120, 380), Vector2(210, 380))
	_looks += 1
	return "look round"
