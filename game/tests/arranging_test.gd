extends "res://tests/home_base.gd"
## Arranging flowers at the workbench (core/arranging.gd, play/arranging.gd): the rules first, then by touch alone.
## godot --headless --path game -s res://tests/arranging_test.gd [-- FOLDER, and a real display, for pictures]


func play() -> void:
	for part: String in OS.get_environment("ONLY").split(",") if OS.has_environment("ONLY") else ["order", "stems", "ladder", "old_vase", "sending", "mended", "drawn", "by_hand", "at_home", "bouquet", "fits"]:
		await call(part)


func flowers() -> FlowerBench:
	return main.furniture.sets.craft.flowers


func page() -> ArrangingPage:
	return flowers().page


func in_bag(id := "clay_pot", how := "pot") -> Dictionary:
	var look := {"rings": Pottery.form(how, "pot"), "glaze": "white", "ware": Wares.PLAIN}
	sim.state.bag.stored_items.append({"id": id, "from_place": "long_sand", "skin": null, "look": look})
	return sim.state.bag.stored_items[-1]


func fresh(stems := 0) -> void:
	sim.state.home.items = []
	sim.state.bag.stored_items = []
	sim.state.bag.gifts = {"pigface": 5, "ginger": 5, "beach_glory": 5, "sea_daisy": 6, "nest_fern": 5, "silver_grass": 4, "coast_rosemary": 3, "banksia": 3}
	sim.state.flowers = {"stems": stems, "back": {}}
	sim.state.unfold.known.flowers = {"t": main.clock.now()}
	sim.mark_seen("flowers_told")
	main.home.refresh()


func all_of(id: String) -> int:
	var n := Arranging.have(sim, id)
	for item: Dictionary in Rooms.items(sim) + sim.state.bag.stored_items:
		n += Arranging.stems(item).filter(func(s: Dictionary) -> bool: return s.id == id).size()
	return n


# --- The rules ----------------------------------------------------------------------------------------------------


func order() -> void:
	fresh()
	sim.state.unfold.known.erase("flowers")
	sim.state.erase(Arranging.READY)
	in_bag()
	Arranging.notice(sim)
	check(not sim.seen(Arranging.READY), "without a bench there is nowhere to do it")
	put("workbench", Vector2i(2, 2))
	sim.state.bag.gifts = {"pigface": 2, "nest_fern": 9}
	Arranging.notice(sim)
	check(not sim.seen(Arranging.READY), "two flowers aren't enough")
	sim.state.bag.gifts.pigface = 3
	Arranging.notice(sim)
	check(sim.seen(Arranging.READY) and not Arranging.can(sim), "three are, and then it waits for its turn")
	check(Deeds.met(sim, Unfold.PARTS.flowers.after), "its turn can come")
	Unfold.met_alone(sim, "flowers", main.clock.now())
	check(Arranging.can(sim), "and now it can be done")


func stems() -> void:
	fresh()
	var pot := in_bag()
	var a := Arranging.stem("pigface", 0.5, 0.3, 0.3, 0.2)
	var b := Arranging.stem("ginger", 2.5, 0.3, 0.3, 0.2)
	check(Arranging.set_stems(sim, pot, [a, b]) and Arranging.have(sim, "pigface") == 4 and Arranging.have(sim, "ginger") == 4, "stems come out of the satchel")
	check(Arranging.set_stems(sim, pot, [b]) and Arranging.have(sim, "pigface") == 5, "and go back")
	sim.state.bag.gifts.ginger = 1
	check(not Arranging.set_stems(sim, pot, [b, b, b, b]) and Arranging.stems(pot).size() == 1 and Arranging.have(sim, "ginger") == 1, "what isn't there can't be put in, and nothing changes")
	check(Arranging.empty(sim, pot) == ["ginger"] and not pot.look.has("stems") and Arranging.have(sim, "ginger") == 2, "emptied, it is a pot as before")
	var rim := Arranging.mouth("clay_pot", pot.look)
	for i in 40:
		var head := Vector3(randf_range(-0.35, 0.35), rim.x + randf_range(0.15, 0.4), randf_range(-0.35, 0.35))
		var end: Vector3 = Arranging.path(rim, Arranging.to_reach(rim, "pigface", head))[3]
		check(end.distance_to(head) < 0.06, "a stem goes where it is let go: %s, not %s" % [end, head])


func ladder() -> void:
	fresh()
	var pot := in_bag()
	check(Arranging.most(sim) == 3 and not "nest_fern" in Arranging.offered(sim), "three stems at first, and flowers alone")
	var one := func(id: String) -> Dictionary: return Arranging.stem(id, 0.0, 0.3, 0.3, 0.0)
	Arranging.set_stems(sim, pot, [one.call("pigface"), one.call("pigface"), one.call("ginger")])
	Arranging.finish(sim, pot, [])
	check(Arranging.count(sim) == 3, "three stems count three")
	for i in 6:
		Arranging.empty(sim, pot)
		Arranging.set_stems(sim, pot, [one.call("pigface"), one.call("pigface"), one.call("ginger")])
		Arranging.finish(sim, pot, [])
	check(Arranging.count(sim) == 3, "the same three over and over don't count again (%d)" % Arranging.count(sim))
	Arranging.set_stems(sim, pot, [one.call("sea_daisy"), one.call("pigface"), one.call("ginger")])
	Arranging.finish(sim, pot, [one.call("pigface"), one.call("pigface"), one.call("ginger")])
	check(Arranging.count(sim) == 4 and sim.state.flowers.back == {"pigface": 1}, "one new one among them does: %s" % sim.state.flowers)
	sim.state.flowers.stems = 8
	var before := Arranging.stems(pot).duplicate(true)
	Arranging.set_stems(sim, pot, before + [one.call("banksia")])
	check(Arranging.finish(sim, pot, before).map(func(s: Dictionary) -> String: return s.id) == ["green"], "the ninth opens ferns and grass")
	check(Arranging.most(sim) == 5 and "nest_fern" in Arranging.offered(sim), "and five stems")
	check(Arranging.ahead(sim).map(func(s: Dictionary) -> String: return s.id) == ["cut", "paper"], "then come these: %s" % [Arranging.ahead(sim)])
	sim.state.flowers.stems = 130
	sim.state.bag.keepsakes = ["k_blue_feather"]
	Arranging.set_stems(sim, pot, [one.call("k_blue_feather"), one.call("shells")] if Arranging.have(sim, "shells") else [one.call("k_blue_feather")])
	check(not "k_blue_feather" in sim.state.bag.keepsakes and Arranging.holds(sim, "k_blue_feather"), "a feather stands in it")
	check(Arranging.ahead(sim).is_empty(), "nothing is promised that isn't built")


## A vase with one flower, from before any of this.
func old_vase() -> void:
	fresh()
	var vase := put("clay_vase", Vector2i(2, 2))
	vase.look = {"rings": Pottery.form("vase", "vase"), "glaze": "white", "ware": Wares.PLAIN, "flower": "sea_daisy"}
	sim.state.erase("flowers")
	Arranging.ensure(sim)
	check(Arranging.count(sim) == 1, "a flower that stood in a vase before has counted")
	check(ArrangementModels.mesh("clay_vase", vase.look) != null, "it is drawn")
	Arranging.open_up(vase)
	check(not vase.look.has("flower") and Arranging.stems(vase).size() == 1 and Arranging.stems(vase)[0].id == "sea_daisy", "it is a stem among others now")
	Arranging.empty(sim, vase)
	check(Arranging.have(sim, "sea_daisy") == 7 and not vase.look.has("stems"), "and can be had back")


## What a friend's phone sends is not to be trusted, and what we send arrives whole.
func sending() -> void:
	fresh(24)
	var pot := in_bag()
	Arranging.set_stems(sim, pot, [Arranging.stem("ginger", 0.4, 0.3, 0.4, 0.1), Arranging.stem("nest_fern", 2.0, 1.0, 0.1, 0.6)])
	var wild := [{"id": "ginger", "turn": 1e30, "lean": "far", "long": -4, "bend": 9}, {"id": "../x"}, 7, {"id": 3}]
	for i in 40:
		wild.append({"id": "pigface", "turn": i})
	var tidy := Arranging.tidy(wild)
	check(tidy.size() == Arranging.LIMIT and tidy.all(func(s: Dictionary) -> bool: return Arranging.is_known(s.id) and s.long >= Arranging.SHORT[0] and s.long <= Arranging.TALL[1] and s.lean <= Arranging.LEAN and absf(s.bend) <= 1.0), "only what can be drawn comes in: %s" % [tidy[0]])
	check(Arranging.tidy(JSON.parse_string(JSON.stringify(pot.look.stems))) == pot.look.stems, "an arrangement comes through as it was sent")
	# There and back again.
	var stems := str(pot.look.stems)
	var there := Sim.new(sim.content, 3)
	there.start_new(main.clock.now())
	for ends: Array in [[sim, there], [there, sim]]:
		var line: Dictionary = Presents.in_satchel(ends[0]).filter(func(l: Dictionary) -> bool: return l.id == "clay_pot")[0]
		check(Presents.held(ends[0], line) == 1, "it can be given")
		var off := Friends.send_off(ends[0], line)
		var gift: Dictionary = off.get("gift", {})
		check(not gift.is_empty() and Presents.lines(gift).size() == 1, "it goes: %s" % [gift])
		var sent: Dictionary = JSON.parse_string(JSON.stringify(gift))
		check(sent.kind == Presents.ARRANGED, "marked, so that a game from before keeps its hands off it")
		check(Presents.can_be_given(sim.content, sent), "and is taken in")
		Friends.settle(ends[0], off, true)
		check(not ends[0].state.bag.stored_items.any(Arranging.holds_any), "it has left")
		Friends.open_parcel(ends[1], Friends.leave_parcel(ends[1], sent, Vector2i(3, 3), "n_fern", main.clock.now()))
		var got: Array = ends[1].state.bag.stored_items.filter(Arranging.holds_any)
		check(got.size() == 1 and str(Arranging.stems(got[0])) == stems and got[0].look.glaze == "white", "and arrives whole: %s" % [got])
	var crowd: Dictionary = {"kind": Presents.ARRANGED, "id": "clay_pot", "look": pot.look.merged({"stems": wild}, true)}
	check(Presents.lines(Presents.tidy(sim.content, crowd))[0].look.stems.size() == Arranging.LIMIT, "too many from another phone are cut down")
	check(not Presents.can_be_given(sim.content, {"kind": "arranged", "id": "nothing_known", "look": {}}), "something else dressed up as one isn't taken")


func mended() -> void:
	var look := {"stems": [{"id": "from_a_newer_game", "turn": 1.0, "lean": 0.2, "long": 0.3, "bend": 0.0, "bow": "red"}, 5, {"id": "ginger", "turn": "x"}]}
	var said := PackedStringArray()
	Arranging.mend_look(look, "a pot", said)
	check(look.stems.size() == 2 and look.stems[0].bow == "red" and look.stems[1].turn == 0.0 and said.size() > 1, "broken stems are mended and newer ones left alone: %s" % [look])


func drawn() -> void:
	var look := {"rings": Pottery.form("pot", "pot"), "glaze": "white", "ware": Wares.PLAIN, "stems": []}
	for id: String in Arranging.FLOWERS + Arranging.GREENS + Arranging.STUFF + Arranging.FINDS:
		var alone := ArrangementModels.stems(Vector2(0.4, 0.2), [Arranging.stem(id, 1.0, 0.3, 0.4, 0.1)])
		check(alone != null and alone.get_faces().size() / 3 < 1400, "%s is drawn, and lightly (%d)" % [id, alone.get_faces().size() / 3 if alone else 0])
	for i in 9:
		look.stems.append(Arranging.next_place(look.stems, ["ginger", "beach_glory", "nest_fern", "coast_rosemary", "sea_daisy"][i % 5], false))
	var all := ArrangementModels.mesh("clay_pot", look)
	print("nine stems and their pot: %d triangles" % [all.get_faces().size() / 3])
	check(all.get_surface_count() == 1 and all.get_faces().size() / 3 < 6500, "nine stems are one light draw")
	check(all.get_meta("simpler", {}).size() > 1, "with simpler copies for further off")


# --- By touch -----------------------------------------------------------------------------------------------------


func well(id: String) -> Vector2:
	var i := page().ids.find(id)
	page()._slide = clampf(i * ArrangingPage.EACH - 150.0, 0.0, page()._farthest())
	return page().slot(i).get_center()


## Slides a flower out of the tray to a point beside or over the rim, in points on the screen.
func bring_up(id: String, off: Vector2) -> void:
	var rim: Vector2 = page().project.call(Vector3(0, page().rim.x, 0))
	await drag(well(id), rim + off + Vector2(0, ArrangingPage.ABOVE))
	await process_frame


func head_of(i: int) -> Vector2:
	return page().project.call(Arranging.path(page().rim, page().stems[i])[3])


func by_hand() -> void:
	fresh()
	put("workbench", Vector2i(2, 2))
	await tap_thing("workbench", Vector3(-0.5, 0.8, 0))
	await until(func() -> bool: return main.furniture.sets.craft.making != null, "the bench is worked at")
	await wait(1.5)
	await picture("way_in")
	await tap_at(main.furniture.sets.craft.making.flowers_middle())
	await until(func() -> bool: return page() != null, "the flowers are beside it")
	await wait(1.5)
	check(page().pots.is_empty() and page().help != "", "without a pot it says where one comes from")
	await tap_at(page().closer())
	await until(func() -> bool: return page() == null, "the round button closes it")
	await wait(1.5)
	in_bag("clay_bowl", "bowl")
	in_bag()
	flowers().open(thing("workbench"))
	await until(func() -> bool: return page() != null, "at the bench again")
	await wait(1.5)
	check(page().choosing and page().pots.size() == 2, "two pots to choose from")
	await picture("pots")
	await tap_at(page().slot(0).get_center())
	await wait(0.6)
	check(not page().choosing and flowers()._item.id == "clay_pot", "the one that was touched is on the bench")
	await picture("empty")
	var had := all_of("ginger")
	await bring_up("ginger", Vector2(0, -110))
	check(page().stems.size() == 1 and Arranging.have(sim, "ginger") == had - 1, "a flower is slid into the pot: %s" % [page().stems])
	await bring_up("pigface", Vector2(70, -50))
	check(page().stems.size() == 2, "and another")
	if page().stems.size() < 2:
		return
	check(head_of(1).x > head_of(0).x + 40.0, "it leans the way it was let go")
	check(head_of(1).distance_to(page().project.call(Vector3(0, page().rim.x, 0)) + Vector2(70, -50)) < 14.0, "its head is where the finger let it go")
	await picture("two")
	var before := head_of(1)
	var stood := str(page().stems)
	await drag(before, before + Vector2(-30, -40))
	check(page().stems.size() == 2 and head_of(1).distance_to(before + Vector2(-30, -40)) < 20.0, "a stem is slid somewhere else")
	await tap_at(page().undo_middle())
	await process_frame
	check(str(page().stems) == stood, "Undo puts it back")
	var turn := flowers()._turned
	await drag(Vector2(60, 250), Vector2(140, 250))
	await wait(0.6)
	check(absf(flowers()._turned - turn) > 0.4 and page().stems.size() == 2, "a slide beside it turns it")
	await tap_at(head_of(1))
	await process_frame
	check(page().stems.size() == 1 and Arranging.have(sim, "pigface") == 5, "a touch on a stem has it back in the satchel")
	await tap_at(page().undo_middle())
	await process_frame
	check(page().stems.size() == 2 and Arranging.have(sim, "pigface") == 4, "and Undo puts it in again")
	await drag(head_of(1), Vector2(200, page().row_box().get_center().y))
	check(page().stems.size() == 1, "slid into the tray, it is back there too")
	await tap_at(well("sea_daisy"))
	await tap_at(well("sea_daisy"))
	check(page().stems.size() == 3, "a touch on one in the tray puts it in by itself")
	await tap_at(well("sea_daisy"))
	check(page().stems.size() == 3 and page().help != "", "a fourth doesn't fit yet, and it says so")
	var slid := page()._slide
	page()._slide = 0.0
	await drag(Vector2(300, page().row_box().get_center().y), Vector2(120, page().row_box().get_center().y))
	check(page()._slide > 60.0 and page().stems.size() == 3, "the row slides")
	await tap_at(page().ask_box().get_center())
	check("0" in page().help, "? says how it goes on")
	var kept := page().stems.duplicate(true)
	await tap_at(page().keep_box().get_center())
	await until(func() -> bool: return page() == null, "Keep it does")
	await wait(1.6)
	check(Arranging.count(sim) == 3, "three new stems have counted")
	var pot: Dictionary = sim.state.bag.stored_items.filter(func(i: Dictionary) -> bool: return i.id == "clay_pot")[0]
	check(str(Arranging.stems(pot)) == str(kept), "it is in the satchel, flowers and all")
	check(not main.hud.framing and main.person.visible and main.hud.satchel_shown(), "the game goes on")
	# Leaving in the middle.
	flowers().open(thing("workbench"))
	await until(func() -> bool: return page() != null, "at the bench again")
	await wait(1.5)
	await tap_at(page().slot(0).get_center())
	await wait(0.5)
	page().lift(0)
	await tap_at(Vector2(40, 120))
	await until(func() -> bool: return page() == null, "a touch on the world leaves")
	check(Arranging.stems(pot).size() == 2 and all_of("ginger") == had, "what was in it is still in it, and nothing is lost")
	await wait(1.5)


## One that stands on the ground, and on a table.
func at_home() -> void:
	fresh(24)
	put("workbench", Vector2i(2, 2))
	var pot := in_bag()
	Arranging.set_stems(sim, pot, [Arranging.stem("ginger", 0.4, 0.3, 0.4, 0.1), Arranging.stem("nest_fern", 2.0, 1.0, 0.1, 0.6)])
	var there := sim.place_stored("clay_pot", Vector2i(4, 3), 0, main.clock.now())
	check(Arranging.stems(there).size() == 2, "set down, the flowers are in it")
	main.home.refresh()
	await tap_thing("clay_pot", Vector3(0, 0.25, 0))
	await touch_button("flowers")
	await until(func() -> bool: return page() != null, "it is taken to the bench")
	await wait(1.5)
	check(page().stems.size() == 2 and not main.home.things[int(there.uid)].visible, "it is on the bench and not on the ground")
	await reload()
	there = sim.by_uid(int(there.uid))
	check(Arranging.stems(there).size() == 2, "closing the game with it on the bench loses nothing")
	await wait(1.0)
	await tap_thing("clay_pot", Vector3(0, 0.25, 0))
	await touch_button("take")
	await until(func() -> bool: return not Arranging.holds_any(there), "they can all be taken out")
	check(Arranging.have(sim, "ginger") == 5, "and are in the satchel")
	# On a table.
	var second := in_bag("clay_bowl", "bowl")
	Arranging.set_stems(sim, second, [Arranging.stem("pigface", 0.4, 0.3, 0.1, 0.1)])
	var table := put("table", Vector2i(5, 5))
	var key: String = Shelf.pots_in_satchel(sim).filter(func(p: Array) -> bool: return Arranging.holds_any(p[1]))[0][0]
	var place := Shelf.first_free(table, "stored")
	check(place >= 0 and Shelf.set_at(sim, table, place, "stored", key), "a table takes a bowl of flowers")
	check(Shelf.pots(table).values().any(Arranging.holds_any), "with the flowers in it")
	main.home.refresh()
	await wait(0.5)
	await picture("table")
	table = thing("table")
	Shelf.take_at(sim, table, place)
	check(sim.state.bag.stored_items.any(Arranging.holds_any) and Shelf.pots(table).is_empty(), "and gives it back as it was")


## No pot, but paper and a bow, both paid for and both given back.
func bouquet() -> void:
	fresh(49)
	put("workbench", Vector2i(2, 2))
	check(not Arranging.knows(sim, Arranging.PAPER) and Arranging.knows(sim, Arranging.CUT), "a bouquet comes after fifty stems")
	sim.state.flowers.stems = 50
	sim.state.bag.materials = {"bark": 1, "reeds": 1, "fibre": 3}
	var one := Bouquets.begin(sim)
	Arranging.set_stems(sim, one, [Arranging.stem("sea_daisy", 0.4, 0.3, 0.3, 0.1), Arranging.stem("pigface", 2.4, 0.3, 0.3, 0.1)])
	check(Bouquets.papers(sim, one) == ["", "bark", "fibre"], "only paper there is enough for: %s" % [Bouquets.papers(sim, one)])
	check(Bouquets.put_paper(sim, one, "bark") and Bouquets.tie(sim, one, "pigface"), "wrapped and tied")
	check(int(sim.state.bag.materials.bark) == 0 and int(sim.state.bag.materials.fibre) == 2, "for one bark and one long grass")
	check(Bouquets.put_paper(sim, one, "fibre") and int(sim.state.bag.materials.bark) == 1 and int(sim.state.bag.materials.fibre) == 0, "the old paper is handed back")
	check(Bouquets.tie(sim, one, Bouquets.PLAIN) and int(sim.state.bag.materials.fibre) == 0, "another colour costs nothing")
	check(not Bouquets.put_paper(sim, one, "reeds") and Bouquets.paper(one) == "fibre", "one reed is no paper, and nothing changes")
	var sent := Friends._tidy_look({"id": Bouquets.ID, "look": one.look.merged({"rings": [], "x": 3})})
	check(sent.paper == "fibre" and sent.bow == Bouquets.PLAIN and sent.stems.size() == 2 and not sent.has("x"), "a friend gets all of it: %s" % [sent])
	check(not Friends._tidy_look({"id": Bouquets.ID, "look": {"paper": "gold", "bow": 4}}).has("paper"), "and nothing that can't be drawn")
	Arranging.empty(sim, one)
	check(Bouquets.sweep(sim, one) and sim.state.bag.stored_items.is_empty() and int(sim.state.bag.materials.fibre) == 3, "taken apart, everything is back and no empty one is left")
	# By touch.
	flowers().open(thing("workbench"))
	await until(func() -> bool: return page() != null, "at the bench")
	await wait(1.0)
	if page().choosing:
		await tap_at(page().slot(0).get_center())
	await wait(0.5)
	check(page().extras == ["paper", "bow"], "paper and a bow lie where another pot would")
	for id: String in ["sea_daisy", "pigface", "ginger", "beach_glory"]:
		await tap_at(page().slot(page().ids.find(id)).get_center())
	check(page().stems.size() == 4, "four stems in it")
	await tap_at(page().extra_box(0).get_center())
	await tap_at(page().extra_box(1).get_center())
	await tap_at(page().extra_box(1).get_center())
	await wait(0.5)
	await picture("bouquet_bench")
	await tap_at(page().keep_box().get_center())
	await until(func() -> bool: return page() == null, "kept")
	var kept: Array = sim.state.bag.stored_items.filter(Bouquets.is_one)
	check(kept.size() == 1 and Bouquets.paper(kept[0]) == "bark" and Bouquets.bow(kept[0]) == "sea_daisy", "in the satchel, as it was: %s" % [kept])
	check(Presents.stays(sim, "stored", Bouquets.ID, kept[0]) == "", "and it can be given")
	await wait(1.5)
	var table := put("table", Vector2i(5, 5))
	check(Shelf.set_at(sim, table, 1, "stored", Sim.look_key(kept[0])), "or stood on a table")
	Shelf.take_at(sim, table, 1)
	var down := sim.place_stored(Bouquets.ID, Vector2i(4, 3), 0, main.clock.now())
	main.home.refresh()
	await wait(0.5)
	await picture("bouquet")
	check(not down.is_empty() and Arranging.holds_any(down), "or put down")
	flowers()._take_all(int(down.uid))
	await wait(1.0)
	check(not sim.state.home.items.any(Bouquets.is_one) and sim.state.bag.stored_items.is_empty() and int(sim.state.bag.materials.bark) == 1, "taken apart where it stands, nothing is left over")
	flowers().open(thing("workbench"))
	await until(func() -> bool: return page() != null, "at the bench again")
	await wait(1.0)
	if page().choosing:
		await tap_at(page().slot(0).get_center())
	flowers().leave()
	await wait(1.0)
	check(sim.state.bag.stored_items.is_empty(), "leaving with nothing in it leaves nothing")


func reload() -> void:
	main.save()
	var path: SaveFile = main.save_file
	main.queue_free()
	await process_frame
	await process_frame
	main = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = path
	root.add_child(main)
	sim = main.sim
	await until(func() -> bool: return main.mode == main.Mode.HOME, "the saved home opens")
	main.ideas_on = false
	main.nipper.body.visible = false
	await wait(3.0)


## Every phone, at the largest text too.
func fits() -> void:
	fresh(24)
	in_bag()
	in_bag("clay_bowl", "bowl")
	put("workbench", Vector2i(2, 2))
	flowers().open(thing("workbench"))
	await until(func() -> bool: return page() != null, "at the bench")
	var was := Paper.text
	for screen: Vector2 in [Vector2(320, 568), Vector2(375, 667), Vector2(390, 844), Vector2(440, 956)]:
		for text: float in Paper.SIZES:
			Paper.text = text
			var it := page()
			it.set_anchors_preset(Control.PRESET_TOP_LEFT)
			it.size = screen
			it.tools = ["tall", "short", "bend"]
			var where := "%s at %.2f" % [screen, text]
			var boxes := [it.ask_box(), it.keep_box(), it.other_box(), it.row_box(), it.step_box(0)] + range(3).map(func(i: int) -> Rect2: return it.tool_box(i))
			for box: Rect2 in boxes:
				check(Rect2(Vector2.ZERO, screen).grow(0.5).encloses(box) and minf(box.size.x, box.size.y) >= 44.0, "%s: %s is on the screen and large enough" % [where, box])
			for i in boxes.size():
				for k in i:
					check(not (boxes[i] as Rect2).grow(-0.5).intersects(boxes[k]), "%s: %s and %s don't cover each other" % [where, boxes[i], boxes[k]])
			check(it.undo_middle().distance_to(it.closer()) > Arrange.SIZE + Tray.CLOSER, "%s: Undo is clear of the closer" % where)
	Paper.text = was
	page().set_anchors_preset(Control.PRESET_FULL_RECT)
	flowers().leave()
	await wait(1.0)
