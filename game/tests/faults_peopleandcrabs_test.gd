extends "res://tests/faults.gd"
## Faults once found in the people and crabs who move, talk and wait while the player does something else.
##   scripts/test.py faults_peopleandcrabs


## Three months in, but with an open garden.
func roomy(place := "long_sand", edit := Callable()) -> void:
	var s := Homes.full(Content.new())
	var now := GameClock.time()
	s.crab.merge({"place": place, "next_place": main.content.neighbours(place)[0], "arrived_utc": now - 2.0 * Homes.HOUR, "rest_until_utc": now - Homes.HOUR, "leaves_utc": now + 20.0 * Homes.HOUR}, true)
	s.home.items = []
	s.home.plants = []
	s.last_seen_utc = now - 60.0
	if edit.is_valid():
		edit.call(s)
	await open_home(s)
	main.hud.close()


func place(id: String, tile: Vector2i, turn := 0) -> Dictionary:
	sim.state.bag.stored_items.append({"id": id, "from_place": "long_sand", "skin": null})
	var item: Dictionary = sim.place_stored(id, tile, turn, main.clock.now())
	check(not item.is_empty(), "there is room for the %s" % id)
	main.home.refresh()
	return item


## Holds a thing until it is in the hand, and returns where the finger is.
func lift(uid: int) -> Vector2:
	var at := on_screen(main.home.things[uid].global_position + Vector3(0, 0.25, 0))
	touch(at, true)
	await until(func() -> bool: return main.hands.busy(), "it is lifted", 3.0)
	return at


func touch_person(who: String) -> void:
	var at := func() -> Vector2: return on_screen(main.shore.people[who].global_position + Vector3(0, 0.8, 0))
	await bring(at)
	await tap_at(at.call())


## Reads to the end, or until this answer can be given.
func read(option := "") -> void:
	for i in 30:
		if option != "" and button(option):
			await press(option)
			return
		if not main.hud.is_open():
			break
		await tap_at(Vector2(195, 300))
		await wait(0.3)
	check(option == "", "\"%s\" is offered" % option)


## On this beach, with somebody who has just been told there is room for them and has walked over to the crab.
func with_passenger(who: String, place_: String) -> void:
	await home_at(place_, func(s: Dictionary) -> void:
		for p: String in ["nell", who]:
			s.people[p] = {"talks": 5}
		s.folk = {"about": {place_: [who]}, "visit": s.visit.number})
	await down()
	await wait(1.0)
	main.islanders._come_aboard(who, "r_" + {"baker": "hetty", "choir_low": "low"}[who])
	await read()


# --- Whoever comes along ----------------------------------------------------------------------------------------------


## Whoever had walked over to the crab to come along was still thought to stand where they were met. A touch on them sent
## the player away across the beach, to talk to nobody.
func case_somebody_waiting_by_the_crab_is_talked_to_there() -> void:
	Story.switch(false)  # With it she has other things to say on the way.
	await with_passenger("baker", "grass_shoulder")
	await until(func() -> bool: return main.islanders._along != null and not main.islanders._along.is_walking(), "Hetty walks over")
	var hetty: Node3D = main.shore.people.baker
	main.walker.enter(main.shore.spot("entry") + Vector2i(-2, -2), main.shore.at, main.shore.can_walk)
	main.view.recentre()
	await wait(1.0)
	await touch_person("baker")
	await until(func() -> bool: return main.hud.is_open(), "she answers")
	check(main.person.position.distance_to(hetty.position) < 2.2, "the player stands beside her, and not %.1f m off" % main.person.position.distance_to(hetty.position))
	check(not main.shore.can_walk(Shore.tile_under(hetty.position.x, hetty.position.z)), "and nobody walks through her")


## Finding something on that beach, or answering somebody, puts out everyone who is there anew. Whoever was waiting by the
## crab was gone from one moment to the next.
func case_somebody_waiting_by_the_crab_does_not_vanish() -> void:
	await with_passenger("baker", "long_sand")
	await wait(4.0)
	sim.state.secrets.erase("s_teapot")
	main.ashore._found("s_teapot", main.shore)
	await wait(0.3)
	check(main.shore.people.has("baker"), "Hetty still waits by the crab")
	main.hud.close()


## On the way up they sat on the shell and still stood on the sand, both to be seen for two seconds.
func case_whoever_comes_along_is_in_one_place() -> void:
	await with_passenger("baker", "long_sand")
	await wait(4.0)
	main.ashore.go_up()
	var twice := [0.0]
	await until(func() -> bool:
		var below: Variant = main.ashore.land().people.get("baker")
		if main.islanders.seated.has("baker") and is_instance_valid(below) and below.is_visible_in_tree():
			twice[0] += root.get_process_delta_time()
		return main.mode == main.Mode.HOME, "going up")
	check(twice[0] < 0.1, "Hetty was in two places for %.1f s" % twice[0])
	await until(func() -> bool: return main.islanders.seated.has("baker") and main.islanders.seated.baker.action == "sit", "Hetty has climbed up from the claw and sits on the crab", 25.0)


## Going through a door on the way, the player comes up from another beach than the one they were asked on. They sat on the
## crab, and stood on the first beach for good.
func case_whoever_comes_along_has_left_the_first_beach() -> void:
	Ways.early = ["hill"]
	await with_passenger("baker", "grass_shoulder")
	await wait(4.0)
	var first: Shore = main.shore
	sim.walk_in(main.clock.now(), "burrows")
	await main.ashore.go_through("hill")
	check(sim.state.crab.place == "long_sand" and first.people.has("baker"), "they are through the hill")
	main.ashore.go_up()
	await until(func() -> bool: return main.mode == main.Mode.HOME, "going up")
	await wait(1.0)
	Ways.early = []
	check(main.islanders.seated.has("baker"), "she sits on the crab")
	check(not first.people.has("baker") and not first.stands.has("baker"), "and no longer stands on the first beach")


## Wherever they wait, the player can still step onto the claw.
func case_nobody_waits_in_the_way() -> void:
	for beach: String in ["long_sand", "river_mouth", "grass_shoulder", "sounding_caves"]:
		await with_passenger("baker", beach)
		await wait(5.0)
		check(main.shore.can_walk(main.shore.spot("entry")), "the way up is free at %s" % beach)
		var reached := {}
		main.walker.find_path(main.shore.spot("entry"), {}, {}, reached)
		check(reached.size() > 60, "and can be walked to at %s (%d tiles)" % [beach, reached.size()])
		main.walker.enter(main.shore.spot("entry") + Vector2i(-1, -1), main.shore.at, main.shore.can_walk)
		main.ashore.go_up()
		await wait(0.1)
		var last := [Vector2i.ZERO]
		await until(func() -> bool:
			if main.shore:
				last[0] = main.walker.tile
			return main.mode == main.Mode.HOME, "going up at %s" % beach)
		check(last[0] == main.ashore.land().spot("entry"), "they step up from the right place at %s, and not from %s" % [beach, last[0]])


# --- Who sits where ---------------------------------------------------------------------------------------------------


## Bartle has a place on the edge of the shell for the days he comes to sit there. Somebody who was riding along already
## had it, and he sat down inside them.
func case_bartle_does_not_sit_on_whoever_has_his_place() -> void:
	await home_at("long_sand", func(s: Dictionary) -> void:
		s.visit.number = 31
		s.choices.c_lamp = "dark"
		s.people.baker = {"talks": 3}
		s.folk = {"aboard": [{"id": "r_hetty", "who": "baker", "walks": int(s.crab.walks), "visit": 31}]})
	await until(func() -> bool: return main.islanders.seated.has("baker"), "Hetty sits on the crab")
	await put_away(3.0)
	await wait(2.0)
	check(main.home.bartle != null, "Bartle has come (visit %s)" % sim.state.visit.number)
	check(main.home.bartle.position.distance_to(main.islanders.seated.baker.position) > 1.0, "they sit side by side (%.2f m)" % main.home.bartle.position.distance_to(main.islanders.seated.baker.position))


## Nell had come for tea when the crab set off, and was hanging out washing when it got to her cove.
func case_nell_is_not_at_tea_and_at_home() -> void:
	await roomy("washing_cove", func(s: Dictionary) -> void:
		s.choices.c_boat = "move"
		s.crab.place = "sounding_caves"
		s.crab.next_place = "washing_cove")
	place("table", Vector2i(2, 3))
	Folk.of(sim).caller = {"who": "nell", "visit": Folk.of(sim).visit}
	await until(func() -> bool: return is_instance_valid(main.islanders._caller), "Nell has tea")
	sim.state.crab.place = "washing_cove"
	sim.state.crab.next_place = "sounding_caves"
	await wait(1.0)
	await down()
	check(not main.shore.people.has("nell"), "she is not on the beach as well")


## A touch on a house talked to whoever was having tea behind it.
func case_a_touch_on_a_house_is_not_for_the_guest_behind_it() -> void:
	await roomy()
	for id: String in ["pim", "bo", "dilly", "tuck"]:  # One of them with news may stand before the hut, and is touched first.
		sim.state.neighbours[id] = Named.NEW.duplicate(true)
		for chapter: Dictionary in Named.all()[id].chapters:
			sim.state.neighbours[id].told[chapter.id] = main.clock.now() - 9e5
	place("table", Vector2i(4, 0))
	Folk.of(sim).caller = {"who": "baker", "visit": Folk.of(sim).visit}
	await until(func() -> bool: return is_instance_valid(main.islanders._caller), "Hetty has tea")
	var seat: Vector2i = main.islanders._caller_at
	var hut := {}
	var middle: Vector3 = main.islanders._caller.global_position + Vector3(0, 0.6, 0)
	var at: Vector2
	for i in 24:
		var tile := seat + Vector2i(i % 6 - 4, 1 + i / 6)
		if sim.can_place("hut", tile, 0):
			hut = place("hut", tile)
			await wait(0.8)
			at = on_screen(middle)
			if main.hands.thing_at(at).get("id") == "hut" and main.hands.hides(middle) and main.hands.hides(middle + Vector3(0, 0.4, 0)) and main.islanders._caller_at == seat:
				break
			main.home.things[int(hut.uid)].queue_free()
			main.home.things.erase(int(hut.uid))
			sim.state.home.items.erase(hut)
			hut = {}
	check(not hut.is_empty(), "the hut is in front of her")
	await tap_at(at)
	await wait(0.5)
	check(not main.hud.is_open(), "the hut was touched, and not Hetty: %s" % on_panel())


# --- Nipper -----------------------------------------------------------------------------------------------------------


## Called away while a leaf was blowing off, he had shrunk it for good. The next one he chased could not be seen.
func case_the_next_leaf_is_as_large_as_the_last() -> void:
	Story.switch(false)  # With it he has something to say, and drops the leaf.
	await roomy()
	var life: NipperLife = main.nipper.life
	main.nipper._calm = 5.0
	main.nipper._queue.clear()
	main.nipper._small_news.clear()
	for i in 36:  # By chance he can be where no leaf has room to land.
		var t := Vector2i(i % 6, i / 6)
		if main.nipper._open(t) and life._next_leaf(t, true):
			main.nipper._place(t)
			break
	check(life._begin("leaf"), "a leaf comes down")
	life._stage = 4  # On its way out already.
	await until(func() -> bool: return life._leaf.scale.x < 0.8 or life.habit != "leaf", "it blows away")
	check(life._leaf.scale.x < 0.9, "it gets smaller as it goes")
	main.nipper.ask()  # As a touch on him does.
	check(life.habit == "", "he drops it when he is touched")
	life._begin("leaf")
	check(life._leaf.scale.x > 0.95, "the next leaf is whole (%.2f)" % life._leaf.scale.x)


## Something set down where he lay asleep stood in the middle of him until he woke, up to a minute later.
func case_nipper_does_not_sleep_inside_things() -> void:
	await roomy()
	var life: NipperLife = main.nipper.life
	main.nipper._place(Vector2i(3, 3))
	check(life._begin("nap"), "he has a nap")
	await wait(1.0)
	place("pot", Vector2i(3, 3))
	await wait(3.0)
	check(main.nipper._tile != Vector2i(3, 3), "he has moved over (%s, %s)" % [main.nipper._tile, life.habit])


# --- Stories ----------------------------------------------------------------------------------------------------------


## The lights over the moonflowers stayed hanging in the air when a flower was moved from under them.
func case_the_lights_go_along_with_their_flower() -> void:
	await roomy()
	for i in 5:
		var plant: Dictionary = sim._add_plant("moonflower", Vector2i(i, 3), "long_sand", main.clock.now())
		plant.stage = int(main.content.rules.growth_stages)
		plant.stage_ready_utc = null
		plant.gift_ready_utc = main.clock.now() + 9e4
	main.home.refresh()
	main.stories.sight("answering_lights")
	await wait(1.0)
	var flower: Dictionary = sim.state.home.plants[0]
	sim.move_thing(flower, Vector2i(0, 1), 0)
	main.home.refresh()
	await wait(9.0)
	var by: Vector3 = main.stories.light_place(0) - main.home.things[int(flower.uid)].position
	check(Vector2(by.x, by.z).length() < 0.4, "there are lights over it where it stands now (%.2f m off)" % Vector2(by.x, by.z).length())
	await put_in_satchel(await lift(int(flower.uid)))
	check(main.stories.light_place(0) == Vector3.INF, "and none once it is put away")


## With two washing lines, the sock hung up on the one appeared on the other.
func case_the_sock_hangs_on_the_line_that_was_touched() -> void:
	await roomy()
	place("washing_line", Vector2i(0, 0))
	var line := place("washing_line", Vector2i(0, 3))
	Tales.of(sim).sock = "held"
	main.stories.hang(line)
	await until(func() -> bool: return Tales.of(sim).sock == "hung", "it is hung up")
	await wait(0.5)
	check(main.stories._sock.position.distance_to(main.home.things[int(line.uid)].position) < 0.1, "it hangs where it was hung")
	await close_and_open()
	check(main.stories._sock.position.distance_to(main.home.things[int(line.uid)].position) < 0.1, "and still does later on")


## Holding something when it was the crab's turn to ask put the question over what was in the hand.
func case_nothing_is_asked_of_somebody_with_their_hands_full() -> void:
	await roomy()
	var pot := place("pot", Vector2i(2, 3))
	sim.state.bond.days = 99
	main.bond._asked = -1
	var at: Vector2 = on_screen(main.home.things[int(pot.uid)].global_position + Vector3(0, 0.2, 0))
	main.scratch()
	touch(at, true)
	await until(func() -> bool: return main.hands.busy(), "the pot is lifted")
	await wait(2.0)
	check(not main.hud.is_open(), "nothing is asked meanwhile")
	touch(at, false)
	await wait(1.0)
	check(not main.hands.busy(), "and it can be set down")


## The words about the old doorstep came in place of whatever had been opened while it was brushed off.
func case_the_doorstep_is_not_told_over_something_else() -> void:
	await roomy()
	sim.state.secrets.erase("s_doorway")
	main.walker.enter(Vector2i(0, -10), main.home.tile_middle, main.open_at_home)
	main.stories._brush()
	await wait(0.3)
	main.open_settings()
	await wait(2.5)
	check(not on_panel().contains("doorstep"), "Settings are still open: %s" % on_panel())
	main.hud.close()
	await until(func() -> bool: return on_panel().contains("doorstep"), "it is told once they are closed", 3.0)


## Indoors, too, the question came while something was in the hand.
func case_nothing_is_asked_indoors_with_something_in_the_hand() -> void:
	await roomy()
	use_up_the_rooms()
	var hut := place("hut", Vector2i(1, 0))
	var pot := place("pot", Vector2i(4, 4))
	await wait(1.0)
	main.stories.go_in(hut)
	await until(func() -> bool: return main.stories.inside >= 0, "they go in")
	await wait(0.8)
	var at: Vector2 = on_screen(main.home.things[int(pot.uid)].global_position + Vector3(0, 0.2, 0))
	touch(at, true)
	await until(func() -> bool: return main.hands.busy(), "the pot is lifted")
	await wait(2.0)
	check(not main.hud.is_open(), "nothing is asked meanwhile")
	touch(at, false)
	await wait(1.0)
	check(not main.hands.busy(), "and it can be set down")


## Whoever set off for home as the stone rolled back was told all about it in the middle of climbing up.
func case_the_right_stone_on_the_way_home() -> void:
	await home_at("sounding_caves", func(s: Dictionary) -> void: s.choices = {"c_stone": "push"})
	await down()
	main.walker.enter(Vector2i(9, 11), main.shore.at, main.shore.can_walk)
	main.stories._ring_stone(Headland.HUM, main.shore)
	await wait(1.0)
	main.ashore.go_up()
	await wait(2.0)
	check(not main.hud.is_open(), "nothing is told on the way up: %s" % on_panel())
	main.hud.close()
	await until(func() -> bool: return main.mode == main.Mode.HOME, "home")


## The player steps out of the way of the great stone. On their way home already, they turned back for that, and then
## leapt onto the claw from right across the beach.
func case_the_stone_rolls_as_they_go_home() -> void:
	for t: float in [0.2, 0.5, 0.8, 1.1, 1.4]:
		await home_at("sounding_caves", func(s: Dictionary) -> void: s.choices = {})
		await down()
		main.walker.enter(Vector2i(4, 9), main.shore.at, main.shore.can_walk)
		main.stories._choose("c_stone", "push")
		await wait(t)
		main.ashore.go_up()
		var far := [0.0]
		await until(func() -> bool:
			if main.shore and not main.walker.is_walking():
				far[0] = Vector2(main.walker.tile).distance_to(main.shore.spot("entry"))
			return main.mode == main.Mode.HOME, "home")
		check(far[0] < 1.5, "they step onto the claw from beside it, and not from %.1f m off" % far[0])


# --- Off the crab again -----------------------------------------------------------------------------------------------


## Somebody aboard who is about to get off, and the player on this tile.
func with_landed(tile: Vector2i) -> void:
	await roomy("washing_cove", func(s: Dictionary) -> void:
		s.folk = {"aboard": [{"id": "r_hetty", "who": "baker", "walks": int(s.crab.walks) - 1, "visit": s.visit.number}]})
	await until(func() -> bool: return main.islanders.seated.has("baker"), "Hetty sits on the crab")
	main.walker.enter(tile, main.home.tile_middle, main.open_at_home)


## Whoever got off was in one instant a step and a half away from where they had sat.
func case_whoever_gets_up_starts_from_their_seat() -> void:
	await with_landed(Vector2i(0, 0))
	var p: PersonModel = main.islanders.seated.baker
	var was := p.position
	main.islanders._see_off("baker")
	var most := 0.0
	for i in 200:
		await process_frame
		if not is_instance_valid(p):
			break
		most = maxf(most, p.position.distance_to(was))
		was = p.position
	check(most < 0.4, "she gets up without a jump (%.2f m at once)" % most)


## They walked straight through the player on the way to the ladder, or stopped to wave inside them.
func case_whoever_gets_off_goes_round_the_player() -> void:
	for tile: Vector2i in [Vector2i(3, 5), Vector2i(2, 5)]:
		await with_landed(tile)
		var p: PersonModel = main.islanders.seated.baker
		main.islanders._see_off("baker")
		var least := INF
		for i in 400:
			await process_frame
			if not is_instance_valid(p):
				break
			least = minf(least, p.position.distance_to(main.person.position))
		check(least > 0.5, "with the player at %s she passes %.2f m from them" % [tile, least])


## Put away while the claw was still going up, it went on up with nobody on it, and stayed there.
func case_the_claw_comes_down_after_hours_away() -> void:
	await roomy()
	main.bond.go_up()
	await until(func() -> bool: return main.crab.lift > 0.2, "up they go")
	await put_away(3.0)
	await wait(8.0)
	check(main.mode == main.Mode.HOME and main.crab.lift < 0.01 and main.crab.offer < 0.01, "the claw is down (%.2f up, %.2f out)" % [main.crab.lift, main.crab.offer])


## A guest who moved along when their table was moved sat down where the player was just going.
func case_the_guest_does_not_sit_down_on_the_player() -> void:
	await roomy()
	var table := place("table", Vector2i(3, 1))
	Folk.of(sim).caller = {"who": "baker", "visit": Folk.of(sim).visit}
	await until(func() -> bool: return is_instance_valid(main.islanders._caller), "Hetty has tea")
	var way: Vector2i = main.islanders._caller_at - Sim.tile_of(table)
	main.walker.enter(Vector2i(4, -3) if sim.terrace_of(Vector2i(4, -3)) != "" else Vector2i(5, 0), main.home.tile_middle, main.open_at_home)
	sim.move_thing(table, Vector2i(1, 2), 0)
	main.home.refresh()
	main.walker.go([Vector2i(1, 2) + way] as Array[Vector2i], false)
	await wait(5.0)
	check(main.walker.tile != main.islanders._caller_at, "both are at %s" % main.walker.tile)


## Something put down on the way he was going, he walked straight through.
func case_nipper_does_not_walk_through_things() -> void:
	await roomy()
	main.walker.enter(Vector2i(5, 5), main.home.tile_middle, main.open_at_home)
	main.nipper._place(Vector2i(0, 0))
	main.nipper._path = [Vector2i(0, 1), Vector2i(0, 2), Vector2i(0, 3), Vector2i(0, 4)] as Array[Vector2i]
	main.nipper.life._own_way = true
	place("pot", Vector2i(0, 3))
	var least := INF
	for i in 150:
		await process_frame
		least = minf(least, main.nipper.body.position.distance_to(main.home.tile_middle(Vector2i(0, 3))))
	check(least > 0.4, "he came %.2f m from the middle of the pot" % least)


## Going down right after saying goodbye, the player met them on the beach while they were still up on the shell.
func case_whoever_gets_off_is_in_one_place() -> void:
	await with_landed(Vector2i(0, 0))
	Folk.get_off(sim, Folk.seat_of(sim, "baker"), main.clock.now())
	var up_there: int = main.islanders.seated.baker.get_instance_id()
	main.islanders._see_off("baker")
	await wait(0.4)
	main.ashore.go_down()
	var twice := [0.0]
	await until(func() -> bool:
		var below: Variant = main.ashore.land().people.get("baker")
		if is_instance_id_valid(up_there) and is_instance_valid(below) and below.is_visible_in_tree():
			twice[0] += root.get_process_delta_time()
		return main.mode == main.Mode.SHORE, "going ashore")
	check(twice[0] < 0.1, "Hetty was in two places for %.1f s" % twice[0])
	await until(func() -> bool: return main.shore.people.has("baker") and main.shore.people.baker.visible, "and she is down the ladder and there in the end", 25.0)
	check(not main.shore.is_far, "with the beach drawn as for somebody who stands on it")


# --- Small crabs ------------------------------------------------------------------------------------------------------


## A little one that was climbing on a big one when that was picked up went on climbing, on the bare ground, for half a minute.
func case_nobody_climbs_on_nothing() -> void:
	await roomy("long_sand", func(s: Dictionary) -> void:
		s.crabs.mine = s.crabs.mine.slice(0, 2)
		s.crabs.mine[0].merge({"kind": "biscuit", "age": "grown", "shell": "shell_smooth", "out": true}, true)
		s.crabs.mine[1].merge({"kind": "button", "age": "little", "shell": "", "out": true}, true))
	var all: Array[SmallCrabs.Pal] = main.crabs.at_home.pals
	all.sort_custom(func(p: SmallCrabs.Pal, q: SmallCrabs.Pal) -> bool: return p.c.age != "little" and q.c.age == "little")  # Who comes first is chance.
	for i in 2:
		all[i].path.clear()
		all[i].tile = Vector2i(1 + i, 3)
		all[i].node.position = main.home.tile_middle(all[i].tile)
		all[i].wait = 5.0
		main.crabs.at_home.set_pose(all[i], "", 2.0)  # One of them may be trying on a hat.
		all[i].scene = ""
	check(main.crabs.at_home.games.begin("climb"), "a climb begins")
	await until(func() -> bool: return all[1].rides != null, "the little one jumps up", 12.0)
	main.crabs._lift(all[0])
	await wait(3.0)
	check(all[1].pose != "climb", "it has stopped climbing")
	main.hands.let_go()
