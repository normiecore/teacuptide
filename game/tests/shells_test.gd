extends "res://tests/home_base.gd"
## The shells in data/shells.json: the kiln has the same ground as the game, ledges are as high at one end as at the other and no
## ground is steep, a home keeps every square when it moves, and it is saved, mended and sent whole.
##   scripts/test.py shells_test

const HIGHEST := 1.3  ## Metres that a ledge between two gardens may be.


func play() -> void:
	for n: int in Shell.NEWER:
		drawn_where_it_is(n)
		lies_gently(n)
		keeps_everything(n)
		is_mended(n)
	await walked()


func on(n: int) -> Sim:
	var it := Sim.new(sim.content, 3)
	it.start_new(main.clock.now() - 9000000.0)
	it.state.home.terraces = Shell.FIRST.keys()
	Moving._across(it, main.clock.now(), n)
	return it


func drawn_where_it_is(n: int) -> void:
	var what: Dictionary = Shell.NEWER[n]
	check(ResourceLoader.exists("res://look/better/%s.res" % what.body), "%s: is there" % what.name)
	check(what.paint.all(func(c: String) -> bool: return Shell.OWN.has(c) or Shell.PAINTS.has(c)), "%s: its colours are known" % what.name)
	var text := FileAccess.get_file_as_string("res://tools/kiln/sculpts/%s.py" % what.body)
	for id: String in what.high if text != "" else {}:  # The kiln isn't in the game itself.
		var r: Rect2i = Content.TERRACE_RECTS[id]
		check("\"%s\": (%d, %d, %d, %d)" % [id, r.position.x, r.position.y, r.size.x, r.size.y] in text, "%s: %s is where the kiln thinks" % [what.name, id])
		if Content.LAND_RECTS.has(id):
			check("\"%s\": [%s]" % [id, ", ".join(Content.LAND_RECTS[id].map(func(l: Rect2i) -> String: return "(%d, %d, %d, %d)" % [l.position.x, l.position.y, l.size.x, l.size.y]))] in text, "%s: and what is laid beside %s" % [what.name, id])


## As it lies bare, with nothing dug in.
func lies_gently(n: int) -> void:
	var it := on(n)
	it.state.home.items = it.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == Land.LAWN)
	it.state.home.plants = []
	Land.forget()
	var name_: String = Shell.NEWER[n].name
	var squares := 0
	for level: String in it.state.home.terraces:
		for t: Vector2i in it.tiles_of(level):
			squares += 1
			var here := Slope.rise(it, t)
			for way: Vector2i in Land.WAYS:
				var beside := it.terrace_of(t + way)
				if beside == "":
					continue
				var by := Slope.rise(it, t + way) - here
				check(absf(by) <= Slope.GENTLY + 0.01, "%s: from %s to %s the shape goes by %.2f" % [name_, t, t + way, by])
				check(absf(Shell.top(it.state, beside) - Shell.top(it.state, level)) <= HIGHEST, "%s: %s and %s are no cliff" % [name_, level, beside])
	check(squares >= 300, "%s has %d squares" % [name_, squares])
	print("SHELLS %s: %d squares" % [name_, squares])


func keeps_everything(n: int) -> void:
	var name_: String = Shell.NEWER[n].name
	var it := Sim.new(sim.content, 3)
	it.state = SaveFile.decode(FileAccess.get_file_as_string("res://tests/home_full.json"))
	Mend.home(it.state, sim.content, main.clock.now())
	var things: Array = (it.state.home.items + it.state.home.plants).map(func(t: Dictionary) -> Dictionary: return t.duplicate(true))
	var squares: Array = []
	for level: String in it.state.home.terraces:
		squares.append_array(it.tiles_of(level))
	Moving._across(it, main.clock.now(), n)
	var now: Array = it.state.home.items + it.state.home.plants
	check(things.all(func(t: Dictionary) -> bool: return t in now), "%s: everything stands where it stood" % name_)
	check(squares.all(func(t: Vector2i) -> bool: return it.terrace_of(t) != ""), "%s: and there is ground wherever there was" % name_)
	var uids := now.map(func(t: Dictionary) -> int: return int(t.uid))
	check(uids.size() == uids.reduce(func(seen: Dictionary, u: int) -> Dictionary: seen[u] = true; return seen, {}).size(), "%s: and nothing has another's number" % name_)
	check(SaveFile.version_of(it.state) == 11 and SaveFile.CAN_READ >= 11, "%s: an older build leaves this home alone" % name_)
	var back := SaveFile.decode(SaveFile.encode(it.state))
	var said := Array(Mend.home(back, sim.content, main.clock.now()))
	check(Shell.nth(back) == n and back.home.items.size() == it.state.home.items.size() and back.home.terraces.size() == it.state.home.terraces.size(), "%s: it comes back whole, not %s" % [name_, said])
	var sent := Friends.tidy_visit(JSON.parse_string(JSON.stringify(Friends.for_friends(it.state))), sim.content)
	check(Shell.nth(sent) == n and sent.home.terraces.size() == it.state.home.terraces.size(), "%s: a friend sees it" % name_)


func is_mended(n: int) -> void:
	var it := on(n)
	for wrong: Variant in [{"nth": n, "steps": {"terrace_2": 2}}, {"nth": float(n), "paint": ["mud", "x"]}, {"nth": n, "slopes": 4, "old": 7}]:
		var right := Shell.tidy(wrong)
		check(right.nth == n and right.steps.is_empty() and right.paint.is_empty() and not right.has("slopes"), "%s comes out whole: %s" % [wrong, right])
	it.state.shell = {"nth": 1}
	Mend.home(it.state, sim.content, main.clock.now())
	check(Shell.nth(it.state) == n, "a home whose ground only this one has is on it")
	check(Shell.tidy({"nth": 999}).nth == 1, "one that nobody knows is the first")
	check(not Shell.step(it, "terrace_2", 1), "its ground is as it is")
	check(Shell.set_paint(it, 0, "plum") and Shell.paint(it.state) == ["plum", Shell.NEWER[n].paint[1]], "its bands can be painted")


## From the front to the far corners of every garden, on each.
func walked() -> void:
	for n: int in Shell.NEWER:
		sim.state.home.items = []
		sim.state.home.plants = []
		Moving._across(sim, main.clock.now(), n)
		main._build_home()
		for id: String in Shell.heights(sim.state):
			var r: Rect2i = Content.TERRACE_RECTS[id]
			for to: Vector2i in [r.position, r.end - Vector2i.ONE]:
				main.walker.enter(Vector2i(2, 4), main.home.tile_middle, main.open_at_home)
				main.walker.go([to] as Array[Vector2i], false)
				await until(func() -> bool: return not main.walker.is_walking(), "they get to %s" % id, 60.0)
				check(main.walker.tile == to and absf(main.person.position.y - main.home.tile_middle(to).y) < 0.2, "%s: somebody gets from the front to %s, not %s" % [id, to, main.walker.tile])
