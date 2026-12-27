extends "res://tests/home_base.gd"
## The tune of a home, by touch: it is picked out on the marimba, changed and taken back, hummed by whoever lives there, and
## played by the music box. Then how often it is heard, and when it isn't.
## godot --headless --path game --fixed-fps 160 -s res://tests/tune_test.gd

const TUNE := [2, -1, 4, 5, 4, -1, 1, -1]

var tunes: TunePlay
var hums := []  ## Every sound of a humming throat that was asked for.


func play() -> void:
	tunes = main.tunes
	main.sound.small.started.connect(func(what: String, _f: String, _p: float, _db: float) -> void: _note(what))
	rules()
	await picked_out()
	await hummed()
	how_often()
	await not_now()
	await music_box()


func _note(what: String) -> void:
	if what.begins_with("hum_"):
		hums.append(what)


func rules() -> void:
	check(HomeTune.count(HomeTune.notes(sim)) == 0, "a home begins without a tune")
	for throat: String in HomeTune.THROATS.values():
		for bar in HomeTune.BARS:
			for long in [1, 3]:
				var hum := HomeTune.hum(throat, bar, long)
				check(main.sound.has(hum[0]), "there is a sound for %s" % hum[0])
				check(hum[1] > 0.7 and hum[1] < 1.51, "%s isn't stretched far (%.2f)" % [hum[0], hum[1]])
	check(HomeTune.sung(TUNE) == [[0, 2, 2], [2, 4, 1], [3, 5, 1], [4, 4, 2], [6, 1, 2]], "a step without a note lets the last one ring: %s" % [HomeTune.sung(TUNE)])
	check(HomeTune.sung([-1, -1, 3, -1, -1, -1, -1, 0]) == [[0, 3, 5], [5, 0, 1]], "a silence at the start is left out")
	check(HomeTune.part(TUNE, "first") == [2, -1, 4, 5] and HomeTune.part([1, -1, -1, -1, 2, -1, -1, -1], "first").size() == 8, "a short tune is hummed whole")
	for wrong: Variant in [null, "la", [1, 2], [9, 1, 1, 1, 1, 1, 1, 1], [1, "x", null, {}, 1, 1, 1, 1], 4]:
		var state := {"tune": {"notes": wrong}}
		var said := PackedStringArray()
		HomeTune.mend(state, said)
		check(state.tune.notes is Array and state.tune.notes.size() in [0, 8] and said.size() == 1, "a broken tune is mended: %s" % [state])
	for right: Array in [[], TUNE]:
		var said := PackedStringArray()
		HomeTune.mend({"tune": {"notes": right.duplicate()}}, said)
		check(said.is_empty(), "a sound one is left alone")


func picked_out() -> void:
	put("marimba", Vector2i(2, 2))
	main.walker.enter(Vector2i(0, 5), main.home.tile_middle, main.open_at_home)
	await wait(1.2)
	var models := preload("res://look/models/home/play.gd")
	await tap_thing("marimba", models.bar_at(4))
	check(main.furniture.sets.play.last_bar == 4, "a touch still plays it")
	await until(func() -> bool: return main.arrange._out > 0.95 and main.arrange.tokens.any(func(t: Dictionary) -> bool: return t.kind == "tune"), "Tune lies beside it")
	await wait(0.5)
	await picture("beside")
	var bars := []
	for i in HomeTune.BARS:
		bars.append(on_screen(main.home.things[int(thing("marimba").uid)].global_transform * models.bar_at(i)))
	for t: Dictionary in main.arrange.tokens:
		for at: Vector2 in bars:
			check(at.distance_to(t.at) > main.arrange.radius(), "%s doesn't lie on a bar" % t.kind)
	var found: Array = main.arrange.tokens.filter(func(t: Dictionary) -> bool: return t.kind == "tune")
	if found.is_empty():
		return
	await tap_at(found[0].at)
	await until(func() -> bool: return tunes.page != null, "the tray comes")
	var page := tunes.page
	await wait(0.6)
	await picture("empty")
	for i in 3:
		check(page.button_box(i).size.y >= 44.0 and page.button_box(i).size.x >= 44.0, "its buttons are large enough")
	await tap_at(page.place(0, 2))
	check(page.notes == [2, -1, -1, -1, -1, -1, -1, -1], "a touch puts a note there: %s" % [page.notes])
	check(main.furniture.sets.play.last_bar == 2, "and it is heard on the marimba")
	await tap_at(page.place(0, 2))
	check(HomeTune.count(page.notes) == 0, "a touch on it takes it out")
	await tap_at(page.button_box(1).get_center())
	check(page.notes[0] == 2, "Undo brings it back")
	touch(page.place(1, 0), true)
	for i in 12:
		await process_frame
		slide_to(page.place(1, 0).lerp(page.place(7, 6), (i + 1) / 12.0), page.place(1, 0).lerp(page.place(7, 6), i / 12.0))
	touch(page.place(7, 6), false)
	await wait(0.2)
	check(page.notes == [2, 0, 1, 2, 3, 4, 5, 6], "a line drawn is a run of notes: %s" % [page.notes])
	check(sim.state.tune.notes == page.notes, "it is kept as it goes")
	await tap_at(page.button_box(1).get_center())
	check(page.notes == [2, -1, -1, -1, -1, -1, -1, -1], "and one Undo takes the whole line back")
	for i in HomeTune.STEPS:
		if TUNE[i] >= 0 and page.notes[i] != TUNE[i]:
			await tap_at(page.place(i, TUNE[i]))
	check(page.notes == TUNE, "a tune step by step: %s" % [page.notes])
	await tap_at(page.button_box(0).get_center())
	await until(func() -> bool: return page.step == 3, "Hear it goes along the steps")
	check(main.furniture.sets.play.last_bar == 5, "on the marimba")
	await picture("page")
	await until(func() -> bool: return page.step == -1, "to the end")
	await tap_at(page.button_box(2).get_center())
	check(HomeTune.count(page.notes) == 0 and not HomeTune.has(sim), "Clear takes all of it out")
	await tap_at(page.button_box(0).get_center())
	check(page.help == main.words.tune.empty, "with nothing in it Hear it says so")
	await tap_at(page.button_box(1).get_center())
	check(page.notes == TUNE, "and Undo brings all of it back")


## Closed by a touch on the world, and somebody has it already.
func hummed() -> void:
	hums.clear()
	put("water_bowl", Vector2i(5, 2))
	put("flat_stone", Vector2i(0, 2))
	for id: String in ["tree_frog", "water_dragon", "gull"]:
		sim.state.creatures[id] = {"step": "settled", "since_utc": main.clock.now(), "home_uid": null}
	put("lantern", Vector2i(5, 5))
	main.home.show_animals()
	await wait(0.5)
	await tap_at(Vector2(195, 250))
	await until(func() -> bool: return tunes.page == null, "a touch on the world closes it")
	check(main.save_file.read().get("tune", {}).get("notes", []).map(func(n: float) -> int: return int(n)) == TUNE, "the tune is saved")
	print("Who can hum: ", tunes.singers().map(func(w: Dictionary) -> Array: return [w.name, w.throat]))
	check(not tunes.singers().is_empty(), "somebody is there who can hum")
	await until(func() -> bool: return hums.size() >= 3, "somebody hums it")
	await picture("humming")
	check(tunes._rising.size() > 0, "small notes rise from whoever hums")
	check(sim.seen("said:tune"), "and it is told once who has it")
	await until(func() -> bool: return tunes._notes.is_empty(), "to the end", 60.0)
	hums.clear()
	await wait(20.0)
	check(hums.is_empty(), "then it is quiet for a while")


## An hour and a half at home, without waiting for it.
func how_often() -> void:
	main.hud.hush()
	tunes._times = 0
	tunes._wait = 12.0
	var began := []
	var going := false
	var last_who := ""
	for i in 54000:
		if tunes.game.sound.tune_playing():
			main.sound.stop_tune()
		tunes.step(0.1)
		if not tunes._notes.is_empty() and not going:
			began.append(i / 600.0)
			check(tunes._last != last_who or tunes.singers().size() < 2, "never the same one twice running")
			last_who = tunes._last
		going = not tunes._notes.is_empty()
	print("Hummed at minute: ", began.map(func(m: float) -> float: return snappedf(m, 0.1)))
	var hour := began.filter(func(m: float) -> bool: return m < 60.0).size()
	check(hour >= 4 and hour <= 12, "it is heard a few times in an hour (%d)" % hour)
	check(began.size() < 2 or began[1] - began[0] >= 4.0, "and minutes apart")


func not_now() -> void:
	var ready := func() -> void:
		tunes.hush()
		tunes._wait = 0.0
	await wait(1.0)
	ready.call()
	check(tunes._may(), "now somebody could")
	main.sound.loudness.Small = 0.0
	check(not tunes._may(), "with the effects off nobody hums")
	main.sound.loudness.Small = 1.0
	main.hud.say("Something to read.", 5.0)
	check(not tunes._may(), "nor over words")
	main.hud.hush()
	await wait(1.0)
	HomeTune.keep(sim, [])
	hums.clear()
	ready.call()
	await wait(8.0)
	check(hums.is_empty(), "without a tune nobody hums")
	HomeTune.keep(sim, TUNE)
	ready.call()
	await until(func() -> bool: return not tunes._notes.is_empty(), "with one they do", 60.0)
	main.sound.loudness.Small = 0.0
	await wait(0.3)
	check(tunes._notes.is_empty(), "turned off half-way, it stops")
	main.sound.loudness.Small = 1.0


func music_box() -> void:
	put("music_box", Vector2i(4, 4))
	await wait(1.2)
	var set_: Node = main.furniture.sets.play
	await tap_thing("music_box", Vector3(0, 0.35, 0))
	await until(func() -> bool: return set_.playing() == int(thing("music_box").uid), "the music box plays")
	check(set_._song.notes.size() == 12, "the tune of the home, twice (%d)" % set_._song.notes.size())
	tunes._wait = 0.0
	await wait(1.0)
	check(tunes._notes.is_empty(), "and nobody hums against it")
	await until(func() -> bool: return set_.playing() == -1, "until it has run down", 40.0)
	HomeTune.keep(sim, [])
	await tap_thing("music_box", Vector3(0, 0.35, 0))
	await until(func() -> bool: return set_.playing() == int(thing("music_box").uid), "without one it plays")
	check(set_._song.notes.size() > 20, "what it always did")
