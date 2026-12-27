extends "res://tests/pastime_kit.gd"
## The sea in the crab's shell, played with a thumb: tipping the cup into the barnacle, going down after whoever it was,
## touching everybody there, and coming back up. Also what an old home finds there, and being called away.

var room: Pastime
var cup: Pastime


func play() -> void:
	room = pastime("sea_room")
	cup = pastime("cup")
	if pictures == "":
		await rules()
	if pictures != "":
		await shots()


func rules() -> void:
	await old_homes()
	await unnoticed()
	await tipped()
	await everybody()
	await called_away()


func fill(id: String) -> void:
	cup.leave()
	cup.kept().at = "stone"
	cup.kept().scene = id
	cup.kept().told = true
	cup.begin()
	cup.start()


func empty_out() -> void:
	sim.state.quiet = {"brought": []}
	sim.state.options = {}
	main.pastimes.begin()


## Whoever got in the cup before there was a room for them is there, once, and nothing odd in a save stops it.
func old_homes() -> void:
	sim.state.quiet = {"brought": [], "cup": {"seen": ["fish", "sky", "fish", "turtle", "gone_since", 3, "fish", "fish", "fish", "octopus"], "at": "stone", "scene": "octopus"}}
	main.pastimes.begin()
	check(SeaLife.who(sim).keys() == ["fish", "turtle"], "those from before are there, without the one still in the cup: %s" % [SeaLife.who(sim).keys()])
	check(int(SeaLife.who(sim).fish.n) == 5 and SeaLife.shown(sim, "fish") == 3, "all of them counted, and as many shown as there is room for")
	main.pastimes.begin()
	check(int(SeaLife.who(sim).fish.n) == 5, "and only once")
	check(room.says("fish").contains(main.words.sea_room.from_before), "nobody claims to know where they came from")
	for odd: Variant in [{"brought": []}, {"brought": [], "cup": {}}, {"brought": [], "cup": {"seen": "x"}}, {"brought": [], "sea_room": {"who": []}}, {"brought": [], "sea_room": {"remembered": true, "who": {"fish": 3, "gone_since": {"n": 1}}}}]:
		sim.state.quiet = odd
		main.pastimes.begin()
		check(SeaLife.shown(sim, "fish") == 0 and SeaLife.is_empty(sim) == (SeaLife.who(sim).get("fish") == null), "an odd save opens: %s" % [odd])
	empty_out()
	sim.state.visit.number = 1
	var been: bool = sim.seen("shore")
	sim.state.steps_seen.erase("shore")
	room.begin()
	check(not room._out.visible and room.gap_to(Vector2(200, 400)) == INF, "before the first beach there is nothing to see or touch yet")
	if been:
		sim.mark_seen("shore")
	sim.state.visit.number = 4
	room.begin()
	check(room._out.visible and room.idea().is_empty(), "later it is there, and Nipper has nothing to say while nobody lives in it")


## Somebody lives there, from before there was a room or because the words went by too quickly. Then a light catches it.
func unnoticed() -> void:
	light("day")
	main.view.recentre()
	await wait(3.0)
	check(not room._star.visible, "nothing glints while nobody lives there")
	SeaLife.let_in(sim, "fish")
	await until(func() -> bool: return room._star.visible, "with somebody in there it does", 8.0)
	main.ideas_on = false
	await wait(3.0)
	check(not room._star.visible, "but not for those who want no ideas")
	main.ideas_on = true
	empty_out()


func tipped() -> void:
	light("dusk")
	sim.state.crab.place = "long_sand"
	fill("octopus")
	await wait(1.0)
	await tap_at(Vector2(50, 130))
	await until(func() -> bool: return not SeaLife.is_empty(sim), "tipping the cup lets it in")
	var one: Dictionary = SeaLife.who(sim).octopus
	check(one.place == "long_sand" and one.light == "dusk" and one.n == 1, "where and when is kept: %s" % one)
	await until(func() -> bool: return cup.stage == cup.ROD, "the cup hangs again")
	check(int(SeaLife.who(sim).octopus.n) == 1, "it went in once")
	check(main.hud.toast_text().contains("barnacle"), "and it is said where it went: %s" % main.hud.toast_text())
	check(room.idea().get("say", "") != "", "Nipper can say so too")
	fill("sky")
	await wait(0.5)
	cup.tip()
	await until(func() -> bool: return cup.stage == cup.ROD, "and again")
	check(SeaLife.who(sim).keys() == ["octopus"], "what is only sea goes back in the sea")
	await wait(1.0)
	await tap_at(on_screen(main.home.to_global(room.mouth())))
	await until(func() -> bool: return room.on, "a touch on the barnacle, from beside the cup, goes in")
	await wait(3.0)
	check(room.folk.size() == 1 and main.walker.is_seated(), "somebody sits and looks at the octopus")
	check(sim.seen("in_the_shell") and room.idea().is_empty(), "and Nipper need not say it again")
	await tap_at(on_screen(room.space() * room.folk[0].position))
	check(main.hud.toast_text().contains("Octopus") and main.hud.toast_text().contains("Long Sand"), "it says who that is and where it came from: %s" % main.hud.toast_text())
	await wait(0.5)
	await tap_at(main.pastimes._button.get_global_rect().get_center())
	await until(func() -> bool: return not room.on and main.mode == main.Mode.HOME, "the button goes back up")
	await wait(0.6)
	check(main.look._sky.visible and main.person.get_parent() == main.home and main.open_at_home(main.walker.tile), "into the garden, under the sky")
	check(room._root == null and not room._leaving, "with nothing left behind")
	await through_file()
	check(int(SeaLife.who(sim).octopus.n) == 1, "it still lives there after the game was closed")
	check(not room._star.visible and not room.is_news(), "nothing glints there once it has been found")
	main.view.recentre()
	await wait(2.0)
	var at := on_screen(main.home.to_global(room.mouth()))
	check(main.get_viewport().get_visible_rect().grow(-10).has_point(at), "the barnacle can be seen from the garden: %s" % at)
	await tap_at(at)
	await until(func() -> bool: return room.on, "a touch on it from the garden goes in, too")
	await wait(1.5)
	await tap_at(on_screen(room.space() * (SeaRoomModels.ROPE + Vector3(0, 1.0, 0))))
	await until(func() -> bool: return not room.on and main.mode == main.Mode.HOME, "and so does the rope, the other way")


## Everybody at once, as many as can be. They keep in the water, and each of them answers a touch.
func everybody() -> void:
	for id: String in SeaLife.MOST:
		for i in SeaLife.MOST[id] + 2:
			SeaLife.let_in(sim, id, "sea" if i else "washing_cove", "night")
	room.enter()
	await until(func() -> bool: return room.on, "down again")
	for id: String in SeaLife.CLASSES:
		check(room.folk.any(func(one: SeaLife.Living) -> bool: return one.id == id), "%s is there" % id)
		for i in 4:
			check(not (room.says(id) as String).contains("%"), "%s: %s" % [id, room.says(id)])
	await wait(1.0)
	for turn in 12:
		if turn % 3 == 1:
			await stroke([Vector2(120, 300), Vector2(260, 380), Vector2(150, 480)], 1.0)
		for one: SeaLife.Living in room.folk:
			if turn == 4:
				one.touched()
			var p := one.position
			check(p.is_finite() and p.z < SeaRoomModels.FACE - 0.2 and p.z > SeaRoomModels.FACE - SeaRoomModels.DEEP and absf(p.x) < 2.6 and p.y > 0.3 and p.y < 7.6, "%s keeps in the water: %s" % [one.id, p])
		await wait(4.0)
	check(room.on and main.hud.toast_text() == "", "nothing asks for anybody")
	var other := on_screen(room.space() * Vector3(-0.95, 0, 2.9))
	await tap_at(other)
	await wait(2.0)
	check(not main.walker.is_seated() and main.walker.tile.x == -1, "they can get up and walk about: %s" % main.walker.tile)
	room.back()
	await until(func() -> bool: return main.mode == main.Mode.HOME, "and go up")


## The phone rings, or a friend comes, at every awkward moment.
func called_away() -> void:
	for moment: float in [0.05, 0.3, 0.7, 1.2, 2.5]:
		for how in 2:
			room.enter()
			await wait(moment)
			if how == 1 and room.on:
				room.back()
				await wait(moment * 0.3)
			main.pastimes.leave()
			main.set_mode(main.Mode.HOME)
			await wait(1.6)
			check(not room.on and room._root == null and main.person.get_parent() == main.home and main.look._sky.visible, "called away after %.2f s" % moment)
			check(main.mode == main.Mode.HOME, "and at home")
	for moment: float in [0.2, 1.0, 1.4, 2.0, 3.0]:
		empty_out()
		fill("turtle")
		cup.tip()
		await wait(moment)
		cup.leave()
		check(int(SeaLife.who(sim).get("turtle", {}).get("n", 0)) == 1, "tipped and called away after %.1f s, it went in once" % moment)
	main.view.still = true
	empty_out()
	fill("jelly")
	cup.tip()
	await wait(1.0)
	check(int(SeaLife.who(sim).get("jelly", {}).get("n", 0)) == 1, "with less movement as well")
	cup.leave()
	main.view.still = false


# --- Pictures ---------------------------------------------------------------------------------------------------------


func shots() -> void:
	main.hud.hush()
	light(OS.get_environment("LIGHT") if OS.has_environment("LIGHT") else "day")
	if wants("garden"):
		SeaLife.let_in(sim, "fish")
		await wait(1.0)
		room._leap = 0.0
		await wait(0.45)
		await picture("garden")
	if wants("glint"):
		SeaLife.let_in(sim, "fish")
		main.view.recentre()
		await until(func() -> bool: return room._star.visible and room._star.scale.x > 1.0, "it glints")
		await picture("glint")
	if wants("laid"):  # The squares of garden that come nearest to the barnacle.
		SeaLife.let_in(sim, "fish")
		for y in 3:
			for x: int in [-1, -2, -3]:
				sim.state.bag.stored_items.append({"id": Land.BOARDS, "from_place": "long_sand", "skin": null})
				if not sim.place_stored(Land.BOARDS, Vector2i(x, y), 0, main.clock.now() - 4000000.0):
					print("no board at ", x, ",", y)
		main.home.refresh()
		await wait(1.5)
		await picture("laid")
	if wants("tip"):
		fill("octopus")
		await wait(1.5)
		cup.tip()
		for i in 5:
			await wait(0.45)
			await picture("tip%d" % i)
		await wait(1.6)
		await picture("tip5")
		cup.leave()
	if wants("few"):
		empty_out()
		for id: String in ["fish", "octopus", "jelly"]:
			SeaLife.let_in(sim, id, "long_sand", "day")
		await inside("few")
	if wants("all"):
		for id: String in SeaLife.MOST:
			for i in SeaLife.MOST[id]:
				SeaLife.let_in(sim, id, "long_sand", "day")
		await inside("all")


func inside(name: String) -> void:
	room.enter()
	await quickly(func() -> bool: return room.on, "down")
	await quickly(func() -> bool: return main.walker.is_seated(), "seated")
	await wait(5.0)
	await picture(name)
	print("COST ", name, " ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " triangles")
	var one: SeaLife.Living = room.folk[room.folk.size() / 2]
	await tap_at(on_screen(room.space() * one.position))
	await wait(4.0)
	await picture(name + "_touched")
	room.back()
	await quickly(func() -> bool: return not room.on, "up")
