extends "res://tests/pastime_kit.gd"
## Either basket has the sewing and the knitting in it: each tray has the other behind a tile. Needles have to have turned up first.
##   scripts/test.py one_basket

const TILE := Vector2i(4, 3)

var knit: Pastime


func play() -> void:
	knit = pastime("knitting")
	light("day")
	sim.state.bag.stored_items = sim.state.bag.stored_items.filter(func(i: Dictionary) -> bool: return i.id not in [Fleece.BASKET, Fleece.SEWING])
	for item: Dictionary in sim.state.home.items.duplicate():
		if item.id in ["bench", "table", Fleece.BASKET, Fleece.SEWING]:
			sim.state.home.items.erase(item)
	var sewing := put(Fleece.SEWING, TILE)
	await before_the_needles(sewing)
	sim.state.bag.stored_items.append({"id": Fleece.BASKET, "from_place": "sea", "skin": null})
	await knit_at_the_sewing(sewing)
	sim.state.home.items.erase(sim.by_uid(int(sewing.uid)))
	sim.state.bag.stored_items = sim.state.bag.stored_items.filter(func(i: Dictionary) -> bool: return i.id != Fleece.BASKET)
	await sew_at_the_knitting(put(Fleece.BASKET, TILE))


func pages() -> Array:
	return main.hud.cloth.pages.map(func(p: Dictionary) -> String: return p.kind)


func touch_it(basket: Dictionary) -> void:
	main.hud.cloth.open = false
	main.set_mode(main.Mode.HOME)
	main.view.recentre()
	main.view.cut()
	main.hud.hush()
	await wait(1.0)
	await tap_at(on_screen(main.home.to_global(main.home.tile_middle(Sim.tile_of(basket)) + Vector3(0, 0.2, 0))))
	await until(func() -> bool: return main.hud.cloth.open, "a touch on it opens a tray")
	await wait(1.0)


func turn(kind: String) -> void:
	var cloth: Cloth = main.hud.cloth
	var at := pages().find(kind)
	check(at >= 0, "%s is a tile among %s" % [kind, pages()])
	if at >= 0:
		cloth.show_page(at)
		await wait(0.3)
		await tap_at(cloth.middle_of_page(at))
	await wait(1.0)


func before_the_needles(sewing: Dictionary) -> void:
	check(Fleece.basket(sim).is_empty(), "nobody knits before there are needles")
	await touch_it(sewing)
	check(main.satchel.mode == "sewing" and "knitting" not in pages(), "and the sewing says nothing of it: %s" % [pages()])


func knit_at_the_sewing(sewing: Dictionary) -> void:
	check(int(Fleece.basket(sim).uid) == int(sewing.uid) and knit.idea().is_empty(), "then the sewing basket will do, and Nipper doesn't call it a basket of wool")
	await touch_it(sewing)
	await picture_if("sewing")
	await turn("knitting")
	await until(func() -> bool: return main.pastimes.now == knit, "the first time they just sit down and begin")
	check(knit._uid == int(sewing.uid), "at the sewing basket")
	await wait(1.5)
	await picture_if("at_it")
	main.pastimes.leave()
	await wait(2.0)
	check(main.home.things[int(sewing.uid)].visible, "which is there again afterwards")
	var k := knit.kept()
	k.runs = [["ginger", 12]]
	await touch_it(sewing)
	await turn("knitting")
	check(main.hud.cloth.open and main.satchel.mode == "scarves" and "sewing" in pages(), "later the knitting lies there: %s" % main.satchel.mode)
	await picture_if("knitting")
	await turn("sewing")
	check(main.hud.cloth.open and main.satchel.mode == "sewing" and "knitting" in pages(), "and back again")
	main.hud.cloth.open = false
	main.dressing.open_clothes()
	check("knitting" not in pages(), "a chest of drawers has the clothes alone")


func sew_at_the_knitting(basket: Dictionary) -> void:
	check(sim.stored_count(Fleece.SEWING) == 0, "no sewing basket anywhere")
	await touch_it(basket)
	check(main.satchel.mode == "scarves", "its own tray first")
	await turn("sewing")
	check(main.hud.cloth.open and main.satchel.mode == "sewing" and main.hud.cloth.things.any(func(t: Dictionary) -> bool: return t.kind == "sew"), "clothes can be sewn at the knitting basket")


func picture_if(called: String) -> void:
	if pictures:
		await wait(1.0)
		await picture(called)
