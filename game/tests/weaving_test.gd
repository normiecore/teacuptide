extends "res://tests/either_test.gd"
## Cloth (core/weaving.gd): what is on the loom can be kept, a piece for every stripe, and what is made of it has its colours.


func _loom(stripes: Array) -> Dictionary:
	return {"id": "loom", "uid": 5, "look": {"stripes": stripes}}


func case_a_piece_for_every_stripe() -> void:
	var s := fresh()
	with(s, {"fibre": 5})
	var loom := _loom(["taro", "white"])
	check(Weaving.keep(s, loom, loom.look.stripes) == 2 and int(s.state.bag.materials.cloth) == 2 and int(s.state.bag.materials.fibre) == 1, "two for four grass")
	check(not loom.look.has("stripes") and Materials.shown(s).has("cloth"), "the loom is empty and the satchel counts cloth")
	loom = _loom(["taro", "white"])
	check(Weaving.keep(s, loom, loom.look.stripes) == 0 and loom.look.stripes.size() == 2 and int(s.state.bag.materials.fibre) == 1, "nothing is taken when there is too little")
	check(Weaving.keep(s, _loom([]), []) == 0, "an empty loom gives nothing")


func case_it_keeps_its_colours() -> void:
	var s := fresh()
	s.state.patterns_utc = {"curtains": T0, "sofa": T0}
	with(s, {"cloth": 3, "planks": 1})
	s.state.cloth = ["taro", "white"]
	check(s.make("curtains") and s.state.bag.stored_items.size() == 2 and s.state.bag.stored_items.all(func(i: Dictionary) -> bool: return i.woven == ["taro", "white"]), "both curtains have them")
	var one: Dictionary = s.state.bag.stored_items[0]
	check(FurnitureModels.dye_of(one) == "=woven:taro,white", "and it shows: " + FurnitureModels.dye_of(one))
	check(Friends.story_of(one).get("woven") == ["taro", "white"], "a friend sees them")
	s.state.cloth = ["pigface"]
	check(s.make("curtains") and Sim.look_key(s.state.bag.stored_items[-1]) != Sim.look_key(one), "the next cloth is another pile")
	s.unmake("curtains")
	check(int(s.state.bag.materials.cloth) == 2 and s.state.bag.stored_items.size() == 2, "taken back, the cloth is there again")
	one.skin = "pigface"
	check(FurnitureModels.dye_of(one) == "pigface", "it can be coloured like any other")


func case_old_and_broken_homes() -> void:
	var s := fresh()
	check(s.state.cloth == [] and Weaving.colours(s) == ["white"], "a home without cloth has none, and undyed is its colour")
	s.state.cloth = ["taro", 4, "no such flower"]
	s.state.bag.stored_items = [{"id": "curtains", "skin": null, "other": true, "woven": "taro"}, {"id": "curtains", "skin": null, "other": true, "woven": ["taro", 7]}]
	Mend.home(s.state, s.content, T0)
	check(s.state.cloth == ["taro"] and not s.state.bag.stored_items[0].has("woven") and s.state.bag.stored_items[1].woven == ["taro"], "what can't be read is dropped: %s %s" % [s.state.cloth, s.state.bag.stored_items])


func case_where_it_comes_from() -> void:
	var s := fresh()
	check(Refine.maker_of("cloth") == "loom" and Refine.where_is(s, "cloth", T0).how == "made_no_loom", "nobody knows a loom yet")
	s.state.home.items.append({"id": "loom", "uid": 900, "tile": [2, 2], "turn": 0})
	check(Refine.where_is(s, "cloth", T0).how == "made_loom", "the loom at home makes it")
	for how: String in ["made_loom", "made_no_loom"]:
		check(main.words.home.stuff_where.has(how), "there are words for " + how)


func case_every_woven_thing_changes() -> void:
	for id: String in FurnitureModels.WOVEN:
		check(Weaving.is_of(Either.second(main.content, Sizes.kind(id))), "%s can be of cloth" % id)
		var plain: PackedColorArray = Better.parts_of(ObjectModels.whole(id))[0][Mesh.ARRAY_COLOR]
		var woven: PackedColorArray = Better.parts_of(ObjectModels.whole(id, "=woven:taro,white"))[0][Mesh.ARRAY_COLOR]
		check(plain != woven, "%s looks woven" % id)


func case_cloth_can_be_of_cotton_or_wool() -> void:
	var s := fresh()
	with(s, {"fibre": 1})
	s.state.bag.gifts = {"cotton": 3}
	check(Weaving.cost_of(2, s) == {"cotton": 2} and Weaving.can_keep(s, 2), "without enough grass, cotton will do")
	check(Weaving.keep(s, {"look": {"stripes": ["taro", "white"]}}, ["taro", "white"]) == 2, "it is kept")
	check(int(s.state.bag.gifts.cotton) == 1 and int(s.state.bag.materials.fibre) == 1 and int(s.state.bag.materials.cloth) == 2, "for two heads and no grass")
	check(Weaving.cost_of(2, s) == {"fibre": 4} and not Weaving.can_keep(s, 2), "and with too little of either it asks for grass")
	s.state.bag.stored_items = [{"id": "knitting_basket", "from_place": "long_sand", "skin": null}]
	Knitted.part(s).get_or_add("raw", {})[Tailoring.WOOL] = 45
	check(Weaving.cost_of(2, s) == {Tailoring.WOOL: 40}, "wool does as well: %s" % [Weaving.cost_of(2, s)])
	var had := Tailoring.wool(s)
	check(Weaving.keep(s, {"look": {"stripes": ["taro", "white"]}}, ["taro", "white"]) == 2 and Tailoring.wool(s) == had - 40, "for forty rows: %d of %d" % [Tailoring.wool(s), had])
