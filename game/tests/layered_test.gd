extends SceneTree
## Things made of things somebody made (core/layered.gd): the parts go in as they are, stay as they are, and come back.

const T0 := 1790000000.0
var failed := 0


func check(yes: bool, what: String) -> void:
	if not yes:
		failed += 1
		print("FAILED  ", what)


func _initialize() -> void:
	var content := Content.new()
	content.objects.test_lamp = {"id": "test_lamp", "name": "Lamp", "phase": "first", "cost": {"wax": 2}, "tags": ["lantern"], "parts": [{"of": ["clay_pot", "clay_vase"]}, {"of": ["clay_cup"], "n": 2}]}
	var sim := Sim.new(content, 1)
	sim.start_new(T0)
	sim.state.bag.stored_items = []
	sim.state.bag.materials = {"wax": 2}
	check(not sim.can_make("test_lamp"), "it can be made of nothing")
	var pot := {"id": "clay_pot", "from_place": "long_sand", "skin": null, "look": {"glaze": "white"}}
	var vase := {"id": "clay_vase", "from_place": "long_sand", "skin": null, "look": {"glaze": "ginger"}}
	var cups := [{"id": "clay_cup", "from_place": "x", "skin": null, "look": {"glaze": "a"}}, {"id": "clay_cup", "from_place": "x", "skin": null, "look": {"glaze": "b"}}]
	sim.state.bag.stored_items = [pot, vase, cups[0]].duplicate(true)
	check(not sim.can_make("test_lamp"), "one cup does for two")
	sim.state.bag.stored_items.append(cups[1].duplicate(true))
	var before: Array = sim.state.bag.stored_items.duplicate(true)
	sim.state.wanted_parts = {"test_lamp": [Sim.look_key(pot)]}
	check(sim.make("test_lamp"), "it can't be made")
	var lamp: Dictionary = sim.next_stored("test_lamp")
	check(lamp.parts.size() == 3 and lamp.parts[0] == pot, "the pot they chose isn't in it: %s" % [lamp])
	check(sim.stored_count("clay_vase") == 1 and sim.stored_count("clay_cup") == 0 and sim.stored_count("clay_pot") == 0, "the wrong things were taken")
	check(int(sim.state.bag.materials.wax) == 0, "the wax is still there")
	sim.unmake("test_lamp")
	var after: Array = sim.state.bag.stored_items
	check(after.size() == before.size() and before.all(func(b: Dictionary) -> bool: return b in after), "not everything came back as it was: %s" % [after])
	check(int(sim.state.bag.materials.wax) == 2, "the wax didn't come back")
	content.objects.test_bed = {"id": "test_bed", "name": "Bed", "phase": "first", "cost": {}, "tags": [], "parts": [{"of": ["clay_cup"]}, {"of": ["clay_vase"], "maybe": true}]}
	check(sim.make("test_bed") and sim.next_stored("test_bed").parts.size() == 1, "it took what nobody chose")
	sim.unmake("test_bed")
	sim.state.wanted_parts = {"test_bed": ["", Sim.look_key(vase)]}
	check(sim.make("test_bed") and sim.next_stored("test_bed").parts.size() == 2, "it left out what was chosen as well")
	content.objects.test_light = {"id": "test_light", "name": "Light", "phase": "first", "cost": {"wax": 1}, "tags": [], "parts": [{"of": ["clay_cup"]}, {"of": ["flower"], "n": 2}, {"of": ["dish:toasted_coconut"]}]}
	sim.state.bag.stored_items = [cups[0].duplicate(true)]
	sim.state.bag.gifts = {"pigface": 1}
	sim.state.kitchen.dishes = {"toasted_coconut": 2}
	check(not sim.can_make("test_light"), "one flower does for two")
	sim.state.bag.gifts = {"pigface": 2, "taro": 1}
	var had := JSON.stringify([sim.state.bag, sim.state.kitchen.dishes], "", true)
	check(sim.make("test_light") and sim.next_stored("test_light").parts.map(func(p: Dictionary) -> String: return p.id) == ["clay_cup", "gift:pigface", "gift:pigface", "dish:toasted_coconut"], "flowers and food didn't go in: %s" % [sim.next_stored("test_light")])
	check(not sim.state.bag.gifts.has("pigface") and Kitchen.bowls(sim, "toasted_coconut") == 1, "or weren't taken")
	var spots: Array = sim.tiles_of("terrace_1").filter(func(t: Vector2i) -> bool: return sim.can_place("lantern", t, 0))
	var light: Dictionary = sim.next_stored("test_light")
	light.id = "lantern"
	light.erase("fresh")
	var stands := sim.place_stored("lantern", spots[0], 0, T0)
	stands.id = "test_light"
	check(Layered.take_apart(sim, stands) and sim.stored_count("test_light") == 0, "it can't be taken apart where it stands")
	sim.state.bag.gifts = {"pigface": int(sim.state.bag.gifts.pigface), "taro": 1}
	check(JSON.stringify([sim.state.bag, sim.state.kitchen.dishes], "", true) == had, "not everything came back:\n%s\n%s" % [had, JSON.stringify([sim.state.bag, sim.state.kitchen.dishes], "", true)])
	print("layered: %s" % ("ok" if failed == 0 else "%d failed" % failed))
	quit(mini(failed, 1))
