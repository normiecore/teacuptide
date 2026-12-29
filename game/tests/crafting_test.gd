extends "res://tests/walls_test.gd"
## Making something out of things the player made, by touch: the satchel says which part is missing and where it comes from,
## the thing can be kept in mind with its parts as steps, and which of one's own things go in is changed with one button.
## godot --headless --path game --fixed-fps 160 -s res://tests/crafting_test.gd

const LAMP := "pot_lamp"


func play() -> void:
	sim.state.bag.stored_items.clear()
	for step: String in ["made", "satchel", "hopes"]:
		sim.mark_seen(step)
	for id: String in [LAMP, "tiled_table", "hanging_garden"]:
		Patterns.learn(sim, id, main.clock.now())
	sim.state.bag.materials = {"wax": 1, "bark": 1, "driftwood": 9, "planks": 6, "rope": 2}
	await short_of_a_pot()
	await kept_in_mind()
	await another_pot()
	await as_a_present()


func vessel(id: String, form: String, glaze: String) -> Dictionary:
	return {"id": id, "from_place": "long_sand", "skin": null, "look": {"rings": Pottery.form(form), "glaze": glaze, "bands": []}}


func laid(id: String) -> Dictionary:
	var at: int = main.hud.cloth.things.find_custom(func(t: Dictionary) -> bool: return t.id == id)
	return main.hud.cloth.things[at] if at >= 0 else {}


func more(what: String) -> void:
	if main.satchel.tucked.has(what):  # On the card behind Details.
		var says: String = main.satchel.tucked[what]
		await more("details")
		await wait(0.8)
		await tap_at(main.hud._sheet.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == says)[0].get_global_rect().get_center())
		await wait(0.3)
		return
	var box: Rect2 = main.hud.cloth.more_box(what)
	await tap_at(main.hud.cloth.position + box.get_center())
	await wait(0.3)


func short_of_a_pot() -> void:
	main.satchel.open("making", LAMP)
	await wait(0.6)
	var t := laid(LAMP)
	check(t.get("cost", {}).get("of:clay_teapot") == 1 and main.hud.cloth.purse_of.get("of:clay_teapot") == 0, "the lamp shows it wants a pot: %s" % [t.get("cost")])
	check(t.short == "1 pot more" and main.hud.cloth.act.says == "Needs 1 pot", "and says so: %s, %s" % [t.short, main.hud.cloth.act])
	await tap_act()
	await wait(0.2)
	check(main.hud.cloth.open and main.words.home.part_where.clay_teapot in shown_words(), "a touch says where one comes from: %s" % shown_words())
	await picture("short")


func shown_words() -> String:
	return main.hud._said.text if main.hud.get("_said") is Label else str(main.hud.said_last if main.hud.get("said_last") != null else "")


func kept_in_mind() -> void:
	check(main.hud.cloth.more.has("mind") or main.satchel.tucked.has("mind"), "it can be kept in mind")
	await more("mind")
	await wait(1.2)
	check(sim.state.hope == "craft:" + LAMP and Hopes.now(sim).id == "hope_craft", "it is at the top: %s" % [Hopes.now(sim)])
	await picture("top")
	var task: Array = Tasks.open(sim, main.words).filter(func(a: Dictionary) -> bool: return a.id == "craft")
	check(task.size() == 1 and task[0].steps.size() == 4 and task[0].steps.filter(func(s: Dictionary) -> bool: return s.done).size() == 2, "In mind has its parts as steps: %s" % [task])
	main.hopes.open_page()
	await wait(0.8)
	main.crabs.book.unroll("craft")
	check(main.crabs.book._unrolled == Quests.HOME, "it is a step of doing up the place")
	await wait(0.4)
	await picture("mind")
	main.crabs.close_book()
	await wait(0.4)


func another_pot() -> void:
	sim.state.bag.stored_items.append_array([vessel("clay_vase", "vase", "banksia"), vessel("clay_jug", "jug", "white")])
	check(Hopes.now(sim).id == "hope_make", "with a pot it can be made: %s" % [Hopes.now(sim)])
	main.satchel.open("making", LAMP)
	await wait(1.0)
	check(main.hud.cloth.act.says == main.words.satchel.make and (main.hud.cloth.more.has("parts") or main.satchel.tucked.has("parts")), "there are two to choose from: %s %s" % [main.hud.cloth.act, main.hud.cloth.more])
	var before: String = laid(LAMP).get("paint", "")
	await picture("one")
	await more("parts")
	await wait(0.6)
	check(laid(LAMP).get("paint", "") != before, "the picture shows the other")
	await picture("other")
	var want: String = Layered.chosen(sim, LAMP)[0]
	await tap_act()
	await wait(0.6)
	var left: Array = sim.state.bag.stored_items.map(func(i: Dictionary) -> String: return i.id)
	print("made: ", want, left, sim.state.home.items.map(func(i: Dictionary) -> String: return i.id), main.hands.busy(), main.hud.cloth.open)
	var made: Array = (sim.state.bag.stored_items + sim.state.home.items).filter(func(i: Dictionary) -> bool: return i.id == LAMP)
	check(made.size() == 1 and Sim.look_key(made[0].parts[0]) == want, "it is made of the one that was chosen: %s, %s" % [want, made])


func as_a_present() -> void:
	sim.state.bag.stored_items = [vessel("clay_vase", "vase", "banksia")]
	sim.state.bag.materials.merge({"wax": 1, "bark": 1}, true)
	check(sim.make(LAMP), "another is made")
	var own: Dictionary = sim.next_stored(LAMP).duplicate(true)
	var line: Dictionary = Presents.in_satchel(sim).filter(func(l: Dictionary) -> bool: return l.id == LAMP)[0]
	var pieces := Presents.take(sim, [{"kind": "stored", "id": LAMP, "key": line.key}])
	var gift := Presents.tidy(sim.content, JSON.parse_string(JSON.stringify(Presents.from_pieces(sim.content, pieces))))
	Presents.receive(sim, Presents.lines(gift)[0])
	var got: Dictionary = sim.next_stored(LAMP)
	check(FurnitureModels.dye_of(got) == FurnitureModels.dye_of(own), "a friend gets it on the same pot: %s" % [got])
	sim.state.bag.stored_items = [got]
	Layered.give_back(sim, got)
	check(sim.stored_count("clay_vase") == 1, "and can take the pot out of it")
