extends "res://tests/faults.gd"
## Faults once found in arranging the garden: moving a rug with what stands on it or a run of fence, laying several, putting
## back, making room in a full garden. Whatever is done, everything the player owns is still there afterwards.


## A quiet home some weeks in, holding only these: things as [id, across, along, turn], plants as [id, across, along, stage].
func garden(items := [], plants := [], stored := [], id := "") -> Dictionary:
	var now := GameClock.time()
	var s := Homes.new_home(sim.content)
	if id != "":
		s.save_id = id
	s.crab.merge({"name": "Biscuit", "arrived_utc": now - 4.0 * 3600.0, "leaves_utc": now + 20.0 * 3600.0, "rest_until_utc": now - 3600.0, "walks": 9}, true)
	s.merge({"created_utc": now - 20.0 * 86400.0, "last_seen_utc": now - 5.0}, true)
	s.visit = {"started_utc": now - 600.0, "number": 20, "creature_stepped": true, "wonder_rolled": true, "flowers_rolled": true}
	s.steps_seen = Homes.seen_all(sim.content) + ["tokens"]
	s.wardrobe.items = s.wardrobe.items.filter(func(g: Dictionary) -> bool: return g.at == "worn")
	s.bag.materials = {"driftwood": 40, "stone": 40, "fibre": 40}
	s.bag.stored_items = stored.map(func(one: String) -> Dictionary: return {"id": one, "from_place": "long_sand", "skin": null})
	s.home.items = []
	s.home.plants = []
	for i: Array in items:
		s.home.items.append({"id": i[0], "from_place": "long_sand", "skin": null, "uid": int(s.home.next_uid), "tile": [i[1], i[2]], "turn": i[3] if i.size() > 3 else 0, "placed_utc": now, "placed_at": "long_sand", "memory": null})
		s.home.next_uid = int(s.home.next_uid) + 1
	for p: Array in plants:
		s.home.plants.append({"uid": int(s.home.next_uid), "id": p[0], "tile": [p[1], p[2]], "planted_utc": now, "from_place": "long_sand", "stage": p[3],
			"stage_ready_utc": now + 90000.0, "cared_this_stage": true, "gift_ready_utc": null})
		s.home.next_uid = int(s.home.next_uid) + 1
	return s


## A point on the screen where a touch meets this very thing.
func spot(uid: int) -> Vector2:
	var at := func() -> Vector2: return on_screen(main.home.things[uid].global_position + Vector3(0, 0.15, 0))
	await bring(at)
	for r in 10:
		for i in 12:
			var p: Vector2 = at.call() + Vector2.from_angle(i * TAU / 12.0) * r * 7.0
			if in_view(p) and int(main.hands.thing_at(p).get("uid", -1)) == uid:
				return p
	check(false, "the %s can be touched" % sim.by_uid(uid).id)
	return at.call()


func lift(item: Dictionary) -> void:
	var at := await spot(int(item.uid))
	touch(at, true)
	await until(func() -> bool: return main.hands.busy(), "holding the %s lifts it" % item.id, 3.0)


func ground(tile: Vector2i) -> Vector2:
	return on_screen(main.home.global_transform * main.home.tile_middle(tile))


## Carries what is in the hand until it would land on a tile.
func carry_to(tile: Vector2i) -> void:
	for i in 10:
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


func turn_in_hand() -> void:
	touch(Vector2(80, 300), true, 1)
	await process_frame
	touch(Vector2(80, 300), false, 1)
	await wait(0.3)


func token(kind: String) -> Dictionary:
	for t: Dictionary in main.arrange.tokens:
		if main.arrange._out > 0.95 and t.kind == kind:
			return t
	return {}


func wait_for_token(kind: String) -> Vector2:
	await until(func() -> bool: return not token(kind).is_empty(), "there is a %s token" % kind, 6.0)
	await wait(0.4)
	return token(kind).get("at", Vector2(195, 5))


## Plants on every tile there is of these terraces but for some.
func plants_but(but := [], levels := ["terrace_1"]) -> Array:
	var out := []
	for level: String in levels:
		var r: Rect2i = Content.TERRACE_RECTS[level]
		for x in range(r.position.x, r.end.x):
			for y in range(r.position.y, r.end.y):
				if Vector2i(x, y) not in but:
					out.append(["taro", x, y, 1])
	return out


const EVERY := ["terrace_1", "terrace_2", "terrace_3"]


## The same home with all three terraces open, for a garden that is full to the last tile. One that is full opens the next.
func opened(s: Dictionary) -> Dictionary:
	s.home.terraces = EVERY.duplicate()
	return s


# --- Cases ------------------------------------------------------------------------------------------------------------


## With a hut in the hand over a full garden, a second finger turned it and from then on it could not be set down anywhere:
## nothing would make way for it any more, and it went back into the satchel with "there's no room".
func case_a_hut_turned_in_the_hand_can_still_be_set_down() -> void:
	await open_home(opened(garden([], plants_but([], EVERY), ["cottage"])))
	await pick_from_cloth("stored", "cottage")
	await carry(main.hands.finger, ground(Vector2i(2, 4)) + Vector2(0, 40))
	check(main.hands.carrying.tile != null, "there is somewhere for it")
	await turn_in_hand()
	check(main.hands.carrying.get("turn") == 1, "it is turned")
	check(main.hands.carrying.tile != null, "and there still is")
	await let_go()
	check(not thing("cottage").is_empty(), "it stands in the garden")


## A touch on "one more" beside something large pushed other things aside, or into the satchel, with free ground near by.
func case_one_more_of_something_large_goes_on_free_ground() -> void:
	var around := []
	for x in 3:
		around.append(["taro", x, 3, 1])
	for y in 3:
		around.append(["taro", 3, y, 1])
	var s := garden([["hut", 0, 0]], around)
	s.home.terraces = ["terrace_1", "terrace_2"]
	await open_home(s)
	await lift(thing("hut"))
	await let_go()
	await wait_for_token("stow")
	main.arrange._act({"kind": "another", "faint": false, "do": Callable()})  # It has no button of its own any more. Whatever makes one beside it goes this way.
	await wait(1.0)
	check(sim.state.home.items.size() == 2, "there is one more")
	var stood: Array = sim.state.home.plants.map(func(p: Dictionary) -> Vector2i: return Sim.tile_of(p))
	check(stood == around.map(func(p: Array) -> Vector2i: return Vector2i(p[1], p[2])), "and everything else is where it was (%s)" % [stood])


## In a full garden a bench set down where another stood put that one into the satchel, and then took it straight out again.
## The one in the hand was the one that stayed in the satchel.
func case_the_one_in_the_hand_is_the_one_set_down() -> void:
	var s := opened(garden([["bench", 2, 2]], plants_but([Vector2i(2, 2), Vector2i(3, 2)], EVERY), ["bench"]))
	s.bag.stored_items[0].skin = "pigface"
	await open_home(s)
	await pick_from_cloth("stored", "bench")
	await carry_to(Vector2i(2, 2))
	await let_go()
	check(thing("bench").get("skin") == "pigface", "the bench that was in the hand stands there")
	check(sim.stored_count("bench") == 1 and sim.next_stored("bench").skin == null, "and the other is in the satchel")


## What stood in the way of a hut and only hopped aside was emptied as if it had been put away: flowers went from their
## stand, and a kite came down.
func case_a_stand_that_hops_aside_keeps_its_flowers() -> void:
	var s := garden([["flower_stand", 2, 3], ["kite", 3, 3]], [], ["hut"])
	s.home.items[0].look = {"flowers": ["pigface", "", "", "", ""]}
	s.home.items[1].look = {"up": true}
	await open_home(s)
	await pick_from_cloth("stored", "hut")
	await carry_to(Vector2i(1, 2))
	await let_go()
	var stand := thing("flower_stand")
	check(Sim.tile_of(stand) != Vector2i(2, 3), "the stand has made way")
	check(stand.get("look") != null and stand.look.get("flowers", [""])[0] == "pigface", "with its flowers in it")
	check(thing("kite").get("look") != null and thing("kite").look.get("up", false), "and the kite is still up")


## What made way for a hut was shaken by its landing, which stopped it short: it hung in the air for up to a second, and
## then was suddenly somewhere else.
func case_what_makes_way_gets_there() -> void:
	await open_home(garden([["bench", 2, 3], ["lantern", 2, 2]], [["taro", 3, 4, 1]], ["hut"]))
	await pick_from_cloth("stored", "hut")
	await carry_to(Vector2i(1, 2))
	touch(main.hands.finger, false)
	var still := {}
	for i in 30:
		await wait(0.05)
		for one: Dictionary in sim.state.home.items + sim.state.home.plants:
			var at: Vector3 = main.home.things[int(one.uid)].position
			var hangs: bool = still.get(one.uid) == at and at.distance_to(main.home.rest_of(one).origin) > 0.02
			check(not hangs or i < 5, "the %s doesn't hang in the air at %s" % [one.id, at])
			still[one.uid] = at
	for one: Dictionary in sim.state.home.items + sim.state.home.plants:
		var gap: float = main.home.things[int(one.uid)].position.distance_to(main.home.rest_of(one).origin)
		check(gap < 0.02, "the %s is seen where it stands (%.2f off)" % [one.id, gap])


## A touch on something as it hopped aside held it where it was in the air.
func case_a_touch_does_not_stop_a_hop() -> void:
	await open_home(garden([["bench", 2, 3], ["lantern", 2, 2]], [["taro", 3, 4, 1]], ["hut"]))
	await pick_from_cloth("stored", "hut")
	await carry_to(Vector2i(1, 2))
	touch(main.hands.finger, false)
	await process_frame
	await process_frame
	for one: Dictionary in sim.state.home.items.slice(0, 2):
		main.hands._squash(int(one.uid), 0.07, 0.09)
	await wait(2.0)
	for one: Dictionary in sim.state.home.items + sim.state.home.plants:
		var gap: float = main.home.things[int(one.uid)].position.distance_to(main.home.rest_of(one).origin)
		check(gap < 0.02, "the %s is seen where it stands (%.2f off)" % [one.id, gap])


## A call came in while a finger was on one of the tokens. They stayed there for good, and the next touches did something
## else, because the game still took the first finger to be down.
func case_a_token_under_a_finger_when_the_phone_is_put_away() -> void:
	await open_home(garden([["table", 2, 3]]))
	await lift(thing("table"))
	await let_go()
	var at := await wait_for_token("turn")
	touch(at, true)
	await process_frame
	check(not main.arrange._held.is_empty(), "the finger is on a token")
	await put_away()
	check(main.arrange._held.is_empty(), "it is not any more")
	await wait(10.0)
	check(main.arrange._out > 0.9, "opened by a hold, the tokens are still there")
	await lift(thing("table"))
	await let_go()
	var turn := int(thing("table").turn)
	touch(await wait_for_token("turn"), true, 1)
	await process_frame
	touch(token("turn").get("at", Vector2.ZERO), false, 1)
	await wait(0.4)
	check(int(thing("table").turn) == (turn + 1) % 4, "and a touch on one turns the table")


## Something was set down, and another home opened straight after. Whatever had the same number there was taken for the
## thing just set down: tokens lay beside it, and a touch turned it.
func case_nothing_is_still_in_mind_in_another_home() -> void:
	await open_home(garden([["table", 2, 3]]))
	await lift(thing("table"))
	await let_go()
	await wait_for_token("turn")
	var uid := int(thing("table").uid)
	await open_home(garden([["log_stool", 2, 3]], [], [], "another"), true)
	check(int(thing("log_stool").uid) == uid, "something has the same number here")
	check(main.hands.warm_thing().is_empty() and main.arrange.tokens.is_empty() or main.arrange._out == 0.0, "nothing lies beside it")


## Deck chairs were taken for decking, which is laid in rows: after one was set down a pale one waited beside it, and one
## held a little longer brought every other chair with it.
func case_deck_chairs_are_not_laid_in_rows() -> void:
	await open_home(garden([["deck_chair", 2, 3], ["deck_chair", 3, 3], ["deck", 1, 1], ["deck", 2, 1]]))
	await lift(thing("deck_chair"))
	await wait(1.4)
	check(main.hands.carrying.riders.is_empty(), "one chair comes alone")
	await let_go()
	await lift(thing("deck"))
	await wait(1.4)
	check(main.hands.carrying.riders.size() == 1, "a deck comes whole")
	await let_go()


## A hut that stood on a deck came along when the whole deck was lifted, with somebody still in it. Its lit window stayed
## behind in the air, and they were asked how long to stay with the hut in the hand.
func case_whoever_is_in_a_hut_comes_out_when_its_deck_is_lifted() -> void:
	var decks := []
	for x in 5:
		for y in 4:
			decks.append(["deck", x, y])
	await open_home(garden(decks + [["hut", 0, 0]]))
	use_up_the_rooms()
	await tap_at(on_screen(main.home.things[int(thing("hut").uid)].global_position + Vector3(0, 0.8, 0)))
	await until(func() -> bool: return main.stories.inside >= 0, "they go in")
	var at := ground(Vector2i(4, 2))
	check(main.hands.thing_at(at).get("id") == "deck", "the deck can be touched")
	touch(at, true)
	await until(func() -> bool: return main.hands.busy() and main.hands.carrying.riders.size() == 20, "the whole deck comes up, and the hut", 4.0)
	await wait(0.1)
	check(main.person.visible and main.stories.inside < 0 and not is_instance_valid(main.stories._pane), "they are outside, and so is no window")
	await wait(2.2)
	check(not main.hud.is_open(), "nothing is asked with the hut in the hand")
	touch(at, false)
	await wait(0.5)


## A home where a small crab is about to move into a new shell.
func about_to_move(stored := [], plants := []) -> void:
	await open_home(garden([["shell_smooth", 3, 3]], plants, stored))
	sim.crabs.data.mine = [{"uid": 1, "kind": "bell", "glaze": 0, "name": "", "met_utc": 1.0, "met_at": "long_sand", "age": "little", "shell": "", "shared": 90,
		"last_day": "", "extra_day": "", "out": true, "ready_utc": main.clock.now(), "for_uid": int(thing("shell_smooth").uid)}]
	sim.crabs.data.next_uid = 2


## A hut out of the satchel, set down on the shell a small crab was lining up for, put that shell away. The crab never
## moved in, and nothing at home could be touched again.
func case_a_hut_does_not_land_on_a_shell_that_is_being_moved_into() -> void:
	await about_to_move(["hut"], plants_but([Vector2i(3, 3)]))
	await until(func() -> bool: return main.crabs.busy(), "somebody starts to move house", 20.0)
	touch(main.hud.satchel.get_global_rect().get_center(), true)
	touch(main.hud.satchel.get_global_rect().get_center(), false)
	await wait(0.4)
	var cloth: Cloth = main.hud.cloth
	var i: int = cloth.things.find_custom(func(t: Dictionary) -> bool: return t.id == "hut")
	if cloth.open and i >= 0:
		var at := cloth.middle_of(i)
		touch(at, true)
		await process_frame
		slide_to(at - Vector2(0, 60), at)
		await process_frame
		for k in 30:  # The view is on its way in to the crabs meanwhile.
			var hangs: Vector3 = main.hands._point_over_ground(main.hands.finger - Vector2(0, Hands.ABOVE))
			var next: Vector2 = main.hands.finger + 0.5 * (ground(Vector2i(3, 3)) - on_screen(main.home.global_transform * hangs))
			slide_to(next, main.hands.finger)
			await process_frame
			if main.hands.carrying.get("tile", Vector2i(9, 9)) in [Vector2i(1, 1), Vector2i(1, 2), Vector2i(2, 1), Vector2i(2, 2)]:
				break
		touch(main.hands.finger, false)
	await until(func() -> bool: return not main.crabs.busy(), "the move comes to an end", 15.0)
	check(sim.crabs.mine()[0].age == "grown", "the crab has its new shell")


## Something moved just before could be put back while the crabs lined up for it: they went into a shell that was not there.
func case_nothing_is_put_back_while_a_crab_moves_house() -> void:
	await about_to_move()
	sim.crabs.data.mine[0].ready_utc = main.clock.now() + 9000.0
	await lift(thing("shell_smooth"))
	await carry_to(Vector2i(1, 4))
	await let_go()
	await wait_for_token("back")
	sim.crabs.data.mine[0].ready_utc = main.clock.now()
	await until(func() -> bool: return main.crabs.busy(), "somebody starts to move house", 20.0)
	var one := main.arrange.tokens.filter(func(t: Dictionary) -> bool: return t.kind == "back") as Array
	if not one.is_empty():
		await tap_at(one[0].at)
	check(thing("shell_smooth").is_empty() or Sim.tile_of(thing("shell_smooth")) == Vector2i(1, 4), "the shell stays where it is")
	await until(func() -> bool: return not main.crabs.busy(), "the move comes to an end", 15.0)
	check(sim.crabs.mine()[0].age == "grown", "the crab has its new shell")


## Not a fault, but the most there is to go wrong at once: pots, plants and a bench on a deck, all of it turned and put back.
func case_a_whole_deck_turned_and_put_back() -> void:
	var decks := []
	for x in 3:
		for y in 2:
			decks.append(["deck", x + 1, y + 1])
	await open_home(garden(decks + [["trough", 1, 1], ["bench", 1, 2], ["pot", 3, 2]], [["taro", 1, 1, 1], ["pigface", 3, 1, 1], ["taro", 3, 2, 0]]))
	var stood := func() -> Array: return (sim.state.home.items + sim.state.home.plants).map(func(t: Dictionary) -> Array: return [t.uid, Sim.tile_of(t), int(t.get("turn", 0))])
	var before: Array = stood.call()
	var on: Dictionary = sim.state.home.items[0]
	main.hands.finger = ground(Vector2i(1, 1))
	main.hands.lift({"id": on.id, "how": "move", "thing": on, "plant": false, "turn": 0, "uid": int(on.uid)}, main.home.things[int(on.uid)])
	await wait(1.4)
	check(main.hands.carrying.riders.size() == 11, "everything comes along (%d)" % main.hands.carrying.riders.size())
	main.hands.turn_in_hand()
	await wait(0.5)
	main.hands.finger = ground(Vector2i(4, 2)) + Vector2(0, 74)
	await wait(0.5)
	check(main.hands.carrying.whole.has(main.hands.carrying.tile), "there is room for all of it")
	main.hands.let_go()
	await wait(0.8)
	check(stood.call() != before and odd().is_empty(), "it all stands somewhere else")
	for one: Dictionary in sim.state.home.plants:
		check(sim.content.is_planter(sim.item_at(Sim.tile_of(one)).get("id", "")), "the %s is still in its pot" % one.id)
	await tap_at(await wait_for_token("back"))
	await wait(0.8)
	check(stood.call() == before, "and can be put back as it was")


# --- At random --------------------------------------------------------------------------------------------------------


## Not a fault: in a full garden there is no spare place to shuffle things through, so what is let go on another changes
## places with it. That one hops over beforehand, and only when the hand stops there.
func case_two_plants_change_places() -> void:
	await open_home(garden([["pot", 2, 2]], [["taro", 2, 2, 3], ["pigface", 4, 2, 1], ["sea_daisy", 3, 2, 2]]))
	var taro: Dictionary = sim.state.home.plants[0]
	var pigface: Dictionary = sim.state.home.plants[1]
	var was: Array = sim.state.home.plants.duplicate(true)
	await lift(pigface)
	await carry_to(Vector2i(2, 2))
	await wait(0.6)
	var node: Node3D = main.home.things[int(taro.uid)]
	var there: Vector3 = main.home.tile_middle(Vector2i(4, 2))
	check(Vector2(node.position.x - there.x, node.position.z - there.z).length() < 0.2, "the taro shows where it will be: %s" % (node.position - there))
	check(Sim.tile_of(taro) == Vector2i(2, 2), "and nothing has changed yet")
	await carry_to(Vector2i(1, 4))
	await wait(0.6)
	check(Vector2(node.position.x - main.home.tile_middle(Vector2i(2, 2)).x, node.position.z - main.home.tile_middle(Vector2i(2, 2)).z).length() < 0.2, "carried on, it is back in its pot")
	await carry_to(Vector2i(2, 2))
	await wait(0.4)
	await let_go()
	await wait(0.6)
	check(Sim.tile_of(taro) == Vector2i(4, 2) and Sim.tile_of(pigface) == Vector2i(2, 2), "let go, they have changed places: %s %s" % [taro.tile, pigface.tile])
	check(node.position.distance_to(main.home.rest_of(taro).origin) < 0.02, "each where it grows now")
	for i in 3:
		var now: Dictionary = sim.state.home.plants[i].duplicate(true)
		now.tile = was[i].tile
		check(now == was[i], "and nothing else about the %s is different" % now.id)
	await tap_at(await wait_for_token("back"))
	await wait(0.8)
	check(sim.state.home.plants == was, "Undo puts both back")


func case_things_of_one_size_change_places() -> void:
	await open_home(garden([["log_stool", 1, 2], ["pot", 4, 2], ["bench", 1, 4], ["dining_table", 4, 4, 0]], [["taro", 4, 2, 2]]))
	var things: Array = sim.state.home.items
	var was: Array = things.duplicate(true)
	var taro: Dictionary = sim.state.home.plants[0]
	await lift(things[0])
	check(not main.hands.carrying.swaps.has(Vector2i(1, 4)), "a stool doesn't change places with a bench")
	await carry_to(Vector2i(4, 2))
	await wait(0.4)
	await let_go()
	check(Sim.tile_of(things[0]) == Vector2i(4, 2) and Sim.tile_of(things[1]) == Vector2i(1, 2) and Sim.tile_of(taro) == Vector2i(1, 2), "the stool and the pot have, with what grows in it")
	await tap_at(await wait_for_token("back"))
	await wait(0.8)
	check(things == was and Sim.tile_of(taro) == Vector2i(4, 2), "Undo puts it all back")
	await lift(taro)
	check(main.hands.carrying.swaps.is_empty(), "a plant changes places with plants alone")
	await let_go()
	main.arrange.clear()  # Held and let go, it has its buttons, which lie over the bench.
	main.hands.unpress()
	await wait(0.5)
	await lift(things[2])
	await carry_to(Vector2i(4, 4))
	await wait(0.4)
	await let_go()
	check(Sim.tile_of(things[2]) == Vector2i(4, 4) and Sim.tile_of(things[3]) == Vector2i(1, 4), "and the bench with the table, which are both two long")


## Everything there is, wherever it is: how many of each thing and plant, and what small things there are.
func owned(of: Sim) -> Dictionary:
	var out := {}
	var add := func(id: String, n: int) -> void: out[id] = int(out.get(id, 0)) + n
	var bag: Dictionary = of.state.bag
	for item: Dictionary in of.state.home.items + bag.stored_items:
		if item.id == Land.LAWN:  # Boards and the grass that was laid over them.
			add.call("%s in <null>" % Land.SEED, 1)
		add.call("%s in %s" % [Land.BOARDS if item.id == Land.LAWN else Hanging.of(item.id), item.get("skin")], 1)
		for id: String in Shelf.shows(item):
			add.call("keepsake " + id, 1)
		if item.get("holds") is Dictionary:
			add.call("%s %s" % [item.holds.kind, item.holds.id], 1)
		var look: Dictionary = item.look if item.get("look") is Dictionary else {}
		for id: String in look.get("flowers", []):
			if id != "":
				add.call("gift " + id, 1)
	for plant: Dictionary in of.state.home.plants + bag.potted:
		add.call("plant %s %s" % [plant.id, plant.stage], 1)
	for id: String in bag.keepsakes:
		add.call("keepsake " + id, 1)
	for id: String in bag.gifts:
		add.call("gift " + id, int(bag.gifts[id]))
	for id: String in bag.seeds:
		add.call("seed " + id, int(bag.seeds[id]))
	return out


## What stands where it can't, in words.
func crossed(of: Sim) -> String:
	var on := {}
	for item: Dictionary in of.state.home.items:
		var level := of.terrace_of(Sim.tile_of(item))
		if of.content.layer_of(item.id) in [Content.RIM, Content.WALL]:
			continue
		for cell: Vector2i in Groups.cells(of, item):
			if level == "" or of.terrace_of(cell) != level or on.has([cell, of.content.layer_of(item.id)]):
				return "the %s at %s" % [item.id, item.tile]
			on[[cell, of.content.layer_of(item.id)]] = item.id
	for plant: Dictionary in of.state.home.plants:
		var at := Sim.tile_of(plant)
		var pot: String = on.get([at, Content.SOLID], "")
		var place := [at, "plant", int(plant.get("spot", 0))]  # Two to a square in a garden bed.
		if of.terrace_of(at) == "" or on.has(place) or plant.has("spot") != GardenBed.is_one(of.content, pot) or (not of.content.is_planter(pot) if pot != "" else on.has([at, Content.GROUND])):
			return "the %s at %s" % [plant.id, at]
		on[place] = true
	return ""


## What letting go does to a thing that was lifted, as in play/hands.gd. Returns where everything was, to be put back.
func moved(of: Sim, item: Dictionary, tile: Vector2i, turn: int, whole_run: bool) -> Array:
	if Groundwork.is_surface(item.id):  # That is drawn, and never in the hand.
		return []
	var crew: Array = Groups.run_of(of, item) if whole_run else [item]
	for things: Array in [crew + Groups.standing_on(of, crew), crew]:
		var moves := things.map(func(t: Dictionary) -> Dictionary: return Groups.along(of, item, t, tile, turn))
		if Groups.fits(of, Groups.in_the_way(of, things), moves):
			var before := things.map(func(t: Dictionary) -> Dictionary: return {"thing": t, "tile": Sim.tile_of(t), "turn": int(t.turn)})
			Groups.move(of, moves)
			return before
	return []


## Thousands of moves by the rules alone: nothing is ever lost, doubled, or stands in anything else.
func case_nothing_is_lost_however_it_is_moved() -> void:
	var luck := RandomNumberGenerator.new()
	for number in int(OS.get_environment("HOMES")) if OS.has_environment("HOMES") else 6:
		luck.seed = number + 1
		var of := Sim.new(sim.content, number)
		of.state = Homes.full(sim.content, number + 1)
		var now: float = of.state.last_seen_utc
		var stored: Array = of.state.bag.stored_items
		for id: String in ["path", "path", "path", "path", "fence", "fence", "fence", "mosaic", "mosaic", "pot", "pot", "trough", "rug", "bench"]:
			stored.append({"id": id, "from_place": "long_sand", "skin": [null, "pigface"][luck.randi() % 2]})
		var had := owned(of)
		var before := []
		var kinds := {}
		for i in 900:
			var level: Rect2i = Content.TERRACE_RECTS.values()[luck.randi() % 3]
			var tile := level.position + Vector2i(luck.randi() % level.size.x, luck.randi() % level.size.y)
			var turn := luck.randi() % 4
			var items: Array = of.state.home.items.filter(func(it: Dictionary) -> bool: return not Groundwork.is_drawn(it))  # No hand lifts what is drawn.
			var item: Dictionary = items[luck.randi() % items.size()] if not items.is_empty() else {}
			var plants: Array = of.state.home.plants
			var what := ""
			var n := luck.randf()
			if n < 0.35 and not item.is_empty():
				var was := moved(of, item, tile, turn, luck.randf() < 0.4 and Groups.joins(of.content, item.id))
				before = was if not was.is_empty() else before
				what = "move %s %d" % [item.id, was.size()] if not was.is_empty() else ""
			elif n < 0.45 and not before.is_empty():
				if before.all(func(m: Dictionary) -> bool: return not of.by_uid(int(m.thing.uid)).is_empty()) and Groups.fits(of, Groups.in_the_way(of, before.map(func(m: Dictionary) -> Dictionary: return m.thing)), before):
					Groups.move(of, before)
					what = "back %d" % before.size()
				before = []
			elif n < 0.52 and not item.is_empty() and item.id not in [Friends.PARCEL, Bond.SHELL] and not Sites.is_site(item.id):
				what = "away %s" % item.id
				of.put_away(item)
			elif n < 0.60 and not plants.is_empty():
				what = "lift"
				MakeSpace.lift_out(of, plants[luck.randi() % plants.size()], now)
			elif n < 0.70 and not of.state.bag.potted.is_empty():
				MakeSpace.set_down(of, of.state.bag.potted[luck.randi() % of.state.bag.potted.size()].id, tile, now)
			elif n < 0.76 and not plants.is_empty():
				of.move_thing(plants[luck.randi() % plants.size()], tile, 0)
			elif n < 0.80 and not item.is_empty():
				of.move_thing(item, Sim.tile_of(item), turn)
			elif not stored.is_empty():
				var next: Dictionary = of.pick_stored(Sim.look_key(stored[luck.randi() % stored.size()]))
				var id: String = next.id
				if not of.can_place(id, tile, turn) and MakeSpace.would_fit(of, id, tile, turn):
					MakeSpace.clear(of, id, tile, turn, now)
					check(of.can_place(id, tile, turn), "there is room for the %s now" % id)
					what = "aside %s" % id
				if of.can_place(id, tile, turn):
					var skin: Variant = next.get("skin")
					var item_now := of.place_stored(id, tile, turn, now)
					check(item_now.get("skin") == skin, "the %s that was asked for comes out" % id)
			kinds[what.get_slice(" ", 0)] = int(kinds.get(what.get_slice(" ", 0), 0)) + 1
			var wrong := crossed(of)
			if owned(of) != had or wrong != "":
				check(false, "home %d, move %d, %s: %s; %s" % [number, i, what, wrong, differences(had, owned(of))])
				break
		if OS.has_environment("LOG"):
			print(kinds)


func differences(had: Dictionary, now: Dictionary) -> String:
	var out := PackedStringArray()
	for id: String in had.keys() + now.keys():
		if had.get(id, 0) != now.get(id, 0):
			out.append("%s was %d and is %d" % [id, had.get(id, 0), now.get(id, 0)])
	return ", ".join(out)


## Wood, stone and grass, loose and in whatever was made of it, and how many there are of everything that isn't made.
func worth() -> Dictionary:
	var out := {}
	for m: String in sim.state.bag.materials:
		out[m] = float(sim.state.bag.materials[m])
	for item: Dictionary in sim.state.home.items + sim.state.bag.stored_items:
		var about: Dictionary = sim.content.objects[item.id]
		for part: String in [Land.BOARDS, Land.SEED] if item.id == Land.LAWN else [item.id]:
			for m: String in sim.content.objects[part].cost:
				out[m] += float(sim.content.objects[part].cost[m]) / float(sim.content.objects[part].get("gives", 1))
		for m: String in item.get("given", {}):
			out[m] += float(item.given[m])
		if about.cost.is_empty() and not Sites.is_site(item.id) and item.id != Bond.SHELL and item.id != Land.LAWN:
			out[item.id] = int(out.get(item.id, 0)) + 1
	for plant: Dictionary in sim.state.home.plants + sim.state.bag.potted:
		out["plant " + plant.id] = int(out.get("plant " + plant.id, 0)) + 1
	for id: String in sim.state.bag.seeds:  # Sown, it is a plant.
		out["plant " + id] = int(out.get("plant " + id, 0)) + int(sim.state.bag.seeds[id])
	for m: String in out:
		out[m] = snappedf(out[m], 0.01)
	return out


## Whatever fingers do in the garden, once it is quiet everything is still there, and is seen where it is.
func case_nothing_is_lost_whatever_fingers_do() -> void:
	var luck := RandomNumberGenerator.new()
	var log_it := OS.has_environment("LOG")
	var first := int(OS.get_environment("FIRST"))
	for number in range(first, first + (int(OS.get_environment("HOMES")) if OS.has_environment("HOMES") else 2)):
		luck.seed = number + 1 + int(OS.get_environment("SEED"))
		await open_home(crowded(luck, number))
		var had := worth()
		var before := failures.size()
		var did := PackedStringArray()
		for i in 60:
			did.append(await at_random(luck))
			if log_it:
				print(number, " ", i, " ", did[-1])
			await wait([0.02, 0.1, 0.5, 1.5][luck.randi() % 4])
			if main.hands.busy():
				continue
			var wrong := odd()
			for one: Dictionary in sim.state.home.items + sim.state.home.plants if wrong.is_empty() and i % 4 == 3 else []:
				if one == sim.state.home.items[0]:
					await wait(1.2)
				var node: Node3D = main.home.things.get(int(one.uid))
				if node and not node.position.is_equal_approx(main.home.rest_of(one).origin):
					wrong.append("the %s is seen at %s and not at %s" % [one.id, node.position, main.home.rest_of(one).origin])
			if worth() != had:
				wrong.append(differences(had, worth()))
			if not wrong.is_empty() or failures.size() > before:
				check(false, "home %d after %s: %s" % [number, "; ".join(did.slice(-6)), "; ".join(wrong)])
				break


func crowded(luck: RandomNumberGenerator, number: int) -> Dictionary:
	if number % 3 == 2:
		var full := Homes.full(sim.content, luck.seed)
		full.home.plants.map(func(p: Dictionary) -> void: p.gift_ready_utc = GameClock.time() + 90000.0)
		full.home.items = full.home.items.filter(func(i: Dictionary) -> bool: return i.id not in ["bird_bath", "scarecrow", "beehive"])  # What flies to them has tests of its own.
		full.last_seen_utc = GameClock.time() - 5.0
		full.crab.leaves_utc = GameClock.time() + 80000.0
		return full
	var things := [["rug", 1, 1], ["table", 1, 1], ["pot", 2, 2], ["fence", 0, 4], ["fence", 1, 4], ["fence", 2, 4], ["path", 4, 0], ["path", 4, 1], ["path", 4, 2], ["lantern", 4, 1], ["bench", 3, 5], ["trough", 0, 0]]
	var growing := [["taro", 2, 2, 1], ["taro", 1, 0, 1], ["pigface", 5, 5, 1]]
	if number % 3 == 1:
		growing.append_array(plants_but([Vector2i(5, 5)] + things.map(func(t: Array) -> Vector2i: return Vector2i(t[1], t[2])) + [Vector2i(1, 0), Vector2i(2, 0), Vector2i(1, 2), Vector2i(2, 1), Vector2i(4, 5)]).filter(func(_p: Array) -> bool: return luck.randf() < 0.8))
	var s := garden(things, growing.filter(func(p: Array) -> bool: return p.size() == 4), ["bench", "bench", "hut", "fence", "gate", "mosaic", "arbour"])
	s.bag.stored_items[0].skin = "pigface"
	s.colours = ["pigface"]
	s.bag.seeds = {"taro": 3, "pigface": 2}
	s.home.terraces = ["terrace_1"] if number % 2 else ["terrace_1", "terrace_2"]
	return s


func somewhere(luck: RandomNumberGenerator) -> Vector2:
	return Vector2(luck.randf_range(50, 340), luck.randf_range(200, 780))


## One thing a hand might do while arranging. Returns what it was.
func at_random(luck: RandomNumberGenerator) -> String:
	var hands: Hands = main.hands
	if hands.busy():
		var held: String = hands.carrying.id
		var n := luck.randf()
		if n < 0.25:
			await turn_in_hand()
			return "turn %s in the hand" % held
		if n < 0.45:
			await carry(hands.finger, somewhere(luck))
			return "carry %s" % held
		if n < 0.55:
			await carry(hands.finger, main.hud.satchel.get_global_rect().get_center())
			touch(hands.finger, false)
			return "put %s in the satchel" % held
		if n < 0.60:
			await put_away()
			return "phone away with %s" % held
		if n < 0.63:
			await close_and_open()
			return "closed with %s" % held
		touch(hands.finger, false)
		return "let go of %s" % held
	if main.hud.is_open():
		main.hud.close()
	if main.hud.cloth.open:
		await tap_at(Vector2(195, 250))
		return "close the cloth"
	var n := luck.randf()
	var tokens: Array = main.arrange.tokens.filter(func(t: Dictionary) -> bool: return main.arrange._out > 0.9 and t.at != Vector2.INF)
	if n < 0.35 and not tokens.is_empty():
		var one: Dictionary = tokens[luck.randi() % tokens.size()]
		var what := "token %s %s" % [one.kind, one.id]
		if luck.randf() < 0.2:
			touch(one.at, true)
			await process_frame
			await carry(one.at, somewhere(luck))
			if not hands.busy():
				touch(Vector2(195, 5), false)
			return "pull " + what
		await tap_at(one.at)
		return what
	if n < 0.6 and main.arrange._shows_next() and Rect2(0, 0, 390, 844).has_point(ground(main.arrange.lay.tile)):  # It may be past the edge of the screen.
		await tap_at(ground(main.arrange.lay.tile))
		return "lay the next"
	if n < 0.70:
		main.satchel.fill()
		var there: Array = main.hud.cloth.things.filter(func(t: Dictionary) -> bool: return t.kind in ["stored", "made", "seed", "potted"])
		var joined := there.filter(func(t: Dictionary) -> bool: return t.kind != "made" or Groups.joins(sim.content, t.id))
		if not joined.is_empty() and luck.randf() < 0.7:
			there = joined
		if not there.is_empty():
			var one: Dictionary = there[luck.randi() % there.size()]
			await pick_from_cloth(one.kind, one.id)
			return "take out %s %s" % [one.kind, one.id]
	var at := Vector2(-1, -1)
	var item := {}
	for i in 30:
		at = somewhere(luck)
		item = hands.thing_at(at)
		if not item.is_empty() and (i > 15 or Groups.joins(sim.content, item.id) or sim.content.is_ground(item.id)):
			break
	if item.is_empty():
		main.view.recentre()
		return "nothing there"
	if n < 0.82 and item.id in ["table", "fence", "path", "rug", "bench", "pot"]:
		await tap_at(at)
		return "tap %s" % item.id
	touch(at, true)
	await wait(0.4)
	if luck.randf() < 0.4 and hands.busy():
		await wait(1.0)
	if not hands.busy():
		touch(at, false)
		await wait(0.2)
		await until(func() -> bool: return not main.walker.is_walking(), "they get there")
		await hear_out()  # It was for an animal that stood in front. They walk over to it, and it has something to say.
		return "hold %s in vain" % item.id
	var more: int = hands.carrying.get("riders", []).size()
	if luck.randf() < 0.8:
		await carry(at, somewhere(luck))
	return "lift %s and %d more" % [item.id, more]
