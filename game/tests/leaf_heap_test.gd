extends "res://tests/home_base.gd"
## The leaf heap: spare pickings become dark soil, and a plant with that round it gives one more.


func play() -> void:
	rules()
	main.light_override = "day"
	await by_touch()


func bare() -> void:
	sim.state.home.items = []
	sim.state.home.plants = []
	sim.state.bag.stored_items = []
	sim.state.bag.gifts = {}
	main.home.refresh()


func ripe(id: String, at: Vector2i) -> Dictionary:
	plant(id, at)
	var p := sim.plant_at(at)
	p.merge({"stage": int(sim.content.rules.growth_stages), "stage_ready_utc": null, "gift_ready_utc": 0.0, "cared_this_stage": true}, true)
	return p


func rules() -> void:
	bare()
	put("leaf_heap", Vector2i(2, 2))
	var heap := thing("leaf_heap")
	sim.state.bag.gifts = {"taro": 4, "pigface": 9}
	check(Heap.put(sim, heap, "taro") == 4 and Heap.holds(heap) == 4 and Heap.soil(heap) == 0 and not sim.state.bag.gifts.has("taro"), "all four go in")
	check(Heap.put(sim, heap, "pigface") == 2 and Heap.soil(heap) == 1 and Heap.holds(heap) == 0 and int(sim.state.bag.gifts.pigface) == 7, "six make a barrow, and no more than that is taken at once")
	check(Heap.take_back(sim, heap, "pigface", 2) and Heap.soil(heap) == 0 and Heap.holds(heap) == 4 and int(sim.state.bag.gifts.pigface) == 9, "the last handful comes back")
	Heap.put(sim, heap, "pigface")
	var by := ripe("pigface", Vector2i(4, 2))
	var far := ripe("sea_daisy", Vector2i(5, 5))
	check(Heap.hungry(sim, heap) == [by], "one barrow is for the nearest plant")
	check(Heap.feed(sim, heap, by) and Heap.soil(heap) == 0 and not Heap.can_feed(sim, by) and not Heap.feed(sim, heap, far), "it is used up")
	check(Heap.unfeed(sim, heap, by) and Heap.soil(heap) == 1 and not by.has("rich"), "and can go back")
	Heap.feed(sim, heap, by)
	var now: float = main.clock.now()
	var usual := int(sim.pick(far, now).n)
	var got := []
	for i in 4:
		by.gift_ready_utc = 0.0
		var n := int(sim.pick(by, now).n)
		got.append(n)
	check(got == [usual + 1, usual + 1, usual + 1, usual], "three pickings give one more, and then as before: %s" % [got])
	by.rich = 1
	by.gift_ready_utc = 0.0
	var last := sim.pick(by, now)
	check(not by.has("rich") and Growing.unpick(sim, by, last) and int(by.rich) == 1, "what is put back on the plant leaves its soil as it was")
	Heap._fill(sim, heap, Heap.MOST * Heap.TAKES)
	check(not Heap.has_room(heap) and Heap.put(sim, heap, "pigface") == 0, "it can be full")
	for wrong: Variant in [null, "much", [], -3, 99, {}]:
		heap.look = {"holds": wrong, "soil": wrong}
		by.rich = wrong
		check(Heap.holds(heap) in range(Heap.TAKES) and Heap.soil(heap) in range(Heap.MOST + 1) and Heap.richness(by) in range(Heap.TIMES + 1), "nothing breaks on %s" % [wrong])


func by_touch() -> void:
	bare()
	sim.state.visit.number = 9
	put("leaf_heap", Vector2i(2, 2))
	var on := Vector3(0, 0.35, 0)
	await tap_thing("leaf_heap", on)
	await until(func() -> bool: return main.hud.toast_text() == main.furniture.sets.garden.line("heap_none"), "with nothing picked it says what goes in")
	sim.state.bag.gifts = {"pigface": 8}
	await tap_thing("leaf_heap", on)
	await until(func() -> bool: return main.hud.cloth.open, "then it opens what has been picked")
	main.furniture.act(main.satchel.mode, {"kind": "gift", "id": "pigface"})
	await wait(0.6)
	check(Heap.soil(thing("leaf_heap")) == 1 and int(sim.state.bag.gifts.pigface) == 2, "a barrow's worth goes in")
	check(main.arrange.tokens.any(func(t: Dictionary) -> bool: return t.kind == "back"), "Undo lies beside it")
	ripe("pigface", Vector2i(4, 2))
	main.home.refresh()
	await wait(0.3)
	main.arrange.ask_plant(sim.plant_at(Vector2i(4, 2)))
	await wait(0.6)
	var kinds: Array = main.arrange.tokens.map(func(t: Dictionary) -> String: return t.kind)
	check("feed" in kinds, "a plant offers to be fed: %s" % [kinds])
	main.furniture.sets.garden.feed(sim.plant_at(Vector2i(4, 2)))
	await until(func() -> bool: return Heap.richness(sim.plant_at(Vector2i(4, 2))) == Heap.TIMES, "somebody walks there and digs it in")
	await wait(0.6)
	main.arrange.put_back()
	check(Heap.richness(sim.plant_at(Vector2i(4, 2))) == 0 and Heap.soil(thing("leaf_heap")) == 1, "Undo puts the soil back")
	await wait(0.5)
	await tap_thing("leaf_heap", on)
	await until(func() -> bool: return main.arrange.tokens.any(func(t: Dictionary) -> bool: return t.kind == "spread"), "with soil in it a touch offers to spread it")
	for t: Dictionary in main.arrange.tokens:
		if t.kind == "spread":
			t["do"].call()
			break
	await until(func() -> bool: return Heap.richness(sim.plant_at(Vector2i(4, 2))) == Heap.TIMES, "and it goes round the plant")
