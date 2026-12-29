extends "res://tests/together_test.gd"
## The patchwork blanket: four people sew one, one of them alone goes on with it, and it is kept as it was sewn.
##   scripts/test.py sewing
## Add `-- FOLDER` (and a real display) for pictures.

const PEOPLE := ["ann", "ben", "cat", "dee"]


func _initialize() -> void:
	await set_up(PEOPLE)
	Engine.time_scale = 8.0
	await play([strange, set_out, four_corners, colours, line_slips, ashore, leaving, kept, finished, cushion, alone, parcel, builders, another_site, gone_at_the_end, many_names])
	finish("Sewing test")


## A picture from close by, with nothing said across it.
func near(who: String, what: String, zoom := 0.42, turn := 0.0) -> void:
	if pictures == "":
		return
	var main: Node = phones[who].main
	var was := [main.view.zoom, main.view.turn]
	main.view.zoom = zoom
	main.view.turn += turn
	main.hud.hush()
	await wait(3.0)
	await picture(who, what)
	main.view.zoom = was[0]
	main.view.turn = was[1]


func sewing(who: String) -> Sewing:
	return phones[who].main.together.sewing


## The blanket as somebody's phone has it.
func blanket(who := "ann") -> Dictionary:
	for item: Dictionary in phones[who].main.here_sim().state.home.items:
		if item.id == Friends.BLANKET:
			return item
	return {}


func sewn(who := "ann") -> String:
	return blanket(who).get("sewn", "")


## What another phone or a broken save may hold.
func strange() -> void:
	for odd: Variant in ["zz9", "a", "a9", "??a0", 7, null, [], {}, "A0", "a0b", NAN]:
		check(Friends.tidy_sewn(odd) in ["", "a0"], "%s is no patch" % [odd])
	check(Friends.tidy_sewn("a0".repeat(4000)).length() == 50, "a blanket has 25 patches at most")
	check(Friends.tidy_sewn("a0zzb8q1") == "a0b8", "what makes sense is kept")
	check(Friends.tidy_sewers(["n_fern", "Rude words", 4, "n_fern"]) == ["n_fern", "", "", "n_fern"], "a name that isn't known keeps its place")
	check(Friends.tidy_sewers("n_fern").is_empty() and Friends.tidy_sewers(range(500)).size() == Friends.MOST_SEWERS, "and there is room for eight")
	var story := Friends.story_of({"id": Friends.CUSHION, "by": 3, "built_utc": "soon", "sewn": [1]})
	check(story == {"by": [], "built_utc": 0.0, "sewn": ""}, "a cushion with a broken story is a plain one: %s" % [story])
	var plain := SewingModels.get_mesh(Friends.BLANKET, Friends.tidy_sewn("nonsense"))
	check(plain == SewingModels.get_mesh(Friends.BLANKET, ""), "a broken blanket is plain cloth")
	var places := {}
	for i in Friends.PATCHES:
		places[SewingModels.cell(i)] = true
	check(places.size() == Friends.PATCHES and places.keys().all(func(c: Vector2i) -> bool: return Rect2i(0, 0, 5, 5).has_point(c)), "every patch has a place of its own")
	for id: String in SewingModels.HEIGHT:
		var most := SewingModels.get_mesh(id, SewingModels.SAMPLE).surface_get_array_index_len(0) / 3
		check(most < 6500, "%s is light enough to draw: %d triangles" % [id, most])


func set_out() -> void:
	await gather(["ben", "cat", "dee"])
	var ann: Sim = phones.ann.sim
	for item: Dictionary in ann.state.home.items.filter(func(i: Dictionary) -> bool: return i.id in ["bench", "fire_ring", "rug", "tarp_shelter", "washing_line"]):
		ann.put_away(item)  # It is a small home, and this is about blankets.
	phones.ann.main.home.refresh()
	await friends_page("ann")
	await press("ann", "Build something together")
	await fits("ann", "what to build")
	await picture("ann", "what_to_build")
	await press("ann", "Patchwork blanket")
	check(not blanket().is_empty() and sewn() == "", "a plain cloth lies there: " + phones.ann.main.hud.toast_text())
	for cell: Vector2i in ann.cells(Friends.BLANKET, Sim.tile_of(blanket()), 0):
		check(ann.item_at(cell).is_empty(), "with nothing on it")
	await until(func() -> bool: return PEOPLE.all(func(who: String) -> bool: return not blanket(who).is_empty()), "everybody has it")
	await until(func() -> bool: return phones.ben.main.hud.toast_text().contains("blanket"), "and Ben is told")
	await picture("ann", "set_out")
	var things: int = ann.state.home.items.size()
	phones.ann.main.together.sewing.set_out()
	check(ann.state.home.items.size() == things, "a second one waits until this is done")


## One of the blanket's corners on somebody's screen, with nobody and nothing in front of it.
func corner_of(who: String) -> Vector2:
	var main: Node = phones[who].main
	var home: Home = main.here_home()
	var item := blanket(who)
	var best := Vector2(-1, -1)
	for x in range(-8, 9):
		for z in range(-8, 9):
			var at := on_screen(who, home.things[int(item.uid)].to_global(Vector3(x * 0.1, 0.05, z * 0.1)))
			if Rect2(20, 120, 350, 540).has_point(at) and company(who).at(at) == "" and not (away(who).on() and away(who).locals.has(at)) and main.hands.thing_at(at).get("uid") == item.uid and not main.together.button_has(at) \
					and not main.together.sewing.dyes_have(at) and main.screen_gap(main.person.global_position + Vector3(0, 0.9, 0), at) > 30.0:
				best = at
	return best


func sit_on_it(who: String) -> void:
	await calm(who)
	var view: Variant = phones[who].main.view
	var far: float = view.zoom
	view.zoom = 0.6  # Closer, since three others stand round it.
	await wait(0.5)
	for i in 3:  # A small crab may run in between, and is petted instead.
		await tap_clear(who, corner_of.bind(who), "", int(blanket(who).uid))
		await wait(0.2)
		if phones[who].main.walker.is_walking() or phones[who].main.walker._seated:
			break
	view.zoom = far
	await until(func() -> bool: return phones[who].main.person.action in Sewing.SITS and phones[who].main.walker._hop.is_empty(), who + " sits down on it")


func four_corners() -> void:
	for who: String in PEOPLE:
		await sit_on_it(who)
	await wait(0.5)
	var tiles := {}
	var home: Home = phones.ann.main.home
	var middle := home.thing_middle(Friends.BLANKET, Sim.tile_of(blanket()), 0, false)
	for who: String in PEOPLE:
		var main: Node = phones[who].main
		tiles[main.walker.tile] = true
		var to: Vector3 = middle - main.person.position
		var way: Vector3 = main.person.basis.z
		check(Vector2(to.x, to.z).normalized().dot(Vector2(way.x, way.z).normalized()) > 0.95, who + " faces the middle")
	check(tiles.size() == 4, "everybody has a corner")
	await until(func() -> bool: return blanket().get("by", []).size() == 4, "it grows by itself, by everybody's hand", 40.0)  # Whoever sat down first may have sewn two.
	check(int(blanket().by.size()) == 4, "with four names on it: %s" % [blanket().by])
	var marks := {}
	var glazes := {}
	for i in sewn().length() / 2:
		glazes[sewn()[i * 2]] = true
		marks[sewn()[i * 2 + 1]] = true
	check(marks.size() == 4 and glazes.size() == 4, "a colour and a mark for each: " + sewn())
	await until(func() -> bool: return PEOPLE.all(func(who: String) -> bool: return sewn(who) == sewn()), "every phone has the same patches")
	await picture("ben", "four_sewing")
	await near("ann", "four_sewing_near")
	await near("ann", "four_sewing_behind", 0.42, 2.2)


func colours() -> void:
	for who: String in ["ben", "ann"]:
		var s := sewing(who)
		await until(func() -> bool: return s._shown > 0.9 and s._lift < 1.0, who + " has colours to choose from")
		check(Rect2(0, 0, 390, 844).encloses(s._dyes.get_global_rect()), "they are on the screen")
		var free: Rect2 = Rect2(s._dyes.position, s._dyes.size)
		var hud: Hud = phones[who].main.hud
		check(not free.intersects(Rect2(hud.satchel.position, hud.satchel.size)) and not free.intersects(Rect2(phones[who].main.together._button.position, Vector2.ONE * Together.BUTTON)), "clear of the buttons")
		check(s._mark >= 0 and s._color >= 0, "one of them is " + who + "'s")
		var want := 6 if who == "ben" else 7
		await tap_at(who, s._dyes.position + Vector2(s._dyes.size.x * (want + 0.5) / 8.0, s._dyes.size.y * 0.5))
		check(s._color == want and phones[who].main.person.action in Sewing.SITS, "a touch chooses one, and nobody gets up")
		await until(func() -> bool: return ("gh"[want - 6] + str(s._mark)) in sewn(), "the next patch is that colour", 30.0)
	await picture("ben", "colours")
	var t: Together = phones.ann.main.together
	for odd: Variant in [null, 99, -4, "red", [], NAN, {}]:
		t._told("ben", "dye", {"c": odd})
	t._told("ben", "sewn", {"u": blanket().uid})
	check(t.sewing._dye.ben == 6, "nothing odd changes a colour")
	var b: Together = phones.ben.main.together
	for odd: Variant in [null, 99, "x", [], NAN]:
		b._told("ann", "dye", {"c": odd, "p": odd})
		b._told("ann", "sewn", {"u": odd})
	b._told("ann", "sewn", {"u": blanket().uid})
	check(b.sewing._cheered.is_empty() and b.sewing._color == 6, "nor cheers for a blanket that isn't done")


## A colour picked while the line is down is sewn once it is back.
func line_slips() -> void:
	var s := sewing("ben")
	await out_of_reach("ben", func() -> void: await tap_at("ben", s._dyes.position + Vector2(s._dyes.size.x * 5.5 / 8.0, s._dyes.size.y * 0.5)))
	check(s._color == 5 and sewing("ann")._dye.ben == 5, "Ben's new colour is what Ann sews: %d and %d" % [s._color, sewing("ann")._dye.ben])
	sewing("cat")._color = -1  # As if the first word of it had been lost.
	await out_of_reach("cat", func() -> void: pass)
	check(sewing("cat")._color == sewing("ann")._dye.cat, "and Cat hears again which is hers")


func ashore() -> void:
	phones.ann.main.ashore.go_down()
	await until(func() -> bool: return phones.ann.main.mode == phones.ann.main.Mode.SHORE, "Ann goes to the beach", 40.0)
	var had := sewn().length()
	await until(func() -> bool: return sewn().length() >= had + 4, "it goes on without her", 30.0)
	await until(func() -> bool: return sewn("ben") == sewn(), "and Ben sees it")
	phones.ann.main.ashore.go_up()
	await until(func() -> bool: return phones.ann.main.mode == phones.ann.main.Mode.HOME, "Ann comes back", 40.0)


func leaving() -> void:
	phones.cat.main.together.go_home()
	await until(func() -> bool: return not company("ann").people.has("cat"), "Cat goes home half way")
	check("Teal" in blanket().by.map(Friends.name_of), "and her name stays")
	var to := Vector2i(-1, -1)
	for i in 36:
		if can_touch_ground("ben", Vector2i(i % 6, i / 6)):
			to = Vector2i(i % 6, i / 6)
	await tap_tile("ben", to)
	await until(func() -> bool: return phones.ben.main.person.action == "" and not phones.ben.main.walker.is_walking(), "Ben gets up")
	await until(func() -> bool: return sewing("ben")._shown == 0.0, "and his colours go")


func kept() -> void:
	var ann: Sim = phones.ann.sim
	var was := sewn()
	var by: Array = blanket().by.duplicate()
	var read := SaveFile.decode(SaveFile.encode(ann.state))
	var there: Dictionary = read.home.items.filter(func(i: Dictionary) -> bool: return i.id == Friends.BLANKET)[0]
	check(there.sewn == was and there.by == by, "it is saved")
	ann.put_away(blanket())
	phones.ann.main.home.refresh()
	check(ann.next_stored(Friends.BLANKET).sewn == was, "put away with its patches")
	await until(func() -> bool: return blanket("ben").is_empty(), "and gone from Ben's view")
	sewing("ann").set_out()
	check(sewn() == was and blanket().by == by, "setting out a blanket brings the same one out")
	await until(func() -> bool: return sewn("ben") == was, "Ben sees it again")


func finished() -> void:
	var item := blanket()
	item.sewn = (sewn() + "e0c1a2f0h1b0g2d1".repeat(4)).left(48)
	phones.ann.main.home.refresh()
	sewing("dee").join()
	await until(func() -> bool: return phones.dee.main.person.action in Sewing.SITS, "Dee takes up the offer to sew")
	await until(func() -> bool: return Friends.is_sewn(sewn()), "Dee sews the last one", 30.0)
	for who: String in ["ann", "ben", "dee"]:
		await until(func() -> bool: return phones[who].sim.stored_count(Friends.CUSHION) == 1, who + " has a cushion, sewing or watching")
		var mine: Dictionary = phones[who].sim.next_stored(Friends.CUSHION)
		check(mine.sewn == sewn() and mine.by == blanket().by and float(mine.built_utc) > 0.0, who + "'s has the same patches")
		await until(func() -> bool: return phones[who].main.hud.toast_text().contains("cushion"), who + " is told")
	check(phones.cat.sim.stored_count(Friends.CUSHION) == 0, "Cat, who has gone, has none")
	var had := sewn()
	check(phones.dee.main.together.sewing.sits_on("dee").is_empty() and phones.ann.main.together.sewing.sits_on("dee").is_empty(), "there is no more to do")
	await wait(1.5)
	await picture("ann", "finished_cheer")
	await wait(6.0)
	if pictures != "":
		for who: String in ["dee", "ann"]:
			await tap_tile(who, Vector2i(0, 5) if who == "dee" else Vector2i(1, 5))
	await near("ann", "finished_near")
	check(sewn() == had and phones.ann.sim.stored_count(Friends.CUSHION) == 1, "and it stays as it is")
	sewing("ann")._tell_of(blanket())
	check(phones.ann.main.hud.toast_text().begins_with("Sewn by Fern, Pip, Teal and Hazel") or "Sewn by" in phones.ann.main.hud.toast_text(), phones.ann.main.hud.toast_text())
	await picture("ann", "whose")


func cushion() -> void:
	var main: Node = phones.ann.main
	var tile: Variant = Friends.room_for(main.sim, Friends.CUSHION, Vector2i(3, 4), company("ann").tiles("ann"))
	check(tile != null, "there is room for a cushion")
	if tile == null:
		return
	var item: Dictionary = main.sim.place_stored(Friends.CUSHION, tile, 0, main.clock.now())
	main.home.refresh()
	await until(func() -> bool: return away("ben").home.things.has(int(item.uid)), "Ben sees Ann's cushion")
	check(away("ben").sim.by_uid(int(item.uid)).sewn == item.sewn, "with its patches")
	await wait(1.0)
	await tap_thing("ann", int(item.uid))
	await until(func() -> bool: return main.hud.toast_text().begins_with("Sewn by"), "it says who made it")
	await near("ann", "cushion_near", 0.3)


## The visit is over, and there is another blanket, half made.
func alone() -> void:
	phones.ann.main.together.goodnight()
	for who: String in ["ben", "dee"]:
		await until(func() -> bool: return phones[who].main.mode == phones[who].main.Mode.HOME, who + " is home", 40.0)
	var item := blanket()
	item.sewn = "a0b1c2"
	item.by = ["n_pip", "n_fern", "n_teal"]
	phones.ann.main.home.refresh()
	await calm("ann")
	await sit_on_it("ann")
	await until(func() -> bool: return sewn().length() >= 8, "Ann goes on with it alone", 30.0)
	check(sewn().right(1) == "1" and item.by.size() == 3, "with the mark she had: " + sewn())
	check(sewing("ann")._shown > 0.9, "and has the colours")
	await picture("ann", "alone")
	await near("ann", "alone_near")
	var s := sewing("ann")
	await until(func() -> bool: return s._lift < 1.0, "the words go")
	await tap_at("ann", s._dyes.position + Vector2(s._dyes.size.x * 4.5 / 8.0, 20))
	check(s._dye.me == 4, "she can choose without company")
	phones.ann.main.save()
	var there: Dictionary = phones.ann.main.save_file.read().home.items.filter(func(i: Dictionary) -> bool: return i.id == Friends.BLANKET)[0]
	check(there.sewn == sewn(), "it is in her save")


## Something sewn or built that is left as a present keeps its story.
func parcel() -> void:
	var ann: Sim = phones.ann.sim
	var gift := {"kind": "stored", "id": Friends.CUSHION}.merged(Friends.story_of(phones.ben.sim.next_stored(Friends.CUSHION)))
	var left := Friends.leave_parcel(ann, gift, Vector2i(3, 3), "n_pip", 1000.0)
	check(not left.is_empty() and left.gift.sewn == gift.sewn, "a parcel holds the patches")
	Friends.open_parcel(ann, left)
	var got: Dictionary = ann.next_stored(Friends.CUSHION)
	check(got.sewn == gift.sewn and got.by == gift.by and got.built_utc == gift.built_utc, "and they are there when it is opened")
	left = Friends.leave_parcel(ann, {"kind": "stored", "id": "small_sandcastle", "by": ["n_pip", "Rude"], "built_utc": 77.0}, Vector2i(3, 3), "n_pip", 1000.0)
	check(left.gift.by == ["n_pip"] and left.gift.built_utc == 77.0, "a little sandcastle keeps its names")
	Friends.open_parcel(ann, left)


## A touch on a building site counts at once.
func builders() -> void:
	await gather(["ben", "cat"])
	for item: Dictionary in phones.ann.sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == Friends.BLANKET):
		phones.ann.sim.put_away(item)
	phones.ann.main.home.refresh()
	var t: Together = phones.ann.main.together
	t.start_building("sandcastle")
	await until(func() -> bool: return not phones.ben.main.together.site.is_empty(), "Ben sees where it goes")
	await calm("ben")
	await tap_site("ben")
	await until(func() -> bool: return "ben" in t.site.get("by", []), "Ben counts as soon as he sets out", 2.0)
	check(int(t.site.done) == 0, "before he has done anything")
	phones.ben.main.walker.stop()
	t._set_site({})
	t.party.tell("site", {})
	await until(func() -> bool: return phones.ben.main.together.site.is_empty(), "it is gone again")


## One castle is finished and another begun while Ben is out of reach.
func another_site() -> void:
	var t: Together = phones.ann.main.together
	var b: Together = phones.ben.main.together
	t.start_building("sandcastle")
	await until(func() -> bool: return not b.site.is_empty(), "Ben sees the first")
	var first := Friends.tile(t.site.tile)
	await out_of_reach("ben", func() -> void:
		t._set_site({})
		t.party.tell("site", {})
		Friends.finish(phones.ann.sim, Friends.new_site("sandcastle", first), ["n_fern"], phones.ann.main.clock.now())
		phones.ann.main.home.refresh()
		t.start_building("sandcastle"))
	check(not t.site.is_empty() and Friends.tile(t.site.tile) != first, "the second is somewhere else")
	var at: Vector3 = away("ben").home.thing_middle("sandcastle", Friends.tile(t.site.tile), 0, false)
	check(b._site_node.position.distance_to(at) < 0.05, "and Ben sees it where it is")


## Cat has helped, and her place is given up just before the last piece goes on. When she comes back her little one is there.
func gone_at_the_end() -> void:
	var t: Together = phones.ann.main.together
	t._count_in("cat")
	wire.cut["cat"] = true
	wire.drop("cat")
	await until(func() -> bool: return not t.party.people.has("cat") and phones.cat.main.mode == phones.cat.main.Mode.HOME, "Cat is gone", Party.HOLD + 10.0)
	var had: int = phones.cat.sim.stored_count("small_sandcastle")
	t.site.done = int(t.site.need) - 1
	t._help("me")
	check(t.site.is_empty(), "it is finished without her")
	wire.cut.clear()
	phones.cat.main.together.visit(t.door.code)
	await until(func() -> bool: return phones.cat.main.mode == phones.cat.main.Mode.VISITING and company("ann").people.has("cat"), "she comes back", 40.0)
	await until(func() -> bool: return phones.cat.sim.stored_count("small_sandcastle") == had + 1, "and has a little one")
	await wait(8.0)
	check(phones.cat.sim.stored_count("small_sandcastle") == had + 1 and t._owed.is_empty() and t._giving.is_empty(), "only one")


## More people than names fit, and two with the same one.
func many_names() -> void:
	var s := sewing("ann")
	s._forget()
	var item := {"id": Friends.BLANKET, "uid": 5, "by": ["n_pip"], "sewn": ""}
	phones.cat.main.sim.state.friends.name = "n_pip"
	phones.ann.main.together.party.people.cat.me.name = "n_pip"
	check(s._place_of(item, "cat") == 0 and s._place_of(item, "ben") == 1 and item.by == ["n_pip", "n_pip"], "two called Pip each have a mark: %s" % [item.by])
	check(s.sewers(item) == ["Pip", "the other Pip"], "and are told apart")
	item.by = ["n_teal", "n_teal", "n_teal", "n_teal", "n_teal", "n_teal", "n_teal", "n_teal"]
	item.uid = 6
	check(s._place_of(item, "ben") == Friends.MOST_SEWERS and item.by.size() == Friends.MOST_SEWERS, "a ninth is nobody in particular")
	s._tell_of(item)
