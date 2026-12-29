extends "res://tests/pastime_kit.gd"
## The rules for blending tea.
## godot --headless --path game -s res://tests/tea_test.gd

const T0 := 1782000000.0


func play() -> void:
	in_the_pot()
	from_the_rack()
	what_opens()
	kept()
	cold()
	left_over()
	mended()


func fresh() -> Sim:
	var s := Sim.new(main.content, 7)
	s.start_new(T0)
	s.state.home.items.clear()
	return s


func leaf(id: String, dry := false) -> Dictionary:
	return {"id": id, "dry": dry}


func in_the_pot() -> void:
	var all := Content.new("res://data/content.json", "release")  # With those of places that aren't open yet.
	for id: String in Tea._data.in:
		check(all.plants.has(id), "%s is a plant" % id)
	for one: Dictionary in Tea._data.named:
		check(one.in.all(Tea.can_go_in), "%s can be made" % one.name)
	check(not Tea.can_go_in("moonflower") and not Tea.can_go_in("beach_glory"), "nothing that isn't safe to drink")
	check(Tea.blend([leaf("taro"), leaf("ginger", true), leaf("taro")]) == "ginger+taro", "a blend goes by what is in it")
	check(Tea.name_of("ginger+coast_rosemary") == "Headland tea" and Tea.name_of("finger_lime") == "Lime tea", "and has a name")
	check(Tea.color([leaf("ginger", true)]).v < Tea.color([leaf("ginger")]).v, "dried ones make it deeper")
	var s := fresh()
	s.state.bag.gifts = {"ginger": 2, "moonflower": 4}
	check(Tea.larder(s, T0) == [{"id": "ginger", "dry": false, "many": 2}], "only what can go in is offered")
	check(Tea.larder(s, T0, [leaf("ginger"), leaf("ginger")]).is_empty(), "and not what is in the pot already")
	check(not Tea.use(s, [leaf("ginger"), leaf("taro")], T0) and int(s.state.bag.gifts.ginger) == 2, "with one missing, nothing is taken")
	check(Tea.use(s, [leaf("ginger")], T0) and int(s.state.bag.gifts.ginger) == 1, "each is one picked thing")


func from_the_rack() -> void:
	var s := fresh()
	var rack := {"id": "drying_rack", "from_place": "long_sand", "skin": null, "uid": 900, "tile": [1, 1], "turn": 0}
	s.state.home.items.append(rack)
	s.state.bag.gifts = {"ginger": 1, "coast_rosemary": 1}
	Holds.put(s, rack, "gift", "ginger", T0)
	Holds.put(s, rack, "gift", "coast_rosemary", T0 + Holds.DRIES_IN)
	check(Tea.hanging(s, T0 + 10.0).is_empty(), "not until it is dry")
	check(Tea.hanging(s, T0 + Holds.DRIES_IN) == {"ginger": 1}, "then it is there")
	check(Tea.use(s, [leaf("ginger", true)], T0 + Holds.DRIES_IN) and Holds.count(rack) == 1, "and comes off its peg")
	check(int(s.state.bag.gifts.get("ginger", 0)) == 0, "without going by the satchel")
	check(not Tea.to_heap(s), "with no heap the leaves are just gone")
	var heap := {"id": Heap.ID, "from_place": "long_sand", "skin": null, "uid": 901, "tile": [3, 1], "turn": 0}
	s.state.home.items.append(heap)
	check(Tea.to_heap(s) and Heap.holds(heap) == 1, "with one they go on it")
	var hook := {"id": Bunches.ID, "from_place": "long_sand", "skin": null, "uid": 902, "tile": [2, 1], "turn": 0}
	s.state.home.items.append(hook)
	s.state.bag.gifts = {"ginger": 1}
	Holds.put(s, hook, "gift", "ginger", T0)
	check(Tea.hanging(s, T0 + Holds.DRIES_IN).is_empty(), "a bunch on a wall is left alone")


func what_opens() -> void:
	var s := fresh()
	check(Tea.room(s) == 1 and Tea.next(s) == ["two", 1], "one thing in the first pot")
	check(Tea.poured(s, "ginger", T0) == "two" and Tea.room(s) == 2, "then two")
	check(Tea.poured(s, "ginger", T0) == "" and int(s.state.tea.n) == 1, "the same again isn't new")
	for id: String in ["taro", "fig", "mango"]:
		Tea.poured(s, id, T0 + 1.0)
	check(Tea.room(s) == 3, "then three")
	var all: Array = Tea._data.in.keys()
	for a in all.size():
		for b in range(a + 1, all.size()):
			Tea.poured(s, Tea.blend([leaf(all[a]), leaf(all[b])]), T0 + 2.0 + a)
	check(int(s.state.tea.n) == 4 + all.size() * (all.size() - 1) / 2 and s.state.tea.blends.size() == Tea.REMEMBERED, "it goes on counting, and the save doesn't go on growing")
	check(Tea.next(s).is_empty(), "nothing left to open")


func kept() -> void:
	var s := fresh()
	check(not Tea.keep(s, "ginger"), "not yet")
	s.state.tea.n = Tea.OPENS.keep
	check(Tea.keep(s, "ginger+taro") and s.state.tea.kept == ["ginger+taro"], "a favourite is kept")
	s.state.bag.gifts = {"ginger": 1}
	check(Tea.again(s, "ginger+taro", T0).is_empty(), "something is missing")
	s.state.bag.gifts.taro = 1
	check(Tea.again(s, "ginger+taro", T0).size() == 2, "and can be made again")
	check(not Tea.keep(s, "ginger+taro") and s.state.tea.kept.is_empty(), "and let go")


func cold() -> void:
	var s := fresh()
	check(Tea.name_of("ginger", true) == "Cold ginger tea" and Tea.name_of("", true) == "Hot water", "cold tea says so")
	check(Tea.color([leaf("ginger")], true).get_luminance() > Tea.color([leaf("ginger")]).get_luminance(), "and is paler")
	Kitchen.drunk(s, T0, true)
	check(Kitchen.does(s, "greens", T0 + 60.0) and not Kitchen.does(s, "greens", T0 + Kitchen.HOT + 1.0) and s.state.kitchen.hot_until_utc == null, "it helps with watering for an hour, and doesn't warm")
	s.state.kitchen.good_utc.greens = T0 + Kitchen.FED
	Kitchen.drunk(s, T0, true)
	check(float(s.state.kitchen.good_utc.greens) == T0 + Kitchen.FED, "and takes nothing away from a plate of greens")
	Kitchen.drunk(s, T0, false)
	check(float(s.state.kitchen.hot_until_utc) == T0 + Kitchen.HOT, "hot tea warms")


func left_over() -> void:
	var s := fresh()
	Tea.leave(s, [leaf("ginger")])
	check(Tea.wet(s).is_empty(), "not yet")
	s.state.tea.n = Tea.OPENS.dye
	Tea.leave(s, [leaf("ginger"), leaf("fig"), leaf("lilly_pilly", true)])
	Tea.leave(s, [leaf("ginger")])
	check(Tea.wet(s) == ["ginger", "lilly_pilly"], "what has colour is left, one of each")
	var scarf := Wardrobe.find(s, "scarf", T0)
	s.state.bag.gifts = {"ginger": 1}
	check(Wardrobe.dye(s, int(scarf.uid), Tea.WET + "ginger") and scarf.dye == "ginger", "it colours a scarf")
	check(Tea.wet(s) == ["lilly_pilly"] and int(s.state.bag.gifts.ginger) == 1, "and costs no flower")
	check(not Wardrobe.dye(s, int(scarf.uid), Tea.WET + "taro") and scarf.dye == "ginger", "what isn't there colours nothing")
	check(Wardrobe.dye_back(s, int(scarf.uid), null, "ginger", Tea.WET + "ginger") and Tea.wet(s) == ["lilly_pilly", "ginger"] and int(s.state.bag.gifts.ginger) == 1, "undone, the leaves are back")


func mended() -> void:
	var state := {"tea": {"n": "x", "blends": {"ginger": T0, "taro": "no", "new_leaf+ginger": T0}, "kept": ["ginger", 4], "wet": ["ginger", 3]}}
	var said := PackedStringArray()
	Tea.mend(state, said)
	check(state.tea.blends.keys() == ["ginger", "new_leaf+ginger"] and state.tea.kept == ["ginger"] and int(state.tea.n) == 2 and state.tea.told == {} and state.tea.wet == ["ginger"], "what is broken is dropped and the rest stays")
