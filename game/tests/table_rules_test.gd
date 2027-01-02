extends SceneTree
## The games for a table (core/table_games.gd) without a screen: hundreds of them from beginning to end, with people who sit
## down and go, and with whatever a damaged home or another phone could send.
##   godot --headless --path game -s res://tests/table_rules_test.gd

var failed := 0
var checks := 0
var rng := RandomNumberGenerator.new()


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		if failed < 40:
			print("FAILED: ", what)


func _initialize() -> void:
	var content := Content.new()
	var sim := Sim.new(content, 7)
	sim.start_new(1782000000.0)
	for id: String in TableGames.RULES:
		for n: int in range(int(TableGames.about(id).least), int(TableGames.about(id).most) + 1):
			for again in 25:
				whole_game(sim, id, n, again)
	closed_ones()
	the_sowing()
	specials_open(sim)
	rubbish(sim)
	kept(sim, content)
	print("Table rules test: %d checks, %d failed" % [checks, failed])
	quit(1 if failed else 0)


func whole_game(sim: Sim, id: String, n: int, seed_: int) -> void:
	rng.seed = hash(id) + seed_ * 77 + n
	var at: Array = [TableGames.ISLANDER] if n == 1 else []
	for i in n:
		at.append(i)
	at = at.slice(0, int(TableGames.about(id).most))
	var s := TableGames.begin(id, at, sim, 1, rng)
	check(not TableGames.checked(s).is_empty(), "%s is sound from the first" % id)
	var longest := 0
	for i in 600:
		if TableGames.is_over(s):
			break
		if i == 4 and seed_ % 3 == 0:
			var was: int = s.at.size()
			if TableGames.sit_in(s, 3, rng):
				check(s.at.size() >= was and TableGames.place_of(s, 3) >= 0, "somebody sits down at %s" % id)
		var here: Array = s.at.duplicate()
		if here.size() > 1 and seed_ % 4 == 1 and i % 3 == 0 and id != "sowing":
			here.remove_at(rng.randi() % here.size())  # One has gone for a moment.
		var place := TableGames.whose(s, here)
		if place < 0 and here.size() < s.at.size():  # Everything that is left is in the hand of who has gone.
			place = TableGames.whose(s, s.at)
			here = s.at
		check(place >= 0 and s.at[place] in here, "it is somebody's turn")
		var could: Array = TableGames.RULES[id].moves(s, place)
		check(not could.is_empty(), "%s never gets stuck" % id)
		if could.is_empty():
			break
		var m: Dictionary = TableGames.RULES[id].think(s, place, rng) if rng.randf() < 0.6 else could[rng.randi() % could.size()]
		var then: int = s.n
		check(TableGames.play(s, place, m, rng), "%s: a move that is offered is allowed: %s" % [id, m])
		check(int(s.n) == then + 1, "and counts")
		if i % 7 == 0:
			var sent: Variant = JSON.parse_string(JSON.stringify(s))
			check(TableGames.checked(sent) == s, "%s comes over whole" % id)
			longest = maxi(longest, JSON.stringify(s).length())
		if id == "tiles":
			check(s.o.all(func(t: String) -> bool: return not IslandTiles.ways(s.l, t).is_empty()), "each tile that lies out fits somewhere")
	check(TableGames.is_over(s), "%s with %d comes to an end" % [id, n])
	check(longest < TableGames.LONGEST, "%s is short enough to send: %d" % [id, longest])
	if id == "tiles":
		check(s.l.count("") == 0 and s.z.size() >= 1, "the island is whole, and somebody lives on it: %d" % s.z.size())
		check(IslandTiles.unfolded(IslandTiles.as_kept(s)) == {"l": s.l, "z": s.z}, "and can be kept")


func closed_ones() -> void:
	var l := []
	l.resize(19)
	l.fill("gggggg")
	var all := IslandTiles.closed(l)
	check(all.size() == 1 and all[0].cells.size() == 19, "one wood all over")
	l[9] = ""
	check(IslandTiles.closed(l).is_empty(), "it is open while a tile is missing in it")
	l[9] = "wwwwww"
	check(IslandTiles.closed(l).size() == 1, "one pool alone is too small")
	check(IslandTiles.turned("wgssss:fire", 1) == "swgsss:fire" and IslandTiles.on_it("wgssss:fire") == "fire", "a tile turns with what is on it")
	check(IslandTiles.middle("wgssss") == "s", "most of it is sand")


func the_sowing() -> void:
	var s := {"g": "sowing", "n": 1, "r": 0, "at": [0, 1], "t": 0, "last": {}, "p": [4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4], "b": [0, 0]}
	TableGames.play(s, 0, {"p": 2}, rng)
	check(s.b == [1, 0] and s.t == 0 and s.last.again == 1, "the third ends in the bowl")
	s = {"g": "sowing", "n": 1, "r": 0, "at": [0, 1], "t": 0, "last": {}, "p": [1, 0, 6, 0, 0, 0, 0, 0, 0, 0, 5, 1], "b": [20, 15]}
	TableGames.play(s, 0, {"p": 0}, rng)
	check(s.last.took == 6 and s.b[0] == 26 and s.p[1] == 0 and s.p[10] == 0 and s.t == 1, "an empty one takes what lies across: %s" % s)
	s = {"g": "sowing", "n": 1, "r": 0, "at": [0, 1], "t": 0, "last": {}, "p": [0, 0, 0, 0, 0, 1, 2, 0, 0, 0, 0, 1], "b": [22, 22]}
	TableGames.play(s, 0, {"p": 5}, rng)
	check(TableGames.is_over(s) and s.b == [23, 25], "the rest go to whoever they lie before: %s" % [s.b])
	s = {"p": [0, 0, 0, 0, 0, 9, 0, 0, 0, 0, 0, 0], "b": [0, 39]}
	check(ShellSowing.path(s, 0, 5) == [12, 6, 7, 8, 9, 10, 11, 0, 1], "past the other's bowl: %s" % [ShellSowing.path(s, 0, 5)])


func specials_open(sim: Sim) -> void:
	check(IslandTiles.specials(sim) == ["driftwood"], "at first only driftwood: %s" % [IslandTiles.specials(sim)])
	check("fish" not in TableGames.open_ones(sim) and "tiles" in TableGames.open_ones(sim), "no Go Fish before somebody has fished")
	Outings.did(sim, "kayak", 1.0)
	check("kayak" in IslandTiles.specials(sim), "a kayak after the river")


func rubbish(sim: Sim) -> void:
	var odd: Array = [null, true, -1, 3.5, INF, 1e30, "x", "", [], {}, [[]], {"a": {"b": {"c": {"d": {"e": {"f": 1}}}}}}, [1, "a"], "wwwwww", ["wwwwww"]]
	for id: String in TableGames.RULES:
		rng.seed = 5
		var at := [0, 1]
		var s := TableGames.begin(id, at, sim, 1, rng)
		for i in 5:
			var p := TableGames.whose(s, at)
			TableGames.play(s, p, TableGames.RULES[id].think(s, p, rng), rng)
		for key: String in s:
			for bad: Variant in odd:
				var t := s.duplicate(true)
				t[key] = bad
				use(TableGames.checked(t), id)
				if s[key] is Array and not s[key].is_empty():
					t = s.duplicate(true)
					t[key][0] = bad
					use(TableGames.checked(t), id)
					t = s.duplicate(true)
					t[key].append(bad)
					use(TableGames.checked(t), id)
			var less := s.duplicate(true)
			less.erase(key)
			check(TableGames.checked(less).is_empty(), "%s without %s is no game" % [id, key])
		for bad: Variant in odd:
			check(TableGames.checked(bad).is_empty(), "and that isn't one at all")


## Whatever is taken for a game can be played to its end.
func use(s: Dictionary, id: String) -> void:
	if s.is_empty():
		return
	for i in 400:
		if TableGames.is_over(s):
			return
		var p := TableGames.whose(s, s.at)
		var m: Dictionary = TableGames.RULES[id].think(s, p, rng)
		if not TableGames.play(s, p, m, rng):
			check(false, "%s stops at %s" % [id, m])
			return
	check(false, "%s goes on for ever" % id)


func kept(sim: Sim, content: Content) -> void:
	rng.seed = 3
	var s := TableGames.begin("dominoes", [0, 2], sim, 4, rng)
	TableGames.put_by(sim, s, ["me", "ben"], 5.0)
	check(TableGames.put_by_with(sim, "dominoes", []).is_empty(), "it was with Ben")
	var by := TableGames.put_by_with(sim, "dominoes", ["ben"])
	var again := TableGames.taken_up(by, {"me": 3, "ben": 1}, 9, 8)
	check(again.at == [3, 1] and again.h == s.h and again.n == 9, "and goes on in other chairs")
	TableGames.put_by(sim, TableGames.begin("dominoes", [0, 9], sim, 4, rng), ["me", ""], 5.0)
	check(TableGames.taken_up(TableGames.put_by_with(sim, "dominoes", []), {"me": 1}, 1, 1).at == [1, 9], "one with somebody from the island too")
	for i in 14:
		TableGames.put_by(sim, s, ["me", "f%d" % i], 5.0)
	check(Calm.part(sim, "table").by.size() == TableGames.MOST_BY, "only so many are kept")
	var isle := TableGames.begin("tiles", [0], sim, 1, rng)
	while not TableGames.is_over(isle):
		TableGames.play(isle, 0, IslandTiles.think(isle, 0, rng), rng)
	check(TableGames.finished(sim, isle, ["me"], 9.0), "the first")
	check(not TableGames.finished(sim, isle, ["me"], 10.0) and TableGames.isles(sim).size() == 2, "and the second")
	check(sim.state.bag.stored_items.filter(func(i: Dictionary) -> bool: return i.id == TableGames.ISLE).size() == 1, "one thing to take home")
	check(TableGames.isle_of(sim.state.bag.stored_items[-1]) == IslandTiles.as_kept(isle), "which shows it")
	# A home that was damaged.
	var before: String = JSON.stringify(sim.state)
	var state: Dictionary = JSON.parse_string(before)
	check(not "quiet.table" in " ".join(Mend.home(state, content, 1782000000.0)), "a sound one is left alone")
	check(state.quiet.table.by.size() == TableGames.MOST_BY and state.quiet.table.isles.size() == 2, "with all in it")
	for bad: Variant in [null, 3, "x", [3], [{}], [{"isle": "x", "with": [], "utc": 1.0}], [{"with": ["a"], "who": ["me"], "s": {"g": "tiles"}, "utc": 2.0}]]:
		for part: String in ["by", "isles", "n"]:
			state = JSON.parse_string(before)
			state.quiet.table[part] = bad
			Mend.home(state, content, 1782000000.0)
			var s2 := Sim.new(content, 1)
			s2.state = state
			TableGames.put_by_with(s2, "tiles", [])
			TableGames.next_isle(s2, "")
			TableGames.finished(s2, isle, ["me"], 9.0)
	state = JSON.parse_string(before)
	state.quiet.table.by[0].s = {"g": "chess", "board": "new"}
	Mend.home(state, content, 1782000000.0)
	check(state.quiet.table.by[0].s.g == "chess", "a game from a newer build stays as it is")
