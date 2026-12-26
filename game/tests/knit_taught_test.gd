extends "res://tests/pastime_kit.gd"
## The patterns that neighbours show: who has one, when its shadow is on the tray and what that says, and that whoever was given
## something knitted leaves their pattern with the thanks, once. The rest of the craft is in knit_craft_test.gd.
##   scripts/test.py knit_taught
## Pictures: T=knit_taught_test gshot OUT tray

const TILE := Vector2i(4, 3)
const FEW := 86400.0 * 3.1

var knit: Pastime
var basket: Dictionary
var k: Dictionary
var heard := []


func play() -> void:
	knit = pastime("knitting")
	light("day")
	for item: Dictionary in sim.state.home.items.duplicate():
		if item.id in ["bench", "table"]:
			sim.state.home.items.erase(item)
	basket = put("knitting_basket", TILE)
	await wait(0.6)
	k = knit.kept()
	sim.happened.connect(func(kind: String, what: String) -> void:
		if kind == "thanks":
			heard.append(what))
	who_has_one()
	for id: String in Knitted.to_teach():
		sure(id)
	damaged()
	await on_the_tray()


func now() -> float:
	return main.clock.now()


func meet(who: String) -> void:
	Named._kept(sim, who).told["met"] = now()


func forget() -> void:
	k.erase("taught")
	sim.state.neighbours.clear()
	sim.state.steps_seen.erase("knitted")
	heard.clear()


func made(id: String, dye: String) -> Dictionary:
	var item := Wardrobe.find(sim, id, now())
	item.runs = [[dye, Knitted.rows_of(id)]]
	return item


func who_has_one() -> void:
	var all := Knitted.to_teach()
	check(all == ["knit_collar", "knit_flat_cap", "knit_pockets", "knit_robe"], "four patterns belong to somebody, the quickest first: %s" % [all])
	var by := {}
	for id: String in all:
		var who := Knitted.taught_by(id)
		by[who] = true
		check(Named.all().has(who) and not Wardrobe.taste("named:" + who, "").get("bare", false) and not Outfit.slots(who).is_empty(), "%s is somebody who can wear things" % who)
		check(Wardrobe.fits(id, Outfit.slots(who)), "%s can wear their own %s" % [who, id])
		var says: Dictionary = main.words.scarves.teach.get(id, {})
		check(Named.about(who).name in says.get("ask", "") and says.get("says", "").length() in range(20, 111), "and there are words for it")
		check(not Knitted.ladder().any(func(s: Dictionary) -> bool: return s.id == id), "%s isn't opened by rows" % id)
	check(by.size() == all.size(), "each belongs to somebody else")
	k.total = 999999
	check(not Knitted.open_patterns(k).any(func(id: String) -> bool: return id in all), "not by any number of them")
	k.total = 0


## Whatever would fit them of what opens early brings the pattern, whoever it is.
func sure(id: String) -> void:
	forget()
	var who := Knitted.taught_by(id)
	check(Knitted.to_ask(sim, k) == "", "nothing is said of it at first")
	meet(who)
	check(Knitted.to_ask(sim, k) == "", "nor before anything has been finished")
	sim.mark_seen("knitted")
	check(Knitted.to_ask(sim, k) == id, "then %s is in sight" % id)
	check(Knitted.begin(sim, k, id) == "shut", "but can't be begun")
	var easy: Array = Knitted.ladder().filter(func(s: Dictionary) -> bool: return s.kind == "pattern" and Wardrobe.fits(s.id, Outfit.slots(who)))
	check(int(easy[0].opens) <= 100, "%s can wear one of the first two patterns" % who)
	var item := made(easy[0].id, "moonflower")
	check(Wardrobe.answer(sim, item, "named:" + who, "named:" + who) != "wont", "and will, in plain wool")
	check(Wardrobe.lend_to(sim, int(item.uid), "named:" + who, now()), "%s is given it" % who)
	Fleece.step(sim, now() + 86400.0)
	check(heard.is_empty() and Knitted.taught(k).is_empty(), "nothing after a day")
	Fleece.step(sim, now() + FEW)
	check(heard == ["wool|named:%s|%s" % [who, id]] and Knitted.taught(k) == [id], "after its days the pattern comes with the thanks: %s" % [heard])
	check(id in Knitted.open_patterns(k) and Knitted.to_ask(sim, k) == "", "it is open, and no longer a shadow")
	Wardrobe.take_off(sim, int(item.uid))
	Wardrobe.lend_to(sim, int(item.uid), "named:" + who, now())
	Fleece.step(sim, now() + FEW)
	check(heard.size() == 2 and heard[1].ends_with("|") and k.taught == [id], "the next thanks are only thanks: %s" % [heard])
	Wardrobe.items(sim).erase(item)
	k.balls = {"ginger": 12}
	k.raw = {}
	k.wish = id
	check(Fleece.wish(sim) == {"what": id, "have": 12, "need": Knitted.rows_of(id)} and Tasks.open(sim, main.words).any(func(t: Dictionary) -> bool: return t.id == "knit"), "it can be kept in mind")
	check(Knitted.begin(sim, k, id) == "" and k.what == id and Scarves.goal(k) == Knitted.rows_of(id) and not k.has("wish"), "and begun")
	Scarves.clear_needles(k)


func damaged() -> void:
	for wrong: Array in [[7, []], [null, []], [["knit_robe", 3, {}], ["knit_robe"]], [["knit_robe", "from_later"], ["knit_robe", "from_later"]]]:
		var hurt := {"taught": wrong[0]}
		Knitted.mend(hurt, PackedStringArray())
		check(hurt.taught == wrong[1] and Knitted.taught(hurt).size() <= 1, "%s is mended to %s" % [wrong[0], hurt.taught])


func touch_basket() -> void:
	main.set_mode(main.Mode.HOME)
	main.hud.hush()
	knit.tray.open(int(basket.uid), "pattern:new")
	await wait(1.0)


func find(id: String) -> int:
	return main.hud.cloth.things.find_custom(func(t: Dictionary) -> bool: return t.id == id)


func choose(id: String) -> void:
	var cloth: Cloth = main.hud.cloth
	var at := find(id)
	check(at >= 0, "%s lies on the tray" % id)
	if at < 0:
		return
	cloth.slide = clampf((at - 1) * Cloth.each(), 0.0, cloth.widest())
	await wait(0.2)
	await tap_at(cloth.middle_of(at))
	await wait(0.6)


func shot(called: String) -> void:
	if pictures:
		await wait(1.0)
		await picture(called)


func on_the_tray() -> void:
	forget()
	k.total = 120
	k.balls = {"ginger": 60, "moonflower": 60}
	k.merge({"shown": true, "told": true}, true)
	for who: String in ["walter", "norris", "doris"]:
		meet(who)
	await touch_basket()
	var cloth: Cloth = main.hud.cloth
	check(find("knit_flat_cap") < 0, "before the first garment nobody is mentioned")
	sim.mark_seen("knitted")
	await touch_basket()
	var shadows: Array = cloth.things.filter(func(t: Dictionary) -> bool: return t.kind == CraftSteps.KIND)
	check(shadows.size() == 4 and shadows[3].id == "knit_flat_cap" and shadows[3].under == "Norris knows", "one more shadow, after the others: %s" % [shadows.map(func(s: Dictionary) -> Array: return [s.id, s.under])])
	await choose("knit_flat_cap")
	check(main.hud.toast_text() == main.words.scarves.teach.knit_flat_cap.ask and cloth.act.is_empty(), "it says what it needs: %s" % main.hud.toast_text())
	await shot("shadow")
	cloth.open = false
	main.nipper._queue.clear()
	var hat := made("knit_hat", "moonflower")
	Wardrobe.lend_to(sim, int(hat.uid), "named:norris", now())
	hat.given_utc = now() - FEW
	await wait(1.5)
	check("knit_flat_cap" in k.get("taught", []), "it comes by itself while the game is on")
	await touch_basket()
	check(find("knit_flat_cap") >= 0 and cloth.things[find("knit_flat_cap")].kind == "pattern" and cloth.things[find("knit_flat_cap")].get("new", false), "it is a pattern now, with a daisy")
	check(find("knit_pockets") >= 0 and find("knit_robe") < 0, "and the next one's shadow is there, one at a time")
	await choose("knit_flat_cap")
	check("64 rows" in main.hud.toast_text(), "it says what it takes: %s" % main.hud.toast_text())
	await shot("learnt")
	await tap_at(cloth.position + cloth.help_at())
	await wait(0.6)
	check("neighbour" in main.hud.toast_text(), "the question mark mentions them")
	await shot("help")
	cloth.open = false
	main.hud.hush()
	var spoken := [""]
	var want: String = main.words.scarves.teach.knit_flat_cap.says
	check(main.nipper._queue.any(func(l: String) -> bool: return want in l) or want in main.hud.toast_text(), "and Nipper passes on what Norris said: %s %s" % [main.nipper._queue, spoken])
	for id: String in Knitted.to_teach():
		Knitted.learn_from(sim, k, "named:" + Knitted.taught_by(id))
	for id: String in ["knit_collar", "knit_flat_cap", "knit_pockets", "knit_robe"]:
		made(id, "coast_rosemary").runs = [["coast_rosemary", 30], ["moonflower", 6], ["sea_daisy", 6], ["moonflower", 6], ["coast_rosemary", Knitted.rows_of(id) - 24 if Knitted.rows_of(id) > 60 else 4], ["ginger", 12]]
	await touch_basket()
	await choose("knit_flat_cap")
	await shot("all")
