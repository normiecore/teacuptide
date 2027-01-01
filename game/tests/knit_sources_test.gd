extends "res://tests/pastime_kit.gd"
## Where what is knitted with comes from: tufts on bushes ashore, those who live at home, cotton, thanks for presents, tweed, and the
## pattern somebody collects for. The rules are in core/fleece.gd. What is made of it is in knit_craft_test.gd.
## Pictures: T=knit_sources_test gshot OUT [tuft,cotton,satchel,mind,tweed]

var knit: Pastime
var k: Dictionary


func _init() -> void:
	Story.switch(false)  # The old beginning. With the story: story_hour_test.gd and story_test.gd.


func play() -> void:
	knit = pastime("knitting")
	light("day")
	k = knit.kept()
	check(not Fleece.has_tuft(sim, "long_sand", "patch_grass") and Fleece.stroke(sim, an_animal(), now()).is_empty(), "nobody leaves wool about before there is a basket")
	for item: Dictionary in sim.state.home.items.duplicate():
		if item.id in ["bench", "table"]:
			sim.state.home.items.erase(item)
	put("knitting_basket", Vector2i(4, 3))
	await wait(0.5)
	from_animals()
	thanks()
	tweed()
	wished()
	names()
	seedlings()
	moved_over()
	put_back()
	many_stripes()
	from_a_newer_game()
	if wants("cotton"):
		await cotton()
	if wants("tuft"):
		await tufts()
	if wants("tweed"):
		await on_the_tray()
	if wants("satchel") or wants("mind"):
		await in_the_satchel()


func now() -> float:
	return main.clock.now()


func an_animal(id := "quokka", shared := 1) -> Dictionary:
	return Kin.USUAL.duplicate(true).merged({"uid": hash(id) % 1000, "id": id, "shared": shared}, true)


func from_animals() -> void:
	var had := Knitted.raw(k, "wool")
	check(Fleece.stroke(sim, an_animal(), now()) == {"wool": Fleece.STROKED} and Knitted.raw(k, "wool") == had + Fleece.STROKED, "a stroke brings a little wool")
	check(Fleece.stroke(sim, an_animal(), now()).is_empty(), "once a day")
	check(Fleece.stroke(sim, an_animal("gull"), now()).is_empty(), "and none from a gull")
	check(Fleece.stroke(sim, an_animal(), now() + 86400.0) == {"wool": Fleece.STROKED}, "tomorrow there is more")
	k.raw = {"wool": 30}
	Fleece.ready(sim, "merino")
	check(Knitted.spin(sim, k, "merino", "") == "merino.moonflower" and Knitted.raw(k, "wool") == 10 and Knitted.ball(k, "merino.moonflower") == 20, "fine wool is wool, row for row: %s" % [k])
	Knitted.wind(k, "merino.moonflower", -20)
	Fleece.loosen(sim, "merino", 20)
	check(Knitted.raw(k, "wool") == 30 and Knitted.raw(k, "merino") == 0, "and undone it is wool")


func present(who: String, at: float) -> Dictionary:
	var item := Wardrobe.find(sim, "knit_cowl", at)
	item.runs = [["ginger", 36]]
	check(Wardrobe.lend_to(sim, int(item.uid), who, at), "%s is given a cowl" % who)
	return item


func thanks() -> void:
	k.total = 100
	var item := present("animal:77", now())
	var had := Knitted.raw(k, "wool")
	Fleece.step(sim, now() + 86400.0)
	check(Knitted.raw(k, "wool") == had, "nothing after a day")
	Fleece.step(sim, now() + 86400.0 * 3.1)
	Fleece.step(sim, now() + 86400.0 * 3.2)
	check(Knitted.raw(k, "wool") == had + 20, "after three days there is some wool, once")
	k.total = 7000
	check(Fleece.thanks_from(sim, "animal:77") == "wool" and Fleece.thanks_from(sim, "named:sid") == "silk", "and silk from a neighbour later")
	Wardrobe.take_off(sim, int(item.uid))
	check(Wardrobe.lend_to(sim, int(item.uid), "animal:78", now()) and not item.get("thanked", false), "given again, it brings thanks again")
	Wardrobe.items(sim).erase(item)


func tweed() -> void:
	k.balls = {"ginger": 30, "moonflower": 12, "pigface": 9}
	check(Knitted.spin_tweed(sim, k) == "" and Knitted.ball(k, "ginger") == 30, "two balls make no tweed")
	k.balls.pigface = 10
	var had := Knitted.have(k)
	check(Knitted.spin_tweed(sim, k) == "tweed.ginger" and Knitted.ball(k, "tweed.ginger") == 30 and Knitted.have(k) == had, "three do, and no row is lost: %s" % [k.balls])
	check(Knitted.unspin_tweed(sim, k, "tweed.ginger", ["ginger", "moonflower", "pigface"]) and k.balls == {"ginger": 30, "moonflower": 12, "pigface": 10, "tweed.ginger": 0}, "undone, the three are as they were: %s" % [k.balls])
	check(not Knitted.unspin_tweed(sim, k, "tweed.ginger", ["ginger", "moonflower", "pigface"]), "once")


func wished() -> void:
	k.balls = {"ginger": 30}
	k.raw = {}
	k.total = 2000
	k.wish = "knit_jumper"
	sim.state.bag.gifts.cotton = 1
	var need := Knitted.rows_of("knit_jumper")
	check(Fleece.wish(sim) == {"what": "knit_jumper", "have": 30 + Fleece.A_HEAD, "need": need}, "cotton in the satchel counts: %s" % [Fleece.wish(sim)])
	var task: Array = Tasks.open(sim, main.words).filter(func(t: Dictionary) -> bool: return t.id == "knit")
	check(task.size() == 1 and int(task[0].steps[0].have) == 30 + Fleece.A_HEAD, "and it stands in In mind")
	Hopes.pick(sim, task[0].pin)
	check(Hopes.now(sim).get("id") == "hope_knit" and Hopes.now(sim).need == need, "it can be kept at the top")
	k.balls.ginger = need
	check(Hopes.now(sim).get("id") == "hope_knit_it" and Hopes.now(sim).need == 0, "with enough, it says to knit it: %s" % [Hopes.now(sim)])
	k.balls.ginger = 30
	Fleece.ready(sim, "cotton")
	check(Knitted.spin(sim, k, "cotton", "") == "cotton.moonflower" and Knitted.ball(k, "cotton.moonflower") == Fleece.A_HEAD and not sim.state.bag.gifts.has("cotton"), "a head is one ball")
	Knitted.wind(k, "cotton.moonflower", -20)
	Fleece.loosen(sim, "cotton", 20)
	check(int(sim.state.bag.gifts.get("cotton", 0)) == 1, "and undone it is a head again")
	sim.state.bag.gifts.erase("cotton")
	Knitted.begin(sim, k, "knit_jumper")
	Hopes.step(sim)
	check(Fleece.wish(sim).is_empty() and sim.state.hope == "", "begun, it is no longer looked forward to")
	Scarves.clear_needles(k)


func names() -> void:
	var says: Dictionary = main.words.scarves
	check(Sayings.rows("1 rows") == "1 row" and Sayings.rows("21 rows, 1 more rows") == "21 rows, 1 more row", "one row is one row")
	var room: Font = Paper.font("Alegreya", 700)
	for dye: String in Wardrobe.dyes():
		check(says.wools.has(dye), "there is a word for wool of " + dye)
		for of: Dictionary in Knitted.materials():
			var called: String = Cloth.short(Sayings.capital("%s %s" % [says.wools.get(dye, dye), ScarfTray.on_ball(of.id)]))
			check(room.get_string_size(called, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x <= Cloth.each(), "it isn't cut off: " + called)


func seedlings() -> void:
	k.total = 0
	check(not Fleece.grows(sim, "cotton") and range(60).all(func(_i: int) -> bool: return sim.new_seed(["headland"], "grass_shoulder") != "seed:cotton"), "no cotton before its time")
	k.total = 200
	sim.state.places.get_or_add("long_sand", {"spots": []})
	check(sim.new_seed(["beach"], "long_sand") == "seed:cotton", "then the first seedling is sure to come")
	sim.state.bag.seed_sources.cotton = "long_sand"  # Planted and dug up since, or in a room.
	check(not Fleece.is_due(sim) and Fleece.grows(sim, "cotton"), "the first is only the first once")
	sim.state.bag.seed_sources.erase("cotton")
	k.total = 0
	var c := an_animal()
	var brought := 0
	var seeds: Dictionary = sim.state.bag.seeds.duplicate()
	var here: String = sim.state.crab.place
	sim.state.crab.place = "grass_shoulder"
	for i in 200:
		c.cared = i
		Kin._bring(sim, c, now())
		brought += int(sim.state.bag.seeds.get("cotton", 0))
		sim.state.bag.seeds = seeds.duplicate()
	check(brought == 0, "nor does an animal bring any before its time (%d)" % brought)
	sim.state.crab.place = here
	k.total = 200
	sim.state.bag.seeds.cotton = 1
	check(sim.new_seed(["beach"], "long_sand") != "seed:cotton" and Fleece.grows(sim, "cotton"), "and after that it's one of many")


## An animal that gets a name of its own keeps its present, as new as it was.
func moved_over() -> void:
	var item := present("animal:77", now() - 1000.0)
	item.thanked = true
	Wardrobe.move_over(sim, "animal:77", "named:nettle")
	check(item.at == "basket" or item.who == "named:nettle" and is_equal_approx(item.given_utc, now() - 1000.0) and item.thanked, "who has turned out to be somebody else has had it as long: %s" % [item])
	check(item.at == "friend", "and has it on still")
	item.given_utc = now() + 40.0 * Knitted.DAY
	Fleece.step(sim, now())
	check(is_equal_approx(item.given_utc, now()), "a clock that went back doesn't keep a present new for weeks")
	var other := present("animal:78", now())
	other.who = item.who
	var said := PackedStringArray()
	Knitted.mend_worn(Wardrobe.items(sim), said)
	check([item.at, other.at].count("friend") == 1 and [item.at, other.at].count("basket") == 1 and said.size() == 1, "nobody has two of a kind on")
	Wardrobe.items(sim).erase(other)
	Wardrobe.items(sim).erase(item)


## Undo after something is given: everything lies and hangs where it did, and nobody says thank you twice.
func put_back() -> void:
	var old := present("animal:77", now() - Knitted.DAYS * Knitted.DAY - 60.0)
	old.thanked = true
	var had := old.duplicate(true)
	var fresh := present("animal:78", now() - Knitted.DAYS * Knitted.DAY - 60.0)
	var was := fresh.duplicate(true)
	check(Wardrobe.lend_to(sim, int(fresh.uid), "animal:77", now()) and old.at == "basket", "the new one takes the place of the old")
	Kin.of(sim).mine.append_array([an_animal().merged({"uid": 77}, true), an_animal().merged({"uid": 78}, true)])
	Wardrobe.put_back(sim, was, now())
	Wardrobe.put_back(sim, had, now())
	check(old == had and fresh == was, "undone, both have on what they had: %s %s" % [old, fresh])
	var before := Knitted.raw(k, "wool")
	fresh.thanked = true
	Fleece.step(sim, now())
	check(Knitted.raw(k, "wool") == before, "and nobody gives thanks for it again")
	Wardrobe.take_off(sim, int(fresh.uid))
	var line := {"uid": 9300, "id": "washing_line", "tile": [2, 5], "rot": 0}  # Only for the rules. It is never drawn.
	sim.state.home.items.append(line)
	Wardrobe.put_up(sim, int(fresh.uid), int(line.uid), 1, now())
	was = fresh.duplicate(true)
	Wardrobe.take_off(sim, int(old.uid))
	Wardrobe.lend_to(sim, int(fresh.uid), "animal:77", now())
	Wardrobe.put_back(sim, was, now())
	check(fresh == was, "and what hung on the line hangs on its peg again: %s" % [fresh])
	sim.state.home.items.erase(line)
	Wardrobe.items(sim).erase(old)
	Wardrobe.items(sim).erase(fresh)


## However many stripes, every row comes back as the wool it was.
func many_stripes() -> void:
	var was: Dictionary = k.balls
	k.balls = {"ginger": 100, "moonflower": 60, "pigface": 60}
	var had: Dictionary = k.balls.duplicate()
	Scarves.begin_new(k, 0)
	for i in 180:
		Knitted.knit_row(k, ["ginger", "moonflower", "ginger", "pigface"][i % 4])
	check(k.runs.size() == Scarves.RUNS and Scarves.rows(k) == 180, "a scarf of 180 stripes is kept as %d" % k.runs.size())
	for i in 150:
		Knitted.take_back(k)
	check(Scarves.rows(k) == 30, "and thirty rows are left of it")
	Knitted.knit_row(k, "pigface")
	var id := Scarves.id_of(k)
	Scarves.begin_new(k, 55)
	Knitted.unravel(sim, k, id)
	check(k.balls == had, "from the basket too: %s, not %s" % [k.balls, had])
	k.balls = was


## Wool this game doesn't know stays where it is, and nothing trips over it.
func from_a_newer_game() -> void:
	k.balls = {"ginger": 5, "moss.ginger": 40, "sunflower": 9}
	k.raw = {"moss": 12}
	check(Knitted.balls(k) == ["ginger"] and Knitted.next_ball(k, "sunflower") == "ginger" and Knitted.have(k) == 5, "only what is known is shown: %s" % [Knitted.balls(k)])
	check(knit.tell_all() != "" and k.balls.has("moss.ginger") and k.raw.moss == 12, "and the rest is still there")
	var broken := {"id": 4, "what": "knit_cowl", "runs": 3}
	Scarves._mend_piece(broken, "test", PackedStringArray())
	check(broken.runs == [] and int(broken.goal) == Knitted.rows_of("knit_cowl"), "a garment without an end gets its own: %s" % [broken])
	k.balls = {}
	k.raw = {}


func cotton() -> void:
	for at: int in 3:
		sim.state.home.plants.append({"uid": 9100 + at, "id": "cotton", "tile": [2 + at, 6], "planted_utc": now(), "from_place": "grass_shoulder", "stage": at, "cared_this_stage": false,
			"stage_ready_utc": null if at == 2 else now() + 9000.0, "gift_ready_utc": now() - 5.0 if at == 2 else null})
	main.home.refresh()
	main.view.zoom = 0.35
	main.view.cut()
	await wait(1.0)
	await picture("cotton")
	main.view.zoom = 1.0
	var plant: Dictionary = sim.state.home.plants.filter(func(p: Dictionary) -> bool: return int(p.uid) == 9102)[0]
	check(main.take_ripe(plant), "cotton can be picked")
	check("Cotton 20" in main.hud._got.text or "Cotton 40" in main.hud._got.text, "and says how many rows it is: %s" % main.hud._got.text)
	await wait(0.3)
	await picture("cotton_picked")
	check(Growing.unpick(sim, plant, main._last_pick), "and be put back")


func in_the_satchel() -> void:
	k.wish = "knit_jumper"
	k.raw = {"wool": 40, "cotton": 20}
	main.hud.hush()
	main.satchel.open()
	await wait(1.0)
	main.view.cut()
	var tile: Array = main.hud.cloth.things.filter(func(t: Dictionary) -> bool: return t.kind == "wool")
	check(tile.size() == 1 and tile[0].under == "%d rows" % Fleece.have(sim), "the satchel counts it too")
	if tile.size() == 1:
		main.satchel._tell(tile[0])
	await picture("satchel")
	main.hud.cloth.open = false
	main.hopes.open_page()
	await wait(1.5)
	await picture("mind")
	main.crabs.close_book()
	await wait(0.5)


func on_the_tray() -> void:
	k.balls = {"ginger": 30, "moonflower": 22, "pigface": 14}
	k.total = 2300
	knit.tray.open(int(knit.basket().uid), "raw:tweed")
	await wait(1.0)
	await picture("tweed")
	main.satchel._do()
	await wait(0.6)
	var cloth: Cloth = main.hud.cloth
	check(cloth.things[cloth.chosen].id == "tweed.ginger" and cloth.more.has("undo"), "spun, it can be undone")
	main.satchel._do_more("undo")
	await wait(0.6)
	check(Knitted.ball(k, "tweed.ginger") == 0 and Knitted.ball(k, "pigface") == 14, "which gives the three back")
	main.hud.cloth.open = false


func tufts() -> void:
	for place: String in ["long_sand", "grass_shoulder", "river_mouth"]:
		await stand_on(place)
		for there: Critters in main.wildlife.ashore.values():
			there.clear()
		for id: String in ["patch_flower", "patch_grass"]:
			if not main.shore.patches.has(id):
				continue
			for off: Vector2i in [Vector2i(0, 2), Vector2i(1, 2), Vector2i(-1, 2), Vector2i(2, 1), Vector2i(-2, 1)]:
				if main.shore.can_walk(main.shore.spot(id) + off):
					main.walker.enter(main.shore.spot(id) + off, main.shore.at, main.shore.can_walk)
					break
			main.view.recentre()
			main.view.zoom = 0.6
			main.view.cut()
			await wait(1.2)
			await picture("tuft_%s_%s" % [place, id])
			var had := Knitted.raw(k, "wool")
			main.ashore._take_patch(main.shore, id)
			await wait(1.0)
			check(Knitted.raw(k, "wool") == had + Fleece.TUFT, "%s at %s has a tuft on it" % [id, place])
			await picture("took_%s_%s" % [place, id])
		main.ashore.leave_now()
		main.set_mode(main.Mode.HOME)
		await wait(0.5)
