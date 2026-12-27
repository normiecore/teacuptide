extends "res://tests/home_base.gd"
## The bath house: its rules, then by touch in the garden, a stage at a time, with company in the evening.
## godot --headless --path game --fixed-fps 160 -s res://tests/bath_house_test.gd

const T0 := 1782000000.0
const ID := BathHouse.ID
const Homes := preload("res://tests/homes.gd")


func play() -> void:
	tiles()
	water()
	where_it_stands()
	saved()
	seen_by_friends()
	mended()
	await by_hand()


func fresh() -> Sim:
	var s := Sim.new(main.content, 7)
	s.start_new(T0)
	s.state.home.terraces = ["terrace_1", "terrace_2", "terrace_3"]
	s.state.home.items = []
	s.state.home.plants = []
	return s


func pool(s: Sim, built: int, look := {}) -> Dictionary:
	s.state.bag.stored_items.append({"id": ID, "from_place": "long_sand", "skin": null, "built": built, "look": look.duplicate(true)})
	return s.place_stored(ID, Vector2i(1, 1), 0, T0)


func a_tile(glaze: String, ware := "", over := "") -> Dictionary:
	var look := Pottery.tidy({"glaze": glaze})
	if ware != "":
		look.ware = ware
	if over != "":
		look.over = Wares.PLAIN
		look.over_glaze = over
	return {"id": BathHouse.TILE, "from_place": "long_sand", "skin": null, "look": look}


# --- The rules --------------------------------------------------------------------------------------------------------


func tiles() -> void:
	var s := fresh()
	check(not s.seen(BathHouse.KNOWN), "nobody hears of tiles before the wheel can make them")
	var it := pool(s, 2)
	check(not Stages.is_open(s, it), "nor of a floor to lay them on")
	s.state.pottery.lumps = Firing.step_of("tiles").opens - 1
	Firing.add(s, 1)
	check(s.seen(BathHouse.KNOWN) and Stages.is_open(s, it), "then the third stage is open")
	var older := fresh()
	older.state.pottery.lumps = Firing.step_of("tiles").opens
	older.resume(SaveFile.decode(SaveFile.encode(older.state)), T0 + 60.0)
	check(older.seen(BathHouse.KNOWN), "as it is in a home that could make them before there was a bath house")
	for each: Array in [["pigface", 3], ["white", 4], ["lilly_pilly", 1]]:
		for i in int(each[1]):
			s.state.bag.stored_items.append(a_tile(each[0]))
	s.state.bag.materials.bricks = 4
	Stages.put_in(s, it, T0)
	check(BathHouse.built(it) == 3 and it.look.tiles == ["plain/white", "plain/pigface"], "it takes the two glazes there were most of: %s" % [it.look])
	check(Stages.parts(it, BathHouse.TILE).size() == 8, "and all eight stay with it")
	check(BathHouse.key(it) == "plain/white,plain/pigface|", "so it looks like nobody else's")
	var plain := ObjectModels.get_mesh("bath_house~3")
	var own := ObjectModels.get_mesh("bath_house~3", FurnitureModels.dye_of(it))
	check(own != plain and own.surface_get_array_len(0) == plain.surface_get_array_len(0) and _has(own, Color(WareModels.about("plain", "pigface").coat)) and not _has(plain, Color(WareModels.about("plain", "pigface").coat)), "and is drawn in them")
	var two := pool(fresh(), 3)
	var ware: String = Wares.kinds()[0].wares[0].id
	two.parts = [a_tile("pigface", ware, "white")]
	BathHouse.lay(s, two)
	check(two.look.tiles.size() == 2 and "plain/white" in two.look.tiles and two.look.tiles.any(func(t: String) -> bool: return t.begins_with(ware + "/")), "a tile of two glazes gives both: %s" % [two.look])


func _has(mesh: ArrayMesh, color: Color) -> bool:
	for c in (Better.parts_of(mesh)[0][Mesh.ARRAY_COLOR] as PackedColorArray):
		if Vector3(c.r - color.r, c.g - color.g, c.b - color.b).length() < 0.12:
			return true
	return false


func water() -> void:
	var s := fresh()
	var it := pool(s, 2)
	check(BathHouse.at_hand(s) == "" and BathHouse.put_in(s, it, T0) == "", "without salt or soap there is nothing to put in")
	s.state.bag.materials.salt = 2
	check(BathHouse.at_hand(s) == "salt" and BathHouse.put_in(s, it, T0) == "salt" and int(s.state.bag.materials.salt) == 1, "one salt goes in")
	check(BathHouse.key(it) == "|salt" and BathHouse.put_in(s, it, T0 + 60.0) == "" and int(s.state.bag.materials.salt) == 1, "once is enough")
	check(not BathHouse.settle(s, T0 + 3600.0) and BathHouse.settle(s, T0 + 21.0 * 3600.0) and BathHouse.key(it) == "" and it.look.is_empty(), "and tomorrow it is clear")
	s.state.bag.stored_items.append({"id": "soap", "from_place": "long_sand", "skin": null, "look": {"scent": "pigface", "left": 2}})
	check(BathHouse.put_in(s, it, T0) == "soap:pigface" and int(s.state.bag.stored_items[-1].look.left) == 1, "soap smells of what it was made with")
	BathHouse.settle(s, T0 + 90000.0)
	BathHouse.put_in(s, it, T0 + 90000.0)
	check(s.stored_count("soap") == 0, "and is used up in the end")
	s.state.last_seen_utc = T0 + 90000.0
	var until_: float = it.look.milky_utc
	s._shift_pending(-3600.0)
	check(is_equal_approx(it.look.milky_utc, until_ - 3600.0), "a clock that is put back takes that along")


func where_it_stands() -> void:
	var s := fresh()
	var it := pool(s, 4)
	check(not it.is_empty() and s.cells(ID, Vector2i(1, 1), 0).size() == 12, "it takes four by three")
	for level: String in Content.ROOM_RECTS:
		s.state.home.terraces = [level]
		check(not s.can_place(ID, Content.ROOM_RECTS[level].position, 0) and not s.can_place(Sites.MARK + ID, Content.ROOM_RECTS[level].position, 0), "it doesn't go into a %s" % level)
	check(ObjectModels.seats(ID).size() >= 4, "there is room for four")
	for seat: Array in ObjectModels.seats(ID):
		check(absf(seat[0].x) < 1.2 and absf(seat[0].z) < 0.82, "and every one of them is in the water")


func saved() -> void:
	var s := fresh()
	pool(s, 3, {"tiles": ["plain/pigface"], "milky": "salt", "milky_utc": T0 + 9000.0})
	var again := Sim.new(main.content, 7)
	again.resume(SaveFile.decode(SaveFile.encode(s.state)), T0 + 60.0)
	var it: Dictionary = again.state.home.items[0]
	check(BathHouse.built(it) == 3 and BathHouse.key(it) == "plain/pigface|salt", "it is saved as it is: %s" % [it])
	again.put_away(it)
	check(BathHouse.key(again.state.bag.stored_items[-1]) == "plain/pigface|salt", "and stays so in the satchel")


func seen_by_friends() -> void:
	var there := {"id": ID, "built": 3, "look": {"tiles": ["plain/pigface", "plain/white"], "milky": "soap:pigface", "milky_utc": T0}}
	check(Friends._tidy_look(there) == there.look, "friends see the same: %s" % [Friends._tidy_look(there)])
	var odd := {"id": ID, "look": {"tiles": ["plain/nothing", 3, "nobody's/white", "plain/pigface", "plain/pigface", "<b>/x"], "milky": "soap:hello there", "milky_utc": "x"}}
	check(Friends._tidy_look(odd) == {"tiles": ["plain/pigface"]}, "and nothing that isn't a glaze gets through: %s" % [Friends._tidy_look(odd)])


func mended() -> void:
	for bad: Variant in ["x", 4, [3, {}], {"a": 1}, null]:
		var it := {"id": ID, "built": 3, "look": {"tiles": bad, "milky": bad, "milky_utc": bad}}
		BathHouse.mend(it, PackedStringArray())
		check(it.look.tiles == [] and not it.look.has("milky") and BathHouse.key(it) == "", "a damaged look is mended: %s" % [bad])
	var newer := {"id": ID, "built": 3, "look": {"tiles": ["moonlight/none", "plain/white"]}}
	BathHouse.mend(newer, PackedStringArray())
	check(newer.look.tiles.size() == 2 and BathHouse.key(newer) == "plain/white|", "a glaze from a newer build is kept, and left out of the drawing")


# --- By touch ---------------------------------------------------------------------------------------------------------


func company() -> void:
	sim.state.kin = {"mine": [], "next_uid": 1, "news": [], "came": true}
	for id: String in ["tree_frog", "water_dragon", "quokka"]:
		if Wildlife.all().has(id):
			Kin._new(sim, id, "born", main.clock.now(), {"creature": id, "age": "grown", "name": "Pocket", "met": true, "day": Crabs.day_of(main.clock.now()), "made": {"bowl": {}, "nest": {}}})
	main.home.refresh()
	main.home.show_animals()
	main.kin.begin()


func in_water(uid: int) -> Array:
	return main.kin.out.ones.filter(func(o: Critters.One) -> bool: return int(o.seat.get("uid", -1)) == uid and o.flight.is_empty()) if is_instance_valid(main.kin.out) else []


func seen_from(it: Dictionary, zoom: float) -> void:
	main.view.zoom = zoom
	main.view.slide = main.home.things[int(it.uid)].global_position - main.view._focus
	await wait(1.0)


func get_out() -> void:
	main.walker.go([Vector2i(2, 5)] as Array[Vector2i], false)
	await until(func() -> bool: return main.person.action == "" and not main.walker.is_walking(), "somewhere else is out again")


func get_in(on := Vector3(0, 0.36, 0.3)) -> void:
	await tap_thing(ID, on)
	await until(func() -> bool: return main.person.action == "floor" and not main.walker.is_walking() and main.walker._hop.is_empty(), "one touch gets in")


func press(kind: String) -> void:
	await until(func() -> bool: return main.arrange._out > 0.95 and main.arrange.tokens.any(func(t: Dictionary) -> bool: return t.kind == kind), "%s lies beside it" % kind)
	await tap_at(main.arrange.tokens.filter(func(t: Dictionary) -> bool: return t.kind == kind)[0].at)


func build_on(it: Dictionary, to: int) -> void:
	var cost: Dictionary = Stages.next(main.content, it).cost
	for m: String in cost:
		if Stages.is_part(m):
			for i in int(cost[m]):
				sim.state.bag.stored_items.append(a_tile("pigface" if i % 2 else "white"))
		else:
			sim.state.bag.materials[m] = int(cost[m])
	await seen_from(it, 0.8)
	main.hands.keep_warm(int(it.uid))
	await press("build")
	await until(func() -> bool: return main.stages.page != null, "the tray opens")
	await wait(0.8)
	await picture("tray_%d" % to)
	await tap_at(main.stages.page.button_box().get_center())
	await until(func() -> bool: return Stages.built(it) == to, "stage %d is built" % to)
	await wait(3.0)


func by_hand() -> void:
	sim.state.home.terraces = ["terrace_1", "terrace_2"]
	for place in ["sounding_caves", "green_pool", "river_mouth"]:
		sim.state.places[place] = {"refills_utc": main.clock.now() + 7200.0, "visits": 1, "spots": []}
	Firing.add(sim, int(Firing.step_of("tiles").opens))
	main.light_override = "day"
	main.weather.rain = 0.0
	sim.state.bag.stored_items.append({"id": Sites.MARK + ID, "from_place": "long_sand", "skin": null})
	var it := sim.place_stored(Sites.MARK + ID, Vector2i(1, 1), 0, main.clock.now())
	sim.state.bag.materials = {"stone": 9, "bricks": 8}
	main.home.refresh()
	await wait(0.5)
	await tap_thing(it.id, Vector3(-1.8, 0.4, 1.3))
	await until(func() -> bool: return it.id == ID, "bricks and stone make the pool")
	await wait(2.0)
	var bath: HomeSet = main.furniture.sets.bath
	sim.state.kitchen.hot_until_utc = null
	await get_in()
	check(sim.seen("used:" + ID) and main.person.position.y < main.home.things[int(it.uid)].position.y, "deep enough to sit in up to the chest")
	await wait(2.5)
	check(sim.state.kitchen.hot_until_utc == null and not is_instance_valid(bath._steam), "it is cool, and doesn't steam")
	await tap_thing(ID, Vector3(0.7, 0.36, 0.3))
	await wait(0.5)
	check(main.person.action == "floor", "another touch splashes, and gets nobody out")
	await seen_from(it, 0.45)
	await picture("stage_1")
	await get_out()
	await build_on(it, 2)
	await get_in()
	await until(func() -> bool: return sim.state.kitchen.hot_until_utc != null, "now it warms whoever sits in it")
	var short: float = float(sim.state.kitchen.hot_until_utc) - main.clock.now()
	await until(func() -> bool: return is_instance_valid(bath._steam), "and steams round them")
	await seen_from(it, 0.45)
	await picture("stage_2")
	await get_out()
	await until(func() -> bool: return not is_instance_valid(bath._steam), "by day there is no steam once they are out", 30.0)
	await build_on(it, 3)
	check(it.look.tiles.size() == 2 and FurnitureModels.dye_of(it).begins_with("~"), "the tiles show their own glazes")
	await get_in()
	await seen_from(it, 0.45)
	await picture("stage_3")
	await get_out()
	await build_on(it, 4)
	main.weather.rain = 0.8
	sim.state.kitchen.hot_until_utc = null
	await get_in()
	await until(func() -> bool: return sim.state.kitchen.hot_until_utc != null and float(sim.state.kitchen.hot_until_utc) - main.clock.now() > short * 1.3, "under the roof the warmth lasts longer, rain or no rain")
	await seen_from(it, 0.45)
	await picture("rain")
	main.weather.rain = 0.0
	check(main.arrange.tokens.all(func(t: Dictionary) -> bool: return t.kind not in ["bath_salt", "bath_soap"]), "nothing is said of salt")
	sim.state.bag.materials.salt = 1
	main.arrange._fill()
	main.hands.keep_warm(int(it.uid))
	await press("bath_salt")
	await until(func() -> bool: return BathHouse.tidy_milky(it.look.get("milky")) == "salt", "until there is some, and it goes in")
	await wait(1.5)
	await picture("stage_4")
	await evening(it)
	await away(it)


func evening(it: Dictionary) -> void:
	var uid := int(it.uid)
	main.light_override = "day"
	company()
	await wait(15.0)
	check(in_water(uid).is_empty(), "by day nobody comes to bathe")
	main.light_override = "dusk"
	await until(func() -> bool: return in_water(uid).size() >= 2, "in the evening two of them get in as well", 120.0)
	check(main.person.action == "floor", "while the player stays where they are")
	check(not main.kin._shut_off.has(uid), "and nobody at a corner of it took it for out of reach")
	for one: Critters.One in in_water(uid):
		var off: Vector3 = main.home.things[uid].transform.affine_inverse() * one.node.position
		check(absf(off.x) < 1.2 and absf(off.z) < 0.85 and off.y < 0.4, "in the water: %s" % off)
		check(one.node.position.distance_to(main.person.position) > 0.6, "and on nobody's lap")
	await until(func() -> bool: return is_instance_valid(main.furniture.sets.bath._steam), "it steams in the evening air")
	var crab: Dictionary = Homes.full(main.content).crabs.mine[2].merged({"out": true}, true)
	sim.crabs.data.mine = [crab]
	main.crabs._show_home()
	await until(func() -> bool: return main.crabs.at_home.pals.size() > 0, "a small crab is about", 30.0)
	var small: SmallCrabs = main.crabs.at_home
	await until(func() -> bool:
		if small.pals[0].perch.is_empty() and small.pals[0].path.is_empty():
			small._bathes(small.pals[0])
		return int(small.pals[0].perch.get("uid", -1)) == uid, "and sits in it too", 60.0)
	await wait(2.0)
	await seen_from(it, 0.45)
	await picture("evening")
	main.light_override = "night"
	await wait(3.0)
	await picture("night")
	await get_out()
	main.light_override = "day"


func away(it: Dictionary) -> void:
	await get_in()
	main.walker.stop()
	main.arrange.put_away([it])
	await wait(1.5)
	check(sim.stored_count(ID) == 1 and main.person.action == "" and main.furniture.sets.bath._in < 0, "it can be put away with somebody in it")
	var stored: Dictionary = sim.state.bag.stored_items.filter(func(i: Dictionary) -> bool: return i.id == ID)[0]
	check(BathHouse.built(stored) == 4 and stored.look.tiles.size() == 2 and stored.parts.size() == 8, "as it is, with its tiles")
	var again := sim.place_stored(ID, Vector2i(1, 1), 2, main.clock.now())
	main.home.refresh()
	await wait(1.0)
	check(not again.is_empty() and BathHouse.built(again) == 4, "and stands again, the other way round")
	await get_in()
	var small: Dictionary = {}
	for bad: Variant in [{"tiles": "x"}, {"tiles": [1]}, null]:
		again.look = bad if bad != null else small
		main.home.refresh()
		await wait(0.3)
		check(main.home.things.has(int(again.uid)), "a look that can't be read is drawn as it comes: %s" % [bad])
