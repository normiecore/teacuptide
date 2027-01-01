extends "res://tests/faults.gd"
## What an iPhone sends that no other machine does, copied from the engine's iPhone code (drivers/apple_embedded).
##   scripts/test.py faults_iphone


## A finger as an iPhone reports it: after half a second on the screen without a jump of more than 10 points, the engine
## sends a second press for the same finger, marked as a long one, in place of that moment's movement.
func iphone_drag(from: Vector2, to: Vector2, seconds: float) -> void:
	var frames := int(seconds * 160.0)
	var pace := Engine.time_scale
	Engine.time_scale = 1.0  # Or a finger that is passing has rested long enough to lift something.
	touch(from, true)
	for i in frames:
		await process_frame
		if i == 80:
			long_press(from.lerp(to, (i + 1.0) / frames))
		else:
			slide_to(from.lerp(to, (i + 1.0) / frames), from.lerp(to, float(i) / frames))
	touch(to, false)
	Engine.time_scale = pace
	await process_frame


func long_press(at: Vector2) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 5
	e.position = root.get_final_transform() * at
	e.pressed = true
	e.long_press = true
	Input.parse_input_event(e)
	Input.flush_buffered_events()


## The phone takes the finger away, as it does when a call comes in or Control Centre is pulled down. Where it was is not said.
func cancel_touch(finger := 0) -> void:
	var e := InputEventScreenTouch.new()
	e.index = finger + 5
	e.position = Vector2(-1, -1)
	e.canceled = true
	Input.parse_input_event(e)
	Input.flush_buffered_events()


## A few evenings in, with one bench standing in the garden and nobody waiting to say anything.
func garden() -> Dictionary:
	var state := Homes.early()
	state.home.items = [{"id": "bench", "from_place": "long_sand", "skin": null, "uid": 90, "tile": [2, 4], "turn": 0,
		"placed_utc": state.created_utc, "placed_at": "long_sand", "memory": null}]
	state.home.plants = []
	state.home.next_uid = 91
	state.steps_seen.append_array(["nipper", "packed"])
	return state


## Half a second into a slow turn of the view, the game took the finger for a new touch. Let go soon after, it counted as a
## tap, and the player walked off; kept still, it lifted whatever was under it.
func case_turning_the_view_slowly_is_not_a_tap() -> void:
	await open_home(garden())
	main.ideas_on = false
	for at: Vector2 in [Vector2(120, 430), Vector2(60, 520), Vector2(150, 600)]:
		main.hud.hush()
		var tile: Vector2i = main.walker.tile
		var turned: float = main.view.turn
		await iphone_drag(at, at + Vector2(130, 0), 0.55)
		check(main.view.turn != turned, "the view turns")
		check(main.hud.toast_text() == "" and main.walker.tile == tile and main.mode == main.Mode.HOME and not main.hud.is_open(),
			"nothing is touched at %s (says \"%s\", mode %d, the player goes from %s to %s)" % [at + Vector2(130, 0), main.hud.toast_text(), main.mode, tile, main.walker.tile])
		await wait(2.0)
	await recentre()
	touch(Vector2(20, 420), true)
	for i in 100:
		var to: Vector2 = on_screen(main.home.things[90].global_position + Vector3(0, 0.25, 0))
		await process_frame
		if i == 80:
			long_press(to)
		else:
			slide_to(Vector2(20, 420).lerp(to, minf(1.0, (i + 1) / 78.0)), Vector2(20, 420).lerp(to, minf(1.0, i / 78.0)))
	await wait(1.0)
	check(not main.hands.busy(), "nothing is lifted by a finger that was turning the view")
	touch(Vector2(200, 420), false)


## The same second press began the slide along the satchel's cloth anew, so letting go chose what was under the finger.
func case_sliding_the_cloth_slowly_chooses_nothing() -> void:
	await open_home(Homes.full(sim.content))
	main.satchel.open()
	await wait(1.0)
	var cloth: Cloth = main.hud.cloth
	var at := Vector2(300, cloth.middle_of(0).y)
	await iphone_drag(at, at - Vector2(140, 0), 0.52)
	check(cloth.open and main.hud.toast_text() == "" and not main.hud.is_open(), "sliding along the cloth chooses nothing (says \"%s\")" % main.hud.toast_text())
	main.hud.close()


## A finger the phone took away counted as a tap in the corner of the screen.
func case_a_finger_taken_away_is_not_a_tap() -> void:
	await open_home(Homes.early())
	while main.hud.is_open():  # Nipper introduces himself in homes as old as this.
		main.hud.close()
		await wait(0.5)
	main.hud.hush()
	touch(Vector2(200, 60), true)
	await process_frame
	cancel_touch()
	await wait(0.2)
	check(main.hud.toast_text() == "" and not main.walker.is_walking() and main.mode == main.Mode.HOME, "nothing happens (says \"%s\", mode %d)" % [main.hud.toast_text(), main.mode])


func type(text: String) -> void:
	for i in text.length():
		var e := InputEventKey.new()
		e.unicode = text.unicode_at(i)
		e.pressed = true
		Input.parse_input_event(e)
	Input.flush_buffered_events()
	await process_frame
	await process_frame


## The sheet with the crab's name on it is low on the screen, and the phone's keyboard came up over the whole of it. With a
## letter typed there is one more line in it, and the last answer slid off the bottom.
func case_a_name_can_be_seen_while_it_is_typed() -> void:
	await open_home(garden())
	var keys := [0.0]
	if "keyboard" in main.hud:
		main.hud.keyboard = func() -> float: return keys[0]
	for size: float in Paper.SIZES:
		main._on_settings("text")
		var keep: String = "Keep " + sim.state.crab.name
		main.ask_name(func() -> void: pass)
		await wait(0.5)
		var field: LineEdit = main.hud._sheet.find_children("*", "LineEdit", true, false)[0]
		await tap_at(field.get_global_rect().get_center())
		await type("Pip")
		await wait(0.3)
		check(button(keep).get_global_rect().end.y <= 834.0, "every answer is on the screen with words at %.2f (down to %.0f)" % [Paper.text, button(keep).get_global_rect().end.y])
		keys[0] = 336.0  # On an iPhone 14, with the row of suggestions.
		await wait(1.0)
		var top: float = main.hud._sheet.get_global_rect().position.y
		check(field.get_global_rect().end.y < 844.0 - 336.0, "the name is above the keyboard (down to %.0f)" % field.get_global_rect().end.y)
		check(button(keep).get_global_rect().end.y < 844.0 - 336.0 and top > 8.0, "and so is the rest of the sheet, all of it on the screen (from %.0f)" % top)
		keys[0] = 0.0
		await press("Use this name")
		check(sim.state.crab.name == "Pip" and not main.hud.is_open(), "the name is kept")
		sim.state.crab.name = "Biscuit"


## In Low Power Mode every iPhone without a 120 Hz screen gives 30 frames a second. The game took that for a phone that
## can't keep up, and from then on, plugged in or not, drew everything as unsharp as it goes.
func case_low_power_mode_does_not_blur_the_picture() -> void:
	await open_home(garden())
	var says := {"e": "phone", "heat": 0, "saving": true, "battery": 0.2, "charging": false, "model": "iPhone12,1", "system": "26.1"}
	main.gauge._on_apple(says)
	main.look.rate = func() -> float: return 30.0
	await wait(25.0)
	check(main.look.sharpness() == Look.SHARPNESS[0], "the picture stays sharp (%.2f)" % main.look.sharpness())
	says.saving = false
	main.gauge._on_apple(says)
	await wait(25.0)
	check(main.look.sharpness() < Look.SHARPNESS[0], "but a phone that really is slow gets less to draw")
	main.gauge.phone = {}
	main.look.rate = Engine.get_frames_per_second
	main.look._sharp = 0


## How the garden stood was written down every week for ever, though nothing shows it yet. After three years it was most of
## a save of a megabyte, which is written every other second.
func case_three_years_do_not_swell_the_save() -> void:
	var old := Sim.new(sim.content, 3)
	old.resume(Homes.full(sim.content), GameClock.time())
	var first: float = old.state.home_snapshots[0].t
	var small := SaveFile.encode(old.state).length()
	for week in range(1, 157):
		old.resume(old.state, GameClock.time() + week * 7.1 * Homes.DAY)
	var shots: Array = old.state.home_snapshots
	check(SaveFile.encode(old.state).length() < small * 3, "the save grows from %d to %d letters" % [small, SaveFile.encode(old.state).length()])
	check(shots[0].t == first and shots[-1].t == old.state.last_seen_utc, "the first and the last are still there")
	var gaps := range(1, shots.size()).map(func(i: int) -> float: return shots[i].t - shots[i - 1].t)
	check(shots.size() >= 6 and gaps.min() > 0.0 and gaps.max() < 0.35 * (shots[-1].t - shots[0].t), "and those between are spread over the years: %s" % [gaps.map(func(g: float) -> int: return int(g / Homes.DAY))])


## How long a frame lasts in which the home is saved while the game goes on, and one without, in milliseconds. The middle
## one of nine, because this computer is often busy with something else.
func usual_frames() -> Array:
	var took := [[], []]
	for i in 18:
		main._save_in = 0.0
		main._tick_in = 9.0
		sim.dirty = i % 2 == 0
		var from := Time.get_ticks_usec()
		main._process(0.001)
		took[i % 2].append((Time.get_ticks_usec() - from) / 1000.0)
		main.save_file.kept()  # Which waits for it to be written.
	return took.map(func(all: Array) -> float:
		all.sort()
		return all[4])


## Every other second while anything is going on, the picture stood still until the whole home was written, read back and
## checked: a frame or two at three months, and a tenth of a second and more after some years.
func case_saving_does_not_hold_up_the_picture() -> void:
	var state := Homes.full(sim.content)
	var one: Dictionary = state.crabs.mine[0]
	for i in 600:  # One brought home on most evenings, for two years.
		state.crabs.mine.append(one.merged({"uid": int(state.crabs.next_uid) + i, "out": false}, true))
	state.crabs.next_uid += 600
	await open_home(state)
	var from := Time.get_ticks_usec()
	main.save()
	var whole := (Time.get_ticks_usec() - from) / 1000.0
	var frames := usual_frames()
	check(frames[0] - frames[1] < whole * 0.4, "a save takes %.1f ms, and makes a frame of %.1f last %.1f" % [whole, frames[1], frames[0]])
	sim.state.bag.materials.stone = 77
	sim.dirty = true
	await until(func() -> bool: return not sim.dirty, "it is saved by itself")
	check(int(main.save_file.read().bag.materials.stone) == 77, "and is on the phone")
	# What can't be written is not forgotten.
	DirAccess.make_dir_absolute(path + ".new")
	sim.state.bag.materials.stone = 78
	sim.dirty = true
	await wait(3.0)
	check(main.keeper._failed > 0, "the game knows that it was not saved")
	DirAccess.remove_absolute(path + ".new")
	await wait(4.0)
	check(not sim.dirty and int(main.save_file.read().bag.materials.stone) == 78, "and saves it as soon as it can")


## There are only so many names to choose from for small crabs. Once each was somebody's, none was offered, and a touch on "You
## choose" did nothing.
func case_every_small_crab_can_be_named() -> void:
	var state := Homes.full(sim.content)
	var names: Array = sim.crabs.more_names + sim.crabs.called.values().reduce(func(a: Array, b: Array) -> Array: return a + b, [])
	while state.crabs.mine.size() <= names.size():
		state.crabs.mine.append(state.crabs.mine[0].duplicate(true).merged({"uid": 5000 + state.crabs.mine.size(), "out": false}, true))
	for i in names.size():
		state.crabs.mine[i].name = names[i]
	await open_home(state)
	var last: Dictionary = sim.crabs.data.mine[-1]
	main.crabs.open_book("mine")
	main.crabs.book.show_crab(int(last.uid))
	await press("Change its name")
	await press("You choose")
	check(last.name in names and not main.hud._sheet, "it has a name (\"%s\")" % last.name)
	main.crabs.close_book()


## The page of those living with you made a row and a painting for every one of them at once. With a crab brought home most
## evenings it took seconds to open after a year or two, and the painting grew past what an iPhone can hold.
func case_the_book_opens_with_hundreds_of_crabs() -> void:
	var state := Homes.full(sim.content)
	var few: Array = state.crabs.mine.duplicate()
	for i in 700:
		state.crabs.mine.append(few[i % few.size()].merged({"uid": int(state.crabs.next_uid) + i, "out": false}, true))
	state.crabs.next_uid += 700
	await open_home(state)
	sim.crabs.rules = sim.crabs.rules.merged({"live_at_home_max": 999}, true)  # Or there is a button to choose who stays, too.
	main.crabs.open_book("mine")
	await wait(0.3)
	var book: CrabBook = main.crabs.book
	var rows: VBoxContainer = book.find_children("*", "ScrollContainer", true, false)[0].get_child(0)
	check(rows.get_child_count() < 100, "only the first are listed at once (%d)" % rows.get_child_count())
	for view: SubViewport in book._views:
		check(view.size.y <= 8192, "the painting is no more than a phone can hold (%s)" % view.size)
	await drag(Vector2(150, 700), Vector2(150, 150))
	for i in 40:
		(rows.get_parent() as ScrollContainer).scroll_vertical = 99999
		await process_frame
	check(rows.get_child_count() == 1 + sim.crabs.data.mine.size(), "all of them are there for whoever goes on (%d of %d)" % [rows.get_child_count() - 1, sim.crabs.data.mine.size()])
	main.crabs.close_book()


## In a garden with something on every tile, each small crab with no room to stand looked over the whole of it in every
## frame. That took longer than all the rest together, and an iPhone could not keep up 60 frames a second.
func case_a_full_garden_does_not_slow_the_game() -> void:
	await open_home(Homes.undrawn(Homes.full(sim.content, 7, Shell.FIRST.keys().filter(func(id: String) -> bool: return id not in Grown.GROUND))))
	await wait(1.0)
	var group: SmallCrabs = main.crabs.at_home
	var asked := [0]
	var full := [true]  # The last few free squares count as taken, or five crabs find room on them.
	group._open = func(tile: Vector2i) -> bool:
		asked[0] += 1
		return not full[0] and main.open_at_home(tile)
	var crowded := func() -> int: return group.pals.filter(func(p: SmallCrabs.Pal) -> bool: return p.perch.is_empty() and p.hop.is_empty() and (full[0] or not main.open_at_home(p.tile))).size()
	check(crowded.call() > 0, "somebody has nowhere to stand")
	for i in 160:
		await process_frame
	check(asked[0] < 160 * 40, "they look at %d tiles a frame" % (asked[0] / 160))
	for item: Dictionary in sim.state.home.items.duplicate():
		if sim.state.home.items.size() > 8 and item.id != "pot":
			sim.put_away(item)
	full[0] = false
	main.home.refresh()
	await wait(4.0)
	check(crowded.call() == 0, "once there is room, they take it")


## The rules, counting how often everything in the garden is gone through for what stands on one square. Counted and not
## timed, because a machine that is busy with other tests says nothing about time.
class Counting extends Sim:
	var searches := 0

	func item_at(tile: Vector2i, ground := false) -> Dictionary:
		searches += 1
		return super(tile, ground)

	func plant_at(tile: Vector2i) -> Dictionary:
		searches += 1
		return super(tile)


## Once a second every plant looked twice through everything in the garden for a pot under it. With eighty things standing
## that was the better part of a frame on an iPhone.
func case_looking_after_a_full_garden_takes_no_time() -> void:
	var state := Homes.full(sim.content)
	await open_home(state)
	var plants: Array = sim.state.home.plants
	for i in 30:  # As many as grow in the garden of somebody who likes plants.
		plants.append(plants[i % 6].merged({"uid": 5000 + i}, true))
	main.home.refresh()
	var counting := Counting.new(sim.content, 7)
	counting.state = sim.state
	main.home.sim = counting
	main.home.refresh()
	main.home.sim = sim
	check(counting.searches < 10, "looking after %d plants goes through the whole garden %d times" % [plants.size(), counting.searches])
	plants.resize(plants.size() - 30)
	var pot: Dictionary = sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "pot")[0]
	var plant: Dictionary = plants[0]
	var low: float = main.home.rest_of(plant).origin.y
	var stood: Array = plant.tile
	plant.tile = pot.tile.duplicate()
	var bare: Vector3 = main.home.thing_middle(plant.id, Sim.tile_of(plant), 0, true)
	check(is_equal_approx(main.home.rest_of(plant).origin.y, bare.y + 0.36) and low <= bare.y + 0.36, "a plant in a pot stands higher")
	plant.tile = stood
	main.home.refresh()


## Nipper waits for a quiet moment to say hello. Whoever looked in a few times and was busy each time got every hello
## since, one after the other, the next time they stood still.
func case_nipper_says_hello_once() -> void:
	await open_home(garden())
	main.nipper._queue.clear()
	main.nipper._small_news.clear()
	for i in 4:
		main.satchel.open()
		await wait(1.0)
		await put_away(30.0)  # After a few hours he only waves.
		main._tick_in = 0.0
		for j in 2:  # The satchel was still open, and behind it the world moves in every other frame.
			await process_frame
		main.satchel.open()
		await wait(1.0)
	var hellos: Array = (main.nipper._queue + main.nipper._small_news).filter(func(l: String) -> bool: return l == main.nipper._greeting)
	check(hellos.size() == 1, "he has one hello to say, not %d: %s" % [hellos.size(), hellos])
	main.hud.close()
	await wait(3.0)
	check(main.hud.toast_text() == main.nipper._fill(main.nipper._greeting, {}), "and says it (\"%s\")" % main.hud.toast_text())
