extends "res://tests/together_test.gd"
## Sitting down beside somebody, the crab that finds you, and everybody in their own clothes. Four people at one home.
##   scripts/test.py settle


func _initialize() -> void:
	await set_up(["ann", "ben", "cat", "dee"])
	await play([arrive, own_clothes, sit_by, asked, same_place, seat_goes, set_down_on, own_crab, eat, naps, ashore, seat_left, rubbish, leaving, home_again])
	finish("Settle test")


func settle(who: String) -> Settle:
	return phones[who].main.together.settle


func me(who: String) -> Node:
	return phones[who].main


func gap_to(crab: SmallCrabs.Pal, who: String) -> float:
	return crab.node.position.distance_to(company("ann").body(who).position) if crab else INF


## On `others`, too: a phone may think somebody sits elsewhere than they do.
func seen_alike(who: String) -> bool:
	return phones.keys().all(func(other: String) -> bool:
		var p: PersonModel = company(other).body(who) if other != who else me(who).person
		return p.action == me(who).person.action and p.position.distance_to(me(who).person.position) < 0.05)


func nobody_on_a_lap(what: String) -> void:
	for a: String in phones:
		for b: String in phones:
			if a < b:
				check(me(a).person.position.distance_to(me(b).person.position) > 0.6, "%s: %s and %s have room" % [what, a, b])


## The same from close by, and a little from the side.
func close_up(who: String, what: String) -> void:
	if pictures == "":
		return
	var view: Node = me(who).view
	var was := [view.zoom, view.turn, view.tilt]
	view.zoom = 0.33
	for side: float in [0.0, 0.9, -0.9]:
		view.turn = side
		await wait(3.0)
		await picture(who, what)
	view.zoom = was[0]
	view.turn = was[1]
	view.tilt = was[2]
	await wait(2.0)


func arrive() -> void:
	await gather(["ben", "cat", "dee"])
	for who: String in ["ben", "cat", "dee"]:
		# Their own, or one that lives there while theirs is busy or still in its basket.
		await until(func() -> bool: return me("ann").crabs.at_home.pals.any(func(p: SmallCrabs.Pal) -> bool: return gap_to(p, who) < 2.6), "a crab comes to say hello to " + who, 40.0)


## Everybody looks as they do on their own phone, also when others are dressed the same.
func own_clothes() -> void:
	settle("ben").told("ann", "scarves", {"me": "pigface", "host": "moonflower", "others": {"cat": "coconut"}})  # A game from before said this.
	var dyed := Wardrobe.find(me("cat").sim, "scarf", 0.0)
	dyed.dye = "beach_glory"
	Wardrobe.wear(me("cat").sim, int(dyed.uid), 0.0)
	me("cat").dressing.refresh()
	await wait(3.0)
	check(look_of(me("cat").person) != look_of(me("dee").person), "a scarf shows")
	for who: String in phones:
		for other: String in phones:
			if other != who:
				check(look_of(company(other).body(who)) == look_of(me(who).person), "%s looks the same to %s as at home" % [who, other])
	await picture("ann", "clothes")
	await close_up("ann", "clothes_close")


## Every colour somebody is drawn with.
func look_of(p: PersonModel) -> int:
	return hash(range(p.rig.mesh.get_surface_count()).map(func(i: int) -> int: return hash(p.rig.mesh.surface_get_arrays(i)[Mesh.ARRAY_COLOR])))


func sit_by() -> void:
	var bench := put("bench")
	await until(func() -> bool: return ["ben", "cat", "dee"].all(func(who: String) -> bool: return away(who).home.things.has(int(bench.uid))), "the bench is there for all")
	await tap_thing("cat", int(bench.uid))
	await until(func() -> bool: return me("cat").person.action == "sit" and seen_alike("cat"), "Cat sits down")
	await tap_person("ben", "cat")
	await until(func() -> bool: return me("ben").person.action == "sit" and seen_alike("ben"), "a touch on her, and Ben sits too")
	check(me("ben").person.position.distance_to(me("cat").person.position) < 1.1, "on the same bench")
	await tap_person("dee", "cat")
	await until(func() -> bool: return me("dee").person.action == "floor" and seen_alike("dee"), "there is no more room, so Dee sits on the grass")
	var near := minf(me("dee").person.position.distance_to(me("cat").person.position), me("dee").person.position.distance_to(me("ben").person.position))
	check(near < 1.5, "close by: %.2f" % near)
	check(absf(angle_difference(me("dee").person.rotation.y, me("cat").person.rotation.y)) < 0.25, "looking the same way")
	settle("ann").beside("dee")
	await until(func() -> bool: return me("ann").person.action in Company.SITS and seen_alike("ann"), "Ann joins them")
	nobody_on_a_lap("all four")
	await wait(0.6)
	for who: String in phones:
		check(settle(who)._shades.size() == phones.keys().filter(func(id: String) -> bool: return me(id).person.action == "floor").size(), "%s sees a soft shadow under those on the grass" % who)
	await picture("ann", "four")
	await picture("dee", "grass")
	await picture("ben", "bench")
	await close_up("dee", "close")
	# Seated already, it is a hand, as ever.
	await tap_person("ben", "cat")
	await until(func() -> bool: return me("cat").together._offers.has("ben"), "touching somebody one sits by holds out a hand")
	check(me("ben").person.action == "sit", "without getting up")


func stand(who: String) -> void:
	me(who).walker.go([me(who).free_tile_near(me(who).walker.tile + Vector2i(1, 1))] as Array[Vector2i], false)
	await until(func() -> bool: return not me(who).walker.is_walking() and me(who).person.action == "" and me(who).walker._hop.is_empty(), who + " gets up")


## "Shall we sit down?" is said standing up.
func asked() -> void:
	for who: String in phones:
		await stand(who)
	await wait(1.0)
	settle("ben").beside("dee")
	await until(func() -> bool: return me("ben").person.action in Company.SITS, "Ben sits down first")
	settle("dee").beside("ben")
	await until(func() -> bool: return me("dee").person.action in Company.SITS, "and Dee beside him")
	await wait(0.5)
	check(me("ben").person.position.distance_to(me("dee").person.position) < 1.6, "close together")
	settle("dee").beside("ben")
	settle("dee").beside("nobody")
	check(me("dee").person.action in Company.SITS, "asked twice, she stays where she is")


## Two who reach for one place while the line is slow. In the end each has their own.
func same_place() -> void:
	for who: String in ["ben", "cat", "dee"]:
		await stand(who)
	await wait(1.0)
	wire.lag = 0.6
	var tile: Vector2i = me("ben").free_tile_near(Vector2i(4, 5))
	for who: String in ["cat", "dee"]:
		me(who).walker.enter(tile, away(who).home.tile_middle, me(who).open_at_home)
		me(who).walker.take_seat(Transform3D(Basis(), away(who).home.tile_middle(tile) + Settle.ON_GRASS), "floor")
	await until(func() -> bool: return ["cat", "dee"].all(func(who: String) -> bool: return me(who).person.action in Company.SITS and not me(who).walker.is_walking()) \
			and me("cat").person.position.distance_to(me("dee").person.position) > 0.6, "nobody stays in somebody's lap", 40.0)
	wire.lag = 0.1
	await wait(1.0)
	check(seen_alike("cat") and seen_alike("dee"), "and all phones agree")


## The host carries the bench off, and whoever sat there gets up, however they came to sit.
func seat_goes() -> void:
	for who: String in phones:
		await stand(who)
	var bench := put("bench")
	await until(func() -> bool: return ["ben", "cat"].all(func(who: String) -> bool: return away(who).home.things.has(int(bench.uid))), "there is a bench")
	me("cat").uses.sit(away("cat").sim.by_uid(int(bench.uid)))
	await until(func() -> bool: return me("cat").person.action == "sit", "Cat sits on it")
	settle("ben").beside("cat")
	await until(func() -> bool: return me("ben").person.action == "sit" and seen_alike("ben"), "Ben sits beside her")
	settle("dee").beside("cat")
	phones.ann.sim.put_away(bench)
	me("ann").home.refresh()
	await until(func() -> bool: return me("cat").person.action != "sit" and me("ben").person.action != "sit", "both get up when it goes", 6.0)
	await until(func() -> bool: return not me("dee").walker.is_walking() and me("dee").walker._hop.is_empty(), "Dee has got there")
	check(me("dee").person.action != "sit", "and Dee, on her way, doesn't sit on nothing")


## Somebody sits on the grass, and the host puts a lantern right there.
func set_down_on() -> void:
	for who: String in ["ben", "cat", "dee"]:
		await stand(who)
	settle("ben").beside("cat")
	await until(func() -> bool: return me("ben").person.action == "floor" and seen_alike("ben"), "Ben sits on the grass")
	await wait(1.5)
	check(me("ben").person.action == "floor", "and stays there while nothing is in the way")
	var ann: Sim = phones.ann.sim
	var tile: Vector2i = me("ben").walker.tile
	ann.state.bag.stored_items.append({"id": "lantern", "from_place": "long_sand", "skin": null})
	var lantern: Dictionary = ann.place_stored("lantern", tile, 0, me("ann").clock.now())
	check(not lantern.is_empty(), "a lantern can stand there")
	me("ann").home.refresh()
	await until(func() -> bool: return me("ben").walker.tile != tile and not me("ben").walker.is_walking(), "Ben moves over", 6.0)
	await wait(1.0)
	check(seen_alike("ben"), "as everybody sees")
	ann.put_away(lantern)
	me("ann").home.refresh()


func own_crab() -> void:
	await until(func() -> bool: return settle("ben").mine == int(me("ann").together._visitors.ben.uid), "Ben knows which crab is his")
	var p: SmallCrabs.Pal = away("ben").pals.find_pal(settle("ben").mine)
	away("ben")._pet(p)
	check(me("ben").hud.toast_text() == "Your moss crab. It likes it here.", me("ben").hud.toast_text())


func eat() -> void:
	await stand("ben")
	var bench: Dictionary = put("bench")
	settle("ben").beside("cat")
	await until(func() -> bool: return me("ben").person.action in Company.SITS, "Ben sits")
	await stand("ben")
	me("ben").walker.go(phones.ann.sim.cells("bench", Sim.tile_of(bench), int(bench.turn)), true)
	await until(func() -> bool: return not me("ben").walker.is_walking(), "Ben is by the bench")
	phones.ben.sim.state.kitchen.dishes["pot_luck"] = 1
	me("ben").cooking.eat("pot_luck")
	await until(func() -> bool: return me("ben").person.eating > 0.0, "Ben eats")
	await wait(0.5)
	check(me("ben").person.action in Company.SITS, "and has looked for a seat first")
	await until(func() -> bool: return me("ben").person.eating == 0.0, "he finishes")


func naps() -> void:
	for who: String in ["ann", "cat", "dee"]:
		await stand(who)
	await wait(1.5)
	if me("ben").person.action not in Company.SITS:
		settle("ben").beside("cat")
	await until(func() -> bool: return settle("ann")._since.get("ben", 0.0) > 4.0, "Ben has sat a while")
	await nap_beside("ben")
	await picture("ben", "nap")
	await close_up("ben", "nap_close")


func nap_beside(who: String) -> void:
	var s := settle("ann")
	for uid: int in s._naps:
		s._naps[uid].left = 0.0
	await wait(1.2)
	s._next_nap = 0.0
	me("ann").together._next_meeting = 60.0
	s._last_meeting = 60.0
	s._meeting = 0.0
	await until(func() -> bool: return s._naps.values().any(func(n: Dictionary) -> bool: return n.who == who), "a crab sets off to " + who, 120.0)
	var uids := s._naps.keys().filter(func(uid: int) -> bool: return s._naps[uid].who == who)
	if uids.is_empty():
		return
	var p: SmallCrabs.Pal = me("ann").crabs.at_home.find_pal(uids[0])
	await until(func() -> bool: return p.path.is_empty() and p.hop.is_empty() and p.pose == "nap", "and lies down", 60.0)  # It may have the whole garden to cross, past others.
	check(gap_to(p, who) < 2.3 and gap_to(p, who) > 0.5, "beside %s: %.2f" % [who, gap_to(p, who)])
	await until(func() -> bool:
		var theirs: SmallCrabs.Pal = away(who).pals.find_pal(uids[0])
		return theirs.pose == "nap" and theirs.node.position.distance_to(p.node.position) < 0.8, "as %s sees it, too" % who)


## The host is at the beach, and the crabs still know where everybody is.
func ashore() -> void:
	var ann := me("ann")
	ann.sim.crabs.data.walking_uid = -1  # Her own crab may be the one asleep beside Ben, and stays there.
	ann.ashore.go_down()
	await until(func() -> bool: return ann.mode == ann.Mode.SHORE, "Ann goes down to the beach", 40.0)
	await until(func() -> bool: return company("ben").people.ann.down, "the others know")
	settle("dee").beside("ben")
	await until(func() -> bool: return me("dee").person.action in Company.SITS, "Dee can still sit by Ben")
	settle("dee").beside("ann")
	check(me("dee").person.action in Company.SITS, "but not by Ann, who isn't there")
	await nap_beside("ben")
	ann.ashore.go_up()
	await until(func() -> bool: return ann.mode == ann.Mode.HOME, "Ann comes back up", 40.0)


## The host lay in the hammock and went down to the beach from there. It is free.
func seat_left() -> void:
	for who: String in ["ben", "cat", "dee"]:
		await stand(who)
	var ann := me("ann")
	for item: Dictionary in phones.ann.sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "bench"):
		phones.ann.sim.put_away(item)
	var hammock := put("hammock")
	if hammock.is_empty():
		return
	await until(func() -> bool: return away("ben").home.things.has(int(hammock.uid)), "there is a hammock")
	ann.uses.sit(hammock)
	await until(func() -> bool: return company("ben").people.ann.person.action == "lie", "Ann lies in it")
	var theirs: Dictionary = away("ben").sim.by_uid(int(hammock.uid))
	check(me("ben").together.free_seat(theirs, true).is_empty(), "and it is taken")
	ann.ashore.go_down()
	await until(func() -> bool: return ann.mode == ann.Mode.SHORE and company("ben").people.ann.down, "she goes ashore", 40.0)
	me("ben").uses.sit(theirs)
	await until(func() -> bool: return me("ben").person.action == "lie", "Ben can lie down in it")
	await wait(2.5)
	check(me("ben").person.action == "lie", "and stays")
	await stand("ben")
	ann.ashore.go_up()
	await until(func() -> bool: return ann.mode == ann.Mode.HOME, "Ann comes back up", 40.0)
	phones.ann.sim.put_away(hammock)
	ann.home.refresh()


## Another phone can say anything at all.
func rubbish() -> void:
	for bad: Variant in [null, 7, -1e30, "x", [], {}, [1, {}], {"me": 4, "ben": []}, {"cat": "<b>"}, true]:
		for id: String in ["ann", "cat", "who"]:
			for what: String in ["yours", "scarves", "hi"]:
				settle("ann").told(id, what, {"u": bad, "me": bad, "host": bad, "others": bad})
				settle("cat").told(id, what, {"u": bad, "me": bad, "host": bad, "others": bad})
		company("ann").stand("cat", {"a": bad, "at": bad, "r": bad})
		company("ann").stand("cat", {"a": "floor", "at": [bad, bad, bad], "r": bad})
		settle("ann").beside("cat")
	await until(func() -> bool: return phones.ann.sim.state.home.items.size() == away("ben").sim.state.home.items.size(), "and the home is as it was")


func leaving() -> void:
	settle("ann").beside("dee")
	settle("ben").beside("dee")
	me("dee").together.go_home()
	await until(func() -> bool: return not company("ann").people.has("dee"), "Dee leaves as they come to sit by her")
	await wait(3.0)
	check(not settle("ann")._since.has("dee"), "and is forgotten")


func home_again() -> void:
	me("ann").together.goodnight()
	await until(func() -> bool: return me("ben").mode == me("ben").Mode.HOME and me("cat").mode == me("cat").Mode.HOME, "they go home")
	await wait(1.5)
	check(me("ann").crabs.at_home.pals.all(func(p: SmallCrabs.Pal) -> bool: return not p.stay), "every crab is free again")
	for who: String in phones:
		check(settle(who)._shades.is_empty() and settle(who).mine == -1, who + " has nothing left of the visit")
