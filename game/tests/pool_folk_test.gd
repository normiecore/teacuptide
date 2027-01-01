extends "res://tests/pastime_kit.gd"
## The neighbours beside the Green Pool: that everybody is somewhere they can be met at every hour and in every part of their
## stories, and what the player does for them by hand.

const ALL := ["walter", "pearl", "button", "monty"]

const Tests := preload("res://tests/homes.gd")

var river: Shore


func _init() -> void:
	Story.switch(false)  # A new home that skips its first hour: with the story, that hour and the parts after it still hold back what this is about.


func play() -> void:
	light("day")
	await stand_on("river_mouth")
	river = main.shore
	main.walker.enter(Vector2i(11, -1), river.at, river.can_walk)
	await wait(2.5)
	if wants("days"):
		the_days()
	if wants("pour"):
		await the_jug()
	if wants("nurse"):
		await the_bed()
	if wants("young"):
		await the_young()
	if wants("talk"):
		await the_talks()
	if wants("looks"):
		await the_looks()


## A home where these chapters have been told, days ago, and these things done.
func told(chapters: Dictionary, done := {}) -> void:
	sim.state.neighbours = {}
	for who: String in chapters:
		var kept: Dictionary = Named.NEW.duplicate(true)
		for c: String in chapters[who]:
			kept.told[c] = main.clock.now() - 86400.0 * 20
		for thing: String in done.get(who, []):
			kept.did.get_or_add(thing, []).append(main.clock.now() - 86400.0 * 20)
		sim.state.neighbours[who] = kept
	Named.ensure(sim)
	river.show_life(sim)
	for id: String in ALL:  # Wherever they were seen last.
		for s: Variant in main.whereabouts.spots.values():
			if is_instance_valid(s):
				s.take_away(id)
	main.whereabouts.begin()


func upto(who: String, last: String) -> Array:
	var out := []
	for c: Dictionary in Named.chapters(who):
		out.append(c.id)
		if c.id == last:
			break
	return out


## However far each story is, everybody is in exactly one place at a time.
func the_days() -> void:
	for who: String in ALL:
		for c: String in [""] + Named.chapters(who).map(func(e: Dictionary) -> String: return e.id):
			told({who: upto(who, c) if c != "" else []})
			for l: String in ["dawn", "day", "dusk", "night"]:
				var at := []
				for place: String in [PoolDays.POOL, PoolDays.CAVES, PoolDays.HOME]:
					var here := PoolDays.here(sim, place, l)
					if here.has(who):
						at.append(place)
						check(here[who].at is Vector3 or here[who].at is Vector2i, "%s stands somewhere" % who)
				check(at.size() == 1, "%s after '%s' at %s is in one place: %s" % [who, c, l, at])
	told({})


## A touch on each finds that one, however close they sit, and every chapter there can be heard in its place.
func the_talks() -> void:
	# They turn up in this order, each once the one before is known.
	for each: Array in [["button", Vector2i(12, -3), {}], ["walter", Vector2i(11, -1), {"button": ["met", "wants"]}], ["monty", Vector2i(4, -2), {"button": ["met", "wants"], "walter": ["met", "bath"]}]]:
		told(each[2])
		main.walker.enter(each[1], river.at, river.can_walk)
		await wait(4.0)
		var node: Node3D = main.whereabouts.node_of(each[0])
		check(node != null, "%s is there" % each[0])
		if node:
			var to := on_screen(main.whereabouts._high(PoolDays.POOL, each[0]))
			await picture("before_" + each[0])
			await tap_at(to)
			await until(func() -> bool: return main.whereabouts.talking_to() == each[0], "a touch on %s talks to them" % each[0], 12.0)
			await wait(1.5)
			await picture("talk_" + each[0])
			for i in 14:
				if Named.is_told(sim, each[0], "met") and main.whereabouts.talking_to() == "":
					break
				await tap_at(Vector2(195, 300))
				await wait(0.8)
			check(Named.is_told(sim, each[0], "met"), "and %s is met" % each[0])


func the_jug() -> void:
	told({"walter": ["met"]})
	await wait(2.0)
	check(main.whereabouts.node_of("walter") != null, "somebody sits in the spring")
	check(river.can_walk(PoolHome.JUG_STAND) and not river.is_cut_off(PoolHome.JUG_STAND), "there is a way to the jug")
	check(not river.is_cut_off(Vector2i(11, -6)) and not river.is_cut_off(Vector2i(13, -5)), "and past it")
	await picture("cool")
	var jug: Vector3 = river.extras.spring.global_transform * (SpringModels.JUG + Vector3(0, 0.2, 0))
	await tap_at(on_screen(jug))
	await until(func() -> bool: return Named.did(sim, "walter", "warm") == 1, "a touch on the jug pours it", 20.0)
	check(main.walker.tile == PoolHome.JUG_STAND, "from where it can be reached, and not %s" % main.walker.tile)
	var way: Vector3 = main.person.global_transform.basis.z.normalized()
	check(way.dot((river.extras.spring.global_position - main.person.global_position).normalized()) > 0.7, "facing the water")
	await wait(1.6)
	await picture("pouring")
	await until(func() -> bool: return not pastime("warm")._busy, "and it is put back", 12.0)
	await wait(1.0)
	pastime("warm")._pour()
	await wait(0.4)
	main.pastimes.begin()  # As when the phone was put away just then, and is taken up again.
	await wait(3.0)
	check(river.extras.jug.transform.is_equal_approx(Transform3D(Basis.IDENTITY, SpringModels.JUG)), "called away in the middle, it doesn't stay in the air")
	check(main.person.action != "pat", "and nobody goes on reaching for it")
	check(Named.ready(sim, "walter", main.clock.now()).get("id", "") == "bath", "and he has something to say to that")
	await through_file()
	check(Named.did(sim, "walter", "warm") == 1, "it is kept with the home")


func the_bed() -> void:
	told({"button": upto("button", "fall"), "walter": ["met"]})
	await wait(2.0)
	var nurse := pastime("nurse")
	main.beckon.asks = [main.neighbours.about] as Array[Callable]  # Olive, whose bubble hangs over the bed, has said it all.
	main.walker.enter(Vector2i(10, -1), river.at, river.can_walk)
	check(river.extras.has("bed") and main.whereabouts.node_of("button") != null, "he lies on the towels")
	check(absf(main.whereabouts.node_of("button").global_position.y - river.extras.bed.global_position.y - 0.07) < 0.04, "and not in the ground under them")
	await picture("bed")
	await wait(2.0)
	var spoon := on_screen(river.extras.bed.global_transform * Vector3(-0.50, 0.10, 0.30))
	print("spoon at ", spoon, " gap ", main.pastimes.gap_ashore(spoon), " needs ", nurse._needs(), " neighbours ", main.whereabouts.gap(spoon))
	await tap_at(spoon)
	await until(func() -> bool: return nurse.on and nurse._laid, "a touch on the spoon begins it", 25.0)
	check(main.walker.tile == PoolHome.BED_STAND, "from beside the bed, and not %s" % main.walker.tile)
	await wait(1.0)
	await picture("spoon")
	for i in 6:
		if nurse._wound < nurse.WINDS:
			await stroke([Vector2(120, 380), Vector2(270, 420), Vector2(120, 460), Vector2(270, 500)], 0.6)
	check(Named.did(sim, "button", "splint") == 1, "any movement winds it on")
	await wait(1.0)
	await picture("wound")
	await until(func() -> bool: return not nurse.on, "and then it is done", 10.0)
	told({"button": upto("button", "splint"), "walter": ["met"]}, {"button": ["splint"]})
	await wait(1.0)
	told({"button": upto("button", "reasons"), "monty": upto("monty", "nearly"), "walter": ["met", "bath"], "sid": ["met", "rude"]})
	await wait(2.0)
	var he: NeighbourSpots.One = main.whereabouts.spots[PoolDays.POOL].ones.button
	check(PoolDays.next(sim, "button") == "fall" and he.act == "lie", "before he says how he fell, he lies under the tree: '%s'" % he.act)
	Named.tell(sim, "button", main.clock.now())
	main.whereabouts.begin()
	await wait(2.0)
	check(he.node.position.distance_to(PoolDays.IN_BED) < 0.1 and he.act == "lie", "and once he has, he lies in the bed and doesn't stand on it: '%s'" % he.act)
	told({"button": upto("button", "splint"), "walter": ["met"]}, {"button": ["splint"]})
	light("night")
	await wait(2.0)
	await tap_at(on_screen(river.extras.bed.global_transform * Vector3(-0.42, 0.12, 0.42)))
	await until(func() -> bool: return nurse.on, "sitting down beside him", 25.0)
	await until(func() -> bool: return nurse._asleep, "company sends him to sleep", nurse.COMPANY * 3.0)
	check(Named.did(sim, "button", "sat") == 1, "after a while he is asleep")
	await picture("asleep")
	nurse.back()
	await wait(0.5)
	check(not nurse.on and main.mode == main.Mode.SHORE, "and the player can go")
	check(nurse._needs() == "sit", "and sit there again")
	told({"button": upto("button", "sits"), "walter": ["met"]}, {"button": ["splint", "sat"]})
	await wait(2.0)
	check(nurse._bed() != null and nurse._him() != null and nurse._needs() == "", "once he is up nobody sits down beside an empty bed")
	light("day")


## Three small ones, late in the story: asleep, then about, then gone, with what one of them made left behind.
func the_young() -> void:
	var young := func() -> PoolYoung: return main.whereabouts.spots[PoolDays.POOL].get_node_or_null("young")
	for each: Array in [["after", "asleep", false], ["little", "about", false], ["len", "about", true], ["gone", "", true]]:
		told({"walter": upto("walter", each[0]), "button": upto("button", "up"), "pearl": upto("pearl", "home")}, {"walter": ["warm"]})
		for who: String in ["walter", "pearl"]:
			sim.state.neighbours[who].at = PoolDays.POOL
		if each[0] != "after":  # Heard just now, or what comes next could be seen already.
			sim.state.neighbours.walter.told[each[0]] = main.clock.now()
		main.walker.enter(Vector2i(11, -1), river.at, river.can_walk)
		await wait(3.0)
		var here: PoolYoung = young.call()
		check(here != null and here.how == each[1] and here.shelf == each[2], "after '%s' they are '%s'" % [each[0], each[1]])
		if here == null:
			continue
		check(here.ones.size() == (3 if each[1] != "" else 0), "three of them")
		check(main.whereabouts.young_by(main.whereabouts.node_of("walter")) == (here if each[1] != "" else null), "and the view can go to them when he speaks of them")
		await picture("young_" + each[0])
		if each[0] == "little":
			var one: Array = here.nearest(main, on_screen(here.ones[2].global_position + Vector3(0, 0.08, 0)))
			check(one[0] == 2, "a touch finds the one it is on")
			here.touched(2)
			await wait(0.5)
			check(here.ones[2].mood == "glad" and here.ones[0].mood == "", "and it is glad, and nobody else")
	told({"walter": upto("walter", "quiet")})
	await wait(2.0)
	check(young.call() == null, "nobody has seen them before that")
	check(PoolDays.young(sim, PoolDays.HOME) == "", "and not at home")
	told({"walter": upto("walter", "little"), "pearl": upto("pearl", "home")})
	for who: String in ["walter", "pearl"]:
		sim.state.neighbours[who].at = PoolDays.HOME
	check(PoolDays.young(sim, PoolDays.HOME) == "about" and PoolDays.young(sim, PoolDays.POOL) == "" and PoolDays.young_tile(sim) is Vector2i, "with those two on the crab, they are there")
	var full: Sim = Sim.new(main.content)
	full.state = Tests.full(main.content)
	for who: String in ["walter", "pearl"]:
		full.state.neighbours = full.state.get("neighbours", {})
		full.state.neighbours[who] = Named.NEW.duplicate(true)
		full.state.neighbours[who].at = PoolDays.HOME
		full.state.neighbours[who].told = {"after": 1.0, "little": 1.0, "home": 1.0}
	var there := PoolDays.here(full, PoolDays.HOME, "day")
	check(there.has("walter") and there.has("pearl") and PoolDays.young_tile(full) != null, "a garden with everything in it still has room for them: %s" % [there.keys()])


func the_looks() -> void:
	main.hud.hush()
	for each: Array in [["first", {}, {}, "day", Vector2i(11, -2)], ["stage", {}, {}, "day", Vector2i(4, -2)], ["known", {"walter": ["met", "bath"], "button": ["met"], "monty": ["met"]}, {"walter": ["warm"]}, "dusk", Vector2i(10, -4)],
			["low", {"walter": upto("walter", "quiet"), "button": upto("button", "up"), "pearl": ["met"]}, {"walter": ["warm"]}, "day", Vector2i(11, -2)],
			["together", {"walter": upto("walter", "after"), "button": upto("button", "up"), "pearl": upto("pearl", "home")}, {"walter": ["warm"]}, "day", Vector2i(11, -2)]]:
		told(each[1], each[2])
		if each[0] == "together":
			for who: String in ["walter", "pearl"]:
				sim.state.neighbours[who].at = PoolDays.POOL
		light(each[3])
		main.walker.enter(each[4], river.at, river.can_walk)
		await wait(4.0)
		main.hud.hush()
		await wait(0.4)
		await picture("look_" + each[0])
		print(each[0], " cost ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
