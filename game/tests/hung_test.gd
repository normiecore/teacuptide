extends "res://tests/home_base.gd"
## The glass garden and the hanging garden: their rules, then by touch in the garden.
## godot --headless --path game --fixed-fps 160 -s res://tests/hung_test.gd

const Models := preload("res://look/models/home/hung.gd")
const T0 := 1782000000.0
const JAR := "glass_garden"
const HANGS := "hanging_garden"


func play() -> void:
	in_and_out()
	mends()
	drawn()
	rules()
	walked_under()
	saved()
	on_a_shelf()
	from_the_heap()
	await jar_by_hand()
	await hanging_by_hand()


func fresh() -> Sim:
	var s := Sim.new(main.content, 7)
	s.start_new(T0)
	s.state.home.terraces = ["terrace_1", "terrace_2", "terrace_3"]
	s.state.home.items = []
	s.state.home.plants = []
	return s


func stood(s: Sim, id: String, at := Vector2i(1, 2), turn := 0) -> Dictionary:
	s.state.bag.stored_items.append({"id": id, "from_place": "long_sand", "skin": null})
	return s.place_stored(id, at, turn, T0)


# --- Rules ------------------------------------------------------------------------------------------------------------


## Whatever goes in comes out just as it was, and changing one for another loses neither.
func in_and_out() -> void:
	var s := fresh()
	var jar := stood(s, JAR)
	s.state.bag.seeds = {"sea_daisy": 1}
	s.state.bag.gifts = {"pigface": 2}
	var fern := s._add_plant("nest_fern", Vector2i(3, 3), "long_sand", T0)
	fern.stage = 2
	fern.name = "Fern"
	MakeSpace.lift_out(s, fern, T0)
	var dug: Dictionary = s.state.bag.potted[0].duplicate(true)
	check(GlassGarden.choices(s) == [["potted", "nest_fern"], ["seed", "sea_daisy"], ["gift", "pigface"]], "what there is to choose from: %s" % [GlassGarden.choices(s)])
	check(GlassGarden.put(s, jar, "potted", "nest_fern") and s.state.bag.potted.is_empty() and GlassGarden.plant(jar) == "nest_fern", "a fern that was dug up goes in")
	check(GlassGarden.put(s, jar, "seed", "sea_daisy") and s.state.bag.potted == [dug] and int(s.state.bag.seeds.sea_daisy) == 0, "a seed instead, and the fern is back as it was")
	check(GlassGarden.put(s, jar, "gift", "pigface") and int(s.state.bag.seeds.sea_daisy) == 1 and int(s.state.bag.gifts.pigface) == 1, "a flower instead, and the seed is back")
	check(GlassGarden.take(s, jar) == ["gift", "pigface"] and int(s.state.bag.gifts.pigface) == 2 and not jar.has("look"), "and out again, and it is like any other")
	check(GlassGarden.take(s, jar).is_empty() and not GlassGarden.put(s, jar, "gift", "lilly_pilly") and not GlassGarden.put(s, jar, "seed", "taro"), "nothing large goes in, and nothing that isn't there")
	GlassGarden.put(s, jar, "potted", "nest_fern")
	s.put_away(jar)
	check(s.state.bag.stored_items.any(func(i: Dictionary) -> bool: return i.id == JAR and i.get("look", {}).get("was", {}).get("id") == "nest_fern"), "it goes into the satchel with its garden in it")
	for id: String in GlassGarden.SMALL:
		check(main.content.plants.has(id) and Models.GROWS.has(id), "%s is a plant and has a drawing" % id)


func mends() -> void:
	for look: Variant in [{"plant": 7}, {"plant": "nest_fern", "from": "potted", "was": 3}, {"plant": "sea_daisy"}, {"from": "gift"}, {"rich": "yes", "plant": "sea_daisy", "from": 4}, {"plant": "of_a_newer_build", "from": "seed"}, "nothing"]:
		var s := fresh()
		var jar := stood(s, JAR)
		jar.look = look
		var home: Dictionary = JSON.parse_string(JSON.stringify(s.state))
		Mend.home(home, s.content, T0)
		var after: Dictionary = home.home.items.filter(func(i: Dictionary) -> bool: return i.id == JAR)[0]
		Models.own_mesh(JAR, Models.own_look(after))
		var again := Sim.new(main.content, 7)
		again.resume(home, T0 + 60.0)
		var there := GlassGarden.plant(after)
		var out := GlassGarden.take(again, again.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == JAR)[0])
		check((there == "") == out.is_empty(), "a broken jar (%s) still gives back what it says is in it" % [look])


func drawn() -> void:
	for id: String in GlassGarden.SMALL:
		var mesh := Models.own_mesh(JAR, Models.own_look({"id": JAR, "look": {"plant": id, "rich": true}}))
		check(mesh.get_surface_count() == 1 and mesh.surface_get_array_index_len(0) / 3 <= 2000, "%s in a jar is one light mesh: %d" % [id, mesh.surface_get_array_index_len(0) / 3])
	var parts := []
	for i in 3:
		parts.append({"id": ["clay_pot", "clay_bowl"][i % 2], "look": {"rings": Pottery.form(["pot", "bowl"][i % 2]), "glaze": ["pigface", "white", "beach_glory"][i], "bands": []}})
	var one := {"id": HANGS, "parts": parts}
	var mesh := Models.own_mesh(HANGS, Models.own_look(one))
	check(mesh.get_surface_count() == 1 and mesh.surface_get_array_index_len(0) / 3 <= 4000, "with three of one's own it is one mesh too: %d" % (mesh.surface_get_array_index_len(0) / 3))
	var rooms := FurnitureModels.rooms(one)
	check(rooms.size() == 3 and rooms[0].x > rooms[1].x, "the earth is where each pot has it: %s" % [rooms])
	for broken: Variant in [[], [{"id": "clay_pot"}], [{"id": "bench"}, 3, null], "none"]:
		check(Models.own_mesh(HANGS, JSON.stringify({"parts": broken})) != null and FurnitureModels.rooms({"id": HANGS, "parts": broken}).size() == 3, "and with parts that are wrong it is as in its picture")


func rules() -> void:
	for turn in 4:
		var s := fresh()
		var it := stood(s, HANGS, Vector2i(1, 2), turn)
		var cells := s.own_cells(HANGS, Vector2i(1, 2), turn)
		check(UnderGlass.beds(s, it).size() == 3, "three pots to plant in, turned %d" % turn)
		for t in cells:
			check(s.can_plant(t, -1, "beach_glory") and not s.can_plant(t, -1, "banana") and Placing.goes_under(s, it, t), "something small fits in each, nothing tall does, and each is walked under")
		check(s.can_place("rug", cells[0], 0) or s.can_place("path", cells[0], 0), "there may be a path under it")
		s.state.bag.seeds.pigface = 1
		var plant := s.plant_seed("pigface", cells[0], T0)
		check(not plant.is_empty() and UnderGlass.is_overhead(s, cells[0]), "it grows up there")
		s._advance_plants(T0 + 500.0 * 3600.0)
		check(s.is_grown(plant), "and grows up")
		check(s.move_thing(it, Vector2i(2, 1), (turn + 1) % 4) and s.plant_at(s.own_cells(HANGS, Vector2i(2, 1), (turn + 1) % 4)[0]) == plant, "it takes its plants along, turned too")
		s.put_away(it)
		check(s.state.home.plants.has(plant) or s.state.bag.potted.any(func(p: Dictionary) -> bool: return p.id == "pigface"), "put away, its plant isn't lost")


func walked_under() -> void:
	clear()
	var it := put(HANGS, Vector2i(1, 2))
	plant("beach_glory", Vector2i(2, 2))
	for x in range(1, 4):
		check(main.open_at_home(Vector2i(x, 2)), "somebody can stand under pot %d" % x)
		check(main.home.can_cross(Vector2i(x, 1), Vector2i(0, 1)) and main.home.can_cross(Vector2i(x, 2), Vector2i(0, 1)), "and walk through")
	check(main.home.can_cross(Vector2i(0, 2), Vector2i(1, 0)), "from the end as well")
	check(not main.home.can_cross(Vector2i(0, 1), Vector2i(1, 1)), "but not cutting through a post")
	check(not it.is_empty() and Models.LOW - 0.05 > PersonModel.HAT_ON.y + 0.2, "nobody's hat reaches the pots")


func saved() -> void:
	var s := fresh()
	var it := stood(s, HANGS)
	it.parts = [{"id": "clay_pot"}, {"id": "clay_bowl"}, {"id": "clay_pot"}]
	s._add_plant("moonflower", Vector2i(2, 2), "long_sand", T0)
	var jar := stood(s, JAR, Vector2i(4, 4))
	s.state.bag.seeds = {"sea_daisy": 1}
	GlassGarden.put(s, jar, "seed", "sea_daisy")
	var again := Sim.new(main.content, 7)
	again.resume(SaveFile.decode(SaveFile.encode(s.state)), T0 + 60.0)
	check(again.plant_at(Vector2i(2, 2)).get("id") == "moonflower" and Layered.parts(again.item_at(Vector2i(2, 2))).size() == 3, "pots and plant are saved")
	check(GlassGarden.plant(again.item_at(Vector2i(4, 4))) == "sea_daisy", "and the jar's garden")


## With what grows in it, and back the same.
func on_a_shelf() -> void:
	for on: String in ["keepsake_shelf", "table"]:
		var s := fresh()
		var shelf := stood(s, on)
		var jar := stood(s, JAR, Vector2i(4, 4))
		s.state.bag.seeds = {"sea_daisy": 1}
		GlassGarden.put(s, jar, "seed", "sea_daisy")
		s.put_away(jar)
		var pots := Shelf.pots_in_satchel(s)
		check(pots.size() == 1, "a jar in the satchel may stand on a %s" % on)
		if pots.is_empty():
			continue
		check(Shelf.set_at(s, shelf, Shelf.first_free(shelf, "stored"), "stored", pots[0][0]), "and does")
		check(shelf.get("pots", []).any(func(p: Dictionary) -> bool: return GlassGarden.plant(p.thing) == "sea_daisy"), "with its plant")
		Shelf.clear(s, shelf)
		check(s.state.bag.stored_items.any(func(i: Dictionary) -> bool: return GlassGarden.plant(i) == "sea_daisy"), "and comes back with it")


func from_the_heap() -> void:
	var s := fresh()
	var jar := stood(s, JAR, Vector2i(4, 4))
	var heap := stood(s, Heap.ID)
	check(GlassGarden.heap_for(s, jar).is_empty() and not GlassGarden.enrich(s, jar), "an empty heap has nothing for it")
	Heap._fill(s, heap, Heap.TAKES)
	var had := Heap.holds(heap) + Heap.soil(heap) * Heap.TAKES
	check(GlassGarden.enrich(s, jar) and GlassGarden.is_rich(jar) and Heap.holds(heap) + Heap.soil(heap) * Heap.TAKES < had, "a handful of soil goes in")
	check(not GlassGarden.enrich(s, jar), "once is enough")


# --- By touch ---------------------------------------------------------------------------------------------------------


func clear() -> void:
	sim.state.home.items = []
	sim.state.home.plants = []
	sim.state.bag.stored_items = []
	sim.state.bag.potted = []
	sim.state.bag.seeds = {}
	main.home.refresh()


func token(kind: String) -> Dictionary:
	for t: Dictionary in main.arrange.tokens:
		if t.kind == kind:
			return t
	return {}


func tap_token(kind: String) -> void:
	await until(func() -> bool: return main.arrange._out > 0.95 and not token(kind).is_empty(), "there is a %s button" % kind, 6.0)
	await wait(0.3)
	if not token(kind).is_empty():
		await tap_at(token(kind).at)


func jar_by_hand() -> void:
	clear()
	sim.state.bag.gifts = {}
	put(JAR, Vector2i(3, 3))
	var on: Vector3 = Models.TOUCH[JAR][0]
	await tap_thing(JAR, on)
	await wait(1.0)
	check(not main.hud.cloth.open, "with nothing to choose from there is no tray")
	sim.state.bag.seeds = {"moonflower": 2}
	sim.state.bag.gifts = {"pigface": 1}
	await tap_thing(JAR, on)
	await tap_on_cloth("seed", "moonflower")
	await until(func() -> bool: return GlassGarden.plant(thing(JAR)) == "moonflower", "a seed is planted in it")
	check(int(sim.state.bag.seeds.moonflower) == 1, "and there is one fewer")
	await until(func() -> bool: return not main.hud.cloth.open and main.hud.cloth.out < 0.05, "the tray is away")
	var hung: Node = main.furniture.sets.hung
	for i in 3:
		await tap_thing(JAR, on)
		await until(func() -> bool: return not hung._on.is_empty(), "mist comes up on the glass")
		if i == 2:
			check(hung._on.who != null, "the third time somebody is in there")
			await until(func() -> bool: return hung._on.is_empty() or hung._on.who.visible, "and looks out")
			await picture("jar_somebody")
		await until(func() -> bool: return hung._on.is_empty(), "and goes again")
		check(GlassGarden.plant(thing(JAR)) == "moonflower", "a touch leaves the plant where it is")
	await tap_thing(JAR, on)  # What can be done lies there for a few seconds from the touch.
	await tap_token("replant")
	await tap_on_cloth("back")
	await until(func() -> bool: return GlassGarden.plant(thing(JAR)) == "" and int(sim.state.bag.seeds.moonflower) == 2, "it can be taken out again")


func hanging_by_hand() -> void:
	clear()
	put(HANGS, Vector2i(1, 2))
	sim.state.bag.seeds = {"beach_glory": 1, "banana": 1}
	await tap_thing(HANGS, Models.TOUCH[HANGS][1])
	await until(func() -> bool: return main.hud.cloth.open and main.hud.cloth.out > 0.95, "a touch on an empty pot offers seeds")
	var offered: Array = main.hud.cloth.things.filter(func(t: Dictionary) -> bool: return t.kind == "seed").map(func(t: Dictionary) -> String: return t.id)
	check(offered == ["beach_glory"] and int(sim.state.bag.seeds.banana) == 1, "a tree, which wouldn't grow there, isn't among them: %s" % [offered])
	await tap_on_cloth("seed", "beach_glory")
	await plant_it()
	await until(func() -> bool: return sim.state.home.plants.size() == 1, "something small is")
	if sim.state.home.plants.is_empty():
		return
	var plant: Dictionary = sim.state.home.plants[0]
	check(UnderGlass.is_overhead(sim, Sim.tile_of(plant)), "it is up in a pot")
	var node: Node3D = main.home.things[int(plant.uid)]
	await wait(1.0)
	check(absf(node.position.y - main.home.soil_at(Sim.tile_of(plant)).y) < 0.03, "and drawn there")
	plant.cared_this_stage = false
	await wait(4.0)
	var at := func() -> Vector2: return on_screen(node.global_position + Vector3(0, 0.05, 0))
	await bring(at)
	check(main.hands.thing_at(at.call()).get("uid", -1) in [plant.uid, thing(HANGS).uid], "it can be touched up there")
	sim._advance_plants(main.clock.now() + 500.0 * 3600.0)
	main.home.refresh()
	check(sim.is_grown(plant), "it grows up")
	await wait(1.0)
	await picture("hanging")


## The button over the tray, if this tray has one.
func plant_it() -> void:
	await wait(0.6)
	if main.hud.cloth.open:
		await tap_act()
