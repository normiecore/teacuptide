extends "res://tests/home_base.gd"
## A backpack and a framed pack, and a storehouse that grows: the rules, then by touch in the garden.
## godot --headless --path game --fixed-fps 160 -s res://tests/packs_test.gd

const T0 := 1782000000.0


func play() -> void:
	in_order()
	chosen_at_home()
	what_a_storehouse_holds()
	saved()
	what_friends_see()
	what_nipper_says()
	await made_by_touch()
	await packed_by_touch()
	await seen_on_the_back()
	await it_grows()


## With pictures, nothing is drawn while time only goes by, which is most of what a computer without a graphics chip is
## busy with. It counts on --fixed-fps.
func wait(seconds: float) -> void:
	RenderingServer.render_loop_enabled = pictures == ""
	await super(seconds)
	RenderingServer.render_loop_enabled = true
	for i in 3 if pictures else 0:
		await process_frame


func fresh(own := {}) -> Sim:
	var s := Sim.new(main.content, 7)
	s.start_new(T0)
	s.state.visit.number = 5
	s.mark_seen("made")
	s.state.home.items = []
	s.state.home.plants = []
	s.state.bag.materials = own
	return s


func lay(s: Sim, id: String, more := {}) -> Dictionary:
	var item := {"id": id, "from_place": "long_sand", "skin": null, "uid": s._uid(), "tile": [1, 1], "turn": 0}.merged(more)
	s.state.home.items.append(item)
	return item


func in_order() -> void:
	var s := fresh({"fibre": 60, "driftwood": 20, "planks": 9})
	check(Carry.on_back(s) == "" and Carry.pack_room(s) == 60 and Carry.offer(s) == "", "with only a satchel nobody speaks of anything larger")
	s.ashore = true
	s.had = {}
	s.come_home(T0)
	check(Carry.is_heavy(s) and Carry.offer(s) == "backpack", "home with too much, there is a backpack to be made")
	check(not Carry.make(s, "framed_pack") and not Carry.has(s, "framed_pack"), "not the large one before it")
	check(Carry.make(s, "backpack") and s.state.bag.materials == {"fibre": 50, "driftwood": 18, "planks": 9}, "it is paid for: %s" % [s.state.bag.materials])
	check(Carry.pack_room(s) == 120 and Carry.on_back(s) == "backpack" and not Carry.make(s, "backpack"), "it holds twice as much, and there is only one")
	Carry.unload(s)
	s.mark_seen("made:planks")
	check(Carry.offer(s) == "" and Carry.next(s) == "framed_pack", "nobody brings the next one up until that is too little, but it can be seen")
	s.state.bag.materials.fibre = 160
	s.state.pack = {"fibre": 150}
	Carry.come_home(s)
	check(Carry.offer(s) == "framed_pack" and Carry.make(s, "framed_pack") and Carry.pack_room(s) == 200 and Carry.offer(s) == "", "then a framed pack")
	s.state.bag.materials.merge({"planks": 12, "rope": 9, "cloth": 10}, true)
	check(not Carry.make(s, "tall_pack") and Carry.make(s, "side_pack") and Carry.pack_room(s) == 300 and Carry.make(s, "tall_pack") and Carry.pack_room(s) == 450, "then two more, one after the other")
	check(Carry.next(s) == "" and Carry.on_back(s) == "tall_pack" and s.state.bag.materials.rope == 0, "and that is the last")
	var looked := fresh()
	looked.mark_seen("used:storehouse")
	check(Carry.offer(looked) == "backpack" and Carry.needs(looked, "backpack") == {"fibre": 10, "driftwood": 2} and not Carry.make(looked, "backpack"), "somebody with a storehouse hears of it too, and it takes what it takes")


func chosen_at_home() -> void:
	var s := fresh({"fibre": 90, "driftwood": 20, "ship_wheel": 1})
	Carry.choose(s, "fibre", 50)
	Carry.choose(s, "driftwood", 99)
	Carry.choose(s, "ship_wheel", 1)
	check(Carry.pack(s) == {"fibre": 50, "driftwood": 20} and Carry.is_chosen(s), "so much as was chosen, and never more than there is: %s" % Carry.pack(s))
	check(Carry.is_heavy(s) and s.state.bag.materials.fibre == 90, "too much is not refused, and nothing is used up")
	Carry.choose(s, "driftwood", 0)
	check(Carry.pack(s) == {"fibre": 50}, "and it can be put back")
	var again := Sim.new(main.content, 7)
	again.resume(SaveFile.decode(SaveFile.encode(s.state)), T0 + 60.0)
	check(Carry.is_chosen(again) and Carry.at_hand(again, "fibre") == 90, "it is still chosen after the game was closed")
	s.ashore = true
	s.had = s.state.bag.materials.duplicate()
	check(Carry.at_hand(s, "fibre") == 50, "ashore there is what came along")
	s.come_home(T0)
	check(not Carry.is_chosen(s) and Carry.unload(s) == {"fibre": 50}, "home again a touch empties it as ever")


func what_a_storehouse_holds() -> void:
	var s := fresh()
	check(Carry.store_room(s) == 0, "with none there is no room")
	var store := lay(s, "storehouse")
	check(Carry.store_room(s) == 400 and Stages.built(store) == 1, "one from before it had stages is the first of them")
	for each: Array in [[1, 400], [2, 800], [3, 1600], [7, 1600]]:
		store.built = each[0]
		check(Carry.store_room(s) == each[1], "with %d there is room for %d" % each)
	store.erase("built")
	check(not Stages.is_open(s, store), "nobody speaks of a loft before there are planks")
	s.mark_seen("used:storehouse")
	s.mark_seen("made:planks")
	check(Stages.is_open(s, store), "then somebody does")
	s.state.bag.materials = {"stone": 200}
	check(not Carry.fits(s), "too much for the shed")
	s.state.bag.materials.merge(Stages.next(main.content, store).cost)
	Stages.put_in(s, store, T0)
	check(store.built == 2 and Carry.fits(s) and s.state.bag.materials.stone == 200, "and the loft takes it")
	s.put_away(store)
	check(Carry.store_room(s) == 0 and s.state.bag.stored_items[-1].built == 2, "put away it keeps its loft")
	s.place_stored("storehouse", Vector2i(1, 2), 0, T0)
	check(Carry.store_room(s) == 800, "and has it still where it stands next")


func saved() -> void:
	var s := fresh()
	s.state.packs = {"backpack": true, "later_pack": true, "framed_pack": 3.0}
	var again := Sim.new(main.content, 7)
	var kept: Dictionary = SaveFile.decode(SaveFile.encode(s.state))
	check("packs.framed_pack" in Mend.home(kept, main.content, T0 + 60.0), "what is damaged is mended")
	again.resume(kept, T0 + 60.0)
	check(Carry.on_back(again) == "backpack" and again.state.packs == {"backpack": true, "later_pack": true}, "what is sound is kept, also what this build doesn't know: %s" % [again.state.packs])
	var older: Dictionary = SaveFile.decode(SaveFile.encode(s.state))
	older.erase("packs")
	again.resume(older, T0 + 60.0)
	check(again.state.packs == {} and Carry.pack_room(again) == 60, "an older home has the satchel")


func what_friends_see() -> void:
	var s := fresh()
	check(Friends.tidy_card({"worn": {"back": {"id": "framed_pack"}}}, s).worn == {"back": {"id": "framed_pack", "dye": ""}}, "a friend's pack is seen")
	for odd: Variant in [{"id": "rock"}, {"id": 4}, "backpack", null]:
		check(Friends.tidy_card({"worn": {"back": odd}}, s).worn.is_empty(), "but not %s" % [odd])


func what_nipper_says() -> void:
	var s := fresh({"fibre": 10, "driftwood": 1})
	s.mark_seen("used:storehouse")
	lay(s, "storehouse")
	var ids := func() -> Array: return Guide.ideas(s, T0).map(func(i: Dictionary) -> String: return i.id)
	check("pack" not in ids.call(), "nobody brings it up while something is missing")
	s.state.bag.materials.driftwood = 2
	check("pack" in ids.call(), "with enough for it, it is an idea")
	Carry.make(s, "backpack")
	check("pack" not in ids.call(), "until it is made")


# --- By touch ---------------------------------------------------------------------------------------------------------


func page() -> YardPage:
	return main.furniture.sets.yard.page


func open_shelves(called: String) -> void:
	main.hud.hush()
	await tap_thing("storehouse", Vector3(0, 0.9, 0))
	await until(func() -> bool: return page() != null, "a touch on the storehouse opens its shelves", 8.0)
	await wait(1.2)
	await picture(called)


func made_by_touch() -> void:
	sim.state.visit.number = 5
	sim.mark_seen("used:storehouse")
	sim.state.bag.materials = {"driftwood": 30, "stone": 12, "fibre": 4}
	put("storehouse", Vector2i(1, 2))
	await wait(1.0)
	await open_shelves("tray_lacks")
	await tap_at(page().pack_box().get_center())
	check("6 grass" in page().help and page().help.length() < 220, "it says what is missing: %s" % page().help)
	await picture("tray_lacks_said")
	await tap_at(page().pack_box().get_center())
	check(page() != null and Carry.on_back(sim) == "", "and a second touch makes nothing")
	if page().button_box().size.y > 0.0:
		check(not page().pack_box().intersects(page().button_box()), "what comes next lies beside it")
	await tap_at(page().closer())
	await until(func() -> bool: return page() == null, "it closes")
	sim.state.bag.materials.fibre = 20
	await wait(0.6)
	await open_shelves("tray_can")
	await tap_at(page().pack_box().get_center())
	check(page() != null and Carry.on_back(sim) == "", "the first touch only says what it is: %s" % page().help)
	await wait(0.4)
	await picture("tray_asked")
	await tap_at(page().pack_box().get_center())
	await until(func() -> bool: return page() == null and Carry.on_back(sim) == "backpack", "the second makes it")
	check(main.person.pack == "backpack" and sim.state.bag.materials.fibre == 10, "it is on their back")
	for i in 5 if pictures else 0:
		await picture("made_%d" % i)
		await wait(0.25)
	await wait(1.5)
	await picture("made")


## A pile on the shelves is touched, and a slider says how much of it comes along.
func packed_by_touch() -> void:
	await open_shelves("shelves")
	var it := page()
	check(it.pack.get("id", "") != "" and it.pack_box().size.y > 0.0, "the next size can be seen from the start")
	var at: Vector2 = it.place_of.call("driftwood")
	check(at != Vector2.INF, "the wood can be seen")
	await tap_at(at)
	check(it.chosen == "driftwood" and it.is_packing() and it.pack_box().size.y == 0.0, "a touch on the wood brings up how much comes along")
	check(at.y < it.words_foot() - 40.0, "and the shelves stay in view")
	var line := it._slider()
	var y := it.slider_box().get_center().y
	var has := int(sim.state.bag.materials.driftwood)
	touch(Vector2(line.x, y), true)
	slide_to(Vector2((line.x + line.y) * 0.5, y), Vector2(line.x, y))
	await wait(0.2)
	touch(Vector2((line.x + line.y) * 0.5, y), false)
	await wait(0.2)
	var n := int(Carry.pack(sim).get("driftwood", 0))
	check(absi(n - has / 2) <= 1 and page() != null, "half way is half of it: %d of %d" % [n, has])
	check(it.sack.part > 0.0 and it.sack.then != "", "a bar says how full that makes it, and what the next size takes: %s" % it.sack)
	await picture("packing")
	await tap_at(it.closer())
	await until(func() -> bool: return page() == null, "it closes")
	await wait(1.0)
	await open_shelves("shelves_again")
	check(int(Carry.pack(sim).get("driftwood", 0)) == n, "a touch on the storehouse doesn't take it out again")
	await tap_at(page().closer())
	await until(func() -> bool: return page() == null, "it closes again")
	await wait(0.6)
	check(main.furniture.sets.yard.offers(thing("storehouse")).any(func(o: Array) -> bool: return o[0] == "unload"), "held, it can all be put back")
	main.furniture.sets.yard._empty(thing("storehouse"))
	check(Carry.pack(sim).is_empty(), "and is")
	await wait(1.5)


## From behind, on a beach and in every kind of coat. It comes off to sit.
func seen_on_the_back() -> void:
	var rig: Rig = main.person.rig
	put("bench", Vector2i(4, 4))
	await tap_thing("bench", Vector3(0, 0.3, 0))
	await until(func() -> bool: return main.person.action == "sit", "they sit down", 12.0)
	await wait(1.0)
	check(rig.of(PersonModel.BACK).basis.get_scale().length() < 0.02, "with nothing between them and the bench")
	await picture("sits")
	main.walker.go([Vector2i(5, 6)] as Array[Vector2i], false)
	await until(func() -> bool: return main.person.action == "" and not main.walker.is_walking(), "they get up", 12.0)
	await wait(1.0)
	check(rig.of(PersonModel.BACK).basis.get_scale().length() > 1.7, "and it is on their back again")
	if not pictures:
		return
	main.hud.visible = false
	main.set_process(false)
	main.view.set_process(false)
	var worn := {"body": {"id": "yellow_coat", "dye": ""}, "head": {"id": "rain_hat", "dye": ""}}
	for each: Array in [["", "yellow_coat", "bob", 2.85], ["backpack", "yellow_coat", "bob", 2.85], ["framed_pack", "yellow_coat", "bob", 2.85], ["backpack", "yellow_coat", "bob", 0.5], ["framed_pack", "yellow_coat", "bob", 1.6],
			["backpack", "striped_shirt", "long", 2.4], ["framed_pack", "sun_dress", "long", 2.4], ["framed_pack", "patchwork_jacket", "braids", 2.85], ["framed_pack", "fishers_jumper", "bun", 0.3], ["side_pack", "yellow_coat", "bob", 2.85], ["side_pack", "yellow_coat", "bob", 1.6], ["side_pack", "striped_shirt", "long", 2.4], ["tall_pack", "yellow_coat", "bob", 2.85], ["tall_pack", "yellow_coat", "bob", 1.6], ["tall_pack", "sun_dress", "long", 2.4], ["tall_pack", "fishers_jumper", "bun", 0.3]]:
		var on := worn.duplicate(true)
		on.body.id = each[1]
		if each[1] == "sun_dress":
			on.erase("head")
		if each[0] != "":
			on.back = {"id": each[0], "dye": ""}
		main.person.looks = HeadModels.tidy({"hair": each[2]})
		main.person.dress(on)
		main.person.rotation.y = each[3]
		for i in 40:
			main.person.step(0.05, false)
		var p: Vector3 = main.person.global_position
		main.view.global_position = p + Vector3(0.0, 1.2, 4.0)
		main.view.look_at(p + Vector3(0, 0.72, 0))
		main.view.fov = 30.0
		await wait(0.2)
		await picture("pack_%s_%s_%d" % [each[0], each[1], roundi(each[3] * 10)])
	main.dressing._shown = ""
	main.dressing.refresh()
	main.hud.visible = true
	main.set_process(true)
	main.view.set_process(true)


func token(kind: String) -> int:
	return main.arrange.tokens.find_custom(func(t: Dictionary) -> bool: return t.kind == kind)


func it_grows() -> void:
	sim.mark_seen("tokens")
	sim.mark_seen("made:planks")
	sim.mark_seen("made:rope")
	var uid := int(thing("storehouse").uid)
	await store_picture("store_1")
	for n: int in [2, 3]:
		var cost: Dictionary = Stages.next(main.content, thing("storehouse")).cost
		var own := {"driftwood": 90 * (n - 1), "stone": 80 * (n - 1), "fibre": 75 * (n - 1), "planks": 20, "bricks": 12, "clay": 5, "rope": 0}
		sim.state.bag.materials = own.merged({"rope": 1, "planks": 3}, true) if n == 3 else own.merged({"planks": 3}, true)
		main.hands.keep_warm(uid)
		await build_on(n, "half")
		await store_picture("store_%d_half" % n)
		check(Stages.built(thing("storehouse")) == n - 1 and Stages.share(main.content, thing("storehouse")) > 0.0, "what there is goes in, and it stands half built")
		for m: String in cost:
			sim.state.bag.materials[m] = int(sim.state.bag.materials.get(m, 0)) + int(cost[m])
		main.hands.keep_warm(uid)
		await build_on(n, "")
		await until(func() -> bool: return Stages.built(thing("storehouse")) == n, "with the rest it has grown to %d" % n, 12.0)
		check(Carry.store_room(sim) == [400, 800, 1600][n - 1], "and holds more")
		await wait(1.6)
		await picture("garden_%d" % n)
		await store_picture("store_%d" % n)
	sim.state.bag.materials = {}
	await store_picture("store_3_bare")
	await open_shelves("tray_last")


func build_on(n: int, called: String) -> void:
	await until(func() -> bool: return token("build") >= 0 and main.arrange.token_at(main.arrange.tokens[token("build")].at) >= 0, "Build on lies beside it", 8.0)
	await wait(0.3)
	await tap_at(main.arrange.tokens[token("build")].at)
	await until(func() -> bool: return main.stages.page != null, "it opens the tray")
	await wait(1.0)
	if called != "":
		await picture("build_%d" % n)
	await tap_at(main.stages.page.button_box().get_center())
	await until(func() -> bool: return main.stages.page == null, "it goes in")
	await wait(2.5)


func store_picture(called: String) -> void:
	if not pictures:
		return
	main.home.refresh()
	await wait(1.3)
	main.hud.visible = false
	main.set_process(false)
	main.view.set_process(false)
	var node: Node3D = main.home.things[int(thing("storehouse").uid)]
	main.view.global_position = node.global_position + node.global_basis.orthonormalized() * Vector3(3.0, 0, 8.6) + Vector3(0, 4.6, 0)
	main.view.look_at(node.global_position + Vector3(0, 2.0, 0))
	main.view.fov = 40.0
	await wait(0.2)
	await picture(called)
	main.hud.visible = true
	main.set_process(true)
	main.view.set_process(true)
	await wait(0.3)
