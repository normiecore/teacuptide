extends "res://tests/home_base.gd"
## Plants in, moves, turns and uses everything in the garden set, by touch alone.
## godot --headless --path game --fixed-fps 160 -s res://tests/home_garden_test.gd

const Models := preload("res://look/models/home/garden.gd")


func play() -> void:
	main.light_override = "day"
	for part: String in OS.get_environment("ONLY").split(",") if OS.has_environment("ONLY") else ["planters", "lid", "barrel", "bath", "trellis", "stand", "crow", "hive", "reopen"]:
		clear()
		await call(part)


func clear() -> void:
	sim.state.home.items = []
	sim.state.home.plants = []
	sim.state.bag.stored_items = []
	main.home.refresh()


## Holds a finger on a point until it comes loose, and lets go of it at another.
func move_by_hand(from: Vector2, to: Vector2) -> void:
	touch(from, true)
	await until(func() -> bool: return main.hands.busy(), "it comes loose")
	await set_down(to)


func put_in_satchel(id: String, on: Vector3) -> void:
	await recentre()
	var at := func() -> Vector2: return on_screen(main.home.things[int(thing(id).uid)].global_transform * on)
	await bring(at)
	await move_by_hand(at.call(), main.hud.satchel.position + main.hud.satchel.size * 0.5)
	check(sim.stored_count(id) == 1, "%s goes into the satchel" % id)


## Every plant stands on the cell the rules say, at the height of the soil, and is drawn there.
func check_plants(id: String, kinds: Dictionary, when: String) -> void:
	var item := thing(id)
	var cells := sim.own_cells(id, Sim.tile_of(item), int(item.turn))
	for i: int in kinds:
		var p := sim.plant_at(cells[i])
		check(p.get("id", "") == kinds[i], "cell %d of %s still holds %s %s" % [i, id, kinds[i], when])
		if not p.is_empty():
			var node: Node3D = main.home.things[int(p.uid)]
			check(node.position.distance_to(main.home.tile_middle(cells[i]) + Vector3(0, Models.SOIL[id], 0)) < 0.02, "%s is drawn where it stands in %s %s" % [kinds[i], id, when])


func planters() -> void:
	for id: String in ["trough", "barrow", "stone_planter", "glasshouse_frame"]:
		clear()
		put(id, Vector2i(1, 2))
		var cells := sim.own_cells(id, Vector2i(1, 2), 0)
		if id != "glasshouse_frame":
			sim.state.bag.seeds = {"taro": 1}
			await tap_thing(id, Models.TOUCH[id][0])
			await until(func() -> bool: return main.hud.cloth.open, "a touch on an empty %s offers seeds" % id)
			await close_cloth()
			sim.state.bag.seeds = {}
		# The first by hand, the rest as if by hand.
		sim.state.bag.seeds["pigface"] = 1
		await recentre()
		main.hands.finger = Vector2(195, 600)
		check(main.hands.take_out("seed", "pigface"), "a seed is in the hand")
		touch(main.hands.finger, true)
		await wait(1.4)  # The garden comes up a little.
		var spot := on_screen(main.home.to_global(main.home.tile_middle(cells[0]) + Vector3(0, 0.85, 0))) + Vector2(0, Hands.ABOVE)
		await set_down(spot)
		await until(func() -> bool: return not main.chores.busy(), "it is planted", 20.0)
		check(sim.plant_at(cells[0]).get("id", "") == "pigface", "the seed goes into the cell of %s under it" % id)
		var kinds := {0: "pigface"}
		for i in range(1, cells.size()):
			kinds[i] = ["pigface", "taro", "sea_spinach", "sea_daisy"][i]
			plant(kinds[i], cells[i])
		main.home.refresh()
		check_plants(id, kinds, "once planted")
		var grip: Vector3 = Models.TOUCH[id][1 if id == "trough" else 0]
		await recentre()
		var at := func() -> Vector2: return on_screen(main.home.things[int(thing(id).uid)].global_transform * grip)
		await bring(at)
		check(main.hands.thing_at(at.call()).get("id", "") == id, "a full %s can be touched on its front (%s)" % [id, main.hands.thing_at(at.call()).get("id")])
		await picture("full_" + id)
		var was: Array = thing(id).tile.duplicate()
		await move_by_hand(at.call(), at.call() + Vector2(-20, 105))
		await wait(0.6)
		check(thing(id).tile != was, "%s is moved" % id)
		check_plants(id, kinds, "after moving")
		await hold_at(at.call())
		touch(main.hands.finger, false)
		for n in 4:
			var turned := int(thing(id).turn)
			await turn_by_token()
			await wait(0.8)
			check(int(thing(id).turn) != turned, "the button beside it turns the full %s" % id)
			check_plants(id, kinds, "turned %d times" % (n + 1))
		await picture("turned_" + id)


func lid() -> void:
	put("glasshouse_frame", Vector2i(2, 2))
	var up := func() -> bool: return Models.lid_is_up(thing("glasshouse_frame"), sim)
	check(up.call(), "it starts open")
	await tap_thing("glasshouse_frame", Vector3(-0.5, 0.18, 0.44))
	await until(func() -> bool: return not up.call(), "a touch shuts it")
	await until(func() -> bool: return main.home.part_of(int(thing("glasshouse_frame").uid), "lid").rotation.x > -0.02, "the lid comes down")
	await picture("lid_down")
	await tap_thing("glasshouse_frame", Vector3(-0.5, 0.18, 0.44))
	await until(func() -> bool: return up.call(), "another opens it")
	await tap_thing("glasshouse_frame", Vector3(-0.5, 0.18, 0.44))
	await until(func() -> bool: return not up.call(), "shut again")
	plant("ginger", Vector2i(2, 2))
	check(up.call(), "something tall pushes it open")
	await tap_thing("glasshouse_frame", Vector3(0.5, 0.18, 0.44))
	await until(func() -> bool: return "torch ginger" in main.hud.toast_text(), "and it says why it stays open")
	check(up.call(), "it stays open")


func barrel() -> void:
	put("rain_barrel", Vector2i(2, 2))
	await tap_thing("rain_barrel", Vector3(0, 0.45, 0))
	await until(func() -> bool: return "thirsty" in main.hud.toast_text(), "with nothing to water it says so")
	var near := []
	for t: Vector2i in [Vector2i(0, 0), Vector2i(1, 2), Vector2i(3, 3), Vector2i(4, 1), Vector2i(2, 4)]:
		near.append(int(plant("taro", t, false).uid))
	var far := int(plant("taro", Vector2i(5, 2), false).uid)
	main.home.refresh()
	await wait(1.0)
	await tap_thing("rain_barrel", Vector3(0, 0.45, 0))
	await until(func() -> bool: return near.all(func(uid: int) -> bool: return not sim.can_care(sim.by_uid(uid))), "one dip waters everything within two tiles")
	await picture("watering")
	check(sim.can_care(sim.by_uid(far)), "and nothing farther off")
	await until(func() -> bool: return main.hud.toast_text() == main.furniture.sets.garden.line("barrel_all"), "it says so the first time")
	check(main.person.action == "", "and the hands are free again")
	main.hud.hush()
	for uid: int in near:
		sim.by_uid(uid).cared_this_stage = false
	main.home.refresh()
	await tap_thing("rain_barrel", Vector3(0, 0.45, 0))
	await until(func() -> bool: return near.all(func(uid: int) -> bool: return not sim.can_care(sim.by_uid(uid))), "it works again")
	await wait(1.0)
	check(main.hud.toast_text() == "", "without saying it again")


func bath() -> void:
	put("bird_bath", Vector2i(2, 2))
	var life: Node = main.furniture.sets.garden.life
	await tap_thing("bird_bath", Vector3(0, 0.4, 0))
	await until(func() -> bool: return life.are_at(thing("bird_bath")) == 3, "three birds come to bathe")
	await until(func() -> bool: return life.birds.slice(0, 3).all(func(b: Dictionary) -> bool: return b.state == "there"), "and land")
	await picture("bathing")
	await put_in_satchel("bird_bath", Vector3(0, 0.4, 0))
	await until(func() -> bool: return life.birds.all(func(b: Dictionary) -> bool: return b.state == "off" and not b.node.visible), "they fly off when it is put away")


func trellis() -> void:
	put("trellis", Vector2i(2, 2))
	sim.state.bag.gifts = {}
	await tap_thing("trellis", Vector3(0, 0.45, 0))
	await until(func() -> bool: return "one picked" in main.hud.toast_text(), "without a flower it says what it wants")
	sim.state.bag.gifts = {"pigface": 1, "beach_glory": 1, "taro": 1}
	await tap_thing("trellis", Vector3(0, 0.45, 0))
	check(await tap_on_cloth("gift", "pigface"), "it asks which flower")
	check(not main.hud.cloth.things.any(func(t: Dictionary) -> bool: return t.id == "taro"), "a root is no flower")
	await until(func() -> bool: return Models.climber(thing("trellis")) == "pigface", "pink flowers climb it")
	check(not sim.state.bag.gifts.has("pigface"), "the flower is on the trellis")
	await drop_on("beach_glory", "trellis", Vector3(0, 0.8, 0))
	check(Models.climber(thing("trellis")) == "beach_glory", "one dropped on it takes over")
	check(int(sim.state.bag.gifts.get("pigface", 0)) == 1, "and the one before comes back")
	await drop_on("taro", "trellis", Vector3(0, 0.8, 0))
	check(Models.climber(thing("trellis")) == "beach_glory" and int(sim.state.bag.gifts.get("taro", 0)) == 1, "a root is not taken")
	await picture("trellis")
	await put_in_satchel("trellis", Vector3(0, 0.45, 0))
	var again := sim.place_stored("trellis", Vector2i(3, 2), 0, main.clock.now())
	check(Models.climber(again) == "beach_glory", "it remembers in the satchel")


## Something small out of the satchel, let go over a point of a thing.
func drop_on(gift: String, id: String, on: Vector3) -> void:
	await recentre()
	var at := func() -> Vector2: return on_screen(main.home.things[int(thing(id).uid)].global_transform * on)
	await bring(at)
	main.hands.finger = Vector2(195, 650)
	main.hands.take_out("gift", gift)
	touch(main.hands.finger, true)
	await wait(1.4)  # The view comes round to show the crab, too.
	await bring(at)
	await set_down(at.call() + Vector2(0, Hands.ABOVE * 0.6))
	await wait(0.4)


func stand() -> void:
	put("flower_stand", Vector2i(2, 2))
	sim.state.bag.gifts = {"pigface": 3, "moonflower": 3}
	var on := func() -> Array: return Models.flowers_in(thing("flower_stand"))
	await drop_on("pigface", "flower_stand", Models.JARS[0])
	check(on.call()[0] == "pigface", "a flower goes into the jar it is dropped over: %s" % [on.call()])
	await tap_thing("flower_stand", Models.JARS[3])
	await tap_on_cloth("gift", "moonflower")
	await until(func() -> bool: return on.call()[3] == "moonflower", "a touch on an empty jar offers flowers: %s" % [on.call()])
	for i in 3:
		await drop_on(["pigface", "moonflower", "pigface"][i], "flower_stand", Models.JARS[2])
	check("" not in on.call() and int(sim.state.bag.gifts.get("moonflower", 0)) == 1, "five jars hold five: %s" % [on.call()])
	await picture("stand")
	await drop_on("moonflower", "flower_stand", Models.JARS[2])
	check(int(sim.state.bag.gifts.get("moonflower", 0)) == 1, "a sixth stays in the satchel")
	await tap_thing("flower_stand", Models.JARS[0])
	await touch_button("take")
	await until(func() -> bool: return on.call()[0] == "", "a flower can be taken back")
	check(int(sim.state.bag.gifts.get("pigface", 0)) == 1, "into the satchel")
	await put_in_satchel("flower_stand", Vector3(0, 0.35, 0.25))
	check(int(sim.state.bag.gifts.pigface) == 3 and int(sim.state.bag.gifts.moonflower) == 3, "all of them come back when it is put away: %s" % [sim.state.bag.gifts])
	check(Sim.look_key(sim.state.bag.stored_items[0]) == "flower_stand", "and it is a plain stand again")


func crow() -> void:
	var before := Wardrobe.items(sim).size()
	var hat := int(Wardrobe._add(sim, "straw_hat", 0.0).uid)
	var shirt := int(Wardrobe._add(sim, "sun_dress", 0.0).uid)
	put("scarecrow", Vector2i(2, 2))
	var where := func(uid: int) -> String: return Wardrobe.by_uid(sim, uid).at
	await tap_thing("scarecrow", Vector3(0, 0.85, 0))
	await tap_on_cloth("lend", str(shirt))
	await until(func() -> bool: return where.call(shirt) == "scarecrow", "it puts on what it is lent")
	await tap_thing("scarecrow", Vector3(0, 1.55, 0))
	await tap_on_cloth("lend", str(hat))
	await until(func() -> bool: return where.call(hat) == "scarecrow" and where.call(shirt) == "scarecrow", "and a hat with it")
	await picture("scarecrow")
	var life: Node = main.furniture.sets.garden.life
	main.walker.go([Vector2i(5, 5)] as Array[Vector2i], false)
	await until(func() -> bool: return life.birds.any(func(b: Dictionary) -> bool: return b.state == "there" and b.uid == int(thing("scarecrow").uid)), "a small bird sits on its arm", 40.0)
	await picture("perched")
	await tap_thing("scarecrow", Vector3(0, 0.85, 0))
	await touch_button("take")
	await until(func() -> bool: return where.call(shirt) == "basket", "the dress can be taken back")
	check(where.call(hat) == "scarecrow", "and leaves the hat")
	# Saved and opened again.
	var again := Sim.new(main.content)
	again.resume(SaveFile.decode(SaveFile.encode(sim.state)), main.clock.now())
	check(Models.wears(again.by_uid(int(thing("scarecrow").uid)), again).get("head", {}).get("id", "") == "straw_hat", "it still has its hat on another day")
	again.state.home.items = []
	again.resume(SaveFile.decode(SaveFile.encode(again.state)), main.clock.now())
	check(Wardrobe.by_uid(again, hat).at == "basket", "a hat whose scarecrow is gone is in the basket")
	await put_in_satchel("scarecrow", Vector3(0, 0.85, 0))
	check(where.call(hat) == "basket", "the hat comes back when it is put away")
	check(Wardrobe.items(sim).size() == before + 2, "nothing is lost")


func hive() -> void:
	put("beehive", Vector2i(2, 2))
	await tap_thing("beehive", Vector3(0, 0.45, 0.1))
	await until(func() -> bool: return "Nobody home" in main.hud.toast_text(), "without flowers it is empty")
	plant("pigface", Vector2i(3, 4))
	plant("sea_daisy", Vector2i(1, 4))
	var life: Node = main.furniture.sets.garden.life
	var uid := int(thing("beehive").uid)
	await until(func() -> bool: return life.bees.has(uid) and life.bees[uid].any(func(b: Node3D) -> bool: return b.visible), "with two plants in flower bees come")
	check(not Models.honey_waits(thing("beehive"), sim), "no honey yet")
	main.hud.hush()
	await tap_thing("beehive", Vector3(0, 0.45, 0.1))
	await until(func() -> bool: return "tomorrow" in main.hud.toast_text(), "it says when there will be some")
	thing("beehive").look.honey = "2020-01-01"
	await wait(1.5)
	check(Models.honey_waits(thing("beehive"), sim), "a day later there is a jar")
	await picture("honey")
	await tap_thing("beehive", Vector3(0, 0.45, 0.1))
	await until(func() -> bool: return Kitchen.bowls(sim, "honey") == 1, "a touch takes the jar")
	check(not Models.honey_waits(thing("beehive"), sim), "one a day")
	await wait(1.0)
	main.cooking.eat("honey")
	await until(func() -> bool: return Kitchen.bowls(sim, "honey") == 0 and main.person.eating > 0.0, "it is eaten on bread")
	await picture("eating")
	await wait(4.0)
	thing("beehive").look.honey = "2020-01-01"
	await wait(1.5)
	await put_in_satchel("beehive", Vector3(0, 0.45, 0.1))
	check(Kitchen.bowls(sim, "honey") == 1, "a jar still waiting comes along into the satchel")
	await wait(1.5)
	check(not life.bees.has(uid), "and the bees go")


## Everything it keeps is there after saving and opening again.
func reopen() -> void:
	put("trellis", Vector2i(1, 1))
	put("flower_stand", Vector2i(3, 1))
	main.furniture.sets.garden.keep(thing("trellis"), "flower", "ginger")
	main.furniture.sets.garden.keep(thing("flower_stand"), "flowers", ["", "ginger", "", "pigface", ""])
	put("glasshouse_frame", Vector2i(1, 3))
	main.furniture.sets.garden.keep(thing("glasshouse_frame"), "lid", "down")
	var again := Sim.new(main.content)
	again.resume(SaveFile.decode(SaveFile.encode(sim.state)), main.clock.now())
	var by := {}
	for item: Dictionary in again.state.home.items:
		by[item.id] = item
	check(Models.climber(by.trellis) == "ginger" and Models.flowers_in(by.flower_stand) == ["", "ginger", "", "pigface", ""] and not Models.lid_is_up(by.glasshouse_frame, again), "all of it is as it was")
	check(Models.flowers_in({"look": {"flowers": [3, "nonsense", null]}}) == ["", "", "", "", ""] and Models.climber({"look": {"flower": 4}}) == "", "and nonsense is an empty jar")
