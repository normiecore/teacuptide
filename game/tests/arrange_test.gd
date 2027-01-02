extends "res://tests/home_base.gd"
## Arranges the garden with one thumb, by touch alone: the tokens beside a thing, its colours, one more, putting back,
## turning in the hand, sliding the view, taking a rug along with what is on it, lifting a run and laying a row.
## godot --headless --path game --fixed-fps 160 -s res://tests/arrange_test.gd


func play() -> void:
	for part: String in OS.get_environment("ONLY").split(",") if OS.has_environment("ONLY") else ["old_homes", "nothing_early", "tokens", "side_on", "colours", "dropped_flower", "more", "short", "undo", "in_hand", "other_terraces", "rug", "run", "row", "large", "again"]:
		await fresh()
		await call(part)
		check(not main.hands.busy(), "nothing is left in the hand after %s" % part)


## An empty garden, and everything as it was at the start.
func fresh() -> void:
	main.light_override = OS.get_environment("LIGHT")
	main.hands.cancel()
	sim.state.home.items = []
	sim.state.home.plants = []
	sim.state.bag.stored_items = []
	sim.state.bag.materials = {"driftwood": 40, "stone": 40, "fibre": 40}
	sim.state.colours = ["pigface", "beach_glory"]
	sim.mark_seen("tokens")
	main.home.refresh()
	main.hud.hush()
	main.hud.cloth.open = false
	main.walker.enter(Vector2i(0, 5), main.home.tile_middle, main.open_at_home)
	main.view.recentre()
	await wait(1.2)


func at_of(item: Dictionary, up := 0.2) -> Vector2:
	return on_screen(main.home.things[int(item.uid)].global_transform * Vector3(0, up, 0))


func ground(tile: Vector2i) -> Vector2:
	return on_screen(main.home.global_transform * main.home.tile_middle(tile))


func token(kind: String, id := "") -> Dictionary:
	for t: Dictionary in main.arrange.tokens:
		if main.arrange._out > 0.95 and t.kind == kind and t.id == id:
			return t
	return {}


func tap_token(kind: String, id := "") -> bool:
	await until(func() -> bool: return not token(kind, id).is_empty(), "there is a %s %s token" % [kind, id], 6.0)
	await wait(0.3)
	if token(kind, id).is_empty():
		return false
	well_placed(kind)
	await tap_at(token(kind, id).at)
	return true


## On the screen, large enough, apart from each other, and not over the thing they are for.
func well_placed(what: String) -> void:
	var r: float = main.arrange.radius()
	var rect: Rect2 = main.arrange._thing_rect()
	check(r * 2.0 >= 48.0, "%s: tokens are large enough" % what)
	for t: Dictionary in main.arrange.tokens:
		var box := Rect2(t.at - Vector2(r, r), Vector2(r, r) * 2.0)
		check(Rect2(0, 0, 390, 844).encloses(box), "%s: %s is on the screen (%s)" % [what, t.kind, t.at])
		check(not box.intersects(rect), "%s: %s %s doesn't cover the thing (%s, %s)" % [what, t.kind, t.id, box, rect])
		check(not box.intersects(main.hud.satchel.get_global_rect()), "%s: %s is clear of the satchel" % [what, t.kind])
		for other: Dictionary in main.arrange.tokens:
			check(other == t or other.at.distance_to(t.at) >= 47.0, "%s: %s and %s are apart (%.0f)" % [what, t.kind, other.kind, other.at.distance_to(t.at)])


## Lifts a thing by holding it, once the view shows it.
func lift(item: Dictionary, at := Vector2.INF) -> void:
	await bring(func() -> Vector2: return at_of(item))
	var where := at_of(item) if at == Vector2.INF else at
	check(int(main.hands.thing_at(where).get("uid", -1)) == int(item.uid), "the %s can be touched" % item.id)
	touch(where, true)
	await until(func() -> bool: return main.hands.busy(), "holding the %s lifts it" % item.id, 3.0)


## Carries what is in the hand until it would land on a tile.
func carry_to(tile: Vector2i) -> void:
	for i in 8:
		if main.hands.carrying.get("tile") == tile:
			break
		var size: Vector2i = main.hands._size_of(main.hands.carrying)
		var to: Vector3 = main.home.tile_middle(tile) + Vector3(size.x - 1, 0, size.y - 1) * 0.5
		var hangs: Vector3 = main.hands._point_over_ground(main.hands.finger - Vector2(0, Hands.ABOVE))
		var next: Vector2 = main.hands.finger + (on_screen(main.home.global_transform * to) - on_screen(main.home.global_transform * hangs)) * (0.8 if i else 1.0)
		await carry(main.hands.finger, next.clamp(Vector2(48, 140), Vector2(342, 795)))
	check(main.hands.carrying.get("tile") == tile, "it would land on %s (%s instead)" % [tile, main.hands.carrying.get("tile")])


func let_go() -> void:
	touch(main.hands.finger, false)
	await wait(0.6)


func tile(item: Dictionary) -> Vector2i:
	return Sim.tile_of(item)


# --- The tokens ---------------------------------------------------------------------------------------------------


func old_homes() -> void:
	var now: float = main.clock.now()
	var before: Dictionary = sim.state.duplicate(true)
	sim.state.erase("colours")
	sim.state.bag.gifts = {"taro": 1}
	sim.state.events.append({"t": now, "type": "grown", "id": "ginger"})
	put("rug", Vector2i(1, 1)).skin = "banksia"
	Colours.ensure(sim)
	for id: String in ["taro", "ginger", "banksia"]:
		check(id in Colours.known(sim), "an older home knows %s" % id)
	check("finger_lime" not in Colours.known(sim), "but not what it never had")
	sim.state.events = before.events
	sim.state.bag.gifts = before.bag.gifts
	var lime := plant("finger_lime", Vector2i(4, 4))
	check(not sim.pick(lime, now).is_empty() and "finger_lime" in Colours.known(sim), "picking one teaches its colour")
	check(JSON.parse_string(JSON.stringify(sim.state.colours)) == sim.state.colours, "the colours can be saved")


func nothing_early() -> void:
	var steps: Array = sim.state.steps_seen.duplicate()
	var number: Variant = sim.state.visit.number
	sim.state.visit.number = 1
	var stool := put("log_stool", Vector2i(3, 3))
	sim.state.steps_seen.erase("made")
	await lift(stool)
	await let_go()
	await wait(2.0)
	check(main.arrange._out == 0.0, "no tokens on the first visit before anything has been made")
	sim.state.steps_seen = steps
	sim.state.visit.number = number


func tokens() -> void:
	sim.state.steps_seen.erase("tokens")
	var bench := put("bench", Vector2i(2, 2))
	await lift(bench)
	check(main.arrange._out == 0.0, "no tokens while something is held")
	await let_go()
	await until(func() -> bool: return not token("turn").is_empty(), "tokens appear")
	await wait(0.4)
	well_placed("first")
	check(main.arrange._named(), "they say what they are")
	check(main.hud._does.visible and main.hud._does.text == "Touch to sit down", "and the bench says what a touch does: %s" % main.hud._does.text)
	check(token("colour").is_empty(), "a bench takes no colour, so there is no token for it")
	await picture("first")
	await wait(2.0)
	var was := int(bench.turn)
	await tap_token("turn")
	check(int(bench.turn) != was, "one turns it")
	check(sim.seen("tokens"), "and they have been met")
	was = int(bench.turn)
	await wait(0.5)
	await tap_at(at_of(bench, 0.3))
	await until(func() -> bool: return main.person.action == "sit", "a tap on the bench itself sits down on it")
	check(int(bench.turn) == was, "and doesn't turn it")
	main.walker.get_up()
	await lift(bench)
	await let_go()
	await until(func() -> bool: return not token("turn").is_empty(), "set down again, they are back")
	check(not main.hud._does.visible, "but what a touch does is known by now")
	for i in 3:
		await wait(1.5)
		check(main.arrange._out > 0.9, "they stay while they are used")
		await tap_token("turn")
	await wait(9.5)
	check(main.arrange._out > 0.9, "and opened by a hold they wait to be asked")
	await lift(bench)
	await let_go()
	await until(func() -> bool: return not token("turn").is_empty(), "they are there again")
	var turned: float = main.view.turn
	await wait(0.3)
	var from: Vector2 = token("turn").at
	was = int(bench.turn)
	await drag(from, from + Vector2(90, 0))
	check(int(bench.turn) == was and main.view.turn != turned, "a drag that begins on one turns the view")
	main.view.recentre()
	await wait(1.0)
	var to := Vector2.ZERO
	for x in 6:
		for y in 6:
			var at := ground(Vector2i(x, y))
			if to == Vector2.ZERO and in_view(at) and main.hands.thing_at(at).is_empty() and main.arrange.token_at(at) < 0 and main.home.tile_under(main.view.project_ray_origin(at), main.view.project_ray_normal(at)) == Vector2i(x, y) and main.walker.tile != Vector2i(x, y):
				to = at
	await tap_at(to)
	check(main.walker.is_walking(), "a touch elsewhere is a step as ever")
	await wait(0.6)
	check(main.arrange._out == 0.0, "and sends them away")


## Something long goes a quarter round at every touch, also with a plant or an edge where its end would swing to.
func side_on() -> void:
	var bench := put("bench", Vector2i(2, 2))
	plant("taro", Vector2i(2, 3))
	await lift(bench)
	await let_go()
	for i in 4:
		await tap_token("turn")
		await wait(0.4)
		check(int(bench.turn) == (i + 1) % 4, "touch %d turns it a quarter, not half (%s)" % [i + 1, bench.turn])
		check((Vector2(tile(bench)) - Vector2(2, 2)).length() < 1.5, "and it stays about where it was (%s)" % [bench.tile])
		check(main.home.things[int(bench.uid)].position.distance_to(main.home.rest_of(bench).origin) < 0.01, "it is seen where it stands")
		check(i % 2 == 0 or tile(bench) == Vector2i(2, 2), "every second touch brings it back just where it was (%s)" % [bench.tile])
	for id: String in ["bench", "little_boat", "washing_line", "hammock", "driftwood_arch", "lantern_string", "arbour", "feast_table", "cottage"]:
		for corner: Vector2i in [Vector2i(0, 0), Vector2i(9, 9)]:
			sim.state.home.items = []
			sim.state.home.plants = []
			var rect: Rect2i = Content.rect_of("terrace_1")
			var at := corner.clamp(rect.position, rect.end - sim.content.size_of(id, 0))
			var thing := put(id, at)
			for i in 4:
				main.hands.turn(thing)
				check(int(thing.turn) == (i + 1) % 4, "%s in the corner at %s turns a quarter (%s)" % [id, at, thing.turn])
			check(tile(thing) == at, "%s ends where it began (%s)" % [id, thing.tile])
	# No room at all: it faces the other way, and says why.
	sim.state.home.items = []
	bench = put("bench", Vector2i(2, 2))
	for spot: Vector2i in sim.tiles_of("terrace_1"):
		if sim.can_place("log_stool", spot, 0):
			put("log_stool", spot)
	main.hud.hush()
	main.hands.turn(bench)
	check(int(bench.turn) == 2 and tile(bench) == Vector2i(2, 2), "with no room side on it turns right round")
	check(main.hud.toast_text() == main.words.hints.no_room_turned, "and says so (%s)" % main.hud.toast_text())


func colours() -> void:
	var rug := put("rug", Vector2i(2, 2))
	await lift(rug)
	await let_go()
	await tap_token("colour")
	await until(func() -> bool: return not token("dab", "beach_glory").is_empty(), "the colours are laid out")
	await wait(0.4)
	await picture("colours")
	check(main.arrange.tokens.size() == 3, "its own and the two that are known")
	await tap_token("dab", "beach_glory")
	check(rug.skin == "beach_glory", "a touch colours it at once")
	await picture("coloured")
	await tap_token("dab", "")
	check(rug.skin == null, "and another gives its own back")
	await tap_token("dab", "pigface")
	check(int(sim.state.bag.gifts.get("pigface", 0)) == 3, "for nothing")
	sim.state.colours = Wardrobe.dyes().keys()
	await wait(0.5)
	well_placed("every colour")
	await picture("every_colour")
	check(main.arrange.tokens.size() == Wardrobe.dyes().size() + 1, "there is room for every colour")
	sim.state.colours = []


func dropped_flower() -> void:
	var hammock := put("hammock", Vector2i(1, 2))
	sim.state.colours = []
	sim.state.bag.gifts = {"taro": 2}
	await pick_from_cloth("gift", "taro")
	await wait(1.4)  # The view comes round to show the crab, too.
	var to := at_of(hammock, 0.4) + Vector2(0, Hands.ABOVE * 0.6)
	await carry(main.hands.finger, to)
	touch(to, false)
	await wait(0.6)
	check(hammock.skin == "taro", "a flower let go over it colours it (%s)" % hammock.skin)
	check(int(sim.state.bag.gifts.get("taro", 0)) == 2, "and is kept")
	check("taro" in Colours.known(sim), "the colour is known from then on")
	sim.state.bag.gifts = {"pigface": 3, "taro": 3, "sea_spinach": 3, "lilly_pilly": 3, "beach_glory": 3}


func more() -> void:
	var table := put("table", Vector2i(2, 2))
	main.hands.keep_warm(int(table.uid))
	await until(func() -> bool: return not token("turn").is_empty(), "a table that was just used has its buttons")
	check(token("another").is_empty(), "and not one for another table")
	await wait(6.0)
	await lift(table)
	await let_go()
	await until(func() -> bool: return not token("another").is_empty(), "held, it has one for another table too")
	await picture("held_table")
	sim.state.home.items.clear()
	main.home.refresh()
	var one := put("flat_stone", Vector2i(2, 2))
	one.skin = "pigface"
	main.home.refresh()
	await lift(one)
	await let_go()
	var stone := int(sim.state.bag.materials.stone)
	await tap_token("another")
	await wait(0.5)
	check(sim.state.home.items.size() == 2, "a tap makes one more")
	if sim.state.home.items.size() < 2:
		return
	check(int(sim.state.bag.materials.stone) == stone - 1, "from materials")
	check(sim.state.home.items[1].skin == "pigface", "in the same colour")
	check((tile(sim.state.home.items[1]) - tile(one)).length() < 3.0, "beside the first: %s, %s" % [tile(one), tile(sim.state.home.items[1])])
	await picture("another")
	await until(func() -> bool: return not main.chores.busy(), "it is put together", 30.0)
	sim.put_away(sim.state.home.items[1])
	main.home.refresh()
	await lift(one)
	await let_go()
	await until(func() -> bool: return not token("another").is_empty(), "the token is there")
	await wait(0.3)
	stone = int(sim.state.bag.materials.stone)
	var from: Vector2 = token("another").at
	touch(from, true)
	await process_frame
	await carry(from, from + Vector2(-20, -60))
	check(main.hands.busy(), "pulling the token lifts one")
	check(main.hands.carrying.get("how") == "stored", "out of the satchel first")
	await let_go()
	check(sim.state.home.items.size() == 2 and sim.stored_count("flat_stone") == 0 and int(sim.state.bag.materials.stone) == stone, "and it is set down")


func short() -> void:
	sim.state.bag.materials = {"driftwood": 9, "stone": 0, "fibre": 9}
	var table := put("flat_stone", Vector2i(3, 3))
	await lift(table)
	await let_go()
	await tap_token("another")
	check(main.hud.toast_text() == "Another needs 1 stone more.", "it says what is short (%s)" % main.hud.toast_text())
	check(sim.state.home.items.size() == 1 and not main.hands.busy(), "and nothing is made")


func undo() -> void:
	var pot := put("pot", Vector2i(4, 4))
	var taro := plant("taro", Vector2i(4, 4))
	await lift(taro if int(main.hands.thing_at(at_of(pot)).get("uid", -1)) == int(taro.uid) else pot)
	await let_go()
	sim.state.home.plants = []
	main.home.refresh()
	main.arrange.clear()
	await lift(pot)
	await carry_to(Vector2i(2, 2))
	await let_go()
	check(tile(pot) == Vector2i(2, 2), "the pot is moved")
	await tap_token("back")
	await wait(0.6)
	check(tile(pot) == Vector2i(4, 4), "and put back")
	check(main.home.things[int(pot.uid)].position.distance_to(main.home.rest_of(pot).origin) < 0.01, "where it is seen to stand")
	check(token("back").is_empty(), "once")
	var seedling := plant("sea_spinach", Vector2i(1, 3))
	await lift(seedling)
	await carry_to(Vector2i(3, 3))
	await let_go()
	check(tile(seedling) == Vector2i(3, 3), "a plant is moved")
	await tap_token("back")
	await wait(0.6)
	check(tile(seedling) == Vector2i(1, 3), "and put back too")


# --- In the hand --------------------------------------------------------------------------------------------------


func in_hand() -> void:
	var bench := put("bench", Vector2i(2, 3))
	await lift(bench)
	await carry(main.hands.finger, main.hands.finger + Vector2(0, 40))
	touch(Vector2(80, 300), true, 1)
	await process_frame
	touch(Vector2(80, 300), false, 1)
	await wait(0.5)
	check(main.hands.busy() and main.hands.carrying.turn == 1, "a second finger turns it in the hand")
	touch(Vector2(80, 300), true, 1)
	for i in 6:
		await process_frame
		slide_to(Vector2(80 + 10 * i, 300), Vector2(70 + 10 * i, 300), 1)
	touch(Vector2(130, 300), false, 1)
	await wait(0.2)
	check(main.hands.busy() and main.hands.carrying.turn == 1, "but not one that slides")
	touch(Vector2(80, 300), true, 1)
	await process_frame
	var to: Variant = main.hands.carrying.tile
	touch(main.hands.finger, false)
	await wait(0.4)
	touch(Vector2(80, 300), false, 1)
	await wait(0.4)
	check(not main.hands.busy() and int(bench.turn) == 1 and tile(bench) == to, "it stands the way it was turned")
	check(main.fingers_down() == 0 and not main.walker.is_walking(), "and the second finger does nothing on its way up")


func other_terraces() -> void:
	for id: String in ["terrace_2", "terrace_3"]:
		if id not in sim.state.home.terraces:
			sim.state.home.terraces.append(id)
			main.home.open_terrace(id)
	main.view.zoom = 0.5
	await wait(1.0)
	var stool := put("log_stool", Vector2i(3, 3))
	await lift(stool)
	await carry(main.hands.finger, Vector2(195, 400))
	var still: Vector3 = main.view.slide
	await wait(0.5)
	check(main.view.slide == still, "in the middle of the screen the view keeps still")
	await carry(Vector2(195, 400), Vector2(195, 70))
	await until(func() -> bool: return sim.terrace_of(main.hands.carrying.tile) == "terrace_3", "at the top edge it slides as far as the last terrace", 8.0)
	await picture("far_terrace")
	slide_to(Vector2(195, 300), Vector2(195, 70))
	await process_frame
	await process_frame
	var at: Vector3 = main.view._slide
	await wait(0.4)
	check(main.view._slide.distance_to(at) < 0.02, "and stops at once when the finger comes away (%.3f)" % main.view._slide.distance_to(at))
	still = main.view.slide
	await carry(Vector2(195, 300), Vector2(385, 300))
	check(main.view.slide.distance_to(still) > 0.5, "the side does the same")
	await carry(Vector2(385, 300), Vector2(195, 300))
	await let_go()
	check(sim.terrace_of(tile(stool)) != "terrace_1", "it is set down on another terrace (%s)" % tile(stool))
	sim.state.home.terraces = ["terrace_1"]
	main.view.recentre()


# --- Together -----------------------------------------------------------------------------------------------------


func rug() -> void:
	var cloth := put("rug", Vector2i(1, 1))
	var table := put("table", Vector2i(1, 1))
	var pot := put("pot", Vector2i(2, 2))
	var seedling := plant("sea_spinach", Vector2i(2, 2))
	var beside := put("log_stool", Vector2i(0, 0))
	await lift(cloth, ground(Vector2i(1, 2)))
	check(main.hands.carrying.riders.size() == 3, "the table, the pot and its plant come along (%d)" % main.hands.carrying.riders.size())
	await carry_to(Vector2i(3, 3))
	await picture("rug_in_hand")
	touch(Vector2(80, 300), true, 1)
	await process_frame
	touch(Vector2(80, 300), false, 1)
	await wait(0.3)
	await carry_to(Vector2i(3, 3))
	await let_go()
	check(tile(cloth) == Vector2i(3, 3), "the rug is moved")
	check(tile(table) == Vector2i(4, 3) and int(table.turn) == 1, "the table stands on it as before, turned with it (%s, %s)" % [table.tile, table.turn])
	check(tile(pot) == Vector2i(3, 4) and tile(seedling) == tile(pot), "and the pot with its plant (%s, %s)" % [pot.tile, seedling.tile])
	check(tile(beside) == Vector2i.ZERO, "what stood next to it stays")
	await wait(0.5)
	for thing: Dictionary in [cloth, table, pot, seedling]:
		check(main.home.things[int(thing.uid)].transform.is_equal_approx(main.home.rest_of(thing)), "the %s is seen where it is" % thing.id)
	await tap_token("back")
	await wait(0.6)
	check(tile(cloth) == Vector2i(1, 1) and tile(table) == Vector2i(1, 1) and int(table.turn) == 0 and tile(pot) == Vector2i(2, 2) and tile(seedling) == Vector2i(2, 2), "all of it can be put back")
	var bench := put("bench", Vector2i(3, 3))
	await lift(cloth, ground(Vector2i(1, 2)))
	await carry_to(Vector2i(3, 3))
	await picture("only_the_rug")
	await let_go()
	check(tile(cloth) == Vector2i(3, 3) and tile(table) == Vector2i(1, 1) and tile(pot) == Vector2i(2, 2) and tile(bench) == Vector2i(3, 3), "without room for all of it only the rug goes")
	check(main.home.things[int(table.uid)].transform.is_equal_approx(main.home.rest_of(table)), "and the table is back on the ground")


func run() -> void:
	var fences := []
	for x in 4:
		fences.append(put("fence", Vector2i(1 + x, 2)))
	var alone := put("fence", Vector2i(1, 5))
	await lift(fences[1])
	check(main.hands.carrying.riders.is_empty(), "at first it is one piece")
	await wait(1.4)
	check(main.hands.carrying.riders.size() == 3, "held longer, the whole run comes (%d)" % main.hands.carrying.riders.size())
	await picture("run")
	await carry_to(Vector2i(2, 3))
	await let_go()
	check(fences.map(tile) == [Vector2i(1, 3), Vector2i(2, 3), Vector2i(3, 3), Vector2i(4, 3)], "and is set down whole (%s)" % [fences.map(tile)])
	check(tile(alone) == Vector2i(1, 5), "a piece apart stays")
	put("log_stool", Vector2i(3, 5))
	await lift(fences[1])
	await wait(1.4)
	check(Vector2i(2, 5) not in main.hands.carrying.fits and Vector2i(2, 4) in main.hands.carrying.fits, "it only goes where all of it fits")
	touch(Vector2(80, 300), true, 1)
	await process_frame
	touch(Vector2(80, 300), false, 1)
	await wait(0.3)
	var to: Vector2i = main.hands.carrying.tile
	await let_go()
	check(tile(fences[1]) == to and fences.all(func(f: Dictionary) -> bool: return int(f.turn) == 1 and tile(f).x == to.x), "turned, it runs the other way (%s)" % [fences.map(tile)])
	await lift(fences[1])
	await carry(main.hands.finger, main.hands.finger + Vector2(30, 30))
	await wait(1.5)
	check(main.hands.carrying.riders.is_empty(), "one that is carried off stays one")
	await let_go()
	for f: Dictionary in fences + [alone]:
		sim.state.home.items.erase(f)
	main.home.refresh()


func row() -> void:
	check(Patterns.knows(sim, "path"), "paths can be made")
	sim.state.bag.materials = {"driftwood": 0, "stone": 2, "fibre": 0}
	await pick_from_cloth("made", "path")
	await carry_to(Vector2i(1, 3))
	await let_go()
	var laid := func() -> int: return sim.state.home.items.size()
	check(laid.call() == 1, "the first piece is down")
	for i in 3:
		var had: int = laid.call()
		await until(func() -> bool: return main.arrange.lay.get("node") != null, "a pale one waits for piece %d" % (i + 2), 5.0)
		await wait(0.4)
		if main.arrange.lay.is_empty():
			return
		var next: Vector2i = main.arrange.lay.tile
		check(main.arrange._layer.visible, "a bead shows where, even behind somebody")
		if i > 0:
			await picture("row")
		await tap_at(ground(next))
		await wait(0.4)
		check(laid.call() == had + 1 and tile(sim.state.home.items[-1]) == next, "a touch lays it at %s" % next)
	var tiles: Array = sim.state.home.items.map(tile)
	check(tiles[2] - tiles[1] == tiles[1] - tiles[0] and tiles[3] - tiles[2] == tiles[1] - tiles[0], "all in one direction (%s)" % [tiles])
	check(sim.stored_count("path") == 2 and int(sim.state.bag.materials.stone) == 0, "more are made when the satchel has none")
	await wait(0.6)
	check(main.arrange.lay.get("node") != null, "it goes on")
	var far := Vector2i(5, 5) if main.walker.tile != Vector2i(5, 5) else Vector2i(4, 5)
	await bring(func() -> Vector2: return ground(far))
	await tap_at(ground(far))
	await wait(0.4)
	check(main.arrange.lay.is_empty() and laid.call() == 4, "a touch elsewhere ends it")
	await until(func() -> bool: return not main.chores.busy(), "they are all put together", 40.0)
	check(main.home.things.size() == 4, "and stand there")


func large() -> void:
	main._on_settings("text")
	main._on_settings("text")
	main.hud.close()
	sim.state.steps_seen.erase("tokens")
	sim.state.colours = Wardrobe.dyes().keys()
	var rug_ := put("rug", Vector2i(2, 2))
	await wait(0.5)
	await lift(rug_)
	await let_go()
	await until(func() -> bool: return not token("turn").is_empty(), "tokens with the largest text")
	await wait(0.4)
	check(main.arrange.tokens.size() == 4, "all four: %s" % [main.arrange.tokens.map(func(t: Dictionary) -> String: return t.kind)])
	well_placed("largest text")
	for t: Dictionary in main.arrange.tokens:
		var wide: float = main.arrange._bold.get_string_size(Arrange.SAYS[t.kind], HORIZONTAL_ALIGNMENT_LEFT, -1, Paper.pt(15)).x
		check(t.at.x - wide * 0.5 >= 2.0 and t.at.x + wide * 0.5 <= 388.0, "the words under %s are on the screen" % t.kind)
	await picture("largest")
	await tap_token("colour")
	await wait(0.6)
	well_placed("largest colours")
	await picture("largest_colours")
	main._on_settings("text")
	main.hud.close()


## A coloured thing is still coloured in the satchel, out of it and after closing the game.
func again() -> void:
	var rug_ := put("rug", Vector2i(2, 2))
	await lift(rug_)
	await let_go()
	await tap_token("colour")
	await tap_token("dab", "beach_glory")
	sim.put_away(rug_)
	main.home.refresh()
	await wait(0.3)
	check(main.arrange._out < 1.0, "nothing is left beside a thing that has gone")
	await pick_from_cloth("stored", "rug")
	await let_go()
	check(sim.state.home.items.size() == 1 and sim.state.home.items[0].skin == "beach_glory", "it comes out in its colour")
	main.save()
	var kept: Dictionary = main.save_file.read()
	check(kept.home.items[0].skin == "beach_glory" and kept.colours.has("beach_glory"), "and is saved")
