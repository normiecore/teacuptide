extends SceneTree
## Does everything to a pot that a finger could, and checks that a good pot always comes out. Draws nothing.
## godot --headless --path game -s res://tests/pottery_test.gd

const START := 1_798_000_000.0
var failures := 0

const TOLD_APART := ["plate", "cup", "jug", "jar", "teapot", "tiles", "great_jar", "fountain"]  ## By a handle, a lid, a size or a use of their own, however like another they are on the wheel.


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FAILED: " + what)


func _initialize() -> void:
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 7)
	for test: String in ["lump", "forms", "plates", "wares", "finger", "rough_hands", "saving", "firing", "colours"]:
		var before := failures
		call("test_" + test)
		print(("ok      " if failures == before else "FAILED  ") + test)
	quit(1 if failures else 0)


## Nothing wrong with it as a pot.
func fault(rings: Array) -> String:
	if rings.size() != Pottery.RINGS or rings[0][0] != 0.0:
		return "it has lost a ring"
	var tall := Pottery.height(rings)
	if tall < Pottery.LOW - 0.001 or tall > Pottery.TALL + 0.001:
		return "it is %.3f tall" % tall
	for i in rings.size():
		if rings[i][1] < Pottery.NARROW - 0.001 or rings[i][1] > Pottery.WIDE + 0.001:
			return "ring %d is %.3f wide" % [i, rings[i][1]]
		if i and rings[i][0] - rings[i - 1][0] < 0.008:
			return "rings %d and %d lie on each other" % [i - 1, i]
		if i and absf(rings[i][1] - rings[i - 1][1]) > (rings[i][0] - rings[i - 1][0]) * 1.5 + 0.02:
			return "there is a shelf at ring %d" % i
	if rings[0][1] < Pottery.widest(rings) * 0.42:
		return "it would fall over"
	var line := Pottery.outline(rings, 60)
	for i in line.size() - 1:
		if line[i + 1].y <= line[i].y:
			return "the outside folds over itself"
		if line[i].x < Pottery.NARROW * 0.8:
			return "it is pinched shut"
	for i in range(1, line.size() - 1):
		if (line[i + 1] - line[i]).normalized().dot((line[i] - line[i - 1]).normalized()) < 0.80:
			return "there is a corner at %.2f" % line[i].y
	return ""


func test_lump() -> void:
	check(fault(Pottery.lump()) == "", "a lump is a good pot already: %s" % fault(Pottery.lump()))


## A pot, a bowl and a nest are good pots, look different, and need nothing more done to them.
func test_forms() -> void:
	for kind: Dictionary in Wares.kinds():
		for what: String in Pottery.MAKES:
			var one := Pottery.form(what, kind.id)
			check(fault(one) == "", "a %s from %s is well made: %s" % [what, kind.name, fault(one)])
			check(Pottery.is_unworked(Pottery.tidy({"rings": one}).rings, what), "nobody has shaped it yet")
			check(what != "bowl" or Pottery.height(one) <= Pottery.LOW_RIM + 0.001 and one[-1][1] >= Pottery.PLANTER - 0.001, "somebody small can reach into the bowl from %s" % kind.name)
			check(what != "plate" or room_on(one) >= 0.6, "there is room for a meal on the plate from %s (%.2f)" % [kind.name, room_on(one)])
			check(what != "pot" or Pottery.becomes({"rings": one}) == "clay_pot", "something can be planted in the pot from %s" % kind.name)
	for what: String in Pottery.MAKES:
		var one := Pottery.form(what)
		check(fault(one) == "", "a %s is well made: %s" % [what, fault(one)])
		check(str(Pottery.tidy({"rings": one}).rings) == str(Pottery.tidy({"rings": Pottery.tidy({"rings": one}).rings}).rings), "and is saved as it is")
		if what in ["bowl", "nest"]:
			check(absf(Pottery.height(Pottery.low(one)) - Pottery.height(one)) < 0.002, "a %s is low enough already" % what)
		for other: String in Pottery.MAKES:
			var by := absf(Pottery.height(one) - Pottery.height(Pottery.form(other))) + absf(one[0][1] - Pottery.form(other)[0][1])
			check(other == what or by > 0.04 or [what, other].any(func(w: String) -> bool: return w in TOLD_APART), "a %s doesn't look like a %s (%.3f)" % [what, other, by])
	check(Pottery.becomes({"rings": Pottery.form("pot")}) == "clay_pot", "something can be planted in a pot")
	check(Pottery.shapes({"bowl": [1], "nest": "x", "spoon": []}).keys() == ["bowl"] and Pottery.shapes(3) == {}, "a spoilt note of the shapes does no harm")


## How much of a plate is flat, from 0 to 1.
func room_on(rings: Array) -> float:
	var low := rings.map(func(r: Array) -> Array: return [r[0] * Pottery.FLAT, r[1]])
	return (Pottery.wide_at(Pottery.outline(low, 48), WareModels.PLATE_FLOOR) - Pottery.WALL) / low[-1][1]


## What a plate is after hands have been at it.
func test_plates() -> void:
	for again in 200:
		var rings := Pottery.form("plate")
		for i in 40:
			rings = Pottery.fit(Pottery.push(rings, randf_range(0.0, 7.0), randf_range(-0.05, 0.05), randf_range(-0.05, 0.05)), "plate")
		if fault(rings) != "" or room_on(rings) < 0.55 or Pottery.height(rings) > Pottery.PLATE_HIGH + 0.004:
			check(false, "plate %d: %s, %.2f flat, %.3f high, %s" % [again, fault(rings), room_on(rings), Pottery.height(rings), rings])
			return


## Each kind opens with its piece, and is drawn as something.
func test_wares() -> void:
	var sim := Sim.new(Content.new(), START)
	sim.start_new(START)
	check(Wares.known(sim).map(func(k: Dictionary) -> String: return k.id) == ["japan"], "Japan is there from the start")
	for id: String in Wares.pieces():
		check(Tides.all().has(id), "%s can wash up" % id)
		Tides.of(sim).seen_utc[id] = START + Tides.of(sim).seen_utc.size()
		check(Wares.newest(sim) == Wares.opened_by(id), "and what it opens is laid out first")
	check(Wares.known(sim).size() == Wares.kinds().size(), "all of them can be found")
	test_fired()
	test_pieces()
	var ids := {}
	for id: String in Wares.all().keys() + [Wares.PLAIN]:
		check(not ids.has(id), "there is one %s" % id)
		ids[id] = true
		var about := WareModels.about(id, "white")
		for stuff: String in about.stuffs.reduce(func(a: Array, b: Array) -> Array: return a + b, []) if about.has("stuffs") else [about.stuff]:
			check(Stuffs.all().any(func(st: Dictionary) -> bool: return st.name == stuff), "%s has its pattern, %s" % [id, stuff])
		var look := Pottery.tidy({"rings": Pottery.form("pot", Wares.kind_of(id)), "ware": id, "glaze": "white", "bands": [[0.5, "white"]]})
		check(look.ware == id and look.bands.is_empty(), "%s is kept, and without stripes" % id)
		check(str(Pottery.tidy(JSON.parse_string(JSON.stringify(look)))) == str(look), "and is the same after saving")
		for what: String in ["clay_pot", "clay_bowl", "clay_plate", "clay_nest"]:
			check(PotteryModels.made(what, look).get_surface_count() > 0, "a %s of %s is drawn" % [what, id])
	check(not Pottery.tidy({"ware": "nonsense"}).has("ware") and not Pottery.tidy({"ware": 3}).has("ware") and not Pottery.tidy({"ware": Wares.PLAIN}).has("ware"), "what isn't a ware is left out")


## Hare's fur comes with the kiln, and mending with gold once something has been fired in it.
func test_fired() -> void:
	var sim := Sim.new(Content.new(), START)
	sim.start_new(START)
	Tides.of(sim).seen_utc.piece_china = START
	var there := func() -> Array:
		return Wares.known(sim).map(func(k: Dictionary) -> Array: return k.wares).reduce(func(a: Array, b: Array) -> Array: return a + b, []).map(func(w: Dictionary) -> String: return w.id)
	check("jun" in there.call() and not "hares_fur" in there.call() and not "gold_mended" in there.call(), "neither is there before the kiln")
	sim.state.home.items.append({"uid": 9001, "id": "kiln", "x": 1, "y": 1})
	check("hares_fur" in there.call() and not "gold_mended" in there.call(), "the kiln brings hare's fur")
	sim.state.home.items.pop_back()
	sim.mark_seen("made:bricks")
	check("hares_fur" in there.call() and "gold_mended" in there.call(), "and what is fired in it brings the gold, for good")


## The pieces wash up one at a time: not in the first days, not before there is a wheel, and not while the last kind is still new.
func test_pieces() -> void:
	var sim := Sim.new(Content.new(), START)
	sim.start_new(START)
	var first: String = Wares.pieces()[0]
	var next: String = Wares.pieces()[1]
	sim.state.last_seen_utc = START + 9 * 86400.0
	check(not Tides.fits(sim, first), "nobody without a wheel finds a piece")
	sim._event("made", "potters_wheel", START)
	check(Tides.fits(sim, first) and not Tides.fits(sim, next), "then the first comes, and no other")
	sim.state.last_seen_utc = START + 4 * 86400.0
	check(not Tides.fits(sim, first), "though not in the first days")
	Tides.of(sim).seen_utc[first] = START + 10 * 86400.0
	sim.state.last_seen_utc = START + 14 * 86400.0
	check(not Tides.fits(sim, next), "the next waits while the last hasn't been tried")
	sim.state.bag.materials.stone = 3
	Pottery.fire(sim, {"ware": Wares.kind(Wares.opened_by(first)).wares[0].id, "glaze": "white"})
	check(Tides.fits(sim, next), "and comes once it has")
	sim.state.last_seen_utc = START + 11 * 86400.0
	check(not Tides.fits(sim, next), "but not the day after")
	sim.state.steps_seen = []
	sim.state.last_seen_utc = START + 18 * 86400.0
	check(Tides.fits(sim, next), "after a week it comes anyway")


## The clay goes where the finger goes, and mostly there.
func test_finger() -> void:
	var was := Pottery.lump()
	var wider := was
	for i in 10:
		wider = Pottery.push(wider, 4.0, 0.0, 0.004)
	check(wider[4][1] > was[4][1] + 0.025, "sliding out makes it wider there (%.3f, was %.3f)" % [wider[4][1], was[4][1]])
	check(wider[4][1] - was[4][1] > wider[0][1] - was[0][1] + 0.01, "and less so at the foot")
	check(absf(Pottery.height(wider) - Pottery.height(was)) < 0.001, "and no taller")
	var taller := was
	for i in 10:
		taller = Pottery.push(taller, 7.0, 0.01, 0.0)
	check(absf(Pottery.height(taller) - Pottery.height(was) - 0.1) < 0.02, "sliding up the rim makes it taller by as much (%.3f)" % (Pottery.height(taller) - Pottery.height(was)))
	var waist := was
	for i in 10:
		waist = Pottery.push(waist, 3.0, 0.004, 0.0)
	check(waist[3][0] > was[3][0] + 0.02 and absf((waist[7][0] - waist[4][0]) - (was[7][0] - was[4][0])) < 0.03, "sliding up the middle stretches what is under the finger")
	var lower := taller
	for i in 30:
		lower = Pottery.push(lower, 7.0, -0.01, 0.0)
	check(absf(Pottery.height(lower) - Pottery.LOW) < 0.01, "sliding down flattens it to a bowl, and no further")


func test_rough_hands() -> void:
	for pot in 400:
		var rings := Pottery.lump()
		for i in 60:
			var at := randf_range(0.0, 7.0)
			var up := randf_range(-0.05, 0.05)
			var out := randf_range(-0.05, 0.05)
			for k in randi_range(1, 12):
				rings = Pottery.push(rings, at, up, out)
		if fault(rings) != "":
			check(false, "pot %d: %s, %s" % [pot, fault(rings), rings])
			return


func test_saving() -> void:
	var rings := Pottery.lump()
	for i in 20:
		rings = Pottery.push(rings, 6.0, 0.008, -0.003)
	var pot := Pottery.tidy({"rings": rings, "glaze": "pigface", "bands": [[0.5, "sea_daisy"], [0.8, Pottery.WHITE], [0.2, "taro"]], "more": 1})
	check(pot.bands.size() == 2 and not pot.has("more"), "two bands and nothing that doesn't belong")
	var back: Dictionary = JSON.parse_string(JSON.stringify(pot))
	check(str(Pottery.tidy(back)) == str(pot), "it is the same pot after saving:\n%s\n%s" % [pot, Pottery.tidy(back)])
	for bad: Variant in [null, {}, {"rings": []}, {"rings": [[1]]}, {"rings": "x", "glaze": 4, "bands": 3}, {"rings": range(8).map(func(_i: int) -> Array: return [NAN, INF])},
			{"glaze": "nothing", "bands": [[0.5], [9, "taro"], "x"]}]:
		check(fault(Pottery.tidy(bad).rings) == "", "a spoilt save is still a pot: %s" % [bad])


func test_firing() -> void:
	var sim := Sim.new(Content.new(), 5)
	sim.start_new(START)
	sim.state.bag.stored_items = []
	sim.state.bag.materials = {"stone": 1}
	var wide := Pottery.lump()
	for i in 20:
		wide = Pottery.push(wide, 7.0, 0.002, 0.004)
	check(Pottery.fire(sim, {"rings": wide}).id == "clay_pot", "a wide one is to plant in")
	check(int(sim.state.bag.materials.stone) == 1 and sim.state.bag.stored_items.size() == 1, "the first is of the clay that came with the wheel")
	Pottery.fire(sim, {"rings": wide})
	check(int(sim.state.bag.materials.stone) == 0 and sim.state.bag.stored_items.size() == 2, "the next costs a stone and is in the satchel")
	check(Pottery.fire(sim, {"rings": wide}).is_empty() and sim.state.bag.stored_items.size() == 2, "no clay, no pot")
	sim.state.bag.materials.stone = 1
	var slim := Pottery.lump()
	for i in 20:
		slim = Pottery.push(slim, 7.0, 0.004, -0.004)
	check(Pottery.fire(sim, {"rings": slim}).id == "clay_vase", "a narrow one is a vase")
	var room := Pottery.room({"rings": wide})
	check(room.x > 0.1 and room.x < Pottery.height(wide) * Pottery.GROWS and room.y > 0.5, "there is earth just under its rim: %s" % room)


func test_colours() -> void:
	var sim := Sim.new(Content.new(), 5)
	sim.start_new(START)
	sim.state.bag.gifts = {}
	check(Pottery.colours(sim).slice(0, 2) == ["", Pottery.WHITE] and "ginger" not in Pottery.colours(sim), "clay and white from the start")
	sim.state.bag.gifts = {"ginger": 1}
	check("ginger" in Pottery.colours(sim), "and red once a ginger is picked")
	Colours.learn(sim, "sea_daisy")  # Picked ashore, and given away since.
	check("sea_daisy" in Pottery.colours(sim), "a flower that was picked once keeps its colour")
