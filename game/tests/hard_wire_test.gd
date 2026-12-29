extends "res://tests/together_test.gd"
## Four whole games on the worst lines there are: slow, dropping, out of order, one-way for a while. However bad it gets,
## once it is over every phone must show the same home, people, small crabs, building site and hands.
##   godot --headless --path game -s res://tests/hard_wire_test.gd
## In two halves, because together they take nearly as long as a test may.
## Also run with: HALF=2

const ALL := ["ann", "ben", "cat", "dan"]


## A wire that can also be broken in one direction, and that counts what goes over it.
class Rough extends Wire:
	var one_way := {}  ## "from>to" for each direction in which nothing arrives.
	var sums := {}  ## Kind of message to [how many, letters].
	var most_unsure := 0
	var most_sure := 0

	func carry(from: String, to: String, text: String, sure: bool) -> void:
		var m: Dictionary = JSON.parse_string(text.trim_prefix("@"))
		var sum: Array = sums.get_or_add(str(m.get("x", m.k)), [0, 0])
		sum[0] += 1
		sum[1] += text.length()
		if sure:
			most_sure = maxi(most_sure, text.length())
		else:
			most_unsure = maxi(most_unsure, text.length())
		if not one_way.has(from + ">" + to):
			super.carry(from, to, text, sure)


func _initialize() -> void:
	Party.away_for = 30.0  # Five minutes would be long to wait for.
	wire = Rough.new()
	await set_up(ALL)
	await play([join, blips, returns] if OS.get_environment("HALF") == "2" else [join, traffic, busy, rough, in_between, one_way, silence, asleep])
	finish("Hard wire test")


func t(who: String) -> Together:
	return phones[who].main.together


func rough_line(lag: float, stall: float, jitter: float, loss: float) -> void:
	wire.lag = lag
	wire.stall = stall
	wire.jitter = jitter
	wire.loss = loss


func good_line() -> void:
	rough_line(0.05, 0.0, 0.1, 0.1)
	(wire as Rough).one_way.clear()
	wire.cut.clear()


func visit(who: String) -> void:
	t(who).visit(t("ann").door.code)


func is_in(who: String) -> bool:
	return phones[who].main.mode == phones[who].main.Mode.VISITING


## Ann keeps moving things about, as somebody does who is making their home ready.
func tinker(times: int, gap := 0.4) -> void:
	var main: Node = phones.ann.main
	var out := []
	for i in times:
		if i % 3 == 2 and not out.is_empty():
			main.sim.put_away(out.pop_front())
		else:
			var tile: Variant = Friends.room_for(main.sim, "pot", Vector2i(wire.rng.randi_range(0, 7), wire.rng.randi_range(0, 7)), company("ann").tiles("ann"))
			if tile != null:
				main.sim.state.bag.stored_items.append({"id": "pot", "from_place": "long_sand", "skin": null})
				out.append(main.sim.place_stored("pot", tile, 0, main.clock.now()))
		main.home.refresh()
		await wait(gap)
	while out.size() > 1:  # A garden with no room left has nowhere for the small crabs to stand.
		main.sim.put_away(out.pop_front())
	main.home.refresh()


func stroll(who: String) -> void:
	var main: Node = phones[who].main
	var tile: Vector2i = company(who).free_near(Vector2i(wire.rng.randi_range(0, 7), wire.rng.randi_range(0, 7)))
	main.walker.go([tile] as Array[Vector2i], false)


# --- Whether everybody sees the same ------------------------------------------------------------------------------


func home_text(state: Dictionary) -> String:
	var things := {}
	for thing: Dictionary in state.home.items + state.home.plants:
		things[int(thing.uid)] = [thing.id, Sim.tile_of(thing), int(thing.get("turn", 0)), thing.get("stage"), thing.get("cared_this_stage"), thing.get("on")]
	things.sort()
	var levels: Array = state.home.terraces.duplicate()
	levels.sort()
	var steps: Dictionary = state.creatures.duplicate()
	for id: String in steps:
		steps[id] = steps[id].step
	return str([things, levels, steps, state.crab.place, state.crab.next_place])


func crabs_text(group: SmallCrabs) -> String:
	var out := {}
	for p in group.pals:
		out[int(p.c.uid)] = [p.c.kind, "on %d" % int(p.perch.uid) if not p.perch.is_empty() else p.path[-1] if not p.path.is_empty() else p.tile]
	out.sort()
	return str(out)


func hands_text(who: String, me: String) -> String:
	var out := {}
	for led: String in company(who).hands:
		out[me if led == "me" else led] = me if company(who).hands[led] == "me" else company(who).hands[led]
	out.sort()
	return str(out)


func site_text(site: Dictionary) -> String:
	return "" if site.is_empty() else str([site.id, int(site.tile[0]), int(site.tile[1]), int(site.done)])


## What is different between the phones, as words. Empty when all is well.
func differences(who_all: Array) -> Array:
	var out := []
	for who: String in who_all:
		if who != "ann":
			for pair: Array in [["home", home_text(phones.ann.sim.state), home_text(away(who).sim.state)],
					["crabs", crabs_text(phones.ann.main.crabs.at_home), crabs_text(away(who).pals)],
					["hands", hands_text("ann", "ann"), hands_text(who, who)], ["site", site_text(t("ann").site), site_text(t(who).site)]]:
				if pair[1] != pair[2]:
					out.append("%s sees another %s: %s, not %s" % [who, pair[0], pair[2], pair[1]])
		for other: String in who_all:
			if other == who:
				continue
			if not company(who).people.has(other):
				out.append("%s can't see %s" % [who, other])
				continue
			var g: Company.Guest = company(who).people[other]
			var real: Walker = phones[other].main.walker
			if g.walker.tile != real.tile or g.walker.is_walking():
				out.append("%s sees %s at %s, not %s" % [who, other, g.walker.tile, real.tile])
			if g.person.action != phones[other].main.person.action:
				out.append("%s sees %s \"%s\", not \"%s\"" % [who, other, g.person.action, phones[other].main.person.action])
		if company(who).people.size() != who_all.size() - 1:
			out.append("%s sees %s" % [who, company(who).people.keys()])
	return out


## Gives everything time to arrive, then looks.
func settle(what: String, who_all := ALL, seconds := 25.0) -> void:
	good_line()
	var slowest: float = wire.on_way.reduce(func(t: float, m: Array) -> float: return maxf(t, m[0]), wire.time)
	await until(func() -> bool: return wire.time > slowest, what + ": everything has arrived", 40.0)
	var left := []
	for i in int(seconds * 2):
		await wait(0.5)
		if who_all.all(func(who: String) -> bool: return who == "ann" or is_in(who)):
			left = differences(who_all)
			if left.is_empty():
				return
	for one: String in left.slice(0, 6):
		check(false, "%s: %s" % [what, one.left(700)])
	check(not left.is_empty(), what + ": not everybody is there")


# --- What happens -------------------------------------------------------------------------------------------------


## Three set out at the same moment over a dreadful line, while Ann is still moving pots about.
func join() -> void:
	for who: String in ALL:
		phones[who].sim.state.friends.name = {"ann": "n_fern", "ben": "n_wren", "cat": "n_fern", "dan": "n_wren"}[who]
	t("ann").door.open_home()
	await until(func() -> bool: return t("ann").hosting(), "Ann's home is open")
	phones.ann.main.hud.close()
	rough_line(1.0, 3.0, 4.0, 0.6)
	for who: String in ["ben", "cat", "dan"]:
		visit(who)
	stroll("ann")
	await tinker(28)
	for who: String in ["ben", "cat", "dan"]:
		await until(func() -> bool: return is_in(who), who + " gets there", 40.0)
	await settle("after four met")


func traffic() -> void:
	var w := wire as Rough
	w.sums.clear()
	var from := w.time
	for i in 6:
		for who: String in ALL:
			stroll(who)
		await tinker(1, 2.0)
	var secs := w.time - from
	var many := 0
	var letters := 0
	for kind: String in w.sums:
		many += w.sums[kind][0]
		letters += w.sums[kind][1]
		print("        %-8s %5.2f a second, %5.0f letters a second" % [kind, w.sums[kind][0] / secs, w.sums[kind][1] / secs])
	print("        all      %5.2f a second, %5.0f letters a second. Largest: sure %d, unsure %d" % [many / secs, letters / secs, w.most_sure, w.most_unsure])
	check(w.most_unsure < 1000 and w.most_sure < 87000, "nothing is too big for Game Center")


## A building site, a seat and hands, with everything late. Ann and Ben take each other's hand at the same moment.
func busy() -> void:
	var ann: Sim = phones.ann.sim
	for item: Dictionary in ann.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "pot"):
		ann.put_away(item)
	phones.ann.main.home.refresh()
	var bench := put("bench")
	await settle("after tidying up")
	rough_line(1.5, 3.0, 5.0, 0.6)
	phones.dan.main.uses.sit(away("dan").sim.by_uid(int(bench.uid)))
	t("ann").start_building("sandcastle")
	check(not t("ann").site.is_empty(), "there is room to build")
	t("ann")._help("me")
	take_hand("ann", "ben")
	take_hand("ben", "ann")
	await wait(4.0)
	stroll("cat")
	t("ben").ask_host("help")
	t("cat").ask_host("help")
	await settle("after a busy while")
	check(phones.dan.main.person.action == "sit", "Dan sits")
	check(int(t("ann").site.get("done", 0)) == 3, "three have helped: %s" % [t("ann").site])
	check(company("ann").hands.size() == 1 and company("ann").partner("me") == "ben", "one leads the other: %s" % [company("ann").hands])
	var led := "ann" if company("ann").hands.has("me") else "ben"
	t(led)._let_go()
	await settle("after letting go")
	check(company("cat").hands.is_empty(), "and nobody holds on")
	rough_line(1.0, 0.0, 1.0, 0.6)
	take_hand("ben", "ann")  # And now just as she leaves for the beach.
	t("ann").party.tell("down", {"on": true, "in": 0})
	company("ann").let_go("me")
	await settle("after a hand taken on the way down")
	check(company("ann").partner("me") == "ben" and company("ben").partner("me") == "ann", "a hand taken while she is on her way still holds, and he can come along")
	t("ann").party.tell("down", {"on": false, "in": 0})
	t("ben")._let_go()
	await settle("after she turned back, and he let go")
	check(company("ann").hands.is_empty(), "and then nobody holds on")
	phones.dan.main.walker.stop()
	t("ann")._set_site({})
	t("ann").party.tell("site", {})


func take_hand(who: String, of: String) -> void:
	company(who).hands["me"] = of
	t(who)._tell_hands()


func rough() -> void:
	rough_line(6.0, 4.0, 6.0, 0.6)
	for i in 4:
		for who: String in ALL:
			stroll(who)
		await tinker(2, 0.5)
	await settle("after a rough while")


## Something put down, seen in the copy Ben is sent, and picked up again before anybody was told of it.
func in_between() -> void:
	for old: Dictionary in phones.ann.sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "pot"):
		phones.ann.sim.put_away(old)
	await settle("after the old pots have gone")
	var pot := put("pot")
	t("ann").party._tell_afresh("ben")
	phones.ann.sim.put_away(pot)
	phones.ann.main.home.refresh()
	await settle("after a pot that was there for a moment")


## Nothing Ann sends reaches Ben, though she hears him. And then the other way about.
func one_way() -> void:
	for way: String in ["ann>ben", "ben>ann"]:
		(wire as Rough).one_way[way] = true
		stroll("ann")
		stroll("ben")
		await tinker(5, 0.8)
		await settle("after a while of " + way)


func silence() -> void:
	(wire as Rough).one_way["ben>ann"] = true
	await until(func() -> bool: return not company("ann").people.has("ben"), "Ann thinks Ben has gone", 40.0)
	await settle("after a long silence from Ben")


## Cat's game is in the background longer than the others wait for her, and Ann's for a moment.
func asleep() -> void:
	sleep("cat", true)
	stroll("ben")
	await tinker(3)
	await until(func() -> bool: return not company("ann").people.has("cat"), "Ann thinks Cat has gone", 40.0)
	sleep("cat", false)
	sleep("ann", true)
	stroll("ben")
	await wait(8.0)
	sleep("ann", false)
	stroll("ann")
	await settle("after Cat and Ann looked away")


## Everybody's line goes in turn, on a bad one, and nobody has to do anything about it. Ann's takes all of them with it.
func blips() -> void:
	for who: String in ["dan", "ann", "cat"]:
		rough_line(0.5, 1.0, 1.0, 0.4)
		wire.drop(who)
		await tinker(4)
		await settle("after %s's line went" % who)


## Dan's line goes again and again, and each time he comes straight back by the code.
func returns() -> void:
	for i in 3:
		t("dan").stop()
		await until(func() -> bool: return phones.dan.main.mode == phones.dan.main.Mode.HOME, "Dan is home")
		rough_line(0.5, 2.0, 2.0, 0.6)
		visit("dan")
		await tinker(4)
		await until(func() -> bool: return is_in("dan"), "Dan is back", 40.0)
	await settle("after Dan came back")
