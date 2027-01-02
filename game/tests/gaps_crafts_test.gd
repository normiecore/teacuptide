extends "res://tests/undo_play_test.gd"
## Small untruths and dead ends around making: what the wheel takes, what the bench promises, and what a machine still holds
## when it is put away.


func _init() -> void:
	if OS.get_environment("ONLY").get_slice_count(",") != 1 or OS.get_environment("ONLY") == "":  # The file this goes on from has asked for its own.
		OS.set_environment("ONLY", ",".join(["the_wheel_takes_clay", "a_vase_is_called_one", "what_waits_for_the_kiln", "a_machine_put_away_when_done", "a_rug_without_grass", "the_bench_tells_the_truth", "what_a_material_leads_to"]))


func craft() -> Node:
	return main.furniture.sets.craft


func stuff(of: Dictionary) -> void:
	sim.state.bag.materials = {"driftwood": 0, "stone": 0, "fibre": 0}.merged(of, true)
	for m: String in of:
		sim.state.bag.material_sources.get_or_add(m, "long_sand")


func case_the_wheel_takes_clay() -> void:
	await open_home(garden([["potters_wheel", 2, 2]], []))
	stuff({"clay": 2, "stone": 1})
	Pottery.fire(sim, {})
	check(int(sim.state.bag.materials.stone) == 1 and int(sim.state.bag.materials.clay) == 2, "the first came with the wheel")
	Pottery.fire(sim, {})
	check(int(sim.state.bag.materials.stone) == 0 and int(sim.state.bag.materials.clay) == 2, "stones go first")
	await tap_at(await spot(int(thing("potters_wheel").uid)))
	await until(func() -> bool: return craft().potting != null, "with clay and no stones there is something to shape", 15.0)
	craft().potting.kept.emit()
	await wait(1.5)
	check(int(sim.state.bag.materials.clay) == 1 and craft().potting == null, "a lump of clay makes a pot")
	stuff({})
	check(not Pottery.can_pay(sim) and Pottery.fire(sim, {}).is_empty(), "with neither there is no pot")
	stuff({"clay": 1, "fibre": 2})
	check(Pottery.can_pay(sim, "nest") and not Pottery.fire(sim, {}, "nest").is_empty() and int(sim.state.bag.materials.fibre) == 0, "a nest of clay takes grass as well")


func case_a_vase_is_called_one() -> void:
	await open_home(garden([["potters_wheel", 2, 2]], []))
	stuff({"stone": 3})
	await tap_at(await spot(int(thing("potters_wheel").uid)))
	await until(func() -> bool: return craft().potting != null, "the wheel is sat at", 15.0)
	var page: Potting = craft().potting
	page.make("pot")
	await wait(1.5)
	check(page.name_of("pot") == "Pot" and Pottery.becomes(page.clay()) == "clay_pot", "wide enough for a plant, it is a pot")
	page.rings = Pottery.settle(craft().Models.SOME_VASE.rings)
	check(page.name_of("pot") == "Vase" and Pottery.becomes(page.clay()) == "clay_vase", "with a narrow neck it is a vase, and called one before it is kept")
	page.done.emit()
	await wait(1.0)


func case_what_waits_for_the_kiln() -> void:
	await open_home(garden([["potters_wheel", 2, 2]], []))
	sim.state.steps_seen.erase("made:bricks")
	stuff({"stone": 3})
	for baked: bool in [false, true]:
		if baked:
			sim.mark_seen("made:bricks")
		craft()._begin(int(thing("potters_wheel").uid))
		await until(func() -> bool: return craft().potting != null, "the wheel is sat at", 15.0)
		craft().potting.choose("japan")
		check(("gold_mended" in craft().potting.choices()) == baked and "nagashi" in craft().potting.choices(), "gold mending is offered once there are bricks, and not before")
		craft().potting.done.emit()
		await wait(1.5)


func case_a_machine_put_away_when_done() -> void:
	await open_home(garden([["saw_bench", 1, 2]], []))
	stuff({"driftwood": 20})
	sim.state.steps_seen.erase("made:planks")
	var saw := thing("saw_bench")
	Refine.fill(sim, saw, 4, main.clock.now())
	Refine.clear(sim, saw)
	check(not sim.seen("made:planks") and int(sim.state.bag.materials.driftwood) == 20, "wood that comes back is no planks")
	Refine.fill(sim, saw, 4, main.clock.now())
	sim.state.crab.walks = int(sim.state.crab.walks) + 1
	Refine.clear(sim, saw)
	check(int(sim.state.bag.materials.planks) == 4 and sim.seen("made:planks"), "planks that come along are the first planks, and the kiln waits for no others")


func case_a_rug_without_grass() -> void:
	await open_home(garden([["loom", 2, 2]], []))
	stuff({"fibre": 1})
	thing("loom").look = {"stripes": ["ginger"]}
	await tap_at(await spot(int(thing("loom").uid)))
	await until(func() -> bool: return main.hud.cloth.open, "the loom is worked at", 15.0)
	var rug: Dictionary = main.hud.cloth.things[0]
	check(rug.short == "1 grass more" and rug.from == "fibre", "it lacks grass and says where that is: %s" % rug)
	main.hud.cloth.open = false
	await wait(1.0)


func case_the_bench_tells_the_truth() -> void:
	await open_home(garden([["workbench", 2, 2]], []))
	stuff({"driftwood": 9, "copper": 4, "wax": 1})
	sim.state.places.get_or_add("sounding_caves", {"spots": []}).visits = 1
	await tap_at(await spot(int(thing("workbench").uid)))
	await until(func() -> bool: return craft().picking != null, "the bench is worked at", 15.0)
	craft()._to_job("feeder")
	var page: Making = craft().making
	page.choose("feeder")
	check(Pottery.WHITE in page.colours, "a feeder can be white")
	page.look.paint = Pottery.WHITE
	page.choose("bell")
	check(Pottery.WHITE not in page.colours and page.look.paint == "", "a bell can't, and isn't said to be")
	page.made.emit()
	var said := " ".join(main.hud._sheet.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)) if main.hud._sheet else ""
	check(page.lacking() == "6 more old copper" and main.where_from("copper") in said and not page.visible, "what is short, and where there is some or when: " + said)
	for b: Button in main.hud._sheet.find_children("*", "Button", true, false):
		if b.text == "Back":
			b.pressed.emit()
	await wait(0.3)
	check(page.visible and not page.is_queued_for_deletion(), "and Back is to the bench")
	await tap_at(page.of_middle(page.materials.find(page.look.of)))
	await wait(0.5)
	check(not page.visible and main.hud._sheet != null, "a touch on the material that is chosen opens its card too")
	main.hud.close()
	await wait(0.3)
	check(page.visible, "and the bench is there again when the card goes")
	page.done.emit()
	await wait(1.0)


func case_what_a_material_leads_to() -> void:
	await open_home(garden([], []))
	sim.mark_seen("made")
	check(Satchel.list({"planks": 1}) == "1 plank" and Satchel.list({"planks": 2, "stone": 1}) == "2 planks, 1 stone" and Satchel.list({"glass": 1}) == "1 glass", "one plank is a plank")
	check(main.satchel._what_to_do({"kind": "material", "id": "driftwood"}).has("says"), "wood is made into things from the satchel")
	check(main.satchel._what_to_do({"kind": "material", "id": "reeds"}).is_empty(), "reeds only at the bench, so no button leads elsewhere")
