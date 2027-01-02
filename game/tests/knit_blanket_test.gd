extends "res://tests/pastime_kit.gd"
## A knitted blanket: its pattern, the needles, and laying it on a bed or in a nest, where it stays until it is taken off.
##   scripts/test.py knit_blanket
## Pictures: T=knit_blanket_test gshot OUT needles,tray,beds,lying,others,nest

const RUNS := [["ginger", 34], ["moonflower", 10], ["coast_rosemary", 30], ["moonflower", 10], ["sea_daisy", 22], ["sea_spinach", 24], ["ginger", 30]]

var knit: Pastime
var basket: Dictionary
var k: Dictionary


func play() -> void:
	knit = pastime("knitting")
	light("day")
	for item: Dictionary in sim.state.home.items.duplicate():
		if item.id in ["bench", "table", "rug", "washing_line", "path", "tarp_shelter", "fire_ring", "water_bowl", "sewing_basket"]:
			sim.state.home.items.erase(item)
	basket = put("knitting_basket", Vector2i(5, 3))
	await wait(0.6)
	k = knit.kept()
	rules()
	damaged()
	friends()
	if wants("needles"):
		await on_the_needles()
	if wants("tray"):
		await on_the_tray()
	if wants("beds"):
		await on_beds()
	if wants("lying"):
		await lying_on_it()
	if wants("others"):
		await on_other_beds()
	if wants("nest"):
		await in_a_nest()


func now() -> float:
	return main.clock.now()


func a_blanket(runs := RUNS) -> Dictionary:
	return Blankets.add(k, runs)


func rules() -> void:
	check(Knitted.rows_of(Blankets.ID) == 160 and not Wardrobe.garments().has(Blankets.ID), "160 rows, and it is no garment")
	check(Blankets.ID not in Knitted.open_patterns({"total": 2799}) and Blankets.ID in Knitted.open_patterns({"total": 2800}), "it opens at 2800 rows")
	check(Knitted.ladder().filter(func(s: Dictionary) -> bool: return s.kind == "pattern").size() == Wardrobe.garments().keys().filter(func(id: String) -> bool: return Knitted.is_knitted(id) and Knitted.taught_by(id) == "").size() + 1, "it is on the ladder, once")
	k.total = 2800
	k.balls = {"ginger": 160}
	k.wish = Blankets.ID
	check(Fleece.wish(sim) == {"what": Blankets.ID, "have": 160, "need": 160}, "it can be wished for")
	check(Knitted.begin(sim, k, Blankets.ID) == "" and not k.has("wish") and Scarves.goal(k) == 160, "and begun")
	for i in 160:
		Knitted.knit_row(k, "ginger")
	var clothes := Wardrobe.items(sim).size()
	var made := Knitted.finish(sim, k, now())
	var b: Dictionary = made.item
	check(Wardrobe.items(sim).size() == clothes and Blankets.items(sim) == [b] and b.runs == [["ginger", 160]] and Knitted.total(k) == 2960, "finished, it is a blanket, not among the clothes, and its rows count: %s" % [b])
	var bed := put("bed", Vector2i(3, 0))
	var nest := put("clay_nest", Vector2i(1, 1))
	check(Blankets.lay(sim, int(b.uid), int(basket.uid)).is_empty(), "it can't lie on just anything")
	var before := Blankets.lay(sim, int(b.uid), int(bed.uid))
	check(is_same(Blankets.on(sim, int(bed.uid)), b), "it lies on the bed")
	check(not Blankets.unravel(sim, k, int(b.uid)) and Knitted.ball(k, "ginger") == 0, "and isn't unravelled there")
	check(Blankets.put_back(sim, before) and not Blankets.is_laid(b) and not Blankets.put_back(sim, before), "Undo takes it off, once")
	Blankets.lay(sim, int(b.uid), int(bed.uid))
	var other := a_blanket()
	before = Blankets.lay(sim, int(other.uid), int(bed.uid))
	check(Blankets.is_laid(other) and not Blankets.is_laid(b), "another in its place brings the first back")
	check(Blankets.put_back(sim, before) and is_same(Blankets.on(sim, int(bed.uid)), b) and not Blankets.is_laid(other), "Undo swaps them again")
	before = Blankets.lay(sim, int(b.uid), int(nest.uid))
	check(Blankets.on(sim, int(bed.uid)).is_empty() and is_same(Blankets.on(sim, int(nest.uid)), b), "it can go straight from the bed to the nest")
	check(Blankets.put_back(sim, before), "and back")
	# The bed goes away and comes back.
	sim.put_away(bed)
	check(not Blankets.is_laid(b) and Blankets.items(sim).size() == 2, "the bed put away leaves the blanket in the basket")
	check(sim.state.bag.stored_items.back().id == "bed", "and the bed in the satchel")
	var again := put("bed", Vector2i(3, 0))
	check(not Blankets.is_laid(b), "a bed set down anew is a bare one")
	Blankets.lay(sim, int(b.uid), int(again.uid))
	Sizes.change(sim, again, "wide_bed")
	check(is_same(Blankets.on(sim, int(again.uid)), b), "a wider bed keeps it")
	# Through a file.
	var kept: Dictionary = JSON.parse_string(JSON.stringify(sim.state))
	var loaded := Sim.new(sim.content, 1)
	Mend.home(kept, sim.content, now())
	loaded.state = kept
	Blankets.gather(loaded)
	check(Blankets.code_on(loaded, int(again.uid)) == "ginger*160" and Blankets.items(loaded).size() == 2, "after a save it lies where it lay: %s" % [Blankets.items(loaded)])
	loaded.state.home.items = loaded.state.home.items.filter(func(i: Dictionary) -> bool: return int(i.uid) != int(again.uid))
	Blankets.gather(loaded)
	check(Blankets.in_basket(loaded).size() == 2, "an older build may have put the bed away: the blanket is in the basket")
	Blankets.take_off(sim, int(b.uid))
	check(Blankets.unravel(sim, k, int(b.uid)) and Knitted.ball(k, "ginger") == 160 and Blankets.items(sim).size() == 1 and Knitted.total(k) == 2960, "in the basket it can be unravelled, and every row is wool again")
	Blankets.unravel(sim, k, int(other.uid))
	for i in Blankets.MOST:
		a_blanket()
	check(Knitted.begin(sim, k, Blankets.ID) == "full", "there is an end to them")
	k.blankets = []
	for thing: Dictionary in [again, nest]:
		sim.put_away(thing)
	k.balls = {"ginger": 160, "moonflower": 60, "coast_rosemary": 40}
	# Whoever naps rather does it where there is one.
	var room := {}
	for x in 6:
		for y in 6:
			room[Vector2i(x, y)] = true
	var one := put("bed_roll", Vector2i(0, 0))
	var two := put("bed_roll", Vector2i(2, 0))
	Blankets.lay(sim, int(a_blanket().uid), int(two.uid))
	check(int(Cosy.choose(sim, "quokka", room, {}, 0.0).get("uid", -1)) == int(two.uid), "somebody who wants a nap picks the bed with the blanket")
	k.blankets = []
	sim.put_away(one)
	sim.put_away(two)
	main.home.refresh()


func damaged() -> void:
	var was: Variant = k.get("blankets")
	for odd: Variant in [7, "x", {}, [3, null, "x"], [{}], [{"uid": "x", "runs": 4, "on": [], "was": "y", "id": 9}], [{"uid": 1, "on": 5, "runs": [["ginger", 3], 4]}, {"uid": 1, "on": 5, "runs": [["ginger", 9]], "extra": true}]]:
		var broken := {"blankets": odd}
		var said := PackedStringArray()
		Blankets.mend(broken, said)
		check(not said.is_empty(), "%s is noticed" % [odd])
		var all: Array = broken.get("blankets", [])
		check(all.all(func(b: Dictionary) -> bool: return Mend.is_number(b.uid) and Mend.is_number(b.on) and b.runs is Array and b.id == Blankets.ID), "and mended: %s" % [broken])
		if all.size() == 2:
			check(int(all[0].uid) != int(all[1].uid) and int(all[0].on) == 5 and int(all[1].on) == 0 and all[1].extra and Scarves.rows(all[1]) == 9, "two that claim one bed are both kept: %s" % [all])
	k.blankets = was if was is Array else []


## Friends see a blanket that lies on a bed, with its rows, and nothing of those in the basket.
func friends() -> void:
	var bed := put("bed", Vector2i(3, 0))
	var b := a_blanket()
	Blankets.lay(sim, int(b.uid), int(bed.uid))
	var sent := Friends.for_friends(Rooms.whole(sim))
	var spare := a_blanket()
	check(sent.blankets.size() == 1 and int(sent.blankets[0].on) == int(bed.uid) and not sent.has("quiet"), "only the one that is laid goes to a friend's phone: %s" % [sent.blankets])
	var there := Sim.new(sim.content, 1)
	there.state = Friends.tidy_visit(SaveFile.tidy(JSON.parse_string(JSON.stringify(sent))), sim.content)
	check(Blankets.items(there).size() == 1 and Blankets.code_on(there, int(bed.uid)) == Knitted.code(b), "and a visitor sees it on the bed, with its rows: %s" % Blankets.code_on(there, int(bed.uid)))
	for odd: Variant in [null, "x", [1, "a", {}], [{"on": int(bed.uid), "runs": "no"}], [{"on": -3, "runs": []}], [{"on": int(bed.uid), "runs": [["ginger", 4]]}, {"on": int(bed.uid), "runs": [["ginger", 9]]}]]:
		check(Friends.tidy_blankets(odd).size() <= 1, "what another phone sends wrong is dropped: %s" % [odd])
	var news := Mirror.new()
	news.changes(Rooms.whole(sim))
	Blankets.take_off(sim, int(b.uid))
	var told: Array = news.changes(Rooms.whole(sim))
	check(told.any(func(n: Dictionary) -> bool: return n.get("parts", {}).get("blankets") == []), "taking it off is news for whoever is there: %s" % [told])
	k.blankets.erase(spare)
	k.blankets = []
	sim.put_away(bed)
	main.home.refresh()


# --- By hand ----------------------------------------------------------------------------------------------------------


func kinds() -> Array:
	return main.hud.cloth.things.map(func(t: Dictionary) -> String: return "%s:%s" % [t.kind, t.id])


func choose(kind: String, id: String) -> void:
	var cloth: Cloth = main.hud.cloth
	var at := cloth.things.find_custom(func(t: Dictionary) -> bool: return t.kind == kind and t.id == id)
	check(at >= 0, "%s %s lies on the tray: %s" % [kind, id, kinds()])
	if at < 0:
		return
	cloth.slide = clampf((at - 1) * Cloth.each(), 0.0, cloth.widest())
	await wait(0.2)
	await tap_at(cloth.middle_of(at))
	await wait(0.5)


func press(says: String) -> void:
	var cloth: Cloth = main.hud.cloth
	var box := cloth.act_box() if cloth.act.get("says", "") == says else Rect2()
	for what: String in cloth.more:
		if cloth.more[what] == says:
			box = cloth.more_box(what)
	check(box.has_area(), "there is a button that says %s, among %s %s" % [says, cloth.act, cloth.more])
	if box.has_area():
		await tap_at(cloth.position + box.get_center())
	await wait(0.8)


func token(kind: String) -> void:
	var a: Arrange = main.arrange
	await until(func() -> bool: return a.tokens.any(func(t: Dictionary) -> bool: return t.kind == kind and t.age > 0.4 and t.at != Vector2.INF) and a._out >= 1.0, "a token that says %s, among %s" % [kind, a.tokens.map(func(t: Dictionary) -> String: return t.kind)], 8.0)
	for t: Dictionary in a.tokens:
		if t.kind == kind:
			await tap_at(t.at)
			break
	await wait(0.6)


func shot(called: String) -> void:
	if pictures:
		await wait(1.0)
		await picture(called)


## Nearer to a thing, for a look at it.
func close_to(thing: Dictionary, called: String, zoom := 2.4, turns := [0.0]) -> void:
	if not pictures:
		return
	var v: View = main.view
	for turn: float in turns:
		var eye := Camera3D.new()
		v.get_parent().add_child(eye)
		eye.fov = 32.0
		eye.environment = v.environment
		var at: Vector3 = main.home.things[int(thing.uid)].global_position + Vector3(0, 0.35, 0)
		eye.look_at_from_position(at + Vector3(sin(turn), 0.75, cos(turn)) * zoom * 1.7, at)
		eye.current = true
		main.hud.visible = false
		main.person.visible = main.person.action == "lie"
		await wait(0.4)
		await picture(called + ("" if turns.size() == 1 else "_%d" % roundi(turn * 10)))
		eye.queue_free()
		v.current = true
		main.hud.visible = true
		main.person.visible = true


func open_basket(show: Variant = -1) -> void:
	knit.tray.open(int(basket.uid), show)
	await wait(1.0)


func on_the_tray() -> void:
	k.total = 2100
	await open_basket()
	await choose("shadow", Blankets.ID)
	check(main.hud.toast_text().begins_with("700 more rows"), "its shadow says how far off it is: %s" % main.hud.toast_text())
	await shot("shadow")
	k.total = 2800
	main.satchel.fill()
	await choose("pattern", Blankets.ID)
	check("160 rows" in main.hud.toast_text(), "its pattern says what it takes")
	await shot("pattern")
	k.blankets = []
	var b := a_blanket()
	main.satchel.fill()
	await choose("blanket", str(int(b.uid)))
	await press("Lay it on a bed")
	check(main.hud.toast_text() == main.words.scarves.no_bed and main.hud.cloth.open, "without a bed it says what it wants: %s" % main.hud.toast_text())
	await shot("no_bed")
	main.hud.cloth.open = false
	await wait(0.6)


func on_the_needles() -> void:
	k.total = 2800
	k.balls = {"ginger": 60, "moonflower": 60, "coast_rosemary": 60, "sea_daisy": 40, "sea_spinach": 40}
	await open_basket("pattern:" + Blankets.ID)
	await press("Begin it")
	await until(func() -> bool: return knit.on and main.person.action == "floor", "they sit down to it", 30.0)
	await wait(4.0)
	k.runs = RUNS.slice(0, 4).duplicate(true)
	k.wool = "sea_daisy"
	await wait(0.5)
	check(knit._side_view.number == "76", "seventy-six rows to go (%s)" % knit._side_view.number)
	await shot("half")
	k.runs = RUNS.duplicate(true)
	k.runs[-1][1] = 28
	k.wool = "ginger"
	k.stitches = 0
	touch(Vector2(195, 300), true)
	await until(func() -> bool: return knit.is_full(), "the last rows are knitted", 40.0)
	touch(Vector2(195, 300), false)
	await wait(1.0)
	await shot("full")
	await tap_at(main.pastimes._next.position + main.pastimes._next.size * 0.5)
	await wait(1.5)
	check(Blankets.items(sim).size() == 1 and Scarves.rows(Blankets.items(sim)[0]) == 160 and not Scarves.is_begun(k), "finished, and bare needles")
	check(main.hud.cloth.open and main.hud.cloth.things[main.hud.cloth.chosen].kind == "blanket", "the tray shows it")
	await shot("made")
	main.hud.cloth.open = false
	await wait(0.6)


func on_beds() -> void:
	k.blankets = []
	var b := a_blanket()
	var bed := put("bed", Vector2i(3, 0))
	main.walker.enter(Vector2i(3, 2), main.home.tile_middle, main.open_at_home)
	await wait(1.0)
	await close_to(bed, "bed_bare")
	await open_basket("blanket:%d" % int(b.uid))
	await press("Lay it on a bed")
	check(kinds() == ["bed:%d" % int(bed.uid)], "the one bed there is: %s" % [kinds()])
	await shot("which_bed")
	await press("Lay it here")
	await until(func() -> bool: return Blankets.is_laid(b), "they walk over and lay it", 20.0)
	await wait(0.6)
	check(main.home.things[int(bed.uid)].has_node("blanket"), "it is drawn on the bed")
	await shot("laid")
	check(main.arrange._away.has("back"), "it can be undone")
	await token("back")
	check(not Blankets.is_laid(b) and not main.home.things[int(bed.uid)].has_node("blanket"), "and is: a bare bed")
	main.hands.keep_warm(int(bed.uid))
	await token("cover")
	check(Blankets.is_laid(b), "beside the bed is a button for it too")
	await wait(0.6)
	await close_to(bed, "bed_near", 2.4, [0.0, 1.6, 3.4])
	main.arrange._away = {}
	main.hands.keep_warm(int(bed.uid))
	await wait(1.0)
	await shot("bed_tokens")
	await open_basket("blanket:%d" % int(b.uid))
	check(main.hud.cloth.act.get("says", "") == "Take it off" and not main.hud.cloth.more.has("unravel"), "on the tray it can only be taken off: %s %s" % [main.hud.cloth.act, main.hud.cloth.more])
	check("on the bed" in main.hud.cloth.things[main.hud.cloth.chosen].under, "which says where it is")
	await shot("on_bed_tray")
	main.hud.cloth.open = false
	await wait(0.6)
	# Put away, and Undo.
	main.arrange.put_away([sim.by_uid(int(bed.uid))])
	await wait(0.8)
	check(sim.by_uid(int(bed.uid)).is_empty() and not Blankets.is_laid(b), "the bed is away, and the blanket in the basket")
	main.arrange._bring_out()
	await wait(1.0)
	check(not sim.by_uid(int(bed.uid)).is_empty() and int(b.on) == int(bed.uid) and main.home.things[int(bed.uid)].has_node("blanket"), "Undo brings both back")
	sim.put_away(sim.by_uid(int(bed.uid)))
	main.home.refresh()


## Somebody lies on it: an animal, and then the player.
func lying_on_it() -> void:
	k.blankets = []
	var bed := put("bed", Vector2i(3, 0))
	Blankets.lay(sim, int(a_blanket().uid), int(bed.uid))
	main.home.refresh()
	main.walker.enter(Vector2i(3, 2), main.home.tile_middle, main.open_at_home)
	var c := Kin._new(sim, "quokka", "alone", now())
	c.age = "grown"
	c.name = "Fern"
	Kin.of(sim).mine.append(c)
	await wait(2.0)
	var one: Critters.One = null
	for each in main.kin.out.ones:
		if int(each.own.get("uid", -1)) == int(c.uid):
			one = each
	check(one != null, "Fern is about")
	if one != null:
		main.kin._lie_down(one, sim.by_uid(int(bed.uid)))
		await wait(1.5)
		main.kin._settled_down(one, sim.by_uid(int(bed.uid)))
		await wait(2.0)
		await close_to(bed, "bed_asleep", 2.0, [0.0, 0.9])
		main.kin.make_room(int(bed.uid))
	await wait(1.0)
	main._lie_down(sim.by_uid(int(bed.uid)))
	await until(func() -> bool: return main.person.action == "lie", "the player lies down", 20.0)
	await wait(1.0)
	await close_to(bed, "bed_player", 2.2, [0.0, 0.9])
	main._get_up("day")
	await until(func() -> bool: return main.mode == main.Mode.HOME and main._page <= 0.05 and main.person.action == "", "and gets up", 20.0)
	sim.put_away(sim.by_uid(int(bed.uid)))
	main.home.refresh()


func on_other_beds() -> void:
	k.blankets = []
	var b := a_blanket()
	put("bed", Vector2i(3, 0))
	for id: String in ["wide_bed", "bed_roll", "wide_bed_roll"]:
		sim.put_away(sim.by_uid(int(Blankets.beds(sim)[0].uid)))
		var other := put(id, Vector2i(3, 0))
		Blankets.lay(sim, int(b.uid), int(other.uid))
		main.home.refresh()
		await wait(0.8)
		await close_to(other, id, 2.8, [0.0, 1.6])
	for bed_: Dictionary in Blankets.beds(sim):
		sim.put_away(bed_)
	main.home.refresh()


func in_a_nest() -> void:
	k.blankets = []
	var b := a_blanket()
	a_blanket([["pigface", 80], ["moonflower", 80]])
	var c := Kin._new(sim, "quokka", "alone", now())
	c.age = "grown"
	c.name = "Moss"
	c.met = true
	var looks := [Pottery.tidy({}), Pottery.tidy({"rings": Pottery.low(Pottery.lump()), "glaze": "white"}), Pottery.tidy({"rings": Pottery.form("nest"), "glaze": "coast_rosemary"})]
	for i in looks.size():
		var nest := put("clay_nest", Vector2i(3, 1))
		nest.look = looks[i]
		main.home.refresh()
		await wait(0.6)
		if i == 2:
			main.hands.keep_warm(int(nest.uid))
			await token("cover")
			check(main.hud.cloth.open and kinds().size() == 2, "of two blankets one is chosen: %s" % [kinds()])
			await shot("which_blanket")
			await choose("blanket", str(int(b.uid)))
			await press("Lay it here")
		else:
			Blankets.lay(sim, int(b.uid), int(nest.uid))
			main.home.refresh()
		check(int(b.on) == int(nest.uid), "it lies in the nest")
		await wait(0.8)
		await close_to(nest, "nest_%d" % i, 1.3, [0.0, 0.9])
		if i == 2:
			await shot("nest_home")
			Kin.of(sim).mine.append(c)
			await wait(1.0)
			for one in main.kin.out.ones:
				if int(one.own.get("uid", -1)) == int(c.uid):
					main.kin.into_nest(main.kin.out, one, nest, main.home)
					await wait(1.2)
					main.kin.out._do(one, "sleep", 60.0)
					await wait(1.5)
					await close_to(nest, "nest_asleep", 1.5, [0.0, 0.9])
			main.hands.keep_warm(int(nest.uid))
			main.arrange._away = {}
			await token("uncover")
			check(not Blankets.is_laid(b), "and it can be taken out again")
		sim.put_away(sim.by_uid(int(nest.uid)))
		main.home.refresh()
