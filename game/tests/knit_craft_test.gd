extends "res://tests/pastime_kit.gd"
## The craft of knitting on its tray and on the needles: wool that is collected and spun, patterns that open, a garment knitted
## with only the wool there is, and giving it away. The scarf itself is in knitting_test.gd.
##   scripts/test.py knit_craft
## Pictures: T=knit_craft_test gshot OUT tray

const TILE := Vector2i(4, 3)
const LAWN := Vector2(195, 300)

var knit: Pastime
var basket: Dictionary
var k: Dictionary


func play() -> void:
	knit = pastime("knitting")
	light("day")
	for item: Dictionary in sim.state.home.items.duplicate():
		if item.id in ["bench", "table"]:
			sim.state.home.items.erase(item)
	basket = put("knitting_basket", TILE)
	await wait(0.6)
	k = knit.kept()
	rules()
	await at_the_basket()
	await on_the_needles()
	await given()


func rules() -> void:
	check(Knitted.balls(k) == ["moonflower", "ginger"] and Knitted.have(k) == 60, "a home begins with two small balls, sixty rows together: %s" % [k])
	check(Knitted.open_patterns(k).is_empty() and Knitted.open_materials(k) == [Knitted.WOOL], "and nothing but the scarf is known")
	check(CraftSteps.ahead(Knitted.ladder(), 0).map(func(s: Dictionary) -> String: return s.id) == ["knit_cowl", "knit_hat", "cotton"], "the next three are in sight")
	var piece := {"runs": [["ginger", 55]]}
	var some := {}
	check(Knitted.count(some, piece).size() == 1 and Knitted.total(some) == 55, "a first scarf opens the cowl")
	check(Knitted.count(some, piece).is_empty() and Knitted.total(some) == 55, "and counts once")
	piece.runs = [["ginger", 95]]
	Knitted.count(some, piece)
	check(Knitted.total(some) == 95, "made longer, only what is new counts")
	var old := {"runs": [["pigface", 20]], "on": true}
	Knitted.ensure(old)
	check(KnittingModels.WOOL.all(func(w: String) -> bool: return Knitted.ball(old, w) == Knitted.KEPT), "somebody who knitted before keeps some of every colour")
	var before := Knitted.have(k)
	Knitted.collect(sim, k, Knitted.WOOL, 30)
	check(Knitted.spin(sim, k, Knitted.WOOL, "") == "moonflower" and Knitted.raw(k, Knitted.WOOL) == 10 and Knitted.ball(k, "moonflower") == 55, "one ball is spun of twenty rows, and joins its colour")
	check(Knitted.spin(sim, k, Knitted.WOOL, "ginger") == "" and Knitted.raw(k, Knitted.WOOL) == 10, "no flower, no colour, and no wool is lost")
	check(Knitted.have(k) == before + 30, "and a row stays a row all the way")
	k.balls = Knitted.AT_FIRST.duplicate()
	k.raw = {}


func touch_basket() -> void:
	main.set_mode(main.Mode.HOME)
	main.view.recentre()
	main.view.cut()
	main.hud.hush()
	await wait(1.0)
	await tap_at(on_screen(main.home.things[int(basket.uid)].global_position + Vector3(0, 0.25, 0)))
	await wait(1.0)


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


func kinds() -> Array:
	return main.hud.cloth.things.map(func(t: Dictionary) -> String: return "%s:%s" % [t.kind, t.id])


func shot(called: String) -> void:
	if pictures:
		await wait(1.0)
		await picture(called)


func at_the_basket() -> void:
	k.runs = [["ginger", 25], ["moonflower", 30]]
	k.merge({"goal": 55, "done": true, "shown": true, "told": true, "told_off": true, "on": true}, true)
	Knitted.count(k, k)
	k.balls = {"moonflower": 5}
	Knitted.collect(sim, k, Knitted.WOOL, 50)
	sim.state.bag.gifts = {"coast_rosemary": 1, "pigface": 3}
	knit._put_on()
	await touch_basket()
	var cloth: Cloth = main.hud.cloth
	check(cloth.open and "pattern:new" in kinds() and "pattern:knit_cowl" in kinds() and "raw:wool" in kinds() and "ball:moonflower" in kinds() and "begun:1" not in kinds() and "scarf:1" in kinds(), "the scarf, the cowl, the wool and what is made: %s" % [kinds()])
	var shadows := cloth.things.filter(func(t: Dictionary) -> bool: return t.kind == "shadow")
	check(shadows.size() == 3 and shadows[0].under.begins_with("35 ") and shadows[1].under == "", "three shadows, and only the nearest has its number")
	await shot("tray")
	await tap_at(cloth.position + cloth.help_at())
	await wait(0.6)
	check(main.hud.toast_text() == main.words.scarves.help, "the question mark explains it")
	await shot("help")
	await choose("shadow", "knit_hat")
	check(main.hud.toast_text().begins_with("35 more rows") and cloth.act.is_empty(), "a touch on a shadow says how far off it is, and there is nothing to press")
	await choose("pattern", "knit_cowl")
	check("36 rows" in main.hud.toast_text() and "55" in main.hud.toast_text(), "a pattern says what it takes, and what there is: %s" % main.hud.toast_text())
	await shot("pattern")
	# Spinning, with a flower and without.
	await choose("raw", "wool")
	await press("Spin it")
	check(kinds() == ["flower:", "flower:coast_rosemary", "flower:pigface"], "as it is, or with a flower: %s" % [kinds()])
	await choose("flower", "coast_rosemary")
	await shot("spin")
	await press("Spin 20 rows")
	check(Knitted.ball(k, "coast_rosemary") == 20 and Knitted.raw(k, "wool") == 30 and int(sim.state.bag.gifts.get("coast_rosemary", 0)) == 0, "one flower, one blue ball")
	await press("Undo")
	check(Knitted.ball(k, "coast_rosemary") == 0 and Knitted.raw(k, "wool") == 50 and int(sim.state.bag.gifts.coast_rosemary) == 1, "which can be undone, flower and all")
	await choose("flower", "coast_rosemary")
	await press("Spin 20 rows")
	await choose("flower", "")
	await press("All 30")
	check(Knitted.ball(k, "moonflower") == 35 and Knitted.raw(k, "wool") == 0, "the rest at once, as it is")
	await press("Back")
	check("pattern:new" in kinds() and "raw:wool" not in kinds(), "and back at the basket the loose wool is gone")


func on_the_needles() -> void:
	k.balls = {"coast_rosemary": 2, "moonflower": 60}
	await choose("pattern", "knit_cowl")
	await press("Begin it")
	await until(func() -> bool: return knit.on and main.person.action == "floor", "they sit down to it", 30.0)
	await wait(4.0)
	check(k.what == "knit_cowl" and Scarves.goal(k) == 36 and knit._balls.size() == 2, "a cowl of 36 rows, and only the two balls there are")
	k.wool = "coast_rosemary"
	touch(LAWN, true)
	await until(func() -> bool: return knit.on_ball() == 0, "the blue ball is used up", 30.0)
	await wait(4.0)
	check(knit.rows() == 2 and not knit._own, "and there the needles rest (%d rows)" % knit.rows())
	touch(LAWN, false)
	await wait(0.5)
	check(main.pastimes._step.get("say", "") == "Next ball", "the button offers the next ball: %s" % [main.pastimes._step])
	await shot("empty")
	await tap_at(main.pastimes._next.position + main.pastimes._next.size * 0.5)
	await wait(0.5)
	check(knit.wool() == "moonflower", "which it takes")
	var side: ScarfSide = knit._side_view
	k.runs = [["coast_rosemary", 2], ["moonflower", 18]]
	k.balls = {"moonflower": 42}
	await wait(0.5)
	check(side.number == "16", "sixteen rows to go (%s)" % side.number)
	await shot("half")
	var had := Knitted.have(k)
	for i in 3:
		await tap_at(side.undo_at())
		await wait(0.3)
	check(Knitted.have(k) - had == 20 - knit.rows() and knit.rows() < 20, "Undo winds the wool back on its ball")
	k.runs = [["coast_rosemary", 2], ["moonflower", 33]]
	k.stitches = 0
	touch(LAWN, true)
	await until(func() -> bool: return knit.is_full(), "the last row is knitted", 30.0)
	touch(LAWN, false)
	await wait(1.0)
	await shot("full")
	check(main.pastimes._step.get("say", "") == "Finish it", "it can be finished")
	await tap_at(main.pastimes._next.position + main.pastimes._next.size * 0.5)
	await wait(1.5)
	var item: Dictionary = Wardrobe.items(sim).back()
	check(item.id == "knit_cowl" and item.runs == [["coast_rosemary", 2], ["moonflower", 34]] and not Scarves.is_begun(k), "a cowl in the wardrobe, and bare needles")
	check(Knitted.total(k) == 91 and "knit_hat" in Knitted.open_patterns(k), "its rows open the hat")
	check(main.hud.cloth.open and main.hud.cloth.things[main.hud.cloth.chosen].id == str(int(item.uid)), "the tray shows it")
	check(main.hud.cloth.things.any(func(t: Dictionary) -> bool: return t.id == "knit_hat" and t.get("new", false)), "with a daisy on the new pattern")
	check("Knitted hat" in main.hud.toast_text(), "and says so: %s" % main.hud.toast_text())
	await shot("made")


func given() -> void:
	var item: Dictionary = Wardrobe.items(sim).back()
	var c := Kin._new(sim, "quokka", "alone", now())
	c.age = "grown"
	c.name = "Fern"
	Kin.of(sim).mine.append(c)
	var who := Kin.key(c)
	await wait(1.0)
	main.satchel.fill()
	await choose("garment", str(int(item.uid)))
	await press("Give it")
	check("who:" + who in kinds(), "whoever it would fit is there: %s" % [kinds()])
	await choose("who", who)
	await shot("who")
	await press("Give it to Fern")
	check(item.at == "friend" and item.who == who and Wardrobe.on(sim, who).neck.id == "knit_cowl", "Fern has it on")
	await shot("on")
	check(not main.arrange._away.is_empty(), "and it can be undone")
	main.arrange._bring_out()
	await wait(0.4)
	check(item.at == "basket" and not item.has("given_utc"), "back in the basket")
	# With everything knitted given away or unravelled, the basket still asks what is to be made.
	k.balls = {}
	Scarves.unravel(k, 1)
	check(Scarves.all(k).is_empty(), "nothing is begun")
	main.satchel.linger = 0.0
	await wait(3.0)
	await touch_basket()
	check(main.hud.cloth.open and not knit.on, "a touch on the basket shows the patterns, and starts nothing")
	main.hud.cloth.open = false
	Wardrobe.lend_to(sim, int(item.uid), who, now())
	var other := Wardrobe._add(sim, "knit_cowl", now())
	other.runs = [["pigface", 36]]
	check(not Wardrobe.lend_to(sim, int(other.uid), who, now()), "nothing else goes there while it is new")
	main.dressing.hand_back(item)
	check(item.at == "friend", "nor does it come off")
	var hat := Wardrobe._add(sim, "knit_hat", now())
	hat.runs = [["pigface", 44]]
	check(Wardrobe.lend_to(sim, int(hat.uid), who, now()), "but a hat has its own place")
	var later := now() + Knitted.DAYS * Knitted.DAY + 5.0
	check(Wardrobe.lend_to(sim, int(other.uid), who, later) and item.at == "basket", "three days on, a new one brings the old one back")
	knit.tray.open(int(basket.uid), "garment:%d" % int(item.uid))
	await wait(0.8)
	await press("Give it")
	var them: Dictionary = main.hud.cloth.things.filter(func(t: Dictionary) -> bool: return t.id == who)[0]
	check(them.get("short", "") != "", "on the tray it says when somebody is ready: %s" % [them.get("short", "")])
	await shot("not_ready")
	await press("Back")
	check("garment:%d" % int(item.uid) in kinds(), "and Back goes back")


func now() -> float:
	return main.clock.now()
