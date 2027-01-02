extends "res://tests/either_test.gd"
## Clothes sewn of cloth (core/tailoring.gd): the winter coat and what it is lined and buttoned with, and the finer version of
## ten others. Every price is paid as it says and comes back when it is unpicked, and the cloth can be seen in it.

const COAT := "winter_coat"
const FINER := ["striped_shirt", "dungarees", "apron", "slippers", "walking_boots", "small_bag", "sun_dress", "shawl", "night_shirt", "bow", "neckerchief", "bell_ribbon", "night_cap"]


## A home that knows the coat, with this in the satchel, needles, and so much wool nobody has spun.
func ready_for_it(has: Dictionary, raw := 0, balls := {}) -> Sim:
	var s := fresh()
	s.state.patterns_utc = {COAT: T0}
	with(s, has)
	s.state.cloth = ["taro", "white"]
	if raw > 0 or not balls.is_empty():
		s.state.bag.stored_items = [{"id": "knitting_basket", "from_place": "long_sand", "skin": null}]
		var k := Knitted.part(s)
		k.raw = {"wool": raw}
		k.balls = balls
	return s


func case_the_coat_waits_for_cloth() -> void:
	var s := fresh()
	check(not Patterns.knows(s, COAT) and not Wardrobe.can_sew(s, COAT), "nobody knows it at first")
	check(Unfold.turn_of(s, COAT) == 46 and not Deeds.met(s, Wardrobe.about(COAT).after), "it has its turn")
	with(s, {"fibre": 2})
	check(Weaving.keep(s, {"id": "loom", "uid": 5, "look": {"stripes": ["taro"]}}, ["taro"]) == 1 and Deeds.met(s, Wardrobe.about(COAT).after), "the first cloth brings it")


func case_layers_are_paid_and_come_back() -> void:
	var s := ready_for_it({"cloth": 3, "shells": 1, "fibre": 9, "clay": 1}, 25, {"ginger": 30, "cotton.taro": 50})
	check(whole(Tailoring.price(s, COAT)) == {"cloth": 3, "shells": 1, "wool": 40}, "shells and wool where there are both: %s" % Tailoring.price(s, COAT))
	var before: Dictionary = s.state.bag.materials.duplicate()
	var item := Wardrobe.sew(s, COAT, T0)
	check(item.woven == ["taro", "white"] and item.buttons == "shells" and item.lining == [["wool", 25], ["ginger", 15]], "it knows what it is made of: %s" % item)
	check(whole(s.state.bag.materials) == {"fibre": 9, "clay": 1} and Knitted.ball(Knitted.kept(s), "ginger") == 15 and Knitted.ball(Knitted.kept(s), "cotton.taro") == 50, "and cotton is no lining")
	check(Wardrobe.look_of(item).dye == "=cloth:taro,white;shells;moonflower", "it is lined in the colour of most of its wool: " + Wardrobe.look_of(item).dye)
	Wardrobe.wear(s, int(item.uid), T0)
	check(Wardrobe.is_warm(s) and Wardrobe.has_made_warm(s), "it is warm")
	check(Tailoring.unpick(s, int(item.uid)) and whole(s.state.bag.materials) == whole(before) and Knitted.raw(Knitted.kept(s), "wool") == 25 and Knitted.ball(Knitted.kept(s), "ginger") == 30, "unpicked, all of it is back")
	check(Wardrobe.by_uid(s, int(item.uid)).is_empty() and not Tailoring.unpick(s, int(item.uid)), "once")


func case_without_wool_or_shells() -> void:
	var s := ready_for_it({"cloth": 3, "clay": 1, "fibre": 4})
	check(whole(Tailoring.price(s, COAT)) == {"cloth": 3, "clay": 1, "fibre": 3}, "clay and grass: %s" % Tailoring.price(s, COAT))
	var item := Wardrobe.sew(s, COAT, T0)
	check(item.buttons == "clay" and item.lining == [] and Wardrobe.look_of(item).dye == "=cloth:taro,white;clay;grass", "so it is")
	check(Tailoring.unpick(s, int(item.uid)) and whole(s.state.bag.materials) == {"cloth": 3, "clay": 1, "fibre": 4}, "and back")
	s = ready_for_it({"cloth": 3})
	check(whole(Wardrobe.short_of(s, COAT)) == {"shells": 1, "fibre": 3} and Wardrobe.sew(s, COAT, T0).is_empty(), "nobody without needles is asked for wool: %s" % Wardrobe.short_of(s, COAT))
	s = ready_for_it({"cloth": 3, "shells": 1}, 10)
	check(whole(Wardrobe.short_of(s, COAT)) == {"wool": 30}, "with them, so many rows more: %s" % Wardrobe.short_of(s, COAT))


func case_each_layer_can_be_chosen() -> void:
	var s := ready_for_it({"cloth": 3, "shells": 1, "clay": 1, "fibre": 9}, 40)
	check(Tailoring.choices(s, COAT).keys() == ["winter_coat.buttons", "winter_coat.lining"], "two things to choose")
	Either.swap(s, "winter_coat.buttons")
	check(whole(Tailoring.price(s, COAT)) == {"cloth": 3, "clay": 1, "wool": 40}, "clay, and wool still")
	var clay := Tailoring.would_be(s, COAT)
	check(Wardrobe.look_of(Wardrobe.sew(s, COAT, T0)).dye == clay and ";clay;" in clay, "it turns out as it was shown")
	var a: PackedColorArray = Better.parts_of(ClothesModels.torso(COAT, clay))[0][Mesh.ARRAY_COLOR]
	var b: PackedColorArray = Better.parts_of(ClothesModels.torso(COAT, clay.replace("clay", "shells")))[0][Mesh.ARRAY_COLOR]
	check(a.size() == b.size() and a != b, "and other buttons look different")


func case_dyed() -> void:
	var s := ready_for_it({"cloth": 9, "shells": 1, "fibre": 9})
	s.state.bag.gifts = {"ginger": 2}
	var coat := Wardrobe.sew(s, COAT, T0)
	check(Wardrobe.colour_of(coat) == "taro", "it goes by its first colour")
	check(Wardrobe.dye(s, int(coat.uid), "ginger") and Wardrobe.look_of(coat).dye.begins_with("=cloth:ginger,white;"), "a dyed coat keeps its bands")
	Either.swap(s, "shawl")
	var shawl := Wardrobe.sew(s, "shawl", T0)
	check(Wardrobe.look_of(shawl).dye == "=cloth:taro,white" and Wardrobe.dye(s, int(shawl.uid), "ginger") and Wardrobe.look_of(shawl).dye == "ginger", "a shawl is one colour then")
	check(Wardrobe.undye(s, int(shawl.uid)) and Wardrobe.look_of(shawl).dye == "=cloth:taro,white", "and plain water brings them back")


func case_ten_finer_ones() -> void:
	var with_two := Wardrobe.garments().keys().filter(func(id: String) -> bool: return Wardrobe.about(id).has("or"))
	check(with_two.size() == FINER.size() and FINER.all(func(id: String) -> bool: return id in with_two), "these ten: %s" % [with_two])
	for id: String in FINER:
		var first := whole(Wardrobe.about(id).cost)
		var second := whole(Wardrobe.about(id)["or"])
		var s := fresh()
		with(s, first)
		check(whole(Tailoring.price(s, id)) == first and Tailoring.choices(s, id).is_empty(), "%s costs what it did" % id)
		var plain := Wardrobe.sew(s, id, T0)
		check(not plain.has("other") and not plain.has("woven") and whole(s.state.bag.materials) == {} and Wardrobe.look_of(plain).dye == "", "%s is as it was" % id)
		s.state.cloth = ["pigface", "white"]
		with(s, second)
		var fine := Wardrobe.sew(s, id, T0)
		check(fine.get("other", false) and fine.woven == ["pigface", "white"] and whole(s.state.bag.materials) == {}, "%s can be of cloth: %s" % [id, fine])
		check(ClothesModels.hung(id, Wardrobe.look_of(fine).dye) != ClothesModels.hung(id) and Tailoring.unpick(s, int(fine.uid)) and whole(s.state.bag.materials) == second, "%s shows it, and gives it back" % id)
		check(Tailoring.unpick(s, int(plain.uid)) and int(s.state.bag.materials.get("fibre", 0)) == int(first.fibre), "and so does a plain %s" % id)


func case_friends_and_damage() -> void:
	var good := "=cloth:taro,white;clay;ginger"
	check(Friends.tidy_worn({"body": {"id": COAT, "dye": good}}, Wardrobe.SLOTS).body.dye == good, "a friend sees the coat as it is")
	check(Friends.tidy_worn({"neck": {"id": "bow", "dye": "=cloth:taro,nobody"}}, Wardrobe.SLOTS).neck.dye == "=cloth:taro", "and only what this game knows")
	check(Friends.tidy_worn({"head": {"id": "straw_hat", "dye": "=cloth:taro"}}, Wardrobe.SLOTS).head.dye == "", "and only on what can be of cloth")
	var hung: Array = Friends._tidy_clothes([{"uid": 3, "id": COAT, "at": "line", "line_uid": 2, "peg": 0, "woven": ["taro", 4], "buttons": "gold", "lining": [["ginger", 40], ["x", 9], 3], "secret": "x"}])
	check(hung.size() == 1 and hung[0].woven == ["taro"] and not hung[0].has("buttons") and hung[0].lining == [["ginger", 40]] and not hung[0].has("secret"), "on a line too: %s" % [hung])
	var s := ready_for_it({"cloth": 3, "shells": 1, "fibre": 3})
	var item := Wardrobe.sew(s, COAT, T0)
	item.merge({"woven": 3, "buttons": 4, "lining": [["ginger", "many"], ["later.ginger", 5]], "other": "yes"}, true)
	Mend.home(s.state, s.content, T0)
	check(not item.has("woven") and not item.has("buttons") and item.lining == [["later.ginger", 5]] and not item.has("other"), "what can't be read is dropped, and a newer wool stays: %s" % item)
	check(ClothesModels.torso(COAT, Wardrobe.look_of(item).dye) != null, "and it can still be drawn")


func case_by_touch() -> void:
	await open_home(garden())
	sim.state.patterns_utc[COAT] = T0
	with(sim, {"fibre": 9, "cloth": 6, "shells": 2, "clay": 2})
	sim.state.cloth = ["taro", "white"]
	sim.state.bag.stored_items = [{"id": "knitting_basket", "from_place": "long_sand", "skin": null}]
	Knitted.part(sim).merge({"raw": {"wool": 60}, "balls": {}}, true)
	var had: String = Wardrobe.worn(sim).get("body", {}).get("id", "")
	main.dressing.open_clothes()
	await wait(0.5)
	var cloth: Cloth = main.hud.cloth
	main.satchel._chosen = "sew:" + COAT
	main.satchel.fill()
	check(cloth.chosen >= 0 and cloth.more.values() == ["Use clay", "Use long grass"], "the two small buttons: %s" % cloth.more)
	if cloth.chosen < 0:
		return
	var boxes := cloth._buttons()
	check(boxes.size() == 3 and boxes.values().all(func(b: Rect2) -> bool: return b.position.x >= 0.0 and b.end.x <= cloth.size.x and b.size.y >= 44.0), "all of them can be touched: %s" % boxes)
	check(cloth.stuff.has("wool") and int(cloth.purse_of.wool) == 60, "wool has its picture")
	main.satchel._do_more("either:winter_coat.buttons")
	check(cloth.more.values() == ["Use shells", "Use long grass"] and whole(cloth.things[cloth.chosen].cost) == {"cloth": 3, "clay": 1, "wool": 40}, "one touch each: %s %s" % [cloth.more, cloth.things[cloth.chosen].cost])
	main.satchel._do()
	await until(func() -> bool: return Wardrobe.worn(sim).get("body", {}).get("id") == COAT and main.arrange._away.has("back"), "it is sewn, and on, with Undo beside it")
	main.arrange._away.back.call()
	check(Wardrobe.worn(sim).get("body", {}).get("id", "") == had and int(sim.state.bag.materials.cloth) == 6 and Knitted.raw(Knitted.kept(sim), "wool") == 60, "Undo puts everything back")
	main.dressing.open_clothes()
	await wait(0.5)
	main.satchel._chosen = "sew:shawl"
	main.satchel.fill()
	check(cloth.more.values() == ["Use cloth"], "a shawl can be of cloth: %s" % cloth.more)
	with(sim, {"cloth": 3, "shells": 1})
	sim.state.bag.stored_items = [{"id": "knitting_basket", "from_place": "long_sand", "skin": null}]
	Knitted.part(sim).raw = {"wool": 4}
	main.satchel._chosen = "sew:" + COAT
	main.satchel.fill()
	main.satchel._say_short(cloth.things[cloth.chosen])
	check("36 rows of wool" in main.hud._said.text and "on flowers" in main.hud._said.text and "Or 3 grass would do." in main.hud._said.text, "it says how much, where from and what else would do: " + main.hud._said.text)
	main.hud.cloth.open = false
