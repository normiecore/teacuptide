extends "res://tests/faults.gd"
## Faults once found in the animals: who comes, where they are put, how they move and what becomes of them.
##   scripts/test.py faults_animals

const NOBODY := Vector3(99, 0, 99)


## A quiet garden some weeks in, holding only these: things as [id, across, along], plants as [id, across, along].
func garden(items := [], plants := [], edit := Callable()) -> void:
	var now := GameClock.time()
	var s := Homes.new_home(sim.content)
	s.crab.merge({"name": "Biscuit", "place": "long_sand", "state": "resting", "arrived_utc": now - 4.0 * 3600.0, "leaves_utc": now + 20.0 * 3600.0, "rest_until_utc": now - 3600.0, "walks": 9}, true)
	s.merge({"created_utc": now - 20.0 * 86400.0, "last_seen_utc": now - 5.0}, true)
	s.visit = {"started_utc": now - 600.0, "number": 20, "creature_stepped": true, "wonder_rolled": true, "flowers_rolled": true}
	s.steps_seen = Homes.seen_all(sim.content)
	s.wardrobe.items = s.wardrobe.items.filter(func(g: Dictionary) -> bool: return g.at == "worn")
	s.bag.stored_items = []
	s.home.items = []
	s.home.plants = []
	for i: Array in items:
		s.home.items.append({"id": i[0], "from_place": "long_sand", "skin": null, "uid": int(s.home.next_uid), "tile": [i[1], i[2]], "turn": 0, "placed_utc": now, "placed_at": "long_sand", "memory": null})
		s.home.next_uid = int(s.home.next_uid) + 1
	for p: Array in plants:
		s.home.plants.append({"uid": int(s.home.next_uid), "id": p[0], "tile": [p[1], p[2]], "planted_utc": now, "from_place": "long_sand", "stage": int(sim.content.rules.growth_stages),
			"stage_ready_utc": null, "cared_this_stage": true, "gift_ready_utc": now + 90000.0})
		s.home.next_uid = int(s.home.next_uid) + 1
	if edit.is_valid():
		edit.call(s)
	await open_home(s)


## Puts these animals in the garden, or on this beach, instead of whoever would come: [id, spot, how many].
func bring_in(who: Array, light: String, beach: Shore = null) -> Critters:
	main.light_override = light
	var list := who.map(func(w: Array) -> Dictionary: return {"id": w[0], "kind": 0, "spot": w[1], "count": w[2]})
	var number := int(sim.state.visit.number)
	main.wildlife._drawn["home %d %s" % [number, light] if beach == null else "%s %d %s" % [beach.place, number, light]] = list
	main.wildlife._shown.clear()
	await process_frame
	await process_frame
	var c: Critters = main.wildlife.at_home if beach == null else main.wildlife.ashore[beach]
	await until(func() -> bool: return c.all_here(), "they are drawn")
	return c


func item(id: String) -> Dictionary:
	for t: Dictionary in sim.state.home.items + sim.state.home.plants:
		if t.id == id:
			return t
	return {}


## Somebody who isn't there, for moving animals along without the game.
func alone(person := NOBODY) -> Dictionary:
	return {"person": person, "tile": Vector2i(-99, 0), "ahead": {}, "still_for": 0.0, "camera": null}


## Every beach and what lies further in.
func beaches() -> Array:
	var out := []
	for shore: Shore in main.ashore.shores.values():
		out.append_array(shore.parts())
	return out


# --- Who comes --------------------------------------------------------------------------------------------------------


## Possums, fairy wrens, butterflies and stick insects never came to any garden, whatever grew in it. They like fruit,
## flowers and trees, and only the names of plants were looked at.
func case_those_who_like_what_grows_come_to_the_garden() -> void:
	await garden([["lantern", 1, 1]], [["pigface", 3, 3], ["lilly_pilly", 5, 1], ["coast_rosemary", 0, 4]])
	for each: Array in [["fairy_wren", "day"], ["butterfly", "day"], ["possum", "night"], ["stick_insect", "night"], ["blue_bee", "day"]]:
		Wildlife.meet(sim, each[0], 0, main.clock.now())  # Somebody new comes only now and then: core/wildlife.gd.
		var came := false
		for n in 60:
			sim.state.visit.number = 100 + n
			main.light_override = each[1]
			await process_frame
			await process_frame
			var c: Critters = main.wildlife.at_home
			await until(func() -> bool: return c._due.is_empty(), "they have places")
			if (c.ones + c._coming).any(func(o: Critters.One) -> bool: return o.id == each[0]):
				came = true
				break
		check(came, "the %s comes to a garden with what it likes in it" % each[0])


## Every new animal was announced, so that a week in there had been a parade of them. Now one goes in the book without a word,
## and what there is to say about it is said when it is touched.
func case_nobody_announces_a_new_animal() -> void:
	await garden()
	var c := await bring_in([["bluetongue", "ground", 1]], "day")
	check(not Wildlife.has_met(sim, "bluetongue") and main.wildlife.strangers().size() == 1, "it is new")
	var one: Critters.One = c.ones[0]
	var before := [main.nipper.has_something_to_say(), main.hud.toast_text()]
	main.wildlife._noted(one)
	main.wildlife._spoke = -99.0
	check(Wildlife.has_met(sim, "bluetongue") and [main.nipper.has_something_to_say(), main.hud.toast_text()] == before, "seen from close by, it is in the book and nothing is said")
	main.wildlife.tell("bluetongue", 0)
	var words: String = main.hud.toast_text()
	check(words.begins_with(Wildlife.everyday("bluetongue", 0)) and words.ends_with(Wildlife.all().bluetongue.meet), "touched, it has its name and its first words: %s" % main.hud.toast_text())


## Bees and butterflies were sent to gardens with rosemary or daisies in flower, and found nowhere to sit.
func case_every_flower_has_a_place_for_a_butterfly() -> void:
	for id: String in sim.content.plants:
		if "flower" in sim.content.plants[id].tags or "nectar" in sim.content.plants[id].tags:
			await garden([], [[id, 3, 3]])
			var c := await bring_in([["butterfly", "flit", 1]], "day")
			check(c.ones.size() == 1, "there is a place on the %s" % id)


## The egret was sent to the beach again and again and there was no place there it would take, so it could never be met.
## Pelicans and sea lions were missing by the water for the same reason, and butterflies at the river had no flower.
func case_whoever_is_sent_to_a_beach_finds_a_place_there() -> void:
	await home_at("long_sand")
	main.sim.state.swamp.look = 2  # With the dunes as full as they get.
	for beach: Shore in beaches():
		beach.show_revive(main.sim, main.clock.now())
		var c: Critters = main.wildlife._settle_in(beach)
		for light: String in ["dawn", "day", "dusk", "night"]:
			var can := Wildlife.candidates(beach.place, light, "clear", c.seat_count(), func(what: String) -> bool: return what == "swamp" and beach.place == Swamp.PLACE)
			for id: String in can:
				for n in 4:
					c.show_these([{"id": id, "kind": 0, "spot": can[id].spot, "count": 1}], n * 77, Haunts.keep_off(beach, main), beach.spot("entry"), light, func(_id: String) -> bool: return false)
					while not c._due.is_empty():
						c._place_next()
					check(c._coming.size() == 1, "the %s has somewhere to be at %s by %s" % [id, beach.place, light])
		c.queue_free()
	Revive.set_step(main.sim, Dunes.PLACE, Revive.LAST, main.clock.now())  # Nothing flowers there before it has come back.
	for beach: Shore in beaches():
		beach.show_revive(main.sim, main.clock.now())
	for id: String in Wildlife.all():
		for where: Dictionary in Wildlife.all()[id].where:
			if where.spot == "flit" and where.place != "home" and main.content.places.has(where.place):
				check(beaches().any(func(b: Shore) -> bool: return b.place == where.place and Haunts.of(b).any(func(s: Dictionary) -> bool: return s.kind == "flowers")), "there are flowers for the %s at %s" % [id, where.place])


## The book sent people to look for bats by day where there was nothing for one to hang from, and for others to places
## without a seat for them. And whoever has a seat must not hang beside it in the air.
func case_whoever_the_book_sends_people_to_has_a_seat_there() -> void:
	await home_at("long_sand")
	Revive.set_step(main.sim, Dunes.PLACE, Revive.LAST, main.clock.now())
	main.sim.state.swamp.look = 2
	var of := {}
	for beach: Shore in beaches():
		beach.show_revive(main.sim, main.clock.now())
		of[beach.place] = [beach, Haunts.of(beach)]
	var no_seat: Array = Wildlife.ROOM.keys() + ["resident", "flit"] + Wildlife.PUT_OUT
	var asked := 0
	for id: String in Wildlife.all():
		for where: Dictionary in Wildlife.all()[id].where:
			if of.has(where.place) and where.spot not in no_seat:
				asked += 1
				check(of[where.place][1].any(func(s: Dictionary) -> bool: return s.kind == where.spot), "there is a %s for the %s at %s" % [where.spot, id, where.place])
		var by_itself: Array = Wildlife.all()[id].where.filter(func(w: Dictionary) -> bool: return w.spot not in Wildlife.PUT_OUT)
		for where: Dictionary in Wildlife.all()[id].where:
			if where.spot in Wildlife.PUT_OUT:  # The book doesn't say that something has to be put out first.
				for light: String in where.get("light", ["dawn", "day", "dusk", "night"]):
					check(by_itself.any(func(w: Dictionary) -> bool: return Wildlife.fits(w, where.place, light)), "%s is at %s by %s without a %s too" % [id, where.place, light, where.spot])
	check(asked > 20, "%d places were looked at" % asked)
	for each: Array in [["sounding_caves", "hollow"], ["green_pool", "reeds"], ["river_mouth", "reeds"]]:
		for s: Dictionary in of[each[0]][1]:
			if s.kind == each[1]:
				check(is_held(of[each[0]][0], s.at, 1.0 if s.kind == "hollow" else -1.0), "what holds the one at %s in %s is really there" % [s.at, each[0]])


## Whether something is drawn within a hand's breadth over this point (`up` 1) or under it (-1).
func is_held(beach: Shore, at: Vector3, up: float) -> bool:
	var root_: Shore = beach if Shore.OUTER.get(beach.place, "") == "" else beach.get_parent()
	for n: MeshInstance3D in root_.find_children("*", "MeshInstance3D", true, false):
		if n.mesh == null or n.has_meta("only_shadow"):
			continue
		var to: Transform3D = beach.global_transform.affine_inverse() * n.global_transform
		if not (to * n.get_aabb()).grow(0.05).has_point(at):
			continue
		var faces := n.mesh.get_faces()
		for i in range(0, faces.size(), 3):
			var hit: Variant = Geometry3D.segment_intersects_triangle(at - Vector3(0, 0.03 * up, 0), at + Vector3(0, 0.05 * up, 0), to * faces[i], to * faces[i + 1], to * faces[i + 2])
			if hit != null:
				return true
	return false


## With something standing in front of the place they are thought to come from, nobody came to the garden on foot.
func case_a_garden_with_a_full_front_has_visitors() -> void:
	await garden([["stool", 2, 5], ["stool", 1, 5], ["stool", 3, 5], ["stool", 2, 4]])
	var c := await bring_in([["wagtail", "ground", 1]], "day")
	check(c.ones.size() == 1, "the wagtail finds its way in")


# --- What is moved while they are about -------------------------------------------------------------------------------


## The owl went on sitting in the empty air when its post was lifted, set down elsewhere or put away.
func case_a_bird_goes_where_its_post_goes() -> void:
	await garden([["perch_post", 3, 1]])
	var c := await bring_in([["owl", "perch", 1]], "night")
	check(c.ones.size() == 1, "the owl has come")
	var post := item("perch_post")
	check(sim.move_thing(post, Vector2i(0, 3), 0), "the post is moved")
	main.home.refresh()
	await wait(4.0)
	var top: Vector3 = main.home.things[int(post.uid)].transform * Vector3(0, 1.225, 0)
	check(c.ones.size() == 1 and c.ones[0].node.position.distance_to(top) < 0.1, "it sits on its post, which is at %s, and not at %s" % [top, c.ones[0].node.position])
	sim.put_away(post)
	main.home.refresh()
	await wait(12.0)
	check(c.ones.is_empty(), "without its post it has flown, and isn't in the air at %s" % [c.ones.map(func(o: Critters.One) -> Vector3: return o.node.position)])


## Something set down on the tile where an animal stood was put right through it, and it stayed in there.
func case_nothing_is_set_down_through_an_animal() -> void:
	for who: String in ["bluetongue", "wagtail"]:
		await garden([["flat_stone", 5, 5], ["stool", 0, 0]])
		var c := await bring_in([[who, "ground", 1]], "day")
		var one := c.ones[0]
		one.path.clear()
		one.flight = {}
		one.on_step = {}
		one.wait = 60.0
		one.node.position = main.home.tile_middle(one.tile)
		check(sim.move_thing(item("stool"), one.tile, 0), "the stool is set down at %s" % one.tile)
		main.home.refresh()
		await wait(8.0)
		var p := one.node.position
		var under := Vector2i(roundi(p.x + 2.8), roundi(p.z + 5.5 - Home.FRONT))
		check(main.open_at_home(under) and sim.item_at(one.tile).is_empty(), "the %s has moved out from under it, and isn't at %s" % [who, under])


# --- How they move ----------------------------------------------------------------------------------------------------


## Whenever the player stepped in front of one, it was back in the middle of the last tile in an instant.
func case_an_animal_that_stops_half_way_does_not_jump() -> void:
	await garden()
	var c := await bring_in([["bluetongue", "ground", 1]], "day")
	var one := c.ones[0]
	main.wildlife.set_process(false)
	main.set_process(false)
	var most := 0.0
	for n in 12:
		one.path.clear()
		var to: Vector2i = one.range_.keys().filter(func(t: Vector2i) -> bool: return (t - one.tile).length() > 1.9)[n]
		check(c._go(one, to), "it sets off")
		var from := one.tile
		var i := 0
		while one.node.position.distance_to(main.home.tile_middle(from)) < 0.6 and i < 900:
			c.step(0.02, alone())
			i += 1
		var now := alone()
		if one.path.is_empty():
			continue
		now.tile = one.path[0]
		for k in 90:
			var was := one.node.position
			c.step(0.02, now)
			most = maxf(most, one.node.position.distance_to(was))
	main.set_process(true)
	check(most < 0.1, "it never jumps (%.2f m in one frame)" % most)


## Two turtles would end up in the very same place, one inside the other, and two birds on the same post.
func case_no_two_in_the_same_place() -> void:
	await garden([["perch_post", 3, 1], ["washing_line", 1, 3]])
	var c := await bring_in([["owl", "perch", 1], ["kookaburra", "perch", 1]], "night")
	main.set_process(false)
	var together := 0
	if c.ones.size() == 2:
		for n in 6000:
			c.step(0.05, alone())
			var a := c.ones[0]
			var b := c.ones[1]
			together += int(a.flight.is_empty() and b.flight.is_empty() and a.node.position.distance_to(b.node.position) < 0.1)
	else:
		check(false, "both have come")
	main.set_process(true)
	check(together == 0, "never two on one post (%d frames of 6000)" % together)
	await garden()
	c = await bring_in([["bluetongue", "ground", 1], ["wagtail", "ground", 1]], "day")
	main.set_process(false)
	var a := c.ones[0]
	var b := c.ones[1]
	for one in c.ones:
		one.path.clear()
		one.on_step = {}
		one.flight = {}
		one.wait = 99.0
	a.tile = Vector2i(0, 3)
	a.node.position = main.home.tile_middle(a.tile)
	b.tile = Vector2i(4, 3)
	b.node.position = main.home.tile_middle(b.tile)
	a.path = [Vector2i(1, 3), Vector2i(2, 3), Vector2i(3, 3)]
	b.path = [Vector2i(3, 3), Vector2i(2, 3)]
	for n in 1600:
		var now := alone()
		if a.tile == Vector2i(2, 3):
			now.tile = Vector2i(3, 3)
		c.step(0.02, now)
		a.wait = 99.0
		b.wait = 99.0
	main.set_process(true)
	check(a.node.position.distance_to(b.node.position) > 0.3, "one that had to stop is not walked into (%s and %s)" % [a.node.position, b.node.position])


## An animal on its way went right through the player's legs, and the player through it.
func case_nobody_walks_through_an_animal_on_its_way() -> void:
	await garden()
	var c := await bring_in([["bluetongue", "ground", 1]], "day")
	main.set_process(false)
	var one := c.ones[0]
	one.on_step = {}
	one.flight = {}
	one.tile = Vector2i(1, 2)
	one.node.position = main.home.tile_middle(one.tile)
	one.path = [Vector2i(2, 2), Vector2i(3, 2), Vector2i(4, 2)]
	var least := INF
	var was := one.node.position
	var most := 0.0
	for n in 200:
		var person: Vector3 = main.home.tile_middle(Vector2i(4, 2)).lerp(main.home.tile_middle(Vector2i(1, 2)), n / 200.0)
		c.step(0.01, alone(person))
		most = maxf(most, one.node.position.distance_to(was))
		was = one.node.position
		least = minf(least, Vector2(one.node.position.x - person.x, one.node.position.z - person.z).length())
	main.set_process(true)
	check(least > 0.4 and most < 0.1, "they keep out of each other (%.2f m)" % least)


# --- What stands in the garden ----------------------------------------------------------------------------------------


## The hive, the fish bowl and the rock pool had nobody who came for them.
func case_a_hive_a_bowl_and_a_pool_have_visitors() -> void:
	await garden([["fish_bowl", 1, 1], ["rock_pool", 3, 1], ["beehive", 5, 1]])
	var came := {}
	for n in 160:  # Some of them come on one visit in twenty.
		sim.state.visit.number = 300 + n
		main.light_override = "day"
		await process_frame
		await process_frame
		var c: Critters = main.wildlife.at_home
		await until(func() -> bool: return c._due.is_empty(), "they have places")
		for o: Critters.One in c.ones + c._coming:
			came[o.id] = true
	for id: String in ["kingfisher", "sea_slug", "mudskipper", "blue_bee"]:
		check(came.has(id), "%s comes by" % id)
	var c := await bring_in([["kingfisher", "bowl", 1], ["sea_slug", "basin", 1], ["blue_bee", "flit", 1]], "day")
	check(c.ones.size() == 3, "all three have a place")
	for each: Array in [["kingfisher", "fish_bowl"], ["sea_slug", "rock_pool"], ["blue_bee", "beehive"]]:
		var one: Critters.One = c.ones.filter(func(o: Critters.One) -> bool: return o.id == each[0])[0]
		var thing: Node3D = main.home.things[int(item(each[1]).uid)]
		check(one.node.position.distance_to(thing.position) < 1.4, "the %s is at the %s" % each)
	# What it lives in is put away, and it goes along. The bird flies off.
	sim.state.home.items = sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "beehive")
	main.home.refresh()
	await wait(0.3)
	check(not c.ones.any(func(o: Critters.One) -> bool: return o.id == "sea_slug"), "nobody is left where the pool was")
	await wait(9.0)
	check(not c.ones.any(func(o: Critters.One) -> bool: return o.id == "kingfisher"), "and the bird has gone")


# --- What stays behind ------------------------------------------------------------------------------------------------


## When the iceberg had melted, its penguins stood on nothing above the water, without moving.
func case_the_penguins_go_with_their_iceberg() -> void:
	await home_at("long_sand")
	Berg.arrive(sim, main.clock.now())
	main.chill.place()
	main.ashore.go_down()
	await until(func() -> bool: return main.mode == main.Mode.SHORE, "going ashore")
	await wait(2.0)
	check(is_instance_valid(main.wildlife.on_ice), "somebody rides on the ice")
	main.ashore.go_up()
	await until(func() -> bool: return main.mode == main.Mode.HOME, "coming back up")
	sim.state.berg.place = null
	main.chill.place()
	await wait(1.0)
	var beach: Shore = main.ashore.shores.long_sand
	check(beach.berg == null, "the ice has gone")
	check(beach.get_children().all(func(n: Node) -> bool: return not n is Critters), "and nobody is left where it was")


## Shown the small shell that moved from beside the iceberg, somebody could be left looking at the back of the ice.
func case_no_ice_in_front_of_what_is_shown() -> void:
	await home_at("long_sand")
	Berg.arrive(sim, main.clock.now())
	main.chill.place()
	main.ashore.go_down()
	await until(func() -> bool: return main.mode == main.Mode.SHORE, "going ashore")
	var beach: Shore = main.shore
	var hid := []
	for tile: Vector2i in [Vector2i(-2, 14), Vector2i(-4, 12), Vector2i(-5, 15), Vector2i(-3, 16), Vector2i(-1, 11), Vector2i(1, 11), Vector2i(2, 9)]:
		if not beach.can_walk(tile):
			continue
		for to: Vector3 in [beach.at(Iceberg.SHELL), beach.at(Vector2i(6, 11)), beach.at(Vector2i(2, 10))]:
			main.walker.enter(tile, beach.at, beach.can_walk)
			main.view.recentre()
			main.view.cut()
			await wait(0.2)
			main.turn_towards(beach.to_global(to), 0.6)
			await wait(1.6)
			if Iceberg.hides(beach.to_local(main.person.global_position + Vector3(0, 0.9, 0)), beach.to_local(main.view.global_position)):
				hid.append([tile, to])
	check(hid.is_empty(), "no ice stands in front of the player: %s" % [hid])


## Birds going over when a friend's door opened hung still in the sky for as long as the visit lasted.
func case_nobody_hangs_in_the_sky_over_a_friend() -> void:
	await garden()
	main.light_override = "day"
	check(main.wildlife.passing("sky"), "somebody goes by")
	main._start_whale()
	await wait(1.0)
	main.together.away.open(Homes.early())
	await wait(1.0)
	check(main.wildlife.going_by._ones.is_empty() and not main._whale.visible, "the sky over the friend's home is their own")
	main.together.away.close()
	await wait(1.0)


## A gull that had settled hung in the air when there was no post left, and the frog and the moths beside it did, too.
func case_nobody_sits_on_what_is_not_there() -> void:
	await garden([], [], func(s: Dictionary) -> void:
		for id: String in sim.content.creatures:
			s.creatures[id] = {"step": "settled", "since_utc": 0.0, "home_uid": null})
	main.light_override = "day"
	await wait(1.0)
	for id: String in ["gull", "tree_frog", "hawk_moths", "penguin"]:
		check(not main.home.animals[id].visible, "the %s is not to be seen at %s" % [id, main.home.animals[id].position])
	# None of them answers a touch, either.
	for id: String in main.home.animals:
		if main.home.animals[id].visible:
			continue
		var at := on_screen(main.home.animal_middle(id))
		if not in_view(at):
			continue
		main.hud.hush()
		await tap_at(at)
		check(main.hud.toast_text() not in Sayings.all().get("touch " + id, []) + [main.words.creatures_home[id].settled], "a touch where the %s would be says nothing about it" % id)


## Seen from a beach, birds going over flew through the hills behind it and through the giant crab.
func case_what_flies_over_keeps_out_of_hills_and_the_crab() -> void:
	for place: String in ["long_sand", "river_mouth"]:
		await home_at(place)
		main.light_override = "day"
		main.ashore.go_down()
		await until(func() -> bool: return main.mode == main.Mode.SHORE, "going ashore")
		var g: GoingBy = main.wildlife.going_by
		var deep := -INF
		var near := INF
		var flew := 0
		for n in 80:
			main.view.turn = n * TAU / 80.0
			main.view.cut()
			await process_frame
			await process_frame
			g.end()
			if not g.pass_by(["albatross", "sea_eagle", "gannet", "pelican", "lorikeet"][n % 5]):
				continue
			flew += 1
			for k in 21:
				var p := g._middle + g._along * lerpf(-g._half, g._half, k / 20.0)
				deep = maxf(deep, main.island.height(p.x, p.z) - p.y)
				if p.y < 15.0:
					near = minf(near, Vector2(p.x - main.crab.position.x, p.z - main.crab.position.z).length())
		g.end()
		check(flew > 25, "%s: they still go over (%d of 80)" % [place, flew])
		check(deep < 0.0 and near > 8.9, "%s: over the hills (%.1f m under ground) and round the crab (%.1f m)" % [place, deep, near])


## A plover or a sea lion was put down inside the wombat digging on Long Sand, and stayed there for the whole visit.
func case_nobody_is_put_down_inside_an_animal_with_a_name() -> void:
	await home_at("long_sand")
	main.light_override = "day"
	sim.state.neighbours.doris = Named.NEW.duplicate(true)
	main.whereabouts.begin()
	await wait(1.5)
	var beach: Shore = main.ashore.land()
	var her: Vector2i = main.whereabouts.spots.long_sand.ones.doris.tile
	var inside := 0
	for v in 60:
		var c: Critters = main.wildlife._settle_in(beach)
		var list := ["plover", "sea_lion", "wagtail", "goanna"].map(func(id: String) -> Dictionary: return {"id": id, "kind": 0, "spot": "sand", "count": 1})
		c.show_these(list, v, Haunts.keep_off(beach, main), beach.spot("entry"), "day", func(_id: String) -> bool: return false)
		while not c._due.is_empty():
			c._place_next()
		inside += c._coming.filter(func(o: Critters.One) -> bool: return o.tile == her or o.range_.has(her)).size()
		c.free()
	check(inside == 0, "nobody begins there or can walk there: %d" % inside)
	await down()
	var c := await bring_in([["plover", "sand", 1]], "day", beach)
	var one := c.ones[0]
	one.path.clear()
	one.flight.clear()
	one.tile = her
	one.node.position = beach.at(her)
	await wait(3.0)
	check(one.tile != her, "whoever is there when she comes makes room")


## Whoever only looks in never stops a touch that was meant for the garden. Held, they have their words.
func case_a_visitor_talks_only_when_held() -> void:
	await garden([])
	var c := await bring_in([["gecko", "ground", 1]], "night")
	var one: Critters.One = c.ones[0]
	var on_it := func() -> Vector2: return main.view.unproject_position(one.middle())
	await until(func() -> bool: return in_view(on_it.call()) and one.path.is_empty() and main.arrange.ready(), "it sits still", 20.0)
	main.hands.thing_at(on_it.call())
	check(main.wildlife.at_home.nearest(main.screen_gap.bind(on_it.call()), 24.0) == one, "a finger is on it")
	await tap_at(on_it.call())
	await wait(0.5)
	check(not main.hud.has_bubble() and main.hud.toast_text() == "", "a touch brings no words: %s" % main.hud.toast_text())
	main.walker.stop()
	var at: Vector2 = on_it.call()
	touch(at, true)
	await wait(HoldGround.LONG + 0.3)
	touch(at, false)
	await until(func() -> bool: return main.hud.has_bubble(), "held, it has", 5.0)
	check(main.arrange.tokens.is_empty(), "and the ground under it isn't asked about")


## On a beach the view went back to the whole beach the moment the clothes were laid out.
func case_dressing_somebody_ashore_is_seen() -> void:
	await home_at("long_sand")
	main.light_override = "day"
	sim.state.neighbours.doris = Named.NEW.duplicate(true)
	sim.state.neighbours.doris.told.met = 1.0
	Wardrobe.find(sim, "bell_ribbon", main.clock.now())
	main.whereabouts.begin()
	await down()
	await wait(2.0)
	var her: Node3D = main.neighbours.node_of("doris")
	main.person.position = main.shore.at(main.whereabouts.spots.long_sand.ones.doris.tile + Vector2i(2, 1))
	main.close.talk(her, "Doris", ["Hello."], Callable(), {"who": "doris"})
	await wait(2.0)
	main.dressing.dress_up("named:doris")
	await wait(3.0)
	check(main.hud.cloth.open, "the clothes are laid out")
	await picture("dress_ashore")
	var tall := func() -> Array:
		var room := CloseUp.room_of(main.neighbours.node_of("doris"))
		return [main.view.unproject_position(room.get_center() + Vector3(0, room.size.y * 0.5, 0)), main.view.unproject_position(room.get_center() - Vector3(0, room.size.y * 0.5, 0))]
	var seen: Array = tall.call()
	check(seen[1].y - seen[0].y > 90.0, "she is seen from close by: %s" % [seen])
	check(seen[0].y > 60.0 and seen[1].y < main.hud.cloth.position.y and seen[0].x > 40.0 and seen[0].x < 350.0, "and over the tray: %s, tray at %d" % [seen, main.hud.cloth.position.y])
	main.dressing.give_from_tray("named:doris", Wardrobe.items(sim).filter(func(i: Dictionary) -> bool: return i.id == "bell_ribbon")[0].uid)
	await wait(12.0)
	check(Wardrobe.items_on(sim, "named:doris").size() == 1, "she has the bell on")
	seen = tall.call()
	check(seen[1].y - seen[0].y > 90.0 and seen[1].y < main.hud.cloth.position.y, "and she stays there with it on: %s" % [seen])
	await picture("dress_ashore_on")
	main.hud.cloth.open = false
	await wait(3.0)
	check(not main.close.has_view() and main.view.shot != "framed", "the beach is seen as before afterwards: %s" % main.view.shot)
	await garden([])
	await wait(3.0)
	check(main.dressing._near < 0.05, "and at home the view is of the player, not of somebody on the beach: %.2f" % main.dressing._near)
