extends "res://tests/home_base.gd"
## Something from the sea, cleaned and mended at the workbench by touch (play/cleaning.gd). The rules are in sea_finds_test.
## godot --headless --path game --fixed-fps 160 -s res://tests/cleaning_test.gd


func craft() -> Node:
	return main.furniture.sets.craft


func page() -> Cleaning:
	return craft().cleaning


## Only what is saved is drawn, or a machine without a graphics card would take an hour.
func picture(what: String) -> void:
	if pictures == "":
		return
	RenderingServer.render_loop_enabled = true
	for i in 4:
		await process_frame
	await super(what)
	RenderingServer.render_loop_enabled = false


func play() -> void:
	if "locked" in OS.get_cmdline_user_args():
		put("workbench", Vector2i(2, 2))
		Unfold.met_alone(sim, SeaFinds.PART, main.clock.now())
		await locked()
		return
	RenderingServer.render_loop_enabled = pictures == ""
	put("workbench", Vector2i(2, 2))
	Unfold.met_alone(sim, SeaFinds.PART, main.clock.now())
	await rubbed_and_mended()
	await half_way()
	await only_taps()
	await too_little()
	await somebodys()
	await locked()
	await small_phone()
	await still_picture()
	await plates()


## Brings one ashore and into the satchel.
func lump(id: String, whole := 0) -> void:
	SeaFinds.of(sim).lump = {"id": id, "n": 0, "in": "bag", "rubbed": "0".repeat(SeaFinds.ACROSS * SeaFinds.DOWN), "look": {}}
	if whole > 0:
		SeaFinds.of(sim).made.washed_tin = {"n": whole, "t": main.clock.now()}


func open_bench() -> void:
	await tap_thing("workbench", Vector3(-0.5, 0.8, 0))
	await until(func() -> bool: return page() != null or craft().picking != null, "a touch on the bench begins")
	await wait(1.5)


## One that is clean already is chosen from everything the bench can do.
func open_find() -> void:
	await open_bench()
	check(craft().picking != null, "with a clean one in the satchel the bench opens on all it can do")
	await tap_job("find")
	await wait(1.0)


func away() -> void:
	await tap_at(Vector2(195, 80))
	await until(func() -> bool: return page() == null and craft().making == null and craft().picking == null and not main.hud.framing, "a touch beside it steps back")
	await wait(1.5)


## Up and down over it with one finger, as anybody would, until it is clean or `most` strokes are done.
func rub(most := 30) -> int:
	var n := 0
	while n < most and page().now == Cleaning.Now.RUB:
		var box := page().stage.on_screen().grow(-4.0)
		var y := box.position.y + box.size.y * fmod(0.08 + n * 0.17, 1.0)
		await drag(Vector2(box.position.x, y), Vector2(box.end.x, y))
		n += 1
	return n


func rubbed_and_mended() -> void:
	lump("washed_bottle")
	sim.state.bag.materials = {"driftwood": 9, "stone": 0, "fibre": 2, "wax": 3}
	var known: bool = sim.state.unfold.known.has("flowers")
	sim.state.unfold.known.flowers = {"t": main.clock.now()}
	await open_bench()
	check(page() != null, "with a lump in the satchel the bench opens on it")
	await tap_job("flowers")
	await until(func() -> bool: return craft().flowers.page != null and page() == null, "the flowers are the job beside it")
	await wait(1.5)
	await picture("flowers_beside")
	craft().flowers.leave()
	await wait(1.5)
	if not known:
		sim.state.unfold.known.erase("flowers")
	await open_bench()
	check(page().help == main.content.said.workshop.rub_it, "and says how, the first time")
	await picture("lump")
	var box := page().stage.on_screen()
	check(box.size.x > 90.0 and box.position.x > 10.0 and box.end.x < 380.0 and box.end.y < page().tray_top() and box.position.y > 60.0, "all of it can be seen over the tray: %s, tray at %s" % [box, page().tray_top()])
	var n := await rub(2)
	var some := SeaFinds.how_clean(SeaFinds.lump(sim))
	check(some > 0.08 and some < 0.7, "a stroke takes some of it: %.2f" % some)
	await picture("rubbing")
	await wait(2.0)
	var turn := page().stage.turned
	await drag(Vector2(box.position.x - 30.0, box.get_center().y), Vector2(box.position.x - 30.0, box.get_center().y) + Vector2(90, 0))
	check(page() != null and page().stage.turned != turn and SeaFinds.how_clean(SeaFinds.lump(sim)) == some, "a drag beside it turns it and rubs nothing")
	page().stage.turned = 0.0
	await wait(0.5)
	n += await rub()
	check(n >= 4 and n <= 20, "it takes a few strokes: %d" % n)
	await wait(0.4)
	await picture("falls_off")
	check(SeaFinds.is_clean(SeaFinds.lump(sim)) and int(sim.state.bag.materials.shells) == 2 and int(sim.state.bag.materials.fibre) == 3, "clean, with shells and long grass left behind")
	await until(func() -> bool: return page().now == Cleaning.Now.MEND, "then it is seen", 4.0)
	check(page().help == SeaFinds.all().washed_bottle.clean, "Nipper says what it is")
	await wait(0.8)
	await picture("clean")
	check(page()._choices() == ["wax", "fibre"], "what has been found is offered: %s" % [page()._choices()])
	await tap_at(page().mend_box().get_center())
	check(page().now == Cleaning.Now.MEND and page().help != "", "it says that something has to be chosen")
	await tap_at(page().of_middle(0))
	check(SeaFinds.lump(sim).look == {"stopper": "wax"}, "wax is chosen")
	await wait(0.6)
	await picture("chosen")
	await tap_at(page().mend_box().get_center())
	check(sim.stored_count("washed_bottle") == 1 and int(sim.state.bag.materials.wax) == 2 and SeaFinds.whole(sim) == 1, "it is mended, and in the satchel")
	await wait(0.7)
	await picture("mended")
	await until(func() -> bool: return page().now == Cleaning.Now.WHOLE, "and settles", 4.0)
	await wait(1.0)
	await picture("whole")
	await tap_at(page().set_out_box().get_center())
	await until(func() -> bool: return page() == null and not main.hud.framing, "Put it out steps back from the bench")
	check(sim.seen("used:workbench"), "which has been used")
	check(not main.arrange.lay.is_empty() or main.hands.busy() or not sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "washed_bottle").is_empty(), "with the bottle, to be set down")
	await wait(2.0)
	await picture("set_down")
	main.hands.cancel()
	main.arrange.clear()
	sim.state.home.items = sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "workbench")  # Or a touch on the bench might mean the bottle.
	main.home.refresh()
	await wait(1.0)


func half_way() -> void:
	lump("washed_jar", 1)
	await open_bench()
	check(page() != null and page().help == "", "somebody who has done it before isn't told again")
	await rub(2)
	var was: String = SeaFinds.lump(sim).rubbed
	await picture("half")
	await tap_job("feeder")
	check(page() == null and craft().making != null and craft().making.job == "feeder", "another job is a touch away")
	await wait(1.0)
	await picture("feeder")
	await tap_job("find")
	check(craft().making == null and page() != null and SeaFinds.lump(sim).rubbed == was, "and so is the way back")
	await wait(1.0)
	await away()
	var state := SaveFile.decode(SaveFile.encode(sim.state))
	check(state.sea_finds.lump.rubbed == was, "it is kept as it was left")
	await open_bench()
	check(page() != null and SeaFinds.lump(sim).rubbed == was, "and lies there the same")
	await tap_at(page().ask_middle())
	check(page().help == main.content.said.workshop.how_it_goes, "a question mark says how it goes")
	await picture("asked")
	await away()


## Somebody who only taps gets there too.
func only_taps() -> void:
	lump("washed_tin")
	await open_bench()
	var n := 0
	while n < 60 and page().now == Cleaning.Now.RUB:
		var box := page().stage.on_screen()
		await tap_at(box.position + box.size * Vector2(0.1 + 0.8 * fmod(n * 0.7549, 1.0), 0.1 + 0.8 * fmod(n * 0.5698 + 0.2, 1.0)))
		n += 1
	check(page().now != Cleaning.Now.RUB and n <= 45, "%d taps clean it" % n)
	await until(func() -> bool: return page().now == Cleaning.Now.MEND, "and it is seen", 4.0)
	await away()


func too_little() -> void:
	lump("diver_helmet", 4)
	SeaFinds.lump(sim).rubbed = "1".repeat(SeaFinds.ACROSS * SeaFinds.DOWN)
	sim.state.bag.materials = {"driftwood": 1, "stone": 0, "fibre": 9, "wax": 2, "shells": 1, "glass": 0, "copper": 1, "reeds": 3, "rope": 1}
	await open_find()
	check(page()._parts == ["window", "handle"] and not page()._polishes(), "two parts, one at a time: %s" % [page()._parts])
	var glass := page()._choices().find("glass")
	if glass >= 0:
		await tap_at(page().of_middle(glass))
	else:
		await tap_at(page().of_middle(page()._choices().find("shells")))
	check(page().help != "", "it says where more is to be had: " + page().help)
	await wait(0.5)
	await picture("too_little")
	check(page()._button().get("to") == "handle", "the button goes on to the next part")
	await tap_at(page().mend_box().get_center())
	check(page().part == "handle", "at a touch")
	await wait(0.8)
	await tap_at(page().of_middle(0))
	await wait(0.6)
	await picture("handle")
	check(page()._button().has("lacks"), "then it says what is missing: %s" % [page()._button()])
	await tap_at(page().mend_box().get_center())
	check(not SeaFinds.lump(sim).is_empty() and page().now == Cleaning.Now.MEND, "and nothing is used up")
	await tap_at(page().back_box().get_center())
	check(page().part == "window", "Back goes to the part before")
	await tap_at(page().of_middle(page()._choices().find("wax")))
	await tap_at(page().mend_box().get_center())
	check(page().part == "handle" and page()._polishes(), "and the last can be polished as well")
	await tap_at(page().polish_box().get_center())
	check(SeaFinds.lump(sim).look.has("polish") and page()._button().get("n") == 1, "wax for the window leaves none to polish with: %s" % [page()._button()])
	await wait(0.5)
	await picture("polish")
	await tap_at(page().polish_box().get_center())
	check(not SeaFinds.lump(sim).look.has("polish"), "a second touch takes that back")
	await tap_at(page().mend_box().get_center())
	check(sim.stored_count("diver_helmet") == 1, "then it is mended")
	await wait(3.0)
	await picture("helmet_whole")
	await away()


func somebodys() -> void:
	lump("washed_bell", 4)
	SeaFinds.lump(sim).rubbed = "1".repeat(SeaFinds.ACROSS * SeaFinds.DOWN)
	SeaFinds.lump(sim).look = {"bracket": "driftwood", "pull": "fibre"}
	sim.state.bag.materials.driftwood = 5
	await open_find()
	await tap_at(page().mend_box().get_center())
	await until(func() -> bool: return page().now == Cleaning.Now.WHOLE, "the bell is mended", 4.0)
	check(SeaFinds.carried(sim).get("id") == "washed_bell" and page().help == main.content.said.workshop.somebodys, "it has somebody to go back to")
	check(not page().help.contains(SeaFinds.carried(sim).to.capitalize()), "and who isn't said")
	await wait(1.0)
	await picture("somebodys")
	await away()
	await open_bench()
	check(craft().picking != null and "find" not in craft().picking.ids, "with nothing from the sea it is the bench it was")
	await away()


## Nothing to choose: it wants its key, and what was in it is taken out.
func locked() -> void:
	lump("tin_box", 4)
	sim.state.bag.keepsakes.erase("k_key")
	await open_bench()
	await rub()
	await until(func() -> bool: return page().now == Cleaning.Now.MEND, "the box is clean", 4.0)
	await wait(1.0)
	await picture("box_locked")
	await tap_at(page().mend_box().get_center())
	check(page().now == Cleaning.Now.MEND and page().help == SeaFinds.all().tin_box.locked, "without its key it stays shut, and says why")
	sim.state.bag.keepsakes.append("k_key")
	await wait(0.2)
	await picture("box_key")
	await tap_at(page().mend_box().get_center())
	check("ticket_punch" in sim.state.bag.keepsakes and "k_key" in sim.state.bag.keepsakes, "with it, it opens, and the key stays")
	await until(func() -> bool: return page().now == Cleaning.Now.WHOLE, "the lid is up", 4.0)
	await wait(0.5)
	await picture("box_open")
	check(SeaFinds.all().tin_box.open[0].ends_with(page().help), "and it is told")
	await tap_at(page().mend_box().get_center())
	check(page().looked_in and SeaFinds.all().tin_box.open[1].ends_with(page().help), "Nipper says what was in it")
	await wait(1.0)
	await picture("box_punch")
	await wait(2.0)
	await away()


func small_phone() -> void:
	var was: Vector2i = root.size
	for each: Array in [[Vector2i(375, 667), 1.0], [Vector2i(375, 667), Paper.SIZES[-1] if "SIZES" in Paper else 1.45]]:
		root.size = each[0]
		Paper.text = each[1]
		await wait(1.0)
		for id: String in ["diver_helmet", "ship_lamp", "washed_board"]:
			lump(id, 4)
			craft()._to_bench(int(thing("workbench").uid))
			await wait(1.5)
			fits("%s, words %s" % [id, each[1]])
			await picture("small_%s_%d" % [id, int(each[1] * 100)])
			SeaFinds.lump(sim).rubbed = "1".repeat(SeaFinds.ACROSS * SeaFinds.DOWN)
			craft()._to_all()
			await wait(0.5)
			await picture("small_all_%d" % int(each[1] * 100))
			craft()._to_job("find")
			await wait(1.5)
			if page()._parts.size() > 1:
				page()._show(page()._parts[-1])
			fits("%s clean, words %s" % [id, each[1]])
			await picture("small_%s_clean_%d" % [id, int(each[1] * 100)])
			craft()._leave_bench()
			await wait(1.0)
	Paper.text = 1.0
	root.size = was
	await wait(1.0)


## Everything is on the screen, large enough to touch, over a tray of about a third at most.
func fits(where: String) -> void:
	var p := page()
	var all := Rect2(Vector2.ZERO, p.size)
	check(p.size.y - p.tray_top() < p.size.y * 0.36, "%s: the tray leaves the bench in view (%.2f)" % [where, 1.0 - p.tray_top() / p.size.y])
	var box := p.stage.on_screen()
	check(box.position.y > 40.0 and box.end.y < p.tray_top() + 4.0 and box.position.x > 0.0 and box.end.x < p.size.x, "%s: the find can be seen: %s" % [where, box])
	if p.now != Cleaning.Now.MEND:
		return
	for box_: Rect2 in [p.back_box(), p.mend_box()] + ([p.polish_box()] if p._polishes() else []):
		check(all.encloses(box_) and box_.size.y >= 44.0 and box_.size.x >= 44.0, "%s: all there is to touch is on the tray" % where)
	for i in p._choices().size():
		var one := BenchTray.cell(i, p._choices().size(), p.of_box())
		check(all.encloses(one) and one.size.x >= 44.0 and one.end.y <= p.mend_box().position.y, "%s: material %d is clear of it" % [where, i])


func mending() -> Pastime:
	return main.pastimes.named("mending")


## Slides one loose piece where it belongs.
func place_one() -> void:
	var m := mending()
	var i: int = m._order[0]
	var board: Transform3D = m._tray().global_transform * Transform3D(Basis(), MendingModels.PLACE)
	var from := on_screen(board * m._at[i])
	var to := on_screen(board * Vector3(m._break.middles[i].x, 0.012, m._break.middles[i].y)) + Vector2(0, m.ABOVE)
	var way := [from, from + Vector2(20, -30)]
	for k in 12:
		way.append((from + Vector2(20, -30)).lerp(to, (k + 1) / 12.0))
	touch(from, true)
	for k in range(1, way.size()):
		slide_to(way[k], way[k - 1])
		await wait(0.1)
	await wait(0.6)
	touch(to, false)
	await wait(1.0)


## A broken plate at the bench is the one on the tray in the garden, wherever it is mended.
func plates() -> void:
	SeaFinds.of(sim).lump = null
	var m := mending()
	sim.state.home.items = sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "workbench")
	main.home.refresh()
	await open_bench()
	check("plate" not in craft().picking.ids, "nobody who hasn't met the plates is asked to mend one")
	await away()
	put("mending_tray", Vector2i(4, 5) if sim.can_place("mending_tray", Vector2i(4, 5), 0) else main.quiet.beside_player("mending_tray"))
	m.begin()
	await wait(1.0)
	var garden: Node3D = m._tray()
	var view: Dictionary = main.view.kept()
	for time in 2:
		await open_bench()
		check(craft().picking.ids[-1] == "plate", "a broken plate is a job at the bench")
		await tap_job("plate")
		await until(func() -> bool: return m.on, "a touch on it begins")
		await wait(2.0)
		check(craft().making == null and m._tray() != garden and m._tray().get_parent() == main.home.things[int(thing("workbench").uid)], "with the tray on the bench")
		check(m._order.size() == 6 - time * 2, "and the plate as it was left: %d" % m._order.size())
		for i: int in m._order:
			var at := on_screen(m._pieces[i].global_position)
			check(Rect2(20, 80, 350, 680).has_point(at), "piece %d can be reached: %s" % [i, at])
		await picture("plate_%d" % time)
		await place_one()
		check(m._order.size() == 5 - time * 2, "a piece goes in: %d" % m._order.size())
		main.pastimes.leave()
		await wait(2.0)
		check(m._tray() == garden and m._is_laid_out(garden) and not is_instance_valid(m._on_bench) and main.mode == main.Mode.HOME, "left, it lies on the tray in the garden")
		check(absf(main.view.zoom - view.zoom) < 0.05 and not main.hud.framing, "seen as before: %.2f, %.2f" % [main.view.zoom, view.zoom])
		m.use(thing("mending_tray"))
		await until(func() -> bool: return m.on and not m._bench.is_empty(), "and a touch on that leads back to the bench")
		await wait(2.0)
		check(m._order.size() == 5 - time * 2, "just as it was left at the bench")
		await place_one()
		main.pastimes.leave()
		await wait(1.0)
	# With the tray in the satchel the bench does without it, to the last piece.
	sim.put_away(thing("mending_tray"))
	main.home.refresh()
	await open_bench()
	craft()._to_job("plate")
	await wait(2.0)
	while not m._order.is_empty() and failures.is_empty():
		await place_one()
	check(m._order.is_empty(), "every piece goes in at the bench")
	await until(func() -> bool: return m.kept().plates.size() == 1, "mended to the last piece at the bench")
	await wait(3.0)
	await picture("plate_whole")
	main.pastimes.leave()
	await wait(1.0)
	check(m._tray() == null and Plates.at_tray(sim).size() == 1, "it is kept, with no tray about")


## With less movement nothing hops, and it comes to the same.
func still_picture() -> void:
	main.view.still = true
	lump("washed_bottle", 4)
	await open_bench()
	await rub()
	await until(func() -> bool: return page().now == Cleaning.Now.MEND, "it is clean with less movement too", 4.0)
	await away()
	main.view.still = false
