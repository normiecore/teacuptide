extends "res://tests/pastime_kit.gd"
## A picnic hamper at home and ashore (core/outdoors.gd, play/outdoors.gd), a lantern with pressed flowers in it, and who
## comes to sit by a cloth on the sand (play/beach_company.gd). With a folder it keeps pictures:
##   godot --path game --fixed-fps 30 -s res://tests/picnic_test.gd -- FOLDER [rules|home|ashore|animal|weight]

const PLACE := "river_mouth"
const SPOT := "tree_0_6"
const Hamper := preload("res://look/models/home/hamper.gd")

var who := ""  ## Somebody passing who has nothing to tell.


func play() -> void:
	light("day")
	sim.mark_seen("made")
	for id: String in ["paper_lantern", "picnic_hamper"]:
		Patterns.learn(sim, id, main.clock.now())
	if wants("rules"):
		by_the_rules()
	if wants("home"):
		await at_home()
	if wants("ashore"):
		await ashore()
	if "room" in only:
		await room_everywhere()
	if wants("animal"):
		await an_animal()


## How many of the spots that can be cleared have room for a cloth, and for two beside it.
func room_everywhere() -> void:
	var without := []
	for place: String in ["long_sand", "river_mouth", "grass_shoulder", "sounding_caves", "washing_cove"]:
		await stand_on(place)
		for area: Shore in main.shore.parts():
			for id: String in Cuttings.TREES.get(area.place, {}).keys() + Patches.AT.get(area.place, {}).keys():
				if Wild.first(area.place, id) in Cuttings.IN_WATER:
					continue
				sim.state.wild = {area.place: {id: {"t": main.clock.now(), "grows_utc": null}}}
				main.ashore._lay_out(area)
				var way: int = main.wild.outdoors._best_way(area, id)
				var seats: int = 0 if way < 0 else main.wild.outdoors._seats_by(area, id, area.spot(id) + OutdoorPlay._ahead(way)).size()
				if seats < 2:
					without.append("%s %s %s: %d" % [area.place, id, area.spot(id), seats])
		await main.ashore.go_up()
		await wait(1.0)
	print("no room for two at: %s" % [without])


## The same as picture(), from close by. The view goes back by itself when nothing is touched for a while.
func close_up(what: String, zoom := 0.36) -> void:
	if pictures == "":
		return
	main.hud.hush()
	main.view.zoom = zoom
	await wait(1.2)
	main.view.zoom = zoom
	await picture(what)
	main.view.zoom = 0.75
	main.view.recentre()
	await wait(1.0)


## How many points of grass and other small things come up through the cloth.
func through_the_cloth(area: Shore) -> int:
	var back: Transform3D = (area.landing()._spread[area.place][0] as Transform3D).affine_inverse()
	var n := 0
	for part: Shore in area.landing().drawn():
		if not is_instance_valid(part._small):
			continue
		for node: MeshInstance3D in [part._small] + part._small.get_children().filter(func(c: Node) -> bool: return c is MeshInstance3D):
			if node.mesh == null or node.mesh.get_surface_count() == 0:
				continue
			for p: Vector3 in Better.parts_of(node.mesh)[0][Mesh.ARRAY_VERTEX]:
				var at := back * p
				n += int(absf(at.x) < Hamper.WIDE.x * 0.5 and absf(at.z) < Hamper.WIDE.y * 0.5 and at.y < 0.9 and p.y > area.floor_at(p.x, p.z) + 0.05)
	return n


func dish(id: String, look: Dictionary) -> Dictionary:
	var it := {"id": id, "from_place": "long_sand", "skin": null, "look": look}
	sim.state.bag.stored_items.append(it)
	return it


func empty_bag() -> void:
	var bag: Dictionary = sim.state.bag
	bag.stored_items = []
	bag.materials = {}
	bag.gifts = {}
	bag.keepsakes = []
	sim.state.kitchen.dishes = {}
	sim.state.erase("wanted_parts")
	sim.had = {}


func to_make_hamper() -> void:
	sim.state.bag.materials = {"reeds": 4, "cloth": 1}
	sim.state.cloth = ["coast_rosemary", "white", "sea_daisy"]
	dish("clay_cup", {"rings": Pottery.form("cup"), "glaze": "ginger", "bands": []})
	dish("clay_plate", {"rings": Pottery.form("plate"), "glaze": "beach_glory", "bands": []})


func by_the_rules() -> void:
	var bag: Dictionary = sim.state.bag
	check(BeachCompany.fault() == "", BeachCompany.fault())

	# The lantern.
	empty_bag()
	bag.materials = {"bark": 1, "copper": 1, "wax": 1}
	check(not Placing.can_make(sim, "paper_lantern"), "no lantern without flowers")
	bag.gifts = {"ginger": 1, "sea_daisy": 1}
	check(Placing.make(sim, "paper_lantern"), "a lantern of paperbark, copper, wax and two flowers")
	var lamp: Dictionary = bag.stored_items[-1]
	check(int(bag.gifts.get("ginger", 0)) == 0 and int(bag.materials.bark) == 0 and Layered.parts(lamp).size() == 2, "both flowers are in it")
	var dye := FurnitureModels.dye_of(lamp)
	check(dye in ["~ginger,sea_daisy", "~sea_daisy,ginger"], "and give it its colours: %s" % dye)
	check(ObjectModels.get_mesh("paper_lantern", dye) != ObjectModels.get_mesh("paper_lantern") and ObjectModels.lamp_point("paper_lantern") != Vector3.INF, "so it is a lamp unlike the one in its picture")
	Placing.unmake(sim, "paper_lantern")
	check(bag.stored_items.is_empty() and bag.gifts == {"ginger": 1, "sea_daisy": 1} and bag.materials == {"bark": 1, "copper": 1, "wax": 1}, "unmade, it gives everything back")
	bag.materials = {"reeds": 2, "copper": 1, "wax": 1}
	check(Placing.make(sim, "paper_lantern", true) and int(bag.materials.reeds) == 0, "reeds will do for the paper")

	# The hamper.
	empty_bag()
	to_make_hamper()
	check(Placing.make(sim, "picnic_hamper"), "a hamper of reeds, cloth and two dishes")
	var hamper: Dictionary = bag.stored_items[-1]
	check(hamper.woven == ["coast_rosemary", "white", "sea_daisy"] and Layered.parts(hamper).size() == 2, "it has the colours of the cloth, and the dishes")
	check("ginger" in FurnitureModels.dye_of(hamper) and "sea_daisy" in FurnitureModels.dye_of(hamper), "and shows both")
	check(not sim.is_on(hamper), "it is shut to begin with")
	check(Friends.story_of(hamper).get("woven", []) == hamper.woven, "friends are told the colours of its cloth")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(hamper))
	var said := PackedStringArray()
	Mend._thing(kept, said)
	check(said.is_empty() and FurnitureModels.dye_of(kept) == FurnitureModels.dye_of(hamper), "it looks the same after it has been saved: %s" % said)

	# Ashore.
	var now: float = main.clock.now()
	sim.state.wild = {PLACE: {SPOT: {"t": now, "grows_utc": null}}}
	var step := Outdoors.put(sim, PLACE, SPOT, "stored", Sim.look_key(hamper), now)
	check(not step.is_empty() and Outdoors.use(Outdoors.thing(sim, PLACE, SPOT)) == Outdoors.PICNIC, "it can stand on cleared ground")
	Kitchen.give_bowl(sim, Kitchen.dishes().keys()[0])
	var there := Outdoors.thing(sim, PLACE, SPOT)
	check(Placing.set_on(sim, there, "dish", Kitchen.dishes().keys()[0]) and sim.state.kitchen.dishes.is_empty(), "with a dish on its cloth")
	sim.switch(there)
	step = Outdoors.stow(sim, PLACE, SPOT, now)
	var back: Dictionary = bag.stored_items[-1]
	check(int(sim.state.kitchen.dishes.get(Kitchen.dishes().keys()[0], 0)) == 1 and back.id == "picnic_hamper" and not back.has("on") and not back.has("holds") and Layered.parts(back).size() == 2, "put away, everything comes back and it is shut")
	check(Wild.undo(sim, step) and Outdoors.thing(sim, PLACE, SPOT).get("holds") != null, "and Undo sets it out again, with the dish")
	sim.state.wild = {}


func at_home() -> void:
	empty_bag()
	sim.state.bag.stored_items = []
	to_make_hamper()
	Placing.make(sim, "picnic_hamper")
	sim.state.home.items = []
	sim.state.home.plants = []
	main.home.refresh()
	var free := Vector2i(3, 3)
	main.walker.enter(Vector2i(3, 2), main.home.tile_middle, main.open_at_home)
	var hamper := sim.place_stored("picnic_hamper", free, 0, main.clock.now())
	main.home.refresh()
	check(not hamper.is_empty(), "it stands at home")
	await wait(0.5)
	main.view.recentre()
	await close_up("home_shut")
	for open: bool in [true, false, true]:
		main.furniture.sets.hamper.touch(hamper, Vector2.ZERO)
		await until(func() -> bool: return sim.is_on(hamper) == open, "a touch %s it" % ("opens" if open else "shuts"))
		await wait(1.0)
	main.hud.hush()
	await wait(1.0)
	await close_up("home_open")
	check(Layered.take_apart(sim, hamper) and sim.state.bag.stored_items.size() == 2 and int(sim.state.bag.materials.cloth) == 1, "taken apart, it is dishes, reeds and cloth again")
	main.home.refresh()

	for flowers: Array in [["pigface", "coast_rosemary"], ["ginger", "sea_daisy"]]:
		empty_bag()
		sim.state.bag.materials = {"bark": 1, "copper": 1, "wax": 1}
		sim.state.bag.gifts = {flowers[0]: 1, flowers[1]: 1}
		Placing.make(sim, "paper_lantern")
		var lamp := sim.place_stored("paper_lantern", free, 0, main.clock.now())
		main.home.refresh()
		for hour: String in ["day", "night"]:
			light(hour)
			await wait(3.0)
			await close_up("lantern_%s_%s" % [flowers[0], hour])
		main.furniture.sets.lantern.touch(lamp, Vector2.ZERO)
		await wait(0.5)
		check(not sim.is_on(lamp), "a touch puts it out")
		main.furniture.sets.lantern.touch(lamp, Vector2.ZERO)
		await wait(0.5)
		check(sim.is_on(lamp), "and lights it")
		main.hud.hush()
		sim.put_away(lamp)
		main.home.refresh()
	light("day")


func kinds() -> Array:
	return main.wild.tokens.map(func(t: Dictionary) -> String: return t.kind)


func press(kind: String) -> void:
	await until(func() -> bool: return main.wild.tokens.any(func(t: Dictionary) -> bool: return t.kind == kind and t.at != Vector2.INF) and main.wild._out >= 1.0, "%s lies beside it: %s" % [kind, kinds()], 10.0)
	await wait(0.4)
	for token: Dictionary in main.wild.tokens:
		if token.kind == kind:
			await tap_at(token.at)
			return


## Somebody who is passing, known, and with nothing to tell.
func ashore() -> void:
	empty_bag()
	to_make_hamper()
	Placing.make(sim, "picnic_hamper")
	var hamper: Dictionary = sim.state.bag.stored_items[-1]
	var food := "jam" if Kitchen.dishes().has("jam") else str(Kitchen.dishes().keys()[0])
	Kitchen.give_bowl(sim, food)
	sim.state.wild = {PLACE: {SPOT: {"t": main.clock.now(), "grows_utc": null}}}
	for id: String in ["postie", "tam", "holiday", "gardener", "mapmaker", "baker", "choir_low"]:
		sim.state.people[id] = {"talks": 3}
		if who == "" and Folk.next(sim, id).kind not in Islanders.NEWS:
			who = id
		print("%s would say %s" % [id, Folk.next(sim, id).kind])
	Folk.of(sim).about[PLACE] = [who]
	await stand_on(PLACE)
	for there: Critters in main.wildlife.ashore.values():
		there.clear()
	var area: Shore = main.shore
	var company: BeachCompany = main.wild.company
	Outdoors.put(sim, PLACE, SPOT, "stored", Sim.look_key(hamper), main.clock.now())
	main.ashore._lay_out(area)
	var tile := area.spot(SPOT)
	main.walker.enter(tile + Vector2i(1, 2), area.at, area.can_walk)
	main.view.recentre()
	main.view.zoom = 0.75
	await wait(1.5)
	await close_up("ashore_1_shut")
	print("here: %s, could come: %s, said next: %s" % [area.people.keys(), company.can_come(area, tile), Folk.next(sim, who).kind])
	var stood: Vector2i = area.spot(who)
	await tap_at(main.view.unproject_position(main.wild._middle(area, SPOT)))
	await until(func() -> bool: return main.wild.outdoors.has_cloth(area, SPOT), "a touch opens it and lays out the cloth", 20.0)
	await until(func() -> bool: return main.wild.outdoors.is_by(area, SPOT) and main.person.action == "floor", "and the player sits down by it", 20.0)
	await press("lay")
	await until(func() -> bool: return main.hud.cloth.open and main.hud.cloth.things.size() == 1, "only what can be eaten may go on it")
	main.wild.act(main.hud.cloth.things[0])
	await until(func() -> bool: return Outdoors.thing(sim, PLACE, SPOT).get("holds") != null, "the dish lies on the cloth")
	check(main.person.action == "floor", "and they still sit there")
	check(through_the_cloth(area) == 0, "and nothing grows through the cloth")
	await until(func() -> bool: return company.who == who, "somebody from here gets up to come over", 20.0)
	await until(func() -> bool: return company.there, "and sits down by it", 30.0)
	await until(func() -> bool: return main.close.is_on(), "and says something", 30.0)
	check(main.sim.seen("sat:" + who), "it is remembered that they have said it")
	await wait(1.5)
	await picture("ashore_2_says")
	while main.close.is_on() or main.hud.is_open():
		await tap_at(Vector2(195, 700))
		await wait(0.8)
	check(company.who == who and main.person.action == "floor", "they both still sit there: %s, %s" % [company.who, main.person.action])
	company._next = 0.3
	await until(func() -> bool: return company._bite > 0.0, "they have some of it", 25.0)
	await wait(1.0)
	await close_up("ashore_3_eats")
	check(Outdoors.thing(sim, PLACE, SPOT).get("holds") != null, "and there is still as much of it")
	await tap_at(main.view.unproject_position(main.wild._middle(area, SPOT)))
	await wait(0.6)
	check(main.person.action == "floor", "a touch on it doesn't make the player get up")
	await press("stow")
	await until(func() -> bool: return Wild.is_bare(sim, PLACE, SPOT) and sim.state.bag.stored_items.size() == 1 and int(sim.state.kitchen.dishes.get(food, 0)) == 1, "put away, hamper and dish are in the satchel")
	await until(func() -> bool: return company.who == "", "and they go back", 30.0)
	check(area.spot(who) == stood and area.led.is_empty() and area.people[who].position.distance_to(area.at(stood)) < 0.1, "to where they stood")
	await press("back")
	await until(func() -> bool: return main.wild.outdoors.has_cloth(area, SPOT), "Undo sets it out again, open")

	# Nobody waits for it: with the player gone they get up too.
	main.wild.outdoors.sit_by(area, SPOT)
	await until(func() -> bool: return company.there, "they come again", 40.0)
	while main.close.is_on() or main.hud.is_open():
		await tap_at(Vector2(195, 700))
		await wait(0.8)
	main.walker.enter(Vector2i(13, 13), area.at, area.can_walk)
	await until(func() -> bool: return company.who == "", "when the player has gone they go as well", 40.0)
	main.walker.enter(tile + Vector2i(1, 2), area.at, area.can_walk)
	main.wild.outdoors.sit_by(area, SPOT)
	await until(func() -> bool: return company.there, "and once more", 40.0)
	company.part()
	check(company.who == "" and area.spot(who) == stood, "and at once, when the beach is left")


## An animal with a name, whom play/whereabouts.gd would otherwise walk about.
func an_animal() -> void:
	sim.state.wild = {}
	for id: String in Named.all():
		Named.of(sim)[id] = Named.NEW.duplicate(true)
		for c: Dictionary in Named.chapters(id):
			Named.of(sim)[id].told[c.id] = main.clock.now() - 9.0 * 86400.0
	if main.shore:
		await main.ashore.go_up()
		await until(func() -> bool: return main.shore == null and main.mode == main.Mode.HOME, "back up")
	await stand_on("long_sand")
	var company: BeachCompany = main.wild.company
	var found: Shore = null
	await wait(2.0)
	for part: Shore in main.shore.parts():
		var s: NeighbourSpots = main.whereabouts.spots.get(part.place)
		if s == null:
			continue
		for id: String in s.ones:
			var one: NeighbourSpots.One = s.ones[id]
			print("%s: %s at %s, %s, %s" % [part.place, id, one.tile, one.manner, company.data.lines.has(id)])
		if part.place == "dunes":
			found = part
	check(found != null and not main.whereabouts.spots.dunes.ones.is_empty(), "somebody is in the dunes")
	var now: float = main.clock.now()
	var spot := ""
	for id: String in ["patch_flower", "patch_grass"]:
		sim.state.wild = {"dunes": {id: {"t": now, "grows_utc": null, "thing": {"id": "picnic_hamper", "from_place": "long_sand", "skin": null, "woven": ["ginger"]}}}}
		main.ashore._lay_out(found)
		if main.wild.outdoors._best_way(found, id) >= 0 and main.wild.outdoors._seats_by(found, id, found.spot(id)).size() > 1 and not company.can_come(found, found.spot(id)).is_empty():
			spot = id
			break
	check(spot != "", "there is room for a cloth somewhere near them")
	main.walker.enter(main.wild.outdoors._seats_by(found, spot, found.spot(spot))[0], found.at, main.shore.can_walk)
	main.view.recentre()
	main.view.zoom = 0.75
	await wait(1.5)
	main.wild.outdoors.touched(found, spot)
	Kitchen.give_bowl(sim, "jam")
	Placing.set_on(sim, Outdoors.thing(sim, "dunes", spot), "dish", "jam")
	main.ashore._lay_out(found)
	await until(func() -> bool: return company.who != "", "one of them gets up to come over", 30.0)
	var guest := company.who
	var from := company._from
	await until(func() -> bool: return company.there, "and sits down by the cloth", 60.0)
	await until(func() -> bool: return main.close.is_on(), "and says something", 30.0)
	await wait(1.5)
	await picture("dunes_says")
	while main.close.is_on() or main.hud.is_open():
		await tap_at(Vector2(195, 700))
		await wait(0.8)
	await wait(6.0)
	await close_up("dunes_sits")
	check(company.who == guest, "they stay when they have said it")
	main.walker.get_up()
	company.thank()
	check(company.who == "", "thanked, they are free to go")
	var s: NeighbourSpots = main.whereabouts.spots.dunes
	await until(func() -> bool: return s.has(guest) and s.ones[guest].tile == from and not s.ones[guest].is_busy(), "and walk back to where they were: %s" % from, 60.0)
